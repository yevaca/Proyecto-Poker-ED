extends SceneTree
## Pruebas del fondo del escenario y del selector de temas:
##   godot --headless --path . --script res://tests/test_fondo.gd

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
	root.size = Vector2i(1152, 648)
	Config.ruta_perfiles = "user://test_fondo.json"
	Config.modo = Config.Modo.LIBRE
	Config.nombres = ["Ana", "Luis"]
	Config.bots = []
	Config.tema_fondo = FondoEscenario.Tema.CASINO
	var m: Node = load("res://UI/mesa.tscn").instantiate()
	m.retardo_reparto = 0.0
	root.add_child(m)
	await process_frame
	check(m.fondo_escenario != null and m.fondo_escenario.tema == FondoEscenario.Tema.CASINO, "empieza con el tema guardado")
	check(not m.get_node("ColorRect").visible, "el fondo verde plano ya no se ve")
	check(m.get_child(0) == m.fondo_escenario, "el fondo es lo primero que se dibuja")
	for i in range(FondoEscenario.NOMBRES.size()):
		m.cambiar_fondo()
		await process_frame
		check(m.fondo_escenario.tema == (i + 1) % FondoEscenario.NOMBRES.size(), "cambiar_fondo avanza al tema %d" % ((i + 1) % 4))
		check(Config.tema_fondo == m.fondo_escenario.tema, "el tema queda guardado en Config")
		check(m.lbl_fondo.text.contains(FondoEscenario.NOMBRES[m.fondo_escenario.tema]), "la etiqueta muestra el nombre")
	check(m.fondo_escenario.tema == FondoEscenario.Tema.CASINO, "tras 4 cambios vuelve al inicio")
	m.fondo_escenario.tema = 99
	check(m.fondo_escenario.tema == FondoEscenario.NOMBRES.size() - 1, "un tema invalido se recorta")
	Config.tema_fondo = FondoEscenario.Tema.CASINO
	m.queue_free()
	await process_frame
	# Clasificatorio: siempre el casino, aunque en modo libre se haya elegido otro,
	# y la tecla F no cambia nada.
	Config.tema_fondo = FondoEscenario.Tema.NEON
	Config.modo = Config.Modo.CLASIFICATORIO
	Config.usuario = "ana_test"
	var c: Node = load("res://UI/mesa.tscn").instantiate()
	c.retardo_reparto = 0.0
	root.add_child(c)
	await process_frame
	check(c.fondo_escenario.tema == FondoEscenario.Tema.CASINO, "clasificatorio usa el casino")
	c.cambiar_fondo()
	check(c.fondo_escenario.tema == FondoEscenario.Tema.CASINO and Config.tema_fondo == FondoEscenario.Tema.NEON, "F no cambia el fondo en el clasificatorio")
	check(not c.lbl_fondo.text.contains("Fondo"), "en el clasificatorio no se anuncia el cambio de fondo")
	c.queue_free()
	await process_frame
	Config.modo = Config.Modo.LIBRE
	Config.usuario = ""
	Config.tema_fondo = FondoEscenario.Tema.CASINO
	print("")
	print("Pruebas: %d, fallos: %d" % [pruebas, fallos])
	quit(1 if fallos > 0 else 0)
