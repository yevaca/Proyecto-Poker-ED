class_name Sala
extends Node3D
## Escenario: la CALLE junto al puesto de Pizzeria Sara Valentina (salida de la 30
## de la Universidad Nacional). Piso de baldosas mojadas, reja negra con pasto y
## arboles atras, el puente peatonal lleno de pegatinas, un poste con afiches,
## llovizna y una guirnalda de bombillos de una fiesta que nadie recogio.
##
## Cada jugador se sienta en un butaco de plastico rojo (como los de los puestos
## de comida) y frente a el tiene un butaco pequeno con su pistola y sus cartas.
## En el centro, sobre una canasta azul, esta la porcion de pizza que se disputan.
## Todo se arma por codigo: formas basicas, texturas con ruido y luces.
##
## Efectos extra (niebla volumetrica, oclusion ambiental, brillo) se activan en el
## modo grafico potente; en el modo compatible simplemente no se ven.

const RX := 1.9          # radio base: los jugadores se sientan a 1.5 * RX
const RZ := 1.9
const R_BUTACO := 1.85   # distancia del butaco pequeno (pistola y cartas) al centro
const ALTO_BUTACO := 0.42    # altura de la tapa del butaco pequeno
const ALTO_PIZZA := 0.4      # altura de la canasta del centro
const ANCHO := 8.0       # medio ancho de la zona de juego (x)
const FONDO := 6.5       # medio largo (z)
const Z_REJA := -5.6     # donde esta la reja negra
const GATE_X := -8.5     # centro de la entrada a la universidad (portón abierto en la reja)
const GATE_W := 2.2      # medio ancho de la entrada

var personajes: Array = []     # Personaje por asiento
var foco_suspenso: SpotLight3D  # luz dramatica sobre quien va a disparar
var _tirador := -1
var pizza: Node3D              # la rebanada del centro (el premio)
var armas: Array = []          # Pistola de cada jugador
var butacos: Array = []        # butaco pequeno de cada jugador (pistola + cartas)
var _pos_reposo: Array = []
var _rot_reposo: Array = []
var lampara: SpotLight3D
var _t := 0.0
var _sig_parpadeo := 2.0
var _rng := RandomNumberGenerator.new()


func construir(n: int, disenos: Array) -> void:
	_rng.seed = 7
	_ambiente()
	_suelo()
	_fondo()
	_puente()
	_puesto()
	_postes()
	_centro()
	_decoracion()
	_lluvia()
	var entorno := Entorno.new()
	add_child(entorno)
	entorno.construir()
	for i in range(n):
		var p := Personaje.new(disenos[i])
		var ang := PI / 2.0 + TAU * float(i) / float(n)
		p.position = Vector3(cos(ang) * RX * 1.5, 0, sin(ang) * RZ * 1.5)
		p.rotation.y = atan2(p.position.x, p.position.z)   # su cara esta en -z: mira al centro
		add_child(p)
		personajes.append(p)
	_armas(n)
	set_process(true)


# ---------------------------------------------------------------------------
#  Ayudas de construccion
# ---------------------------------------------------------------------------

## Caja de color bajo `padre`; `metal` > 0 la hace metalica (laminas, reja).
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


func _cil(padre: Node3D, r: float, h: float, c: Color, pos: Vector3, rough: float = 0.7, rot: Vector3 = Vector3.ZERO, seg: int = 16) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = seg
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = Personaje._mat(c, rough)
	mi.position = pos
	mi.rotation_degrees = rot
	padre.add_child(mi)
	return mi


func _emisivo(mi: MeshInstance3D, c: Color, energia: float) -> void:
	var m: StandardMaterial3D = mi.material_override
	m.albedo_color = c
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = energia
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------------------
#  Texturas procedurales
# ---------------------------------------------------------------------------

## Baldosa de concreto mojada: juntas oscuras, manchas y zonas humedas.
func _tex_baldosa() -> ImageTexture:
	var tam := 256
	var img := Image.create(tam, tam, false, Image.FORMAT_RGB8)
	var r1 := _ruido(0.02, 31)
	var r2 := _ruido(0.2, 32)
	var r3 := _ruido(0.06, 33)
	for y in range(tam):
		for x in range(tam):
			var m := (r1.get_noise_2d(x, y) + 1.0) * 0.5
			var f := (r2.get_noise_2d(x, y) + 1.0) * 0.5
			var h := (r3.get_noise_2d(x, y) + 1.0) * 0.5
			var c := Color("8e908d").lerp(Color("5f625f"), clampf(h * 1.6 - 0.5, 0.0, 0.8))      # humedad
			c = c.lerp(Color("3d3a33"), clampf((m - 0.55) * 1.6, 0.0, 0.5))                      # mugre
			c = c.darkened(f * 0.12)
			if x < 3 or y < 3:
				c = Color("3a3b3a")                                                              # junta
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## Pasto con zonas de tierra (`tierra` = parche pelado en el centro, como el del poste).
func _tex_pasto(tierra: bool) -> ImageTexture:
	var tam := 128
	var img := Image.create(tam, tam, false, Image.FORMAT_RGB8)
	var r1 := _ruido(0.06, 41)
	var r2 := _ruido(0.4, 42)
	for y in range(tam):
		for x in range(tam):
			var m := (r1.get_noise_2d(x, y) + 1.0) * 0.5
			var f := (r2.get_noise_2d(x, y) + 1.0) * 0.5
			var c := Color("4d7a30").lerp(Color("35581f"), m).lerp(Color("78a040"), f * 0.35)
			if tierra:
				var d := Vector2(x - tam / 2.0, y - tam / 2.0).length() / (tam * 0.5)
				var k := clampf((0.75 - d + (m - 0.5) * 0.5) * 4.0, 0.0, 1.0)
				c = c.lerp(Color("3b2c20").lerp(Color("5a4630"), f), k)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


