class_name Entorno
extends Node3D
## El mundo alrededor de la zona de juego, siguiendo el plano del lugar real
## (salida de la 30, Universidad Nacional):
##  - arriba: la reja negra del campus, que sube en diagonal hasta la porteria, y
##    muchos arboles detras (el campus), con una alameda enorme que arranca en la porteria;
##  - a la izquierda: escaleras y rampa del puente peatonal, que cruza la avenida en diagonal;
##  - al lado de los jugadores: un edificio cuadrado cubierto de murales, avisos y afiches;
##  - abajo: un tramo de anden, la avenida con trafico y, al otro lado, locales
##    pequenos de distintos tamanos y oficios.
## Asi, cuando la camara se mueve en las cinematicas, siempre hay algo de fondo.

var _vehiculos: Array = []    # {"n": Node3D, "v": velocidad, "min", "max", "eje"}
var _peatones: Array = []     # igual, con "fase" para el balanceo al caminar
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _tex_conc: ImageTexture   # concreto con pegatinas (se reutiliza)

const HUECO_X0 := 18.9        # donde empieza la porteria sobre la reja
const HUECO_X1 := 33.1        # donde termina el hueco de la entrada


func construir() -> void:
	_rng.seed = 11
	var aux := Sala.new()                                  # solo para reutilizar su textura de concreto
	_tex_conc = aux._tex_concreto()
	aux.free()
	_avenida()
	_tiendas()
	_reja()
	_porteria()
	_alameda()
	_bosque_campus()
	_edificio_murales()
	_puente()
	_mobiliario()
	_alumbrado()
	_gente()
	_cerros()
	set_process(true)


func _process(dt: float) -> void:
	_t += dt
	for d in _vehiculos:
		_avanzar(d, dt)
	for d in _peatones:
		_avanzar(d, dt)
		(d["n"] as Node3D).position.y = absf(sin(_t * 6.0 + float(d["fase"]))) * 0.035


## Mueve un viajero a lo largo de su eje (0 = x, 2 = z) y lo reaparece al otro lado.
func _avanzar(d: Dictionary, dt: float) -> void:
	var n: Node3D = d["n"]
	var eje: int = d.get("eje", 0)
	var pp := n.position
	pp[eje] += float(d["v"]) * dt
	if float(d["v"]) > 0.0 and pp[eje] > float(d["max"]):
		pp[eje] = float(d["min"])
	elif float(d["v"]) < 0.0 and pp[eje] < float(d["min"]):
		pp[eje] = float(d["max"])
	n.position = pp


