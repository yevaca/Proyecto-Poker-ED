extends SceneTree
## Pruebas del catalogo de estilos (diccionario + JSON):
##   godot --headless --path . --script res://tests/test_estilos.gd

const RUTA := "user://test_estilos.json"

var fallos := 0
var pruebas := 0


func _init() -> void:
	test_predefinidos()
	test_crear_y_validaciones()
	test_maximo()
	test_editar_duplicar_eliminar()
	test_json()
	test_vista_previa_y_bot()
	if FileAccess.file_exists(RUTA):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(RUTA))
	print("")
	print("Pruebas: %d, fallos: %d" % [pruebas, fallos])
	quit(1 if fallos > 0 else 0)


func check(condicion: bool, mensaje: String) -> void:
	pruebas += 1
	if not condicion:
		fallos += 1
		print("FALLO: ", mensaje)


func params(a: float = 1.0, c: float = 1.0, f: float = 0.2, z: float = 0.1) -> Dictionary:
	return {"agresividad": a, "cautela": c, "farol": f, "azar": z}


func test_predefinidos() -> void:
	var g := GestorEstilos.new()
	check(g.cantidad() == 3, "hay 3 estilos predefinidos")
	for n in GestorEstilos.nombres_predefinidos():
		check(g.existe(n) and g.es_predefinido(n), "%s es predefinido" % n)
		check(GestorEstilos.validar_parametros(g.obtener(n)) == "", "%s tiene parametros validos" % n)
		check(g.eliminar(n) != "", "no se puede eliminar %s" % n)
		check(g.editar(n, n, params()) != "", "no se puede editar %s" % n)
	check(g.existe("agresivo") and not g.existe("inexistente"), "existe() usa el diccionario")
	# obtener devuelve copia
	var e := g.obtener("agresivo")
	e["agresividad"] = 0.2
	check(float(g.estilos["agresivo"]["agresividad"]) == 1.15, "obtener() no expone el catalogo")


func test_crear_y_validaciones() -> void:
	var g := GestorEstilos.new()
	check(g.crear("mio", params()) == "", "crear estilo valido")
	check(g.existe("mio") and not g.es_predefinido("mio"), "el creado no es predefinido")
	check(g.crear("mio", params()) != "", "nombre repetido rechazado")
	check(g.crear("MIO", params()) != "", "nombre repetido (mayusculas) rechazado")
	check(g.crear("   ", params()) != "", "nombre vacio rechazado")
	check(g.crear("x".repeat(21), params()) != "", "nombre muy largo rechazado")
	check(g.crear("fuera", params(5.0)) != "", "agresividad fuera de rango rechazada")
	check(g.crear("fuera2", params(1.0, 0.0)) != "", "cautela fuera de rango rechazada")
	check(g.crear("fuera3", params(1.0, 1.0, 2.0)) != "", "farol fuera de rango rechazado")
	check(g.crear("falta", {"agresividad": 1.0}) != "", "faltan parametros")
	check(g.crear("texto", {"agresividad": "a", "cautela": 1, "farol": 0, "azar": 0}) != "", "tipo invalido rechazado")
	check(g.cantidad() == 4, "solo se agrego el valido")
	check(g.crear("  espacios  ", params()) == "" and g.existe("espacios"), "se recortan los espacios del nombre")


func test_maximo() -> void:
	var g := GestorEstilos.new()
	for i in range(GestorEstilos.MAX_ESTILOS - 3):
		check(g.crear("e%d" % i, params()) == "", "crear hasta el maximo")
	check(g.cantidad() == GestorEstilos.MAX_ESTILOS, "se llego a 10")
	check(g.crear("uno_mas", params()) != "", "el estilo 11 se rechaza")
	check(g.duplicar("agresivo", "copia") != "", "duplicar tambien respeta el maximo")
	check(g.eliminar("e0") == "", "eliminar libera un cupo")
	check(g.crear("uno_mas", params()) == "", "ahora si se puede crear")


