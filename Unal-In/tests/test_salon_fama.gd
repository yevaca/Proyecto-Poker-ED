extends SceneTree
## Pruebas del AVL, perfiles y Salon de la Fama:
##   godot --headless --path . --script res://tests/test_salon_fama.gd

const RUTA := "user://test_perfiles.json"

var fallos := 0
var pruebas := 0


func _init() -> void:
	_borrar()
	test_comparar()
	test_rotaciones()
	test_avl_aleatorio()
	test_puesto_y_top()
	test_perfiles()
	test_salon()
	_borrar()
	print("")
	print("Pruebas: %d, fallos: %d" % [pruebas, fallos])
	quit(1 if fallos > 0 else 0)


func _borrar() -> void:
	if FileAccess.file_exists(RUTA):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))


func check(condicion: bool, mensaje: String) -> void:
	pruebas += 1
	if not condicion:
		fallos += 1
		print("FALLO: ", mensaje)


func test_comparar() -> void:
	check(NodoAVL.comparar(5, 10, "a", 4, 1, "a") == 1, "mas victorias es mejor")
	check(NodoAVL.comparar(5, 8, "z", 5, 10, "a") == 1, "empate: menos partidas es mejor")
	check(NodoAVL.comparar(5, 10, "Ana", 5, 10, "Zoe") == 1, "empate total: A antes que Z")
	check(NodoAVL.comparar(5, 10, "ana", 5, 10, "ana") == 0, "misma clave")
	check(NodoAVL.comparar(5, 10, "ana", 5, 10, "Ana") != 0, "mayusculas distintas no son la misma clave")


func test_rotaciones() -> void:
	# RR: 3 claves crecientes
	var a := ArbolAVL.new()
	for i in [1, 2, 3]:
		a.insertar(i, 1, "x")
	check(a.altura() == 2 and a.raiz.victorias == 2 and a.rotaciones == 1, "RR: rotacion simple izquierda")
	# LL: decrecientes
	a = ArbolAVL.new()
	for i in [3, 2, 1]:
		a.insertar(i, 1, "x")
	check(a.altura() == 2 and a.raiz.victorias == 2 and a.rotaciones == 1, "LL: rotacion simple derecha")
	# LR
	a = ArbolAVL.new()
	for i in [3, 1, 2]:
		a.insertar(i, 1, "x")
	check(a.altura() == 2 and a.raiz.victorias == 2 and a.rotaciones == 2, "LR: rotacion doble")
	# RL
	a = ArbolAVL.new()
	for i in [1, 3, 2]:
		a.insertar(i, 1, "x")
	check(a.altura() == 2 and a.raiz.victorias == 2 and a.rotaciones == 2, "RL: rotacion doble")
	check(a.es_valido(), "arbol valido tras rotaciones")
	check(not a.insertar(2, 1, "x"), "clave repetida no se inserta")


func test_avl_aleatorio() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var a := ArbolAVL.new()
	var claves := {}
	for i in range(500):
		var v := rng.randi_range(0, 40)
		var p := rng.randi_range(v, v + 30)
		var n := "j%d" % rng.randi_range(0, 60)
		var k := "%d|%d|%s" % [v, p, n]
		var nuevo := not claves.has(k)
		check(a.insertar(v, p, n) == nuevo, "insertar informa si es nuevo")
		claves[k] = [v, p, n]
	check(a.es_valido() and a.tamano() == claves.size(), "AVL valido tras 500 inserciones")
	check(a.altura() <= int(1.45 * log(float(a.tamano()) + 2.0) / log(2.0)) + 1, "altura logaritmica (%d con %d nodos)" % [a.altura(), a.tamano()])
	var lista := claves.values()
	for i in range(lista.size()):
		var k = lista[i]
		if i % 2 == 0:
			check(a.eliminar(k[0], k[1], k[2]), "eliminar existente")
			check(a.buscar(k[0], k[1], k[2]) == null, "ya no se encuentra")
		if i % 20 == 0:
			check(a.es_valido(), "AVL valido durante los borrados")
	check(a.es_valido() and a.tamano() == claves.size() - (lista.size() + 1) / 2, "tamano correcto tras borrar la mitad")
	check(not a.eliminar(-1, 0, "nadie"), "eliminar inexistente")
	for k in lista:
		a.eliminar(k[0], k[1], k[2])
	check(a.esta_vacio() and a.altura() == 0, "queda vacio")


func test_puesto_y_top() -> void:
	var a := ArbolAVL.new()
	var datos := [[5, 10, "ana"], [5, 8, "bea"], [7, 20, "carla"], [5, 8, "abel"], [1, 1, "dani"], [9, 9, "eva"], [0, 3, "fer"]]
	for d in datos:
		a.insertar(d[0], d[1], d[2])
	# Orden esperado: eva(9), carla(7), abel(5,8), bea(5,8), ana(5,10), dani(1), fer(0)
	var esperado := ["eva", "carla", "abel", "bea", "ana", "dani", "fer"]
	var t := a.top(10)
	var nombres: Array = []
	for e in t:
		nombres.append(e["nombre"])
	check(nombres == esperado, "top ordenado (victorias, menos partidas, nombre): %s" % str(nombres))
	check(a.top(3).size() == 3 and a.top(3)[2]["nombre"] == "abel", "top 3")
	check(a.top(3)[0]["puesto"] == 1, "el puesto empieza en 1")
	for i in range(esperado.size()):
		var d: Array = []
		for x in datos:
			if x[2] == esperado[i]:
				d = x
		check(a.puesto(d[0], d[1], d[2]) == i + 1, "puesto de %s = %d" % [esperado[i], i + 1])
	check(a.puesto(3, 3, "nadie") == -1, "puesto de quien no esta = -1")
	# Puesto coincide con la posicion en un arbol grande
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var g := ArbolAVL.new()
	for i in range(300):
		g.insertar(rng.randi_range(0, 50), rng.randi_range(50, 80), "n%d" % i)
	var todos := g.top(1000)
	var ok := true
	for e in todos:
		if g.puesto(e["victorias"], e["partidas"], e["nombre"]) != e["puesto"]:
			ok = false
	check(ok and todos.size() == 300, "puesto() concuerda con el recorrido completo")


