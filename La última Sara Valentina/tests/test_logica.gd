extends SceneTree
## Pruebas de la logica: mazo, revolver, grafos, partida y bots.
##   godot --headless --path . --script res://tests/test_logica.gd

var fallos := 0
var pruebas := 0


func _init() -> void:
	test_mazo_revolver()
	test_grafos()
	test_probabilidad()
	test_arboles()
	test_partida_reglas()
	test_partidas_simuladas()
	test_estilos()
	print("")
	print("Pruebas: %d, fallos: %d" % [pruebas, fallos])
	quit(1 if fallos > 0 else 0)


func check(c: bool, m: String) -> void:
	pruebas += 1
	if not c:
		fallos += 1
		print("FALLO: ", m)


func test_mazo_revolver() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var m := MazoLiar.new()
	m.llenar(6, 2)
	check(m.cantidad() == 20, "mazo de 20")
	m.barajar(rng)
	var cuenta := {}
	while not m.esta_vacio():
		var t: int = m.pop().tipo
		cuenta[t] = int(cuenta.get(t, 0)) + 1
	check(cuenta[CartaLiar.Tipo.REY] == 6 and cuenta[CartaLiar.Tipo.COMODIN] == 2, "composicion del mazo")
	check(m.pop() == null, "pop vacio")
	for i in range(50):
		var r := Revolver.new()
		r.cargar(rng)
		check(r.restantes() == 6, "6 camaras")
		var bangs := 0
		var pos := -1
		for k in range(6):
			if r.disparar():
				bangs += 1
				pos = k
		check(bangs == 1 and pos >= 0, "exactamente 1 bang en 6 disparos")
	var c := CartaLiar.new(CartaLiar.Tipo.COMODIN)
	check(c.vale_como(CartaLiar.Tipo.AS), "comodin vale como todo")
	check(not CartaLiar.new(CartaLiar.Tipo.REY).vale_como(CartaLiar.Tipo.AS), "rey no vale como as")


func test_grafos() -> void:
	var g := GrafoDirigido.new()
	g.agregar_arista("a", "b", 2)
	g.agregar_arista("b", "c", 2)
	g.agregar_arista("a", "c", 5)
	g.agregar_arista("c", "d", 1)
	check(g.cantidad_nodos() == 4 and g.cantidad_aristas() == 4, "conteos")
	check(g.recorrido_anchura("a") == ["a", "b", "c", "d"], "BFS")
	var r := g.camino_minimo("a", "d")
	check(r["camino"] == ["a", "b", "c", "d"] and r["costo"] == 5.0, "Dijkstra")
	check(g.camino_minimo("d", "a")["camino"].is_empty(), "sin camino")
	g.quitar_nodo("b")
	check(not g.tiene_arista("a", "b") and g.camino_minimo("a", "d")["costo"] == 6.0, "quitar nodo")
	var s := GrafoSospecha.new([0, 1, 2, 3])
	check(s.grafo.cantidad_aristas() == 12, "sospecha completa")
	var antes := s.directa(0, 1)
	s.observar(1, true)
	check(s.directa(0, 1) > antes, "mentir sube la sospecha")
	for i in range(5):
		s.observar(2, false)
	check(s.directa(0, 2) < INITIAL_SOSP() and s.directa(0, 2) >= GrafoSospecha.MIN_PESO, "verdad baja la sospecha")
	check(s.mas_sospechoso(0) == 1, "el mas sospechoso es el mentiroso")
	# indirecta: 3 confia en todos menos en 1 => 0 sospecha mas de 1 que de 3
	check(s.efectiva(0, 1) > s.efectiva(0, 3), "sospecha efectiva")
	s.quitar_jugador(1)
	check(not s.grafo.tiene_nodo(1) and not s.grafo.tiene_arista(0, 1), "quitar jugador")
	var e := GrafoEstados.new()
	var F := GrafoEstados.Fase
	check(e.puede_ir(F.TURNO, F.REVELACION) and not e.puede_ir(F.REPARTO, F.DISPARO), "transiciones")
	var sala := GrafoSala.crear(5, 2.0, 1.5, 1.2)
	var ruta := sala.ruta("silla_1", "revolver")
	check(ruta[0] == "silla_1" and ruta[ruta.size() - 1] == "revolver" and "centro" in ruta, "ruta de camara")
	check(sala.ruta("silla_0", "silla_1").size() == 2, "sillas vecinas conectadas")


