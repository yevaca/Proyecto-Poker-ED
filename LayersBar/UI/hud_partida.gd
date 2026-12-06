class_name HudPartida
extends Control
## Interfaz de la partida (2D sobre la escena 3D): jugadores y sus camaras, ronda y
## tipo de mesa, mano del humano en turno con sus botones, grafo de fases, grafo de
## sospechas, mensajes y anuncios (BANG, click, mintio...).

signal decision(accion: Dictionary)      # {"acusar": bool, "indices": Array}
signal salir_al_menu
signal jugar_de_nuevo
signal pasado                            # el siguiente humano toco "Ver mis cartas"

const NOM_TIPO := ["Rey", "Reina", "As", "Comodín"]
const NOM_TIPO_PL := ["REYES", "REINAS", "ASES", "COMODINES"]
const SIMBOLO := ["♚", "♛", "A", "★"]
const COL_TIPO := [Color("e8c23a"), Color("e86a9a"), Color("4a8ae8"), Color("a05ae0")]

var partida: PartidaLiar
var _filas := {}                           # id -> {panel, lbl, camaras}
var _banner: Label
var _msg: Label
var _flash: Label
var _bitacora: VBoxContainer
var _zona_mano: PanelContainer
var _fila_cartas: HBoxContainer
var _lbl_indicacion: Label
var _btn_jugar: Button
var _btn_acusar: Button
var _botones_carta: Array = []
var _vista_estados: VistaEstados
var _vista_sospecha: VistaSospecha
var _velo_pasar: ColorRect
var _lbl_pasar: Label
var _panel_fin: ColorRect
var _confirmar: ColorRect
var _mano_actual: Array = []
var ayuda: AyudaUI


func construir(p: PartidaLiar) -> void:
	partida = p
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vista_estados = VistaEstados.new()
	_panel_jugadores()
	_banner_ronda()
	_columna_derecha()
	_zona_inferior()
	_mensajes()
	_velo_de_pasar()
	_dialogo_confirmar()
	ayuda = AyudaUI.new()
	add_child(ayuda)
	actualizar_jugadores()


# ---------------------------------------------------------------------------
#  Piezas fijas
# ---------------------------------------------------------------------------

func _estilo_panel(c: Color = Color(0.05, 0.04, 0.07, 0.78), borde: Color = Color(0.4, 0.3, 0.15), radio: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radio)
	s.set_border_width_all(2)
	s.border_color = borde
	s.set_content_margin_all(8)
	return s


func _panel_jugadores() -> void:
	var col := VBoxContainer.new()
	col.position = Vector2(14, 14)
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	for j in partida.jugadores:
		var panel := PanelContainer.new()
		panel.custom_minimum_size = Vector2(250, 0)
		var caja := VBoxContainer.new()
		caja.add_theme_constant_override("separation", 2)
		panel.add_child(caja)
		var fila := HBoxContainer.new()
		var muestra := ColorRect.new()
		muestra.color = Config.COLORES_PERSONAJES[j.personaje % Config.COLORES_PERSONAJES.size()]
		muestra.custom_minimum_size = Vector2(10, 18)
		fila.add_child(muestra)
		var lbl := Label.new()
		lbl.add_theme_font_override("font", Fuentes.negrita())
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.clip_text = true
		fila.add_child(lbl)
		caja.add_child(fila)
		var camaras := Label.new()
		camaras.add_theme_font_size_override("font_size", 13)
		caja.add_child(camaras)
		col.add_child(panel)
		_filas[j.id] = {"panel": panel, "lbl": lbl, "camaras": camaras}
	var marco := PanelContainer.new()
	marco.add_theme_stylebox_override("panel", _estilo_panel())
	marco.add_child(_vista_estados)
	col.add_child(marco)


func _banner_ronda() -> void:
	_banner = Label.new()
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_font_override("font", load("res://fuentes/carteles/bangers.woff2"))
	_banner.add_theme_font_size_override("font_size", 38)
	_banner.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	_banner.add_theme_color_override("font_outline_color", Color(0.1, 0.04, 0.1))
	_banner.add_theme_constant_override("outline_size", 8)
	add_child(_banner)
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_banner.offset_left = -400
	_banner.offset_right = 400
	_banner.offset_top = 10


