extends SceneTree
## Prueba de integracion: abre la mesa en modo clasificatorio y en modo libre,
## deja que los bots jueguen solos y comprueba que todo se registra bien.
##   godot --headless --path . --script res://tests/test_ui_modos.gd

const RUTA := "user://test_ui_perfiles.json"

var fallos := 0
var pruebas := 0


func _init() -> void:
	_run.call_deferred()


func check(c: bool, m: String) -> void:
	pruebas += 1
	if not c:
		fallos += 1
		print("FALLO: ", m)


func _borrar() -> void:
	if FileAccess.file_exists(RUTA):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))


func _run() -> void:
	_borrar()
	Config.ruta_perfiles = RUTA
	await _test_clasificatorio_humano_pierde()
	await _test_clasificatorio_abandono()
	await _test_libre_varios_humanos()
	_borrar()
	print("")
	print("Pruebas: %d, fallos: %d" % [pruebas, fallos])
	quit(1 if fallos > 0 else 0)


func _abrir_mesa() -> Node:
	var m: Node = load("res://UI/mesa.tscn").instantiate()
	m.retardo_reparto = 0.0
	m.retardo_bot = 0.0
	root.add_child(m)
	return m


func _configurar_clasificatorio(usuario: String) -> void:
	Config.modo = Config.Modo.CLASIFICATORIO
	Config.usuario = usuario
	Config.nombres = [usuario]
	Config.fichas = 1000
	Config.bots = []
	for i in range(4):
		Config.bots.append({"nombre": Config.nombre_bot(i), "nivel": Dificultad.Nivel.DIFICIL,
				"estilo": GestorEstilos.nombres_predefinidos()[i % 3]})


## Avanza cuadros hasta que `cond` sea verdadera o se acaben los intentos.
func _hasta(cond: Callable, max_cuadros: int = 6000) -> bool:
	for i in range(max_cuadros):
		if cond.call():
			return true
		await process_frame
	return cond.call()


func _test_clasificatorio_humano_pierde() -> void:
	var s := SalonFama.new(RUTA)
	s.perfiles.registrar("jugador1", "clave1")
	s.perfiles.guardar(RUTA)
	_configurar_clasificatorio("jugador1")
	var m := _abrir_mesa()
	await process_frame
	check(m.partida.jugadores.size() == 5, "clasificatorio: 1 humano + 4 bots")
	var bots := 0
	for j in m.partida.jugadores:
		if j.es_bot:
			bots += 1
			check((j.bot as Bot).nivel == Dificultad.Nivel.DIFICIL, "los bots son dificiles")
	check(bots == 4, "hay 4 bots")
	# El humano siempre va all-in: la partida termina rapido (gane o pierda).
	var humano: Jugador = m.partida.jugadores[0]
	var terminado := await _hasta(func():
		if m._partida_terminada():
			return true
		if m.partida.jugador_actual() == humano:
			m.partida.accion_all_in()
		if m.partida.fase == Partida.Fase.FIN_MANO and not m._partida_terminada():
			m._nueva_mano()
		return false)
	check(terminado, "el clasificatorio termina")
	var gano: bool = m.partida.hay_ganador_partida() and m.partida.ganador_partida() == humano
	await process_frame
	check(m._resultado_registrado, "se registro el resultado")
	var s2 := SalonFama.new(RUTA)
	var d := s2.perfiles.obtener("jugador1")
	check(d["partidas"] == 1 and d["victorias"] == (1 if gano else 0), "1 partida, victoria solo si gano (gano=%s)" % str(gano))
	check(s2.puesto("jugador1") == 1, "es el unico del salon: puesto 1")
	check(m.lbl_res_texto.text.contains("puesto #1"), "el panel muestra el puesto")
	m.queue_free()
	await process_frame


func _test_clasificatorio_abandono() -> void:
	_configurar_clasificatorio("jugador1")
	var m := _abrir_mesa()
	await process_frame
	var antes: int = SalonFama.new(RUTA).perfiles.obtener("jugador1")["victorias"]
	m._registrar_clasificatorio(false)
	var d := SalonFama.new(RUTA).perfiles.obtener("jugador1")
	check(d["partidas"] == 2 and d["victorias"] == antes, "abandonar suma partida sin victoria")
	m._registrar_clasificatorio(false)
	check(SalonFama.new(RUTA).perfiles.obtener("jugador1")["partidas"] == 2, "no se registra dos veces")
	m.queue_free()
	await process_frame


func _test_libre_varios_humanos() -> void:
	Config.modo = Config.Modo.LIBRE
	Config.usuario = ""
	Config.nombres = ["Ana", "Luis"]
	Config.fichas = 1000
	Config.bots = [
		{"nombre": "Bot Alfa", "nivel": Dificultad.Nivel.FACIL, "estilo": "agresivo"},
		{"nombre": "Bot Bravo", "nivel": Dificultad.Nivel.INTERMEDIO, "estilo": "faroleador"},
	]
	var m := _abrir_mesa()
	await process_frame
	check(m.partida.jugadores.size() == 4 and m._humanos == 2, "libre: 2 humanos + 2 bots")
	check(m.salon == null, "el modo libre no toca el Salon de la Fama")
	# Los humanos igualan siempre; se juegan unas manos.
	var cont := [0] # los lambdas copian las variables simples: se usa un arreglo
	await _hasta(func():
		var j: Jugador = m.partida.jugador_actual()
		if j != null and not j.es_bot:
			if m.partida.puede_hacer_check(j):
				m.partida.accion_igualar()
			else:
				m.partida.accion_fold()
		if m.partida.fase == Partida.Fase.FIN_MANO:
			cont[0] += 1
			if m._partida_terminada() or cont[0] >= 4:
				return true
			m._nueva_mano()
		return false)
	var manos: int = cont[0]
	check(manos >= 1, "se jugaron manos con bots y humanos (%d)" % manos)
	var suma := 0
	for j in m.partida.jugadores:
		suma += j.fichas
	check(suma + m.partida.bote.total == 4000, "fichas conservadas")
	check(not FileAccess.file_exists(RUTA) or SalonFama.new(RUTA).perfiles.obtener("Ana").is_empty(), "libre no crea perfiles")
	m.queue_free()
	await process_frame
