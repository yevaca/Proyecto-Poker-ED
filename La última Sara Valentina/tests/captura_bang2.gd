extends SceneTree
## Secuencia fina del disparo: desde "le apunta" hasta que se pierde el cuerpo (tiempo real).
const SALIDA := "/tmp/claude-0/-home-claude/759de19f-05b5-5084-b3da-126f9f7ee3ba/scratchpad/"

func _init() -> void:
	Config.ruta_perfiles = "user://perfiles_prueba.json"
	Config.auto_humanos = true
	Config.humanos = [{"nombre": "Ana", "personaje": 2}]
	Config.bots = []
	for k in [0, 1, 3, 4, 5]:
		Config.bots.append({"nombre": Config.nombre_bot_de(k), "nivel": 1, "estilo": "", "personaje": k})
	var e: Node = load("res://UI/partida.tscn").instantiate()
	root.add_child(e)
	await process_frame
	for j in e.partida.jugadores:
		j.revolver.camaras = ColaFifo.new()
		j.revolver.camaras.encolar(true)
		for k in 5:
			j.revolver.camaras.encolar(false)
	await create_timer(2.5).timeout
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "pp_inicio.png")
	Engine.time_scale = 4.0
	var t := 0.0
	while t < 300.0 and not String(e.hud._msg.text).contains("Quedan"):
		await create_timer(0.3).timeout
		t += 0.3
	Engine.time_scale = 1.0
	print("disparo en t=", t)
	var n := 0
	while n < 70:
		await create_timer(0.25).timeout
		root.get_viewport().get_texture().get_image().save_png(SALIDA + "b2_%02d.png" % n)
		n += 1
	quit()
