class_name SoundFx
extends Node
## Toca os sons próprios sintetizados em assets/sounds/*.wav e a rádio/música
## de fundo. Usa pequenos pools de AudioStreamPlayer para sobreposição.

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
const RADIO_DIR := "res://assets/radio"
const RADIO_EXTENSIONS := [".ogg", ".mp3", ".wav"]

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
var _radio_player: AudioStreamPlayer = null
var _radio_playlist: Array = []
var _radio_index: int = 0
var _radio_base_db: float = -14.0
var _radio_ducked: bool = false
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
			push_warning("Miatriz: som não carregado: %s" % path)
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
	_setup_radio()
	if not _radio_playlist.is_empty():
		return
	# Fallback: música única em loop.
	if not ResourceLoader.exists(MUSIC_PATH):
		return
	var stream: AudioStream = load(MUSIC_PATH) as AudioStream
	if stream == null:
		return
	if stream is AudioStreamWAV:
		var wav: AudioStreamWAV = stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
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

func _setup_radio() -> void:
	_radio_playlist = _discover_radio_tracks()
	if _radio_playlist.is_empty():
		return
	_radio_player = AudioStreamPlayer.new()
	_radio_player.bus = "Master"
	_radio_player.volume_db = _radio_base_db
	_radio_player.finished.connect(_on_radio_finished)
	add_child(_radio_player)
	# Mantém o contrato legado de um player de música único: a rádio É a música.
	if _music_player == null:
		_music_player = _radio_player
	_radio_index = 0
	if music_enabled:
		start_music()

## Nomes reais dos arquivos (sem extensão), na ordem preferida 01..10.
## BUGFIX 1.3.1: a lista antiga usava nomes abreviados ("01-piano", "04-violao")
## que não existiam; só "03-caixa-de-musica" casava e a playlist ficava com 1
## faixa — next/prev ciclavam sempre na mesma faixa.
const RADIO_PREFERRED := [
	"01-piano-calmo", "03-caixa-de-musica", "04-violao-dedilhado",
	"06-marimba-fofa", "07-jazz-leve", "09-chiptune-calmo", "10-bossa-nova-leve",
]

static func _radio_path_for(base_name: String) -> String:
	for ext: String in RADIO_EXTENSIONS:
		var path: String = RADIO_DIR + "/" + base_name + ext
		if ResourceLoader.exists(path):
			return path
	return ""

func _discover_radio_tracks() -> Array:
	var tracks: Array = []
	# 1) Nomes preferidos exatos, na ordem.
	for base_name: String in RADIO_PREFERRED:
		var path := _radio_path_for(base_name)
		if path != "":
			tracks.append(path)
	# 2) Rede de segurança: qualquer faixa suportada na pasta que ainda não
	#    entrou (ordem alfabética = 01,03,04,06,07,09,10). Assim next/prev nunca
	#    fica preso numa playlist curta por renomeação futura.
	var dir := DirAccess.open(RADIO_DIR)
	if dir != null:
		var names: Array = []
		dir.list_dir_begin()
		var fname := dir.get_next()
		while fname != "":
			if not dir.current_is_dir():
				var lower := String(fname).to_lower()
				for ext: String in RADIO_EXTENSIONS:
					if lower.ends_with(ext):
						names.append(String(fname))
						break
			fname = dir.get_next()
		dir.list_dir_end()
		names.sort()
		for n in names:
			var path2: String = RADIO_DIR + "/" + String(n)
			if not tracks.has(path2):
				tracks.append(path2)
	return tracks

func _on_radio_finished() -> void:
	if not music_enabled or _radio_playlist.is_empty():
		return
	_radio_index = (_radio_index + 1) % _radio_playlist.size()
	_play_radio_index(_radio_index)

