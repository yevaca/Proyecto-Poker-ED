extends Control
## Pantalla del Salon de la Fama: muestra el top 10 y el puesto del usuario (datos del arbol AVL).
## Salon de la Fama: top 10 del AVL y puesto del jugador.

func _ready() -> void:
	EstiloUI.fondo(self)
	var salon := SalonFama.new(Config.ruta_perfiles)
	var caja := EstiloUI.tarjeta_central(self, 520)
	caja.add_child(EstiloUI.titulo("🏆 Salón de la Fama", 32))

	var rejilla := GridContainer.new()
	rejilla.columns = 4
	rejilla.add_theme_constant_override("h_separation", 24)
	caja.add_child(rejilla)
	for t in ["Puesto", "Jugador", "Victorias", "Partidas"]:
		var l := Label.new()
		l.text = t
		l.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
		rejilla.add_child(l)
	var top := salon.top(10)
	for e in top:
		for v in [str(e["puesto"]), e["nombre"], str(e["victorias"]), str(e["partidas"])]:
			var l := Label.new()
			l.text = v
			rejilla.add_child(l)
	if top.is_empty():
		var vacio := Label.new()
		vacio.text = "Aún no hay partidas clasificatorias."
		caja.add_child(vacio)

	if Config.usuario != "":
		var p := salon.puesto(Config.usuario)
		var mio := Label.new()
		mio.text = "Tu puesto (%s): %s" % [Config.usuario, ("#%d" % p) if p > 0 else "sin clasificar"]
		mio.add_theme_color_override("font_color", Color(0.6, 1, 0.6))
		caja.add_child(mio)

	var volver := EstiloUI.boton("Volver", Color(0.3, 0.3, 0.3))
	volver.pressed.connect(func(): get_tree().change_scene_to_file("res://UI/menu_modos.tscn"))
	caja.add_child(volver)