func test_perfiles() -> void:
	var p := Perfiles.new()
	check(p.registrar("ana", "1234") == "", "registrar")
	check(p.registrar("ANA", "1234") != "", "usuario repetido (mayusculas)")
	check(p.registrar("ab", "1234") != "", "usuario muy corto")
	check(p.registrar("luis", "12") != "", "contraseña muy corta")
	check(p.autenticar("ana", "1234") and not p.autenticar("ana", "4321"), "autenticar")
	check(not p.autenticar("nadie", "1234"), "usuario inexistente no entra")
	var guardado: Dictionary = p.perfiles["ana"]
	check(not ("clave" in guardado) and String(guardado["hash"]) != "1234" and String(guardado["sal"]) != "", "no se guarda la contraseña en claro")
	p.registrar("beto", "1234")
	check(String(p.perfiles["beto"]["hash"]) != String(p.perfiles["ana"]["hash"]), "misma clave, distinto hash (por la sal)")
	var antes := p.sumar_partida("ana", true)
	check(antes["partidas"] == 0 and p.obtener("ana")["victorias"] == 1, "sumar victoria devuelve datos anteriores")
	p.sumar_partida("ana", false)
	check(p.obtener("ana")["partidas"] == 2 and p.obtener("ana")["victorias"] == 1, "abandono/derrota suma partida")
	check(p.guardar(RUTA), "guardar")
	var q := Perfiles.new()
	check(q.cargar(RUTA) == 2 and q.autenticar("ana", "1234"), "cargar conserva credenciales")
	check(q.obtener("ana")["partidas"] == 2, "cargar conserva estadisticas")
	var f := FileAccess.open(RUTA, FileAccess.WRITE)
	f.store_string('{"perfiles":{"x":{"partidas":1,"victorias":5,"sal":"a","hash":"b"},"y":{"partidas":2,"victorias":1,"sal":"a","hash":"b"},"z":3}}')
	f.close()
	var r := Perfiles.new()
	check(r.cargar(RUTA) == 1 and r.existe("y"), "se descartan perfiles inconsistentes")
	_borrar()


func test_salon() -> void:
	var s := SalonFama.new(RUTA)
	check(s.top().is_empty() and s.puesto("ana") == -1, "salon vacio")
	for n in ["ana", "beto", "carla", "dani"]:
		s.perfiles.registrar(n, "clave1")
	check(s.puesto("ana") == -1, "sin partidas no aparece")
	s.registrar_resultado("ana", true)    # ana 1/1
	s.registrar_resultado("beto", false)  # beto 0/1
	s.registrar_resultado("carla", true)  # carla 1/1
	s.registrar_resultado("carla", true)  # carla 2/2
	check(s.puesto("carla") == 1 and s.puesto("ana") == 2 and s.puesto("beto") == 3, "puestos tras varias partidas")
	check(s.arbol.tamano() == 3, "un nodo por jugador (el viejo se elimina)")
	s.registrar_resultado("beto", false)  # abandono: 0/2
	check(s.arbol.tamano() == 3 and s.puesto("beto") == 3, "abandonar cuenta como partida sin victoria")
	s.registrar_resultado("ana", false)   # ana 1/2
	check(s.puesto("carla") == 1 and s.puesto("ana") == 2, "ana 1/2 sigue detras de carla 2/2")
	s.registrar_resultado("dani", true)   # dani 1/1: mejor que ana 1/2 por menos partidas
	check(s.puesto("dani") == 2 and s.puesto("ana") == 3, "empate en victorias: menos partidas gana")
	check(s.arbol.es_valido(), "AVL valido")
	# Reconstruccion desde el archivo
	var t := SalonFama.new(RUTA)
	check(t.arbol.tamano() == 4 and t.puesto("carla") == 1 and t.puesto("dani") == 2 and t.puesto("beto") == 4, "el arbol se reconstruye desde el JSON")
	check(t.top(2).size() == 2 and t.top(2)[0]["nombre"] == "carla", "top 2 tras reconstruir")
	check(t.perfiles.autenticar("ana", "clave1"), "credenciales persisten")
	# Reconstruir con muchos perfiles ya ordenados no degenera
	var g := SalonFama.new("user://test_perfiles_grande.json")
	for i in range(64):
		g.perfiles.perfiles["u%02d" % i] = {"partidas": 10, "victorias": i % 11, "sal": "s", "hash": "h"}
	g.reconstruir()
	check(g.arbol.tamano() == 64 and g.arbol.altura() <= 8 and g.arbol.es_valido(), "reconstruccion balanceada (altura %d)" % g.arbol.altura())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_perfiles_grande.json"))
