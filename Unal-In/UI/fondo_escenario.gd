class_name FondoEscenario
extends Control
## Fondo del ESCENARIO de la mesa (no el fieltro verde de la mesa). Se dibuja por
## codigo, sin imagenes: cada tema es una funcion que pinta degradados, luces y
## patrones. Los temas son 4 y se cambian con Config.tema_fondo.

enum Tema { CASINO, NOCHE, MADERA, NEON }

const NOMBRES := ["Salón de casino", "Noche azul", "Madera y alfombra", "Neón retro"]

var tema: int = Tema.CASINO : set = fijar_tema


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


## Cambia el tema del escenario (casino, noche azul, madera, neon).
func fijar_tema(t: int) -> void:
	tema = clampi(t, 0, NOMBRES.size() - 1)
	queue_redraw()


func _draw() -> void:
	match tema:
		Tema.CASINO: _casino()
		Tema.NOCHE: _noche()
		Tema.MADERA: _madera()
		Tema.NEON: _neon()


# --- utilidades -------------------------------------------------------------

## Degradado vertical hecho con franjas.
func _degradado_v(arriba: Color, abajo: Color, y0: float, y1: float, franjas: int = 48) -> void:
	var h := (y1 - y0) / franjas
	for i in range(franjas):
		var c := arriba.lerp(abajo, float(i) / (franjas - 1))
		draw_rect(Rect2(0, y0 + i * h, size.x, h + 1.0), c)


## Viñeta: oscurece los bordes con franjas cuya opacidad decae hacia dentro.
func _vineta(fuerza: float = 0.5) -> void:
	var grosor := size.x * 0.12
	for k in range(10):
		var f := float(k + 1) / 10.0 # 0.1 = lejos del borde, 1 = borde
		var a := fuerza * 0.07 * f * f
		var g := grosor * (1.0 - float(k) / 10.0)
		draw_rect(Rect2(0, 0, g, size.y), Color(0, 0, 0, a))
		draw_rect(Rect2(size.x - g, 0, g, size.y), Color(0, 0, 0, a))
		draw_rect(Rect2(0, 0, size.x, g * 0.6), Color(0, 0, 0, a))
		draw_rect(Rect2(0, size.y - g * 0.6, size.x, g * 0.6), Color(0, 0, 0, a))


## Foco de luz: elipse con halo suave.
func _halo(c: Vector2, r: Vector2, col: Color, capas: int = 14) -> void:
	for k in range(capas):
		var t := float(k) / (capas - 1)
		var esc := lerpf(1.0, 0.1, t)
		var pts := PackedVector2Array()
		for i in range(40):
			var a := TAU * i / 40.0
			pts.append(c + Vector2(cos(a) * r.x * esc, sin(a) * r.y * esc))
		draw_colored_polygon(pts, Color(col.r, col.g, col.b, col.a / capas * 1.6))


func _circulo(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c, r, col)


