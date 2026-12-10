class_name Sonido
extends Node
## Sonido del juego, todo sintetizado por codigo (sin archivos de audio):
## redoble de tambor, disparo, clic del gatillo, cartas, silbato de caida, fanfarria
## y una musica de fondo alegre y bajita que se puede apagar desde el menu.
## Es un nodo unico que vive en la raiz del arbol y sobrevive al cambio de escena.

const TASA := 22050
const TASA_MUSICA := 11025
const VOL_BASE_DB := -9.0                  # nivel de la musica respecto a los efectos (con el volumen general al 100 %)

static var instancia: Sonido = null
static var musica_activa: bool = true       # preferencia del jugador (menu)
static var volumen: float = 1.0             # volumen GENERAL (musica y efectos a la vez), 0..1 (menu desplegable)

var _sfx: Dictionary = {}
var _musica_stream: AudioStreamWAV
var _musica: AudioStreamPlayer
var _rng := RandomNumberGenerator.new()


## Devuelve el nodo unico de sonido, creandolo en la raiz si hace falta.
static func obtener(arbol: SceneTree) -> Sonido:
	if instancia == null or not is_instance_valid(instancia):
		instancia = Sonido.new()
		instancia.name = "Sonido"
		arbol.root.add_child.call_deferred(instancia)
	return instancia


func _init() -> void:
	_rng.seed = 7


func _ready() -> void:
	precargar()
	_musica = AudioStreamPlayer.new()
	_aplicar_volumen()
	add_child(_musica)
	if musica_activa:
		iniciar_musica()


# ---------------------------------------------------------------------------
#  API
# ---------------------------------------------------------------------------

func iniciar_musica() -> void:
	if _musica == null:
		return
	if _musica_stream == null:
		_musica_stream = _crear_musica()
	_musica.stream = _musica_stream
	if musica_activa and not _musica.playing:
		_musica.play()


func fijar_volumen(v: float) -> void:
	volumen = clampf(v, 0.0, 1.0)
	_aplicar_volumen()


## El volumen general se aplica al bus Master: baja a la vez la musica, el redoble, el
## disparo y todos los demas efectos (un solo control para todo).
func _aplicar_volumen() -> void:
	if _musica != null:
		_musica.volume_db = VOL_BASE_DB
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(bus, volumen <= 0.001)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volumen, 0.001)))


func fijar_musica(si: bool) -> void:
	musica_activa = si
	if _musica == null:
		return
	if si:
		iniciar_musica()
	else:
		_musica.stop()


## Genera todos los efectos de una vez (evita tirones la primera vez que suenan).
func precargar() -> void:
	for n in ["bang", "clic", "redoble", "carta", "silbato", "fanfarria", "golpe"]:
		if not _sfx.has(n):
			_sfx[n] = _crear_sfx(n)
	if _musica_stream == null:
		_musica_stream = _crear_musica()


func tocar(nombre: String, volumen_db: float = 0.0) -> void:
	if not is_inside_tree():
		return
	if not _sfx.has(nombre):
		_sfx[nombre] = _crear_sfx(nombre)
	var p := AudioStreamPlayer.new()
	p.stream = _sfx[nombre]
	p.volume_db = volumen_db
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


## Duracion en segundos del efecto (para sincronizar la escena).
func duracion(nombre: String) -> float:
	if not _sfx.has(nombre):
		_sfx[nombre] = _crear_sfx(nombre)
	return (_sfx[nombre] as AudioStreamWAV).get_length()


# ---------------------------------------------------------------------------
#  Sintesis
# ---------------------------------------------------------------------------

