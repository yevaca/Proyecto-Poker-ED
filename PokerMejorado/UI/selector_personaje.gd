class_name SelectorPersonaje
extends HBoxContainer
## Control pequeno para elegir el personaje de un jugador: una vista previa
## del personaje con dos flechas (anterior / siguiente). Los personajes no se
## pueden repetir: un `Grupo` coordina a todos los selectores de la pantalla.

signal cambiado(indice: int)

var indice: int = 0
var grupo: Array = []          # todos los selectores que no pueden repetirse (incluye a este)
var vista: AvatarUI
var btn_ant: Button
var btn_sig: Button


static func crear(indice_inicial: int, color: Color = Color(0.9, 0.72, 0.2)) -> SelectorPersonaje:
	var s := SelectorPersonaje.new()
	s.indice = indice_inicial
	s.add_theme_constant_override("separation", 2)
	s.btn_ant = s._boton_flecha("◀", -1)
	s.add_child(s.btn_ant)
	s.vista = AvatarUI.crear("", color, 46)
	s.vista.tooltip_text = "Personaje"
	s.add_child(s.vista)
	s.btn_sig = s._boton_flecha("▶", 1)
	s.add_child(s.btn_sig)
	s._mostrar()
	return s


func _boton_flecha(texto: String, dir: int) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(24, 24)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_size_override("font_size", 11)
	b.tooltip_text = "Cambiar personaje"
	b.pressed.connect(func(): cambiar(dir))
	return b


## Pasa al siguiente personaje libre (que ningun otro del grupo tenga).
func cambiar(dir: int) -> void:
	var usados: Array = []
	for o in grupo:
		if o != self:
			usados.append((o as SelectorPersonaje).indice)
	var nuevo: int = AvatarUI.siguiente_libre(indice, dir, usados)
	if nuevo != indice:
		indice = nuevo
		_mostrar()
		cambiado.emit(indice)


func _mostrar() -> void:
	vista.aplicar_aspecto(AvatarUI.PERSONAJES[indice])
	vista.tooltip_text = String(AvatarUI.PERSONAJES[indice]["nombre"])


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
