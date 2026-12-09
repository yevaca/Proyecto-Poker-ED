extends SceneTree
## Prueba del menu de estilos (sin pantalla):
##   godot --headless --path . --script res://tests/test_ui_estilos.gd

var fallos := 0
var pruebas := 0


func _init() -> void:
	_run.call_deferred()


func check(c: bool, m: String) -> void:
	pruebas += 1
	if not c:
		fallos += 1
		print("FALLO: ", m)


func _run() -> void:
	var ruta := ProjectSettings.globalize_path(GestorEstilos.RUTA_POR_DEFECTO)
	var respaldo := ""
	if FileAccess.file_exists(ruta):
		respaldo = FileAccess.get_file_as_string(ruta)
		DirAccess.remove_absolute(ruta)
	var m: Node = load("res://UI/estilos_menu.tscn").instantiate()
	root.add_child(m)
	await process_frame
	check(m.lista.item_count == 3, "la lista muestra los 3 predefinidos")
	# Predefinido: no editable, ni eliminable, ni duplicable, y sus valores no se ven
	m._on_item(0)
	check(m.btn_guardar.disabled and m.btn_eliminar.disabled and m.btn_duplicar.disabled, "predefinido: sin guardar, eliminar ni duplicar")
	check(not m.caja_stats.visible and m.lbl_reservado.visible, "predefinido: las estadisticas quedan ocultas")
	check(not (m.sliders["agresividad"] as HSlider).editable, "sliders bloqueados en predefinido")
	# Vista previa en vivo cambia con el slider
	m._nuevo()
	check(m.caja_stats.visible and not m.lbl_reservado.visible, "estilo nuevo: las estadisticas se ven")
	var antes: float = (m.cajas_prev[1][2] as ProgressBar).value
	(m.sliders["agresividad"] as HSlider).value = 2.0
	var despues: float = (m.cajas_prev[1][2] as ProgressBar).value
	check(despues > antes, "subir agresividad sube la barra «Subir» (%.1f -> %.1f)" % [antes, despues])
	# Crear
	m.campo_nombre.text = "mi estilo"
	m._on_guardar()
	check(m.gestor.existe("mi estilo") and m.lista.item_count == 4, "se crea el estilo")
	check(GestorEstilos.new().cargar() == 1, "queda guardado en el JSON")
	# Nombre repetido
	m._nuevo()
	m.campo_nombre.text = "mi estilo"
	m._on_guardar()
	check(m.lbl_msg.text.contains("Ya existe") and m.lista.item_count == 4, "nombre repetido rechazado con mensaje")
	# Duplicar y editar un estilo propio
	m._on_item(3)
	check(m.caja_stats.visible and not m.btn_duplicar.disabled, "estilo propio: estadisticas visibles y se puede duplicar")
	m._on_duplicar()
	check(m.gestor.existe("mi estilo (copia)") and not m.btn_guardar.disabled, "duplicar deja una copia editable")
	(m.sliders["cautela"] as HSlider).value = 1.2
	m._on_guardar()
	check(is_equal_approx(float(m.gestor.obtener("mi estilo (copia)")["cautela"]), 1.2), "se editan los parametros de la copia")
	# Eliminar
	m._on_eliminar()
	check(not m.gestor.existe("mi estilo (copia)"), "se elimina el estilo")
	# Limite de 10
	for i in range(10):
		m._nuevo()
		m.campo_nombre.text = "extra%d" % i
		m._on_guardar()
	check(m.gestor.cantidad() == GestorEstilos.MAX_ESTILOS, "tope de 10 estilos")
	check(m.lbl_msg.text.contains("máximo"), "mensaje de maximo alcanzado")
	m.queue_free()
	await process_frame
	DirAccess.remove_absolute(ruta)
	if respaldo != "":
		var f := FileAccess.open(ruta, FileAccess.WRITE)
		f.store_string(respaldo)
		f.close()
	print("")
	print("Pruebas: %d, fallos: %d" % [pruebas, fallos])
	quit(1 if fallos > 0 else 0)
