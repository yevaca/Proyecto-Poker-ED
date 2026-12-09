class_name Revolver
extends RefCounted
## Revolver de un jugador: 6 camaras, 1 con el "bang" y 5 vacias, guardadas en
## una COLA (FIFO) cargada en orden aleatorio. Cada disparo saca la camara del
## frente; como el bang esta si o si entre las 6, nunca hace falta dar la vuelta.
##
## Mientras mas camaras vacias han salido, mas peligrosa es la siguiente:
## con r camaras restantes (y el bang sin salir) la probabilidad es 1/r.

const CAMARAS := 6

var camaras := ColaFifo.new()
var disparos := 0   # cuantas veces se ha apretado el gatillo


## Carga las 6 camaras en orden aleatorio (5 vacias y 1 con bang).
func cargar(rng: RandomNumberGenerator) -> void:
	camaras = ColaFifo.new()
	disparos = 0
	var orden: Array = []
	for i in range(CAMARAS):
		orden.append(i == 0)   # true = bang
	for i in range(CAMARAS - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = orden[i]
		orden[i] = orden[j]
		orden[j] = t
	for b in orden:
		camaras.encolar(b)


## Aprieta el gatillo: true si salio el bang, false si estaba vacia.
func disparar() -> bool:
	disparos += 1
	var c = camaras.desencolar()
	return c == true


## Camaras que aun no se han disparado.
func restantes() -> int:
	return camaras.tamano()


## Probabilidad de que el proximo disparo sea el bang (el bang sigue dentro).
func probabilidad_bang() -> float:
	var r := restantes()
	return 1.0 / float(r) if r > 0 else 0.0
