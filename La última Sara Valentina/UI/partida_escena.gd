extends Node3D
## La partida en 3D: junta el motor (PartidaLiar) con la sala, los personajes, la
## camara (que viaja por el GrafoSala) y el HUD. El flujo de una ronda:
##   reparto -> turnos (humano con su mano / bot que piensa) -> acusacion ->
##   revelacion de cartas -> el ganador de la acusacion toma la pistola del perdedor,
##   gira el tambor (redoble y silencio) -> BANG o click -> reaccion -> nueva ronda.
## Al quedar uno en pie se muestra la pantalla del ganador con la pizza.

const ALTO_CAM := 1.55
const OJOS := 1.72                   # altura de los ojos (primera persona, algo por encima de la cabeza)
const ATRAS := 0.7                   # la camara queda un poco detras del asiento para abarcar a los vecinos
const MIRA_MESA := Vector3(0, 1.15, 0)   # punto de la mesa al que se mira (deja ver los marcadores de todos)
const FOV_PRIMERA := 84.0
const FOV_DISPARO := 46.0
const PAUSA_BOT_MIN := 5.0           # un bot tarda al menos 5 s en decidir
const PAUSA_BOT_MAX := 6.5
const ESPERA_CAIDA := 3.0            # tras el BANG se ve al eliminado en el suelo 3 s

var partida: PartidaLiar
var sala: Sala
var hud: HudPartida
var camara: Camera3D
var grafo_camara: GrafoSala
var salon: SalonFama
var estilos := GestorEstilos.new()
var _nodo_cam := "centro"
var _cam_pos := Vector3.ZERO
var _cam_mira := Vector3.ZERO
var _pos_lateral := Vector3.ZERO
var _mira_lateral := Vector3.ZERO
var _fov := FOV_PRIMERA
var _tiembla := 0.0
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _acusacion := {}                  # lo que dicen las senales durante una acusacion
var _humanos := 0
var _terminada := false
var _registrado := false
var _salida := false
var _celebracion: Celebracion
var sonido: Sonido
var _marcadores: Array = []           # Marcador sobre la cabeza de cada jugador
var _asiento_espectador := -1        # asiento desde el que mira un humano ya eliminado
var _humano_id := -1                  # humano cuyos ojos son la camara (-1: camara general)
var _propia_oculta := true            # en primera persona no se ve el propio cuerpo


func _ready() -> void:
	_rng.randomize()
	sonido = Sonido.obtener(get_tree())
	estilos.cargar()
	salon = SalonFama.new(Config.ruta_perfiles)
	_preparar_config_por_defecto()
	var jugadores := _crear_jugadores()
	partida = PartidaLiar.new(jugadores)
	partida.acusacion.connect(func(acusador, acusado) -> void: _acusacion["acusador"] = acusador; _acusacion["acusado"] = acusado)
	partida.revelacion.connect(func(cartas, mintio) -> void: _acusacion["cartas"] = cartas; _acusacion["mintio"] = mintio)
	var disenos: Array = []
	for j in jugadores:
		disenos.append(j.personaje)
	sala = Sala.new()
	add_child(sala)
	sala.construir(jugadores.size(), disenos)
	grafo_camara = GrafoSala.crear(jugadores.size(), Sala.RX * 0.5, Sala.RZ * 0.5, ALTO_CAM, Vector3(0, 4.6, 5.8))
	camara = Camera3D.new()
	camara.fov = FOV_PRIMERA
	_fov = FOV_PRIMERA
	camara.near = 0.05
	add_child(camara)
	camara.current = true
	for j in jugadores:                                       # las "sillas" del grafo son los ojos de cada jugador
		grafo_camara.posiciones["silla_%d" % j.id] = _ojos(j.id)
	_humano_id = _primer_humano()
	if _humano_id >= 0:                                       # primera persona desde el asiento del humano
		_nodo_cam = "silla_%d" % _humano_id
		_cam_pos = _ojos(_humano_id)
		_cam_mira = MIRA_MESA
		_refrescar_visibles()
	else:
		_cam_pos = grafo_camara.posiciones["centro"]
		_cam_mira = Vector3(0, 0.7, 0.2)
	for j in jugadores:                                       # nombre + ruleta sobre cada jugador
		var col: Color = Config.COLORES_PERSONAJES[j.personaje % Config.COLORES_PERSONAJES.size()]
		var m := Marcador.new(j.nombre, col)
		m.position = (sala.personajes[j.id] as Node3D).position + Vector3(0, 2.65, 0)
		add_child(m)
		_marcadores.append(m)
	var capa := CanvasLayer.new()
	add_child(capa)
	hud = HudPartida.new()
	capa.add_child(hud)
	hud.construir(partida)
	hud.salir_al_menu.connect(_ir_al_menu)
	hud.jugar_de_nuevo.connect(func() -> void:
		_salida = true
		get_tree().reload_current_scene())
	_bucle()


