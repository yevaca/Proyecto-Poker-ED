class_name AvatarUI
extends Control
## Silueta grande de una persona (cabeza, torso, brazos y cara) dibujada por
## codigo, con brillo para dar volumen. Cada jugador recibe un color AL AZAR
## (no depende del estilo de juego, para no delatar sus jugadas).
##
## Animaciones divertidas, una por accion:
##   retirarse -> se desploma, suspira (humo) y agita una bandera blanca
##   igualar   -> sonrie, saluda con la mano y rebota
##   subir     -> se agacha, salta girando con los brazos arriba y suelta estrellas
##   all-in    -> se infla, tiembla con cara de sorpresa, aura de fuego y chispas
##   su turno  -> respira   |   ganador -> baila y lanza estrellas
##
## Las animaciones se pueden empezar "a mitad" (`transcurrido`) porque la mesa
## vuelve a crear los asientos despues de cada cambio y el avatar nuevo debe
## continuar donde iba el anterior.

enum Estado { NORMAL, RETIRADO, ELIMINADO }
enum Cara { NORMAL, FELIZ, SORPRESA, TRISTE }

## Accesorios (pocos y normales).
enum Gafas { NINGUNA, GAFAS }
enum Vello { NINGUNO, BIGOTE }
enum Prenda { NINGUNA, CORBATA }

## Tonos naturales: la piel, el pelo y los ojos NO dependen del color del jugador
## (ese color es solo de la ropa), para que se vean como personas y no como siluetas.
const PIELES := [
	Color(0.98, 0.80, 0.68), Color(0.93, 0.72, 0.55), Color(0.82, 0.60, 0.42),
	Color(0.68, 0.47, 0.32), Color(0.52, 0.35, 0.24), Color(0.38, 0.25, 0.17),
]
const PELOS := [
	Color(0.10, 0.08, 0.07), Color(0.28, 0.17, 0.10), Color(0.50, 0.32, 0.15),
	Color(0.85, 0.68, 0.35), Color(0.65, 0.25, 0.12), Color(0.72, 0.72, 0.75),
]
const OJOS := [Color(0.25, 0.15, 0.08), Color(0.20, 0.40, 0.62), Color(0.25, 0.50, 0.30), Color(0.45, 0.35, 0.15)]

## Colores vivos y distintos entre si para repartir entre los jugadores.
const PALETA := [
	Color(0.90, 0.25, 0.25), Color(0.95, 0.60, 0.15), Color(0.95, 0.85, 0.20),
	Color(0.50, 0.82, 0.30), Color(0.20, 0.75, 0.75), Color(0.25, 0.50, 0.90),
	Color(0.55, 0.35, 0.85), Color(0.95, 0.45, 0.70), Color(0.72, 0.52, 0.32),
	Color(0.88, 0.88, 0.92),
]

var color := Color(0.9, 0.72, 0.2)
var peinado := 0            # 0 calvo, 1 corto, 4 mono, 5 largo, 6 afro, 7 tupe, 8 afro corto, 9 trenzas
var complexion := 0         # 0 normal, 1 robusto, 2 delgado
var gafas: int = Gafas.NINGUNA
var vello: int = Vello.NINGUNO
var prenda: int = Prenda.NINGUNA
var mujer := false
var piel_i := 0             # indice en PIELES
var pelo_i := 0             # indice en PELOS
var ojos_i := 0             # indice en OJOS
var es_dealer := false
var estado: int = Estado.NORMAL:
	set(v):
		estado = v
		_aplicar_estado()

# Propiedades animables (cada cambio redibuja)
var desp_y := 0.0: set = _set_desp_y
var desp_x := 0.0: set = _set_desp_x
var esc_x := 1.0: set = _set_esc_x
var esc_y := 1.0: set = _set_esc_y
var rot := 0.0: set = _set_rot
var brazo_i := 0.0: set = _set_brazo_i   # 0 = abajo, PI = arriba
var brazo_d := 0.0: set = _set_brazo_d
var ondeo := 0.0: set = _set_ondeo       # angulo de la bandera
var factor_retirado := 0.0: set = _set_factor
var cara: int = Cara.NORMAL: set = _set_cara
var bandera := false: set = _set_bandera
var aura := Color(1, 1, 1, 0)

var _tween: Tween = null
var _tween2: Tween = null
var _particulas: Array = []


func _set_desp_y(v: float) -> void: desp_y = v; queue_redraw()
func _set_desp_x(v: float) -> void: desp_x = v; queue_redraw()
func _set_esc_x(v: float) -> void: esc_x = v; queue_redraw()
func _set_esc_y(v: float) -> void: esc_y = v; queue_redraw()
func _set_rot(v: float) -> void: rot = v; queue_redraw()
func _set_brazo_i(v: float) -> void: brazo_i = v; queue_redraw()
func _set_brazo_d(v: float) -> void: brazo_d = v; queue_redraw()
func _set_ondeo(v: float) -> void: ondeo = v; queue_redraw()
func _set_factor(v: float) -> void: factor_retirado = v; queue_redraw()
func _set_cara(v: int) -> void: cara = v; queue_redraw()
func _set_bandera(v: bool) -> void: bandera = v; queue_redraw()


## Crea el dibujo de un personaje con su color de traje y su alto.
static func crear(_nombre: String, c: Color, alto: float, _bot: bool = false) -> AvatarUI:
	var a := AvatarUI.new()
	a.color = c
	a.custom_minimum_size = Vector2(alto * 0.8, alto)
	a.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	a.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return a


