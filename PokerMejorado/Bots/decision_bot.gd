class_name DecisionBot
extends RefCounted
## De la hoja del arbol a una accion concreta, con azar controlado.
##
## Tuberia (cada paso es una funcion estatica, asi se puede probar sola):
##   1. El arbol entrega pesos base (retirarse, igualar, subir).
##   2. El ESTILO los multiplica (agresividad sube "subir", cautela sube
##      "retirarse") y, si la mano es debil y la dificultad lo permite, suma
##      un empujon de farol a "subir".
##   3. La DIFICULTAD los eleva a un exponente (mas exponente = probabilidad mas
##      concentrada en la mejor jugada) y se mezcla con ruido uniforme.
##   4. Se descartan las acciones absurdas (retirarse cuando se puede hacer
##      check, subir sin fichas para subir).
##   5. Cada accion permitida conserva al menos PISO (2 %): nunca hay 100 %.
##   6. Se normaliza (suma 1) y se SORTEA con un RandomNumberGenerator.
##
## Un estilo es un Diccionario con claves: agresividad, cautela, farol, azar.

enum Accion { RETIRARSE, IGUALAR, SUBIR }

const PISO := 0.02
const ESTILO_NEUTRO := {"agresividad": 1.0, "cautela": 1.0, "farol": 0.0, "azar": 0.0}


## Probabilidades finales (x = retirarse, y = igualar, z = subir).
static func distribucion(hoja: NodoDecision, ctx: ContextoBot, nivel: int, estilo: Dictionary) -> Vector3:
	var w := hoja.pesos

	# 2. Estilo
	w.x *= float(estilo.get("cautela", 1.0))
	w.z *= float(estilo.get("agresividad", 1.0))
	if ctx.fuerza < 0.3 and Dificultad.farol_permitido(nivel):
		w.z += float(estilo.get("farol", 0.0)) * Dificultad.coef_farol(nivel) * 0.5

	# 4. Acciones permitidas
	var permite_retirarse := ctx.a_igualar > 0
	var permite_subir := ctx.puede_subir
	if not permite_retirarse:
		w.x = 0.0
	if not permite_subir:
		w.z = 0.0

	# 3. Exponente de la dificultad
	var e := Dificultad.exponente(nivel)
	w = Vector3(pow(maxf(w.x, 0.0), e), pow(maxf(w.y, 0.0), e), pow(maxf(w.z, 0.0), e))
	var suma := w.x + w.y + w.z
	if suma <= 0.0:
		w = Vector3(0.0, 1.0, 0.0)
		suma = 1.0
	var p := w / suma

	# Ruido: parte de la decision se reparte uniforme entre las permitidas.
	var permitidas := _contar(permite_retirarse, permite_subir)
	var ruido := clampf(Dificultad.ruido(nivel) + float(estilo.get("azar", 0.0)) * 0.1, 0.0, 0.6)
	var u := Vector3(
		(1.0 / permitidas) if permite_retirarse else 0.0,
		1.0 / permitidas,
		(1.0 / permitidas) if permite_subir else 0.0)
	p = p * (1.0 - ruido) + u * ruido

	# 5. Piso del 2 % para cada accion permitida
	var k := float(permitidas)
	var piso := Vector3(
		PISO if permite_retirarse else 0.0,
		PISO,
		PISO if permite_subir else 0.0)
	p = p * (1.0 - PISO * k) + piso

	# 6. Normalizar (por si hubo errores de redondeo)
	return p / (p.x + p.y + p.z)


static func _contar(retirarse: bool, subir: bool) -> float:
	var n := 1.0 # igualar/check siempre se puede
	if retirarse:
		n += 1.0
	if subir:
		n += 1.0
	return n


## Sortea una accion con las probabilidades dadas.
static func sortear(p: Vector3, rng: RandomNumberGenerator) -> int:
	var r := rng.randf()
	if r < p.x:
		return Accion.RETIRARSE
	if r < p.x + p.y:
		return Accion.IGUALAR
	return Accion.SUBIR


## Apuesta TOTAL (en la ronda) para una subida, segun el tamano de la hoja.
## Devuelve un valor entre la subida minima y todas las fichas; si lo que
## se quiere es mas de lo que tiene (o no alcanza ni la minima) es all-in.
static func monto_subida(tamano: int, ctx: ContextoBot, nivel: int, rng: RandomNumberGenerator) -> int:
	var maximo := ctx.apuesta_propia + ctx.fichas
	var minimo := ctx.subida_minima_total
	var bote_tras_igualar := ctx.bote + ctx.a_igualar
	var objetivo: int
	match tamano:
		NodoDecision.Tamano.MINIMO:
			objetivo = minimo
		NodoDecision.Tamano.MEDIA:
			objetivo = ctx.apuesta_actual_mesa + int(round(bote_tras_igualar * 0.5 * _variacion(nivel, rng)))
		NodoDecision.Tamano.BOTE:
			objetivo = ctx.apuesta_actual_mesa + int(round(bote_tras_igualar * _variacion(nivel, rng)))
		_:
			objetivo = maximo
	if minimo > maximo or objetivo >= maximo:
		return maximo
	var total := clampi(objetivo, minimo, maximo)
	# Las subidas son en decenas: se redondea hacia arriba (sin pasar del maximo).
	var paso := Partida.PASO_APUESTA
	var redondeado := ((total + paso - 1) / paso) * paso
	return mini(redondeado, maximo)


## Los bots intermedio y dificil varian el tamano de la apuesta (+-20 %) para
## no ser predecibles; el facil usa siempre el mismo.
static func _variacion(nivel: int, rng: RandomNumberGenerator) -> float:
	if nivel == Dificultad.Nivel.FACIL:
		return 1.0
	return rng.randf_range(0.8, 1.2)