func _process(dt: float) -> void:
	_t += dt
	var sacudida := Vector3.ZERO
	if _tiembla > 0.0:
		_tiembla = maxf(_tiembla - dt, 0.0)
		sacudida = Vector3(sin(_t * 90.0), cos(_t * 77.0), 0.0) * 0.06 * (_tiembla / 0.5)
	var deriva := Vector3(sin(_t * 0.25) * 0.12, cos(_t * 0.2) * 0.05, 0.0)    # respiracion lenta de la camara
	camara.look_at_from_position(_cam_pos + deriva + sacudida, _cam_mira)
	camara.fov = _fov
	for m in _marcadores:                                      # tamano casi constante en pantalla
		(m as Marcador).ajustar(_cam_pos.distance_to((m as Node3D).position))


# ---------------------------------------------------------------------------
#  Preparacion de la mesa
# ---------------------------------------------------------------------------

## Si se abre la escena sola (sin pasar por el menu): 1 humano y 3 bots.
func _preparar_config_por_defecto() -> void:
	if Config.total_jugadores() >= 2:
		return
	Config.humanos = [{"nombre": "Jugador 1", "personaje": 0}]
	Config.bots = []
	var libres := [1, 2, 3, 4, 5]
	for i in range(3):
		Config.bots.append({"nombre": Config.nombre_bot(i), "nivel": DificultadLiar.Nivel.INTERMEDIO,
				"estilo": GestorEstilos.nombres_predefinidos()[i % 3], "personaje": libres[i]})


## Crea los jugadores y reparte los asientos alternando hombre y mujer (cuando se puede).
func _crear_jugadores() -> Array:
	var todos: Array = []
	for h in Config.humanos:
		todos.append({"nombre": h["nombre"], "personaje": h["personaje"], "bot": false})
	for b in Config.bots:
		todos.append({"nombre": b["nombre"], "personaje": b["personaje"], "bot": true, "nivel": b["nivel"], "estilo": b["estilo"]})
	_humanos = Config.humanos.size()
	var ordenados := _alternar(todos)
	var js: Array = []
	for i in range(ordenados.size()):
		var d: Dictionary = ordenados[i]
		var bot: BotLiar = null
		if d["bot"]:
			bot = estilos.crear_bot(d["estilo"], d["nivel"], _rng.randi())
		var j := JugadorLiar.new(i, d["nombre"], d["bot"], bot)
		j.personaje = d["personaje"]
		js.append(j)
	return js


## Reordena los asientos para que se alternen hombres y mujeres, sin cambiar el
## orden relativo de cada grupo. El primer jugador conserva el asiento 0.
func _alternar(todos: Array) -> Array:
	var hombres: Array = []
	var mujeres: Array = []
	for d in todos:
		if Personaje.ES_HOMBRE[int(d["personaje"]) % Personaje.ES_HOMBRE.size()]:
			hombres.append(d)
		else:
			mujeres.append(d)
	var primero_hombre: bool = Personaje.ES_HOMBRE[int(todos[0]["personaje"]) % Personaje.ES_HOMBRE.size()]
	var res: Array = []
	var turno_h := primero_hombre
	while not hombres.is_empty() or not mujeres.is_empty():
		var fuente: Array = hombres if turno_h else mujeres
		if fuente.is_empty():
			fuente = mujeres if turno_h else hombres
		res.append(fuente.pop_front())
		turno_h = not turno_h
	return res


