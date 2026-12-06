class_name VistaEstados
extends Control
## Dibuja el GrafoEstados (las fases de la ronda) con la fase actual iluminada.
## Cada flecha es una transicion permitida del grafo.

const POS := {
	GrafoEstados.Fase.REPARTO: Vector2(0.11, 0.30),
	GrafoEstados.Fase.TURNO: Vector2(0.38, 0.30),
	GrafoEstados.Fase.REVELACION: Vector2(0.64, 0.30),
	GrafoEstados.Fase.DISPARO: Vector2(0.89, 0.30),
	GrafoEstados.Fase.FIN: Vector2(0.89, 0.84),
}

var estados := GrafoEstados.new()
var fase_actual: int = GrafoEstados.Fase.REPARTO


func _init() -> void:
	custom_minimum_size = Vector2(290, 120)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func fijar_fase(f: int) -> void:
	fase_actual = f
	queue_redraw()


func _p(f: int) -> Vector2:
	return Vector2((POS[f] as Vector2).x * size.x, (POS[f] as Vector2).y * size.y)


func _draw() -> void:
	var fuente := Fuentes.negrita()
	var color_flecha := Color(0.75, 0.75, 0.8, 0.75)
	for f in GrafoEstados.Fase.values():
		for g in estados.siguientes(f):
			if g == f:                                               # TURNO -> TURNO: bucle
				var c := _p(f) + Vector2(0, -22)
				draw_arc(c, 11, 0.35, TAU - 0.35, 18, color_flecha, 2.0)
				_flecha(c + Vector2(9, 4), Vector2(0, 1), color_flecha)
			elif f == GrafoEstados.Fase.DISPARO and g == GrafoEstados.Fase.REPARTO:   # vuelve atras por debajo
				var a := _p(f) + Vector2(0, 18)
				var b := _p(g) + Vector2(0, 18)
				var ctrl := Vector2((a.x + b.x) * 0.5, size.y * 1.0)
				var pts := PackedVector2Array()
				for k in range(21):
					var t := float(k) / 20.0
					pts.append(a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t))
				draw_polyline(pts, color_flecha, 2.0)
				_flecha(b, (b - pts[pts.size() - 2]).normalized(), color_flecha)
			else:
				var d := (_p(g) - _p(f)).normalized()
				var a := _p(f) + d * 18.0
				var b := _p(g) - d * 18.0
				draw_line(a, b, color_flecha, 2.0)
				_flecha(b, d, color_flecha)
	for f in GrafoEstados.Fase.values():
		var activo: bool = f == fase_actual
		var centro := _p(f)
		draw_circle(centro, 15.0, Color(1, 0.82, 0.3) if activo else Color(0.18, 0.17, 0.22, 0.95))
		draw_arc(centro, 15.0, 0, TAU, 24, Color(1, 0.9, 0.6) if activo else Color(0.55, 0.55, 0.65), 2.0)
		var txt := GrafoEstados.nombre(f)
		var w := fuente.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(fuente, centro + Vector2(-w * 0.5, 31), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11,
				Color(1, 0.9, 0.55) if activo else Color(0.8, 0.8, 0.85))


func _flecha(punta: Vector2, dir: Vector2, c: Color) -> void:
	var n := Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([punta, punta - dir * 8.0 + n * 4.0, punta - dir * 8.0 - n * 4.0]), c)
