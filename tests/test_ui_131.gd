extends SceneTree
## Teste 1.3.1: engrenagem durante o jogo + verificação de atualização +
## nota da coordenada na primeira dica.
## (a) update.json simulado com versionCode maior -> aviso aparece;
## (b) update.json real (1.3.0/5) rodando 1.3.1/6 -> "versão mais nova";
## (c) offline/erro -> não trava, mensagem discreta.
## Uso: godot --headless --path . -s tests/test_ui_131.gd

var _failures: int = 0

func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok  " + message)
	else:
		_failures += 1
		printerr("FALHA: " + message)

func _initialize() -> void:
	_run.call_deferred()

func _wait(frames: int = 2) -> void:
	for i in range(frames):
		await process_frame

func _sleep(seconds: float) -> void:
	await create_timer(seconds).timeout

func _type_answer(main: Node, answer: int) -> void:
	var text: String = str(answer)
	if answer < 0:
		main.call("_on_key_pressed", "±")
		text = str(absi(answer))
	for i in range(text.length()):
		main.call("_on_key_pressed", text[i])

func _run() -> void:
	print("=== Teste Miatriz 1.3.1: engrenagem, atualização e coordenada ===")
	SaveManager.delete_save()
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(8)
	main.call("_hide_opening")
	await _wait(3)

	# ---- Selo "Regra do Douglas" mantido ----
	_check(String(main.call("_rule_badge", "douglas", "")) == "REGRA DO DOUGLAS", "selo Regra do Douglas mantido")
	_check(String(main.call("_rule_badge", "confinamento", "")) == "CONFINAMENTO LÓGICO", "selo Confinamento mantido")

	# ---- Engrenagem: existe na tela de jogo e não perde a partida ----
	main.call("_start_level", 1)
	await _wait(5)
	var game: GameLogic = main.get("_game")
	_check(game != null and int(game.size) == 5, "nível 1 criado (5x5)")
	# Marca 2 gatos e 1 X para a partida ter estado visível.
	main.call("_on_double_tapped", 0, int(game.solution[0]))
	await _sleep(0.5)
	main.call("_on_double_tapped", 1, int(game.solution[1]))
	await _sleep(0.5)
	main.call("_on_single_tapped", 2, (int(game.solution[2]) + 1) % int(game.size))
	await _wait(3)
	var cells_before: Array = (game.cells as Array).duplicate(true)
	var hearts_before: int = int(game.hearts)
	var score_before: int = int(game.score)
	var level_before: int = int(game.level)
	var game_ref: GameLogic = game
	# Botão de engrenagem presente e visível na tela de jogo.
	var gear_btn: Node = main.get("_game_root").find_child("GameGearButton", true, false)
	_check(gear_btn != null, "engrenagem existe na tela de jogo")
	_check(gear_btn != null and (gear_btn as CanvasItem).visible, "engrenagem visível durante o jogo")
	# Abre as configurações pela engrenagem.
	if gear_btn != null:
		(gear_btn as Button).emit_signal("pressed")
	await _wait(4)
	_check(bool(main.get("_settings_root").visible), "engrenagem abre as Configurações")
	_check(bool(main.get("_game_root").visible), "tela de jogo continua por trás (não foi trocada)")
	_check(main.get("_game") == game_ref, "a partida é a mesma instância (não recriou)")
	_check((main.get("_game").cells as Array) == cells_before, "X/gatos intactos ao abrir configurações")
	_check(int(main.get("_game").hearts) == hearts_before, "vidas intactas")
	_check(int(main.get("_game").score) == score_before, "pontos intactos")
	_check(int(main.get("_game").level) == level_before, "nível intacto")
	# Fecha e continua do mesmo ponto.
	main.call("_close_settings_overlay")
	await _wait(3)
	_check(not bool(main.get("_settings_root").visible), "Fechar esconde as Configurações")
	main.call("_on_double_tapped", 3, int(game_ref.solution[3]))
	await _sleep(0.5)
	await _wait(2)
	_check(int(game_ref.cells[3][int(game_ref.solution[3])]) == 1, "após fechar, o jogo continua do mesmo ponto (novo gato marcado)")

	# ---- Verificação de atualização ----
	# (b) update.json REAL do repositório (1.3.0/5) rodando 1.3.1/6.
	var real_text: String = ""
	var f := FileAccess.open("res://update.json", FileAccess.READ)
	if f != null:
		real_text = f.get_as_text()
		f.close()
	_check(real_text.contains("\"versionCode\": 5"), "update.json real lido do projeto (1.3.0/5)")
	UpdateChecker.set_transport(func(url: String) -> Dictionary:
		return {"ok": true, "data": real_text})
	main.call("_on_check_update_pressed")
	await _wait(3)
	_check(String(main.get("_settings_status").text).contains("versão mais nova"), "(b) update.json real -> 'Você já está na versão mais nova' (got '%s')" % String(main.get("_settings_status").text))
	var dlg_b: AcceptDialog = main.get("_update_dialog")
	_check(dlg_b != null and String(dlg_b.dialog_text).contains("versão mais nova"), "(b) diálogo confirma versão mais nova")
	# (a) update.json SIMULADO com versionCode maior -> aviso aparece.
	UpdateChecker.set_transport(func(url: String) -> Dictionary:
		return {"ok": true, "data": "{\"version\": \"1.9.9\", \"versionCode\": 99, \"apkUrl\": \"https://exemplo/Miatriz-1.9.9.apk\", \"notes\": \"Novidades\"}"})
	main.call("_on_check_update_pressed")
	await _wait(3)
	_check(String(main.get("_settings_status").text).contains("1.9.9"), "(a) versionCode maior -> aviso na tela de Configurações (got '%s')" % String(main.get("_settings_status").text))
	var dlg_a: AcceptDialog = main.get("_update_dialog")
	_check(dlg_a != null and String(dlg_a.dialog_text).contains("Versão 1.9.9 disponível"), "(a) diálogo 'Versão 1.9.9 disponível' com botão de baixar")
	_check(dlg_a != null and not dlg_a.get_ok_button().visible, "(a) diálogo sem o OK duplicado padrão")
	# (c) offline/erro -> não trava, mensagem discreta.
	UpdateChecker.set_transport(func(url: String) -> Dictionary:
		return {"ok": false, "error": "sem conexão"})
	main.call("_on_check_update_pressed")
	await _wait(3)
	_check(String(main.get("_settings_status").text).contains("Não foi possível verificar"), "(c) offline -> mensagem discreta sem travar (got '%s')" % String(main.get("_settings_status").text))
	UpdateChecker.set_transport(Callable())

	# ---- Nota da coordenada (x, y) na primeira dica da partida ----
	main.call("_start_level", 1)
	await _wait(5)
	game = main.get("_game")
	main.call("_on_double_tapped", 0, int(game.solution[0]))
	await _sleep(0.5)
	main.call("_on_hint_pressed")
	await _wait(4)
	_check(bool(main.get("_challenge_root").visible), "dica cobra a conta primeiro (fluxo intacto)")
	var math_cur: Dictionary = main.get("_math_current")
	_type_answer(main, int(math_cur.get("answer", 0)))
	await _wait(2)
	main.call("_on_math_check_pressed")
	await _sleep(0.9)
	await _wait(4)
	_check(bool(main.get("_hint_root").visible), "dica aberta após acertar a conta")
	_check(bool(main.get("_hint_coord_note").visible), "primeira dica mostra a nota da coordenada (x, y)")
	_check(String(main.get("_hint_coord_note").text).contains("(x, y)") and String(main.get("_hint_coord_note").text).contains("coluna"), "nota explica x=coluna e y=linha")
	# Segunda dica da mesma partida: nota escondida.
	main.call("_on_hint_secondary_pressed")
	await _wait(3)
	main.call("_on_hint_pressed")
	await _wait(4)
	math_cur = main.get("_math_current")
	_type_answer(main, int(math_cur.get("answer", 0)))
	await _wait(2)
	main.call("_on_math_check_pressed")
	await _sleep(0.9)
	await _wait(4)
	_check(bool(main.get("_hint_root").visible), "segunda dica aberta")
	_check(not bool(main.get("_hint_coord_note").visible), "segunda dica não repete a nota (curta, sem poluir)")

	# ---- Como jogar: vídeo embutido ajustado ao cartão (não slide cortado) ----
	main.call("_build_howto_v3")
	var hv: VideoStreamPlayer = main.get("_howto_video")
	_check(hv != null and hv.stream != null, "Como jogar usa o vídeo embutido (.ogv)")
	_check(hv != null and hv.expand, "vídeo do Como jogar ajustado ao cartão (expand=true)")
	_check(main.get("_howto_play_btn") != null, "controles do Como jogar presentes")

	SaveManager.delete_save()
	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)