class_name CartaLiar
extends RefCounted
## Una carta del juego de mentiras: solo importa su TIPO (no hay palos ni valores).
## El COMODIN sirve como cualquier tipo.

enum Tipo { REY, REINA, AS, COMODIN }

var tipo: int


func _init(t: int) -> void:
	tipo = t


## Nombre en espanol de un tipo de carta.
static func nombre(t: int) -> String:
	match t:
		Tipo.REY: return "Rey"
		Tipo.REINA: return "Reina"
		Tipo.AS: return "As"
	return "Comodín"


## Verdadero si esta carta cuenta como del tipo pedido por la mesa (el comodin
## siempre cuenta).
func vale_como(tipo_mesa: int) -> bool:
	return tipo == tipo_mesa or tipo == Tipo.COMODIN
