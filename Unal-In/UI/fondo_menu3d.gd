class_name FondoMenu3D
extends SubViewportContainer
## Fondo CINEMATOGRAFICO del menu principal: una mesa de poker en 3D (fieltro,
## riel, fichas, cartas y luces calidas) filmada en camara lenta desde distintos
## angulos. Cada "plano" dura unos 10 s con un movimiento suave de camara y se
## enlaza con el siguiente con un fundido a negro. Todo se construye por codigo
## (sin modelos ni imagenes); las cartas usan CartaUI dibujada en SubViewports.

signal plano_cambiado(indice: int)

## Cada plano: camara de `desde` a `hasta`, mirando de `mira_desde` a `mira_hasta`.
const PLANOS := [
	{"nombre": "Riel bajo", "dur": 11.0, "desde": Vector3(-6.6, 1.05, 3.9), "hasta": Vector3(-2.8, 0.95, 4.1),
		"mira_desde": Vector3(0.6, 0.12, 0.0), "mira_hasta": Vector3(1.2, 0.12, 0.2), "fov": 40.0},
	{"nombre": "Orbita", "dur": 13.0, "orbita": [205.0, 140.0, 7.2, 3.4, 5.6, 3.0],
		"mira_desde": Vector3(0, 0.1, 0), "mira_hasta": Vector3(0, 0.1, 0), "fov": 38.0},
	{"nombre": "Cartas", "dur": 10.0, "desde": Vector3(1.8, 1.25, 2.4), "hasta": Vector3(0.7, 0.75, 1.4),
		"mira_desde": Vector3(-0.2, 0.12, 0.1), "mira_hasta": Vector3(0.0, 0.12, 0.2), "fov": 34.0},
	{"nombre": "Cenital", "dur": 12.0, "desde": Vector3(0.0, 8.0, 0.4), "hasta": Vector3(0.0, 6.0, 1.0),
		"mira_desde": Vector3(0, 0.1, 0), "mira_hasta": Vector3(0, 0.1, 0), "fov": 40.0, "giro": 0.5},
	{"nombre": "Fichas", "dur": 10.0, "desde": Vector3(3.6, 0.38, 2.0), "hasta": Vector3(2.9, 0.34, 1.5),
		"mira_desde": Vector3(2.0, 0.28, 0.6), "mira_hasta": Vector3(2.0, 0.30, 0.6), "fov": 30.0},
]
const FUNDIDO := 0.9
const COLORES_FICHA := [Color(0.80, 0.10, 0.12), Color(0.12, 0.32, 0.82), Color(0.10, 0.60, 0.26),
		Color(0.09, 0.09, 0.11), Color(0.92, 0.92, 0.88), Color(0.90, 0.70, 0.15)]

var vp: SubViewport
var camara: Camera3D
var cortina: ColorRect
var plano := 0
var t_plano := 0.0
var velocidad := 1.0            # 1 = tiempo normal; menos = mas lento
var _bokeh: Array = []
var _rng := RandomNumberGenerator.new()
## Se recuerda el plano al cambiar de pantalla, para que la camara no reinicie.
static var _plano_guardado := 0
static var _t_guardado := 0.0
var texturas: Node          # guarda los SubViewport con las caras de las cartas


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_rng.seed = 2026
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vp = SubViewport.new()
	vp.msaa_3d = Viewport.MSAA_DISABLED   # mas ligero: funciona en cualquier tarjeta grafica
	vp.size = Vector2i(1152, 648)
	add_child(vp)
	var mundo := Node3D.new()
	vp.add_child(mundo)
	texturas = mundo   # los SubViewport de las cartas viven dentro del mundo 3D
	_ambiente(mundo)
	_mesa(mundo)
	_cartas(mundo)   # primero las cartas: las fichas buscan un lugar libre
	_fichas(mundo)
	_luces(mundo)
	_bokeh_y_polvo(mundo)
	camara = Camera3D.new()
	camara.far = 60.0
	camara.current = true
	mundo.add_child(camara)
	# Fundido a negro entre planos (queda encima del 3D).
	cortina = ColorRect.new()
	cortina.color = Color.BLACK
	cortina.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cortina)
	cortina.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plano = _plano_guardado
	t_plano = _t_guardado
	_poner_camara(minf(1.0, t_plano / float(PLANOS[plano]["dur"])))


