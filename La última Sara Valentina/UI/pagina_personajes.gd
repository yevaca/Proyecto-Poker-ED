class_name PaginaPersonajes
extends VBoxContainer
## "Elige tu personaje": una fila por jugador con flechas para cambiar su diseno
## (no se pueden repetir: si ya lo tiene otro, se intercambian) y, a la derecha,
## una vista previa 3D del diseno de la fila enfocada.

signal listo(personajes: Array)       # un int por jugador, en el orden recibido
signal volver

var nombres: Array = []
var disenos: Array = []               # diseno de cada jugador
var enfocado := 0
var _lbl_diseno: Array = []
var _lbl_nombre: Array = []
var bots_desde := 1000000            # a partir de este indice los jugadores son bots (se llaman "Bot <personaje>")
var _filas: Array = []
var _preview_vp: SubViewport
var _modelo: Personaje
var _giro := 0.0


## `nombres_`: nombre de cada jugador; `previos`: disenos ya elegidos (opcional).
func configurar(nombres_: Array, previos: Array = [], p_bots_desde: int = 1000000) -> void:
	nombres = nombres_
	bots_desde = p_bots_desde
	var n_dis := Personaje.DISENOS.size()
	var libres: Array = range(n_dis)
	libres.shuffle()
	for i in range(nombres.size()):
		if i < previos.size() and previos[i] in libres:
			disenos.append(previos[i])
			libres.erase(previos[i])
		else:
			disenos.append(-1)
	for i in range(nombres.size()):
		if disenos[i] < 0:
			disenos[i] = libres.pop_front()
	_construir()


func _construir() -> void:
	add_theme_constant_override("separation", 10)
	add_child(EstiloUI.titulo("Elige tu personaje", 30))
	var info := Label.new()
	info.text = "Cada jugador tiene uno distinto. Si eliges el de otro, se intercambian."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(info)
	var fila_principal := HBoxContainer.new()
	fila_principal.add_theme_constant_override("separation", 24)
	add_child(fila_principal)
	var lista := VBoxContainer.new()
	lista.add_theme_constant_override("separation", 8)
	lista.custom_minimum_size.x = 420
	fila_principal.add_child(lista)
	for i in range(nombres.size()):
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 6)
		var nom := Label.new()
		nom.text = String(nombres[i])
		nom.custom_minimum_size.x = 150
		nom.clip_text = true
		_lbl_nombre.append(nom)
		fila.add_child(nom)
		var izq := EstiloUI.boton("◀", Color(0.25, 0.25, 0.3))
		izq.custom_minimum_size = Vector2(44, 40)
		izq.pressed.connect(_cambiar.bind(i, -1))
		fila.add_child(izq)
		var l := Label.new()
		l.custom_minimum_size.x = 130
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_override("font", Fuentes.negrita())
		l.add_theme_color_override("font_color", Color(1, 0.88, 0.4))
		_lbl_diseno.append(l)
		fila.add_child(l)
		var der := EstiloUI.boton("▶", Color(0.25, 0.25, 0.3))
		der.custom_minimum_size = Vector2(44, 40)
		der.pressed.connect(_cambiar.bind(i, 1))
		fila.add_child(der)
		fila.mouse_entered.connect(_enfocar.bind(i))
		for h in fila.get_children():
			if h is Control:
				(h as Control).mouse_entered.connect(_enfocar.bind(i))
		lista.add_child(fila)
		_filas.append(fila)
	var cont := SubViewportContainer.new()
	cont.stretch = true
	cont.custom_minimum_size = Vector2(300, 360)
	fila_principal.add_child(cont)
	_preview_vp = SubViewport.new()
	_preview_vp.size = Vector2i(300, 360)
	_preview_vp.own_world_3d = true
	_preview_vp.transparent_bg = true
	_preview_vp.msaa_3d = Viewport.MSAA_4X
	cont.add_child(_preview_vp)
	var cam := Camera3D.new()
	cam.fov = 34
	_preview_vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.55, -4.6), Vector3(0, 1.35, 0))
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-30, 150, 0)
	_preview_vp.add_child(luz)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.85, 0.95)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	_preview_vp.add_child(we)
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 12)
	add_child(botones)
	var atras := EstiloUI.boton("Volver", Color(0.3, 0.3, 0.3))
	atras.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	atras.pressed.connect(func(): volver.emit())
	botones.add_child(atras)
	var jugar := EstiloUI.boton("¡Jugar!", Color(0.8, 0.5, 0.1))
	jugar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jugar.pressed.connect(func(): listo.emit(disenos.duplicate()))
	botones.add_child(jugar)
	_refrescar()
	_enfocar(0)


func _enfocar(i: int) -> void:
	enfocado = i
	if _modelo != null and is_instance_valid(_modelo):
		_modelo.queue_free()
	_modelo = Personaje.new(disenos[i], true)
	_modelo.feliz()
	_preview_vp.add_child(_modelo)


func _cambiar(i: int, paso: int) -> void:
	var n_dis := Personaje.DISENOS.size()
	var nuevo: int = (int(disenos[i]) + paso + n_dis) % n_dis
	for j in range(disenos.size()):                      # si lo tiene otro, se intercambian
		if j != i and disenos[j] == nuevo:
			disenos[j] = disenos[i]
	disenos[i] = nuevo
	_refrescar()
	_enfocar(i)


func _refrescar() -> void:
	for i in range(_lbl_diseno.size()):
		(_lbl_diseno[i] as Label).text = Config.NOMBRES_PERSONAJES[disenos[i]]
		if i >= bots_desde:
			(_lbl_nombre[i] as Label).text = Config.nombre_bot_de(disenos[i])


func _process(dt: float) -> void:
	if _modelo != null and is_instance_valid(_modelo):
		_giro += dt
		_modelo.rotation.y = sin(_giro * 0.9) * 0.5
