class_name NodoLiar
extends RefCounted
## Nodo de un ARBOL BINARIO DE DECISION.
##   - Nodo interno: una `pregunta` sobre el contexto con un `umbral`; si la
##     respuesta es SI se baja por `si`, si no por `no`.
##   - Hoja: pesos de las dos acciones posibles, `acusar` y `jugar`.

enum Pregunta {
	PROB_MENTIRA_MAYOR_IGUAL,      # P(mintio) segun el conteo de cartas
	SOSPECHA_MAYOR_IGUAL,          # sospecha del grafo sobre el rival
	PROB_ESTRATEGICA_MAYOR_IGUAL,  # P(mintio) suponiendo rival honesto si puede
	JUGADAS_RIVAL_MAYOR_IGUAL,     # cuantas cartas jugo el rival
	CAMARAS_MENOR_IGUAL,           # camaras que le quedan a mi revolver
	CAMARAS_RIVAL_MENOR_IGUAL,     # camaras que le quedan al rival
	MIS_BUENAS_MAYOR_IGUAL,        # cartas buenas en mi mano
	IMPOSIBLE,                     # la jugada previa es imposible
}

var pregunta := -1
var umbral := 0.0
var si: NodoLiar = null
var no: NodoLiar = null
var es_hoja := false
var acusar := 0.0
var jugar := 0.0


static func hoja(p_acusar: float, p_jugar: float) -> NodoLiar:
	var n := NodoLiar.new()
	n.es_hoja = true
	n.acusar = p_acusar
	n.jugar = p_jugar
	return n


static func pregunta_nodo(p: int, p_umbral: float, p_si: NodoLiar, p_no: NodoLiar) -> NodoLiar:
	var n := NodoLiar.new()
	n.pregunta = p
	n.umbral = p_umbral
	n.si = p_si
	n.no = p_no
	return n


## Responde la pregunta de este nodo con los datos del contexto.
func responder(x: ContextoLiar) -> bool:
	match pregunta:
		Pregunta.PROB_MENTIRA_MAYOR_IGUAL: return x.prob_mentira >= umbral
		Pregunta.SOSPECHA_MAYOR_IGUAL: return x.sospecha >= umbral
		Pregunta.PROB_ESTRATEGICA_MAYOR_IGUAL: return x.prob_estrategica >= umbral
		Pregunta.JUGADAS_RIVAL_MAYOR_IGUAL: return x.cartas_jugadas_rival >= int(umbral)
		Pregunta.CAMARAS_MENOR_IGUAL: return x.camaras_restantes <= int(umbral)
		Pregunta.CAMARAS_RIVAL_MENOR_IGUAL: return x.camaras_rival <= int(umbral)
		Pregunta.MIS_BUENAS_MAYOR_IGUAL: return x.mis_cartas_buenas >= int(umbral)
		Pregunta.IMPOSIBLE: return x.imposible
	return false


## Baja por el arbol desde este nodo hasta una hoja. O(h), h = altura.
func decidir_hoja(x: ContextoLiar) -> NodoLiar:
	var n := self
	while not n.es_hoja:
		n = n.si if n.responder(x) else n.no
	return n


## Cantidad de nodos del arbol (internos + hojas).
func contar_nodos() -> int:
	if es_hoja:
		return 1
	return 1 + si.contar_nodos() + no.contar_nodos()


## Altura (cantidad de preguntas en el camino mas largo).
func altura() -> int:
	if es_hoja:
		return 0
	return 1 + maxi(si.altura(), no.altura())
