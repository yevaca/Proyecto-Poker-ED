class_name ArbolAVL
extends RefCounted
## Arbol AVL (autobalanceado) para el Salon de la Fama. Implementacion propia.
##
## Por que un AVL: el ranking cambia despues de CADA partida clasificatoria
## (un jugador sube, baja o entra) y hay que poder mostrar el top 10 y el
## puesto de un jugador en cualquier momento. Un AVL mantiene la diferencia de
## alturas de los hijos de cada nodo en {-1, 0, 1}, asi que su altura es
## O(log n) siempre; un arbol binario de busqueda normal puede degenerar en una
## lista (O(n)) si los jugadores entran ya ordenados.
##
## Operaciones (n = jugadores):
##   insertar / eliminar / buscar ............ O(log n)
##   puesto (rango) de un jugador ............ O(log n)  (usa `tamano`)
##   top N (recorrido inorden inverso) ....... O(log n + N)
## Propiedad aprovechada: la CLAVE es un orden total (victorias, -partidas,
## nombre), asi el mejor jugador es el nodo mas a la derecha.
##
## Cuatro rotaciones para rebalancear: LL y RR (rotacion simple) y LR y RL
## (rotacion doble, dos rotaciones simples).

var raiz: NodoAVL = null
var rotaciones := 0 # contador, solo para mostrar en la defensa


## Cantidad de jugadores en el arbol.
func tamano() -> int:
	return _tam(raiz)


## Altura del arbol (siempre O(log n)).
func altura() -> int:
	return _alt(raiz)


## Verdadero si no hay jugadores.
func esta_vacio() -> bool:
	return raiz == null


# --- Utilidades de altura y tamano (el nodo nulo vale 0) ---
func _alt(n: NodoAVL) -> int:
	return 0 if n == null else n.altura


func _tam(n: NodoAVL) -> int:
	return 0 if n == null else n.tamano


func _actualizar(n: NodoAVL) -> void:
	n.altura = 1 + maxi(_alt(n.izq), _alt(n.der))
	n.tamano = 1 + _tam(n.izq) + _tam(n.der)


func _balance(n: NodoAVL) -> int:
	return _alt(n.der) - _alt(n.izq)


# --- Rotaciones ---
## Rotacion simple a la derecha (caso LL: el desbalance esta en izq-izq).
func _rotar_derecha(y: NodoAVL) -> NodoAVL:
	var x: NodoAVL = y.izq
	y.izq = x.der
	x.der = y
	_actualizar(y)
	_actualizar(x)
	rotaciones += 1
	return x


## Rotacion simple a la izquierda (caso RR: desbalance der-der).
func _rotar_izquierda(x: NodoAVL) -> NodoAVL:
	var y: NodoAVL = x.der
	x.der = y.izq
	y.izq = x
	_actualizar(x)
	_actualizar(y)
	rotaciones += 1
	return y


## Deja el subarbol balanceado y devuelve su nueva raiz.
func _rebalancear(n: NodoAVL) -> NodoAVL:
	_actualizar(n)
	var b := _balance(n)
	if b < -1: # pesado a la izquierda
		if _balance(n.izq) > 0: # caso LR: primero se corrige el hijo
			n.izq = _rotar_izquierda(n.izq)
		return _rotar_derecha(n) # LL
	if b > 1: # pesado a la derecha
		if _balance(n.der) < 0: # caso RL
			n.der = _rotar_derecha(n.der)
		return _rotar_izquierda(n) # RR
	return n


# --- Insertar ---
## Devuelve false si ya habia un nodo con exactamente esa clave.
func insertar(victorias: int, partidas: int, nombre: String) -> bool:
	var antes := tamano()
	raiz = _insertar(raiz, victorias, partidas, nombre)
	return tamano() > antes


func _insertar(n: NodoAVL, v: int, p: int, nom: String) -> NodoAVL:
	if n == null:
		return NodoAVL.new(v, p, nom)
	var c := NodoAVL.comparar(v, p, nom, n.victorias, n.partidas, n.nombre)
	if c < 0:
		n.izq = _insertar(n.izq, v, p, nom)
	elif c > 0:
		n.der = _insertar(n.der, v, p, nom)
	else:
		return n # clave repetida: no se inserta
	return _rebalancear(n)


