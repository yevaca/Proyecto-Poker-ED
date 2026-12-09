class_name Bot
extends RefCounted
## Un bot: une su dificultad (arbol), su estilo (diccionario de multiplicadores) y su generador aleatorio.
## Cerebro de un jugador controlado por el computador: une el arbol de su
## dificultad, su estilo y un generador de numeros aleatorios propio.

var nivel: int
var nombre_estilo: String
var estilo: Dictionary
var arbol: NodoDecision
var rng := RandomNumberGenerator.new()
var historial: HistorialAcciones = null

## Ultima decision tomada (para mostrarla/depurarla en la interfaz y en tests).
var ultima_hoja: NodoDecision = null
var ultima_distribucion := Vector3.ZERO


## `semilla` < 0 = aleatoria. Con semilla fija el bot es reproducible.
func _init(n: int = Dificultad.Nivel.INTERMEDIO, nombre_est: String = "neutro",
		est: Dictionary = DecisionBot.ESTILO_NEUTRO, semilla: int = -1) -> void:
	nivel = n
	nombre_estilo = nombre_est
	estilo = est
	arbol = ArbolesDecision.construir(n)
	if semilla >= 0:
		rng.seed = semilla
	else:
		rng.randomize()


## Decide sin ejecutar. Devuelve {"accion": DecisionBot.Accion, "total": int}.
## `total` solo importa si la accion es SUBIR.
func decidir(ctx: ContextoBot) -> Dictionary:
	var hoja := arbol.decidir_hoja(ctx)
	var dist := DecisionBot.distribucion(hoja, ctx, nivel, estilo)
	var accion := DecisionBot.sortear(dist, rng)
	var total := 0
	if accion == DecisionBot.Accion.SUBIR:
		total = DecisionBot.monto_subida(hoja.tamano, ctx, nivel, rng)
	ultima_hoja = hoja
	ultima_distribucion = dist
	return {"accion": accion, "total": total}


## Toma la decision para el turno actual de `partida` y la ejecuta.
func jugar_turno(partida: Partida) -> void:
	var j := partida.jugador_actual()
	if j == null:
		return
	var ctx := ContextoBot.desde_partida(partida, j, historial, Dificultad.muestras_equidad(nivel), rng)
	var d := decidir(ctx)
	match d["accion"]:
		DecisionBot.Accion.RETIRARSE:
			partida.accion_fold()
		DecisionBot.Accion.IGUALAR:
			partida.accion_igualar()
		_:
			var total: int = d["total"]
			if total >= j.apuesta_actual + j.fichas:
				partida.accion_all_in()
			elif not partida.accion_subir(total):
				partida.accion_igualar() # red de seguridad: nunca se queda trabado
