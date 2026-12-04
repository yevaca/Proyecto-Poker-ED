class_name Personaje
extends Node3D
## Personaje con estetica de avatar de consola de juegos de fiesta (estilo "Mii"),
## de diseno PROPIO: cabeza grande y lisa, ojos de punto, cejas marcadas, nariz
## pequena, sonrisa simple, manos redondas sin dedos, colores planos y limpios.
## Cinco disenos distintos (piel, pelo, ropa, forma de cara, cejas y nariz), sin
## accesorios. Se arma con formas basicas y se sienta en una silla.
##
## Animaciones (Tween): susto, alivio, caida de la silla, festejo y parpadeo.

const DISENOS := [
	# Cada diseno cambia: piel, pelo, ropa, forma de la cara y los RASGOS: ojos (tamano
	# `ojo`, inclinacion `ojo_inc` y separacion `ojo_sep`), cejas (grosor `ceja`, largo
	# `ceja_len`, angulo `ceja_ang`), nariz (escala `nariz`) y boca (ancho, curva de
	# la sonrisa y grosor). `arrugas` solo para el mayor.
	{"piel": Color("f6c9a4"), "ropa": Color("e8453c"), "pantalon": Color("2f3140"), "pelo": Color("3a2416"), "peinado": 0,
		"cara": Vector3(1.0, 1.0, 0.95), "ojo": Vector2(1.0, 1.5), "ojo_inc": 0.0, "ojo_sep": 0.12,
		"ceja": 1.0, "ceja_len": 1.0, "ceja_ang": 8.0, "nariz": Vector3(1.0, 0.8, 0.8), "boca": Vector3(0.16, 0.04, 0.03)},
	{"piel": Color("e0a57d"), "ropa": Color("2d7fd3"), "pantalon": Color("3b3a46"), "pelo": Color("e5b53a"), "peinado": 1,
		"cara": Vector3(1.08, 0.97, 0.95), "ojo": Vector2(1.35, 1.75), "ojo_inc": 0.0, "ojo_sep": 0.135,
		"ceja": 0.45, "ceja_len": 1.15, "ceja_ang": 4.0, "nariz": Vector3(0.7, 1.15, 0.8), "boca": Vector3(0.25, 0.07, 0.035)},
	{"piel": Color("fbe0cc"), "ropa": Color("3fae5a"), "pantalon": Color("4b3b5c"), "pelo": Color("b53a6a"), "peinado": 2,
		"cara": Vector3(0.96, 1.06, 0.95), "ojo": Vector2(1.35, 0.55), "ojo_inc": 14.0, "ojo_sep": 0.125,
		"ceja": 0.5, "ceja_len": 1.0, "ceja_ang": 12.0, "nariz": Vector3(0.55, 0.55, 0.55), "boca": Vector3(0.1, 0.03, 0.025)},
	{"piel": Color("a86b4a"), "ropa": Color("f0a02b"), "pantalon": Color("26262e"), "pelo": Color("17171c"), "peinado": 3,
		"cara": Vector3(1.04, 1.0, 0.95), "ojo": Vector2(0.75, 1.1), "ojo_inc": 0.0, "ojo_sep": 0.135,
		"ceja": 1.5, "ceja_len": 1.1, "ceja_ang": 6.0, "nariz": Vector3(1.75, 0.6, 0.9), "boca": Vector3(0.15, 0.008, 0.032)},
	{"piel": Color("eab894"), "ropa": Color("8b5fd6"), "pantalon": Color("2c3e50"), "pelo": Color("8a8d93"), "peinado": 4,
		"cara": Vector3(1.0, 1.04, 0.95), "ojo": Vector2(0.85, 0.8), "ojo_inc": -12.0, "ojo_sep": 0.12,
		"ceja": 1.2, "ceja_len": 1.35, "ceja_ang": -4.0, "nariz": Vector3(0.8, 2.3, 1.0), "boca": Vector3(0.12, 0.0, 0.025), "arrugas": true},
]

var diseno := 0
var cuerpo: Node3D          # torso + cabeza + brazos (pivote en la cadera)
var cabeza: Node3D
var boca: MeshInstance3D
var parpados: Array = []
var brazos: Array = []
var piernas: Array = []
var silla: Node3D
var _tween: Tween
var _d: Dictionary


func _init(p_diseno: int = 0) -> void:
	diseno = p_diseno % DISENOS.size()
	_d = DISENOS[diseno]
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


