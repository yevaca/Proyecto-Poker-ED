class_name Partida
extends RefCounted
## Logica completa de una partida de Texas Hold'em. No depende de nodos ni de
## la interfaz: el GameManager solo llama a sus metodos y escucha sus senales.
##
## ESTRUCTURAS LINEALES:
##   - ColaCircular   -> `turnos`: orden de los jugadores en la mesa. El jugador
##                       actual es el del frente; al actuar se rota (desencolar +
##                       encolar). Nadie sale de la cola: fold y eliminacion se
##                       manejan con las banderas del Jugador.
##   - Baraja (pila)  -> `baraja`: se reparte con pop(), solo se toca la cima.
##   - ColaPrioridad  -> showdown (mejor mano primero) y botes laterales
##                       (menor aporte primero).
##
## FLUJO DE UNA MANO:
##   iniciar_mano() -> acciones de los jugadores (accion_fold, accion_igualar,
##   accion_subir, accion_all_in) hasta que la fase llega a FIN_MANO.

signal turno_cambiado(jugador: Jugador)
signal fase_cambiada(fase: int)
signal mano_terminada(resultados: Array)
## Se emite cada vez que un jugador (humano o bot) actua, antes de pasar el
## turno. `monto` es lo que puso en esa accion (0 en un fold). Lo usa el
## historial de acciones para que los bots reaccionen a como juegan los humanos.
signal accion_realizada(jugador: Jugador, tipo: int, monto: int)

enum TipoAccion { FOLD, IGUALAR, SUBIR, ALL_IN }

enum Fase { PREFLOP, FLOP, TURN, RIVER, SHOWDOWN, FIN_MANO }

const MAX_JUGADORES := 9
## Las subidas se hacen en decenas (no de a una ficha), salvo el all-in.
const PASO_APUESTA := 10

## Ciegas progresivas (como en un torneo): cada MANOS_POR_NIVEL manos suben de
## nivel. La ciega grande inicial es 1/50 de las fichas iniciales (1000 -> 20) y
## cada nivel multiplica la anterior por ~1,5-2 (20, 40, 80, 120, 200, 320,
## 500, 800 para 1000 fichas), asi que hacia la mano 20 las ciegas ya son
## enormes y la partida se esta acabando. La ciega pequena es la mitad.
const MANOS_POR_NIVEL := 3
const FACTORES_CIEGAS := [1.0, 2.0, 4.0, 6.0, 10.0, 16.0, 25.0, 40.0]

var jugadores: Array = []       # todos los jugadores (para mostrarlos en la UI)
var turnos: ColaCircular
var baraja: Baraja
var mesa: Cartas_mesa
var bote: Bote
var fase: int = Fase.FIN_MANO
var dealer: Jugador = null
var jugador_ciega_pequena: Jugador = null   # quien puso la ciega pequena en esta mano
var jugador_ciega_grande: Jugador = null
var ciega_pequena: int
var ciega_grande: int
var incremento_minimo: int      # minimo que se debe subir sobre la apuesta actual
var ciegas_progresivas := false # si es true, las ciegas suben con las manos
var ciega_grande_base: int      # ciega grande del nivel 0
var numero_mano := 0            # cuantas manos se han empezado
var nivel_ciegas := 0           # 0 = ciegas iniciales

## Resultado de la ultima mano: un diccionario por bote repartido:
## {"monto": int, "ganadores": Array[Jugador], "categoria": String}
var resultados: Array = []

var _puntajes := {}             # Jugador -> puntaje de su mano (solo en showdown)


func _init(nombres: Array, fichas_iniciales: int, c_pequena: int = 10, c_grande: int = 20) -> void:
	assert(nombres.size() >= 2 and nombres.size() <= MAX_JUGADORES)
	ciega_pequena = c_pequena
	ciega_grande = c_grande
	incremento_minimo = c_grande
	ciega_grande_base = c_grande
	turnos = ColaCircular.new(MAX_JUGADORES)
	for n in nombres:
		var j := Jugador.new(n, fichas_iniciales)
		jugadores.append(j)
		turnos.encolar(j)
	baraja = Baraja.new()
	mesa = Cartas_mesa.new()
	bote = Bote.new()


# ============================================================================
#  Consultas
# ============================================================================

## Jugador al que le toca actuar (el frente de la cola de turnos).
func jugador_actual() -> Jugador:
	if fase == Fase.SHOWDOWN or fase == Fase.FIN_MANO:
		return null
	return turnos.ver_frente()


## Fichas que le faltan al jugador actual para igualar la apuesta.
func monto_para_igualar(j: Jugador) -> int:
	return mini(bote.falta_para_igualar(j), j.fichas)


