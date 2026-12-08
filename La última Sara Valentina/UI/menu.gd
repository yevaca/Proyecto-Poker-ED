extends Node3D
## Menu principal de "La última Sara Valentina". De fondo, el escenario real del juego
## visto en camara lenta (nunca aparecen los personajes). Opciones: Modo libre, Modo
## clasificatorio (usuario y clave), Salón de la Fama y Salir. "Cómo se juega" va de primero.

const CANT_BOTS_CLASIFICATORIO := 4
const SEG_PLANO := 11.0          # duracion de cada plano de la camara
const SEG_FUNDIDO := 0.9

## Planos del recorrido: [pos_ini, pos_fin, mira_ini, mira_fin].
const PLANOS: Array = [
	[Vector3(-1.0, 2.0, 6.0), Vector3(-4.0, 2.1, 4.0), Vector3(-8.0, 1.5, 2.0), Vector3(-7.7, 1.7, 2.1)],     # el puesto de pizza
	[Vector3(-1.0, 2.4, 7.0), Vector3(-9.0, 3.6, 10.0), Vector3(-22.0, 4.0, 11.0), Vector3(-22.0, 4.2, 11.0)],  # el puente peatonal
	[Vector3(-4.0, 2.4, 7.5), Vector3(1.5, 2.8, 9.5), Vector3(11.0, 3.5, 0.0), Vector3(12.0, 3.6, 0.0)],        # el edificio de murales
	[Vector3(22.0, 2.2, 11.0), Vector3(26.0, 2.5, 7.0), Vector3(28.0, 3.0, -18.0), Vector3(31.0, 3.0, -18.0)],    # la reja y la porteria
	[Vector3(8.0, 2.2, 12.5), Vector3(-4.0, 2.4, 12.8), Vector3(6.0, 3.5, 26.0), Vector3(-4.0, 3.5, 26.0)],     # la avenida
	[Vector3(0.0, 3.4, 5.6), Vector3(3.0, 2.6, 4.2), Vector3(0.0, 0.5, 0.0), Vector3(0.0, 0.6, 0.0)],           # los butacos vacios y la pizza
	[Vector3(0.0, 15.0, 30.0), Vector3(6.0, 12.0, 24.0), Vector3(0.0, 0.0, 2.0), Vector3(0.0, 0.0, 2.0)],       # vista aerea
]

var salon: SalonFama
var estilos := GestorEstilos.new()
var sala: Sala
var camara: Camera3D
var ui: Control
var fundido: ColorRect
var velo_lateral: TextureRect
var velo_total: ColorRect
var pantalla: Control
var ayuda: AyudaUI
var _plano := 0
var _t_plano := 0.0
var _lbl_msg: Label
var _campo_usuario: LineEdit
var _campo_clave: LineEdit
# configuracion del modo libre
var _cont_humanos: Contador
var _cont_bots: Contador
var _opt_nivel: OptionButton
var _campos_nombres: VBoxContainer
var _info_total: Label


func _ready() -> void:
	salon = SalonFama.new(Config.ruta_perfiles)
	estilos.cargar()
	Sonido.obtener(get_tree())                               # musica de fondo (se puede quitar abajo)
	_crear_escenario()
	_crear_ui()
	_mostrar_principal()


# ---------------------------------------------------------------------------
#  Fondo 3D (sin personajes) y camara cinematografica
# ---------------------------------------------------------------------------

func _crear_escenario() -> void:
	if OS.get_environment("UNALIN_SIN_3D") != "":
		return
	sala = Sala.new()
	add_child(sala)
	sala.construir(Config.MAX_JUGADORES, [], false)
	camara = Camera3D.new()
	camara.fov = 62
	camara.current = true
	add_child(camara)
	_poner_camara(0.0)


func _process(dt: float) -> void:
	if camara == null:
		return
	_t_plano += dt
	if _t_plano >= SEG_PLANO:
		_t_plano = 0.0
		_plano = (_plano + 1) % PLANOS.size()
	_poner_camara(_t_plano / SEG_PLANO)
	# Funde a negro al cambiar de plano.
	var a := 0.0
	if _t_plano < SEG_FUNDIDO * 0.5:
		a = 1.0 - _t_plano / (SEG_FUNDIDO * 0.5)
	elif _t_plano > SEG_PLANO - SEG_FUNDIDO * 0.5:
		a = (_t_plano - (SEG_PLANO - SEG_FUNDIDO * 0.5)) / (SEG_FUNDIDO * 0.5)
	fundido.color.a = clampf(a, 0.0, 1.0)