# --- Eliminar ---
func eliminar(victorias: int, partidas: int, nombre: String) -> bool:
	var antes := tamano()
	raiz = _eliminar(raiz, victorias, partidas, nombre)
	return tamano() < antes


func _eliminar(n: NodoAVL, v: int, p: int, nom: String) -> NodoAVL:
	if n == null:
		return null
	var c := NodoAVL.comparar(v, p, nom, n.victorias, n.partidas, n.nombre)
	if c < 0:
		n.izq = _eliminar(n.izq, v, p, nom)
	elif c > 0:
		n.der = _eliminar(n.der, v, p, nom)
	else:
		if n.izq == null:
			return n.der
		if n.der == null:
			return n.izq
		# Dos hijos: se reemplaza por su sucesor (el menor del subarbol derecho).
		var s: NodoAVL = n.der
		while s.izq != null:
			s = s.izq
		n.victorias = s.victorias
		n.partidas = s.partidas
		n.nombre = s.nombre
		n.der = _eliminar(n.der, s.victorias, s.partidas, s.nombre)
	return _rebalancear(n)


# --- Buscar ---
func buscar(victorias: int, partidas: int, nombre: String) -> NodoAVL:
	var n := raiz
	while n != null:
		var c := NodoAVL.comparar(victorias, partidas, nombre, n.victorias, n.partidas, n.nombre)
		if c == 0:
			return n
		n = n.izq if c < 0 else n.der
	return null


# --- Puesto (rango) ---
## Puesto 1 = el mejor. Devuelve -1 si la clave no esta en el arbol. O(log n).
func puesto(victorias: int, partidas: int, nombre: String) -> int:
	var mejores := 0
	var n := raiz
	while n != null:
		var c := NodoAVL.comparar(victorias, partidas, nombre, n.victorias, n.partidas, n.nombre)
		if c == 0:
			return mejores + _tam(n.der) + 1
		if c < 0:
			mejores += _tam(n.der) + 1 # el nodo y todo su subarbol derecho son mejores
			n = n.izq
		else:
			n = n.der
	return -1


# --- Top N ---
## Los `cantidad` mejores, del puesto 1 en adelante. Recorrido inorden INVERSO
## (derecha, nodo, izquierda) que se detiene al juntar `cantidad`.
## Cada elemento: {"puesto", "nombre", "victorias", "partidas"}.
func top(cantidad: int) -> Array:
	var res: Array = []
	_top(raiz, cantidad, res)
	return res


func _top(n: NodoAVL, cantidad: int, res: Array) -> void:
	if n == null or res.size() >= cantidad:
		return
	_top(n.der, cantidad, res)
	if res.size() < cantidad:
		res.append({"puesto": res.size() + 1, "nombre": n.nombre,
				"victorias": n.victorias, "partidas": n.partidas})
		_top(n.izq, cantidad, res)


# --- Verificacion (para pruebas) ---
## Comprueba orden, alturas, tamanos y balance de todo el arbol.
func es_valido() -> bool:
	return _valido(raiz, null, null)


func _valido(n: NodoAVL, menor: NodoAVL, mayor: NodoAVL) -> bool:
	if n == null:
		return true
	if menor != null and NodoAVL.comparar(n.victorias, n.partidas, n.nombre, menor.victorias, menor.partidas, menor.nombre) <= 0:
		return false
	if mayor != null and NodoAVL.comparar(n.victorias, n.partidas, n.nombre, mayor.victorias, mayor.partidas, mayor.nombre) >= 0:
		return false
	if n.altura != 1 + maxi(_alt(n.izq), _alt(n.der)) or n.tamano != 1 + _tam(n.izq) + _tam(n.der):
		return false
	if absi(_balance(n)) > 1:
		return false
	return _valido(n.izq, menor, n) and _valido(n.der, n, mayor)