func INITIAL_SOSP() -> float:
	return GrafoSospecha.INICIAL


func test_probabilidad() -> void:
	check(absf(ContextoLiar.prob_todas_validas(8, 20, 1) - 0.4) < 0.0001, "P(1 buena) = 8/20")
	check(absf(ContextoLiar.prob_todas_validas(8, 20, 2) - 0.4 * 7.0 / 19.0) < 0.0001, "P(2 buenas)")
	check(ContextoLiar.prob_todas_validas(1, 20, 2) == 0.0, "imposible")
	var x := ContextoLiar.new()
	x.hay_jugada_previa = true
	x.cartas_jugadas_rival = 3
	x.buenas_desconocidas = 2
	x.cartas_desconocidas = 15
	x.calcular_probabilidades()
	check(x.imposible and x.prob_mentira == 1.0, "3 cartas con 2 buenas = mentira segura")


func test_arboles() -> void:
	var nf := ArbolesLiar.construir(DificultadLiar.Nivel.FACIL).contar_nodos()
	var ni := ArbolesLiar.construir(DificultadLiar.Nivel.INTERMEDIO).contar_nodos()
	var nd := ArbolesLiar.construir(DificultadLiar.Nivel.DIFICIL).contar_nodos()
	print("nodos: facil %d, intermedio %d, dificil %d" % [nf, ni, nd])
	check(nf < ni and ni < nd, "mas dificultad = arbol mas grande")
	var x := ContextoLiar.new()
	x.hay_jugada_previa = true
	x.imposible = true
	x.prob_mentira = 1.0
	x.mis_cartas = 3
	var h := ArbolesLiar.construir(DificultadLiar.Nivel.DIFICIL).decidir_hoja(x)
	check(h.acusar > 0.9, "dificil acusa lo imposible")
	var d := BotLiar.distribucion(h, x, DificultadLiar.Nivel.DIFICIL, BotLiar.ESTILO_NEUTRO)
	check(absf(d.x + d.y - 1.0) < 0.0001 and d.x > 0.99, "distribucion suma 1")


func _jugadores(n: int, nivel: int, semilla: int) -> Array:
	var g := GestorEstilos.new()
	var estilos := g.nombres()
	var js: Array = []
	for i in range(n):
		var bot := g.crear_bot(estilos[i % estilos.size()], nivel, semilla + i)
		js.append(JugadorLiar.new(i, "Bot%d" % i, true, bot))
	return js


