class_name GrafoSospecha
extends RefCounted
## Red de SOSPECHAS entre los jugadores: un grafo dirigido y ponderado.
##
##   arista  a -> b  con peso en [0, 1]  =  cuanto desconfia `a` de `b`
##
## Es la MEMORIA de los bots. Cada vez que se revela una jugada (todos la ven),
## cada jugador actualiza lo que piensa del que jugo: si mintio, desconfia mas; si
## dijo la verdad, desconfia menos. Los humanos tambien tienen aristas, pero solo
## las usan los bots (un humano saca sus propias conclusiones).
##
## Ademas de la sospecha DIRECTA, el bot usa la INDIRECTA ("el amigo de mi amigo"):
## recorre caminos de largo 2, a -> k -> b. Si `a` confia en `k` y `k` sospecha
## mucho de `b`, `a` tambien sospecha un poco de `b`.

const INICIAL := 0.30
const MIN_PESO := 0.05
const MAX_PESO := 0.95

var grafo := GrafoDirigido.new()


## Crea la red completa: cada jugador con una arista hacia cada otro.
func _init(ids: Array = []) -> void:
	for a in ids:
		grafo.agregar_nodo(a)
		for b in ids:
			if a != b:
				grafo.agregar_arista(a, b, INICIAL)


## Cuanto desconfia `a` de `b` directamente.
func directa(a, b) -> float:
	return grafo.peso(a, b, INICIAL)


## Todos ven la jugada de `autor` y actualizan lo que piensan de el.
func observar(autor, mintio: bool) -> void:
	for obs in grafo.nodos():
		if obs == autor or not grafo.tiene_arista(obs, autor):
			continue
		var w := directa(obs, autor)
		if mintio:
			w += (1.0 - w) * 0.5
		else:
			w -= w * 0.4
		grafo.agregar_arista(obs, autor, clampf(w, MIN_PESO, MAX_PESO))


## Sospecha que `a` tiene sobre `b` mezclando la directa (75 %) con la indirecta
## (25 %): el promedio de lo que sospechan de `b` los demas, ponderado por cuanto
## confia `a` en cada uno (confianza = 1 - sospecha).
func efectiva(a, b) -> float:
	var d := directa(a, b)
	var suma := 0.0
	var pesos := 0.0
	for k in grafo.vecinos(a):
		if k == b or not grafo.tiene_arista(k, b):
			continue
		var confianza := 1.0 - directa(a, k)
		suma += confianza * directa(k, b)
		pesos += confianza
	if pesos <= 0.0:
		return d
	return 0.75 * d + 0.25 * (suma / pesos)


## El jugador de quien mas desconfia `a` (null si `a` no tiene aristas).
func mas_sospechoso(a):
	var mejor = null
	var mayor := -1.0
	for b in grafo.vecinos(a):
		var e := efectiva(a, b)
		if e > mayor:
			mayor = e
			mejor = b
	return mejor


## Un jugador sale del juego: se quita su nodo y todas sus aristas.
func quitar_jugador(j) -> void:
	grafo.quitar_nodo(j)
