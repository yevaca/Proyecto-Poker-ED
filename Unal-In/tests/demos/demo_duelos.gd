extends SceneTree
## DEMO (c): duelos 1 contra 1 entre niveles (estilo neutro). Se alternan los
## asientos para que la posicion no sesgue. Gana quien se queda con todas las
## fichas o, al llegar al tope de manos, quien tiene mas.
##   godot --headless --path . --script res://tests/demos/demo_duelos.gd

const PARTIDAS := 400
const TOPE_MANOS := 250
const N := Dificultad.Nivel


func _init() -> void:
	for par in [[N.FACIL, N.INTERMEDIO], [N.DIFICIL, N.INTERMEDIO], [N.FACIL, N.DIFICIL]]:
		var g := duelo(par[0], par[1], PARTIDAS)
		print("%-10s contra %-10s: %-10s gana %4.1f %%" % [Dificultad.nombre(par[0]), Dificultad.nombre(par[1]), Dificultad.nombre(par[0]), g])
	quit()


## Porcentaje de partidas ganadas por `a` contra `b`.
static func duelo(a: int, b: int, partidas: int, semilla: int = 1) -> float:
	var gana := 0
	var sem := semilla
	for k in range(partidas):
		# igual que en el juego: ciegas iniciales segun las fichas y progresivas
		var ciega0: int = Partida.ciega_grande_inicial(1000)
		var p := Partida.new(["A", "B"], 1000, ciega0 / 2, ciega0)
		p.ciegas_progresivas = true
		var asiento_a := k % 2
		for i in range(2):
			var j: Jugador = p.jugadores[i]
			j.es_bot = true
			j.bot = Bot.new(a if i == asiento_a else b, "neutro", DecisionBot.ESTILO_NEUTRO, sem)
			sem += 1
		var manos := 0
		while not p.hay_ganador_partida() and manos < TOPE_MANOS:
			if not p.iniciar_mano():
				break
			manos += 1
			var pasos := 0
			while p.jugador_actual() != null and pasos < 500:
				(p.jugador_actual().bot as Bot).jugar_turno(p)
				pasos += 1
		var fa: int = (p.jugadores[asiento_a] as Jugador).fichas
		var fb: int = (p.jugadores[1 - asiento_a] as Jugador).fichas
		if fa > fb:
			gana += 1
	return 100.0 * gana / float(partidas)
