extends SceneTree
## Pruebas de los bots (arboles de decision, pesos, estilo y sorteo):
##   godot --headless --path . --script res://tests/test_bots.gd

var fallos := 0
var pruebas := 0


func _init() -> void:
	test_tamano_arboles()
	test_hojas_validas()
	test_chen_y_fuerza()
	test_potencial()
	test_distribucion()
	test_estilo_cambia_probabilidades()
	test_sorteo_semilla()
	test_monto_subida()
	test_historial()
	test_partidas_bot_vs_bot()
	test_equidad_simulada()
	test_dificultad_se_nota()
	print("")
	print("Pruebas: %d, fallos: %d" % [pruebas, fallos])
	quit(1 if fallos > 0 else 0)


func check(condicion: bool, mensaje: String) -> void:
	pruebas += 1
	if not condicion:
		fallos += 1
		print("FALLO: ", mensaje)


func c(valor: int, palo: String) -> Carta:
	return Carta.new(valor, palo)


func ctx(fuerza: float, a_igualar: int, bote: int = 100, fichas: int = 1000) -> ContextoBot:
	var x := ContextoBot.new()
	x.fuerza = fuerza
	x.a_igualar = a_igualar
	x.bote = bote
	x.fichas = fichas
	x.etapa = 1
	x.subida_minima_total = 40
	x.apuesta_actual_mesa = a_igualar
	x.rivales_activos = 2
	x.calcular_derivados()
	return x


func test_tamano_arboles() -> void:
	var f := ArbolesDecision.construir(Dificultad.Nivel.FACIL)
	var i := ArbolesDecision.construir(Dificultad.Nivel.INTERMEDIO)
	var d := ArbolesDecision.construir(Dificultad.Nivel.DIFICIL)
	print("Nodos: facil %d, intermedio %d, dificil %d" % [f.contar_nodos(), i.contar_nodos(), d.contar_nodos()])
	check(f.contar_nodos() == 11, "facil tiene 11 nodos")
	check(i.contar_nodos() == 27, "intermedio tiene 27 nodos")
	check(d.contar_nodos() == 45, "dificil tiene 45 nodos")
	for a in [f, i, d]:
		check(a.contar_nodos() == 2 * a.contar_hojas() - 1, "arbol binario completo: n = 2h - 1")


func _recorrer(n: NodoDecision, f: Callable) -> void:
	f.call(n)
	if not n.es_hoja:
		_recorrer(n.si, f)
		_recorrer(n.no, f)


func test_hojas_validas() -> void:
	for nivel in [Dificultad.Nivel.FACIL, Dificultad.Nivel.INTERMEDIO, Dificultad.Nivel.DIFICIL]:
		var arbol := ArbolesDecision.construir(nivel)
		var malas := [0]
		_recorrer(arbol, func(n: NodoDecision):
			if n.es_hoja and (n.pesos.x < 0 or n.pesos.y < 0 or n.pesos.z < 0 or n.pesos.x + n.pesos.y + n.pesos.z <= 0):
				malas[0] += 1)
		check(malas[0] == 0, "hojas con pesos validos (nivel %d)" % nivel)
	# El arbol facil jamas puede sugerir un farol: con mano debil nunca pesa "subir".
	var facil := ArbolesDecision.construir(Dificultad.Nivel.FACIL)
	for a in [0, 50]:
		var h := facil.decidir_hoja(ctx(0.1, a))
		check(h.pesos.z <= 0.05, "facil no hace farol con mano debil (apuesta %d, peso %.2f)" % [a, h.pesos.z])