func _poner_camara(u: float) -> void:
	var p: Array = PLANOS[_plano]
	var s := u * u * (3.0 - 2.0 * u)                       # arranque y llegada suaves
	camara.look_at_from_position((p[0] as Vector3).lerp(p[1], s), (p[2] as Vector3).lerp(p[3], s))


# ---------------------------------------------------------------------------
#  Interfaz
# ---------------------------------------------------------------------------

func _crear_ui() -> void:
	var capa := CanvasLayer.new()
	add_child(capa)
	ui = Control.new()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(ui)
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var liso := ColorRect.new()                             # respaldo si no hay 3D
	liso.color = Color(0.03, 0.02, 0.025)
	liso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(liso)
	liso.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if camara != null:
		liso.visible = false
	fundido = ColorRect.new()
	fundido.color = Color(0, 0, 0, 0)
	fundido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fundido)
	fundido.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.02, 0.01, 0.015, 0.9), Color(0.02, 0.01, 0.015, 0.62), Color(0, 0, 0, 0)])
	grad.offsets = PackedFloat32Array([0.0, 0.38, 0.72])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0.5)
	tex.fill_to = Vector2(1, 0.5)
	tex.width = 256
	tex.height = 4
	velo_lateral = TextureRect.new()
	velo_lateral.texture = tex
	velo_lateral.stretch_mode = TextureRect.STRETCH_SCALE
	velo_lateral.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(velo_lateral)
	velo_lateral.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo_total = ColorRect.new()
	velo_total.color = Color(0.02, 0.01, 0.015, 0.7)
	velo_total.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(velo_total)
	velo_total.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ayuda = AyudaUI.new()
	ui.add_child(ayuda)                                      # el panel de ayuda queda encima de todo


func _quitar_pantalla() -> void:
	if pantalla != null and is_instance_valid(pantalla):
		pantalla.queue_free()
	pantalla = null


## Pantalla secundaria: tarjeta centrada sobre el fondo oscurecido.
func _tarjeta(ancho: int = 460) -> VBoxContainer:
	_quitar_pantalla()
	velo_lateral.visible = false
	velo_total.visible = true
	var caja := EstiloUI.tarjeta_central(ui, ancho)
	pantalla = caja.get_parent().get_parent()
	ui.move_child(pantalla, ui.get_child_count() - 2)        # debajo del boton de ayuda
	return caja


func _titulo_label(texto: String, tam: int, color: Color, contorno: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", load("res://fuentes/carteles/bangers.woff2"))
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 5)
	l.add_theme_color_override("font_outline_color", contorno)
	l.add_theme_constant_override("outline_size", 8)
	return l


func _mostrar_principal() -> void:
	_quitar_pantalla()
	velo_lateral.visible = true
	velo_total.visible = false
	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 70)
	margen.add_theme_constant_override("margin_right", 40)
	margen.add_theme_constant_override("margin_top", 30)
	margen.add_theme_constant_override("margin_bottom", 26)
	ui.add_child(margen)
	ui.move_child(margen, ui.get_child_count() - 2)
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pantalla = margen
	var col := VBoxContainer.new()
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 0)
	margen.add_child(col)
	col.add_child(_titulo_label("LA ÚLTIMA", 52, Color(0.96, 0.96, 0.94), Color(0.12, 0.05, 0.12)))
	col.add_child(_titulo_label("SARA VALENTINA", 92, Color(1.0, 0.80, 0.28), Color(0.35, 0.12, 0.0)))
	var linea := ColorRect.new()
	linea.color = Color(1, 0.8, 0.28, 0.9)
	linea.custom_minimum_size = Vector2(150, 3)
	linea.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(linea)
	var sep := Control.new()
	sep.custom_minimum_size = Vector2(0, 30)
	col.add_child(sep)
	_opcion(col, "Cómo se juega", ayuda.abrir)
	_opcion(col, "Modo libre", _mostrar_libre)
	_opcion(col, "Modo clasificatorio", _mostrar_login)
	_opcion(col, "Salón de la Fama", _mostrar_salon)
	var b_musica := EstiloUI.boton_menu("")
	var texto_musica := func(): b_musica.text = "Música: " + ("sí" if Sonido.musica_activa else "no")
	texto_musica.call()
	b_musica.pressed.connect(func():
		Sonido.obtener(get_tree()).fijar_musica(not Sonido.musica_activa)
		texto_musica.call())
	col.add_child(b_musica)
	_opcion(col, "Salir", func(): get_tree().quit())


func _opcion(col: VBoxContainer, texto: String, accion: Callable) -> void:
	var b := EstiloUI.boton_menu(texto)
	b.pressed.connect(accion)
	col.add_child(b)