func _play_radio_index(index: int) -> void:
	if _radio_player == null or _radio_playlist.is_empty():
		return
	if index < 0 or index >= _radio_playlist.size():
		index = 0
	_radio_index = index
	var path: String = String(_radio_playlist[index])
	var stream: AudioStream = load(path) as AudioStream
	if stream == null:
		# tenta próxima faixa
		var next := (index + 1) % _radio_playlist.size()
		if next != index:
			_play_radio_index(next)
		return
	_radio_player.stream = stream
	_apply_radio_volume()
	_radio_player.play()

func configure(settings: Dictionary) -> void:
	sfx_enabled = bool(settings.get("sounds", true))
	enabled = sfx_enabled
	set_radio_volume_percent(int(settings.get("radio_volume", 70)))
	set_music_enabled(bool(settings.get("music", true)))

func set_sfx_enabled(value: bool) -> void:
	sfx_enabled = value
	enabled = value

func set_music_enabled(value: bool) -> void:
	music_enabled = value
	if not value:
		stop_music()
		return
	start_music()

func start_music() -> void:
	if not music_enabled:
		return
	if _radio_player != null and not _radio_playlist.is_empty():
		if not _radio_player.playing:
			_play_radio_index(_radio_index)
		return
	if _music_player != null and not _music_player.playing:
		_music_player.play()

func stop_music() -> void:
	if _radio_player != null and _radio_player.playing:
		_radio_player.stop()
	if _music_player != null and _music_player.playing:
		_music_player.stop()

## Abaixa a música de fundo enquanto a narração do tutorial fala.
func set_music_ducked(ducked: bool) -> void:
	_radio_ducked = ducked
	_apply_radio_volume()
	if _music_player != null and _music_player != _radio_player:
		_music_player.volume_db = -26.0 if ducked else -17.0

func _apply_radio_volume() -> void:
	if _radio_player == null:
		return
	var duck_offset := -9.0 if _radio_ducked else 0.0
	# Volume somente no player da rádio; nunca no bus Master (não afeta SFX).
	_radio_player.volume_db = _radio_base_db + duck_offset

func set_radio_volume_percent(percent: int) -> void:
	var p: int = clampi(percent, 0, 100)
	# 0% = silêncio (-40dB), 100% = -6dB (evita estourar).
	_radio_base_db = -40.0 + (34.0 * float(p) / 100.0)
	_apply_radio_volume()

func get_radio_volume_percent() -> int:
	return clampi(int(round((_radio_base_db + 40.0) * 100.0 / 34.0)), 0, 100)

func next_track() -> void:
	if _radio_playlist.is_empty():
		return
	_radio_index = (_radio_index + 1) % _radio_playlist.size()
	if music_enabled:
		_play_radio_index(_radio_index)

func prev_track() -> void:
	if _radio_playlist.is_empty():
		return
	_radio_index = (_radio_index - 1 + _radio_playlist.size()) % _radio_playlist.size()
	if music_enabled:
		_play_radio_index(_radio_index)

func toggle_music() -> void:
	set_music_enabled(not music_enabled)

func current_track_name() -> String:
	if _radio_playlist.is_empty() or _radio_index < 0 or _radio_index >= _radio_playlist.size():
		return ""
	var path: String = String(_radio_playlist[_radio_index])
	return path.get_file().get_basename()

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

func radio_track_count() -> int:
	return _radio_playlist.size()

## Estado da rádio somente para leitura (testes automatizados 1.3.1).
func get_radio_index() -> int:
	return _radio_index

func radio_track_names() -> Array:
	var out: Array = []
	for p in _radio_playlist:
		out.append(String(p).get_file().get_basename())
	return out

## Caminho da faixa selecionada no momento, mesmo se a rádio estiver desligada.
func current_track_path() -> String:
	if _radio_playlist.is_empty() or _radio_index < 0 or _radio_index >= _radio_playlist.size():
		return ""
	return String(_radio_playlist[_radio_index])

## Caminho do stream que está de fato carregado no player (prova a troca).
func radio_playing_stream_path() -> String:
	if _radio_player == null or _radio_player.stream == null:
		return ""
	return String(_radio_player.stream.resource_path)
