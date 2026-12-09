extends SceneTree
## DEMO (a) para la defensa: la MISMA situacion sorteada 1000 veces por cada
## dificultad, con el histograma de acciones. Muestra que el arbol da pesos y
## no una decision fija: el bot es no determinista, pero la dificultad
## concentra la probabilidad en la mejor jugada.
##   godot --headless --path . --script res://tests/demos/demo_histograma_bots.gd

const SORTEOS := 1000


func _init() -> void:
	var situaciones := [
		{"titulo": "Mano fuerte (0.85), nadie ha apostado", "fuerza": 0.85, "a_igualar": 0},
		{"titulo": "Mano media (0.45), apuesta pequena a igualar", "fuerza": 0.45, "a_igualar": 30},
		{"titulo": "Mano debil (0.12), apuesta grande a igualar", "fuerza": 0.12, "a_igualar": 150},
		{"titulo": "Mano debil (0.12), nadie ha apostado (¿farol?)", "fuerza": 0.12, "a_igualar": 0},
	]
	for s in situaciones:
		print("\n=== %s ===" % s["titulo"])
		for nivel in [Dificultad.Nivel.FACIL, Dificultad.Nivel.INTERMEDIO, Dificultad.Nivel.DIFICIL]:
			_histograma(nivel, s["fuerza"], s["a_igualar"])
	print("\n=== Arbol dificil (estructura) ===")
	print(ArbolesDecision.construir(Dificultad.Nivel.DIFICIL).a_texto().substr(0, 900), "...")
	quit()


func _histograma(nivel: int, fuerza: float, a_igualar: int) -> void:
	var x := ContextoBot.new()
	x.fuerza = fuerza
	x.a_igualar = a_igualar
	x.bote = 100
	x.fichas = 1000
	x.etapa = 1
	x.subida_minima_total = a_igualar + 20
	x.apuesta_actual_mesa = a_igualar
	x.rivales_activos = 2
	x.calcular_derivados()
	var bot := Bot.new(nivel, "neutro", DecisionBot.ESTILO_NEUTRO, 2026)
	var conteo := [0, 0, 0]
	for _i in range(SORTEOS):
		conteo[bot.decidir(x)["accion"]] += 1
	var nombres := ["Retirarse", "Igualar  ", "Subir    "]
	print("  %s  (hoja: %s)" % [Dificultad.nombre(nivel), bot.ultima_hoja.etiqueta])
	for k in range(3):
		var barras := "#".repeat(int(round(conteo[k] / 20.0)))
		print("    %s %4d  %s" % [nombres[k], conteo[k], barras])