# ---------------------------------------------------------------------------
#  Modo libre: humanos + bots (2 a 6 jugadores)
# ---------------------------------------------------------------------------

func _mostrar_libre() -> void:
	var caja := _tarjeta(520)
	caja.add_child(EstiloUI.titulo("Modo libre", 32))
	var info := Label.new()
	info.text = "Entre 2 y 6 jugadores en el mismo dispositivo: humanos y bots."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(info)
	_cont_humanos = _fila_contador(caja, "Jugadores humanos", 1, Config.MAX_JUGADORES, 1)
	_cont_bots = _fila_contador(caja, "Bots", 0, Config.MAX_JUGADORES - 1, 2)
	var fila_n := HBoxContainer.new()
	var ln := Label.new()
	ln.text = "Dificultad de los bots"
	ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila_n.add_child(ln)
	_opt_nivel = OptionButton.new()
	for n in DificultadLiar.Nivel.values():
		_opt_nivel.add_item(DificultadLiar.nombre(n), n)
	_opt_nivel.select(DificultadLiar.Nivel.INTERMEDIO)
	fila_n.add_child(_opt_nivel)
	caja.add_child(fila_n)
	_campos_nombres = VBoxContainer.new()
	_campos_nombres.add_theme_constant_override("separation", 6)
	caja.add_child(_campos_nombres)
	_info_total = EstiloUI.error()
	caja.add_child(_info_total)
	_cont_humanos.value_changed.connect(func(_v): _ajustar_libre())
	_cont_bots.value_changed.connect(func(_v): _ajustar_libre())
	_ajustar_libre()
	var sig := EstiloUI.boton("Elegir personajes", Color(0.8, 0.5, 0.1))
	sig.pressed.connect(_libre_a_personajes)
	caja.add_child(sig)
	var volver := EstiloUI.boton("Volver", Color(0.3, 0.3, 0.3))
	volver.pressed.connect(_mostrar_principal)
	caja.add_child(volver)


func _fila_contador(caja: VBoxContainer, texto: String, minimo: int, maximo: int, inicial: int) -> Contador:
	var fila := HBoxContainer.new()
	var l := Label.new()
	l.text = texto
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(l)
	var c := Contador.new()
	c.min_value = minimo
	c.max_value = maximo
	c.value = inicial
	fila.add_child(c)
	caja.add_child(fila)
	c.fijar_ancho_campo(48)
	return c


## Mantiene entre 2 y 6 jugadores y un campo de nombre por humano.
func _ajustar_libre() -> void:
	var h := int(_cont_humanos.value)
	_cont_bots.max_value = Config.MAX_JUGADORES - h
	if h + int(_cont_bots.value) < 2:
		_cont_bots.value = 2 - h
	while _campos_nombres.get_child_count() < h:
		var campo := LineEdit.new()
		campo.text = "Jugador %d" % (_campos_nombres.get_child_count() + 1)
		campo.max_length = 12
		_campos_nombres.add_child(campo)
	while _campos_nombres.get_child_count() > h:
		var ult := _campos_nombres.get_child(_campos_nombres.get_child_count() - 1)
		_campos_nombres.remove_child(ult)
		ult.queue_free()
	_info_total.text = "Total en la mesa: %d" % (h + int(_cont_bots.value))


func _libre_a_personajes() -> void:
	var nombres: Array = []
	for c in _campos_nombres.get_children():
		var n := (c as LineEdit).text.strip_edges()
		nombres.append(n if n != "" else "Jugador %d" % (nombres.size() + 1))
	var nivel := _opt_nivel.get_selected_id()
	var bots: Array = []
	for i in range(int(_cont_bots.value)):
		bots.append({"nombre": Config.nombre_bot(i), "nivel": nivel, "estilo": _estilo_al_azar()})
	_mostrar_personajes(nombres, bots, Config.Modo.LIBRE, "")


func _estilo_al_azar() -> String:
	var predefinidos := GestorEstilos.nombres_predefinidos()
	return predefinidos[randi() % predefinidos.size()]


# ---------------------------------------------------------------------------
#  Modo clasificatorio: usuario y contrasena, 1 contra 4 bots dificiles
# ---------------------------------------------------------------------------