## `n` colores distintos tomados al azar de la paleta.
static func colores_aleatorios(n: int, rng: RandomNumberGenerator = null) -> Array:
	var lista: Array = PALETA.duplicate()
	if rng == null:
		lista.shuffle()
	else:
		for i in range(lista.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t = lista[i]
			lista[i] = lista[j]
			lista[j] = t
	return lista.slice(0, mini(n, lista.size()))


## Los 9 personajes de la mesa (como maximo juegan 9): cada uno tiene un aspecto
## FIJO y sencillo. A cada jugador le toca uno distinto, al azar y sin relacion con
## el estilo de juego del bot, para que su aspecto no delate sus jugadas.
## peinado: 0 calvo, 1 corto, 4 mono, 5 largo, 6 afro, 7 tupe, 8 afro corto, 9 trenzas
## complexion: 0 normal, 1 robusto, 2 delgado
## traje: color FIJO de la chaqueta (1 azul, 2 rojo, 3 verde, 4 morado, 5 cafe,
## 6 naranja, 7 turquesa, 8 rosa, 9 gris carbon)
const PERSONAJES := [
	{"nombre": "Chico", "piel": 1, "pelo_tono": 1, "ojos": 0, "peinado": 1, "gafas": 0, "vello": 0, "prenda": 0, "complexion": 0, "traje": Color(0.25, 0.50, 0.90), "mujer": false},
	{"nombre": "Chica de pelo largo", "piel": 0, "pelo_tono": 3, "ojos": 1, "peinado": 5, "gafas": 0, "vello": 0, "prenda": 0, "complexion": 2, "traje": Color(0.85, 0.22, 0.22), "mujer": true},
	{"nombre": "Hombre con afro corto", "piel": 2, "pelo_tono": 0, "ojos": 0, "peinado": 8, "gafas": 0, "vello": 0, "prenda": 1, "complexion": 0, "traje": Color(0.30, 0.70, 0.30), "mujer": false},
	{"nombre": "Senora", "piel": 0, "pelo_tono": 5, "ojos": 2, "peinado": 4, "gafas": 1, "vello": 0, "prenda": 0, "complexion": 2, "traje": Color(0.55, 0.35, 0.85), "mujer": true},
	{"nombre": "Abuelo", "piel": 1, "pelo_tono": 5, "ojos": 3, "peinado": 0, "gafas": 1, "vello": 1, "prenda": 1, "complexion": 1, "traje": Color(0.60, 0.42, 0.26), "mujer": false},
	{"nombre": "Hombre moreno calvo", "piel": 3, "pelo_tono": 0, "ojos": 0, "peinado": 0, "gafas": 0, "vello": 0, "prenda": 0, "complexion": 0, "traje": Color(0.95, 0.60, 0.15), "mujer": false},
	{"nombre": "Chica con afro", "piel": 4, "pelo_tono": 0, "ojos": 0, "peinado": 6, "gafas": 0, "vello": 0, "prenda": 0, "complexion": 2, "traje": Color(0.20, 0.70, 0.72), "mujer": true},
	{"nombre": "Chica con trenzas", "piel": 0, "pelo_tono": 4, "ojos": 2, "peinado": 9, "gafas": 1, "vello": 0, "prenda": 0, "complexion": 2, "traje": Color(0.95, 0.45, 0.70), "mujer": true},
	{"nombre": "Hombre elegante", "piel": 5, "pelo_tono": 0, "ojos": 0, "peinado": 7, "gafas": 0, "vello": 0, "prenda": 1, "complexion": 0, "traje": Color(0.30, 0.32, 0.38), "mujer": false},
]


## `n` personajes distintos, en orden al azar.
static func personajes_aleatorios(n: int, rng: RandomNumberGenerator = null) -> Array:
	var lista: Array = PERSONAJES.duplicate()
	if rng == null:
		lista.shuffle()
	else:
		for i in range(lista.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t = lista[i]
			lista[i] = lista[j]
			lista[j] = t
	return lista.slice(0, mini(n, lista.size()))


## `n` indices distintos (de PERSONAJES) al azar.
static func indices_aleatorios(n: int, rng: RandomNumberGenerator = null) -> Array:
	var lista: Array = range(PERSONAJES.size())
	if rng == null:
		lista.shuffle()
	else:
		for i in range(lista.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var t = lista[i]
			lista[i] = lista[j]
			lista[j] = t
	return lista.slice(0, mini(n, lista.size()))


## Siguiente personaje en la direccion `dir` (+1 / -1) que no este en `usados`.
## Si todos estan usados devuelve `actual`.
static func siguiente_libre(actual: int, dir: int, usados: Array) -> int:
	var n: int = PERSONAJES.size()
	for paso in range(1, n + 1):
		var c: int = posmod(actual + dir * paso, n)
		if not usados.has(c):
			return c
	return actual


## Aplica un personaje (peinado, piel, traje fijo) al dibujo.
func aplicar_aspecto(d: Dictionary) -> void:
	complexion = clampi(int(d.get("complexion", 0)), 0, 2)
	peinado = int(d.get("peinado", 0))
	gafas = int(d.get("gafas", 0))
	vello = int(d.get("vello", 0))
	prenda = int(d.get("prenda", 0))
	mujer = bool(d.get("mujer", false))
	if d.has("traje"):
		color = d["traje"] # cada personaje tiene SIEMPRE el mismo color de traje
	piel_i = clampi(int(d.get("piel", 0)), 0, PIELES.size() - 1)
	pelo_i = clampi(int(d.get("pelo_tono", 0)), 0, PELOS.size() - 1)
	ojos_i = clampi(int(d.get("ojos", 0)), 0, OJOS.size() - 1)
	queue_redraw()


func _k_torso() -> float:
	var k: float = [1.0, 1.14, 0.9][complexion]
	return k * (0.93 if mujer else 1.0) # hombros algo mas estrechos


func _k_cabeza() -> float:
	return [1.0, 1.05, 0.95][complexion] * (0.96 if mujer else 1.0)


## El afro es voluminoso: se encoge un poco la figura para que no tape el cuadro.
func _k_alto() -> float:
	return 0.92 if peinado == 6 else 1.0


func _ready() -> void:
	_aplicar_estado()


## Pose permanente segun el estado (se dibuja al crear el avatar).
func _aplicar_estado() -> void:
	match estado:
		Estado.RETIRADO:
			factor_retirado = 1.0
			cara = Cara.TRISTE
			bandera = true
			brazo_d = 2.7
			ondeo = 0.15
		Estado.ELIMINADO:
			factor_retirado = 1.0
			cara = Cara.TRISTE
			bandera = false
		_:
			cara = Cara.NORMAL
	queue_redraw()


# ---------------------------------------------------------------------------
#  Dibujo
# ---------------------------------------------------------------------------
func _draw() -> void:
	var w := size.x
	var h := size.y
	var f := 1.0 if estado != Estado.NORMAL else factor_retirado
	var sy := esc_y * lerpf(1.0, 0.84, f)
	var giro := rot + 0.16 * f
	var pies := Vector2(w / 2.0 + desp_x, h - 4.0)
	var gris := Color(0.5, 0.5, 0.52)
	var ropa := color.lerp(Color(0.2, 0.2, 0.25), 0.12).lerp(gris, 0.6 * f)
	var piel: Color = (PIELES[piel_i] as Color).lerp(gris, 0.35 * f)
	var pelo: Color = (PELOS[pelo_i] as Color).lerp(gris, 0.3 * f)

	# Sombra en el suelo (no se mueve con el salto)
	draw_set_transform(Vector2(w / 2.0, h - 4.0), 0.0, Vector2.ONE)
	var s := clampf(1.0 + desp_y / (h * 1.2), 0.5, 1.0)
	_elipse(Vector2.ZERO, Vector2(w * 0.38 * s, 4.0 * s), Color(0, 0, 0, 0.3))

	draw_set_transform(pies + Vector2(0, desp_y + 6.0 * f), giro, Vector2(esc_x, sy) * _k_alto())

	# Aura suave (subir / all-in)
	if aura.a > 0.01:
		for k in range(3):
			draw_circle(Vector2(0, -h * 0.5), h * (0.66 - 0.12 * k), Color(aura.r, aura.g, aura.b, aura.a * 0.4))

	var ancho := h * 0.62 * _k_torso() # cuerpo estrecho: caben mas siluetas y mas grandes
	var tope := -h * 0.5
	var rs := ancho * 0.3
	var mx := ancho / 2.0
	var r := h * 0.18 * _k_cabeza()
	var c_cabeza := Vector2(0, tope - r * 0.95 - h * 0.03)
	var borde := ropa.darkened(0.55)

	# El pelo de ATRAS (largo, afro, mono) va primero de todo
	_pelo_atras(c_cabeza, r, pelo)

	# Brazos (detras del torso): manga con volumen y mano con piel
	var largo := h * 0.3
	var grosor := h * 0.1
	var hombro_i := Vector2(-mx * 0.86, tope + rs * 0.9)
	var hombro_d := Vector2(mx * 0.86, tope + rs * 0.9)
	var mano_i := hombro_i + Vector2(-sin(brazo_i), cos(brazo_i)) * largo
	var mano_d := hombro_d + Vector2(sin(brazo_d), cos(brazo_d)) * largo
	_brazo(hombro_i, mano_i, grosor, ropa, piel)
	_brazo(hombro_d, mano_d, grosor, ropa, piel)

	# Bandera blanca (retirarse)
	if bandera:
		var palo := Vector2(0, -h * 0.36).rotated(ondeo)
		var punta := mano_d + palo
		draw_line(mano_d, punta, Color(0.85, 0.75, 0.6), 2.5)
		var tela := PackedVector2Array([
			punta, punta + Vector2(h * 0.24, h * 0.04).rotated(ondeo), punta + Vector2(0, h * 0.16).rotated(ondeo)])
		draw_colored_polygon(tela, Color(1, 1, 1))
		draw_polyline(PackedVector2Array([tela[0], tela[1], tela[2], tela[0]]), Color(0.7, 0.7, 0.7), 1.0)

	# Chaqueta: degradado vertical (luz de arriba), sombra al lado derecho y
	# un filo de luz en el hombro izquierdo
	var pts_torso := _torso(ancho, tope, rs)
	var cols := PackedColorArray()
	for p in pts_torso:
		var t := clampf((p.y - tope) / (-tope), 0.0, 1.0)
		var lado := clampf(p.x / mx, -1.0, 1.0)
		cols.append(ropa.lightened(0.16 * (1.0 - t)).darkened(0.38 * t + 0.1 * maxf(lado, 0.0)))
	draw_polygon(pts_torso, cols)
	draw_colored_polygon(PackedVector2Array([Vector2(mx * 0.35, tope + rs * 0.2), Vector2(mx, tope + rs), Vector2(mx, 0), Vector2(mx * 0.55, 0)]), Color(0, 0, 0, 0.12))
	draw_arc(Vector2(-mx + rs, tope + rs), rs, PI * 1.05, PI * 1.5, 10, Color(1, 1, 1, 0.3 * (1.0 - f)), 2.0, true)
	var cierre := pts_torso.duplicate()
	cierre.append(cierre[0])
	draw_polyline(cierre, borde, 1.3, true)

	# Cuello (piel) con la sombra de la barbilla
	var cuello_ancho := r * (0.52 if mujer else 0.62)
	draw_rect(Rect2(-cuello_ancho / 2.0, c_cabeza.y + r * 0.5, cuello_ancho, tope - c_cabeza.y - r * 0.5 + ancho * 0.05), piel.darkened(0.1))
	draw_rect(Rect2(-cuello_ancho / 2.0, c_cabeza.y + r * 0.7, cuello_ancho, r * 0.32), Color(0, 0, 0, 0.22))

	# Camisa en V + solapas de la chaqueta
	var camisa := Color(0.93, 0.93, 0.95).lerp(gris, 0.4 * f)
	var l_pt := Vector2(-ancho * 0.15, tope + ancho * 0.03)
	var r_pt := Vector2(ancho * 0.15, tope + ancho * 0.03)
	var b_pt := Vector2(0, tope + ancho * 0.42)
	if prenda == Prenda.NINGUNA: # cuello abierto: se ve un poco de piel
		draw_colored_polygon(PackedVector2Array([l_pt, r_pt, b_pt]), camisa.darkened(0.04))
		draw_colored_polygon(PackedVector2Array([l_pt + Vector2(ancho * 0.03, 0), r_pt - Vector2(ancho * 0.03, 0), Vector2(0, tope + ancho * 0.2)]), piel.darkened(0.12))
	else:
		draw_colored_polygon(PackedVector2Array([l_pt, r_pt, b_pt]), camisa)
	for lado in [-1.0, 1.0]:
		var solapa := PackedVector2Array([
			Vector2(lado * ancho * 0.15, tope + ancho * 0.03), Vector2(lado * ancho * 0.31, tope + ancho * 0.1),
			Vector2(lado * ancho * 0.1, tope + ancho * 0.5), Vector2(0, tope + ancho * 0.42)])
		draw_colored_polygon(solapa, ropa.darkened(0.28))
		draw_polyline(PackedVector2Array([solapa[0], solapa[1], solapa[2]]), ropa.lightened(0.12), 1.2, true)
	_dibujar_prenda(ancho, tope, ropa)
	if prenda == Prenda.NINGUNA: # botones
		for k in range(2):
			draw_circle(Vector2(0, tope + ancho * (0.6 + 0.16 * k)), 2.0, ropa.darkened(0.6))

	# Cabeza: ovalo con mandibula, degradado de luz y orejas
	var rx := r * 0.9
	for dx in [-1.0, 1.0]:
		_elipse(c_cabeza + Vector2(dx * rx * 0.98, r * 0.08), Vector2(r * 0.14, r * 0.22), piel.darkened(0.12))
		_elipse(c_cabeza + Vector2(dx * rx * 0.98, r * 0.1), Vector2(r * 0.07, r * 0.12), piel.darkened(0.3))
	var cara_pts := PackedVector2Array()
	var cara_cols := PackedColorArray()
	for i in range(40):
		var a := TAU * i / 40.0
		var px := cos(a) * rx
		var py := sin(a) * r
		if py > 0.0: # la mandibula se estrecha hacia la barbilla
			px *= lerpf(1.0, 0.8, pow(py / r, 2.0))
		cara_pts.append(c_cabeza + Vector2(px, py))
		var luz := clampf((px * -0.55 + py * 0.45) / r, -1.0, 1.0)
		cara_cols.append(piel.lightened(0.1 * maxf(-luz, 0.0)).darkened(0.16 * maxf(luz, 0.0)))
	draw_polygon(cara_pts, cara_cols)
	var cierre_cara := cara_pts.duplicate()
	cierre_cara.append(cierre_cara[0])
	draw_polyline(cierre_cara, piel.darkened(0.45), 1.2, true)
	_dibujar_cara(c_cabeza, r, piel, pelo)
	_dibujar_bigote(c_cabeza, r, pelo)
	_dibujar_gafas(c_cabeza, r)
	_pelo_frente(c_cabeza, r, pelo, ropa)

	# Distintivo del dealer
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if es_dealer:
		var p := Vector2(w - 8.0, 10.0)
		draw_circle(p, 8.0, Color(1, 0.88, 0.25))
		draw_arc(p, 8.0, 0, TAU, 20, Color(0.45, 0.3, 0.0), 1.5)
		draw_string(ThemeDB.fallback_font, p + Vector2(-4.2, 4.8), "D", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.3, 0.2, 0.0))

	# Particulas (estrellas, humo, chispas) en coordenadas del avatar
	for p in _particulas:
		var a: float = clampf(p["vida"] / p["vida_max"], 0.0, 1.0)
		var c: Color = p["color"]
		c.a *= a
		if p["tipo"] == "humo":
			draw_circle(p["pos"], p["tam"] * (1.6 - a * 0.6), c)
		else:
			_estrella(p["pos"], p["tam"], c, p["ang"])


## Rostro: ojos con iris y parpado, cejas con el color del pelo, nariz, boca con
## labios y rubor. Las expresiones (cara) son las mismas de las animaciones.
func _dibujar_cara(c: Vector2, r: float, piel: Color, pelo: Color) -> void:
	var tinta := Color(0.10, 0.07, 0.07)
	var ojo_y := c.y - r * 0.05
	var ex := r * 0.36
	var iris: Color = OJOS[ojos_i]
	var ceja := pelo.darkened(0.15)
	# Rubor
	for dx in [-1.0, 1.0]:
		_elipse(Vector2(c.x + dx * r * 0.55, c.y + r * 0.32), Vector2(r * 0.17, r * 0.1), Color(0.95, 0.4, 0.4, 0.16))
	# Nariz: sombra lateral, fosas y un toque de luz en el puente
	draw_line(Vector2(c.x + r * 0.05, ojo_y + r * 0.05), Vector2(c.x + r * 0.1, c.y + r * 0.27), piel.darkened(0.25), 1.6, true)
	_elipse(Vector2(c.x, c.y + r * 0.3), Vector2(r * 0.14, r * 0.07), piel.darkened(0.28))
	draw_line(Vector2(c.x - r * 0.03, ojo_y + r * 0.02), Vector2(c.x - r * 0.04, c.y + r * 0.2), piel.lightened(0.25), 1.3, true)
	# Ojos
	if cara != Cara.FELIZ:
		var alto := r * (0.17 if cara == Cara.SORPRESA else 0.11)
		for dx in [-1.0, 1.0]:
			var p := Vector2(c.x + ex * dx, ojo_y)
			_elipse(p, Vector2(r * 0.19, alto), Color(0.97, 0.97, 0.98))
			draw_circle(p + Vector2(0, 0), minf(alto * 0.95, r * 0.1), iris)
			draw_circle(p, minf(alto * 0.5, r * 0.05), tinta)
			draw_circle(p + Vector2(-r * 0.03, -alto * 0.35), r * 0.02, Color(1, 1, 1, 0.9))
			draw_arc(p + Vector2(0, alto * 0.15), r * 0.19, PI * 1.05, PI * 1.95, 10, tinta, 1.6, true) # parpado
			if mujer: # pestanas
				var fuera: float = dx * r * 0.2
				draw_line(p + Vector2(fuera, -alto * 0.6), p + Vector2(fuera * 1.35, -alto * 1.5), tinta, 1.6, true)
				draw_line(p + Vector2(fuera * 0.6, -alto * 0.8), p + Vector2(fuera * 0.8, -alto * 1.7), tinta, 1.4, true)
	var ceja_y := ojo_y - r * 0.27
	match cara:
		Cara.SORPRESA:
			for dx in [-1.0, 1.0]:
				draw_arc(Vector2(c.x + ex * dx, ceja_y - r * 0.12), r * 0.2, PI * 1.15, PI * 1.85, 8, ceja, 2.6, true)
			_elipse(Vector2(c.x, c.y + r * 0.58), Vector2(r * 0.13, r * 0.17), Color(0.25, 0.06, 0.08))
			_elipse(Vector2(c.x, c.y + r * 0.64), Vector2(r * 0.08, r * 0.07), Color(0.8, 0.35, 0.35))
		Cara.TRISTE:
			draw_line(Vector2(c.x - ex * 1.6, ceja_y + r * 0.1), Vector2(c.x - ex * 0.4, ceja_y - r * 0.06), ceja, 2.8, true)
			draw_line(Vector2(c.x + ex * 1.6, ceja_y + r * 0.1), Vector2(c.x + ex * 0.4, ceja_y - r * 0.06), ceja, 2.8, true)
			draw_arc(Vector2(c.x, c.y + r * 0.88), r * 0.26, PI * 1.2, PI * 1.8, 10, Color(0.45, 0.15, 0.15), 2.2, true)
		Cara.FELIZ:
			for dx in [-1.0, 1.0]:
				draw_arc(Vector2(c.x + ex * dx, ojo_y + r * 0.06), r * 0.15, PI * 1.1, PI * 1.9, 8, tinta, 2.2, true)
				draw_line(Vector2(c.x + ex * dx * 1.7, ceja_y - r * 0.04), Vector2(c.x + ex * dx * 0.5, ceja_y - r * 0.1), ceja, 2.6, true)
			# Sonrisa abierta con dientes
			var boca := PackedVector2Array()
			for k in range(0, 9):
				var a := PI * 0.1 + PI * 0.8 * k / 8.0
				boca.append(Vector2(c.x + cos(a) * r * 0.32, c.y + r * 0.45 + sin(a) * r * 0.2))
			draw_colored_polygon(boca, Color(0.3, 0.06, 0.08))
			draw_colored_polygon(PackedVector2Array([Vector2(c.x - r * 0.28, c.y + r * 0.47), Vector2(c.x + r * 0.28, c.y + r * 0.47),
					Vector2(c.x + r * 0.22, c.y + r * 0.55), Vector2(c.x - r * 0.22, c.y + r * 0.55)]), Color(0.98, 0.98, 0.98))
		_:
			for dx in [-1.0, 1.0]: # cejas gruesas, algo caidas hacia el centro
				var a1 := Vector2(c.x + dx * ex * 1.55, ceja_y + r * 0.02)
				var a2 := Vector2(c.x + dx * ex * 0.4, ceja_y - r * 0.02)
				draw_line(a1, a2, ceja, 3.2, true)
			# Boca: labio superior fino, inferior mas lleno
			draw_line(Vector2(c.x - r * 0.24, c.y + r * 0.54), Vector2(c.x + r * 0.24, c.y + r * 0.54), Color(0.45, 0.16, 0.16), 2.0, true)
			_elipse(Vector2(c.x, c.y + r * 0.62), Vector2(r * (0.19 if mujer else 0.17), r * (0.075 if mujer else 0.06)), piel.lerp(Color(0.85, 0.2, 0.3) if mujer else Color(0.8, 0.3, 0.3), 0.6 if mujer else 0.4))


## Pelo que va DETRAS de la cabeza (mono).
func _pelo_atras(c: Vector2, r: float, col: Color) -> void:
	if peinado == 5: # pelo largo: cae por detras de la cabeza hasta los hombros
		var largo := col
		var pts5 := PackedVector2Array()
		for k in range(0, 13):
			var a5 := PI + PI * k / 12.0 # de izquierda a derecha por arriba
			pts5.append(c + Vector2(cos(a5), sin(a5)) * (r * 1.12))
		pts5.append(c + Vector2(r * 1.2, r * 1.6))
		pts5.append(c + Vector2(-r * 1.2, r * 1.6))
		draw_colored_polygon(pts5, largo.darkened(0.2))
		draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.0, 0), c + Vector2(-r * 1.1, r * 1.5),
				c + Vector2(r * 1.1, r * 1.5), c + Vector2(r * 1.0, 0)]), largo)
	elif peinado == 6: # afro: nube de rizos alrededor de la parte alta
		var rizo := col
		for k in range(9):
			var a := PI * 0.95 + PI * 1.1 * k / 8.0
			var p := c + Vector2(cos(a), sin(a)) * (r * 0.98)
			draw_circle(p, r * 0.46, rizo.darkened(0.3))
		for k in range(9):
			var a2 := PI * 0.95 + PI * 1.1 * k / 8.0
			draw_circle(c + Vector2(cos(a2), sin(a2)) * (r * 0.98), r * 0.4, rizo)
	elif peinado == 8: # afro corto (de hombre): rizos pequenos pegados a la cabeza
		for k in range(13):
			var a8 := PI * 0.98 + PI * 1.04 * k / 12.0
			var p8 := c + Vector2(cos(a8) * r * 0.9, sin(a8) * r * 1.02)
			draw_circle(p8, r * 0.3, col.darkened(0.3))
		for k in range(13):
			var a9 := PI * 0.98 + PI * 1.04 * k / 12.0
			draw_circle(c + Vector2(cos(a9) * r * 0.9, sin(a9) * r * 1.02), r * 0.26, col)
	if peinado == 4:
		var pelo := col
		draw_circle(c + Vector2(0, -r * 1.05), r * 0.42, pelo.darkened(0.3))
		draw_circle(c + Vector2(0, -r * 1.05), r * 0.36, pelo)


