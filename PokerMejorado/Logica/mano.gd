class_name Mano
extends RefCounted
## Las 2 cartas privadas de un jugador (arreglo de tamano fijo).

const capacidad := 2

var cartas: Array = []
var cantidad := 0

func _init() -> void:
	cartas.resize(capacidad)

## Verdadero si ya tiene las 2 cartas privadas.
func esta_llena() -> bool:
	return cantidad == capacidad

## Recibe una carta. Falso si ya esta llena.
func agregar(c: Carta) -> bool:
	if esta_llena():
		return false
	cartas[cantidad] = c
	cantidad += 1
	return true
	
## Las cartas que tiene el jugador.
func obtener_cartas() -> Array:
	var resultado: Array = []
	for i in range(cantidad):
		resultado.append(cartas[i])
	return resultado
	
## Devuelve las cartas (mano vacia).
func limpiar() -> void:
	cantidad = 0
