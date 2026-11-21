extends Control

@onready var spin_jugadores: Contador = $CenterContainer/VBoxContainer/FilaJugadores/SpinJugadores
@onready var contenedor_nombres: VBoxContainer = $CenterContainer/VBoxContainer/ContenedorNombres
@onready var spin_fichas: Contador = $CenterContainer/VBoxContainer/FilaFichas/SpinFichas
@onready var lbl_error: Label = $CenterContainer/VBoxContainer/LblError
@onready var btn_jugar: Button = $CenterContainer/VBoxContainer/BtnJugar
@onready var lbl_titulo: Label = $CenterContainer/VBoxContainer/LblTitulo

# --- Modo libre: bots (se crean por codigo) ---
var spin_bots: Contador
var contenedor_bots: VBoxContainer
var estilos := GestorEstilos.new()
var grupo_personajes: Array = []   # SelectorPersonaje de humanos y bots (no se repiten)

const FICHAS_MIN := 100
const FICHAS_MAX := 10000          # tope de fichas iniciales
const MAX_NOMBRE := 12             # caracteres maximos del nombre de un jugador

func _ready() -> void:
	_estilizar()
	
	estilos.cargar()
	_crear_seccion_bots()
	_fijar_formulario()

	spin_jugadores.min_value = 1
	spin_jugadores.max_value = Partida.MAX_JUGADORES
	spin_jugadores.value = 2
	(spin_jugadores.get_parent().get_child(0) as Label).text = "Jugadores humanos: "

	spin_fichas.min_value = FICHAS_MIN
	spin_fichas.max_value = FICHAS_MAX
	spin_fichas.step = 100
	spin_fichas.value = 1000
	spin_fichas.fijar_ancho_campo(96)
	spin_jugadores.fijar_ancho_campo(48)

	spin_jugadores.value_changed.connect(_on_cantidad_cambiada)
	spin_bots.value_changed.connect(func(v): _on_bots_cambiados(v))
	btn_jugar.pressed.connect(_on_jugar)

	_on_cantidad_cambiada(spin_jugadores.value)
	_on_bots_cambiados(spin_bots.value)


## Agrega o quita campos de texto para que haya uno por jugador humano.
func _on_cantidad_cambiada(valor: float) -> void:
	var cantidad: int = int(valor)
	# Humanos + bots no pueden pasar de 9.
	spin_bots.max_value = Partida.MAX_JUGADORES - cantidad

	while contenedor_nombres.get_child_count() < cantidad:
		var numero: int = contenedor_nombres.get_child_count() + 1
		var fila := HBoxContainer.new()
		var campo: LineEdit = LineEdit.new()
		campo.text = "Jugador %d" % numero
		campo.placeholder_text = "Nombre del jugador %d" % numero
		campo.max_length = MAX_NOMBRE
		campo.custom_minimum_size = Vector2(240, 0)
		fila.add_child(campo)
		var sel := SelectorPersonaje.nuevo_en(grupo_personajes)
		sel.nombre_de = func(): return campo.text.strip_edges() if campo.text.strip_edges() != "" else "Jugador %d" % numero
		fila.add_child(sel)
		contenedor_nombres.add_child(fila)

	while contenedor_nombres.get_child_count() > cantidad:
		var ultimo: Node = contenedor_nombres.get_child(contenedor_nombres.get_child_count() - 1)
		_quitar_selector(ultimo)
		contenedor_nombres.remove_child(ultimo)
		ultimo.queue_free()


func _quitar_selector(fila: Node) -> void:
	for h in fila.get_children():
		if h is SelectorPersonaje:
			(h as SelectorPersonaje).quitar()


func _crear_seccion_bots() -> void:
	var caja: VBoxContainer = contenedor_nombres.get_parent()
	var fila := HBoxContainer.new()
	var lbl := Label.new()
	lbl.text = "Bots (máx. 9 jugadores en total): "
	fila.add_child(lbl)
	spin_bots = Contador.new()
	spin_bots.fijar_ancho_campo(48)
	spin_bots.min_value = 0
	spin_bots.max_value = 8
	spin_bots.value = 2
	fila.add_child(spin_bots)
	contenedor_bots = VBoxContainer.new()
	caja.add_child(fila)
	caja.add_child(contenedor_bots)
	var idx := contenedor_nombres.get_index() + 1
	caja.move_child(fila, idx)
	caja.move_child(contenedor_bots, idx + 1)
	var volver := Button.new()
	volver.text = "← Volver al menú"
	volver.pressed.connect(func(): get_tree().change_scene_to_file("res://UI/menu_modos.tscn"))
	caja.add_child(volver)


## El formulario tiene SIEMPRE el mismo tamano: los contadores quedan arriba y
## las listas de jugadores y bots van en una zona con scroll de alto fijo. Asi, al
## agregar o quitar jugadores o bots nada se mueve ni se redimensiona.
func _fijar_formulario() -> void:
	var caja: VBoxContainer = contenedor_nombres.get_parent()
	var fila_bots: Node = spin_bots.get_parent()
	var fila_fichas: Node = spin_fichas.get_parent()
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620, 250)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var lista := VBoxContainer.new()
	lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lista.add_theme_constant_override("separation", 4)
	scroll.add_child(lista)
	caja.add_child(scroll)
	contenedor_nombres.reparent(lista)
	contenedor_bots.reparent(lista)
	caja.move_child(fila_bots, spin_jugadores.get_parent().get_index() + 1)
	caja.move_child(scroll, fila_fichas.get_index() + 1)


