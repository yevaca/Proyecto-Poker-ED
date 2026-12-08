class_name AnalisisMano
extends RefCounted
## Convierte las cartas del bot en dos numeros entre 0 y 1 que el arbol de
## decision entiende: FUERZA (que tan buena es la mano hoy) y POTENCIAL (que tan
## probable es que mejore: color o escalera por completar).

const MAX_CHEN := 20.0


## Fuerza de la mano (0..1). Preflop usa la formula de Chen; despues del flop
## usa la categoria que entrega el Evaluador.
static func fuerza(mano: Array, mesa: Array) -> float:
	if mesa.size() < 3:
		return _fuerza_preflop(mano)
	return _fuerza_postflop(mano, mesa)


## Formula de Chen: puntaje rapido de una mano inicial. Rango -1..20, se
## normaliza a 0..1.
static func chen(mano: Array) -> float:
	var a: int = mano[0].valor
	var b: int = mano[1].valor
	var alta := maxi(a, b)
	var baja := mini(a, b)
	var puntos := _puntos_carta(alta)
	if a == b:
		puntos = maxf(puntos * 2.0, 5.0)
	else:
		if mano[0].palo == mano[1].palo:
			puntos += 2.0
		var hueco := alta - baja - 1
		match hueco:
			1: puntos -= 1.0
			2: puntos -= 2.0
			3: puntos -= 4.0
		if hueco >= 4:
			puntos -= 5.0
		# Bonus por conectadas bajas (se pueden completar escaleras).
		if hueco <= 1 and alta < 12:
			puntos += 1.0
	return ceilf(puntos)


static func _puntos_carta(v: int) -> float:
	match v:
		14: return 10.0
		13: return 8.0
		12: return 7.0
		11: return 6.0
	return v / 2.0


static func _fuerza_preflop(mano: Array) -> float:
	return clampf((chen(mano) + 1.0) / (MAX_CHEN + 1.0), 0.0, 1.0)


@warning_ignore("integer_division")
static func _fuerza_postflop(mano: Array, mesa: Array) -> float:
	var todas: Array = []
	todas.append_array(mano)
	todas.append_array(mesa)
	var puntaje := Evaluador.evaluar(todas)
	var cat := Evaluador.categoria(puntaje)
	# Si la categoria ya la da la mesa sola (pareja, doble pareja o trio en el
	# tablero) y mis cartas no la mejoran, no tengo nada propio: es "carta alta".
	if cat <= Evaluador.TRIO and mesa.size() >= 3 and Evaluador.categoria(Evaluador.evaluar(mesa)) == cat:
		return 0.08
	var d1 := (puntaje / 50625) % 15 # carta mas importante del desempate (2..14)
	var alto := (d1 - 2) / 12.0
	match cat:
		Evaluador.ALTA: return 0.05 + 0.10 * alto
		Evaluador.PAR: return 0.30 + 0.20 * alto
		Evaluador.DOBLE_PAR: return 0.60 + 0.08 * alto
		Evaluador.TRIO: return 0.72
		Evaluador.ESCALERA: return 0.80
		Evaluador.COLOR: return 0.85
		Evaluador.FULL: return 0.92
		Evaluador.POKER: return 0.97
	return 1.0


## Potencial de mejora (0..1): outs * 4 % en el flop, * 2 % en el turn
## (la "regla del 4 y el 2"). Solo cuenta proyectos que usan una carta propia.
static func potencial(mano: Array, mesa: Array) -> float:
	if mesa.size() < 3 or mesa.size() >= 5:
		return 0.0
	var todas: Array = []
	todas.append_array(mano)
	todas.append_array(mesa)
	if Evaluador.categoria(Evaluador.evaluar(todas)) >= Evaluador.ESCALERA:
		return 0.0 # ya esta hecha
	var outs := 0
	# Proyecto de color: 4 cartas del mismo palo y una es nuestra.
	outs += _outs_color(mano, todas)
	outs += _outs_escalera(todas)
	var factor := 0.04 if mesa.size() == 3 else 0.02
	return clampf(outs * factor, 0.0, 1.0)


static func _outs_color(mano: Array, todas: Array) -> int:
	var por_palo := {}
	for c in todas:
		por_palo[c.palo] = int(por_palo.get(c.palo, 0)) + 1
	for c in mano:
		if int(por_palo[c.palo]) == 4:
			return 9
	return 0


## Cuantos valores completan una escalera (x4 cartas cada uno).
static func _outs_escalera(todas: Array) -> int:
	var tiene := {}
	for c in todas:
		tiene[c.valor] = true
		if c.valor == 14:
			tiene[1] = true # el As tambien vale 1
	var completan := 0
	for v in range(2, 15):
		if tiene.has(v):
			continue
		var con := tiene.duplicate()
		con[v] = true
		if v == 14:
			con[1] = true
		if _hay_escalera(con):
			completan += 1
	return completan * 4


static func _hay_escalera(valores: Dictionary) -> bool:
	for inicio in range(1, 11):
		var ok := true
		for k in range(5):
			if not valores.has(inicio + k):
				ok = false
				break
		if ok:
			return true
	return false