func _bx(padre: Node3D, tam: Vector3, c: Color, pos: Vector3, rough: float = 0.8, rot: Vector3 = Vector3.ZERO, metal: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Personaje.caja(tam.x, tam.y, tam.z)
	var m := Personaje._mat(c, rough)
	m.metallic = metal
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	padre.add_child(mi)
	return mi


func _cil(padre: Node3D, r: float, h: float, c: Color, pos: Vector3, rough: float = 0.7, rot: Vector3 = Vector3.ZERO, r_sup: float = -1.0) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r if r_sup < 0.0 else r_sup
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 14
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = Personaje._mat(c, rough)
	mi.position = pos
	mi.rotation_degrees = rot
	padre.add_child(mi)
	return mi


func _esf(padre: Node3D, r: float, c: Color, pos: Vector3, esc: Vector3 = Vector3.ONE, rough: float = 0.7) -> MeshInstance3D:
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 14
	sm.rings = 7
	var mi := MeshInstance3D.new()
	mi.mesh = sm
	mi.material_override = Personaje._mat(c, rough)
	mi.position = pos
	mi.scale = esc
	padre.add_child(mi)
	return mi


func _emisivo(mi: MeshInstance3D, c: Color, energia: float) -> void:
	var m: StandardMaterial3D = mi.material_override
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energia
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _fuente(nombre: String) -> Font:
	return load("res://fuentes/carteles/%s.woff2" % nombre)


func _mat_tex(t: Texture2D, rep: Vector3, rough: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.uv1_scale = rep
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _ruido(frec: float, semilla: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = frec
	n.seed = semilla
	n.fractal_octaves = 3
	return n


func _cartel(texto: String, fuente: String, ancho: float, alto: float, inclin: float, c_tabla: Color, c_texto: Color, pos: Vector3, giro_y: float = 0.0) -> Cartel:
	var c := Cartel.crear(texto, _fuente(fuente), ancho, alto, 0.0, inclin, c_tabla, c_texto, c_tabla.darkened(0.5))
	c.position = pos
	c.rotation_degrees.y = giro_y
	add_child(c)
	return c


func _tex_asfalto() -> ImageTexture:
	var tam := 128
	var img := Image.create(tam, tam, false, Image.FORMAT_RGB8)
	var r1 := _ruido(0.05, 61)
	var r2 := _ruido(0.5, 62)
	for y in range(tam):
		for x in range(tam):
			var m := (r1.get_noise_2d(x, y) + 1.0) * 0.5
			var f := (r2.get_noise_2d(x, y) + 1.0) * 0.5
			img.set_pixel(x, y, Color("3a3d40").lerp(Color("55585a"), m * 0.6).darkened(f * 0.15))
	return ImageTexture.create_from_image(img)


## Fachada con ventanas (algunas con luz calida), para edificios.
func _tex_ventanas(pared: Color, semilla: int) -> ImageTexture:
	var tam := 128
	var img := Image.create(tam, tam, false, Image.FORMAT_RGB8)
	var r1 := _ruido(0.04, semilla)
	for y in range(tam):
		for x in range(tam):
			var m := (r1.get_noise_2d(x, y) + 1.0) * 0.5
			img.set_pixel(x, y, pared.lerp(pared.darkened(0.45), clampf(m * 0.9 - 0.2, 0.0, 0.7)))
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	for fx in [10, 74]:
		for fy in [8, 68]:
			var vidrio := Color("2c3946").lerp(Color("55697a"), rng.randf())
			if rng.randf() < 0.3:
				vidrio = Color("e8c070")                         # ventana con luz
			img.fill_rect(Rect2i(fx, fy, 44, 46), pared.darkened(0.55))      # marco
			img.fill_rect(Rect2i(fx + 3, fy + 3, 38, 40), vidrio)
			img.fill_rect(Rect2i(fx + 20, fy + 3, 3, 40), pared.darkened(0.55))
	return ImageTexture.create_from_image(img)


## Edificio: caja con fachada de ventanas que se repite segun su tamano.
func _edificio(pos: Vector3, w: float, h: float, d: float, pared: Color, semilla: int, techo: Color = Color("55585c")) -> Node3D:
	var raiz := Node3D.new()
	raiz.position = pos
	add_child(raiz)
	var mi := MeshInstance3D.new()
	mi.mesh = Personaje.caja(w, h, d)
	mi.material_override = _mat_tex(_tex_ventanas(pared, semilla), Vector3(maxf(w, d) / 3.6, h / 3.6, 1), 0.85)
	mi.position = Vector3(0, h / 2.0, 0)
	raiz.add_child(mi)
	_bx(raiz, Vector3(w + 0.3, 0.3, d + 0.3), techo, Vector3(0, h + 0.15, 0), 0.9)
	return raiz


## Pone un vehiculo en su carril. eje 0: va por la avenida (x); eje 2: por la calle lateral (z).
func _poner_vehiculo(nodo: Node3D, carril: float, v: float, eje: int = 0) -> void:
	if eje == 0:
		nodo.position = Vector3(_rng.randf_range(-30.0, 30.0), 0, carril)
		nodo.rotation_degrees.y = 0.0 if v > 0.0 else 180.0
	else:
		nodo.position = Vector3(carril, 0, _rng.randf_range(-30.0, 30.0))
		nodo.rotation_degrees.y = -90.0 if v > 0.0 else 90.0
	add_child(nodo)
	_vehiculos.append({"n": nodo, "v": v, "min": -55.0, "max": 55.0, "eje": eje})


func _ruedas(padre: Node3D, xs: Array, ancho_z: float, r: float) -> void:
	for x in xs:
		for sz in [-1, 1]:
			_cil(padre, r, 0.22, Color("141414"), Vector3(x, r, sz * ancho_z), 0.9, Vector3(90, 0, 0))
			_cil(padre, r * 0.5, 0.24, Color("9a9ea4"), Vector3(x, r, sz * ancho_z), 0.4, Vector3(90, 0, 0))


## Bus articulado rojo (generico, sin marcas): cabina y vagon unidos por un fuelle.
func _bus() -> Node3D:
	var b := Node3D.new()
	var rojo := Color("c8281e")
	_bx(b, Vector3(11.5, 2.5, 2.5), rojo, Vector3(0, 1.65, 0), 0.5)
	_bx(b, Vector3(11.0, 0.95, 2.54), Color("1c2630"), Vector3(0, 2.15, 0), 0.1, Vector3.ZERO, 0.3)
	_bx(b, Vector3(11.7, 0.12, 2.6), Color("d8d8d8"), Vector3(0, 2.95, 0), 0.6)
	_bx(b, Vector3(0.7, 2.3, 2.3), Color("1a1a1a"), Vector3(0.5, 1.65, 0), 0.9)                 # fuelle
	for x in [-3.2, 2.4]:
		_bx(b, Vector3(1.3, 1.7, 2.56), Color("e8e8e0"), Vector3(x, 1.5, 0), 0.4)             # puertas
	_bx(b, Vector3(0.05, 0.3, 2.0), Color("ffe9a0"), Vector3(5.77, 0.85, 0), 0.3)
	_emisivo(b.get_child(b.get_child_count() - 1), Color("ffe9a0"), 2.0)
	_ruedas(b, [-4.0, -1.6, 3.8], 1.1, 0.5)
	return b


func _taxi() -> Node3D:
	var b := Node3D.new()
	_bx(b, Vector3(4.2, 0.8, 1.8), Color("e8c23a"), Vector3(0, 0.75, 0), 0.4)
	_bx(b, Vector3(2.2, 0.72, 1.6), Color("e8c23a"), Vector3(-0.3, 1.45, 0), 0.4)
	_bx(b, Vector3(2.0, 0.5, 1.64), Color("1c2630"), Vector3(-0.3, 1.47, 0), 0.1)
	_bx(b, Vector3(0.5, 0.14, 0.25), Color("f0f0e8"), Vector3(-0.3, 1.88, 0), 0.4)
	_ruedas(b, [-1.3, 1.3], 0.85, 0.34)
	return b


func _carro(c: Color) -> Node3D:
	var b := Node3D.new()
	_bx(b, Vector3(4.3, 0.75, 1.8), c, Vector3(0, 0.72, 0), 0.35, Vector3.ZERO, 0.3)
	_bx(b, Vector3(2.3, 0.7, 1.6), c, Vector3(-0.2, 1.4, 0), 0.35, Vector3.ZERO, 0.3)
	_bx(b, Vector3(2.1, 0.5, 1.64), Color("1c2630"), Vector3(-0.2, 1.42, 0), 0.1)
	_ruedas(b, [-1.3, 1.3], 0.85, 0.34)
	return b


func _moto() -> Node3D:
	var b := Node3D.new()
	_bx(b, Vector3(1.4, 0.35, 0.3), Color("c8281e"), Vector3(0, 0.6, 0), 0.4)
	_cil(b, 0.32, 0.12, Color("141414"), Vector3(0.7, 0.32, 0), 0.9, Vector3(90, 0, 0))
	_cil(b, 0.32, 0.12, Color("141414"), Vector3(-0.7, 0.32, 0), 0.9, Vector3(90, 0, 0))
	var piloto := Personaje.capsula(0.17, 0.8)
	var mi := MeshInstance3D.new()
	mi.mesh = piloto
	mi.material_override = Personaje._mat(Color("2a2f3a"), 0.8)
	mi.position = Vector3(-0.1, 1.15, 0)
	b.add_child(mi)
	_esf(b, 0.16, Color("e8e8e0"), Vector3(0.0, 1.65, 0))
	return b


## Arbol alto: tipo 0 pino (conos), 1 eucalipto (copa alargada), 2 de copa redonda.
func _arbol(pos: Vector3, altura: float, tipo: int) -> void:
	var raiz := Node3D.new()
	raiz.position = pos
	add_child(raiz)
	_cil(raiz, 0.15, altura * (0.9 if tipo != 2 else 0.55), Color("5a4c42") if tipo != 1 else Color("8a8070"), Vector3(0, altura * (0.45 if tipo != 2 else 0.275), 0), 0.95)
	if tipo == 0:
		for k in range(5):
			var cono := CylinderMesh.new()
			cono.top_radius = 0.0
			cono.bottom_radius = lerpf(2.0, 0.8, k / 4.0)
			cono.height = altura * 0.2
			cono.radial_segments = 9
			var mi := MeshInstance3D.new()
			mi.mesh = cono
			mi.material_override = Personaje._mat(Color("2c4a2d").lerp(Color("3d6034"), k / 4.0), 0.95)
			mi.position = Vector3(0, altura * (0.32 + 0.13 * k), 0)
			raiz.add_child(mi)
	elif tipo == 1:
		for k in range(5):
			_esf(raiz, 0.85 - 0.08 * k, Color("5d7a4a").lerp(Color("3f5c3a"), k / 4.0), Vector3(0.5 * sin(k * 2.3), altura * 0.62 + k * 0.9, 0.5 * cos(k * 2.3)), Vector3(1.0, 1.5, 1.0), 0.9)
	else:
		for k in range(5):
			_esf(raiz, altura * 0.19 - 0.03 * k, Color("4b7a35").lerp(Color("3a6a2e"), k / 4.0), Vector3(0.9 * sin(k * 2.1), altura * 0.6 + 0.5 * k, 0.9 * cos(k * 2.1)), Vector3(1, 0.85, 1), 0.9)


## Carrito de vendedor con sombrilla: `tipo` = "tinto" o "fruta".
func _carrito(pos: Vector3, tipo: String, c_sombrilla: Color, giro: float) -> Node3D:
	var r := Node3D.new()
	r.position = pos
	r.rotation_degrees.y = giro
	add_child(r)
	_bx(r, Vector3(1.2, 0.85, 0.62), Color("c9ccd0") if tipo == "tinto" else Color("e8e0c8"), Vector3(0, 0.55, 0), 0.4, Vector3.ZERO, 0.4)
	_bx(r, Vector3(1.3, 0.05, 0.72), Color("9ea3a8"), Vector3(0, 1.0, 0), 0.3, Vector3.ZERO, 0.6)
	for sx in [-1, 1]:
		_cil(r, 0.14, 0.05, Color("141414"), Vector3(sx * 0.5, 0.14, 0.4), 0.9, Vector3(0, 0, 90))
	_cil(r, 0.025, 2.4, Color("8a8f94"), Vector3(0, 2.2, -0.2), 0.4)
	var toldo := _cil(r, 1.25, 0.4, c_sombrilla, Vector3(0, 3.0, -0.2), 0.8, Vector3.ZERO, 0.02)
	toldo.scale = Vector3(1.0, 1.0, 1.0)
	_bx(r, Vector3(0.45, 0.22, 0.45), Color("141414"), Vector3(0.0, 0.0, 0.0), 0.9).visible = false
	if tipo == "tinto":
		for k in range(2):
			_cil(r, 0.1, 0.4, Color("b9bec3"), Vector3(-0.25 + 0.3 * k, 1.25, 0.0), 0.3, Vector3.ZERO)
		for k in range(4):
			_cil(r, 0.04, 0.07, Color("f2efe6"), Vector3(0.3 + 0.1 * (k % 2), 1.06 + 0.07 * (k / 2), 0.15), 0.6)
	else:
		var colores := [Color("e8892a"), Color("c0282e"), Color("e8c23a"), Color("6aa83a"), Color("d9422b")]
		for k in range(10):
			_esf(r, 0.09, colores[k % colores.size()], Vector3(-0.45 + 0.1 * k, 1.1 + 0.03 * ((k + 1) % 3), 0.12 * ((k % 3) - 1)), Vector3.ONE, 0.4)
		_bx(r, Vector3(0.9, 0.08, 0.5), Color("e8e0c8"), Vector3(0, 1.04, 0.0), 0.6)
	return r


func _banca(pos: Vector3, giro: float) -> void:
	var r := Node3D.new()
	r.position = pos
	r.rotation_degrees.y = giro
	add_child(r)
	_bx(r, Vector3(1.6, 0.08, 0.45), Color("7a5a3a"), Vector3(0, 0.45, 0), 0.8)
	_bx(r, Vector3(1.6, 0.4, 0.06), Color("7a5a3a"), Vector3(0, 0.75, 0.2), 0.8)
	for sx in [-1, 1]:
		_bx(r, Vector3(0.08, 0.45, 0.4), Color("2a2a2e"), Vector3(sx * 0.7, 0.22, 0), 0.5, Vector3.ZERO, 0.5)
	_cil(r, 0.22, 0.7, Color("2f6a3a"), Vector3(1.4, 0.35, 0.0), 0.6)          # caneca verde
	_cil(r, 0.235, 0.05, Color("1f4a28"), Vector3(1.4, 0.72, 0.0), 0.6)


func _bicicletas(pos: Vector3) -> void:
	var r := Node3D.new()
	r.position = pos
	add_child(r)
	_bx(r, Vector3(0.06, 0.06, 2.4), Color("5a5e64"), Vector3(0, 0.3, 0), 0.4, Vector3.ZERO, 0.6)
	var cols := [Color("2f62c4"), Color("d9422b"), Color("3a9a52")]
	for k in range(3):
		var b := Node3D.new()
		b.position = Vector3(0, 0, -0.8 + 0.8 * k)
		b.rotation_degrees.y = 90
		r.add_child(b)
		for sx in [-1, 1]:
			var rueda := TorusMesh.new()
			rueda.inner_radius = 0.28
			rueda.outer_radius = 0.32
			var mi := MeshInstance3D.new()
			mi.mesh = rueda
			mi.material_override = Personaje._mat(Color("141414"), 0.8)
			mi.position = Vector3(sx * 0.5, 0.32, 0)
			mi.rotation_degrees.x = 90
			b.add_child(mi)
		_bx(b, Vector3(0.9, 0.04, 0.04), cols[k], Vector3(0, 0.55, 0), 0.4, Vector3(0, 0, 12))
		_bx(b, Vector3(0.04, 0.5, 0.04), cols[k], Vector3(-0.2, 0.5, 0), 0.4, Vector3(0, 0, -18))
		_bx(b, Vector3(0.2, 0.04, 0.12), Color("141414"), Vector3(-0.25, 0.8, 0), 0.7)       # sillin
		_bx(b, Vector3(0.04, 0.04, 0.4), Color("141414"), Vector3(0.45, 0.85, 0), 0.7)       # manubrio


func _arbol_calle(pos: Vector3, altura: float) -> void:
	_cil(self, 0.12, altura * 0.55, Color("5a4a3c"), pos + Vector3(0, altura * 0.275, 0), 0.9)
	var cols := [Color("4b7a35"), Color("5e8c3c"), Color("3f6a30")]
	for k in range(4):
		_esf(self, altura * 0.17 - 0.03 * k, cols[k % 3], pos + Vector3(0.35 * sin(k * 2.1), altura * 0.62 + 0.4 * k, 0.35 * cos(k * 2.1)), Vector3(1, 0.9, 1), 0.9)


func _cable(a: Vector3, b: Vector3, caida: float) -> void:
	var prev := a
	for i in range(1, 9):
		var u := float(i) / 8.0
		var pos := a.lerp(b, u) - Vector3(0, caida * 4.0 * u * (1.0 - u), 0)
		var mid := (prev + pos) / 2.0
		var seg := _bx(self, Vector3(0.015, 0.015, prev.distance_to(pos)), Color("111111"), mid, 0.6)
		seg.look_at_from_position(mid, pos, Vector3.UP)
		prev = pos


## Persona sencilla (piernas, torso, brazos, cabeza, mochila y paraguas opcional)
## que mira hacia -z.
func _persona(piel: Color, pelo: Color, chaqueta: Color, jean: Color, mochila: bool, paraguas: Color = Color(0, 0, 0, 0)) -> Node3D:
	var p := Node3D.new()
	for sx in [-1, 1]:
		var pierna := Personaje.capsula(0.075, 0.85)
		var mi := MeshInstance3D.new()
		mi.mesh = pierna
		mi.material_override = Personaje._mat(jean, 0.8)
		mi.position = Vector3(sx * 0.1, 0.43, 0)
		p.add_child(mi)
		_esf(p, 0.09, Color("e8e8e0"), Vector3(sx * 0.1, 0.05, -0.05), Vector3(1, 0.6, 1.5))    # tenis
		var brazo := MeshInstance3D.new()
		brazo.mesh = Personaje.capsula(0.055, 0.6)
		brazo.material_override = Personaje._mat(chaqueta, 0.8)
		brazo.position = Vector3(sx * 0.27, 1.2, 0)
		p.add_child(brazo)
	var torso := MeshInstance3D.new()
	torso.mesh = Personaje.capsula(0.19, 0.7)
	torso.material_override = Personaje._mat(chaqueta, 0.8)
	torso.position = Vector3(0, 1.2, 0)
	torso.scale = Vector3(1.0, 1.0, 0.7)
	p.add_child(torso)
	_esf(p, 0.14, piel, Vector3(0, 1.67, 0))
	_esf(p, 0.15, pelo, Vector3(0, 1.72, 0.03), Vector3(1, 0.75, 1))
	if mochila:
		_bx(p, Vector3(0.34, 0.45, 0.18), jean.darkened(0.3), Vector3(0, 1.2, 0.2), 0.8)
	if paraguas.a > 0.0:
		_cil(p, 0.012, 0.9, Color("2a2a2e"), Vector3(0.28, 1.75, -0.05), 0.5)
		_cil(p, 0.55, 0.2, paraguas, Vector3(0.28, 2.25, -0.05), 0.7, Vector3.ZERO, 0.03)
	return p


# ---------------------------------------------------------------------------
#  Texturas extra
# ---------------------------------------------------------------------------

## Pared de murales: concreto, bloques de color, trazos gruesos de grafiti con
## contorno negro, afiches y pegatinas.
func _tex_mural(semilla: int) -> ImageTexture:
	var tam := 512
	var img := Image.create(tam, tam, false, Image.FORMAT_RGB8)
	var r1 := _ruido(0.012, semilla)
	var r2 := _ruido(0.1, semilla + 1)
	for y in range(tam):
		for x in range(tam):
			var m := (r1.get_noise_2d(x, y) + 1.0) * 0.5
			var f := (r2.get_noise_2d(x * 0.3, y) + 1.0) * 0.5
			img.set_pixel(x, y, Color("b3b0a6").lerp(Color("7b7970"), clampf(m * 0.9 - 0.1 + f * 0.2 * (float(y) / tam), 0.0, 0.8)))
	var rng := RandomNumberGenerator.new()
	rng.seed = semilla
	var paleta := [Color("e8c23a"), Color("d9422b"), Color("2f62c4"), Color("3a9a52"), Color("c0407a"), Color("e8e8e0"), Color("e68a2e"), Color("7a3ab0"), Color("2fb3a8")]
	for k in range(4):                                       # bloques grandes de color
		var w := rng.randi_range(150, 300)
		var h := rng.randi_range(120, 260)
		img.fill_rect(Rect2i(rng.randi_range(-30, tam - w + 30), rng.randi_range(-30, tam - h + 30), w, h), paleta[rng.randi() % paleta.size()])
	for k in range(8):                                       # trazos de grafiti con contorno
		var y0 := rng.randf_range(40.0, tam - 40.0)
		var amp := rng.randf_range(20.0, 80.0)
		var fr := rng.randf_range(1.5, 4.5)
		var ph := rng.randf_range(0.0, TAU)
		var gr := rng.randi_range(14, 28)
		var col: Color = paleta[rng.randi() % paleta.size()]
		for pasada in range(2):
			var c2 := Color("15151a") if pasada == 0 else col
			var g := gr + (9 if pasada == 0 else 0)
			for xi in range(0, tam, 3):
				var yy := int(y0 + amp * sin(float(xi) / tam * TAU * fr + ph))
				img.fill_rect(Rect2i(xi - g / 2, yy - g / 2, g, g), c2)
	for k in range(75):                                      # afiches y pegatinas
		var w := rng.randi_range(18, 62)
		var h := rng.randi_range(22, 70)
		var px := rng.randi_range(0, tam - w)
		var py := rng.randi_range(0, tam - h)
		var col: Color = paleta[rng.randi() % paleta.size()] if k % 3 != 0 else Color("e8e4d8")
		img.fill_rect(Rect2i(px, py, w, h), col)
		img.fill_rect(Rect2i(px + 3, py + 3, maxi(w - 6, 1), maxi(h / 3, 1)), col.darkened(0.35))
	return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------------------
#  Avenida (al sur) y los locales del otro lado
# ---------------------------------------------------------------------------

func _avenida() -> void:
	var zc := (Sala.Z_CALLE_CERCA + Sala.Z_CALLE_LEJOS) / 2.0
	var ancho := Sala.Z_CALLE_LEJOS - Sala.Z_CALLE_CERCA
	var asfalto := PlaneMesh.new()
	asfalto.size = Vector2(240, ancho)
	var mi := MeshInstance3D.new()
	mi.mesh = asfalto
	mi.material_override = _mat_tex(_tex_asfalto(), Vector3(80, 2.5, 1), 0.6)
	mi.position = Vector3(0, -0.005, zc)
	add_child(mi)
	_bx(self, Vector3(240, 0.15, 0.3), Color("55575a"), Vector3(0, 0.075, Sala.Z_CALLE_CERCA), 0.9)
	_bx(self, Vector3(240, 0.15, 0.3), Color("55575a"), Vector3(0, 0.075, Sala.Z_CALLE_LEJOS), 0.9)
	_bx(self, Vector3(240, 0.1, 2.4), Color("74777a"), Vector3(0, 0.05, Sala.Z_CALLE_LEJOS + 1.35), 0.8)
	for dz in [-0.12, 0.12]:                                                       # doble linea amarilla
		_bx(self, Vector3(240, 0.012, 0.1), Color("e8c23a"), Vector3(0, 0.006, zc + dz), 0.7)
	for k in range(7):                                                             # cebra peatonal
		_bx(self, Vector3(3.0, 0.012, 0.5), Color("e8e8e0"), Vector3(24.5, 0.006, Sala.Z_CALLE_CERCA + 0.6 + k * 1.0), 0.7)
	_poner_vehiculo(_bus(), 17.6, 3.6)
	_poner_vehiculo(_taxi(), 21.3, -5.0)
	_poner_vehiculo(_carro(Color("2f62c4")), 21.4, -5.6)
	_poner_vehiculo(_carro(Color("c9ccd0")), 17.5, 5.0)
	_poner_vehiculo(_moto(), 16.6, 7.5)
	_poner_vehiculo(_taxi(), 17.7, 4.2)


## Locales pequenos de distintos tamanos y oficios, al otro lado de la avenida.
func _tiendas() -> void:
	var z0 := Sala.Z_CALLE_LEJOS + 2.4          # fachada que mira a la avenida
	var locales := [
		[-22.2, 10.8, 12.0, 9.0, "FERRETERÍA EL TORNILLO", "bangers", Color("a09a8c"), Color("c0281f"), Color("ffffff"), Color("c0281f")],
		[0.0, 11.7, 11.0, 7.0, "PANADERÍA", "pacifico", Color("b59a78"), Color("f0e6c8"), Color("7a3a18"), Color("2f62c4")],
		[12.4, 5.2, 9.0, 5.0, "CERRAJERÍA", "special-elite", Color("8a7a68"), Color("e8e4d8"), Color("1a1a1a"), Color("5a5e64")],
		[19.2, 12.3, 13.0, 10.0, "FOTOCOPIAS E IMPRESIONES", "fredoka", Color("8a8f98"), Color("2f62c4"), Color("ffffff"), Color("e8c23a")],
		[32.0, 4.6, 9.0, 6.0, "PELUQUERÍA", "pacifico", Color("a8788a"), Color("f6e6f0"), Color("a02a5a"), Color("c0407a")],
		[36.9, 12.3, 12.0, 6.0, "RESTAURANTE", "chewy", Color("8a4a3a"), Color("e8c23a"), Color("5a1a10"), Color("3a9a52")],
		[50.0, 12.0, 12.0, 8.0, "LAVANDERÍA", "fredoka", Color("7a9aa8"), Color("e8f4f8"), Color("1f4a6a"), Color("2fb3a8")],
		[-34.5, 11.0, 12.0, 6.0, "DROGUERÍA", "fredoka", Color("9aa88a"), Color("3a9a52"), Color("ffffff"), Color("e8e8e0")],
		[-47.0, 11.0, 12.0, 8.0, "ZAPATERÍA", "rye", Color("8a6a4a"), Color("3f2a18"), Color("f0e6c8"), Color("d9722b")],
	]
	for i in range(locales.size()):
		var l: Array = locales[i]
		_local(l[0], z0, l[1], l[2], l[3], l[4], l[5], l[6], l[7], l[8], l[9], 400 + i)
	# Edificios mas altos atras, para dar profundidad.
	var paleta := [Color("8a4a3a"), Color("a09a8c"), Color("7a8088"), Color("b59a78"), Color("6f6a64")]
	var x := -75.0
	var i := 0
	while x < 80.0:
		var w := _rng.randf_range(8.0, 12.0)
		_edificio(Vector3(x + w / 2.0, 0, _rng.randf_range(46.0, 50.0)), w, _rng.randf_range(14.0, 32.0), 9.0, paleta[i % paleta.size()], 100 + i)
		x += w + _rng.randf_range(0.0, 2.0)
		i += 1


func _local(x_ini: float, z0: float, w: float, d: float, h: float, nombre: String, fuente: String,
		pared: Color, c_letrero: Color, c_texto: Color, c_toldo: Color, semilla: int) -> void:
	var raiz := Node3D.new()
	raiz.position = Vector3(x_ini + w / 2.0, 0, z0 + d / 2.0)
	add_child(raiz)
	var cuerpo := MeshInstance3D.new()
	cuerpo.mesh = Personaje.caja(w, h, d)
	cuerpo.material_override = _mat_tex(_tex_ventanas(pared, semilla), Vector3(maxf(w, d) / 3.6, h / 3.6, 1), 0.85)
	cuerpo.position = Vector3(0, h / 2.0, 0)
	raiz.add_child(cuerpo)
	_bx(raiz, Vector3(w + 0.3, 0.3, d + 0.3), Color("55585c"), Vector3(0, h + 0.15, 0), 0.9)
	var fz := -d / 2.0 - 0.06                                              # frente hacia la avenida
	_bx(raiz, Vector3(w - 1.2, 2.3, 0.1), Color("2a2f36"), Vector3(0, 1.3, fz), 0.1)
	var luz := _bx(raiz, Vector3(w - 1.6, 2.0, 0.06), Color("ffd9a0"), Vector3(0, 1.3, fz - 0.04), 0.5)
	_emisivo(luz, Color("ffd9a0"), 0.8)
	_bx(raiz, Vector3(1.0, 2.1, 0.12), Color("1a1a1a"), Vector3(w / 2.0 - 1.0, 1.1, fz - 0.06), 0.6)
	_bx(raiz, Vector3(w - 0.4, 0.08, 1.3), c_toldo, Vector3(0, 2.75, fz - 0.6), 0.8, Vector3(-12, 0, 0))
	_cartel(nombre, fuente, minf(w - 0.8, 6.0), 0.8, 0.0, c_letrero, c_texto, Vector3(raiz.position.x, 3.55, z0 - 0.14), 180.0)


# ---------------------------------------------------------------------------
#  Reja negra del campus (sigue la curva del plano) con seto al frente
# ---------------------------------------------------------------------------

func _en_hueco(x: float) -> bool:
	return x > HUECO_X0 - 0.01 and x < HUECO_X1 + 0.01


func _reja() -> void:
	var barras: Array = []
	var setos: Array = []
	var negro := Personaje._mat(Color("121417"), 0.45)
	negro.metallic = 0.5
	var acum := 0.0
	for i in range(Sala.REJA.size() - 1):
		var a: Vector2 = Sala.REJA[i]
		var b: Vector2 = Sala.REJA[i + 1]
		if b.x < -62.0 or a.x > 62.0:
			continue
		if a.x < -62.0:
			a = a.lerp(b, (-62.0 - a.x) / (b.x - a.x))
		if b.x > 62.0:
			b = a.lerp(b, (62.0 - a.x) / (b.x - a.x))
		var tramos: Array = [[a, b]]
		if a.x <= HUECO_X0 and b.x >= HUECO_X1:                            # parte el tramo recto para dejar la porteria
			tramos = [[a, Vector2(HUECO_X0, a.y)], [Vector2(HUECO_X1, b.y), b]]
		for t in tramos:
			var pa: Vector2 = t[0]
			var pb: Vector2 = t[1]
			var dir := pb - pa
			var largo := dir.length()
			var ang := -atan2(dir.y, dir.x)
			var nrm := Vector2(-dir.y, dir.x).normalized()                   # hacia el lado de la plaza
			for k in range(int(largo / 0.13)):
				var p := pa + dir * (float(k) * 0.13 / largo)
				barras.append(Vector3(p.x, 0.95, p.y))
			for k in range(int(largo / 0.8)):
				var p := pa + dir * (float(k) * 0.8 / largo) + nrm * 0.6
				setos.append(Vector3(p.x, 0.3, p.y))
			for y in [0.35, 1.7]:
				var mid := (pa + pb) / 2.0
				var riel := _bx(self, Vector3(largo, 0.045, 0.045), Color("121417"), Vector3(mid.x, y, mid.y), 0.45, Vector3(0, rad_to_deg(ang), 0), 0.5)
			var nposte := int(largo / 3.0) + 1
			for k in range(nposte):
				var p := pa + dir * (minf(float(k) * 3.0, largo) / largo)
				_bx(self, Vector3(0.09, 2.1, 0.09), Color("121417"), Vector3(p.x, 1.05, p.y), 0.45, Vector3.ZERO, 0.5)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Personaje.caja(0.03, 1.9, 0.03)
	mm.instance_count = barras.size()
	for i in range(barras.size()):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, barras[i]))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = negro
	add_child(mmi)
	var sm := SphereMesh.new()                                                 # seto bajo delante de la reja
	sm.radius = 0.42
	sm.height = 0.84
	sm.radial_segments = 8
	sm.rings = 4
	var mh := MultiMesh.new()
	mh.transform_format = MultiMesh.TRANSFORM_3D
	mh.mesh = sm
	mh.instance_count = setos.size()
	for i in range(setos.size()):
		mh.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 0.8, 1.0)), setos[i]))
	var mhi := MultiMeshInstance3D.new()
	mhi.multimesh = mh
	mhi.material_override = Personaje._mat(Color("3a6a2e"), 0.95)
	add_child(mhi)