## Dos trenzas que caen por delante de los hombros: tramos entrelazados y una liga.
func _trenzas(c: Vector2, r: float, pelo: Color) -> void:
	for lado in [-1.0, 1.0]:
		var x0: float = c.x + lado * r * 1.0
		for k in range(7):
			var y: float = c.y + r * (0.45 + 0.3 * k)
			var vaiven: float = lado * r * 0.05 * (1.0 if k % 2 == 0 else -1.0)
			var cx: float = x0 + lado * r * 0.1 + vaiven
			_elipse(Vector2(cx, y), Vector2(r * 0.2, r * 0.17), pelo.darkened(0.45))
			_elipse(Vector2(cx, y), Vector2(r * 0.17, r * 0.14), pelo)
			draw_line(Vector2(cx - r * 0.12, y - r * 0.05), Vector2(cx + r * 0.12, y + r * 0.05), pelo.darkened(0.3), 1.2, true)
		var liga := Color(0.95, 0.85, 0.3)
		_elipse(Vector2(x0 + lado * r * 0.1, c.y + r * 2.6), Vector2(r * 0.18, r * 0.07), liga)
		_elipse(Vector2(x0 + lado * r * 0.1, c.y + r * 2.8), Vector2(r * 0.12, r * 0.14), pelo)


