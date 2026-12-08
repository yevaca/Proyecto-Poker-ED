extends Control
## Menu para crear, editar, duplicar y eliminar estilos de juego de los bots.
## Los sliders cambian los parametros y la vista previa muestra EN VIVO las
## probabilidades (retirarse / igualar / subir) que tendria un bot con ese
## estilo en tres situaciones de ejemplo, usando el mismo arbol y la misma
## tuberia de decision que en una partida real.

const SITUACIONES := [
	{"titulo": "Mano fuerte, nadie ha apostado", "fuerza": 0.85, "a_igualar": 0},
	{"titulo": "Mano media, hay que igualar 30", "fuerza": 0.45, "a_igualar": 30},
	{"titulo": "Mano débil, nadie ha apostado (farol)", "fuerza": 0.12, "a_igualar": 0},
]
const COLORES := [Color(0.8, 0.3, 0.3), Color(0.3, 0.6, 0.9), Color(0.9, 0.7, 0.2)]
const NOMBRES_ACCION := ["Retirarse", "Igualar", "Subir"]

var gestor := GestorEstilos.new()
var seleccion := ""            # estilo abierto ("" = uno nuevo sin guardar)
var lista: ItemList
var campo_nombre: LineEdit
var sliders := {}              # parametro -> HSlider
var etiquetas := {}            # parametro -> Label con el valor
var selector_nivel: OptionButton
var cajas_prev: Array = []     # por situacion: Array de 3 ProgressBar
var lbl_msg: Label
var lbl_cupo: Label
var caja_stats: VBoxContainer   # sliders y vista previa (se ocultan en los predefinidos)
var lbl_reservado: Label
var btn_guardar: Button
var btn_duplicar: Button
var btn_eliminar: Button
var _cargando := false         # evita reaccionar a cambios hechos por codigo


func _ready() -> void:
	gestor.cargar()
	EstiloUI.fondo(self)
	_construir()
	_refrescar_lista()
	_nuevo()