func test_chen_y_fuerza() -> void:
	check(AnalisisMano.chen([c(14, "picas"), c(14, "corazones")]) == 20.0, "Chen AA = 20")
	check(AnalisisMano.chen([c(14, "picas"), c(13, "picas")]) == 12.0, "Chen AKs = 12")
	check(AnalisisMano.chen([c(7, "picas"), c(2, "corazones")]) < 0.0, "Chen 72o negativo")
	var aa := AnalisisMano.fuerza([c(14, "picas"), c(14, "corazones")], [])
	var o72 := AnalisisMano.fuerza([c(7, "picas"), c(2, "corazones")], [])
	check(aa > 0.95 and o72 < 0.1, "fuerza preflop AA alta, 72o baja")
	var mesa := [c(2, "treboles"), c(9, "diamantes"), c(12, "picas")]
	var par := AnalisisMano.fuerza([c(12, "corazones"), c(5, "picas")], mesa)
	var alta := AnalisisMano.fuerza([c(13, "corazones"), c(5, "picas")], mesa)
	var trio := AnalisisMano.fuerza([c(12, "corazones"), c(12, "treboles")], mesa)
	check(alta < par and par < trio, "fuerza postflop: alta < par < trio")
	for _i in range(200):
		var f := AnalisisMano.fuerza([c(randi_range(2, 14), "picas"), c(randi_range(2, 14), "corazones")], mesa)
		check(f >= 0.0 and f <= 1.0, "fuerza siempre en 0..1")


func test_potencial() -> void:
	var mesa := [c(2, "picas"), c(9, "picas"), c(12, "diamantes")]
	var color := AnalisisMano.potencial([c(5, "picas"), c(13, "picas")], mesa)
	check(color >= 0.36, "proyecto de color en el flop (9 outs)")
	var abierta := AnalisisMano.potencial([c(7, "corazones"), c(8, "treboles")], [c(5, "picas"), c(6, "diamantes"), c(13, "corazones")])
	check(abierta >= 0.32, "escalera abierta (8 outs)")
	var nada := AnalisisMano.potencial([c(14, "corazones"), c(3, "treboles")], [c(7, "picas"), c(9, "diamantes"), c(12, "corazones")])
	check(nada == 0.0, "sin proyecto no hay potencial")
	var river := AnalisisMano.potencial([c(5, "picas"), c(13, "picas")], mesa + [c(4, "picas"), c(6, "treboles")])
	check(river == 0.0, "en el river ya no hay potencial")


func test_distribucion() -> void:
	for nivel in [Dificultad.Nivel.FACIL, Dificultad.Nivel.INTERMEDIO, Dificultad.Nivel.DIFICIL]:
		var arbol := ArbolesDecision.construir(nivel)
		for fuerza in [0.0, 0.2, 0.5, 0.8, 1.0]:
			for a in [0, 30, 600]:
				var x := ctx(fuerza, a)
				var h := arbol.decidir_hoja(x)
				var p := DecisionBot.distribucion(h, x, nivel, DecisionBot.ESTILO_NEUTRO)
				check(absf(p.x + p.y + p.z - 1.0) < 0.0001, "probabilidades suman 1")
				check(p.y >= DecisionBot.PISO - 0.0001, "igualar tiene al menos el piso")
				check(p.y < 1.0, "nunca 100 % igualar")
				if a == 0:
					check(p.x == 0.0, "no se retira si puede hacer check")
				else:
					check(p.x >= DecisionBot.PISO - 0.0001, "retirarse tiene piso cuando hay apuesta")
				check(p.z >= DecisionBot.PISO - 0.0001, "subir tiene piso")
	# Sin fichas para subir: subir queda excluido.
	var corto := ctx(0.9, 500, 100, 300)
	var p2 := DecisionBot.distribucion(ArbolesDecision.construir(Dificultad.Nivel.DIFICIL).decidir_hoja(corto), corto, Dificultad.Nivel.DIFICIL, DecisionBot.ESTILO_NEUTRO)
	check(p2.z == 0.0, "no se puede subir si todo es para igualar")
	# Mayor dificultad concentra mas la probabilidad en la mejor jugada.
	var fuerte := ctx(0.9, 0)
	var pf := DecisionBot.distribucion(ArbolesDecision.construir(Dificultad.Nivel.FACIL).decidir_hoja(fuerte), fuerte, Dificultad.Nivel.FACIL, DecisionBot.ESTILO_NEUTRO)
	var pd := DecisionBot.distribucion(ArbolesDecision.construir(Dificultad.Nivel.DIFICIL).decidir_hoja(fuerte), fuerte, Dificultad.Nivel.DIFICIL, DecisionBot.ESTILO_NEUTRO)
	check(pd.z > pf.z, "con mano fuerte el dificil sube mas seguido que el facil")


