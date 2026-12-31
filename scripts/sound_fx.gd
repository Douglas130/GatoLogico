class_name SoundFx
extends Node
## Toca os sons próprios sintetizados em assets/sounds/*.wav e a música de
## fundo em loop. Usa pequenos pools de AudioStreamPlayer para sobreposição.

const SOUND_PATHS := {
	"mark_x": "res://assets/sounds/mark_x.wav",
	"erase_x": "res://assets/sounds/erase_x.wav",
	"cat_correct": "res://assets/sounds/cat_correct.wav",
	"cat_wrong": "res://assets/sounds/cat_wrong.wav",
	"victory": "res://assets/sounds/victory.wav",
	"button": "res://assets/sounds/button.wav",
	"line_complete": "res://assets/sounds/line_complete.wav",
	"reveal": "res://assets/sounds/reveal.wav",
	"answer_right": "res://assets/sounds/answer_right.wav",
	"answer_wrong": "res://assets/sounds/answer_wrong.wav",
	"life_lost": "res://assets/sounds/life_lost.wav",
}
const MUSIC_PATH := "res://assets/sounds/music_loop.wav"

const BASE_DB := {
	"mark_x": -10.0,
	"erase_x": -6.0,
	"cat_correct": -5.0,
	"cat_wrong": -7.0,
	"victory": -3.0,
	"button": -8.0,
	"line_complete": -4.0,
	"reveal": -4.0,
	"answer_right": -5.0,
	"answer_wrong": -7.0,
	"life_lost": -5.0,
}

const POOL_SIZE := {
	"mark_x": 4,
}

var _players: Dictionary = {}
var _next_index: Dictionary = {}
var _music_player: AudioStreamPlayer = null
var _rng := RandomNumberGenerator.new()
var sfx_enabled: bool = true
var music_enabled: bool = true
# Compatibilidade com código antigo: enabled liga/desliga apenas efeitos.
var enabled: bool = true:
	set(value):
		enabled = value
		sfx_enabled = value

func _ready() -> void:
	_rng.randomize()
	for key in SOUND_PATHS.keys():
		var path: String = String(SOUND_PATHS[key])
		var stream: AudioStream = load(path) as AudioStream
		if stream == null:
			push_warning("Gato Lógico: som não carregado: %s" % path)
			continue
		var count: int = int(POOL_SIZE.get(key, 1))
		var pool: Array = []
		for i in range(count):
			var player := AudioStreamPlayer.new()
			player.stream = stream
			player.bus = "Master"
			add_child(player)
			pool.append(player)
		_players[key] = pool
		_next_index[key] = 0
	_setup_music()

func _setup_music() -> void:
	if not ResourceLoader.exists(MUSIC_PATH):
		return
	var stream: AudioStream = load(MUSIC_PATH) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamWAV:
		var wav: AudioStreamWAV = stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		# O WAV tem 1 canal e 2 bytes por amostra; loop_end em frames.
		var frames: int = maxi(1, int(wav.data.size() / 2))
		wav.loop_begin = 0
		wav.loop_end = frames
	_music_player = AudioStreamPlayer.new()
	_music_player.stream = stream
	_music_player.bus = "Master"
	_music_player.volume_db = -17.0
	add_child(_music_player)
	if music_enabled:
		start_music()

func configure(settings: Dictionary) -> void:
	sfx_enabled = bool(settings.get("sounds", true))
	enabled = sfx_enabled
	set_music_enabled(bool(settings.get("music", true)))

func set_sfx_enabled(value: bool) -> void:
	sfx_enabled = value
	enabled = value

func set_music_enabled(value: bool) -> void:
	music_enabled = value
	if _music_player == null:
		return
	if value:
		start_music()
	else:
		_music_player.stop()

func start_music() -> void:
	if _music_player == null or not music_enabled:
		return
	if not _music_player.playing:
		_music_player.play()

func stop_music() -> void:
	if _music_player != null and _music_player.playing:
		_music_player.stop()

func play(sound_name: String, pitch_scale: float = 1.0, volume_offset_db: float = 0.0) -> void:
	if not sfx_enabled or not enabled or not _players.has(sound_name):
		return
	var pool: Array = _players[sound_name]
	var idx: int = int(_next_index.get(sound_name, 0)) % pool.size()
	_next_index[sound_name] = (idx + 1) % pool.size()
	var player: AudioStreamPlayer = pool[idx]
	player.pitch_scale = clampf(pitch_scale, 0.5, 2.0)
	player.volume_db = float(BASE_DB.get(sound_name, -6.0)) + volume_offset_db
	player.play()

func play_mark_x(pitch_scale: float = -1.0) -> void:
	var p: float = _rng.randf_range(0.92, 1.09) if pitch_scale < 0.0 else pitch_scale
	play("mark_x", p)

func play_button() -> void:
	play("button", _rng.randf_range(0.96, 1.04))

func sounds_present() -> bool:
	for key in SOUND_PATHS.keys():
		if not FileAccess.file_exists(String(SOUND_PATHS[key])):
			return false
	return FileAccess.file_exists(MUSIC_PATH)
