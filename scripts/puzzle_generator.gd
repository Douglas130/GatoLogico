class_name PuzzleGenerator
extends RefCounted
## Gerador próprio de tabuleiros do Gato Lógico.
## Escolhe uma solução sem gatos adjacentes na diagonal e cresce N regiões
## contíguas a partir dela, verificando a unicidade a cada casa adicionada.
## O resolvedor por backtracking é o juiz final: só retorna tabuleiro com 1 solução.

const _DIRS: Array = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]

static func generate(size: int, seed_value: int = 0, max_attempts: int = 60) -> Dictionary:
	if size < 4 or size > 10:
		return {}
	var rng := RandomNumberGenerator.new()
	if seed_value == 0:
		rng.randomize()
	else:
		rng.seed = seed_value
	for attempt in range(max_attempts):
		var solution: Array = _random_solution(size, rng)
		if solution.is_empty():
			continue
		var regions: Variant = _grow_regions_unique(size, solution, rng, 12000)
		if regions == null:
			continue
		var final_regions: Array = regions
		# Conferência final independente: tabuleiro completo e exatamente 1 solução.
		if _all_assigned(size, final_regions) \
				and PuzzleSolver.count_solutions(size, final_regions, 2) == 1 \
				and PuzzleSolver.is_valid_solution(size, final_regions, solution):
			return {
				"size": size,
				"regions": final_regions,
				"solution": solution,
				"seed": seed_value,
				"attempts": attempt + 1,
			}
	return {}

static func _random_solution(size: int, rng: RandomNumberGenerator) -> Array:
	var cols: Array = []
	for i in range(size):
		cols.append(i)
	for attempt in range(3000):
		cols = _shuffled(cols, rng)
		var ok := true
		for r in range(1, size):
			if absi(int(cols[r]) - int(cols[r - 1])) <= 1:
				ok = false
				break
		if ok:
			return cols.duplicate()
	return []

static func _shuffled(source: Array, rng: RandomNumberGenerator) -> Array:
	var arr: Array = source.duplicate()
	for i in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
	return arr

static func _grow_regions_unique(size: int, solution: Array, rng: RandomNumberGenerator, node_limit: int) -> Variant:
	var regions: Array = []
	for r in range(size):
		var row: Array = []
		row.resize(size)
		row.fill(-1)
		regions.append(row)
	for reg in range(size):
		regions[reg][int(solution[reg])] = reg
	var state := {"nodes": 0, "limit": node_limit, "size": size, "regions": regions}
	var ok: bool = _fill_rec(state, rng)
	if not ok:
		return null
	return state["regions"]

static func _fill_rec(state: Dictionary, rng: RandomNumberGenerator) -> bool:
	if int(state["nodes"]) >= int(state["limit"]):
		return false
	state["nodes"] = int(state["nodes"]) + 1
	var size: int = int(state["size"])
	var regions: Array = state["regions"]
	# Coleta a fronteira: casas livres vizinhas de alguma região.
	var frontier: Array = []
	var best_options: int = 999
	for r in range(size):
		for c in range(size):
			if int(regions[r][c]) != -1:
				continue
			var options: Array = _adjacent_regions(regions, r, c, size)
			if options.is_empty():
				continue
			if options.size() < best_options:
				best_options = options.size()
				frontier.clear()
				frontier.append({"cell": Vector2i(r, c), "options": options})
			elif options.size() == best_options:
				frontier.append({"cell": Vector2i(r, c), "options": options})
	if frontier.is_empty():
		return _all_assigned(size, regions)
	var choice: Dictionary = frontier[rng.randi_range(0, frontier.size() - 1)]
	var cell: Vector2i = choice["cell"]
	var options: Array = (choice["options"] as Array).duplicate()
	# embaralha regiões candidatas
	for i in range(options.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = options[i]
		options[i] = options[j]
		options[j] = tmp
	for reg_variant in options:
		var reg: int = int(reg_variant)
		regions[cell.x][cell.y] = reg
		if PuzzleSolver.count_solutions_partial(size, regions, 2) == 1:
			if _fill_rec(state, rng):
				return true
		regions[cell.x][cell.y] = -1
		if int(state["nodes"]) >= int(state["limit"]):
			return false
	return false

static func _adjacent_regions(regions: Array, r: int, c: int, size: int) -> Array:
	var regs: Array = []
	for d in _DIRS:
		var nr: int = r + (d as Vector2i).x
		var nc: int = c + (d as Vector2i).y
		if nr < 0 or nr >= size or nc < 0 or nc >= size:
			continue
		var reg: int = int(regions[nr][nc])
		if reg >= 0 and not regs.has(reg):
			regs.append(reg)
	return regs

static func _all_assigned(size: int, regions: Array) -> bool:
	for r in range(size):
		for c in range(size):
			if int(regions[r][c]) < 0 or int(regions[r][c]) >= size:
				return false
	return true

## Verifica conectividade (4 vizinhos) de todas as regiões e retorna bool.
static func regions_connected(size: int, regions: Array) -> bool:
	for reg in range(size):
		if not _region_is_connected(regions, size, reg):
			return false
	return true

static func _region_is_connected(regions: Array, size: int, reg: int) -> bool:
	var start := Vector2i(-1, -1)
	var total: int = 0
	for r in range(size):
		for c in range(size):
			if int(regions[r][c]) == reg:
				total += 1
				if start.x == -1:
					start = Vector2i(r, c)
	if start.x == -1:
		return false
	var seen: Dictionary = {start: true}
	var stack: Array = [start]
	var count: int = 0
	while not stack.is_empty():
		var cur: Vector2i = stack.pop_back()
		count += 1
		for d in _DIRS:
			var nr: int = cur.x + (d as Vector2i).x
			var nc: int = cur.y + (d as Vector2i).y
			if nr < 0 or nr >= size or nc < 0 or nc >= size:
				continue
			var nxt := Vector2i(nr, nc)
			if seen.has(nxt):
				continue
			if int(regions[nr][nc]) == reg:
				seen[nxt] = true
				stack.append(nxt)
	return count == total

## Paleta suave inspirada em cores seguras para daltonismo (8 cores distintas).
## As fronteiras brancas entre regiões também ajudam quem tem baixa visão de cores.
static func region_palette() -> Array:
	return [
		Color("#F4C27A"), # âmbar suave
		Color("#8FD0E8"), # azul-céu
		Color("#8AD3AD"), # verde-menta
		Color("#F2E27F"), # amarelo
		Color("#98A8E6"), # azul-arroxeado
		Color("#EC9A7E"), # coral
		Color("#D6A1D4"), # orquídea
		Color("#D8D2C8"), # cinza quente
	]
