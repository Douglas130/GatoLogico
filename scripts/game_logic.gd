class_name GameLogic
extends RefCounted
## Estado e regras de uma partida do Gato Lógico, sem depender da interface.

const MAX_HEARTS := 3
const MAX_UNDO := 80

enum CellState { EMPTY, CAT, MARK, ERROR }

var level: int = 1
## Seed usada para gerar o tabuleiro; permite replay exato de um nível concluído.
var seed: int = 0
var size: int = 5
## "level" = fase normal; "daily" = desafio diário (não avança o nível).
var kind: String = "level"
var daily_date: String = ""
var regions: Array = []
var solution: Array = []
var cells: Array = []
var hearts: int = MAX_HEARTS
var mistakes: int = 0
var score: int = 0
## Quantas dicas explicadas e revelações foram usadas nesta partida (escalada das perguntas).
var hints_used: int = 0
var reveals_used: int = 0
var game_over: bool = false
var completed: bool = false
var undo_stack: Array = []
## Linhas e colunas que já dispararam a onda luminosa nesta partida.
var completed_lines: Array = []
var completed_cols: Array = []

## Tamanho crescente: 5x5 nos níveis 1-3, 6x6 em 4-6, 7x7 em 7-9 e 8x8 do 10 em diante.
static func size_for_level(level_value: int) -> int:
	if level_value <= 3:
		return 5
	if level_value <= 6:
		return 6
	if level_value <= 9:
		return 7
	return 8

## Cria uma partida nova e determinística para o nível informado.
static func create_for_level(level_value: int) -> GameLogic:
	var lvl: int = maxi(1, level_value)
	var sz: int = size_for_level(lvl)
	var board: Dictionary = {}
	var used_seed := 0
	# O seed depende do nível; se um seed não gerar, tenta o próximo sal deterministicamente.
	for salt in range(12):
		var seed_value: int = lvl * 1000003 + salt * 7919 + 424242
		board = PuzzleGenerator.generate(sz, seed_value, 800)
		if not board.is_empty():
			used_seed = seed_value
			break
	if board.is_empty():
		push_error("Gato Lógico: não foi possível gerar o nível %d" % lvl)
		return null
	var game: GameLogic = create_from_board(sz, board["regions"], board["solution"], lvl, "level", "")
	game.seed = used_seed
	return game

## Cria uma partida nova a partir de uma seed explícita.
## Usado para replay de níveis concluídos: o mesmo seed regenera o mesmo tabuleiro.
static func create_for_level_with_seed(level_value: int, seed_value: int) -> GameLogic:
	var lvl: int = maxi(1, level_value)
	var sz: int = size_for_level(lvl)
	var board: Dictionary = {}
	var used_seed := seed_value
	for salt in range(12):
		var candidate: int = seed_value + salt * 7919
		board = PuzzleGenerator.generate(sz, candidate, 800)
		if not board.is_empty():
			used_seed = candidate
			break
	if board.is_empty():
		push_error("Gato Lógico: seed %d não gerou o nível %d" % [seed_value, lvl])
		return null
	var game: GameLogic = create_from_board(sz, board["regions"], board["solution"], lvl, "level", "")
	game.seed = used_seed
	return game

## Seed primária de um nível (o primeiro que create_for_level tenta).
static func seed_for_level(level_value: int) -> int:
	return maxi(1, level_value) * 1000003 + 424242

## Cria uma partida a partir de um tabuleiro já validado (fases ou desafio diário).
static func create_from_board(board_size: int, board_regions: Array, board_solution: Array, level_value: int = 1, board_kind: String = "level", date_key: String = "") -> GameLogic:
	var sz: int = clampi(board_size, 4, 10)
	var game := GameLogic.new()
	game.level = maxi(1, level_value)
	game.size = sz
	game.kind = board_kind if board_kind == "daily" else "level"
	game.daily_date = date_key if game.kind == "daily" else ""
	game.regions = _copy_grid(board_regions)
	for value in board_solution:
		game.solution.append(int(value))
	game.cells = _empty_grid(sz)
	game.hearts = MAX_HEARTS
	game.mistakes = 0
	game.score = 0
	game.hints_used = 0
	game.reveals_used = 0
	game.game_over = false
	game.completed = false
	game.undo_stack.clear()
	game.completed_lines.clear()
	game.completed_cols.clear()
	return game

