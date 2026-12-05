class_name Sala
extends Node3D
## Salon de fiestas abandonado, oscuro y sucio, con una mesa redonda al centro y
## cinco personajes alegres (estilo Mii) sentados alrededor: el contraste entre
## ambos es el chiste. Todo se arma por codigo: formas basicas, texturas
## generadas con ruido (mugre, manchas, goteras) y luces con parpadeo.
##
## Cada jugador tiene su propia pistola realista sobre la mesa.
##
## Efectos extra (niebla volumetrica, oclusion ambiental, brillo) se activan en el
## modo grafico potente; en el modo compatible simplemente no se ven.

const RX := 1.9          # radio de la mesa
const RZ := 1.9
const ALTO_MESA := 0.95
const ANCHO := 8.0       # medio ancho del salon (x)
const FONDO := 6.5       # medio largo (z)
const ALTURA := 4.2

var personajes: Array = []     # Personaje por asiento
var foco_suspenso: SpotLight3D  # luz dramatica sobre quien va a disparar
var _tirador := -1
var pizza: Node3D              # la rebanada del centro (el premio)
var armas: Array = []          # Pistola de cada jugador
var _pos_reposo: Array = []
var _rot_reposo: Array = []
var lampara: SpotLight3D
var _t := 0.0
var _sig_parpadeo := 2.0
var _rng := RandomNumberGenerator.new()


func construir(n: int, disenos: Array) -> void:
	_rng.seed = 7
	_ambiente()
	_cuarto()
	_mesa()
	_lampara()
	_pizza()
	_mobiliario()
	_decoracion()
	_polvo()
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
#  Texturas procedurales (mugre)
# ---------------------------------------------------------------------------