## Concreto del puente: gris, con chorreras y muchas pegatinas de colores.
func _tex_concreto() -> ImageTexture:
	var tam := 256
	var img := Image.create(tam, tam, false, Image.FORMAT_RGB8)
	var r1 := _ruido(0.03, 51)
	var r2 := _ruido(0.3, 52)
	for y in range(tam):
		for x in range(tam):
			var m := (r1.get_noise_2d(x, y) + 1.0) * 0.5
			var f := (r2.get_noise_2d(x * 0.2, y) + 1.0) * 0.5
			var c := Color("a9a69c").lerp(Color("6e6c66"), clampf(m * 0.9 - 0.2 + f * 0.3 * (float(y) / tam), 0.0, 0.8))
			img.set_pixel(x, y, c)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var paleta := [Color("e8c23a"), Color("d9422b"), Color("2f62c4"), Color("e8e8e0"), Color("3a9a52"), Color("c0407a"), Color("1a1a20"), Color("e68a2e")]
	for k in range(55):                                      # pegatinas y afiches pegados
		var w := rng.randi_range(14, 44)
		var h := rng.randi_range(12, 40)
		var px := rng.randi_range(0, tam - w)
		var py := rng.randi_range(0, tam - h)
		var col: Color = paleta[rng.randi() % paleta.size()]
		img.fill_rect(Rect2i(px, py, w, h), col)
		img.fill_rect(Rect2i(px + 2, py + 2, maxi(w - 4, 1), maxi(h - 4, 1)), col.lerp(Color.WHITE, 0.25) if k % 2 == 0 else col.darkened(0.2))
	for k in range(7):                                       # trazos de grafiti
		img.fill_rect(Rect2i(rng.randi_range(0, tam - 60), rng.randi_range(0, tam - 6), rng.randi_range(30, 70), rng.randi_range(2, 5)), Color("141418"))
	return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------------------
#  Ambiente, cielo de llovizna y luces
# ---------------------------------------------------------------------------

func _ambiente() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var cielo := ProceduralSkyMaterial.new()
	cielo.sky_top_color = Color("1f2530")
	cielo.sky_horizon_color = Color("535b69")
	cielo.ground_horizon_color = Color("3e444c")
	cielo.ground_bottom_color = Color("2a2e33")
	cielo.sky_energy_multiplier = 0.6
	var sky := Sky.new()
	sky.sky_material = cielo
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.08
	env.fog_enabled = true
	env.fog_light_color = Color("4a525e")
	env.fog_density = 0.024
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.08
	env.ssao_enabled = true
	env.ssao_intensity = 2.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.012
	env.volumetric_fog_albedo = Color("b9c1c9")
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# Luz de nube cubierta, fria y suave (con sombras para los butacos).
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-62, -28, 0)
	sol.light_energy = 0.3
	sol.light_color = Color("b6c3d8")
	sol.shadow_enabled = true
	add_child(sol)
	# Luces calidas en las cuatro esquinas de la zona de juego (para que no queden negras).
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var o := OmniLight3D.new()
			o.position = Vector3(sx * (ANCHO - 1.0), 2.6, sz * (FONDO - 1.0))
			o.light_color = Color("ffb35c") if (sx * sz) > 0 else Color("ff8fb0")
			o.light_energy = 1.5
			o.omni_range = 7.5
			add_child(o)
	var turq := OmniLight3D.new()                     # reflejo turquesa cerca del puente
	turq.position = Vector3(5.5, 2.5, -3.0)
	turq.light_color = Color("2fa7a0")
	turq.light_energy = 1.0
	turq.omni_range = 8.0
	add_child(turq)


# ---------------------------------------------------------------------------
#  Piso, pasto, charcos y basura
# ---------------------------------------------------------------------------

func _suelo() -> void:
	var pasto := PlaneMesh.new()                       # pasto de fondo (alrededor de todo)
	pasto.size = Vector2(90, 90)
	_pieza_tex(pasto, _mat_tex(_tex_pasto(false), Vector3(45, 45, 1), 0.95), Vector3(0, -0.03, 0))
	var losa := PlaneMesh.new()                        # el anden, de baldosas grandes
	losa.size = Vector2(28, 16)
	_pieza_tex(losa, _mat_tex(_tex_baldosa(), Vector3(11.7, 6.7, 1), 0.28), Vector3(0, 0, 2.5))
	var g_izq := GATE_X - GATE_W
	var g_der := GATE_X + GATE_W
	_bx(self, Vector3(g_izq + 14.0, 0.14, 0.3), Color("4a4b4a"), Vector3((-14.0 + g_izq) / 2.0, 0.07, -5.5), 0.9)      # sardinel (con hueco en la entrada)
	_bx(self, Vector3(14.0 - g_der, 0.14, 0.3), Color("4a4b4a"), Vector3((g_der + 14.0) / 2.0, 0.07, -5.5), 0.9)
	var charco_mat := Personaje._mat(Color("4a5864"), 0.03)
	charco_mat.metallic = 0.4
	for d in [[Vector3(-3.4, 0, 2.4), 1.0], [Vector3(2.8, 0, 3.8), 1.3], [Vector3(4.6, 0, -1.0), 0.8],
			[Vector3(-1.0, 0, -3.2), 0.9], [Vector3(6.5, 0, 2.5), 0.7], [Vector3(-6.0, 0, -0.5), 1.1]]:
		var disco := CylinderMesh.new()
		disco.top_radius = d[1] * 0.5
		disco.bottom_radius = d[1] * 0.5
		disco.height = 0.004
		disco.radial_segments = 28
		var mi := _pieza_tex(disco, charco_mat, d[0] + Vector3(0, 0.006, 0))
		mi.scale = Vector3(1.0, 1.0, 0.7)
		mi.rotation_degrees.y = d[1] * 90.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Parche de pasto con tierra y un arbolito, como el del poste de la foto.
	var parche := PlaneMesh.new()
	parche.size = Vector2(2.6, 2.1)
	_pieza_tex(parche, _mat_tex(_tex_pasto(true), Vector3(1, 1, 1), 0.95), Vector3(-6.4, 0.012, 3.8))
	_cil(self, 0.045, 2.3, Color("5a4a3c"), Vector3(-6.0, 1.15, 3.7))
	for k in range(4):
		var hoja := _pieza(Personaje.esfera(0.42 - 0.05 * k), Color("4f8a38"), Vector3(-6.0 + 0.2 * sin(k * 2.0), 2.2 + 0.28 * k, 3.7 + 0.15 * cos(k * 2.0)), 0.9)
		hoja.scale = Vector3(1, 0.85, 1)
	# Basura: papeles y empaques tirados en el piso.
	for k in range(14):
		var papel := PlaneMesh.new()
		papel.size = Vector2(_rng.randf_range(0.08, 0.2), _rng.randf_range(0.06, 0.12))
		var mi := _pieza_tex(papel, Personaje._mat(Color("e8e4d8"), 0.9), Vector3(_rng.randf_range(-7, 7), 0.012, _rng.randf_range(-4.5, 7.5)))
		mi.rotation_degrees.y = _rng.randf_range(0, 360)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Confeti mojado de la fiesta (instancias con color propio).
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var cm := PlaneMesh.new()
	cm.size = Vector2(0.05, 0.03)
	mm.mesh = cm
	mm.instance_count = 140
	var paleta := [Color("e8c23a"), Color("d9422b"), Color("2f62c4"), Color("c0407a"), Color("3a9a52")]
	for i in range(140):
		var tr := Transform3D(Basis(Vector3.UP, _rng.randf_range(0, TAU)), Vector3(_rng.randf_range(-6, 6), 0.011, _rng.randf_range(-4.2, 6.5)))
		mm.set_instance_transform(i, tr)
		mm.set_instance_color(i, paleta[_rng.randi() % paleta.size()])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var cmat := StandardMaterial3D.new()
	cmat.vertex_color_use_as_albedo = true
	cmat.roughness = 0.6
	mmi.material_override = cmat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


