extends SceneTree
## Teste de integração com display: simula mouse de verdade (cliques, duplo
## clique e arrasto) na interface, dica com conta, revelação com pergunta,
## perda de vida, fim de jogo, vitória, próximo nível e reabertura.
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

func _click_play(node: Node) -> bool:
	var btn: Button = node.get("_play_btn")
	if btn == null:
		return false
	await _click(btn.get_global_rect().get_center())
	await _wait(2)
	return true

func _cell_pos(board: BoardView, row: int, col: int) -> Vector2:
	return board.get_global_transform_with_canvas() * board.cell_center_local(row, col)

## Um toque real (down + up) sem esperar a janela de toque duplo.
func _tap(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	root.push_input(motion, true)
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

func _single_click_cell(board: BoardView, row: int, col: int) -> void:
	await _tap(_cell_pos(board, row, col))
	# Espera a janela de toque duplo (450 ms) + folga.
	await _sleep(0.55)
	await _wait(2)

func _double_click_cell(board: BoardView, row: int, col: int) -> void:
	var pos: Vector2 = _cell_pos(board, row, col)
	await _tap(pos)
	await _tap(pos)
	await _wait(2)

func _drag(board: BoardView, cells: Array) -> void:
	var start: Vector2 = _cell_pos(board, int((cells[0] as Vector2i).x), int((cells[0] as Vector2i).y))
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = start
	down.global_position = start
	root.push_input(down, true)
	await process_frame
	for i in range(1, cells.size()):
		var cv: Vector2i = cells[i]
		var pos: Vector2 = _cell_pos(board, cv.x, cv.y)
		var mm := InputEventMouseMotion.new()
		mm.position = pos
		mm.global_position = pos
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(mm, true)
		await process_frame
	var last: Vector2i = cells[cells.size() - 1]
	var end_pos: Vector2 = _cell_pos(board, last.x, last.y)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = end_pos
	up.global_position = end_pos
	root.push_input(up, true)
	await process_frame
	await _wait(2)

func _enter_number(main: Node, number_text: String) -> void:
	var math_box: Node = main.get("_math_box")
	for i in range(number_text.length()):
		var ch: String = number_text[i]
		if ch == "-":
			await _click_button(math_box, "±")
		else:
			await _click_button(math_box, ch)

func _new_main() -> Control:
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	return main

func _run() -> void:
	print("=== Teste Gato Lógico: interface com gestos e desafios reais ===")
	SaveManager.delete_save()
	var main: Control = _new_main()
	await _wait(5)
	# A abertura do Prof. Douglas (1.3.0) fica por cima até ser dispensada.
	main.call("_hide_opening")
	await _wait(3)
	var progress_label: Label = main.get("_progress_label")
	_check(progress_label.text.contains("Nível 1"), "tela inicial mostra o nível 1")

	_check(await _click_play(main), "botão Jogar encontrado e clicado")
	await _wait(4)
	var game: GameLogic = main.get("_game")
	_check(game != null and game.level == 1 and game.size == 5, "clique em Jogar inicia o nível 1 em 5x5")
	if game == null:
		printerr("Sem jogo; teste interrompido.")
		quit(1)
		return
	var board: BoardView = main.get("_board")
	var hint_label: Label = main.get("_hint_label")
	var sol: Array = game.solution

	# 1) Toque simples marca X; novo toque limpa.
	var mark_col: int = (int(sol[0]) + 1) % game.size
	await _single_click_cell(board, 0, mark_col)
	_check(game.get_cell(0, mark_col) == GameLogic.CellState.MARK, "clique simples real marca X")
	_check(game.hearts == 3, "marcar X não gasta coração")
	_check(hint_label.text.contains("X marcado em (coluna"), "mensagem confirma o X com coordenadas")
	await _single_click_cell(board, 0, mark_col)
	_check(game.get_cell(0, mark_col) == GameLogic.CellState.EMPTY, "segundo clique simples limpa o X")

	# 2) Toque duplo coloca gato (certo) e gato errado perde vida.
	await _double_click_cell(board, 0, int(sol[0]))
	_check(game.get_cell(0, int(sol[0])) == GameLogic.CellState.CAT, "duplo clique real numa casa certa coloca gato")
	_check(game.hearts == 3, "gato correto mantém os 3 corações")
	var wrong_col: int = (int(sol[1]) + 2) % game.size
	await _double_click_cell(board, 1, wrong_col)
	_check(game.get_cell(1, wrong_col) == GameLogic.CellState.ERROR, "duplo clique real numa casa errada marca erro")
	_check(game.hearts == 2, "gato errado perde 1 coração")
	_check(hint_label.text.contains("perdeu 1 coração"), "mensagem explica a perda de vida")

	# 3) Arrasto marca X nas casas vazias e não sobrescreve gato.
	var drag_a := Vector2i(3, (int(sol[3]) + 1) % game.size)
	var drag_b := Vector2i(3, (int(sol[3]) + 2) % game.size)
	await _drag(board, [drag_a, drag_b])
	_check(game.get_cell(drag_a.x, drag_a.y) == GameLogic.CellState.MARK, "arrasto real marca a primeira casa")
	_check(game.get_cell(drag_b.x, drag_b.y) == GameLogic.CellState.MARK, "arrasto real marca a casa seguinte")
	_check(game.hearts == 2, "arrastar não gasta coração")
	_check(hint_label.text.contains("2 X marcados com o arrasto"), "mensagem confirma os X do arrasto")
	# Arrasto saindo de cima do gato para a casa vizinha: gato permanece.
	var neighbor_col: int = (int(sol[0]) + 1) % game.size
	await _drag(board, [Vector2i(0, int(sol[0])), Vector2i(0, neighbor_col)])
	_check(game.get_cell(0, int(sol[0])) == GameLogic.CellState.CAT, "arrasto não sobrescreve gato")
	_check(game.get_cell(0, neighbor_col) == GameLogic.CellState.MARK, "arrasto marca a casa vazia vizinha do gato")
	_check(game.hearts == 2, "arrasto sobre gato não muda as vidas")

	# 4) Desfazer remove os X do arrasto, o erro e devolve o coração.
	for i in range(5):
		await _click_button(main, "Desfazer")
	_check(game.get_cell(drag_a.x, drag_a.y) == GameLogic.CellState.EMPTY and game.get_cell(drag_b.x, drag_b.y) == GameLogic.CellState.EMPTY, "Desfazer remove os X do arrasto")
	_check(game.get_cell(1, wrong_col) == GameLogic.CellState.EMPTY and game.hearts == 3, "Desfazer após erro limpa a casa e devolve o coração")

	# 4b) Arrasto começando em X apaga os X do caminho, sem apagar gato.
	var erase_a := Vector2i(4, 0)
	var erase_b := Vector2i(4, 1)
	await _single_click_cell(board, erase_a.x, erase_a.y)
	await _single_click_cell(board, erase_b.x, erase_b.y)
	_check(game.get_cell(erase_a.x, erase_a.y) == GameLogic.CellState.MARK and game.get_cell(erase_b.x, erase_b.y) == GameLogic.CellState.MARK, "dois X preparados para o arrasto apagar")
	await _drag(board, [erase_a, erase_b])
	_check(game.get_cell(erase_a.x, erase_a.y) == GameLogic.CellState.EMPTY and game.get_cell(erase_b.x, erase_b.y) == GameLogic.CellState.EMPTY, "arrasto sobre X apaga os X do trajeto")
	_check(game.hearts == 3, "apagar X com arrasto não perde vida")

	# 5) Reiniciar via botão.
	_check(await _click_button(main, "Reiniciar"), "botão Reiniciar encontrado e clicado")
	_check(game.hearts == 3 and game.count_cats() == 0, "Reiniciar limpa o tabuleiro e restaura os corações")

	# 6) Dica: exige conta. Coloca um gato para o motor ter uma regra de eliminação.
	await _double_click_cell(board, 0, int(sol[0]))
	_check(game.count_cats() == 1, "gato preparado antes da dica")
	_check(await _click_button(main, "Dica"), "botão Dica encontrado e clicado")
	await _wait(2)
	var challenge_root: Control = main.get("_challenge_root")
	var challenge_mode: String = String(main.get("_challenge_mode"))
	var math_box: VBoxContainer = main.get("_math_box")
	var mc_box: VBoxContainer = main.get("_mc_box")
	var hint_root: Control = main.get("_hint_root")
	_check(challenge_root.visible and challenge_mode == "hint_math", "Dica abre a tela da conta")
	_check(math_box.visible and not mc_box.visible, "tela da conta mostra o teclado numérico")
	var player_badge: Label = main.get("_player_level_badge")
	var question_badge: Label = main.get("_challenge_level_badge")
	_check(player_badge.text.begins_with("Nível:"), "tela da pergunta mostra o nível do jogador de forma discreta")
	_check(question_badge.text.begins_with("Pergunta:"), "tela da pergunta mostra a faixa da pergunta")
	_check(not (challenge_mode == "hint_math" and hint_root.visible), "dica ainda não abriu antes de acertar")
	var challenge_hearts: Array = main.get("_challenge_hearts")
	_check(challenge_hearts.size() == 3 and (challenge_hearts[0] as HeartArt).filled and (challenge_hearts[2] as HeartArt).filled, "tela da conta mostra as 3 vidas cheias")

	# 6a) Errar a conta perde vida, não abre a dica e oferece nova conta.
	var math_cur: Dictionary = main.get("_math_current")
	var wrong_answer: int = int(math_cur.get("answer", 0)) + 1
	await _enter_number(main, str(wrong_answer))
	_check(await _click_button(main, "Conferir resposta"), "botão Conferir resposta clicado")
	await _wait(3)
	var feedback: Label = main.get("_challenge_feedback")
	_check(game.hearts == 2, "errar a conta perde 1 vida")
	_check(not hint_root.visible, "errar a conta não abre a dica")
	_check(feedback.text.contains("perdeu uma vida"), "feedback da conta informa a perda de vida")
	await _sleep(0.22)
	_check(not (challenge_hearts[2] as HeartArt).filled, "coração da tela da conta apaga com a perda")
	var saved_mid: Dictionary = SaveManager.load_data()
	var sess_mid: Variant = saved_mid.get("session", null)
	_check(typeof(sess_mid) == TYPE_DICTIONARY and int((sess_mid as Dictionary).get("hearts", -1)) == 2, "vidas da partida são salvas após erro na conta")
	await _sleep(1.55)
	_check(not bool(main.get("_math_locked")) and challenge_root.visible, "após errar, uma nova conta fica pronta")
	_check(await _click_button(main, "Voltar"), "botão Voltar da conta clicado")
	_check(not challenge_root.visible and not hint_root.visible, "Voltar fecha a conta sem abrir dica")
	_check(game.hints_used == 0 and game.get_cell(0, int(sol[0])) == GameLogic.CellState.CAT, "cancelar a conta não aplica dica nem muda o tabuleiro")

	# 6b) Acertar a conta abre a dica; fechar sem aplicar não conta uso.
	await _click_button(main, "Dica")
	await _wait(2)
	math_cur = main.get("_math_current")
	await _enter_number(main, str(int(math_cur["answer"])))
	await _click_button(main, "Conferir resposta")
	await _sleep(0.80)
	_check(hint_root.visible, "acertar a conta abre a dica explicada")
	_check(game.hearts == 2, "acertar a conta não gasta vida")
	var hint_text: Label = main.get("_hint_text")
	var hint_glow: HintGlow = main.get("_hint_glow")
	_check(hint_glow.highlight_cells.size() > 0, "dica destaca casas no tabuleiro")
	_check(hint_text.text.contains("gato em (coluna %d, linha 1)" % (int(sol[0]) + 1)), "dica explica a regra com coordenadas")
	var hint_primary: Button = main.get("_hint_primary")
	var hint_secondary: Button = main.get("_hint_secondary")
	_check(hint_primary.text == "Aplicar automaticamente" and hint_secondary.text == "Fechar sem aplicar", "dica oferece aplicar ou fechar sem aplicar")
	_check(await _click_button(main, "Fechar sem aplicar"), "botão Fechar sem aplicar clicado")
	_check(not hint_root.visible and game.hints_used == 0, "fechar sem aplicar não usa a dica")
	_check(game.get_cell(1, (int(sol[1]) + 1) % 5) == GameLogic.CellState.EMPTY, "fechar sem aplicar não marca casas")

	# 6c) Acertar de novo e aplicar automaticamente.
	await _click_button(main, "Dica")
	await _wait(2)
	math_cur = main.get("_math_current")
	await _enter_number(main, str(int(math_cur["answer"])))
	await _click_button(main, "Conferir resposta")
	await _sleep(0.80)
	_check(hint_root.visible, "segunda dica explicada aberta")
	_check(await _click_button(main, "Aplicar automaticamente"), "botão Aplicar automaticamente clicado")
	await _wait(3)
	_check(not hint_root.visible, "dica fecha depois de aplicar")
	_check(game.hints_used == 1, "dica aplicada conta 1 uso na partida")
	var prof_after_hint: Dictionary = SaveManager.load_data()
	_check(int(prof_after_hint.get("hints_used_total", 0)) == 1, "uso total de dicas fica salvo")
	var some_mark := false
	for c in range(game.size):
		if c != int(sol[0]) and game.get_cell(0, c) == GameLogic.CellState.MARK:
			some_mark = true
	_check(some_mark, "aplicar dica marcou X nas casas de eliminação")

	# 7) Revelar gato: múltipla escolha com 4 alternativas e nível visível.
	await _click_button(main, "Revelar")
	await _wait(2)
	_check(challenge_root.visible and String(main.get("_challenge_mode")) == "reveal_mc", "Revelar abre a pergunta de múltipla escolha")
	_check(mc_box.visible and not math_box.visible, "tela de múltipla escolha mostra as alternativas")
	var mc_buttons: Array = main.get("_mc_buttons")
	_check(mc_buttons.size() == 4, "pergunta de múltipla escolha tem 4 alternativas")
	_check(player_badge.text.begins_with("Nível:") and question_badge.text.begins_with("Pergunta:"), "selos de nível e faixa visíveis na pergunta")
	_check((challenge_hearts[0] as HeartArt).filled and not (challenge_hearts[2] as HeartArt).filled, "vidas atuais aparecem na tela da pergunta")

	# 7a) Errar a pergunta perde vida e não revela gato.
	var mc_cur: Dictionary = main.get("_mc_current")
	var old_mc_id: String = String(mc_cur.get("id", ""))
	var mc_answer: int = int(mc_cur.get("answer", 0))
	var wrong_idx: int = (mc_answer + 1) % 4
	var hearts_before_mc: int = game.hearts
	var cats_before_mc: int = game.count_cats()
	await _click((mc_buttons[wrong_idx] as Button).get_global_rect().get_center())
	await _wait(3)
	_check(game.hearts == hearts_before_mc - 1, "errar a pergunta de múltipla escolha perde 1 vida")
	_check(game.count_cats() == cats_before_mc and game.reveals_used == 0, "errar a pergunta não revela gato")
	var feedback_mc: Label = main.get("_challenge_feedback")
	_check(feedback_mc.text.contains("perdeu uma vida") and feedback_mc.text.contains("A resposta certa era"), "feedback da pergunta informa a vida e a resposta certa")
	var saved_mc: Dictionary = SaveManager.load_data()
	_check(int(((saved_mc.get("session", {}) as Dictionary).get("hearts", -1))) == game.hearts, "vidas salvas depois de erro na pergunta")
	await _sleep(3.7)
	_check(String(main.get("_mc_current").get("id", "")) != old_mc_id, "após errar, vem outra pergunta (sem repetir a anterior)")
	_check(not bool(main.get("_mc_locked")) and challenge_root.visible, "nova pergunta fica pronta para responder")

	# 7b) Acertar revela um gato sem perder vida.
	mc_cur = main.get("_mc_current")
	mc_answer = int(mc_cur.get("answer", 0))
	mc_buttons = main.get("_mc_buttons")
	var hearts_before_right: int = game.hearts
	await _click((mc_buttons[mc_answer] as Button).get_global_rect().get_center())
	await _sleep(1.9)
	_check(game.count_cats() == cats_before_mc + 1, "acertar a pergunta revela 1 gato")
	_check(game.reveals_used == 1, "revelação conta 1 uso na partida")
	_check(game.hearts == hearts_before_right, "acertar a pergunta não perde vida")
	_check(not challenge_root.visible, "tela da pergunta fecha ao revelar")
	_check(hint_label.text.contains("Gato revelado em (coluna"), "mensagem confirma o gato revelado com coordenadas")
	var prof_after_reveal: Dictionary = SaveManager.load_data()
	_check(int(prof_after_reveal.get("reveals_used_total", 0)) == 1, "uso total de revelações fica salvo")
	_check((prof_after_reveal.get("recent_results", []) as Array).size() >= 3, "resultados das perguntas entram na janela adaptativa")

	# 8) Zerar as vidas errando pergunta leva ao fim de jogo e reinicia sem travar.
	game.hearts = 1
	main.call("_update_hud")
	await _click_button(main, "Revelar")
	await _wait(2)
	mc_cur = main.get("_mc_current")
	mc_buttons = main.get("_mc_buttons")
	wrong_idx = (int(mc_cur.get("answer", 0)) + 1) % 4
	await _click((mc_buttons[wrong_idx] as Button).get_global_rect().get_center())
	await _sleep(3.8)
	_check(game.hearts == 0 and game.game_over, "perder a última vida na pergunta leva ao fim de jogo")
	var overlay: Control = main.get("_overlay_root")
	var overlay_title: Label = main.get("_overlay_title")
	_check(overlay.visible and overlay_title.text == "Fim dos corações", "tela de fim de partida aparece")
	_check(not challenge_root.visible, "tela da pergunta fecha no fim de jogo")
	var saved_over: Dictionary = SaveManager.load_data()
	_check(typeof(saved_over.get("session", null)) == TYPE_DICTIONARY, "partida com fim de jogo permanece salva")
	_check(await _click_button(main, "Tentar de novo"), "botão Tentar de novo encontrado e clicado")
	await _wait(4)
	_check(not game.game_over and game.hearts == 3 and game.count_cats() == 0, "Tentar de novo reinicia o nível com 3 vidas")
	_check(not overlay.visible, "tela de fim de jogo fecha ao reiniciar")

	# 9) Vencer o nível com duplo clique real em todas as casas da solução.
	for r in range(game.size):
		await _double_click_cell(board, r, int(sol[r]))
	await _sleep(0.75)
	_check(game.completed, "duplo clique em todas as casas da solução vence o nível")
	_check(overlay.visible and overlay_title.text == "Parabéns!", "tela de vitória aparece com Parabéns")
	var coords_label: Label = main.get("_coords_label")
	var coords_lines: PackedStringArray = coords_label.text.split("\n")
	_check(coords_lines.size() == 5, "vitória lista as coordenadas dos 5 gatos")
	_check(coords_label.text.contains("Gato 1:") and coords_label.text.contains("Gato 5:"), "coordenadas identificam cada gato")
	_check(await _click_button(main, "Próximo nível"), "botão Próximo nível encontrado e clicado")
	await _wait(4)
	var game_next: GameLogic = main.get("_game")
	_check(game_next != null and game_next.level == 2 and not overlay.visible, "Próximo nível inicia o nível 2")
	var saved_end: Dictionary = SaveManager.load_data()
	_check(int(saved_end.get("completed_levels", 0)) == 1, "progresso salvo: 1 nível concluído")
	_check(int(saved_end.get("current_level", 0)) == 2, "progresso salvo: nível atual 2")
	_check(int(saved_end.get("total_wins", 0)) == 1, "progresso salvo: 1 vitória")
	_check(saved_end.has("player_level") and saved_end.has("recent_results"), "progresso salvo guarda nivelamento adaptativo")

	# 10) Fechar e reabrir o jogo restaura partida, vidas e nivelamento.
	var board_next: BoardView = main.get("_board")
	await _double_click_cell(board_next, 0, int(game_next.solution[0]))
	await _single_click_cell(board_next, 1, (int(game_next.solution[1]) + 1) % game_next.size)
	_check(game_next.count_cats() == 1 and game_next.hearts == 3, "estado preparado antes de fechar")
	main.queue_free()
	await _wait(4)
	var main2: Control = _new_main()
	await _wait(5)
	# A abertura do Prof. Douglas também aparece na segunda instância.
	main2.call("_hide_opening")
	await _wait(2)
	var progress2: Label = main2.get("_progress_label")
	_check(progress2.text.begins_with("Continuar do nível 2"), "tela inicial mostra 'Continuar' no nível 2 após reabrir")
	await _click_play(main2)
	await _wait(4)
	var game2: GameLogic = main2.get("_game")
	_check(game2 != null and game2.level == 2 and game2.count_cats() == 1, "partida em andamento foi restaurada do arquivo")
	var saved_final: Dictionary = SaveManager.load_data()
	_check(int(saved_final.get("player_level", -1)) == int(saved_end.get("player_level", -2)), "nivelamento adaptativo persiste ao reabrir")

	main2.queue_free()
	await _wait(2)
	SaveManager.delete_save()
	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)
