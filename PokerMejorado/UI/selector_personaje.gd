class_name SelectorPersonaje
extends HBoxContainer
## Control pequeno para elegir el personaje de un jugador: una vista previa y un
## boton que abre una ventana con los 9 personajes. Los personajes no se
## pueden repetir: un `Grupo` coordina a todos los selectores de la pantalla.

signal cambiado(indice: int)

var indice: int = 0
var grupo: Array = []          # todos los selectores que no pueden repetirse (incluye a este)
var vista: AvatarUI            # vista previa del personaje actual
var boton: Button              # abre la ventana con los 9 personajes
var ventana: PopupPanel


static func crear(indice_inicial: int, color: Color = Color(0.9, 0.72, 0.2)) -> SelectorPersonaje:
	var s := SelectorPersonaje.new()
	s.indice = indice_inicial
	s.add_theme_constant_override("separation", 6)
	s.vista = AvatarUI.crear("", color, 46)
	s.vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(s.vista)
	s.boton = Button.new()
	s.boton.text = "Personaje ▾"
	s.boton.focus_mode = Control.FOCUS_NONE
	s.boton.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.boton.custom_minimum_size = Vector2(104, 0)
	s.boton.tooltip_text = "Elegir el personaje de este jugador"
	s.boton.pressed.connect(s.abrir)
	s.add_child(s.boton)
	s._mostrar()
	return s


## Abre una ventana con los 9 personajes. Los que ya tiene otro jugador aparecen
## bloqueados (no se pueden repetir); el actual aparece marcado.
func abrir() -> void:
	cerrar()
	ventana = PopupPanel.new()
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.07, 0.17, 0.12, 1.0)
	fondo.set_border_width_all(3)
	fondo.border_color = Color(0.55, 0.35, 0.15)
	fondo.set_corner_radius_all(10)
	fondo.set_content_margin_all(12)
	ventana.add_theme_stylebox_override("panel", fondo)
	ventana.transparent_bg = false
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 8)
	ventana.add_child(caja)
	var titulo := Label.new()
	titulo.text = "Elige un personaje"
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.add_theme_font_size_override("font_size", 20)
	caja.add_child(titulo)
	var rejilla := GridContainer.new()
	rejilla.columns = 3
	rejilla.add_theme_constant_override("h_separation", 8)
	rejilla.add_theme_constant_override("v_separation", 8)
	caja.add_child(rejilla)
	var usados: Array = _usados_por_otros()
	for i in range(AvatarUI.PERSONAJES.size()):
		rejilla.add_child(_casilla(i, usados.has(i)))
	var cerrar_b := Button.new()
	cerrar_b.text = "Cerrar"
	cerrar_b.pressed.connect(cerrar)
	caja.add_child(cerrar_b)
	add_child(ventana)
	ventana.popup_centered()


func cerrar() -> void:
	if ventana != null and is_instance_valid(ventana):
		ventana.hide()
		ventana.queue_free()
	ventana = null


func _casilla(i: int, ocupado: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(124, 132)
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = ocupado
	b.toggle_mode = false
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(v)
	var a := AvatarUI.crear("", Color(0.9, 0.72, 0.2), 84)
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	a.aplicar_aspecto(AvatarUI.PERSONAJES[i])
	a.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(a)
	var l := Label.new()
	l.text = String(AvatarUI.PERSONAJES[i]["nombre"]) + ("  ✔" if i == indice else "")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 11)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	if ocupado:
		b.tooltip_text = "Ya lo tiene otro jugador"
		v.modulate = Color(1, 1, 1, 0.35)
	if i == indice:
		b.modulate = Color(1, 0.9, 0.4)
	b.pressed.connect(func():
		elegir(i)
		cerrar())
	return b


func _usados_por_otros() -> Array:
	var usados: Array = []
	for o in grupo:
		if o != self:
			usados.append((o as SelectorPersonaje).indice)
	return usados


## Elige el personaje `i` si ningun otro jugador lo tiene. Devuelve si se pudo.
func elegir(i: int) -> bool:
	if i < 0 or i >= AvatarUI.PERSONAJES.size() or _usados_por_otros().has(i):
		return false
	if i != indice:
		indice = i
		_mostrar()
		cambiado.emit(indice)
	return true


## Pasa al siguiente personaje libre (que ningun otro del grupo tenga).
func cambiar(dir: int) -> void:
	var nuevo: int = AvatarUI.siguiente_libre(indice, dir, _usados_por_otros())
	if nuevo != indice:
		indice = nuevo
		_mostrar()
		cambiado.emit(indice)


func _mostrar() -> void:
	vista.aplicar_aspecto(AvatarUI.PERSONAJES[indice])
	boton.tooltip_text = "Personaje actual: %s (clic para cambiarlo)" % String(AvatarUI.PERSONAJES[indice]["nombre"])


## Crea un selector con un personaje libre al azar y lo agrega al `grupo`
## compartido (el mismo Array para todos los selectores de la pantalla).
static func nuevo_en(grupo_comun: Array) -> SelectorPersonaje:
	var usados: Array = []
	for o in grupo_comun:
		usados.append((o as SelectorPersonaje).indice)
	var libres: Array = []
	for i in range(AvatarUI.PERSONAJES.size()):
		if not usados.has(i):
			libres.append(i)
	var elegido: int = int(libres[randi() % libres.size()]) if not libres.is_empty() else 0
	var s := crear(elegido)
	s.grupo = grupo_comun
	grupo_comun.append(s)
	return s


## Lo saca del grupo (cuando se quita al jugador) para liberar su personaje.
func quitar() -> void:
	grupo.erase(self)
