extends SceneTree
## Capturas del menu principal en distintos planos de la camara.
const SALIDA := "/tmp/claude-0/-home-claude/759de19f-05b5-5084-b3da-126f9f7ee3ba/scratchpad/"

func _init() -> void:
	Config.ruta_perfiles = "user://perfiles_prueba.json"
	var escena: Node = load("res://UI/menu.tscn").instantiate()
	root.add_child(escena)
	await create_timer(0.8).timeout
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "menu_0.png")
	for k in range(1, 7):
		escena._plano = k
		escena._t_plano = 4.0
		await create_timer(0.3).timeout
		root.get_viewport().get_texture().get_image().save_png(SALIDA + "menu_%d.png" % k)
	escena._plano = 0
	escena._t_plano = 3.0
	escena._mostrar_libre()
	await create_timer(0.4).timeout
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "menu_libre.png")
	escena._libre_a_personajes()
	await create_timer(0.6).timeout
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "menu_personajes.png")
	escena.ayuda.abrir()
	await create_timer(0.3).timeout
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "menu_ayuda.png")
	quit()
