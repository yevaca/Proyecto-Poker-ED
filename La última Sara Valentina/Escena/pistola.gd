class_name Pistola
extends Node3D
## Revolver de aspecto REALISTA (acero pavonado, tambor con 6 camaras, martillo,
## guardamonte, cacha de madera) armado con formas basicas. Cada jugador tiene el
## suyo. Contrasta a proposito con los Mii. El disparo es inofensivo: del canon sale
## una banderita "¡BANG!" (sin sangre ni violencia).
##
## Eje del arma: el canon apunta hacia -Z y la empunadura cuelga hacia -Y.

var tambor: Node3D
var colgante: Node3D
var bandera: Node3D
var martillo: MeshInstance3D
static var _madera: StandardMaterial3D


static func _acero(c: Color, rough: float = 0.28) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.85
	m.roughness = rough
	return m


## Madera de la empunadura (veta con ruido estirado). Se crea una sola vez.
static func _mat_madera() -> StandardMaterial3D:
	if _madera == null:
		var tam := 128
		var img := Image.create(tam, tam, false, Image.FORMAT_RGB8)
		var n := FastNoiseLite.new()
		n.frequency = 0.02
		n.seed = 5
		for y in range(tam):
			for x in range(tam):
				var v := (n.get_noise_2d(x * 0.15, y) + 1.0) * 0.5
				img.set_pixel(x, y, Color("2a1509").lerp(Color("5e3b1f"), v))
		_madera = StandardMaterial3D.new()
		_madera.albedo_texture = ImageTexture.create_from_image(img)
		_madera.roughness = 0.55
	return _madera


