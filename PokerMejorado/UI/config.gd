class_name Config
extends RefCounted
## Configuracion compartida entre pantallas (jugadores, personajes, modo, tema de fondo).
## Datos que las pantallas de inicio le pasan a la mesa.

enum Modo { LIBRE, CLASIFICATORIO }

static var modo: int = Modo.LIBRE
## Usuario que juega el clasificatorio (ya autenticado).
static var usuario: String = ""
static var nombres: Array = []
static var fichas: int = 1000
## Un elemento por bot: {"nombre": String, "nivel": int, "estilo": String}.
## Los bots se agregan a la mesa DESPUES de los humanos de `nombres`.
static var bots: Array = []

## Personaje elegido por jugador: nombre -> indice en AvatarUI.PERSONAJES.
## Si un jugador no aparece, la mesa le asigna uno al azar sin repetir.
static var personajes: Dictionary = {}

## Tema del fondo del escenario de la mesa (FondoEscenario.Tema). Se cambia con F.
static var tema_fondo: int = FondoEscenario.Tema.CASINO

## Archivo de perfiles (las pruebas lo cambian para no tocar el real).
static var ruta_perfiles: String = Perfiles.RUTA_POR_DEFECTO

const NOMBRES_BOTS := ["Alfa", "Bravo", "Charlie", "Delta", "Eco", "Foxtrot", "Golf", "Hotel"]


## Nombre de un bot a partir de su numero ("Bot " + un nombre de la lista).
static func nombre_bot(indice: int) -> String:
	return "Bot " + NOMBRES_BOTS[indice % NOMBRES_BOTS.size()]
