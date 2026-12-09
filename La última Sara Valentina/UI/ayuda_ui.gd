class_name AyudaUI
extends Control
## Panel de ayuda "¿Cómo se juega?" y, en la partida, el menu desplegable de la esquina
## superior derecha. Por ahora solo esta el marco: el texto de las reglas se agrega
## despues (basta con llenar TEXTO_AYUDA).

const TITULO := "¿Cómo se juega?"
const TEXTO_AYUDA := "Aquí irá la explicación del juego.\n\n(Próximamente)"

signal salir_pedido                      # el jugador eligio "Salir" en el menu desplegable

## Si es true se dibuja el boton de menu (dos/tres lineas) arriba a la derecha, con
## "Cómo se juega", "Música" y "Salir". En el menu principal va en false: la ayuda se
## abre desde la opcion "Cómo se juega" con abrir().
var con_menu: bool = false

var _boton: Button
var _lista: PanelContainer
var _btn_musica: Button
var _velo: ColorRect
var _panel: PanelContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if con_menu:
		_crear_boton_menu()
	_crear_panel()


func _estilo_caja(radio: int, alfa: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.set_corner_radius_all(radio)
	s.set_border_width_all(3)
	s.border_color = Color(1, 0.82, 0.3)
	s.bg_color = Color(0.05, 0.04, 0.06, alfa)
	return s


func _crear_boton_menu() -> void:
	_boton = Button.new()
	_boton.tooltip_text = "Menú"
	_boton.custom_minimum_size = Vector2(52, 48)
	_boton.focus_mode = Control.FOCUS_NONE
	for estado in ["normal", "hover", "pressed"]:
		_boton.add_theme_stylebox_override(estado, _estilo_caja(12, 0.78 if estado == "normal" else 0.95))
	add_child(_boton)
	_boton.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_boton.offset_left = -72
	_boton.offset_right = -20
	_boton.offset_top = 18
	_boton.offset_bottom = 66
	for k in 3:                                                      # las lineas del icono
		var linea := ColorRect.new()
		linea.color = Color(1, 0.88, 0.4)
		linea.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boton.add_child(linea)
		linea.position = Vector2(12, 13 + k * 10)
		linea.size = Vector2(28, 4)
	_boton.pressed.connect(func(): _lista.visible = not _lista.visible)
	_lista = PanelContainer.new()
	_lista.visible = false
	_lista.add_theme_stylebox_override("panel", _estilo_caja(14, 0.94))
	add_child(_lista)
	_lista.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_lista.offset_left = -250
	_lista.offset_right = -20
	_lista.offset_top = 74
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 6)
	_lista.add_child(caja)
	var b1 := EstiloUI.boton("Cómo se juega", Color(0.8, 0.5, 0.1))
	b1.pressed.connect(func():
		_lista.visible = false
		abrir())
	caja.add_child(b1)
	_btn_musica = EstiloUI.boton("", Color(0.25, 0.4, 0.6))
	_btn_musica.pressed.connect(func():
		Sonido.obtener(get_tree()).fijar_musica(not Sonido.musica_activa)
		_texto_musica())
	caja.add_child(_btn_musica)
	_texto_musica()
	var l_vol := Label.new()
	l_vol.text = "Volumen"
	l_vol.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
	caja.add_child(l_vol)
	var vol := HSlider.new()
	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.05
	vol.value = Sonido.volumen
	vol.custom_minimum_size = Vector2(200, 24)
	vol.value_changed.connect(func(v: float): Sonido.obtener(get_tree()).fijar_volumen(v))
	caja.add_child(vol)
	var b3 := EstiloUI.boton("Salir", Color(0.6, 0.2, 0.2))
	b3.pressed.connect(func():
		_lista.visible = false
		salir_pedido.emit())
	caja.add_child(b3)


func _texto_musica() -> void:
	if _btn_musica:
		_btn_musica.text = "Música: " + ("sí" if Sonido.musica_activa else "no")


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
	if _lista:
		_lista.visible = false


func cerrar_panel() -> void:
	_velo.visible = false


func esta_abierta() -> bool:
	return _velo.visible


func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel") and _velo.visible:
		cerrar_panel()
		get_viewport().set_input_as_handled()
