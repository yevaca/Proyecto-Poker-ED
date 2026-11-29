class_name Bote
extends RefCounted
## Bote de la mano: total de fichas apostadas y la apuesta mas alta de la ronda.

var total := 0
var apuesta_actual := 0

## El jugador pone `monto` fichas en el bote y se actualiza la apuesta mas alta.
func recibir(jugador: Jugador, monto: int) -> bool:
	if not jugador.apostar(monto):
		return false
	total += monto
	if jugador.apuesta_actual > apuesta_actual:
		apuesta_actual = jugador.apuesta_actual
	return true

## Fichas que le faltan al jugador para igualar la apuesta mas alta.
func falta_para_igualar(jugador: Jugador) -> int:
	return apuesta_actual - jugador.apuesta_actual

## El jugador iguala la apuesta (o todo lo que tenga si no le alcanza).
func igualar(jugador: Jugador) -> bool:
	var falta: int = falta_para_igualar(jugador)
	if falta > jugador.fichas:
		falta = jugador.fichas
	return recibir(jugador, falta)

## Empieza una ronda de apuestas: pone en cero lo apostado por cada jugador.
func nueva_ronda(jugadores: Array) -> void:
	apuesta_actual = 0
	for j in jugadores:
		j.reiniciar_apuesta()

## Paga TODO el bote a los ganadores (se divide en partes iguales).
func pagar(ganadores: Array) -> void:
	repartir(total, ganadores)


## Reparte `monto` entre los ganadores y lo descuenta del bote. Si no se
## divide exacto, las fichas sobrantes van al primero de la lista.
## Se usa con cada bote lateral por separado.
func repartir(monto: int, ganadores: Array) -> void:
	if ganadores.is_empty() or monto <= 0:
		return
	var n: int = ganadores.size()
	var parte: int = monto / n
	var resto: int = monto - parte * n
	for g in ganadores:
		g.fichas += parte
	ganadores[0].fichas += resto
	total -= monto

## Vacia el bote para una mano nueva.
func reiniciar() -> void:
	total = 0
	apuesta_actual = 0