static func _empty_grid(sz: int) -> Array:
	var grid: Array = []
	for r in range(sz):
		var row: Array = []
		row.resize(sz)
		row.fill(CellState.EMPTY)
		grid.append(row)
	return grid

static func _copy_grid(grid: Array) -> Array:
	var out: Array = []
	for r in range(grid.size()):
		var row_src: Array = grid[r]
		var row: Array = []
		for c in range(row_src.size()):
			row.append(int(row_src[c]))
		out.append(row)
	return out

func _push_undo() -> void:
	undo_stack.append({
		"cells": _copy_grid(cells),
		"hearts": hearts,
		"mistakes": mistakes,
		"score": score,
	})
	if undo_stack.size() > MAX_UNDO:
		undo_stack.remove_at(0)

func get_cell(row: int, col: int) -> int:
	if row < 0 or row >= size or col < 0 or col >= size:
		return CellState.EMPTY
	return int(cells[row][col])

func count_cats() -> int:
	var total := 0
	for r in range(size):
		for c in range(size):
			if int(cells[r][c]) == CellState.CAT:
				total += 1
	return total

## Coordenadas dos gatos como Vector2i(linha, coluna), em ordem de linha.
func cat_cells() -> Array:
	var out: Array = []
	for r in range(size):
		for c in range(size):
			if int(cells[r][c]) == CellState.CAT:
				out.append(Vector2i(r, c))
	return out

func _is_locked() -> bool:
	return completed or game_over

## Toque simples: casa vazia vira X; casa marcada (X, gato ou erro) é limpa.
func single_tap(row: int, col: int) -> Dictionary:
	if _is_locked() or row < 0 or row >= size or col < 0 or col >= size:
		return {"type": "blocked"}
	var state: int = int(cells[row][col])
	if state == CellState.EMPTY:
		_push_undo()
		cells[row][col] = CellState.MARK
		return {"type": "mark", "row": row, "col": col}
	_push_undo()
	var previous: int = state
	cells[row][col] = CellState.EMPTY
	if previous == CellState.CAT:
		score = maxi(0, score - 10)
	return {"type": "clear", "row": row, "col": col, "previous": previous}

## Toque duplo: tenta colocar um gato (em casa vazia ou com X).
func place_cat(row: int, col: int) -> Dictionary:
	if _is_locked() or row < 0 or row >= size or col < 0 or col >= size:
		return {"type": "blocked"}
	var state: int = int(cells[row][col])
	# Gato já colocado ou X vermelho pendente: limpar com toque simples antes.
	if state == CellState.CAT or state == CellState.ERROR:
		return {"type": "blocked"}
	_push_undo()
	if int(solution[row]) == col:
		cells[row][col] = CellState.CAT
		score += 10
		if count_cats() == size:
			completed = true
			return {"type": "win", "row": row, "col": col}
		return {"type": "cat", "row": row, "col": col}
	cells[row][col] = CellState.ERROR
	mistakes += 1
	hearts = maxi(0, hearts - 1)
	score = maxi(0, score - 5)
	if hearts <= 0:
		game_over = true
		return {"type": "fail", "row": row, "col": col}
	return {"type": "wrong", "row": row, "col": col}

## Marcação contínua (arrasto no modo marcar): só converte casas vazias em X.
## Casas com gato, erro ou X já existente não são sobrescritas.
func paint_x(row: int, col: int) -> Dictionary:
	if _is_locked() or row < 0 or row >= size or col < 0 or col >= size:
		return {"type": "blocked"}
	var state: int = int(cells[row][col])
	if state != CellState.EMPTY:
		return {"type": "skipped", "row": row, "col": col}
	_push_undo()
	cells[row][col] = CellState.MARK
	return {"type": "mark", "row": row, "col": col}

