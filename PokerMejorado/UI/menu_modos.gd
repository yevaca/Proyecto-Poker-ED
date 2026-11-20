extends Control
## Pantalla principal: elegir modo (Clasificatorio con usuario y contraseña, o
## Libre) y ver el Salon de la Fama. Se construye por codigo.

const CANT_BOTS_CLASIFICATORIO := 4

var salon: SalonFama
var estilos := GestorEstilos.new()
var caja: VBoxContainer
var lbl_msg: Label
var campo_usuario: LineEdit
var campo_clave: LineEdit


func _ready() -> void:
	salon = SalonFama.new(Config.ruta_perfiles)
	estilos.cargar()
	EstiloUI.fondo(self)
	_mostrar_principal()


func _vaciar() -> void:
	if caja != null and caja.get_parent() != null:
		caja.get_parent().get_parent().queue_free() # CenterContainer completo
	caja = EstiloUI.tarjeta_central(self)


func _mostrar_principal() -> void:
	_vaciar()
	caja.add_child(EstiloUI.titulo("♠ ♥  Poker Texas Hold'em  ♦ ♣"))
	var b1 := EstiloUI.boton("Clasificatorio (cuenta para el ranking)", Color(0.8, 0.5, 0.1))
	b1.pressed.connect(_mostrar_login)
	caja.add_child(b1)
	var b2 := EstiloUI.boton("Partida libre", Color(0.2, 0.5, 0.3))
	b2.pressed.connect(func(): _ir_libre())
	caja.add_child(b2)
	var b3 := EstiloUI.boton("Salón de la Fama", Color(0.3, 0.3, 0.65))
	b3.pressed.connect(func(): get_tree().change_scene_to_file("res://UI/salon_fama_ui.tscn"))
	caja.add_child(b3)
	var b4 := EstiloUI.boton("Estilos de los bots", Color(0.5, 0.3, 0.6))
	b4.pressed.connect(func(): get_tree().change_scene_to_file("res://UI/estilos_menu.tscn"))
	caja.add_child(b4)


func _ir_libre() -> void:
	Config.modo = Config.Modo.LIBRE
	Config.usuario = ""
	get_tree().change_scene_to_file("res://UI/inicio.tscn")


func _mostrar_login() -> void:
	_vaciar()
	caja.add_child(EstiloUI.titulo("Clasificatorio", 30))
	var info := Label.new()
	info.text = "1 jugador contra 4 bots difíciles.\nInicia sesión o crea tu usuario para que cuente en el Salón de la Fama."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(info)
	campo_usuario = LineEdit.new()
	campo_usuario.placeholder_text = "Usuario"
	caja.add_child(campo_usuario)
	campo_clave = LineEdit.new()
	campo_clave.placeholder_text = "Contraseña"
	campo_clave.secret = true
	caja.add_child(campo_clave)
	lbl_msg = EstiloUI.error()
	caja.add_child(lbl_msg)
	var entrar := EstiloUI.boton("Iniciar sesión y jugar", Color(0.8, 0.5, 0.1))
	entrar.pressed.connect(_on_entrar)
	caja.add_child(entrar)
	var reg := EstiloUI.boton("Crear usuario", Color(0.2, 0.4, 0.7))
	reg.pressed.connect(_on_registrar)
	caja.add_child(reg)
	var volver := EstiloUI.boton("Volver", Color(0.3, 0.3, 0.3))
	volver.pressed.connect(_mostrar_principal)
	caja.add_child(volver)


func _on_registrar() -> void:
	var e := salon.perfiles.registrar(campo_usuario.text, campo_clave.text)
	if e != "":
		lbl_msg.text = e
		return
	salon.perfiles.guardar(salon.ruta)
	lbl_msg.add_theme_color_override("font_color", Color(0.6, 1, 0.6))
	lbl_msg.text = "Usuario creado. Ahora pulsa «Iniciar sesión»."


func _on_entrar() -> void:
	var u := campo_usuario.text.strip_edges()
	if not salon.perfiles.autenticar(u, campo_clave.text):
		lbl_msg.add_theme_color_override("font_color", Color(1, 0.6, 0.5))
		lbl_msg.text = "Usuario o contraseña incorrectos."
		return
	_mostrar_personajes(u)


## Antes de jugar el clasificatorio se puede cambiar el personaje de cada
## jugador (ya vienen asignados al azar y no se pueden repetir).
func _mostrar_personajes(usuario: String) -> void:
	_vaciar()
	caja.add_child(EstiloUI.titulo("Elige tu personaje", 30))
	var info := Label.new()
	info.text = "Ya tienes personajes al azar. Usa las flechas ◀ ▶ si quieres cambiar alguno."
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(info)
	var grupo: Array = []
	var nombres: Array = [usuario]
	for i in range(CANT_BOTS_CLASIFICATORIO):
		nombres.append(Config.nombre_bot(i))
	var selectores := {}
	for n in nombres:
		var fila := HBoxContainer.new()
		var l := Label.new()
		l.text = String(n)
		l.custom_minimum_size.x = 220
		l.clip_text = true
		fila.add_child(l)
		var sel := SelectorPersonaje.nuevo_en(grupo)
		sel.nombre_de = func(): return String(n)
		fila.add_child(sel)
		selectores[n] = sel
		caja.add_child(fila)
	var jugar := EstiloUI.boton("Jugar", Color(0.8, 0.5, 0.1))
	jugar.pressed.connect(func():
		_iniciar_clasificatorio(usuario, selectores))
	caja.add_child(jugar)
	var volver := EstiloUI.boton("Volver", Color(0.3, 0.3, 0.3))
	volver.pressed.connect(_mostrar_principal)
	caja.add_child(volver)


## 1 humano + 4 bots dificiles; el estilo de cada bot se sortea CON REPETICION
## entre los 3 predefinidos.
func _iniciar_clasificatorio(usuario: String, selectores: Dictionary = {}) -> void:
	Config.modo = Config.Modo.CLASIFICATORIO
	Config.usuario = usuario
	Config.nombres = [usuario]
	Config.fichas = 1000
	Config.bots = []
	Config.personajes = {}
	for n in selectores:
		Config.personajes[n] = (selectores[n] as SelectorPersonaje).indice
	var predefinidos := GestorEstilos.nombres_predefinidos()
	for i in range(CANT_BOTS_CLASIFICATORIO):
		Config.bots.append({
			"nombre": Config.nombre_bot(i),
			"nivel": Dificultad.Nivel.DIFICIL,
			"estilo": predefinidos[randi() % predefinidos.size()],
		})
	get_tree().change_scene_to_file("res://UI/mesa.tscn")