# ---------------------------------------------------------------------------
#  Camara: viaja por el GrafoSala (camino minimo entre puntos)
# ---------------------------------------------------------------------------

func _primer_humano() -> int:
	for j in partida.jugadores:
		if not j.es_bot:
			return j.id
	return -1


## Ojos del jugador `id` sentado (un poco hacia el centro de la mesa).
func _ojos(id: int) -> Vector3:
	var p: Vector3 = (sala.personajes[id] as Node3D).position
	var hacia := Vector3(-p.x, 0, -p.z).normalized()
	return p + Vector3(0, OJOS, 0) - hacia * ATRAS


## Donde caen las cartas que jugo el jugador `id` (sobre el piso, hacia el centro).
func _punto_cartas(id: int) -> Vector3:
	var p := Sala.pos_asiento(id, partida.jugadores.size())
	return Vector3(p.x, 0, p.z).normalized() * Sala.R_CARTAS + Vector3(0, 0.6, 0)


## Muestra u oculta cuerpos: los eliminados no se ven y, en primera persona, tampoco el propio.
func _refrescar_visibles() -> void:
	for j in partida.jugadores:
		(sala.personajes[j.id] as Node3D).visible = j.vivo and not (_propia_oculta and j.id == _humano_id)


func _mirada_de(nodo: String) -> Vector3:
	if nodo == "revolver":
		return Vector3(0, 0.5, 0)
	if nodo.begins_with("silla_"):
		return MIRA_MESA
	return Vector3(0, 0.7, 0.2)


## Lleva la camara a `nodo` pasando por los puntos intermedios del grafo (camino minimo).
func _ir_camara(nodo: String, seg: float = 1.4) -> void:
	var ruta: Array = grafo_camara.ruta(_nodo_cam, nodo)
	if ruta.size() < 2:
		ruta = [_nodo_cam, nodo]
	var tramo := seg / float(ruta.size() - 1)
	for k in range(1, ruta.size()):
		var destino: String = ruta[k]
		var tw := create_tween().set_parallel(true)
		tw.tween_property(self, "_cam_pos", grafo_camara.posiciones[destino], tramo).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(self, "_cam_mira", _mirada_de(destino), tramo).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tw.finished
	_nodo_cam = nodo


func _mover_camara(pos: Vector3, mira: Vector3, seg: float, fov: float = FOV_PRIMERA) -> Tween:
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "_fov", fov, seg).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "_cam_pos", pos, seg).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "_cam_mira", mira, seg).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw


## Gira la cabeza (la mirada) hacia un punto sin mover la camara.
func _mirar(punto: Vector3, seg: float = 0.7) -> Tween:
	var tw := create_tween()
	tw.tween_property(self, "_cam_mira", punto, seg).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw


func _mirar_jugador(id: int, seg: float = 0.7) -> Tween:
	return _mirar((sala.personajes[id] as Node3D).position + Vector3(0, 1.75, 0), seg)    # entre su cara y su marcador


## Vuelve a la vista normal: los ojos del humano mirando la mesa (o la camara general
## si no hay humano o ya lo eliminaron).
func _vista_normal(seg: float = 1.2) -> Tween:
	if _humano_id >= 0 and not partida.jugadores[_humano_id].vivo:
		_asiento_espectador = _humano_id                      # eliminado: sigue mirando desde su asiento
		_humano_id = -1
	_propia_oculta = true
	_refrescar_visibles()
	if _humano_id >= 0:
		_nodo_cam = "silla_%d" % _humano_id
		return _mover_camara(_ojos(_humano_id), MIRA_MESA, seg)
	if _asiento_espectador >= 0:
		return _mover_camara(_ojos(_asiento_espectador), MIRA_MESA, seg)
	_nodo_cam = "centro"
	return _mover_camara(grafo_camara.posiciones["centro"], Vector3(0, 0.7, 0.2), seg)