## Arrasto no modo apagar: remove apenas X comum (MARK) do caminho.
## Gatos, erros vermelhos e casas vazias não são alterados.
func erase_x(row: int, col: int) -> Dictionary:
	if _is_locked() or row < 0 or row >= size or col < 0 or col >= size:
		return {"type": "blocked"}
	var state: int = int(cells[row][col])
	if state != CellState.MARK:
		return {"type": "skipped", "row": row, "col": col}
	_push_undo()
	cells[row][col] = CellState.EMPTY
	return {"type": "erase", "row": row, "col": col}

## Erro ao responder a conta ou a pergunta de revelar gato: custa 1 coração,
## igual a um gato errado, sem mexer em casas do tabuleiro. Não entra no
## histórico de desfazer. Retorna {"type": "life_lost"|"fail"|"blocked"}.
func register_challenge_mistake() -> Dictionary:
	if _is_locked():
		return {"type": "blocked"}
	mistakes += 1
	hearts = maxi(0, hearts - 1)
	score = maxi(0, score - 5)
	if hearts <= 0:
		game_over = true
		return {"type": "fail"}
	return {"type": "life_lost"}

## Aplica uma dica já calculada: marca X em várias casas ou coloca um gato.
func apply_hint(hint: Dictionary) -> Dictionary:
	if _is_locked():
		return {"type": "blocked"}
	var kind: String = String(hint.get("type", "none"))
	if kind == "mark":
		var target_cells: Array = hint.get("cells", [])
		var changed: int = 0
		var snapshot_taken := false
		for cell_variant in target_cells:
			var cell: Vector2i = cell_variant
			if get_cell(cell.x, cell.y) != CellState.EMPTY:
				continue
			if not snapshot_taken:
				_push_undo()
				snapshot_taken = true
			cells[cell.x][cell.y] = CellState.MARK
			changed += 1
		return {"type": "mark_many", "changed": changed}
	if kind == "cat":
		var target: Vector2i = hint.get("cell", Vector2i(-1, -1))
		if target.x < 0 or target.x >= size or target.y < 0 or target.y >= size:
			return {"type": "blocked"}
		if get_cell(target.x, target.y) == CellState.CAT:
			return {"type": "blocked"}
		return place_cat(target.x, target.y)
	return {"type": "blocked"}

## Coloca um gato revelado sem gastar coração (o desafio de pergunta é tratado na interface).
func reveal_cat(row: int, col: int) -> Dictionary:
	if _is_locked() or row < 0 or row >= size or col < 0 or col >= size:
		return {"type": "blocked"}
	if int(cells[row][col]) == CellState.CAT:
		return {"type": "blocked"}
	_push_undo()
	cells[row][col] = CellState.CAT
	if count_cats() == size:
		completed = true
		return {"type": "win", "row": row, "col": col}
	return {"type": "cat", "row": row, "col": col}

## Verifica linhas/colunas recém-resolvidas (1 gato certo + restante com X).
## Retorna lista de {"kind": "row"|"col", "index": int} sem repetir na mesma partida.
func check_new_completed_lines() -> Array:
	var fresh: Array = []
	if completed or game_over:
		return fresh
	for r in range(size):
		if completed_lines.has(r):
			continue
		var ok := true
		var cat_count := 0
		for c in range(size):
			var st: int = int(cells[r][c])
			if st == CellState.CAT:
				cat_count += 1
				if int(solution[r]) != c:
					ok = false
					break
			elif st != CellState.MARK:
				ok = false
				break
		if ok and cat_count == 1:
			completed_lines.append(r)
			fresh.append({"kind": "row", "index": r})
	for c in range(size):
		if completed_cols.has(c):
			continue
		var ok := true
		var cat_count := 0
		for r in range(size):
			var st: int = int(cells[r][c])
			if st == CellState.CAT:
				cat_count += 1
				if int(solution[r]) != c:
					ok = false
					break
			elif st != CellState.MARK:
				ok = false
				break
		if ok and cat_count == 1:
			completed_cols.append(c)
			fresh.append({"kind": "col", "index": c})
	return fresh

