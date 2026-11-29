class_name MesaElipse
extends Control
## Elipse de la mesa: calcula las posiciones de los jugadores a su alrededor.
## Mesa dibujada como una elipse achatada (falsa perspectiva): sombra, borde de
## madera y fieltro con un degradado radial hecho con elipses concentricas.

var centro := Vector2(576, 250)
var radios := Vector2(430, 150)


## Fija el tamano y el centro de la elipse de la mesa.
func fijar(c: Vector2, r: Vector2) -> void:
	centro = c
	radios = r
	queue_redraw()


func _elipse(c: Vector2, r: Vector2, pasos: int = 72) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(pasos):
		var a := TAU * i / pasos
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return pts


func _draw() -> void:
	# Sombra proyectada en el "suelo"
	for k in range(6):
		draw_colored_polygon(_elipse(centro + Vector2(0, 26), radios + Vector2(30 - k * 4, 22 - k * 3)), Color(0, 0, 0, 0.08))
	# Borde de madera con una linea mas clara arriba (volumen)
	draw_colored_polygon(_elipse(centro, radios + Vector2(26, 22)), Color(0.25, 0.13, 0.05))
	draw_colored_polygon(_elipse(centro - Vector2(0, 2), radios + Vector2(22, 18)), Color(0.4, 0.23, 0.1))
	# Fieltro con degradado radial: del centro (claro) al borde (oscuro)
	var pasos := 14
	for k in range(pasos):
		var t := float(k) / float(pasos - 1) # 0 = borde, 1 = centro
		var esc := lerpf(1.0, 0.25, t)
		var col := Color(0.05, 0.27, 0.16).lerp(Color(0.12, 0.5, 0.3), t)
		draw_colored_polygon(_elipse(centro, radios * esc), col)
	# Linea decorativa interior
	var linea := _elipse(centro, radios * 0.86)
	linea.append(linea[0])
	draw_polyline(linea, Color(1, 1, 1, 0.12), 2.0)