## Imagen de ruido suave en [0,1] para ensuciar.
func _ruido(frec: float, semilla: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = frec
	n.seed = semilla
	n.fractal_octaves = 4
	return n


func _tex_piso() -> ImageTexture:
	var tam := 256
	var img := Image.create(tam, tam, false, Image.FORMAT_RGB8)
	var r1 := _ruido(0.03, 1)
	var r2 := _ruido(0.12, 2)
	for y in range(tam):
		for x in range(tam):
			var claro := ((x / 32) + (y / 32)) % 2 == 0
			var base := Color("cfc8b8") if claro else Color("1d1b22")
			var m := (r1.get_noise_2d(x, y) + 1.0) * 0.5
			var f := (r2.get_noise_2d(x, y) + 1.0) * 0.5
			var c := base.lerp(Color("2a2118"), clampf(m * 0.9 - 0.15, 0.0, 0.8))   # mugre
			c = c.darkened(f * 0.25)
			if x % 32 < 1 or y % 32 < 1:
				c = c.darkened(0.5)       # juntas
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _tex_pared(base: Color, franja_baja: Color) -> ImageTexture:
	var tam := 256
	var img := Image.create(tam, tam, false, Image.FORMAT_RGB8)
	var r1 := _ruido(0.02, 11)
	var r2 := _ruido(0.35, 12)
	for y in range(tam):
		for x in range(tam):
			var c := base
			if y > tam * 0.72:
				c = franja_baja if (x / 16) % 2 == 0 else franja_baja.darkened(0.15)   # zocalo de azulejo
			var m := (r1.get_noise_2d(x, y) + 1.0) * 0.5
			var goteo := (r2.get_noise_2d(x * 0.15, y) + 1.0) * 0.5        # chorreras verticales
			var suc := clampf(m * 0.8 + goteo * 0.4 * (1.0 - float(y) / tam) - 0.2, 0.0, 0.9)
			c = c.lerp(Color("141012"), suc)
			if y > tam * 0.72 and y < tam * 0.725:
				c = c.darkened(0.5)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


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


# ---------------------------------------------------------------------------
#  Ambiente y luces
# ---------------------------------------------------------------------------

func _ambiente() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("07060a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5a6b86")
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color("1d1a26")
	env.fog_density = 0.012
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.08
	env.ssao_enabled = true
	env.ssao_intensity = 2.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.012
	env.volumetric_fog_albedo = Color("a9a2b8")
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# Luces calidas en las cuatro esquinas (con su aplique visible) para que no queden negras.
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var pos := Vector3(sx * (ANCHO - 0.7), 2.6, sz * (FONDO - 0.7))
			var o2 := OmniLight3D.new()
			o2.position = pos + Vector3(-sx * 0.3, -0.2, -sz * 0.3)
			o2.light_color = Color("ffb35c") if (sx * sz) > 0 else Color("ff8fb0")
			o2.light_energy = 1.4
			o2.omni_range = 7.0
			o2.shadow_enabled = false
			add_child(o2)
			_aplique(pos, o2.light_color)
	# Dos luces de color tenues y sucias en los costados.
	for datos in [[Color("c0407a"), Vector3(-5.5, 3.0, 1.0)], [Color("2fa7a0"), Vector3(5.5, 3.0, -1.0)]]:
		var o := OmniLight3D.new()
		o.position = datos[1]
		o.light_color = datos[0]
		o.light_energy = 1.1
		o.omni_range = 9.0
		add_child(o)


## Lamparita de pared (esfera luminosa con soporte) en una esquina.
func _aplique(pos: Vector3, c: Color) -> void:
	var soporte := _pieza(Personaje.caja(0.12, 0.3, 0.12), Color("2a2420"), pos + Vector3(0, -0.1, 0), 0.7)
	soporte.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bulbo := _pieza(Personaje.esfera(0.15), c, pos + Vector3(0, 0.15, 0), 0.3)
	bulbo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat: StandardMaterial3D = bulbo.material_override
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = 2.5


## La rebanada de pizza que se disputan: sobre un plato, al centro de la mesa.
## Colores vivos y un brillo propio para que sea lo mas apetecible de la sala.
func _pizza() -> void:
	var raiz := Node3D.new()
	raiz.position = Vector3(0, ALTO_MESA + 0.075, 0)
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


func _lampara() -> void:
	lampara = SpotLight3D.new()
	lampara.position = Vector3(0, ALTURA - 0.5, 0)
	lampara.rotation_degrees = Vector3(-90, 0, 0)
	lampara.spot_range = 7.0
	lampara.spot_angle = 52.0
	lampara.spot_attenuation = 0.8
	lampara.light_energy = 9.0
	lampara.light_color = Color("ffd9a0")
	lampara.shadow_enabled = true
	lampara.shadow_bias = 0.05
	add_child(lampara)
	# Pantalla colgante de la lampara y su cable.
	var cable := CylinderMesh.new()
	cable.top_radius = 0.012
	cable.bottom_radius = 0.012
	cable.height = 0.6
	_pieza(cable, Color("111111"), Vector3(0, ALTURA - 0.2, 0))
	var pant := CylinderMesh.new()
	pant.top_radius = 0.12
	pant.bottom_radius = 0.55
	pant.height = 0.3
	var p := _pieza(pant, Color("3b5b3a"), Vector3(0, ALTURA - 0.62, 0), 0.7)
	var disco := CylinderMesh.new()
	disco.top_radius = 0.5
	disco.bottom_radius = 0.5
	disco.height = 0.02
	var d := _pieza(disco, Color("ffe6b0"), Vector3(0, ALTURA - 0.78, 0))
	var mat: StandardMaterial3D = d.material_override
	mat.emission_enabled = true
	mat.emission = Color("ffd9a0")
	mat.emission_energy_multiplier = 2.5
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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


# ---------------------------------------------------------------------------
#  Cuarto, mesa y mobiliario
# ---------------------------------------------------------------------------

func _cuarto() -> void:
	var piso := PlaneMesh.new()
	piso.size = Vector2(ANCHO * 2, FONDO * 2)
	_pieza_tex(piso, _mat_tex(_tex_piso(), Vector3(5, 4, 1), 0.35), Vector3.ZERO)
	var techo := PlaneMesh.new()
	techo.size = Vector2(ANCHO * 2, FONDO * 2)
	_pieza_tex(techo, _mat_tex(_tex_pared(Color("2a2630"), Color("2a2630")), Vector3(3, 2, 1)), Vector3(0, ALTURA, 0), Vector3(180, 0, 0))
	var tp := _tex_pared(Color("4f6a68"), Color("2f3a3a"))
	var tp2 := _tex_pared(Color("6a5a4f"), Color("3a302a"))
	var fondo := QuadMesh.new()
	fondo.size = Vector2(ANCHO * 2, ALTURA)
	_pieza_tex(fondo, _mat_tex(tp, Vector3(3, 1, 1)), Vector3(0, ALTURA / 2.0, -FONDO))
	_pieza_tex(fondo, _mat_tex(tp2, Vector3(3, 1, 1)), Vector3(0, ALTURA / 2.0, FONDO), Vector3(0, 180, 0))
	var lado := QuadMesh.new()
	lado.size = Vector2(FONDO * 2, ALTURA)
	_pieza_tex(lado, _mat_tex(tp2, Vector3(3, 1, 1)), Vector3(-ANCHO, ALTURA / 2.0, 0), Vector3(0, 90, 0))
	_pieza_tex(lado, _mat_tex(tp, Vector3(3, 1, 1)), Vector3(ANCHO, ALTURA / 2.0, 0), Vector3(0, -90, 0))
	# Escenario con cortina al fondo.
	_pieza(Personaje.caja(7.0, 0.35, 1.8), Color("3a2a22"), Vector3(0, 0.175, -FONDO + 0.9), 0.9)
	for i in range(15):
		var x := -3.3 + i * 0.47
		var tela := Personaje.capsula(0.26, 2.6)
		var c := Color("6d1f34").darkened(0.15 * (i % 2))
		_pieza(tela, c, Vector3(x, 1.75, -FONDO + 0.25 + 0.05 * (i % 2)), 0.9)


func _mesa() -> void:
	var tapa := CylinderMesh.new()
	tapa.top_radius = RX
	tapa.bottom_radius = RX
	tapa.height = 0.12
	tapa.radial_segments = 64
	_pieza_tex(tapa, _mat_tex(_tex_tela(Color("2a7a4e"), Color("14281c")), Vector3(2, 2, 1), 0.95), Vector3(0, ALTO_MESA, 0))
	var borde := TorusMesh.new()
	borde.inner_radius = RX - 0.06
	borde.outer_radius = RX + 0.08
	borde.rings = 64
	_pieza(borde, Color("5a3b28"), Vector3(0, ALTO_MESA + 0.02, 0), 0.6)
	var pata := CylinderMesh.new()
	pata.top_radius = 0.3
	pata.bottom_radius = 0.6
	pata.height = ALTO_MESA
	_pieza(pata, Color("4a3020"), Vector3(0, ALTO_MESA / 2.0, 0), 0.8)


func _mobiliario() -> void:
	var mantel := _mat_tex(_tex_tela(Color("c9c3b8"), Color("5c4a36")), Vector3(2, 1, 1), 0.95)
	var cono := CylinderMesh.new()
	cono.top_radius = 0.0
	cono.bottom_radius = 0.1
	cono.height = 0.28
	var cols := [Color("a03a5a"), Color("3a7ea0"), Color("c9a23a"), Color("5aa06a")]
	for lado in [-1, 1]:
		var mesa := Personaje.caja(1.0, 0.8, 5.0)
		_pieza_tex(mesa, mantel, Vector3(lado * 6.0, 0.4, -0.5))
		for i in range(8):
			var z := -2.7 + i * 0.65
			for k in range(2):
				var g := _pieza(cono, cols[(i + k) % cols.size()], Vector3(lado * 6.0 + (k - 0.5) * 0.4, 0.94, z), 0.5)
				g.rotation_degrees.z = _rng.randf_range(-6, 6)


func _decoracion() -> void:
	_carteles()
	# Guirnalda de munequitos de papel, caida en curva.
	var torso := Personaje.caja(0.12, 0.2, 0.01)
	var cab := Personaje.esfera(0.06)
	for i in range(22):
		var x := -7.0 + i * 0.64
		var y := ALTURA - 0.75 - 0.35 * sin(float(i) / 21.0 * PI)
		var g := Node3D.new()
		g.position = Vector3(x, y, -2.8)
		add_child(g)
		var mt := Personaje._mat(Color("d8d4c8"), 0.9)
		for datos in [[torso, Vector3(0, 0, 0)], [cab, Vector3(0, 0.15, 0)]]:
			var mi := MeshInstance3D.new()
			mi.mesh = datos[0]
			mi.material_override = mt
			mi.position = datos[1]
			g.add_child(mi)
		var brazos := Personaje.caja(0.4, 0.05, 0.01)
		var br := MeshInstance3D.new()
		br.mesh = brazos
		br.material_override = mt
		br.position = Vector3(0, 0.05, 0)
		g.add_child(br)
	# Globos desinflados colgando del techo.
	var globo := Personaje.esfera(0.3)
	var hilo := CylinderMesh.new()
	hilo.top_radius = 0.008
	hilo.bottom_radius = 0.008
	hilo.height = 1.2
	var cg := [Color("8a3a4a"), Color("3a6a8a"), Color("8a7a3a"), Color("5a8a5a")]
	for i in range(8):
		var p := Vector3(_rng.randf_range(-6.5, 6.5), ALTURA - 1.2 - _rng.randf() * 0.5, _rng.randf_range(-5.5, -1.0))
		var g := _pieza(globo, cg[i % 4], p, 0.3)
		g.scale = Vector3(1, 0.7, 1)
		_pieza(hilo, Color("999999"), p + Vector3(0, 0.75, 0))
	# Tuberias oscuras en el techo.
	var tub := CylinderMesh.new()
	tub.top_radius = 0.12
	tub.bottom_radius = 0.12
	tub.height = ANCHO * 2
	var t := _pieza(tub, Color("1c1b20"), Vector3(0, ALTURA - 0.15, 3.5), 0.5)
	t.rotation_degrees.z = 90
	# Confeti y basura en el piso (muchos cuadritos con MultiMesh).
	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.05)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	mm.instance_count = 420
	var paleta := [Color("a8405a"), Color("3a86a8"), Color("c8a83a"), Color("5aa86a"), Color("8a5aa8")]
	for i in range(mm.instance_count):
		var pos := Vector3(_rng.randf_range(-ANCHO + 1, ANCHO - 1), 0.012, _rng.randf_range(-FONDO + 1, FONDO - 1))
		var b := Basis.from_euler(Vector3(-PI / 2.0, _rng.randf() * TAU, 0))
		mm.set_instance_transform(i, Transform3D(b, pos))
		mm.set_instance_color(i, paleta[i % paleta.size()])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var cm := StandardMaterial3D.new()
	cm.vertex_color_use_as_albedo = true
	cm.roughness = 0.8
	cm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mmi.material_override = cm
	add_child(mmi)