func _columna_derecha() -> void:
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	col.offset_left = -270
	col.offset_right = -14
	col.offset_top = 80
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	var b_menu := EstiloUI.boton("Salir al menú", Color(0.35, 0.18, 0.18))
	b_menu.custom_minimum_size = Vector2(0, 36)
	b_menu.add_theme_font_size_override("font_size", 14)
	b_menu.pressed.connect(func(): _confirmar.visible = true)
	col.add_child(b_menu)
	var b_sosp := EstiloUI.boton("Ver sospechas", Color(0.2, 0.3, 0.45))
	b_sosp.custom_minimum_size = Vector2(0, 36)
	b_sosp.add_theme_font_size_override("font_size", 14)
	col.add_child(b_sosp)
	_vista_sospecha = VistaSospecha.new()
	_vista_sospecha.visible = false
	col.add_child(_vista_sospecha)
	b_sosp.pressed.connect(func():
		_vista_sospecha.visible = not _vista_sospecha.visible
		b_sosp.text = "Ocultar sospechas" if _vista_sospecha.visible else "Ver sospechas"
		_vista_sospecha.refrescar(partida))


func _zona_inferior() -> void:
	_zona_mano = PanelContainer.new()
	_zona_mano.add_theme_stylebox_override("panel", _estilo_panel(Color(0.04, 0.03, 0.06, 0.88), Color(1, 0.82, 0.3), 16))
	_zona_mano.visible = false
	add_child(_zona_mano)
	_zona_mano.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_zona_mano.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_zona_mano.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_zona_mano.offset_bottom = -14
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 8)
	_zona_mano.add_child(caja)
	_lbl_indicacion = Label.new()
	_lbl_indicacion.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_indicacion.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_indicacion.custom_minimum_size.x = 640
	_lbl_indicacion.add_theme_font_size_override("font_size", 16)
	caja.add_child(_lbl_indicacion)
	_fila_cartas = HBoxContainer.new()
	_fila_cartas.alignment = BoxContainer.ALIGNMENT_CENTER
	_fila_cartas.add_theme_constant_override("separation", 10)
	caja.add_child(_fila_cartas)
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 12)
	caja.add_child(botones)
	_btn_jugar = EstiloUI.boton("Jugar cartas", Color(0.2, 0.5, 0.3))
	_btn_jugar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_jugar.pressed.connect(_on_jugar)
	botones.add_child(_btn_jugar)
	_btn_acusar = EstiloUI.boton("¡MENTIROSO!", Color(0.75, 0.2, 0.2))
	_btn_acusar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_acusar.pressed.connect(func(): decision.emit({"acusar": true, "indices": []}))
	botones.add_child(_btn_acusar)


func _mensajes() -> void:
	_msg = Label.new()
	_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_msg.add_theme_font_override("font", Fuentes.negrita())
	_msg.add_theme_font_size_override("font_size", 24)
	_msg.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_msg.add_theme_constant_override("outline_size", 8)
	add_child(_msg)
	_msg.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_msg.offset_left = -420
	_msg.offset_right = 420
	_msg.offset_top = 62
	_flash = Label.new()
	_flash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flash.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_flash.add_theme_font_override("font", load("res://fuentes/carteles/bangers.woff2"))
	_flash.add_theme_font_size_override("font_size", 150)
	_flash.add_theme_color_override("font_outline_color", Color(0.1, 0.02, 0.02))
	_flash.add_theme_constant_override("outline_size", 22)
	_flash.visible = false
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flash)
	_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bitacora = VBoxContainer.new()
	_bitacora.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bitacora)
	_bitacora.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_bitacora.offset_left = 14
	_bitacora.offset_top = -170
	_bitacora.offset_bottom = -14
	_bitacora.offset_right = 360
	_bitacora.alignment = BoxContainer.ALIGNMENT_END


func _velo_de_pasar() -> void:
	_velo_pasar = ColorRect.new()
	_velo_pasar.color = Color(0.02, 0.01, 0.03, 0.96)
	_velo_pasar.visible = false
	add_child(_velo_pasar)
	_velo_pasar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new()
	_velo_pasar.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 20)
	centro.add_child(caja)
	_lbl_pasar = EstiloUI.titulo("", 44)
	caja.add_child(_lbl_pasar)
	var info := Label.new()
	info.text = "Pásale el dispositivo. Nadie más debe mirar la pantalla."
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(info)
	var b := EstiloUI.boton("Ver mis cartas", Color(0.8, 0.5, 0.1))
	b.pressed.connect(func():
		_velo_pasar.visible = false
		pasado.emit())
	caja.add_child(b)


func _dialogo_confirmar() -> void:
	_confirmar = ColorRect.new()
	_confirmar.color = Color(0, 0, 0, 0.65)
	_confirmar.visible = false
	add_child(_confirmar)
	_confirmar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new()
	_confirmar.add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _estilo_panel(Color(0.07, 0.05, 0.08, 0.97), Color(1, 0.82, 0.3), 18))
	centro.add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 12)
	caja.custom_minimum_size.x = 420
	panel.add_child(caja)
	caja.add_child(EstiloUI.titulo("¿Salir de la partida?", 28))
	var l := Label.new()
	l.text = "En el modo clasificatorio, abandonar cuenta como una partida sin victoria."
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(l)
	var si := EstiloUI.boton("Sí, salir al menú", Color(0.6, 0.2, 0.2))
	si.pressed.connect(func(): salir_al_menu.emit())
	caja.add_child(si)
	var no := EstiloUI.boton("Seguir jugando", Color(0.3, 0.3, 0.3))
	no.pressed.connect(func(): _confirmar.visible = false)
	caja.add_child(no)


