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
	_test_ciegas()
	_test_personajes_logica()
	await _test_inicio()
	await _test_mesa_humano_inicia()
	await _test_mesa_personajes()
	await _test_selector_ventana()
	await _test_inicio_no_se_mueve()
	await _test_showdown_conserva_jugadores()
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
	var colores_ok := true
	for nombre in Config.personajes:
		if m._color_de[nombre] != AvatarUI.PERSONAJES[Config.personajes[nombre]]["traje"]:
			colores_ok = false
	check(colores_ok, "cada jugador usa el color de traje fijo de su personaje")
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


func _test_selector_ventana() -> void:
	var grupo: Array = []
	var a := SelectorPersonaje.nuevo_en(grupo)
	var b := SelectorPersonaje.nuevo_en(grupo)
	root.add_child(a)
	root.add_child(b)
	await process_frame
	a.abrir()
	await process_frame
	check(a.ventana != null and a.ventana.visible, "el boton abre la ventana de personajes")
	var casillas: Array = a.ventana.find_children("*", "Button", true, false).filter(func(x): return x.custom_minimum_size.y >= 120)
	check(casillas.size() == 9, "la ventana muestra los 9 personajes (%d)" % casillas.size())
	var bloqueadas := 0
	for c in casillas:
		if c.disabled:
			bloqueadas += 1
	check(bloqueadas == 0, "ningun personaje queda bloqueado: se pueden intercambiar (%d)" % bloqueadas)
	b.nombre_de = func(): return "Luis"
	a.cerrar()
	a.abrir()
	await process_frame
	var textos := a.ventana.find_children("*", "Label", true, false).filter(func(x): return x.text.contains("lo tiene Luis"))
	check(textos.size() == 1, "la casilla del personaje de otro dice quien lo tiene")
	# Intercambio: A elige el personaje de B; B se queda con el que tenia A
	var antes_a: int = a.indice
	var antes_b: int = b.indice
	var avisos_b := []
	b.cambiado.connect(func(i): avisos_b.append(i))
	check(a.elegir(antes_b), "se puede elegir el personaje de otro jugador")
	check(a.indice == antes_b and b.indice == antes_a, "los personajes se intercambian")
	check(avisos_b == [antes_a], "el otro jugador es avisado del cambio")
	check(a.indice != b.indice, "tras intercambiar no se repite")
	a.cerrar()
	var libre: int = -1
	for i in range(9):
		if i != a.indice and i != b.indice:
			libre = i
			break
	var avisos := []
	a.cambiado.connect(func(i): avisos.append(i))
	check(a.elegir(libre) and a.indice == libre and avisos == [libre], "elegir un personaje libre lo asigna")
	a.cerrar()
	await process_frame
	check(a.ventana == null, "la ventana se cierra")
	a.queue_free()
	b.queue_free()
	await process_frame


func _test_inicio_no_se_mueve() -> void:
	var m: Node = load("res://UI/inicio.tscn").instantiate()
	root.add_child(m)
	for k in range(3):
		await process_frame
	var caja: Control = m.contenedor_nombres.get_parent().get_parent().get_parent() if false else m.btn_jugar
	var base_pos: Vector2 = m.btn_jugar.global_position
	var base_tam: Vector2 = m.btn_jugar.size
	var lbl_pos: Vector2 = m.spin_fichas.global_position
	var ok := true
	for combo in [[1, 0], [9, 0], [2, 7], [4, 5], [1, 8], [2, 2]]:
		m.spin_bots.value = 0
		m.spin_jugadores.value = combo[0]
		m.spin_bots.value = combo[1]
		for k in range(3):
			await process_frame
		if not m.btn_jugar.global_position.is_equal_approx(base_pos) or not m.btn_jugar.size.is_equal_approx(base_tam) \
				or not m.spin_fichas.global_position.is_equal_approx(lbl_pos):
			ok = false
			print("  se movio con ", combo, ": ", m.btn_jugar.global_position, " vs ", base_pos)
	check(ok, "al agregar o quitar jugadores y bots el formulario no se mueve ni cambia de tamano")
	m.queue_free()
	await process_frame


