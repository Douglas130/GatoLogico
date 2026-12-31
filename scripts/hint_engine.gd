class_name HintEngine
extends RefCounted
## Dicas explicadas do Gato Lógico em português próprio.
## Analisa o tabuleiro atual (gatos e X do jogador) usando regras lógicas,
## sem copiar o gabarito. A ordem de prioridade é:
## 1) eliminar casas afetadas por um gato já colocado;
## 2) região sem gato com uma única casa possível;
## 3) linha/coluna sem gato com uma única casa possível;
## 4) região/linha/coluna já resolvida com gato, marcando X no resto.

const EMPTY := 0
const CAT := 1
const MARK := 2
const ERROR := 3

static func next_hint(size: int, regions: Array, solution: Array, cells: Array) -> Dictionary:
	if size <= 0 or regions.size() != size or cells.size() != size:
		return _none_hint()
	var cats: Array = []
	for r in range(size):
		for c in range(size):
			if int(cells[r][c]) == CAT:
				cats.append(Vector2i(r, c))
	# available[r][c]: casa vazia que ainda pode receber gato sem conflitar
	# com os gatos já colocados (linha, coluna, vizinhança e região).
	var available: Array = []
	for r in range(size):
		var row_avail: Array = []
		row_avail.resize(size)
		row_avail.fill(false)
		available.append(row_avail)
	for r in range(size):
		for c in range(size):
			if int(cells[r][c]) != EMPTY:
				continue
			available[r][c] = _can_place_cat(r, c, size, regions, cats)

	# 1) Eliminação por gato colocado: linha, coluna e vizinhança (inclui diagonal).
	for cat_variant in cats:
		var cat: Vector2i = cat_variant
		var targets: Array = []
		for r in range(size):
			for c in range(size):
				if r == cat.x and c == cat.y:
					continue
				if int(cells[r][c]) != EMPTY:
					continue
				var same_row: bool = (r == cat.x)
				var same_col: bool = (c == cat.y)
				var near: bool = (absi(r - cat.x) <= 1 and absi(c - cat.y) <= 1)
				if same_row or same_col or near:
					targets.append(Vector2i(r, c))
		if not targets.is_empty():
			var why: String = "O gato em (coluna %d, linha %d) não pode dividir a linha, a coluna nem a vizinhança com outro gato." % [cat.y + 1, cat.x + 1]
			var amount: String = "Marque X na casa destacada." if targets.size() == 1 else "Marque X nas %d casas destacadas." % targets.size()
			var highlight: Array = [cat]
			highlight.append_array(targets)
			return _mark_hint(targets, highlight, [], "cat", why + " " + amount)

	# 2) Região sem gato com uma única casa possível.
	for reg in range(size):
		if _region_has_cat(regions, cells, size, reg):
			continue
		var only := Vector2i(-1, -1)
		var count := 0
		var region_cells: Array = []
		for r in range(size):
			for c in range(size):
				if int(regions[r][c]) != reg:
					continue
				region_cells.append(Vector2i(r, c))
				if bool(available[r][c]):
					count += 1
					only = Vector2i(r, c)
		if count == 1 and _matches_solution(only, solution):
			var text: String = "A região colorida ainda está sem gato e só tem uma casa possível: coluna %d, linha %d. O próximo gato vai ali." % [only.y + 1, only.x + 1]
			return _cat_hint(only, region_cells, "region", text)

	# 3) Linha ou coluna sem gato com uma única casa possível.
	for r in range(size):
		if _row_has_cat(cells, r, size):
			continue
		var only := Vector2i(-1, -1)
		var count := 0
		var row_cells: Array = []
		for c in range(size):
			row_cells.append(Vector2i(r, c))
			if bool(available[r][c]):
				count += 1
				only = Vector2i(r, c)
		if count == 1 and _matches_solution(only, solution):
			var text: String = "A linha %d ainda está sem gato e só tem uma casa possível: coluna %d. O próximo gato vai ali." % [r + 1, only.y + 1]
			return _cat_hint(only, row_cells, "row", text)
	for c in range(size):
		if _col_has_cat(cells, c, size):
			continue
		var only := Vector2i(-1, -1)
		var count := 0
		var col_cells: Array = []
		for r in range(size):
			col_cells.append(Vector2i(r, c))
			if bool(available[r][c]):
				count += 1
				only = Vector2i(r, c)
		if count == 1 and _matches_solution(only, solution):
			var text: String = "A coluna %d ainda está sem gato e só tem uma casa possível: linha %d. O próximo gato vai ali." % [c + 1, only.x + 1]
			return _cat_hint(only, col_cells, "col", text)

	# 4) Região já resolvida (tem gato) -> X no resto, se ajudar.
	for reg in range(size):
		if not _region_has_cat(regions, cells, size, reg):
			continue
		var targets: Array = []
		var region_cells: Array = []
		for r in range(size):
			for c in range(size):
				if int(regions[r][c]) != reg:
					continue
				region_cells.append(Vector2i(r, c))
				if int(cells[r][c]) == EMPTY:
					targets.append(Vector2i(r, c))
		if not targets.is_empty():
			var text: String = "Esta região já tem um gato. Nenhuma outra casa dela pode receber gato, então as casas restantes ficam com X."
			return _mark_hint(targets, targets, region_cells, "region", text)

	# 4b) Linha ou coluna já com gato -> X no resto, se ajudar.
	for r in range(size):
		if not _row_has_cat(cells, r, size):
			continue
		var targets: Array = []
		for c in range(size):
			if int(cells[r][c]) == EMPTY:
				targets.append(Vector2i(r, c))
		if not targets.is_empty():
			var text: String = "A linha %d já tem um gato. As outras casas dela não podem receber gato e ficam com X." % (r + 1)
			return _mark_hint(targets, targets, [], "row", text)
	for c in range(size):
		if not _col_has_cat(cells, c, size):
			continue
		var targets: Array = []
		for r in range(size):
			if int(cells[r][c]) == EMPTY:
				targets.append(Vector2i(r, c))
		if not targets.is_empty():
			var text: String = "A coluna %d já tem um gato. As outras casas dela não podem receber gato e ficam com X." % (c + 1)
			return _mark_hint(targets, targets, [], "col", text)

	return _none_hint()

