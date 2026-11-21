extends SceneTree
## Menu principal UNAL-In: fondo cinematografico en 3D, titulo a la izquierda y opciones.
##   godot --headless --path . --script res://tests/test_menu.gd

var fallos := 0
var pruebas := 0


func _init() -> void:
	_run.call_deferred()


func check(c: bool, m: String) -> void:
	pruebas += 1
	if not c:
		fallos += 1
		print("FALLO: ", m)


func _textos(nodo: Node, clase: String) -> Array:
	return nodo.find_children("*", clase, true, false).map(func(n): return n.text)


func _run() -> void:
	root.size = Vector2i(1152, 648)
	check(ProjectSettings.get_setting("application/config/name") == "UNAL-In", "el juego se llama UNAL-In")
	check(Fuentes.normal() != null and Fuentes.negrita() != null and Fuentes.titulo() != null, "las tipografias se cargan")
	var m: Node = load("res://UI/menu_modos.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	# Titulo y opciones, en este orden
	var titulos: Array = _textos(m.pantalla, "Label")
	check(titulos.has("UNAL") and titulos.has("-In"), "el titulo es UNAL-In")
	var opciones: Array = _textos(m.pantalla, "Button")
	check(opciones == ["Modo libre", "Modo clasificatorio", "Salón de la Fama", "Estilos de juego", "Salir"], "opciones del menu: %s" % str(opciones))
	# Titulo pegado a la izquierda, junto a las opciones
	var lbl_unal: Label = m.pantalla.find_children("*", "Label", true, false).filter(func(l): return l.text == "UNAL")[0]
	var btn_libre: Button = m.pantalla.find_children("*", "Button", true, false)[0]
	check(lbl_unal.global_position.x < 120.0 and btn_libre.global_position.x < 120.0, "titulo y opciones estan a la izquierda")
	check(lbl_unal.global_position.y < btn_libre.global_position.y, "el titulo esta encima de las opciones")
	check(lbl_unal.get_theme_font_size("font_size") >= 80, "el titulo es grande")
	# Fondo 3D: hay camara, mesa y se mueve
	var f: FondoMenu3D = m.fondo3d
	check(f.camara != null and f.camara.current, "hay camara 3D")
	check(f.vp.find_children("*", "MeshInstance3D", true, false).size() > 100, "la mesa tiene fichas, cartas y riel")
	check(f.vp.find_children("*", "SpotLight3D", true, false).size() == 1, "hay un foco sobre la mesa")
	var p0: Vector3 = f.camara.position
	f.t_plano = 3.0
	f._poner_camara(3.0 / float(FondoMenu3D.PLANOS[0]["dur"]))
	var p1: Vector3 = f.camara.position
	check(not p0.is_equal_approx(p1), "la camara se mueve dentro del plano")
	# Cambia de plano al terminar el actual y avisa
	var avisos := []
	f.plano_cambiado.connect(func(i): avisos.append(i))
	f.t_plano = float(FondoMenu3D.PLANOS[f.plano]["dur"]) + 0.1
	f._process(0.0)
	check(avisos == [1] and f.plano == 1, "al terminar el plano pasa al siguiente")
	# Fundido a negro al inicio de cada plano y transparente en el medio
	f.t_plano = 0.0
	f._process(0.0)
	check(f.cortina.color.a > 0.9, "el plano empieza con fundido a negro")
	f.t_plano = float(FondoMenu3D.PLANOS[f.plano]["dur"]) * 0.5
	f._process(0.0)
	check(f.cortina.color.a < 0.01, "en medio del plano no hay fundido")
	# Todos los planos tienen datos validos
	for p in FondoMenu3D.PLANOS:
		check(float(p["dur"]) >= 8.0 and p.has("mira_desde") and (p.has("desde") or p.has("orbita")), "plano %s bien definido" % p["nombre"])
	# Pantalla secundaria (login) con el fondo oscurecido
	m._mostrar_login()
	await process_frame
	check(m.velo_total.visible and not m.velo_lateral.visible, "en las pantallas secundarias el fondo se oscurece")
	check(_textos(m.pantalla, "Button").has("Iniciar sesión y jugar"), "el login sigue funcionando")
	m._mostrar_principal()
	await process_frame
	check(m.velo_lateral.visible and not m.velo_total.visible, "vuelve el menu principal")
	check(_textos(m.pantalla, "Button").size() == 5, "no se duplican las opciones al volver")
	m.queue_free()
	await process_frame
	print("")
	print("Pruebas: %d, fallos: %d" % [pruebas, fallos])
	quit(1 if fallos > 0 else 0)
