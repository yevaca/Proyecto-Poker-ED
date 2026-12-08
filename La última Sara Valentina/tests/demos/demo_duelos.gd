extends SceneTree
## Partidas simuladas de 4 bots (1 Dificil, 1 Intermedio, 2 Faciles... por asiento rotado)
## para comprobar que mas dificultad = gana mas. Con 4 jugadores el azar es 25 %.
##   godot --headless --path . --script res://tests/demos/demo_duelos.gd

const PARTIDAS := 600


func _init() -> void:
	var N := DificultadLiar.Nivel
	var niveles := [N.DIFICIL, N.INTERMEDIO, N.FACIL, N.FACIL]
	var victorias := {N.DIFICIL: 0, N.INTERMEDIO: 0, N.FACIL: 0}
	var g := GestorEstilos.new()
	var estilos := g.nombres()
	for k in range(PARTIDAS):
		var js: Array = []
		var rot := k % 4                       # rota los asientos para no favorecer a nadie
		for i in range(4):
			var nivel: int = niveles[(i + rot) % 4]
			var bot := g.crear_bot("tranquilo", nivel, k * 10 + i)
			js.append(JugadorLiar.new(i, "B%d" % i, true, bot))
		var p := PartidaLiar.new(js, 5000 + k)
		p.iniciar()
		var pasos := 0
		while p.fase != GrafoEstados.Fase.FIN and pasos < 5000:
			pasos += 1
			if p.fase == GrafoEstados.Fase.TURNO:
				p.turno_bot()
			else:
				p.disparar()
		victorias[p.ganador.bot.nivel] += 1
	print("Victorias de %d partidas (2 Faciles juntos, azar = 25 %% por jugador, 50 %% para el par):" % PARTIDAS)
	print("  Dificil:    %.1f %%" % (100.0 * victorias[N.DIFICIL] / PARTIDAS))
	print("  Intermedio: %.1f %%" % (100.0 * victorias[N.INTERMEDIO] / PARTIDAS))
	print("  Faciles (par): %.1f %%" % (100.0 * victorias[N.FACIL] / PARTIDAS))
	quit()
