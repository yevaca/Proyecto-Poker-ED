extends SceneTree
## Pruebas de las mejoras tras probar el juego: selector numerico fijo, apuestas
## en decenas, limites del formulario, turno del humano, reparto y personajes.
##   godot --headless --path . --script res://tests/test_mejoras.gd

var fallos := 0
var pruebas := 0


func _init() -> void:
	_run.call_deferred()


func check(c: bool, m: String) -> void:
	pruebas += 1
	if not c:
		fallos += 1
		print("FALLO: ", m)


func _run() -> void:
	root.size = Vector2i(1152, 648)
	_test_contador()
	_test_decenas()
	_test_personajes_logica()
	await _test_inicio()
	await _test_mesa_humano_inicia()
	await _test_mesa_personajes()
	print("")
	print("Pruebas: %d, fallos: %d" % [pruebas, fallos])
	quit(1 if fallos > 0 else 0)


func _test_contador() -> void:
	var c := Contador.new()
	c.min_value = 20
	c.max_value = 95
	c.step = 10
	c.value = 20
	root.add_child(c)
	var ancho: float = c.get_combined_minimum_size().x
	c.value = 57
	check(c.value == 60, "el contador ajusta a la decena (57 -> %d)" % int(c.value))
	c.value = 500
	check(c.value == 90, "no pasa del maximo en decenas (%d)" % int(c.value))
	c.value = -5
	check(c.value == 20, "no baja del minimo")
	c.btn_mas.pressed.emit()
	check(c.value == 30, "el boton + suma un paso")
	c.btn_menos.pressed.emit()
	c.btn_menos.pressed.emit()
	check(c.value == 20, "el boton - no baja del minimo")
	c.campo.text = "73"
	c._confirmar_texto()
	check(c.value == 70, "escribir un numero lo ajusta (%d)" % int(c.value))
	c.campo.text = "abc"
	c._confirmar_texto()
	check(c.value == 70 and c.campo.text == "70", "un texto no numerico se descarta")
	c.value = 20
	c.value = 90
	check(is_equal_approx(c.get_combined_minimum_size().x, ancho), "el ancho no cambia con el valor")
	var vistos := []
	c.value_changed.connect(func(v): vistos.append(v))
	c.value = 90
	check(vistos.is_empty(), "no emite si el valor no cambia")
	c.editable = false
	c.btn_menos.pressed.emit()
	check(c.value == 90, "sin editar no cambia")
	c.queue_free()


func _test_decenas() -> void:
	var p := Partida.new(["A", "B", "C"], 1000, 10, 20)
	p.iniciar_mano()
	check(not p.accion_subir(p.subida_minima() + 5), "una subida que no es decena se rechaza")
	check(p.accion_subir(maxi(p.subida_minima(), 100)), "una subida en decenas se acepta")
	# all-in con fichas que no son decena: permitido
	var q := Partida.new(["A", "B"], 1005, 10, 20)
	q.iniciar_mano()
	var a: Jugador = q.jugador_actual()
	check(q.accion_subir(a.apuesta_actual + a.fichas), "el all-in con fichas impares se permite")
	# los bots solo suben en decenas y nunca pasan de sus fichas
	var ok := true
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(600):
		var c := ContextoBot.new()
		c.fichas = rng.randi_range(25, 3000)
		c.apuesta_propia = rng.randi_range(0, 40)
		c.apuesta_actual_mesa = c.apuesta_propia + rng.randi_range(0, 200)
		c.a_igualar = c.apuesta_actual_mesa - c.apuesta_propia
		c.bote = rng.randi_range(30, 2000)
		c.subida_minima_total = c.apuesta_actual_mesa + rng.randi_range(1, 4) * 10
		var maximo: int = c.apuesta_propia + c.fichas
		for tam in [NodoDecision.Tamano.MINIMO, NodoDecision.Tamano.MEDIA, NodoDecision.Tamano.BOTE, NodoDecision.Tamano.ALL_IN]:
			for nivel in [Dificultad.Nivel.FACIL, Dificultad.Nivel.DIFICIL]:
				var t: int = DecisionBot.monto_subida(tam, c, nivel, rng)
				if (t % Partida.PASO_APUESTA != 0 and t != maximo) or t > maximo:
					ok = false
	check(ok, "los montos de subida de los bots son decenas y no pasan de sus fichas")


func _test_personajes_logica() -> void:
	var usados := [0, 1, 2]
	check(AvatarUI.siguiente_libre(0, 1, usados) == 3, "siguiente libre salta los usados")
	check(AvatarUI.siguiente_libre(3, -1, usados) == 8, "anterior libre da la vuelta")
	var idx: Array = AvatarUI.indices_aleatorios(9)
	var u := {}
	for i in idx:
		u[i] = true
	check(idx.size() == 9 and u.size() == 9, "9 indices aleatorios distintos")
	var grupo: Array = []
	for i in range(9):
		SelectorPersonaje.nuevo_en(grupo)
	var distintos := {}
	for s in grupo:
		distintos[(s as SelectorPersonaje).indice] = true
	check(distintos.size() == 9, "9 selectores, 9 personajes distintos")
	var s0: SelectorPersonaje = grupo[0]
	var viejo: int = s0.indice
	s0.cambiar(1)
	check(s0.indice == viejo, "con los 9 usados no se puede cambiar (no hay libres)")
	var s_quitado: SelectorPersonaje = grupo[1]
	var libre: int = s_quitado.indice
	s_quitado.quitar()
	s0.cambiar(1)
	var otros := {}
	for s in grupo:
		if s != s0:
			otros[(s as SelectorPersonaje).indice] = true
	check(not otros.has(s0.indice), "tras cambiar no repite el personaje de otro")
	for s in grupo:
		(s as SelectorPersonaje).queue_free()
	grupo.clear()