# ---------------------------------------------------------------------------
#  Estado de la partida en pantalla
# ---------------------------------------------------------------------------

## Refresca nombres, camaras restantes, cartas en mano y quien tiene el turno.
func actualizar_jugadores(turno_id: int = -1) -> void:
	for j in partida.jugadores:
		var f: Dictionary = _filas[j.id]
		var lbl: Label = f["lbl"]
		var cam: Label = f["camaras"]
		var panel: PanelContainer = f["panel"]
		lbl.text = "%s%s" % [j.nombre, "" if j.es_bot else "  (tú)"]
		if j.vivo:
			var usadas: int = j.revolver.disparos
			cam.text = "Revólver: " + "●".repeat(Revolver.CAMARAS - usadas) + "○".repeat(usadas) + "   Cartas: %d" % j.mano.size()
			lbl.add_theme_color_override("font_color", Color(1, 1, 1))
			cam.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9))
		else:
			cam.text = "Eliminado"
			lbl.add_theme_color_override("font_color", Color(0.55, 0.55, 0.6))
			cam.add_theme_color_override("font_color", Color(0.9, 0.45, 0.4))
		var es_turno: bool = j.id == turno_id and j.vivo
		panel.add_theme_stylebox_override("panel", _estilo_panel(
				Color(0.2, 0.15, 0.04, 0.9) if es_turno else Color(0.05, 0.04, 0.07, 0.78),
				Color(1, 0.82, 0.3) if es_turno else Color(0.4, 0.3, 0.15), 10))
	_vista_sospecha.refrescar(partida)


func fijar_fase(f: int) -> void:
	_vista_estados.fijar_fase(f)


func anunciar_ronda() -> void:
	_banner.text = "RONDA %d  ·  La mesa pide %s" % [partida.ronda, NOM_TIPO_PL[partida.tipo_mesa]]
	_banner.add_theme_color_override("font_color", COL_TIPO[partida.tipo_mesa].lightened(0.15))


## Mensaje grande bajo el titulo; `seg` > 0 lo borra solo.
func mensaje(texto: String, color: Color = Color(1, 1, 1), seg: float = 0.0) -> void:
	_msg.text = texto
	_msg.add_theme_color_override("font_color", color)
	if texto != "":
		_agregar_bitacora(texto, color)
	if seg > 0.0:
		var t := create_tween()
		t.tween_interval(seg)
		t.tween_callback(func() -> void:
			if _msg.text == texto:
				_msg.text = "")


func _agregar_bitacora(texto: String, color: Color) -> void:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", color.darkened(0.1))
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", 5)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bitacora.add_child(l)
	while _bitacora.get_child_count() > 6:
		var viejo := _bitacora.get_child(0)
		_bitacora.remove_child(viejo)
		viejo.queue_free()


## Texto gigante central (BANG, click...) que se desvanece.
func destello(texto: String, color: Color, seg: float = 1.2) -> void:
	_flash.text = texto
	_flash.add_theme_color_override("font_color", color)
	_flash.modulate = Color(1, 1, 1, 1)
	_flash.scale = Vector2.ONE
	_flash.pivot_offset = size * 0.5
	_flash.visible = true
	var t := create_tween()
	t.tween_property(_flash, "scale", Vector2(1.12, 1.12), 0.12).from(Vector2(0.6, 0.6)).set_trans(Tween.TRANS_BACK)
	t.tween_interval(maxf(seg - 0.5, 0.1))
	t.tween_property(_flash, "modulate:a", 0.0, 0.35)
	t.tween_callback(func(): _flash.visible = false)


# ---------------------------------------------------------------------------
#  Turno de un humano
# ---------------------------------------------------------------------------

## Pantalla de relevo entre humanos (para no ver las cartas de otro).
func pedir_relevo(nombre: String) -> void:
	_lbl_pasar.text = "Turno de %s" % nombre
	_velo_pasar.visible = true