func _process(delta: float) -> void:
	t_plano += delta * velocidad
	_plano_guardado = plano
	_t_guardado = t_plano
	var p: Dictionary = PLANOS[plano]
	if t_plano >= float(p["dur"]):
		plano = (plano + 1) % PLANOS.size()
		t_plano = 0.0
		plano_cambiado.emit(plano)
		p = PLANOS[plano]
	var dur: float = p["dur"]
	_poner_camara(t_plano / dur)
	var borde: float = minf(t_plano, dur - t_plano)
	cortina.color.a = clampf(1.0 - borde / FUNDIDO, 0.0, 1.0)
	# Las luces de fondo (bokeh) respiran muy despacio.
	var t: float = Time.get_ticks_msec() / 1000.0
	for i in range(_bokeh.size()):
		var b: MeshInstance3D = _bokeh[i]
		var base: Vector3 = b.get_meta("base")
		b.position = base + Vector3(sin(t * 0.15 + i) * 0.25, cos(t * 0.11 + i * 1.7) * 0.18, 0)


## Posiciona la camara en el instante `u` (0..1) del plano actual (suavizado).
func _poner_camara(u: float) -> void:
	var p: Dictionary = PLANOS[plano]
	var s: float = u * u * u * (u * (u * 6.0 - 15.0) + 10.0) # smootherstep: arranca y frena muy suave
	var pos: Vector3
	if p.has("orbita"):
		var o: Array = p["orbita"]
		var ang: float = deg_to_rad(lerpf(float(o[0]), float(o[1]), s))
		var radio: float = lerpf(float(o[2]), float(o[2]) - 0.8, s)
		pos = Vector3(cos(ang) * radio, lerpf(float(o[3]), float(o[4]), s), sin(ang) * radio * 0.75)
	else:
		pos = (p["desde"] as Vector3).lerp(p["hasta"], s)
	var mira: Vector3 = (p["mira_desde"] as Vector3).lerp(p["mira_hasta"], s)
	var arriba := Vector3.UP
	if p.has("giro"):
		var g: float = float(p["giro"]) * s
		arriba = Vector3(sin(g), 0.0, -cos(g)) if pos.y > 4.0 else Vector3.UP
	camara.position = pos
	camara.look_at(mira, arriba)
	camara.fov = float(p["fov"])


# ---------------------------------------------------------------------------
#  Escena
# ---------------------------------------------------------------------------
func _material(color: Color, rugosidad: float = 0.8, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rugosidad
	m.metallic = metal
	return m


func _ambiente(mundo: Node3D) -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.015, 0.008, 0.012)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.45, 0.30, 0.28)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = false
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.04, 0.05)
	env.fog_density = 0.012
	var we := WorldEnvironment.new()
	we.environment = env
	mundo.add_child(we)


func _mesa(mundo: Node3D) -> void:
	var raiz := Node3D.new()
	raiz.scale = Vector3(1.5, 1.0, 1.0)  # el cilindro se estira a una elipse
	mundo.add_child(raiz)
	var fieltro := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 3.1
	cil.bottom_radius = 3.1
	cil.height = 0.2
	cil.radial_segments = 72
	fieltro.mesh = cil
	fieltro.material_override = _material(Color(0.04, 0.36, 0.19), 0.96)
	raiz.add_child(fieltro)
	# Linea dorada de apuestas sobre el fieltro
	var linea := MeshInstance3D.new()
	var tl := TorusMesh.new()
	tl.inner_radius = 2.28
	tl.outer_radius = 2.31
	tl.rings = 72
	linea.mesh = tl
	linea.position.y = 0.101
	linea.scale = Vector3(1, 0.05, 1)
	linea.material_override = _material(Color(0.85, 0.68, 0.25), 0.5, 0.6)
	raiz.add_child(linea)
	# Riel acolchado
	var riel := MeshInstance3D.new()
	var tr := TorusMesh.new()
	tr.inner_radius = 3.0
	tr.outer_radius = 3.5
	tr.rings = 72
	tr.ring_segments = 24
	riel.mesh = tr
	riel.position.y = 0.12
	riel.material_override = _material(Color(0.17, 0.07, 0.05), 0.42, 0.1)
	raiz.add_child(riel)
	# Cuerpo de madera
	var cuerpo := MeshInstance3D.new()
	var cc := CylinderMesh.new()
	cc.top_radius = 3.35
	cc.bottom_radius = 2.6
	cc.height = 1.4
	cc.radial_segments = 72
	cuerpo.mesh = cc
	cuerpo.position.y = -0.7
	cuerpo.material_override = _material(Color(0.20, 0.09, 0.04), 0.45, 0.05)
	raiz.add_child(cuerpo)
	# Suelo oscuro con brillo para que la mesa "flote" en la sala
	var suelo := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(60, 60)
	suelo.mesh = pl
	suelo.position.y = -2.4
	suelo.material_override = _material(Color(0.03, 0.02, 0.025), 0.35, 0.3)
	mundo.add_child(suelo)


