class_name GrafoSala
extends RefCounted
## Mapa de PUNTOS DE CAMARA de la sala como un grafo no dirigido (cada conexion se
## guarda en los dos sentidos) con pesos = distancia en metros.
##
## Nodos: "centro" (vista general sobre la mesa), "revolver" (primer plano del
## arma) y "silla_i" (frente a cada jugador). Conexiones: cada silla con sus dos
## vecinas, con el centro; y el centro con el revolver.
##
## Cuando cambia el protagonista, la camara viaja por el CAMINO MINIMO (Dijkstra)
## entre su punto actual y el nuevo, pasando por los puntos intermedios.

var grafo := GrafoDirigido.new()
var posiciones := {}   # nodo -> Vector3


## Construye el mapa para `n` asientos en una elipse de radios (rx, rz) y camara
## a la altura `alto`. El revolver esta en el centro de la mesa.
static func crear(n: int, rx: float, rz: float, alto: float, centro: Vector3 = Vector3.INF) -> GrafoSala:
	var g := GrafoSala.new()
	g.posiciones["centro"] = centro if centro != Vector3.INF else Vector3(0, alto * 1.9, rz * 0.2)
	g.posiciones["revolver"] = Vector3(0, alto * 0.8, rz * 0.55)
	for i in range(n):
		var ang := PI / 2.0 + TAU * float(i) / float(n)   # silla 0 al frente (hacia +z)
		g.posiciones["silla_%d" % i] = Vector3(cos(ang) * rx * 1.25, alto, sin(ang) * rz * 1.25)
	g._conectar("centro", "revolver")
	for i in range(n):
		g._conectar("silla_%d" % i, "centro")
		g._conectar("silla_%d" % i, "silla_%d" % ((i + 1) % n))
	return g


func _conectar(a: String, b: String) -> void:
	var d: float = (posiciones[a] as Vector3).distance_to(posiciones[b])
	grafo.agregar_arista(a, b, d)
	grafo.agregar_arista(b, a, d)


## Puntos por los que pasa la camara para ir de `desde` a `hasta`.
func ruta(desde: String, hasta: String) -> Array:
	return grafo.camino_minimo(desde, hasta)["camino"]
