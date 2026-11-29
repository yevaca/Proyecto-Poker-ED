extends Control

## Tamanos de las cartas. Si algo no cabe en pantalla, baja estos numeros.
const TAM_MESA := Vector2(54, 76)
const TAM_MINI := Vector2(28, 40)
## Alto de la silueta de cada jugador y hueco sobre la mesa para las de atras.
const ALTO_SILUETA := 165.0

var partida: Partida
## true = el jugador en turno ya pulso "Ver mis cartas".
var viendo := false

## Jugadores que ganaron algun bote en la ultima mano (para resaltarlos).
var ganadores: Array = []
## true cuando ya hay campeon de la partida completa.
var fin_partida: bool = false

# Panel de resultado (se crea por codigo)
var panel_resultado: PanelContainer
var lbl_res_titulo: Label
var lbl_res_texto: Label
var btn_res: Button
var fila_bote: HBoxContainer
var caja_fichas: HBoxContainer
var _mesa_previas: int = 0      # cuantas cartas de la mesa ya se habian mostrado
var _bote_previo: int = 0
var _anim_mano: bool = false    # true justo despues de pulsar "Ver mis cartas"
var _tween_bote: Tween

# --- Bots y modos ---
var salon: SalonFama = null        # solo en modo clasificatorio
var historial := HistorialAcciones.new()
var _humanos := 0                  # cuantos jugadores humanos hay
var _bot_esperando := false        # true mientras un bot "piensa"
var _resultado_registrado := false # el clasificatorio se registra una sola vez
var _texto_ranking := ""

# --- Visual: mesa elipse, asientos alrededor y efectos ---
var mesa_elipse: MesaElipse
var capa_asientos: Control        # asientos de ADELANTE (se dibujan sobre la mesa)
var fondo_escenario: FondoEscenario
var lbl_fondo: Label
var capa_atras: Control           # asientos de ATRAS (la mesa tapa sus pies)
var capa_efectos: Control
var col_jugadores: VBoxContainer   # columna izquierda: una fila por jugador
var _filas := {}                   # Jugador -> fila de la columna
var ancla_bote: Control
var _cam := 0.0                    # camara: posicion (en lugares) hacia la que mira el escenario
var _cam_n := 0
var _foco: Jugador = null          # jugador al que apunta la camara
var _tween_cam: Tween
var hud: Control                  # paneles superpuestos: mis cartas, cartas de la mesa, acciones
var _asientos: Array = []          # [{"nodo": PanelContainer, "indice": int}]
var _pos_asiento := {}             # Jugador -> Vector2 (centro del asiento)
var _accion_texto := {}            # Jugador -> ultima accion de la mano
var _aspecto_de := {}              # nombre -> personaje (uno de los 9 fijos, sin repetir)
var _color_de := {}                # nombre del jugador -> color de traje de su personaje (fijo)
var _arcade_mostrado := false
var _anim_inicio := {}             # Jugador -> {"tipo", "t0"}: animacion de su ultima accion
var retardo_bot := 1.8            # segundos que "piensa" un bot (0 en pruebas)
var retardo_reparto := 2.4        # duracion de la animacion de reparto al inicio de cada mano (0 en pruebas)
var _en_la_mano: Array = []       # jugadores que juegan la mano actual (se muestran hasta que acabe)
var _repartiendo := false         # true mientras se reparten las cartas: nadie puede actuar todavia
var _id_reparto := 0              # identifica el reparto en curso (por si empieza otra mano)

@onready var lbl_fase: Label = $VBoxContainer/BarraSuperior/LblFase
@onready var btn_menu: Button = $VBoxContainer/BarraSuperior/BtnMenu
@onready var col_izq: VBoxContainer = $VBoxContainer/Centro/ColIzq
@onready var col_der: VBoxContainer = $VBoxContainer/Centro/ColDer
@onready var panel_mesa: PanelContainer = $VBoxContainer/Centro/ColCentro/PanelMesa
@onready var lbl_bote: Label = $VBoxContainer/Centro/ColCentro/PanelMesa/ContenidoMesa/LblBote
@onready var cartas_mesa: HBoxContainer = $VBoxContainer/Centro/ColCentro/PanelMesa/ContenidoMesa/CartasMesa
@onready var lbl_mano: Label = $VBoxContainer/Centro/ColCentro/LblMano
@onready var btn_ver: Button = $VBoxContainer/Centro/ColCentro/BtnVer
@onready var lbl_mensaje: Label = $VBoxContainer/Centro/ColCentro/LblMensaje
@onready var fila_botones: HBoxContainer = $VBoxContainer/Centro/ColCentro/HBoxContainer
@onready var btn_fold: Button = $VBoxContainer/Centro/ColCentro/HBoxContainer/BtnFold
@onready var btn_igualar: Button = $VBoxContainer/Centro/ColCentro/HBoxContainer/BtnIgualar
@onready var spin_subir: Contador = $VBoxContainer/Centro/ColCentro/HBoxContainer/SpinSubir
@onready var btn_subir: Button = $VBoxContainer/Centro/ColCentro/HBoxContainer/BtnSubir
@onready var btn_all_in: Button = $VBoxContainer/Centro/ColCentro/HBoxContainer/BtnAllIn
@onready var dialogo_salir: ConfirmationDialog = $DialogoSalir


func _ready() -> void:
	_aplicar_estilo()
	_crear_capas()
	_crear_panel_resultado()
	_crear_fichas_bote()

	var nombres: Array = Config.nombres
	if nombres.is_empty():
		nombres = ["Ana", "Luis", "Sofia", "Pedro"] # por si se abre la mesa sola
	var todos: Array = nombres.duplicate()
	for b in Config.bots:
		todos.append(b["nombre"])
	# Ciegas iniciales segun las fichas (1/50) y progresivas: suben cada pocas manos
	# para que la partida no se alargue (ver Partida.MANOS_POR_NIVEL).
	var ciega0: int = Partida.ciega_grande_inicial(Config.fichas)
	partida = Partida.new(todos, Config.fichas, ciega0 / 2, ciega0)
	partida.ciegas_progresivas = true
	_humanos = nombres.size()
	# Cada jugador recibe un personaje (aspecto y color de traje fijos, no dependen del estilo).
	var elegidos: Dictionary = _personajes_asignados()
	for i in range(partida.jugadores.size()):
		var personaje: Dictionary = AvatarUI.PERSONAJES[int(elegidos[partida.jugadores[i].nombre])]
		_aspecto_de[partida.jugadores[i].nombre] = personaje
		_color_de[partida.jugadores[i].nombre] = personaje["traje"] # color fijo del personaje
	_preparar_bots()
	if Config.modo == Config.Modo.CLASIFICATORIO:
		salon = SalonFama.new(Config.ruta_perfiles)

	partida.turno_cambiado.connect(func(_j): _actualizar())
	partida.fase_cambiada.connect(func(_f): _actualizar())
	partida.mano_terminada.connect(_on_mano_terminada)
	partida.accion_realizada.connect(_on_accion)
	resized.connect(_reposicionar)

	btn_fold.pressed.connect(func(): _ejecutar(partida.accion_fold()))
	btn_igualar.pressed.connect(func(): _ejecutar(partida.accion_igualar()))
	btn_all_in.pressed.connect(func(): _ejecutar(partida.accion_all_in()))
	btn_subir.pressed.connect(func(): _ejecutar(partida.accion_subir(int(spin_subir.value))))
	btn_ver.pressed.connect(_on_ver_pressed)
	btn_menu.pressed.connect(func(): dialogo_salir.popup_centered())
	dialogo_salir.confirmed.connect(_volver_al_menu)

	_nueva_mano()