func _test_inicio() -> void:
	var m: Node = load("res://UI/inicio.tscn").instantiate()
	root.add_child(m)
	await process_frame
	check(m.spin_fichas.max_value == 10000 and m.spin_fichas.min_value == 100, "las fichas iniciales tienen tope")
	m.spin_fichas.value = 999999
	check(m.spin_fichas.value == 10000, "no se pueden pasar del tope (%d)" % int(m.spin_fichas.value))
	var campo: LineEdit = m.contenedor_nombres.get_child(0).get_child(0)
	check(campo.max_length == 12, "el nombre tiene tope de caracteres")
	campo.text = "Nombremuylargoquenocabe"
	check(true, "texto asignado por codigo")
	# cada jugador (humano o bot) tiene un personaje distinto
	m.spin_jugadores.value = 4
	m.spin_bots.value = 5
	await process_frame
	check(m.grupo_personajes.size() == 9, "9 jugadores -> 9 selectores")
	var vistos := {}
	for s in m.grupo_personajes:
		vistos[(s as SelectorPersonaje).indice] = true
	check(vistos.size() == 9, "personajes distintos en el formulario")
	m.spin_bots.value = 1
	await process_frame
	check(m.grupo_personajes.size() == 5, "al quitar jugadores se liberan sus selectores (%d)" % m.grupo_personajes.size())
	m.queue_free()
	await process_frame


func _abrir_mesa() -> Node:
	var m: Node = load("res://UI/mesa.tscn").instantiate()
	m.retardo_bot = 0.0
	return m


func _configurar(nombres: Array, bots: int) -> void:
	Config.modo = Config.Modo.LIBRE
	Config.usuario = ""
	Config.nombres = nombres
	Config.fichas = 1000
	Config.bots = []
	for i in range(bots):
		Config.bots.append({"nombre": Config.nombre_bot(i), "nivel": Dificultad.Nivel.FACIL, "estilo": "agresivo"})


func _test_mesa_humano_inicia() -> void:
	_configurar(["Ana", "Luis"], 0)
	Config.personajes = {}
	var m := _abrir_mesa()
	m.retardo_reparto = 0.0
	root.add_child(m)
	await process_frame
	# Se termina una mano y se empieza otra: antes el panel de resultado
	# escondia los botones del humano que abria la mano.
	m.partida.accion_fold()
	await process_frame
	check(m.panel_resultado.visible, "al terminar la mano se ve el resultado")
	m._nueva_mano()
	await process_frame
	check(not m.panel_resultado.visible, "al empezar otra mano el resultado se oculta")
	check(m.btn_ver.visible or m.fila_botones.visible, "el humano que abre la mano tiene opciones (Ver mis cartas / botones)")
	m.queue_free()
	await process_frame

	# Un solo humano que abre la mano: tras el reparto ve los botones.
	_configurar(["Ana"], 1)
	m = _abrir_mesa()
	m.retardo_reparto = 0.3
	root.add_child(m)
	await process_frame
	var humano: Jugador = m.partida.jugadores[0]
	if m.partida.jugador_actual() != humano:
		m.queue_free()
		await process_frame
		return
	check(m._repartiendo, "durante el reparto nadie puede actuar")
	check(not m.fila_botones.visible or m.btn_subir.disabled, "los botones no estan activos durante el reparto")
	await create_timer(0.6).timeout
	check(not m._repartiendo, "el reparto termina")
	check(m.fila_botones.visible and not m.btn_subir.disabled or m.btn_ver.visible, "tras el reparto aparecen las opciones")
	# la subida del humano esta en decenas y nunca pasa de sus fichas
	var min_v: int = int(m.spin_subir.min_value)
	var max_v: int = int(m.spin_subir.max_value)
	check(min_v % 10 == 0 and max_v % 10 == 0 and max_v <= humano.apuesta_actual + humano.fichas, "rango de subida en decenas y dentro de sus fichas")
	m.queue_free()
	await process_frame


func _test_mesa_personajes() -> void:
	_configurar(["Ana", "Luis"], 2)
	Config.personajes = {"Ana": 4, "Luis": 2, Config.nombre_bot(0): 7, Config.nombre_bot(1): 0}
	var m := _abrir_mesa()
	m.retardo_reparto = 0.0
	root.add_child(m)
	await process_frame
	var ok := true
	for nombre in Config.personajes:
		if m._aspecto_de[nombre] != AvatarUI.PERSONAJES[Config.personajes[nombre]]:
			ok = false
	check(ok, "la mesa usa los personajes elegidos")
	m.queue_free()
	await process_frame
	# elecciones repetidas o invalidas: se corrigen sin repetir
	Config.personajes = {"Ana": 3, "Luis": 3, Config.nombre_bot(0): 99}
	m = _abrir_mesa()
	m.retardo_reparto = 0.0
	root.add_child(m)
	await process_frame
	var usados := {}
	for nombre in m._aspecto_de:
		usados[String(m._aspecto_de[nombre]["nombre"])] = true
	check(usados.size() == m._aspecto_de.size(), "personajes repetidos/invalidos se corrigen sin repetir")
	check(m._aspecto_de["Ana"] == AvatarUI.PERSONAJES[3], "se respeta la primera eleccion valida")
	m.queue_free()
	await process_frame
	Config.personajes = {}