func mostrar_mano(j: JugadorLiar) -> void:
	_mano_actual = j.mano.duplicate()
	for h in _fila_cartas.get_children():
		_fila_cartas.remove_child(h)
		h.queue_free()
	_botones_carta.clear()
	for k in range(j.mano.size()):
		var tipo: int = (j.mano[k] as CartaLiar).tipo
		var b := _boton_carta(tipo)
		b.toggled.connect(func(_on: bool): _refrescar_botones())
		_fila_cartas.add_child(b)
		_botones_carta.append(b)
	var ant := partida.anterior()
	var obligado := j.mano.is_empty()
	var txt := "Tu turno, %s. La mesa pide %s." % [j.nombre, NOM_TIPO_PL[partida.tipo_mesa]]
	if j.mano.is_empty():
		txt += " No te quedan cartas: debes acusar."
	elif ant != null:
		txt += " Juega de 1 a 3 cartas diciendo que son %s, o acusa a %s." % [NOM_TIPO_PL[partida.tipo_mesa], ant.nombre]
	else:
		txt += " Eres el primero: juega de 1 a 3 cartas boca abajo diciendo que son %s." % NOM_TIPO_PL[partida.tipo_mesa]
	_lbl_indicacion.text = txt
	_btn_acusar.visible = partida.puede_acusar()
	_btn_acusar.text = "¡MENTIROSO! (acusar a %s)" % ant.nombre if ant != null else "¡MENTIROSO!"
	_btn_jugar.visible = not obligado
	_zona_mano.visible = true
	_refrescar_botones()


func ocultar_mano() -> void:
	_zona_mano.visible = false


func _boton_carta(tipo: int) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(104, 138)
	b.focus_mode = Control.FOCUS_NONE
	b.text = "%s\n%s" % [SIMBOLO[tipo], NOM_TIPO[tipo]]
	b.add_theme_font_override("font", Fuentes.negrita())
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color", Color(0.1, 0.08, 0.1))
	b.add_theme_color_override("font_pressed_color", Color(0.1, 0.08, 0.1))
	b.add_theme_color_override("font_hover_color", Color(0.1, 0.08, 0.1))
	b.add_theme_color_override("font_hover_pressed_color", Color(0.1, 0.08, 0.1))
	for estado in ["normal", "hover", "pressed", "hover_pressed"]:
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(12)
		var sel: bool = estado.contains("pressed")
		s.bg_color = (COL_TIPO[tipo] as Color).lightened(0.15 if sel else (0.05 if estado == "hover" else 0.0))
		s.set_border_width_all(6 if sel else 3)
		s.border_color = Color(1, 1, 1) if sel else Color(0.15, 0.1, 0.15)
		s.shadow_size = 10 if sel else 0
		s.shadow_color = Color(1, 0.9, 0.4, 0.8)
		b.add_theme_stylebox_override(estado, s)
	return b


func _indices_elegidos() -> Array:
	var r: Array = []
	for k in range(_botones_carta.size()):
		if (_botones_carta[k] as Button).button_pressed:
			r.append(k)
	return r


func _refrescar_botones() -> void:
	var n := _indices_elegidos().size()
	_btn_jugar.disabled = n < 1 or n > PartidaLiar.MAX_JUGADAS
	_btn_jugar.text = "Jugar %d carta%s" % [n, "" if n == 1 else "s"] if n > 0 else "Elige de 1 a 3 cartas"
	if n > PartidaLiar.MAX_JUGADAS:
		_btn_jugar.text = "Máximo 3 cartas"


func _on_jugar() -> void:
	var idx := _indices_elegidos()
	if idx.is_empty() or idx.size() > PartidaLiar.MAX_JUGADAS:
		return
	decision.emit({"acusar": false, "indices": idx})


# ---------------------------------------------------------------------------
#  Fin de la partida
# ---------------------------------------------------------------------------

func mostrar_fin(ganador: JugadorLiar, extra: String) -> void:
	ocultar_mano()
	_panel_fin = ColorRect.new()
	_panel_fin.color = Color(0, 0, 0, 0)
	_panel_fin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_panel_fin)
	_panel_fin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	col.grow_horizontal = Control.GROW_DIRECTION_BOTH
	col.grow_vertical = Control.GROW_DIRECTION_BEGIN
	col.offset_bottom = -26
	col.add_theme_constant_override("separation", 10)
	_panel_fin.add_child(col)
	if extra != "":
		var l := Label.new()
		l.text = extra
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 20)
		l.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
		l.add_theme_constant_override("outline_size", 8)
		col.add_child(l)
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 14)
	col.add_child(fila)
	var otra := EstiloUI.boton("Jugar de nuevo", Color(0.8, 0.5, 0.1))
	otra.custom_minimum_size.x = 220
	otra.pressed.connect(func(): jugar_de_nuevo.emit())
	fila.add_child(otra)
	var menu := EstiloUI.boton("Menú principal", Color(0.3, 0.3, 0.35))
	menu.custom_minimum_size.x = 220
	menu.pressed.connect(func(): salir_al_menu.emit())
	fila.add_child(menu)


## Oculta los elementos de juego (para la pantalla del ganador).
func ocultar_juego() -> void:
	for h in get_children():
		if h != ayuda and h != _panel_fin:
			(h as CanvasItem).visible = false