## Personaje de cada jugador (nombre -> indice en AvatarUI.PERSONAJES). Respeta
## lo elegido en el menu (Config.personajes) mientras sea valido y no se repita;
## a los demas les toca uno libre al azar.
func _personajes_asignados() -> Dictionary:
	var res := {}
	var usados: Array = []
	for j in partida.jugadores:
		var elegido: int = int(Config.personajes.get(j.nombre, -1))
		if elegido >= 0 and elegido < AvatarUI.PERSONAJES.size() and not usados.has(elegido):
			res[j.nombre] = elegido
			usados.append(elegido)
	var libres: Array = []
	for i in AvatarUI.indices_aleatorios(AvatarUI.PERSONAJES.size()):
		if not usados.has(i):
			libres.append(i)
	for j in partida.jugadores:
		if not res.has(j.nombre):
			res[j.nombre] = libres.pop_back()
	return res


## Crea el cerebro de cada bot segun lo elegido en el menu.
func _preparar_bots() -> void:
	historial.conectar(partida)
	var estilos := GestorEstilos.new()
	estilos.cargar()
	for b in Config.bots:
		for j in partida.jugadores:
			if j.nombre == b["nombre"]:
				var bot: Bot = estilos.crear_bot(String(b["estilo"]), int(b["nivel"]))
				bot.historial = historial
				j.es_bot = true
				j.bot = bot


## En el clasificatorio la partida termina tambien si el humano se queda sin fichas.
func _partida_terminada() -> bool:
	if partida.hay_ganador_partida():
		return true
	if Config.modo == Config.Modo.CLASIFICATORIO:
		for j in partida.jugadores:
			if not j.es_bot and not j.en_partida:
				return true
	return false


## Registra el resultado del clasificatorio (una sola vez) y arma el texto del ranking.
func _registrar_clasificatorio(gano: bool) -> void:
	if salon == null or _resultado_registrado:
		return
	_resultado_registrado = true
	salon.registrar_resultado(Config.usuario, gano)
	var p := salon.puesto(Config.usuario)
	var d := salon.perfiles.obtener(Config.usuario)
	_texto_ranking = "Salón de la Fama: puesto #%d  (%d victorias en %d partidas)" % [p, d["victorias"], d["partidas"]]


func _notification(what: int) -> void:
	# Cerrar la ventana en pleno clasificatorio cuenta como abandono.
	if what == NOTIFICATION_WM_CLOSE_REQUEST and salon != null and not _resultado_registrado:
		_registrar_clasificatorio(false)


# ---------------------------------------------------------------------------
#  Estilo visual (se aplica una sola vez)
# ---------------------------------------------------------------------------
func _aplicar_estilo() -> void:
	# La mesa: panel ovalado verde con borde de madera, centrado
	var estilo_mesa: StyleBoxFlat = StyleBoxFlat.new()
	# La mesa real la dibuja MesaElipse; este panel solo agrupa bote y cartas.
	estilo_mesa.bg_color = Color(0, 0, 0, 0)
	estilo_mesa.set_corner_radius_all(0)
	estilo_mesa.set_border_width_all(0)
	estilo_mesa.set_content_margin_all(24)
	estilo_mesa.content_margin_left = 50
	estilo_mesa.content_margin_right = 50
	panel_mesa.add_theme_stylebox_override("panel", estilo_mesa)
	panel_mesa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col_izq.visible = false # los jugadores ahora se sientan alrededor de la elipse
	col_der.visible = false

	# Textos
	lbl_fase.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT # a la izquierda: arriba al centro van las siluetas
	lbl_fase.add_theme_font_size_override("font_size", 22)
	lbl_bote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_bote.add_theme_font_override("font", Fuentes.negrita())
	lbl_bote.add_theme_font_size_override("font_size", 26)
	lbl_bote.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	lbl_mano.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_mensaje.add_theme_font_size_override("font_size", 18)
	lbl_mensaje.add_theme_color_override("font_color", Color(1, 0.85, 0.3))

	# Centrado de las filas de cartas y botones
	cartas_mesa.alignment = BoxContainer.ALIGNMENT_CENTER
	cartas_mesa.add_theme_constant_override("separation", 12)
	fila_botones.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_botones.add_theme_constant_override("separation", 15)


	# Botones con color
	_estilizar_boton(btn_fold, Color(0.7, 0.2, 0.2))
	_estilizar_boton(btn_igualar, Color(0.2, 0.5, 0.3))
	_estilizar_boton(btn_subir, Color(0.2, 0.4, 0.7))
	_estilizar_boton(btn_all_in, Color(0.8, 0.5, 0.1))
	_estilizar_boton(btn_ver, Color(0.3, 0.3, 0.65))
	_estilizar_boton(btn_menu, Color(0.3, 0.3, 0.3))
	btn_ver.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lbl_fase.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_izq.add_theme_constant_override("separation", 6)
	col_der.add_theme_constant_override("separation", 6)


func _estilizar_boton(b: Button, color: Color) -> void:
	for estado in ["normal", "hover", "pressed", "disabled"]:
		var s: StyleBoxFlat = StyleBoxFlat.new()
		s.set_corner_radius_all(10)
		s.set_content_margin_all(10)
		match estado:
			"normal": s.bg_color = color
			"hover": s.bg_color = color.lightened(0.2)
			"pressed": s.bg_color = color.darkened(0.2)
			"disabled": s.bg_color = color.darkened(0.5)
		b.add_theme_stylebox_override(estado, s)
	b.add_theme_font_size_override("font_size", 18)
	b.custom_minimum_size = Vector2(120, 44)


# ---------------------------------------------------------------------------
#  Flujo del juego
# ---------------------------------------------------------------------------
func _nueva_mano() -> void:
	lbl_mensaje.text = ""
	viendo = false
	ganadores = []
	_mesa_previas = 0
	_bote_previo = 0
	_limpiar(cartas_mesa)
	_accion_texto.clear()
	_anim_inicio.clear()
	if _partida_terminada():
		_mostrar_resultado("")
		_actualizar()
	else:
		_iniciar_mano_con_reparto()


## Empieza la mano. El panel de resultado se oculta ANTES de repartir: si no, la
## primera actualizacion (que ocurre dentro de iniciar_mano) lo veia aun visible
## y escondia los botones; como el humano que abre la mano no recibia otra
## actualizacion, se quedaba sin opciones.
func _iniciar_mano_con_reparto() -> void:
	panel_resultado.visible = false
	_repartiendo = retardo_reparto > 0.0
	_id_reparto += 1
	var nivel_antes: int = partida.nivel_ciegas
	if partida.iniciar_mano():
		_en_la_mano = _jugadores_en_partida()
		if partida.nivel_ciegas > nivel_antes:
			lbl_mensaje.text = "¡Suben las ciegas a %d/%d!" % [partida.ciega_pequena, partida.ciega_grande]
		_repartir_animacion()
		_actualizar()
		if _repartiendo:
			_terminar_reparto(_id_reparto)
	else:
		_repartiendo = false
		_mostrar_resultado("")
		_actualizar()


## Espera a que termine la animacion de reparto y entonces deja actuar.
func _terminar_reparto(id: int) -> void:
	await get_tree().create_timer(retardo_reparto).timeout
	if not is_inside_tree() or id != _id_reparto:
		return
	_repartiendo = false
	_actualizar()


