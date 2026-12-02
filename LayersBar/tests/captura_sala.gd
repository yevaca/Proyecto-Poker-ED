extends SceneTree
## Arma la sala con 5 personajes y guarda una captura (para revisar el aspecto).
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tests/captura_sala.gd
func _init() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var sala := Sala.new()
	raiz.add_child(sala)
	sala.construir(5, [0, 1, 2, 3, 4])
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.look_at_from_position(Vector3(0, 5.6, 6.8), Vector3(0, 0.8, 0))
	cam.current = true
	await create_timer(0.5).timeout
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png("/tmp/claude-0/-home-claude/759de19f-05b5-5084-b3da-126f9f7ee3ba/scratchpad/sala.png")
	quit()
