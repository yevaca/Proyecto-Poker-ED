extends SceneTree
## Primeros planos de las caras (normal y feliz) de los 6 disenos, para revisar que cada rasgo
## quede apoyado en la cabeza. Genera caras_N_normal.png y caras_N_feliz.png
const SALIDA := "/tmp/claude-0/-home-claude/759de19f-05b5-5084-b3da-126f9f7ee3ba/scratchpad/"

func _init() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2b2f3a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c8d0e0")
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	raiz.add_child(we)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-25, 160, 0)
	raiz.add_child(luz)
	var cam := Camera3D.new()
	raiz.add_child(cam)
	cam.current = true
	cam.fov = 26
	for i in range(6):
		var p := Personaje.new(i)
		raiz.add_child(p)
		cam.look_at_from_position(Vector3(0, 1.85, -2.4), Vector3(0, 1.8, 0))
		await create_timer(0.25).timeout
		root.get_viewport().get_texture().get_image().save_png(SALIDA + "caras_%d_normal.png" % i)
		p.feliz()
		await create_timer(0.25).timeout
		root.get_viewport().get_texture().get_image().save_png(SALIDA + "caras_%d_feliz.png" % i)
		p.queue_free()
		await process_frame
	quit()