## Una fila por bot: nombre fijo, dificultad y estilo.
func _on_bots_cambiados(valor: float) -> void:
	var cantidad: int = int(valor)
	while contenedor_bots.get_child_count() < cantidad:
		var i: int = contenedor_bots.get_child_count()
		var fila := HBoxContainer.new()
		var nombre := Label.new()
		nombre.text = Config.nombre_bot(i)
		nombre.custom_minimum_size.x = 110
		fila.add_child(nombre)
		var dif := OptionButton.new()
		for n in [Dificultad.Nivel.FACIL, Dificultad.Nivel.INTERMEDIO, Dificultad.Nivel.DIFICIL]:
			dif.add_item(Dificultad.nombre(n), n)
		dif.select(1)
		fila.add_child(dif)
		var est := OptionButton.new()
		for e in estilos.nombres():
			est.add_item(String(e))
		fila.add_child(est)
		var sel := SelectorPersonaje.nuevo_en(grupo_personajes)
		sel.nombre_de = func(): return Config.nombre_bot(i)
		fila.add_child(sel)
		contenedor_bots.add_child(fila)
	while contenedor_bots.get_child_count() > cantidad:
		var ultimo: Node = contenedor_bots.get_child(contenedor_bots.get_child_count() - 1)
		_quitar_selector(ultimo)
		contenedor_bots.remove_child(ultimo)
		ultimo.queue_free()


func _on_jugar() -> void:
	var nombres: Array = []
	var personajes := {}
	for fila_h in contenedor_nombres.get_children():
		var nombre: String = (fila_h.get_child(0) as LineEdit).text.strip_edges()
		if nombre == "":
			lbl_error.text = "Todos los jugadores deben tener nombre."
			return
		if nombres.has(nombre):
			lbl_error.text = "Hay nombres repetidos: «%s»." % nombre
			return
		if nombre.length() > MAX_NOMBRE:
			lbl_error.text = "El nombre «%s» tiene más de %d caracteres." % [nombre, MAX_NOMBRE]
			return
		nombres.append(nombre)
		personajes[nombre] = (fila_h.get_child(1) as SelectorPersonaje).indice

	var bots: Array = []
	for i in range(contenedor_bots.get_child_count()):
		var fila: HBoxContainer = contenedor_bots.get_child(i)
		var dif: OptionButton = fila.get_child(1)
		var est: OptionButton = fila.get_child(2)
		bots.append({"nombre": Config.nombre_bot(i), "nivel": dif.get_selected_id(),
				"estilo": est.get_item_text(est.selected)})
		personajes[Config.nombre_bot(i)] = (fila.get_child(3) as SelectorPersonaje).indice
		if nombres.has(Config.nombre_bot(i)):
			lbl_error.text = "El nombre «%s» está reservado para un bot." % Config.nombre_bot(i)
			return
	if nombres.size() + bots.size() < 2:
		lbl_error.text = "Se necesitan al menos 2 jugadores (agrega un humano más o un bot)."
		return

	Config.modo = Config.Modo.LIBRE
	Config.usuario = ""
	Config.bots = bots
	Config.nombres = nombres
	Config.fichas = int(spin_fichas.value)
	Config.personajes = personajes
	get_tree().change_scene_to_file("res://UI/mesa.tscn")
	
func _estilizar() -> void:
	# Fondo verde de mesa (queda detras de todo)
	var fondo: ColorRect = ColorRect.new()
	fondo.color = Color(0.11, 0.37, 0.23)
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	move_child(fondo, 0)

	# Tarjeta oscura con borde de madera detras del formulario
	var centro: CenterContainer = $CenterContainer
	var caja: VBoxContainer = $CenterContainer/VBoxContainer
	var tarjeta: PanelContainer = PanelContainer.new()
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.bg_color = Color(0, 0, 0, 0.35)
	estilo.set_corner_radius_all(20)
	estilo.set_border_width_all(4)
	estilo.border_color = Color(0.36, 0.2, 0.08)
	estilo.set_content_margin_all(30)
	tarjeta.add_theme_stylebox_override("panel", estilo)
	centro.remove_child(caja)
	tarjeta.add_child(caja)
	centro.add_child(tarjeta)

	# Titulo dorado con simbolos de los palos
	lbl_titulo.text = "♠ ♥  UNAL-In  ♦ ♣"
	lbl_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_titulo.add_theme_font_override("font", Fuentes.titulo())
	lbl_titulo.add_theme_font_size_override("font_size", 40)
	lbl_titulo.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	lbl_titulo.add_theme_color_override("font_outline_color", Color(0.3, 0.2, 0.0))
	lbl_titulo.add_theme_constant_override("outline_size", 6)

	# Mensaje de error y boton Jugar
	lbl_error.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_error.add_theme_color_override("font_color", Color(1, 0.6, 0.5))
	_estilizar_boton(btn_jugar, Color(0.8, 0.5, 0.1))
	btn_jugar.add_theme_font_size_override("font_size", 22)
	btn_jugar.custom_minimum_size.y = 54


func _estilizar_boton(b: Button, color: Color) -> void:
	for estado in ["normal", "hover", "pressed", "disabled"]:
		var s: StyleBoxFlat = StyleBoxFlat.new()
		s.set_corner_radius_all(10)
		s.set_content_margin_all(10)
		match estado:
			"normal": s.bg_color = color
			"hover": s.bg_color = color.lightened(0.2)
			"pressed": s.bg_color = color.darkened(0.2)
			"disabled": s.bg_color = color.darkened(0.5)
		b.add_theme_stylebox_override(estado, s)
