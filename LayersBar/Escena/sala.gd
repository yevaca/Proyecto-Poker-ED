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
	# Dos luces de color tenues y sucias en los costados.
	for datos in [[Color("c0407a"), Vector3(-5.5, 3.0, 1.0)], [Color("2fa7a0"), Vector3(5.5, 3.0, -1.0)]]:
		var o := OmniLight3D.new()
		o.position = datos[1]
		o.light_color = datos[0]
		o.light_energy = 1.1
		o.omni_range = 9.0
		add_child(o)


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
	# Carteles de "se busca" (cada uno con su cara dibujada y su gracia).
	var datos := [
		["fondo", -5.6, 2.1, -4.0, 0, "El que tiene la bala", "RECOMPENSA: 1 PIZZA"],
		["fondo", 5.4, 2.2, 5.0, 1, "Tío Beto (mentiroso)", "RECOMPENSA: UN ABRAZO"],
		["izq", 3.8, 2.0, 3.0, 2, "Quien se robó el pastel", "RECOMPENSA: PASTEL"],
		["izq", -1.2, 1.9, -6.0, 4, "El payaso (no vino)", "RECOMPENSA: NINGUNA"],
		["der", -3.6, 2.0, -3.0, 3, "Alguien con cartas buenas", "RECOMPENSA: UNA RONDA MÁS"],
		["der", 4.0, 2.1, 6.0, 1, "Cumpleañero fugitivo", "RECOMPENSA: UN GLOBO"],
	]
	for d in datos:
		_pared(_afiche(d[5], d[6], d[4], d[3]), d[0], d[1], d[2])
	# Reloj detenido, letrero de salida y cuadro de "empleado del mes".
	_pared(_reloj(), "izq", -2.6, 3.3)
	_pared(_salida(), "der", -5.2, 3.5)
	_pared(_empleado_mes(), "fondo", -6.4, 2.3)


## Cartel de "se busca": papel envejecido, cara dibujada en tinta y tres textos.
func _afiche(nombre: String, premio: String, cara: int, inclinacion: float) -> Node3D:
	var raiz := Node3D.new()
	raiz.rotation_degrees.z = inclinacion
	var papel := MeshInstance3D.new()
	papel.mesh = Personaje.caja(1.05, 1.45, 0.01)
	var t_papel := _tex_tela(Color("c9ad7a"), Color("6b4a24"))
	var m_papel := _mat_tex(t_papel, Vector3(1, 1, 1), 0.95)
	m_papel.emission_enabled = true
	m_papel.emission_texture = t_papel
	m_papel.emission_energy_multiplier = 0.35
	papel.material_override = m_papel
	raiz.scale = Vector3.ONE * 1.35
	raiz.add_child(papel)
	var tinta := Color("3a2a1a")
	_texto_en(raiz, "SE BUSCA", "rye", Vector3(0, 0.54, 0.008), 0.0036, tinta)
	_texto_en(raiz, nombre, "special-elite", Vector3(0, -0.22, 0.008), 0.0017, tinta)
	_texto_en(raiz, premio, "chewy", Vector3(0, -0.52, 0.008), 0.0021, Color("7a1f1f"))
	# Retrato: cabeza ovalada, ojos y boca, con un rasgo distinto por cartel.
	var cab := Personaje.esfera(0.26)
	var m_tinta := Personaje._mat(tinta, 0.9)
	var m_piel := Personaje._mat(Color("e2c690"), 0.9)
	_forma(raiz, cab, m_piel, Vector3(0, 0.12, 0.012), Vector3(1.0, 1.2, 0.02))
	for l in [-1, 1]:
		_forma(raiz, Personaje.esfera(0.035), m_tinta, Vector3(0.09 * l, 0.17, 0.02), Vector3(1, 1.3, 0.1))
	_forma(raiz, Personaje.arco(0.16, 0.03, 0.02), m_tinta, Vector3(0, 0.0, 0.02), Vector3.ONE)
	match cara:
		0:   # sombrero vaquero
			_forma(raiz, Personaje.esfera(0.42), m_tinta, Vector3(0, 0.37, 0.014), Vector3(1.0, 0.16, 0.05))
			_forma(raiz, Personaje.esfera(0.2), m_tinta, Vector3(0, 0.44, 0.014), Vector3(1.0, 0.9, 0.05))
		1:   # bigote enorme
			_forma(raiz, Personaje.arco(0.3, -0.04, 0.05), m_tinta, Vector3(0, 0.06, 0.02), Vector3.ONE)
		2:   # dos coletas
			for l in [-1, 1]:
				_forma(raiz, Personaje.esfera(0.09), m_tinta, Vector3(0.3 * l, 0.2, 0.014), Vector3(1, 1.4, 0.05))
		3:   # nariz grande y calvo
			_forma(raiz, Personaje.esfera(0.06), m_tinta, Vector3(0, 0.1, 0.022), Vector3(1, 1.3, 0.1))
		4:   # pelo parado
			for k in range(5):
				_forma(raiz, Personaje.esfera(0.05), m_tinta, Vector3(-0.16 + 0.08 * k, 0.38 + 0.04 * (k % 2), 0.014), Vector3(0.7, 2.0, 0.05))
	# Esquina doblada.
	var dob := MeshInstance3D.new()
	dob.mesh = Personaje.caja(0.16, 0.16, 0.012)
	dob.material_override = Personaje._mat(Color("a88c5a"), 0.9)
	dob.position = Vector3(0.45, -0.64, 0.012)
	dob.rotation_degrees.z = 45
	raiz.add_child(dob)
	return raiz


