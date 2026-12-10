extends SceneTree
## Juega una partida con humano automatico y comprueba, cada vez que alguien empieza su turno:
##  - el cartel de arriba dice lo mismo que la mesa real (en TODAS las rondas),
##  - las cartas del suelo de cada jugador son las que lleva en la mesa esta ronda (se acumulan),
##  - ya no existe el texto "Elige de 1 a 3 cartas..." sobre la mano.
##   godot --headless --path . --script res://tests/test_coherencia_partida.gd
var fallos := 0

func _chk(ok: bool, msg: String) -> void:
	if not ok:
		fallos += 1
		if fallos <= 8:
			print("FALLO: ", msg)

func _cartas_en_suelo(e: Node, id: int) -> int:
	var n := 0
	for h in (e.sala._cartas_suelo[id] as Node3D).get_children():
		if not h.is_queued_for_deletion():
			n += 1
	return n

func _init() -> void:
	Config.ruta_perfiles = "user://perfiles_prueba.json"
	Config.auto_humanos = true
	Engine.time_scale = 6.0
	Config.humanos = [{"nombre": "H", "personaje": 0}]
	Config.bots = []
	for i in range(3):
		Config.bots.append({"nombre": "B%d" % i, "nivel": 1, "estilo": "", "personaje": i + 1})
	var e: Node = load("res://UI/partida.tscn").instantiate()
	root.add_child(e)
	await process_frame
	_chk(e.hud.get("_lbl_indicacion") == null, "el HUD aun tiene el texto de indicacion")
	# Contador de cartas: al pulsarlo muestra cuantas hay de cada tipo (y no tiene la corona).
	var hud: Control = e.hud
	_chk(not hud._detalle_cartas.visible, "el desglose debe empezar oculto")
	var contador: PanelContainer = null
	for h in hud.get_children():
		if h is PanelContainer and h != hud._detalle_cartas and (h as PanelContainer).mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND:
			contador = h
	_chk(contador != null, "no se encontro el contador de cartas")
	if contador != null:
		for etq in contador.find_children("*", "Label", true, false):
			_chk(not (etq as Label).text.contains("♚"), "el contador aun tiene la corona")
		var clic := InputEventMouseButton.new()
		clic.button_index = MOUSE_BUTTON_LEFT
		clic.pressed = true
		contador.gui_input.emit(clic)
		_chk(hud._detalle_cartas.visible, "el desglose no se abrio al pulsar")
		var textos: Array = []
		for etq in hud._detalle_cartas.find_children("*", "Label", true, false):
			textos.append((etq as Label).text)
		var pt: int = e.partida.por_tipo
		_chk(textos == ["Reyes: %d" % pt, "Reinas: %d" % pt, "Ases: %d" % pt], "desglose incorrecto: " + str(textos))
		contador.gui_input.emit(clic)
		_chk(not hud._detalle_cartas.visible, "el desglose no se cerro al pulsar otra vez")
	var comprobaciones := 0
	var rondas := {}
	var acumuladas := 0
	var t := 0.0
	while t < 900.0 and e.partida.fase != GrafoEstados.Fase.FIN:
		await create_timer(0.1).timeout
		t += 0.1 * Engine.time_scale
		if e.hud._msg.text.contains("pensando"):
			comprobaciones += 1
			rondas[e.partida.ronda] = true
			var esperado := "Ronda %d · La mesa pide %s" % [e.partida.ronda, HudPartida.NOM_TIPO_PL[e.partida.tipo_mesa]]
			_chk(e.hud._lbl_total.text == str(e.partida.total_cartas()), "el contador dice %s y el mazo es de %d" % [e.hud._lbl_total.text, e.partida.total_cartas()])
			_chk(e.partida.ronda == 1 + (e.partida.jugadores.size() - e.partida.vivos().size()), "la ronda no coincide con las eliminaciones")
			for j in e.partida.vivos():
				_chk(e.hud._lbl_registro.text.contains("%s: %d" % [j.nombre, e.partida.cartas_en_mesa_de(j)]), "el registro no muestra a %s" % j.nombre)
			_chk(e.partida.jugadores[e._humano_id].vivo, "la camara esta en los ojos de alguien eliminado")
			_chk(e.hud._banner.text == esperado, "ronda %d: cartel '%s' vs mesa '%s'" % [e.partida.ronda, e.hud._banner.text, esperado])
			for j in e.partida.jugadores:
				var esp: int = e.partida.cartas_en_mesa_de(j)
				_chk(_cartas_en_suelo(e, j.id) == esp, "ronda %d: %s tiene %d en el suelo y %d en la mesa" % [e.partida.ronda, j.nombre, _cartas_en_suelo(e, j.id), esp])
				if esp >= 2:
					acumuladas += 1
	print("comprobaciones=%d  rondas distintas=%d  veces con 2+ cartas acumuladas=%d  fallos=%d" % [comprobaciones, rondas.size(), acumuladas, fallos])
	_chk(rondas.size() >= 3, "se vieron pocas rondas")
	print("RESULTADO: ", "OK" if fallos == 0 else "CON FALLOS")
	quit()
