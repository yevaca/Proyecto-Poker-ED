extends SceneTree
## DEMO (c) para la defensa: mide cuan dificil es cada nivel de bot.
##   godot --headless --path . --script res://tests/demos/demo_dificultad.gd
## Imprime, por nivel: con que frecuencia se retira ante una apuesta, con que
## frecuencia sube y cuantas manos llegan al showdown; y quien gana al jugar los
## tres niveles entre si y contra rivales "humanos" simulados.

const MANOS := 600
const TOPE_MANOS := 200
const N := Dificultad.Nivel

var _tipo := {}      # Jugador -> String (para que el conteo sepa de quien es cada accion)
var _stat := {}      # tipo -> {"decisiones": int, "ante_apuesta": int, "retiros": int, "subidas": int}


func _init() -> void:
	print("=== Estadisticas de juego (mesa de 4 bots del mismo nivel, estilo neutro) ===")
	for nivel in [N.FACIL, N.INTERMEDIO, N.DIFICIL]:
		_mesa_igual(nivel)
	print("\n=== Entre ellos: mesa de 3 (Facil, Intermedio, Dificil), 300 partidas ===")
	_torneo_niveles()
	print("\n=== Contra rivales humanos simulados (1 bot + 2 rivales), fichas ganadas por mano ===")
	for rival in ["estacion", "agresivo", "tight"]:
		var linea := "vs %-9s" % rival
		for nivel in [N.FACIL, N.INTERMEDIO, N.DIFICIL]:
			linea += "  %s: %+6.1f" % [Dificultad.nombre(nivel), _contra_humano(nivel, rival)]
		print(linea)
	quit()


func _registrar(p: Partida) -> void:
	p.accion_realizada.connect(func(j: Jugador, tipo: int, _m: int):
		var t: String = _tipo.get(j, "")
		if t == "" or not _stat.has(t):
			return
		var s: Dictionary = _stat[t]
		s["decisiones"] += 1
		if tipo == Partida.TipoAccion.FOLD:
			s["retiros"] += 1
		elif tipo == Partida.TipoAccion.SUBIR or tipo == Partida.TipoAccion.ALL_IN:
			s["subidas"] += 1)


func _mesa_igual(nivel: int) -> void:
	var nombre := Dificultad.nombre(nivel)
	_stat[nombre] = {"decisiones": 0, "ante_apuesta": 0, "retiros": 0, "subidas": 0}
	var p := Partida.new(["A", "B", "C", "D"], 1000000)
	_registrar(p)
	for i in range(4):
		var j: Jugador = p.jugadores[i]
		j.es_bot = true
		j.bot = Bot.new(nivel, "neutro", DecisionBot.ESTILO_NEUTRO, 500 + i)
		_tipo[j] = nombre
	var showdowns := 0
	var manos := 0
	var pliegues_ante_apuesta := 0
	var enfrentadas := 0
	p.mano_terminada.connect(func(res: Array):
		if p.fase == Partida.Fase.SHOWDOWN or p.mesa.obtener_cartas().size() == 5:
			showdowns += 1)
	for m in range(MANOS):
		for j in p.jugadores:
			j.fichas = 1000000
		if not p.iniciar_mano():
			break
		manos += 1
		var pasos := 0
		while p.jugador_actual() != null and pasos < 500:
			var j := p.jugador_actual()
			var ctx := ContextoBot.desde_partida(p, j)
			if ctx.a_igualar > 0:
				enfrentadas += 1
				var d: Dictionary = (j.bot as Bot).decidir(ctx)
				if d["accion"] == DecisionBot.Accion.RETIRARSE:
					pliegues_ante_apuesta += 1
				# se ejecuta exactamente la decision ya tomada
				match d["accion"]:
					DecisionBot.Accion.RETIRARSE: p.accion_fold()
					DecisionBot.Accion.IGUALAR: p.accion_igualar()
					_:
						var total: int = d["total"]
						if total >= j.apuesta_actual + j.fichas: p.accion_all_in()
						elif not p.accion_subir(total): p.accion_igualar()
			else:
				(j.bot as Bot).jugar_turno(p)
			pasos += 1
	var s: Dictionary = _stat[nombre]
	print("%-10s se retira ante apuesta: %4.1f %%   sube (de todas sus acciones): %4.1f %%" % [
		nombre,
		100.0 * pliegues_ante_apuesta / maxf(enfrentadas, 1),
		100.0 * s["subidas"] / maxf(s["decisiones"], 1)])


func _torneo_niveles() -> void:
	var niveles := [N.FACIL, N.INTERMEDIO, N.DIFICIL]
	var victorias := [0, 0, 0]
	var fichas := [0, 0, 0]
	var sem := 1
	var ordenes := [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
	for orden in ordenes:
		for r in range(50):
			var p := Partida.new(["A", "B", "C"], 1000)
			for i in range(3):
				var j: Jugador = p.jugadores[i]
				j.es_bot = true
				j.bot = Bot.new(niveles[orden[i]], "neutro", DecisionBot.ESTILO_NEUTRO, sem)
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
			var mejor := 0
			for i in range(3):
				fichas[orden[i]] += (p.jugadores[i] as Jugador).fichas
				if (p.jugadores[i] as Jugador).fichas > (p.jugadores[mejor] as Jugador).fichas:
					mejor = i
			victorias[orden[mejor]] += 1
	for k in range(3):
		print("%-10s gana %5.1f %%   (fichas finales promedio: %.0f)" % [Dificultad.nombre(niveles[k]), victorias[k] / 3.0, fichas[k] / 300.0])


## Rival humano simulado: "estacion" (siempre iguala), "agresivo" (sube casi siempre)
## o "tight" (solo juega manos fuertes).
func _accion_humano(tipo: String, p: Partida, j: Jugador, rng: RandomNumberGenerator) -> void:
	var ctx := ContextoBot.desde_partida(p, j)
	match tipo:
		"estacion":
			p.accion_igualar()
		"agresivo":
			if ctx.puede_subir and rng.randf() < 0.55:
				var total := ctx.subida_minima_total + 20 * rng.randi_range(0, 4)
				if total >= j.apuesta_actual + j.fichas or not p.accion_subir(total):
					p.accion_igualar()
			else:
				p.accion_igualar()
		_:
			if ctx.fuerza >= 0.45 or ctx.a_igualar == 0:
				p.accion_igualar()
			else:
				p.accion_fold()


func _contra_humano(nivel: int, rival: String) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var total := 0.0
	var manos_tot := 0
	for r in range(12):
		var p := Partida.new(["Bot", "H1", "H2"], 100000)
		var bot_j: Jugador = p.jugadores[0]
		bot_j.es_bot = true
		bot_j.bot = Bot.new(nivel, "neutro", DecisionBot.ESTILO_NEUTRO, 900 + r)
		for m in range(150):
			for j in p.jugadores:
				j.fichas = 100000 if j != bot_j else bot_j.fichas
			var antes := bot_j.fichas
			if not p.iniciar_mano():
				break
			var pasos := 0
			while p.jugador_actual() != null and pasos < 500:
				var j := p.jugador_actual()
				if j == bot_j:
					(bot_j.bot as Bot).jugar_turno(p)
				else:
					_accion_humano(rival, p, j, rng)
				pasos += 1
			total += bot_j.fichas - antes
			manos_tot += 1
			# se rota el asiento del bot para no depender de la posicion
			bot_j.fichas = 100000
	return total / maxf(manos_tot, 1)