## La porteria: caseta junto a la reja, pilares con farol, barrera levantada y letrero.
func _porteria() -> void:
	var zf: float = (Sala.REJA[Sala.REJA.size() - 1] as Vector2).y
	var x1 := Sala.GATE_X - Sala.GATE_W
	var w := x1 - HUECO_X0
	var raiz := Node3D.new()
	raiz.position = Vector3((HUECO_X0 + x1) / 2.0, 0, zf)
	add_child(raiz)
	_bx(raiz, Vector3(w, 3.2, 2.2), Color("cfc8b0"), Vector3(0, 1.6, 0), 0.85)
	_bx(raiz, Vector3(w + 0.8, 0.2, 3.2), Color("7a2f26"), Vector3(0, 3.3, 0.5), 0.8)
	_bx(raiz, Vector3(w - 2.0, 1.3, 0.08), Color("1c2630"), Vector3(0, 1.9, 1.12), 0.1)
	_emisivo(_bx(raiz, Vector3(w - 2.4, 1.1, 0.04), Color("ffd9a0"), Vector3(0, 1.9, 1.15), 0.5), Color("ffd9a0"), 0.9)
	_bx(raiz, Vector3(1.0, 2.1, 0.1), Color("3a2a1a"), Vector3(w / 2.0 - 0.9, 1.05, 1.12), 0.7)
	_cartel("PORTERÍA", "fredoka", 2.4, 0.45, 0.0, Color("2f4a38"), Color("f0e6c8"), Vector3(raiz.position.x, 3.0, zf + 1.7))
	var piedra := Color("8a8478")
	for sx in [-1, 1]:
		var px: float = Sala.GATE_X + sx * (Sala.GATE_W + 0.45)
		_bx(self, Vector3(0.9, 3.2, 0.9), piedra, Vector3(px, 1.6, zf), 0.9)
		_bx(self, Vector3(1.05, 0.15, 1.05), piedra.darkened(0.2), Vector3(px, 3.27, zf), 0.9)
		_emisivo(_esf(self, 0.2, Color("ffd9a0"), Vector3(px, 3.6, zf), Vector3.ONE, 0.3), Color("ffd9a0"), 2.5)
	_bx(self, Vector3(4.4, 0.08, 0.1), Color("121417"), Vector3(Sala.GATE_X, 3.45, zf), 0.5, Vector3.ZERO, 0.5)
	_cartel("UNIVERSIDAD NACIONAL", "fredoka", 3.6, 0.42, 0.0, Color("2f4a38"), Color("f0e6c8"), Vector3(Sala.GATE_X, 3.12, zf + 0.05))
	var pivote := Node3D.new()                                              # barrera levantada
	pivote.position = Vector3(Sala.GATE_X - Sala.GATE_W + 0.2, 1.0, zf + 1.4)
	pivote.rotation_degrees.z = -50.0
	add_child(pivote)
	_bx(self, Vector3(0.3, 1.0, 0.3), Color("e8e8e0"), Vector3(pivote.position.x, 0.5, pivote.position.z), 0.6)
	for k in range(6):
		_bx(pivote, Vector3(0.6, 0.1, 0.1), Color("d9422b") if k % 2 == 0 else Color("f2efe6"), Vector3(0.3 + 0.6 * k, 0, 0), 0.6)


