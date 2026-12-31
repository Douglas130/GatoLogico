extends SceneTree
## Teste headless das regras de partida, dica, revelação, linhas completas,
## escalada, salvamento e nivelamento adaptativo.

var _failures: int = 0

func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok  " + message)
	else:
		_failures += 1
		printerr("FALHA: " + message)

func _init() -> void:
	print("=== Teste Gato Lógico: regras, dicas, desafios e salvamento ===")
	# 1) Tamanhos crescentes.
	_check(GameLogic.size_for_level(1) == 5, "nível 1 começa em 5x5")
	_check(GameLogic.size_for_level(4) == 6, "nível 4 passa para 6x6")
	_check(GameLogic.size_for_level(7) == 7, "nível 7 passa para 7x7")
	_check(GameLogic.size_for_level(10) == 8, "nível 10 chega em 8x8")
	_check(GameLogic.size_for_level(30) == 8, "nível 30 permanece em 8x8")

	# 2) Gestos: toque simples marca X, toque duplo coloca gato, novo toque limpa.
	var game: GameLogic = GameLogic.create_for_level(1)
	_check(game != null, "nível 1 criado")
	if game == null:
		quit(1)
		return
	var sol: Array = game.solution
	var gsize: int = game.size
	var wrong_col: int = (int(sol[0]) + 1) % gsize
	var r_mark: Dictionary = game.single_tap(0, wrong_col)
	_check(String(r_mark["type"]) == "mark" and game.get_cell(0, wrong_col) == GameLogic.CellState.MARK, "toque simples marca X")
	_check(game.hearts == 3, "marcar X não gasta coração")
	var r_clear: Dictionary = game.single_tap(0, wrong_col)
	_check(String(r_clear["type"]) == "clear" and game.get_cell(0, wrong_col) == GameLogic.CellState.EMPTY, "novo toque remove o X")

	# Gato errado perde coração e fica como erro; desfazer restaura.
	var r_wrong: Dictionary = game.place_cat(0, wrong_col)
	_check(String(r_wrong["type"]) == "wrong", "gato errado retorna wrong")
	_check(game.hearts == 2, "gato errado perde 1 coração")
	_check(game.get_cell(0, wrong_col) == GameLogic.CellState.ERROR, "casa errada fica marcada como erro")
	_check(game.undo(), "desfazer disponível após erro")
	_check(game.hearts == 3 and game.get_cell(0, wrong_col) == GameLogic.CellState.EMPTY, "desfazer restaura coração e casa")

	# Gato certo, remoção por toque simples, bloqueio em casa com erro.
	var sol_col0: int = int(sol[0])
	var r_cat: Dictionary = game.place_cat(0, sol_col0)
	_check(String(r_cat["type"]) == "cat" and game.get_cell(0, sol_col0) == GameLogic.CellState.CAT, "toque duplo na casa certa coloca gato")
	_check(game.score >= 10, "gato certo soma pontos")
	_check(String(game.place_cat(0, sol_col0)["type"]) == "blocked", "não sobrescreve gato com outro gato")
	var r_remove: Dictionary = game.single_tap(0, sol_col0)
	_check(String(r_remove["type"]) == "clear" and int(r_remove["previous"]) == GameLogic.CellState.CAT and game.get_cell(0, sol_col0) == GameLogic.CellState.EMPTY, "toque simples remove o gato")
	game.place_cat(1, (int(sol[1]) + 1) % gsize)
	_check(String(game.place_cat(1, (int(sol[1]) + 1) % gsize)["type"]) == "blocked", "casa com X vermelho precisa ser limpa antes")

	# 3) Arrasto: pinta X em casas vazias e não sobrescreve gatos.
	game.restart()
	var cat_cell := Vector2i(2, int(sol[2]))
	game.place_cat(cat_cell.x, cat_cell.y)
	var drag_cells: Array = [Vector2i(0, 0), Vector2i(0, 1), cat_cell]
	if int(sol[0]) == 0 or int(sol[0]) == 1:
		drag_cells[0] = Vector2i(1, 0)
		drag_cells[1] = Vector2i(1, 1)
	var marked := 0
	for cv in drag_cells:
		var cell: Vector2i = cv
		if String(game.paint_x(cell.x, cell.y)["type"]) == "mark":
			marked += 1
	_check(marked == 2, "arrasto marca as casas vazias")
	_check(game.get_cell(cat_cell.x, cat_cell.y) == GameLogic.CellState.CAT, "arrasto não sobrescreve gato")
	_check(String(game.paint_x(drag_cells[0].x, drag_cells[0].y)["type"]) == "skipped", "arrasto não pinta de novo casa já marcada")

	# Arrasto no modo apagar: começa num X e remove X do caminho, sem mexer em gato/erro/vazio.
	var erase_a := Vector2i(4, 0)
	var erase_b := Vector2i(4, 1)
	game.paint_x(erase_a.x, erase_a.y)
	game.paint_x(erase_b.x, erase_b.y)
	var erase_res: Dictionary = game.erase_x(erase_a.x, erase_a.y)
	_check(String(erase_res["type"]) == "erase" and game.get_cell(erase_a.x, erase_a.y) == GameLogic.CellState.EMPTY, "arrasto apagar remove o X inicial")
	_check(String(game.erase_x(erase_b.x, erase_b.y)["type"]) == "erase" and game.get_cell(erase_b.x, erase_b.y) == GameLogic.CellState.EMPTY, "arrasto apagar remove o X seguinte")
	_check(String(game.erase_x(cat_cell.x, cat_cell.y)["type"]) == "skipped" and game.get_cell(cat_cell.x, cat_cell.y) == GameLogic.CellState.CAT, "arrasto apagar não remove gato")
	_check(String(game.erase_x(0, 4)["type"]) == "skipped" and game.get_cell(0, 4) == GameLogic.CellState.EMPTY, "arrasto apagar não marca casa vazia")
	# Modo fixo: num caminho apagar, um X é removido; uma casa vazia permanece vazia.
	game.paint_x(2, 4)
	game.erase_x(2, 4)
	_check(game.get_cell(2, 4) == GameLogic.CellState.EMPTY, "modo apagar do arrasto é consistente no caminho")

	# 4) Aplicar dica (mark e cat).
	game.restart()
	var hint_mark := {
		"type": "mark",
		"cells": [Vector2i(0, (int(sol[0]) + 1) % gsize), Vector2i(1, (int(sol[1]) + 1) % gsize)],
	}
	var ah1: Dictionary = game.apply_hint(hint_mark)
	_check(String(ah1["type"]) == "mark_many" and int(ah1["changed"]) == 2, "aplicar dica marca as casas alvo")
	_check(String(game.apply_hint(hint_mark)["type"]) == "mark_many" and int(game.apply_hint(hint_mark)["changed"]) == 0, "dica repetida não muda nada")
	var cat_target := Vector2i(2, int(sol[2]))
	var ah2: Dictionary = game.apply_hint({"type": "cat", "cell": cat_target})
	_check(String(ah2["type"]) == "cat" and game.get_cell(cat_target.x, cat_target.y) == GameLogic.CellState.CAT, "aplicar dica de gato coloca o gato")
	game.undo()
	_check(game.get_cell(cat_target.x, cat_target.y) != GameLogic.CellState.CAT, "desfazer reverte a dica de gato")

	# 5) Revelar gato: coloca sem gastar coração, inclusive sobre X/erro.
	game.restart()
	var reveal_target := Vector2i(3, int(sol[3]))
	game.single_tap(reveal_target.x, reveal_target.y)
	var rv: Dictionary = game.reveal_cat(reveal_target.x, reveal_target.y)
	_check(String(rv["type"]) == "cat" and game.get_cell(reveal_target.x, reveal_target.y) == GameLogic.CellState.CAT, "revelar gato coloca gato")
	_check(game.hearts == 3, "revelar gato não gasta coração")
	_check(String(game.reveal_cat(reveal_target.x, reveal_target.y)["type"]) == "blocked", "não revela duas vezes na mesma casa")

	# 6) Erro em conta/pergunta custa vida e zera vidas leva ao fim de jogo.
	game.restart()
	var m1: Dictionary = game.register_challenge_mistake()
	_check(String(m1["type"]) == "life_lost" and game.hearts == 2 and not game.game_over, "erro na pergunta perde 1 coração")
	game.register_challenge_mistake()
	var m3: Dictionary = game.register_challenge_mistake()
	_check(String(m3["type"]) == "fail" and game.hearts == 0 and game.game_over, "terceiro erro na pergunta dispara fim de jogo")
	_check(String(game.register_challenge_mistake()["type"]) == "blocked", "erro após fim de jogo é bloqueado")

	# 7) Linha/coluna completa: onda dispara uma vez por linha/coluna.
	game.restart()
	var row_cat_col: int = int(sol[0])
	game.place_cat(0, row_cat_col)
	for c in range(gsize):
		if c != row_cat_col:
			game.paint_x(0, c)
	var waves1: Array = game.check_new_completed_lines()
	var has_row0 := false
	for wv in waves1:
		var w: Dictionary = wv
		if String(w["kind"]) == "row" and int(w["index"]) == 0:
			has_row0 = true
	_check(has_row0, "linha resolvida (gato + X no resto) é detectada")
	var waves2: Array = game.check_new_completed_lines()
	_check(waves2.is_empty(), "linha completa dispara só uma vez por partida")
	for r in range(1, gsize):
		game.paint_x(r, row_cat_col)
	var waves3: Array = game.check_new_completed_lines()
	var has_col := false
	for wv in waves3:
		var w: Dictionary = wv
		if String(w["kind"]) == "col" and int(w["index"]) == row_cat_col:
			has_col = true
	_check(has_col, "coluna resolvida (gato + X no resto) é detectada")

	# 8) Vitória e bloqueio após vencer.
	game.restart()
	var won := false
	for r in range(gsize):
		var res: Dictionary = game.place_cat(r, int(sol[r]))
		if String(res["type"]) == "win":
			won = true
	_check(won, "colocar todos os gatos da solução dispara vitória")
	_check(game.completed and game.count_cats() == gsize, "vitória deixa tabuleiro completo")
	_check(game.cat_cells().size() == gsize, "coordenadas de todos os gatos disponíveis")
	_check(String(game.single_tap(0, 0)["type"]) == "blocked", "toque após vitória é bloqueado")
	game.restart()
	_check(game.hearts == 3 and game.count_cats() == 0 and game.hints_used == 0 and game.reveals_used == 0, "reiniciar zera tabuleiro, vidas e contadores da partida")

	# 9) Falha por gatos errados.
	var fail_game: GameLogic = GameLogic.create_for_level(2)
	_check(fail_game != null, "nível 2 criado")
	if fail_game != null:
		var w1: int = (int(fail_game.solution[0]) + 1) % fail_game.size
		var w2: int = (int(fail_game.solution[1]) + 1) % fail_game.size
		var w3: int = (int(fail_game.solution[2]) + 1) % fail_game.size
		fail_game.place_cat(0, w1)
		fail_game.place_cat(1, w2)
		var last: Dictionary = fail_game.place_cat(2, w3)
		_check(String(last["type"]) == "fail", "terceiro gato errado dispara falha")
		_check(fail_game.hearts == 0 and fail_game.game_over, "falha zera corações")
		_check(String(fail_game.place_cat(3, int(fail_game.solution[3]))["type"]) == "blocked", "toque após falha é bloqueado")

	# 10) Salvar e carregar mantém partida, vidas e contadores de uso.
	var saved_game: GameLogic = GameLogic.create_for_level(5)
	_check(saved_game != null and saved_game.size == 6, "nível 5 tem tabuleiro 6x6")
	if saved_game != null:
		saved_game.place_cat(0, int(saved_game.solution[0]))
		saved_game.single_tap(1, (int(saved_game.solution[1]) + 2) % 6)
		saved_game.hints_used = 2
		saved_game.reveals_used = 1
		var raw: Dictionary = JSON.parse_string(JSON.stringify(saved_game.to_dict()))
		var loaded: GameLogic = GameLogic.from_dict(raw)
		_check(loaded != null, "partida salva é reconstruída do JSON")
		if loaded != null:
			_check(loaded.level == saved_game.level and loaded.size == saved_game.size, "nível e tamanho preservados")
			_check(loaded.hearts == saved_game.hearts, "corações preservados")
			_check(loaded.regions == saved_game.regions and loaded.solution == saved_game.solution, "regiões e solução preservadas")
			_check(loaded.cells == saved_game.cells, "tabuleiro preservado")
			_check(loaded.undo_stack.size() == saved_game.undo_stack.size(), "histórico de desfazer preservado")
			_check(loaded.hints_used == 2 and loaded.reveals_used == 1, "contadores de dica e revelação preservados")
		var broken: Dictionary = saved_game.to_dict()
		broken["solution"] = []
		_check(GameLogic.from_dict(broken) == null, "sessão inválida é rejeitada")

	# 11) Salvamento local em user:// com escrita atômica e novos campos.
	SaveManager.delete_save()
	var data: Dictionary = SaveManager.default_data()
	_check(not data.has("fish") and not data.has("fish_total"), "save não tem mais moeda/peixinhos")
	data["current_level"] = 4
	data["completed_levels"] = 3
	data["total_wins"] = 3
	data["hints_used_total"] = 7
	data["reveals_used_total"] = 2
	data["player_level"] = 2
	data["recent_results"] = [{"correct": true, "fast": true, "ms": 1200}]
	_check(SaveManager.save_data(data), "save_data grava arquivo")
	var read_back: Dictionary = SaveManager.load_data()
	_check(int(read_back.get("current_level", 0)) == 4, "load_data lê nível atual")
	_check(int(read_back.get("total_wins", 0)) == 3, "load_data lê vitórias")
	_check(int(read_back.get("hints_used_total", 0)) == 7 and int(read_back.get("reveals_used_total", 0)) == 2, "load_data lê contadores de uso")
	_check(int(read_back.get("player_level", -1)) == 2, "load_data lê nível adaptativo")
	_check((read_back.get("recent_results", []) as Array).size() == 1, "load_data lê janela de resultados")
	_check(not FileAccess.file_exists(SaveManager.SAVE_PATH + ".tmp"), "arquivo temporário não fica para trás")
	# Compatibilidade com save antigo (v1 com peixinhos): progresso preservado e sem erro.
	var old := {"version": 1, "current_level": 6, "completed_levels": 5, "total_wins": 5, "total_score": 120, "fish": 9, "fish_total": 12}
	var f := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(old))
	f.close()
	var migrated: Dictionary = SaveManager.load_data()
	_check(int(migrated.get("current_level", 0)) == 6 and not migrated.has("fish"), "save antigo migra preservando o nível e descartando peixinhos")
	SaveManager.delete_save()

	# 12) Nivelamento adaptativo: janela de 8, acertos rápidos sobem, erros descem.
	var profile: Dictionary = SaveManager.default_data()
	_check(int(profile["player_level"]) == 1, "jogador começa no nível Médio")
	for i in range(4):
		SaveManager.record_challenge_result(profile, true, 2500)
	_check(int(profile["player_level"]) == 2, "sequência de acertos rápidos sobe para Avançado")
	var profile_weak: Dictionary = SaveManager.default_data()
	for i in range(3):
		SaveManager.record_challenge_result(profile_weak, false, 4000)
	_check(int(profile_weak["player_level"]) == 0, "erros seguidos descem para Fácil")
	# Janela antiga sai: 8 acertos lentos valem +8 -> Avançado; depois 8 erros valem -16 -> Fácil.
	var profile_window: Dictionary = SaveManager.default_data()
	for i in range(8):
		SaveManager.record_challenge_result(profile_window, true, 20000)
	_check(int(profile_window["player_level"]) == 2, "acertos lentos também contam (8 acertos = +8)")
	_check((profile_window["recent_results"] as Array).size() == 8, "janela mantém no máximo 8 resultados")
	for i in range(8):
		SaveManager.record_challenge_result(profile_window, false, 3000)
	_check(int(profile_window["player_level"]) == 0, "depois de 8 erros a janela esquece os acertos antigos e desce para Fácil")
	_check((profile_window["recent_results"] as Array).size() == 8, "janela continua com 8 resultados")

	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)