func _construir() -> void:
	# --- silla de madera de restaurante ---
	silla = Node3D.new()
	add_child(silla)
	var madera := Color("6b4430")
	_m(caja(0.62, 0.07, 0.62), madera, Vector3(0, 0.46, 0), silla, 0.9)
	_m(caja(0.62, 0.7, 0.07), madera, Vector3(0, 0.85, 0.29), silla, 0.9)
	for dx in [-0.27, 0.27]:
		for dz in [-0.27, 0.27]:
			_m(caja(0.06, 0.46, 0.06), madera.darkened(0.25), Vector3(dx, 0.23, dz), silla, 0.9)
	# --- piernas sentadas: muslo horizontal y espinilla hacia abajo ---
	for lado in [-1, 1]:
		var p := Node3D.new()
		p.position = Vector3(0.13 * lado, 0.58, 0.05)
		silla.add_child(p)
		_m(capsula(0.1, 0.5), _d["pantalon"], Vector3(0, 0, -0.2), p).rotation_degrees.x = 90
		var esp := _m(capsula(0.09, 0.5), _d["pantalon"], Vector3(0, -0.22, -0.42), p)
		_m(esfera(0.11), Color("e8e8e8"), Vector3(0, -0.46, -0.45), p).scale = Vector3(1, 0.7, 1.3)  # zapato
		piernas.append(p)
		esp.name = "esp"
	# --- cuerpo ---
	cuerpo = Node3D.new()
	cuerpo.position = Vector3(0, 0.55, 0.05)
	silla.add_child(cuerpo)
	_m(capsula(0.25, 0.78), _d["ropa"], Vector3(0, 0.36, 0), cuerpo)
	for lado in [-1, 1]:   # brazos colgando a los costados
		var b := Node3D.new()
		b.position = Vector3(0.31 * lado, 0.68, 0)
		cuerpo.add_child(b)
		_m(capsula(0.065, 0.5), _d["ropa"].darkened(0.08), Vector3(0.015 * lado, -0.26, 0), b).rotation_degrees.z = 3 * lado
		_m(esfera(0.1), Color("fafafa"), Vector3(0.03 * lado, -0.56, 0), b)   # mano redonda (guante liso)
		brazos.append(b)
	# --- cabeza ---
	cabeza = Node3D.new()
	cabeza.position = Vector3(0, 1.1, 0)
	cuerpo.add_child(cabeza)
	var cara: MeshInstance3D = _m(esfera(0.36), _d["piel"], Vector3.ZERO, cabeza, 0.4)
	cara.scale = _d["cara"]
	var f: Vector3 = _d["cara"]
	var rad := Vector3(0.36 * f.x, 0.36 * f.y, 0.36 * f.z)
	var ojo_t: Vector2 = _d["ojo"]
	var oy := 0.02
	var mat_ceja := _mat(_d["pelo"].darkened(0.2), 0.6)
	for lado in [-1, 1]:
		var ox: float = _d["ojo_sep"] * lado
		var ojo := _m(esfera(0.035), Color("111111"), Vector3(ox, oy, _sz(rad, ox, oy) - 0.004), cabeza, 0.2)
		ojo.scale = Vector3(ojo_t.x, ojo_t.y, 0.5)
		ojo.rotation_degrees.z = _d["ojo_inc"] * lado
		var pa := _m(esfera(0.05 * maxf(ojo_t.x, maxf(ojo_t.y * 0.67, 1.0))), _d["piel"],
				Vector3(ox, oy + 0.075, _sz(rad, ox, oy + 0.075) - 0.003), cabeza, 0.4)
		pa.scale = Vector3(1, 0.05, 0.6)     # parpado: abierto = aplastado
		pa.set_meta("y_abierto", oy + 0.075)
		pa.set_meta("y_cerrado", oy + 0.01)
		parpados.append(pa)
		var cy: float = oy + 0.035 * ojo_t.y + 0.045
		var ce := MeshInstance3D.new()
		ce.mesh = arco(0.16 * _d["ceja_len"], -0.012, 0.03 * _d["ceja"], 0.32)
		ce.material_override = mat_ceja
		ce.position = Vector3(ox, cy, _sz(rad, ox, cy) - 0.004)
		ce.rotation_degrees.z = -_d["ceja_ang"] * lado
		cabeza.add_child(ce)
	var ne: Vector3 = _d["nariz"]
	var nar := _m(esfera(0.04), _d["piel"].darkened(0.12), Vector3(0, -0.04 - 0.02 * (ne.y - 1.0), _sz(rad, 0, -0.04) - 0.012 * ne.z), cabeza, 0.4)
	nar.scale = ne
	var bo: Vector3 = _d["boca"]
	boca = MeshInstance3D.new()
	boca.mesh = arco(bo.x, bo.y, bo.z, 0.32)
	boca.material_override = _mat(Color("7a1f2b"), 0.4)
	boca.position = Vector3(0, -0.15, _sz(rad, 0, -0.15) - 0.004)
	cabeza.add_child(boca)
	if _d.get("arrugas", false):
		_arrugas(rad)
	_peinado()


