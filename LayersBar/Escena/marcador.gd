class_name Marcador
extends Node3D
## Informacion de un jugador flotando sobre su cabeza, medio difuminada y siempre de
## frente a la camara: arriba el nombre, debajo la ruleta rusa (6 camaras) y el numero
## de veces que ha disparado. Las camaras ya disparadas se ven vacias; las que aun
## tienen su turno por delante, doradas.

const TEX := 192
static var _cache: Dictionary = {}          # disparos -> ImageTexture de la ruleta

var _nombre: Label3D
var _ruleta: Sprite3D
var _disparos: Label3D
var _turno := false
var _base := Color.WHITE


func _init(nombre: String = "", color: Color = Color.WHITE) -> void:
	_base = color
	_nombre = Label3D.new()
	_nombre.text = nombre
	_nombre.font = load("res://fuentes/carteles/bangers.woff2")
	_nombre.font_size = 64
	_nombre.pixel_size = 0.0052
	_nombre.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_nombre.no_depth_test = true
	_nombre.render_priority = 5
	_nombre.outline_size = 14
	_nombre.outline_modulate = Color(0.04, 0.03, 0.06, 0.85)
	_nombre.modulate = Color(1, 1, 1, 0.86)
	_nombre.position = Vector3(0, 0.56, 0)
	add_child(_nombre)
	_ruleta = Sprite3D.new()
	_ruleta.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_ruleta.pixel_size = 0.0024
	_ruleta.no_depth_test = true
	_ruleta.render_priority = 4
	_ruleta.modulate = Color(1, 1, 1, 0.82)
	_ruleta.position = Vector3(0, 0.22, 0)
	add_child(_ruleta)
	_disparos = Label3D.new()
	_disparos.font = _nombre.font
	_disparos.font_size = 44
	_disparos.pixel_size = 0.0045
	_disparos.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_disparos.no_depth_test = true
	_disparos.render_priority = 5
	_disparos.outline_size = 10
	_disparos.outline_modulate = Color(0.04, 0.03, 0.06, 0.85)
	_disparos.position = Vector3(0, -0.12, 0)
	add_child(_disparos)
	fijar_disparos(0)
	resaltar(false)


func fijar_disparos(n: int) -> void:
	_ruleta.texture = _textura(n)
	_disparos.text = "disparos: %d" % n
	_disparos.modulate = Color(1, 0.55, 0.45, 0.9) if n > 0 else Color(0.9, 0.9, 0.95, 0.8)


## El jugador con el turno se ve mas grande y con el nombre dorado.
func resaltar(si: bool) -> void:
	_turno = si
	_nombre.modulate = Color(1, 0.88, 0.3, 1.0) if si else Color(1, 1, 1, 0.86)


## Compensa la perspectiva: los marcadores lejanos no se vuelven ilegibles ni los
## cercanos gigantes. El del turno se ve un poco mas grande.
func ajustar(distancia: float) -> void:
	scale = Vector3.ONE * clampf(distancia / 7.5, 0.6, 1.1) * (1.2 if _turno else 1.0) * 1.15


## Ruleta: disco de acero con 6 camaras; `disparos` de ellas ya estan vacias.
static func _textura(disparos: int) -> ImageTexture:
	if _cache.has(disparos):
		return _cache[disparos]
	var img := Image.create(TEX, TEX, false, Image.FORMAT_RGBA8)
	var c := Vector2(TEX, TEX) / 2.0
	var r := TEX / 2.0 - 3.0
	for y in TEX:
		for x in TEX:
			var p := Vector2(x + 0.5, y + 0.5) - c
			var d := p.length()
			var col := Color(0, 0, 0, 0)
			var borde := clampf(r - d, 0.0, 1.5) / 1.5                    # borde suave (difuminado)
			if d <= r + 1.0:
				col = Color(0.16, 0.17, 0.2, 0.78 * borde)
				if d > r - 8.0:
					col = Color(0.85, 0.7, 0.3, 0.95 * borde)
				if d < 18.0:
					col = Color(0.85, 0.7, 0.3, 0.95)
			img.set_pixel(x, y, col)
	for k in 6:
		var ang := -PI / 2.0 + k * TAU / 6.0
		var q := c + Vector2(cos(ang), sin(ang)) * r * 0.58
		var vacia := k < disparos
		for y in range(int(q.y) - 26, int(q.y) + 27):
			for x in range(int(q.x) - 26, int(q.x) + 27):
				var d := Vector2(x + 0.5, y + 0.5).distance_to(q)
				if d > 24.0:
					continue
				var col: Color
				if vacia:
					col = Color(0.03, 0.03, 0.04, 0.95) if d < 20.0 else Color(0.5, 0.4, 0.2, 0.9)
				else:
					col = Color(1.0, 0.82, 0.25, 1.0) if d < 20.0 else Color(0.6, 0.42, 0.1, 1.0)
					if d < 8.0:
						col = Color(1.0, 0.95, 0.65, 1.0)
				img.set_pixel(x, y, col)
	var t := ImageTexture.create_from_image(img)
	_cache[disparos] = t
	return t
