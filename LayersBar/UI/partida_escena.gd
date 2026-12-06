extends Node3D
## La partida en 3D: junta el motor (PartidaLiar) con la sala, los personajes, la
## camara (que viaja por el GrafoSala) y el HUD. El flujo de una ronda:
##   reparto -> turnos (humano con su mano / bot que piensa) -> acusacion ->
##   revelacion de cartas -> el ganador de la acusacion toma la pistola del perdedor,
##   gira el tambor (redoble y silencio) -> BANG o click -> reaccion -> nueva ronda.
## Al quedar uno en pie se muestra la pantalla del ganador con la pizza.

const ALTO_CAM := 1.55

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
var _tiembla := 0.0
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _acusacion := {}                  # lo que dicen las senales durante una acusacion
var _humanos := 0
var _terminada := false
var _registrado := false
var _salida := false
var _celebracion: Celebracion


func _ready() -> void:
	_rng.randomize()
	estilos.cargar()
	salon = SalonFama.new(Config.ruta_perfiles)
	_preparar_config_por_defecto()
	var jugadores := _crear_jugadores()
	partida = PartidaLiar.new(jugadores)
	partida.acusacion.connect(func(acusador, acusado) -> void: _acusacion["acusador"] = acusador; _acusacion["acusado"] = acusado)
	partida.revelacion.connect(func(cartas, mintio) -> void: _acusacion["cartas"] = cartas; _acusacion["mintio"] = mintio)
	partida.fase_cambiada.connect(func(f: int) -> void: hud.fijar_fase(f))
	var disenos: Array = []
	for j in jugadores:
		disenos.append(j.personaje)
	sala = Sala.new()
	add_child(sala)
	sala.construir(jugadores.size(), disenos)
	grafo_camara = GrafoSala.crear(jugadores.size(), Sala.RX * 0.5, Sala.RZ * 0.5, ALTO_CAM, Vector3(0, 4.6, 5.8))
	camara = Camera3D.new()
	camara.fov = 58
	add_child(camara)
	camara.current = true
	_cam_pos = grafo_camara.posiciones["centro"]
	_cam_mira = Vector3(0, 0.7, 0.2)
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

func _mirada_de(nodo: String) -> Vector3:
	if nodo.begins_with("silla_"):
		var i := int(nodo.substr(6))
		var p: Vector3 = (sala.personajes[i] as Node3D).position
		return p + Vector3(0, 1.62, 0)
	if nodo == "revolver":
		return Vector3(0, 0.5, 0)
	return Vector3(0, 0.7, 0.2)


## Lleva la camara a `nodo` pasando por los puntos intermedios del grafo.
func _ir_camara(nodo: String, seg: float = 1.4) -> void:
	var ruta: Array = grafo_camara.ruta(_nodo_cam, nodo)
	if ruta.size() < 2:
		_nodo_cam = nodo
		return
	var tramo := seg / float(ruta.size() - 1)
	for k in range(1, ruta.size()):
		var destino: String = ruta[k]
		var tw := create_tween().set_parallel(true)
		tw.tween_property(self, "_cam_pos", grafo_camara.posiciones[destino], tramo).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(self, "_cam_mira", _mirada_de(destino), tramo).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		await tw.finished
	_nodo_cam = nodo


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
			hud.actualizar_jugadores(j.id)
			_resaltar_turno(j.id)
			if j.es_bot:
				await _turno_bot(j)
			else:
				await _turno_humano(j)
			if _salida:
				return
			hud.actualizar_jugadores(-1)
			if partida.fase == GrafoEstados.Fase.DISPARO:
				await _resolver_acusacion()
	if not _salida:
		await _final()


func _inicio_de_ronda() -> void:
	hud.anunciar_ronda()
	hud.actualizar_jugadores()
	sala.quitar_todas_las_cartas()
	_ir_camara("centro", 1.2)
	hud.destello("RONDA %d" % partida.ronda, HudPartida.COL_TIPO[partida.tipo_mesa], 1.4)
	hud.mensaje("La mesa pide %s" % HudPartida.NOM_TIPO_PL[partida.tipo_mesa], HudPartida.COL_TIPO[partida.tipo_mesa].lightened(0.2))
	await _pausa(1.6)


func _resaltar_turno(id: int) -> void:
	for p in sala.personajes:
		(p as Personaje).resaltar(false)
	(sala.personajes[id] as Personaje).resaltar(true)


func _turno_bot(j: JugadorLiar) -> void:
	hud.mensaje("%s está pensando…" % j.nombre, Color(0.85, 0.85, 0.9))
	await _pausa(_rng.randf_range(0.9, 1.6))
	if _salida:
		return
	var d := partida.turno_bot()
	if not d["acusar"]:
		var n: int = (d["indices"] as Array).size()
		sala.poner_cartas(j.id, n)
		hud.mensaje("%s juega %d carta%s boca abajo: «son %s»" % [j.nombre, n, "" if n == 1 else "s", HudPartida.NOM_TIPO_PL[partida.tipo_mesa]], Color(0.9, 0.9, 1))
		await _pausa(1.1)


