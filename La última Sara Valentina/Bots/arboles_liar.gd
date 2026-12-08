class_name ArbolesLiar
extends RefCounted
## Los tres arboles de decision (uno por dificultad) para elegir entre ACUSAR al
## jugador anterior de mentiroso o JUGAR cartas. Cada hoja da pesos; el estilo del
## bot (diccionario) los multiplica despues, asi un estilo sirve en cualquier nivel.
##
##   Facil ........ no cuenta cartas: solo mira cuantas jugo el rival y su mano.
##   Intermedio ... cuenta cartas (probabilidad hipergeometrica) y mira su riesgo.
##   Dificil ...... ademas usa el grafo de sospechas, detecta jugadas imposibles y
##                  mira el riesgo del rival.

const P := NodoLiar.Pregunta


static func construir(nivel: int) -> NodoLiar:
	match nivel:
		DificultadLiar.Nivel.FACIL: return _facil()
		DificultadLiar.Nivel.INTERMEDIO: return _intermedio()
	return _dificil()


static func _h(a: float, j: float) -> NodoLiar:
	return NodoLiar.hoja(a, j)


static func _q(p: int, u: float, si: NodoLiar, no: NodoLiar) -> NodoLiar:
	return NodoLiar.pregunta_nodo(p, u, si, no)


static func _facil() -> NodoLiar:
	return _q(P.JUGADAS_RIVAL_MAYOR_IGUAL, 3, _h(0.65, 0.35),
		_q(P.JUGADAS_RIVAL_MAYOR_IGUAL, 2, _h(0.35, 0.65),
			_q(P.MIS_BUENAS_MAYOR_IGUAL, 1, _h(0.10, 0.90), _h(0.30, 0.70))))


static func _intermedio() -> NodoLiar:
	return _q(P.PROB_MENTIRA_MAYOR_IGUAL, 0.90,
		_q(P.CAMARAS_MENOR_IGUAL, 1, _h(0.70, 0.30), _h(0.92, 0.08)),
		_q(P.PROB_MENTIRA_MAYOR_IGUAL, 0.78,
			_q(P.MIS_BUENAS_MAYOR_IGUAL, 1, _h(0.45, 0.55), _h(0.65, 0.35)),
			_q(P.PROB_MENTIRA_MAYOR_IGUAL, 0.62,
				_q(P.MIS_BUENAS_MAYOR_IGUAL, 1, _h(0.15, 0.85), _h(0.35, 0.65)),
				_h(0.04, 0.96))))


static func _dificil() -> NodoLiar:
	var E := P.PROB_ESTRATEGICA_MAYOR_IGUAL
	return _q(P.IMPOSIBLE, 1, _h(1.0, 0.01),
		_q(E, 0.80,
			_q(P.CAMARAS_MENOR_IGUAL, 1,
				_q(P.SOSPECHA_MAYOR_IGUAL, 0.5, _h(0.85, 0.15), _h(0.60, 0.40)),
				_h(0.95, 0.05)),
			_q(E, 0.55,
				_q(P.CAMARAS_RIVAL_MENOR_IGUAL, 2, _h(0.85, 0.15),
					_q(P.SOSPECHA_MAYOR_IGUAL, 0.55, _h(0.75, 0.25),
						_q(P.MIS_BUENAS_MAYOR_IGUAL, 1, _h(0.40, 0.60), _h(0.62, 0.38)))),
				_q(E, 0.35,
					_q(P.SOSPECHA_MAYOR_IGUAL, 0.60, _h(0.55, 0.45),
						_q(P.MIS_BUENAS_MAYOR_IGUAL, 1, _h(0.12, 0.88), _h(0.32, 0.68))),
					_q(P.SOSPECHA_MAYOR_IGUAL, 0.75, _h(0.40, 0.60), _h(0.03, 0.97))))))
