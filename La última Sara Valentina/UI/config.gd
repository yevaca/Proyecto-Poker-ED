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
## Nombre de cada personaje (en el orden de Personaje.DISENOS): el metachero, el nerd
## (antes "Ingenieria"), la gomela (la de la bata blanca, antes "Medicina"), la alterna
## (antes "Humanas"), la otaku (la chica tierna, antes "Gomela") y el hippie (antes "Artes").
const NOMBRES_PERSONAJES := ["Metacho", "Nerd", "Gomela", "Alterna", "Otaku", "Hippie"]
## Color de cada personaje en el HUD (tarjetas y grafo de sospechas).
const COLORES_PERSONAJES := [Color("55e04a"), Color("86b4e6"), Color("f08cb4"), Color("2fd0c0"), Color("f6e08a"), Color("e8923a")]


## Los bots se llaman igual que su personaje (p. ej. "Gomela"), sin la palabra "Bot".
static func nombre_bot_de(personaje: int) -> String:
	return NOMBRES_PERSONAJES[personaje % NOMBRES_PERSONAJES.size()]


static func nombre_bot(indice: int) -> String:
	return NOMBRES_BOTS[indice % NOMBRES_BOTS.size()]


static func total_jugadores() -> int:
	return humanos.size() + bots.size()
