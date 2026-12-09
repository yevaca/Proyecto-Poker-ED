class_name SalonFama
extends RefCounted
## Une los perfiles (diccionario) con el ranking (AVL).
##
## El AVL NO se guarda en disco: se RECONSTRUYE al iniciar a partir del JSON de
## perfiles. Las claves se insertan en orden mezclado (semilla fija) y no en el
## orden del archivo: asi se ejercitan las rotaciones y el arbol queda
## balanceado aunque el archivo estuviera ordenado.
## Solo aparecen jugadores con al menos una partida clasificatoria.

var perfiles := Perfiles.new()
var arbol := ArbolAVL.new()
var ruta: String


func _init(ruta_perfiles: String = Perfiles.RUTA_POR_DEFECTO) -> void:
	ruta = ruta_perfiles
	perfiles.cargar(ruta)
	reconstruir()


## Vuelve a armar el arbol AVL desde los perfiles guardados.
func reconstruir() -> void:
	arbol = ArbolAVL.new()
	var nombres: Array = perfiles.perfiles.keys()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	# Barajar (Fisher-Yates) para no insertar en un orden "bonito".
	for i in range(nombres.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t = nombres[i]
		nombres[i] = nombres[j]
		nombres[j] = t
	for n in nombres:
		var d := perfiles.obtener(n)
		if int(d["partidas"]) > 0:
			arbol.insertar(int(d["victorias"]), int(d["partidas"]), n)


## Registra el resultado de UNA partida clasificatoria (victoria, derrota o
## abandono = partida jugada sin victoria). Pasos: buscar datos viejos en el
## diccionario (O(1)), quitar el nodo viejo del AVL, actualizar y reinsertar.
func registrar_resultado(nombre: String, gano: bool) -> void:
	if not perfiles.existe(nombre):
		return
	var antes := perfiles.sumar_partida(nombre, gano)
	if int(antes["partidas"]) > 0:
		arbol.eliminar(int(antes["victorias"]), int(antes["partidas"]), nombre)
	var ahora := perfiles.obtener(nombre)
	arbol.insertar(int(ahora["victorias"]), int(ahora["partidas"]), nombre)
	perfiles.guardar(ruta)


## Los mejores `cantidad` jugadores del ranking (puesto, nombre, victorias, partidas).
func top(cantidad: int = 10) -> Array:
	return arbol.top(cantidad)


## Puesto del jugador (1 = mejor) o -1 si aun no ha jugado ninguna partida.
func puesto(nombre: String) -> int:
	var d := perfiles.obtener(nombre)
	if d.is_empty() or int(d["partidas"]) == 0:
		return -1
	return arbol.puesto(int(d["victorias"]), int(d["partidas"]), nombre)
