class_name ArbolesDecision
extends RefCounted
## Construye los tres ARBOLES DE DECISION (uno por dificultad).
##
## Cada arbol se arma con una funcion y el nivel se elige con `match` (no con un
## diccionario): son 3 constructores distintos, no "datos" que se busquen por
## clave. Cada hoja guarda los pesos base (retirarse, igualar, subir); luego
## DecisionBot los combina con el estilo y la dificultad y sortea la accion.
##
##   Fácil       11 nodos : solo mira la fuerza de la mano, nunca hace farol.
##   Intermedio  27 nodos : suma pot odds, tamano de la apuesta y etapa.
##   Difícil     49 nodos : suma posicion, rivales, pila relativa, proyectos
##                          (color/escalera), all-in estrategico y el
##                          historial de los humanos.

const P = NodoDecision.Pregunta
const T = NodoDecision.Tamano


static func construir(nivel: int) -> NodoDecision:
	match nivel:
		Dificultad.Nivel.FACIL: return _facil()
		Dificultad.Nivel.INTERMEDIO: return _intermedio()
		Dificultad.Nivel.DIFICIL: return _dificil()
	return _facil()


# Atajos para que el arbol se lea como un esquema.
static func _q(p: int, u: float, si: NodoDecision, no: NodoDecision) -> NodoDecision:
	return NodoDecision.preguntar(p, u, si, no)


static func _h(r: float, i: float, s: float, t: int, nombre: String) -> NodoDecision:
	return NodoDecision.crear_hoja(r, i, s, t, nombre)


# ---------------------------------------------------------------------------
#  FACIL (11 nodos, 6 hojas): solo fuerza de la mano
# ---------------------------------------------------------------------------
static func _facil() -> NodoDecision:
	return _q(P.HAY_APUESTA, 0.0,
		_q(P.FUERZA_MAYOR_IGUAL, 0.5,
			_q(P.FUERZA_MAYOR_IGUAL, 0.8,
				_h(0.00, 0.45, 0.55, T.MEDIA, "mano muy fuerte"),
				_h(0.05, 0.75, 0.20, T.MINIMO, "mano buena")),
			_q(P.FUERZA_MAYOR_IGUAL, 0.25,
				_h(0.45, 0.50, 0.05, T.MINIMO, "mano dudosa"),
				_h(0.85, 0.13, 0.02, T.MINIMO, "mano débil"))),
		_q(P.FUERZA_MAYOR_IGUAL, 0.5,
			_h(0.00, 0.50, 0.50, T.MEDIA, "apuesta con mano buena"),
			_h(0.00, 1.00, 0.00, T.MINIMO, "check")))


# ---------------------------------------------------------------------------
#  INTERMEDIO (27 nodos, 14 hojas): + pot odds, tamano de apuesta, etapa
# ---------------------------------------------------------------------------
static func _intermedio() -> NodoDecision:
	var ante_apuesta_grande := _q(P.FUERZA_MAYOR_IGUAL, 0.75,
		_h(0.03, 0.52, 0.45, T.BOTE, "fuerte ante apuesta grande"),
		_q(P.ODDS_FAVORABLES, 0.0,
			_h(0.25, 0.70, 0.05, T.MINIMO, "odds aceptables"),
			_h(0.85, 0.14, 0.01, T.MINIMO, "odds malas")))

	var ante_apuesta_normal := _q(P.FUERZA_MAYOR_IGUAL, 0.6,
		_q(P.ETAPA_MAYOR_IGUAL, 2.0,
			_h(0.03, 0.47, 0.50, T.MEDIA, "valor en turn/river"),
			_h(0.05, 0.55, 0.40, T.MEDIA, "valor temprano")),
		_q(P.FUERZA_MAYOR_IGUAL, 0.3,
			_q(P.ODDS_FAVORABLES, 0.0,
				_h(0.15, 0.78, 0.07, T.MINIMO, "iguala barato"),
				_h(0.55, 0.40, 0.05, T.MINIMO, "mano dudosa")),
			_q(P.POTENCIAL_ALTO, 0.25,
				_h(0.20, 0.65, 0.15, T.MINIMO, "proyecto"),
				_h(0.90, 0.07, 0.03, T.MINIMO, "basura"))))

	var sin_apuesta := _q(P.FUERZA_MAYOR_IGUAL, 0.65,
		_q(P.ETAPA_MAYOR_IGUAL, 2.0,
			_h(0.00, 0.30, 0.70, T.BOTE, "valor al bote"),
			_h(0.00, 0.40, 0.60, T.MEDIA, "valor en el flop")),
		_q(P.FUERZA_MAYOR_IGUAL, 0.35,
			_h(0.00, 0.70, 0.30, T.MINIMO, "sondeo"),
			_q(P.ETAPA_MAYOR_IGUAL, 1.0,
				_h(0.00, 0.80, 0.20, T.MEDIA, "posible farol"),
				_h(0.00, 0.93, 0.07, T.MINIMO, "check"))))

	return _q(P.HAY_APUESTA, 0.0,
		_q(P.APUESTA_GRANDE, 0.6, ante_apuesta_grande, ante_apuesta_normal),
		sin_apuesta)