func _forma(padre: Node3D, mesh: Mesh, mat: Material, pos: Vector3, esc: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = esc
	padre.add_child(mi)
	return mi


func _texto_en(padre: Node3D, texto: String, fuente: String, pos: Vector3, pixel: float, c: Color) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font = _fuente(fuente)
	l.font_size = 64
	l.pixel_size = pixel
	l.modulate = c
	l.outline_size = 0
	l.position = pos
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.width = 900.0 if pixel < 0.003 else 500.0
	padre.add_child(l)


func _reloj() -> Node3D:
	var r := Node3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.42
	c.bottom_radius = 0.42
	c.height = 0.05
	_forma(r, c, Personaje._mat(Color("e8e0c8"), 0.5), Vector3.ZERO, Vector3.ONE).rotation_degrees.x = 90
	var aro := TorusMesh.new()
	aro.inner_radius = 0.4
	aro.outer_radius = 0.46
	_forma(r, aro, Personaje._mat(Color("3a2a1c"), 0.6), Vector3(0, 0, 0.0), Vector3.ONE).rotation_degrees.x = 90
	var negro := Personaje._mat(Color("1a1a1a"), 0.6)
	_forma(r, Personaje.caja(0.03, 0.28, 0.01), negro, Vector3(0.0, 0.12, 0.03), Vector3.ONE)    # minutero (12)
	var h := _forma_ret(r, Personaje.caja(0.035, 0.2, 0.01), negro, Vector3(0.1, -0.05, 0.03))
	h.rotation_degrees.z = 55
	_texto_en(r, "¡HORA DE LA FIESTA!", "chewy", Vector3(0, -0.62, 0.0), 0.0022, Color("e8e0c8"))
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
	_texto_en(r, "SALIDA", "fredoka", Vector3(0, 0, 0.04), 0.0032, Color("ffffff"))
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
	_texto_en(r, "EMPLEADO DEL MES", "fredoka", Vector3(0, 0.38, 0.045), 0.0032, Color("2a2a2a"))
	_forma(r, Personaje.esfera(0.2), Personaje._mat(Color("8a8a8a"), 0.9), Vector3(0, 0.05, 0.045), Vector3(1, 1.2, 0.05))   # silueta
	_texto_en(r, "(vacante)", "special-elite", Vector3(0, -0.42, 0.045), 0.0022, Color("2a2a2a"))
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


## El arma del jugador `i` sube y apunta a su sien (suspenso del disparo).
func apuntar_a_cabeza(i: int, duracion: float = 0.9) -> Tween:
	var datos := _sien(i)
	var arma: Pistola = armas[i]
	_iluminar(i)
	var t := create_tween().set_parallel(true)
	t.tween_property(arma, "position", datos["pos"], duracion).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	var q := Basis(Vector3.UP, datos["yaw"]).get_rotation_quaternion()
	t.tween_property(arma, "quaternion", q, duracion).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	(personajes[i] as Personaje).cerrar_ojos(true)
	return t


## Foco de teatro sobre el jugador que se va a disparar (apaga un poco el resto).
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
	(personajes[i] as Personaje).cerrar_ojos(false)
	return t


func _process(dt: float) -> void:
	_t += dt
	# La lampara parpadea de vez en cuando, como bombillo viejo.
	_sig_parpadeo -= dt
	if _sig_parpadeo <= 0.0:
		_sig_parpadeo = _rng.randf_range(2.5, 7.0)
		var tw := create_tween()
		for i in range(3):
			tw.tween_property(lampara, "light_energy", 2.5, 0.04)
			tw.tween_property(lampara, "light_energy", 9.0, 0.06)
