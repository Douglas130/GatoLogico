class_name SaveManager
extends RefCounted
## Salvamento local do Gato Lógico: arquivo JSON único, sem cadastro e sem coleta.
## Inclui progresso, partida em andamento e histórico de desfazer.

const SAVE_PATH := "user://gato_logico_save.json"
const SAVE_VERSION := 1

static func default_data() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"current_level": 1,
		"completed_levels": 0,
		"total_wins": 0,
		"session": null,
	}

static func load_data() -> Dictionary:
	var data: Dictionary = default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		return data
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return data
	var text := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return data
	var raw: Dictionary = parsed
	if int(raw.get("version", 0)) != SAVE_VERSION:
		return data
	data["current_level"] = maxi(1, int(raw.get("current_level", 1)))
	data["completed_levels"] = maxi(0, int(raw.get("completed_levels", 0)))
	data["total_wins"] = maxi(0, int(raw.get("total_wins", 0)))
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