## Alameda enorme que arranca en la porteria: camino, cuatro filas de arboles y faroles.
func _alameda() -> void:
	var gx := Sala.GATE_X
	var z0: float = (Sala.REJA[Sala.REJA.size() - 1] as Vector2).y
	var aux := Sala.new()
	var tex: ImageTexture = aux._tex_baldosa()
	aux.free()
	var camino := PlaneMesh.new()
	camino.size = Vector2(6.0, 100.0)
	var mi := MeshInstance3D.new()
	mi.mesh = camino
	mi.material_override = _mat_tex(tex, Vector3(2.5, 42, 1), 0.35)
	mi.position = Vector3(gx, 0.004, z0 - 50.0)
	add_child(mi)
	var i := 0
	var z := z0 - 6.0
	while z > -110.0:
		for dx in [-4.4, 4.4, -9.5, 9.5]:
			_arbol(Vector3(gx + dx + _rng.randf_range(-0.4, 0.4), 0, z + _rng.randf_range(-1.0, 1.0)), _rng.randf_range(11.0, 15.0), (i + int(absf(dx))) % 3)
		if i % 2 == 0:
			for sx in [-1, 1]:
				_cil(self, 0.05, 3.6, Color("2a2e33"), Vector3(gx + sx * 3.3, 1.8, z - 3.0), 0.5)
				_emisivo(_esf(self, 0.17, Color("ffd9a0"), Vector3(gx + sx * 3.3, 3.7, z - 3.0), Vector3.ONE, 0.3), Color("ffd9a0"), 2.5)
		z -= 6.0
		i += 1
	for zb in [-30.0, -48.0]:
		_banca(Vector3(gx - 3.0, 0, zb), 90)
		_banca(Vector3(gx + 3.0, 0, zb - 6.0), -90)
	_edificio(Vector3(gx, 0, -125.0), 36.0, 22.0, 10.0, Color("a4503c"), 208)


