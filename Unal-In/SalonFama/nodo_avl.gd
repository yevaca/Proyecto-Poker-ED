class_name NodoAVL
extends RefCounted
## Nodo del arbol AVL del Salon de la Fama.
##
## Guarda la CLAVE de ordenamiento (victorias, partidas, nombre) y dos datos
## que se mantienen en cada insercion/borrado/rotacion:
##   - altura:  para calcular el factor de balance (altura der - altura izq).
##   - tamano:  cuantos nodos hay en el subarbol (este incluido). Con el se
##              responde "¿que puesto tiene este jugador?" en O(log n) sin
##              recorrer el arbol: al bajar, cada vez que se va a la izquierda
##              se suman los nodos del subarbol derecho, que son mejores.

var victorias: int
var partidas: int
var nombre: String
var izq: NodoAVL = null
var der: NodoAVL = null
var altura := 1
var tamano := 1


func _init(v: int, p: int, n: String) -> void:
	victorias = v
	partidas = p
	nombre = n


## Compara la clave de este nodo con otra. Devuelve -1 si ESTE es PEOR que la
## otra, 1 si es MEJOR y 0 si es la misma clave. Orden de "mejor":
##   1. mas victorias;  2. (empate) menos partidas jugadas;
##   3. (empate) nombre primero en orden alfabetico (A antes que Z).
## El mejor jugador queda en el extremo derecho del arbol.
static func comparar(v1: int, p1: int, n1: String, v2: int, p2: int, n2: String) -> int:
	if v1 != v2:
		return 1 if v1 > v2 else -1
	if p1 != p2:
		return 1 if p1 < p2 else -1
	if n1 == n2:
		return 0
	# El nombre se compara como texto, sin distinguir mayusculas; si solo
	# difieren en ellas se desempata con la comparacion exacta.
	var a := n1.to_lower()
	var b := n2.to_lower()
	if a != b:
		return 1 if a < b else -1
	return 1 if n1 < n2 else -1
