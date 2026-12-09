class_name ArbolesDecision
extends RefCounted
## Construye los tres ARBOLES DE DECISION (uno por dificultad).
##
## Cada arbol se arma con una funcion y el nivel se elige con `match` (no con un
## diccionario): son 3 constructores distintos, no "datos" que se busquen por
## clave. Cada hoja guarda los pesos base (retirarse, igualar, subir); luego
## DecisionBot los combina con el estilo y la dificultad y sortea la accion.
##
##   Fácil       11 nodos : solo mira la fuerza de la mano; iguala mucho y casi no sube.
##   Intermedio  27 nodos : suma pot odds, tamano de la apuesta y etapa.
##   Difícil     45 nodos : decide con la probabilidad de ganar (simulada) frente a las pot odds, ademas de posicion, rivales, proyectos y pila corta
##                          (color/escalera), all-in estrategico y el
##                          historial de los humanos.

const P = NodoDecision.Pregunta
const T = NodoDecision.Tamano


## Devuelve el arbol de decision del nivel pedido (Facil, Intermedio o Dificil).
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
#  FACIL (11 nodos, 6 hojas): solo fuerza de la mano.
#  Es una "estacion de llamadas": iguala mucho, casi nunca sube y solo se
#  retira con manos realmente malas.
# ---------------------------------------------------------------------------
static func _facil() -> NodoDecision:
	return _q(P.HAY_APUESTA, 0.0,
		_q(P.FUERZA_MAYOR_IGUAL, 0.5,
			_q(P.FUERZA_MAYOR_IGUAL, 0.8,
				_h(0.00, 0.45, 0.55, T.MEDIA, "mano muy fuerte"),
				_h(0.05, 0.75, 0.20, T.MINIMO, "mano buena")),
			_q(P.FUERZA_MAYOR_IGUAL, 0.22,
				_h(0.40, 0.57, 0.03, T.MINIMO, "mano dudosa"),
				_h(0.70, 0.28, 0.02, T.MINIMO, "mano débil"))),
		_q(P.FUERZA_MAYOR_IGUAL, 0.5,
			_h(0.00, 0.50, 0.50, T.MEDIA, "apuesta con mano buena"),
			_h(0.00, 1.00, 0.00, T.MINIMO, "check")))


# ---------------------------------------------------------------------------
#  INTERMEDIO (27 nodos, 14 hojas): + pot odds, tamano de apuesta, etapa.
#  Iguala cuando las probabilidades lo justifican y sube con manos buenas.
# ---------------------------------------------------------------------------
static func _intermedio() -> NodoDecision:
	var ante_apuesta_grande := _q(P.FUERZA_MAYOR_IGUAL, 0.7,
		_h(0.03, 0.47, 0.50, T.BOTE, "fuerte ante apuesta grande"),
		_q(P.ODDS_FAVORABLES, 0.16,
			_h(0.12, 0.78, 0.10, T.MINIMO, "odds aceptables"),
			_h(0.70, 0.27, 0.03, T.MINIMO, "odds malas")))

	var ante_apuesta_normal := _q(P.FUERZA_MAYOR_IGUAL, 0.55,
		_q(P.ETAPA_MAYOR_IGUAL, 2.0,
			_h(0.02, 0.43, 0.55, T.MEDIA, "valor en turn/river"),
			_h(0.03, 0.50, 0.47, T.MEDIA, "valor temprano")),
		_q(P.ODDS_FAVORABLES, 0.16,
			_q(P.FUERZA_MAYOR_IGUAL, 0.3,
				_h(0.06, 0.64, 0.30, T.MEDIA, "iguala y presiona"),
				_h(0.12, 0.78, 0.10, T.MINIMO, "iguala barato")),
			_q(P.POTENCIAL_ALTO, 0.2,
				_h(0.25, 0.60, 0.15, T.MINIMO, "proyecto"),
				_h(0.65, 0.30, 0.05, T.MINIMO, "se retira"))))

	var sin_apuesta := _q(P.FUERZA_MAYOR_IGUAL, 0.6,
		_q(P.ETAPA_MAYOR_IGUAL, 2.0,
			_h(0.00, 0.25, 0.75, T.BOTE, "valor al bote"),
			_h(0.00, 0.35, 0.65, T.MEDIA, "valor en el flop")),
		_q(P.FUERZA_MAYOR_IGUAL, 0.3,
			_h(0.00, 0.60, 0.40, T.MEDIA, "sondeo"),
			_q(P.ETAPA_MAYOR_IGUAL, 1.0,
				_h(0.00, 0.72, 0.28, T.MEDIA, "posible farol"),
				_h(0.00, 0.88, 0.12, T.MINIMO, "check"))))

	return _q(P.HAY_APUESTA, 0.0,
		_q(P.APUESTA_GRANDE, 0.4, ante_apuesta_grande, ante_apuesta_normal),
		sin_apuesta)