## Aplica um toque no estilo antigo (mantido para compatibilidade de testes e saves).
## mark_mode = true: casa vazia vira X sem tentar colocar gato (não gasta coração).
## Retorna {"type": "blocked"|"cat"|"mark"|"clear"|"wrong"|"fail"|"win", ...}.
func tap(row: int, col: int, mark_mode: bool = false) -> Dictionary:
	if _is_locked():
		return {"type": "blocked"}
	if row < 0 or row >= size or col < 0 or col >= size:
		return {"type": "blocked"}
	var state: int = int(cells[row][col])
	if state == CellState.EMPTY:
		if mark_mode:
			_push_undo()
			cells[row][col] = CellState.MARK
			return {"type": "mark", "row": row, "col": col}
		if int(solution[row]) == col:
			_push_undo()
			cells[row][col] = CellState.CAT
			score += 10
			if count_cats() == size:
				completed = true
				return {"type": "win", "row": row, "col": col}
			return {"type": "cat", "row": row, "col": col}
		_push_undo()
		cells[row][col] = CellState.ERROR
		mistakes += 1
		hearts = maxi(0, hearts - 1)
		score = maxi(0, score - 5)
		if hearts <= 0:
			game_over = true
			return {"type": "fail", "row": row, "col": col}
		return {"type": "wrong", "row": row, "col": col}
	if state == CellState.CAT:
		_push_undo()
		cells[row][col] = CellState.MARK
		score = maxi(0, score - 10)
		return {"type": "mark", "row": row, "col": col}
	if state == CellState.ERROR:
		_push_undo()
		cells[row][col] = CellState.EMPTY
		return {"type": "clear", "row": row, "col": col}
	_push_undo()
	cells[row][col] = CellState.EMPTY
	return {"type": "clear", "row": row, "col": col}

func undo() -> bool:
	if undo_stack.is_empty():
		return false
	var snapshot: Dictionary = undo_stack.pop_back()
	cells = _copy_grid(snapshot["cells"])
	hearts = clampi(int(snapshot.get("hearts", MAX_HEARTS)), 0, MAX_HEARTS)
	mistakes = maxi(0, int(snapshot.get("mistakes", mistakes)))
	score = maxi(0, int(snapshot.get("score", score)))
	game_over = false
	completed = false
	return true

func restart() -> void:
	cells = _empty_grid(size)
	hearts = MAX_HEARTS
	mistakes = 0
	score = 0
	hints_used = 0
	reveals_used = 0
	game_over = false
	completed = false
	undo_stack.clear()
	completed_lines.clear()
	completed_cols.clear()

func to_dict() -> Dictionary:
	var undo_out: Array = []
	for snap_variant in undo_stack:
		var snap: Dictionary = snap_variant
		undo_out.append({
			"cells": _copy_grid(snap["cells"]),
			"hearts": int(snap.get("hearts", MAX_HEARTS)),
			"mistakes": int(snap.get("mistakes", 0)),
			"score": int(snap.get("score", 0)),
		})
	return {
		"level": level,
		"size": size,
		"kind": kind,
		"daily_date": daily_date,
		"regions": _copy_grid(regions),
		"solution": solution.duplicate(),
		"cells": _copy_grid(cells),
		"hearts": hearts,
		"mistakes": mistakes,
		"score": score,
		"hints_used": hints_used,
		"reveals_used": reveals_used,
		"completed_lines": completed_lines.duplicate(),
		"completed_cols": completed_cols.duplicate(),
		"undo_stack": undo_out,
	}

