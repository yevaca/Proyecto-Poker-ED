extends SceneTree
const SALIDA := "/tmp/claude-0/-home-claude/759de19f-05b5-5084-b3da-126f9f7ee3ba/scratchpad/"
func _init() -> void:
	var e: Node = load("res://UI/menu.tscn").instantiate()
	root.add_child(e)
	await create_timer(0.5).timeout
	e.set_process(false)
	e.ui.visible = false
	e.camara.look_at_from_position(Vector3(25.0, 2.6, 12.0), Vector3(26.5, 1.6, -9.0))
	await create_timer(0.5).timeout
	root.get_viewport().get_texture().get_image().save_png(SALIDA + "reja.png")
	quit()