func _turno_humano(j: JugadorLiar) -> void:
	if Config.auto_humanos:                                   # solo pruebas: decide al azar
		await _pausa(0.2)
		_ejecutar_decision(j, _decision_al_azar(j))
		return
	if _humanos > 1:                                          # hay que pasar el dispositivo
		hud.pedir_relevo(j.nombre)
		await hud.pasado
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


## Acusacion -> revelacion -> pistola, redoble, disparo y reaccion.
func _resolver_acusacion() -> void:
	var acusador: JugadorLiar = _acusacion["acusador"]
	var acusado: JugadorLiar = _acusacion["acusado"]
	var mintio: bool = _acusacion["mintio"]
	var perdedor: JugadorLiar = partida.perdedor
	var tirador: JugadorLiar = partida.tirador
	var cartas: Array = _acusacion["cartas"]
	hud.fijar_fase(GrafoEstados.Fase.REVELACION)
	hud.mensaje("¡%s acusa a %s de mentiroso!" % [acusador.nombre, acusado.nombre], Color(1, 0.6, 0.45))
	(sala.personajes[acusado.id] as Personaje).susto()
	await _ir_camara("centro", 0.9)
	await _pausa(1.2)
	# Se voltean las cartas del acusado.
	var tipos: Array = []
	var nombres: Array = []
	for c in cartas:
		tipos.append((c as CartaLiar).tipo)
		nombres.append(CartaLiar.nombre((c as CartaLiar).tipo).to_upper())
	sala.revelar_cartas(acusado.id, tipos, nombres)
	if mintio:
		hud.destello("¡MINTIÓ!", Color(1, 0.35, 0.3), 1.8)
		hud.mensaje("Eran: %s. %s mintió y pierde." % [", ".join(nombres), acusado.nombre], Color(1, 0.55, 0.45))
	else:
		hud.destello("¡DECÍA LA VERDAD!", Color(0.45, 1, 0.5), 1.8)
		hud.mensaje("Eran: %s. %s decía la verdad: pierde %s." % [", ".join(nombres), acusado.nombre, acusador.nombre], Color(0.55, 1, 0.6))
	await _pausa(2.6)
	# El ganador toma la pistola del perdedor y le apunta.
	hud.fijar_fase(GrafoEstados.Fase.DISPARO)
	hud.mensaje("%s toma la pistola de %s…" % [tirador.nombre, perdedor.nombre], Color(1, 0.9, 0.5))
	_ir_camara("silla_%d" % perdedor.id, 1.5)
	var tw := sala.apuntar_a_cabeza(perdedor.id, tirador.id, 1.0)
	await tw.finished
	await _pausa(0.4)
	# Redoble: el tambor gira una vez por cada camara que queda, y luego silencio.
	var arma: Pistola = sala.armas[perdedor.id]
	var restantes: int = perdedor.revolver.restantes()
	hud.mensaje("%s le apunta a %s. Quedan %d cámara%s…" % [tirador.nombre, perdedor.nombre, restantes, "" if restantes == 1 else "s"], Color(1, 0.8, 0.4))
	for k in range(restantes):
		await arma.girar_tambor(1, 0.16).finished
		await _pausa(0.12)
	await _pausa(1.1)                                         # silencio antes del gatillo
	var bang := partida.disparar()                            # (esto ya reparte la siguiente ronda)
	var victima := sala.personajes[perdedor.id] as Personaje
	if bang:
		arma.mostrar_bandera()
		hud.destello("¡BANG!", Color(1, 0.85, 0.2), 1.3)
		_tiembla = 0.5
		victima.caer()
		hud.mensaje("¡%s queda fuera de la partida!" % perdedor.nombre, Color(1, 0.5, 0.4))
		await _pausa(1.8)
	else:
		await arma.clic().finished
		hud.destello("¡CLIC!", Color(0.7, 0.9, 1), 1.0)
		victima.alivio()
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
	hud.actualizar_jugadores()
	await _ir_camara("centro", 1.2)


# ---------------------------------------------------------------------------
#  Final
# ---------------------------------------------------------------------------

func _final() -> void:
	_terminada = true
	var g := partida.ganador
	hud.fijar_fase(GrafoEstados.Fase.FIN)
	hud.mensaje("¡%s se queda con la pizza!" % g.nombre, Color(1, 0.9, 0.4))
	hud.actualizar_jugadores()
	(sala.personajes[g.id] as Personaje).festejar()
	await _ir_camara("silla_%d" % g.id, 1.8)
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
