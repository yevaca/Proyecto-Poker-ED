class_name GestorEstilos
extends RefCounted
## Catalogo de ESTILOS DE JUEGO de los bots, guardado en un DICCIONARIO.
##
##   estilos = { "agresivo": {agresividad, cautela, farol, azar, predefinido}, ... }
##
## Por que un diccionario: los estilos se buscan, crean, editan y borran POR
## NOMBRE mientras el juego corre, y el nombre debe ser unico. Un diccionario
## (tabla hash) da esas tres cosas en O(1) promedio: `nombre in estilos` valida
## la unicidad y `estilos[nombre]` entrega los parametros sin recorrer nada.
## Un arreglo obligaria a recorrerlo en cada consulta.
##
## Los parametros son MULTIPLICADORES que DecisionBot aplica sobre los pesos de
## cualquier arbol; por eso un mismo estilo sirve en las tres dificultades.
##
## Persistencia: solo se guardan en JSON (user://estilos.json) los estilos
## creados por el usuario. Los 3 predefinidos viven en el codigo, no se pueden
## editar ni borrar, y siempre se recrean al cargar (un JSON editado a mano no
## puede corromperlos).

const MAX_ESTILOS := 10
const MAX_LARGO_NOMBRE := 20
const RUTA_POR_DEFECTO := "user://estilos.json"

## Rangos validos de cada parametro: [minimo, maximo].
const RANGOS := {
	"agresividad": [0.2, 2.0],   # multiplica el peso de "subir"
	"cautela": [0.2, 2.0],       # multiplica el peso de "retirarse"
	"farol": [0.0, 1.0],         # empuje a subir con mano debil
	"azar": [0.0, 1.0],          # ruido extra sobre el de la dificultad
}

var estilos := {}


func _init() -> void:
	_cargar_predefinidos()


## Los valores se ajustaron con tests/demos/demo_equilibrio_estilos.gd (360
## partidas bot vs bot dificiles, 3 jugadores, todos los ordenes de asiento).
## Con los arboles actuales (el dificil decide por probabilidad de ganar) queda
## aprox. agresivo 29 %, conservador 43 %, faroleador 28 %: el estilo cauteloso
## rinde algo mas, pero los tres siguen siendo competitivos.
func _cargar_predefinidos() -> void:
	estilos["agresivo"] = _nuevo(1.15, 0.95, 0.3, 0.10, true)
	estilos["conservador"] = _nuevo(0.7, 1.0, 0.0, 0.05, true)
	estilos["faroleador"] = _nuevo(1.0, 1.0, 0.4, 0.05, true)


static func _nuevo(agresividad: float, cautela: float, farol: float, azar: float, predefinido: bool = false) -> Dictionary:
	return {
		"agresividad": agresividad, "cautela": cautela,
		"farol": farol, "azar": azar, "predefinido": predefinido,
	}


## Nombres de los estilos que vienen con el juego (no se editan).
static func nombres_predefinidos() -> Array:
	return ["agresivo", "conservador", "faroleador"]


# ---------------------------------------------------------------------------
#  Consultas
# ---------------------------------------------------------------------------

## Verdadero si hay un estilo con ese nombre. O(1) (diccionario).
func existe(nombre: String) -> bool:
	return nombre in estilos


## Cantidad de estilos guardados.
func cantidad() -> int:
	return estilos.size()


## Lista de los nombres de todos los estilos.
func nombres() -> Array:
	return estilos.keys()


## Copia de los parametros (para que quien la reciba no modifique el catalogo).
func obtener(nombre: String) -> Dictionary:
	if not (nombre in estilos):
		return {}
	return (estilos[nombre] as Dictionary).duplicate()


## Verdadero si el estilo es uno de los del juego.
func es_predefinido(nombre: String) -> bool:
	return nombre in estilos and bool(estilos[nombre]["predefinido"])


# ---------------------------------------------------------------------------
#  Validaciones. Devuelven "" si todo esta bien o el motivo del error.
# ---------------------------------------------------------------------------

## Devuelve un mensaje de error si el nombre no sirve, o vacio si esta bien.
func validar_nombre(nombre: String) -> String:
	var n := nombre.strip_edges()
	if n.is_empty():
		return "El nombre no puede estar vacío."
	if n.length() > MAX_LARGO_NOMBRE:
		return "El nombre no puede pasar de %d caracteres." % MAX_LARGO_NOMBRE
	if n in estilos:
		return "Ya existe un estilo llamado «%s»." % n
	# Tampoco se aceptan nombres que solo difieren en mayusculas.
	for otro in estilos:
		if String(otro).to_lower() == n.to_lower():
			return "Ya existe un estilo llamado «%s»." % otro
	return ""


## Devuelve un mensaje de error si algun parametro esta fuera de su rango.
static func validar_parametros(p: Dictionary) -> String:
	for clave in RANGOS:
		if not (clave in p):
			return "Falta el parámetro «%s»." % clave
		var v = p[clave]
		if typeof(v) != TYPE_FLOAT and typeof(v) != TYPE_INT:
			return "El parámetro «%s» debe ser un número." % clave
		var r: Array = RANGOS[clave]
		if float(v) < float(r[0]) or float(v) > float(r[1]):
			return "«%s» debe estar entre %s y %s." % [clave, str(r[0]), str(r[1])]
	return ""


# ---------------------------------------------------------------------------
#  Operaciones
# ---------------------------------------------------------------------------

