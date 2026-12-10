class_name PartidaLiar
extends RefCounted
## Motor de la partida (sin nada visual). Reglas del "juego de mentiras":
##  - Mazo: Reyes, Reinas y Ases, sin comodines. Su tamano y las cartas que recibe cada
##    jugador dependen de cuantos juegan (ver CONFIG_MAZO).
##  - Cada vez que se reparte (tras cada disparo) sale al azar el tipo de mesa (Rey, Reina o As).
##    La RONDA solo sube cuando alguien es eliminado: entonces cambia el numero de jugadores
##    y el mazo se ajusta a los que quedan (CONFIG_MAZO).
##  - En tu turno juegas de 1 hasta todas tus cartas boca abajo diciendo que son del tipo de la
##    mesa, O acusas de mentiroso al jugador anterior. Con la mano vacia debes acusar.
##  - Al acusar se revelan las ultimas cartas del acusado: si todas son del tipo de la
##    mesa pierde el acusador; si no, pierde el acusado.
##  - El que gana la acusacion (el acusador si acerto, o el acusado si decia la
##    verdad) es el TIRADOR: toma la pistola del perdedor, le apunta y aprieta el
##    gatillo (6 camaras, 1 bang). Si sale el bang el perdedor queda eliminado. Gana el ultimo en pie.
##
## Estructuras: MazoLiar (pila), ColaCircular (turnos), Revolver (cola FIFO),
## GrafoSospecha (memoria de los bots) y GrafoEstados (fases de la ronda).

signal ronda_iniciada(tipo_mesa: int)
signal cartas_jugadas(jugador: JugadorLiar, cantidad: int)
signal acusacion(acusador: JugadorLiar, acusado: JugadorLiar)
signal revelacion(cartas: Array, mintio: bool)
signal disparo(jugador: JugadorLiar, bang: bool)
signal jugador_eliminado(jugador: JugadorLiar)
signal fase_cambiada(fase: int)
signal partida_terminada(ganador: JugadorLiar)

## Segun el numero de jugadores: [cartas por mano, cartas de CADA tipo (Rey, Reina y As)].
## Mazo total = 3 * por_tipo. Siempre alcanza para repartir a todos.
##   jugadores  mano  de cada tipo  mazo
##       2        4        4         12
##       3        4        5         15
##       4        5        7         21
##       5        5        9         27
##       6        5       10         30
const CONFIG_MAZO := {
	2: [4, 4],
	3: [4, 5],
	4: [5, 7],
	5: [5, 9],
	6: [5, 10],
}

var jugadores: Array = []               # JugadorLiar, en orden de asiento
var turnos: ColaCircular                # ids de los vivos; el frente es quien juega
var mazo := MazoLiar.new()
var tipo_mesa := 0
var jugadas: Array = []                 # {"jugador": JugadorLiar, "cartas": Array} de la ronda
var sospecha: GrafoSospecha
var estados := GrafoEstados.new()
var fase: int = GrafoEstados.Fase.REPARTO
var rng := RandomNumberGenerator.new()
var perdedor: JugadorLiar = null        # quien recibe el disparo (su pistola y sus camaras)
var tirador: JugadorLiar = null         # quien gano la acusacion y aprieta el gatillo
var ganador: JugadorLiar = null
var ronda := 0                          # sube solo cuando alguien es eliminado (la 1 es la inicial)
var manos := 0                          # cuantas veces se ha repartido (tras cada disparo se reparte de nuevo)
var cartas_por_mano := 5
var por_tipo := 6                       # cartas de cada tipo (Rey, Reina y As)


## `jugadores_` ya trae sus bots. Entre 2 y 6 jugadores.
func _init(jugadores_: Array, semilla: int = -1) -> void:
	assert(jugadores_.size() >= 2 and jugadores_.size() <= 6)
	jugadores = jugadores_
	if semilla >= 0:
		rng.seed = semilla
	else:
		rng.randomize()
	var ids: Array = []
	for j in jugadores:
		ids.append(j.id)
		j.revolver.cargar(rng)
		j.vivo = true
	sospecha = GrafoSospecha.new(ids)
	_configurar_mazo(jugadores.size())
	assert(total_cartas() >= jugadores.size() * cartas_por_mano)
	turnos = ColaCircular.new(jugadores.size())
	for j in jugadores:
		turnos.encolar(j.id)


