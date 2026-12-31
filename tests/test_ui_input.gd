extends SceneTree
## Teste de integração com display: simula cliques de mouse de verdade na
## interface (botões e casas do tabuleiro), vitória, próximo nível e reabertura.
## Uso: godot --path . -s tests/test_ui_input.gd

var _failures: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok  " + message)
	else:
		_failures += 1
		printerr("FALHA: " + message)

func _wait(frames: int = 2) -> void:
	for i in range(frames):
		await process_frame

func _sleep(seconds: float) -> void:
	await create_timer(seconds).timeout

func _find_button(node: Node, label_text: String) -> Button:
	if node is Button and (node as Button).text == label_text:
		return node
	for child in node.get_children():
		var found: Button = _find_button(child, label_text)
		if found != null:
			return found
	return null

func _click(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	root.push_input(motion, true)
	await process_frame
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	down.global_position = pos
	root.push_input(down, true)
	await process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = pos
	up.global_position = pos
	root.push_input(up, true)
	await process_frame
	await process_frame

func _click_button(node: Node, label_text: String) -> bool:
	var btn: Button = _find_button(node, label_text)
	if btn == null:
		return false
	await _click(btn.get_global_rect().get_center())
	await _wait(2)
	return true

func _click_cell(board: BoardView, row: int, col: int) -> void:
	var geo: Dictionary = board._board_geometry()
	var origin: Vector2 = geo["origin"]
	var cs: float = geo["cell"]
	var local: Vector2 = origin + Vector2((col + 0.5) * cs, (row + 0.5) * cs)
	var pos: Vector2 = board.get_global_transform_with_canvas() * local
	await _click(pos)
	# Respeita o intervalo mínimo entre toques do tabuleiro (120 ms).
	await _sleep(0.15)

func _new_main() -> Control:
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	return main

func _run() -> void:
	print("=== Teste Gato Lógico: interface com cliques reais ===")
	SaveManager.delete_save()
	var main: Control = _new_main()
	await _wait(5)
	var progress_label: Label = main.get("_progress_label")
	_check(progress_label.text.contains("Nível 1"), "tela inicial mostra o nível 1")

	# Botão Jogar via clique real.
	_check(await _click_button(main, "Jogar"), "botão Jogar encontrado e clicado")
	await _wait(4)
	var game: GameLogic = main.get("_game")
	_check(game != null and game.level == 1 and game.size == 5, "clique em Jogar inicia o nível 1 em 5x5")
	if game == null:
		printerr("Sem jogo; teste interrompido.")
		quit(1)
		return
	var board: BoardView = main.get("_board")

	# Clique numa casa correta coloca gato.
	await _click_cell(board, 0, int(game.solution[0]))
	_check(game.get_cell(0, int(game.solution[0])) == GameLogic.CellState.CAT, "clique real numa casa correta coloca gato")
	_check(game.hearts == 3, "gato correto mantém os 3 corações")

	# Clique numa casa errada no modo Gato perde coração e marca erro.
	var wrong_col: int = (int(game.solution[1]) + 1) % game.size
	await _click_cell(board, 1, wrong_col)
	_check(game.get_cell(1, wrong_col) == GameLogic.CellState.ERROR, "clique real numa casa errada marca erro")
	_check(game.hearts == 2, "gato errado perde 1 coração")

	# Dica via botão.
	_check(await _click_button(main, "Dica"), "botão Dica encontrado e clicado")
	await _wait(1)
	var hint_label: Label = main.get("_hint_label")
	_check(board.highlight_cell.x >= 0, "Dica destaca uma casa no tabuleiro")
	_check(hint_label.text.contains("coluna") and hint_label.text.contains("linha"), "Dica explica o passo com coordenadas em português")

	# Modo X pelo botão e marcação sem gastar coração.
	_check(await _click_button(main, "X"), "botão do modo X encontrado e clicado")
	_check(bool(main.get("_mark_mode")), "botão X ativa o modo de marcação")
	var mark_col: int = (int(game.solution[2]) + 2) % game.size
	await _click_cell(board, 2, mark_col)
	_check(game.get_cell(2, mark_col) == GameLogic.CellState.MARK, "clique no modo X marca a casa com X")
	_check(game.hearts == 2, "marcar X não gasta coração")

	# Desfazer duas vezes: tira o X e depois recupera o coração do erro.
	_check(await _click_button(main, "Desfazer"), "botão Desfazer encontrado e clicado")
	_check(game.get_cell(2, mark_col) == GameLogic.CellState.EMPTY and game.hearts == 2, "Desfazer remove o X")
	await _click_button(main, "Desfazer")
	_check(game.get_cell(1, wrong_col) == GameLogic.CellState.EMPTY and game.hearts == 3, "Desfazer após erro limpa a casa e devolve o coração")

	# Reiniciar via botão.
	_check(await _click_button(main, "Reiniciar"), "botão Reiniciar encontrado e clicado")
	_check(game.hearts == 3 and game.count_cats() == 0, "Reiniciar limpa o tabuleiro e restaura os corações")

	# Salvar em andamento e reabrir o jogo (fechar e abrir mantém).
	await _click_cell(board, 0, int(game.solution[0]))
	await _click_button(main, "X")
	var mark_col2: int = (int(game.solution[1]) + 2) % game.size
	await _click_cell(board, 1, mark_col2)
	_check(game.count_cats() == 1 and game.get_cell(1, mark_col2) == GameLogic.CellState.MARK, "estado preparado antes de fechar")
	main.queue_free()
	await _wait(4)
	var main2: Control = _new_main()
	await _wait(5)
	var progress2: Label = main2.get("_progress_label")
	_check(progress2.text.begins_with("Continuar do nível 1"), "tela inicial mostra 'Continuar' após reabrir")
	await _click_button(main2, "Jogar")
	await _wait(4)
	var game2: GameLogic = main2.get("_game")
	_check(game2 != null and game2.level == 1, "Jogar após reabrir retoma o nível 1")
	if game2 == null:
		quit(1)
		return
	_check(game2.count_cats() == 1 and game2.get_cell(1, mark_col2) == GameLogic.CellState.MARK, "partida em andamento foi restaurada do arquivo")
	_check(game2.hearts == 3, "corações restaurados")
	var board2: BoardView = main2.get("_board")
	# Reinicia para jogar do zero e vencer clicando em todas as casas da solução.
	await _click_button(main2, "Reiniciar")
	for r in range(game2.size):
		await _click_cell(board2, r, int(game2.solution[r]))
	await _wait(3)
	_check(game2.completed, "clicar em todas as casas da solução vence o nível")
	var overlay: Control = main2.get("_overlay_root")
	_check(overlay.visible, "tela de vitória aparece")
	var overlay_title: Label = main2.get("_overlay_title")
	_check(overlay_title.text == "Parabéns!", "tela de vitória diz Parabéns!")
	var coords_label: Label = main2.get("_coords_label")
	var coords_lines: PackedStringArray = coords_label.text.split("\n")
	_check(coords_lines.size() == 5, "vitória lista as coordenadas dos 5 gatos")
	_check(coords_label.text.contains("Gato 1:") and coords_label.text.contains("Gato 5:"), "coordenadas identificam cada gato")
	_check(await _click_button(main2, "Próximo nível"), "botão Próximo nível encontrado e clicado")
	await _wait(4)
	var game3: GameLogic = main2.get("_game")
	_check(game3 != null and game3.level == 2 and not overlay.visible, "Próximo nível inicia o nível 2")
	var saved: Dictionary = SaveManager.load_data()
	_check(int(saved.get("completed_levels", 0)) == 1, "progresso salvo: 1 nível concluído")
	_check(int(saved.get("current_level", 0)) == 2, "progresso salvo: nível atual 2")
	_check(int(saved.get("total_wins", 0)) == 1, "progresso salvo: 1 vitória")
	SaveManager.delete_save()
	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)
