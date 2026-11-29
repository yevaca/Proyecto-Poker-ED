class_name Perfiles
extends RefCounted
## Perfiles de los jugadores del modo clasificatorio, en un DICCIONARIO:
##
##   perfiles = { "ana": {partidas, victorias, sal, hash}, ... }
##
## Por que un diccionario: cada vez que termina una partida hay que encontrar
## los datos VIEJOS del jugador (para borrar su nodo del AVL con su clave
## anterior) y el inicio de sesion tambien busca por nombre. Con el diccionario
## ambas cosas son O(1); sin el habria que recorrer el AVL (que esta ordenado
## por victorias, no por nombre).
##
## Contrasenas: NUNCA se guardan en texto. Se guarda una SAL aleatoria y el
## hash SHA-256 iterado de (sal + contrasena). Evita que otro jugador entre
## con un nombre ajeno y pierda a proposito. Ojo: el archivo es local y
## editable, asi que protege contra suplantacion dentro del juego, no contra
## alguien que modifique el archivo a mano.

const RUTA_POR_DEFECTO := "user://perfiles.json"
const MIN_NOMBRE := 3
const MAX_NOMBRE := 16
const MIN_CLAVE := 4
const ITERACIONES := 2000

var perfiles := {}


## Verdadero si el usuario existe. O(1) (diccionario).
func existe(nombre: String) -> bool:
	return nombre in perfiles


## Cantidad de usuarios registrados.
func cantidad() -> int:
	return perfiles.size()


## Datos de juego {partidas, victorias} o {} si no existe.
func obtener(nombre: String) -> Dictionary:
	if not (nombre in perfiles):
		return {}
	var p: Dictionary = perfiles[nombre]
	return {"partidas": p["partidas"], "victorias": p["victorias"]}


## Mensaje de error si el nombre de usuario no es valido, o vacio si esta bien.
func validar_nombre(nombre: String) -> String:
	var n := nombre.strip_edges()
	if n.length() < MIN_NOMBRE or n.length() > MAX_NOMBRE:
		return "El usuario debe tener entre %d y %d caracteres." % [MIN_NOMBRE, MAX_NOMBRE]
	for otro in perfiles:
		if String(otro).to_lower() == n.to_lower():
			return "Ese usuario ya existe."
	return ""


## Hash con sal e iteraciones de la contrasena (nunca se guarda en texto).
static func hash_clave(clave: String, sal: String) -> String:
	var h := sal + clave
	for i in range(ITERACIONES):
		h = (h + sal).sha256_text()
	return h


static func _sal_aleatoria() -> String:
	var bytes := Crypto.new().generate_random_bytes(16)
	return bytes.hex_encode()


## Crea un perfil nuevo (0 partidas). Devuelve "" o el motivo del error.
func registrar(nombre: String, clave: String) -> String:
	var e := validar_nombre(nombre)
	if e != "":
		return e
	if clave.length() < MIN_CLAVE:
		return "La contraseña debe tener al menos %d caracteres." % MIN_CLAVE
	var sal := _sal_aleatoria()
	perfiles[nombre.strip_edges()] = {
		"partidas": 0, "victorias": 0, "sal": sal, "hash": hash_clave(clave, sal),
	}
	return ""


## true si el usuario existe y la contrasena es correcta.
func autenticar(nombre: String, clave: String) -> bool:
	if not (nombre in perfiles):
		return false
	var p: Dictionary = perfiles[nombre]
	return hash_clave(clave, String(p["sal"])) == String(p["hash"])


## Suma una partida (y una victoria si `gano`). Devuelve los datos ANTERIORES
## {partidas, victorias} para que quien llame pueda quitar el nodo viejo del AVL.
func sumar_partida(nombre: String, gano: bool) -> Dictionary:
	var p: Dictionary = perfiles[nombre]
	var antes := {"partidas": p["partidas"], "victorias": p["victorias"]}
	p["partidas"] = int(p["partidas"]) + 1
	if gano:
		p["victorias"] = int(p["victorias"]) + 1
	return antes


## Escribe los perfiles en un archivo JSON. Devuelve falso si falla.
func guardar(ruta: String = RUTA_POR_DEFECTO) -> bool:
	var f := FileAccess.open(ruta, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"version": 1, "perfiles": perfiles}, "\t"))
	f.close()
	return true


## Carga los perfiles; descarta las entradas con datos invalidos.
func cargar(ruta: String = RUTA_POR_DEFECTO) -> int:
	perfiles.clear()
	if not FileAccess.file_exists(ruta):
		return 0
	var f := FileAccess.open(ruta, FileAccess.READ)
	if f == null:
		return 0
	var json := JSON.new()
	var error := json.parse(f.get_as_text())
	f.close()
	if error != OK or typeof(json.data) != TYPE_DICTIONARY:
		return 0
	var lista = json.data.get("perfiles")
	if typeof(lista) != TYPE_DICTIONARY:
		return 0
	for nombre in (lista as Dictionary):
		var p = lista[nombre]
		if typeof(p) != TYPE_DICTIONARY:
			continue
		if not (p.has("partidas") and p.has("victorias") and p.has("sal") and p.has("hash")):
			continue
		var partidas := int(p["partidas"])
		var victorias := int(p["victorias"])
		if partidas < 0 or victorias < 0 or victorias > partidas:
			continue
		perfiles[String(nombre)] = {"partidas": partidas, "victorias": victorias,
				"sal": String(p["sal"]), "hash": String(p["hash"])}
	return perfiles.size()