## Pelo que va ENCIMA de la cabeza.
func _pelo_frente(c: Vector2, r: float, col: Color, ropa: Color) -> void:
	var pelo := col
	var borde := pelo.darkened(0.35)
	var estilo := peinado
	if peinado == 5 or peinado == 7 or peinado == 8 or peinado == 9:
		estilo = 1 # largo, tupe, afro corto y trenzas llevan tambien flequillo
	if peinado == 9:
		_trenzas(c, r, pelo)
	if peinado == 7: # tupe: un copete encima
		_elipse(c + Vector2(r * 0.3, -r * 1.02), Vector2(r * 0.5, r * 0.3), pelo)
	match estilo:
		1: # pelo corto con flequillo
			var pts := PackedVector2Array()
			for k in range(0, 13):
				var a := PI * 1.02 + PI * 0.96 * k / 12.0
				pts.append(c + Vector2(cos(a), sin(a)) * (r * 1.04))
			pts.append(c + Vector2(r * 0.75, -r * 0.18))
			pts.append(c + Vector2(r * 0.2, -r * 0.5))
			pts.append(c + Vector2(-r * 0.3, -r * 0.3))
			pts.append(c + Vector2(-r * 0.8, -r * 0.2))
			draw_colored_polygon(pts, pelo)
			pts.append(pts[0])
			draw_polyline(pts, borde, 1.5, true)
		4: # mono: solo se ve el pelo recogido encima
			var pts4 := PackedVector2Array()
			for k in range(0, 13):
				var a := PI * 1.05 + PI * 0.9 * k / 12.0
				pts4.append(c + Vector2(cos(a), sin(a)) * (r * 1.03))
			pts4.append(c + Vector2(r * 0.5, -r * 0.35))
			pts4.append(c + Vector2(-r * 0.5, -r * 0.35))
			draw_colored_polygon(pts4, pelo)