func test_editar_duplicar_eliminar() -> void:
	var g := GestorEstilos.new()
	var copia := g.nombre_para_copia("agresivo")
	check(copia == "agresivo (copia)", "nombre sugerido para la copia")
	check(g.duplicar("agresivo", copia) == "", "duplicar un predefinido")
	check(not g.es_predefinido(copia), "la copia es editable")
	check(float(g.obtener(copia)["agresividad"]) == 1.15, "la copia conserva los parametros")
	check(g.nombre_para_copia("agresivo") == "agresivo (copia 2)", "segunda copia numerada")
	check(g.editar(copia, "afinado", params(1.2, 0.8, 0.4, 0.05)) == "", "editar y renombrar")
	check(not g.existe(copia) and g.existe("afinado"), "el nombre viejo desaparece")
	check(float(g.obtener("afinado")["agresividad"]) == 1.2, "parametros actualizados")
	check(g.editar("afinado", "agresivo", params()) != "", "no se puede renombrar a un nombre en uso")
	check(g.existe("afinado"), "tras el error el estilo sigue ahi")
	check(g.editar("afinado", "afinado", params(0.5)) == "", "editar sin cambiar el nombre")
	check(g.editar("nada", "x", params()) != "", "editar inexistente")
	check(g.eliminar("afinado") == "" and not g.existe("afinado"), "eliminar propio")
	check(g.eliminar("afinado") != "", "eliminar dos veces falla")


func test_json() -> void:
	var g := GestorEstilos.new()
	g.crear("uno", params(1.3, 0.9, 0.5, 0.2))
	g.crear("dos", params(0.7, 1.4, 0.1, 0.0))
	check(g.guardar(RUTA), "guardar JSON")
	var h := GestorEstilos.new()
	check(h.cargar(RUTA) == 2, "cargar 2 estilos propios")
	check(h.cantidad() == 5, "3 predefinidos + 2 propios")
	check(is_equal_approx(float(h.obtener("uno")["agresividad"]), 1.3), "valores intactos tras guardar/cargar")
	check(h.es_predefinido("agresivo") and not h.es_predefinido("uno"), "predefinidos siguen protegidos")
	# JSON adulterado: no puede pisar un predefinido ni meter valores fuera de rango.
	var f := FileAccess.open(RUTA, FileAccess.WRITE)
	f.store_string('{"version":1,"estilos":{"agresivo":{"agresividad":0.2,"cautela":0.2,"farol":0,"azar":0},"malo":{"agresividad":99,"cautela":1,"farol":0,"azar":0},"bueno":{"agresividad":1,"cautela":1,"farol":0.1,"azar":0.1}}}')
	f.close()
	var k := GestorEstilos.new()
	check(k.cargar(RUTA) == 1, "solo se acepta el estilo valido")
	check(float(k.obtener("agresivo")["agresividad"]) == 1.15, "el JSON no modifica los predefinidos")
	check(not k.existe("malo") and k.existe("bueno"), "se descartan entradas invalidas")
	# Archivo roto o inexistente.
	f = FileAccess.open(RUTA, FileAccess.WRITE)
	f.store_string("esto no es json {{{")
	f.close()
	check(GestorEstilos.new().cargar(RUTA) == 0, "JSON roto = solo predefinidos")
	check(GestorEstilos.new().cargar("user://no_existe_xyz.json") == 0, "archivo inexistente")


func test_vista_previa_y_bot() -> void:
	var g := GestorEstilos.new()
	var nivel := Dificultad.Nivel.INTERMEDIO
	var pa := GestorEstilos.vista_previa(g.obtener("agresivo"), nivel, 0.45, 40)
	var pc := GestorEstilos.vista_previa(g.obtener("conservador"), nivel, 0.45, 40)
	check(absf(pa.x + pa.y + pa.z - 1.0) < 0.0001, "la vista previa suma 1")
	check(pa.z > pc.z and pa.x < pc.x, "la vista previa refleja el estilo")
	var b := g.crear_bot("faroleador", Dificultad.Nivel.DIFICIL, 5)
	check(b.nombre_estilo == "faroleador" and float(b.estilo["farol"]) == 0.4, "crear_bot usa el estilo")
	check(g.crear_bot("no_existe", Dificultad.Nivel.FACIL).nombre_estilo == "neutro", "estilo desconocido = neutro")
