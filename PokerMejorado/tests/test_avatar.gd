extends SceneTree
## Pruebas de las siluetas animadas:
##   godot --headless --path . --script res://tests/test_avatar.gd

var fallos := 0
var pruebas := 0


func _init() -> void:
	_run.call_deferred()


func _rng(semilla: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = semilla
	return r


func check(c: bool, m: String) -> void:
	pruebas += 1
	if not c:
		fallos += 1
		print("FALLO: ", m)


func _run() -> void:
	var a := AvatarUI.crear("Ana", Color.GOLD, 96.0)
	root.add_child(a)
	await process_frame
	check(a.custom_minimum_size.y == 96.0, "tamano de la silueta")
	# Cada personaje tiene un color de traje FIJO y distinto de los demas
	var trajes := {}
	for d in AvatarUI.PERSONAJES:
		check(d.has("traje"), "el personaje %s tiene traje fijo" % d["nombre"])
		trajes[d["traje"]] = true
	check(trajes.size() == AvatarUI.PERSONAJES.size(), "los 9 trajes son distintos")
	check(AvatarUI.PERSONAJES[0]["traje"] == Color(0.25, 0.50, 0.90) and AvatarUI.PERSONAJES[1]["traje"] == Color(0.85, 0.22, 0.22) and AvatarUI.PERSONAJES[2]["traje"] == Color(0.30, 0.70, 0.30), "1 azul, 2 rojo, 3 verde")
	var av := AvatarUI.crear("", Color(1, 1, 1), 100.0)
	av.aplicar_aspecto(AvatarUI.PERSONAJES[1])
	check(av.color == Color(0.85, 0.22, 0.22), "aplicar_aspecto fija el color del traje del personaje")
	av.free()
	# Colores aleatorios de la paleta (utilidad), distintos entre si
	var cols := AvatarUI.colores_aleatorios(9)
	var unicos := {}
	for col in cols:
		unicos[col] = true
	check(cols.size() == 9 and unicos.size() == 9, "9 colores distintos para 9 jugadores")
	var r1 := RandomNumberGenerator.new()
	var r2 := RandomNumberGenerator.new()
	r1.seed = 1
	r2.seed = 2
	check(AvatarUI.colores_aleatorios(5, r1) != AvatarUI.colores_aleatorios(5, r2), "el reparto cambia con la semilla")
	r1.seed = 1
	check(AvatarUI.colores_aleatorios(5, r1) == AvatarUI.colores_aleatorios(5, _rng(1)), "misma semilla, mismo reparto")

	# Subir: salta girando y al terminar vuelve a reposo
	a.animar(Partida.TipoAccion.SUBIR)
	await create_timer(0.38).timeout
	check(a.desp_y < -5.0, "al subir, la silueta salta (desp_y=%.1f)" % a.desp_y)
	check(a.brazo_i > 1.5 and a.brazo_d > 1.5, "sube los brazos")
	await create_timer(1.5).timeout
	check(is_equal_approx(a.desp_y, 0.0) and is_equal_approx(a.rot, 0.0) and a.aura.a < 0.02 and a.cara == AvatarUI.Cara.NORMAL, "tras subir vuelve a reposo")
	check(a.brazo_i < 0.05 and a.brazo_d < 0.05, "baja los brazos")

	# All-in: se infla y tiembla con cara de sorpresa
	a.animar(Partida.TipoAccion.ALL_IN)
	var max_x := 0.0
	var max_esc := 1.0
	for i in range(60):
		await process_frame
		max_x = maxf(max_x, absf(a.desp_x))
		max_esc = maxf(max_esc, a.esc_x)
	check(max_x > 1.0, "all-in hace temblar la silueta (%.1f)" % max_x)
	check(max_esc > 1.1, "all-in la infla (%.2f)" % max_esc)
	check(a.cara == AvatarUI.Cara.SORPRESA, "cara de sorpresa")
	await create_timer(1.6).timeout
	check(is_equal_approx(a.desp_x, 0.0) and is_equal_approx(a.esc_x, 1.0) and a.aura.a < 0.02, "tras el all-in queda quieta (x=%.2f esc=%.2f aura=%.2f)" % [a.desp_x, a.esc_x, a.aura.a])

	# Fold: suspira, agita la bandera blanca y queda desplomada
	a.animar(Partida.TipoAccion.FOLD)
	await create_timer(0.1).timeout
	check(a.bandera and a.cara == AvatarUI.Cara.TRISTE, "fold: bandera y cara triste")
	await create_timer(1.4).timeout
	check(is_equal_approx(a.factor_retirado, 1.0), "fold: queda en pose de retirado")
	var e := AvatarUI.crear("Eli", Color.TEAL, 96.0)
	e.estado = AvatarUI.Estado.RETIRADO
	root.add_child(e)
	await process_frame
	check(e.bandera and e.brazo_d > 2.0 and e.factor_retirado == 1.0, "estado RETIRADO dibuja bandera y pose")

	# Igualar: saluda y vuelve
	var b := AvatarUI.crear("Luis", Color.RED, 96.0)
	root.add_child(b)
	await process_frame
	b.animar(Partida.TipoAccion.IGUALAR)
	await create_timer(0.3).timeout
	check(b.cara == AvatarUI.Cara.FELIZ and b.brazo_d > 1.5, "igualar: sonrie y levanta la mano")
	await create_timer(1.1).timeout
	check(b.brazo_d < 0.05 and b.cara == AvatarUI.Cara.NORMAL, "igualar: termina en reposo")

	# Una animacion que ya va a la mitad se puede continuar (la mesa redibuja asientos)
	var c := AvatarUI.crear("Eva", Color.BLUE, 96.0)
	root.add_child(c)
	await process_frame
	c.animar(Partida.TipoAccion.SUBIR, 0.3)
	check(c.desp_y < 0.0 or c.brazo_i > 0.5, "una animacion se puede reanudar a mitad")

	# Particulas: aparecen y se extinguen solas
	var d := AvatarUI.crear("Zoe", Color.GREEN, 96.0)
	root.add_child(d)
	await process_frame
	d.lanzar("estrella", 5, Vector2(0, -50), Color.YELLOW)
	check(d._particulas.size() == 5 and d.is_processing(), "se lanzan particulas")
	await create_timer(1.2).timeout
	check(d._particulas.is_empty() and not d.is_processing(), "las particulas se extinguen")

	# Turno y ganador
	d.animar_turno()
	await create_timer(0.3).timeout
	check(d.esc_y >= 1.0, "respiracion del turno")
	d.animar_ganador()
	await create_timer(0.3).timeout
	check(d.desp_y < 0.0 and d.cara == AvatarUI.Cara.FELIZ, "el ganador salta feliz")
	# Personajes fijos: 9, distintos entre si, con rasgos validos y sin relacion con el estilo
	check(AvatarUI.PERSONAJES.size() == 9, "hay 9 personajes")
	var con_gorra := false
	for p in AvatarUI.PERSONAJES:
		if int(p["peinado"]) == 3:
			con_gorra = true
	check(not con_gorra, "nadie lleva gorra")
	var firmas := {}
	for p in AvatarUI.PERSONAJES:
		firmas[str([p["piel"], p["pelo_tono"], p["peinado"], p["gafas"], p["vello"], p["prenda"], p["complexion"], p["mujer"]])] = true
		check(int(p["piel"]) < AvatarUI.PIELES.size() and int(p["pelo_tono"]) < AvatarUI.PELOS.size() and int(p["ojos"]) < AvatarUI.OJOS.size(), "%s: tonos validos" % p["nombre"])
		check(not (p["mujer"] and int(p["vello"]) != AvatarUI.Vello.NINGUNO), "%s: una mujer no lleva barba ni bigote" % p["nombre"])
	check(firmas.size() == 9, "los 9 personajes son distintos entre si")
	for n in range(2, 10):
		var elegidos := AvatarUI.personajes_aleatorios(n)
		var nombres := {}
		for el in elegidos:
			nombres[el["nombre"]] = true
		check(elegidos.size() == n and nombres.size() == n, "%d jugadores reciben %d personajes distintos" % [n, n])
	check(AvatarUI.personajes_aleatorios(9, _rng(3)) == AvatarUI.personajes_aleatorios(9, _rng(3)), "misma semilla, mismo reparto")
	check(AvatarUI.personajes_aleatorios(20).size() == 9, "nunca se reparten mas de 9")
	var recortado := AvatarUI.crear("T", Color.RED, 150.0)
	recortado.aplicar_aspecto({"piel": 99, "pelo_tono": -4, "ojos": 50, "complexion": 7})
	check(recortado.piel_i == AvatarUI.PIELES.size() - 1 and recortado.pelo_i == 0 and recortado.ojos_i == AvatarUI.OJOS.size() - 1 and recortado.complexion == 2, "los valores fuera de rango se recortan")
	recortado.free()
	# El cuerpo es estrecho: el control es mas alto que ancho
	var estrecho := AvatarUI.crear("T", Color.RED, 165.0)
	check(estrecho.custom_minimum_size.x <= estrecho.custom_minimum_size.y * 0.8 + 0.01, "el cuerpo es estrecho")
	estrecho.free()
	# Se dibujan los 9 personajes con varios colores sin errores
	var todos: Array = []
	for i in range(9):
		var q := AvatarUI.crear("T", AvatarUI.PALETA[i], 165.0)
		q.aplicar_aspecto(AvatarUI.PERSONAJES[i])
		root.add_child(q)
		todos.append(q)
	await process_frame
	await process_frame
	check(todos.size() == 9, "se dibujan los 9 personajes")
	for q in todos:
		q.queue_free()
	for n in [e]:
		n.queue_free()
	for n in [a, b, c, d]:
		n.queue_free()
	await process_frame
	print("")
	print("Pruebas: %d, fallos: %d" % [pruebas, fallos])
	quit(1 if fallos > 0 else 0)