func test_partida_reglas() -> void:
	var p := PartidaLiar.new(_jugadores(4, DificultadLiar.Nivel.INTERMEDIO, 3), 11)
	p.iniciar()
	check(p.contar_cartas() == 20, "20 cartas")
	for j in p.jugadores:
		check(j.mano.size() == 5, "5 cartas c/u")
	check(p.actual().id == 0 and not p.puede_acusar(), "primer turno sin jugada previa")
	check(p.jugar_cartas([]) != "" and p.jugar_cartas([0, 1, 2, 3]) != "", "jugadas invalidas")
	check(p.jugar_cartas([0, 0]) != "", "indices repetidos")
	check(p.jugar_cartas([4, 1]) == "", "jugada valida")
	check(p.actual().id == 1 and p.puede_acusar() and p.anterior().id == 0, "pasa el turno")
	check(p.contar_cartas() == 20, "cartas conservadas")
	var cartas_p0: Array = p.jugadas[0]["cartas"]
	var miente := false
	for c in cartas_p0:
		if not (c as CartaLiar).vale_como(p.tipo_mesa):
			miente = true
	var r := p.acusar()
	check(r["mintio"] == miente, "revelacion correcta")
	check(r["perdedor"] == (p.jugadores[0] if miente else p.jugadores[1]), "pierde quien corresponde")
	check(r["tirador"] == (p.jugadores[1] if miente else p.jugadores[0]), "dispara quien gano la acusacion")
	check(r["tirador"] != r["perdedor"], "nadie se dispara a si mismo")
	check(p.fase == GrafoEstados.Fase.DISPARO, "fase disparo")
	p.disparar()
	check(p.fase == GrafoEstados.Fase.TURNO and p.ronda == 2, "nueva ronda")
	check(p.contar_cartas() == 20, "cartas conservadas tras la ronda")
	# Con 5 jugadores el mazo se escala.
	var p5 := PartidaLiar.new(_jugadores(5, DificultadLiar.Nivel.FACIL, 1), 2)
	p5.iniciar()
	check(p5.total_cartas() == 25 and p5.contar_cartas() == 25, "mazo de 25 con 5 jugadores")
	var p6 := PartidaLiar.new(_jugadores(6, DificultadLiar.Nivel.FACIL, 1), 2)
	p6.iniciar()
	check(p6.total_cartas() == 30 and p6.contar_cartas() == 30, "mazo de 30 con 6 jugadores")
	for j in p6.jugadores:
		check(j.mano.size() == 5, "6 jugadores: 5 cartas c/u")
	# Mano vacia: obligado a acusar.
	var p2 := PartidaLiar.new(_jugadores(2, DificultadLiar.Nivel.FACIL, 1), 5)
	p2.iniciar()
	p2.actual().mano.clear()
	p2.jugadas.append({"jugador": p2.jugadores[1], "cartas": [CartaLiar.new(CartaLiar.Tipo.REY)]})
	var d := p2.actual().bot.decidir(p2.contexto_para(p2.actual()))
	check(d["acusar"], "mano vacia obliga a acusar")


func test_partidas_simuladas() -> void:
	var niveles := [DificultadLiar.Nivel.FACIL, DificultadLiar.Nivel.INTERMEDIO, DificultadLiar.Nivel.DIFICIL]
	var terminaron := 0
	var total := 0
	for n in [2, 3, 4, 5]:
		for nivel in niveles:
			for s in range(8):
				total += 1
				var p := PartidaLiar.new(_jugadores(n, nivel, 100 + s * 7), 1000 + s)
				p.iniciar()
				var pasos := 0
				var ok := true
				while p.fase != GrafoEstados.Fase.FIN and pasos < 5000:
					pasos += 1
					if p.fase == GrafoEstados.Fase.TURNO:
						p.turno_bot()
					elif p.fase == GrafoEstados.Fase.DISPARO:
						p.disparar()
					if p.contar_cartas() != p.total_cartas():
						ok = false
						break
				check(ok, "cartas conservadas en toda la partida (n=%d)" % n)
				if p.fase == GrafoEstados.Fase.FIN:
					terminaron += 1
					check(p.vivos().size() == 1 and p.ganador.vivo, "un unico ganador")
	check(terminaron == total, "todas las partidas terminan (%d/%d)" % [terminaron, total])


func test_estilos() -> void:
	var g := GestorEstilos.new()
	var pa := GestorEstilos.vista_previa(g.obtener("desconfiado"), DificultadLiar.Nivel.INTERMEDIO, 0.5)
	var pc := GestorEstilos.vista_previa(g.obtener("tranquilo"), DificultadLiar.Nivel.INTERMEDIO, 0.5)
	check(pa.x >= pc.x, "desconfiado acusa al menos tanto como tranquilo")
	check(g.crear_bot("no_existe", DificultadLiar.Nivel.FACIL).nombre_estilo == "neutro", "estilo desconocido = neutro")
