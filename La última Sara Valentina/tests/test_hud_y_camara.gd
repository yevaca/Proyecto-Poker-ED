extends SceneTree
## 1. El boton de ocultar/mostrar la mano (solo con varios humanos) baja y sube las cartas.
## 2. Con solo bots la camara se pone en los ojos de un bot vivo y cambia si lo eliminan.
## 3. El modo clasificatorio es de 4 jugadores.
##   godot --headless --path . --script res://tests/test_hud_y_camara.gd
var fallos := 0
var checks := 0

func _chk(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fallos += 1
		print("FALLO: ", msg)

func _jugadores(n: int, humanos: int) -> Array:
	var g := GestorEstilos.new()
	var estilos := g.nombres()
	var js: Array = []
	for i in range(n):
		var es_bot := i >= humanos
		var bot: BotLiar = g.crear_bot(estilos[i % estilos.size()], DificultadLiar.Nivel.FACIL, i) if es_bot else null
		js.append(JugadorLiar.new(i, "J%d" % i, es_bot, bot))
	return js

func _init() -> void:
	Config.ruta_perfiles = "user://perfiles_prueba.json"
	await process_frame
	# 1. ocultar / mostrar la mano
	var p := PartidaLiar.new(_jugadores(3, 2), 5)
	p.iniciar()
	var hud := HudPartida.new()
	root.add_child(hud)
	hud.construir(p)
	hud.varios_humanos = true
	hud.mostrar_mano(p.actual())
	await process_frame
	_chk(hud._btn_ocultar.visible and hud._btn_ocultar.text == "Ocultar cartas", "el boton debe ofrecer ocultar")
	_chk(is_zero_approx(hud._abanico.position.y), "las cartas empiezan a la vista")
	hud._btn_ocultar.pressed.emit()
	await create_timer(0.7).timeout
	_chk(hud._abanico.position.y > 300.0, "las cartas deben bajar fuera de pantalla (y=%.0f)" % hud._abanico.position.y)
	_chk(hud._btn_ocultar.text == "Mostrar cartas", "el boton debe ofrecer mostrar")
	hud._btn_ocultar.pressed.emit()
	await create_timer(0.7).timeout
	_chk(absf(hud._abanico.position.y) < 1.0 and hud._btn_ocultar.text == "Ocultar cartas", "las cartas vuelven a salir desde abajo")
	hud.varios_humanos = false
	hud.mostrar_mano(p.actual())
	_chk(not hud._btn_ocultar.visible, "con un solo humano no hay boton de ocultar")
	# jugar de 1 hasta todas las cartas: el boton se habilita con 5 elegidas
	for b in hud._botones_carta:
		(b as Button).button_pressed = true
	hud._refrescar_botones()
	_chk(not hud._btn_jugar.disabled and hud._btn_jugar.text == "Jugar %d cartas" % p.actual().mano.size(), "se pueden elegir todas las cartas de la mano (%s)" % hud._btn_jugar.text)
	hud.queue_free()
	# 2. perspectiva solo con bots
	Config.auto_humanos = true
	Engine.time_scale = 6.0
	Config.humanos = []
	Config.bots = []
	for i in range(3):
		Config.bots.append({"nombre": "B%d" % i, "nivel": 1, "estilo": "", "personaje": i + 1})
	var e: Node = load("res://UI/partida.tscn").instantiate()
	root.add_child(e)
	await process_frame
	var vistos := {}
	var t := 0.0
	while t < 500.0 and e.partida.fase != GrafoEstados.Fase.FIN:
		await create_timer(0.1).timeout
		t += 0.1 * Engine.time_scale
		if e.hud._msg.text.contains("pensando"):
			var id: int = e._humano_id
			vistos[id] = true
			_chk(e.partida.jugadores[id].vivo, "la camara esta en los ojos de un bot eliminado (%d)" % id)
			_chk(not (e.sala.personajes[id] as Node3D).visible, "el cuerpo propio debe esconderse en primera persona")
	_chk(vistos.size() >= 1, "no se vio ninguna perspectiva")
	print("perspectivas vistas con solo bots: ", vistos.keys())
	e.queue_free()
	await process_frame
	# 2b. si eliminan al bot de cuyos ojos se mira, la camara pasa a otro bot vivo
	var e2: Node = load("res://UI/partida.tscn").instantiate()
	root.add_child(e2)
	await process_frame
	var antes: int = e2._humano_id
	e2.partida.jugadores[antes].vivo = false
	var nuevo: int = e2._perspectiva_valida()
	_chk(nuevo != antes and e2.partida.jugadores[nuevo].vivo, "al eliminar al bot %d la camara debe pasar a otro vivo (%d)" % [antes, nuevo])
	e2.queue_free()
	await process_frame
	# 2c. con un humano y bots: se queda en el humano mientras viva y pasa a un bot cuando muere
	Config.humanos = [{"nombre": "H", "personaje": 0}]
	var e3: Node = load("res://UI/partida.tscn").instantiate()
	root.add_child(e3)
	await process_frame
	var h: int = e3._humano_id
	_chk(not e3.partida.jugadores[h].es_bot, "con un humano la camara es la suya")
	e3.partida.jugadores[h].vivo = false
	var tras: int = e3._perspectiva_valida()
	_chk(tras != h and e3.partida.jugadores[tras].es_bot and e3.partida.jugadores[tras].vivo, "muerto el humano, se mira desde un bot vivo")
	e3.queue_free()
	# 3. clasificatorio de 4
	var menu := load("res://UI/menu.gd")
	_chk(menu.CANT_BOTS_CLASIFICATORIO + 1 == 4, "el clasificatorio debe ser de 4 jugadores")
	print("checks=%d fallos=%d" % [checks, fallos])
	print("RESULTADO: ", "OK" if fallos == 0 else "CON FALLOS")
	quit()