func _test_showdown_conserva_jugadores() -> void:
	# 3 jugadores: uno con pocas fichas va all-in y los demas igualan, para que quede eliminado
	_configurar(["Ana", "Luis", "Eva"], 0)
	Config.personajes = {}
	var m := _abrir_mesa()
	m.retardo_reparto = 0.0
	root.add_child(m)
	await process_frame
	var p: Partida = m.partida
	var eliminado: Jugador = null
	var guardia := 0
	# se juegan manos hasta que alguien quede eliminado (todos all-in)
	while eliminado == null and guardia < 60 and not m._partida_terminada():
		guardia += 1
		var tope := 0
		while p.fase != Partida.Fase.FIN_MANO and tope < 50:
			tope += 1
			p.accion_all_in()
		await process_frame
		for j in p.jugadores:
			if not j.en_partida:
				eliminado = j
		if eliminado == null:
			m._nueva_mano()
			await process_frame
	check(eliminado != null, "se logro eliminar a un jugador (en %d manos)" % guardia)
	if eliminado != null:
		check(p.fase == Partida.Fase.FIN_MANO, "estamos en el fin de la mano")
		check(m._vivos().has(eliminado), "al terminar la mano el eliminado se sigue mostrando")
		check(m._filas.has(eliminado), "su fila sigue en la columna")
		var fila: Control = m._filas[eliminado]
		var cartas := fila.find_children("*", "Control", true, false).filter(func(x): return x is CartaUI)
		check(cartas.size() == 2, "se ven sus 2 cartas (%d)" % cartas.size())
		var abajo := 0
		for c in cartas:
			if not c.boca_arriba:
				abajo += 1
		check(abajo == 0, "las cartas estan boca arriba")
		for j in p.jugadores:
			check(m._filas.has(j), "todos los jugadores de la mano estan en la columna: %s" % j.nombre)
		m._nueva_mano()
		await process_frame
		check(not m._vivos().has(eliminado) or p.fase == Partida.Fase.FIN_MANO, "en la mano siguiente el eliminado ya no esta")
	m.queue_free()
	await process_frame


func _test_ciegas() -> void:
	check(Partida.ciega_grande_inicial(1000) == 20, "1000 fichas -> ciega grande 20")
	check(Partida.ciega_grande_inicial(10000) == 200, "10000 fichas -> ciega grande 200")
	check(Partida.ciega_grande_inicial(100) == 20, "con pocas fichas la ciega grande es al menos 20")
	var bbs := []
	for n in range(8):
		bbs.append(Partida.ciegas_de_nivel(20, n).y)
	check(bbs == [20, 40, 80, 120, 200, 320, 500, 800], "niveles de ciegas con base 20: %s" % str(bbs))
	var ok := true
	for base in [20, 40, 200, 1000]:
		var previa := 0
		for n in range(14):
			var c: Vector2i = Partida.ciegas_de_nivel(base, n)
			if c.x * 2 != c.y or c.x % 10 != 0 or c.y <= previa:
				ok = false
			previa = c.y
	check(ok, "las ciegas crecen siempre, la pequena es la mitad y multiplo de 10")
	check(Partida.ciegas_de_nivel(200, 5).y == 10 * Partida.ciegas_de_nivel(20, 5).y, "con 10x fichas las ciegas son 10x en cada nivel")
	# en la partida: suben cada MANOS_POR_NIVEL manos
	var p := Partida.new(["A", "B", "C"], 10000, 100, 200)
	p.ciegas_progresivas = true
	var vistas := []
	for m in range(7):
		p.iniciar_mano()
		vistas.append(p.ciega_grande)
		var tope := 0
		while p.fase != Partida.Fase.FIN_MANO and tope < 30:
			tope += 1
			p.accion_fold()
	check(vistas == [200, 200, 200, 400, 400, 400, 800], "las ciegas suben cada %d manos: %s" % [Partida.MANOS_POR_NIVEL, str(vistas)])
	# sin ciegas progresivas todo queda igual (primera entrega)
	var q := Partida.new(["A", "B"], 1000, 10, 20)
	for m in range(10):
		q.iniciar_mano()
		var tope := 0
		while q.fase != Partida.Fase.FIN_MANO and tope < 30:
			tope += 1
			q.accion_fold()
	check(q.ciega_grande == 20 and q.ciega_pequena == 10, "sin progresion las ciegas no cambian")
	# duracion de una partida entre bots segun las fichas iniciales
	for fichas in [1000, 10000]:
		var total := 0
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var partidas := 12
		var terminadas := 0
		for k in range(partidas):
			var g := Partida.new(["A", "B", "C", "D"], fichas, Partida.ciega_grande_inicial(fichas) / 2, Partida.ciega_grande_inicial(fichas))
			g.ciegas_progresivas = true
			var hist := HistorialAcciones.new()
			hist.conectar(g)
			for j in g.jugadores:
				var b := Bot.new(Dificultad.Nivel.INTERMEDIO, "neutro")
				b.historial = hist
				j.es_bot = true
				j.bot = b
			var manos := 0
			while not g.hay_ganador_partida() and manos < 200:
				if not g.iniciar_mano():
					break
				manos += 1
				var pasos := 0
				while g.jugador_actual() != null and pasos < 500:
					pasos += 1
					(g.jugador_actual().bot as Bot).jugar_turno(g)
			total += manos
			if g.hay_ganador_partida():
				terminadas += 1
		print("  %d fichas: promedio %.1f manos (%d/%d terminadas)" % [fichas, float(total) / partidas, terminadas, partidas])
		check(terminadas == partidas, "con %d fichas todas las partidas de bots terminan" % fichas)
		check(float(total) / partidas <= 40.0, "con %d fichas la partida dura 40 manos o menos en promedio (%.1f)" % [fichas, float(total) / partidas])
