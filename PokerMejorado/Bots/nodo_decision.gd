class_name NodoDecision
extends RefCounted
## Nodo de un ARBOL DE DECISION (arbol binario).
##
## - Un nodo interno hace una pregunta sobre la situacion del bot y tiene dos
##   hijos: `si` y `no`.
## - Una hoja ya no pregunta nada: guarda los PESOS base de las tres acciones
##   (retirarse, igualar, subir) y el tamano de subida sugerido.
##
## Por que un arbol y no una cadena de if/else: la decision es una secuencia de
## preguntas donde cada respuesta descarta ramas enteras, y eso es justo un
## recorrido de la raiz a una hoja (costo = profundidad, no numero de reglas).
## Ademas el arbol es DATOS: se puede imprimir (`a_texto`), contar, medir y
## cambiar de dificultad sin tocar la logica que lo recorre.

## Preguntas que puede hacer un nodo. `umbral` es el valor de comparacion.
enum Pregunta {
	FUERZA_MAYOR_IGUAL,   # fuerza de la mano >= umbral
	HAY_APUESTA,          # hay algo que igualar
	APUESTA_GRANDE,       # (lo que hay que igualar / bote) >= umbral
	ODDS_FAVORABLES,      # (equidad estimada - costo de igualar) >= umbral
	ETAPA_MAYOR_IGUAL,    # 0 preflop, 1 flop, 2 turn, 3 river
	POTENCIAL_ALTO,       # potencial de proyecto (color/escalera) >= umbral
	POSICION_TARDIA,      # posicion en la mesa >= umbral (1 = dealer, actua ultimo)
	POCOS_RIVALES,        # rivales activos <= umbral
	PILA_CORTA,           # mi pila / pila promedio de los rivales <= umbral
	COMPROMETIDO,         # (lo que hay que igualar / mi pila) >= umbral
	RIVAL_AGRESIVO,       # frecuencia de subidas de rivales humanos >= umbral
	EQUIDAD_MAYOR_IGUAL,  # probabilidad de ganar (simulada en dificil) >= umbral
	POCAS_CIEGAS,         # mi pila / ciega grande <= umbral (pila corta: sube o se retira)
}

## Tamano de la subida que sugiere una hoja.
enum Tamano { MINIMO, MEDIA, BOTE, ALL_IN }

var es_hoja := false

# --- Nodo interno ---
var pregunta: int = Pregunta.HAY_APUESTA
var umbral := 0.0
var si: NodoDecision = null
var no: NodoDecision = null

# --- Hoja ---
## x = peso de retirarse, y = peso de igualar/check, z = peso de subir.
var pesos := Vector3.ZERO
var tamano: int = Tamano.MINIMO
var etiqueta := ""


## Crea un nodo interno: una pregunta con su umbral y los subarboles de si y no.
static func preguntar(p: int, u: float, rama_si: NodoDecision, rama_no: NodoDecision) -> NodoDecision:
	var n := NodoDecision.new()
	n.pregunta = p
	n.umbral = u
	n.si = rama_si
	n.no = rama_no
	return n


## Crea una hoja: los pesos base de retirarse, igualar y subir, y el tamano de la subida.
static func crear_hoja(retirarse: float, igualar: float, subir: float, t: int, nombre: String) -> NodoDecision:
	var n := NodoDecision.new()
	n.es_hoja = true
	n.pesos = Vector3(retirarse, igualar, subir)
	n.tamano = t
	n.etiqueta = nombre
	return n


## Baja desde este nodo hasta una hoja respondiendo las preguntas.
func decidir_hoja(ctx: ContextoBot) -> NodoDecision:
	var actual: NodoDecision = self
	while not actual.es_hoja:
		if _responder(actual.pregunta, actual.umbral, ctx):
			actual = actual.si
		else:
			actual = actual.no
	return actual


static func _responder(p: int, u: float, ctx: ContextoBot) -> bool:
	match p:
		Pregunta.FUERZA_MAYOR_IGUAL: return ctx.fuerza >= u
		Pregunta.HAY_APUESTA: return ctx.a_igualar > 0
		Pregunta.APUESTA_GRANDE: return ctx.ratio_apuesta >= u
		Pregunta.ODDS_FAVORABLES: return ctx.equidad_estimada() - ctx.pot_odds >= u
		Pregunta.ETAPA_MAYOR_IGUAL: return ctx.etapa >= int(u)
		Pregunta.POTENCIAL_ALTO: return ctx.potencial >= u
		Pregunta.POSICION_TARDIA: return ctx.posicion >= u
		Pregunta.POCOS_RIVALES: return ctx.rivales_activos <= int(u)
		Pregunta.PILA_CORTA: return ctx.pila_relativa <= u
		Pregunta.COMPROMETIDO: return ctx.fraccion_pila >= u
		Pregunta.RIVAL_AGRESIVO: return ctx.frecuencia_subidas_rivales >= u
		Pregunta.EQUIDAD_MAYOR_IGUAL: return ctx.equidad_estimada() >= u
		Pregunta.POCAS_CIEGAS: return ctx.pila_en_ciegas <= u
	return false


# ---------------------------------------------------------------------------
#  Medidas del arbol (para pruebas y para mostrarlo en la defensa)
# ---------------------------------------------------------------------------

## Cantidad total de nodos del arbol (internos y hojas).
func contar_nodos() -> int:
	if es_hoja:
		return 1
	return 1 + si.contar_nodos() + no.contar_nodos()


## Cantidad de hojas (situaciones finales) del arbol.
func contar_hojas() -> int:
	if es_hoja:
		return 1
	return si.contar_hojas() + no.contar_hojas()


## Altura del arbol: el maximo de preguntas que hay que responder hasta una hoja.
func profundidad() -> int:
	if es_hoja:
		return 1
	return 1 + maxi(si.profundidad(), no.profundidad())


## Dibuja el arbol como texto con sangria (para depurar y mostrarlo en la defensa).
func a_texto(nivel: int = 0) -> String:
	var sangria := "  ".repeat(nivel)
	if es_hoja:
		return "%s-> %s  [retirarse %.2f | igualar %.2f | subir %.2f]\n" % [
			sangria, etiqueta, pesos.x, pesos.y, pesos.z]
	var linea := "%s%s %s?\n" % [sangria, Pregunta.keys()[pregunta], str(umbral)]
	return linea + sangria + " sí:\n" + si.a_texto(nivel + 1) + sangria + " no:\n" + no.a_texto(nivel + 1)