func _construir() -> void:
	var caja := EstiloUI.tarjeta_central(self, 760)
	caja.add_child(EstiloUI.titulo("Estilos de juego de los bots", 28))
	var cuerpo := HBoxContainer.new()
	cuerpo.add_theme_constant_override("separation", 24)
	caja.add_child(cuerpo)

	# --- Columna izquierda: lista ---
	var izq := VBoxContainer.new()
	izq.custom_minimum_size.x = 200
	cuerpo.add_child(izq)
	lbl_cupo = Label.new()
	izq.add_child(lbl_cupo)
	lista = ItemList.new()
	lista.custom_minimum_size = Vector2(200, 260)
	lista.item_selected.connect(_on_item)
	izq.add_child(lista)
	var b_nuevo := EstiloUI.boton("+ Nuevo estilo", Color(0.2, 0.5, 0.3))
	b_nuevo.pressed.connect(_nuevo)
	izq.add_child(b_nuevo)

	# --- Columna derecha: edicion y vista previa ---
	var der := VBoxContainer.new()
	der.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cuerpo.add_child(der)
	campo_nombre = LineEdit.new()
	campo_nombre.placeholder_text = "Nombre del estilo"
	campo_nombre.max_length = GestorEstilos.MAX_LARGO_NOMBRE
	der.add_child(campo_nombre)
	var descr := {
		"agresividad": "Agresividad (sube más)",
		"cautela": "Cautela (se retira más)",
		"farol": "Farol (sube con mano débil)",
		"azar": "Azar (decisiones menos previsibles)",
	}
	lbl_reservado = Label.new()
	lbl_reservado.text = "Estilo predefinido: sus valores son reservados y no se muestran ni se pueden copiar.\nPuedes crear tu propio estilo con «+ Nuevo estilo»."
	lbl_reservado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_reservado.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	lbl_reservado.visible = false
	der.add_child(lbl_reservado)
	caja_stats = VBoxContainer.new()
	der.add_child(caja_stats)
	for clave in GestorEstilos.RANGOS:
		var r: Array = GestorEstilos.RANGOS[clave]
		var fila := HBoxContainer.new()
		var l := Label.new()
		l.text = descr[clave]
		l.custom_minimum_size.x = 230
		fila.add_child(l)
		var s := HSlider.new()
		s.min_value = r[0]
		s.max_value = r[1]
		s.step = 0.05
		s.custom_minimum_size.x = 180
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.value_changed.connect(func(_v): _on_slider())
		fila.add_child(s)
		var v := Label.new()
		v.custom_minimum_size.x = 44
		fila.add_child(v)
		sliders[clave] = s
		etiquetas[clave] = v
		caja_stats.add_child(fila)

	var fila_n := HBoxContainer.new()
	var ln := Label.new()
	ln.text = "Vista previa con dificultad: "
	fila_n.add_child(ln)
	selector_nivel = OptionButton.new()
	for n in [Dificultad.Nivel.FACIL, Dificultad.Nivel.INTERMEDIO, Dificultad.Nivel.DIFICIL]:
		selector_nivel.add_item(Dificultad.nombre(n), n)
	selector_nivel.select(2)
	selector_nivel.item_selected.connect(func(_i): _actualizar_preview())
	fila_n.add_child(selector_nivel)
	caja_stats.add_child(fila_n)

	for sit in SITUACIONES:
		var l := Label.new()
		l.text = sit["titulo"]
		l.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
		caja_stats.add_child(l)
		var barras: Array = []
		var fila_b := HBoxContainer.new()
		for k in range(3):
			var pb := ProgressBar.new()
			pb.min_value = 0
			pb.max_value = 100
			pb.custom_minimum_size = Vector2(0, 22)
			pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pb.add_theme_stylebox_override("fill", _caja_color(COLORES[k]))
			fila_b.add_child(pb)
			barras.append(pb)
		cajas_prev.append(barras)
		caja_stats.add_child(fila_b)

	lbl_msg = EstiloUI.error()
	der.add_child(lbl_msg)
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 8)
	btn_guardar = EstiloUI.boton("Guardar", Color(0.2, 0.5, 0.3))
	btn_guardar.pressed.connect(_on_guardar)
	botones.add_child(btn_guardar)
	btn_duplicar = EstiloUI.boton("Duplicar y editar", Color(0.2, 0.4, 0.7))
	btn_duplicar.pressed.connect(_on_duplicar)
	botones.add_child(btn_duplicar)
	btn_eliminar = EstiloUI.boton("Eliminar", Color(0.7, 0.2, 0.2))
	btn_eliminar.pressed.connect(_on_eliminar)
	botones.add_child(btn_eliminar)
	var volver := EstiloUI.boton("Volver", Color(0.3, 0.3, 0.3))
	volver.pressed.connect(func(): get_tree().change_scene_to_file("res://UI/menu_modos.tscn"))
	botones.add_child(volver)
	der.add_child(botones)


