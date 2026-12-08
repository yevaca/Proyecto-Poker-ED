extends SceneTree
## Captura de la pantalla del ganador para cada diseno.
const SALIDA := "/tmp/claude-0/-home-claude/759de19f-05b5-5084-b3da-126f9f7ee3ba/scratchpad/"

func _init() -> void:
	var c := Celebracion.new()
	root.add_child(c)
	c.construir(3, "Alterna")
	for k in range(4):
		await create_timer(0.35 if k == 0 else 0.16).timeout
		root.get_viewport().get_texture().get_image().save_png(SALIDA + "gana_%d.png" % k)
	quit()
