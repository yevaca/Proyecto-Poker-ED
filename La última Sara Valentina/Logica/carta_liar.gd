class_name CartaLiar
extends RefCounted
## Una carta del juego de mentiras: solo importa su TIPO (no hay palos ni valores).
## Hay Reyes, Reinas y Ases; no hay comodines, asi que una carta solo vale como su propio tipo.

enum Tipo { REY, REINA, AS }

var tipo: int


func _init(t: int) -> void:
	tipo = t


## Nombre en espanol de un tipo de carta.
static func nombre(t: int) -> String:
	match t:
		Tipo.REY: return "Rey"
		Tipo.REINA: return "Reina"
	return "As"


## Verdadero si esta carta cuenta como del tipo pedido por la mesa (solo si es de ese tipo).
func vale_como(tipo_mesa: int) -> bool:
	return tipo == tipo_mesa
