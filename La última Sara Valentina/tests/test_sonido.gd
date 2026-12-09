extends SceneTree
## Genera cada sonido, mide cuanto tarda y los guarda como .wav para revisarlos.
const SALIDA := "/tmp/claude-0/-home-claude/759de19f-05b5-5084-b3da-126f9f7ee3ba/scratchpad/snd/"
func _init() -> void:
	DirAccess.make_dir_recursive_absolute(SALIDA)
	var s := Sonido.new()
	for n in ["bang", "clic", "redoble", "carta", "silbato", "fanfarria", "golpe"]:
		var t0 := Time.get_ticks_msec()
		var st: AudioStreamWAV = s._crear_sfx(n)
		print(n, " ", Time.get_ticks_msec() - t0, " ms, dur=", st.get_length())
		st.save_to_wav(SALIDA + n + ".wav")
	var t0 := Time.get_ticks_msec()
	var m: AudioStreamWAV = s._crear_musica()
	print("musica ", Time.get_ticks_msec() - t0, " ms, dur=", m.get_length())
	m.save_to_wav(SALIDA + "musica.wav")
	quit()
