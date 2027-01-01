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

	# ---- Casos 1.3.1 (Douglas, 01/01): comparador e update.json real ----
	# 6) update.json REAL do repo (1.3.7/12) rodando a 1.3.8/13 -> sem aviso
	#    de versão nova ("versão mais nova" no fluxo da UI).
	var real: Variant = null
	var f := FileAccess.open("res://update.json", FileAccess.READ)
	if f != null:
		real = JSON.parse_string(f.get_as_text())
		f.close()
	_check(typeof(real) == TYPE_DICTIONARY, "update.json real parseia")
	if typeof(real) == TYPE_DICTIONARY:
		var r6: Dictionary = UpdateChecker.evaluate(real, "1.3.8", 13)
		_check(String(r6.get("status", "")) == "same", "(b) 1.3.7/12 publicado rodando 1.3.8/13 -> sem atualização (status %s)" % String(r6.get("status", "")))
	# 7) Simulado com versionCode maior -> "newer" (caso (a) do comparador).
	var r7: Dictionary = UpdateChecker.evaluate({"version": "1.3.2", "versionCode": 7, "apkUrl": "u", "notes": "n"}, "1.3.1", 6)
	_check(String(r7.get("status", "")) == "newer" and int(r7.get("version_code", 0)) == 7, "(a) versionCode 7 > 6 -> newer com código informado")
	# 8) Mesmo versionCode, versão textual maior -> "newer".
	var r8: Dictionary = UpdateChecker.evaluate({"version": "1.3.2", "versionCode": 6, "apkUrl": "u", "notes": "n"}, "1.3.1", 6)
	_check(String(r8.get("status", "")) == "newer", "mesmo código + versão textual maior -> newer")
	# 9) Publicado mais antigo que o instalado -> sem atualização.
	var r9: Dictionary = UpdateChecker.evaluate({"version": "1.2.0", "versionCode": 4, "apkUrl": "u", "notes": "n"}, "1.3.1", 6)
	_check(String(r9.get("status", "")) == "same", "publicado mais antigo -> same (não downgrada)")
	# 10) compare_versions direto.
	_check(UpdateChecker.compare_versions("1.0.0", 7, "1.3.1", 6) == "newer", "compare: código maior vence")
	_check(UpdateChecker.compare_versions("1.4.0", 6, "1.3.1", 6) == "newer", "compare: versão maior desempata")
	_check(UpdateChecker.compare_versions("1.3.1", 6, "1.3.1", 6) == "same", "compare: iguais -> same")
	# 11) JSON inválido -> erro, sem travar.
	_make_transport(func(url: String) -> Dictionary:
		return {"ok": true, "data": "isso não é json"})
	var r11: Dictionary = UpdateChecker.check("http://exemplo/update.json", "1.3.1", 6)
	_check(String(r11.get("status", "")) == "error", "JSON inválido -> error")
	# 12) Resposta HTTP 404 simulada (corpo vazio) -> erro.
	_make_transport(func(url: String) -> Dictionary:
		return {"ok": true, "data": ""})
	var r12: Dictionary = UpdateChecker.check("http://exemplo/update.json", "1.3.1", 6)
	_check(String(r12.get("status", "")) == "error", "corpo vazio -> error")

	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)
