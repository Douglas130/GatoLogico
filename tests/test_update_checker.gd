extends SceneTree
## Teste da verificação de atualização (update.json simulado).

var _failures: int = 0

func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok  " + message)
	else:
		_failures += 1
		printerr("FALHA: " + message)

func _make_transport(fn: Callable) -> void:
	UpdateChecker.set_transport(fn)

func _init() -> void:
	print("=== Teste Gato Lógico: verificação de atualização ===")
	var current_version: String = "1.2.0"
	var current_code: int = 4

	# 1) Versão publicada maior: status "newer" com versão, apkUrl e notas.
	_make_transport(func(url: String) -> Dictionary:
		return {"ok": true, "data": {"version": "1.2.1", "versionCode": 5, "apkUrl": "https://example.com/GatoLogico.apk", "notes": "Nova função"}})
	var r1: Dictionary = UpdateChecker.check("http://exemplo/update.json", current_version, current_code)
	_check(String(r1.get("status", "")) == "newer", "versão maior detectada")
	_check(String(r1.get("version", "")) == "1.2.1", "versão nova informada")
	_check(String(r1.get("apk_url", "")) == "https://example.com/GatoLogico.apk", "apkUrl informado")
	_check(String(r1.get("notes", "")) == "Nova função", "notas informadas")

	# 2) Versão igual: status "same".
	_make_transport(func(url: String) -> Dictionary:
		return {"ok": true, "data": {"version": "1.2.0", "versionCode": 4, "apkUrl": "x", "notes": "y"}})
	var r2: Dictionary = UpdateChecker.check("http://exemplo/update.json", current_version, current_code)
	_check(String(r2.get("status", "")) == "same", "versão igual detectada")

	# 3) Erro de rede: status "error" com mensagem amigável.
	_make_transport(func(url: String) -> Dictionary:
		return {"ok": false, "error": "sem conexão"})
	var r3: Dictionary = UpdateChecker.check("http://exemplo/update.json", current_version, current_code)
	_check(String(r3.get("status", "")) == "error", "erro de rede detectado")

	# 4) update.json como texto (String) também funciona.
	_make_transport(func(url: String) -> Dictionary:
		return {"ok": true, "data": "{\"version\": \"9.9.9\", \"versionCode\": 99, \"apkUrl\": \"u\", \"notes\": \"n\"}"})
	var r4: Dictionary = UpdateChecker.check("http://exemplo/update.json", current_version, current_code)
	_check(String(r4.get("status", "")) == "newer" and String(r4.get("version", "")) == "9.9.9", "update.json em texto parseado")

	# 5) Avaliação direta com null (erro).
	var r5: Dictionary = UpdateChecker.evaluate(null, current_version, current_code)
	_check(String(r5.get("status", "")) == "error", "avaliar null dá erro")

	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)