func _on_ver_pressed() -> void:
	viendo = true
	_anim_mano = true
	_actualizar()


func _ejecutar(ok: bool) -> void:
	if ok:
		lbl_mensaje.text = ""
		viendo = false # el siguiente jugador debe pulsar "Ver mis cartas"
	else:
		lbl_mensaje.text = "Jugada no válida"
	_actualizar()


func _on_mano_terminada(resultados: Array) -> void:
	ganadores = []
	# Agrupa los botes por conjunto de ganadores: si el mismo jugador (o grupo)
	# gano varios botes, se muestran sumados en una sola linea.
	var grupos: Dictionary = {}
	for r in resultados:
		var nombres: Array = []
		for g in r["ganadores"]:
			nombres.append(g.nombre)
			if not ganadores.has(g):
				ganadores.append(g)
		var clave: String = ", ".join(nombres)
		if not grupos.has(clave):
			grupos[clave] = {"n": nombres.size(), "monto": 0, "categoria": r["categoria"]}
		grupos[clave]["monto"] += r["monto"]

	var lineas: Array = []
	for clave in grupos:
		var gr: Dictionary = grupos[clave]
		var verbo: String = "gana" if gr["n"] == 1 else "ganan"
		var linea: String = "%s %s %d" % [clave, verbo, gr["monto"]]
		if gr["categoria"] != "":
			linea += " con %s" % gr["categoria"]
		lineas.append(linea)
	viendo = false
	_mostrar_resultado("\n".join(lineas))
	_actualizar()

func _crear_panel_resultado() -> void:
	panel_resultado = PanelContainer.new()
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.bg_color = Color(0.04, 0.04, 0.07, 0.94)
	estilo.set_corner_radius_all(16)
	estilo.set_border_width_all(3)
	estilo.border_color = Color(1, 0.85, 0.3)
	estilo.set_content_margin_all(12)
	panel_resultado.add_theme_stylebox_override("panel", estilo)

	# Anclado abajo al centro de la pantalla; crece hacia arriba y hacia los lados.
	# Si tapa algo, cambia el -20 (mas negativo = mas arriba).
	# Ocupa el hueco de los botones (que no sirven al terminar la mano), entre
	# "mi mano" y las cartas de la mesa, sin tapar la mesa ni a los jugadores.
	panel_resultado.anchor_left = 0.0
	panel_resultado.anchor_right = 1.0
	panel_resultado.anchor_top = 1.0
	panel_resultado.anchor_bottom = 1.0
	panel_resultado.offset_left = MARGEN_HUD * 2.0 + ANCHO_COL
	panel_resultado.offset_right = -(MARGEN_HUD * 2.0 + ANCHO_DER)
	panel_resultado.offset_top = -MARGEN_HUD
	panel_resultado.offset_bottom = -MARGEN_HUD
	panel_resultado.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var caja: VBoxContainer = VBoxContainer.new()
	caja.add_theme_constant_override("separation", 4)
	panel_resultado.add_child(caja)

	lbl_res_titulo = Label.new()
	lbl_res_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_res_titulo.add_theme_font_size_override("font_size", 22)
	lbl_res_titulo.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	caja.add_child(lbl_res_titulo)

	lbl_res_texto = Label.new()
	lbl_res_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_res_texto.add_theme_font_size_override("font_size", 17)
	caja.add_child(lbl_res_texto)

	btn_res = Button.new()
	btn_res.text = "Siguiente mano"
	_estilizar_boton(btn_res, Color(0.2, 0.5, 0.3))
	btn_res.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn_res.custom_minimum_size = Vector2(200, 38)
	btn_res.pressed.connect(_on_res_boton)
	caja.add_child(btn_res)

	panel_resultado.visible = false
	add_child(panel_resultado) # al final, para que se dibuje encima de todo


func _mostrar_resultado(texto: String) -> void:
	if _partida_terminada():
		var campeon: Jugador = partida.ganador_partida() if partida.hay_ganador_partida() else null
		var extra: String = ""
		if campeon != null:
			extra = "Campeón: %s" % campeon.nombre
		else:
			extra = "Te quedaste sin fichas."
		if salon != null:
			var humano_gano: bool = campeon != null and campeon.nombre == Config.usuario
			_registrar_clasificatorio(humano_gano)
			extra += "\n" + _texto_ranking
		lbl_res_titulo.text = "¡Fin de la partida!"
		lbl_res_texto.text = extra if texto == "" else texto + "\n\n" + extra
		btn_res.text = "Volver al menú"
		fin_partida = true
	else:
		lbl_res_titulo.text = "Resultado de la mano"
		lbl_res_texto.text = texto
		btn_res.text = "Siguiente mano"
		fin_partida = false
	panel_resultado.visible = true
	panel_resultado.modulate.a = 0.0
	panel_resultado.create_tween().tween_property(panel_resultado, "modulate:a", 1.0, 0.4)
	if fin_partida and salon != null and not _arcade_mostrado:
		_arcade_mostrado = true
		_mostrar_arcade(texto)


## Pantalla final estilo arcade (solo clasificatorio): aparece unos instantes
## despues para dejar ver las cartas de la ultima mano.
func _mostrar_arcade(detalle: String) -> void:
	await get_tree().create_timer(1.5).timeout
	if not is_inside_tree():
		return
	var campeon: Jugador = partida.ganador_partida() if partida.hay_ganador_partida() else null
	var gano: bool = campeon != null and campeon.nombre == Config.usuario
	var pantalla: ResultadosArcade = ResultadosArcade.crear(gano, Config.usuario, salon, detalle)
	pantalla.cerrar.connect(_volver_al_menu)
	add_child(pantalla)
	panel_resultado.visible = false


func _on_res_boton() -> void:
	if fin_partida:
		_volver_al_menu()
	else:
		_nueva_mano()


func _crear_fichas_bote() -> void:
	# POT arriba a la derecha (en la barra superior, antes del boton de menu)
	var barra: HBoxContainer = $VBoxContainer/BarraSuperior
	lbl_bote.reparent(barra, false)
	barra.move_child(lbl_bote, btn_menu.get_index())
	lbl_bote.add_theme_font_size_override("font_size", 26)
	lbl_bote.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra.add_theme_constant_override("separation", 24)
	# La pila de fichas se queda en el centro de la mesa
	ancla_bote = Control.new()
	ancla_bote.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(ancla_bote)
	hud.move_child(ancla_bote, 0) # debajo de los paneles
	fila_bote = HBoxContainer.new()
	fila_bote.alignment = BoxContainer.ALIGNMENT_CENTER
	fila_bote.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ancla_bote.add_child(fila_bote)
	fila_bote.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	fila_bote.grow_horizontal = Control.GROW_DIRECTION_BOTH
	fila_bote.grow_vertical = Control.GROW_DIRECTION_BOTH
	caja_fichas = HBoxContainer.new()
	caja_fichas.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	caja_fichas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila_bote.add_child(caja_fichas)


func _volver_al_menu() -> void:
	# Abandonar un clasificatorio a medias = partida jugada sin victoria.
	if salon != null and not _resultado_registrado:
		_registrar_clasificatorio(false)
	get_tree().change_scene_to_file("res://UI/menu_modos.tscn")