func _caja_color(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	return s


# ---------------------------------------------------------------------------
#  Estado
# ---------------------------------------------------------------------------
func _refrescar_lista() -> void:
	lista.clear()
	for n in gestor.nombres():
		var nombre := String(n)
		lista.add_item(nombre + ("  (predefinido)" if gestor.es_predefinido(nombre) else ""))
		lista.set_item_metadata(lista.item_count - 1, nombre)
	lbl_cupo.text = "Estilos: %d / %d" % [gestor.cantidad(), GestorEstilos.MAX_ESTILOS]
	for i in range(lista.item_count):
		if lista.get_item_metadata(i) == seleccion and seleccion != "":
			lista.select(i)


## Lee los sliders y devuelve los parametros del estilo que se esta editando.
func params_actuales() -> Dictionary:
	var p := {}
	for clave in sliders:
		p[clave] = snappedf((sliders[clave] as HSlider).value, 0.05)
	return p


func _poner(p: Dictionary) -> void:
	_cargando = true
	for clave in sliders:
		(sliders[clave] as HSlider).value = float(p[clave])
	_cargando = false
	_actualizar_preview()


func _editable(si: bool) -> void:
	for clave in sliders:
		(sliders[clave] as HSlider).editable = si
	campo_nombre.editable = si
	btn_guardar.disabled = not si
	btn_eliminar.disabled = not si or seleccion == ""
	btn_duplicar.disabled = seleccion == "" or gestor.es_predefinido(seleccion)


func _nuevo() -> void:
	seleccion = ""
	caja_stats.visible = true
	lbl_reservado.visible = false
	lista.deselect_all()
	campo_nombre.text = ""
	_poner({"agresividad": 1.0, "cautela": 1.0, "farol": 0.2, "azar": 0.1})
	_editable(true)
	lbl_msg.text = ""


func _on_item(indice: int) -> void:
	seleccion = String(lista.get_item_metadata(indice))
	campo_nombre.text = seleccion
	_poner(gestor.obtener(seleccion))
	var reservado := gestor.es_predefinido(seleccion)
	_editable(not reservado)
	caja_stats.visible = not reservado
	lbl_reservado.visible = reservado
	lbl_msg.text = ""


func _on_slider() -> void:
	if not _cargando:
		_actualizar_preview()


func _actualizar_preview() -> void:
	var p := params_actuales()
	for clave in etiquetas:
		(etiquetas[clave] as Label).text = "%.2f" % p[clave]
	var nivel := selector_nivel.get_selected_id()
	for i in range(SITUACIONES.size()):
		var pr := GestorEstilos.vista_previa(p, nivel, SITUACIONES[i]["fuerza"], SITUACIONES[i]["a_igualar"])
		var vals := [pr.x, pr.y, pr.z]
		for k in range(3):
			var pb: ProgressBar = cajas_prev[i][k]
			pb.value = vals[k] * 100.0
			pb.show_percentage = false
			pb.tooltip_text = "%s %.0f %%" % [NOMBRES_ACCION[k], vals[k] * 100.0]
		_poner_textos_preview(i, vals)


func _poner_textos_preview(i: int, vals: Array) -> void:
	for k in range(3):
		var pb: ProgressBar = cajas_prev[i][k]
		var l: Label = pb.get_node_or_null("Txt")
		if l == null:
			l = Label.new()
			l.name = "Txt"
			l.add_theme_font_size_override("font_size", 12)
			l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			pb.add_child(l)
		l.text = "%s %.0f%%" % [NOMBRES_ACCION[k], vals[k] * 100.0]


# ---------------------------------------------------------------------------
#  Acciones
# ---------------------------------------------------------------------------
func _mensaje(e: String, exito: String) -> void:
	if e != "":
		lbl_msg.add_theme_color_override("font_color", Color(1, 0.6, 0.5))
		lbl_msg.text = e
	else:
		lbl_msg.add_theme_color_override("font_color", Color(0.6, 1, 0.6))
		lbl_msg.text = exito


func _on_guardar() -> void:
	var nombre := campo_nombre.text.strip_edges()
	var e: String
	if seleccion == "":
		e = gestor.crear(nombre, params_actuales())
	else:
		e = gestor.editar(seleccion, nombre, params_actuales())
	if e == "":
		seleccion = nombre
		if not gestor.guardar():
			e = "No se pudo escribir el archivo de estilos."
	_mensaje(e, "Estilo «%s» guardado." % nombre)
	_refrescar_lista()
	if e == "":
		_editable(true)


func _on_duplicar() -> void:
	if seleccion == "":
		return
	var copia := gestor.nombre_para_copia(seleccion)
	var e := gestor.duplicar(seleccion, copia)
	_mensaje(e, "Copia creada: «%s». Ya puedes editarla." % copia)
	if e == "":
		gestor.guardar()
		seleccion = copia
		_refrescar_lista()
		campo_nombre.text = copia
		_poner(gestor.obtener(copia))
		_editable(true)


func _on_eliminar() -> void:
	if seleccion == "":
		return
	var borrado := seleccion
	var e := gestor.eliminar(seleccion)
	_mensaje(e, "Estilo «%s» eliminado." % borrado)
	if e == "":
		gestor.guardar()
		_refrescar_lista()
		_nuevo()
		_mensaje("", "Estilo «%s» eliminado." % borrado)
