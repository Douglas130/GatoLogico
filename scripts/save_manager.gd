class_name SaveManager
extends RefCounted
## Salvamento local do Gato Lógico: arquivo JSON único, sem cadastro e sem coleta.
## Inclui progresso, pontuação, contadores de uso de dicas/revelações,
## nivelamento adaptativo do jogador (janela dos últimos resultados),
## perfil (nome/avatar/moldura), configurações, desafio diário e partida.

const SAVE_PATH := "user://gato_logico_save.json"
const SAVE_VERSION := 7

## Nivelamento adaptativo (documentado no README):
## janela = últimos 8 resultados; acerto rápido (até 10 s) vale +2,
## acerto lento vale +1 e erro vale -2.
## score <= -3 => nível Fácil (0); score >= +5 => Avançado (2); senão Médio (1).
const CHALLENGE_WINDOW := 8
const FAST_RESPONSE_MS := 10000
const FAST_CORRECT_POINTS := 2
const SLOW_CORRECT_POINTS := 1
const WRONG_POINTS := -2
const EASY_MAX_SCORE := -3
const ADVANCED_MIN_SCORE := 5
const PLAYER_LEVEL_MIN := 0
const PLAYER_LEVEL_MAX := 2

const DEFAULT_SETTINGS := {
	"music": true,
	"sounds": true,
	"vibration": true,
	"radio_volume": 70,
	"colorblind": false,
	"large_font": false,
}
const DEFAULT_PROFILE := {
	"player_name": "Jogador",
	"avatar": "cat",
	"frame": "teal",
	"avatar_bg": "cream",
}

static func default_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"current_level": 1,
		"completed_levels": 0,
		"level_seeds": {},
		"medal": MedalRanks.data_for_count(0),
		"total_wins": 0,
		"total_score": 0,
		"hints_used_total": 0,
		"reveals_used_total": 0,
		"player_level": 1,
		"recent_results": [],
		"recent_question_ids": [],
		"player_name": DEFAULT_PROFILE["player_name"],
		"avatar": DEFAULT_PROFILE["avatar"],
		"frame": DEFAULT_PROFILE["frame"],
		"avatar_bg": DEFAULT_PROFILE["avatar_bg"],
		"stars": {},
		"settings": DEFAULT_SETTINGS.duplicate(),
		"daily": {
			"completed_dates": [],
			"last_completed": "",
			"completed_count": 0,
		},
		"last_notified_version": "",
		"session": null,
	}

static func _legacy_save_path() -> String:
	# Migração de desktop: projeto renomeado de "Gato Lógico" para "Miatriz".
	return OS.get_user_data_dir().get_base_dir().path_join("Gato Lógico").path_join("gato_logico_save.json")

static func load_data() -> Dictionary:
	var data: Dictionary = default_data()
	var path := SAVE_PATH
	if not FileAccess.file_exists(path):
		var legacy := _legacy_save_path()
		if legacy != path and FileAccess.file_exists(legacy):
			path = legacy
		else:
			return data
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return data
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return data
	var raw: Dictionary = parsed
	var version: int = int(raw.get("version", 0))
	# Aceita versões anteriores para preservar o progresso de quem já jogou.
	if version < 1 or version > SAVE_VERSION:
		return data
	data["current_level"] = maxi(1, int(raw.get("current_level", 1)))
	data["completed_levels"] = maxi(0, int(raw.get("completed_levels", 0)))
	# A medalha é derivada dos níveis concluídos (migração segura).
	data["medal"] = MedalRanks.data_for_count(int(data.get("completed_levels", 0)))
	data["total_wins"] = maxi(0, int(raw.get("total_wins", 0)))
	data["total_score"] = maxi(0, int(raw.get("total_score", 0)))
	data["hints_used_total"] = maxi(0, int(raw.get("hints_used_total", 0)))
	data["reveals_used_total"] = maxi(0, int(raw.get("reveals_used_total", 0)))
	data["player_level"] = clampi(int(raw.get("player_level", 1)), PLAYER_LEVEL_MIN, PLAYER_LEVEL_MAX)
	data["recent_results"] = _sanitize_results(raw.get("recent_results", []))
	data["recent_question_ids"] = _sanitize_recent_ids(raw.get("recent_question_ids", []))
	data["player_name"] = _sanitize_name(raw.get("player_name", DEFAULT_PROFILE["player_name"]))
	data["avatar"] = _sanitize_avatar(raw.get("avatar", DEFAULT_PROFILE["avatar"]))
	data["frame"] = _sanitize_frame(raw.get("frame", DEFAULT_PROFILE["frame"]))
	data["avatar_bg"] = _sanitize_background(raw.get("avatar_bg", DEFAULT_PROFILE["avatar_bg"]))
	data["stars"] = _sanitize_stars(raw.get("stars", {}))
	data["settings"] = _sanitize_settings(raw.get("settings", {}))
	data["daily"] = _sanitize_daily(raw.get("daily", {}))
	data["level_seeds"] = _sanitize_level_seeds(raw.get("level_seeds", {}))
	data["last_notified_version"] = str(raw.get("last_notified_version", ""))
	var session: Variant = raw.get("session", null)
	if typeof(session) == TYPE_DICTIONARY:
		data["session"] = session
	return data

