extends SceneTree
## Pruebas de la camara del escenario y de la columna de jugadores:
##   godot --headless --path . --script res://tests/test_camara.gd

var fallos := 0
var pruebas := 0


func _init() -> void:
	_run.call_deferred()


func check(c: bool, m: String) -> void:
	pruebas += 1
	if not c:
		fallos += 1
		print("FALLO: ", m)


func _mesa(humanos: int, bots: int) -> Node:
	Config.ruta_perfiles = "user://test_camara.json"
	Config.modo = Config.Modo.LIBRE
	Config.nombres = []
	for i in range(humanos):
		Config.nombres.append("H%d" % i)
	Config.bots = []
	for i in range(bots):
		Config.bots.append({"nombre": Config.nombre_bot(i), "nivel": 1, "estilo": "agresivo"})
	var m: Node = load("res://UI/mesa.tscn").instantiate()
	m.retardo_reparto = 0.0
	m.retardo_bot = 60.0 # que los bots no jueguen solos
	root.add_child(m)
	return m


func _run() -> void:
	root.size = Vector2i(1152, 648)
	_test_lugares()
	await _test_camara_suave()
	await _test_columna()
	await _test_eliminado()
	print("")
	print("Pruebas: %d, fallos: %d" % [pruebas, fallos])
	quit(1 if fallos > 0 else 0)


## Las funciones de "lugar" no producen saltos visibles: al cruzar la costura del
## giro, el asiento ya esta invisible.
func _test_lugares() -> void:
	var m: Node = _mesa(2, 0)
	await process_frame
	for n in range(2, 10):
		for paso in range(0, n * 20):
			var cam := paso * 0.05
			for k in range(n):
				m._cam = cam
				var s1: float = m._lugar(k, n)
				m._cam = cam + 0.05
				var s2: float = m._lugar(k, n)
				if absf(s2 - s1) > 0.5: # cruzo la costura: tiene que ser invisible
					check(m._alfa_lugar(s1, n) < 0.15 and m._alfa_lugar(s2, n) < 0.15, "n=%d: el salto de la costura es invisible (s %.2f -> %.2f)" % [n, s1, s2])
		# Con la camara quieta en un entero, el foco esta en 0 y se ven min(n,5) lugares
		m._cam = 3.0
		var visibles := 0
		var foco_ok := false
		for k in range(n):
			var s: float = m._lugar(k, n)
			if m._alfa_lugar(s, n) > 0.05:
				visibles += 1
			if k == 3 % n:
				foco_ok = absf(s) < 0.001 and m._alfa_lugar(s, n) > 0.99
		check(visibles == mini(n, 5), "n=%d: con la camara quieta se ven %d lugares (%d)" % [n, mini(n, 5), visibles])
		check(foco_ok, "n=%d: el foco esta en el lugar 0 y opaco" % n)
	m.queue_free()
	await process_frame


## Al cambiar el turno la camara se desliza sin saltos y termina en el nuevo foco.
func _test_camara_suave() -> void:
	var m: Node = _mesa(7, 0)
	for i in range(3):
		await process_frame
	await create_timer(0.7).timeout
	var n: int = m._vivos().size()
	check(m._foco == m.partida.jugador_actual(), "el foco es el jugador en turno")
	check(absf(m._envolver(float(m._vivos().find(m._foco)) - m._cam, n)) < 0.01, "la camara termino apuntando al foco")
	var anterior: Dictionary = {}
	var salto_max := 0.0
	var pasos := 0
	for turno in range(3):
		m._ejecutar(m.partida.accion_igualar())
		for f in range(40):
			await process_frame
			for a in m._asientos:
				var nodo: Control = a["nodo"]
				if not is_instance_valid(nodo) or not nodo.visible or nodo.modulate.a < 0.3:
					continue
				var c: Vector2 = nodo.position
				var j = a["jugador"]
				if anterior.has(j) and (anterior[j] as Vector2).distance_to(c) < 400.0:
					salto_max = maxf(salto_max, (anterior[j] as Vector2).distance_to(c))
				anterior[j] = c
				pasos += 1
		await create_timer(0.5).timeout
	check(pasos > 0 and salto_max < 120.0, "los asientos se mueven sin saltos (maximo %.0f px por cuadro)" % salto_max)
	check(m._foco == m.partida.jugador_actual(), "tras varios turnos el foco sigue al turno")
	check(absf(m._envolver(float(m._vivos().find(m._foco)) - m._cam, n)) < 0.01, "la camara termina en el foco tras varios turnos")
	m.queue_free()
	await process_frame


## Columna: reversos para los demas, cartas propias a la vista y retirados atenuados.
func _test_columna() -> void:
	var m: Node = _mesa(1, 3)
	for i in range(3):
		await process_frame
	var humano: Jugador = m.partida.jugadores[0]
	var bot: Jugador = m.partida.jugadores[1]
	check(m._cartas_boca_arriba(humano, humano, false), "con un solo humano sus cartas se ven siempre")
	check(not m._cartas_boca_arriba(bot, humano, false), "las del bot van boca abajo")
	check(m._cartas_boca_arriba(bot, humano, true), "al final de la mano se ven todas")
	check(m.col_jugadores.get_child_count() == 4, "una fila por jugador")
	var fila_bot: Control = m._filas[bot]
	check(fila_bot.get_child(0).get_child(0).get_child_count() == 2, "el bot tiene dos cartas en su fila")
	# Retirado: fila atenuada y sin cartas
	bot.en_mano = false
	m._actualizar()
	fila_bot = m._filas[bot]
	check(fila_bot.modulate.a < 0.9, "el retirado se ve atenuado")
	check(fila_bot.get_child(0).get_child(0).get_child_count() == 0, "el retirado ya no muestra cartas")
	check(m.col_jugadores.get_child_count() == 4, "el retirado sigue en la columna")
	m.queue_free()
	await process_frame
	# Varios humanos: solo se ven las cartas del que le toca y ya pulso "Ver mis cartas"
	var h: Node = _mesa(3, 0)
	for i in range(3):
		await process_frame
	var act: Jugador = h.partida.jugador_actual()
	var otro: Jugador = h.partida.jugadores[0] if h.partida.jugadores[0] != act else h.partida.jugadores[1]
	check(not h._cartas_boca_arriba(act, act, false), "hasta pulsar «Ver mis cartas» no se ven")
	h._on_ver_pressed()
	check(h._cartas_boca_arriba(act, act, false) and not h._cartas_boca_arriba(otro, act, false), "tras pulsarlo solo se ven las de quien le toca")
	h.queue_free()
	await process_frame


## Un jugador eliminado desaparece de la columna y del escenario, sin saltos.
func _test_eliminado() -> void:
	var m: Node = _mesa(1, 5)
	for i in range(3):
		await process_frame
	await create_timer(0.6).timeout
	var antes: int = m._vivos().size()
	var fuera: Jugador = m.partida.jugadores[4]
	fuera.en_partida = false
	m._actualizar()
	await process_frame
	check(m._vivos().size() == antes - 1 and m._cam_n == antes - 1, "la camara cuenta un jugador menos")
	check(m.col_jugadores.get_child_count() == antes - 1 and not m._filas.has(fuera), "sale de la columna")
	var asientos := 0
	for capa in [m.capa_atras, m.capa_asientos]:
		asientos += capa.get_child_count()
	check(asientos == antes - 1, "sale del escenario")
	m.queue_free()
	await process_frame