## Convierte las muestras en un AudioStreamWAV, normalizadas a `pico` para que todos
## los sonidos tengan un nivel comparable y se oigan bien.
static func _a_stream(datos: PackedFloat32Array, tasa: int, bucle: bool = false, pico: float = 0.9) -> AudioStreamWAV:
	var mx := 0.0001
	for v in datos:
		mx = maxf(mx, absf(v))
	var g := pico / mx
	for i in datos.size():
		datos[i] *= g
	var bytes := PackedByteArray()
	bytes.resize(datos.size() * 2)
	for i in datos.size():
		bytes.encode_s16(i * 2, int(clampf(datos[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = tasa
	s.stereo = false
	s.data = bytes
	if bucle:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = datos.size()
	return s


func _crear_sfx(nombre: String) -> AudioStreamWAV:
	match nombre:
		"bang": return _a_stream(_bang(), TASA)
		"clic": return _a_stream(_clic(), TASA)
		"redoble": return _a_stream(_redoble(2.6), TASA)
		"carta": return _a_stream(_carta(), TASA)
		"silbato": return _a_stream(_silbato(), TASA)
		"fanfarria": return _a_stream(_fanfarria(), TASA)
		"golpe": return _a_stream(_golpe(), TASA)
	return _a_stream(PackedFloat32Array([0.0]), TASA)


func _bang() -> PackedFloat32Array:
	var n := int(TASA * 0.7)
	var d := PackedFloat32Array()
	d.resize(n)
	var fase := 0.0
	var lp := 0.0
	for i in n:
		var t := float(i) / TASA
		var ruido := _rng.randf_range(-1.0, 1.0)
		lp += (ruido - lp) * 0.35
		var f := 40.0 + 140.0 * exp(-t * 14.0)
		fase += TAU * f / TASA
		var v := lp * exp(-t * 9.0) * 1.2 + sin(fase) * exp(-t * 7.0) * 0.9 + ruido * exp(-t * 60.0) * 0.8
		d[i] = tanh(v * 1.4) * 0.9
	return d


func _clic() -> PackedFloat32Array:
	var n := int(TASA * 0.22)
	var d := PackedFloat32Array()
	d.resize(n)
	for i in n:
		var t := float(i) / TASA
		var v := 0.0
		v += _rng.randf_range(-1.0, 1.0) * exp(-t * 400.0) * 0.7
		var t2 := t - 0.07
		if t2 > 0.0:
			v += sin(TAU * 1900.0 * t2) * exp(-t2 * 90.0) * 0.5 + _rng.randf_range(-1.0, 1.0) * exp(-t2 * 300.0) * 0.4
		d[i] = v * 0.8
	return d


func _golpe() -> PackedFloat32Array:                 # el cuerpo cae de la silla
	var n := int(TASA * 0.35)
	var d := PackedFloat32Array()
	d.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / TASA
		lp += (_rng.randf_range(-1.0, 1.0) - lp) * 0.12
		d[i] = (sin(TAU * 85.0 * t) * exp(-t * 14.0) * 0.9 + lp * exp(-t * 18.0) * 0.8)
	return d


func _carta() -> PackedFloat32Array:
	var n := int(TASA * 0.12)
	var d := PackedFloat32Array()
	d.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / TASA
		var r := _rng.randf_range(-1.0, 1.0)
		lp += (r - lp) * 0.5
		d[i] = (r - lp) * exp(-t * 45.0) * 0.55
	return d


## Silbato de caida: baja de agudo a grave (tono comico).
func _silbato() -> PackedFloat32Array:
	var n := int(TASA * 0.8)
	var d := PackedFloat32Array()
	d.resize(n)
	var fase := 0.0
	for i in n:
		var t := float(i) / TASA
		var f := 1500.0 - 1100.0 * (t / 0.8)
		fase += TAU * f / TASA
		var vib := 1.0 + 0.04 * sin(TAU * 7.0 * t)
		d[i] = sin(fase * vib) * 0.4 * minf(1.0, t * 40.0) * (1.0 - t / 0.8)
	return d


func _fanfarria() -> PackedFloat32Array:
	var notas := [60, 64, 67, 72, 67, 72]
	var inicio := [0.0, 0.14, 0.28, 0.42, 0.62, 0.78]
	var largo := [0.14, 0.14, 0.14, 0.2, 0.16, 0.7]
	var n := int(TASA * 1.6)
	var d := PackedFloat32Array()
	d.resize(n)
	for k in notas.size():
		var f := 440.0 * pow(2.0, (notas[k] - 69) / 12.0)
		var i0 := int(inicio[k] * TASA)
		var ln := int(largo[k] * TASA)
		for i in ln:
			if i0 + i >= n:
				break
			var t := float(i) / TASA
			var env := minf(1.0, t * 80.0) * exp(-t * 3.0) * (1.0 if i < ln - 200 else float(ln - i) / 200.0)
			d[i0 + i] += (sin(TAU * f * t) + 0.4 * sin(TAU * 2.0 * f * t) + 0.2 * sin(TAU * 3.0 * f * t)) * env * 0.3
	return d


## Redoble de tambor que acelera y sube de volumen durante `seg` segundos.
func _redoble(seg: float) -> PackedFloat32Array:
	var n := int(TASA * seg)
	var d := PackedFloat32Array()
	d.resize(n)
	var t_golpe := 0.0
	while t_golpe < seg - 0.05:
		var u := t_golpe / seg
		var amp := 0.25 + 0.65 * u
		var i0 := int(t_golpe * TASA)
		var ln := int(0.09 * TASA)
		var lp := 0.0
		for i in ln:
			if i0 + i >= n:
				break
			var t := float(i) / TASA
			var r := _rng.randf_range(-1.0, 1.0)
			lp += (r - lp) * 0.4
			d[i0 + i] += (lp * 0.8 + sin(TAU * 150.0 * t) * 0.6) * exp(-t * 38.0) * amp
		t_golpe += lerpf(0.13, 0.035, u * u)
	for i in n:
		d[i] = tanh(d[i] * 1.2) * 0.85
	return d


## Musica de fondo relajada y alegre (estilo bossa/ukelele): bajo suave, rasgueo ligero a
## contratiempo y melodia tipo marimba en do mayor. Progresion I-vi-IV-V, 8 compases a
## 100 bpm, en bucle.
func _crear_musica() -> AudioStreamWAV:
	var bpm := 100.0
	var corchea := 60.0 / bpm / 2.0
	var compases := 8
	var n := int(corchea * 8.0 * compases * TASA_MUSICA)
	var d := PackedFloat32Array()
	d.resize(n)
	var raices := [48, 45, 53, 43, 48, 45, 53, 43]                     # do, la, fa, sol (graves)
	var menor := [false, true, false, false, false, true, false, false]
	var melodia := [
		[76, 0, 79, 0, 76, 0, 74, 72],
		[69, 0, 72, 0, 74, 0, 72, 0],
		[72, 0, 77, 0, 76, 0, 72, 0],
		[74, 0, 79, 0, 77, 0, 74, 0],
		[76, 0, 79, 0, 84, 0, 79, 0],
		[81, 0, 79, 0, 76, 0, 72, 0],
		[77, 0, 76, 0, 72, 0, 69, 0],
		[74, 0, 71, 0, 67, 0, 0, 0],
	]
	for c in compases:
		var raiz: int = raices[c]
		var tercera := 3 if menor[c] else 4
		for e in 8:
			var t0 := (c * 8 + e) * corchea
			if e == 0:                                                    # bajo suave en el primer tiempo
				_nota(d, t0, raiz - 12 + 12 * int(raiz < 45), corchea * 2.6, 0.26, 0.0, 4.0)
			elif e == 4:                                                  # y la quinta en el tercero
				_nota(d, t0, raiz + 7 - 12 + 12 * int(raiz < 45), corchea * 2.2, 0.2, 0.0, 5.0)
			if e == 3 or e == 7:                                          # rasgueo ligero en 2 y 4
				for iv in [0, tercera, 7]:
					_nota(d, t0, raiz + 12 + iv, corchea * 1.2, 0.06, 0.0, 12.0)
			var m: int = melodia[c][e]
			if m > 0:
				_nota(d, t0, m - 12 if m > 80 else m, corchea * 2.2, 0.14, 0.3, 4.2)
	return _a_stream(d, TASA_MUSICA, true, 0.75)


## Suma una nota con ataque rapido y caida exponencial (sonido de marimba/pizzicato).
func _nota(d: PackedFloat32Array, t0: float, midi: int, largo: float, amp: float, arm2: float, caida: float) -> void:
	var f := 440.0 * pow(2.0, (midi - 69) / 12.0)
	var i0 := int(t0 * TASA_MUSICA)
	var ln := int(largo * TASA_MUSICA)
	for i in ln:
		var k := i0 + i
		if k >= d.size():
			k -= d.size()                                                 # envuelve para que el bucle no corte
		var t := float(i) / TASA_MUSICA
		var env := minf(1.0, t * 150.0) * exp(-t * caida)
		d[k] += (sin(TAU * f * t) + arm2 * sin(TAU * 2.0 * f * t)) * env * amp
