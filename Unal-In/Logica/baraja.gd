class_name Baraja
extends RefCounted
## Mazo de 52 cartas implementado como PILA con un arreglo y un marcador (ultima_pos).
## push y pop cuestan O(1); solo se puede tomar la carta de arriba.

const capacidad := 52

var mazo: Array = []
var ultima_pos := -1

func _init() -> void:
	mazo.resize(capacidad)

## Verdadero si no quedan cartas.
func esta_vacia() -> bool:
	return ultima_pos == -1

## Verdadero si el mazo tiene las 52 cartas.
func esta_llena() -> bool:
	return ultima_pos == capacidad - 1

## Cuantas cartas quedan.
func cantidad() -> int:
	return ultima_pos + 1

## Mete una carta arriba del mazo. O(1).
func push(c: Carta) -> bool:
	if esta_llena():
		return false
	ultima_pos += 1
	mazo[ultima_pos] = c
	return true	

## Saca la carta de arriba. O(1).
func pop() -> Carta:
	if esta_vacia():
		return null
	var c: Carta = mazo[ultima_pos]
	ultima_pos -= 1
	return c

## Mete las 52 cartas (4 palos x 13 valores). O(n).
func llenar() -> void:
	var palos := ["picas", "corazones", "diamantes", "treboles"]
	for p in palos:
		for v in range(2,15):
			push(Carta.new(v ,p))
			

## Baraja con Fisher-Yates. O(n).
func barajar() -> void:
	for i in range(ultima_pos, 0, -1):
		var j := randi_range(0, i)
		var tmp = mazo[i]
		mazo[i] = mazo[j]
		mazo[j] = tmp