# ---------------------------------------------------------------------------
#  Dibujar todo (se llama despues de cada cambio)
# ---------------------------------------------------------------------------
func _actualizar() -> void:
	var actual: Jugador = partida.jugador_actual()
	var fin: bool = partida.fase == Partida.Fase.FIN_MANO
	var hay_turno: bool = actual != null

	lbl_fase.text = "Fase: %s  ·  Mano %d  ·  Ciegas %d/%d" % [partida.nombre_fase().capitalize(), partida.numero_mano, partida.ciega_pequena, partida.ciega_grande]

	# Bote: texto + fichas, y salta cuando sube
	var total: int = partida.bote.total
	lbl_bote.text = "Bote: %d" % total
	_limpiar(caja_fichas)
	if total > 0:
		caja_fichas.add_child(FichaUI.pila(total, 26, 8))
	if total > _bote_previo:
		_pulso(fila_bote)
	_bote_previo = total

	# Cartas comunitarias: solo se redibujan cuando sale una carta nueva
	var comunitarias: Array = partida.mesa.obtener_cartas()
	if comunitarias.size() != _mesa_previas or cartas_mesa.get_child_count() == 0:
		_limpiar(cartas_mesa)
		var nuevas: int = 0
		for i in range(5):
			if i < comunitarias.size():
				var carta: CartaUI = CartaUI.crear(comunitarias[i], true, TAM_MESA)
				cartas_mesa.add_child(carta)
				if i >= _mesa_previas:
					_animar_aparicion(carta, nuevas * 0.15)
					nuevas += 1
			else:
				cartas_mesa.add_child(CartaUI.hueco(TAM_MESA))
		_mesa_previas = comunitarias.size()

	# Si hay un solo humano no hace falta "pasar el computador": ve sus cartas.
	var turno_bot: bool = hay_turno and actual.es_bot
	if hay_turno and not turno_bot and _humanos == 1 and not viendo and not _repartiendo:
		viendo = true
		_anim_mano = true

	# Camara: apunta al jugador en turno (o al ganador al terminar la mano)
	_apuntar_camara(actual)

	# Columna de jugadores (izquierda) y escenario (silueta de cada jugador)
	_dibujar_columna(actual, fin)
	_dibujar_asientos(actual, fin)

	# Mensaje de turno (franja de abajo)
	if _repartiendo and hay_turno:
		lbl_mano.text = "Repartiendo cartas…"
	elif turno_bot:
		lbl_mano.text = "%s está pensando…" % actual.nombre
	elif hay_turno:
		if viendo:
			lbl_mano.text = "Turno de %s" % actual.nombre
		else:
			lbl_mano.text = "Turno de %s: pasa el computador y pulsa «Ver mis cartas»" % actual.nombre
	else:
		lbl_mano.text = ""
	lbl_mano.visible = lbl_mano.text != ""

	# Botones: solo se puede actuar despues de ver las cartas
	btn_ver.visible = hay_turno and not viendo and not turno_bot and not _repartiendo
	var puede: bool = hay_turno and viendo and not turno_bot and not _repartiendo
	btn_fold.disabled = not puede
	btn_igualar.disabled = not puede
	btn_all_in.disabled = not puede
	btn_subir.disabled = not puede
	spin_subir.editable = puede
	# El resultado y "Ver mis cartas" ocupan el sitio de los botones
	fila_botones.visible = not panel_resultado.visible and not btn_ver.visible
	lbl_mensaje.visible = lbl_mensaje.text != ""

	if hay_turno:
		if partida.puede_hacer_check(actual):
			btn_igualar.text = "Pasar (check)"
		else:
			btn_igualar.text = "Igualar (%d)" % partida.monto_para_igualar(actual)
		# Las subidas son en decenas; si no alcanza ni la subida minima solo queda ALL-IN.
		var paso: int = Partida.PASO_APUESTA
		var maximo: int = actual.apuesta_actual + actual.fichas
		var minimo: int = ((partida.subida_minima() + paso - 1) / paso) * paso
		var puede_subir: bool = minimo <= (maximo / paso) * paso
		spin_subir.min_value = minimo if puede_subir else (maximo / paso) * paso
		spin_subir.max_value = (maximo / paso) * paso if puede_subir else spin_subir.min_value
		spin_subir.value = spin_subir.min_value
		btn_subir.disabled = btn_subir.disabled or not puede_subir
		spin_subir.editable = spin_subir.editable and puede_subir

	if turno_bot and not _repartiendo:
		_jugar_turno_bot(actual)


## El bot espera un momento (para que se vea lo que hace) y luego juega.
func _jugar_turno_bot(bot_jugador: Jugador) -> void:
	if _bot_esperando:
		return
	_bot_esperando = true
	await get_tree().create_timer(retardo_bot).timeout
	_bot_esperando = false
	if not is_inside_tree():
		return
	if partida.jugador_actual() != bot_jugador:
		_actualizar() # el turno cambio mientras esperaba: reprograma al que toque
		return
	(bot_jugador.bot as Bot).jugar_turno(partida)
	_actualizar()


# ---------------------------------------------------------------------------
#  Asientos alrededor de la mesa (elipse con falsa perspectiva)
# ---------------------------------------------------------------------------
func _crear_capas() -> void:
	# Orden de dibujo (de atras hacia adelante):
	#   fondo > asientos de atras > mesa > contenido (bote, cartas) > asientos de
	#   adelante > efectos. Asi la mesa tapa los pies de quienes estan al fondo y
	#   los de adelante quedan sobre la mesa.
	# El ColorRect plano de la escena queda oculto; lo reemplaza el fondo dibujado.
	$ColorRect.visible = false
	fondo_escenario = FondoEscenario.new()
	add_child(fondo_escenario)
	fondo_escenario.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fondo_escenario.tema = tema_actual()
	move_child(fondo_escenario, 0)
	lbl_fondo = Label.new()
	lbl_fondo.add_theme_font_size_override("font_size", 13)
	lbl_fondo.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	lbl_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lbl_fondo)
	# La etiqueta del fondo va justo debajo de la fase, arriba a la izquierda.
	var izq_barra := VBoxContainer.new()
	izq_barra.add_theme_constant_override("separation", -2)
	izq_barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	izq_barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$VBoxContainer/BarraSuperior.add_child(izq_barra)
	$VBoxContainer/BarraSuperior.move_child(izq_barra, 0)
	lbl_fase.reparent(izq_barra, false)
	lbl_fondo.reparent(izq_barra, false)
	lbl_fondo.visible = true
	_texto_fondo()
	capa_atras = _capa_vacia()
	mesa_elipse = MesaElipse.new()
	mesa_elipse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mesa_elipse)
	mesa_elipse.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	move_child(capa_atras, 1)
	move_child(mesa_elipse, 2)
	capa_asientos = _capa_vacia()
	capa_efectos = _capa_vacia()
	_crear_hud()


## Clasificatorio: siempre el salon de casino (es "el escenario oficial").
## Modo libre: el tema que el jugador haya elegido con F.
func tema_actual() -> int:
	if Config.modo == Config.Modo.CLASIFICATORIO:
		return FondoEscenario.Tema.CASINO
	return Config.tema_fondo


