class_name Sala
extends Node3D
## Sala de fiesta 3D: piso a cuadros, paredes de colores, globos, guirnaldas de
## luces, mesa redonda con tapete, personajes sentados y el revolver de juguete
## compartido al centro. Todo se arma por codigo (sin modelos externos).

const RX := 2.3          # radio de la mesa en x
const RZ := 1.7          # radio de la mesa en z
const ALTO_MESA := 0.95

var personajes: Array = []     # Personaje por asiento
var revolver: Node3D
var cilindro: Node3D
var bandera: Node3D            # la banderita "BANG!"
var luces_fiesta: Array = []
var globos: Array = []
var _t := 0.0


func construir(n: int, disenos: Array) -> void:
	_ambiente()
	_cuarto()
	_mesa()
	_decoracion()
	_revolver()
	for i in range(n):
		var p := Personaje.new(disenos[i])
		var ang := PI / 2.0 + TAU * float(i) / float(n)
		p.position = Vector3(cos(ang) * RX * 1.3, 0, sin(ang) * RZ * 1.3)
		p.rotation.y = atan2(p.position.x, p.position.z)   # su cara esta en -z: mira al centro
		add_child(p)
		personajes.append(p)
	set_process(true)


func _ambiente() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("2a1b4d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffe9d6")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-60, 30, 0)
	sol.light_energy = 0.6
	add_child(sol)
	var foco := SpotLight3D.new()
	foco.position = Vector3(0, 5.5, 0)
	foco.rotation_degrees = Vector3(-90, 0, 0)
	foco.spot_range = 9.0
	foco.spot_angle = 45.0
	foco.light_energy = 3.0
	foco.light_color = Color("fff1c9")
	foco.shadow_enabled = true
	foco.shadow_bias = 0.05
	add_child(foco)