func test_estilo_cambia_probabilidades() -> void:
	var nivel := Dificultad.Nivel.INTERMEDIO
	var x := ctx(0.45, 40)
	var h := ArbolesDecision.construir(nivel).decidir_hoja(x)
	var agresivo := {"agresividad": 1.8, "cautela": 0.6, "farol": 0.5, "azar": 0.1}
	var conservador := {"agresividad": 0.5, "cautela": 1.6, "farol": 0.05, "azar": 0.05}
	var pa := DecisionBot.distribucion(h, x, nivel, agresivo)
	var pc := DecisionBot.distribucion(h, x, nivel, conservador)
	check(pa.z > pc.z, "el agresivo sube mas que el conservador")
	check(pa.x < pc.x, "el agresivo se retira menos que el conservador")
	# Farol: con mano debil el faroleador sube mas (si la dificultad lo permite).
	var debil := ctx(0.1, 0)
	var hd := ArbolesDecision.construir(nivel).decidir_hoja(debil)
	var sin_farol := DecisionBot.distribucion(hd, debil, nivel, {"agresividad": 1.0, "cautela": 1.0, "farol": 0.0, "azar": 0.0})
	var con_farol := DecisionBot.distribucion(hd, debil, nivel, {"agresividad": 1.0, "cautela": 1.0, "farol": 1.0, "azar": 0.0})
	check(con_farol.z > sin_farol.z, "el farol sube la probabilidad de subir con mano debil")
	var hf := ArbolesDecision.construir(Dificultad.Nivel.FACIL).decidir_hoja(debil)
	var f1 := DecisionBot.distribucion(hf, debil, Dificultad.Nivel.FACIL, {"agresividad": 1.0, "cautela": 1.0, "farol": 0.0, "azar": 0.0})
	var f2 := DecisionBot.distribucion(hf, debil, Dificultad.Nivel.FACIL, {"agresividad": 1.0, "cautela": 1.0, "farol": 1.0, "azar": 0.0})
	check(is_equal_approx(f1.z, f2.z), "el bot facil ignora el farol del estilo")


func test_sorteo_semilla() -> void:
	var a := Bot.new(Dificultad.Nivel.DIFICIL, "neutro", DecisionBot.ESTILO_NEUTRO, 42)
	var b := Bot.new(Dificultad.Nivel.DIFICIL, "neutro", DecisionBot.ESTILO_NEUTRO, 42)
	var x := ctx(0.6, 40)
	var ok := true
	for _i in range(50):
		var da := a.decidir(x)
		var db := b.decidir(x)
		if da["accion"] != db["accion"] or da["total"] != db["total"]:
			ok = false
	check(ok, "misma semilla = mismas decisiones")
	var conteo := [0, 0, 0]
	var r := Bot.new(Dificultad.Nivel.FACIL, "neutro", DecisionBot.ESTILO_NEUTRO, 7)
	for _i in range(3000):
		conteo[r.decidir(ctx(0.2, 40))["accion"]] += 1
	check(conteo[0] > 0 and conteo[1] > 0 and conteo[2] > 0, "con mano debil sale de todo (hay ruido): %s" % str(conteo))


