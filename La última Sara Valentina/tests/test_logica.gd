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
	test_ronda_por_eliminacion()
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
	m.llenar(6)
	check(m.cantidad() == 18, "mazo de 18 (6 reyes, 6 reinas, 6 ases)")
	m.barajar(rng)
	var cuenta := {}
	while not m.esta_vacio():
		var t: int = m.pop().tipo
		cuenta[t] = int(cuenta.get(t, 0)) + 1
	check(cuenta[CartaLiar.Tipo.REY] == 6 and cuenta[CartaLiar.Tipo.REINA] == 6 and cuenta[CartaLiar.Tipo.AS] == 6, "composicion del mazo")
	check(cuenta.size() == 3, "el mazo solo tiene reyes, reinas y ases (sin comodines)")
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
	var c := CartaLiar.new(CartaLiar.Tipo.REY)
	check(c.vale_como(CartaLiar.Tipo.REY), "un rey vale como rey")
	check(not c.vale_como(CartaLiar.Tipo.REINA) and not c.vale_como(CartaLiar.Tipo.AS), "una carta solo vale como su propio tipo")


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


## La ronda solo sube al eliminar a alguien y el mazo se ajusta a los jugadores que quedan.
func test_ronda_por_eliminacion() -> void:
	for semilla in range(20):
		var p := PartidaLiar.new(_jugadores(6, DificultadLiar.Nivel.FACIL, semilla), 500 + semilla)
		p.iniciar()
		var eliminados := 0
		var pasos := 0
		while p.fase != GrafoEstados.Fase.FIN and pasos < 2000:
			pasos += 1
			var vivos_antes: int = p.vivos().size()
			if p.fase == GrafoEstados.Fase.TURNO:
				check(p.ronda == 1 + eliminados, "la ronda es 1 + eliminados")
				check(p.total_cartas() == PartidaLiar.CONFIG_MAZO[p.vivos().size()][1] * 3, "el mazo corresponde a los vivos")
				check(p.contar_cartas() == p.total_cartas(), "no se pierden cartas")
				for j in p.vivos():
					check(j.mano.size() <= p.cartas_por_mano, "mano dentro del limite")
				p.turno_bot()
			if p.fase == GrafoEstados.Fase.DISPARO:
				p.disparar()
				if p.vivos().size() < vivos_antes:
					eliminados += 1
		check(p.fase == GrafoEstados.Fase.FIN and eliminados == 5, "la partida termina con 5 eliminados")
	# Se puede jugar de 1 hasta todas las cartas de la mano.
	var q := PartidaLiar.new(_jugadores(4, DificultadLiar.Nivel.FACIL, 9), 77)
	q.iniciar()
	check(q.jugar_cartas(range(q.actual().mano.size())) == "" and q.jugadas[0]["cartas"].size() == 5, "se pueden jugar las 5 cartas")


func test_partida_reglas() -> void:
	var p := PartidaLiar.new(_jugadores(4, DificultadLiar.Nivel.INTERMEDIO, 3), 11)
	p.iniciar()
	check(p.contar_cartas() == 21, "21 cartas con 4 jugadores")
	for j in p.jugadores:
		check(j.mano.size() == 5, "5 cartas c/u")
	check(p.actual().id == 0 and not p.puede_acusar(), "primer turno sin jugada previa")
	check(p.jugar_cartas([]) != "" and p.jugar_cartas([0, 0]) != "" and p.jugar_cartas([0, 99]) != "", "jugadas invalidas")
	check(p.jugar_cartas([0, 0]) != "", "indices repetidos")
	check(p.jugar_cartas([4, 1]) == "", "jugada valida")
	check(p.actual().id == 1 and p.puede_acusar() and p.anterior().id == 0, "pasa el turno")
	check(p.contar_cartas() == 21, "cartas conservadas")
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
	var hubo_bang := p.disparar()
	check(p.fase == GrafoEstados.Fase.TURNO and p.manos == 2, "se reparte de nuevo tras el disparo")
	check(p.ronda == (2 if hubo_bang else 1), "la ronda solo sube si alguien es eliminado")
	check(p.contar_cartas() == p.total_cartas(), "cartas conservadas tras la ronda")
	# Con 5 jugadores el mazo se escala.
	var p5 := PartidaLiar.new(_jugadores(5, DificultadLiar.Nivel.FACIL, 1), 2)
	p5.iniciar()
	check(p5.total_cartas() == 27 and p5.contar_cartas() == 27, "mazo de 27 con 5 jugadores")
	# El mazo y la mano dependen de cuantos juegan (CONFIG_MAZO) y siempre alcanzan para repartir.
	var esperado := {2: [12, 4], 3: [15, 4], 4: [21, 5], 5: [27, 5], 6: [30, 5]}
	for n in esperado:
		for semilla in range(30):                # muchas partidas: nunca sale un as ni falta mazo
			var pn := PartidaLiar.new(_jugadores(n, DificultadLiar.Nivel.FACIL, 1), 100 + semilla)
			pn.iniciar()
			check(pn.tipo_mesa in [CartaLiar.Tipo.REY, CartaLiar.Tipo.REINA, CartaLiar.Tipo.AS], "la mesa pide rey, reina o as")
			for j in pn.jugadores:
				check(j.mano.size() == esperado[n][1], "%d jugadores: %d cartas c/u" % [n, esperado[n][1]])
			check(pn.total_cartas() == esperado[n][0] and pn.contar_cartas() == esperado[n][0], "%d jugadores: mazo de %d" % [n, esperado[n][0]])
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
	for n in [2, 3, 4, 5, 6]:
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
