class_name ResultadosArcade
extends Control
## Pantalla de resultados al terminar una partida clasificatoria.
## Pantalla de resultados estilo arcade al terminar una partida clasificatoria:
## letrero grande con contorno, puesto que "cuenta" hasta el valor final y un
## mini top 5 del Salon de la Fama con el jugador resaltado.

signal cerrar

const AMARILLO := Color(1, 0.85, 0.2)


## Crea la pantalla de resultados del clasificatorio.
static func crear(gano: bool, usuario: String, salon: SalonFama, detalle: String) -> ResultadosArcade:
	var r := ResultadosArcade.new()
	r._construir(gano, usuario, salon, detalle)
	return r


func _texto(t: String, tam: int, color: Color) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	l.add_theme_constant_override("outline_size", maxi(tam / 6, 2))
	return l


func _construir(gano: bool, usuario: String, salon: SalonFama, detalle: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var fondo := ColorRect.new()
	fondo.color = Color(0.02, 0.0, 0.08, 0.93)
	add_child(fondo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var centro := CenterContainer.new()
	add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 8)
	centro.add_child(caja)

	var titulo := _texto("¡VICTORIA!" if gano else "GAME OVER", 64,
			Color(0.4, 1, 0.5) if gano else Color(1, 0.35, 0.35))
	caja.add_child(titulo)
	if detalle != "":
		var d := _texto(detalle, 18, Color(0.85, 0.85, 1))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size.x = 520
		caja.add_child(d)

	var puesto := salon.puesto(usuario)
	var datos := salon.perfiles.obtener(usuario)
	caja.add_child(_texto("PUESTO EN EL SALÓN DE LA FAMA", 20, AMARILLO))
	var lbl_puesto := _texto("#%d" % puesto if puesto > 0 else "—", 72, Color.WHITE)
	caja.add_child(lbl_puesto)
	caja.add_child(_texto("%s   ·   %d victorias en %d partidas" % [usuario, datos.get("victorias", 0), datos.get("partidas", 0)], 18, Color(0.85, 0.85, 1)))

	# Mini top 5
	var rejilla := GridContainer.new()
	rejilla.columns = 4
	rejilla.add_theme_constant_override("h_separation", 28)
	var envoltura := CenterContainer.new()
	envoltura.add_child(rejilla)
	caja.add_child(envoltura)
	for t in ["PUESTO", "JUGADOR", "VICT.", "PART."]:
		rejilla.add_child(_texto(t, 16, AMARILLO))
	for e in salon.top(5):
		var yo: bool = e["nombre"] == usuario
		var col := Color(0.5, 1, 0.6) if yo else Color.WHITE
		for v in [str(e["puesto"]), e["nombre"], str(e["victorias"]), str(e["partidas"])]:
			rejilla.add_child(_texto(v, 18, col))
	if puesto > 5:
		caja.add_child(_texto("...  tú: #%d" % puesto, 18, Color(0.5, 1, 0.6)))

	var btn := EstiloUI.boton("Volver al menú", Color(0.8, 0.5, 0.1))
	btn.custom_minimum_size = Vector2(240, 54)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(func(): cerrar.emit())
	caja.add_child(btn)

	# Animaciones: entrada del titulo, puesto que "cuenta" y parpadeo del titulo
	titulo.pivot_offset = Vector2(260, 40)
	titulo.scale = Vector2(0.2, 0.2)
	titulo.modulate.a = 0.0
	var t := create_tween().set_parallel(true)
	t.tween_property(titulo, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(titulo, "modulate:a", 1.0, 0.3)
	if puesto > 0:
		var cuenta := create_tween()
		var inicio := maxi(puesto + 8, 10)
		cuenta.tween_method(func(v: float): lbl_puesto.text = "#%d" % int(round(v)), float(inicio), float(puesto), 1.2) \
				.set_delay(0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var parpadeo := create_tween().set_loops()
	parpadeo.tween_property(titulo, "modulate", Color(1, 1, 1, 0.65), 0.6).set_delay(1.5)
	parpadeo.tween_property(titulo, "modulate", Color(1, 1, 1, 1.0), 0.6)
