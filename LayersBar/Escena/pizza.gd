class_name Pizza
extends RefCounted
## La porcion de pizza (premio del juego), armada con formas basicas. Se usa en el
## centro de la mesa y en la mano del ganador.


static func _forma(padre: Node3D, mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	padre.add_child(mi)
	return mi


## Rebanada plana: la punta hacia -z, la corteza hacia +z, el lado de arriba hacia +y.
## `brillo` en [0,1] controla la emision (0 = mate).
static func rebanada(brillo: float = 0.08) -> Node3D:
	var raiz := Node3D.new()
	var queso := Personaje._mat(Color("efb02f"), 0.45)
	queso.emission_enabled = brillo > 0.0
	queso.emission = Color("f79a1c")
	queso.emission_energy_multiplier = brillo
	var tri := PrismMesh.new()
	tri.size = Vector3(0.5, 0.55, 0.035)
	_forma(raiz, tri, queso, Vector3.ZERO).rotation_degrees.x = -90
	_forma(raiz, Personaje.capsula(0.035, 0.5), Personaje._mat(Color("c98a3c"), 0.6), Vector3(0, 0.005, 0.27)).rotation_degrees.z = 90
	var peperoni := Personaje._mat(Color("b3261e"), 0.4)
	var cil := CylinderMesh.new()
	cil.top_radius = 0.052
	cil.bottom_radius = 0.052
	cil.height = 0.012
	for pos in [Vector3(0, 0.02, 0.12), Vector3(-0.09, 0.02, 0.02), Vector3(0.09, 0.02, 0.03), Vector3(0.0, 0.02, -0.1)]:
		_forma(raiz, cil, peperoni, pos)
	var aceituna := Personaje._mat(Color("1c2a18"), 0.5)
	for pos in [Vector3(-0.05, 0.022, 0.2), Vector3(0.07, 0.022, 0.16), Vector3(0.0, 0.022, -0.02)]:
		_forma(raiz, Personaje.esfera(0.018), aceituna, pos).scale = Vector3(1, 0.5, 1)
	return raiz
