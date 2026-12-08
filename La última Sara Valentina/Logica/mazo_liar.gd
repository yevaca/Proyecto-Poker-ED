class_name MazoLiar
extends RefCounted
## Mazo del juego implementado como una PILA sobre un arreglo (igual que la
## baraja de la primera entrega): solo se toca la carta de ARRIBA.
##
## push y pop cuestan O(1). Repartir es hacer pop varias veces. Barajar usa
## Fisher-Yates, O(n).

var _datos: Array = []
var _tope := -1


## Verdadero si no quedan cartas.
func esta_vacio() -> bool:
	return _tope < 0


## Cuantas cartas quedan.
func cantidad() -> int:
	return _tope + 1


## Mete una carta arriba del mazo. O(1).
func push(c: CartaLiar) -> void:
	_tope += 1
	if _tope < _datos.size():
		_datos[_tope] = c
	else:
		_datos.append(c)


## Saca la carta de arriba (null si esta vacio). O(1).
func pop() -> CartaLiar:
	if esta_vacio():
		return null
	var c: CartaLiar = _datos[_tope]
	_datos[_tope] = null
	_tope -= 1
	return c


## Llena el mazo: `por_tipo` cartas de cada tipo (Rey, Reina, As) y `comodines`.
func llenar(por_tipo: int, comodines: int) -> void:
	for t in [CartaLiar.Tipo.REY, CartaLiar.Tipo.REINA, CartaLiar.Tipo.AS]:
		for i in range(por_tipo):
			push(CartaLiar.new(t))
	for i in range(comodines):
		push(CartaLiar.new(CartaLiar.Tipo.COMODIN))


## Baraja con Fisher-Yates. O(n).
func barajar(rng: RandomNumberGenerator) -> void:
	for i in range(_tope, 0, -1):
		var j := rng.randi_range(0, i)
		var t = _datos[i]
		_datos[i] = _datos[j]
		_datos[j] = t