func test_monto_subida() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	for t in [NodoDecision.Tamano.MINIMO, NodoDecision.Tamano.MEDIA, NodoDecision.Tamano.BOTE, NodoDecision.Tamano.ALL_IN]:
		for nivel in [Dificultad.Nivel.FACIL, Dificultad.Nivel.DIFICIL]:
			for _i in range(30):
				var x := ctx(0.7, 40, 200, 500)
				var m := DecisionBot.monto_subida(t, x, nivel, rng)
				check(m >= x.subida_minima_total and m <= x.apuesta_propia + x.fichas, "monto de subida dentro de limites")
	var x2 := ctx(0.7, 40, 200, 500)
	check(DecisionBot.monto_subida(NodoDecision.Tamano.ALL_IN, x2, Dificultad.Nivel.DIFICIL, rng) == 500, "ALL_IN apuesta todo")
	var corto := ctx(0.7, 40, 200, 45)
	corto.subida_minima_total = 100
	check(DecisionBot.monto_subida(NodoDecision.Tamano.MINIMO, corto, Dificultad.Nivel.DIFICIL, rng) == 45, "si no alcanza la minima, all-in")


func test_historial() -> void:
	var h := HistorialAcciones.new()
	check(h.frecuencia_subidas("ana") == 0.0, "sin datos, frecuencia 0")
	for i in range(4):
		h.registrar("ana", Partida.TipoAccion.SUBIR)
		h.registrar("ana", Partida.TipoAccion.IGUALAR)
	check(h.cantidad("ana") == 8 and is_equal_approx(h.frecuencia_subidas("ana"), 0.5), "frecuencia 50 %")
	for i in range(10):
		h.registrar("ana", Partida.TipoAccion.FOLD)
	check(h.cantidad("ana") == HistorialAcciones.VENTANA, "la ventana no pasa de 10")
	check(h.frecuencia_subidas("ana") == 0.0, "las acciones viejas salen de la ventana")
	check(h.frecuencia_subidas("ana") == 0.0 and h.cantidad("luis") == 0, "cada jugador tiene su cola")


## Partidas completas bot contra bot: nunca se traba, se conservan las fichas.
func test_partidas_bot_vs_bot() -> void:
	var niveles := [Dificultad.Nivel.FACIL, Dificultad.Nivel.INTERMEDIO, Dificultad.Nivel.DIFICIL]
	for sem in range(6):
		var n := 3 + sem
		var nombres: Array = []
		for i in range(n):
			nombres.append("Bot%d" % i)
		var p := Partida.new(nombres, 1000)
		var hist := HistorialAcciones.new()
		hist.conectar(p)
		for i in range(n):
			var j: Jugador = p.jugadores[i]
			j.es_bot = true
			var b := Bot.new(niveles[i % 3], "neutro", DecisionBot.ESTILO_NEUTRO, sem * 100 + i)
			b.historial = hist
			j.bot = b
		var manos := 0
		while not p.hay_ganador_partida() and manos < 300:
			if not p.iniciar_mano():
				break
			manos += 1
			var pasos := 0
			while p.jugador_actual() != null:
				var j := p.jugador_actual()
				(j.bot as Bot).jugar_turno(p)
				pasos += 1
				if pasos > 500:
					check(false, "la mano no termino (se trabo)")
					break
		var suma := 0
		for j in p.jugadores:
			suma += j.fichas
		check(suma == 1000 * n, "fichas conservadas en partida de bots (%d jugadores)" % n)
		print("Partida %d jugadores: %d manos, ganador: %s" % [n, manos, p.ganador_partida().nombre if p.hay_ganador_partida() else "(sin terminar)"])


