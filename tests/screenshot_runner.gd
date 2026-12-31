extends SceneTree
## Gera prints reais do jogo em ~/Projetos/GatoLogico/prints/.
## Uso: godot --path . -s tests/screenshot_runner.gd
## (precisa de display gráfico; usa a captura do próprio viewport do Godot).

const OUT_DIR := "res://prints/"

func _initialize() -> void:
	_run.call_deferred()

func _wait_frames(count: int = 3) -> void:
	for i in range(count):
		await process_frame

func _sleep(seconds: float) -> void:
	await create_timer(seconds).timeout

func _shot(file_name: String) -> void:
	await _wait_frames(3)
	# Força o desenho do quadro atual antes de ler o viewport.
	RenderingServer.force_draw(true)
	await process_frame
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(OUT_DIR + file_name)
	var err: int = image.save_png(path)
	print("PRINT %s %dx%d err=%d" % [path, image.get_width(), image.get_height(), err])

func _cat(main: Node, game: GameLogic, row: int) -> void:
	main.call("_on_double_tapped", row, int(game.solution[row]))

func _mark(main: Node, row: int, col: int) -> void:
	main.call("_on_single_tapped", row, col)

func _type_answer(main: Node, answer: int) -> void:
	var text: String = str(answer)
	if answer < 0:
		main.call("_on_key_pressed", "±")
		text = str(absi(answer))
	for i in range(text.length()):
		main.call("_on_key_pressed", text[i])

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	SaveManager.delete_save()
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait_frames(6)
	print("Janela: %dx%d" % [root.size.x, root.size.y])

	# Perfil editado para o print da tela inicial e do perfil.
	main.call("_open_profile_overlay")
	await _wait_frames(3)
	var name_edit: LineEdit = main.get("_name_edit")
	name_edit.text = "Douglas"
	main.call("_on_name_changed", "Douglas")
	main.call("_on_avatar_chosen", "fox")
	main.call("_on_frame_chosen", "purple")
	await _wait_frames(3)
	await _shot("12_perfil.png")
	main.call("_close_profile_overlay")
	await _wait_frames(3)

	# 1) Tela inicial nova, com avatar, nome, botão de nível e desafio diário bloqueado.
	await _shot("01_inicio_nova.png")

	# 2) Configurações.
	main.call("_open_settings_overlay")
	await _wait_frames(4)
	await _shot("11_configuracoes.png")
	main.call("_close_settings_overlay")
	await _wait_frames(2)

	# 3) Tabuleiro em jogo (nível 1, 5x5).
	main.call("_on_play_pressed")
	await _wait_frames(4)
	var game: GameLogic = main.get("_game")
	_cat(main, game, 0)
	_cat(main, game, 1)
	_mark(main, 2, (int(game.solution[2]) + 1) % game.size)
	_mark(main, 2, (int(game.solution[2]) + 2) % game.size)
	_mark(main, 3, (int(game.solution[3]) + 1) % game.size)
	_mark(main, 4, (int(game.solution[4]) + 2) % game.size)
	await _sleep(0.55)
	await _shot("02_tabuleiro_em_jogo.png")

	# 4) Tela da conta.
	main.call("_on_hint_pressed")
	await _wait_frames(4)
	var math_cur: Dictionary = main.get("_math_current")
	_type_answer(main, int(math_cur.get("answer", 0)))
	await _wait_frames(2)
	await _shot("03_tela_da_conta.png")

	# 5) Dica explicada.
	main.call("_on_math_check_pressed")
	await _sleep(0.95)
	await _wait_frames(3)
	await _shot("04_dica_explicada.png")
	main.call("_on_hint_secondary_pressed")
	await _wait_frames(3)

	# 6) Pergunta de múltipla escolha (fácil) e variações de faixa.
	main.call("_on_reveal_pressed")
	await _wait_frames(4)
	await _shot("05_pergunta_multipla_escolha.png")
	# Força as faixas média e avançada apenas para conferência visual.
	main.set("_profile", main.get("_profile"))
	var profile: Dictionary = main.get("_profile")
	profile["player_level"] = 1
	profile["hints_used_total"] = 3
	profile["reveals_used_total"] = 0
	main.call("_start_mc_challenge")
	await _wait_frames(4)
	await _shot("05b_pergunta_media.png")
	profile["player_level"] = 2
	profile["hints_used_total"] = 18
	main.call("_start_mc_challenge")
	await _wait_frames(4)
	await _shot("05c_pergunta_avancada.png")

	# 7) Revelar gato após responder certo a pergunta avançada atual.
	var mc_cur: Dictionary = main.get("_mc_current")
	var mc_answer: int = int(mc_cur.get("answer", 0))
	main.call("_on_mc_option_pressed", mc_answer)
	await _sleep(1.85)
	await _wait_frames(2)
	await _shot("06_revelar_gato.png")
	await _sleep(0.5)

	# 8) Vitória normal.
	main.call("_start_level", 1)
	await _wait_frames(4)
	game = main.get("_game")
	for row in range(game.size):
		_cat(main, game, row)
	await _sleep(1.0)
	await _wait_frames(3)
	await _shot("07_vitoria.png")

	# 9) Tabuleiro 8x8.
	main.call("_start_level", 10)
	await _wait_frames(4)
	game = main.get("_game")
	for row in range(4):
		_cat(main, game, row)
	_mark(main, 5, (int(game.solution[5]) + 2) % game.size)
	_mark(main, 6, (int(game.solution[6]) + 3) % game.size)
	_mark(main, 7, (int(game.solution[7]) + 1) % game.size)
	await _sleep(0.55)
	await _shot("08_tabuleiro_8x8.png")

	# 10) Desafio diário (desbloqueado no nível 10).
	profile = main.get("_profile")
	profile["current_level"] = 10
	SaveManager.save_data(profile)
	main.call("_on_home_pressed")
	await _wait_frames(3)
	main.call("_on_daily_pressed")
	await _wait_frames(6)
	game = main.get("_game")
	if game != null and game.kind == "daily":
		_cat(main, game, 0)
		_cat(main, game, 1)
		_cat(main, game, 2)
		_mark(main, 3, (int(game.solution[3]) + 1) % game.size)
		_mark(main, 4, (int(game.solution[4]) + 2) % game.size)
		await _sleep(0.5)
		await _shot("09_desafio_diario.png")
		# Reinicia e completa o diário para a tela de conclusão.
		main.call("_on_restart_pressed")
		await _wait_frames(4)
		game = main.get("_game")
		for row in range(game.size):
			_cat(main, game, row)
		await _sleep(1.05)
		await _wait_frames(3)
		await _shot("10_conclusao_diaria.png")

	SaveManager.delete_save()
	print("Prints concluídos.")
	quit(0)