## Reconstrói uma partida salva, validando formato, regras e solução única.
static func from_dict(raw: Dictionary) -> GameLogic:
	var sz: int = int(raw.get("size", 0))
	if sz < 4 or sz > 10:
		return null
	var raw_regions: Variant = raw.get("regions", null)
	if not (raw_regions is Array) or (raw_regions as Array).size() != sz:
		return null
	var regions_data: Array = []
	for r in range(sz):
		var row_raw: Variant = (raw_regions as Array)[r]
		if not (row_raw is Array) or (row_raw as Array).size() != sz:
			return null
		var row: Array = []
		for c in range(sz):
			var reg: int = int((row_raw as Array)[c])
			if reg < 0 or reg >= sz:
				return null
			row.append(reg)
		regions_data.append(row)
	var raw_solution: Variant = raw.get("solution", null)
	if not (raw_solution is Array) or (raw_solution as Array).size() != sz:
		return null
	var solution_data: Array = []
	for v in (raw_solution as Array):
		var col: int = int(v)
		if col < 0 or col >= sz:
			return null
		solution_data.append(col)
	if not PuzzleGenerator.regions_connected(sz, regions_data):
		return null
	if not PuzzleSolver.is_valid_solution(sz, regions_data, solution_data):
		return null
	if PuzzleSolver.count_solutions(sz, regions_data, 2) != 1:
		return null
	var raw_cells: Variant = raw.get("cells", null)
	if not (raw_cells is Array) or (raw_cells as Array).size() != sz:
		return null
	var cells_data: Array = []
	for r in range(sz):
		var row_raw: Variant = (raw_cells as Array)[r]
		if not (row_raw is Array) or (row_raw as Array).size() != sz:
			return null
		var row: Array = []
		for c in range(sz):
			var state: int = int((row_raw as Array)[c])
			if state < CellState.EMPTY or state > CellState.ERROR:
				return null
			if state == CellState.CAT and int(solution_data[r]) != c:
				return null
			row.append(state)
		cells_data.append(row)
	var game := GameLogic.new()
	game.level = maxi(1, int(raw.get("level", 1)))
	game.size = sz
	game.kind = String(raw.get("kind", "level")) if String(raw.get("kind", "level")) == "daily" else "level"
	game.daily_date = String(raw.get("daily_date", "")) if game.kind == "daily" else ""
	game.regions = regions_data
	game.solution = solution_data
	game.cells = cells_data
	game.hearts = clampi(int(raw.get("hearts", MAX_HEARTS)), 0, MAX_HEARTS)
	game.mistakes = maxi(0, int(raw.get("mistakes", 0)))
	game.score = maxi(0, int(raw.get("score", 0)))
	game.hints_used = maxi(0, int(raw.get("hints_used", 0)))
	game.reveals_used = maxi(0, int(raw.get("reveals_used", 0)))
	game.completed = true
	for r in range(sz):
		if int(cells_data[r][int(solution_data[r])]) != CellState.CAT:
			game.completed = false
			break
	game.game_over = (game.hearts <= 0) and not game.completed
	var raw_lines: Variant = raw.get("completed_lines", [])
	if raw_lines is Array:
		for v in (raw_lines as Array):
			var idx: int = int(v)
			if idx >= 0 and idx < sz and not game.completed_lines.has(idx):
				game.completed_lines.append(idx)
	var raw_cols: Variant = raw.get("completed_cols", [])
	if raw_cols is Array:
		for v in (raw_cols as Array):
			var idx: int = int(v)
			if idx >= 0 and idx < sz and not game.completed_cols.has(idx):
				game.completed_cols.append(idx)
	var raw_undo: Variant = raw.get("undo_stack", [])
	if raw_undo is Array:
		for item in (raw_undo as Array):
			if not (item is Dictionary):
				continue
			var item_dict: Dictionary = item
			var snap_cells_raw: Variant = item_dict.get("cells", null)
			if not (snap_cells_raw is Array) or (snap_cells_raw as Array).size() != sz:
				continue
			var snap_cells: Array = []
			var valid_snap := true
			for r in range(sz):
				var row_raw: Variant = (snap_cells_raw as Array)[r]
				if not (row_raw is Array) or (row_raw as Array).size() != sz:
					valid_snap = false
					break
				var row: Array = []
				for c in range(sz):
					var st: int = int((row_raw as Array)[c])
					if st < 0 or st > 3:
						valid_snap = false
						break
					row.append(st)
				if not valid_snap:
					break
				snap_cells.append(row)
			if valid_snap:
				game.undo_stack.append({
					"cells": snap_cells,
					"hearts": clampi(int(item_dict.get("hearts", MAX_HEARTS)), 0, MAX_HEARTS),
					"mistakes": maxi(0, int(item_dict.get("mistakes", 0))),
					"score": maxi(0, int(item_dict.get("score", 0))),
				})
	if game.undo_stack.size() > MAX_UNDO:
		game.undo_stack = game.undo_stack.slice(game.undo_stack.size() - MAX_UNDO)
	return game
