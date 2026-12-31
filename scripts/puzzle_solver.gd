class_name PuzzleSolver
extends RefCounted
## Resolvedor próprio do Gato Lógico.
## Conta soluções por backtracking linha a linha.

## Conta soluções válidas até o limite informado no tabuleiro completo.
static func count_solutions(size: int, regions: Array, limit: int = 2) -> int:
	if size <= 0 or limit <= 0 or regions.size() != size:
		return 0
	for r in range(size):
		if not (regions[r] is Array) or regions[r].size() != size:
			return 0
	return _count_impl(size, regions, limit, false)

## Conta soluções parciais: casas com região -1 são consideradas indisponíveis.
## Usado pelo gerador para crescer regiões preservando a solução única.
static func count_solutions_partial(size: int, regions: Array, limit: int = 2) -> int:
	if size <= 0 or limit <= 0 or regions.size() != size:
		return 0
	return _count_impl(size, regions, limit, true)

static func _count_impl(size: int, regions: Array, limit: int, allow_unassigned: bool) -> int:
	var used_cols: Array = []
	used_cols.resize(size)
	used_cols.fill(false)
	var used_regions: Array = []
	used_regions.resize(size)
	used_regions.fill(false)
	return _count_rec(0, size, regions, used_cols, used_regions, -1, limit, allow_unassigned)

static func _count_rec(row: int, size: int, regions: Array, used_cols: Array, used_regions: Array, prev_col: int, limit: int, allow_unassigned: bool) -> int:
	if row >= size:
		return 1
	var total: int = 0
	var row_regions: Array = regions[row]
	for col in range(size):
		if bool(used_cols[col]):
			continue
		if prev_col >= 0 and absi(col - prev_col) <= 1:
			continue
		var reg: int = int(row_regions[col])
		if reg < 0:
			if allow_unassigned:
				continue
			continue
		if reg >= size or bool(used_regions[reg]):
			continue
		used_cols[col] = true
		used_regions[reg] = true
		total += _count_rec(row + 1, size, regions, used_cols, used_regions, col, limit, allow_unassigned)
		used_cols[col] = false
		used_regions[reg] = false
		if total >= limit:
			return total
	return total

## Retorna a primeira solução como lista de colunas por linha, ou [] se não houver.
static func find_solution(size: int, regions: Array) -> Array:
	var used_cols: Array = []
	used_cols.resize(size)
	used_cols.fill(false)
	var used_regions: Array = []
	used_regions.resize(size)
	used_regions.fill(false)
	var cols: Array = []
	cols.resize(size)
	cols.fill(-1)
	if _find_rec(0, size, regions, used_cols, used_regions, -1, cols):
		return cols
	return []

static func _find_rec(row: int, size: int, regions: Array, used_cols: Array, used_regions: Array, prev_col: int, cols: Array) -> bool:
	if row >= size:
		return true
	var row_regions: Array = regions[row]
	for col in range(size):
		if bool(used_cols[col]):
			continue
		if prev_col >= 0 and absi(col - prev_col) <= 1:
			continue
		var reg: int = int(row_regions[col])
		if reg < 0 or reg >= size or bool(used_regions[reg]):
			continue
		used_cols[col] = true
		used_regions[reg] = true
		cols[row] = col
		if _find_rec(row + 1, size, regions, used_cols, used_regions, col, cols):
			return true
		used_cols[col] = false
		used_regions[reg] = false
		cols[row] = -1
	return false

## Verifica se uma solução (coluna por linha) é válida para o tabuleiro.
static func is_valid_solution(size: int, regions: Array, solution: Array) -> bool:
	if solution.size() != size:
		return false
	var used_cols: Dictionary = {}
	var used_regions: Dictionary = {}
	var prev_col: int = -2
	for row in range(size):
		var col: int = int(solution[row])
		if col < 0 or col >= size:
			return false
		if used_cols.has(col):
			return false
		used_cols[col] = true
		if prev_col >= 0 and absi(col - prev_col) <= 1:
			return false
		var reg: int = int(regions[row][col])
		if reg < 0 or reg >= size or used_regions.has(reg):
			return false
		used_regions[reg] = true
		prev_col = col
	return used_regions.size() == size

## Lista as casas atacadas por um gato em (row, col).
static func attacked_cells(size: int, regions: Array, row: int, col: int) -> Array:
	var out: Array = []
	var reg: int = int(regions[row][col])
	for r in range(size):
		for c in range(size):
			if r == row and c == col:
				continue
			if r == row or c == col or (absi(r - row) <= 1 and absi(c - col) <= 1) or int(regions[r][c]) == reg:
				out.append(Vector2i(r, c))
	return out