# ---------------------------------------------------------------------------
#  Reja negra, pasto del fondo y arboles
# ---------------------------------------------------------------------------

func _fondo() -> void:
	# Barrotes de la reja (una sola instancia multiple: son muchos), con un hueco
	# para la entrada de la universidad.
	var xs_barra: Array = []
	for i in range(215):
		var x := -14.0 + 28.0 * float(i) / 214.0
		if absf(x - GATE_X) > GATE_W:
			xs_barra.append(x)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Personaje.caja(0.03, 1.9, 0.03)
	mm.instance_count = xs_barra.size()
	for i in range(xs_barra.size()):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(xs_barra[i], 0.95, Z_REJA)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var negro := Personaje._mat(Color("121417"), 0.45)
	negro.metallic = 0.5
	mmi.material_override = negro
	add_child(mmi)
	var g_izq := GATE_X - GATE_W
	var g_der := GATE_X + GATE_W
	for y in [0.35, 1.7]:
		_bx(self, Vector3(g_izq + 14.0, 0.045, 0.045), Color("121417"), Vector3((-14.0 + g_izq) / 2.0, y, Z_REJA), 0.45, Vector3.ZERO, 0.5)
		_bx(self, Vector3(14.0 - g_der, 0.045, 0.045), Color("121417"), Vector3((g_der + 14.0) / 2.0, y, Z_REJA), 0.45, Vector3.ZERO, 0.5)
	for i in range(10):
		var px := -13.5 + i * 3.0
		if absf(px - GATE_X) > GATE_W + 0.2:
			_bx(self, Vector3(0.09, 2.1, 0.09), Color("121417"), Vector3(px, 1.05, Z_REJA), 0.45, Vector3.ZERO, 0.5)
	# Arboles altos detras de la reja (menos delante de la alameda de entrada).
	var xs := [-15.0, -12.5, -10.0, -7.5, -4.8, -2.0, 0.8, 3.5, 6.2, 8.8, 11.4, 14.0]
	for i in range(xs.size()):
		var altura := _rng.randf_range(9.0, 13.0)
		var pos := Vector3(xs[i] + _rng.randf_range(-0.8, 0.8), 0, _rng.randf_range(-12.0, -7.2))
		if absf(pos.x - GATE_X) > 6.0:
			_arbol(pos, altura, i % 3 == 2)
	_arbol(Vector3(9.6, 0, -6.4), 10.0, true)


func _arbol(pos: Vector3, altura: float, eucalipto: bool) -> void:
	var raiz := Node3D.new()
	raiz.position = pos
	add_child(raiz)
	_cil(raiz, 0.16 if not eucalipto else 0.13, altura, Color("5a4c42") if not eucalipto else Color("8a8070"), Vector3(0, altura / 2.0, 0), 0.95, Vector3.ZERO, 8)
	if eucalipto:                                    # copa suelta y alargada
		for k in range(5):
			var h := _pieza_en(raiz, Personaje.esfera(0.9 - 0.08 * k), Color("5d7a4a").lerp(Color("3f5c3a"), k / 4.0), Vector3(0.5 * sin(k * 2.3), altura * 0.62 + k * 0.9, 0.5 * cos(k * 2.3)))
			h.scale = Vector3(1.0, 1.5, 1.0)
	else:                                            # pino: conos apilados
		for k in range(5):
			var cono := CylinderMesh.new()
			cono.top_radius = 0.0
			cono.bottom_radius = lerpf(2.0, 0.8, k / 4.0)
			cono.height = altura * 0.2
			cono.radial_segments = 10
			var mi := MeshInstance3D.new()
			mi.mesh = cono
			mi.material_override = Personaje._mat(Color("2c4a2d").lerp(Color("3d6034"), k / 4.0), 0.95)
			mi.position = Vector3(0, altura * (0.32 + 0.13 * k), 0)
			raiz.add_child(mi)


func _pieza_en(padre: Node3D, mesh: Mesh, c: Color, pos: Vector3, rough: float = 0.9) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Personaje._mat(c, rough)
	mi.position = pos
	padre.add_child(mi)
	return mi


# ---------------------------------------------------------------------------
#  Puente peatonal lleno de pegatinas (atras a la derecha)
# ---------------------------------------------------------------------------

