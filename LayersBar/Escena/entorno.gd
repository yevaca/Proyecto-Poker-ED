class_name Entorno
extends Node3D
## El mundo alrededor de la zona de juego: la avenida con su trafico (bus, taxi,
## carro y moto que pasan), edificios al otro lado, el campus con su reja y
## edificios de ladrillo, la calle lateral con vendedores (tinto, frutas, chance),
## paradero, bicicletas, postes de luz, semaforo, gente en la fila del puesto y
## peatones con paraguas. Asi, cuando la camara se mueve en las cinematicas,
## siempre hay algo interesante de fondo y no solo un plano.

var _vehiculos: Array = []    # {"n": Node3D, "v": velocidad en x, "min", "max"}
var _peatones: Array = []     # igual, con "fase" para el balanceo al caminar
var _t := 0.0
var _rng := RandomNumberGenerator.new()


func construir() -> void:
	_rng.seed = 11
	_avenida()
	_edificios()
	_campus()
	_entrada()
	_alameda()
	_calle_izquierda()
	_lado_izquierdo()
	_reja_lateral()
	_lado_derecho()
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


# ---------------------------------------------------------------------------
#  Ayudas
# ---------------------------------------------------------------------------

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


# ---------------------------------------------------------------------------
#  Texturas
# ---------------------------------------------------------------------------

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


# ---------------------------------------------------------------------------
#  Avenida con trafico
# ---------------------------------------------------------------------------

