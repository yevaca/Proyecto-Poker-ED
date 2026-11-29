class_name ContextoBot
extends RefCounted
## "Foto" de la situacion de un bot en su turno. Es lo que el arbol de decision
## consulta; asi el arbol no depende de Partida y se puede probar con
## situaciones inventadas (ver tests y demo del histograma).

var fuerza := 0.0                       # 0..1
var potencial := 0.0                    # 0..1
var etapa := 0                          # 0 preflop, 1 flop, 2 turn, 3 river
var a_igualar := 0                      # fichas que le faltan para igualar
var bote := 0
var fichas := 0
var subida_minima_total := 0            # apuesta total minima para subir
var apuesta_actual_mesa := 0
var apuesta_propia := 0
var puede_check := true
var puede_subir := true
var rivales_activos := 1
var posicion := 0.5                     # 0 = primero en actuar, 1 = dealer (ultimo)
var pila_relativa := 1.0                # mi pila / pila promedio de los rivales
var frecuencia_subidas_rivales := 0.0   # 0..1, de los humanos en la mano
var ciega_grande := 20
var pila_en_ciegas := 50.0              # (fichas + apuesta propia) / ciega grande
var equidad_simulada := -1.0            # probabilidad de ganar por simulacion (-1 = no calculada)

## Derivados
var pot_odds := 0.0                     # a_igualar / (bote + a_igualar)
var ratio_apuesta := 0.0                # a_igualar / bote
var fraccion_pila := 0.0                # a_igualar / mis fichas


## Equidad aproximada (probabilidad de ganar contra manos al azar).
## La FUERZA es una escala de categorias (0 = nada, 1 = escalera real), no una
## probabilidad: una pareja (fuerza ~0.4) gana en realidad ~60 % de las veces.
## Por eso se convierte con una recta (0.30 + 0.62 * fuerza), se suma una parte
## del potencial (proyectos de color/escalera) y se resta un poco por cada rival
## extra (mas rivales = menos probable ganar).
func equidad_estimada() -> float:
	if equidad_simulada >= 0.0:
		return clampf(equidad_simulada, 0.0, 1.0)
	return clampf(0.30 + 0.62 * fuerza + 0.6 * potencial - 0.05 * float(maxi(rivales_activos - 1, 0)), 0.0, 1.0)


## Completa los datos que se calculan a partir de los basicos: pot odds, fraccion de pila comprometida, pila en ciegas, etc.
func calcular_derivados() -> void:
	pot_odds = float(a_igualar) / float(bote + a_igualar) if (bote + a_igualar) > 0 else 0.0
	ratio_apuesta = float(a_igualar) / float(maxi(bote, 1))
	fraccion_pila = float(a_igualar) / float(maxi(fichas, 1))
	pila_en_ciegas = float(fichas + apuesta_propia) / float(maxi(ciega_grande, 1))
	puede_check = a_igualar == 0
	puede_subir = fichas > a_igualar


## Probabilidad de ganar por SIMULACION (Monte Carlo): se reparten cartas al azar
## a los rivales y a lo que falta de la mesa, `muestras` veces, y se cuenta cuantas
## veces la mano propia gana (los empates valen medio). Solo la usa el nivel dificil.
static func simular_equidad(mano: Array, mesa: Array, rivales: int, muestras: int, rng: RandomNumberGenerator) -> float:
	var conocidas := {}
	for c in mano:
		conocidas[c.nombre_sprite()] = true
	for c in mesa:
		conocidas[c.nombre_sprite()] = true
	var restantes: Array = []
	for palo in ["picas", "corazones", "diamantes", "treboles"]:
		for v in range(2, 15):
			var c := Carta.new(v, palo)
			if not conocidas.has(c.nombre_sprite()):
				restantes.append(c)
	var n_riv := clampi(rivales, 1, 3)
	var faltan := 5 - mesa.size()
	var puntos := 0.0
	for k in range(muestras):
		# mezcla parcial: solo se sortean las cartas necesarias
		var necesarias := faltan + 2 * n_riv
		for i in range(necesarias):
			var r := i + rng.randi() % (restantes.size() - i)
			var t = restantes[i]
			restantes[i] = restantes[r]
			restantes[r] = t
		var tablero: Array = mesa.duplicate()
		for i in range(faltan):
			tablero.append(restantes[i])
		var mia := Evaluador.evaluar(mano + tablero)
		var gana := 1.0
		for r in range(n_riv):
			var idx := faltan + 2 * r
			var otra := Evaluador.evaluar([restantes[idx], restantes[idx + 1]] + tablero)
			if otra > mia:
				gana = 0.0
				break
			elif otra == mia:
				gana = minf(gana, 0.5)
		puntos += gana
	return puntos / float(muestras)


