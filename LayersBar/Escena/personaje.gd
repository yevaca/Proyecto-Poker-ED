class_name Personaje
extends Node3D
## Personaje estilo "Mii" armado solo con formas basicas (esferas, capsulas,
## cajas): cuerpo, cabeza, ojos, boca, pelo y brazos. Cuatro disenos propios
## (colores y peinados distintos). Se sienta en una silla y mira al centro.
##
## Animaciones (con Tween): susto, alivio, caida de la silla y festejo.

const DISENOS := [
	{"piel": Color("ffd2a8"), "ropa": Color("ff5a7a"), "pelo": Color("3b2416"), "peinado": 0},
	{"piel": Color("e8b08a"), "ropa": Color("3fb4ff"), "pelo": Color("f2c230"), "peinado": 1},
	{"piel": Color("ffe0c4"), "ropa": Color("7ed957"), "pelo": Color("d6336c"), "peinado": 2},
	{"piel": Color("b9785a"), "ropa": Color("ffa630"), "pelo": Color("1c1c24"), "peinado": 3},
	{"piel": Color("f7c9a0"), "ropa": Color("a06bff"), "pelo": Color("8a4b1f"), "peinado": 0},
]

var diseno := 0
var cuerpo: Node3D          # todo lo que se inclina al caer
var cabeza: Node3D
var boca: MeshInstance3D
var parpados: Array = []
var brazos: Array = []
var silla: Node3D
var _tween: Tween


func _init(p_diseno: int = 0) -> void:
	diseno = p_diseno % DISENOS.size()
	_construir()


static func _mat(c: Color, brillo: float = 0.55) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = brillo
	return m