func _avenida() -> void:
	var asfalto := PlaneMesh.new()
	asfalto.size = Vector2(110, 12)
	var mi := MeshInstance3D.new()
	mi.mesh = asfalto
	mi.material_override = _mat_tex(_tex_asfalto(), Vector3(36, 4, 1), 0.6)
	mi.position = Vector3(0, -0.005, 16.5)
	add_child(mi)
	_bx(self, Vector3(110, 0.15, 0.3), Color("55575a"), Vector3(0, 0.075, 10.5), 0.9)      # sardinel cercano
	_bx(self, Vector3(110, 0.15, 0.3), Color("55575a"), Vector3(0, 0.075, 22.5), 0.9)
	_bx(self, Vector3(110, 0.1, 4.0), Color("74777a"), Vector3(0, 0.05, 24.5), 0.8)        # anden de enfrente
	for dz in [-0.12, 0.12]:                                                                # doble linea amarilla
		_bx(self, Vector3(110, 0.012, 0.1), Color("e8c23a"), Vector3(0, 0.006, 16.5 + dz), 0.7)
	var mm := MultiMesh.new()                                                               # rayas blancas discontinuas
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Personaje.caja(2.0, 0.012, 0.12)
	mm.instance_count = 74
	for i in range(37):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(-54.0 + i * 3.0, 0.006, 13.5)))
		mm.set_instance_transform(37 + i, Transform3D(Basis.IDENTITY, Vector3(-54.0 + i * 3.0, 0.006, 19.5)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Personaje._mat(Color("e8e8e0"), 0.7)
	add_child(mmi)
	for k in range(10):                                                                     # cebra peatonal
		_bx(self, Vector3(3.0, 0.012, 0.45), Color("e8e8e0"), Vector3(8.5, 0.006, 11.1 + k * 1.1), 0.7)
	# Vehiculos que pasan sin parar.
	_poner_vehiculo(_bus(), 13.9, 3.6)
	_poner_vehiculo(_taxi(), 19.0, -5.0)
	_poner_vehiculo(_carro(Color("2f62c4")), 19.2, -5.6)
	_poner_vehiculo(_carro(Color("c9ccd0")), 14.0, 5.0)
	_poner_vehiculo(_moto(), 12.1, 7.5)
	_poner_vehiculo(_taxi(), 14.0, 4.2)


## Pone un vehiculo en su carril. eje 0: va por la avenida (x); eje 2: por la calle lateral (z).
func _poner_vehiculo(nodo: Node3D, carril: float, v: float, eje: int = 0) -> void:
	if eje == 0:
		nodo.position = Vector3(_rng.randf_range(-30.0, 30.0), 0, carril)
		nodo.rotation_degrees.y = 0.0 if v > 0.0 else 180.0
	else:
		nodo.position = Vector3(carril, 0, _rng.randf_range(-30.0, 30.0))
		nodo.rotation_degrees.y = -90.0 if v > 0.0 else 90.0
	add_child(nodo)
	_vehiculos.append({"n": nodo, "v": v, "min": -42.0, "max": 42.0, "eje": eje})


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


# ---------------------------------------------------------------------------
#  Edificios, valla publicitaria y cerros
# ---------------------------------------------------------------------------

func _edificios() -> void:
	# Fachadas al otro lado de la avenida.
	var paleta := [Color("8a4a3a"), Color("a09a8c"), Color("7a8088"), Color("b59a78"), Color("6f6a64")]
	var x := -50.0
	var i := 0
	while x < 50.0:
		var w := _rng.randf_range(7.0, 11.0)
		var h := _rng.randf_range(12.0, 30.0)
		_edificio(Vector3(x + w / 2.0, 0, _rng.randf_range(28.0, 31.0)), w, h, 8.0, paleta[i % paleta.size()], 100 + i)
		x += w + _rng.randf_range(0.0, 1.5)
		i += 1
	# Vallas sobre dos azoteas.
	_cartel("SE ARRIENDA", "bangers", 4.0, 1.3, 2.0, Color("e8c23a"), Color("c0281f"), Vector3(-8.0, 20.6, 26.6), 180.0)
	_cartel("GRAN LIQUIDACIÓN", "chewy", 5.0, 1.2, -2.0, Color("2f62c4"), Color("ffffff"), Vector3(14.0, 25.4, 26.6), 180.0)


func _campus() -> void:
	# Edificios del campus a lo lejos, detras de los arboles (el de techo rojo, como en la foto).
	_edificio(Vector3(-30.0, 0, -30.0), 12.0, 11.0, 8.0, Color("9a4e3c"), 201)
	_edificio(Vector3(8.0, 0, -32.0), 14.0, 15.0, 9.0, Color("a15a44"), 202)
	var techo := PrismMesh.new()
	techo.size = Vector3(10.0, 3.0, 9.0)
	var t := MeshInstance3D.new()
	t.mesh = techo
	t.material_override = Personaje._mat(Color("b0402a"), 0.8)
	var rojo := _edificio(Vector3(24.0, 0, -27.0), 10.0, 8.0, 8.0, Color("b0875e"), 203)
	t.position = Vector3(0, 9.6, 0)
	rojo.add_child(t)
	_edificio(Vector3(40.0, 0, -22.0), 10.0, 12.0, 12.0, Color("a09a8c"), 205)
	_edificio(Vector3(-12.0, 0, -45.0), 16.0, 14.0, 10.0, Color("a4503c"), 206)
	_edificio(Vector3(34.0, 0, -8.0), 10.0, 13.0, 30.0, Color("9a4e3c"), 207)         # a la derecha, ya dentro del campus
	# El campus es un bosque: arboles por todo el pasto detras de la reja.
	_bosque(-32.0, 30.0, -26.0, -8.0, 40, true)
	_bosque(16.0, 38.0, -6.0, 10.0, 22, false)


## Arboles repartidos al azar en un rectangulo (sin tapar la alameda, el puente ni la escalera).
func _bosque(x0: float, x1: float, z0: float, z1: float, n: int, esquivar: bool) -> void:
	var puestos := 0
	var intentos := 0
	while puestos < n and intentos < n * 6:
		intentos += 1
		var pos := Vector3(_rng.randf_range(x0, x1), 0, _rng.randf_range(z0, z1))
		if esquivar:
			if absf(pos.x - Sala.GATE_X) < 10.0:
				continue                                           # la alameda va por aqui
			if pos.x > -8.0 and pos.x < 15.0 and pos.z > -13.5 and pos.z < -7.5:
				continue                                           # puente y escalera
		_arbol(pos, _rng.randf_range(8.0, 14.0), _rng.randi() % 3)
		puestos += 1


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


# ---------------------------------------------------------------------------
#  Entrada a la universidad: porton abierto, y detras una alameda enorme
# ---------------------------------------------------------------------------

func _entrada() -> void:
	var piedra := Color("8a8478")
	for sx in [-1, 1]:
		var px: float = Sala.GATE_X + sx * (Sala.GATE_W + 0.45)
		_bx(self, Vector3(0.9, 3.2, 0.9), piedra, Vector3(px, 1.6, Sala.Z_REJA), 0.9)
		_bx(self, Vector3(1.05, 0.15, 1.05), piedra.darkened(0.2), Vector3(px, 3.27, Sala.Z_REJA), 0.9)
		var farol := _esf(self, 0.2, Color("ffd9a0"), Vector3(px, 3.6, Sala.Z_REJA), Vector3.ONE, 0.3)
		_emisivo(farol, Color("ffd9a0"), 2.5)
		# Hoja del porton, abierta hacia adentro: dos rieles y barrotes.
		var hoja := Node3D.new()
		hoja.position = Vector3(Sala.GATE_X + sx * Sala.GATE_W, 0, Sala.Z_REJA)
		hoja.rotation_degrees.y = 75.0 * sx
		add_child(hoja)
		var largo := Sala.GATE_W - 0.05
		for y in [0.3, 1.8]:
			_bx(hoja, Vector3(largo, 0.06, 0.06), Color("121417"), Vector3(-sx * largo / 2.0, y, 0), 0.45, Vector3.ZERO, 0.5)
		for k in range(8):
			_bx(hoja, Vector3(0.035, 1.9, 0.035), Color("121417"), Vector3(-sx * (0.1 + k * (largo - 0.1) / 7.0), 1.05, 0), 0.45, Vector3.ZERO, 0.5)
	# Letrero sobre la entrada.
	_bx(self, Vector3(4.4, 0.08, 0.1), Color("121417"), Vector3(Sala.GATE_X, 3.45, Sala.Z_REJA), 0.5, Vector3.ZERO, 0.5)
	_cartel("UNIVERSIDAD NACIONAL", "fredoka", 3.6, 0.42, 0.0, Color("2f4a38"), Color("f0e6c8"), Vector3(Sala.GATE_X, 3.12, Sala.Z_REJA + 0.05))


func _alameda() -> void:
	var aux := Sala.new()                                       # solo para reutilizar su textura de baldosa
	var tex: ImageTexture = aux._tex_baldosa()
	aux.free()
	var camino := PlaneMesh.new()
	camino.size = Vector2(6.0, 90.0)
	var mi := MeshInstance3D.new()
	mi.mesh = camino
	mi.material_override = _mat_tex(tex, Vector3(2.5, 38, 1), 0.35)
	mi.position = Vector3(Sala.GATE_X, 0.004, -50.0)
	add_child(mi)
	# Cuatro filas de arboles grandes a lo largo del camino y faroles entre ellos.
	var i := 0
	var z := -14.0
	while z > -90.0:
		for dx in [-4.4, 4.4, -9.5, 9.5]:
			_arbol(Vector3(Sala.GATE_X + dx + _rng.randf_range(-0.4, 0.4), 0, z + _rng.randf_range(-1.0, 1.0)), _rng.randf_range(11.0, 15.0), (i + int(absf(dx))) % 3)
		if i % 2 == 0:
			for sx in [-1, 1]:
				_cil(self, 0.05, 3.6, Color("2a2e33"), Vector3(Sala.GATE_X + sx * 3.3, 1.8, z - 3.0), 0.5)
				var g := _esf(self, 0.17, Color("ffd9a0"), Vector3(Sala.GATE_X + sx * 3.3, 3.7, z - 3.0), Vector3.ONE, 0.3)
				_emisivo(g, Color("ffd9a0"), 2.5)
		z -= 6.0
		i += 1
	for zb in [-22.0, -40.0]:
		_banca(Vector3(Sala.GATE_X - 3.0, 0, zb), 90)
		_banca(Vector3(Sala.GATE_X + 3.0, 0, zb - 6.0), -90)
	_edificio(Vector3(Sala.GATE_X, 0, -100.0), 36.0, 22.0, 10.0, Color("a4503c"), 208)     # el edificio del fondo del pasillo


# ---------------------------------------------------------------------------
#  Calle lateral (izquierda) con edificios cualquiera
# ---------------------------------------------------------------------------

func _calle_izquierda() -> void:
	var asf := PlaneMesh.new()
	asf.size = Vector2(8.0, 100.0)
	var mi := MeshInstance3D.new()
	mi.mesh = asf
	mi.material_override = _mat_tex(_tex_asfalto(), Vector3(3, 33, 1), 0.6)
	mi.position = Vector3(-19.0, -0.005, 5.0)
	add_child(mi)
	_bx(self, Vector3(1.0, 0.1, 100), Color("7e8082"), Vector3(-14.5, 0.05, 5.0), 0.8)       # anden pegado a la plaza
	_bx(self, Vector3(0.3, 0.15, 100), Color("55575a"), Vector3(-15.15, 0.075, 5.0), 0.9)
	_bx(self, Vector3(0.3, 0.15, 100), Color("55575a"), Vector3(-22.85, 0.075, 5.0), 0.9)
	_bx(self, Vector3(4.0, 0.1, 100), Color("74777a"), Vector3(-25.0, 0.05, 5.0), 0.8)        # anden de enfrente
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Personaje.caja(0.12, 0.012, 2.0)
	mm.instance_count = 34
	for i in range(34):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(-19.0, 0.006, -45.0 + i * 3.0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = Personaje._mat(Color("e8c23a"), 0.7)
	add_child(mmi)
	# Trafico por la calle y carros parqueados.
	_poner_vehiculo(_carro(Color("c0392b")), -19.8, 5.0, 2)
	_poner_vehiculo(_taxi(), -21.6, -4.5, 2)
	_poner_vehiculo(_carro(Color("e8e8e0")), -21.8, -5.5, 2)
	var colores := [Color("2f62c4"), Color("3a9a52"), Color("9a9ea4"), Color("d9722b"), Color("1a1a20")]
	var zs := [-9.0, -3.0, 2.5, 8.0, 14.0, 22.0]
	for k in range(zs.size()):
		var c := _carro(colores[k % colores.size()])
		c.position = Vector3(-16.4, 0, zs[k])
		c.rotation_degrees.y = 90.0
		add_child(c)
	# Edificios cualquiera al otro lado de la calle, con arboles y faroles en el anden.
	var paleta := [Color("8a4a3a"), Color("a09a8c"), Color("7a8088"), Color("b59a78"), Color("6f6a64")]
	var z := -45.0
	var i := 0
	while z < 55.0:
		var d := _rng.randf_range(8.0, 12.0)
		_edificio(Vector3(-31.0, 0, z + d / 2.0), 8.0, _rng.randf_range(10.0, 26.0), d, paleta[i % paleta.size()], 300 + i)
		z += d + _rng.randf_range(0.0, 1.5)
		i += 1
	for k in range(-4, 6):
		_arbol_calle(Vector3(-24.2, 0, k * 8.0), 5.5)
		_cil(self, 0.06, 6.0, Color("2a2e33"), Vector3(-23.4, 3.0, k * 8.0 + 4.0), 0.5)
		var cab := _bx(self, Vector3(0.7, 0.1, 0.4), Color("ffd9a0"), Vector3(-22.9, 6.0, k * 8.0 + 4.0), 0.3)
		_emisivo(cab, Color("ffd9a0"), 3.0)


# ---------------------------------------------------------------------------
#  Reja del campus a la derecha, con el campus lleno de arboles detras
# ---------------------------------------------------------------------------

func _reja_lateral() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Personaje.caja(0.03, 1.9, 0.03)
	var nb := 125
	mm.instance_count = nb
	for i in range(nb):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(14.0, 0.95, Sala.Z_REJA + 16.1 * float(i) / (nb - 1))))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var negro := Personaje._mat(Color("121417"), 0.45)
	negro.metallic = 0.5
	mmi.material_override = negro
	add_child(mmi)
	for y in [0.35, 1.7]:
		_bx(self, Vector3(0.045, 0.045, 16.1), Color("121417"), Vector3(14.0, y, Sala.Z_REJA + 8.05), 0.45, Vector3.ZERO, 0.5)
	for k in range(6):
		_bx(self, Vector3(0.09, 2.1, 0.09), Color("121417"), Vector3(14.0, 1.05, Sala.Z_REJA + k * 3.2), 0.45, Vector3.ZERO, 0.5)
	# Pasillo con faroles dentro del campus, paralelo a la reja.
	for k in range(5):
		_cil(self, 0.05, 3.4, Color("2a2e33"), Vector3(17.5, 1.7, -4.0 + k * 3.5), 0.5)
		var g := _esf(self, 0.16, Color("ffd9a0"), Vector3(17.5, 3.5, -4.0 + k * 3.5), Vector3.ONE, 0.3)
		_emisivo(g, Color("ffd9a0"), 2.5)


func _cerros() -> void:
	# Los cerros de Bogota: siluetas verdes y brumosas al fondo.
	for d in [[Vector3(-45, -3, -75), Vector3(40, 16, 18)], [Vector3(5, -4, -80), Vector3(50, 20, 20)], [Vector3(55, -3, -72), Vector3(38, 15, 16)],
			[Vector3(-75, -3, 5), Vector3(18, 14, 40)], [Vector3(75, -3, -5), Vector3(18, 16, 40)]]:
		var mi := _esf(self, 1.0, Color("2f4538"), d[0], d[1], 1.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------------------
#  Carritos y mobiliario de la calle (izquierda y derecha)
# ---------------------------------------------------------------------------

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


func _lado_izquierdo() -> void:
	_carrito(Vector3(-9.2, 0, 1.4), "tinto", Color("e8c23a"), 90)
	_carrito(Vector3(-9.3, 0, 5.4), "fruta", Color("d9422b"), 90)
	_banca(Vector3(-12.6, 0, -2.5), 90)
	_bicicletas(Vector3(-12.6, 0, 7.5))
	for k in range(3):
		_arbol_calle(Vector3(-14.6, 0, -3.0 + 5.5 * k), 6.0)


func _lado_derecho() -> void:
	# Paradero con techo, vidrio, banca y aviso luminoso.
	var p := Node3D.new()
	p.position = Vector3(9.7, 0, 4.5)
	p.rotation_degrees.y = -90
	add_child(p)
	for sx in [-1, 1]:
		_cil(p, 0.04, 2.5, Color("8a8f94"), Vector3(sx * 1.4, 1.25, -0.6), 0.4)
	_bx(p, Vector3(3.0, 0.1, 1.5), Color("d8d8d8"), Vector3(0, 2.5, -0.1), 0.5, Vector3(-4, 0, 0))
	var vidrio := _bx(p, Vector3(2.8, 1.8, 0.04), Color(0.6, 0.8, 0.9, 0.3), Vector3(0, 1.3, -0.7), 0.1)
	(vidrio.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_bx(p, Vector3(2.4, 0.08, 0.4), Color("5a5e64"), Vector3(0, 0.5, -0.5), 0.5, Vector3.ZERO, 0.5)
	var aviso := _bx(p, Vector3(0.9, 1.4, 0.08), Color("f0e6f6"), Vector3(1.7, 1.2, -0.6), 0.4)
	_emisivo(aviso, Color("f0e6f6"), 1.2)
	_cartel("PARADERO", "fredoka", 1.6, 0.3, 0.0, Color("2f62c4"), Color("ffffff"), Vector3(0, 2.75, -0.7), 0.0).reparent(p, false)
	# Carrito de venta (chocolates y dulces) bajo sombrilla.
	_carrito(Vector3(9.4, 0, -1.6), "tinto", Color("c8281e"), -90)
	# Senal de la calle y semaforo.
	_cil(self, 0.04, 2.6, Color("5a5e64"), Vector3(9.9, 1.3, 8.6), 0.4)
	_cartel("CARRERA 30", "fredoka", 1.5, 0.4, 0.0, Color("2a5fb5"), Color("ffffff"), Vector3(9.8, 2.6, 8.6), -90.0)
	_cil(self, 0.05, 3.2, Color("2a2a2e"), Vector3(6.5, 1.6, 10.3), 0.5)
	_bx(self, Vector3(0.28, 0.85, 0.22), Color("1a1a1a"), Vector3(6.5, 3.2, 10.15), 0.5)
	var luces := [Color("d9422b"), Color("e8a03a"), Color("3aa85a")]
	for j in range(3):
		var l := _esf(self, 0.08, luces[j], Vector3(6.5, 3.45 - 0.27 * j, 10.0), Vector3.ONE, 0.3)
		_emisivo(l, luces[j], 3.0 if j == 0 else 0.4)
	for j in range(3):
		_arbol_calle(Vector3(6.0 + 4.0 * j, 0, 9.4), 5.0)


func _arbol_calle(pos: Vector3, altura: float) -> void:
	_cil(self, 0.12, altura * 0.55, Color("5a4a3c"), pos + Vector3(0, altura * 0.275, 0), 0.9)
	var cols := [Color("4b7a35"), Color("5e8c3c"), Color("3f6a30")]
	for k in range(4):
		_esf(self, altura * 0.17 - 0.03 * k, cols[k % 3], pos + Vector3(0.35 * sin(k * 2.1), altura * 0.62 + 0.4 * k, 0.35 * cos(k * 2.1)), Vector3(1, 0.9, 1), 0.9)


# ---------------------------------------------------------------------------
#  Alumbrado de la avenida
# ---------------------------------------------------------------------------

func _alumbrado() -> void:
	var cabezas: Array = []
	for i in range(-3, 4):
		var x := i * 6.5 - 1.5
		_cil(self, 0.07, 6.5, Color("2a2e33"), Vector3(x, 3.25, 10.1), 0.5)
		_bx(self, Vector3(0.14, 0.12, 1.3), Color("2a2e33"), Vector3(x, 6.5, 9.5), 0.5)
		var cab := _bx(self, Vector3(0.4, 0.1, 0.7), Color("ffd9a0"), Vector3(x, 6.4, 9.0), 0.3)
		_emisivo(cab, Color("ffd9a0"), 3.0)
		cabezas.append(Vector3(x, 6.5, 9.5))
	for i in range(cabezas.size() - 1):                          # cables entre postes
		_cable(cabezas[i], cabezas[i + 1], 0.35)
	for x in [-7.0, 7.0]:                                        # luz real sobre el anden
		var o := OmniLight3D.new()
		o.position = Vector3(x, 5.5, 8.5)
		o.light_color = Color("ffc88a")
		o.light_energy = 1.6
		o.omni_range = 11.0
		add_child(o)


func _cable(a: Vector3, b: Vector3, caida: float) -> void:
	var prev := a
	for i in range(1, 9):
		var u := float(i) / 8.0
		var pos := a.lerp(b, u) - Vector3(0, caida * 4.0 * u * (1.0 - u), 0)
		var mid := (prev + pos) / 2.0
		var seg := _bx(self, Vector3(0.015, 0.015, prev.distance_to(pos)), Color("111111"), mid, 0.6)
		seg.look_at_from_position(mid, pos, Vector3.UP)
		prev = pos


# ---------------------------------------------------------------------------
#  Gente: fila del puesto, vendedores y peatones con paraguas
# ---------------------------------------------------------------------------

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


func _gente() -> void:
	var pieles := [Color("c99672"), Color("a5714f"), Color("e0b090"), Color("7a4e36")]
	var pelos := [Color("1a1410"), Color("2a1d16"), Color("5a3a22"), Color("111111")]
	var chaqs := [Color("a02828"), Color("3a5a9a"), Color("2a2a30"), Color("d8d0c0"), Color("3a7a4a"), Color("c0407a")]
	var jeans := [Color("2c3f66"), Color("1f2a44"), Color("3a4a6a")]
	# Fila en el puesto de Sara Valentina, de espaldas a la zona de juego.
	for d in [[-5.3, -3.3], [-4.55, -3.15], [-3.85, -3.2], [-3.2, -3.35]]:
		var k := _rng.randi()
		var p := _persona(pieles[k % 4], pelos[(k / 3) % 4], chaqs[k % 6], jeans[k % 3], true)
		p.position = Vector3(d[0], 0, d[1])
		p.rotation_degrees.y = _rng.randf_range(-10, 10)
		add_child(p)
	# Vendedores detras de sus carritos.
	for d in [[Vector3(-9.9, 0, 1.4), 90.0], [Vector3(-10.0, 0, 5.4), 90.0], [Vector3(10.2, 0, -1.6), -90.0]]:
		var p := _persona(pieles[1], pelos[0], Color("e8c23a"), jeans[0], false)
		p.position = d[0]
		p.rotation_degrees.y = d[1]
		add_child(p)
	# Peatones que caminan por el anden con paraguas oscuros.
	var paraguas := [Color("1f2a4a"), Color("2a2a30"), Color("7a1f2a"), Color("1f4a3a")]
	for i in range(5):
		var p := _persona(pieles[i % 4], pelos[i % 4], chaqs[(i + 2) % 6], jeans[i % 3], i % 2 == 0, paraguas[i % 4] if i % 2 == 1 else Color(0, 0, 0, 0))
		var v := 0.8 + 0.25 * i if i % 2 == 0 else -(0.7 + 0.2 * i)
		p.position = Vector3(_rng.randf_range(-12, 12), 0, 8.8 + 0.35 * i)
		p.rotation_degrees.y = -90.0 if v > 0.0 else 90.0
		add_child(p)
		_peatones.append({"n": p, "v": v, "min": -14.0, "max": 14.0, "fase": float(i)})