# --- 1. Salón de casino -----------------------------------------------------
func _casino() -> void:
	var w := size.x
	var h := size.y
	var pared := h * 0.58
	_degradado_v(Color(0.20, 0.03, 0.06), Color(0.34, 0.06, 0.10), 0, pared)
	# Papel pintado: rombos dorados tenues
	var paso := 56.0
	for y in range(0, int(pared / paso) + 1):
		for x in range(-1, int(w / paso) + 2):
			var c := Vector2(x * paso + (paso / 2.0 if y % 2 else 0.0), y * paso * 0.9 + 20)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -10), c + Vector2(7, 0), c + Vector2(0, 10), c + Vector2(-7, 0)]), Color(0.85, 0.65, 0.25, 0.07))
	# Moldura dorada entre pared y suelo
	draw_rect(Rect2(0, pared - 6, w, 10), Color(0.62, 0.45, 0.14))
	draw_rect(Rect2(0, pared - 6, w, 3), Color(0.95, 0.8, 0.4))
	# Suelo: alfombra granate con cuadros oscuros
	_degradado_v(Color(0.16, 0.03, 0.05), Color(0.08, 0.01, 0.03), pared + 4, h)
	for i in range(0, 12):
		var y := pared + 4 + pow(float(i) / 12.0, 1.6) * (h - pared)
		draw_line(Vector2(0, y), Vector2(w, y), Color(0.9, 0.7, 0.3, 0.05), 1.0)
	# Cortinas a los lados
	for lado in [0, 1]:
		var ancho := w * 0.085
		var x0 := 0.0 if lado == 0 else w - ancho
		for i in range(10):
			var f := float(i) / 9.0
			var tono := 0.5 + 0.5 * sin(f * TAU * 2.0)
			var col := Color(0.35 + 0.25 * tono, 0.02, 0.05 + 0.04 * tono)
			draw_rect(Rect2(x0 + ancho * f, 0, ancho / 10.0 + 1.0, pared + 6), col)
		draw_rect(Rect2(x0, 0, ancho, 14), Color(0.62, 0.45, 0.14))
	# Cenefa de bombillas arriba
	for i in range(int(w / 38.0) + 1):
		var p := Vector2(i * 38.0 + 10.0, 8)
		_halo(p, Vector2(12, 12), Color(1.0, 0.85, 0.4, 0.5), 5)
		draw_circle(p, 3.0, Color(1.0, 0.95, 0.7))
	# Foco cenital sobre la mesa
	_halo(Vector2(w / 2.0, h * 0.5), Vector2(w * 0.42, h * 0.38), Color(1.0, 0.8, 0.45, 0.5))
	_vineta(0.9)


# --- 2. Noche azul con luces desenfocadas -----------------------------------
func _noche() -> void:
	var w := size.x
	var h := size.y
	_degradado_v(Color(0.02, 0.04, 0.14), Color(0.07, 0.16, 0.34), 0, h)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# Bokeh: circulos de luz de distintos tamaños y colores
	var paleta := [Color(0.3, 0.6, 1.0), Color(0.9, 0.7, 0.3), Color(0.6, 0.4, 1.0), Color(0.3, 0.9, 0.9)]
	for i in range(46):
		var c := Vector2(rng.randf() * w, rng.randf() * h * 0.75)
		var r := rng.randf_range(10.0, 46.0)
		var col: Color = paleta[rng.randi() % paleta.size()]
		draw_circle(c, r, Color(col.r, col.g, col.b, 0.07))
		draw_arc(c, r, 0, TAU, 32, Color(col.r, col.g, col.b, 0.16), 1.5, true)
	# Estrellitas
	for i in range(70):
		draw_circle(Vector2(rng.randf() * w, rng.randf() * h * 0.5), rng.randf_range(0.6, 1.6), Color(1, 1, 1, rng.randf_range(0.3, 0.9)))
	# Luz azulada que sube desde el suelo
	_halo(Vector2(w / 2.0, h * 0.62), Vector2(w * 0.55, h * 0.45), Color(0.3, 0.55, 1.0, 0.35))
	_vineta(0.8)