## Plano lateral del disparo: la camara se coloca de perfil, con el tirador a un lado
## del cuadro y la victima al otro, para ver salir el BANG y la caida de la silla.
func _camara_lateral(id_tirador: int, id_victima: int, seg: float) -> void:
	var a: Vector3 = (sala.personajes[id_tirador] as Node3D).position
	var b: Vector3 = (sala.personajes[id_victima] as Node3D).position
	var mitad := (a + b) / 2.0
	var d := b - a
	d.y = 0.0
	var lado := Vector3(-d.z, 0, d.x).normalized()
	# Distancia para que ambos jugadores (y el arma entre los dos) llenen el cuadro: el ancho
	# visible es 2 * dist * tan(fov/2) * aspecto.
	var vis := get_viewport().get_visible_rect().size
	var aspecto := maxf(vis.x / maxf(vis.y, 1.0), 1.0)
	var dist := (d.length() + 4.0) / (2.0 * tan(deg_to_rad(FOV_DISPARO) / 2.0) * aspecto)
	var pos := mitad + lado * dist + Vector3(0, 1.5, 0)
	var pos2 := mitad - lado * dist + Vector3(0, 1.5, 0)
	if mitad.length() > 0.6:
		# Camara del lado del centro de la mesa: ve de frente (3/4) a los dos, que miran hacia alli.
		if (pos2 - mitad).dot(-mitad) > (pos - mitad).dot(-mitad):
			pos = pos2
	else:
		var claro1 := _holgura(pos, id_tirador, id_victima)       # opuestos: el lado con mas aire
		var claro2 := _holgura(pos2, id_tirador, id_victima)
		if claro2 > claro1 + 0.5 or (absf(claro2 - claro1) <= 0.5 and pos2.z > pos.z):
			pos = pos2
	var mira := mitad + Vector3(0, 1.55, 0)
	_mover_camara(pos, mira, seg, FOV_DISPARO)
	_pos_lateral = pos
	_mira_lateral = mira
	# El propio cuerpo reaparece cuando la camara ya salio de la cabeza (no se ve "por dentro").
	get_tree().create_timer(seg * 0.65).timeout.connect(func() -> void:
		_propia_oculta = false
		_refrescar_visibles())


## Distancia de `p` al jugador mas cercano que no sea ninguno de los dos del plano.
func _holgura(p: Vector3, a: int, b: int) -> float:
	var m := 99.0
	for j in partida.jugadores:
		if j.id == a or j.id == b or not j.vivo:
			continue
		var q: Vector3 = (sala.personajes[j.id] as Node3D).position
		m = minf(m, Vector2(p.x - q.x, p.z - q.z).length())
	return m


func _pausa(seg: float) -> void:
	await get_tree().create_timer(seg).timeout


# ---------------------------------------------------------------------------
#  Flujo de la partida
# ---------------------------------------------------------------------------

func _bucle() -> void:
	await _pausa(0.8)
	partida.iniciar()
	while partida.fase != GrafoEstados.Fase.FIN and not _salida:
		await _inicio_de_ronda()
		while partida.fase == GrafoEstados.Fase.TURNO and not _salida:
			var j := partida.actual()
			_resaltar_turno(j.id)
			if j.es_bot:
				await _turno_bot(j)
			else:
				await _turno_humano(j)
			if _salida:
				return
			if partida.fase == GrafoEstados.Fase.DISPARO:
				await _resolver_acusacion()
	if not _salida:
		await _final()


