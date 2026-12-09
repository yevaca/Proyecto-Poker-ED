extends SceneTree
## Galeria de los 5 personajes de frente, de perfil y de espaldas (para revisar el aspecto).
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tests/captura_miis.gd
const SALIDA := "/tmp/claude-0/-home-claude/759de19f-05b5-5084-b3da-126f9f7ee3ba/scratchpad/"

func _init() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2b2f3a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c8d0e0")
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	raiz.add_child(we)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-35, -25, 0)
	raiz.add_child(luz)
	for i in range(6):
		var p := Personaje.new(i)
		p.position = Vector3(i * 1.25 - 3.125, 0, 0)
		raiz.add_child(p)
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.current = true
	cam.fov = 44
	cam.look_at_from_position(Vector3(0, 1.75, -5.2), Vector3(0, 1.7, 0))
	await create_timer(0.6).timeout
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "miis_frente.png")
	for i in range(6):                 # de tres cuartos
		(raiz.get_child(2 + i) as Node3D).rotation_degrees.y = 50
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "miis_tres_cuartos.png")
	for i in range(6):                 # de espaldas
		(raiz.get_child(2 + i) as Node3D).rotation_degrees.y = 180
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "miis_espalda.png")
	quit()
