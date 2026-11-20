class_name Contador
extends HBoxContainer
## Selector numerico con botones [-] [valor] [+] de tamano FIJO.
##
## Reemplaza al SpinBox: el SpinBox muestra sus flechas solo al pasar el mouse
## y eso cambia su ancho, asi que la interfaz "salta" y el mouse queda fuera
## del control. Aqui nada cambia de tamano. El valor siempre queda dentro de
## [min_value, max_value] y es multiplo de `step` (contando desde min_value).
## Se puede escribir un numero (Enter o salir del campo lo confirma) y la
## rueda del mouse o las flechas del teclado tambien lo cambian.

signal value_changed(valor: float)

var min_value: float = 0.0: set = _set_min
var max_value: float = 100.0: set = _set_max
var step: float = 1.0: set = _set_step
var value: float = 0.0: set = _set_valor
var editable: bool = true: set = _set_editable
## Cantidad maxima de digitos que se pueden escribir.
var max_digitos: int = 6

var btn_menos: Button
var btn_mas: Button
var campo: LineEdit


func _init() -> void:
	add_theme_constant_override("separation", 2)
	btn_menos = Button.new()
	btn_menos.text = "−"
	btn_menos.focus_mode = Control.FOCUS_NONE
	btn_menos.custom_minimum_size = Vector2(32, 0)
	btn_menos.pressed.connect(func(): _mover(-1))
	add_child(btn_menos)
	campo = LineEdit.new()
	campo.alignment = HORIZONTAL_ALIGNMENT_CENTER
	campo.custom_minimum_size = Vector2(88, 0)
	campo.max_length = max_digitos
	campo.select_all_on_focus = true
	campo.text_submitted.connect(func(_t): _confirmar_texto())
	campo.focus_exited.connect(_confirmar_texto)
	campo.gui_input.connect(_on_campo_input)
	add_child(campo)
	btn_mas = Button.new()
	btn_mas.text = "+"
	btn_mas.focus_mode = Control.FOCUS_NONE
	btn_mas.custom_minimum_size = Vector2(32, 0)
	btn_mas.pressed.connect(func(): _mover(1))
	add_child(btn_mas)
	_mostrar()


## Ancho total fijo del control (el campo se ajusta).
func fijar_ancho_campo(px: float) -> void:
	campo.custom_minimum_size.x = px


func _ajustar(v: float) -> float:
	var tope: float = maxf(min_value, floorf((max_value - min_value) / step + 0.0001) * step + min_value)
	var n: float = roundf((v - min_value) / step) * step + min_value
	return clampf(n, min_value, tope)


func _set_min(v: float) -> void:
	min_value = v
	_reajustar()


func _set_max(v: float) -> void:
	max_value = v
	_reajustar()


func _set_step(v: float) -> void:
	step = maxf(v, 0.000001)
	_reajustar()


func _set_valor(v: float) -> void:
	var nuevo: float = _ajustar(v)
	var cambio: bool = not is_equal_approx(nuevo, value)
	value = nuevo
	_mostrar()
	if cambio:
		value_changed.emit(value)


func _set_editable(v: bool) -> void:
	editable = v
	if campo == null:
		return
	campo.editable = v
	btn_menos.disabled = not v
	btn_mas.disabled = not v


func _reajustar() -> void:
	if campo == null:
		return
	_set_valor(value)
	_mostrar()


func _mostrar() -> void:
	if campo != null:
		campo.text = str(int(value))
		btn_menos.disabled = not editable or value <= min_value
		btn_mas.disabled = not editable or value >= _ajustar(max_value)


func _mover(dir: int) -> void:
	if editable:
		_set_valor(value + dir * step)


func _confirmar_texto() -> void:
	var t: String = campo.text.strip_edges()
	if t.is_valid_int():
		_set_valor(float(t.to_int()))
	_mostrar()


func _on_campo_input(ev: InputEvent) -> void:
	if not editable:
		return
	if ev is InputEventKey and ev.pressed:
		if ev.keycode == KEY_UP:
			_mover(1)
			campo.accept_event()
		elif ev.keycode == KEY_DOWN:
			_mover(-1)
			campo.accept_event()
	elif ev is InputEventMouseButton and ev.pressed and campo.has_focus():
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP:
			_mover(1)
			campo.accept_event()
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_mover(-1)
			campo.accept_event()