func _puente() -> void:
	var tex := _tex_concreto()
	var z := -10.5
	var deck := _pieza_tex(Personaje.caja(15.0, 0.7, 2.6), _mat_tex(tex, Vector3(5, 1, 1), 0.9), Vector3(6.5, 5.2, z))
	for x in [2.5, 10.5]:
		_pieza_tex(Personaje.caja(1.3, 5.0, 1.5), _mat_tex(tex, Vector3(1, 2, 1), 0.9), Vector3(x, 2.5, z))
	# Baranda del puente.
	for k in range(11):
		_bx(self, Vector3(0.05, 0.9, 0.05), Color("8a8f94"), Vector3(-0.8 + k * 1.45, 6.0, z + 1.2), 0.4, Vector3.ZERO, 0.6)
	for y in [5.9, 6.35]:
		_bx(self, Vector3(15.0, 0.05, 0.05), Color("8a8f94"), Vector3(6.5, y, z + 1.2), 0.4, Vector3.ZERO, 0.6)
	# Escalera de concreto maciza que baja hacia la izquierda, con barandas naranjas.
	var pasos := 14
	var subida := 4.85
	for i in range(pasos):
		var tope := subida - (i + 1) * subida / pasos
		var h := maxf(tope, 0.05)
		_pieza_tex(Personaje.caja(0.4, h, 2.6), _mat_tex(tex, Vector3(1, 1, 1), 0.9), Vector3(-0.2 - 0.4 * (i + 0.5), h / 2.0, z))
	var largo := sqrt(5.6 * 5.6 + subida * subida)
	var ang := rad_to_deg(atan2(subida, 5.6))
	for dz in [-1.25, 1.25]:
		for dy in [0.95, 0.55]:
			_bx(self, Vector3(largo, 0.05, 0.05), Color("e68a2e"), Vector3(-3.0, subida / 2.0 + dy, z + dz), 0.5, Vector3(0, 0, ang), 0.3)
	# Afiches pegados en los pilares (vistos a traves de la reja).
	for d in [[2.5, 1.9, 5, -2.0, "DON RAMIRO", "«Voy al baño y vuelvo.» Hace 9 años."], [10.5, 2.0, 1, 3.0, "EL CUMPLEAÑERO", "Última vez: soplando las velas."]]:
		var a := _afiche(d[4], d[5], d[2], d[3])
		a.scale = Vector3.ONE * 1.1
		a.position = Vector3(d[0], d[1], z + 0.76)
		add_child(a)


# ---------------------------------------------------------------------------
#  El puesto de Pizzeria Sara Valentina
# ---------------------------------------------------------------------------

func _puesto() -> void:
	var raiz := Node3D.new()
	raiz.position = Vector3(-3.7, 0, -4.4)
	raiz.rotation_degrees.y = 8
	raiz.scale = Vector3.ONE * 1.2
	add_child(raiz)
	var tela := Color("c42a4a")
	# Postes y techo de lona inclinado (el frente mas bajo, como en la foto).
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_cil(raiz, 0.03, 2.5, Color("8a8f94"), Vector3(sx * 1.6, 1.25, sz * 1.0), 0.4)
	_bx(raiz, Vector3(3.6, 0.05, 2.5), tela, Vector3(0, 2.6, 0), 0.85, Vector3(9, 0, 0))
	_bx(raiz, Vector3(3.6, 0.28, 0.03), tela.darkened(0.15), Vector3(0, 2.4, 1.22), 0.85, Vector3(9, 0, 0))   # faldon delantero
	# Letreros: el rosado del puesto y los precios, con tipografia propia cada uno.
	var banner := Cartel.crear("Pizzería Sara Valentina", _fuente("chewy"), 2.5, 0.62, 0.0, 0.0,
			Color("d93d83"), Color("ffffff"), Color("7a1f46"))
	banner.position = Vector3(-0.5, 2.08, 1.15)
	raiz.add_child(banner)
	var p1 := Cartel.crear("PORCIÓN $3.000", _fuente("fredoka"), 1.5, 0.26, 0.0, 0.0,
			Color("f6e6b0"), Color("c0281f"), Color("7a1f46"))
	p1.position = Vector3(0.85, 1.5, 1.12)
	raiz.add_child(p1)
	var p2 := Cartel.crear("PIZZA + GASEOSA $3.500", _fuente("fredoka"), 1.9, 0.26, 0.0, 0.0,
			Color("f6e6b0"), Color("c0281f"), Color("7a1f46"))
	p2.position = Vector3(0.65, 1.2, 1.12)
	raiz.add_child(p2)
	# Mostrador de acero con las cajas de pizza, salsas y servilleteros.
	_bx(raiz, Vector3(1.4, 0.95, 0.75), Color("a3a8ad"), Vector3(0.4, 0.475, 0.2), 0.3, Vector3.ZERO, 0.6)
	_bx(raiz, Vector3(1.5, 0.05, 0.85), Color("b9bec3"), Vector3(0.4, 0.975, 0.2), 0.25, Vector3.ZERO, 0.7)
	_bx(raiz, Vector3(0.55, 0.06, 0.55), Color("c9a56a"), Vector3(0.1, 1.03, 0.2), 0.9)
	_bx(raiz, Vector3(0.5, 0.06, 0.5), Color("c9a56a"), Vector3(0.12, 1.09, 0.2), 0.9, Vector3(0, 12, 0))
	for k in range(3):
		_cil(raiz, 0.04, 0.14, [Color("d9422b"), Color("e8c23a"), Color("f2efe6")][k], Vector3(0.75 + 0.11 * k, 1.07, 0.0), 0.5)
	_bx(raiz, Vector3(0.1, 0.12, 0.08), Color("e8e8e0"), Vector3(0.9, 1.06, 0.4), 0.5)       # servilletero
	# Carrito naranja con ruedas, cajas amarilla y azules, y nevera azul con tapa blanca.
	_bx(raiz, Vector3(0.95, 0.1, 0.62), Color("d9722b"), Vector3(-1.05, 0.46, 0.3), 0.6)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_cil(raiz, 0.1, 0.06, Color("1a1a1a"), Vector3(-1.05 + sx * 0.4, 0.1, 0.3 + sz * 0.24), 0.8, Vector3(0, 0, 90))
			_bx(raiz, Vector3(0.04, 0.38, 0.04), Color("d9722b"), Vector3(-1.05 + sx * 0.44, 0.27, 0.3 + sz * 0.26), 0.6)
	_bx(raiz, Vector3(0.52, 0.3, 0.4), Color("e8c23a"), Vector3(-1.1, 0.66, 0.3), 0.55)
	_bx(raiz, Vector3(0.52, 0.28, 0.4), Color("2f62c4"), Vector3(-0.95, 0.96, 0.3), 0.55)
	_bx(raiz, Vector3(0.52, 0.28, 0.4), Color("2f62c4"), Vector3(-1.75, 0.14, 0.8), 0.55)
	_bx(raiz, Vector3(0.52, 0.28, 0.4), Color("2f62c4"), Vector3(-1.75, 0.42, 0.8), 0.55, Vector3(0, 6, 0))
	_bx(raiz, Vector3(0.7, 0.45, 0.45), Color("2a5fb5"), Vector3(-1.55, 0.225, 0.2), 0.45)
	_bx(raiz, Vector3(0.72, 0.07, 0.47), Color("f0f0ea"), Vector3(-1.55, 0.485, 0.2), 0.45)
	# Luz calida bajo el toldo y reflejo rosado del letrero.
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 1.9, 0.6)
	luz.light_color = Color("ffb060")
	luz.light_energy = 1.8
	luz.omni_range = 5.0
	raiz.add_child(luz)
	var rosa := OmniLight3D.new()
	rosa.position = Vector3(-0.5, 1.8, 1.8)
	rosa.light_color = Color("ff5fa0")
	rosa.light_energy = 0.9
	rosa.omni_range = 3.5
	raiz.add_child(rosa)