## Pelo de cada diseno. Casi todos se arman con un "casco" de pelo que sigue la
## forma EXACTA de la cabeza y termina en una linea de nacimiento limpia (ver
## _casco_pelo); luego se le agregan detalles (coletas, rizos, etc.).
## z de la superficie de la cara en (x, y) (la cara mira hacia -z).
func _sz(rad: Vector3, x: float, y: float) -> float:
	return -rad.z * sqrt(maxf(0.0, 1.0 - pow(x / rad.x, 2.0) - pow(y / rad.y, 2.0)))


## Linea fina oscura sobre la piel (arrugas).
func _linea(rad: Vector3, x: float, y: float, ancho: float, curva: float, rot: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = arco(ancho, curva, 0.009, 0.32)
	mi.material_override = _mat(_d["piel"].darkened(0.38), 0.7)
	mi.position = Vector3(x, y, _sz(rad, x, y) - 0.003)
	mi.rotation_degrees.z = rot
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


func _peinado() -> void:
	var c: Color = _d["pelo"]
	var f: Vector3 = _d["cara"]
	var rad := Vector3(0.36 * f.x, 0.36 * f.y, 0.36 * f.z)      # radios de la cabeza
	# Orejas (las ve quien lleva el pelo corto).
	if int(_d["peinado"]) in [0, 4]:
		for l in [-1, 1]:
			var o := _m(esfera(0.06), _d["piel"], Vector3(rad.x * 0.98 * l, -0.02, 0.03), cabeza, 0.4)
			o.scale = Vector3(0.5, 1.0, 0.8)
	match int(_d["peinado"]):
		0:   # corto con raya al lado
			_casco_pelo(rad, c, {"puff": 1.07, "frente": 58.0, "lados": 84.0, "nuca": 104.0, "raya": 14.0})
		1:   # media melena
			_casco_pelo(rad, c, {"puff": 1.1, "frente": 57.0, "lados": 118.0, "nuca": 135.0, "raya": -8.0})
			var rng := RandomNumberGenerator.new()
			rng.seed = 11
			for i in range(24):          # picos en la coronilla
				var th := deg_to_rad(rng.randf_range(8.0, 62.0))
				var ph := rng.randf() * TAU
				if cos(ph) > 0.4:
					th = minf(th, deg_to_rad(42.0))
				var pt := _punto(rad, 1.07, th, ph)
				var n := Vector3(pt.x / (rad.x * rad.x), pt.y / (rad.y * rad.y), pt.z / (rad.z * rad.z)).normalized()
				_punta(pt, n + Vector3(0, 0.25, 0), 0.17, 0.055, c)
			for i in range(7):           # flequillo en picos hacia adelante
				var ph := deg_to_rad(-48.0 + 16.0 * i)
				var pt := _punto(rad, 1.06, deg_to_rad(54.0), ph)
				_punta(pt, Vector3(sin(ph) * 0.5, -0.25, -1.0), 0.14, 0.05, c)
			for i in range(12):          # puntas picudas en el borde de abajo
				var ph := deg_to_rad(70.0 + 18.0 * i)
				var pt := _punto(rad, 1.1, deg_to_rad(114.0), ph)
				var n2 := Vector3(pt.x / (rad.x * rad.x), 0.0, pt.z / (rad.z * rad.z)).normalized()
				_punta(pt, n2 * 0.6 + Vector3(0, -1.0, 0), 0.15, 0.05, c)
		2:   # dos coletas
			_casco_pelo(rad, c, {"puff": 1.08, "frente": 56.0, "lados": 94.0, "nuca": 128.0})
			for l in [-1, 1]:
				var co := _m(capsula(0.085, 0.5), c, Vector3(rad.x * 0.95 * l, -0.12, 0.1), cabeza, 0.6)
				co.rotation_degrees.z = -14 * l
				var pu := _m(esfera(0.085), c, Vector3(rad.x * 0.88 * l, 0.12, 0.1), cabeza, 0.6)
				pu.scale = Vector3(1, 1, 1)
		3:   # rizos (afro)
			_casco_pelo(rad, c, {"puff": 1.3, "frente": 52.0, "lados": 104.0, "nuca": 136.0, "ondas": 0.035, "borde": 1.02})
			var rg := RandomNumberGenerator.new()
			rg.seed = 5
			for i in range(40):          # rizos sueltos que rompen la silueta de casco
				var th := deg_to_rad(rg.randf_range(18.0, 102.0))
				var ph := rg.randf() * TAU
				if cos(ph) > 0.35 and th > deg_to_rad(44.0):
					th = deg_to_rad(rg.randf_range(18.0, 44.0))
				var k := 1.26 if th < deg_to_rad(70.0) else 1.16
				_m(esfera(rg.randf_range(0.085, 0.12)), c, _punto(rad, k, th, ph), cabeza, 0.6)
			for i in range(11):          # rizos pequenos en la linea de la frente
				var ph := deg_to_rad(-60.0 + 12.0 * i)
				_m(esfera(0.055), c, _punto(rad, 1.06, deg_to_rad(55.0), ph), cabeza, 0.6)
			for i in range(14):          # y en el borde de atras
				var ph := deg_to_rad(75.0 + 15.0 * i)
				_m(esfera(0.07), c, _punto(rad, 1.07, deg_to_rad(124.0), ph), cabeza, 0.6)
		4:   # calvo arriba, canoso a los lados
			_casco_pelo(rad, c, {"puff": 1.06, "frente": 78.0, "lados": 108.0, "nuca": 120.0, "minimo": 76.0, "atras": true})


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
	boca.mesh = arco(0.1, 0.0, 0.1, 0.32)
	var t := _nuevo_tween()
	for i in range(8):
		t.tween_property(cabeza, "rotation_degrees:z", 6.0 if i % 2 == 0 else -6.0, 0.04)
	t.tween_property(cabeza, "rotation_degrees:z", 0.0, 0.05)


## Alivio (click sin bala): suspiro con la cabeza hacia abajo.
func alivio() -> void:
	boca.mesh = arco(_d["boca"].x * 1.2, 0.06, 0.03, 0.32)
	var t := _nuevo_tween()
	t.tween_property(cabeza, "rotation_degrees:x", 22.0, 0.3)
	t.tween_property(cabeza, "rotation_degrees:x", 0.0, 0.4)


func _boca_normal() -> void:
	var bo: Vector3 = _d["boca"]
	boca.mesh = arco(bo.x, bo.y, bo.z, 0.32)


func normal() -> void:
	_boca_normal()
	cabeza.rotation_degrees = Vector3.ZERO


## Se cae de espaldas con la silla (la bandera de "BANG", nada de sangre).
func caer() -> void:
	var t := _nuevo_tween().set_parallel(true)
	t.tween_property(silla, "rotation_degrees:x", 100.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(silla, "position:y", -0.15, 0.7)
	for b in brazos:
		t.tween_property(b, "rotation_degrees:x", 150.0, 0.4)


## Brinquitos de alegria con los brazos arriba.
func festejar() -> void:
	var t := _nuevo_tween()
	for i in range(3):
		t.tween_property(cuerpo, "position:y", 0.75, 0.15)
		t.tween_property(cuerpo, "position:y", 0.55, 0.15)
	for b in brazos:
		b.rotation_degrees.x = 160.0


## Levanta el brazo derecho apuntando al frente (quien dispara) o lo baja.
func apuntar_brazo(si: bool) -> void:
	var t := create_tween()
	t.tween_property(brazos[1], "rotation_degrees:x", 90.0 if si else 0.0, 0.4)


## Cierra (o abre) los ojos del todo, p. ej. cuando le apuntan.
func cerrar_ojos(si: bool) -> void:
	for pa in parpados:
		pa.scale.y = 1.0 if si else 0.05
		pa.position.y = pa.get_meta("y_cerrado") if si else pa.get_meta("y_abierto")


func parpadear() -> void:
	var t := create_tween()
	for p in parpados:
		t.parallel().tween_property(p, "scale:y", 1.0, 0.06)
	for p in parpados:
		t.parallel().tween_property(p, "scale:y", 0.05, 0.08).set_delay(0.08)


## Resalta al jugador con el turno.
func resaltar(si: bool) -> void:
	var t := create_tween()
	t.tween_property(cuerpo, "scale", Vector3.ONE * (1.07 if si else 1.0), 0.15)