# ---------------------------------------------------------------------------
#  HUD superpuesto (como en los videojuegos de poker): bloques pegados a los
#  bordes de la pantalla para no tapar la mesa ni a los jugadores.
#    izquierda       : una fila por jugador (cartas, nombre, fichas, apuesta)
#    abajo-izquierda : mensaje de turno y botones de accion
#    abajo-derecha   : cartas comunitarias
#    arriba-derecha  : bote (POT)
# ---------------------------------------------------------------------------
const MARGEN_HUD := 14.0
const ANCHO_COL := 270.0
const ANCHO_DER := 330.0
const ARRIBA_COL := 58.0
const RESERVA_ABAJO := 150.0   # alto que dejan libre las acciones debajo de la columna


func _panel_hud() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.07, 0.82)
	sb.set_corner_radius_all(12)
	sb.set_border_width_all(2)
	sb.border_color = Color(1, 1, 1, 0.22)
	sb.set_content_margin_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 8
	p.add_theme_stylebox_override("panel", sb)
	return p


func _franja(color_borde: Color) -> StyleBoxFlat:
	var f := StyleBoxFlat.new()
	f.bg_color = Color(0, 0, 0, 0.72)
	f.content_margin_left = 12
	f.content_margin_right = 12
	f.content_margin_top = 5
	f.content_margin_bottom = 5
	f.border_color = color_borde
	f.border_width_left = 4
	return f


func _crear_hud() -> void:
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# --- Izquierda: columna de jugadores ---
	col_jugadores = VBoxContainer.new()
	col_jugadores.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col_jugadores.add_theme_constant_override("separation", 4)
	hud.add_child(col_jugadores)
	col_jugadores.position = Vector2(MARGEN_HUD, ARRIBA_COL)
	col_jugadores.custom_minimum_size = Vector2(ANCHO_COL, 0)

	# --- Abajo-derecha: cartas de la mesa ---
	var der := _panel_hud()
	hud.add_child(der)
	der.anchor_left = 1.0
	der.anchor_right = 1.0
	der.anchor_top = 1.0
	der.anchor_bottom = 1.0
	der.offset_left = -MARGEN_HUD - ANCHO_DER
	der.offset_right = -MARGEN_HUD
	der.offset_top = -MARGEN_HUD
	der.offset_bottom = -MARGEN_HUD
	der.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cartas_mesa.reparent(der, false)
	cartas_mesa.add_theme_constant_override("separation", 6)

	# --- Abajo-izquierda: mensaje de turno + acciones ---
	var centro := VBoxContainer.new()
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	centro.add_theme_constant_override("separation", 6)
	hud.add_child(centro)
	centro.anchor_left = 0.0
	centro.anchor_right = 1.0
	centro.anchor_top = 1.0
	centro.anchor_bottom = 1.0
	centro.offset_left = MARGEN_HUD
	centro.offset_right = -(MARGEN_HUD * 2.0 + ANCHO_DER)
	centro.offset_top = -MARGEN_HUD
	centro.offset_bottom = -MARGEN_HUD
	centro.grow_vertical = Control.GROW_DIRECTION_BEGIN
	lbl_mano.reparent(centro, false)
	lbl_mano.add_theme_stylebox_override("normal", _franja(Color(0.4, 0.8, 1.0, 0.9)))
	lbl_mano.add_theme_font_size_override("font_size", 16)
	lbl_mano.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl_mano.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	lbl_mensaje.reparent(centro, false)
	lbl_mensaje.add_theme_stylebox_override("normal", _franja(Color(1, 0.85, 0.3, 0.9)))
	lbl_mensaje.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl_mensaje.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn_ver.reparent(centro, false)
	btn_ver.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	btn_ver.custom_minimum_size = Vector2(220, 44)
	fila_botones.reparent(centro, false)
	fila_botones.alignment = BoxContainer.ALIGNMENT_BEGIN
	fila_botones.add_theme_constant_override("separation", 8)
	for b in [btn_fold, btn_igualar, btn_subir, btn_all_in]:
		(b as Button).custom_minimum_size = Vector2(100, 44)
		(b as Button).add_theme_font_size_override("font_size", 15)
	spin_subir.fijar_ancho_campo(76)
	spin_subir.step = Partida.PASO_APUESTA

	# Lo que quedaba en la escena original ya no se usa (todo se reubico arriba)
	$VBoxContainer/Centro.visible = false


func _texto_fondo() -> void:
	# D = quien reparte (dealer); SB y BB = las dos apuestas obligatorias (ciegas).
	var leyenda := "D dealer · SB ciega pequeña · BB ciega grande"
	if Config.modo == Config.Modo.CLASIFICATORIO:
		lbl_fondo.text = leyenda
	else:
		lbl_fondo.text = "%s  ·  Fondo: %s (tecla F)" % [leyenda, FondoEscenario.NOMBRES[tema_actual()]]


## Tecla F: cambia al siguiente fondo (solo en modo libre).
func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F:
		cambiar_fondo()


## Pasa al siguiente tema de fondo (tecla F, solo en modo libre).
func cambiar_fondo() -> void:
	if Config.modo == Config.Modo.CLASIFICATORIO:
		return
	Config.tema_fondo = (Config.tema_fondo + 1) % FondoEscenario.NOMBRES.size()
	fondo_escenario.tema = Config.tema_fondo
	_texto_fondo()


func _capa_vacia() -> Control:
	var capa := Control.new()
	capa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(capa)
	capa.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return capa


## Zona del escenario: todo lo que no ocupa la columna de jugadores.
func _escenario() -> Rect2:
	var x0 := MARGEN_HUD * 2.0 + ANCHO_COL
	return Rect2(x0, 0.0, size.x - x0, size.y)


## Centro y radios de la elipse de la mesa, centrada en el escenario.
func _geometria() -> Dictionary:
	var e := _escenario()
	var c := Vector2(e.position.x + e.size.x / 2.0, size.y * 0.565)
	var rx := clampf(e.size.x * 0.36, 200.0, 460.0)
	var ry := clampf(size.y * 0.16, 90.0, 140.0)
	return {"c": c, "r": Vector2(rx, ry)}


# ---------------------------------------------------------------------------
#  Camara: el escenario muestra al jugador en turno grande y al centro, con sus
#  vecinos (en el orden fijo de la mesa) a los lados, mas pequenos y atenuados.
#  Los demas no se dibujan como silueta: siguen en la columna de la izquierda.
#  Cada jugador tiene un "lugar" s = distancia (en asientos) al foco; al cambiar
#  el turno la camara se desliza de forma continua, sin saltos.
# ---------------------------------------------------------------------------

## Jugadores que siguen en la partida, en el orden fijo de la mesa. Al terminar
## la mano se siguen mostrando TODOS los que la jugaron (tambien los que se
## quedaron sin fichas y salen de la partida) hasta que se pulse «Siguiente
## mano»: asi se pueden ver sus cartas y entender que paso.
func _vivos() -> Array:
	if partida.fase == Partida.Fase.FIN_MANO and not _en_la_mano.is_empty():
		return _en_la_mano
	return _jugadores_en_partida()


func _jugadores_en_partida() -> Array:
	var v: Array = []
	for j in partida.jugadores:
		if j.en_partida:
			v.append(j)
	return v


## Un jugador solo se ve como eliminado cuando ya empezo la mano siguiente
## (hasta entonces se muestra normal, con sus cartas).
func _eliminado(j: Jugador) -> bool:
	return not j.en_partida and partida.fase != Partida.Fase.FIN_MANO


## Limite inferior del rango de lugares: con n par el rango es asimetrico
## (p. ej. n=4 -> lugares -1, 0, 1, 2) para que nadie quede justo en la costura.
func _lo(n: int) -> float:
	return floorf((n - 1) / 2.0) + 0.5


