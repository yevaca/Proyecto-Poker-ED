extends Control
## Pantalla principal: elegir modo (Clasificatorio con usuario y contraseña, o
## Libre) y ver el Salon de la Fama. Se construye por codigo.

const CANT_BOTS_CLASIFICATORIO := 4

var salon: SalonFama
var estilos := GestorEstilos.new()
var caja: VBoxContainer
var pantalla: Control            # lo que hay encima del fondo 3D (se cambia al navegar)
var fondo3d: FondoMenu3D
var velo_lateral: TextureRect    # degradado oscuro a la izquierda (menu principal)
var velo_total: ColorRect        # oscurece todo (pantallas de usuario / personajes)
var lbl_msg: Label
var campo_usuario: LineEdit
var campo_clave: LineEdit


func _ready() -> void:
	salon = SalonFama.new(Config.ruta_perfiles)
	estilos.cargar()
	_crear_fondo()
	_mostrar_principal()


## Fondo cinematografico (mesa 3D en camara lenta) y velos para que el texto se lea.
func _crear_fondo() -> void:
	# Si por algun motivo el 3D no se puede dibujar, el menu igual funciona sobre un fondo liso.
	var liso := ColorRect.new()
	liso.color = Color(0.03, 0.02, 0.025)
	liso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(liso)
	liso.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if OS.get_environment("UNALIN_SIN_3D") == "":
		fondo3d = FondoMenu3D.new()
		add_child(fondo3d)
	var grad := Gradient.new()
	grad.colors = PackedColorArray([Color(0.02, 0.01, 0.015, 0.92), Color(0.02, 0.01, 0.015, 0.7), Color(0, 0, 0, 0)])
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
	add_child(velo_lateral)
	velo_lateral.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo_total = ColorRect.new()
	velo_total.color = Color(0.02, 0.01, 0.015, 0.62)
	velo_total.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(velo_total)
	velo_total.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _quitar_pantalla() -> void:
	if pantalla != null and is_instance_valid(pantalla):
		pantalla.queue_free()
	pantalla = null


## Pantalla secundaria: tarjeta centrada sobre el fondo oscurecido.
func _vaciar() -> void:
	_quitar_pantalla()
	velo_lateral.visible = false
	velo_total.visible = true
	caja = EstiloUI.tarjeta_central(self)
	pantalla = caja.get_parent().get_parent() # CenterContainer completo


## Menu principal: titulo grande pegado a la izquierda y las opciones debajo.
func _mostrar_principal() -> void:
	_quitar_pantalla()
	velo_lateral.visible = true
	velo_total.visible = false
	var margen := MarginContainer.new()
	margen.add_theme_constant_override("margin_left", 70)
	margen.add_theme_constant_override("margin_right", 40)
	margen.add_theme_constant_override("margin_top", 30)
	margen.add_theme_constant_override("margin_bottom", 26)
	add_child(margen)
	margen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pantalla = margen
	var col := VBoxContainer.new()
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	margen.add_child(col)
	# Titulo
	var fila_t := HBoxContainer.new()
	fila_t.add_theme_constant_override("separation", 0)
	var unal := _titulo_label("UNAL", Color(1.0, 0.80, 0.28))
	var guion := _titulo_label("-In", Color(0.96, 0.96, 0.94))
	fila_t.add_child(unal)
	fila_t.add_child(guion)
	col.add_child(fila_t)
	var sub := Label.new()
	sub.text = "TEXAS HOLD'EM"
	var fv := FontVariation.new()
	fv.base_font = Fuentes.negrita()
	fv.spacing_glyph = 9
	sub.add_theme_font_override("font", fv)
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_color", Color(0.95, 0.35, 0.32))
	sub.custom_minimum_size.x = 380
	col.add_child(sub)
	var linea := ColorRect.new()
	linea.color = Color(1, 0.8, 0.28, 0.9)
	linea.custom_minimum_size = Vector2(150, 3)
	linea.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	col.add_child(linea)
	var sep := Control.new()
	sep.custom_minimum_size = Vector2(0, 30)
	col.add_child(sep)
	# Opciones
	_opcion(col, "Modo libre", func(): _ir_libre())
	_opcion(col, "Modo clasificatorio", _mostrar_login)
	_opcion(col, "Salón de la Fama", func(): get_tree().change_scene_to_file("res://UI/salon_fama_ui.tscn"))
	_opcion(col, "Estilos de juego", func(): get_tree().change_scene_to_file("res://UI/estilos_menu.tscn"))
	_opcion(col, "Salir", func(): get_tree().quit())
	var pie := Label.new()
	pie.text = "Universidad Nacional de Colombia · Estructuras de Datos"
	pie.add_theme_font_size_override("font_size", 13)
	pie.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	pie.size_flags_vertical = Control.SIZE_SHRINK_END
	var vacio := Control.new()
	vacio.custom_minimum_size = Vector2(0, 24)
	col.add_child(vacio)
	col.add_child(pie)