static func save_data(data: Dictionary) -> bool:
	var payload: Dictionary = data.duplicate(true)
	payload["version"] = SAVE_VERSION
	# Garante tipos inteiros nos campos de topo.
	payload["current_level"] = maxi(1, int(payload.get("current_level", 1)))
	payload["completed_levels"] = maxi(0, int(payload.get("completed_levels", 0)))
	payload["total_wins"] = maxi(0, int(payload.get("total_wins", 0)))
	payload["total_score"] = maxi(0, int(payload.get("total_score", 0)))
	payload["hints_used_total"] = maxi(0, int(payload.get("hints_used_total", 0)))
	payload["reveals_used_total"] = maxi(0, int(payload.get("reveals_used_total", 0)))
	payload["player_level"] = clampi(int(payload.get("player_level", 1)), PLAYER_LEVEL_MIN, PLAYER_LEVEL_MAX)
	# A medalha é derivada dos níveis concluídos.
	payload["medal"] = MedalRanks.data_for_count(int(payload.get("completed_levels", 0)))
	payload["recent_results"] = _sanitize_results(payload.get("recent_results", []))
	payload["recent_question_ids"] = _sanitize_recent_ids(payload.get("recent_question_ids", []))
	payload["player_name"] = _sanitize_name(payload.get("player_name", DEFAULT_PROFILE["player_name"]))
	payload["avatar"] = _sanitize_avatar(payload.get("avatar", DEFAULT_PROFILE["avatar"]))
	payload["frame"] = _sanitize_frame(payload.get("frame", DEFAULT_PROFILE["frame"]))
	payload["avatar_bg"] = _sanitize_background(payload.get("avatar_bg", DEFAULT_PROFILE["avatar_bg"]))
	payload["stars"] = _sanitize_stars(payload.get("stars", {}))
	payload["settings"] = _sanitize_settings(payload.get("settings", {}))
	payload["daily"] = _sanitize_daily(payload.get("daily", {}))
	payload["level_seeds"] = _sanitize_level_seeds(payload.get("level_seeds", {}))
	payload["last_notified_version"] = str(payload.get("last_notified_version", ""))
	var tmp_path := SAVE_PATH + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload))
	file.flush()
	file.close()
	var global_tmp := ProjectSettings.globalize_path(tmp_path)
	var global_final := ProjectSettings.globalize_path(SAVE_PATH)
	# Renomeia por cima do arquivo antigo (escrita atômica no mesmo sistema de arquivos).
	var err := DirAccess.rename_absolute(global_tmp, global_final)
	if err != OK:
		if FileAccess.file_exists(SAVE_PATH):
			DirAccess.remove_absolute(global_final)
		err = DirAccess.rename_absolute(global_tmp, global_final)
	return err == OK

static func delete_save() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if FileAccess.file_exists(SAVE_PATH + ".tmp"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH + ".tmp"))

## Normaliza o mapa de sementres de níveis concluídos: {"1": 123, ...}.
static func _sanitize_level_seeds(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw) == TYPE_DICTIONARY:
		for key in raw.keys():
			var level_num: int = 0
			if typeof(key) == TYPE_STRING:
				level_num = int(key)
			elif typeof(key) == TYPE_INT:
				level_num = key
			if level_num < 1:
				continue
			var value: int = int(raw[key])
			if value > 0:
				out[str(level_num)] = value
	elif typeof(raw) == TYPE_ARRAY:
		for entry in raw:
			if typeof(entry) != TYPE_DICTIONARY:
				continue
			var lvl: int = int(entry.get("level", 0))
			var seed_value: int = int(entry.get("seed", 0))
			if lvl >= 1 and seed_value > 0:
				out[str(lvl)] = seed_value
	return out

static func _sanitize_name(value: Variant) -> String:
	var name: String = str(value).strip_edges()
	if name == "":
		return String(DEFAULT_PROFILE["player_name"])
	return name.substr(0, 24)

static func _sanitize_avatar(value: Variant) -> String:
	var avatar: String = str(value)
	if AvatarArt.ANIMALS.has(avatar):
		return avatar
	return String(DEFAULT_PROFILE["avatar"])

static func _sanitize_frame(value: Variant) -> String:
	var frame: String = str(value)
	if AvatarArt.FRAMES.has(frame):
		return frame
	return String(DEFAULT_PROFILE["frame"])

static func _sanitize_background(value: Variant) -> String:
	var bg: String = str(value)
	return bg if AvatarArt.BACKGROUND_COLORS.has(bg) else String(DEFAULT_PROFILE["avatar_bg"])