func _fuente(nombre: String) -> Font:
	return load("res://fuentes/carteles/%s.woff2" % nombre)


## Pone `nodo` sobre una pared: "fondo", "izq" o "der". `u` es la posicion a lo
## largo de la pared y `y` la altura.
func _pared(nodo: Node3D, pared: String, u: float, y: float, sobre: float = 0.05) -> void:
	add_child(nodo)
	match pared:
		"fondo":
			nodo.position = Vector3(u, y, -FONDO + sobre)
		"izq":
			nodo.position = Vector3(-ANCHO + sobre, y, u)
			nodo.rotation_degrees.y = 90
		"der":
			nodo.position = Vector3(ANCHO - sobre, y, u)
			nodo.rotation_degrees.y = -90


func _carteles() -> void:
	# Pancarta de cumpleanos, rota: una mitad cuelga de lado y la otra caida.
	_pared(Cartel.crear("¡FELIZ CUMPLE", _fuente("pacifico"), 4.2, 0.62, 0.35, 4.0,
			Color("d4a62a"), Color("7a1530"), Color("3a2a10"), true), "fondo", -3.3, 3.55)
	_pared(Cartel.crear("AÑOS!", _fuente("pacifico"), 1.7, 0.62, 0.1, -38.0,
			Color("d4a62a"), Color("7a1530"), Color("3a2a10")), "fondo", 1.2, 3.0)
	# Cartel de madera con tipografia de historieta, arqueado hacia arriba.
	_pared(Cartel.crear("¡DIVERSIÓN PARA TODA LA FAMILIA!", _fuente("bangers"), 5.2, 0.7, -0.25, 1.5,
			Color("2d86c4"), Color("ffe14a"), Color("10304a")), "izq", 0.3, 3.0)
	# Letrero escrito a mano con marcador, muy caido.
	_pared(Cartel.crear("PROHIBIDO LLORAR", _fuente("permanent-marker"), 3.6, 0.7, 0.55, -3.0,
			Color("efe6d0"), Color("c0281f"), Color("5a4a30"), true), "der", 0.2, 3.1)
	_pared(Cartel.crear("(no se aceptan reclamos)", _fuente("special-elite"), 2.6, 0.32, 0.0, 6.0,
			Color("c8c1ae"), Color("2a2a2a"), Color("5a4a30")), "der", 0.3, 2.2)
	_pared(Cartel.crear("HOY: PIZZA GRATIS*", _fuente("chewy"), 2.8, 0.55, 0.15, -5.0,
			Color("e8a03a"), Color("ffffff"), Color("4a2a10")), "izq", -4.0, 2.6)
	_pared(Cartel.crear("*no hay pizza", _fuente("special-elite"), 1.3, 0.26, 0.0, -2.0,
			Color("c8c1ae"), Color("2a2a2a"), Color("5a4a30")), "izq", -3.4, 2.15)
	# Homenaje a la pizzeria callejera de la U: letrero rosado y precio de la porcion.
	_pared(Cartel.crear("PIZZERÍA SARA VALENTINA", _fuente("fredoka"), 3.0, 0.5, 0.12, -4.0,
			Color("e0508c"), Color("ffffff"), Color("7a1f46")), "fondo", 4.6, 3.6)
	_pared(Cartel.crear("PORCIÓN $3.000", _fuente("chewy"), 1.4, 0.3, 0.0, 3.0,
			Color("f6e6b0"), Color("c0281f"), Color("7a1f46")), "fondo", 4.6, 3.12)
	# Carteles de DESAPARECIDOS (pocos, cada uno con su cara y su gracia).
	var datos := [
		["fondo", -5.6, 2.15, -3.0, 0, "PEPE EL PAYASO", "Salió por más globos. Hace 3 años."],
		["fondo", 6.5, 2.2, 4.0, 2, "MARTINA", "Salió a comprar pizza. No ha vuelto."],
		["izq", 3.6, 2.0, 3.0, 4, "DON RAMIRO", "«Voy al baño y vuelvo.» Hace 9 años."],
		["der", -2.4, 2.0, -3.0, 1, "EL CUMPLEAÑERO", "Última vez: soplando las velas."],
	]
	for d in datos:
		_pared(_afiche(d[5], d[6], d[4], d[3]), d[0], d[1], d[2])
	# Reloj detenido, letrero de salida y cuadro de "empleado del mes".
	_pared(_reloj(), "izq", -2.6, 3.3)
	_pared(_salida(), "der", -5.2, 3.5)
	_pared(_empleado_mes(), "fondo", -7.2, 2.3)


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