## Distancia circular d llevada al rango [-lo, n-lo).
func _envolver(d: float, n: int) -> float:
	var lo := _lo(n)
	return fposmod(d + lo, float(n)) - lo


## Lugar (distancia al foco) del jugador de rango `rango` entre `n` vivos.
func _lugar(rango: int, n: int) -> float:
	if n <= 1:
		return 0.0
	return _envolver(float(rango) - _cam, n)


func _set_cam(v: float) -> void:
	_cam = v
	_reposicionar()


## Apunta la camara al jugador en turno (o al ganador al terminar la mano).
func _apuntar_camara(actual: Jugador) -> void:
	var vivos := _vivos()
	var n := vivos.size()
	if n == 0:
		return
	var objetivo: Jugador = actual
	if objetivo == null and not ganadores.is_empty():
		objetivo = ganadores[0]
	if objetivo == null or not vivos.has(objetivo):
		objetivo = _foco if _foco != null and vivos.has(_foco) else vivos[0]
	_foco = objetivo
	var r := vivos.find(objetivo)
	if n != _cam_n:
		# Cambio el numero de jugadores (alguien salio): se recoloca sin animar
		_cam_n = n
		_cam = float(r)
		if _tween_cam != null and _tween_cam.is_valid():
			_tween_cam.kill()
		return
	var d := _envolver(float(r) - _cam, n)
	if absf(d) < 0.001:
		return
	if _tween_cam != null and _tween_cam.is_valid():
		_tween_cam.kill()
	_tween_cam = create_tween()
	_tween_cam.tween_method(_set_cam, _cam, _cam + d, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Pies de quien esta en el lugar `s`: el foco queda al fondo y al centro (detras
## de la mesa); los lugares lejanos se abren hacia los lados y bajan al frente.
func _pies_lugar(s: float, g: Dictionary) -> Vector2:
	var c: Vector2 = g["c"]
	var r: Vector2 = g["r"]
	var semi := _escenario().size.x * 0.46
	var t := clampf(s / 2.5, -1.0, 1.0)
	var curva := 1.0 - pow(absf(t), 2.6) # 1 en el centro, ~0 en los extremos
	var y := c.y + 70.0 - (70.0 + r.y * 1.15) * curva
	return Vector2(c.x + t * semi, y)


## El foco se ve mas grande; los lejanos, mas pequenos.
func _escala_lugar(s: float) -> float:
	return lerpf(1.15, 0.72, clampf(absf(s) / 2.5, 0.0, 1.0))


## Opacidad: los vecinos se atenuan, y quien esta lejos (o en la costura del
## giro) se desvanece en vez de aparecer de golpe.
func _alfa_lugar(s: float, n: int) -> float:
	var lo := _lo(n)
	var borde := clampf(minf(s + lo, (float(n) - lo) - s) / 0.5, 0.0, 1.0)
	var lejos := clampf(2.8 - absf(s), 0.0, 1.0)
	return borde * lejos * lerpf(1.0, 0.7, clampf(absf(s) / 2.0, 0.0, 1.0))


## true si el asiento esta detras de la mesa (la mesa tapa sus pies).
func _esta_atras(pies: Vector2, g: Dictionary) -> bool:
	var c: Vector2 = g["c"]
	return pies.y < c.y + 5.0


func _actualizar_posiciones() -> Dictionary:
	var g := _geometria()
	mesa_elipse.fijar(g["c"], g["r"])
	if ancla_bote != null:
		ancla_bote.position = g["c"]
	var vivos := _vivos()
	var n := vivos.size()
	for k in range(n):
		var s := _lugar(k, n)
		# Punto hacia el que vuelan fichas y cartas: el pecho de la silueta
		_pos_asiento[vivos[k]] = _pies_lugar(s, g) - Vector2(0, ALTO_SILUETA * 0.4 * _escala_lugar(s))
	return g


func _reposicionar() -> void:
	if partida == null or mesa_elipse == null:
		return
	var g := _actualizar_posiciones()
	var n := _vivos().size()
	for a in _asientos:
		_colocar(a["nodo"], a["rango"], n, g)
	_ordenar_capa(capa_atras)
	_ordenar_capa(capa_asientos)


## El asiento (info arriba + silueta abajo) se apoya por los pies en su lugar.
func _colocar(asiento: Control, rango: int, n: int, g: Dictionary) -> void:
	if not is_instance_valid(asiento):
		return
	var s := _lugar(rango, n)
	var pies: Vector2 = _pies_lugar(s, g)
	var escala: float = _escala_lugar(s)
	var alfa: float = _alfa_lugar(s, n)
	var mitad_ancho: float = asiento.size.x / 2.0
	pies.x = clampf(pies.x, mitad_ancho * escala, size.x - mitad_ancho * escala)
	pies.y = maxf(pies.y, asiento.size.y * escala + 4.0) # que la cabeza no se salga por arriba
	asiento.pivot_offset = Vector2(mitad_ancho, asiento.size.y)
	asiento.position = pies - Vector2(mitad_ancho, asiento.size.y)
	asiento.scale = Vector2.ONE * escala
	asiento.modulate.a = alfa
	asiento.visible = alfa > 0.02
	asiento.set_meta("pies_y", pies.y)
	# Al deslizarse la camara un asiento puede pasar de estar detras de la mesa a
	# estar delante: se cambia de capa para que la mesa le tape (o no) los pies.
	var capa: Control = capa_atras if _esta_atras(pies, g) else capa_asientos
	if asiento.get_parent() != capa:
		asiento.reparent(capa, false)


## Dentro de cada capa, el que esta mas abajo (mas cerca) se dibuja el ultimo.
func _ordenar_capa(capa: Control) -> void:
	var hijos: Array = capa.get_children()
	hijos.sort_custom(func(a: Node, b: Node): return float(a.get_meta("pies_y", 0.0)) < float(b.get_meta("pies_y", 0.0)))
	for i in range(hijos.size()):
		capa.move_child(hijos[i], i)


func _dibujar_asientos(actual: Jugador, fin: bool) -> void:
	_limpiar(capa_asientos)
	_limpiar(capa_atras)
	_asientos.clear()
	var vivos := _vivos()
	for k in range(vivos.size()):
		var j: Jugador = vivos[k]
		var tarjeta := _crear_tarjeta(j, actual, fin)
		tarjeta.modulate.a = 0.0 # hasta que se calcule su tamano
		capa_atras.add_child(tarjeta)
		_asientos.append({"nodo": tarjeta, "jugador": j, "rango": k})
		tarjeta.resized.connect(_reposicionar)
	_reposicionar()


# ---------------------------------------------------------------------------
#  Columna de jugadores (izquierda): una fila por jugador, como en los juegos de
#  poker. Se compacta sola segun cuantos haya (de 2 a 9).
#    - cartas boca abajo mientras no se puedan ver; boca arriba al final de la
#      mano, o las propias si es el unico humano / le toca y pulso "Ver mis cartas"
#    - retirados atenuados; los eliminados salen de la columna
# ---------------------------------------------------------------------------
func _alto_fila(n: int) -> float:
	return clampf(floorf((size.y - ARRIBA_COL - RESERVA_ABAJO) / float(maxi(n, 1))) - 4.0, 44.0, 74.0)


func _cartas_boca_arriba(j: Jugador, actual: Jugador, fin: bool) -> bool:
	if fin:
		return true
	if j.es_bot or _repartiendo:
		return false
	if _humanos == 1:
		return true
	return j == actual and viendo


func _dibujar_columna(actual: Jugador, fin: bool) -> void:
	_limpiar(col_jugadores)
	_filas.clear()
	var vivos := _vivos()
	var alto := _alto_fila(vivos.size())
	for j in vivos:
		var fila := _crear_fila(j, actual, fin, alto)
		col_jugadores.add_child(fila)
		_filas[j] = fila


func _crear_fila(j: Jugador, actual: Jugador, fin: bool, alto: float) -> PanelContainer:
	var es_ganador: bool = ganadores.has(j)
	var fila := PanelContainer.new()
	fila.custom_minimum_size = Vector2(ANCHO_COL, alto)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.08, 0.86)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(4)
	sb.content_margin_left = 10
	sb.border_width_left = 6
	sb.border_color = _color_de.get(j.nombre, Color(0.9, 0.72, 0.2)) # el mismo color que su silueta
	if j == actual:
		sb.bg_color = Color(0.28, 0.24, 0.04, 0.95)
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.shadow_color = Color(1, 0.9, 0.2, 0.5)
		sb.shadow_size = 8
	if es_ganador:
		sb.bg_color = Color(0.45, 0.34, 0.0, 0.95)
		sb.shadow_color = Color(1, 0.85, 0.3, 0.7)
		sb.shadow_size = 10
	fila.add_theme_stylebox_override("panel", sb)
	if not j.en_mano:
		fila.modulate = Color(1, 1, 1, 0.5) # retirado: atenuado

	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fila.add_child(h)

	# Cartas: boca abajo (reverso) o boca arriba
	var ch := alto - 12.0
	var tam := Vector2(ch * 0.7, ch)
	var cartas := HBoxContainer.new()
	cartas.add_theme_constant_override("separation", 3)
	cartas.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cartas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(cartas)
	if j.en_mano or (fin and j.mano.obtener_cartas().size() > 0):
		var arriba := _cartas_boca_arriba(j, actual, fin)
		for c in j.mano.obtener_cartas():
			cartas.add_child(CartaUI.crear(c, arriba, tam))
	else:
		cartas.custom_minimum_size = Vector2(tam.x * 2.0 + 3.0, 0) # que las filas no se muevan

	# Textos
	var fs := int(clampf(alto * 0.22, 12.0, 16.0))
	var textos := VBoxContainer.new()
	textos.add_theme_constant_override("separation", 0)
	textos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	textos.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	textos.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(textos)

	var nombre := j.nombre
	var roles: Array = []
	if j == partida.dealer:
		roles.append("D")
	if j == partida.jugador_ciega_pequena:
		roles.append("SB")
	if j == partida.jugador_ciega_grande:
		roles.append("BB")
	var l1 := Label.new()
	l1.text = nombre
	l1.clip_text = true
	l1.add_theme_font_size_override("font_size", fs)
	l1.add_theme_color_override("font_color", Color.YELLOW if j == actual else (Color(1, 0.9, 0.5) if es_ganador else Color.WHITE))
	textos.add_child(l1)

	var l2 := Label.new()
	l2.text = "Fichas %d" % j.fichas
	l2.add_theme_font_size_override("font_size", fs - 1)
	l2.add_theme_color_override("font_color", Color(1, 0.88, 0.4))
	textos.add_child(l2)

	if alto >= 56.0:
		var l3 := HBoxContainer.new()
		l3.add_theme_constant_override("separation", 6)
		l3.mouse_filter = Control.MOUSE_FILTER_IGNORE
		textos.add_child(l3)
		if not roles.is_empty():
			var lr := Label.new()
			lr.text = " ".join(roles)
			lr.add_theme_font_size_override("font_size", fs - 2)
			lr.add_theme_color_override("font_color", Color(0.5, 0.85, 1.0))
			l3.add_child(lr)
		var lb := Label.new()
		lb.text = _estado_texto(j, es_ganador)
		lb.add_theme_font_size_override("font_size", fs - 2)
		lb.add_theme_color_override("font_color", Color(1, 0.35, 0.3) if _hay_apuesta(j) else Color(0.7, 0.9, 1))
		l3.add_child(lb)
	else:
		# Fila compacta: roles y apuesta se unen a la linea de fichas
		var extra := ""
		if not roles.is_empty():
			extra += "  " + " ".join(roles)
		if _hay_apuesta(j):
			extra += "  ▸%d" % j.apuesta_actual
		l2.text += extra
	return fila


## true si el jugador tiene una apuesta en juego (al terminar la mano ya se repartio).
func _hay_apuesta(j: Jugador) -> bool:
	return j.apuesta_actual > 0 and j.en_mano and partida.fase != Partida.Fase.FIN_MANO


## Texto de estado de una fila: apuesta (en rojo) o lo ultimo que hizo.
func _estado_texto(j: Jugador, es_ganador: bool) -> String:
	if es_ganador:
		return "GANADOR"
	if not j.en_partida:
		return "Sin fichas"
	if not j.en_mano:
		return "Retirado"
	if j.esta_all_in():
		return "ALL-IN %d" % j.apuesta_actual
	if _hay_apuesta(j):
		return "Apuesta %d" % j.apuesta_actual
	if _accion_texto.has(j):
		return String(_accion_texto[j])
	return ""


## Un asiento por jugador, como en el dibujo: arriba un cuadro de informacion
## (nombre, fichas, ultima accion, apuesta) y debajo la silueta grande de la
## persona, que es la que reacciona a cada accion. El cuadro se resalta si es su
## turno y se atenua si ya no juega.
func _crear_tarjeta(j: Jugador, actual: Jugador, fin: bool) -> Control:
	var es_ganador: bool = ganadores.has(j)
	var asiento: VBoxContainer = VBoxContainer.new()
	asiento.add_theme_constant_override("separation", 12) # aire para que salte sin tapar el cuadro
	asiento.alignment = BoxContainer.ALIGNMENT_END
	asiento.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# ---- Cuadro de informacion ----
	var info: PanelContainer = PanelContainer.new()
	info.custom_minimum_size = Vector2(104, 0)
	info.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var estilo: StyleBoxFlat = StyleBoxFlat.new()
	estilo.set_corner_radius_all(10)
	estilo.set_content_margin_all(5)
	estilo.set_border_width_all(2)
	estilo.bg_color = Color(0.03, 0.05, 0.05, 0.85)
	estilo.border_color = Color(1, 1, 1, 0.2)
	estilo.shadow_color = Color(0, 0, 0, 0.5)
	estilo.shadow_size = 6
	estilo.shadow_offset = Vector2(0, 3)
	if j == actual:
		estilo.bg_color = Color(0.3, 0.26, 0.03, 0.92)
		estilo.border_color = Color.YELLOW
		estilo.shadow_color = Color(1, 0.9, 0.2, 0.55)
		estilo.shadow_size = 14
		estilo.shadow_offset = Vector2.ZERO
	if es_ganador:
		estilo.bg_color = Color(0.5, 0.38, 0.0, 0.94)
		estilo.border_color = Color(1, 0.85, 0.3)
		estilo.set_border_width_all(4)
		estilo.shadow_color = Color(1, 0.85, 0.3, 0.7)
		estilo.shadow_size = 16
		estilo.shadow_offset = Vector2.ZERO
	info.add_theme_stylebox_override("panel", estilo)
	if _eliminado(j) or not j.en_mano:
		info.modulate = Color(1, 1, 1, 0.6)
	asiento.add_child(info)

	var col: VBoxContainer = VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	info.add_child(col)
	var nombre: String = j.nombre
	if j == partida.dealer:
		nombre += " (D)"
	var l1: Label = Label.new()
	l1.text = nombre
	l1.add_theme_font_size_override("font_size", 14)
	l1.clip_text = true
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l1)
	var l3: Label = Label.new()
	l3.text = _estado_texto(j, es_ganador)
	if l3.text.begins_with("Apuesta") and _accion_texto.has(j):
		l3.text = String(_accion_texto[j])
	l3.add_theme_font_size_override("font_size", 12)
	l3.add_theme_color_override("font_color", Color(0.7, 0.9, 1))
	l3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l3)
	if j == actual:
		l1.add_theme_color_override("font_color", Color.YELLOW)
	elif es_ganador:
		l1.add_theme_color_override("font_color", Color(1, 0.9, 0.5))

	# ---- Silueta ----
	var avatar: AvatarUI = AvatarUI.crear(j.nombre, _color_de.get(j.nombre, Color(0.9, 0.72, 0.2)), ALTO_SILUETA)
	avatar.es_dealer = j == partida.dealer
	avatar.aplicar_aspecto(_aspecto_de.get(j.nombre, {}))
	asiento.add_child(avatar)

	# Animacion en curso de su ultima accion (si fue hace poco)
	var tipo_anim: int = -1
	var pasado: float = 0.0
	if _anim_inicio.has(j):
		var datos: Dictionary = _anim_inicio[j]
		pasado = (Time.get_ticks_msec() - int(datos["t0"])) / 1000.0
		if pasado < AvatarUI.duracion(int(datos["tipo"])):
			tipo_anim = int(datos["tipo"])
	if _eliminado(j):
		avatar.estado = AvatarUI.Estado.ELIMINADO
	elif not j.en_mano and tipo_anim != Partida.TipoAccion.FOLD:
		avatar.estado = AvatarUI.Estado.RETIRADO # (si se esta retirando ahora, lo anima)
	# Prioridad: ganador > accion reciente > su turno. Se llaman despues de que
	# el avatar este en el arbol (los tweens lo necesitan).
	if es_ganador:
		avatar.animar_ganador.call_deferred()
	elif tipo_anim >= 0:
		avatar.animar.call_deferred(tipo_anim, pasado)
	elif j == actual:
		avatar.animar_turno.call_deferred()
	return asiento


