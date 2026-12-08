class_name GrafoDirigido
extends RefCounted
## Grafo DIRIGIDO y PONDERADO con LISTAS DE ADYACENCIA guardadas en un diccionario:
##
##   _ady = { nodo: { vecino: peso, ... }, ... }
##
## Los nodos pueden ser cualquier valor que sirva de clave (numeros, textos).
## Se eligio la lista de adyacencia (y no una matriz) porque los grafos del juego
## son pequenos y dispersos, y asi consultar una arista o los vecinos de un nodo
## es O(1) y recorrer los vecinos cuesta solo lo que tiene.
##
## V = cantidad de nodos, E = cantidad de aristas:
##   agregar_nodo / agregar_arista / peso / tiene_arista ... O(1) promedio
##   quitar_nodo ........................................... O(V)
##   recorrido_anchura (BFS) ............................... O(V + E)
##   camino_minimo (Dijkstra con cola de prioridad) ........ O((V + E) * V) con
##       nuestra cola de lista enlazada (insertar es O(n)); con un heap seria
##       O((V + E) log V). Para 5 a 10 nodos da igual.

var _ady := {}


## Agrega un nodo (si ya existe no hace nada).
func agregar_nodo(n) -> void:
	if not (n in _ady):
		_ady[n] = {}


## Verdadero si el nodo existe.
func tiene_nodo(n) -> bool:
	return n in _ady


## Quita un nodo y todas las aristas que entran o salen de el.
func quitar_nodo(n) -> void:
	if not (n in _ady):
		return
	_ady.erase(n)
	for otro in _ady:
		(_ady[otro] as Dictionary).erase(n)


## Agrega (o cambia) la arista a -> b con ese peso. Crea los nodos si faltan.
func agregar_arista(a, b, peso: float = 1.0) -> void:
	agregar_nodo(a)
	agregar_nodo(b)
	_ady[a][b] = peso


## Quita la arista a -> b.
func quitar_arista(a, b) -> void:
	if a in _ady:
		(_ady[a] as Dictionary).erase(b)


## Verdadero si existe la arista a -> b.
func tiene_arista(a, b) -> bool:
	return a in _ady and b in _ady[a]


## Peso de la arista a -> b (o `por_defecto` si no existe).
func peso(a, b, por_defecto: float = 0.0) -> float:
	if tiene_arista(a, b):
		return float(_ady[a][b])
	return por_defecto


## Nodos a los que se puede llegar directamente desde `a`.
func vecinos(a) -> Array:
	if not (a in _ady):
		return []
	return (_ady[a] as Dictionary).keys()


## Todos los nodos.
func nodos() -> Array:
	return _ady.keys()


## Cantidad de nodos (V).
func cantidad_nodos() -> int:
	return _ady.size()


## Cantidad de aristas (E).
func cantidad_aristas() -> int:
	var total := 0
	for n in _ady:
		total += (_ady[n] as Dictionary).size()
	return total


## Recorrido en ANCHURA (BFS) desde `origen`: devuelve los nodos alcanzables en
## el orden en que se visitan (primero los vecinos, luego los vecinos de estos...).
func recorrido_anchura(origen) -> Array:
	var orden: Array = []
	if not (origen in _ady):
		return orden
	var visto := {origen: true}
	var cola := ColaFifo.new()
	cola.encolar(origen)
	while not cola.esta_vacia():
		var n = cola.desencolar()
		orden.append(n)
		for v in vecinos(n):
			if not (v in visto):
				visto[v] = true
				cola.encolar(v)
	return orden


## Camino de MENOR COSTO de `origen` a `destino` (algoritmo de Dijkstra; los pesos
## son los costos y no pueden ser negativos). Devuelve {"costo": float, "camino":
## [nodos]}; si no hay camino, {"costo": INF, "camino": []}.
func camino_minimo(origen, destino) -> Dictionary:
	if not (origen in _ady) or not (destino in _ady):
		return {"costo": INF, "camino": []}
	var dist := {origen: 0.0}
	var previo := {}
	var hecho := {}
	var cola := ColaPrioridad.new(false)   # el de MENOR costo sale primero
	cola.insertar(origen, 0)
	while not cola.esta_vacia():
		var u = cola.desencolar()
		if u in hecho:
			continue
		hecho[u] = true
		if u == destino:
			break
		for v in vecinos(u):
			var nuevo: float = float(dist[u]) + peso(u, v)
			if not (v in dist) or nuevo < float(dist[v]):
				dist[v] = nuevo
				previo[v] = u
				cola.insertar(v, int(round(nuevo * 1000.0)))   # la cola usa enteros
	if not (destino in dist):
		return {"costo": INF, "camino": []}
	var camino: Array = [destino]
	var actual = destino
	while actual != origen:
		actual = previo[actual]
		camino.push_front(actual)
	return {"costo": float(dist[destino]), "camino": camino}