func _reloj() -> Node3D:
	var r := Node3D.new()
	_forma(r, Personaje.caja(1.0, 1.3, 0.05), Personaje._mat(Color("4a3020"), 0.7), Vector3.ZERO, Vector3.ONE)
	var c := CylinderMesh.new()
	c.top_radius = 0.4
	c.bottom_radius = 0.4
	c.height = 0.03
	_forma(r, c, Personaje._mat(Color("e8e0c8"), 0.5), Vector3(0, 0.22, 0.04), Vector3.ONE).rotation_degrees.x = 90
	var aro := TorusMesh.new()
	aro.inner_radius = 0.39
	aro.outer_radius = 0.43
	_forma(r, aro, Personaje._mat(Color("2a1a10"), 0.6), Vector3(0, 0.22, 0.045), Vector3.ONE).rotation_degrees.x = 90
	var negro := Personaje._mat(Color("1a1a1a"), 0.6)
	_forma(r, Personaje.caja(0.03, 0.28, 0.01), negro, Vector3(0.0, 0.36, 0.065), Vector3.ONE)    # minutero (12)
	_forma_ret(r, Personaje.caja(0.035, 0.2, 0.01), negro, Vector3(0.09, 0.17, 0.065)).rotation_degrees.z = 55
	_texto_en(r, "¡HORA DE LA FIESTA!", "chewy", Vector3(0, -0.45, 0.04), 0.84, 0.3, Color("e8e0c8"))
	return r