## Agrega un estilo nuevo al diccionario. O(1).
func crear(nombre: String, p: Dictionary) -> String:
	if estilos.size() >= MAX_ESTILOS:
		return "Se alcanzó el máximo de %d estilos. Elimina alguno." % MAX_ESTILOS
	var e := validar_nombre(nombre)
	if e != "":
		return e
	e = validar_parametros(p)
	if e != "":
		return e
	estilos[nombre.strip_edges()] = _nuevo(float(p["agresividad"]), float(p["cautela"]),
			float(p["farol"]), float(p["azar"]))
	return ""


## Cambia los parametros de un estilo propio (y opcionalmente su nombre).
func editar(nombre: String, nuevo_nombre: String, p: Dictionary) -> String:
	if not (nombre in estilos):
		return "El estilo «%s» no existe." % nombre
	if es_predefinido(nombre):
		return "Los estilos predefinidos no se pueden editar. Usa «duplicar y editar»."
	var e := validar_parametros(p)
	if e != "":
		return e
	var destino := nuevo_nombre.strip_edges()
	if destino != nombre:
		# Se quita temporalmente para validar el nombre nuevo contra los demas.
		var guardado: Dictionary = estilos[nombre]
		estilos.erase(nombre)
		e = validar_nombre(destino)
		estilos[nombre] = guardado
		if e != "":
			return e
		estilos.erase(nombre)
	estilos[destino] = _nuevo(float(p["agresividad"]), float(p["cautela"]),
			float(p["farol"]), float(p["azar"]))
	return ""


## Copia un estilo (incluso un predefinido) con otro nombre; la copia es editable.
func duplicar(nombre: String, nombre_copia: String) -> String:
	if not (nombre in estilos):
		return "El estilo «%s» no existe." % nombre
	return crear(nombre_copia, estilos[nombre])


## Quita un estilo propio del diccionario. O(1).
func eliminar(nombre: String) -> String:
	if not (nombre in estilos):
		return "El estilo «%s» no existe." % nombre
	if es_predefinido(nombre):
		return "Los estilos predefinidos no se pueden eliminar."
	estilos.erase(nombre)
	return ""


## Nombre sugerido para una copia: "agresivo (copia)", "agresivo (copia 2)"...
func nombre_para_copia(base: String) -> String:
	var candidato := "%s (copia)" % base
	var k := 2
	while candidato in estilos:
		candidato = "%s (copia %d)" % [base, k]
		k += 1
	return candidato


# ---------------------------------------------------------------------------
#  Vista previa para el menu de creacion
# ---------------------------------------------------------------------------

## Probabilidades (x retirarse, y igualar, z subir) que tendria un bot con estos
## parametros ante una situacion de ejemplo: lo que mostrara el menu en vivo.
## Usa el arbol de la dificultad dada, igual que en una partida real.
static func vista_previa(p: Dictionary, nivel: int, fuerza: float, a_igualar: int) -> Vector3:
	var x := ContextoBot.new()
	x.fuerza = fuerza
	x.a_igualar = a_igualar
	x.bote = 100
	x.fichas = 1000
	x.etapa = 1
	x.subida_minima_total = a_igualar + 20
	x.apuesta_actual_mesa = a_igualar
	x.rivales_activos = 2
	x.calcular_derivados()
	var hoja := ArbolesDecision.construir(nivel).decidir_hoja(x)
	return DecisionBot.distribucion(hoja, x, nivel, p)


## Crea el bot de un estilo del catalogo (estilo neutro si el nombre no existe).
func crear_bot(nombre_estilo: String, nivel: int, semilla: int = -1) -> Bot:
	if nombre_estilo in estilos:
		return Bot.new(nivel, nombre_estilo, obtener(nombre_estilo), semilla)
	return Bot.new(nivel, "neutro", DecisionBot.ESTILO_NEUTRO, semilla)


# ---------------------------------------------------------------------------
#  Persistencia JSON
# ---------------------------------------------------------------------------

## Guarda solo los estilos del usuario. Devuelve true si se pudo escribir.
func guardar(ruta: String = RUTA_POR_DEFECTO) -> bool:
	var propios := {}
	for nombre in estilos:
		if not es_predefinido(nombre):
			var e: Dictionary = estilos[nombre]
			propios[nombre] = {
				"agresividad": e["agresividad"], "cautela": e["cautela"],
				"farol": e["farol"], "azar": e["azar"],
			}
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"version": 1, "estilos": propios}, "\t"))
	f.close()
	return true


## Carga los estilos del usuario desde JSON. Si el archivo no existe o esta
## dañado, se queda con los predefinidos. Las entradas invalidas se descartan.
## Devuelve cuantos estilos propios se cargaron.
func cargar(ruta: String = RUTA_POR_DEFECTO) -> int:
	estilos.clear()
	_cargar_predefinidos()
	if not FileAccess.file_exists(ruta):
		return 0
	var f := FileAccess.open(ruta, FileAccess.READ)
	if f == null:
		return 0
	var json := JSON.new()
	var error := json.parse(f.get_as_text()) # no imprime error si el JSON esta roto
	f.close()
	if error != OK:
		return 0
	var datos = json.data
	if typeof(datos) != TYPE_DICTIONARY or typeof(datos.get("estilos")) != TYPE_DICTIONARY:
		return 0
	var cargados := 0
	for nombre in (datos["estilos"] as Dictionary):
		var p = datos["estilos"][nombre]
		if typeof(p) == TYPE_DICTIONARY and crear(String(nombre), p) == "":
			cargados += 1
	return cargados