## Ajusta el tamano del mazo y la mano al numero de jugadores que siguen en la partida.
func _configurar_mazo(n_jugadores: int) -> void:
	var cfg: Array = CONFIG_MAZO[n_jugadores]
	cartas_por_mano = cfg[0]
	por_tipo = cfg[1]


## Cantidad total de cartas del mazo completo.
func total_cartas() -> int:
	return por_tipo * 3


## Cartas que el jugador `j` lleva puestas en la mesa en la ronda actual (todas sus jugadas).
func cartas_en_mesa_de(j: JugadorLiar) -> int:
	var n := 0
	for jug in jugadas:
		if jug["jugador"] == j:
			n += (jug["cartas"] as Array).size()
	return n


## Empieza la primera ronda: sale el jugador del asiento 0.
func iniciar() -> void:
	ronda = 1
	_nueva_ronda()


## Jugador al que le toca.
func actual() -> JugadorLiar:
	return jugadores[turnos.ver_frente()]


## Jugador anterior en jugar (el que se acusaria), o null si es el primer turno.
func anterior() -> JugadorLiar:
	if jugadas.is_empty():
		return null
	return jugadas[jugadas.size() - 1]["jugador"]


func vivos() -> Array:
	var r: Array = []
	for j in jugadores:
		if j.vivo:
			r.append(j)
	return r


func _ir_a(f: int) -> void:
	assert(estados.puede_ir(fase, f), "transicion invalida %d -> %d" % [fase, f])
	fase = f
	fase_cambiada.emit(f)


## Junta todas las cartas, baraja y reparte; elige el tipo de mesa.
func _nueva_ronda() -> void:
	if manos > 0:
		_ir_a(GrafoEstados.Fase.REPARTO)
	manos += 1
	mazo = MazoLiar.new()
	mazo.llenar(por_tipo)
	mazo.barajar(rng)
	jugadas.clear()
	perdedor = null
	tirador = null
	for j in jugadores:
		j.mano.clear()
	for j in vivos():
		for i in range(cartas_por_mano):
			j.mano.append(mazo.pop())
	tipo_mesa = [CartaLiar.Tipo.REY, CartaLiar.Tipo.REINA, CartaLiar.Tipo.AS][rng.randi_range(0, 2)]
	_ir_a(GrafoEstados.Fase.TURNO)
	ronda_iniciada.emit(tipo_mesa)


## Verdadero si el jugador actual puede jugar cartas (tiene y la mesa no esta vacia de turnos).
func puede_jugar() -> bool:
	return fase == GrafoEstados.Fase.TURNO and not actual().mano.is_empty()


## Verdadero si el jugador actual puede acusar (hay jugada previa).
func puede_acusar() -> bool:
	return fase == GrafoEstados.Fase.TURNO and not jugadas.is_empty()


## Juega las cartas de la mano en esos indices (de 1 hasta todas las que tiene). Devuelve "" o el error.
func jugar_cartas(indices: Array) -> String:
	if fase != GrafoEstados.Fase.TURNO:
		return "No es momento de jugar."
	var j := actual()
	if indices.is_empty():
		return "Hay que jugar al menos una carta."
	var vistos := {}
	for i in indices:
		if int(i) < 0 or int(i) >= j.mano.size() or int(i) in vistos:
			return "Carta inválida."
		vistos[int(i)] = true
	var orden: Array = indices.duplicate()
	orden.sort()
	var cartas: Array = []
	for k in range(orden.size() - 1, -1, -1):     # de atras hacia adelante para no mover indices
		cartas.push_front(j.mano[orden[k]])
		j.mano.remove_at(orden[k])
	jugadas.append({"jugador": j, "cartas": cartas})
	_ir_a(GrafoEstados.Fase.TURNO)                # TURNO -> TURNO
	turnos.rotar()
	cartas_jugadas.emit(j, cartas.size())
	return ""


## El jugador actual acusa al anterior. Revela, actualiza el grafo de sospechas y
## fija quien debe disparar. Devuelve {"acusador","acusado","cartas","mintio","perdedor"}.
func acusar() -> Dictionary:
	assert(puede_acusar())
	var acusador := actual()
	var ultima: Dictionary = jugadas[jugadas.size() - 1]
	var acusado: JugadorLiar = ultima["jugador"]
	acusacion.emit(acusador, acusado)
	_ir_a(GrafoEstados.Fase.REVELACION)
	var mintio := false
	for c in ultima["cartas"]:
		if not (c as CartaLiar).vale_como(tipo_mesa):
			mintio = true
	sospecha.observar(acusado.id, mintio)
	perdedor = acusado if mintio else acusador
	tirador = acusador if mintio else acusado
	revelacion.emit(ultima["cartas"], mintio)
	_ir_a(GrafoEstados.Fase.DISPARO)
	return {"acusador": acusador, "acusado": acusado, "cartas": ultima["cartas"],
			"mintio": mintio, "perdedor": perdedor, "tirador": tirador}


