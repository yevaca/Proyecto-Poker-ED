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
	return clampf(0.30 + 0.62 * fuerza + 0.6 * potencial - 0.05 * float(maxi(rivales_activos - 1, 0)), 0.0, 1.0)


func calcular_derivados() -> void:
	pot_odds = float(a_igualar) / float(bote + a_igualar) if (bote + a_igualar) > 0 else 0.0
	ratio_apuesta = float(a_igualar) / float(maxi(bote, 1))
	fraccion_pila = float(a_igualar) / float(maxi(fichas, 1))
	puede_check = a_igualar == 0
	puede_subir = fichas > a_igualar


static func desde_partida(p: Partida, j: Jugador, historial: HistorialAcciones = null) -> ContextoBot:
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
