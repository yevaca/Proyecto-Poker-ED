class_name Carta
extends RefCounted
## Una carta de la baraja: valor (2..14, donde 14 = As) y palo.

var palo: String
var valor: int

func _init(v: int, p: String) -> void:
	valor = v
	palo = p

## Nombre de la carta, por ejemplo "14_picas" (valor 14 = As).
func nombre_sprite() -> String:
	return str(valor) + "_" + palo