## El tirador (ganador de la acusacion) aprieta el gatillo contra el perdedor. Si sale el bang queda eliminado. Despues
## empieza otra ronda (o termina la partida). Devuelve true si salio el bang.
func disparar() -> bool:
	assert(fase == GrafoEstados.Fase.DISPARO)
	var j := perdedor
	var bang := j.revolver.disparar()
	disparo.emit(j, bang)
	var inicia := j
	if bang:
		j.vivo = false
		sospecha.quitar_jugador(j.id)
		jugador_eliminado.emit(j)
		inicia = _siguiente_vivo(j)
		if vivos().size() >= 2:
			ronda += 1                          # nueva ronda: hay un jugador menos, el mazo se reajusta
			_configurar_mazo(vivos().size())
	if vivos().size() <= 1:
		ganador = vivos()[0]
		_ir_a(GrafoEstados.Fase.FIN)
		partida_terminada.emit(ganador)
		return bang
	_reconstruir_turnos(inicia)
	_nueva_ronda()
	return bang


func _siguiente_vivo(desde: JugadorLiar) -> JugadorLiar:
	var n := jugadores.size()
	for k in range(1, n + 1):
		var cand: JugadorLiar = jugadores[(desde.id + k) % n]
		if cand.vivo:
			return cand
	return desde


## Cola de turnos con los vivos en orden de asiento y `inicia` al frente.
func _reconstruir_turnos(inicia: JugadorLiar) -> void:
	turnos = ColaCircular.new(jugadores.size())
	for j in jugadores:
		if j.vivo:
			turnos.encolar(j.id)
	while turnos.ver_frente() != inicia.id:
		turnos.rotar()


## Lo que `j` sabe ahora (para sus decisiones si es bot, o para ayudas).
func contexto_para(j: JugadorLiar) -> ContextoLiar:
	var x := ContextoLiar.new()
	x.tipo_mesa = tipo_mesa
	x.mano = j.mano.duplicate()
	x.mis_cartas = j.mano.size()
	x.mis_cartas_buenas = j.cartas_buenas(tipo_mesa)
	x.camaras_restantes = j.revolver.restantes()
	x.vivos = vivos().size()
	# Cartas que YO conozco: mi mano y lo que yo ya jugue esta ronda.
	var conocidas := j.mano.duplicate()
	for jug in jugadas:
		if jug["jugador"] == j:
			conocidas.append_array(jug["cartas"])
	var buenas_conocidas := 0
	for c in conocidas:
		if (c as CartaLiar).vale_como(tipo_mesa):
			buenas_conocidas += 1
	var buenas_total := por_tipo
	x.cartas_desconocidas = total_cartas() - conocidas.size()
	x.buenas_desconocidas = buenas_total - buenas_conocidas
	var ant := anterior()
	if ant != null:
		x.hay_jugada_previa = true
		x.cartas_jugadas_rival = jugadas[jugadas.size() - 1]["cartas"].size()
		x.cartas_rival_antes = ant.mano.size() + x.cartas_jugadas_rival
		x.camaras_rival = ant.revolver.restantes()
		x.sospecha = sospecha.efectiva(j.id, ant.id) if sospecha.grafo.tiene_nodo(j.id) else 0.0
	x.calcular_probabilidades()
	return x


## Hace jugar al bot actual (decide, juega o acusa). Devuelve lo que hizo:
## {"acusar": bool, "indices": Array}.
func turno_bot() -> Dictionary:
	var j := actual()
	var d := j.bot.decidir(contexto_para(j))
	if d["acusar"]:
		acusar()
	else:
		jugar_cartas(d["indices"])
	return d


## Cuenta todas las cartas existentes (mazo + manos + jugadas): siempre es total_cartas().
func contar_cartas() -> int:
	var n := mazo.cantidad()
	for j in jugadores:
		n += j.mano.size()
	for jug in jugadas:
		n += jug["cartas"].size()
	return n
