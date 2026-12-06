class_name Config
extends RefCounted
## Datos que el menu le pasa a la partida (modo, jugadores, personajes).

enum Modo { LIBRE, CLASIFICATORIO }

static var modo: int = Modo.LIBRE
## Usuario del modo clasificatorio (ya autenticado). Vacio en modo libre.
static var usuario: String = ""
## Humanos en orden de asiento: [{"nombre": String, "personaje": int}]
static var humanos: Array = []
## Bots: [{"nombre": String, "nivel": int, "estilo": String, "personaje": int}]
static var bots: Array = []
## Archivo de perfiles (las pruebas lo cambian para no tocar el real).
static var ruta_perfiles: String = Perfiles.RUTA_POR_DEFECTO
## Solo pruebas: los humanos juegan solos (al azar) para simular partidas completas.
static var auto_humanos: bool = false

const MAX_JUGADORES := 6
const NOMBRES_BOTS := ["Alfa", "Bravo", "Charlie", "Delta", "Eco", "Foxtrot"]
const NOMBRES_PERSONAJES := ["Metachero", "Ingeniería", "Medicina", "Alterna", "Tierna", "Artes"]
## Color de cada personaje en el HUD (tarjetas y grafo de sospechas).
const COLORES_PERSONAJES := [Color("55e04a"), Color("86b4e6"), Color("f08cb4"), Color("2fd0c0"), Color("f6e08a"), Color("e8923a")]


static func nombre_bot(indice: int) -> String:
	return "Bot " + NOMBRES_BOTS[indice % NOMBRES_BOTS.size()]


static func total_jugadores() -> int:
	return humanos.size() + bots.size()