func _inicio_de_ronda() -> void:
	hud.anunciar_ronda()
	_actualizar_marcadores()
	sala.quitar_todas_las_cartas()
	_vista_normal(1.2)
	hud.destello("RONDA %d" % partida.ronda, HudPartida.COL_TIPO[partida.tipo_mesa], 1.4)
	hud.mensaje("La mesa pide %s" % HudPartida.NOM_TIPO_PL[partida.tipo_mesa], HudPartida.COL_TIPO[partida.tipo_mesa].lightened(0.2))
	await _pausa(1.6)


func _resaltar_turno(id: int) -> void:
	for p in sala.personajes:
		(p as Personaje).resaltar(false)
	(sala.personajes[id] as Personaje).resaltar(true)
	for k in _marcadores.size():
		(_marcadores[k] as Marcador).resaltar(k == id)


## Pone al dia las ruletas (disparos) y esconde el marcador de los eliminados.
func _actualizar_marcadores() -> void:
	for j in partida.jugadores:
		var m: Marcador = _marcadores[j.id]
		m.fijar_disparos(j.revolver.disparos)
		m.visible = j.vivo
	var h: int = _humano_id if _humano_id >= 0 else _primer_humano()
	if h >= 0:
		var jh: JugadorLiar = partida.jugadores[h]
		hud.info_propia(jh.nombre, jh.revolver.disparos, jh.revolver.restantes())


func _turno_bot(j: JugadorLiar) -> void:
	hud.mensaje("%s está pensando…" % j.nombre, Color(0.85, 0.85, 0.9))
	if _humano_id >= 0:
		_mirar_jugador(j.id)                                  # el humano lo mira a la cara mientras piensa
	await _pausa(_rng.randf_range(PAUSA_BOT_MIN, PAUSA_BOT_MAX))
	if _salida:
		return
	var d := partida.turno_bot()
	if not d["acusar"]:
		var n: int = (d["indices"] as Array).size()
		sala.poner_cartas(j.id, n)
		sonido.tocar("carta", -5.0)
		if _humano_id >= 0:
			_mirar(_punto_cartas(j.id), 0.5)
		hud.mensaje("%s juega %d carta%s boca abajo: «son %s»" % [j.nombre, n, "" if n == 1 else "s", HudPartida.NOM_TIPO_PL[partida.tipo_mesa]], Color(0.9, 0.9, 1))
		await _pausa(1.6)


func _turno_humano(j: JugadorLiar) -> void:
	if Config.auto_humanos:                                   # solo pruebas: decide al azar
		await _pausa(0.2)
		_ejecutar_decision(j, _decision_al_azar(j))
		return
	if _humanos > 1:                                          # hay que pasar el dispositivo
		hud.pedir_relevo(j.nombre)
		await hud.pasado
	if _humano_id != j.id:                                    # los ojos pasan al asiento de este humano
		_humano_id = j.id
		_propia_oculta = true
		_refrescar_visibles()
		await _ir_camara("silla_%d" % j.id, 1.0)
	_mirar(MIRA_MESA, 0.5)
	hud.mensaje("Tu turno, %s" % j.nombre, Color(1, 0.9, 0.5))
	hud.mostrar_mano(j)
	var d: Dictionary = await hud.decision
	hud.ocultar_mano()
	if _salida:
		return
	_ejecutar_decision(j, d)
	if not d["acusar"]:
		hud.mensaje("%s juega %d carta%s boca abajo: «son %s»" % [j.nombre, (d["indices"] as Array).size(), "" if (d["indices"] as Array).size() == 1 else "s", HudPartida.NOM_TIPO_PL[partida.tipo_mesa]], Color(0.9, 0.9, 1))
		await _pausa(1.0)


func _decision_al_azar(j: JugadorLiar) -> Dictionary:
	if partida.puede_acusar() and (j.mano.is_empty() or _rng.randf() < 0.35):
		return {"acusar": true, "indices": []}
	var n := mini(_rng.randi_range(1, PartidaLiar.MAX_JUGADAS), j.mano.size())
	var idx: Array = range(j.mano.size())
	idx.shuffle()
	return {"acusar": false, "indices": idx.slice(0, n)}