# ---------------------------------------------------------------------------
#  Efectos: acciones, fichas que vuelan y reparto
# ---------------------------------------------------------------------------
func _on_accion(j: Jugador, tipo: int, monto: int) -> void:
	match tipo:
		Partida.TipoAccion.FOLD: _accion_texto[j] = "Se retira"
		Partida.TipoAccion.IGUALAR:
			_accion_texto[j] = ("Iguala %d" % monto) if monto > 0 else "Pasa"
		Partida.TipoAccion.SUBIR: _accion_texto[j] = "Sube a %d" % j.apuesta_actual
		Partida.TipoAccion.ALL_IN: _accion_texto[j] = "ALL-IN %d" % monto
	_anim_inicio[j] = {"tipo": tipo, "t0": Time.get_ticks_msec()}
	if monto > 0:
		_volar_fichas(j, monto)


## De donde salen (o adonde llegan) fichas y cartas de un jugador: de su silueta
## si se ve en el escenario y, si no, de su fila en la columna de la izquierda.
func _origen_de(j: Jugador) -> Vector2:
	var vivos := _vivos()
	var k := vivos.find(j)
	if k >= 0 and _alfa_lugar(_lugar(k, vivos.size()), vivos.size()) > 0.3:
		return _pos_asiento[j]
	if _filas.has(j) and is_instance_valid(_filas[j]):
		var f: Control = _filas[j]
		return f.global_position - global_position + Vector2(f.size.x * 0.2, f.size.y * 0.5)
	return _pos_asiento.get(j, mesa_elipse.centro)