## Verdadero si el jugador actual puede pasar (nadie ha subido).
func puede_hacer_check(j: Jugador) -> bool:
	return bote.falta_para_igualar(j) == 0


## Apuesta total minima (en esta ronda) para que una subida sea valida.
func subida_minima() -> int:
	return bote.apuesta_actual + incremento_minimo


## Verdadero si solo queda un jugador con fichas.
func hay_ganador_partida() -> bool:
	return _contar_en_partida() <= 1


## El ultimo jugador con fichas, o null si aun hay varios.
func ganador_partida() -> Jugador:
	for j in jugadores:
		if j.en_partida:
			return j
	return null


## Nombre de la fase actual (preflop, flop, turn, river).
func nombre_fase() -> String:
	match fase:
		Fase.PREFLOP: return "preflop"
		Fase.FLOP: return "flop"
		Fase.TURN: return "turn"
		Fase.RIVER: return "river"
		Fase.SHOWDOWN: return "showdown"
	return "fin de la mano"


# ============================================================================
#  Inicio de la mano
# ============================================================================

## Ciega grande inicial segun las fichas iniciales: 1/50 de ellas, multiplo de
## 20 (para que la pequena sea multiplo de 10) y de al menos 20.
static func ciega_grande_inicial(fichas: int) -> int:
	return maxi(20, int(roundf(fichas / 50.0 / 20.0)) * 20)


## Ciegas (pequena, grande) de un nivel, a partir de la ciega grande base.
static func ciegas_de_nivel(base_grande: int, nivel: int) -> Vector2i:
	var f: float = FACTORES_CIEGAS[mini(nivel, FACTORES_CIEGAS.size() - 1)]
	if nivel >= FACTORES_CIEGAS.size():
		f = FACTORES_CIEGAS[FACTORES_CIEGAS.size() - 1] * pow(1.6, nivel - FACTORES_CIEGAS.size() + 1)
	var grande: int = maxi(20, int(roundf(base_grande * f / 20.0)) * 20)
	return Vector2i(grande / 2, grande)


## Devuelve false si no quedan al menos 2 jugadores en la partida.
func iniciar_mano() -> bool:
	if _contar_en_partida() < 2:
		return false
	numero_mano += 1
	if ciegas_progresivas:
		nivel_ciegas = (numero_mano - 1) / MANOS_POR_NIVEL
		var c: Vector2i = ciegas_de_nivel(ciega_grande_base, nivel_ciegas)
		ciega_pequena = c.x
		ciega_grande = c.y
	resultados = []
	_puntajes = {}
	mesa.limpiar()
	bote.reiniciar()
	for j in jugadores:
		j.nueva_mano()

	baraja = Baraja.new()
	baraja.llenar()
	baraja.barajar()

	_mover_dealer()
	_repartir_cartas()
	_poner_ciegas()

	fase = Fase.PREFLOP
	fase_cambiada.emit(fase)
	_continuar()
	return true


## El boton del dealer avanza un asiento (rotar la cola) hasta el siguiente
## jugador que sigue en la partida.
func _mover_dealer() -> void:
	if dealer != null:
		_rotar_hasta(dealer)
		turnos.rotar()
	for i in range(turnos.tamano()):
		var f: Jugador = turnos.ver_frente()
		if f.en_partida:
			break
		turnos.rotar()
	dealer = turnos.ver_frente()


## Jugadores que siguen en la partida, empezando por el de la izquierda del
## dealer. Deja el frente de la cola en ese primer jugador.
func _orden_desde_dealer() -> Array:
	_rotar_hasta(dealer)
	turnos.rotar()
	var orden: Array = []
	for j in turnos.a_arreglo():
		if j.en_partida:
			orden.append(j)
	return orden


## Dos cartas a cada jugador, de a una por vuelta, sacadas de la pila.
func _repartir_cartas() -> void:
	var orden := _orden_desde_dealer()
	for vuelta in range(2):
		for j in orden:
			j.mano.agregar(baraja.pop())


func _poner_ciegas() -> void:
	var orden := _orden_desde_dealer()
	var sb: Jugador
	var bb: Jugador
	if orden.size() == 2:
		# Cara a cara: el dealer pone la ciega pequena.
		sb = dealer
		bb = orden[0]
	else:
		sb = orden[0]
		bb = orden[1]
	jugador_ciega_pequena = sb
	jugador_ciega_grande = bb
	bote.recibir(sb, mini(ciega_pequena, sb.fichas))
	bote.recibir(bb, mini(ciega_grande, bb.fichas))
	incremento_minimo = ciega_grande
	# Empieza a actuar el siguiente a la ciega grande.
	_rotar_hasta(bb)
	turnos.rotar()


# ============================================================================
#  Acciones de los jugadores (las llama la interfaz)
# ============================================================================