## Altura de la superficie del fieltro y medidas de una ficha. Cada ficha descansa
## EXACTAMENTE sobre la de abajo (sin hundirse ni dejar huecos).
const Y_FIELTRO := 0.10
const ALTO_FICHA := 0.04
const RADIO_FICHA := 0.17
const RADIO_CARTA := 0.5      # circulo que cubre una carta (para que ninguna ficha caiga encima)
const SEPARACION := 0.02      # holgura minima entre objetos sobre la mesa

## Todo lo que hay sobre el fieltro: {"pos": Vector2(x, z), "r": radio, "tipo": ...}.
## Sirve para colocar cada objeto en un lugar libre, de modo que nada quede metido
## dentro de otro.
var ocupado: Array = []
## Pilas de fichas: {"base": Vector2, "fichas": [Node3D, ...]} (para las pruebas).
var pilas: Array = []


func _ficha(color: Color) -> Node3D:
	var n := Node3D.new()
	var cuerpo := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = RADIO_FICHA
	c.bottom_radius = RADIO_FICHA
	c.height = ALTO_FICHA
	c.radial_segments = 24
	cuerpo.mesh = c
	cuerpo.material_override = _material(color, 0.45, 0.05)
	n.add_child(cuerpo)
	var franja := MeshInstance3D.new()
	var f := CylinderMesh.new()
	f.top_radius = RADIO_FICHA + 0.003
	f.bottom_radius = RADIO_FICHA + 0.003
	f.height = ALTO_FICHA * 0.33
	f.radial_segments = 24
	franja.mesh = f
	franja.material_override = _material(Color(0.95, 0.95, 0.9), 0.5)
	n.add_child(franja)
	return n


## Esta dentro del fieltro (con margen para no pisar la linea dorada ni el riel)?
func _dentro_del_fieltro(p: Vector2, r: float) -> bool:
	return pow(p.x / (3.9 - r), 2.0) + pow(p.y / (2.55 - r), 2.0) <= 1.0


## Cabe un objeto de radio `r` en `p` sin tocar nada de lo ya colocado?
func _libre(p: Vector2, r: float) -> bool:
	if not _dentro_del_fieltro(p, r):
		return false
	for o in ocupado:
		if p.distance_to(o["pos"]) < r + float(o["r"]) + SEPARACION:
			return false
	return true


## Lugar libre lo mas cerca posible de `preferido` (busca en espiral).
func _buscar_libre(preferido: Vector2, r: float) -> Variant:
	if _libre(preferido, r):
		return preferido
	var radio := 0.1
	while radio < 3.0:
		var pasos: int = maxi(8, int(TAU * radio / 0.12))
		for i in range(pasos):
			var q: Vector2 = preferido + Vector2.from_angle(TAU * i / pasos + radio) * radio
			if _libre(q, r):
				return q
		radio += 0.1
	return null


func _reservar(p: Vector2, r: float, tipo: String) -> void:
	ocupado.append({"pos": p, "r": r, "tipo": tipo})