## La dificultad se NOTA: en una mesa de Facil, Intermedio y Dificil (rotando los
## asientos) el Dificil termina con mas fichas que el Intermedio y este que el
## Facil. Ademas el Dificil casi nunca se retira "por sistema": ante una apuesta
## razonable se retira menos de la mitad de las veces.
func test_dificultad_se_nota() -> void:
	var niveles := [Dificultad.Nivel.FACIL, Dificultad.Nivel.INTERMEDIO, Dificultad.Nivel.DIFICIL]
	var fichas := [0, 0, 0]
	var ordenes := [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
	var sem := 1
	for orden in ordenes:
		for r in range(12):
			var p := Partida.new(["A", "B", "C"], 1000)
			for i in range(3):
				var j: Jugador = p.jugadores[i]
				j.es_bot = true
				j.bot = Bot.new(niveles[orden[i]], "neutro", DecisionBot.ESTILO_NEUTRO, sem)
				sem += 1
			var manos := 0
			while not p.hay_ganador_partida() and manos < 200:
				if not p.iniciar_mano():
					break
				manos += 1
				var pasos := 0
				while p.jugador_actual() != null and pasos < 500:
					(p.jugador_actual().bot as Bot).jugar_turno(p)
					pasos += 1
			for i in range(3):
				fichas[orden[i]] += (p.jugadores[i] as Jugador).fichas
	print("Fichas finales (72 partidas): facil %d, intermedio %d, dificil %d" % fichas)
	check(fichas[2] > fichas[1] and fichas[1] > fichas[0], "a mayor dificultad, mas fichas (dificil > intermedio > facil)")
	check(fichas[2] > 1.5 * fichas[0], "el dificil le gana con claridad al facil")
	# Retiros ante una apuesta de media bote con una mano promedio (preflop)
	var retiros := {}
	for n in niveles:
		var b := Bot.new(n, "neutro", DecisionBot.ESTILO_NEUTRO, 5)
		var x := ContextoBot.new()
		x.fuerza = 0.3
		x.etapa = 0
		x.a_igualar = 40
		x.bote = 80
		x.fichas = 1000
		x.subida_minima_total = 80
		x.apuesta_actual_mesa = 40
		x.rivales_activos = 2
		x.posicion = 0.5
		x.calcular_derivados()
		var cuenta := 0
		for k in range(400):
			if b.decidir(x)["accion"] == DecisionBot.Accion.RETIRARSE:
				cuenta += 1
		retiros[n] = cuenta / 400.0
	print("Se retira con mano promedio ante media apuesta: facil %.0f %%, intermedio %.0f %%, dificil %.0f %%" % [
		100.0 * retiros[niveles[0]], 100.0 * retiros[niveles[1]], 100.0 * retiros[niveles[2]]])
	check(retiros[Dificultad.Nivel.DIFICIL] < 0.5, "el dificil no se retira por sistema")


## La simulacion Monte Carlo da probabilidades razonables y la pila corta se detecta.
func test_equidad_simulada() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var ases := [Carta.new(14, "picas"), Carta.new(14, "corazones")]
	var basura := [Carta.new(7, "picas"), Carta.new(2, "corazones")]
	var e_ases := ContextoBot.simular_equidad(ases, [], 1, 300, rng)
	var e_basura := ContextoBot.simular_equidad(basura, [], 1, 300, rng)
	check(e_ases > 0.75 and e_ases < 0.95, "dos ases preflop ganan ~85 %% (%.2f)" % e_ases)
	check(e_basura > 0.25 and e_basura < 0.45, "7-2 ganan ~35 %% (%.2f)" % e_basura)
	var mesa := [Carta.new(14, "treboles"), Carta.new(9, "diamantes"), Carta.new(3, "picas")]
	var e_trio := ContextoBot.simular_equidad(ases + [], mesa, 2, 300, rng)
	check(e_trio > 0.9, "trio de ases en el flop casi siempre gana (%.2f)" % e_trio)
	var x := ContextoBot.new()
	x.ciega_grande = 100
	x.fichas = 600
	x.calcular_derivados()
	check(is_equal_approx(x.pila_en_ciegas, 6.0), "la pila se mide en ciegas grandes")
	check(NodoDecision._responder(NodoDecision.Pregunta.POCAS_CIEGAS, 10.0, x), "6 ciegas es pila corta")
	x.equidad_simulada = 0.8
	check(is_equal_approx(x.equidad_estimada(), 0.8), "si hay simulacion, la equidad es la simulada")