func _pieza(mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, padre: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	(padre if padre else self).add_child(mi)
	return mi


func _cil(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 24
	return c


func _init() -> void:
	var acero := _acero(Color("454b55"))
	var brillo := _acero(Color("9aa1ad"), 0.16)
	var negro := _acero(Color("0b0b0d"), 0.7)
	# Canon con cinta superior, mira y varilla extractora.
	_pieza(_cil(0.02, 0.32), acero, Vector3(0, 0.0, -0.22), Vector3(90, 0, 0))
	_pieza(Personaje.caja(0.014, 0.01, 0.30), acero, Vector3(0, 0.025, -0.22))
	_pieza(Personaje.caja(0.01, 0.018, 0.012), acero, Vector3(0, 0.033, -0.36))
	_pieza(_cil(0.011, 0.2), acero, Vector3(0, -0.03, -0.2), Vector3(90, 0, 0))
	_pieza(_cil(0.0235, 0.012), brillo, Vector3(0, 0.0, -0.377), Vector3(90, 0, 0))   # boca del canon
	_pieza(_cil(0.012, 0.014), negro, Vector3(0, 0.0, -0.3785), Vector3(90, 0, 0))    # hueco
	# Armazon y cinta del tambor.
	_pieza(Personaje.caja(0.04, 0.075, 0.13), acero, Vector3(0, -0.005, 0.01))
	_pieza(Personaje.caja(0.036, 0.014, 0.15), acero, Vector3(0, 0.043, -0.02))
	# Tambor con 6 camaras (visibles por delante y por detras).
	tambor = Node3D.new()
	tambor.position = Vector3(0, 0.0, -0.035)
	add_child(tambor)
	_pieza(_cil(0.036, 0.075), brillo, Vector3.ZERO, Vector3(90, 0, 0), tambor)
	for i in range(6):
		var a := TAU * float(i) / 6.0
		var p := Vector3(cos(a) * 0.022, sin(a) * 0.022, 0)
		for dz in [-0.0375, 0.0375]:
			_pieza(_cil(0.0082, 0.004), negro, p + Vector3(0, 0, dz), Vector3(90, 0, 0), tambor)
		# estrias del tambor (rayitas oscuras entre camaras)
		var b := a + TAU / 12.0
		_pieza(Personaje.caja(0.006, 0.008, 0.06), acero, Vector3(cos(b) * 0.036, sin(b) * 0.036, 0), Vector3(0, 0, rad_to_deg(b)), tambor)
	# Martillo y gatillo.
	martillo = _pieza(Personaje.caja(0.012, 0.04, 0.016), acero, Vector3(0, 0.06, 0.085), Vector3(-25, 0, 0))
	_pieza(Personaje.caja(0.008, 0.03, 0.008), acero, Vector3(0, -0.055, 0.03), Vector3(15, 0, 0))
	# Guardamonte: aro fino.
	var aro := TorusMesh.new()
	aro.inner_radius = 0.026
	aro.outer_radius = 0.032
	aro.rings = 24
	aro.ring_segments = 8
	_pieza(aro, acero, Vector3(0, -0.062, 0.03), Vector3(0, 90, 0)).scale = Vector3(1, 1, 0.8)
	# Empunadura de madera, inclinada hacia atras, con tapa metalica.
	var cacha := _pieza(Personaje.caja(0.042, 0.14, 0.06), _mat_madera(), Vector3(0, -0.105, 0.095), Vector3(-18, 0, 0))
	_pieza(Personaje.caja(0.046, 0.012, 0.064), acero, Vector3(0, -0.175, 0.113), Vector3(-18, 0, 0))
	_pieza(Personaje.caja(0.034, 0.02, 0.05), acero, Vector3(0, -0.04, 0.08))
	cacha.name = "cacha"
	# Banderita del disparo, plegada dentro del canon hasta que "dispara": un palito corto que
	# sale del canon (con una bolita negra en la punta) y de el cuelga una banderola amarilla con
	# una explosion roja y "BANG!". Se lee en horizontal, mirando la pistola de lado.
	bandera = Node3D.new()
	bandera.position = Vector3(0, 0.0, -0.38)
	bandera.scale = Vector3.ZERO
	add_child(bandera)
	var palo := _pieza(_cil(0.005, 0.18), negro, Vector3(0, 0, -0.09), Vector3(90, 0, 0), bandera)
	var bolita := _pieza(Personaje.esfera(0.014), negro, Vector3(0, 0, -0.185), Vector3.ZERO, bandera)
	colgante = Node3D.new()                                   # cuelga del palo y se bambolea
	colgante.position = Vector3(0, -0.006, -0.095)
	bandera.add_child(colgante)
	var amarillo := Personaje._mat(Color("f2c200"), 0.5)
	amarillo.emission_enabled = true
	amarillo.emission = Color("f2c200")
	amarillo.emission_energy_multiplier = 0.35
	var rojo := Personaje._mat(Color("e0201b"), 0.45)
	rojo.emission_enabled = true
	rojo.emission = Color("e0201b")
	rojo.emission_energy_multiplier = 0.7
	rojo.cull_mode = BaseMaterial3D.CULL_DISABLED
	var tela := _pieza(Personaje.caja(0.004, 0.13, 0.17), amarillo, Vector3(0, -0.065, 0), Vector3.ZERO, colgante)
	for lado in [-1, 1]:
		var est := _pieza(_estrella(0.095, 0.058, 11, 0.0035 * lado), rojo, Vector3(0, -0.07, 0), Vector3.ZERO, colgante)
		est.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# El texto va de izquierda a derecha visto de lado: mira al +x o al -x segun el lado.
		var lb := Label3D.new()
		lb.text = "BANG!"
		lb.font = load("res://fuentes/carteles/bangers.woff2")
		lb.font_size = 64
		lb.pixel_size = 0.0014
		lb.modulate = Color("ffffff")
		lb.outline_modulate = Color("111111")
		lb.outline_size = 12
		lb.double_sided = false
		lb.position = Vector3(0.0062 * lado, -0.07, 0)
		lb.rotation_degrees.y = 90.0 * lado
		colgante.add_child(lb)
	palo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolita.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tela.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Estrella plana de `puntas` picos (la "explosion" del cartel), en el plano YZ, en x = `x`.
## Normal hacia +x si x > 0 y hacia -x si x < 0.
static func _estrella(r_ext: float, r_int: float, puntas: int, x: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := puntas * 2
	var nrm := Vector3(signf(x), 0, 0)
	for k in range(n):
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var r0 := r_ext if k % 2 == 0 else r_int
		var r1 := r_ext if (k + 1) % 2 == 0 else r_int
		var p0 := Vector3(x, r0 * sin(a0), -r0 * cos(a0))
		var p1 := Vector3(x, r1 * sin(a1), -r1 * cos(a1))
		for v in ([Vector3(x, 0, 0), p0, p1] if x > 0.0 else [Vector3(x, 0, 0), p1, p0]):
			st.set_normal(nrm)
			st.add_vertex(v)
	return st.commit()


## Gira el tambor una camara (suspenso del redoble).
func girar_tambor(camaras: int = 1, duracion: float = 0.12) -> Tween:
	var t := create_tween()
	t.tween_property(tambor, "rotation:z", tambor.rotation.z + TAU / 6.0 * camaras, duracion)
	return t


## El disparo (inofensivo): fogonazo y humo en la boca del canon, retroceso del arma y
## la banderita "¡BANG!" que sale por el canon con un rebote.
func mostrar_bandera() -> Tween:
	_fogonazo()
	var t := create_tween()
	t.tween_property(bandera, "scale", Vector3.ONE * 2.1, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(bandera, "scale", Vector3.ONE * 1.8, 0.1)
	var sw := create_tween()                              # la banderola se bambolea y se aquieta
	for g in [14.0, -10.0, 6.0, -3.0, 0.0]:
		sw.tween_property(colgante, "rotation_degrees:z", g, 0.16).set_trans(Tween.TRANS_SINE)
	return t


## Destello, luz y bocanadas de humo en la boca del canon, y un pequeno retroceso.
func _fogonazo() -> void:
	var boca := Node3D.new()
	boca.position = Vector3(0, 0, -0.39)
	add_child(boca)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1, 0.8, 0.3)
	m.emission_enabled = true
	m.emission = Color(1, 0.7, 0.2)
	m.emission_energy_multiplier = 6.0
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for k in range(3):                                           # estrella de 3 conos
		var cono := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.045
		cm.height = 0.22 - 0.05 * k
		cono.mesh = cm
		cono.material_override = m
		cono.rotation_degrees = Vector3(-90, 0, k * 60.0)
		cono.position = Vector3(0, 0, -cm.height / 2.0)
		cono.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		boca.add_child(cono)
	var luz := OmniLight3D.new()
	luz.light_color = Color(1, 0.75, 0.35)
	luz.light_energy = 6.0
	luz.omni_range = 4.0
	boca.add_child(luz)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(boca, "scale", Vector3.ONE * 1.6, 0.14)
	tw.tween_property(luz, "light_energy", 0.0, 0.18)
	tw.chain().tween_callback(func() -> void:
		for h in boca.get_children():
			if h is MeshInstance3D:
				h.queue_free())
	# humo: esferas grises que suben, crecen y se desvanecen
	var gris := StandardMaterial3D.new()
	gris.albedo_color = Color(0.85, 0.85, 0.88, 0.55)
	gris.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gris.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for k in range(5):
		var pu := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.035
		sm.height = 0.07
		pu.mesh = sm
		pu.material_override = gris.duplicate()
		pu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pu.position = Vector3(randf_range(-0.01, 0.01), 0, -0.03 * k)
		boca.add_child(pu)
		var tp := create_tween().set_parallel(true)
		tp.tween_property(pu, "position", pu.position + Vector3(randf_range(-0.05, 0.05), 0.2 + 0.05 * k, -0.15), 1.1)
		tp.tween_property(pu, "scale", Vector3.ONE * (2.5 + k * 0.4), 1.1)
		tp.tween_property(pu.material_override, "albedo_color:a", 0.0, 1.1)
	get_tree().create_timer(1.4).timeout.connect(boca.queue_free)
	# retroceso
	var base := rotation_degrees.x
	var tr := create_tween()
	tr.tween_property(self, "rotation_degrees:x", base + 14.0, 0.05)
	tr.tween_property(self, "rotation_degrees:x", base, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func ocultar_bandera() -> void:
	bandera.scale = Vector3.ZERO
	colgante.rotation_degrees = Vector3.ZERO


## Baja el martillo y lo suelta (el "clic" de la camara vacia).
func clic() -> Tween:
	var t := create_tween()
	t.tween_property(martillo, "rotation_degrees:x", -70.0, 0.15)
	t.tween_property(martillo, "rotation_degrees:x", 20.0, 0.05)
	t.tween_property(martillo, "rotation_degrees:x", -25.0, 0.25)
	return t
