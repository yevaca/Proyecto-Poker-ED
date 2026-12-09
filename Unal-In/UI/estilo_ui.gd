class_name EstiloUI
extends RefCounted
## Estilos compartidos de la interfaz: botones, tarjetas, titulos y fondo.
## Ayudas de estilo compartidas por las pantallas creadas por codigo.

## Pone el fondo cinematografico (mesa 3D oscurecida) detras de una pantalla.
static func fondo(padre: Control) -> void:
	# Fondo liso de respaldo + mesa 3D cinematografica + velo oscuro para leer el texto
	var liso := ColorRect.new()
	liso.color = Color(0.03, 0.02, 0.025)
	liso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var velo := ColorRect.new()
	velo.color = Color(0.02, 0.01, 0.015, 0.62)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var capas: Array = [liso]
	if OS.get_environment("UNALIN_SIN_3D") == "":
		capas.append(FondoMenu3D.new())
	capas.append(velo)
	for i in range(capas.size()):
		padre.add_child(capas[i])
		(capas[i] as Control).set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		padre.move_child(capas[i], i)


## Tarjeta oscura con borde de madera centrada; devuelve la caja interior.
static func tarjeta_central(padre: Control, ancho: int = 420) -> VBoxContainer:
	var centro := CenterContainer.new()
	padre.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0.35)
	s.set_corner_radius_all(20)
	s.set_border_width_all(4)
	s.border_color = Color(0.36, 0.2, 0.08)
	s.set_content_margin_all(30)
	panel.add_theme_stylebox_override("panel", s)
	centro.add_child(panel)
	var caja := VBoxContainer.new()
	caja.custom_minimum_size.x = ancho
	caja.add_theme_constant_override("separation", 10)
	panel.add_child(caja)
	return caja


## Crea un titulo con la tipografia del juego.
static func titulo(texto: String, tam: int = 36) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", Fuentes.titulo())
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	l.add_theme_color_override("font_outline_color", Color(0.3, 0.2, 0.0))
	l.add_theme_constant_override("outline_size", 6)
	return l


## Crea un boton con el estilo del juego.
static func boton(texto: String, color: Color) -> Button:
	var b := Button.new()
	b.text = texto
	for estado in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(10)
		s.set_content_margin_all(10)
		match estado:
			"normal": s.bg_color = color
			"hover": s.bg_color = color.lightened(0.2)
			"pressed": s.bg_color = color.darkened(0.2)
			"disabled": s.bg_color = color.darkened(0.5)
		b.add_theme_stylebox_override(estado, s)
	b.add_theme_font_size_override("font_size", 18)
	b.custom_minimum_size = Vector2(0, 46)
	return b


## Crea una etiqueta roja para mensajes de error.
static func error(texto: String = "") -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", Color(1, 0.6, 0.5))
	return l


## Opcion del menu principal: texto grande alineado a la izquierda, sin caja; al
## pasar el mouse se resalta en dorado con una barra a la izquierda y se corre un poco.
static func boton_menu(texto: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(380, 54)
	b.add_theme_font_size_override("font_size", 26)   # usa la tipografia general del juego
	b.add_theme_color_override("font_color", Color(0.92, 0.9, 0.86))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.82, 0.30))
	b.add_theme_color_override("font_focus_color", Color(1.0, 0.82, 0.30))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.95, 0.7))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(1, 1, 1, 0)
	normal.content_margin_left = 18
	normal.border_width_left = 3
	normal.border_color = Color(1, 0.82, 0.3, 0)
	var resaltado := StyleBoxFlat.new()
	resaltado.bg_color = Color(1, 1, 1, 0.07)
	resaltado.content_margin_left = 30
	resaltado.border_width_left = 3
	resaltado.border_color = Color(1, 0.82, 0.3, 1)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", resaltado)
	b.add_theme_stylebox_override("focus", resaltado)
	b.add_theme_stylebox_override("pressed", resaltado)
	return b