# ---------------------------------------------------------------------------
#  DIFICIL (49 nodos, 25 hojas): preflop y postflop con todo el contexto
# ---------------------------------------------------------------------------
static func _dificil() -> NodoDecision:
	return _q(P.ETAPA_MAYOR_IGUAL, 1.0, _dificil_postflop(), _dificil_preflop())


# 17 nodos
static func _dificil_preflop() -> NodoDecision:
	var enfrentando := _q(P.COMPROMETIDO, 0.35,
		_q(P.FUERZA_MAYOR_IGUAL, 0.75,
			_h(0.02, 0.28, 0.70, T.ALL_IN, "all-in estratégico"),
			_h(0.80, 0.19, 0.01, T.MINIMO, "se retira ante presión")),
		_q(P.FUERZA_MAYOR_IGUAL, 0.55,
			_h(0.03, 0.42, 0.55, T.BOTE, "re-sube"),
			_q(P.POSICION_TARDIA, 0.7,
				_q(P.FUERZA_MAYOR_IGUAL, 0.35,
					_h(0.10, 0.80, 0.10, T.MINIMO, "iguala en posición"),
					_h(0.75, 0.20, 0.05, T.MINIMO, "se retira en posición")),
				_h(0.85, 0.13, 0.02, T.MINIMO, "se retira fuera de posición"))))

	var sin_apuesta := _q(P.FUERZA_MAYOR_IGUAL, 0.5,
		_h(0.00, 0.25, 0.75, T.MEDIA, "abre subiendo"),
		_q(P.POSICION_TARDIA, 0.7,
			_h(0.00, 0.50, 0.50, T.MEDIA, "roba las ciegas"),
			_h(0.00, 0.92, 0.08, T.MINIMO, "check")))

	return _q(P.HAY_APUESTA, 0.0, enfrentando, sin_apuesta)


# 31 nodos
static func _dificil_postflop() -> NodoDecision:
	# --- Enfrentando una apuesta (19 nodos) ---
	var monstruo := _q(P.POCOS_RIVALES, 1.0,
		_h(0.00, 0.55, 0.45, T.BOTE, "juega lento"),
		_h(0.00, 0.30, 0.70, T.BOTE, "sube por valor"))

	var buena := _q(P.APUESTA_GRANDE, 0.6,
		_q(P.RIVAL_AGRESIVO, 0.45,
			_h(0.10, 0.80, 0.10, T.MINIMO, "iguala (el rival blufea mucho)"),
			_h(0.40, 0.55, 0.05, T.MINIMO, "cuidado ante apuesta grande")),
		_h(0.05, 0.50, 0.45, T.MEDIA, "sube por valor"))

	var proyecto := _q(P.POTENCIAL_ALTO, 0.3,
		_q(P.ODDS_FAVORABLES, 0.0,
			_h(0.10, 0.55, 0.35, T.MEDIA, "semi-farol"),
			_h(0.40, 0.55, 0.05, T.MINIMO, "iguala el proyecto")),
		_q(P.ODDS_FAVORABLES, 0.05,
			_h(0.20, 0.75, 0.05, T.MINIMO, "iguala"),
			_q(P.POSICION_TARDIA, 0.7,
				_h(0.55, 0.20, 0.25, T.MEDIA, "farol en posición"),
				_h(0.90, 0.09, 0.01, T.MINIMO, "se retira"))))

	var enfrentando := _q(P.FUERZA_MAYOR_IGUAL, 0.8,
		monstruo,
		_q(P.FUERZA_MAYOR_IGUAL, 0.5, buena, proyecto))

	# --- Sin apuesta (11 nodos) ---
	var sin_apuesta := _q(P.FUERZA_MAYOR_IGUAL, 0.65,
		_q(P.ETAPA_MAYOR_IGUAL, 2.0,
			_h(0.00, 0.25, 0.75, T.BOTE, "apuesta de valor grande"),
			_q(P.PILA_CORTA, 0.5,
				_h(0.00, 0.30, 0.70, T.ALL_IN, "all-in por valor (pila corta)"),
				_h(0.00, 0.40, 0.60, T.MEDIA, "apuesta de valor"))),
		_q(P.POTENCIAL_ALTO, 0.3,
			_h(0.00, 0.50, 0.50, T.MEDIA, "semi-farol"),
			_q(P.POSICION_TARDIA, 0.7,
				_h(0.00, 0.55, 0.45, T.MEDIA, "farol por posición"),
				_h(0.00, 0.95, 0.05, T.MINIMO, "check"))))

	return _q(P.HAY_APUESTA, 0.0, enfrentando, sin_apuesta)
