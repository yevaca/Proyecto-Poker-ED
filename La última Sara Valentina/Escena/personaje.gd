class_name Personaje
extends Node3D
## Personaje con estetica de avatar de consola de juegos de fiesta (estilo "Mii"),
## de diseno PROPIO: cabeza grande y lisa, ojos de punto, cejas, nariz, boca
## simple, manos redondas blancas, colores planos y limpios.
##
## Cinco ESTEREOTIPOS de estudiante de la Universidad Nacional, cada uno con su
## cuerpo, ropa, peinado y rasgos propios (la ropa se arma como parte del cuerpo:
## mangas sobre los brazos, bata sobre el torso, falda sobre los muslos...):
##   0 el metachero de la cresta     3 la alterna de sociologia
##   1 el nerd de ingenieria         4 la chica tierna de economia
##   2 la gomela de medicina         5 el de artes (hombre performativo)
## (Nombres en pantalla, ver Config.NOMBRES_PERSONAJES: Metacho, Nerd, Gomela, Alterna,
## Otaku y Hippie. Los "id" de abajo son internos y no cambian.)
##
## Animaciones (Tween): susto, alivio, caida de la silla, festejo y parpadeo.

const DISENOS := [
	# Rasgos: ojos (`ojo` tamano, `ojo_inc` inclinacion, `ojo_sep` separacion), cejas
	# (`ceja` grosor, `ceja_len` largo, `ceja_ang` angulo), `nariz` (escala 3D) y `boca`
	# (ancho, curva de sonrisa, grosor). `cuerpo` = ancho del torso.
	{"id": "metachero", "piel": Color("e3b58e"), "ropa": Color("1b1b20"), "ropa2": Color("e8e8e8"), "pantalon": Color("2c3550"),
		"pelo": Color("55e04a"), "peinado": 0, "cuerpo": 1.08, "cara": Vector3(1.02, 1.0, 0.95),
		"ojo": Vector2(1.0, 1.0), "ojo_inc": 8.0, "ojo_sep": 0.125, "ceja": 1.2, "ceja_len": 1.1, "ceja_ang": -12.0,
		"nariz": Vector3(1.2, 0.9, 0.9), "boca": Vector3(0.15, 0.012, 0.03), "boca_color": Color("7a2a30")},
	{"id": "nerd", "piel": Color("f3d2b5"), "ropa": Color("86b4e6"), "ropa2": Color("f5f5f5"), "pantalon": Color("3d4454"),
		"pelo": Color("3a2a1c"), "peinado": 1, "cuerpo": 0.84, "cara": Vector3(0.98, 1.04, 0.95),
		"ojo": Vector2(1.0, 1.4), "ojo_inc": 0.0, "ojo_sep": 0.12, "ceja": 0.8, "ceja_len": 0.95, "ceja_ang": 18.0, "ceja_alt": 0.03,
		"nariz": Vector3(0.8, 1.25, 0.9), "boca": Vector3(0.1, -0.022, 0.026), "boca_color": Color("7a1f2b"), "gafas": true,
		"sudor": true, "boca_rot": -4.0},
	{"id": "gomela", "piel": Color("e9b48e"), "ropa": Color("f6f6f6"), "ropa2": Color("f08cb4"), "pantalon": Color("3a4a6e"),
		"pelo": Color("e0b45a"), "peinado": 2, "cuerpo": 0.9, "cara": Vector3(0.96, 1.05, 0.95),
		"ojo": Vector2(1.4, 1.5), "ojo_inc": 0.0, "ojo_sep": 0.13, "ceja": 0.45, "ceja_len": 1.0, "ceja_ang": 6.0, "ceja_asim": 0.035, "parpado": 0.5,
		"nariz": Vector3(0.6, 0.95, 0.7), "boca": Vector3(0.17, 0.045, 0.034), "boca_color": Color("d9486a"), "pestanas": true, "rubor": 0.5,
		"boca_rot": 8.0, "boca_x": 0.025, "inclina": Vector3(-9, 0, 5)},
	{"id": "alterna", "piel": Color("b8805c"), "ropa": Color("1a1a20"), "ropa2": Color("8d8d9a"), "pantalon": Color("1f232d"),
		"pelo": Color("1a1822"), "mechas": Color("2fd0c0"), "peinado": 3, "cuerpo": 1.0, "cara": Vector3(1.04, 1.0, 0.95),
		"ojo": Vector2(1.15, 0.7), "ojo_inc": 5.0, "ojo_sep": 0.13, "ceja": 1.3, "ceja_len": 1.2, "ceja_ang": -9.0,
		"nariz": Vector3(1.0, 0.8, 0.9), "boca": Vector3(0.12, -0.006, 0.028), "boca_color": Color("5a1a24"), "pecas": true,
		"parpado": 0.3},
	{"id": "tierna", "piel": Color("fde3d0"), "ropa": Color("f6e08a"), "ropa2": Color("ffffff"), "pantalon": Color("f4a8c4"),
		"pelo": Color("c58f5e"), "peinado": 4, "cuerpo": 0.92, "cara": Vector3(1.1, 0.98, 0.95),
		"ojo": Vector2(1.55, 1.9), "ojo_inc": 0.0, "ojo_sep": 0.13, "ceja": 0.4, "ceja_len": 0.8, "ceja_ang": 14.0,
		"nariz": Vector3(0.5, 0.5, 0.5), "boca": Vector3(0.11, 0.05, 0.025), "boca_color": Color("c9485e"),
		"brillo": true, "rubor": 1.0, "pestanas": true},
	{"id": "artes", "piel": Color("c99672"), "ropa": Color("6d7f4a"), "ropa2": Color("e8dcc0"), "pantalon": Color("8a5a36"),
		"pelo": Color("2a1d16"), "peinado": 5, "cuerpo": 0.97, "cara": Vector3(0.98, 1.04, 0.95),
		"ojo": Vector2(0.95, 0.8), "ojo_inc": -4.0, "ojo_sep": 0.125, "ceja": 0.9, "ceja_len": 1.1, "ceja_ang": 4.0, "ceja_asim": 0.03,
		"parpado": 0.45, "nariz": Vector3(1.0, 1.2, 1.0), "boca": Vector3(0.12, 0.022, 0.025), "boca_color": Color("7a2a30"),
		"gafas_exoticas": true, "bigote": true, "boca_rot": -6.0, "boca_x": -0.015, "inclina": Vector3(-6, 0, -7)},
]

## Genero de cada diseno (para alternar hombre/mujer en la mesa) y orden alternado de los 6.
const ES_HOMBRE := [true, true, false, false, false, true]
const ORDEN_ALTERNADO := [0, 2, 1, 3, 5, 4]    # metachero, gomela, nerd, alterna, artes, tierna
const MANO := Vector3(0.03, -0.56, 0)          # la mano (puno) en el sistema del brazo derecho

var diseno := 0
var parado := false         # de pie (pantalla del ganador) en vez de sentado en el butaco
var cuerpo: Node3D          # torso + cabeza + brazos (pivote en la cadera)
var cabeza: Node3D
var boca: MeshInstance3D
var parpados: Array = []
var brazos: Array = []
var piernas: Array = []
var silla: Node3D           # cuerpo + piernas (se mueve al caerse)
var _butaco: Node3D
var _tween: Tween
var _d: Dictionary
var _w := 1.0               # ancho del torso
var _rad := Vector3.ONE * 0.36     # radios de la cabeza (elipsoide) para apoyar la cara
var _boca_c := Vector2(0.0, -0.15) # centro de la boca sobre la cara
var _boca_rot := 0.0
var dientes: MeshInstance3D
var _cab_base := Vector3.ZERO   # inclinacion natural de la cabeza (actitud)
var _yaw_silla := 0.0           # giro (rad) del tronco y las piernas sobre el butaco; 0 = mirando al centro


func _init(p_diseno: int = 0, p_parado: bool = false) -> void:
	diseno = p_diseno % DISENOS.size()
	parado = p_parado
	_d = DISENOS[diseno]
	_w = _d["cuerpo"]
	_construir()


static func _mat(c: Color, rough: float = 0.5) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _m(mesh: Mesh, c: Color, pos: Vector3, padre: Node3D, rough: float = 0.5) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c, rough)
	mi.position = pos
	padre.add_child(mi)
	return mi


