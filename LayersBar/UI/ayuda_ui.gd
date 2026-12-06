class_name AyudaUI
extends Control
## Boton "?" en la esquina superior derecha que abre el panel de ayuda.
## Por ahora solo esta el marco: el texto de las reglas se agrega despues
## (basta con llenar TEXTO_AYUDA).

const TITULO := "¿Cómo se juega?"
const TEXTO_AYUDA := "Aquí irá la explicación del juego.\n\n(Próximamente)"

var _boton: Button
var _velo: ColorRect
var _panel: PanelContainer


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boton = Button.new()
	_boton.text = "?"
	_boton.tooltip_text = "Ayuda"
	_boton.custom_minimum_size = Vector2(48, 48)
	_boton.focus_mode = Control.FOCUS_NONE
	_boton.add_theme_font_override("font", Fuentes.negrita())
	_boton.add_theme_font_size_override("font_size", 28)
	_boton.add_theme_color_override("font_color", Color(1, 0.88, 0.4))
	for estado in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(24)
		s.set_border_width_all(3)
		s.border_color = Color(1, 0.82, 0.3)
		s.bg_color = Color(0.05, 0.04, 0.06, 0.78 if estado == "normal" else 0.95)
		_boton.add_theme_stylebox_override(estado, s)
	_boton.pressed.connect(abrir)
	add_child(_boton)
	_boton.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_boton.offset_left = -68
	_boton.offset_right = -20
	_boton.offset_top = 18
	_boton.offset_bottom = 66
	_crear_panel()


func _crear_panel() -> void:
	_velo = ColorRect.new()
	_velo.color = Color(0, 0, 0, 0.6)
	_velo.visible = false
	_velo.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_velo)
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new()
	_velo.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.07, 0.05, 0.08, 0.97)
	s.set_corner_radius_all(20)
	s.set_border_width_all(4)
	s.border_color = Color(1, 0.82, 0.3)
	s.set_content_margin_all(30)
	_panel.add_theme_stylebox_override("panel", s)
	centro.add_child(_panel)
	var caja := VBoxContainer.new()
	caja.custom_minimum_size = Vector2(620, 0)
	caja.add_theme_constant_override("separation", 14)
	_panel.add_child(caja)
	caja.add_child(EstiloUI.titulo(TITULO, 34))
	var texto := Label.new()
	texto.text = TEXTO_AYUDA
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.custom_minimum_size = Vector2(0, 220)
	caja.add_child(texto)
	var cerrar := EstiloUI.boton("Cerrar", Color(0.3, 0.3, 0.3))
	cerrar.pressed.connect(cerrar_panel)
	caja.add_child(cerrar)


func abrir() -> void:
	_velo.visible = true


func cerrar_panel() -> void:
	_velo.visible = false


func esta_abierta() -> bool:
	return _velo.visible


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and _velo.visible:
		cerrar_panel()
		get_viewport().set_input_as_handled()
