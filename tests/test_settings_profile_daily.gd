extends SceneTree
## Testes do desafio diário determinístico, persistência de configurações/perfil
## e liga/desliga de música/sons sem travar.

var _failures: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok  " + message)
	else:
		_failures += 1
		printerr("FALHA: " + message)

func _wait(frames: int = 3) -> void:
	for i in range(frames):
		await process_frame

func _run() -> void:
	print("=== Teste Gato Lógico: diário, perfil, configurações e música ===")
	SaveManager.delete_save()

	# 1) Chave de data e seed estável.
	var key_a := "2026-12-30"
	var key_b := "2026-12-31"
	_check(DailyChallenge.valid_key(key_a) and not DailyChallenge.valid_key("30/12/2026"), "validação de data no formato AAAA-MM-DD")
	_check(DailyChallenge.seed_for_key(key_a) == DailyChallenge.seed_for_key(key_a), "seed da data é determinística")
	_check(DailyChallenge.seed_for_key(key_a) != DailyChallenge.seed_for_key(key_b), "datas diferentes têm seeds diferentes")

	# 2) Tabuleiro diário: mesma data = mesmo tabuleiro, com solução única.
	var board1: Dictionary = DailyChallenge.board_for_date(key_a)
	_check(not board1.is_empty(), "tabuleiro diário de exemplo gerado")
	if not board1.is_empty():
		_check(String(board1.get("date", "")) == key_a, "tabuleiro carrega a data")
		_check(int(board1.get("size", DailyChallenge.BOARD_SIZE)) == 6 or board1["regions"].size() == DailyChallenge.BOARD_SIZE, "desafio diário usa tabuleiro 6x6")
		var regions: Array = board1["regions"]
		var solution: Array = board1["solution"]
		_check(PuzzleSolver.is_valid_solution(DailyChallenge.BOARD_SIZE, regions, solution), "solução do diário é válida")
		_check(PuzzleSolver.count_solutions(DailyChallenge.BOARD_SIZE, regions, 2) == 1, "diário tem solução única")
		var board2: Dictionary = DailyChallenge.board_for_date(key_a)
		_check(board2["regions"] == regions and board2["solution"] == solution, "mesma data gera exatamente o mesmo tabuleiro")
	var board_other: Dictionary = DailyChallenge.board_for_date(key_b)
	_check(not board_other.is_empty(), "tabuleiro de outra data também é gerado")

	# 3) Registro de dias completados.
	var profile: Dictionary = SaveManager.default_data()
	_check(not DailyChallenge.is_unlocked(profile), "diário bloqueado no nível 1")
	profile["current_level"] = 10
	_check(DailyChallenge.is_unlocked(profile), "diário desbloqueia no nível 10")
	_check(not DailyChallenge.is_completed(profile, key_a), "data ainda não concluída")
	_check(DailyChallenge.record_completion(profile, key_a), "primeira conclusão do dia registrada")
	_check(not DailyChallenge.record_completion(profile, key_a), "conclusão duplicada não conta de novo")
	_check(DailyChallenge.is_completed(profile, key_a), "data aparece como concluída")
	_check(DailyChallenge.completed_count(profile) == 1, "contagem de dias completados correta")
	_check(DailyChallenge.record_completion(profile, key_b), "segundo dia registrado")
	_check(DailyChallenge.completed_count(profile) == 2, "contagem sobe para 2")

	# 4) Perfil e configurações persistem.
	profile["player_name"] = "Douglas Teste"
	profile["avatar"] = "fox"
	profile["frame"] = "purple"
	profile["settings"] = {"music": false, "sounds": true, "vibration": false}
	profile["recent_question_ids"] = ["oficial_001", "oficial_002", "oficial_001"]
	_check(SaveManager.save_data(profile), "perfil/configurações/diário salvos")
	var loaded: Dictionary = SaveManager.load_data()
	_check(String(loaded.get("player_name", "")) == "Douglas Teste", "nome do jogador persiste")
	_check(String(loaded.get("avatar", "")) == "fox", "avatar persiste")
	_check(String(loaded.get("frame", "")) == "purple", "moldura persiste")
	var settings: Dictionary = loaded.get("settings", {})
	_check(bool(settings.get("music", true)) == false and bool(settings.get("sounds", false)) == true and bool(settings.get("vibration", true)) == false, "música, sons e vibração persistem")
	_check(DailyChallenge.completed_count(loaded) == 2, "dias do desafio persistem no save")
	_check((loaded.get("recent_question_ids", []) as Array).size() == 2, "histórico de perguntas recentes é higienizado e persistido")
	# Avatar/frame inválidos voltam ao padrão.
	var bad: Dictionary = SaveManager.default_data()
	bad["avatar"] = "dragao"
	bad["frame"] = "ouro"
	SaveManager.save_data(bad)
	var fixed: Dictionary = SaveManager.load_data()
	_check(String(fixed.get("avatar", "")) == "cat" and String(fixed.get("frame", "")) == "teal", "avatar/moldura inválidos usam padrão seguro")
	SaveManager.delete_save()

	# 5) Música e efeitos ligam/desligam sem travar.
	var sound := SoundFx.new()
	root.add_child(sound)
	await _wait(5)
	_check(sound.sounds_present(), "todos os arquivos de som e música existem")
	_check(sound._music_player != null, "player de música criado")
	sound.configure({"music": true, "sounds": true, "vibration": true})
	await _wait(3)
	sound.play("button")
	sound.play_mark_x()
	_check(sound._music_player.playing or DisplayServer.get_name() == "headless", "música inicia quando habilitada (ou driver dummy no headless)")
	sound.set_music_enabled(false)
	await _wait(2)
	_check(not sound._music_player.playing, "música para ao desligar")
	sound.set_sfx_enabled(false)
	sound.play("button")  # não deve tocar nem gerar erro.
	sound.configure({"music": true, "sounds": false, "vibration": false})
	await _wait(2)
	_check(sound.music_enabled and not sound.sfx_enabled, "configure separa música de efeitos")
	sound.queue_free()
	await _wait(2)

	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)