static func esfera(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 32
	s.rings = 16
	return s


static func capsula(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	return c


static func caja(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


## Cinta curva (para sonrisas y cejas): arco de `ancho` con `curva` (positivo =
## sonrisa) y grosor `g`, en el plano XY mirando a -Z.
static func arco(ancho: float, curva: float, g: float, radio_z: float = 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := 12
	for i in range(n + 1):
		var t := float(i) / n * 2.0 - 1.0
		var x := t * ancho * 0.5
		var y := -curva * (1.0 - t * t)    # extremos arriba, centro abajo = sonrisa
		var z := 0.0
		if radio_z > 0.0:                  # se curva siguiendo la cabeza
			z = radio_z - sqrt(maxf(radio_z * radio_z - x * x, 0.0))
		st.set_normal(Vector3(0, 0, -1))
		st.add_vertex(Vector3(x, y + g * 0.5, z))
		st.set_normal(Vector3(0, 0, -1))
		st.add_vertex(Vector3(x, y - g * 0.5, z))
	return st.commit()


## Gira un nodo para que su eje z quede a lo largo de la normal de la cara en (x, y):
## asi las piezas aplastadas (parpados, rubor, gotas) se acuestan SOBRE la piel.
static func orientar_a_cara(nodo: Node3D, rad: Vector3, x: float, y: float) -> void:
	var n := normal_sobre(rad, x, y)
	nodo.basis = Basis.looking_at(n, Vector3.UP)


## Punto sobre la cabeza (elipsoide de radios `rad`) en (x, y), un poco hacia afuera.
static func punto_sobre(rad: Vector3, x: float, y: float, sobre: float = 0.004) -> Vector3:
	var z := -rad.z * sqrt(maxf(0.0, 1.0 - pow(x / rad.x, 2.0) - pow(y / rad.y, 2.0)))
	var n := Vector3(x / (rad.x * rad.x), y / (rad.y * rad.y), z / (rad.z * rad.z)).normalized()
	return Vector3(x, y, z) + n * sobre


static func normal_sobre(rad: Vector3, x: float, y: float) -> Vector3:
	var z := -rad.z * sqrt(maxf(0.0, 1.0 - pow(x / rad.x, 2.0) - pow(y / rad.y, 2.0)))
	return Vector3(x / (rad.x * rad.x), y / (rad.y * rad.y), z / (rad.z * rad.z)).normalized()


## Igual que `arco`, pero cada punto se APOYA en la superficie de la cabeza: la cinta
## (cejas, boca, bigote, arrugas) se curva con la cara en x y en y, sin quedar parada
## ni flotando. El centro esta en (cx, cy) y `rot_deg` la gira sobre la cara. Los
## vertices ya vienen en coordenadas de la cabeza (el nodo va en el origen).
static func arco_sobre(rad: Vector3, cx: float, cy: float, ancho: float, curva: float, g: float,
		rot_deg: float = 0.0, sobre: float = 0.004) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := 14
	var cr := cos(deg_to_rad(rot_deg))
	var sr := sin(deg_to_rad(rot_deg))
	for i in range(n + 1):
		var t := float(i) / n * 2.0 - 1.0
		var x := t * ancho * 0.5
		var y := -curva * (1.0 - t * t)
		for lado in [0.5, -0.5]:
			var py: float = y + g * lado
			var rx := x * cr - py * sr + cx
			var ry := x * sr + py * cr + cy
			st.set_normal(normal_sobre(rad, rx, ry))
			st.add_vertex(punto_sobre(rad, rx, ry, sobre))
	return st.commit()


## Elipse rellena apoyada en la cabeza (boca abierta en "o").
static func disco_sobre(rad: Vector3, cx: float, cy: float, rx: float, ry: float, sobre: float = 0.004) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 20
	for i in range(n):
		var a0 := TAU * float(i) / n
		var a1 := TAU * float(i + 1) / n
		for q in [[cx, cy], [cx + rx * cos(a1), cy + ry * sin(a1)], [cx + rx * cos(a0), cy + ry * sin(a0)]]:
			st.set_normal(normal_sobre(rad, q[0], q[1]))
			st.add_vertex(punto_sobre(rad, q[0], q[1], sobre))
	return st.commit()


func _construir() -> void:
	silla = Node3D.new()
	add_child(silla)
	if not parado:
		_silla_madera()
	_piernas()
	cuerpo = Node3D.new()
	cuerpo.position = Vector3(0, 1.01 if parado else 0.55, 0.05)
	silla.add_child(cuerpo)
	_torso_y_brazos()
	_cabeza_y_cara()
	_vestir()
	_peinado()


func _silla_madera() -> void:
	_butaco = butaco(Color("d63a24"))
	add_child(_butaco)                      # el butaco es aparte: al caerse, el cuerpo y el butaco ruedan distinto


## Butaco de plastico de los puestos de comida callejeros (rojo, con tapa de
## trama tejida, patas abiertas y un aro inferior). La parte de arriba queda a
## 0.495 m del piso (a escala 1). `ancho` va en x y `prof` en z.
static func butaco(color: Color, escala: float = 1.0, ancho: float = 0.46, prof: float = 0.4) -> Node3D:
	var raiz := Node3D.new()
	raiz.scale = Vector3.ONE * escala
	var oscuro := color.darkened(0.25)
	var piezas := [
		[caja(ancho, 0.06, prof), color, Vector3(0, 0.465, 0), 0.35],                       # tapa
		[caja(ancho + 0.03, 0.03, prof + 0.03), color, Vector3(0, 0.43, 0), 0.35],          # borde que sobresale
		[caja(ancho - 0.04, 0.07, prof - 0.04), color, Vector3(0, 0.395, 0), 0.4],          # faldon
	]
	for k in range(6):                                                                      # trama tejida de la tapa
		var x := -ancho / 2.0 + 0.06 + k * (ancho - 0.12) / 5.0
		piezas.append([caja(0.025, 0.008, prof - 0.1), oscuro, Vector3(x, 0.497, 0), 0.5])
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var pata := MeshInstance3D.new()
			pata.mesh = caja(0.065, 0.37, 0.065)
			pata.material_override = _mat(color, 0.4)
			pata.position = Vector3(sx * (ancho / 2.0 - 0.025 + 0.015), 0.185, sz * (prof / 2.0 - 0.025 + 0.015))
			pata.rotation_degrees = Vector3(sz * -4.0, 0, sx * 4.0)                          # patas abiertas
			raiz.add_child(pata)
			piezas.append([caja(0.085, 0.02, 0.085), oscuro, Vector3(sx * (ancho / 2.0 + 0.004), 0.01, sz * (prof / 2.0 + 0.004)), 0.6])   # tacos
	piezas.append([caja(ancho + 0.02, 0.04, 0.03), oscuro, Vector3(0, 0.12, prof / 2.0 + 0.01), 0.4])      # travesanos de abajo
	piezas.append([caja(ancho + 0.02, 0.04, 0.03), oscuro, Vector3(0, 0.12, -prof / 2.0 - 0.01), 0.4])
	piezas.append([caja(0.03, 0.04, prof + 0.02), oscuro, Vector3(ancho / 2.0 + 0.01, 0.12, 0), 0.4])
	piezas.append([caja(0.03, 0.04, prof + 0.02), oscuro, Vector3(-ancho / 2.0 - 0.01, 0.12, 0), 0.4])
	for d in piezas:
		var mi := MeshInstance3D.new()
		mi.mesh = d[0]
		mi.material_override = _mat(d[1], d[3])
		mi.position = d[2]
		raiz.add_child(mi)
	return raiz


# ---------------------------------------------------------------------------
#  Piernas y zapatos (muslo horizontal sobre la silla, espinilla hacia abajo)
# ---------------------------------------------------------------------------

func _piernas() -> void:
	var id: String = _d["id"]
	var pant: Color = _d["pantalon"]
	var piel: Color = _d["piel"]
	var rt := 0.1
	var rs := 0.09
	match id:
		"artes": rt = 0.115; rs = 0.105          # pantalon de pana ancho
		"alterna": rt = 0.095; rs = 0.085        # jean oscuro ajustado
		"nerd", "gomela": rt = 0.088; rs = 0.078
		"tierna": rt = 0.095; rs = 0.07
	for lado in [-1, 1]:
		var p := Node3D.new()
		p.position = Vector3(0.13 * lado * maxf(_w, 0.9), 1.04 if parado else 0.58, 0.05)
		silla.add_child(p)
		var s: Node3D = p                                     # donde cuelga la pantorrilla (la rodilla, si esta de pie)
		if parado:
			s = Node3D.new()
			s.position = Vector3(0, -0.5, 0.42)
			p.add_child(s)
		var c_muslo := pant
		var r_muslo := rt
		if id == "gomela":
			c_muslo = _d["ropa"]; r_muslo = rt + 0.025        # la bata cubre los muslos
		elif id == "tierna":
			c_muslo = pant; r_muslo = rt + 0.035              # la falda cubre los muslos
		if parado:
			_m(capsula(r_muslo, 0.55), c_muslo, Vector3(0, -0.25, 0), p)
		else:
			_m(capsula(r_muslo, 0.5), c_muslo, Vector3(0, 0, -0.2), p).rotation_degrees.x = 90
		if id == "tierna":
			_m(capsula(rs, 0.5), piel, Vector3(0, -0.22, -0.42), s)
			_m(capsula(rs + 0.01, 0.4), Color("ffffff"), Vector3(0, -0.27, -0.42), s)       # calcetas largas
		else:
			_m(capsula(rs, 0.5), pant, Vector3(0, -0.22, -0.42), s)
		if id == "metachero":                                 # jean roto: se ve la rodilla
			var rod := _m(esfera(0.07), piel, Vector3(0, 0.055, -0.41), s, 0.5)
			rod.scale = Vector3(1.0, 0.45, 0.7)
			for k in range(3):
				_m(caja(0.012, 0.004, 0.05), pant.lightened(0.25), Vector3(-0.035 + 0.035 * k, 0.082, -0.41), s)   # hilos
		_zapato(s, id)
		piernas.append(p)


func _zapato(p: Node3D, id: String) -> void:
	var pie := Vector3(0, -0.47, -0.47)
	match id:
		"metachero":    # botas negras de suela gruesa
			_m(capsula(0.105, 0.3), Color("17171b"), Vector3(0, -0.34, -0.43), p, 0.6)
			_m(esfera(0.11), Color("17171b"), pie, p, 0.6).scale = Vector3(1, 0.75, 1.5)
			_m(caja(0.21, 0.05, 0.38), Color("d8d8d8"), Vector3(0, -0.545, -0.5), p, 0.8)
		"nerd":         # zapatos de cuero cafe
			_m(esfera(0.1), Color("5a3a24"), pie, p, 0.35).scale = Vector3(1, 0.65, 1.45)
			_m(caja(0.19, 0.03, 0.34), Color("2a1a10"), Vector3(0, -0.535, -0.5), p, 0.8)
		"gomela":       # tenis blancos de moda
			_m(esfera(0.105), Color("fafafa"), pie, p, 0.4).scale = Vector3(1, 0.7, 1.5)
			_m(caja(0.2, 0.04, 0.36), Color("e8e8e8"), Vector3(0, -0.54, -0.5), p, 0.8)
			_m(caja(0.205, 0.012, 0.12), Color("f08cb4"), Vector3(0, -0.5, -0.5), p, 0.8)
		"alterna":      # converse altos negros con puntera blanca
			_m(capsula(0.1, 0.24), Color("1b1b20"), Vector3(0, -0.38, -0.43), p, 0.7)
			_m(esfera(0.108), Color("1b1b20"), pie, p, 0.7).scale = Vector3(1, 0.72, 1.45)
			_m(esfera(0.085), Color("f5f5f5"), Vector3(0, -0.49, -0.58), p, 0.6).scale = Vector3(1.15, 0.7, 0.9)
			_m(caja(0.21, 0.04, 0.37), Color("f5f5f5"), Vector3(0, -0.54, -0.5), p, 0.8)
		"artes":        # botines tipo chelsea
			_m(capsula(0.1, 0.28), Color("4a2e1c"), Vector3(0, -0.36, -0.43), p, 0.4)
			_m(esfera(0.105), Color("4a2e1c"), pie, p, 0.4).scale = Vector3(1, 0.7, 1.45)
			_m(caja(0.2, 0.04, 0.36), Color("1e140c"), Vector3(0, -0.54, -0.5), p, 0.8)
			_m(caja(0.206, 0.05, 0.05), Color("2a2a2e"), Vector3(0, -0.3, -0.43), p, 0.6)
		"tierna":       # zapatitos de correa
			_m(esfera(0.095), Color("e87aa6"), pie, p, 0.35).scale = Vector3(1, 0.65, 1.4)
			_m(caja(0.16, 0.02, 0.03), Color("f6d0e0"), Vector3(0, -0.45, -0.43), p, 0.5)
			_m(caja(0.18, 0.03, 0.32), Color("b34a72"), Vector3(0, -0.525, -0.48), p, 0.8)


# ---------------------------------------------------------------------------
#  Torso y brazos
# ---------------------------------------------------------------------------

## z de la superficie del torso (capsula de radio r escalada _w en x) a la
## altura y y distancia lateral x, para poner prendas a ras del cuerpo.
func _zt(x: float, y: float, r: float = 0.25) -> float:
	var yy := 0.0
	if y > 0.5:
		yy = y - 0.5
	elif y < 0.22:
		yy = 0.22 - y
	var xx := x / _w
	return -sqrt(maxf(0.0, r * r - yy * yy - xx * xx))


func _torso_y_brazos() -> void:
	var id: String = _d["id"]
	var color_torso: Color = _d["ropa"]
	if id == "gomela":
		color_torso = _d["ropa2"]                  # debajo de la bata: blusa rosa
	var t := _m(capsula(0.25, 0.78), color_torso, Vector3(0, 0.36, 0), cuerpo)
	t.scale = Vector3(_w, 1, 1)
	# brazos: mangas largas (el color de la prenda) o cortas (antebrazo = piel)
	var corta := id in ["metachero", "nerd"]
	var radio := 0.065
	if id == "artes":
		radio = 0.088                                # sueter holgado
	elif id == "alterna":
		radio = 0.075                                # chaqueta de cuero
	var manga: Color = _d["ropa"]
	for lado in [-1, 1]:
		var b := Node3D.new()
		b.position = Vector3((0.25 * _w + 0.06) * lado, 0.68, 0)
		cuerpo.add_child(b)
		_m(esfera(radio + 0.012), manga, Vector3.ZERO, b)                    # hombro
		if corta:
			_m(capsula(radio + 0.005, 0.26), manga, Vector3(0.01 * lado, -0.11, 0), b)
			_m(capsula(0.055, 0.34), _d["piel"], Vector3(0.02 * lado, -0.35, 0), b)
		else:
			_m(capsula(radio, 0.5), manga, Vector3(0.015 * lado, -0.26, 0), b).rotation_degrees.z = 3 * lado
		_m(esfera(0.1), Color("fafafa"), Vector3(0.03 * lado, -0.56, 0), b)   # mano redonda (guante blanco)
		if id == "metachero":                                                   # muñequera de cuero con tachas
			_m(CylinderMesh.new(), Color("141416"), Vector3(0.03 * lado, -0.47, 0), b, 0.5)
			var cm: MeshInstance3D = b.get_child(b.get_child_count() - 1)
			(cm.mesh as CylinderMesh).top_radius = 0.063
			(cm.mesh as CylinderMesh).bottom_radius = 0.063
			(cm.mesh as CylinderMesh).height = 0.06
			for k in range(3):
				var a := deg_to_rad(-60.0 + 60.0 * k)
				_m(esfera(0.01), Color("d0d0d8"), Vector3(0.03 * lado + 0.064 * sin(a), -0.47, -0.064 * cos(a)), b, 0.2)
		brazos.append(b)


# ---------------------------------------------------------------------------
#  Cabeza y cara
# ---------------------------------------------------------------------------

func _cabeza_y_cara() -> void:
	cabeza = Node3D.new()
	cabeza.position = Vector3(0, 1.1, 0)
	cuerpo.add_child(cabeza)
	var cara: MeshInstance3D = _m(esfera(0.36), _d["piel"], Vector3.ZERO, cabeza, 0.4)
	cara.scale = _d["cara"]
	var f: Vector3 = _d["cara"]
	var rad := Vector3(0.36 * f.x, 0.36 * f.y, 0.36 * f.z)
	_rad = rad
	var ojo_t: Vector2 = _d["ojo"]
	var oy := 0.02
	var mat_ceja := _mat(_d["pelo"].darkened(0.2), 0.6)
	if _d["id"] == "metachero":
		mat_ceja = _mat(Color("1b1b1b"), 0.6)
	for lado in [-1, 1]:
		var ox: float = _d["ojo_sep"] * lado
		var ojo := _m(esfera(0.035), Color("111111"), Vector3(ox, oy, _sz(rad, ox, oy) - 0.004), cabeza, 0.2)
		ojo.scale = Vector3(ojo_t.x, ojo_t.y, 0.5)
		ojo.rotation_degrees.z = _d["ojo_inc"] * lado
		var br_ojo: MeshInstance3D = null
		if _d.get("brillo", false):                  # brillito en el ojo (cara tierna)
			var br := _m(esfera(0.011), Color.WHITE, Vector3(ox + 0.012 * lado, oy + 0.02, _sz(rad, ox, oy) - 0.03), cabeza, 0.1)
			br.scale = Vector3(1, 1, 0.5)
			br_ojo = br
		# Ojo cerrado: al cerrar, el ojo se esconde y se ve una linea curva ("‿") apoyada en la
		# cara, del ancho del ojo. (Antes era un parpado plano que no tapaba bien el ojo.)
		var pa := MeshInstance3D.new()
		var ancho_ojo: float = 0.07 * ojo_t.x
		pa.mesh = arco_sobre(rad, ox, oy - 0.004, ancho_ojo * 1.05, 0.014 + 0.006 * (ojo_t.x - 1.0), 0.012 + 0.004 * (ojo_t.x - 1.0), -_d["ojo_inc"] * lado, 0.006)
		pa.material_override = _mat(Color("141414"), 0.4)
		pa.visible = false                           # solo se ve al cerrar los ojos (parpadeo / apuntarle)
		cabeza.add_child(pa)
		var propios: Array = [ojo]
		if br_ojo != null:
			propios.append(br_ojo)
		pa.set_meta("ojo", propios)
		parpados.append(pa)
		var cy: float = oy + 0.035 * ojo_t.y + 0.045 + _d.get("ceja_alt", 0.0)
		if lado == 1:
			cy += _d.get("ceja_asim", 0.0)              # una ceja mas arriba que la otra
		var ce := MeshInstance3D.new()
		ce.mesh = arco_sobre(rad, ox, cy, 0.16 * _d["ceja_len"], -0.012, 0.03 * _d["ceja"], -_d["ceja_ang"] * lado, 0.004)
		ce.material_override = mat_ceja
		cabeza.add_child(ce)
		if _d.get("pestanas", false):                # pestanas en la esquina externa
			for k in range(3):
				var a := deg_to_rad(15.0 + 25.0 * k)
				var la := MeshInstance3D.new()
				var lx: float = ox + lado * (0.03 * ojo_t.x + 0.02 * cos(a))
				var ly: float = oy + 0.022 * ojo_t.y + 0.022 * sin(a)
				la.mesh = arco_sobre(rad, lx, ly, 0.045, 0.0, 0.009, rad_to_deg(a) * lado, 0.005)
				la.material_override = _mat(Color("111111"), 0.6)
				cabeza.add_child(la)
		if _d.get("rubor", 0.0) > 0.0:               # mejillas sonrosadas
			var rb: float = _d["rubor"]
			var rx: float = 0.2 * lado
			var rubor := _m(esfera(0.05), Color("ff8fa6"), Vector3(rx, -0.08, _sz(rad, rx, -0.08) - 0.002), cabeza, 0.5)
			orientar_a_cara(rubor, rad, rx, -0.08)
			rubor.scale = Vector3(1.3 * rb + 0.4, 0.9 * rb + 0.3, 0.12)
		if _d.get("pecas", false):                   # pecas sobre la nariz y mejillas
			for k in range(5):
				var px: float = (0.04 + 0.025 * k) * lado
				var py: float = -0.045 + 0.012 * ((k * 7) % 3)
				_m(esfera(0.008), _d["piel"].darkened(0.3), Vector3(px, py, _sz(rad, px, py) - 0.001), cabeza, 0.8)
	var ne: Vector3 = _d["nariz"]
	var nar := _m(esfera(0.04), _d["piel"].darkened(0.12), Vector3(0, -0.04 - 0.02 * (ne.y - 1.0), _sz(rad, 0, -0.04) - 0.012 * ne.z), cabeza, 0.4)
	nar.scale = ne
	var bo: Vector3 = _d["boca"]
	boca = MeshInstance3D.new()
	boca.material_override = _mat(_d["boca_color"], 0.4)
	cabeza.add_child(boca)
	_boca_c = Vector2(_d.get("boca_x", 0.0), -0.15)
	_boca_rot = _d.get("boca_rot", 0.0)
	_poner_boca(bo.x, bo.y, bo.z)
	if _d.get("sudor", false):                       # gotica de sudor nervioso en la sien
		var gota := _m(esfera(0.03), Color("8fd3ff"), Vector3(rad.x * 0.72, 0.17, _sz(rad, rad.x * 0.72, 0.17) - 0.01), cabeza, 0.1)
		orientar_a_cara(gota, rad, rad.x * 0.72, 0.17)
		gota.scale = Vector3(0.75, 1.3, 0.5)
		_m(esfera(0.012), Color("8fd3ff"), Vector3(rad.x * 0.72, 0.205, _sz(rad, rad.x * 0.72, 0.205) - 0.008), cabeza, 0.1)
	if _d.get("bigote", false):                      # bigote fino, enrulado en las puntas
		for lado in [-1, 1]:
			var bg := MeshInstance3D.new()
			bg.mesh = arco_sobre(rad, 0.045 * lado, -0.112, 0.075, 0.018, 0.02, -16.0 * lado, 0.012)
			bg.material_override = _mat(_d["pelo"], 0.6)
			cabeza.add_child(bg)
	if _d.get("gafas", false):
		_gafas(rad)
	if _d.get("gafas_exoticas", false):
		_gafas_exoticas(rad)
	_cab_base = _d.get("inclina", Vector3.ZERO)
	cabeza.rotation_degrees = _cab_base


## Lentes redondos de montura oscura: aros alrededor de los ojos, puente y patillas.
func _gafas(rad: Vector3) -> void:
	var mont := Color("20232a")
	var ojo_t: Vector2 = _d["ojo"]
	for lado in [-1, 1]:
		var ox: float = _d["ojo_sep"] * lado
		var aro := TorusMesh.new()
		aro.inner_radius = 0.058
		aro.outer_radius = 0.07
		aro.rings = 28
		var mi := MeshInstance3D.new()
		mi.mesh = aro
		mi.material_override = _mat(mont, 0.4)
		mi.rotation_degrees.x = 90
		mi.position = Vector3(ox, 0.02, _sz(rad, ox, 0.02) - 0.012)
		mi.scale = Vector3(1, 0.5, 1)
		cabeza.add_child(mi)
		# patilla hacia la oreja
		var x0: float = ox + lado * 0.068
		var z0: float = _sz(rad, x0, 0.03)
		var x1: float = lado * rad.x * 0.985
		var z1 := 0.03
		var largo := Vector2(x1 - x0, z1 - z0).length()
		var pat := _m(caja(0.012, 0.012, largo), mont, Vector3((x0 + x1) / 2.0, 0.03, (z0 + z1) / 2.0 - 0.006), cabeza, 0.4)
		pat.rotation.y = atan2(x1 - x0, z1 - z0)
	_m(caja(0.04, 0.012, 0.012), mont, Vector3(0, 0.035, _sz(rad, 0, 0.035) - 0.015), cabeza, 0.4)   # puente


## Lentes exoticos: marcos hexagonales GRANDES de color naranja intenso con
## cristales tintados de amarillo y un puente grueso.
func _gafas_exoticas(rad: Vector3) -> void:
	var mont := Color("e8552c")
	var cristal := StandardMaterial3D.new()
	cristal.albedo_color = Color(1.0, 0.78, 0.2, 0.42)
	cristal.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cristal.roughness = 0.1
	for lado in [-1, 1]:
		var ox: float = _d["ojo_sep"] * lado
		var aro := TorusMesh.new()
		aro.inner_radius = 0.07
		aro.outer_radius = 0.1
		aro.rings = 6                                 # 6 lados = hexagono
		aro.ring_segments = 6
		var mi := MeshInstance3D.new()
		mi.mesh = aro
		mi.material_override = _mat(mont, 0.35)
		mi.rotation_degrees = Vector3(90, 0, 0)
		mi.position = Vector3(ox, 0.02, _sz(rad, ox, 0.02) - 0.02)
		mi.scale = Vector3(1, 0.4, 1)
		cabeza.add_child(mi)
		var lente := CylinderMesh.new()
		lente.top_radius = 0.086
		lente.bottom_radius = 0.086
		lente.height = 0.006
		lente.radial_segments = 6
		var li := MeshInstance3D.new()
		li.mesh = lente
		li.material_override = cristal
		li.rotation_degrees.x = 90
		li.position = Vector3(ox, 0.02, _sz(rad, ox, 0.02) - 0.021)
		cabeza.add_child(li)
		var x0: float = ox + lado * 0.095
		var z0: float = _sz(rad, x0, 0.03)
		var x1: float = lado * rad.x * 0.985
		var largo := Vector2(x1 - x0, 0.03 - z0).length()
		var pat := _m(caja(0.016, 0.016, largo), mont, Vector3((x0 + x1) / 2.0, 0.03, (z0 + 0.03) / 2.0 - 0.006), cabeza, 0.4)
		pat.rotation.y = atan2(x1 - x0, 0.03 - z0)
	_m(caja(0.06, 0.02, 0.016), mont, Vector3(0, 0.04, _sz(rad, 0, 0.04) - 0.02), cabeza, 0.4)   # puente


# ---------------------------------------------------------------------------
#  Ropa: prendas armadas sobre el cuerpo (a ras del torso, sin flotar)
# ---------------------------------------------------------------------------

func _prenda(mesh: Mesh, color: Color, pos: Vector3, rot: Vector3 = Vector3.ZERO, rough: float = 0.7) -> MeshInstance3D:
	var mi := _m(mesh, color, pos, cuerpo, rough)
	mi.rotation_degrees = rot
	return mi


func _vestir() -> void:
	var id: String = _d["id"]
	var c1: Color = _d["ropa"]
	var c2: Color = _d["ropa2"]
	match id:
		"metachero":
			# camiseta de banda: aro con una X sobre el pecho, y cinturon con hebilla
			var aro := TorusMesh.new()
			aro.inner_radius = 0.062
			aro.outer_radius = 0.072
			var r := _prenda(aro, c2, Vector3(0, 0.46, _zt(0, 0.46) - 0.004), Vector3(90, 0, 0), 0.8)
			r.scale = Vector3(1, 0.4, 1)
			for sgn in [-1, 1]:
				var x := _prenda(arco(0.115, 0.0, 0.014, 0.25), c2, Vector3(0, 0.46, _zt(0, 0.46) - 0.006), Vector3(0, 0, 45 * sgn), 0.8)
			var cinto := TorusMesh.new()
			cinto.inner_radius = 0.246
			cinto.outer_radius = 0.262
			_prenda(cinto, Color("0e0e10"), Vector3(0, 0.03, 0), Vector3.ZERO, 0.5).scale = Vector3(_w, 1, 1)
			_prenda(caja(0.06, 0.05, 0.012), Color("c9c9d2"), Vector3(0, 0.03, -0.258), Vector3.ZERO, 0.2)
		"nerd":
			# camisa de botones: cuello, botones, bolsillo con lapiceros y cinturon
			for sgn in [-1, 1]:
				_prenda(caja(0.095, 0.035, 0.03), c2, Vector3(0.055 * sgn * _w, 0.7, _zt(0.055 * sgn, 0.7) - 0.01), Vector3(0, 0, -35 * sgn), 0.7)
			for k in range(4):
				_prenda(esfera(0.012), c2, Vector3(0, 0.58 - 0.14 * k, _zt(0, 0.58 - 0.14 * k) - 0.003), Vector3.ZERO, 0.4)
			_prenda(caja(0.09, 0.1, 0.01), c1.darkened(0.08), Vector3(-0.1 * _w, 0.46, _zt(-0.1, 0.46) - 0.004), Vector3.ZERO, 0.7)
			for k in range(3):
				var lap := CylinderMesh.new()
				lap.top_radius = 0.0055
				lap.bottom_radius = 0.0055
				lap.height = 0.07
				_prenda(lap, [Color("d93030"), Color("2a5ad9"), Color("1a1a1a")][k], Vector3((-0.123 + 0.022 * k) * _w, 0.5, _zt(-0.1, 0.46) - 0.012))
			var cinto := TorusMesh.new()
			cinto.inner_radius = 0.246
			cinto.outer_radius = 0.26
			_prenda(cinto, Color("4a3220"), Vector3(0, 0.03, 0), Vector3.ZERO, 0.5).scale = Vector3(_w, 1, 1)
			_prenda(caja(0.05, 0.04, 0.012), Color("d9c15a"), Vector3(0, 0.03, -0.256), Vector3.ZERO, 0.2)
		"gomela":
			# bata blanca abierta sobre blusa rosa, con solapas, bolsillo y estetoscopio
			var bata := _prenda(capsula(0.275, 0.82), c1, Vector3(0, 0.33, 0.005), Vector3.ZERO, 0.8)
			bata.scale = Vector3(_w * 1.04, 1, 1.04)
			_prenda(caja(0.15 * _w, 0.5, 0.012), c2, Vector3(0, 0.42, _zt(0, 0.42, 0.275) - 0.003), Vector3.ZERO, 0.7)       # blusa visible
			for sgn in [-1, 1]:
				_prenda(caja(0.1, 0.22, 0.02), c1, Vector3(0.085 * sgn * _w, 0.6, _zt(0.085 * sgn, 0.6, 0.275) - 0.007), Vector3(0, 0, 28 * sgn), 0.8)
			_prenda(caja(0.1, 0.09, 0.012), c1.darkened(0.06), Vector3(0.14 * _w, 0.2, _zt(0.14, 0.2, 0.275) - 0.004), Vector3.ZERO, 0.8)
			var cadera := CylinderMesh.new()
			cadera.top_radius = 0.265
			cadera.bottom_radius = 0.3
			cadera.height = 0.16
			cadera.radial_segments = 28
			_prenda(cadera, c1, Vector3(0, 0.0, 0.0), Vector3.ZERO, 0.8).scale = Vector3(_w, 1, 1)
			# estetoscopio: aro en el cuello, dos tubos y la campana
			var cuello := TorusMesh.new()
			cuello.inner_radius = 0.175
			cuello.outer_radius = 0.195
			_prenda(cuello, Color("23232a"), Vector3(0, 0.66, 0.0), Vector3.ZERO, 0.4).scale = Vector3(_w, 1, 1)
			for sgn in [-1, 1]:
				_prenda(capsula(0.011, 0.34), Color("23232a"), Vector3(0.06 * sgn * _w, 0.47, _zt(0.06, 0.47, 0.275) - 0.014), Vector3(0, 0, -10 * sgn), 0.4)
			var camp := CylinderMesh.new()
			camp.top_radius = 0.032
			camp.bottom_radius = 0.032
			camp.height = 0.018
			_prenda(camp, Color("c9ccd4"), Vector3(0.0, 0.29, _zt(0, 0.29, 0.275) - 0.014), Vector3(90, 0, 0), 0.2)
		"alterna":
			# chaqueta de cuero negra (tipo motociclista) sobre camiseta de banda gris
			var cue := _prenda(capsula(0.272, 0.82), c1, Vector3(0, 0.33, 0.005), Vector3.ZERO, 0.3)
			cue.scale = Vector3(_w * 1.03, 1, 1.04)
			_prenda(caja(0.13 * _w, 0.5, 0.012), c2, Vector3(0, 0.4, _zt(0, 0.4, 0.272) - 0.004), Vector3.ZERO, 0.8)       # camiseta visible
			for sgn in [-1, 1]:
				_prenda(caja(0.1, 0.26, 0.02), c1.lightened(0.04), Vector3(0.09 * sgn * _w, 0.58, _zt(0.09, 0.58, 0.272) - 0.008), Vector3(0, 0, 30 * sgn), 0.3)   # solapas
				for k in range(3):
					_prenda(esfera(0.011), Color("d0d0d8"), Vector3((0.07 + 0.012 * k) * sgn * _w, 0.64 - 0.05 * k, _zt(0.07, 0.64 - 0.05 * k, 0.272) - 0.018), Vector3.ZERO, 0.2)   # tachas
			# cierre diagonal plateado y bolsillos con cierre
			_prenda(caja(0.012, 0.5, 0.01), Color("c9c9d2"), Vector3(0.06 * _w, 0.3, _zt(0.06, 0.3, 0.272) - 0.012), Vector3(0, 0, 14), 0.2)
			for sgn in [-1, 1]:
				_prenda(caja(0.09, 0.014, 0.01), Color("c9c9d2"), Vector3(0.14 * sgn * _w, 0.14, _zt(0.14, 0.14, 0.272) - 0.011), Vector3(0, 0, 10 * sgn), 0.2)
			var cintura := CylinderMesh.new()
			cintura.top_radius = 0.272
			cintura.bottom_radius = 0.3
			cintura.height = 0.1
			cintura.radial_segments = 28
			_prenda(cintura, c1, Vector3(0, 0.0, 0.005), Vector3.ZERO, 0.3).scale = Vector3(_w * 1.03, 1, 1.04)   # banda inferior
		"artes":
			# cuello alto oversize verde oliva y collar largo con dije
			var rollo := TorusMesh.new()
			rollo.inner_radius = 0.1
			rollo.outer_radius = 0.17
			_prenda(rollo, c1, Vector3(0, 0.74, 0.0), Vector3.ZERO, 0.9).scale = Vector3(_w, 1.5, 1)
			var suel := _prenda(capsula(0.272, 0.82), c1, Vector3(0, 0.33, 0.005), Vector3.ZERO, 0.9)
			suel.scale = Vector3(_w * 1.03, 1, 1.04)           # sueter holgado
			var dob := CylinderMesh.new()
			dob.top_radius = 0.272
			dob.bottom_radius = 0.31
			dob.height = 0.1
			dob.radial_segments = 28
			_prenda(dob, c1.darkened(0.12), Vector3(0, 0.0, 0.005), Vector3.ZERO, 0.9).scale = Vector3(_w * 1.03, 1, 1.04)
			for sgn in [-1, 1]:
				_prenda(capsula(0.008, 0.28), Color("d9b44a"), Vector3(0.07 * sgn * _w, 0.58, _zt(0.07, 0.58, 0.272) - 0.012), Vector3(0, 0, -16 * sgn), 0.2)   # cadena en V
			_prenda(esfera(0.034), Color("d9b44a"), Vector3(0, 0.44, _zt(0, 0.44, 0.272) - 0.016), Vector3.ZERO, 0.2).scale = Vector3(1, 1.2, 0.5)
		"tierna":
			# sueter pastel con cuello bobo, botones, corazon y falda plisada
			for sgn in [-1, 1]:
				_prenda(esfera(0.05), c2, Vector3(0.07 * sgn * _w, 0.68, _zt(0.07, 0.68) - 0.012), Vector3.ZERO, 0.8).scale = Vector3(1.5, 0.55, 1.0)
			for k in range(3):
				_prenda(esfera(0.012), c2, Vector3(0, 0.56 - 0.12 * k, _zt(0, 0.56 - 0.12 * k) - 0.003), Vector3.ZERO, 0.4)
			for sgn in [-1, 1]:
				_prenda(esfera(0.022), Color("f06a92"), Vector3(0.019 * sgn, 0.47, _zt(0.019, 0.47) - 0.003), Vector3.ZERO, 0.6).scale = Vector3(1, 1, 0.4)
			var pris := PrismMesh.new()
			pris.size = Vector3(0.062, 0.055, 0.01)
			_prenda(pris, Color("f06a92"), Vector3(0, 0.438, _zt(0, 0.438) - 0.003), Vector3(0, 0, 180), 0.6)
			var falda := CylinderMesh.new()
			falda.top_radius = 0.265
			falda.bottom_radius = 0.37
			falda.height = 0.2
			falda.radial_segments = 20          # pocas caras = pliegues
			_prenda(falda, _d["pantalon"], Vector3(0, -0.04, 0.0), Vector3.ZERO, 0.8).scale = Vector3(_w, 1, 1)


# ---------------------------------------------------------------------------
#  Peinados (cada uno se arma sobre la forma exacta de la cabeza)
# ---------------------------------------------------------------------------

func _normal_en(rad: Vector3, pt: Vector3) -> Vector3:
	return Vector3(pt.x / (rad.x * rad.x), pt.y / (rad.y * rad.y), pt.z / (rad.z * rad.z)).normalized()


func _oreja(rad: Vector3, lado: int) -> void:
	var o := _m(esfera(0.06), _d["piel"], Vector3(rad.x * 0.98 * lado, -0.02, 0.03), cabeza, 0.4)
	o.scale = Vector3(0.5, 1.0, 0.8)


func _lazo(pos: Vector3, color: Color, lado: int) -> void:
	for s in [-1, 1]:
		var ala := _m(esfera(0.05), color, pos + Vector3(0.045 * s, 0.0, 0.0), cabeza, 0.5)
		ala.scale = Vector3(1.5, 0.95, 0.5)
		ala.rotation_degrees.z = 22 * s
	_m(esfera(0.026), color.darkened(0.2), pos, cabeza, 0.5)


func _peinado() -> void:
	var c: Color = _d["pelo"]
	var f: Vector3 = _d["cara"]
	var rad := Vector3(0.36 * f.x, 0.36 * f.y, 0.36 * f.z)
	match String(_d["id"]):
		"metachero":
			# lados rapados (barba de pelo oscura) y cresta verde de picos de frente a nuca
			for l in [-1, 1]:
				_oreja(rad, l)
			_casco_pelo(rad, c.darkened(0.55), {"puff": 1.012, "frente": 64.0, "lados": 78.0, "nuca": 98.0, "borde": 1.005})
			for i in range(15):
				var s := -1.0 + 2.0 * float(i) / 14.0
				var th := deg_to_rad(6.0 + (abs(s) * 46.0 if s < 0.0 else s * 104.0))   # al frente solo hasta la linea de la frente
				var ph := 0.0 if s < 0.0 else PI
				var pt := _punto(rad, 1.01, th, ph)
				var n := _normal_en(rad, pt)
				var largo := lerpf(0.33, 0.17, abs(s))
				_punta(pt, n + Vector3(0, 0.45, 0), largo, 0.062, c)
			# aretico de plata
			_m(esfera(0.017), Color("d6d6de"), Vector3(-rad.x * 0.99, -0.06, 0.04), cabeza, 0.2)
		"nerd":
			# corto, con raya al lado y un mechon rebelde
			for l in [-1, 1]:
				_oreja(rad, l)
			_casco_pelo(rad, c, {"puff": 1.07, "frente": 58.0, "lados": 84.0, "nuca": 104.0, "raya": 16.0})
			var pt := _punto(rad, 1.06, deg_to_rad(40.0), deg_to_rad(-25.0))
			_punta(pt, _normal_en(rad, pt) + Vector3(0, 0.6, -0.2), 0.13, 0.04, c)
		"gomela":
			# melena lacia larga: casco + cortinas laterales y espalda que siguen la cabeza
			_casco_pelo(rad, c, {"puff": 1.08, "frente": 56.0, "lados": 100.0, "nuca": 132.0, "raya": 10.0})
			for l in [-1, 1]:
				var cort := _m(capsula(0.085, 0.62), c, Vector3(rad.x * 0.93 * l, -0.22, 0.06), cabeza, 0.5)
				cort.scale = Vector3(0.8, 1.0, 1.35)
				cort.rotation_degrees.z = -3 * l
			var espalda := _m(capsula(0.2, 0.7), c, Vector3(0, -0.24, 0.16), cabeza, 0.5)
			espalda.scale = Vector3(1.35, 1.0, 0.55)
		"alterna":
			# bob asimetrico oscuro con RAYITOS turquesa: un lado largo, otro corto, flequillo ladeado
			var cfg := {"puff": 1.1, "frente": 52.0, "lados": 110.0, "nuca": 126.0, "raya": -20.0}
			var m: Color = _d["mechas"]
			_casco_pelo(rad, c, cfg)
			for ph in [-38.0, -12.0, 22.0, 52.0, 128.0, 200.0, 232.0]:
				_mecha(rad, cfg, deg_to_rad(ph), 6.0, m)
			var bob := _m(esfera(0.4), c, Vector3(0, -0.1, 0.07), cabeza, 0.55)
			bob.scale = Vector3(0.93, 0.5, 0.92)
			var largo := _m(capsula(0.09, 0.5), c, Vector3(-rad.x * 0.92, -0.2, 0.03), cabeza, 0.55)
			largo.scale = Vector3(0.8, 1.0, 1.3)
			var corto := _m(capsula(0.085, 0.3), c, Vector3(rad.x * 0.92, -0.1, 0.03), cabeza, 0.55)
			corto.scale = Vector3(0.8, 1.0, 1.3)
			_m(capsula(0.013, 0.34), m, Vector3(-rad.x * 0.92 - 0.01, -0.2, -0.085), cabeza, 0.55)      # rayitos en los mechones
			_m(capsula(0.013, 0.26), m, Vector3(-rad.x * 0.92 + 0.045, -0.2, -0.1), cabeza, 0.55)
			_m(capsula(0.012, 0.18), m, Vector3(rad.x * 0.92 + 0.01, -0.1, -0.085), cabeza, 0.55)
			_oreja(rad, 1)
		"artes":
			# melena ondulada con mono (mono de "hombre bun") y mechones sueltos
			for l in [-1, 1]:
				_oreja(rad, l)
			_casco_pelo(rad, c, {"puff": 1.1, "frente": 56.0, "lados": 92.0, "nuca": 112.0, "raya": 12.0, "ondas": 0.03})
			_m(esfera(0.12), c, Vector3(0, rad.y * 1.0, 0.16), cabeza, 0.55)
			_m(esfera(0.1), c, Vector3(0, rad.y * 1.08, 0.2), cabeza, 0.55)
			var liga := TorusMesh.new()
			liga.inner_radius = 0.085
			liga.outer_radius = 0.1
			_m(liga, Color("c0392b"), Vector3(0, rad.y * 0.93, 0.15), cabeza, 0.6).rotation_degrees.x = 35
		"tierna":
			# dos coletas altas con lazos rosados
			_casco_pelo(rad, c, {"puff": 1.08, "frente": 55.0, "lados": 96.0, "nuca": 114.0, "raya": 6.0})
			for l in [-1, 1]:
				var base := Vector3(rad.x * 0.86 * l, 0.14, 0.06)
				_m(esfera(0.09), c, base, cabeza, 0.55)
				var co := _m(capsula(0.075, 0.46), c, base + Vector3(0.06 * l, -0.24, 0.02), cabeza, 0.55)
				co.rotation_degrees.z = -8 * l
				_m(esfera(0.065), c, base + Vector3(0.09 * l, -0.5, 0.03), cabeza, 0.55)
				_lazo(base + Vector3(0.02 * l, 0.0, -0.075), Color("f06a92"), l)
## z de la superficie de la cara en (x, y) (la cara mira hacia -z).
func _sz(rad: Vector3, x: float, y: float) -> float:
	return -rad.z * sqrt(maxf(0.0, 1.0 - pow(x / rad.x, 2.0) - pow(y / rad.y, 2.0)))


## Linea fina oscura sobre la piel (arrugas).
func _linea(rad: Vector3, x: float, y: float, ancho: float, curva: float, rot: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = arco_sobre(rad, x, y, ancho, curva, 0.009, rot, 0.003)
	mi.material_override = _mat(_d["piel"].darkened(0.38), 0.7)
	cabeza.add_child(mi)


## Arrugas del mayor: frente, patas de gallo, ojeras y lineas de la sonrisa.
func _arrugas(rad: Vector3) -> void:
	for k in range(3):
		_linea(rad, 0.0, 0.2 + 0.06 * k, 0.26 - 0.04 * k, 0.012, 0.0)
	for l in [-1, 1]:
		var sep: float = _d["ojo_sep"]
		for k in range(3):
			_linea(rad, (sep + 0.1) * l, 0.02 + 0.025 * (k - 1), 0.05, 0.0, 22.0 * (k - 1) * l)
		_linea(rad, sep * l, -0.035, 0.09, -0.012, 0.0)                    # ojera
		_linea(rad, 0.1 * l, -0.09, 0.1, 0.022, 72.0 * l)                  # linea de la sonrisa


func _punto(rad: Vector3, k: float, th: float, ph: float) -> Vector3:
	return Vector3(rad.x * k * sin(th) * sin(ph), rad.y * k * cos(th), -rad.z * k * sin(th) * cos(ph))


## Pico de pelo (cono) clavado en la cabeza, apuntando hacia `dir`.
func _punta(pos: Vector3, dir: Vector3, largo: float, ancho: float, color: Color) -> void:
	var cono := CylinderMesh.new()
	cono.top_radius = 0.0
	cono.bottom_radius = ancho
	cono.height = largo
	cono.radial_segments = 10
	var mi := MeshInstance3D.new()
	mi.mesh = cono
	mi.material_override = _mat(color, 0.55)
	var d := dir.normalized()
	mi.transform = Transform3D(Basis(Quaternion(Vector3.UP, d)), pos + d * largo * 0.4)
	cabeza.add_child(mi)


## Limite (angulo desde la coronilla) del casco en la direccion `ph`; lo usa
## `_mecha` para seguir la misma linea de nacimiento que `_casco_pelo`.
func _lim_casco(cfg: Dictionary, ph: float) -> float:
	var th_f: float = deg_to_rad(cfg.get("frente", 60.0))
	var th_l: float = deg_to_rad(cfg.get("lados", 90.0))
	var th_n: float = deg_to_rad(cfg.get("nuca", 110.0))
	var raya: float = deg_to_rad(cfg.get("raya", 0.0))
	var cf := cos(ph)
	if cf >= 0.0:
		return lerpf(th_l, th_f + raya * sin(ph), pow(cf, 0.8))
	return lerpf(th_l, th_n, pow(-cf, 0.8))


## Rayito de otro color pegado sobre el casco de pelo: una tira angosta que
## sigue la curva del pelo desde la coronilla hasta casi la linea de nacimiento.
func _mecha(rad: Vector3, cfg: Dictionary, ph: float, ancho_deg: float, color: Color) -> void:
	var puff: float = cfg.get("puff", 1.08)
	var borde: float = cfg.get("borde", 1.015)
	var lim := _lim_casco(cfg, ph)
	var dph := deg_to_rad(ancho_deg) * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 14
	for i in range(n):
		for q in [[i, -1], [i + 1, -1], [i + 1, 1], [i, -1], [i + 1, 1], [i, 1]]:
			var u: float = lerpf(0.12, 0.93, float(q[0]) / n)
			var th: float = u * lim
			var uu: float = th / lim
			var k: float = lerpf(puff, borde, smoothstep(0.55, 1.0, uu)) + 0.006
			var pos := _punto(rad, k, th, ph + dph * q[1])
			st.set_normal(Vector3(pos.x / (rad.x * rad.x), pos.y / (rad.y * rad.y), pos.z / (rad.z * rad.z)).normalized())
			st.add_vertex(pos)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := _mat(color, 0.5)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	cabeza.add_child(mi)


## Casco de pelo: la mitad de arriba de un elipsoide un poco mayor que la cabeza,
## recortada por una LINEA DE NACIMIENTO (angulo desde la coronilla) que depende
## de hacia donde mire: `frente`, `lados` y `nuca` en grados. Cerca del borde el
## casco baja hasta tocar la cabeza, asi no queda flotando ni se ve "pegado".
##   puff   grosor/volumen del pelo      raya   asimetria de la linea de la frente
##   minimo angulo desde donde empieza (deja la coronilla pelada)
##   atras  solo detras de las orejas (calvo arriba)
##   ondas  rizos/abultamientos          borde  grosor en el borde (1 = a ras)
func _casco_pelo(rad: Vector3, color: Color, cfg: Dictionary) -> void:
	var puff: float = cfg.get("puff", 1.08)
	var th_f: float = deg_to_rad(cfg.get("frente", 60.0))
	var th_l: float = deg_to_rad(cfg.get("lados", 90.0))
	var th_n: float = deg_to_rad(cfg.get("nuca", 110.0))
	var th_0: float = deg_to_rad(cfg.get("minimo", 0.0))
	var raya: float = deg_to_rad(cfg.get("raya", 0.0))
	var ondas: float = cfg.get("ondas", 0.0)
	var borde: float = cfg.get("borde", 1.015)
	var cols := 56
	var filas := 16
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: Array = []
	var nrm: Array = []
	var vacia: Array = []      # columnas sin pelo (grosor casi cero)
	for j in range(cols + 1):
		var ph := TAU * float(j) / cols            # 0 = frente (-z), PI/2 = +x
		var cf := cos(ph)
		var lim := th_l
		if cfg.get("atras", false):
			lim = lerpf(th_0, th_n, smoothstep(-0.15, 0.45, -cf))      # solo herradura detras de las orejas
		elif cf >= 0.0:
			lim = lerpf(th_l, th_f + raya * sin(ph), pow(cf, 0.8))
		else:
			lim = lerpf(th_l, th_n, pow(-cf, 0.8))
		var fila: Array = []
		var nfila: Array = []
		for i in range(filas + 1):
			var u := float(i) / filas
			var th := lerpf(th_0, lim, u)
			var k := lerpf(puff, borde, smoothstep(0.55, 1.0, u))
			if ondas > 0.0:
				k += ondas * sin(ph * 9.0) * sin(th * 9.0) * (1.0 - smoothstep(0.8, 1.0, u))
			var pos := Vector3(rad.x * k * sin(th) * sin(ph), rad.y * k * cos(th), -rad.z * k * sin(th) * cos(ph))
			fila.append(pos)
			nfila.append(Vector3(pos.x / (rad.x * rad.x), pos.y / (rad.y * rad.y), pos.z / (rad.z * rad.z)).normalized())
		pts.append(fila)
		nrm.append(nfila)
		vacia.append(lim - th_0 < 0.06)
	for j in range(cols):
		if vacia[j] or vacia[j + 1]:
			continue
		for i in range(filas):
			var idx := [[j, i], [j, i + 1], [j + 1, i + 1], [j, i], [j + 1, i + 1], [j + 1, i]]
			for q in idx:
				st.set_normal(nrm[q[0]][q[1]])
				st.add_vertex(pts[q[0]][q[1]])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := _mat(color, 0.55)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	cabeza.add_child(mi)


func _nuevo_tween() -> Tween:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	return _tween


## Sorpresa exagerada: boca en "o" y temblor de cabeza.
func susto() -> void:
	_quitar_dientes()
	cabeza.rotation_degrees = _cab_base                 # parte siempre de la pose base (no acumula giros)
	boca.mesh = disco_sobre(_rad, _boca_c.x, _boca_c.y - 0.01, 0.042, 0.055)         # boca abierta en "o"
	var t := _nuevo_tween()
	for i in range(8):
		t.tween_property(cabeza, "rotation_degrees:z", 6.0 if i % 2 == 0 else -6.0, 0.04)
	t.tween_property(cabeza, "rotation_degrees:z", _cab_base.z, 0.05)


## Alivio (click sin bala): suspiro con la cabeza hacia abajo.
func alivio() -> void:
	_quitar_dientes()
	cabeza.rotation_degrees = _cab_base
	_poner_boca(_d["boca"].x * 1.2, 0.04, 0.03)
	var t := _nuevo_tween()
	t.tween_property(cabeza, "rotation_degrees:x", 22.0, 0.3)
	t.tween_property(cabeza, "rotation_degrees:x", _cab_base.x, 0.4)


## La boca: una cinta curva apoyada en la cara, en el centro `_boca_c` y girada `_boca_rot`.
func _poner_boca(ancho: float, curva: float, g: float) -> void:
	boca.mesh = arco_sobre(_rad, _boca_c.x, _boca_c.y, ancho, curva, g, _boca_rot, 0.004)


func _quitar_dientes() -> void:
	if dientes:
		dientes.queue_free()
		dientes = null


func _boca_normal() -> void:
	var bo: Vector3 = _d["boca"]
	_quitar_dientes()
	_poner_boca(bo.x, bo.y, bo.z)


## Devuelve la cara a su estado de siempre despues de cualquier animacion: corta el tween
## en curso, boca y cabeza en su sitio, sin dientes, y los ojos abiertos.
func normal() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_boca_normal()
	boca.visible = true
	cabeza.rotation_degrees = _cab_base
	cerrar_ojos(false)


## Se cae de espaldas con la silla (la bandera de "BANG", nada de sangre).
func caer() -> void:
	var t := _nuevo_tween().set_parallel(true)
	t.tween_method(_girar_caida, 0.0, 1.0, 1.0)
	for br in brazos:                                         # los brazos se agitan y quedan abiertos
		var tb := create_tween()
		tb.tween_property(br, "rotation_degrees:x", 150.0, 0.4)
		tb.tween_property(br, "rotation_degrees:x", 95.0, 0.5)


const PIVOTE_CAIDA := Vector3(0, 0, 0.5)       # detras del butaco: ahi se apoya la espalda al caer
const PIVOTE_BUTACO := Vector3(0, 0, 0.2)


## u: 0..1. El cuerpo gira hacia atras (+z) sobre un punto del suelo detras del butaco,
## asi termina acostado de espaldas SOBRE el piso (nunca por debajo) y el butaco se
## vuelca hacia atras. Un rebotito al final.
func _girar_caida(u: float) -> void:
	var e := u * u * (3.0 - 2.0 * u)
	var ang := deg_to_rad(92.0 * e + (4.0 * sin(u * PI * 3.0) * u if u > 0.7 else 0.0))
	var b := Basis(Vector3.RIGHT, ang)
	silla.transform = Transform3D(b, PIVOTE_CAIDA - b * PIVOTE_CAIDA)
	if _butaco != null:
		var ab := Basis(Vector3.RIGHT, deg_to_rad(88.0 * e))
		_butaco.transform = Transform3D(ab, PIVOTE_BUTACO - ab * PIVOTE_BUTACO)


## Brinquitos de alegria con los brazos arriba.
func festejar() -> void:
	var t := _nuevo_tween()
	for i in range(3):
		t.tween_property(cuerpo, "position:y", 0.75, 0.15)
		t.tween_property(cuerpo, "position:y", 0.55, 0.15)
	for b in brazos:
		b.rotation_degrees.x = 160.0


## Levanta el brazo derecho apuntando al frente (quien dispara) o lo baja.
func apuntar_brazo(si: bool, dur: float = 0.4) -> void:
	var t := create_tween()
	var q := Quaternion(Vector3.RIGHT, deg_to_rad(90.0)) if si else Quaternion.IDENTITY
	t.tween_property(brazos[1], "quaternion", q, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Gira el cuerpo entero (tronco y piernas, sobre el butaco) para quedar de frente a un
## punto del mundo, y no solo el brazo. Llamarlo ANTES de apuntar_brazo_hacia.
func girar_hacia(p_mundo: Vector3, dur: float = 0.6) -> void:
	var d := p_mundo - global_position
	d.y = 0.0
	if d.length() < 0.01:
		return
	# Su frente normal es -z local; el yaw global que mira en la direccion d es atan2(-d.x, -d.z).
	_yaw_silla = wrapf(atan2(-d.x, -d.z) - rotation.y, -PI, PI)
	create_tween().tween_property(silla, "rotation:y", _yaw_silla, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


## Vuelve el cuerpo a mirar al centro de la mesa (tras apuntar).
func girar_al_frente(dur: float = 0.6) -> void:
	_yaw_silla = 0.0
	create_tween().tween_property(silla, "rotation:y", 0.0, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


## Transformacion global del torso con el giro final ya aplicado (el giro se anima, pero
## el brazo debe apuntar calculando desde donde va a quedar el cuerpo).
func _cuerpo_final() -> Transform3D:
	return global_transform * Transform3D(Basis(Vector3.UP, _yaw_silla), silla.position) * cuerpo.transform


## Gira el brazo derecho para que la mano apunte hacia `p_mundo` (el brazo es rigido:
## la mano queda a 0.56 del hombro, en esa direccion). Devuelve la transformacion
## GLOBAL final del brazo, para colocar lo que sostiene en la mano.
func apuntar_brazo_hacia(p_mundo: Vector3, dur: float = 0.8) -> Transform3D:
	var b: Node3D = brazos[1]
	var torso := _cuerpo_final()
	var hombro: Vector3 = torso * b.position
	var d_local: Vector3 = torso.basis.orthonormalized().inverse() * (p_mundo - hombro).normalized()
	var q := Quaternion(Vector3.DOWN, d_local)
	var t := create_tween()
	t.tween_property(b, "quaternion", q, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	return torso * Transform3D(Basis(q), b.position)


## Cara de felicidad total: sonrisa enorme (pantalla del ganador).
func feliz() -> void:
	var bo: Vector3 = _d["boca"]
	var ancho := minf(bo.x * 1.35, 0.23)                  # sonrisa abierta: ancha pero dentro de la cara
	_poner_boca(ancho, 0.05, 0.055)
	_quitar_dientes()
	dientes = MeshInstance3D.new()                        # fila de dientes pegada al borde de arriba de la boca
	dientes.mesh = arco_sobre(_rad, _boca_c.x, _boca_c.y + 0.0105, ancho * 0.82, 0.05 * 0.82, 0.02, _boca_rot, 0.006)
	dientes.material_override = _mat(Color("fafafa"), 0.3)
	cabeza.add_child(dientes)
	cabeza.rotation_degrees = _cab_base + Vector3(-6, 0, 0)


## Cierra (o abre) los ojos del todo, p. ej. cuando le apuntan: el ojo se esconde y aparece
## la linea del ojo cerrado.
func cerrar_ojos(si: bool) -> void:
	for pa in parpados:
		pa.visible = si
		for o in pa.get_meta("ojo"):
			(o as Node3D).visible = not si


func parpadear() -> void:
	cerrar_ojos(true)
	var t := create_tween()
	t.tween_interval(0.08)
	t.tween_callback(func() -> void: cerrar_ojos(false))


## Resalta al jugador con el turno.
func resaltar(si: bool) -> void:
	var t := create_tween()
	t.tween_property(cuerpo, "scale", Vector3.ONE * (1.07 if si else 1.0), 0.15)