func _dibujar_prenda(ancho: float, tope: float, col: Color) -> void:
	var tela := Color(0.72, 0.1, 0.16) if col.get_luminance() > 0.35 else Color(0.95, 0.8, 0.25)
	var borde := tela.darkened(0.5)
	var y0 := tope + ancho * 0.06
	match prenda:
		Prenda.CORBATA:
			var nudo := PackedVector2Array([Vector2(-ancho * 0.05, y0), Vector2(ancho * 0.05, y0), Vector2(ancho * 0.04, y0 + ancho * 0.08), Vector2(-ancho * 0.04, y0 + ancho * 0.08)])
			var cuerpo := PackedVector2Array([Vector2(-ancho * 0.04, y0 + ancho * 0.08), Vector2(ancho * 0.04, y0 + ancho * 0.08), Vector2(ancho * 0.08, y0 + ancho * 0.5), Vector2(0, y0 + ancho * 0.58), Vector2(-ancho * 0.08, y0 + ancho * 0.5)])
			draw_colored_polygon(cuerpo, tela)
			draw_colored_polygon(nudo, tela.lightened(0.15))
			draw_polyline(PackedVector2Array([cuerpo[0], cuerpo[4], cuerpo[3], cuerpo[2], cuerpo[1]]), borde, 1.4, true)