func _pieza(mesh: Mesh, c: Color, pos: Vector3, rough: float = 0.6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Personaje._mat(c, rough)
	mi.position = pos
	add_child(mi)
	return mi


func _cuarto() -> void:
	# Piso a cuadros (losas de dos colores).
	var losa := BoxMesh.new()
	losa.size = Vector3(1.5, 0.1, 1.5)
	for i in range(-6, 6):
		for j in range(-5, 5):
			_pieza(losa, Color("ffd166") if (i + j) % 2 == 0 else Color("ef476f"), Vector3(i * 1.5 + 0.75, -0.05, j * 1.5 + 0.75), 0.4)
	var techo := BoxMesh.new()
	techo.size = Vector3(18, 0.2, 15)
	_pieza(techo, Color("3a2a66"), Vector3(0, 7.0, 0))
	var pared := BoxMesh.new()
	pared.size = Vector3(18, 7, 0.2)
	_pieza(pared, Color("06d6a0"), Vector3(0, 3.5, -7.5))
	_pieza(pared, Color("118ab2"), Vector3(0, 3.5, 7.5))
	var lateral := BoxMesh.new()
	lateral.size = Vector3(0.2, 7, 15)
	_pieza(lateral, Color("8338ec"), Vector3(-9, 3.5, 0))
	_pieza(lateral, Color("ff9f1c"), Vector3(9, 3.5, 0))
	# Franja de lunares en la pared del fondo.
	var lunar := SphereMesh.new()
	lunar.radius = 0.35
	lunar.height = 0.7
	for i in range(-7, 8):
		var m := _pieza(lunar, Color("ffffff"), Vector3(i * 1.1, 2.5 + 0.6 * sin(i), -7.35))
		m.scale = Vector3(1, 1, 0.1)


func _mesa() -> void:
	var tapa := CylinderMesh.new()
	tapa.top_radius = 1.0
	tapa.bottom_radius = 1.0
	tapa.height = 0.12
	var t := _pieza(tapa, Color("1b7f4a"), Vector3(0, ALTO_MESA, 0), 0.9)
	t.scale = Vector3(RX, 1, RZ)
	var borde := TorusMesh.new()
	borde.inner_radius = 0.97
	borde.outer_radius = 1.03
	var b := _pieza(borde, Color("8a5a3c"), Vector3(0, ALTO_MESA + 0.05, 0))
	b.scale = Vector3(RX, 1, RZ)
	var pata := CylinderMesh.new()
	pata.top_radius = 0.35
	pata.bottom_radius = 0.55
	pata.height = ALTO_MESA
	_pieza(pata, Color("8a5a3c").darkened(0.15), Vector3(0, ALTO_MESA / 2.0, 0))


func _decoracion() -> void:
	# Globos flotando con hilo.
	var colores := [Color("ff4d6d"), Color("4cc9f0"), Color("ffd60a"), Color("80ed99"), Color("c77dff")]
	var esfera := SphereMesh.new()
	esfera.radius = 0.35
	esfera.height = 0.75
	var hilo := CylinderMesh.new()
	hilo.top_radius = 0.01
	hilo.bottom_radius = 0.01
	hilo.height = 2.0
	for i in range(10):
		var x := -7.0 + i * 1.55
		var z := -6.2 if i % 2 == 0 else -5.4
		var g := _pieza(esfera, colores[i % colores.size()], Vector3(x, 3.4 + (i % 3) * 0.4, z), 0.25)
		_pieza(hilo, Color("dddddd"), Vector3(x, 2.4 + (i % 3) * 0.4, z))
		globos.append(g)
	# Guirnalda de bombillos de colores sobre la mesa.
	var foco := SphereMesh.new()
	foco.radius = 0.1
	foco.height = 0.2
	for i in range(24):
		var a := TAU * float(i) / 24.0
		var c: Color = colores[i % colores.size()]
		var m := _pieza(foco, c, Vector3(cos(a) * 4.0, 4.4 + 0.15 * sin(a * 6.0), sin(a) * 3.2))
		var mat: StandardMaterial3D = m.material_override
		mat.emission_enabled = true
		mat.emission = c
		mat.emission_energy_multiplier = 1.5
		luces_fiesta.append(m)


func _revolver() -> void:
	revolver = Node3D.new()
	revolver.position = Vector3(0, ALTO_MESA + 0.2, 0)
	add_child(revolver)
	var rojo := Color("ff3b3b")
	var azul := Color("2b8cff")
	var caja := BoxMesh.new()
	caja.size = Vector3(0.12, 0.16, 0.5)
	var cuerpo := MeshInstance3D.new()
	cuerpo.mesh = caja
	cuerpo.material_override = Personaje._mat(azul, 0.3)
	cuerpo.position = Vector3(0, 0, 0.1)
	revolver.add_child(cuerpo)
	var cano := CylinderMesh.new()
	cano.top_radius = 0.035
	cano.bottom_radius = 0.035
	cano.height = 0.45
	var c := MeshInstance3D.new()
	c.mesh = cano
	c.material_override = Personaje._mat(Color("dddddd"), 0.3)
	c.rotation_degrees.x = 90
	c.position = Vector3(0, 0.04, -0.35)
	revolver.add_child(c)
	var mango := BoxMesh.new()
	mango.size = Vector3(0.1, 0.25, 0.1)
	var m := MeshInstance3D.new()
	m.mesh = mango
	m.material_override = Personaje._mat(rojo, 0.3)
	m.position = Vector3(0, -0.15, 0.3)
	m.rotation_degrees.x = -15
	revolver.add_child(m)
	# Cilindro del tambor, con 6 camaras visibles.
	cilindro = Node3D.new()
	cilindro.position = Vector3(0, 0, 0.0)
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
	# Banderita "BANG!" que sale del canon (oculta hasta el disparo).
	bandera = Node3D.new()
	bandera.position = Vector3(0, 0.04, -0.58)
	bandera.scale = Vector3.ZERO
	revolver.add_child(bandera)
	var tela := BoxMesh.new()
	tela.size = Vector3(0.7, 0.4, 0.02)
	var tl := MeshInstance3D.new()
	tl.mesh = tela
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
	var dir := Vector3(p.position.x, 0, p.position.z)
	var ang := atan2(-dir.x, -dir.z)    # el canon apunta a -z local
	var t := create_tween()
	t.tween_property(revolver, "rotation:y", ang, duracion).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _process(dt: float) -> void:
	_t += dt
	for i in range(globos.size()):
		(globos[i] as Node3D).position.y += sin(_t * 1.5 + i) * 0.002
	for i in range(luces_fiesta.size()):
		var mat: StandardMaterial3D = (luces_fiesta[i] as MeshInstance3D).material_override
		mat.emission_energy_multiplier = 1.2 + 0.8 * sin(_t * 3.0 + i)