func _malla(mesh: Mesh, c: Color, pos: Vector3, padre: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	mi.position = pos
	padre.add_child(mi)
	return mi


func _construir() -> void:
	var d: Dictionary = DISENOS[diseno]
	# --- silla ---
	silla = Node3D.new()
	add_child(silla)
	var madera := Color("8a5a3c")
	_malla(_caja(0.7, 0.08, 0.7), madera, Vector3(0, 0.45, 0), silla)
	_malla(_caja(0.7, 0.8, 0.08), madera, Vector3(0, 0.9, 0.31), silla)
	for dx in [-0.3, 0.3]:
		for dz in [-0.3, 0.3]:
			_malla(_caja(0.07, 0.45, 0.07), madera.darkened(0.2), Vector3(dx, 0.22, dz), silla)
	# --- cuerpo (pivote en la cadera, para inclinarlo al caer) ---
	cuerpo = Node3D.new()
	cuerpo.position = Vector3(0, 0.55, 0)
	silla.add_child(cuerpo)
	var torso := CapsuleMesh.new()
	torso.radius = 0.27
	torso.height = 0.85
	_malla(torso, d["ropa"], Vector3(0, 0.4, 0), cuerpo)
	for lado in [-1, 1]:   # brazos
		var b := Node3D.new()
		b.position = Vector3(0.32 * lado, 0.65, 0)
		cuerpo.add_child(b)
		var m := CapsuleMesh.new()
		m.radius = 0.09
		m.height = 0.55
		_malla(m, d["ropa"].darkened(0.1), Vector3(0, -0.2, -0.1), b)
		_malla(_esfera(0.1), d["piel"], Vector3(0, -0.5, -0.2), b)
		b.rotation_degrees.x = -50
		brazos.append(b)
	# --- cabeza ---
	cabeza = Node3D.new()
	cabeza.position = Vector3(0, 1.15, 0)
	cuerpo.add_child(cabeza)
	_malla(_esfera(0.34), d["piel"], Vector3.ZERO, cabeza)
	for lado in [-1, 1]:
		_malla(_esfera(0.075), Color.WHITE, Vector3(0.14 * lado, 0.05, -0.29), cabeza)
		_malla(_esfera(0.04), Color("1b1b1b"), Vector3(0.14 * lado, 0.05, -0.355), cabeza)
		var p := _malla(_esfera(0.082), d["piel"], Vector3(0.14 * lado, 0.05, -0.292), cabeza)
		p.scale = Vector3(1, 0.05, 1)    # parpado (abierto = aplastado)
		p.position.y = 0.13
		parpados.append(p)
		_malla(_esfera(0.05), Color("ff8fa3"), Vector3(0.22 * lado, -0.08, -0.25), cabeza).scale = Vector3(1, 0.6, 0.4)  # mejilla
	var bc := SphereMesh.new()
	bc.radius = 0.09
	bc.height = 0.18
	boca = _malla(bc, Color("8c1c2c"), Vector3(0, -0.14, -0.31), cabeza)
	boca.scale = Vector3(1.0, 0.35, 0.35)
	_peinado(d)


func _peinado(d: Dictionary) -> void:
	var c: Color = d["pelo"]
	match d["peinado"]:
		0:   # casquete
			var m := _malla(_esfera(0.36), c, Vector3(0, 0.08, 0.04), cabeza)
			m.scale = Vector3(1, 0.8, 1)
		1:   # copete
			_malla(_esfera(0.35), c, Vector3(0, 0.1, 0.05), cabeza).scale = Vector3(1, 0.7, 1)
			_malla(_esfera(0.16), c, Vector3(0, 0.36, -0.1), cabeza)
		2:   # dos colitas
			_malla(_esfera(0.35), c, Vector3(0, 0.1, 0.05), cabeza).scale = Vector3(1, 0.75, 1)
			for l in [-1, 1]:
				_malla(_esfera(0.14), c, Vector3(0.36 * l, 0.1, 0.1), cabeza)
		3:   # afro
			_malla(_esfera(0.46), c, Vector3(0, 0.15, 0.1), cabeza)


func _esfera(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	return s


func _caja(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b


func _nuevo_tween() -> Tween:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	return _tween


## Ojos y boca abiertos de susto, con temblor.
func susto() -> void:
	boca.scale = Vector3(0.8, 1.1, 0.5)
	var t := _nuevo_tween()
	for i in range(8):
		t.tween_property(cabeza, "rotation_degrees:z", 6.0 if i % 2 == 0 else -6.0, 0.04)
	t.tween_property(cabeza, "rotation_degrees:z", 0.0, 0.05)


## Suspiro de alivio (click sin bala): cabeza hacia abajo y sonrisa.
func alivio() -> void:
	boca.scale = Vector3(1.3, 0.3, 0.35)
	var t := _nuevo_tween()
	t.tween_property(cabeza, "rotation_degrees:x", 25.0, 0.3)
	t.tween_property(cabeza, "rotation_degrees:x", 0.0, 0.4)


func normal() -> void:
	boca.scale = Vector3(1.0, 0.35, 0.35)
	cabeza.rotation_degrees = Vector3.ZERO


## Se cae de espaldas de la silla (bang de bandera, nada de sangre).
func caer() -> void:
	var t := _nuevo_tween().set_parallel(true)
	t.tween_property(silla, "rotation_degrees:x", 100.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(silla, "position:y", -0.15, 0.7)
	t.tween_property(silla, "position:z", position.z * 0.0 + 0.5, 0.7)
	for b in brazos:
		t.tween_property(b, "rotation_degrees:x", -150.0, 0.4)


## Brinquito de alegria (gano o sobrevivio).
func festejar() -> void:
	var t := _nuevo_tween()
	for i in range(3):
		t.tween_property(cuerpo, "position:y", 0.8, 0.15)
		t.tween_property(cuerpo, "position:y", 0.55, 0.15)
	for b in brazos:
		b.rotation_degrees.x = -160.0


## Parpadeo.
func parpadear() -> void:
	var t := create_tween()
	for p in parpados:
		t.parallel().tween_property(p, "scale:y", 1.0, 0.06)
	for p in parpados:
		t.parallel().tween_property(p, "scale:y", 0.05, 0.08).set_delay(0.08)


## Resalta al jugador que tiene el turno (se asoma un poco).
func resaltar(si: bool) -> void:
	var t := create_tween()
	t.tween_property(cuerpo, "scale", Vector3.ONE * (1.08 if si else 1.0), 0.15)
