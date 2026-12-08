extends SceneTree
## Prueba del reparto de siluetas alrededor de la mesa (2 a 9 jugadores):
## sin solapes, dentro de la pantalla y con la profundidad correcta.
##   godot --headless --path . --script res://tests/test_layout_mesa.gd

var fallos := 0
var pruebas := 0


func _init() -> void:
	_run.call_deferred()


func check(c: bool, m: String) -> void:
	pruebas += 1
	if not c:
		fallos += 1
		print("FALLO: ", m)


func _rect(a: Control) -> Rect2:
	var e: Vector2 = a.scale
	return Rect2(a.position + a.pivot_offset - a.pivot_offset * e, a.size * e)


func _run() -> void:
	root.size = Vector2i(1152, 648) # en modo --script la ventana es de 64x64
	Config.ruta_perfiles = "user://test_layout.json"
	Config.modo = Config.Modo.LIBRE
	for n in range(2, 10):
		Config.nombres = ["Ana"] if n >= 2 else ["Ana"]
		Config.bots = []
		for i in range(n - 1):
			Config.bots.append({"nombre": Config.nombre_bot(i), "nivel": 1, "estilo": "agresivo"})
		var m: Node = load("res://UI/mesa.tscn").instantiate()
		m.retardo_reparto = 0.0
		m.retardo_bot = 5.0 # que los bots no jueguen durante la prueba
		root.add_child(m)
		await process_frame
		await process_frame
		await process_frame
		var vivos: Array = m._vivos()
		var asientos: Array = []
		for capa in [m.capa_atras, m.capa_asientos]:
			for h in capa.get_children():
				if h is VBoxContainer:
					asientos.append(h)
		check(asientos.size() == n, "%d jugadores: hay %d asientos" % [n, asientos.size()])
		check(m.col_jugadores.get_child_count() == n, "%d jugadores: una fila por jugador" % n)
		var pantalla := Rect2(Vector2.ZERO, m.size)
		var visibles: Array = []
		for a in asientos:
			if a.visible:
				visibles.append(a)
		# En el escenario se ven como maximo 5 siluetas (foco y dos vecinos a cada lado)
		check(visibles.size() == mini(n, 5), "%d jugadores: se ven %d siluetas (%d)" % [n, mini(n, 5), visibles.size()])
		for a in visibles:
			check(pantalla.encloses(_rect(a)), "%d jugadores: asiento dentro de la pantalla (%s)" % [n, str(_rect(a))])
		# El foco (el jugador en turno) es el mas grande y esta en el centro
		var foco: Control = null
		for a in m._asientos:
			if a["jugador"] == m._foco:
				foco = a["nodo"]
		check(foco != null and foco.visible, "%d jugadores: el foco se ve" % n)
		var g: Dictionary = m._geometria()
		if foco != null:
			var cx: float = _rect(foco).get_center().x
			check(absf(cx - (g["c"] as Vector2).x) < 2.0, "%d jugadores: el foco esta centrado" % n)
			for a in visibles:
				check(a == foco or a.scale.x < foco.scale.x, "%d jugadores: el foco es el mas grande" % n)
		# Solapes entre siluetas visibles (area entera del asiento, con tolerancia)
		for i in range(visibles.size()):
			for k in range(i + 1, visibles.size()):
				var r1 := _rect(visibles[i])
				var r2 := _rect(visibles[k])
				var inter := r1.intersection(r2)
				var menor := minf(r1.get_area(), r2.get_area())
				check(inter.get_area() / menor < 0.12, "%d jugadores: siluetas %d y %d no se pisan (%.0f %%)" % [n, i, k, 100.0 * inter.get_area() / menor])
		# Cada capa dibuja de atras hacia adelante
		for capa in [m.capa_atras, m.capa_asientos]:
			var ys: Array = []
			for h in capa.get_children():
				ys.append(float(h.get_meta("pies_y", 0.0)))
			var ok := true
			for q in range(1, ys.size()):
				if ys[q] < ys[q - 1] - 0.5:
					ok = false
			check(ok, "%d jugadores: cada capa dibuja de atras hacia adelante" % n)
		check(m.capa_atras.get_index() < m.mesa_elipse.get_index() and m.mesa_elipse.get_index() < m.capa_asientos.get_index(), "orden: atras < mesa < adelante")
		# La columna cabe sobre las acciones y cada fila cabe en pantalla
		var col_rect := Rect2(m.col_jugadores.global_position, m.col_jugadores.size)
		check(pantalla.encloses(col_rect) and col_rect.end.y <= m.size.y - 100.0, "%d jugadores: la columna cabe (%s)" % [n, str(col_rect)])
		# HUD: ningun bloque tapa la mesa ni a un jugador visible
		var bloques: Array = [m.col_jugadores, m.cartas_mesa.get_parent(), m.fila_botones.get_parent(), m.lbl_bote, m.btn_menu]
		var mesa_caja := Rect2((g["c"] as Vector2) - (g["r"] as Vector2) - Vector2(26, 22), (g["r"] as Vector2) * 2.0 + Vector2(52, 44))
		for b in bloques:
			var rb := Rect2((b as Control).global_position, (b as Control).size)
			check(pantalla.encloses(rb), "%d jugadores: el HUD cabe en la pantalla (%s)" % [n, str(rb)])
			check(not rb.intersects(mesa_caja), "%d jugadores: el HUD no tapa la mesa (%s)" % [n, str(rb)])
			for a in visibles:
				check(not rb.intersects(_rect(a)), "%d jugadores: el HUD no tapa a un jugador (%s vs %s)" % [n, str(rb), str(_rect(a))])
		# El panel de resultado (que ocupa el hueco de los botones) tampoco tapa la mesa
		m.lbl_res_titulo.text = "Resultado de la mano"
		m.lbl_res_texto.text = "Bot Golf gana 2255 con Escalera de color real"
		m.panel_resultado.visible = true
		await process_frame
		await process_frame
		var rr := Rect2(m.panel_resultado.global_position, m.panel_resultado.size)
		check(pantalla.encloses(rr), "%d jugadores: el resultado cabe en la pantalla (%s)" % [n, str(rr)])
		check(not rr.intersects(mesa_caja), "%d jugadores: el resultado no tapa la mesa (%s vs %s)" % [n, str(rr), str(mesa_caja)])
		for a in visibles:
			check(not rr.intersects(_rect(a)), "%d jugadores: el resultado no tapa a un jugador" % n)
		m.queue_free()
		await process_frame
	print("")
	print("Pruebas: %d, fallos: %d" % [pruebas, fallos])
	quit(1 if fallos > 0 else 0)
