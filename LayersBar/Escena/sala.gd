class_name Sala
extends Node3D
## Salon de fiestas abandonado, oscuro y sucio, con una mesa redonda al centro y
## cinco personajes alegres (estilo Mii) sentados alrededor: el contraste entre
## ambos es el chiste. Todo se arma por codigo: formas basicas, texturas
## generadas con ruido (mugre, manchas, goteras) y luces con parpadeo.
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
var revolver: Node3D
var cilindro: Node3D
var bandera: Node3D            # la banderita "BANG!"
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
	_revolver()
	for i in range(n):
		var p := Personaje.new(disenos[i])
		var ang := PI / 2.0 + TAU * float(i) / float(n)
		p.position = Vector3(cos(ang) * RX * 1.5, 0, sin(ang) * RZ * 1.5)
		p.rotation.y = atan2(p.position.x, p.position.z)   # su cara esta en -z: mira al centro
		add_child(p)
		personajes.append(p)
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
	# Cartel de cumpleanos caido y carteles satiricos en la pared del fondo.
	_cartel("¡FELIZ CUMPLE", Vector3(-1.9, 3.65, -FONDO + 0.05), 0.0, 110, Color("d9c27a"))
	_cartel("AÑOS!", Vector3(1.9, 3.4, -FONDO + 0.05), -18.0, 110, Color("d9c27a"))
	var izq := _cartel("¡DIVERSIÓN PARA TODA LA FAMILIA!", Vector3(-ANCHO + 0.06, 2.4, 0.0), 2.0, 60, Color("e6e0cf"))
	izq.rotation_degrees.y = 90
	var der := _cartel("PROHIBIDO LLORAR", Vector3(ANCHO - 0.06, 2.4, 0.0), -3.0, 70, Color("c9604a"))
	der.rotation_degrees.y = -90
	var der2 := _cartel("(no se aceptan reclamos)", Vector3(ANCHO - 0.06, 2.0, 0.0), -3.0, 32, Color("a8a290"))
	der2.rotation_degrees.y = -90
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


func _cartel(texto: String, pos: Vector3, rot_z: float, tam: int, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font_size = tam
	l.pixel_size = 0.01
	l.modulate = c
	l.outline_size = 10
	l.outline_modulate = Color("120c0c")
	l.position = pos
	l.rotation_degrees.z = rot_z
	add_child(l)
	return l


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
#  Revolver de juguete (colores vivos: tambien contrasta con el salon)
# ---------------------------------------------------------------------------

func _revolver() -> void:
	revolver = Node3D.new()
	revolver.position = Vector3(0, ALTO_MESA + 0.2, 0)
	revolver.scale = Vector3.ONE * 1.3
	add_child(revolver)
	var cuerpo := MeshInstance3D.new()
	cuerpo.mesh = Personaje.caja(0.12, 0.16, 0.5)
	cuerpo.material_override = Personaje._mat(Color("2b8cff"), 0.3)
	cuerpo.position = Vector3(0, 0, 0.1)
	revolver.add_child(cuerpo)
	var cano := CylinderMesh.new()
	cano.top_radius = 0.035
	cano.bottom_radius = 0.035
	cano.height = 0.45
	var c := MeshInstance3D.new()
	c.mesh = cano
	c.material_override = Personaje._mat(Color("e8e8e8"), 0.3)
	c.rotation_degrees.x = 90
	c.position = Vector3(0, 0.04, -0.35)
	revolver.add_child(c)
	var m := MeshInstance3D.new()
	m.mesh = Personaje.caja(0.1, 0.25, 0.1)
	m.material_override = Personaje._mat(Color("ff3b3b"), 0.3)
	m.position = Vector3(0, -0.15, 0.3)
	m.rotation_degrees.x = -15
	revolver.add_child(m)
	cilindro = Node3D.new()
	revolver.add_child(cilindro)
	var tam := CylinderMesh.new()
	tam.top_radius = 0.11
	tam.bottom_radius = 0.11
	tam.height = 0.2
	var tm := MeshInstance3D.new()
	tm.mesh = tam
	tm.material_override = Personaje._mat(Color("ffd60a"), 0.3)
	tm.rotation_degrees.x = 90
	cilindro.add_child(tm)
	var hueco := CylinderMesh.new()
	hueco.top_radius = 0.025
	hueco.bottom_radius = 0.025
	hueco.height = 0.21
	for i in range(6):
		var a := TAU * float(i) / 6.0
		var h := MeshInstance3D.new()
		h.mesh = hueco
		h.material_override = Personaje._mat(Color("222222"), 0.8)
		h.rotation_degrees.x = 90
		h.position = Vector3(cos(a) * 0.065, sin(a) * 0.065, 0)
		cilindro.add_child(h)
	# Banderita "BANG!" que sale del canon.
	bandera = Node3D.new()
	bandera.position = Vector3(0, 0.04, -0.58)
	bandera.scale = Vector3.ZERO
	revolver.add_child(bandera)
	var tl := MeshInstance3D.new()
	tl.mesh = Personaje.caja(0.7, 0.4, 0.02)
	var mt := Personaje._mat(Color("ff2e63"), 0.4)
	mt.emission_enabled = true
	mt.emission = Color("ff2e63")
	tl.material_override = mt
	tl.position = Vector3(0, 0.25, 0)
	bandera.add_child(tl)
	var lb := Label3D.new()
	lb.text = "¡BANG!"
	lb.font_size = 96
	lb.pixel_size = 0.004
	lb.modulate = Color("fff200")
	lb.outline_size = 16
	lb.position = Vector3(0, 0.25, 0.02)
	bandera.add_child(lb)


## Apunta el revolver hacia un asiento (gira alrededor del eje vertical).
func apuntar_a(asiento: int, duracion: float = 0.6) -> void:
	var p: Node3D = personajes[asiento]
	var ang := atan2(-p.position.x, -p.position.z)    # el canon apunta a -z local
	var t := create_tween()
	t.tween_property(revolver, "rotation:y", ang, duracion).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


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