## El jugador actual se retira de la mano.
func accion_fold() -> bool:
	var j := jugador_actual()
	if j == null:
		return false
	j.retirarse()
	j.ha_actuado = true
	accion_realizada.emit(j, TipoAccion.FOLD, 0)
	_cerrar_turno()
	return true


## Check si no hay nada que igualar, o call en caso contrario (si no alcanzan
## las fichas, queda all-in por lo que tenga).
func accion_igualar() -> bool:
	var j := jugador_actual()
	if j == null:
		return false
	var fichas_antes := j.fichas
	bote.igualar(j)
	j.ha_actuado = true
	accion_realizada.emit(j, TipoAccion.IGUALAR, fichas_antes - j.fichas)
	_cerrar_turno()
	return true


## Sube la apuesta de la ronda a `total` (apuesta total del jugador en esta
## ronda, no lo que agrega). Debe ser al menos subida_minima() y multiplo de
## PASO_APUESTA, salvo que sea todas sus fichas.
func accion_subir(total: int) -> bool:
	var j := jugador_actual()
	if j == null:
		return false
	var maximo := j.apuesta_actual + j.fichas
	if total > maximo or total <= bote.apuesta_actual:
		return false
	if total % PASO_APUESTA != 0 and total != maximo:
		return false
	if total < subida_minima() and total != maximo:
		return false
	var monto := total - j.apuesta_actual
	_aplicar_apuesta(j, monto)
	accion_realizada.emit(j, TipoAccion.SUBIR, monto)
	_cerrar_turno()
	return true


## El jugador actual apuesta todas sus fichas.
func accion_all_in() -> bool:
	var j := jugador_actual()
	if j == null:
		return false
	var monto := j.fichas
	_aplicar_apuesta(j, monto)
	accion_realizada.emit(j, TipoAccion.ALL_IN, monto)
	_cerrar_turno()
	return true


func _aplicar_apuesta(j: Jugador, monto: int) -> void:
	var antes := bote.apuesta_actual
	bote.recibir(j, monto)
	j.ha_actuado = true
	if bote.apuesta_actual > antes:
		# Fue una subida: los demas deben volver a responder.
		incremento_minimo = maxi(incremento_minimo, bote.apuesta_actual - antes)
		for otro in jugadores:
			if otro != j:
				otro.ha_actuado = false


## El jugador ya actuo: se desencola y se vuelve a encolar al final (rotar),
## asi el frente pasa al siguiente jugador.
func _cerrar_turno() -> void:
	turnos.rotar()
	_continuar()


# ============================================================================
#  Avance del juego
# ============================================================================

## Decide que sigue: terminar la mano, pasar de fase o esperar al siguiente
## jugador. Es un ciclo porque si todos estan all-in se reparten las cartas
## restantes sin pedir mas acciones.
func _continuar() -> void:
	while true:
		if _contar_en_mano() <= 1:
			_terminar_sin_showdown()
			return
		if not _ronda_completa():
			_saltar_a_quien_actua()
			return
		if fase == Fase.RIVER:
			_showdown()
			return
		_avanzar_fase()


## Deja al frente de la cola al primer jugador que puede actuar, saltando a los
## que hicieron fold, estan all-in o fueron eliminados.
func _saltar_a_quien_actua() -> void:
	for i in range(turnos.tamano()):
		var f: Jugador = turnos.ver_frente()
		if f.en_mano and f.puede_actuar:
			turno_cambiado.emit(f)
			return
		turnos.rotar()


## La ronda de apuestas termina cuando todos los que pueden actuar ya actuaron
## y tienen igualada la apuesta mas alta. Si solo queda uno que pueda actuar
## (los demas all-in o retirados) basta con que haya igualado.
func _ronda_completa() -> bool:
	var activos: Array = []
	for j in jugadores:
		if j.en_mano and j.puede_actuar:
			activos.append(j)
	if activos.is_empty():
		return true
	if activos.size() == 1:
		return activos[0].apuesta_actual >= bote.apuesta_actual
	for j in activos:
		if not j.ha_actuado or j.apuesta_actual < bote.apuesta_actual:
			return false
	return true


## Pasa a la siguiente fase: quema una carta y destapa las de la mesa.
func _avanzar_fase() -> void:
	for j in jugadores:
		j.ha_actuado = false
	bote.nueva_ronda(jugadores)
	incremento_minimo = ciega_grande
	baraja.pop() # carta quemada
	var cantidad := 1
	match fase:
		Fase.PREFLOP:
			cantidad = 3
			fase = Fase.FLOP
		Fase.FLOP:
			fase = Fase.TURN
		Fase.TURN:
			fase = Fase.RIVER
	for i in range(cantidad):
		mesa.agregar(baraja.pop())
	fase_cambiada.emit(fase)
	# Despues del flop empieza el primero a la izquierda del dealer.
	_rotar_hasta(dealer)
	turnos.rotar()