## El campus: bosque por todo el pasto detras de la reja (menos la alameda).
func _bosque_campus() -> void:
	var puestos := 0
	var intentos := 0
	while puestos < 75 and intentos < 900:
		intentos += 1
		var x := _rng.randf_range(-62.0, 78.0)
		var z := _rng.randf_range(-70.0, -9.0)
		if z > Sala.reja_z(x) - 2.0:
			continue
		if absf(x - Sala.GATE_X) < 10.5 and z < -17.0:
			continue
		_arbol(Vector3(x, 0, z), _rng.randf_range(8.0, 15.0), _rng.randi() % 3)
		puestos += 1
	var x := -60.0                                       # una fila de arboles pegada a la reja, como en el plano
	while x < 62.0:
		if absf(x - Sala.GATE_X) > 10.5:
			_arbol(Vector3(x + _rng.randf_range(-1.0, 1.0), 0, Sala.reja_z(x) - _rng.randf_range(3.0, 5.5)), _rng.randf_range(9.0, 14.0), _rng.randi() % 3)
		x += 5.5
	_edificio(Vector3(-30.0, 0, -62.0), 12.0, 11.0, 8.0, Color("9a4e3c"), 201)
	_edificio(Vector3(8.0, 0, -70.0), 14.0, 15.0, 9.0, Color("a15a44"), 202)
	var techo := PrismMesh.new()
	techo.size = Vector3(10.0, 3.0, 9.0)
	var t := MeshInstance3D.new()
	t.mesh = techo
	t.material_override = Personaje._mat(Color("b0402a"), 0.8)
	var rojo := _edificio(Vector3(55.0, 0, -55.0), 10.0, 8.0, 8.0, Color("b0875e"), 203)
	t.position = Vector3(0, 9.6, 0)
	rojo.add_child(t)


