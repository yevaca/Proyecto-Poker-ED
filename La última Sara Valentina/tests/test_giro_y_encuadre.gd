extends SceneTree
## Pruebas del plano del disparo y del giro del tirador, con 2 a 6 jugadores y TODAS las
## combinaciones tirador/victima:
##  - el cuerpo del tirador queda de frente a su victima (no solo la pistola);
##  - la camara del plano lateral no queda dentro de otro jugador ni con la cabeza de otro
##    cruzando la linea de vision hacia los dos protagonistas.
##   godot --headless --path . --script res://tests/test_giro_y_encuadre.gd

const MIN_CAMARA_A_CUERPO := 1.0     # m: la camara no se acerca a otro jugador
const MIN_LINEA_DE_VISION := 0.6     # m: ninguna cabeza (radio ~0.36) cruza ni roza la linea de vision

var fallos := 0
var pruebas := 0


func _init() -> void:
	Config.ruta_perfiles = "user://perfiles_prueba.json"
	for n in [2, 3, 4, 5, 6]:
		await _probar(n)
	print("")
	print("Pruebas: %d, fallos: %d" % [pruebas, fallos])
	quit(1 if fallos > 0 else 0)


func check(c: bool, m: String) -> void:
	pruebas += 1
	if not c:
		fallos += 1
		print("FALLO: ", m)


func _probar(n: int) -> void:
	Config.humanos = [{"nombre": "H", "personaje": 0}]
	Config.bots = []
	for i in range(n - 1):
		Config.bots.append({"nombre": "B%d" % i, "nivel": 1, "estilo": "", "personaje": i + 1})
	# La escena va dentro de un SubViewport 16:9 (el encuadre depende de la proporcion de la ventana).
	var sv := SubViewport.new()
	sv.size = Vector2i(1280, 720)
	root.add_child(sv)
	var e: Node = load("res://UI/partida.tscn").instantiate()
	sv.add_child(e)
	await create_timer(0.3).timeout
	for t in range(n):
		for v in range(n):
			if t == v:
				continue
			# --- giro del cuerpo ---
			var pt: Personaje = e.sala.personajes[t]
			var cabeza_v: Vector3 = (e.sala.personajes[v] as Node3D).position + Vector3(0, 1.75, 0)
			pt.girar_hacia(cabeza_v, 0.05)
			await create_timer(0.12).timeout
			var frente: Vector3 = -pt.silla.global_basis.z
			frente.y = 0.0
			var hacia: Vector3 = cabeza_v - pt.global_position
			hacia.y = 0.0
			check(frente.normalized().dot(hacia.normalized()) > 0.99, "n=%d: el tirador %d queda de frente a %d" % [n, t, v])
			pt.girar_al_frente(0.05)
			await create_timer(0.12).timeout
			check(absf(pt.silla.rotation.y) < 0.01, "n=%d: el tirador %d vuelve a mirar al centro" % [n, t])
			# --- encuadre ---
			e._camara_lateral(t, v, 0.01)
			var m := _despeje(e, e._pos_lateral, e._mira_lateral, t, v)
			check(m[0] >= MIN_CAMARA_A_CUERPO, "n=%d (%d->%d): la camara queda a %.2f m de otro jugador" % [n, t, v, m[0]])
			check(m[1] >= MIN_LINEA_DE_VISION, "n=%d (%d->%d): una cabeza queda a %.2f m de la linea de vision" % [n, t, v, m[1]])
	sv.queue_free()
	await process_frame


## [distancia minima camara-otro jugador, distancia minima de otras cabezas/torsos a las lineas de vision]
func _despeje(e: Node, cam: Vector3, mira: Vector3, t: int, v: int) -> Array:
	var a: Vector3 = (e.sala.personajes[t] as Node3D).position
	var b: Vector3 = (e.sala.personajes[v] as Node3D).position
	var objetivos := [a + Vector3(0, 1.75, 0), b + Vector3(0, 1.75, 0), mira]
	var cam_min := 99.0
	var vis_min := 99.0
	for j in e.partida.jugadores:
		if j.id == t or j.id == v:
			continue
		var q: Vector3 = (e.sala.personajes[j.id] as Node3D).position
		cam_min = minf(cam_min, Vector2(cam.x - q.x, cam.z - q.z).length())
		for h in [q + Vector3(0, 1.75, 0), q + Vector3(0, 1.1, 0)]:
			for o in objetivos:
				vis_min = minf(vis_min, _dist_a_segmento(h, cam, o))
	return [cam_min, vis_min]


func _dist_a_segmento(p: Vector3, s0: Vector3, s1: Vector3) -> float:
	var v := s1 - s0
	var l2 := v.length_squared()
	var t := clampf((p - s0).dot(v) / l2, 0.0, 1.0)
	return p.distance_to(s0 + v * t)