## Deja al jugador `j` al frente de la cola.
func _rotar_hasta(j: Jugador) -> void:
	for i in range(turnos.tamano()):
		if turnos.ver_frente() == j:
			return
		turnos.rotar()


# ============================================================================
#  Fin de la mano: showdown y botes
# ============================================================================

## Todos menos uno se retiraron: el que queda se lleva todo sin mostrar cartas.
func _terminar_sin_showdown() -> void:
	var ganador: Jugador = null
	for j in jugadores:
		if j.en_mano:
			ganador = j
	var monto := bote.total
	bote.repartir(monto, [ganador])
	resultados = [{"monto": monto, "ganadores": [ganador], "categoria": ""}]
	_finalizar_mano()


func _showdown() -> void:
	fase = Fase.SHOWDOWN
	fase_cambiada.emit(fase)
	var comunitarias := mesa.obtener_cartas()
	for j in jugadores:
		if j.en_mano:
			_puntajes[j] = Evaluador.evaluar(j.mano.obtener_cartas() + comunitarias)
	_repartir_botes()
	_finalizar_mano()


## Botes laterales con una cola con prioridad: se encolan los jugadores con su
## aporte total (sale primero el que menos puso). Cada vez que sale uno se
## cierra un bote: (aporte - nivel anterior) por cada jugador que aun no habia
## salido. Pueden ganarlo solo los que siguen en la mano y aportaron al menos
## ese nivel.
##
## Ejemplo: A puso 50 (all-in), B 150 (all-in), C 150.
##   sale A (50): bote principal 50 x 3 = 150  -> compiten A, B, C
##   sale B (150): bote lateral 100 x 2 = 200  -> compiten B, C
##   sale C (150): mismo nivel, bote de 0, se ignora.
func _repartir_botes() -> void:
	var orden := _orden_desde_dealer()
	var por_aporte := ColaPrioridad.new(false) # sale primero el menor
	for j in orden:
		if j.aporte_total > 0:
			por_aporte.insertar(j, j.aporte_total)

	var nivel_previo := 0
	var acarreo := 0 # dinero de un nivel sin ningun jugador con derecho a el
	while not por_aporte.esta_vacia():
		var contribuyentes := por_aporte.tamano()
		var nivel: int = por_aporte.ver_prioridad_frente()
		por_aporte.desencolar()
		var base := (nivel - nivel_previo) * contribuyentes
		nivel_previo = nivel
		if base == 0:
			continue
		var monto := base + acarreo

		var elegibles: Array = []
		for j in orden:
			if j.en_mano and j.aporte_total >= nivel:
				elegibles.append(j)
		if elegibles.is_empty():
			acarreo = monto
			continue
		acarreo = 0

		var ganadores := _ganadores_de(elegibles)
		bote.repartir(monto, ganadores)
		resultados.append({
			"monto": monto,
			"ganadores": ganadores,
			"categoria": Evaluador.nombre_categoria(_puntajes[ganadores[0]]),
		})

	if acarreo > 0 and not resultados.is_empty():
		var ultimo: Dictionary = resultados.back()
		bote.repartir(acarreo, ultimo["ganadores"])
		ultimo["monto"] += acarreo


## Showdown con una cola con prioridad: se encolan los jugadores con el puntaje
## de su mano (sale primero el mejor). Se sacan mientras tengan el mismo
## puntaje que el primero: ese es el empate y se reparte el bote.
func _ganadores_de(elegibles: Array) -> Array:
	var por_mano := ColaPrioridad.new(true) # sale primero el mayor
	for j in elegibles:
		por_mano.insertar(j, _puntajes[j])
	var mejor := por_mano.ver_prioridad_frente()
	var ganadores: Array = []
	while not por_mano.esta_vacia() and por_mano.ver_prioridad_frente() == mejor:
		ganadores.append(por_mano.desencolar())
	return ganadores


func _finalizar_mano() -> void:
	fase = Fase.FIN_MANO
	for j in jugadores:
		if j.en_partida and j.fichas == 0:
			j.en_partida = false # eliminado de la partida
			j.puede_actuar = false
	fase_cambiada.emit(fase)
	mano_terminada.emit(resultados)


# ============================================================================
#  Conteos
# ============================================================================

func _contar_en_partida() -> int:
	var n := 0
	for j in jugadores:
		if j.en_partida:
			n += 1
	return n


func _contar_en_mano() -> int:
	var n := 0
	for j in jugadores:
		if j.en_mano:
			n += 1
	return n