# ---------------------------------------------------------------------------
#  Postes con pegatinas y afiches de desaparecidos
# ---------------------------------------------------------------------------

func _postes() -> void:
	var paleta := [Color("e8c23a"), Color("d9422b"), Color("2f62c4"), Color("e8e8e0"), Color("3a9a52")]
	var datos := [[Vector3(5.2, 0, 1.6), 2, "MARTINA", "Salió a comprar pizza. No ha vuelto.", 4.0],
			[Vector3(-7.0, 0, -1.8), 0, "PEPE EL PAYASO", "Salió por más globos. Hace 3 años.", -3.0]]
	for d in datos:
		var pos: Vector3 = d[0]
		_cil(self, 0.065, 3.7, Color("15161a"), pos + Vector3(0, 1.85, 0), 0.5, Vector3.ZERO, 12)
		_bx(self, Vector3(0.5, 0.12, 0.16), Color("15161a"), pos + Vector3(0, 3.7, 0), 0.5)
		for k in range(7):                                         # pegatinas en el poste
			_bx(self, Vector3(_rng.randf_range(0.06, 0.12), _rng.randf_range(0.06, 0.14), 0.006), paleta[_rng.randi() % paleta.size()],
					pos + Vector3(_rng.randf_range(-0.02, 0.02), 0.8 + 0.22 * k, 0.068), 0.7, Vector3(0, 0, _rng.randf_range(-20, 20)))
		_bx(self, Vector3(0.14, 0.5, 0.01), Color("e68a2e"), pos + Vector3(0, 1.1, 0.0), 0.6)    # cinta naranja
		var a := _afiche(d[2], d[3], d[1], d[4])
		a.scale = Vector3.ONE * 0.5
		a.position = pos + Vector3(0, 1.95, 0.075)
		add_child(a)


# ---------------------------------------------------------------------------
#  Centro: canasta azul con la porcion de pizza (el premio)
# ---------------------------------------------------------------------------

func _centro() -> void:
	_bx(self, Vector3(0.62, ALTO_PIZZA - 0.04, 0.46), Color("2f62c4"), Vector3(0, (ALTO_PIZZA - 0.04) / 2.0, 0), 0.5)
	_bx(self, Vector3(0.66, 0.04, 0.5), Color("3a72d6"), Vector3(0, ALTO_PIZZA - 0.02, 0), 0.5)
	for y in [0.1, 0.2]:
		_bx(self, Vector3(0.64, 0.025, 0.48), Color("1f4a96"), Vector3(0, y, 0), 0.6)         # rejillas de la canasta
	_pizza()
	lampara = SpotLight3D.new()
	lampara.position = Vector3(0, 4.8, 0)
	lampara.rotation_degrees = Vector3(-90, 0, 0)
	lampara.spot_range = 8.0
	lampara.spot_angle = 50.0
	lampara.spot_attenuation = 0.8
	lampara.light_energy = 12.0
	lampara.light_color = Color("ffd9a0")
	lampara.shadow_enabled = true
	lampara.shadow_bias = 0.05
	add_child(lampara)


## La rebanada de pizza que se disputan: sobre un plato, al centro de la canasta.
## Colores vivos y un brillo propio para que sea lo mas apetecible de la sala.
func _pizza() -> void:
	var raiz := Node3D.new()
	raiz.position = Vector3(0, ALTO_PIZZA + 0.02, 0)
	add_child(raiz)
	var plato := CylinderMesh.new()
	plato.top_radius = 0.42
	plato.bottom_radius = 0.34
	plato.height = 0.03
	plato.radial_segments = 40
	_forma(raiz, plato, Personaje._mat(Color("f2efe6"), 0.25), Vector3(0, 0.015, 0), Vector3.ONE)
	var rebanada := Node3D.new()
	rebanada.position = Vector3(0, 0.05, 0.02)
	rebanada.rotation_degrees.y = 12
	raiz.add_child(rebanada)
	var queso := Personaje._mat(Color("f7b733"), 0.35)
	queso.emission_enabled = true
	queso.emission = Color("f79a1c")
	queso.emission_energy_multiplier = 0.35
	var tri := PrismMesh.new()
	tri.size = Vector3(0.5, 0.55, 0.035)
	_forma(rebanada, tri, queso, Vector3.ZERO, Vector3.ONE).rotation_degrees.x = -90        # triangulo plano, punta hacia -z
	_forma(rebanada, Personaje.capsula(0.035, 0.5), Personaje._mat(Color("c98a3c"), 0.6), Vector3(0, 0.005, 0.27), Vector3.ONE).rotation_degrees.z = 90   # corteza
	var peperoni := Personaje._mat(Color("b3261e"), 0.4)
	var cil := CylinderMesh.new()
	cil.top_radius = 0.052
	cil.bottom_radius = 0.052
	cil.height = 0.012
	for pos in [Vector3(0, 0.02, 0.12), Vector3(-0.09, 0.02, 0.02), Vector3(0.09, 0.02, 0.03), Vector3(0.0, 0.02, -0.1)]:
		_forma(rebanada, cil, peperoni, pos, Vector3.ONE)
	var aceituna := Personaje._mat(Color("1c2a18"), 0.5)
	for pos in [Vector3(-0.05, 0.022, 0.2), Vector3(0.07, 0.022, 0.16), Vector3(0.0, 0.022, -0.02)]:
		_forma(rebanada, Personaje.esfera(0.018), aceituna, pos, Vector3(1, 0.5, 1))
	var luz := OmniLight3D.new()
	luz.position = Vector3(0, 0.45, 0)
	luz.light_color = Color("ffc060")
	luz.light_energy = 0.9
	luz.omni_range = 1.6
	raiz.add_child(luz)
	pizza = raiz