## Una ficha sale del asiento del jugador y viaja hasta el bote.
func _volar_fichas(j: Jugador, monto: int) -> void:
	if capa_efectos == null or not _pos_asiento.has(j):
		return
	var ficha: FichaUI = FichaUI.crear(Color(0.8, 0.2, 0.2) if monto < 200 else Color(0.15, 0.15, 0.15), 22.0)
	capa_efectos.add_child(ficha)
	var origen: Vector2 = _origen_de(j) - Vector2(11, 11)
	var destino: Vector2 = mesa_elipse.centro - Vector2(11, 11)
	ficha.position = origen
	var t: Tween = ficha.create_tween()
	t.tween_property(ficha, "position", destino, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(ficha, "modulate:a", 0.0, 0.15)
	t.tween_callback(ficha.queue_free)


## Cartas boca abajo que salen del centro hacia cada asiento (de a una por vuelta).
func _repartir_animacion() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_inside_tree() or capa_efectos == null:
		return
	var origen: Vector2 = mesa_elipse.centro
	var tam: Vector2 = TAM_MINI * 0.9
	var k: int = 0
	# Todas las cartas deben llegar antes de que termine el reparto.
	var total_cartas: int = 0
	for j in partida.jugadores:
		if j.en_partida and _pos_asiento.has(j):
			total_cartas += 2
	var paso_carta: float = clampf((retardo_reparto - 1.0) / maxf(total_cartas, 1), 0.05, 0.22)
	for _ronda in range(2):
		for j in partida.jugadores:
			if not j.en_partida or not _pos_asiento.has(j):
				continue
			var dorso: CartaUI = CartaUI.crear(Carta.new(2, "picas"), false, tam)
			capa_efectos.add_child(dorso)
			dorso.position = origen - tam / 2.0
			dorso.modulate.a = 0.0
			var destino: Vector2 = _origen_de(j) - tam / 2.0
			var t: Tween = dorso.create_tween()
			t.tween_property(dorso, "modulate:a", 1.0, 0.05).set_delay(k * paso_carta)
			t.tween_property(dorso, "position", destino, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			t.tween_interval(0.25)
			t.tween_property(dorso, "modulate:a", 0.0, 0.2)
			t.tween_callback(dorso.queue_free)
			k += 1


func _animar_aparicion(nodo: Control, retraso: float = 0.0) -> void:
	nodo.pivot_offset = nodo.custom_minimum_size / 2
	nodo.modulate.a = 0.0
	nodo.scale = Vector2(0.5, 0.5)
	var t: Tween = nodo.create_tween().set_parallel(true)
	t.tween_property(nodo, "modulate:a", 1.0, 0.25).set_delay(retraso)
	t.tween_property(nodo, "scale", Vector2.ONE, 0.3).set_delay(retraso) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## El bote "salta" cuando sube.
func _pulso(nodo: Control) -> void:
	if _tween_bote != null and _tween_bote.is_valid():
		_tween_bote.kill()
	nodo.pivot_offset = nodo.size / 2
	nodo.scale = Vector2.ONE
	_tween_bote = nodo.create_tween()
	_tween_bote.tween_property(nodo, "scale", Vector2(1.25, 1.25), 0.12)
	_tween_bote.tween_property(nodo, "scale", Vector2.ONE, 0.2)
# ---------------------------------------------------------------------------
#  Ayudas
# ---------------------------------------------------------------------------
func _limpiar(contenedor: Control) -> void:
	for h in contenedor.get_children():
		contenedor.remove_child(h)
		h.queue_free()