func _forma_ret(padre: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	padre.add_child(mi)
	return mi


func _salida() -> Node3D:
	var r := Node3D.new()
	var m := Personaje._mat(Color("1fa84f"), 0.4)
	m.emission_enabled = true
	m.emission = Color("1fa84f")
	m.emission_energy_multiplier = 1.4
	_forma(r, Personaje.caja(0.9, 0.34, 0.06), m, Vector3.ZERO, Vector3.ONE)
	_texto_en(r, "SALIDA", "fredoka", Vector3(0, 0, 0.04), 0.8, 0.24, Color("ffffff"))
	var om := OmniLight3D.new()
	om.light_color = Color("3dff7a")
	om.light_energy = 0.5
	om.omni_range = 3.0
	om.position = Vector3(0, -0.2, 0.4)
	r.add_child(om)
	return r


func _empleado_mes() -> Node3D:
	var r := Node3D.new()
	_forma(r, Personaje.caja(0.95, 1.2, 0.04), Personaje._mat(Color("4a3020"), 0.7), Vector3.ZERO, Vector3.ONE)
	_forma(r, Personaje.caja(0.8, 1.05, 0.02), Personaje._mat(Color("d9cfb8"), 0.9), Vector3(0, 0, 0.03), Vector3.ONE)
	_texto_en(r, "EMPLEADO DEL MES", "fredoka", Vector3(0, 0.36, 0.045), 0.7, 0.26, Color("2a2a2a"))
	_forma(r, Personaje.esfera(0.2), Personaje._mat(Color("8a8a8a"), 0.9), Vector3(0, 0.05, 0.045), Vector3(1, 1.2, 0.05))   # silueta
	_texto_en(r, "(vacante)", "special-elite", Vector3(0, -0.4, 0.045), 0.6, 0.14, Color("2a2a2a"))
	return r



func _polvo() -> void:
	var p := GPUParticles3D.new()
	p.amount = 90
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.visibility_aabb = AABB(Vector3(-6, 0, -6), Vector3(12, 5, 12))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(5, 2, 5)
	pm.gravity = Vector3(0, -0.02, 0)
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.08
	pm.direction = Vector3(0.3, 0.1, 0.2)
	pm.spread = 180.0
	p.process_material = pm
	var m := SphereMesh.new()
	m.radius = 0.012
	m.height = 0.024
	m.radial_segments = 6
	m.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("d8d0c0")
	mat.emission_enabled = true
	mat.emission = Color("d8d0c0")
	mat.emission_energy_multiplier = 0.8
	m.material = mat
	p.draw_pass_1 = m
	p.position = Vector3(0, 2.2, 0)
	add_child(p)


# ---------------------------------------------------------------------------
#  Una pistola por jugador (realista), sobre la mesa frente a su dueno
# ---------------------------------------------------------------------------

func _armas(n: int) -> void:
	for i in range(n):
		var p: Node3D = personajes[i]
		var u := Vector3(p.position.x, 0, p.position.z).normalized()
		var arma := Pistola.new()
		arma.scale = Vector3.ONE * 1.4
		arma.position = u * 1.25 + Vector3(0, ALTO_MESA + 0.1, 0)
		arma.basis = Basis(Vector3.UP, atan2(u.x, u.z)) * Basis(Vector3.FORWARD, deg_to_rad(90))
		add_child(arma)
		armas.append(arma)
		_pos_reposo.append(arma.position)
		_rot_reposo.append(arma.basis)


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


func _process(dt: float) -> void:
	_t += dt
	if pizza:
		pizza.rotation.y = _t * 0.35
	# La lampara parpadea de vez en cuando, como bombillo viejo.
	_sig_parpadeo -= dt
	if _sig_parpadeo <= 0.0:
		_sig_parpadeo = _rng.randf_range(2.5, 7.0)
		var tw := create_tween()
		for i in range(3):
			tw.tween_property(lampara, "light_energy", 2.5, 0.04)
			tw.tween_property(lampara, "light_energy", 9.0, 0.06)
