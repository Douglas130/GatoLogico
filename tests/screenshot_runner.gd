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
	await RenderingServer.frame_post_draw

func _shot(file_name: String) -> void:
	await _wait_frames(3)
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(OUT_DIR + file_name)
	var err: int = image.save_png(path)
	print("PRINT %s %dx%d err=%d" % [path, image.get_width(), image.get_height(), err])

func _place(main: Node, board: GameLogic, row: int) -> void:
	main.call("_on_cell_tapped", row, int(board.solution[row]))

func _mark(main: Node, board: GameLogic, row: int, col: int) -> void:
	main.call("_set_mark_mode", true)
	main.call("_on_cell_tapped", row, col)
	main.call("_set_mark_mode", false)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	SaveManager.delete_save()
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait_frames(5)
	print("Janela: %dx%d" % [root.size.x, root.size.y])

	# 1) Tela inicial.
	await _shot("01_inicio.png")

	# 2) Tabuleiro 5x5 (nível 1): dois gatos, uma marca X e uma dica ativa.
	main.call("_on_play_pressed")
	await _wait_frames(3)
	var game: GameLogic = main.get("_game")
	_place(main, game, 0)
	_place(main, game, 1)
	var mark_col_5: int = (int(game.solution[2]) + 2) % game.size
	_mark(main, game, 2, mark_col_5)
	main.call("_on_hint_pressed")
	await _shot("02_tabuleiro_5x5.png")

	# 3) Tabuleiro 7x7 (nível 7).
	main.call("_start_level", 7)
	await _wait_frames(3)
	game = main.get("_game")
	for row in range(4):
		_place(main, game, row)
	_mark(main, game, 4, (int(game.solution[4]) + 2) % game.size)
	_mark(main, game, 6, (int(game.solution[6]) + 3) % game.size)
	main.call("_on_hint_pressed")
	await _shot("03_tabuleiro_7x7.png")

	# 4) Tabuleiro 8x8 (nível 10), o maior da sequência.
	main.call("_start_level", 10)
	await _wait_frames(3)
	game = main.get("_game")
	for row in range(4):
		_place(main, game, row)
	_mark(main, game, 5, (int(game.solution[5]) + 3) % game.size)
	_mark(main, game, 7, (int(game.solution[7]) + 2) % game.size)
	main.call("_on_hint_pressed")
	await _shot("04_tabuleiro_8x8.png")

	# 5) Vitória no nível 1, com as coordenadas dos gatos.
	main.call("_start_level", 1)
	await _wait_frames(3)
	game = main.get("_game")
	for row in range(game.size):
		_place(main, game, row)
	await _shot("05_vitoria.png")

	SaveManager.delete_save()
	print("Prints concluídos.")
	quit(0)
