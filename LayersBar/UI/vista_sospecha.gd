class_name VistaSospecha
extends Control
## Dibuja el GrafoSospecha: cada jugador vivo es un nodo y cada flecha a -> b es
## cuanto desconfia `a` de `b` (mas gruesa y roja = mas desconfianza). Es la
## "memoria" con la que deciden los bots.

const UMBRAL := 0.4          # solo se dibujan las sospechas altas, para que se lea

var partida: PartidaLiar


func _init() -> void:
	custom_minimum_size = Vector2(250, 250)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func refrescar(p: PartidaLiar) -> void:
	partida = p
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.07, 0.72))
	if partida == null:
		return
	var vivos: Array = partida.vivos()
	var n := vivos.size()
	if n == 0:
		return
	var centro := size * 0.5
	var radio := minf(size.x, size.y) * 0.5 - 34.0
	var pos := {}
	for k in range(n):
		var ang := -PI / 2.0 + TAU * float(k) / float(n)
		pos[(vivos[k] as JugadorLiar).id] = centro + Vector2(cos(ang), sin(ang)) * radio
	for a in vivos:
		for b in vivos:
			if a == b:
				continue
			var w: float = partida.sospecha.directa(a.id, b.id)
			if w < UMBRAL:
				continue
			var pa: Vector2 = pos[a.id]
			var pb: Vector2 = pos[b.id]
			var d := (pb - pa).normalized()
			var lado := Vector2(-d.y, d.x) * 5.0                    # separa a->b de b->a
			var c := Color(1.0, 0.85, 0.3).lerp(Color(0.95, 0.2, 0.2), (w - UMBRAL) / (1.0 - UMBRAL))
			c.a = 0.85
			var ini := pa + d * 17.0 + lado
			var fin := pb - d * 19.0 + lado
			draw_line(ini, fin, c, 1.0 + 3.5 * w)
			var nrm := Vector2(-d.y, d.x)
			draw_colored_polygon(PackedVector2Array([fin + d * 7.0, fin + nrm * 4.0, fin - nrm * 4.0]), c)
	var fuente := Fuentes.negrita()
	for j in vivos:
		var p: Vector2 = pos[j.id]
		draw_circle(p, 15.0, Config.COLORES_PERSONAJES[j.personaje % Config.COLORES_PERSONAJES.size()])
		draw_arc(p, 15.0, 0, TAU, 20, Color(0.1, 0.1, 0.12), 2.0)
		var txt: String = j.nombre.substr(0, 6)
		var w := fuente.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(fuente, p + Vector2(-w * 0.5, 29), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(0.95, 0.95, 0.95))
	draw_string(fuente, Vector2(8, 16), "Sospechas", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1, 0.85, 0.3))
