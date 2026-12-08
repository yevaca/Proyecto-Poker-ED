class_name Cartas_mesa
extends RefCounted
## Las hasta 5 cartas comunes de la mesa (flop, turn y river).

const capacidad := 5

var cartas: Array = []
var cantidad = 0

func _init() -> void:
	cartas.resize(capacidad)

## Verdadero si ya estan las 5 cartas comunes.
func esta_llena() -> bool: 
	return cantidad == capacidad

## Pone una carta en la mesa. Falso si ya esta llena.
func agregar(c: Carta) -> bool:
	if esta_llena():
		return false
	cartas[cantidad] = c
	cantidad += 1
	return true

## Las cartas comunes que hay hasta ahora.
func obtener_cartas() -> Array:
	var resultado: Array = []
	for i in range(cantidad):
		resultado.append(cartas[i])
	return resultado

## Fase segun cuantas cartas hay: preflop (0), flop (3), turn (4) o river (5).
func etapa() -> String:
	match cantidad:
		0: return "preflop"
		3: return "flop"
		4: return "turn"
		5: return "river"
	return "invalida"

## Quita todas las cartas de la mesa.
func limpiar() -> void:
	cantidad = 0
