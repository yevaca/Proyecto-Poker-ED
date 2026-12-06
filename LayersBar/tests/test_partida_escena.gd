extends SceneTree
## Prueba de humo: juega partidas completas (humanos automaticos) hasta la celebracion.
const SALIDA := "/tmp/claude-0/-home-claude/759de19f-05b5-5084-b3da-126f9f7ee3ba/scratchpad/"

func _init() -> void:
	Config.ruta_perfiles = "user://perfiles_prueba.json"
	Config.auto_humanos = true
	Engine.time_scale = 6.0
	var casos := [[2, 2]]
	var k := 0
	for c in casos:
		Config.humanos = []
		Config.bots = []
		for i in c[0]:
			Config.humanos.append({"nombre": "H%d" % i, "personaje": i})
		for i in c[1]:
			Config.bots.append({"nombre": "B%d" % i, "nivel": i % 3, "estilo": "", "personaje": c[0] + i})
		var e: Node = load("res://UI/partida.tscn").instantiate()
		root.add_child(e)
		var t := 0.0
		var cel := false
		while t < 400.0:
			await create_timer(0.5).timeout
			t += 0.5 * Engine.time_scale
			if int(t) % 30 == 0: print("t=", t, " fase=", e.partida.fase, " vivos=", e.partida.vivos().size(), " ronda=", e.partida.ronda)
			if e.get_node_or_null("Celebracion") != null or _hay(e, "Celebracion"):
				cel = true
				break
		print("caso ", c, " celebracion=", cel, " t=", t)
		if cel:
			await create_timer(1.5).timeout
			root.get_viewport().get_texture().get_image().save_png(SALIDA + "fin_%d.png" % k)
		e.queue_free()
		await process_frame
		k += 1
	quit()

func _hay(n: Node, clase: String) -> bool:
	for h in n.get_children():
		if h.get_script() != null and h.get_script().get_global_name() == clase:
			return true
		if _hay(h, clase):
			return true
	return false