## Pila de fichas apoyada en el fieltro: cada ficha justo sobre la anterior.
func _pila(mundo: Node3D, preferido: Vector2, color: Color, altura: int) -> void:
	var lugar: Variant = _buscar_libre(preferido, RADIO_FICHA)
	if lugar == null:
		return
	var base: Vector2 = lugar
	_reservar(base, RADIO_FICHA, "pila")
	var lista: Array = []
	for i in range(altura):
		var ch := _ficha(color)
		# apoya su cara inferior exactamente sobre la superior de la anterior
		ch.position = Vector3(base.x + _rng.randf_range(-0.008, 0.008), Y_FIELTRO + ALTO_FICHA * 0.5 + i * ALTO_FICHA, base.y + _rng.randf_range(-0.008, 0.008))
		ch.rotation.y = _rng.randf() * TAU
		mundo.add_child(ch)
		lista.append(ch)
	pilas.append({"base": base, "fichas": lista})


func _fichas(mundo: Node3D) -> void:
	var grupos := [
		[Vector2(2.0, 0.6), 0, 9], [Vector2(2.45, 0.8), 1, 6], [Vector2(1.65, 1.0), 2, 4],
		[Vector2(-2.1, -0.5), 2, 7], [Vector2(-2.5, -0.3), 3, 10], [Vector2(-1.8, -0.9), 0, 3],
		[Vector2(0.1, -1.0), 5, 5], [Vector2(-0.35, -1.15), 1, 3], [Vector2(0.55, -1.2), 4, 4],
		[Vector2(-3.0, 1.0), 1, 8], [Vector2(3.1, -0.8), 3, 6],
	]
	for g in grupos:
		_pila(mundo, g[0], COLORES_FICHA[g[1]], g[2])
	# Fichas sueltas: cada una en un lugar libre (nunca encima ni metida en otra)
	for i in range(14):
		var intento := 0
		while intento < 40:
			intento += 1
			var p := Vector2(_rng.randf_range(-3.3, 3.3), _rng.randf_range(-2.0, 2.0))
			if _libre(p, RADIO_FICHA):
				_pila(mundo, p, COLORES_FICHA[_rng.randi() % COLORES_FICHA.size()], 1)
				break
	# Boton de dealer
	var lugar: Variant = _buscar_libre(Vector2(-1.2, 1.4), RADIO_FICHA * 1.2)
	if lugar != null:
		var d := _ficha(Color(0.95, 0.95, 0.9))
		var q: Vector2 = lugar
		d.position = Vector3(q.x, Y_FIELTRO + ALTO_FICHA * 0.5, q.y)
		d.scale = Vector3(1.2, 1.0, 1.2)
		_reservar(q, RADIO_FICHA * 1.2, "dealer")
		mundo.add_child(d)


## Carta como plano con la textura de un CartaUI dibujado en un SubViewport.
## `capa` apila las cartas que se solapan a proposito (la de arriba un poco mas alta,
## para que no se pisen ni parpadeen).
func _carta(mundo: Node3D, valor: int, palo: String, arriba: bool, pos: Vector3, giro_y: float, capa: int = 0) -> void:
	var sv := SubViewport.new()
	sv.size = Vector2i(280, 400)
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE # basta una vez: la carta no cambia
	var ui: CartaUI = CartaUI.crear(Carta.new(valor, palo), arriba, Vector2(280, 400))
	sv.add_child(ui)
	texturas.add_child(sv) # fuera del mundo 3D y del contenedor (que dibujaria todos sus SubViewport)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.58, 0.82)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = sv.get_texture()
	m.roughness = 0.5
	mi.material_override = m
	mi.position = pos + Vector3(0, Y_FIELTRO + 0.004 + capa * 0.004, 0)
	mi.rotation = Vector3(-PI / 2.0, giro_y, 0)
	mundo.add_child(mi)
	_reservar(Vector2(pos.x, pos.z), RADIO_CARTA, "carta")


