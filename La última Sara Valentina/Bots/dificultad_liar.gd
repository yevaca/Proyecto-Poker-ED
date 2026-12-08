class_name DificultadLiar
extends RefCounted
## Las tres dificultades. Cada una usa un ARBOL de decision distinto (ver
## ArbolesLiar) y ademas cambia que tan "afilada" y que tan "ruidosa" es la
## decision final.

enum Nivel { FACIL, INTERMEDIO, DIFICIL }


static func nombre(n: int) -> String:
	match n:
		Nivel.FACIL: return "Fácil"
		Nivel.INTERMEDIO: return "Intermedio"
	return "Difícil"


## Exponente que "afila" la distribucion: con 1 respeta los pesos del arbol; con
## 3 casi siempre hace la accion de mayor peso.
static func exponente(n: int) -> float:
	match n:
		Nivel.FACIL: return 1.0
		Nivel.INTERMEDIO: return 1.5
	return 3.0


## Ruido maximo que se suma a la probabilidad de acusar (torpeza).
static func ruido(n: int) -> float:
	match n:
		Nivel.FACIL: return 0.20
		Nivel.INTERMEDIO: return 0.10
	return 0.0
