extends SceneTree
## Cartas rereveladas en verde (era lo que dijo) y rojo (mentira), vistas desde los ojos de un jugador.
const SALIDA := "/tmp/claude-0/-home-claude/759de19f-05b5-5084-b3da-126f9f7ee3ba/scratchpad/"
func _init() -> void:
	var sala := Sala.new()
	root.add_child(sala)
	sala.construir(4, [0, 1, 2, 3])
	var cam := Camera3D.new()
	cam.fov = 68
	root.add_child(cam)
	cam.current = true
	var p := Sala.pos_asiento(0, 4)
	sala.revelar_cartas(2, [0, 3, 1], ["REY", "COMODÍN", "REINA"], [true, true, false])
	sala.revelar_cartas(1, [2, 3], ["AS", "COMODÍN"], [true, true])
	sala.personajes[0].visible = false
	cam.look_at_from_position(p + Vector3(0, 1.5, -0.1), Vector3(0, 0.6, -1.0))
	await create_timer(1.2).timeout
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "cartas.png")
	quit()