func _cartas(mundo: Node3D) -> void:
	var comunes := [[14, "picas"], [13, "corazones"], [12, "picas"], [11, "diamantes"], [10, "picas"]]
	for i in range(comunes.size()):
		_carta(mundo, comunes[i][0], comunes[i][1], true, Vector3(-1.3 + i * 0.66, 0, 0.1 + sin(i * 1.9) * 0.04), sin(i * 2.3) * 0.08)
	# Manos de tres jugadores: dos cartas abanicadas (la segunda encima de la primera)
	_carta(mundo, 2, "picas", false, Vector3(-2.7, 0, 1.55), 0.5)
	_carta(mundo, 2, "picas", false, Vector3(-2.3, 0, 1.62), 0.3, 1)
	_carta(mundo, 9, "corazones", true, Vector3(2.5, 0, 1.45), -0.35)
	_carta(mundo, 9, "treboles", true, Vector3(2.9, 0, 1.38), -0.55, 1)
	_carta(mundo, 2, "picas", false, Vector3(0.0, 0, -1.95), 0.05)
	_carta(mundo, 2, "picas", false, Vector3(0.38, 0, -1.93), 0.15, 1)


func _luces(mundo: Node3D) -> void:
	var foco := SpotLight3D.new()
	foco.position = Vector3(0, 6.5, 1.0)
	foco.rotation_degrees = Vector3(-90, 0, 0)
	foco.spot_range = 16.0
	foco.spot_angle = 52.0
	foco.light_energy = 7.0
	foco.light_color = Color(1.0, 0.88, 0.68)
	foco.shadow_enabled = true
	foco.shadow_bias = 0.2         # evita manchas negras (acne) sobre el fieltro
	foco.shadow_normal_bias = 2.0
	mundo.add_child(foco)
	var rojo := OmniLight3D.new()
	rojo.position = Vector3(-7.0, 2.5, -3.5)
	rojo.omni_range = 14.0
	rojo.light_energy = 3.2
	rojo.light_color = Color(1.0, 0.25, 0.22)
	mundo.add_child(rojo)
	var azul := OmniLight3D.new()
	azul.position = Vector3(7.0, 2.2, 4.0)
	azul.omni_range = 14.0
	azul.light_energy = 2.4
	azul.light_color = Color(0.25, 0.55, 1.0)
	mundo.add_child(azul)


## Luces lejanas desenfocadas (bokeh) y particulas de polvo flotando.
func _bokeh_y_polvo(mundo: Node3D) -> void:
	var esfera := SphereMesh.new()
	esfera.radius = 0.5
	esfera.height = 1.0
	esfera.radial_segments = 12
	esfera.rings = 6
	for i in range(34):
		var b := MeshInstance3D.new()
		b.mesh = esfera
		var col: Color = [Color(1, 0.7, 0.25), Color(1, 0.3, 0.25), Color(1, 0.85, 0.5), Color(0.4, 0.65, 1)][_rng.randi() % 4]
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(col.r, col.g, col.b, 0.55)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 1.6
		b.material_override = m
		var ang: float = _rng.randf() * TAU
		var radio: float = _rng.randf_range(11.0, 20.0)
		b.position = Vector3(cos(ang) * radio, _rng.randf_range(-0.5, 6.0), sin(ang) * radio)
		b.scale = Vector3.ONE * _rng.randf_range(0.25, 0.9)
		b.set_meta("base", b.position)
		mundo.add_child(b)
		_bokeh.append(b)
	var polvo := CPUParticles3D.new()
	polvo.amount = 70
	polvo.lifetime = 14.0
	polvo.preprocess = 14.0
	polvo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	polvo.emission_box_extents = Vector3(6.0, 2.5, 4.0)
	polvo.position = Vector3(0, 1.8, 0)
	polvo.direction = Vector3(0.2, 1.0, 0.1)
	polvo.spread = 40.0
	polvo.initial_velocity_min = 0.03
	polvo.initial_velocity_max = 0.12
	polvo.gravity = Vector3.ZERO
	var pm := SphereMesh.new()
	pm.radius = 0.012
	pm.height = 0.024
	pm.radial_segments = 6
	pm.rings = 3
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1, 0.9, 0.7, 0.8)
	mat.emission_enabled = true
	mat.emission = Color(1, 0.85, 0.6)
	pm.material = mat
	polvo.mesh = pm
	mundo.add_child(polvo)
