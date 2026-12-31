class_name GameLogic
extends RefCounted
## Estado e regras de uma partida do Gato Lógico, sem depender da interface.

const MAX_HEARTS := 3
const MAX_UNDO := 80

enum CellState { EMPTY, CAT, MARK, ERROR }

var level: int = 1
var size: int = 5
var regions: Array = []
var solution: Array = []
var cells: Array = []
var hearts: int = MAX_HEARTS
var game_over: bool = false
var completed: bool = false
var undo_stack: Array = []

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
	# O seed depende do nível; se um seed não gerar, tenta o próximo sal deterministicamente.
	for salt in range(12):
		var seed_value: int = lvl * 1000003 + salt * 7919 + 424242
		board = PuzzleGenerator.generate(sz, seed_value, 800)
		if not board.is_empty():
			break
	if board.is_empty():
		push_error("Gato Lógico: não foi possível gerar o nível %d" % lvl)
		return null
	var game := GameLogic.new()
	game.level = lvl
	game.size = sz
	game.regions = _copy_grid(board["regions"])
	for value in board["solution"]:
		game.solution.append(int(value))
	game.cells = _empty_grid(sz)
	game.hearts = MAX_HEARTS
	game.game_over = false
	game.completed = false
	game.undo_stack.clear()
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
	undo_stack.append({"cells": _copy_grid(cells), "hearts": hearts})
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

## Aplica um toque numa casa.
## mark_mode = true: casa vazia vira X sem tentar colocar gato (não gasta coração).
## Retorna {"type": "blocked"|"cat"|"mark"|"clear"|"wrong"|"fail"|"win", ...}.
func tap(row: int, col: int, mark_mode: bool = false) -> Dictionary:
	if completed or game_over:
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
			if count_cats() == size:
				completed = true
				return {"type": "win", "row": row, "col": col}
			return {"type": "cat", "row": row, "col": col}
		_push_undo()
		cells[row][col] = CellState.ERROR
		hearts = maxi(0, hearts - 1)
		if hearts <= 0:
			game_over = true
			return {"type": "fail", "row": row, "col": col}
		return {"type": "wrong", "row": row, "col": col}
	if state == CellState.CAT:
		_push_undo()
		cells[row][col] = CellState.MARK
		return {"type": "mark", "row": row, "col": col}
	_push_undo()
	cells[row][col] = CellState.EMPTY
	return {"type": "clear", "row": row, "col": col}

func undo() -> bool:
	if undo_stack.is_empty():
		return false
	var snapshot: Dictionary = undo_stack.pop_back()
	cells = _copy_grid(snapshot["cells"])
	hearts = clampi(int(snapshot["hearts"]), 0, MAX_HEARTS)
	game_over = false
	completed = false
	return true

func restart() -> void:
	cells = _empty_grid(size)
	hearts = MAX_HEARTS
	game_over = false
	completed = false
	undo_stack.clear()

func to_dict() -> Dictionary:
	var undo_out: Array = []
	for snap_variant in undo_stack:
		var snap: Dictionary = snap_variant
		undo_out.append({"cells": _copy_grid(snap["cells"]), "hearts": int(snap["hearts"])})
	return {
		"level": level,
		"size": size,
		"regions": _copy_grid(regions),
		"solution": solution.duplicate(),
		"cells": _copy_grid(cells),
		"hearts": hearts,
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
	game.regions = regions_data
	game.solution = solution_data
	game.cells = cells_data
	game.hearts = clampi(int(raw.get("hearts", MAX_HEARTS)), 0, MAX_HEARTS)
	game.completed = true
	for r in range(sz):
		if int(cells_data[r][int(solution_data[r])]) != CellState.CAT:
			game.completed = false
			break
	game.game_over = (game.hearts <= 0) and not game.completed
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
				})
	if game.undo_stack.size() > MAX_UNDO:
		game.undo_stack = game.undo_stack.slice(game.undo_stack.size() - MAX_UNDO)
	return game