## Mapa { "nivel": melhor_estrelas(1..3) }.
static func _sanitize_stars(raw: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	for key in raw.keys():
		var lvl: int = int(str(key))
		if lvl < 1:
			continue
		var stars: int = clampi(int(raw[key]), 0, 3)
		if stars > 0:
			out[str(lvl)] = stars
	return out

static func stars_for_level(profile: Dictionary, level: int) -> int:
	var map: Variant = profile.get("stars", {})
	if typeof(map) != TYPE_DICTIONARY:
		return 0
	return int((map as Dictionary).get(str(level), 0))

static func record_level_stars(profile: Dictionary, level: int, stars_value: int) -> bool:
	if level < 1:
		return false
	var s: int = clampi(stars_value, 1, 3)
	if typeof(profile.get("stars", null)) != TYPE_DICTIONARY:
		profile["stars"] = {}
	var map: Dictionary = profile["stars"]
	var key := str(level)
	var old: int = int(map.get(key, 0))
	if s <= old:
		return false
	map[key] = s
	return true

static func _sanitize_settings(raw: Variant) -> Dictionary:
	var out: Dictionary = DEFAULT_SETTINGS.duplicate()
	if typeof(raw) == TYPE_DICTIONARY:
		var d: Dictionary = raw
		for key in DEFAULT_SETTINGS.keys():
			if not d.has(key):
				continue
			if key == "radio_volume":
				out[key] = clampi(int(d[key]), 0, 100)
			else:
				out[key] = bool(d[key])
	return out

static func _sanitize_daily(raw: Variant) -> Dictionary:
	var out := {
		"completed_dates": [],
		"last_completed": "",
		"completed_count": 0,
	}
	if typeof(raw) != TYPE_DICTIONARY:
		return out
	var d: Dictionary = raw
	var dates: Array = []
	var raw_dates: Variant = d.get("completed_dates", [])
	if raw_dates is Array:
		for item in raw_dates:
			var key: String = str(item)
			if DailyChallenge.valid_key(key) and not dates.has(key):
				dates.append(key)
	dates.sort()
	out["completed_dates"] = dates
	out["last_completed"] = str(d.get("last_completed", "")) if DailyChallenge.valid_key(str(d.get("last_completed", ""))) else (dates[-1] if not dates.is_empty() else "")
	out["completed_count"] = maxi(dates.size(), int(d.get("completed_count", dates.size())))
	return out

static func _sanitize_recent_ids(raw: Variant) -> Array:
	var out: Array = []
	if raw is Array:
		for item in raw:
			var qid: String = str(item)
			if qid != "" and not out.has(qid):
				out.append(qid)
	return out.slice(maxi(0, out.size() - 40))

static func _sanitize_results(raw: Variant) -> Array:
	var out: Array = []
	if not (raw is Array):
		return out
	var list: Array = raw
	var start: int = maxi(0, list.size() - CHALLENGE_WINDOW)
	for i in range(start, list.size()):
		var item: Variant = list[i]
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = item
		var ms: int = maxi(0, int(d.get("ms", 0)))
		var correct: bool = bool(d.get("correct", false))
		var fast: bool = bool(d.get("fast", correct and ms <= FAST_RESPONSE_MS))
		out.append({"correct": correct, "fast": fast, "ms": ms})
	return out

## Pontuação da janela atual de resultados.
static func recent_score(results: Array) -> int:
	var score: int = 0
	for item_variant in results:
		if typeof(item_variant) != TYPE_DICTIONARY:
			continue
		var item: Dictionary = item_variant
		if bool(item.get("correct", false)):
			score += FAST_CORRECT_POINTS if bool(item.get("fast", false)) else SLOW_CORRECT_POINTS
		else:
			score += WRONG_POINTS
	return score

## Converte a pontuação da janela em nível adaptativo: 0 Fácil, 1 Médio, 2 Avançado.
static func level_from_score(score: int) -> int:
	if score <= EASY_MAX_SCORE:
		return 0
	if score >= ADVANCED_MIN_SCORE:
		return 2
	return 1

## Registra o resultado de uma conta ou pergunta e recalcula o nível do jogador.
## Muta o dicionário do perfil e devolve o próprio perfil para encadear.
static func record_challenge_result(profile: Dictionary, correct: bool, elapsed_ms: int) -> Dictionary:
	var results: Array = _sanitize_results(profile.get("recent_results", []))
	var elapsed: int = maxi(0, elapsed_ms)
	results.append({
		"correct": correct,
		"fast": correct and elapsed <= FAST_RESPONSE_MS,
		"ms": elapsed,
	})
	if results.size() > CHALLENGE_WINDOW:
		results = results.slice(results.size() - CHALLENGE_WINDOW)
	profile["recent_results"] = results
	profile["player_level"] = level_from_score(recent_score(results))
	return profile
