extends Node
## Autoload de efectos de sonido. Todos los sonidos se generan por código al
## arrancar (ondas simples con envolvente), así que el proyecto no necesita
## archivos de audio. Para reemplazar uno, pon un .wav u .ogg con el mismo
## nombre en res://audio/ (por ejemplo audio/stamp_allow.wav).
##
## Los sonidos de decisión dependen solo del botón pulsado, nunca de si la
## decisión fue correcta.

const AUDIO_DIR := "res://audio/"
const AUDIO_EXTENSIONS := ["wav", "ogg"]
const MIX_RATE := 22050
const VOICES := 6
const VOLUME_DB := -6.0

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next_player := 0


func _ready() -> void:
	for index in VOICES:
		var player := AudioStreamPlayer.new()
		player.volume_db = VOLUME_DB
		add_child(player)
		_players.append(player)
	_streams = {
		"stamp_allow": _stamp(1.0),
		"stamp_block": _stamp(0.75),
		"mail": _blip([880.0, 1320.0], 0.07),
		"click": _blip([1500.0], 0.025),
		"day_end": _blip([523.0, 659.0, 784.0], 0.11),
		"dismissed": _buzzer(),
	}


## Al cerrar el juego se detiene lo que suena, para no dejar sonidos sueltos.
func _exit_tree() -> void:
	for player in _players:
		player.stop()
		player.stream = null
	_streams.clear()


## Reproduce un sonido por nombre. "pitch" varía un poco el tono para que
## los sellos repetidos no suenen idénticos.
func play(sound_name: String, pitch: float = 1.0) -> void:
	var stream := _find_stream(sound_name)
	if stream == null or _players.is_empty():
		return
	var player := _players[_next_player]
	_next_player = (_next_player + 1) % _players.size()
	player.stream = stream
	player.pitch_scale = pitch
	player.play()


func _find_stream(sound_name: String) -> AudioStream:
	for extension in AUDIO_EXTENSIONS:
		var path: String = AUDIO_DIR + sound_name + "." + extension
		if ResourceLoader.exists(path):
			return load(path)
	return _streams.get(sound_name)


## Golpe de sello: ruido corto y un tono grave que cae, más un chasquido.
## "tone" sube o baja el golpe (PERMITIR suena algo más agudo que BLOQUEAR).
static func _stamp(tone: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var length := int(MIX_RATE * 0.22)
	var samples := PackedFloat32Array()
	samples.resize(length)
	var phase := 0.0
	for i in length:
		var t := float(i) / MIX_RATE
		var frequency := (140.0 - 260.0 * t) * tone
		phase += TAU * maxf(frequency, 40.0) / MIX_RATE
		var thump := sin(phase) * exp(-t * 22.0)
		var noise := rng.randf_range(-1.0, 1.0) * exp(-t * 60.0)
		var snap := rng.randf_range(-1.0, 1.0) * (1.0 if t < 0.004 else 0.0)
		samples[i] = thump * 0.9 + noise * 0.45 + snap * 0.5
	return _to_wav(samples)


## Notas cortas de onda cuadrada suave, una tras otra.
static func _blip(notes: Array, note_length: float) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	for frequency in notes:
		var length := int(MIX_RATE * note_length)
		for i in length:
			var t := float(i) / MIX_RATE
			var envelope := minf(t / 0.003, 1.0) * exp(-t * 18.0)
			var wave := signf(sin(TAU * frequency * t)) * 0.35 + sin(TAU * frequency * t) * 0.4
			samples.append(wave * envelope * 0.6)
	return _to_wav(samples)


## Zumbido descendente para el despido.
static func _buzzer() -> AudioStreamWAV:
	var length := int(MIX_RATE * 0.7)
	var samples := PackedFloat32Array()
	samples.resize(length)
	var phase := 0.0
	for i in length:
		var t := float(i) / MIX_RATE
		phase += TAU * (220.0 - 110.0 * t) / MIX_RATE
		var envelope := minf(t / 0.01, 1.0) * (1.0 - t / 0.7)
		samples[i] = signf(sin(phase)) * 0.3 * envelope
	return _to_wav(samples)


static func _to_wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		data.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav
