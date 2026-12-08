class_name Celebracion
extends Node3D
## Pantalla final: el ultimo en pie, de pie y feliz, salta con la rebanada de pizza
## en la mano mientras cae confeti, giran rayos de luz y sale el cartel del ganador.
##   var c := Celebracion.new(); add_child(c); c.construir(diseno, "Nombre")

const N_CONFETI := 160

var ganador: Personaje
var camara: Camera3D
var _t := 0.0
var _rayos: Node3D
var _confeti: MultiMeshInstance3D
var _datos_confeti: Array = []      # por pieza: [x, z, velocidad, giro, fase]
var _cartel: Node3D
var _pizza: Node3D


func construir(diseno: int, nombre: String) -> void:
	_ambiente()
	_escenario()
	ganador = Personaje.new(diseno, true)
	ganador.rotation.y = 0.0
	add_child(ganador)
	ganador.feliz()
	_pizza_en_mano()
	_cartel_ganador(nombre)
	_confeti_nuevo()
	camara = Camera3D.new()
	camara.fov = 40
	add_child(camara)
	camara.look_at_from_position(Vector3(0, 1.9, -7.6), Vector3(0, 1.95, 0))
	camara.current = true
	_saltar()
	set_process(true)


func _ambiente() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("1b1030")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d8c8ff")
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-30, 160, 0)        # luz desde la camara hacia el ganador
	sol.light_energy = 0.9
	add_child(sol)
	var foco := SpotLight3D.new()
	foco.light_color = Color("fff0c0")
	foco.light_energy = 18.0
	foco.spot_range = 12.0
	foco.spot_angle = 30.0
	add_child(foco)
	foco.look_at_from_position(Vector3(0, 5.5, -2.5), Vector3(0, 1.0, 0), Vector3.UP)


## Tarima redonda y rayos de colores girando detras (estilo "ganador de concurso").
func _escenario() -> void:
	var tarima := CylinderMesh.new()
	tarima.top_radius = 1.5
	tarima.bottom_radius = 1.6
	tarima.height = 0.16
	var mi := MeshInstance3D.new()
	mi.mesh = tarima
	mi.material_override = Personaje._mat(Color("f0c53a"), 0.35)
	mi.position = Vector3(0, -0.08, 0)
	add_child(mi)
	_rayos = Node3D.new()
	_rayos.position = Vector3(0, 1.4, 3.0)
	add_child(_rayos)
	var cols := [Color("ff4f81"), Color("ffd23f"), Color("3ec6e0"), Color("7a5cff")]
	for k in range(16):
		var cuna := PrismMesh.new()
		cuna.size = Vector3(1.5, 9.0, 0.02)
		var m := MeshInstance3D.new()
		m.mesh = cuna
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cols[k % cols.size()]
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color.a = 0.55
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var pivote := Node3D.new()
		pivote.rotation_degrees.z = 360.0 * float(k) / 16.0
		_rayos.add_child(pivote)
		m.position = Vector3(0, 4.5, 0)
		m.rotation_degrees.z = 180.0                      # la punta hacia el centro
		pivote.add_child(m)


## La rebanada en la mano derecha, en alto, con la punta hacia arriba.
func _pizza_en_mano() -> void:
	var b: Node3D = ganador.brazos[1]
	_pizza = Pizza.rebanada(0.0)
	_pizza.scale = Vector3.ONE * 2.2
	var base := Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -PI / 2.0)     # punta en la direccion del brazo
	_pizza.transform = Transform3D(base, Personaje.MANO + Vector3(0, -0.42, -0.04))
	b.add_child(_pizza)


func _cartel_ganador(nombre: String) -> void:
	_cartel = Node3D.new()
	_cartel.position = Vector3(0, 4.0, 0.5)
	add_child(_cartel)
	var fuente: Font = load("res://fuentes/carteles/bangers.woff2")
	for d in [["¡GANÓ " + nombre.to_upper() + "!", 0.0, 0.5, Color("fff200"), 18.0], ["¡Se llevó la pizza!", -0.62, 0.22, Color("ffffff"), 10.0]]:
		var l := Label3D.new()
		l.text = d[0]
		l.font = fuente
		l.font_size = 128
		l.pixel_size = float(d[2]) / 100.0
		l.modulate = d[3]
		l.outline_size = int(d[4]) + 6
		l.outline_modulate = Color("2a1250")
		l.position = Vector3(0, d[1], 0)
		l.rotation_degrees.y = 180.0
		l.no_depth_test = false
		_cartel.add_child(l)


func _confeti_nuevo() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.05)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	mm.instance_count = N_CONFETI
	var cols := [Color("ff4f81"), Color("ffd23f"), Color("3ec6e0"), Color("7a5cff"), Color("5be37d"), Color("ffffff")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in range(N_CONFETI):
		mm.set_instance_color(i, cols[i % cols.size()])
		_datos_confeti.append([rng.randf_range(-3.0, 3.0), rng.randf_range(-3.5, 1.5), rng.randf_range(0.8, 1.9), rng.randf_range(2.0, 7.0), rng.randf_range(0.0, 8.0)])
	_confeti = MultiMeshInstance3D.new()
	_confeti.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_confeti.material_override = mat
	_confeti.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_confeti)


## Salta sin parar: se agacha, brinca con ambos brazos arriba y vuelve a caer.
func _saltar() -> void:
	var t := ganador.create_tween().set_loops()
	t.tween_property(ganador.silla, "position:y", -0.08, 0.14)                              # se agacha
	t.parallel().tween_property(ganador.silla, "scale", Vector3(1.04, 0.95, 1.04), 0.14)
	t.tween_property(ganador.silla, "position:y", 0.55, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(ganador.silla, "scale", Vector3(0.97, 1.05, 0.97), 0.3)
	t.tween_property(ganador.silla, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(ganador.silla, "scale", Vector3.ONE, 0.3)
	var brazos := ganador.create_tween().set_loops()           # los brazos suben en V y se agitan
	var der := Quaternion(Vector3.RIGHT, deg_to_rad(170)) * Quaternion(Vector3.BACK, deg_to_rad(42))
	var izq := Quaternion(Vector3.RIGHT, deg_to_rad(170)) * Quaternion(Vector3.BACK, deg_to_rad(-42))
	var der2 := Quaternion(Vector3.RIGHT, deg_to_rad(155)) * Quaternion(Vector3.BACK, deg_to_rad(28))
	var izq2 := Quaternion(Vector3.RIGHT, deg_to_rad(155)) * Quaternion(Vector3.BACK, deg_to_rad(-28))
	brazos.tween_property(ganador.brazos[1], "quaternion", der, 0.2)
	brazos.parallel().tween_property(ganador.brazos[0], "quaternion", izq, 0.2)
	brazos.tween_property(ganador.brazos[1], "quaternion", der2, 0.2)
	brazos.parallel().tween_property(ganador.brazos[0], "quaternion", izq2, 0.2)
	var giro := ganador.create_tween().set_loops()            # un guinio de cabeza de alegria
	giro.tween_property(ganador.cabeza, "rotation_degrees:z", 7.0, 0.35)
	giro.tween_property(ganador.cabeza, "rotation_degrees:z", -7.0, 0.35)


func _process(dt: float) -> void:
	_t += dt
	_rayos.rotation.z = _t * 0.35
	_cartel.position.y = 4.0 + sin(_t * 3.0) * 0.06
	_cartel.scale = Vector3.ONE * (1.0 + 0.03 * sin(_t * 5.0))
	var mm := _confeti.multimesh
	for i in range(N_CONFETI):
		var d: Array = _datos_confeti[i]
		var y := fposmod(5.5 - _t * float(d[2]) - float(d[4]), 5.6)
		var p := Vector3(float(d[0]) + sin(_t * 1.3 + float(d[4])) * 0.25, y, float(d[1]))
		var b := Basis.from_euler(Vector3(_t * float(d[3]), _t * float(d[3]) * 0.7, float(d[4])))
		mm.set_instance_transform(i, Transform3D(b, p))
