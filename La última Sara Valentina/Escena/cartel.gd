class_name Cartel
extends Node3D
## Cartel con letras divertidas puestas UNA POR UNA sobre una tabla curvada.
## Se dibuja en el plano XY mirando a +Z; quien lo use lo gira/pone en la pared.
##
##   caida   > 0  la tabla cuelga como guirnalda (centro mas bajo que los extremos)
##   caida   < 0  la tabla se arquea hacia arriba
##   caida   = 0  recta
##   Con `inclinacion` (grados) todo el cartel se gira: un cartel "caido" de un lado.
## Las letras siguen la tangente de la curva y se escalan para llenar el ancho.

const TAM_FUENTE := 64


static func crear(texto: String, fuente: Font, ancho: float, alto: float, caida: float,
		inclinacion: float, c_tabla: Color, c_texto: Color, c_borde: Color = Color("2a1d14"),
		cuerdas: bool = false) -> Cartel:
	var cartel := Cartel.new()
	cartel.rotation_degrees.z = inclinacion
	# --- tabla: tramos de caja que siguen la curva ---
	var n := 20
	var mat_tabla := Personaje._mat(c_tabla, 0.85)
	var mat_borde := Personaje._mat(c_borde, 0.9)
	for i in range(n):
		var x0 := -ancho / 2.0 + ancho * float(i) / n
		var x1 := -ancho / 2.0 + ancho * float(i + 1) / n
		var p0 := Vector2(x0, _y(x0, ancho, caida))
		var p1 := Vector2(x1, _y(x1, ancho, caida))
		var mid := (p0 + p1) / 2.0
		var largo := p0.distance_to(p1) + 0.004
		var ang := atan2(p1.y - p0.y, p1.x - p0.x)
		for datos in [[alto + 0.07, 0.03, -0.012, mat_borde], [alto, 0.03, 0.005, mat_tabla]]:
			var mi := MeshInstance3D.new()
			mi.mesh = Personaje.caja(largo, datos[0], datos[1])
			mi.material_override = datos[3]
			mi.position = Vector3(mid.x, mid.y, datos[2])
			mi.rotation.z = ang
			cartel.add_child(mi)
	# --- cuerdas de las que cuelga (solo en pancartas) ---
	if cuerdas:
		for lado in [-1, 1]:
			var y0 := _y(lado * ancho / 2.0, ancho, caida)
			var cu := MeshInstance3D.new()
			cu.mesh = Personaje.caja(0.012, 0.5, 0.012)
			cu.material_override = Personaje._mat(Color("c9b98a"), 0.9)
			cu.position = Vector3(lado * ancho / 2.0, y0 + alto / 2.0 + 0.25, 0.0)
			cartel.add_child(cu)
	# --- letras ---
	var total := 0.0
	var anchos: Array = []
	for ch in texto:
		var w := fuente.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, TAM_FUENTE).x
		anchos.append(w)
		total += w
	var px := ancho * 0.9 / maxf(total, 1.0)
	px = minf(px, alto * 0.8 / float(TAM_FUENTE))      # que quepan a lo alto
	var x := -total * px / 2.0
	for i in range(texto.length()):
		var w: float = anchos[i] * px
		var xc := x + w / 2.0
		x += w
		if texto[i] == " ":
			continue
		var l := Label3D.new()
		l.text = texto[i]
		l.font = fuente
		l.font_size = TAM_FUENTE
		l.pixel_size = px
		l.modulate = c_texto
		l.outline_size = 6
		l.outline_modulate = c_borde
		var yc := _y(xc, ancho, caida)
		l.position = Vector3(xc, yc, 0.03)
		l.rotation.z = atan(_dy(xc, ancho, caida))
		cartel.add_child(l)
	return cartel


static func _y(x: float, ancho: float, caida: float) -> float:
	var u := 2.0 * x / ancho
	return -caida * (1.0 - u * u)


static func _dy(x: float, ancho: float, caida: float) -> float:
	return caida * 8.0 * x / (ancho * ancho)
