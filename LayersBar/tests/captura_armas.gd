extends SceneTree
## Revisa la pistola en la mano: tirador apuntando a otro y jugador con el arma en la sien.
##   xvfb-run godot --path . --rendering-driver opengl3 --script res://tests/captura_armas.gd
const SALIDA := "/tmp/claude-0/-home-claude/759de19f-05b5-5084-b3da-126f9f7ee3ba/scratchpad/"

func _foto(nombre: String) -> void:
	await process_frame
	await process_frame
	root.get_viewport().get_texture().get_image().save_png(SALIDA + nombre)

func _init() -> void:
	var sala := Sala.new()
	root.add_child(sala)
	sala.construir(6, Personaje.ORDEN_ALTERNADO)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	cam.fov = 60
	cam.look_at_from_position(Vector3(0, 4.2, 6.2), Vector3(0, 1.0, 0))
	await _foto("armas_general.png")
	sala.apuntar_a_cabeza(3, 1, 0.05)        # el 1 le apunta al 3 (frente a frente)
	await create_timer(0.4).timeout
	cam.look_at_from_position(Vector3(-1.0, 2.0, 3.0), Vector3(-2.2, 1.4, 1.4))
	await _foto("armas_tirador.png")
	cam.fov = 70
	cam.look_at_from_position(Vector3(0, 4.2, 6.2), Vector3(0, 1.0, 0))
	await _foto("armas_tirador_amplia.png")
	sala.bajar_arma(3, 0.05)
	await create_timer(0.3).timeout
	sala.apuntar_a_cabeza(0, -1, 0.05)       # el 0 se apunta a si mismo
	await create_timer(0.4).timeout
	cam.fov = 40
	cam.look_at_from_position(Vector3(1.5, 2.3, 5.8), Vector3(0, 1.6, 2.85))
	await _foto("armas_sien.png")
	cam.fov = 40
	cam.look_at_from_position(Vector3(0, 1.7, 0.2), Vector3(0, 1.5, 2.85))
	await _foto("armas_sien_frente.png")
	quit()