# --- 3. Madera y alfombra ---------------------------------------------------
func _madera() -> void:
	var w := size.x
	var h := size.y
	var pared := h * 0.5
	# Paneles de madera verticales en la pared
	var ancho := 70.0
	for i in range(int(w / ancho) + 1):
		var tono := 0.5 + 0.5 * sin(i * 2.399)
		var col := Color(0.26 + 0.07 * tono, 0.15 + 0.04 * tono, 0.07)
		draw_rect(Rect2(i * ancho, 0, ancho, pared), col)
		draw_rect(Rect2(i * ancho, 0, 3, pared), Color(0, 0, 0, 0.35))
		draw_rect(Rect2(i * ancho + 3, 0, 2, pared), Color(1, 0.8, 0.5, 0.08))
		# Vetas
		for k in range(3):
			var x := i * ancho + 14 + k * 20 + tono * 6
			draw_line(Vector2(x, 0), Vector2(x + 4, pared), Color(0, 0, 0, 0.10), 1.0)
	_degradado_v(Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.45), 0, pared, 24)
	# Zocalo
	draw_rect(Rect2(0, pared - 8, w, 14), Color(0.18, 0.09, 0.04))
	draw_rect(Rect2(0, pared - 8, w, 3), Color(0.5, 0.32, 0.15))
	# Alfombra de rombos (perspectiva simple: filas mas grandes abajo)
	draw_rect(Rect2(0, pared + 6, w, h - pared), Color(0.10, 0.20, 0.16))
	var y := pared + 6
	var alto := 22.0
	var fila := 0
	while y < h:
		var lado := alto * 2.0
		for x in range(-2, int(w / lado) + 3):
			var cx := x * lado + (lado / 2.0 if fila % 2 else 0.0)
			var c := Vector2(cx, y + alto / 2.0)
			var col := Color(0.55, 0.42, 0.18, 0.28) if (x + fila) % 2 == 0 else Color(0.05, 0.12, 0.09, 0.35)
			draw_colored_polygon(PackedVector2Array([c + Vector2(0, -alto / 2.0), c + Vector2(lado / 2.0, 0), c + Vector2(0, alto / 2.0), c + Vector2(-lado / 2.0, 0)]), col)
		y += alto / 2.0
		alto *= 1.045
		fila += 1
	# Lampara colgante con luz calida
	_halo(Vector2(w / 2.0, h * 0.5), Vector2(w * 0.4, h * 0.4), Color(1.0, 0.75, 0.35, 0.45))
	_vineta(0.8)


# --- 4. Neón retro ----------------------------------------------------------
func _neon() -> void:
	var w := size.x
	var h := size.y
	var horizonte := h * 0.5
	_degradado_v(Color(0.05, 0.0, 0.16), Color(0.32, 0.04, 0.34), 0, horizonte)
	_degradado_v(Color(0.07, 0.0, 0.16), Color(0.02, 0.0, 0.07), horizonte, h)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in range(80):
		draw_circle(Vector2(rng.randf() * w, rng.randf() * horizonte * 0.9), rng.randf_range(0.6, 1.8), Color(1, 1, 1, rng.randf_range(0.3, 0.95)))
	# Sol retro con franjas
	var sol := Vector2(w / 2.0, horizonte - 20)
	_halo(sol, Vector2(220, 150), Color(1.0, 0.3, 0.6, 0.55))
	draw_circle(sol, 90.0, Color(1.0, 0.45, 0.3))
	draw_circle(sol + Vector2(0, -12), 78.0, Color(1.0, 0.7, 0.35, 0.55))
	for i in range(5):
		draw_rect(Rect2(sol.x - 95, sol.y + 8 + i * 15, 190, 2.0 + i * 1.6), Color(0.2, 0.0, 0.25))
	draw_rect(Rect2(0, horizonte, w, h), Color(0.06, 0.0, 0.14)) # tapa la mitad inferior del sol
	_degradado_v(Color(0.12, 0.0, 0.2), Color(0.02, 0.0, 0.07), horizonte, h)
	# Rejilla en perspectiva
	var neon := Color(0.2, 0.9, 1.0)
	for i in range(-14, 15):
		draw_line(Vector2(w / 2.0 + i * 18.0, horizonte), Vector2(w / 2.0 + i * w * 0.14, h), Color(neon.r, neon.g, neon.b, 0.4), 1.5, true)
	for i in range(12):
		var t := pow(float(i) / 11.0, 2.0)
		var y := horizonte + t * (h - horizonte)
		draw_line(Vector2(0, y), Vector2(w, y), Color(1.0, 0.3, 0.8, 0.45), 1.5, true)
	draw_line(Vector2(0, horizonte), Vector2(w, horizonte), Color(1.0, 0.4, 0.9), 2.5, true)
	_vineta(0.6)
