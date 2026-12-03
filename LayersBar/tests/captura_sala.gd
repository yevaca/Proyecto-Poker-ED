extends SceneTree
## Arma la sala con 5 personajes y guarda capturas (general y de cerca).
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tests/captura_sala.gd
const SALIDA := "/tmp/claude-0/-home-claude/759de19f-05b5-5084-b3da-126f9f7ee3ba/scratchpad/"

func _init() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var sala := Sala.new()
	raiz.add_child(sala)
	sala.construir(5, [0, 1, 2, 3, 4])
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.current = true
	cam.look_at_from_position(Vector3(0, 3.4, 5.4), Vector3(0, 0.9, 0))
	await create_timer(1.5).timeout
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "sala.png")
	cam.look_at_from_position(Vector3(0.4, 1.75, 0.6), Vector3(-1.6, 1.65, -2.3))
	cam.fov = 45
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "sala_cerca.png")
	quit()