func _mostrar_login() -> void:
	var caja := _tarjeta(460)
	caja.add_child(EstiloUI.titulo("Clasificatorio", 30))
	var info := Label.new()
	info.text = "1 jugador contra %d bots difíciles.\nInicia sesión o crea tu usuario para que cuente en el Salón de la Fama." % CANT_BOTS_CLASIFICATORIO
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(info)
	_campo_usuario = LineEdit.new()
	_campo_usuario.placeholder_text = "Usuario"
	caja.add_child(_campo_usuario)
	_campo_clave = LineEdit.new()
	_campo_clave.placeholder_text = "Contraseña"
	_campo_clave.secret = true
	caja.add_child(_campo_clave)
	_lbl_msg = EstiloUI.error()
	caja.add_child(_lbl_msg)
	var entrar := EstiloUI.boton("Iniciar sesión y jugar", Color(0.8, 0.5, 0.1))
	entrar.pressed.connect(_on_entrar)
	caja.add_child(entrar)
	var reg := EstiloUI.boton("Crear usuario", Color(0.2, 0.4, 0.7))
	reg.pressed.connect(_on_registrar)
	caja.add_child(reg)
	var volver := EstiloUI.boton("Volver", Color(0.3, 0.3, 0.3))
	volver.pressed.connect(_mostrar_principal)
	caja.add_child(volver)


func _on_registrar() -> void:
	var e := salon.perfiles.registrar(_campo_usuario.text, _campo_clave.text)
	if e != "":
		_lbl_msg.add_theme_color_override("font_color", Color(1, 0.6, 0.5))
		_lbl_msg.text = e
		return
	salon.perfiles.guardar(salon.ruta)
	_lbl_msg.add_theme_color_override("font_color", Color(0.6, 1, 0.6))
	_lbl_msg.text = "Usuario creado. Ahora pulsa «Iniciar sesión»."


func _on_entrar() -> void:
	var u := _campo_usuario.text.strip_edges()
	if not salon.perfiles.autenticar(u, _campo_clave.text):
		_lbl_msg.add_theme_color_override("font_color", Color(1, 0.6, 0.5))
		_lbl_msg.text = "Usuario o contraseña incorrectos."
		return
	var bots: Array = []
	for i in range(CANT_BOTS_CLASIFICATORIO):
		bots.append({"nombre": Config.nombre_bot(i), "nivel": DificultadLiar.Nivel.DIFICIL, "estilo": _estilo_al_azar()})
	_mostrar_personajes([u], bots, Config.Modo.CLASIFICATORIO, u)


# ---------------------------------------------------------------------------
#  Personajes y arranque de la partida
# ---------------------------------------------------------------------------

func _mostrar_personajes(humanos: Array, bots: Array, modo: int, usuario: String) -> void:
	var caja := _tarjeta(780)
	var nombres: Array = humanos.duplicate()
	for b in bots:
		nombres.append(b["nombre"])
	var pag := PaginaPersonajes.new()
	caja.add_child(pag)
	pag.configurar(nombres, [], humanos.size())
	pag.volver.connect(_mostrar_principal)
	pag.listo.connect(func(disenos: Array) -> void:
		Config.modo = modo
		Config.usuario = usuario
		Config.humanos = []
		Config.bots = []
		for i in range(humanos.size()):
			Config.humanos.append({"nombre": humanos[i], "personaje": disenos[i]})
		for i in range(bots.size()):
			var b: Dictionary = (bots[i] as Dictionary).duplicate()
			b["personaje"] = disenos[humanos.size() + i]
			b["nombre"] = Config.nombre_bot_de(b["personaje"])
			Config.bots.append(b)
		get_tree().change_scene_to_file("res://UI/partida.tscn"))


# ---------------------------------------------------------------------------
#  Salon de la Fama (top 10 del AVL)
# ---------------------------------------------------------------------------

func _mostrar_salon() -> void:
	salon.reconstruir()
	var caja := _tarjeta(540)
	caja.add_child(EstiloUI.titulo("🏆 Salón de la Fama", 32))
	var rejilla := GridContainer.new()
	rejilla.columns = 4
	rejilla.add_theme_constant_override("h_separation", 26)
	caja.add_child(rejilla)
	for t in ["Puesto", "Jugador", "Victorias", "Partidas"]:
		var l := Label.new()
		l.text = t
		l.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
		rejilla.add_child(l)
	var top := salon.top(10)
	for e in top:
		for v in [str(e["puesto"]), e["nombre"], str(e["victorias"]), str(e["partidas"])]:
			var l := Label.new()
			l.text = v
			rejilla.add_child(l)
	if top.is_empty():
		var vacio := Label.new()
		vacio.text = "Aún no hay partidas clasificatorias."
		caja.add_child(vacio)
	var volver := EstiloUI.boton("Volver", Color(0.3, 0.3, 0.3))
	volver.pressed.connect(_mostrar_principal)
	caja.add_child(volver)