func _titulo_label(texto: String, color: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_override("font", Fuentes.titulo())
	l.add_theme_font_size_override("font_size", 96)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 5)
	l.add_theme_color_override("font_outline_color", Color(0.25, 0.12, 0.0, 0.8))
	l.add_theme_constant_override("outline_size", 4)
	return l


func _opcion(col: VBoxContainer, texto: String, accion: Callable) -> void:
	var b := EstiloUI.boton_menu(texto)
	b.pressed.connect(accion)
	col.add_child(b)


func _ir_libre() -> void:
	Config.modo = Config.Modo.LIBRE
	Config.usuario = ""
	get_tree().change_scene_to_file("res://UI/inicio.tscn")


func _mostrar_login() -> void:
	_vaciar()
	caja.add_child(EstiloUI.titulo("Clasificatorio", 30))
	var info := Label.new()
	info.text = "1 jugador contra 4 bots difíciles.\nInicia sesión o crea tu usuario para que cuente en el Salón de la Fama."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(info)
	campo_usuario = LineEdit.new()
	campo_usuario.placeholder_text = "Usuario"
	caja.add_child(campo_usuario)
	campo_clave = LineEdit.new()
	campo_clave.placeholder_text = "Contraseña"
	campo_clave.secret = true
	caja.add_child(campo_clave)
	lbl_msg = EstiloUI.error()
	caja.add_child(lbl_msg)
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
	var e := salon.perfiles.registrar(campo_usuario.text, campo_clave.text)
	if e != "":
		lbl_msg.text = e
		return
	salon.perfiles.guardar(salon.ruta)
	lbl_msg.add_theme_color_override("font_color", Color(0.6, 1, 0.6))
	lbl_msg.text = "Usuario creado. Ahora pulsa «Iniciar sesión»."


func _on_entrar() -> void:
	var u := campo_usuario.text.strip_edges()
	if not salon.perfiles.autenticar(u, campo_clave.text):
		lbl_msg.add_theme_color_override("font_color", Color(1, 0.6, 0.5))
		lbl_msg.text = "Usuario o contraseña incorrectos."
		return
	_mostrar_personajes(u)


## Antes de jugar el clasificatorio se puede cambiar el personaje de cada
## jugador (ya vienen asignados al azar y no se pueden repetir).
func _mostrar_personajes(usuario: String) -> void:
	_vaciar()
	caja.add_child(EstiloUI.titulo("Elige tu personaje", 30))
	var info := Label.new()
	info.text = "Ya tienes personajes al azar. Con el botón «Personaje» puedes cambiar el de cualquiera (si ya lo tiene otro, se intercambian)."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(info)
	var grupo: Array = []
	var nombres: Array = [usuario]
	for i in range(CANT_BOTS_CLASIFICATORIO):
		nombres.append(Config.nombre_bot(i))
	var selectores := {}
	for n in nombres:
		var fila := HBoxContainer.new()
		var l := Label.new()
		l.text = String(n)
		l.custom_minimum_size.x = 220
		l.clip_text = true
		fila.add_child(l)
		var sel := SelectorPersonaje.nuevo_en(grupo)
		sel.nombre_de = func(): return String(n)
		fila.add_child(sel)
		selectores[n] = sel
		caja.add_child(fila)
	var jugar := EstiloUI.boton("Jugar", Color(0.8, 0.5, 0.1))
	jugar.pressed.connect(func():
		_iniciar_clasificatorio(usuario, selectores))
	caja.add_child(jugar)
	var volver := EstiloUI.boton("Volver", Color(0.3, 0.3, 0.3))
	volver.pressed.connect(_mostrar_principal)
	caja.add_child(volver)


## 1 humano + 4 bots dificiles; el estilo de cada bot se sortea CON REPETICION
## entre los 3 predefinidos.
func _iniciar_clasificatorio(usuario: String, selectores: Dictionary = {}) -> void:
	Config.modo = Config.Modo.CLASIFICATORIO
	Config.usuario = usuario
	Config.nombres = [usuario]
	Config.fichas = 1000
	Config.bots = []
	Config.personajes = {}
	for n in selectores:
		Config.personajes[n] = (selectores[n] as SelectorPersonaje).indice
	var predefinidos := GestorEstilos.nombres_predefinidos()
	for i in range(CANT_BOTS_CLASIFICATORIO):
		Config.bots.append({
			"nombre": Config.nombre_bot(i),
			"nivel": Dificultad.Nivel.DIFICIL,
			"estilo": predefinidos[randi() % predefinidos.size()],
		})
	get_tree().change_scene_to_file("res://UI/mesa.tscn")
