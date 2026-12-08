extends SceneTree
## Capturas de la partida: HUD con la mano, acusacion, disparo.
const SALIDA := "/tmp/claude-0/-home-claude/759de19f-05b5-5084-b3da-126f9f7ee3ba/scratchpad/"

func _init() -> void:
	Config.ruta_perfiles = "user://perfiles_prueba.json"
	Config.humanos = [{"nombre": "Ana", "personaje": 2}]
	Config.bots = []
	for i in 3:
		Config.bots.append({"nombre": "Bot%d" % i, "nivel": 1, "estilo": "", "personaje": [0, 1, 3][i]})
	var e: Node = load("res://UI/partida.tscn").instantiate()
	root.add_child(e)
	Engine.time_scale = 4.0
	var n := 0
	var jugo := false
	var t := 0.0
	while t < 260.0 and n < 40:
		await create_timer(1.5).timeout
		t += 1.5 * Engine.time_scale
		var h = e.hud
		if h._zona_mano != null and h._zona_mano.visible and not jugo:
			await create_timer(0.4).timeout
			root.get_viewport().get_texture().get_image().save_png(SALIDA + "hud_mano.png")
			h.decision.emit({"acusar": false, "indices": [0]})
			jugo = true
		elif jugo and h._zona_mano != null and h._zona_mano.visible:
			if e.partida.puede_acusar(): h.decision.emit({"acusar": true, "indices": []})
			else: h.decision.emit({"acusar": false, "indices": [0]})
		if jugo:
			root.get_viewport().get_texture().get_image().save_png(SALIDA + "part_%02d.png" % n)
			n += 1
	quit()
