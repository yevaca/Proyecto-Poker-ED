extends SceneTree
## Fuerza que el primer disparo de todos sea BANG y captura la secuencia hasta el final.
const SALIDA := "/tmp/claude-0/-home-claude/759de19f-05b5-5084-b3da-126f9f7ee3ba/scratchpad/"

func _init() -> void:
	Config.ruta_perfiles = "user://perfiles_prueba.json"
	Config.auto_humanos = true
	Config.humanos = [{"nombre": "Ana", "personaje": 2}]
	Config.bots = [{"nombre": "Bot0", "nivel": 1, "estilo": "", "personaje": 0}, {"nombre": "Bot1", "nivel": 1, "estilo": "", "personaje": 1}]
	var e: Node = load("res://UI/partida.tscn").instantiate()
	root.add_child(e)
	await process_frame
	for j in e.partida.jugadores:
		j.revolver.camaras = ColaFifo.new()
		j.revolver.camaras.encolar(true)
		for k in 5:
			j.revolver.camaras.encolar(false)
	Engine.time_scale = 2.0
	var n := 0
	var t := 0.0
	var antes := -1
	while t < 200.0:
		await create_timer(0.4).timeout
		t += 0.4 * 2.0
		if e.partida.fase == 3 or e.get_node_or_null("Celebracion") != null or antes != e.partida.vivos().size():
			root.get_viewport().get_texture().get_image().save_png(SALIDA + "bang_%02d.png" % n)
			n += 1
		antes = e.partida.vivos().size()
		if _hay(e): break
	print("capturas ", n, " t=", t, " vivos=", e.partida.vivos().size())
	await create_timer(1.0).timeout
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "bang_fin.png")
	quit()

func _hay(n: Node) -> bool:
	for h in n.get_children():
		if h.get_script() != null and h.get_script().get_global_name() == "Celebracion":
			return true
	return false
