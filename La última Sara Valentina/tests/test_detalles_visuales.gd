extends SceneTree
## Detalles visuales comprobables sin pantalla:
##  1. Tras cualquier secuencia de animaciones, la cara queda completa (boca, sin dientes,
##     ojos abiertos, cabeza en su pose) en los 6 personajes.
##  2. Ningun personaje tiene tote bag al lado del butaco.
##  3. Las cartas reveladas quedan de frente a la camara sin cambiar de posicion.
##  4. Las cartas jugadas se acumulan (poner_cartas recibe el total).
##  5. La bandera BANG es un palito horizontal con la banderola, y no hay foco sobre la victima.
##   godot --headless --path . --script res://tests/test_detalles_visuales.gd
var fallos := 0
var checks := 0

func _chk(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fallos += 1
		print("FALLO: ", msg)

func _meshes(n: Node, out: Array) -> void:
	if n is MeshInstance3D:
		out.append(n)
	for h in n.get_children():
		_meshes(h, out)

func _cara_ok(p: Personaje, etiqueta: String, aabb_boca: AABB) -> void:
	_chk(p.boca.visible, etiqueta + ": la boca no se ve")
	_chk(p.boca.mesh != null, etiqueta + ": la boca no tiene malla")
	var a: AABB = p.boca.mesh.get_aabb()
	_chk(absf(a.size.x - aabb_boca.size.x) < 0.001 and absf(a.size.y - aabb_boca.size.y) < 0.001, etiqueta + ": la boca cambio de forma (%s vs %s)" % [a.size, aabb_boca.size])
	_chk(p.dientes == null, etiqueta + ": quedaron dientes")
	for pa in p.parpados:
		_chk(not pa.visible, etiqueta + ": linea de ojo cerrado a la vista")
		for o in pa.get_meta("ojo"):
			_chk((o as Node3D).visible, etiqueta + ": ojo escondido")
	_chk(p.cabeza.rotation_degrees.is_equal_approx(p._cab_base), etiqueta + ": cabeza girada")

func _init() -> void:
	var sala := Sala.new()
	root.add_child(sala)
	sala.construir(6, Personaje.ORDEN_ALTERNADO)
	await process_frame
	# 1. caras
	for i in range(6):
		var p: Personaje = sala.personajes[i]
		var forma: AABB = p.boca.mesh.get_aabb()
		var nom := "personaje %d (diseno %d)" % [i, p.diseno]
		p.susto();   await create_timer(0.1).timeout          # a medias, se interrumpe
		p.alivio();  await create_timer(0.1).timeout
		p.cerrar_ojos(true)
		p.susto();   await create_timer(0.2).timeout
		p.parpadear(); p.feliz()
		p.cerrar_ojos(false)
		p.normal()
		await create_timer(0.5).timeout                       # que terminen los tweens sueltos
		_cara_ok(p, nom + " tras la secuencia", forma)
		p.susto(); await create_timer(0.7).timeout
		p.normal()
		await create_timer(0.3).timeout
		_cara_ok(p, nom + " tras un susto completo", forma)
		p.alivio(); await create_timer(1.0).timeout
		p.normal()
		_cara_ok(p, nom + " tras un alivio completo", forma)
	# 1b. al cerrar los ojos se esconde el ojo y aparece la linea; al abrir, al reves
	for i in range(6):
		var p2: Personaje = sala.personajes[i]
		p2.cerrar_ojos(true)
		for pa in p2.parpados:
			_chk(pa.visible, "personaje %d: no aparece la linea al cerrar" % i)
			for o in pa.get_meta("ojo"):
				_chk(not (o as Node3D).visible, "personaje %d: el ojo sigue visible al cerrar" % i)
		p2.cerrar_ojos(false)
	# 2. sin tote bags
	var l: Array = []
	_meshes(sala, l)
	for m in l:
		var mi := m as MeshInstance3D
		if mi.mesh is BoxMesh:
			var s: Vector3 = (mi.mesh as BoxMesh).size
			_chk(not (is_equal_approx(s.x, 0.3) and is_equal_approx(s.y, 0.34) and is_equal_approx(s.z, 0.1)), "aun hay un tote bag: " + str(mi.get_path()))
	# 3. cartas reveladas de frente a la camara, sin moverse
	for n in [3, 6]:
		for i in range(n):
			var s2 := Sala.new()
			root.add_child(s2)
			s2.construir(n, Personaje.ORDEN_ALTERNADO)
			await process_frame
			var cam := Vector3(0, 1.4, 3.0) if i != 0 else Vector3(0.5, 3.5, -2.0)
			s2.revelar_cartas(i, [0, 1, 2], ["REY", "REINA", "AS"], [true, false, true], cam)
			var base: Node3D = s2._cartas_suelo[i]
			var u := Vector3(Sala.pos_asiento(i, n).x, 0, Sala.pos_asiento(i, n).z).normalized()
			for k in range(base.get_child_count()):
				var c := base.get_child(k) as Node3D
				var al_frente := (c.global_transform.basis * Vector3(0, 0, 1)).normalized()
				var hacia := cam - c.global_position
				hacia.y = 0.0
				hacia = hacia.normalized()
				_chk(al_frente.dot(hacia) > 0.999, "n=%d asiento %d carta %d no mira a la camara (dot %.3f)" % [n, i, k, al_frente.dot(hacia)])
				_chk((c.global_transform.basis * Vector3(0, 1, 0)).normalized().dot(Vector3.UP) > 0.999, "carta %d no esta derecha" % k)
				var esperada := u * Sala.R_CARTAS + Vector3(0.62 * (k - 1), 1.0, 0.0).rotated(Vector3.UP, atan2(u.x, u.z))
				_chk(c.global_position.distance_to(esperada) < 0.001, "carta %d cambio de posicion" % k)
			s2.queue_free()
	# 4. acumulacion
	sala.poner_cartas(2, 1)
	await process_frame
	var cuenta := func(id: int) -> int:
		var c := 0
		for h in (sala._cartas_suelo[id] as Node3D).get_children():
			if not h.is_queued_for_deletion():
				c += 1
		return c
	_chk(cuenta.call(2) == 1, "1 carta")
	sala.poner_cartas(2, 3)
	await process_frame
	_chk(cuenta.call(2) == 3, "debia haber 3 (1 + 2), hay %d" % cuenta.call(2))
	sala.poner_cartas(2, 8)
	await process_frame
	_chk(cuenta.call(2) == 8, "debia haber 8")
	sala.quitar_todas_las_cartas()
	# 5. bandera y sin foco
	var arma: Pistola = sala.armas[0]
	_chk(arma.bandera.scale == Vector3.ZERO, "la bandera debe empezar escondida")
	_chk(arma.colgante != null, "falta la banderola colgante")
	var rotulos := 0
	for h in arma.colgante.get_children():
		if h is Label3D:
			rotulos += 1
			_chk((h as Label3D).text == "BANG!", "texto de la bandera")
			# el texto corre a lo largo del canon (eje z de la pistola), o sea horizontal de lado
			var lectura := ((h as Node3D).transform.basis * Vector3.RIGHT)
			_chk(absf(lectura.z) > 0.999, "el texto no va a lo largo del canon")
	_chk(rotulos == 2, "el cartel debe leerse por los dos lados")
	for h in sala.get_children():
		_chk(not (h is SpotLight3D and h != sala.lampara), "hay un foco extra sobre la victima")
	sala.apuntar_a_cabeza(2, 0, 0.05)
	await create_timer(0.3).timeout
	for h in sala.get_children():
		_chk(not (h is SpotLight3D and h != sala.lampara), "aparecio un foco al apuntar")
	print("checks=%d fallos=%d" % [checks, fallos])
	print("RESULTADO: ", "OK" if fallos == 0 else "CON FALLOS")
	quit()