static func _can_place_cat(row: int, col: int, size: int, regions: Array, cats: Array) -> bool:
	var reg: int = int(regions[row][col])
	for cat_variant in cats:
		var cat: Vector2i = cat_variant
		if cat.x == row or cat.y == col:
			return false
		if absi(cat.x - row) <= 1 and absi(cat.y - col) <= 1:
			return false
		if int(regions[cat.x][cat.y]) == reg:
			return false
	return true

static func _matches_solution(cell: Vector2i, solution: Array) -> bool:
	if solution.size() == 0:
		return true
	if cell.x < 0 or cell.x >= solution.size():
		return false
	return int(solution[cell.x]) == cell.y

static func _mark_hint(cells: Array, highlight: Array, context: Array, unit: String, text: String) -> Dictionary:
	return {
		"type": "mark",
		"cell": cells[0] if not cells.is_empty() else Vector2i(-1, -1),
		"cells": cells,
		"highlight": highlight,
		"context": context,
		"forced": true,
		"unit": unit,
		"text": text,
	}

static func _cat_hint(cell: Vector2i, context: Array, unit: String, text: String) -> Dictionary:
	return {
		"type": "cat",
		"cell": cell,
		"cells": [cell],
		"highlight": [cell],
		"context": context,
		"forced": true,
		"unit": unit,
		"text": text,
	}

static func _none_hint() -> Dictionary:
	return {
		"type": "none",
		"cell": Vector2i(-1, -1),
		"cells": [],
		"highlight": [],
		"context": [],
		"forced": false,
		"unit": "",
		"text": "Não encontrei uma dedução segura com as regras de agora. Tente marcar seus X ou use Revelar gato para ver uma casa certa. Lembre: errar a pergunta custa uma vida.",
	}

static func _region_has_cat(regions: Array, cells: Array, size: int, reg: int) -> bool:
	for r in range(size):
		for c in range(size):
			if int(regions[r][c]) == reg and int(cells[r][c]) == CAT:
				return true
	return false

static func _row_has_cat(cells: Array, row: int, size: int) -> bool:
	for c in range(size):
		if int(cells[row][c]) == CAT:
			return true
	return false

static func _col_has_cat(cells: Array, col: int, size: int) -> bool:
	for r in range(size):
		if int(cells[r][col]) == CAT:
			return true
	return false