func _ejecutar_decision(j: JugadorLiar, d: Dictionary) -> void:
	if d["acusar"]:
		partida.acusar()
	else:
		var n: int = (d["indices"] as Array).size()
		partida.jugar_cartas(d["indices"])
		sala.poner_cartas(j.id, n)
		sonido.tocar("carta", -5.0)


## Acusacion -> revelacion -> pistola, redoble, disparo y reaccion.
func _resolver_acusacion() -> void:
	var acusador: JugadorLiar = _acusacion["acusador"]
	var acusado: JugadorLiar = _acusacion["acusado"]
	var mintio: bool = _acusacion["mintio"]
	var perdedor: JugadorLiar = partida.perdedor
	var tirador: JugadorLiar = partida.tirador
	var cartas: Array = _acusacion["cartas"]
	hud.mensaje("¡%s acusa a %s de mentiroso!" % [acusador.nombre, acusado.nombre], Color(1, 0.6, 0.45))
	(sala.personajes[acusado.id] as Personaje).susto()
	if _humano_id >= 0:
		_mirar(_punto_cartas(acusado.id), 0.8)                # los ojos van a las cartas del acusado
	else:
		_vista_normal(0.9)
	await _pausa(1.2)
	# Se voltean las cartas del acusado.
	var tipos: Array = []
	var nombres: Array = []
	for c in cartas:
		tipos.append((c as CartaLiar).tipo)
		nombres.append(CartaLiar.nombre((c as CartaLiar).tipo).to_upper())
	var validas: Array = []                                   # verde: era lo que dijo; rojo: mentira
	for c in cartas:
		var tp: int = (c as CartaLiar).tipo
		validas.append(tp == partida.tipo_mesa or tp == CartaLiar.Tipo.COMODIN)
	sala.revelar_cartas(acusado.id, tipos, nombres, validas)
	sonido.tocar("carta", -5.0)
	if mintio:
		hud.mensaje("Eran: %s. %s mintió y pierde." % [", ".join(nombres), acusado.nombre], Color(1, 0.55, 0.45))
	else:
		hud.mensaje("Eran: %s. %s decía la verdad: pierde %s." % [", ".join(nombres), acusado.nombre, acusador.nombre], Color(0.55, 1, 0.6))
	await _pausa(3.4)
	# El ganador toma la pistola del perdedor y le apunta.
	hud.mensaje("%s toma la pistola de %s…" % [tirador.nombre, perdedor.nombre], Color(1, 0.9, 0.5))
	sala.quitar_cartas(acusado.id)                            # las cartas ya cumplieron: no tapan el plano del disparo
	_camara_lateral(tirador.id, perdedor.id, 1.4)
	var tw := sala.apuntar_a_cabeza(perdedor.id, tirador.id, 1.0)
	await tw.finished
	await _pausa(0.4)
	# Redoble: el tambor gira una vez por cada camara que queda, y luego silencio.
	var arma: Pistola = sala.armas[perdedor.id]
	var restantes: int = perdedor.revolver.restantes()
	hud.mensaje("%s le apunta a %s. Quedan %d cámara%s…" % [tirador.nombre, perdedor.nombre, restantes, "" if restantes == 1 else "s"], Color(1, 0.8, 0.4))
	sonido.tocar("redoble")
	var cercano: Vector3 = _pos_lateral.lerp(_mira_lateral, 0.16)     # la camara se acerca despacio durante el redoble
	_mover_camara(cercano, _mira_lateral, 2.6, FOV_DISPARO)
	var gastado := 0.0
	for k in range(restantes):
		await arma.girar_tambor(1, 0.16).finished
		await _pausa(0.12)
		gastado += 0.28
	await _pausa(maxf(0.0, 2.6 - gastado))                    # que termine el redoble
	await _pausa(0.8)                                         # silencio antes del gatillo
	var bang := partida.disparar()                            # (esto ya reparte la siguiente ronda)
	var victima := sala.personajes[perdedor.id] as Personaje
	if bang:
		sonido.tocar("bang")
		arma.mostrar_bandera()
		_tiembla = 0.5
		victima.caer()
		_marcadores[perdedor.id].fijar_disparos(perdedor.revolver.disparos)
		get_tree().create_timer(0.35).timeout.connect(func() -> void:
			sonido.tocar("silbato", -5.0))
		get_tree().create_timer(0.8).timeout.connect(func() -> void: sonido.tocar("golpe"))
		hud.mensaje("¡%s queda fuera de la partida!" % perdedor.nombre, Color(1, 0.5, 0.4))
		await _pausa(ESPERA_CAIDA)                            # se queda tendido de espaldas 3 s
		# La victima desaparece del juego (se encoge hasta no verse).
		(_marcadores[perdedor.id] as Marcador).visible = false
		var sal := create_tween()
		sal.tween_property(victima, "scale", Vector3.ONE * 0.01, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		await sal.finished
		victima.visible = false
	else:
		sonido.tocar("clic")
		await arma.clic().finished
		victima.alivio()
		_marcadores[perdedor.id].fijar_disparos(perdedor.revolver.disparos)
		hud.mensaje("Cámara vacía: %s se salvó." % perdedor.nombre, Color(0.6, 0.95, 1))
		await _pausa(1.5)
	await sala.bajar_arma(perdedor.id, 0.6).finished
	arma.ocultar_bandera()
	if bang:
		(sala.armas[perdedor.id] as Node3D).visible = false
		(sala.butacos[perdedor.id] as Node3D).visible = false
	else:
		victima.cerrar_ojos(false)
		victima.normal()
	sala.quitar_todas_las_cartas()
	_actualizar_marcadores()
	await _vista_normal(1.2).finished


# ---------------------------------------------------------------------------
#  Final
# ---------------------------------------------------------------------------

func _final() -> void:
	_terminada = true
	var g := partida.ganador
	hud.mensaje("¡%s se queda con la pizza!" % g.nombre, Color(1, 0.9, 0.4))
	(sala.personajes[g.id] as Personaje).festejar()
	sonido.tocar("fanfarria", -3.0)
	_propia_oculta = false
	_refrescar_visibles()
	_mover_camara(grafo_camara.posiciones["centro"], (sala.personajes[g.id] as Node3D).position + Vector3(0, 1.2, 0), 1.8)
	await _pausa(1.6)
	var extra := _registrar_resultado(g)
	_mostrar_celebracion(g, extra)


## En el clasificatorio, anota la partida en el Salon de la Fama (arbol AVL).
func _registrar_resultado(g: JugadorLiar) -> String:
	if Config.modo != Config.Modo.CLASIFICATORIO or Config.usuario == "" or _registrado:
		return ""
	_registrado = true
	var gano := (not g.es_bot) and g.nombre == Config.usuario
	salon.registrar_resultado(Config.usuario, gano)
	var puesto := salon.puesto(Config.usuario)
	return "%s Tu puesto en el Salón de la Fama: #%d" % ["¡Victoria registrada!" if gano else "Partida registrada.", puesto]


func _mostrar_celebracion(g: JugadorLiar, extra: String) -> void:
	hud.ocultar_juego()
	for m in _marcadores:
		(m as Node).queue_free()
	_marcadores.clear()
	camara.current = false
	sala.queue_free()
	_celebracion = Celebracion.new()
	add_child(_celebracion)
	_celebracion.construir(g.personaje, g.nombre)
	hud.mostrar_fin(g, extra)


func _ir_al_menu() -> void:
	_salida = true
	if Config.modo == Config.Modo.CLASIFICATORIO and not _terminada and not _registrado and Config.usuario != "":
		_registrado = true
		salon.registrar_resultado(Config.usuario, false)         # abandonar cuenta como partida sin victoria
	get_tree().change_scene_to_file("res://UI/menu.tscn")