## Imagen de ruido suave en [0,1] para ensuciar.
func _ruido(frec: float, semilla: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = frec
	n.seed = semilla
	n.fractal_octaves = 4
	return n


func _tex_tela(base: Color, mancha: Color) -> ImageTexture:
	var tam := 256
	var img := Image.create(tam, tam, false, Image.FORMAT_RGB8)
	var r1 := _ruido(0.025, 21)
	var r2 := _ruido(0.2, 22)
	for y in range(tam):
		for x in range(tam):
			var m := (r1.get_noise_2d(x, y) + 1.0) * 0.5
			var c := base.lerp(mancha, clampf((m - 0.45) * 2.5, 0.0, 0.9))
			c = c.darkened(((r2.get_noise_2d(x, y) + 1.0) * 0.5) * 0.18)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _mat_tex(t: Texture2D, repeticiones: Vector3, rough: float = 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = t
	m.uv1_scale = repeticiones
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _pieza(mesh: Mesh, c: Color, pos: Vector3, rough: float = 0.8) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Personaje._mat(c, rough)
	mi.position = pos
	add_child(mi)
	return mi


func _pieza_tex(mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	add_child(mi)
	return mi


func _fuente(nombre: String) -> Font:
	return load("res://fuentes/carteles/%s.woff2" % nombre)


## Cartel de DESAPARECIDO: encabezado, foto fotocopiada (cara de un diseno de
## Mii), nombre, descripcion y tiras de telefono para arrancar (algunas ya
## arrancadas). Todo el texto va dentro de su recuadro.
func _afiche(nombre: String, detalle: String, cara: int, inclinacion: float) -> Node3D:
	var raiz := Node3D.new()
	raiz.rotation_degrees.z = inclinacion
	raiz.scale = Vector3.ONE * 1.3
	var papel := MeshInstance3D.new()
	papel.mesh = Personaje.caja(1.1, 1.55, 0.01)
	var t_papel := _tex_tela(Color("d9d4c4"), Color("8a7a58"))
	var m_papel := _mat_tex(t_papel, Vector3(1, 1, 1), 0.95)
	m_papel.emission_enabled = true
	m_papel.emission_texture = t_papel
	m_papel.emission_energy_multiplier = 0.5
	papel.material_override = m_papel
	raiz.add_child(papel)
	var tinta := Color("1e1a16")
	var rojo := Color("a3201c")
	_texto_en(raiz, "DESAPARECIDO", "bangers", Vector3(0, 0.62, 0.008), 0.98, 0.2, rojo)
	_forma(raiz, Personaje.caja(0.66, 0.66, 0.006), Personaje._mat(tinta, 0.9), Vector3(0, 0.2, 0.007), Vector3.ONE)
	_forma(raiz, Personaje.caja(0.62, 0.62, 0.006), Personaje._mat(Color("bfb9a6"), 0.9), Vector3(0, 0.2, 0.011), Vector3.ONE)
	_retrato(raiz, cara, Vector3(0, 0.2, 0.014))
	_texto_en(raiz, nombre, "permanent-marker", Vector3(0, -0.28, 0.008), 0.96, 0.17, tinta)
	_texto_en(raiz, detalle, "special-elite", Vector3(0, -0.5, 0.008), 0.92, 0.3, tinta)
	var m_tira := Personaje._mat(Color("cfc9b6"), 0.95)
	for k in range(6):
		if k % 3 == 1:
			continue                       # tira arrancada
		var x := -0.45 + k * 0.18
		_forma(raiz, Personaje.caja(0.16, 0.17, 0.006), m_tira, Vector3(x, -0.7, 0.007), Vector3.ONE)
		var tx := _texto_en(raiz, "555-0142", "special-elite", Vector3(x, -0.7, 0.012), 0.15, 0.14, tinta)
		tx.rotation_degrees.z = 90
	var m_cinta := Personaje._mat(Color("e6d9a0"), 0.5)
	m_cinta.albedo_color.a = 0.8
	m_cinta.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for l in [-1, 1]:
		_forma(raiz, Personaje.caja(0.22, 0.07, 0.004), m_cinta, Vector3(0.5 * l, 0.75, 0.012), Vector3.ONE).rotation_degrees.z = 35 * l
	return raiz


## Retrato plano (como foto fotocopiada) con rasgos de un diseno de Mii.
func _retrato(padre: Node3D, diseno: int, centro: Vector3) -> void:
	var d: Dictionary = Personaje.DISENOS[diseno % Personaje.DISENOS.size()]
	var raiz := Node3D.new()
	raiz.position = centro
	raiz.scale = Vector3.ONE * 0.75
	padre.add_child(raiz)
	var piel := Personaje._mat(_gris(d["piel"]), 0.9)
	var pelo := Personaje._mat(_gris(d["pelo"]).darkened(0.2), 0.9)
	var ropa := Personaje._mat(_gris(d["ropa"]), 0.9)
	var tinta := Personaje._mat(Color("1e1a16"), 0.9)
	var f: Vector3 = d["cara"]
	_forma(raiz, Personaje.esfera(0.3), ropa, Vector3(0, -0.27, 0), Vector3(1.0, 0.4, 0.02))     # hombros
	match int(d["peinado"]):
		0:   # cresta: tres picos sobre el pelo rapado
			_forma(raiz, Personaje.esfera(0.25), pelo, Vector3(0, 0.07, 0.002), Vector3(1, 0.9, 0.02))
			for k in range(3):
				_forma(raiz, Personaje.esfera(0.07), pelo, Vector3(0.09 * (k - 1), 0.3 + 0.04 * (1 - abs(k - 1)), 0.003), Vector3(0.55, 2.2, 0.02))
		2:   # melena lisa larga
			for l in [-1, 1]:
				_forma(raiz, Personaje.capsula(0.06, 0.34), pelo, Vector3(0.26 * l, -0.04, 0.002), Vector3(1, 1, 0.02))
			_forma(raiz, Personaje.esfera(0.25), pelo, Vector3(0, 0.07, 0.002), Vector3(1, 1, 0.02))
		3:   # bob
			_forma(raiz, Personaje.esfera(0.29), pelo, Vector3(0, 0.03, 0.002), Vector3(1, 1, 0.02))
		4:   # coletas
			for l in [-1, 1]:
				_forma(raiz, Personaje.capsula(0.05, 0.3), pelo, Vector3(0.27 * l, -0.02, 0.002), Vector3(1, 1, 0.02))
			_forma(raiz, Personaje.esfera(0.25), pelo, Vector3(0, 0.07, 0.002), Vector3(1, 1, 0.02))
		_:   _forma(raiz, Personaje.esfera(0.25), pelo, Vector3(0, 0.07, 0.002), Vector3(1, 1, 0.02))   # pelo detras de la cabeza
	_forma(raiz, Personaje.esfera(0.22), piel, Vector3(0, 0.02, 0.004), Vector3(f.x, f.y * 1.1, 0.02))
	if int(d["peinado"]) != 0:
		_forma(raiz, Personaje.esfera(0.2), pelo, Vector3(0, 0.22, 0.006), Vector3(1.0, 0.3, 0.02))   # flequillo
	for l in [-1, 1]:
		_forma(raiz, Personaje.esfera(0.022), tinta, Vector3(0.08 * l, 0.03, 0.016), Vector3(1, 1.4, 0.05))
		_forma(raiz, Personaje.arco(0.09, -0.008, 0.016), pelo, Vector3(0.08 * l, 0.085, 0.016), Vector3.ONE).rotation_degrees.z = -8 * l
	_forma(raiz, Personaje.arco(0.1, 0.02, 0.014), tinta, Vector3(0, -0.07, 0.016), Vector3.ONE)


## Color apagado, como de fotocopia.
func _gris(c: Color) -> Color:
	var l := c.get_luminance()
	return c.lerp(Color(l, l, l), 0.65).darkened(0.1)


func _forma(padre: Node3D, mesh: Mesh, mat: Material, pos: Vector3, esc: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = esc
	padre.add_child(mi)
	return mi


## Escribe `texto` DENTRO de un rectangulo de `ancho` x `alto` metros centrado en
## `pos`: parte en lineas y ajusta el tamano para que nunca se salga.
func _texto_en(padre: Node3D, texto: String, fuente: String, pos: Vector3, ancho: float, alto: float, c: Color) -> Label3D:
	var f := _fuente(fuente)
	var tam := 64
	# Lineas segun un ancho de referencia (en pixeles de fuente).
	var palabras := texto.split(" ")
	var lineas: Array = []
	var actual := ""
	var limite := maxf(float(tam) * 6.0, f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x * ancho / maxf(alto, 0.01) / 6.0)
	limite = minf(limite, f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x)
	if alto > ancho * 0.45:          # espacio alto: se permite partir en varias lineas
		limite = f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x / 2.0 + tam
	for pal in palabras:
		var prueba := pal if actual == "" else actual + " " + pal
		if actual != "" and f.get_string_size(prueba, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > limite:
			lineas.append(actual)
			actual = pal
		else:
			actual = prueba
	lineas.append(actual)
	var w_max := 1.0
	for l in lineas:
		w_max = maxf(w_max, f.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x)
	var pixel := minf(ancho / w_max, alto / (float(lineas.size()) * tam * 1.25)) * 0.96
	var lb := Label3D.new()
	lb.text = "\n".join(lineas)
	lb.font = f
	lb.font_size = tam
	lb.pixel_size = pixel
	lb.modulate = c
	lb.outline_size = 0
	lb.position = pos
	padre.add_child(lb)
	return lb


## Posicion de la sien del personaje `i` y direccion desde la que le apuntan.
func _sien(i: int) -> Dictionary:
	var p: Node3D = personajes[i]
	var cabeza := p.position + Vector3(0, 1.75, 0)
	var u := Vector3(p.position.x, 0, p.position.z).normalized()
	var lado := Vector3(-u.z, 0, u.x)          # a su derecha/izquierda
	var pos := cabeza + lado * 0.62 + Vector3(0, 0.0, 0) - u * 0.1
	var d := (cabeza - pos).normalized()
	return {"pos": pos, "yaw": atan2(-d.x, -d.z)}


## Quien ganó la acusación (`tirador`) toma el arma del perdedor (`victima`), la
## levanta y le apunta a la cabeza. Si tirador < 0, el arma sube a la sien de la
## propia victima. Devuelve el Tween del movimiento.
func apuntar_a_cabeza(victima: int, tirador: int = -1, duracion: float = 0.9) -> Tween:
	var arma: Pistola = armas[victima]
	var cabeza_v: Vector3 = (personajes[victima] as Node3D).position + Vector3(0, 1.75, 0)
	var pos: Vector3
	var q: Quaternion
	if tirador < 0 or tirador == victima:
		var datos := _sien(victima)
		pos = datos["pos"]
		q = Basis(Vector3.UP, datos["yaw"]).get_rotation_quaternion()
	else:
		var pt: Node3D = personajes[tirador]
		var hacia := Vector3(cabeza_v.x - pt.position.x, 0, cabeza_v.z - pt.position.z).normalized()
		pos = pt.position + Vector3(0, 1.45, 0) + hacia * 0.75 + Vector3(hacia.z, 0, -hacia.x) * 0.2
		var d := (cabeza_v - pos).normalized()
		q = Basis.from_euler(Vector3(asin(d.y), atan2(-d.x, -d.z), 0), EULER_ORDER_YXZ).get_rotation_quaternion()
		(pt as Personaje).apuntar_brazo(true)
		_tirador = tirador
	_iluminar(victima)
	var t := create_tween().set_parallel(true)
	t.tween_property(arma, "position", pos, duracion).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(arma, "quaternion", q, duracion).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	(personajes[victima] as Personaje).cerrar_ojos(true)
	return t


## Foco de teatro sobre el jugador que se va a disparar.
func _iluminar(i: int) -> void:
	if foco_suspenso == null:
		foco_suspenso = SpotLight3D.new()
		foco_suspenso.spot_range = 9.0
		foco_suspenso.spot_angle = 16.0
		foco_suspenso.light_energy = 14.0
		foco_suspenso.light_color = Color("fff0d0")
		add_child(foco_suspenso)
	var p: Node3D = personajes[i]
	var u := Vector3(p.position.x, 0, p.position.z).normalized()
	foco_suspenso.look_at_from_position(Vector3(0, 3.6, 0) + u * 0.4, p.position + Vector3(0, 1.7, 0) - u * 0.1, Vector3.UP)
	foco_suspenso.visible = true


## Vuelve el arma a su lugar sobre la mesa.
func bajar_arma(i: int, duracion: float = 0.6) -> Tween:
	var arma: Pistola = armas[i]
	var t := create_tween().set_parallel(true)
	t.tween_property(arma, "position", _pos_reposo[i], duracion).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(arma, "quaternion", (_rot_reposo[i] as Basis).get_rotation_quaternion(), duracion)
	arma.ocultar_bandera()
	if foco_suspenso:
		foco_suspenso.visible = false
	if _tirador >= 0:
		(personajes[_tirador] as Personaje).apuntar_brazo(false)
		_tirador = -1
	(personajes[i] as Personaje).cerrar_ojos(false)
	return t


# ---------------------------------------------------------------------------
#  Decoracion de la fiesta que nadie recogio, y llovizna
# ---------------------------------------------------------------------------

func _decoracion() -> void:
	# Guirnalda de bombillos de colores colgada entre los dos postes.
	_guirnalda(Vector3(-7.0, 3.55, -1.8), Vector3(5.2, 3.7, 1.6), 0.9, 26)
	# Globos desinflados atados al poste de la derecha.
	for k in range(3):
		var c: Color = [Color("d9422b"), Color("e8c23a"), Color("2f62c4")][k]
		var g := _pieza(Personaje.esfera(0.17), c, Vector3(5.2 + 0.22 * (k - 1), 3.05 - 0.1 * k, 1.75), 0.35)
		g.scale = Vector3(0.85, 1.15 - 0.2 * k, 0.85)
		_bx(self, Vector3(0.006, 0.6, 0.006), Color("e8e8e0"), Vector3(5.2 + 0.11 * (k - 1), 3.4, 1.72), 0.6)
	# Letreros de la reja.
	var prohibido := Cartel.crear("PROHIBIDO FIJAR AFICHES", _fuente("special-elite"), 2.6, 0.34, 0.0, -2.0,
			Color("efe6d0"), Color("c0281f"), Color("5a4a30"))
	prohibido.position = Vector3(-12.0, 1.2, Z_REJA + 0.08)
	add_child(prohibido)
	var gratis := Cartel.crear("HOY: PIZZA GRATIS*", _fuente("permanent-marker"), 2.6, 0.5, 0.0, 4.0,
			Color("e8a03a"), Color("ffffff"), Color("4a2a10"))
	gratis.position = Vector3(-0.2, 1.0, Z_REJA + 0.08)
	add_child(gratis)
	var chica := Cartel.crear("*al que gane", _fuente("special-elite"), 1.2, 0.22, 0.0, -2.0,
			Color("c8c1ae"), Color("2a2a2a"), Color("5a4a30"))
	chica.position = Vector3(0.1, 0.62, Z_REJA + 0.08)
	add_child(chica)


## Cable con bombillos de colores que cuelga en curva entre dos puntos.
func _guirnalda(a: Vector3, b: Vector3, caida: float, n: int) -> void:
	var prev := a
	for i in range(1, n + 1):
		var u := float(i) / n
		var pos := a.lerp(b, u) - Vector3(0, caida * 4.0 * u * (1.0 - u), 0)
		var mid := (prev + pos) / 2.0
		var seg := _bx(self, Vector3(0.012, 0.012, prev.distance_to(pos)), Color("111111"), mid, 0.6)
		seg.look_at_from_position(mid, pos, Vector3.UP)
		seg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i % 2 == 0:
			var c: Color = [Color("ffd27a"), Color("ff7fb0"), Color("7fe0d0"), Color("ffb347")][(i / 2) % 4]
			var bulbo := _pieza(Personaje.esfera(0.06), c, pos - Vector3(0, 0.07, 0), 0.3)
			_emisivo(bulbo, c, 2.2)
		prev = pos


func _lluvia() -> void:
	var p := GPUParticles3D.new()
	p.amount = 900
	p.lifetime = 0.9
	p.preprocess = 1.0
	p.visibility_aabb = AABB(Vector3(-14, -8, -14), Vector3(28, 12, 28))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(12, 0.1, 10)
	pm.direction = Vector3(0.08, -1, 0.04)
	pm.spread = 2.0
	pm.initial_velocity_min = 8.0
	pm.initial_velocity_max = 10.0
	pm.gravity = Vector3.ZERO
	p.process_material = pm
	var gota := BoxMesh.new()
	gota.size = Vector3(0.004, 0.26, 0.004)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.82, 0.88, 0.98, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gota.material = mat
	p.draw_pass_1 = gota
	p.position = Vector3(0, 7.5, 1.0)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)


# ---------------------------------------------------------------------------
#  Un butaco pequeno por jugador con su pistola (realista) encima
# ---------------------------------------------------------------------------

func _armas(n: int) -> void:
	var colores := [Color("e8c23a"), Color("2f62c4"), Color("e8e8e0"), Color("3a9a52"), Color("d9722b")]
	for i in range(n):
		var p: Node3D = personajes[i]
		var u := Vector3(p.position.x, 0, p.position.z).normalized()
		var butaco := Personaje.butaco(colores[i % colores.size()], 0.85, 0.62, 0.4)
		butaco.position = u * R_BUTACO
		butaco.rotation.y = atan2(-u.z, u.x)             # su lado largo apunta al centro
		add_child(butaco)
		butacos.append(butaco)
		var arma := Pistola.new()
		arma.scale = Vector3.ONE * 1.2
		arma.position = u * R_BUTACO + Vector3(0, ALTO_BUTACO + 0.1, 0)
		arma.basis = Basis(Vector3.UP, atan2(u.x, u.z)) * Basis(Vector3.FORWARD, deg_to_rad(90))
		add_child(arma)
		armas.append(arma)
		_pos_reposo.append(arma.position)
		_rot_reposo.append(arma.basis)


func _process(dt: float) -> void:
	_t += dt
	if pizza:
		pizza.rotation.y = _t * 0.35
	# El foco de arriba parpadea de vez en cuando, como bombillo viejo.
	_sig_parpadeo -= dt
	if _sig_parpadeo <= 0.0:
		_sig_parpadeo = _rng.randf_range(2.5, 7.0)
		var tw := create_tween()
		for i in range(3):
			tw.tween_property(lampara, "light_energy", 2.5, 0.04)
			tw.tween_property(lampara, "light_energy", 12.0, 0.06)