## Arma el contexto de decision de un bot mirando la partida: sus cartas, la mesa, el bote, las posiciones y, si se pide, la equidad simulada.
static func desde_partida(p: Partida, j: Jugador, historial: HistorialAcciones = null, muestras: int = 0, rng: RandomNumberGenerator = null) -> ContextoBot:
	var c := ContextoBot.new()
	var mesa: Array = p.mesa.obtener_cartas()
	var cartas_mano: Array = j.mano.obtener_cartas()
	c.fuerza = AnalisisMano.fuerza(cartas_mano, mesa)
	c.potencial = AnalisisMano.potencial(cartas_mano, mesa)
	match mesa.size():
		0: c.etapa = 0
		3: c.etapa = 1
		4: c.etapa = 2
		_: c.etapa = 3
	c.a_igualar = p.monto_para_igualar(j)
	c.bote = p.bote.total
	c.fichas = j.fichas
	c.subida_minima_total = p.subida_minima()
	c.apuesta_actual_mesa = p.bote.apuesta_actual
	c.apuesta_propia = j.apuesta_actual
	c.ciega_grande = p.ciega_grande

	# Rivales en la mano, pila promedio de los rivales y frecuencia de subidas
	# de los humanos (historial).
	var rivales := 0
	var suma_pilas := 0
	var suma_freq := 0.0
	var humanos := 0
	for o in p.jugadores:
		if o == j or not o.en_mano:
			continue
		rivales += 1
		suma_pilas += o.fichas + o.apuesta_actual
		if historial != null and not o.es_bot:
			suma_freq += historial.frecuencia_subidas(o.nombre)
			humanos += 1
	c.rivales_activos = maxi(rivales, 1)
	if rivales > 0:
		var promedio := float(suma_pilas) / float(rivales)
		c.pila_relativa = (float(j.fichas + j.apuesta_actual) / promedio) if promedio > 0.0 else 1.0
	if humanos > 0:
		c.frecuencia_subidas_rivales = suma_freq / float(humanos)
	c.posicion = _posicion(p, j)
	if muestras > 0 and rng != null and cartas_mano.size() == 2:
		c.equidad_simulada = simular_equidad(cartas_mano, mesa, c.rivales_activos, muestras, rng)
	c.calcular_derivados()
	return c


## Posicion en la ronda entre los jugadores de la partida: 1.0 si es el dealer
## (actua ultimo), 0.0 el primero a la izquierda del dealer. Se calcula sobre
## el arreglo `jugadores` (orden de la mesa), sin tocar la cola de turnos.
static func _posicion(p: Partida, j: Jugador) -> float:
	var n := p.jugadores.size()
	var i_dealer := p.jugadores.find(p.dealer)
	var i_j := p.jugadores.find(j)
	if i_dealer < 0 or i_j < 0:
		return 0.5
	var total := 0
	var antes := 0 # jugadores en partida que actuan antes que j
	for k in range(1, n + 1):
		var o: Jugador = p.jugadores[(i_dealer + k) % n]
		if not o.en_partida:
			continue
		if o == j:
			antes = total
		total += 1
	if total <= 1:
		return 1.0
	return float(antes) / float(total - 1)
