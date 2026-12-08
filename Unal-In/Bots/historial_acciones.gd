class_name HistorialAcciones
extends RefCounted
## Historial de las ultimas acciones de cada jugador HUMANO.
##
## Es un DICCIONARIO `nombre -> ColaCircular` (la estructura de la 1.a entrega
## reutilizada como ventana deslizante de las ultimas VENTANA acciones).
## Por que un diccionario: se busca al jugador por nombre en O(1) en cada
## decision del bot. Por que una cola circular: al llenarse se saca la accion
## mas vieja y entra la nueva, siempre en O(1).
##
## Lo usa el bot dificil para saber si sus rivales humanos suben mucho.

const VENTANA := 10

var _por_jugador := {} # String -> ColaCircular de enteros (Partida.TipoAccion)


## Conecta el historial a la partida: solo registra jugadores humanos.
func conectar(partida: Partida) -> void:
	partida.accion_realizada.connect(_on_accion)


func _on_accion(jugador: Jugador, tipo: int, _monto: int) -> void:
	if jugador.es_bot:
		return
	registrar(jugador.nombre, tipo)


## Anota la accion de un jugador en una cola circular con sus ultimas acciones (las mas viejas salen).
func registrar(nombre: String, tipo: int) -> void:
	if not _por_jugador.has(nombre):
		_por_jugador[nombre] = ColaCircular.new(VENTANA)
	var cola: ColaCircular = _por_jugador[nombre]
	if cola.esta_llena():
		cola.desencolar()
	cola.encolar(tipo)


## Cuantas acciones registradas tiene un jugador.
func cantidad(nombre: String) -> int:
	if not _por_jugador.has(nombre):
		return 0
	var cola: ColaCircular = _por_jugador[nombre]
	return cola.tamano()


## Fraccion (0..1) de las ultimas acciones que fueron subidas o all-in.
## Recorre la cola sacando y volviendo a meter cada elemento (sin copiarla).
func frecuencia_subidas(nombre: String) -> float:
	if not _por_jugador.has(nombre):
		return 0.0
	var cola: ColaCircular = _por_jugador[nombre]
	var n := cola.tamano()
	if n == 0:
		return 0.0
	var subidas := 0
	for i in range(n):
		var t: int = cola.desencolar()
		if t == Partida.TipoAccion.SUBIR or t == Partida.TipoAccion.ALL_IN:
			subidas += 1
		cola.encolar(t)
	return float(subidas) / float(n)


## Borra todo el historial (se usa al empezar una partida nueva).
func olvidar_todo() -> void:
	_por_jugador.clear()
