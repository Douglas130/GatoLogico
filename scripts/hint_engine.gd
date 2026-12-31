class_name HintEngine
extends RefCounted
## Dicas do Gato Lógico em português simples.
## Olha somente para os gatos já colocados (que são sempre corretos) e para as
## regras: linha, coluna, região e vizinhança diagonal. As marcas X do jogador
## não são tratadas como verdade, para a dica nunca induzir a um erro.

const EMPTY := 0
const CAT := 1
const MARK := 2
const ERROR := 3

static func next_hint(size: int, regions: Array, solution: Array, cells: Array) -> Dictionary:
	if size <= 0 or regions.size() != size or cells.size() != size or solution.size() != size:
		return {}
	var cats: Array = []
	var missing := false
	for r in range(size):
		for c in range(size):
			if int(cells[r][c]) == CAT:
				cats.append(Vector2i(r, c))
		if int(cells[r][int(solution[r])]) != CAT:
			missing = true
	if not missing:
		return {}
	# available[r][c] = pode receber um gato agora sem conflitar com os gatos postos.
	var available: Array = []
	for r in range(size):
		var row_avail: Array = []
		row_avail.resize(size)
		row_avail.fill(false)
		available.append(row_avail)
	for r in range(size):
		for c in range(size):
			var state: int = int(cells[r][c])
			if state == CAT or state == ERROR:
				continue
			var ok := true
			var reg: int = int(regions[r][c])
			for cat_variant in cats:
				var cat: Vector2i = cat_variant
				if cat.x == r or cat.y == c:
					ok = false
					break
				if absi(cat.x - r) <= 1 and absi(cat.y - c) <= 1:
					ok = false
					break
				if int(regions[cat.x][cat.y]) == reg:
					ok = false
					break
			available[r][c] = ok
	# 1) Regiões sem gato com uma única casa disponível.
	for reg in range(size):
		if _region_has_cat(regions, cells, size, reg):
			continue
		var only := Vector2i(-1, -1)
		var count := 0
		for r in range(size):
			for c in range(size):
				if int(regions[r][c]) == reg and bool(available[r][c]):
					count += 1
					only = Vector2i(r, c)
		if count == 1:
			return {
				"cell": only,
				"forced": true,
				"unit": "region",
				"text": "Nesta região só sobrou uma casa possível: coluna %d, linha %d. Toque nela para colocar um gato." % [only.y + 1, only.x + 1],
			}
	# 2) Linhas sem gato com uma única casa disponível.
	for r in range(size):
		if _row_has_cat(cells, r, size):
			continue
		var only := Vector2i(-1, -1)
		var count := 0
		for c in range(size):
			if bool(available[r][c]):
				count += 1
				only = Vector2i(r, c)
		if count == 1:
			return {
				"cell": only,
				"forced": true,
				"unit": "row",
				"text": "Nesta linha só sobrou uma casa possível: coluna %d, linha %d. Toque nela para colocar um gato." % [only.y + 1, only.x + 1],
			}
	# 3) Colunas sem gato com uma única casa disponível.
	for c in range(size):
		if _col_has_cat(cells, c, size):
			continue
		var only := Vector2i(-1, -1)
		var count := 0
		for r in range(size):
			if bool(available[r][c]):
				count += 1
				only = Vector2i(r, c)
		if count == 1:
			return {
				"cell": only,
				"forced": true,
				"unit": "col",
				"text": "Nesta coluna só sobrou uma casa possível: coluna %d, linha %d. Toque nela para colocar um gato." % [only.y + 1, only.x + 1],
			}
	# 4) Sem casa forçada óbvia: aponta uma casa segura da solução,
	#    preferindo uma que não esteja marcada com X.
	var fallback := Vector2i(-1, -1)
	var fallback_marked := Vector2i(-1, -1)
	for r in range(size):
		var c: int = int(solution[r])
		if int(cells[r][c]) == CAT or not bool(available[r][c]):
			continue
		if int(cells[r][c]) == MARK:
			if fallback_marked.x < 0:
				fallback_marked = Vector2i(r, c)
		else:
			fallback = Vector2i(r, c)
			break
	if fallback.x < 0:
		fallback = fallback_marked
	if fallback.x < 0:
		return {}
	var text := ""
	if cats.is_empty():
		text = "Comece pela coluna %d, linha %d: é uma casa segura para o primeiro gato." % [fallback.y + 1, fallback.x + 1]
	else:
		text = "Coloque um gato na coluna %d, linha %d: ela não conflita com os gatos que já estão no tabuleiro." % [fallback.y + 1, fallback.x + 1]
	return {"cell": fallback, "forced": false, "unit": "safe", "text": text}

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
