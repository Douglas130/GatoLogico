extends SceneTree
## Teste headless das regras de partida, dica, progressão e salvamento.

var _failures: int = 0

func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok  " + message)
	else:
		_failures += 1
		printerr("FALHA: " + message)

func _init() -> void:
	print("=== Teste Gato Lógico: regras e salvamento ===")
	# 1) Tamanhos crescentes.
	_check(GameLogic.size_for_level(1) == 5, "nível 1 começa em 5x5")
	_check(GameLogic.size_for_level(4) == 6, "nível 4 passa para 6x6")
	_check(GameLogic.size_for_level(7) == 7, "nível 7 passa para 7x7")
	_check(GameLogic.size_for_level(10) == 8, "nível 10 chega em 8x8")
	_check(GameLogic.size_for_level(30) == 8, "nível 30 permanece em 8x8")

	# 2) Partida: ciclo de toque, coração, erro, desfazer, reiniciar e vitória.
	var game: GameLogic = GameLogic.create_for_level(1)
	_check(game != null, "nível 1 criado")
	if game == null:
		quit(1)
		return
	var sol: Array = game.solution
	var gsize: int = game.size
	# Achar uma casa errada (que não é a solução da linha).
	var wrong_col: int = (int(sol[0]) + 1) % gsize
	# Em modo Gato, casa errada vira ERROR e perde 1 coração.
	var res: Dictionary = game.tap(0, wrong_col, false)
	_check(String(res["type"]) == "wrong", "gato errado retorna wrong")
	_check(game.hearts == 2, "gato errado perde 1 coração")
	_check(game.get_cell(0, wrong_col) == GameLogic.CellState.ERROR, "casa errada fica marcada como erro")
	# Desfazer devolve a vida e limpa o erro.
	_check(game.undo(), "desfazer disponível após erro")
	_check(game.hearts == 3 and game.get_cell(0, wrong_col) == GameLogic.CellState.EMPTY, "desfazer restaura coração e casa")
	# Modo X marca sem gastar coração e alterna para vazio.
	res = game.tap(0, wrong_col, true)
	_check(String(res["type"]) == "mark" and game.hearts == 3, "modo X marca sem perder coração")
	_check(game.get_cell(0, wrong_col) == GameLogic.CellState.MARK, "casa fica com X")
	res = game.tap(0, wrong_col, true)
	_check(String(res["type"]) == "clear" and game.get_cell(0, wrong_col) == GameLogic.CellState.EMPTY, "segundo toque limpa o X")
	# Casa correta: coloca gato; tocar de novo marca X.
	res = game.tap(0, int(sol[0]), false)
	_check(String(res["type"]) == "cat", "casa da solução coloca gato")
	_check(game.get_cell(0, int(sol[0])) == GameLogic.CellState.CAT, "gato fica no tabuleiro")
	res = game.tap(0, int(sol[0]), false)
	_check(String(res["type"]) == "mark" and game.get_cell(0, int(sol[0])) == GameLogic.CellState.MARK, "tocar de novo no gato marca X")
	# Dica deve apontar uma casa válida enquanto falta gato.
	var before_hint: Dictionary = HintEngine.next_hint(gsize, game.regions, game.solution, game.cells)
	_check(not before_hint.is_empty(), "dica encontra próximo passo")
	if not before_hint.is_empty():
		var hc: Vector2i = before_hint["cell"]
		_check(int(game.solution[hc.x]) == hc.y, "dica aponta uma casa da solução")
		_check(String(before_hint["text"]).contains("coluna") and String(before_hint["text"]).contains("linha"), "dica usa coordenadas em português")
	# Reiniciar limpa tudo.
	game.restart()
	_check(game.hearts == 3 and game.undo_stack.is_empty() and game.count_cats() == 0, "reiniciar limpa tabuleiro, vidas e histórico")
	# Completar o nível: todas as casas da solução viram gato -> vitória.
	var won := false
	for r in range(gsize):
		var r2: Dictionary = game.tap(r, int(sol[r]), false)
		if String(r2["type"]) == "win":
			won = true
	_check(won, "colocar todos os gatos da solução dispara vitória")
	_check(game.completed and game.count_cats() == gsize, "vitória deixa tabuleiro completo")
	_check(game.cat_cells().size() == gsize, "coordenadas de todos os gatos disponíveis")
	# Toque depois da vitória é bloqueado.
	_check(String(game.tap(0, int(sol[0]), false)["type"]) == "blocked", "toque após vitória é bloqueado")

	# 3) Falha: 3 gatos errados seguidos.
	var fail_game: GameLogic = GameLogic.create_for_level(2)
	_check(fail_game != null, "nível 2 criado")
	if fail_game != null:
		fail_game.restart()
		var w1: int = (int(fail_game.solution[0]) + 1) % fail_game.size
		var w2: int = (int(fail_game.solution[1]) + 1) % fail_game.size
		var w3: int = (int(fail_game.solution[2]) + 1) % fail_game.size
		fail_game.tap(0, w1, false)
		fail_game.tap(1, w2, false)
		var last: Dictionary = fail_game.tap(2, w3, false)
		_check(String(last["type"]) == "fail", "terceiro gato errado dispara falha")
		_check(fail_game.hearts == 0 and fail_game.game_over, "falha zera corações")
		_check(String(fail_game.tap(3, int(fail_game.solution[3]), false)["type"]) == "blocked", "toque após falha é bloqueado")

	# 4) Salvar e carregar mantém exatamente a partida em andamento.
	var saved_game: GameLogic = GameLogic.create_for_level(5)
	_check(saved_game != null and saved_game.size == 6, "nível 5 tem tabuleiro 6x6")
	if saved_game != null:
		saved_game.tap(0, int(saved_game.solution[0]), false)
		saved_game.tap(1, (int(saved_game.solution[1]) + 2) % 6, true)
		var raw: Dictionary = JSON.parse_string(JSON.stringify(saved_game.to_dict()))
		var loaded: GameLogic = GameLogic.from_dict(raw)
		_check(loaded != null, "partida salva é reconstruída do JSON")
		if loaded != null:
			_check(loaded.level == saved_game.level and loaded.size == saved_game.size, "nível e tamanho preservados")
			_check(loaded.hearts == saved_game.hearts, "corações preservados")
			_check(loaded.regions == saved_game.regions and loaded.solution == saved_game.solution, "regiões e solução preservadas")
			_check(loaded.cells == saved_game.cells, "tabuleiro preservado")
			_check(loaded.undo_stack.size() == saved_game.undo_stack.size(), "histórico de desfazer preservado")
		# Sessão corrompida é rejeitada.
		var broken: Dictionary = saved_game.to_dict()
		broken["solution"] = []
		broken.erase("solution")
		_check(GameLogic.from_dict(broken) == null, "sessão inválida é rejeitada")

	# 5) Salvamento local em user:// com escrita atômica.
	SaveManager.delete_save()
	var data: Dictionary = SaveManager.default_data()
	data["current_level"] = 4
	data["completed_levels"] = 3
	data["total_wins"] = 3
	_check(SaveManager.save_data(data), "save_data grava arquivo")
	var read_back: Dictionary = SaveManager.load_data()
	_check(int(read_back.get("current_level", 0)) == 4, "load_data lê nível atual")
	_check(int(read_back.get("total_wins", 0)) == 3, "load_data lê vitórias")
	_check(not FileAccess.file_exists(SaveManager.SAVE_PATH + ".tmp"), "arquivo temporário não fica para trás")
	SaveManager.delete_save()

	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)
