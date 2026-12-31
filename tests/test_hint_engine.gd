extends SceneTree
## Teste headless do motor de dicas: cada regra no cenário certo e o retorno
## honesto quando nenhuma regra segura se aplica.

var _failures: int = 0

func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok  " + message)
	else:
		_failures += 1
		printerr("FALHA: " + message)

const SIZE := 5
const SOLUTION: Array = [1, 3, 0, 2, 4]
const REGIONS: Array = [
	[0, 0, 0, 1, 1],
	[0, 0, 0, 1, 1],
	[2, 2, 0, 1, 1],
	[2, 3, 3, 1, 1],
	[3, 3, 3, 4, 4],
]

func _empty_cells() -> Array:
	var grid: Array = []
	for r in range(SIZE):
		var row: Array = []
		row.resize(SIZE)
		row.fill(HintEngine.EMPTY)
		grid.append(row)
	return grid

func _init() -> void:
	print("=== Teste Gato Lógico: motor de dicas explicadas ===")
	# Sanidade do cenário de teste.
	_check(PuzzleSolver.is_valid_solution(SIZE, REGIONS, SOLUTION), "cenário de teste tem solução válida")
	_check(PuzzleSolver.count_solutions(SIZE, REGIONS, 2) == 1, "cenário de teste tem solução única")

	# 1) Eliminação por gato em linha/coluna/vizinhança (inclui diagonal).
	var cells: Array = _empty_cells()
	cells[0][1] = HintEngine.CAT
	var h1: Dictionary = HintEngine.next_hint(SIZE, REGIONS, SOLUTION, cells)
	_check(String(h1["type"]) == "mark" and String(h1["unit"]) == "cat", "regra 1: eliminação por gato tem prioridade")
	var targets1: Array = h1["cells"]
	_check(targets1.has(Vector2i(0, 0)) and targets1.has(Vector2i(0, 2)), "regra 1 marca a mesma linha do gato")
	_check(targets1.has(Vector2i(1, 0)) and targets1.has(Vector2i(1, 1)) and targets1.has(Vector2i(1, 2)), "regra 1 marca a vizinhança, inclusive diagonal")
	_check(targets1.has(Vector2i(2, 1)) and targets1.has(Vector2i(4, 1)), "regra 1 marca a mesma coluna do gato")
	var all_valid := true
	for tv in targets1:
		var t: Vector2i = tv
		var same_row: bool = t.x == 0
		var same_col: bool = t.y == 1
		var near: bool = absi(t.x - 0) <= 1 and absi(t.y - 1) <= 1
		if not (same_row or same_col or near):
			all_valid = false
	_check(all_valid, "regra 1 só marca casas afetadas pelo gato")
	_check(String(h1["text"]).contains("coluna 2, linha 1") and String(h1["text"]).contains("vizinhança"), "regra 1 explica com coordenadas")

	# 2) Região sem gato com uma única casa possível.
	cells = _empty_cells()
	for c in [Vector2i(0, 0), Vector2i(0, 2), Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2)]:
		cells[c.x][c.y] = HintEngine.MARK
	var h2: Dictionary = HintEngine.next_hint(SIZE, REGIONS, SOLUTION, cells)
	_check(String(h2["type"]) == "cat" and String(h2["unit"]) == "region", "regra 2: região com única casa possível")
	_check(h2["cell"] == Vector2i(0, 1), "regra 2 aponta a única casa da região")
	_check(String(h2["text"]).contains("região") and String(h2["text"]).contains("coluna 2, linha 1"), "regra 2 explica em português")
	_check(h2["highlight"] is Array and (h2["highlight"] as Array).has(Vector2i(0, 1)), "regra 2 destaca a casa")

	# 3a) Linha sem gato com uma única casa possível (sem região com casa única).
	cells = _empty_cells()
	for c in range(SIZE):
		if c != 1:
			cells[0][c] = HintEngine.MARK
	var h3r: Dictionary = HintEngine.next_hint(SIZE, REGIONS, SOLUTION, cells)
	_check(String(h3r["type"]) == "cat" and String(h3r["unit"]) == "row", "regra 3: linha com única casa possível")
	_check(h3r["cell"] == Vector2i(0, 1), "regra 3 de linha aponta a casa certa")
	_check(String(h3r["text"]).contains("linha 1"), "regra 3 de linha explica a linha")

	# 3b) Coluna sem gato com uma única casa possível.
	cells = _empty_cells()
	for r in range(SIZE):
		if r != 2:
			cells[r][0] = HintEngine.MARK
	var h3c: Dictionary = HintEngine.next_hint(SIZE, REGIONS, SOLUTION, cells)
	_check(String(h3c["type"]) == "cat" and String(h3c["unit"]) == "col", "regra 3: coluna com única casa possível")
	_check(h3c["cell"] == Vector2i(2, 0), "regra 3 de coluna aponta a casa certa")
	_check(String(h3c["text"]).contains("coluna 1"), "regra 3 de coluna explica a coluna")

	# 4) Região já resolvida (tem gato) -> X no resto, quando as regras 1-3 não têm alvo.
	# Gato em (0,1): marca tudo da linha 0, da coluna 1 e da vizinhança; sobra a casa
	# distante (2,2), ainda vazia, da mesma região do gato.
	cells = _empty_cells()
	cells[0][1] = HintEngine.CAT
	var marked: Array = [
		Vector2i(0, 0), Vector2i(0, 2), Vector2i(0, 3), Vector2i(0, 4),
		Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2),
		Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1),
	]
	for mv in marked:
		cells[mv.x][mv.y] = HintEngine.MARK
	var h4: Dictionary = HintEngine.next_hint(SIZE, REGIONS, SOLUTION, cells)
	_check(String(h4["type"]) == "mark" and String(h4["unit"]) == "region", "regra 4: região resolvida marca X no resto")
	_check((h4["cells"] as Array).size() == 1 and (h4["cells"] as Array)[0] == Vector2i(2, 2), "regra 4 marca a casa restante da região do gato")
	_check(String(h4["text"]).contains("região já tem um gato"), "regra 4 explica que a região já tem gato")
	var all_in_region := true
	for tv in h4["cells"]:
		var t: Vector2i = tv
		if int(REGIONS[t.x][t.y]) != 0:
			all_in_region = false
	_check(all_in_region, "regra 4 só marca casas da região resolvida")

	# Sem regra segura: tabuleiro vazio não tem dedução obrigatória.
	cells = _empty_cells()
	var hnone: Dictionary = HintEngine.next_hint(SIZE, REGIONS, SOLUTION, cells)
	_check(String(hnone["type"]) == "none", "tabuleiro vazio retorna none com honestidade")
	_check(String(hnone["text"]).contains("Não encontrei") and String(hnone["text"]).contains("Revelar gato"), "texto de none sugere Revelar gato")
	_check(not bool(hnone["forced"]), "none não é forçado")
	_check((hnone["cells"] as Array).is_empty(), "none não destaca casas")

	# Tabuleiro completo resolvido não tem dica.
	cells = _empty_cells()
	for r in range(SIZE):
		for c in range(SIZE):
			cells[r][c] = HintEngine.CAT if int(SOLUTION[r]) == c else HintEngine.MARK
	var hfull: Dictionary = HintEngine.next_hint(SIZE, REGIONS, SOLUTION, cells)
	_check(String(hfull["type"]) == "none", "tabuleiro resolvido retorna none")

	# A dica de região é estável ao ser recalculada no mesmo tabuleiro.
	var game_cells: Array = _empty_cells()
	for c in [Vector2i(0, 0), Vector2i(0, 2), Vector2i(1, 0), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2)]:
		game_cells[c.x][c.y] = HintEngine.MARK
	var h_ok: Dictionary = HintEngine.next_hint(SIZE, REGIONS, SOLUTION, game_cells)
	_check(String(h_ok["type"]) == "cat" and h_ok["cell"] == Vector2i(0, 1), "dica de região permanece estável")

	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)
