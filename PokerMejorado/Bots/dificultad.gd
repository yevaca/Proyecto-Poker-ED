class_name Dificultad
extends RefCounted
## Niveles de dificultad de los bots y los parametros que dependen de ellos.
##
## Cada parametro se entrega con `match` y no con un diccionario: son solo 3
## niveles fijos que no cambian en ejecucion, y un match deja la regla de cada
## nivel a la vista y la verifica el propio lenguaje.

enum Nivel { FACIL, INTERMEDIO, DIFICIL }


## Nombre legible del nivel (Facil, Intermedio, Dificil).
static func nombre(n: int) -> String:
	match n:
		Nivel.FACIL: return "Fácil"
		Nivel.INTERMEDIO: return "Intermedio"
		Nivel.DIFICIL: return "Difícil"
	return "?"


## Exponente que se aplica a los pesos del arbol antes de normalizarlos.
## Mayor exponente = la probabilidad se concentra mas en la mejor jugada
## (pero nunca llega al 100 %, porque siempre hay ruido y piso minimo).
static func exponente(n: int) -> float:
	match n:
		Nivel.FACIL: return 1.0
		Nivel.INTERMEDIO: return 1.0
		Nivel.DIFICIL: return 3.0
	return 1.0


## Proporcion de la decision que se reparte al azar entre las acciones
## permitidas. Es el "ruido" de cada dificultad.
static func ruido(n: int) -> float:
	match n:
		Nivel.FACIL: return 0.20
		Nivel.INTERMEDIO: return 0.30
		Nivel.DIFICIL: return 0.0
	return 0.0


## Cuanto influye el parametro "farol" del estilo cuando la mano es debil.
static func coef_farol(n: int) -> float:
	match n:
		Nivel.FACIL: return 0.0
		Nivel.INTERMEDIO: return 1.0
		Nivel.DIFICIL: return 2.0
	return 0.0


## El bot facil nunca hace farol: con una mano debil no puede subir.
static func farol_permitido(n: int) -> bool:
	return n != Nivel.FACIL


## Cuantas manos al azar simula el bot para estimar su probabilidad de ganar
## (0 = usa solo la formula rapida). Solo el nivel dificil "hace las cuentas".
static func muestras_equidad(n: int) -> int:
	return 100 if n == Nivel.DIFICIL else 0
