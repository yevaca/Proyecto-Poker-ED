extends SceneTree
## DEMO (c) para la defensa: partidas de bot contra bot (todos dificiles) para
## comprobar que ningun estilo predefinido domina. Se juegan los 6 ordenes de
## asiento posibles, varias veces cada uno, para que la posicion no sesgue.
## Gana quien queda de ultimo o, si se llega al tope de manos, quien tiene
## mas fichas.
##   godot --headless --path . --script res://tests/demos/demo_equilibrio_estilos.gd

const REPETICIONES := 60     # por cada orden de asiento
const TOPE_MANOS := 150
const NIVEL := Dificultad.Nivel.DIFICIL


func _init() -> void:
	var estilos := GestorEstilos.new()
	var nombres := GestorEstilos.nombres_predefinidos()
	var victorias := {}
	var fichas_final := {}
	for n in nombres:
		victorias[n] = 0
		fichas_final[n] = 0
	var ordenes := _permutaciones(nombres)
	var partidas := 0
	var semilla := 1
	for orden in ordenes:
		for r in range(REPETICIONES):
			var p := Partida.new(["A", "B", "C"], 1000)
			var por_jugador := {}
			for i in range(3):
				var j: Jugador = p.jugadores[i]
				j.es_bot = true
				j.bot = estilos.crear_bot(orden[i], NIVEL, semilla)
				semilla += 1
				por_jugador[j] = orden[i]
			var manos := 0
			while not p.hay_ganador_partida() and manos < TOPE_MANOS:
				if not p.iniciar_mano():
					break
				manos += 1
				var pasos := 0
				while p.jugador_actual() != null and pasos < 500:
					(p.jugador_actual().bot as Bot).jugar_turno(p)
					pasos += 1
			var mejor: Jugador = p.jugadores[0]
			for j in p.jugadores:
				fichas_final[por_jugador[j]] += j.fichas
				if j.fichas > mejor.fichas:
					mejor = j
			victorias[por_jugador[mejor]] += 1
			partidas += 1
	print("Partidas jugadas: %d (3 jugadores, todos dificiles, %d manos max.)\n" % [partidas, TOPE_MANOS])
	print("  Estilo        Victorias    %      Fichas finales (promedio)")
	for n in nombres:
		print("  %-12s  %5d    %5.1f %%   %6.0f" % [n, victorias[n], 100.0 * victorias[n] / partidas, fichas_final[n] / float(partidas)])
	print("\nEquilibrio ideal: ~33 por ciento cada uno.")
	quit()


func _permutaciones(a: Array) -> Array:
	var res: Array = []
	for i in range(3):
		for j in range(3):
			for k in range(3):
				if i != j and j != k and i != k:
					res.append([a[i], a[j], a[k]])
	return res