func _cerros() -> void:
	for d in [[Vector3(-45, -3, -120), Vector3(50, 18, 18)], [Vector3(15, -4, -125), Vector3(60, 22, 20)], [Vector3(75, -3, -115), Vector3(45, 17, 16)],
			[Vector3(-110, -3, 0), Vector3(18, 16, 50)], [Vector3(120, -3, -10), Vector3(18, 18, 50)], [Vector3(0, -3, 120), Vector3(60, 14, 16)]]:
		var mi := _esf(self, 1.0, Color("2f4538"), d[0], d[1], 1.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------------------
#  El edificio cuadrado pegado a los jugadores: murales, avisos, afiches y grafitis
# ---------------------------------------------------------------------------

func _cara(centro: Vector3, giro_y: float, ancho: float, alto: float, tex: Texture2D) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(ancho, alto)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = _mat_tex(tex, Vector3(1, 1, 1), 0.9)
	mi.position = centro
	mi.rotation_degrees.y = giro_y
	add_child(mi)


## Palabra de grafiti grande con contorno, pegada a una cara del edificio.
func _grafiti(texto: String, fuente: String, pos: Vector3, giro_y: float, altura: float, ancho_max: float, c: Color, giro_z: float = 0.0) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font = _fuente(fuente)
	l.font_size = 128
	var alt := minf(altura, ancho_max / (0.62 * texto.length()))
	l.pixel_size = alt / 128.0
	l.modulate = c
	l.outline_size = 22
	l.outline_modulate = Color("15151a")
	l.position = pos
	l.rotation_degrees = Vector3(0, giro_y, giro_z)
	add_child(l)


## Papel pegado con un aviso escrito (el texto se ajusta dentro del papel).
func _papel(pos: Vector3, giro_y: float, ancho: float, alto: float, texto: String, c: Color) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(ancho, alto)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = Personaje._mat(c, 0.8)
	mi.position = pos
	mi.rotation_degrees = Vector3(0, giro_y, _rng.randf_range(-4.0, 4.0))
	add_child(mi)
	var l := Label3D.new()
	l.text = texto
	l.font = _fuente("special-elite")
	l.font_size = 20
	l.pixel_size = 0.0045 * ancho / 0.8
	l.width = int(ancho * 0.9 / l.pixel_size)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.modulate = Color("1a1a1a")
	l.outline_size = 0
	l.position = Vector3(0, 0, 0.004)
	mi.add_child(l)


func _edificio_murales() -> void:
	var cx := 11.45
	var cz := 0.45
	var w := 12.1
	var d := 9.7
	var h := 7.5
	var x0 := cx - w / 2.0
	var x1 := cx + w / 2.0
	var z0 := cz - d / 2.0
	var z1 := cz + d / 2.0
	_bx(self, Vector3(w, h, d), Color("a9a69c"), Vector3(cx, h / 2.0, cz), 0.9)
	_bx(self, Vector3(w + 0.3, 0.3, d + 0.3), Color("8a8780"), Vector3(cx, h + 0.15, cz), 0.9)
	_cara(Vector3(x0 - 0.01, h / 2.0, cz), -90.0, d, h, _tex_mural(701))        # lado del circulo de jugadores
	_cara(Vector3(cx, h / 2.0, z1 + 0.01), 0.0, w, h, _tex_mural(702))            # lado de la avenida
	_cara(Vector3(cx, h / 2.0, z0 - 0.01), 180.0, w, h, _tex_mural(703))          # lado de la reja
	# Grafitis grandes sobre el mural del lado de los jugadores.
	var gx := x0 - 0.03
	_grafiti("ARTE", "bangers", Vector3(gx, 5.4, cz - 1.4), -90.0, 1.9, 4.5, Color("e8c23a"), 3.0)
	_grafiti("LIBRE", "permanent-marker", Vector3(gx, 3.2, cz + 1.8), -90.0, 1.5, 4.5, Color("2fb3a8"), -4.0)
	_grafiti("UNAL", "bangers", Vector3(gx, 1.5, cz - 2.2), -90.0, 1.3, 3.5, Color("f0e6c8"), 2.0)
	# Grafitis en la cara de la avenida.
	_grafiti("PAZ", "bangers", Vector3(cx - 3.0, 5.2, z1 + 0.03), 0.0, 1.9, 3.5, Color("e8e8e0"), 4.0)
	_grafiti("VIDA", "permanent-marker", Vector3(cx + 2.8, 3.0, z1 + 0.03), 0.0, 1.6, 4.0, Color("d9422b"), -3.0)
	# Avisos, afiches y papeles pegados.
	var avisos := ["SE ARRIENDA HABITACIÓN CERCA A LA U", "CLASES DE CÁLCULO Y FÍSICA", "SE PERDIÓ GATO NARANJA", "VENDO LIBROS USADOS", "CINE FORO HOY 5 PM",
			"SE BUSCA COMPAÑERO DE APTO", "ALMUERZO CORRIENTE $9.000", "BICICLETA EN VENTA", "TUTORÍAS DE ESTRUCTURAS DE DATOS"]
	var col_papel := [Color("f0e6c8"), Color("e8d98a"), Color("f2b8c8"), Color("b8dcf2"), Color("e8e8e0")]
	for k in range(avisos.size()):
		var cara := k % 3
		var u := -0.4 + 0.25 * float(k % 4) + _rng.randf_range(-0.04, 0.04)
		if cara == 0:
			_papel(Vector3(x0 - 0.04, 1.0 + 0.55 * (k % 3) + 2.2 * float(k % 2), cz + u * d), -90.0, 0.8, 1.0, avisos[k], col_papel[k % 5])
		elif cara == 1:
			_papel(Vector3(cx + u * w, 1.0 + 0.7 * (k % 3), z1 + 0.04), 0.0, 0.8, 1.0, avisos[k], col_papel[k % 5])
		else:
			_papel(Vector3(cx + u * w, 1.2 + 0.9 * (k % 2), z0 - 0.04), 180.0, 0.8, 1.0, avisos[k], col_papel[k % 5])
	_bx(self, Vector3(w, 0.4, 0.4), Color("4a4b4a"), Vector3(cx, 0.2, z1 + 0.25), 0.9)       # zocalo


# ---------------------------------------------------------------------------
#  Puente peatonal diagonal con su escalera y su rampa (a la izquierda)
# ---------------------------------------------------------------------------

## Caja de concreto con pegatinas (pilares, vigas, escalones).
func _conc(tam: Vector3, pos: Vector3, giro_y: float, rep: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Personaje.caja(tam.x, tam.y, tam.z)
	mi.material_override = _mat_tex(_tex_conc, rep, 0.9)
	mi.position = pos
	mi.rotation.y = giro_y
	add_child(mi)
	return mi


func _puente() -> void:
	var a := Vector3(-23.0, 0, 11.0)                    # inicio del tablero (junto a la escalera)
	var b := Vector3(-6.0, 0, 28.6)                     # fin, del otro lado de la avenida
	var dir := b - a
	var largo := dir.length()
	var yaw := -atan2(dir.z, dir.x)
	var mid := (a + b) / 2.0
	var tablero := Node3D.new()
	tablero.position = Vector3(mid.x, 0, mid.z)
	tablero.rotation.y = yaw
	add_child(tablero)
	var viga := MeshInstance3D.new()
	viga.mesh = Personaje.caja(largo, 0.7, 2.6)
	viga.material_override = _mat_tex(_tex_conc, Vector3(largo / 6.0, 1, 1), 0.9)
	viga.position = Vector3(0, 4.25, 0)
	tablero.add_child(viga)
	for lado in [-1, 1]:
		for y in [5.1, 5.6]:
			_bx(tablero, Vector3(largo, 0.05, 0.05), Color("8a8f94"), Vector3(0, y, lado * 1.25), 0.4, Vector3.ZERO, 0.6)
		for k in range(int(largo / 1.5) + 1):
			_bx(tablero, Vector3(0.05, 1.0, 0.05), Color("8a8f94"), Vector3(-largo / 2.0 + k * 1.5, 5.1, lado * 1.25), 0.4, Vector3.ZERO, 0.6)
	for zz in [14.6, 24.4]:                             # pilares a cada lado de la calzada
		var t: float = (float(zz) - a.z) / dir.z
		_conc(Vector3(1.4, 3.9, 1.8), Vector3(a.x + dir.x * t, 1.95, zz), yaw, Vector3(1, 2, 1))
	# Descanso y escalera de concreto que baja hacia el este, con barandas naranjas.
	_conc(Vector3(3.8, 0.7, 5.0), Vector3(-22.4, 4.25, 10.4), 0.0, Vector3(1, 1, 1))
	_conc(Vector3(1.2, 3.9, 4.6), Vector3(-23.0, 1.95, 10.4), 0.0, Vector3(1, 2, 1))
	var pasos := 24
	var run := 8.8 / pasos
	for i in range(pasos):
		var tope := maxf(4.6 - (i + 1) * 4.6 / pasos, 0.05)
		_conc(Vector3(run, tope, 4.7), Vector3(-20.5 + run * (i + 0.5), tope / 2.0, 10.4), 0.0, Vector3(1, 1, 1))
	var ang_e := -rad_to_deg(atan2(4.6, 8.8))
	for zz in [8.05, 10.4, 12.75]:
		for dy in [0.95, 0.5]:
			_bx(self, Vector3(9.93, 0.05, 0.05), Color("e68a2e"), Vector3(-16.1, 2.3 + dy, zz), 0.5, Vector3(0, 0, ang_e), 0.3)
	# Rampa larga que baja hacia el norte, con soportes y barandas.
	var ang_r := -rad_to_deg(atan2(4.4, 13.5))
	var rampa := _conc(Vector3(2.6, 0.3, 14.0), Vector3(-23.0, 2.4, 1.15), 0.0, Vector3(1, 4, 1))
	rampa.rotation_degrees.x = ang_r
	for sx in [-1, 1]:
		_bx(self, Vector3(0.05, 0.05, 14.0), Color("8a8f94"), Vector3(-23.0 + sx * 1.3, 3.35, 1.15), 0.4, Vector3(ang_r, 0, 0), 0.6)
		_bx(self, Vector3(0.05, 0.05, 14.0), Color("8a8f94"), Vector3(-23.0 + sx * 1.3, 2.9, 1.15), 0.4, Vector3(ang_r, 0, 0), 0.6)
	for zz in [5.0, 1.0, -3.0]:
		var y_tope: float = 0.2 + (float(zz) + 5.6) / 13.5 * 4.4
		_conc(Vector3(2.4, y_tope - 0.2, 0.5), Vector3(-23.0, (y_tope - 0.2) / 2.0, zz), 0.0, Vector3(1, 1, 1))
	# Escalera del otro lado, dentro del callejon entre dos locales.
	_conc(Vector3(3.0, 0.7, 3.0), Vector3(-6.0, 4.25, 29.0), 0.0, Vector3(1, 1, 1))
	_conc(Vector3(1.6, 3.9, 1.6), Vector3(-6.0, 1.95, 28.2), 0.0, Vector3(1, 2, 1))
	for i in range(24):
		var tope := maxf(4.6 - (i + 1) * 4.6 / 24.0, 0.05)
		_conc(Vector3(2.6, tope, 0.3), Vector3(-6.0, tope / 2.0, 30.5 + 0.3 * (i + 0.5)), 0.0, Vector3(1, 1, 1))


# ---------------------------------------------------------------------------
#  Mobiliario del anden
# ---------------------------------------------------------------------------

func _mobiliario() -> void:
	_carrito(Vector3(-14.0, 0, 4.2), "tinto", Color("e8c23a"), 90)
	_carrito(Vector3(22.0, 0, 9.0), "fruta", Color("d9422b"), -90)
	_banca(Vector3(-17.5, 0, 5.0), 90)
	_banca(Vector3(3.0, 0, 10.5), 0)
	_bicicletas(Vector3(28.0, 0, 12.0))
	var x := -50.0
	while x < 62.0:                                         # arboles de anden junto a la avenida
		_arbol_calle(Vector3(x, 0, 14.4), 5.5)
		x += 9.0
	_cil(self, 0.05, 3.2, Color("2a2a2e"), Vector3(6.5, 1.6, 15.0), 0.5)           # semaforo
	_bx(self, Vector3(0.28, 0.85, 0.22), Color("1a1a1a"), Vector3(6.5, 3.2, 14.85), 0.5)
	var luces := [Color("d9422b"), Color("e8a03a"), Color("3aa85a")]
	for j in range(3):
		_emisivo(_esf(self, 0.08, luces[j], Vector3(6.5, 3.45 - 0.27 * j, 14.7), Vector3.ONE, 0.3), luces[j], 3.0 if j == 0 else 0.4)
	_cil(self, 0.04, 2.6, Color("5a5e64"), Vector3(12.5, 1.3, 15.0), 0.4)
	_cartel("CARRERA 30", "fredoka", 1.5, 0.4, 0.0, Color("2a5fb5"), Color("ffffff"), Vector3(12.5, 2.6, 14.9), 180.0)


func _alumbrado() -> void:
	var cabezas: Array = []
	for i in range(-8, 9):
		var x := i * 7.0
		_cil(self, 0.07, 6.5, Color("2a2e33"), Vector3(x, 3.25, 15.2), 0.5)
		_bx(self, Vector3(0.14, 0.12, 1.3), Color("2a2e33"), Vector3(x, 6.5, 15.8), 0.5)
		_emisivo(_bx(self, Vector3(0.4, 0.1, 0.7), Color("ffd9a0"), Vector3(x, 6.4, 16.4), 0.3), Color("ffd9a0"), 3.0)
		cabezas.append(Vector3(x, 6.5, 15.8))
	for i in range(cabezas.size() - 1):
		_cable(cabezas[i], cabezas[i + 1], 0.35)
	for x in [-8.0, 16.0]:                                  # luz real sobre el anden
		var o := OmniLight3D.new()
		o.position = Vector3(x, 5.5, 13.5)
		o.light_color = Color("ffc88a")
		o.light_energy = 1.6
		o.omni_range = 12.0
		add_child(o)


# ---------------------------------------------------------------------------
#  Gente: fila del puesto, vendedores y peatones con paraguas
# ---------------------------------------------------------------------------

func _gente() -> void:
	var pieles := [Color("c99672"), Color("a5714f"), Color("e0b090"), Color("7a4e36")]
	var pelos := [Color("1a1410"), Color("2a1d16"), Color("5a3a22"), Color("111111")]
	var chaqs := [Color("a02828"), Color("3a5a9a"), Color("2a2a30"), Color("d8d0c0"), Color("3a7a4a"), Color("c0407a")]
	var jeans := [Color("2c3f66"), Color("1f2a44"), Color("3a4a6a")]
	# Fila frente al puesto de Sara Valentina (el mostrador mira hacia el este, a los jugadores).
	for d in [[-5.9, 3.7], [-5.7, 2.9], [-5.6, 2.0], [-5.7, 1.2]]:
		var k := _rng.randi()
		var p := _persona(pieles[k % 4], pelos[(k / 3) % 4], chaqs[k % 6], jeans[k % 3], true)
		p.position = Vector3(d[0], 0, d[1])
		p.rotation_degrees.y = 80.0 + _rng.randf_range(-8, 8)
		add_child(p)
	for d in [[Vector3(-8.5, 0, 2.0), 80.0], [Vector3(-14.7, 0, 4.2), 90.0], [Vector3(22.7, 0, 9.0), -90.0]]:
		var p := _persona(pieles[1], pelos[0], Color("e8c23a"), jeans[0], false)
		p.position = d[0]
		p.rotation_degrees.y = d[1]
		add_child(p)
	# Gente esperando junto al edificio de murales y al pie de la escalera.
	for d in [[3.4, 7.2, 180.0], [4.2, 7.6, 160.0], [-12.0, 14.0, 0.0]]:
		var k := _rng.randi()
		var p := _persona(pieles[k % 4], pelos[(k / 3) % 4], chaqs[k % 6], jeans[k % 3], true, Color("1f2a4a") if k % 2 == 0 else Color(0, 0, 0, 0))
		p.position = Vector3(d[0], 0, d[1])
		p.rotation_degrees.y = d[2]
		add_child(p)
	var paraguas := [Color("1f2a4a"), Color("2a2a30"), Color("7a1f2a"), Color("1f4a3a")]
	for i in range(6):
		var p := _persona(pieles[i % 4], pelos[i % 4], chaqs[(i + 2) % 6], jeans[i % 3], i % 2 == 0, paraguas[i % 4] if i % 2 == 1 else Color(0, 0, 0, 0))
		var v := 0.8 + 0.25 * i if i % 2 == 0 else -(0.7 + 0.2 * i)
		p.position = Vector3(_rng.randf_range(-40, 40), 0, 13.2 + 0.3 * i)
		p.rotation_degrees.y = -90.0 if v > 0.0 else 90.0
		add_child(p)
		_peatones.append({"n": p, "v": v, "min": -50.0, "max": 55.0, "fase": float(i)})