## Mostacho: va encima de la cara (y del rubor), justo sobre la boca.
func _dibujar_bigote(c: Vector2, r: float, col: Color) -> void:
	if vello != Vello.BIGOTE:
		return
	var pelo := col.darkened(0.1)
	draw_colored_polygon(PackedVector2Array([
		c + Vector2(0, r * 0.3), c + Vector2(r * 0.3, r * 0.26), c + Vector2(r * 0.62, r * 0.22), c + Vector2(r * 0.66, r * 0.3),
		c + Vector2(r * 0.52, r * 0.46), c + Vector2(r * 0.25, r * 0.44), c + Vector2(0, r * 0.4),
		c + Vector2(-r * 0.25, r * 0.44), c + Vector2(-r * 0.52, r * 0.46), c + Vector2(-r * 0.66, r * 0.3),
		c + Vector2(-r * 0.62, r * 0.22), c + Vector2(-r * 0.3, r * 0.26)]), pelo)


func _dibujar_gafas(c: Vector2, r: float) -> void:
	if gafas != Gafas.GAFAS:
		return
	var tinta := Color(0.06, 0.06, 0.08)
	var ex := r * 0.36
	var oy := c.y - r * 0.05
	for dx in [-1.0, 1.0]:
		draw_arc(Vector2(c.x + ex * dx, oy), r * 0.27, 0, TAU, 20, tinta, 2.0, true)
		draw_circle(Vector2(c.x + ex * dx, oy), r * 0.27, Color(0.8, 0.9, 1.0, 0.1))
	draw_line(Vector2(c.x - ex + r * 0.27, oy), Vector2(c.x + ex - r * 0.27, oy), tinta, 1.8, true)


