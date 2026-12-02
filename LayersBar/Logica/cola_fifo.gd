class_name ColaFifo
extends RefCounted
## Cola simple (FIFO: el primero que entra es el primero que sale), sobre un
## arreglo con un indice al frente.
##
## Se usa para las CAMARAS DEL REVOLVER: se cargan una vez en orden aleatorio y
## cada disparo saca la del frente. No se vuelve a recorrer, asi que no hace
## falta que sea circular. encolar, desencolar y ver_frente cuestan O(1).

var _datos: Array = []
var _frente := 0


## Verdadero si no hay elementos.
func esta_vacia() -> bool:
	return _frente >= _datos.size()


## Cantidad de elementos.
func tamano() -> int:
	return _datos.size() - _frente


## Agrega al final de la fila. O(1).
func encolar(e) -> void:
	_datos.append(e)


## Saca y devuelve el del frente (null si esta vacia). O(1).
func desencolar():
	if esta_vacia():
		return null
	var e = _datos[_frente]
	_datos[_frente] = null
	_frente += 1
	return e


## Devuelve el del frente sin sacarlo.
func ver_frente():
	if esta_vacia():
		return null
	return _datos[_frente]


## Copia del contenido (solo para leer).
func a_arreglo() -> Array:
	return _datos.slice(_frente)