# ---------------------------------------------------------------------------
#  DIFICIL: decide con la PROBABILIDAD DE GANAR (equidad) que estima por
#  simulacion (reparte cartas al azar a los rivales y cuenta cuantas veces
#  gana) y la compara con lo que cuesta igualar (pot odds). Sube por valor con
#  equidad alta, iguala cuando las cuentas salen, hace semi-faroles con
#  proyectos y farolea en posicion; se retira solo cuando no le conviene.
# ---------------------------------------------------------------------------
static func _dificil() -> NodoDecision:
	var E := P.EQUIDAD_MAYOR_IGUAL

	# --- Enfrentando una apuesta ---
	# Mucho en juego: solo se paga (o se mete todo) si las cuentas salen.
	var comprometido := _q(P.ODDS_FAVORABLES, 0.06,
		_q(E, 0.70,
			_h(0.02, 0.28, 0.70, T.ALL_IN, "all-in con ventaja clara"),
			_h(0.03, 0.94, 0.03, T.MINIMO, "paga: las cuentas le salen")),
		_h(0.90, 0.08, 0.02, T.MINIMO, "se retira con mucho en juego"))

	var sin_odds := _q(P.POTENCIAL_ALTO, 0.3,
		_h(0.20, 0.40, 0.40, T.MEDIA, "semi-farol sin odds"),
		_q(P.POSICION_TARDIA, 0.7,
			_h(0.45, 0.15, 0.40, T.MEDIA, "farol en posición"),
			_q(P.RIVAL_AGRESIVO, 0.45,
				_h(0.40, 0.55, 0.05, T.MINIMO, "paga (el rival blufea mucho)"),
				_h(0.88, 0.09, 0.03, T.MINIMO, "se retira"))))

	var con_odds := _q(P.POTENCIAL_ALTO, 0.25,
		_h(0.05, 0.50, 0.45, T.MEDIA, "semi-farol"),
		_h(0.08, 0.84, 0.08, T.MINIMO, "iguala con odds"))

	var normal := _q(E, 0.72,
		_q(P.POCOS_RIVALES, 1.0,
			_h(0.00, 0.45, 0.55, T.BOTE, "juega lento"),
			_h(0.01, 0.29, 0.70, T.BOTE, "sube por valor")),
		_q(E, 0.58,
			_h(0.03, 0.57, 0.40, T.MEDIA, "iguala y presiona"),
			_q(P.ODDS_FAVORABLES, 0.04, con_odds, sin_odds)))

	var enfrentando := _q(P.COMPROMETIDO, 0.4, comprometido, normal)

	# --- Sin apuesta (puede hacer check) ---
	var sin_apuesta := _q(E, 0.68,
		_q(P.PILA_CORTA, 0.5,
			_h(0.00, 0.30, 0.70, T.ALL_IN, "all-in por valor (pila corta)"),
			_h(0.00, 0.20, 0.80, T.BOTE, "apuesta de valor grande")),
		_q(E, 0.52,
			_h(0.00, 0.35, 0.65, T.MEDIA, "apuesta de valor"),
			_q(P.POTENCIAL_ALTO, 0.25,
				_h(0.00, 0.45, 0.55, T.MEDIA, "semi-farol"),
				_q(P.POSICION_TARDIA, 0.7,
					_h(0.00, 0.55, 0.45, T.MEDIA, "farol por posición"),
					_h(0.00, 0.85, 0.15, T.MINIMO, "check")))))

	var normal_total := _q(P.HAY_APUESTA, 0.0, enfrentando, sin_apuesta)

	# --- Pila corta (10 ciegas o menos): sube con todo o se retira ---
	var corta := _q(P.HAY_APUESTA, 0.0,
		_q(P.ODDS_FAVORABLES, 0.0,
			_q(E, 0.55,
				_h(0.02, 0.18, 0.80, T.ALL_IN, "all-in con ventaja (pila corta)"),
				_h(0.05, 0.93, 0.02, T.MINIMO, "paga: las cuentas le salen")),
			_h(0.92, 0.07, 0.01, T.MINIMO, "se retira (pila corta)")),
		_q(E, 0.40,
			_h(0.00, 0.10, 0.90, T.ALL_IN, "se juega todo (pila corta)"),
			_h(0.00, 0.95, 0.05, T.MINIMO, "check (pila corta)")))

	return _q(P.POCAS_CIEGAS, 10.0, corta, normal_total)