func _brazo(desde: Vector2, hasta: Vector2, grosor: float, manga: Color, piel: Color) -> void:
	var borde := manga.darkened(0.55)
	var tela := manga.darkened(0.2)
	draw_line(desde, hasta, borde, grosor + 2.4, true)
	draw_circle(desde, grosor / 2.0 + 1.2, borde)
	draw_line(desde, hasta, tela, grosor, true)
	draw_circle(desde, grosor / 2.0, tela)
	# brillo en la manga y puno blanco de la camisa
	var dir := (hasta - desde).normalized()
	var normal := Vector2(-dir.y, dir.x)
	draw_line(desde + normal * grosor * 0.22, hasta + normal * grosor * 0.22, Color(1, 1, 1, 0.14), grosor * 0.22, true)
	draw_line(hasta - dir * grosor * 0.55 - normal * grosor * 0.5, hasta - dir * grosor * 0.55 + normal * grosor * 0.5, Color(0.93, 0.93, 0.95), 3.0, true)
	# mano
	_elipse(hasta + dir * grosor * 0.25, Vector2(grosor * 0.5, grosor * 0.58), piel.darkened(0.4))
	_elipse(hasta + dir * grosor * 0.25, Vector2(grosor * 0.44, grosor * 0.52), piel)
	_elipse(hasta + dir * grosor * 0.2 + normal * grosor * 0.12, Vector2(grosor * 0.14, grosor * 0.2), piel.lightened(0.15))


