class_name GrafoEstados
extends RefCounted
## Las FASES de una ronda como un grafo dirigido: cada fase es un nodo y cada
## flecha es una transicion permitida. La partida solo puede avanzar siguiendo
## una flecha, asi que es imposible, por ejemplo, disparar sin haber acusado.
##
##   REPARTO -> TURNO -> TURNO (juega y pasa al siguiente)
##                    -> REVELACION (alguien acusa) -> DISPARO -> REPARTO (nueva ronda)
##                                                             -> FIN (queda uno)
##
## Ademas el juego muestra este grafo en una esquina con la fase actual iluminada.

enum Fase { REPARTO, TURNO, REVELACION, DISPARO, FIN }

var grafo := GrafoDirigido.new()


func _init() -> void:
	for f in Fase.values():
		grafo.agregar_nodo(f)
	grafo.agregar_arista(Fase.REPARTO, Fase.TURNO)
	grafo.agregar_arista(Fase.TURNO, Fase.TURNO)
	grafo.agregar_arista(Fase.TURNO, Fase.REVELACION)
	grafo.agregar_arista(Fase.REVELACION, Fase.DISPARO)
	grafo.agregar_arista(Fase.DISPARO, Fase.REPARTO)
	grafo.agregar_arista(Fase.DISPARO, Fase.FIN)


## Verdadero si se puede pasar de una fase a otra.
func puede_ir(desde: int, hasta: int) -> bool:
	return grafo.tiene_arista(desde, hasta)


## Fases a las que se puede pasar desde `f`.
func siguientes(f: int) -> Array:
	return grafo.vecinos(f)


## Nombre en espanol de una fase.
static func nombre(f: int) -> String:
	match f:
		Fase.REPARTO: return "Reparto"
		Fase.TURNO: return "Turno"
		Fase.REVELACION: return "Revelación"
		Fase.DISPARO: return "Disparo"
	return "Fin"
