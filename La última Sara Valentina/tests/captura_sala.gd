extends SceneTree
## Arma la sala con 5 personajes y guarda capturas (general y de cerca).
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tests/captura_sala.gd
const SALIDA := "/tmp/claude-0/-home-claude/759de19f-05b5-5084-b3da-126f9f7ee3ba/scratchpad/"

func _init() -> void:
	var raiz := Node3D.new()
	root.add_child(raiz)
	var sala := Sala.new()
	raiz.add_child(sala)
	sala.construir(6, Personaje.ORDEN_ALTERNADO)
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
	# Arma de cerca, apuntando a un personaje y carteles.
	cam.fov = 35
	cam.look_at_from_position(Vector3(-0.2, 1.9, 0.9), Vector3(-0.73, 1.0, -1.0))
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "sala_arma.png")
	sala.apuntar_a_cabeza(2, 4, 0.05)
	cam.fov = 45
	cam.look_at_from_position(Vector3(-0.2, 2.6, 4.2), Vector3(0.6, 1.5, -0.6))
	await create_timer(0.3).timeout
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "sala_apunta.png")
	cam.fov = 60
	cam.look_at_from_position(Vector3(-2.0, 1.9, 5.0), Vector3(-9.0, 1.6, 2.0))
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "sala_puesto.png")
	cam.look_at_from_position(Vector3(-2.5, 1.8, 3.0), Vector3(-22.0, 3.0, 12.0))
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "sala_puente.png")
	cam.look_at_from_position(Vector3(-3.0, 1.8, 0.0), Vector3(14.0, 3.0, 0.0))
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "sala_edificio.png")
	cam.look_at_from_position(Vector3(24.0, 2.2, 9.0), Vector3(27.0, 3.0, -18.0))
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "sala_porteria.png")
	cam.look_at_from_position(Vector3(0, 1.8, -3.6), Vector3(0, 2.6, 18))
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "sala_avenida.png")
	cam.fov = 55
	cam.look_at_from_position(Vector3(0, 1.9, 3.5), Vector3(-1, 3.5, -20))
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "sala_campus.png")
	cam.fov = 70
	cam.look_at_from_position(Vector3(2, 26, 30), Vector3(2, 0, 3))
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "sala_alto.png")
	quit()