func _torso(ancho: float, tope: float, rs: float, desfase_base: float = 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var mx := ancho / 2.0
	pts.append(Vector2(-mx, desfase_base))
	pts.append(Vector2(-mx, tope + rs))
	for i in range(1, 9):
		var a := PI + (PI / 2.0) * i / 8.0
		pts.append(Vector2(-mx + rs + cos(a) * rs, tope + rs + sin(a) * rs))
	for i in range(0, 9):
		var a := PI * 1.5 + (PI / 2.0) * i / 8.0
		pts.append(Vector2(mx - rs + cos(a) * rs, tope + rs + sin(a) * rs))
	pts.append(Vector2(mx, desfase_base))
	return pts


func _elipse(c: Vector2, r: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(20):
		var a := TAU * i / 20.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	draw_colored_polygon(pts, col)


func _estrella(c: Vector2, r: float, col: Color, ang: float) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var rr := r if i % 2 == 0 else r * 0.45
		var a := ang + TAU * i / 10.0 - PI / 2.0
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)


# ---------------------------------------------------------------------------
#  Particulas
# ---------------------------------------------------------------------------
## Lanza `n` particulas desde un punto (relativo al centro de los pies).
func lanzar(tipo: String, n: int, origen: Vector2, col: Color, vel: float = 90.0) -> void:
	var base := Vector2(size.x / 2.0, size.y - 4.0)
	for i in range(n):
		var dir := Vector2.UP.rotated(randf_range(-1.1, 1.1))
		_particulas.append({
			"tipo": tipo, "pos": base + origen, "vel": dir * randf_range(vel * 0.5, vel),
			"vida": randf_range(0.5, 0.9), "vida_max": 0.9, "color": col,
			"tam": randf_range(4.0, 8.0) if tipo != "humo" else randf_range(5.0, 9.0),
			"ang": randf() * TAU, "grav": 160.0 if tipo != "humo" else -30.0,
		})
	set_process(true)


func _process(delta: float) -> void:
	for p in _particulas:
		p["vel"].y += p["grav"] * delta
		p["pos"] += p["vel"] * delta
		p["vida"] -= delta
		p["ang"] += delta * 4.0
	_particulas = _particulas.filter(func(p): return p["vida"] > 0.0)
	if _particulas.is_empty():
		set_process(false)
	queue_redraw()


# ---------------------------------------------------------------------------
#  Animaciones. `transcurrido` = segundos que ya pasaron (se adelanta el tween).
# ---------------------------------------------------------------------------
static func duracion(tipo: int) -> float:
	match tipo:
		Partida.TipoAccion.FOLD: return 1.3
		Partida.TipoAccion.IGUALAR: return 0.9
		Partida.TipoAccion.SUBIR: return 1.1
		Partida.TipoAccion.ALL_IN: return 1.7
	return 0.9


func _detener() -> void:
	for t in [_tween, _tween2]:
		if t != null and t.is_valid():
			t.kill()
	_tween = create_tween()
	_tween2 = null


func _reposo() -> void:
	desp_x = 0.0
	desp_y = 0.0
	esc_x = 1.0
	esc_y = 1.0
	rot = 0.0
	brazo_i = 0.0
	brazo_d = 0.0
	aura = Color(1, 1, 1, 0)
	if estado == Estado.NORMAL:
		cara = Cara.NORMAL
		bandera = false


func _poner_aura(v: float, base: Color) -> void:
	aura = Color(base.r, base.g, base.b, v)
	queue_redraw()


func _cara_a(c: int) -> void:
	cara = c


func _adelantar(t: Tween, transcurrido: float) -> void:
	if transcurrido > 0.0:
		t.custom_step(transcurrido)


## Anima al personaje segun su accion (retirarse, igualar, subir o all-in).
func animar(tipo: int, transcurrido: float = 0.0) -> void:
	_detener()
	var t := _tween
	match tipo:
		Partida.TipoAccion.FOLD: _anim_fold(t)
		Partida.TipoAccion.IGUALAR: _anim_igualar(t)
		Partida.TipoAccion.SUBIR: _anim_subir(t)
		Partida.TipoAccion.ALL_IN: _anim_all_in(t)
	_adelantar(t, transcurrido)
	if _tween2 != null:
		_adelantar(_tween2, transcurrido)


## Retirarse: suspira (humo), se desploma y agita una bandera blanca.
func _anim_fold(t: Tween) -> void:
	_reposo()
	factor_retirado = 0.0
	cara = Cara.TRISTE
	bandera = true
	var humo := func(): lanzar("humo", 6, Vector2(0, -size.y * 0.8), Color(0.85, 0.85, 0.9, 0.8), 40.0)
	t.tween_callback(humo)
	t.tween_property(self, "brazo_d", 2.7, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(self, "factor_retirado", 1.0, 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(self, "rot", 0.0, 0.01)
	for _i in range(4): # saluda con la bandera
		t.tween_property(self, "ondeo", 0.35, 0.12)
		t.tween_property(self, "ondeo", -0.15, 0.12)
	t.tween_property(self, "ondeo", 0.15, 0.1)


## Igualar / pasar: sonrie, saluda con la mano y rebota.
func _anim_igualar(t: Tween) -> void:
	_reposo()
	cara = Cara.FELIZ
	t.tween_property(self, "brazo_d", 2.3, 0.15)
	for _i in range(3):
		t.tween_property(self, "brazo_d", 2.7, 0.1)
		t.parallel().tween_property(self, "esc_y", 0.93, 0.1)
		t.tween_property(self, "brazo_d", 2.0, 0.1)
		t.parallel().tween_property(self, "esc_y", 1.04, 0.1)
	t.tween_property(self, "brazo_d", 0.0, 0.15)
	t.parallel().tween_property(self, "esc_y", 1.0, 0.15)
	t.tween_callback(_cara_a.bind(Cara.NORMAL))


## Subir: se agacha, salta girando con los brazos arriba y suelta estrellas.
func _anim_subir(t: Tween) -> void:
	_reposo()
	var oro := Color(1, 0.85, 0.2)
	cara = Cara.FELIZ
	t.tween_property(self, "esc_y", 0.78, 0.12)                       # agacha
	t.tween_property(self, "desp_y", -size.y * 0.35, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(self, "esc_y", 1.12, 0.26)
	t.parallel().tween_property(self, "brazo_i", PI * 0.9, 0.2)
	t.parallel().tween_property(self, "brazo_d", PI * 0.9, 0.2)
	t.parallel().tween_property(self, "rot", TAU, 0.5)                # gira
	t.parallel().tween_method(_poner_aura.bind(oro), 0.0, 0.55, 0.25)
	t.parallel().tween_callback(lanzar.bind("estrella", 9, Vector2(0, -size.y * 0.6), oro, 130.0)).set_delay(0.22)
	t.parallel().tween_property(self, "desp_y", 0.0, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.26)
	t.tween_property(self, "esc_y", 0.8, 0.07)                        # aterriza aplastado
	t.parallel().tween_property(self, "rot", 0.0, 0.01)
	t.tween_property(self, "esc_y", 1.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(self, "brazo_i", 0.0, 0.3)
	t.parallel().tween_property(self, "brazo_d", 0.0, 0.3)
	t.parallel().tween_method(_poner_aura.bind(oro), 0.55, 0.0, 0.3)
	t.tween_callback(_cara_a.bind(Cara.NORMAL))


## All-in: se infla, tiembla con cara de sorpresa, aura de fuego y chispas.
func _anim_all_in(t: Tween) -> void:
	_reposo()
	var fuego := Color(1, 0.4, 0.1)
	cara = Cara.SORPRESA
	t.tween_property(self, "esc_x", 1.22, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(self, "esc_y", 1.22, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(self, "brazo_i", PI * 0.85, 0.2)
	t.parallel().tween_property(self, "brazo_d", PI * 0.85, 0.2)
	t.parallel().tween_method(_poner_aura.bind(fuego), 0.0, 0.7, 0.25)
	for k in range(3):
		t.parallel().tween_callback(lanzar.bind("estrella", 7, Vector2(0, -size.y * 0.5), Color(1, 0.7, 0.1), 140.0)).set_delay(0.05 + k * 0.15)
	t.tween_method(_poner_aura.bind(fuego), 0.7, 0.2, 0.5)
	t.tween_method(_poner_aura.bind(fuego), 0.2, 0.7, 0.4)
	t.tween_property(self, "esc_x", 1.0, 0.2)
	t.parallel().tween_property(self, "esc_y", 1.0, 0.2)
	t.parallel().tween_property(self, "brazo_i", 0.0, 0.25)
	t.parallel().tween_property(self, "brazo_d", 0.0, 0.25)
	t.parallel().tween_method(_poner_aura.bind(fuego), 0.7, 0.0, 0.25)
	t.tween_callback(_cara_a.bind(Cara.NORMAL))
	# El temblor corre en paralelo en otro tween
	_tween2 = create_tween()
	_tween2.tween_interval(0.2)
	for i in range(24):
		_tween2.tween_property(self, "desp_x", 4.0 if i % 2 == 0 else -4.0, 0.045)
	_tween2.tween_property(self, "desp_x", 0.0, 0.05)


## Su turno: respira y se balancea suavemente (mientras sea su turno).
func animar_turno() -> void:
	_detener()
	_tween.kill()
	_tween = create_tween().set_loops()
	_tween.tween_property(self, "esc_y", 1.035, 0.7).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(self, "rot", 0.03, 0.7).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(self, "esc_y", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(self, "rot", -0.03, 0.7).set_trans(Tween.TRANS_SINE)


## Ganador de la mano: baila con los brazos arriba y lanza estrellas.
func animar_ganador() -> void:
	_detener()
	_tween.kill()
	cara = Cara.FELIZ
	var oro := Color(1, 0.85, 0.2)
	_tween = create_tween().set_loops()
	_tween.tween_property(self, "desp_y", -size.y * 0.16, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "brazo_i", PI * 0.95, 0.22)
	_tween.parallel().tween_property(self, "brazo_d", PI * 0.55, 0.22)
	_tween.parallel().tween_property(self, "rot", 0.1, 0.22)
	_tween.tween_callback(lanzar.bind("estrella", 3, Vector2(0, -size.y * 0.8), oro, 100.0))
	_tween.tween_property(self, "desp_y", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "desp_y", -size.y * 0.16, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(self, "brazo_i", PI * 0.55, 0.22)
	_tween.parallel().tween_property(self, "brazo_d", PI * 0.95, 0.22)
	_tween.parallel().tween_property(self, "rot", -0.1, 0.22)
	_tween.tween_property(self, "desp_y", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
