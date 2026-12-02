class_name BotLiar
extends RefCounted
## Cerebro de un bot. Cada turno responde DOS cosas:
##   1. ¿acuso al anterior o juego cartas?  -> arbol de decision del nivel + estilo.
##   2. si juega: ¿cuantas cartas y cuales? -> reglas del nivel (puede mentir).
## Todo lo que usa es informacion legitima (ver ContextoLiar).

const ESTILO_NEUTRO := {"desconfianza": 1.0, "audacia": 1.0, "farol": 0.2, "azar": 0.0}

var nivel: int
var nombre_estilo: String
var estilo: Dictionary
var rng := RandomNumberGenerator.new()
var arbol: NodoLiar


func _init(p_nivel: int, p_nombre_estilo: String, p_estilo: Dictionary, semilla: int = -1) -> void:
	nivel = p_nivel
	nombre_estilo = p_nombre_estilo
	estilo = p_estilo
	arbol = ArbolesLiar.construir(nivel)
	if semilla >= 0:
		rng.seed = semilla
	else:
		rng.randomize()


## Probabilidades finales (x = acusar, y = jugar) de una hoja con el estilo y el
## nivel dados, sin azar: la usa tambien la vista previa del menu de estilos.
static func distribucion(hoja: NodoLiar, _x: ContextoLiar, nivel: int, p: Dictionary) -> Vector2:
	var e := DificultadLiar.exponente(nivel)
	var a := pow(maxf(hoja.acusar * float(p.get("desconfianza", 1.0)), 0.0001), e)
	var j := pow(maxf(hoja.jugar, 0.0001), e)
	var pa := a / (a + j)
	var azar := float(p.get("azar", 0.0))
	pa = (1.0 - azar) * pa + azar * 0.5
	return Vector2(pa, 1.0 - pa)


## Decide la accion del turno. Devuelve {"acusar": bool, "indices": Array[int]}
## (los indices solo importan si no acusa).
func decidir(x: ContextoLiar) -> Dictionary:
	var acusar := false
	if not x.hay_jugada_previa:
		acusar = false                     # primer turno: no hay a quien acusar
	elif x.mis_cartas == 0:
		acusar = true                      # sin cartas: obligado a acusar
	else:
		var hoja := arbol.decidir_hoja(x)
		var d := distribucion(hoja, x, nivel, estilo)
		var ruido := DificultadLiar.ruido(nivel)
		var pa := clampf(d.x + rng.randf_range(-ruido, ruido), 0.0, 1.0)
		acusar = rng.randf() < pa
	if acusar:
		return {"acusar": true, "indices": []}
	return {"acusar": false, "indices": elegir_cartas(x)}


## Elige que cartas jugar (1 a 3 indices de la mano). Las "buenas" valen como el
## tipo de la mesa; jugar una mala es mentir.
func elegir_cartas(x: ContextoLiar) -> Array:
	var buenas: Array = []
	var malas: Array = []
	for i in range(x.mano.size()):
		if (x.mano[i] as CartaLiar).vale_como(x.tipo_mesa):
			buenas.append(i)
		else:
			malas.append(i)
	var audacia := float(estilo.get("audacia", 1.0))
	var farol := float(estilo.get("farol", 0.2))
	var maximo := mini(3, x.mano.size())

	# FACIL: casi no piensa. Juega 1 a 3 cartas y suele preferir las buenas, pero
	# sin cuidado: a veces miente sin querer.
	if nivel == DificultadLiar.Nivel.FACIL:
		var k := _cuantas(audacia, maximo)
		var orden := buenas + malas if rng.randf() < 0.5 else malas + buenas
		return orden.slice(0, k)

	var mentir := buenas.is_empty() or (not malas.is_empty() and rng.randf() < farol)
	if not mentir:
		# Juega cartas buenas (varias si es audaz).
		var k := mini(_cuantas(audacia, maximo), buenas.size())
		return buenas.slice(0, maxi(k, 1))

	# Va a mentir. Intermedio: 1 o 2 cartas malas. Dificil: 1 carta mala (la
	# mentira de una carta es la mas creible), salvo que sea la unica salida.
	var tope := 1
	if nivel == DificultadLiar.Nivel.INTERMEDIO and malas.size() > 1 and rng.randf() < 0.3 * audacia:
		tope = 2
	if nivel == DificultadLiar.Nivel.DIFICIL and malas.size() == x.mano.size() and malas.size() <= 2:
		tope = malas.size()    # mano vacia en el siguiente turno: se juega todo
	if malas.is_empty():
		return buenas.slice(0, 1)
	return malas.slice(0, mini(tope, malas.size()))


## 1, 2 o 3 cartas con mas probabilidad de varias si la audacia es alta.
func _cuantas(audacia: float, maximo: int) -> int:
	var r := rng.randf()
	var p2 := clampf(0.30 * audacia, 0.0, 0.7)
	var p3 := clampf(0.10 * audacia, 0.0, 0.3)
	var k := 1
	if r < p3:
		k = 3
	elif r < p3 + p2:
		k = 2
	return mini(k, maximo)
