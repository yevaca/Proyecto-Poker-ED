class_name JugadorLiar
extends RefCounted
## Un jugador de la mesa (humano o bot) con su mano y su revolver.

var id: int                      # asiento (0..n-1), tambien es su nodo en los grafos
var nombre: String
var es_bot := false
var bot: BotLiar = null          # solo si es_bot
var personaje := 0               # diseno del personaje (lo usa la parte visual)
var mano: Array = []             # CartaLiar
var revolver := Revolver.new()
var vivo := true


func _init(p_id: int, p_nombre: String, p_es_bot: bool = false, p_bot: BotLiar = null) -> void:
	id = p_id
	nombre = p_nombre
	es_bot = p_es_bot
	bot = p_bot


## Cuantas veces ha apretado el gatillo y sigue vivo ("sustos").
func sustos() -> int:
	return revolver.disparos if vivo else 0


## Cuantas cartas de la mano valen como el tipo de la mesa.
func cartas_buenas(tipo_mesa: int) -> int:
	var n := 0
	for c in mano:
		if (c as CartaLiar).vale_como(tipo_mesa):
			n += 1
	return n
