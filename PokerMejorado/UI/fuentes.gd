class_name Fuentes
extends RefCounted
## Tipografia del juego (todas con licencia libre SIL OFL, ver carpeta fuentes/):
##  - Montserrat Medium: texto de toda la interfaz (fuente por defecto del proyecto).
##  - Montserrat Bold: textos destacados (nombres, fichas, botones).
##  - Playfair Display Black: titulos con aire de casino (nombre del juego y encabezados).

static var _cache := {}


static func _cargar(ruta: String) -> Font:
	if not _cache.has(ruta):
		_cache[ruta] = load(ruta)
	return _cache[ruta]


static func normal() -> Font:
	return _cargar("res://fuentes/Montserrat-Medium.woff2")


static func negrita() -> Font:
	return _cargar("res://fuentes/Montserrat-Bold.woff2")


static func titulo() -> Font:
	return _cargar("res://fuentes/PlayfairDisplay-Black.woff2")


static func titulo_fino() -> Font:
	return _cargar("res://fuentes/PlayfairDisplay-Bold.woff2")
