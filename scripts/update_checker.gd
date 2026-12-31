class_name UpdateChecker
extends RefCounted
## Consulta o update.json publicado no GitHub (raw.githubusercontent.com)
## e compara a versão publicada com a versão instalada.
## Sem dados pessoais: apenas a URL pública do update.json.

const DEFAULT_URL := "https://raw.githubusercontent.com/Douglas130/GatoLogico/main/update.json"

## Função de transporte simulável: recebe a URL e devolve
## {"ok": true, "data": <Dictionary ou String>} ou {"ok": false, "error": "..."}.
static var transport: Callable = Callable()

static func set_transport(fn: Callable) -> void:
	transport = fn

## Simula o download do update.json. O transporte pode ser injetado em testes.
static func fetch(url: String) -> Dictionary:
	if transport.is_valid():
		return transport.call(url)
	return {"ok": false, "error": "sem conexão"}

## Compara a versão publicada com a instalada.
static func compare_versions(remote_version: String, remote_code: int, current_version: String, current_code: int) -> String:
	if remote_code > current_code:
		return "newer"
	if remote_code < current_code:
		return "older"
	if remote_version > current_version:
		return "newer"
	if remote_version < current_version:
		return "older"
	return "same"

## Avalia o update.json (Dictionary ou null) contra a versão atual.
static func evaluate(remote: Variant, current_version: String, current_code: int) -> Dictionary:
	var result: Dictionary = {"status": "error", "version": "", "version_code": current_code, "apk_url": "", "notes": ""}
	if typeof(remote) != TYPE_DICTIONARY:
		return result
	var remote_version: String = String(remote.get("version", ""))
	var remote_code: int = int(remote.get("versionCode", 0))
	var cmp: String = compare_versions(remote_version, remote_code, current_version, current_code)
	if cmp == "newer":
		result["status"] = "newer"
		result["version"] = remote_version
		result["version_code"] = remote_code
		result["apk_url"] = String(remote.get("apkUrl", ""))
		result["notes"] = String(remote.get("notes", ""))
	else:
		result["status"] = "same"
	return result

## Fluxo completo: fetch -> parse -> evaluate.
static func check(url: String, current_version: String, current_code: int) -> Dictionary:
	var fetched: Dictionary = fetch(url)
	if not fetched.get("ok", false):
		return {"status": "error", "message": String(fetched.get("error", "sem conexão"))}
	var raw: Variant = fetched.get("data", null)
	if typeof(raw) == TYPE_STRING:
		var parsed: Variant = JSON.parse_string(raw)
		if typeof(parsed) != TYPE_DICTIONARY:
			return {"status": "error", "message": "resposta inválida"}
		raw = parsed
	return evaluate(raw, current_version, current_code)
