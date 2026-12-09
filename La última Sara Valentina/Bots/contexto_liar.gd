class_name ContextoLiar
extends RefCounted
## Lo que un bot SABE al decidir (solo informacion legitima: su mano, lo que se
## ha jugado y los estados publicos). Los arboles de decision hacen preguntas
## sobre estos campos.

var tipo_mesa := 0
var mano: Array = []               # CartaLiar (para elegir cuales jugar)
var mis_cartas := 5                # tamano de la mano
var mis_cartas_buenas := 0         # cuantas valen como el tipo de la mesa
var hay_jugada_previa := false     # false = primer turno de la ronda (no puede acusar)
var cartas_jugadas_rival := 0      # cuantas cartas jugo el jugador anterior
var camaras_restantes := 6         # camaras sin disparar de MI revolver
var camaras_rival := 6             # idem del jugador anterior
var vivos := 4
var buenas_desconocidas := 0       # cartas buenas que no he visto
var cartas_desconocidas := 0       # cartas que no he visto
var imposible := false             # la jugada previa no puede ser verdad (certeza)
var prob_mentira := 0.0            # P(el rival mintio), por conteo (hipergeometrica)
var sospecha := 0.0                # sospecha segun el grafo (historial del rival)
var cartas_rival_antes := 5        # cartas que tenia el rival ANTES de jugar (publico: mano actual + jugadas)
var prob_estrategica := 0.0        # P(mintio) suponiendo que el rival juega honesto cuando puede


## Probabilidad de que `n` cartas jugadas sean TODAS validas, sabiendo que entre
## las `desconocidas` hay `buenas` validas (sacadas sin reemplazo):
##   P = (G/U) * ((G-1)/(U-1)) * ... * ((G-n+1)/(U-n+1))
## Devuelve 0 si no hay suficientes buenas (la jugada es imposible).
static func prob_todas_validas(buenas: int, desconocidas: int, n: int) -> float:
	if n <= 0:
		return 1.0
	if buenas < n or desconocidas < n:
		return 0.0
	var p := 1.0
	for i in range(n):
		p *= float(buenas - i) / float(desconocidas - i)
	return p


## Combinaciones C(n, k) como numero real (n pequeno).
static func comb(n: int, k: int) -> float:
	if k < 0 or k > n:
		return 0.0
	var r := 1.0
	for i in range(k):
		r = r * float(n - i) / float(i + 1)
	return r


## Probabilidad de que una mano de `mano` cartas, sacada de `desconocidas` cartas
## entre las que hay `buenas` validas, tenga AL MENOS `n` validas
## (hipergeometrica acumulada): lo que hacia falta para jugar honesto.
static func prob_poder_honesto(buenas: int, desconocidas: int, mano: int, n: int) -> float:
	if n <= 0:
		return 1.0
	if desconocidas <= 0 or mano > desconocidas:
		return 0.0
	var total := comb(desconocidas, mano)
	var p := 0.0
	for k in range(n, mini(mano, buenas) + 1):
		p += comb(buenas, k) * comb(desconocidas - buenas, mano - k) / total
	return p


## Calcula prob_mentira, prob_estrategica e imposible a partir de los campos de conteo.
## prob_mentira trata las cartas jugadas como sacadas al azar; prob_estrategica es
## mas fina: un rival que PUEDE jugar honesto casi siempre lo hace, asi que solo
## miente seguro cuando su mano no tenia suficientes cartas buenas, o con una
## probabilidad `f` (su "farol", estimada con el grafo de sospechas).
func calcular_probabilidades() -> void:
	var p := prob_todas_validas(buenas_desconocidas, cartas_desconocidas, cartas_jugadas_rival)
	prob_mentira = 1.0 - p
	var podia := prob_poder_honesto(buenas_desconocidas, cartas_desconocidas,
			cartas_rival_antes, cartas_jugadas_rival)
	var f := clampf(0.5 * sospecha, 0.0, 0.5)
	prob_estrategica = 1.0 - podia * (1.0 - f)
	imposible = hay_jugada_previa and cartas_jugadas_rival > 0 and buenas_desconocidas < cartas_jugadas_rival
