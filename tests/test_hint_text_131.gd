extends SceneTree
## Teste 1.3.1: textos da dica para o aluno de 14 anos.
## Prova: (1) nomes reais das cores da paleta (nada de "cor 4"); (2) convenção
## (x, y) — x = coluna, y = linha — com casa assimétrica (x != y) ligada ao
## destaque real no tabuleiro; (3) uma jogada por vez, texto curto sem listas
## enormes de X; (4) os 3 blocos presentes em todas as dicas.
## Uso: godot --headless --path . -s tests/test_hint_text_131.gd

var _failures: int = 0

func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok  " + message)
	else:
		_failures += 1
		printerr("FALHA: " + message)

func _regions() -> Array:
	# Mesmo tabuleiro 7x7 do histórico (test_hint_engine_130):
	# ids 0..6 -> Laranja, Azul claro, Verde, Amarelo, Azul, Salmão, Roxo.
	var n := 7
	var grid: Array = []
	for r in range(n):
		var row: Array = []
		for c in range(n):
			row.append(0)
		grid.append(row)
	var mapa := {
		0: [[0,0],[0,1],[0,2],[0,3],[0,4],[1,0],[1,2],[1,3]],
		1: [[0,5],[0,6],[1,4],[1,5]],
		2: [[1,6],[2,5],[2,6],[3,6]],
		3: [[1,1],[2,0],[2,1],[2,2],[3,0],[3,1],[4,0],[4,1],[4,2],[5,0],[5,1],[5,2],[6,0]],
		4: [[2,3],[2,4],[3,2],[3,3],[3,4],[3,5],[4,3]],
		5: [[4,4],[4,5],[5,3],[5,4],[5,5],[6,1],[6,2],[6,3]],
		6: [[4,6],[5,6],[6,4],[6,5],[6,6]],
	}
	for cor in mapa.keys():
		for cell in mapa[cor]:
			grid[int(cell[0])][int(cell[1])] = int(cor)
	return grid

func _init() -> void:
	print("=== Teste Miatriz 1.3.1: textos da dica (cores, (x,y), tamanho) ===")
	var regions: Array = _regions()

	# 1) Convenção (x, y) na unidade: chave interna "col,row" -> exibição (x, y).
	#    Casa assimétrica: col 4, row 2 -> (5, 3), com x != y.
	_check(HintEngine._casa("4,2") == "(5, 3)", "casa col4/row2 exibida como (5, 3) — x=coluna, y=linha (got %s)" % HintEngine._casa("4,2"))
	_check(HintEngine._casa("0,0") == "(1, 1)", "canto (1, 1)")
	_check(HintEngine._casa("2,5") == "(3, 6)", "casa assimétrica (3, 6)")

	# 2) Correspondência exibição <-> destaque no tabuleiro (casa assimétrica).
	#    Gato do jogador em col=4, row=2 (cells[row][col] = 1).
	var cells: Array = []
	for r in range(7):
		var row: Array = []
		for c in range(7):
			row.append(0)
		cells.append(row)
	cells[2][4] = 1
	var hint: Dictionary = HintEngine.dica_para_jogo(7, regions, cells)
	_check(String(hint.get("rule", "")) == "eliminacao_gato", "com 1 gato sai eliminação (regra: %s)" % String(hint.get("rule", "")))
	# Em eliminação o destaque começa pelo gato já colocado; "cell" é o 1º X.
	var highlight: Array = hint.get("highlight", [])
	var game_cell: Vector2i = highlight[0] if not highlight.is_empty() else Vector2i(-1, -1)
	_check(game_cell == Vector2i(2, 4), "casa destacada no contrato do jogo = Vector2i(row 2, col 4) (got %s)" % str(game_cell))
	# O texto da dica deve citar exatamente (x, y) = (col+1, row+1) = (5, 3).
	var todos_textos: String = "%s | %s | %s" % [String(hint.get("onde_olhar", "")), String(hint.get("porque", "")), String(hint.get("jogada", ""))]
	_check(todos_textos.contains("(5, 3)"), "texto cita a casa destacada como (5, 3) — assimétrica, x!=y")
	_check(not todos_textos.contains("(3, 5)"), "texto NÃO cita a convenção invertida (3, 5)")
	# Geometria do tabuleiro: a casa (row 2, col 4) está à direita e abaixo da
	# casa (row 0, col 0) — x é horizontal (coluna), y é vertical (linha).
	var board := BoardView.new()
	root.add_child(board)
	board.setup_board(7, regions)
	board.size = Vector2(490, 490)
	var r_ref: Rect2 = board.cell_rect_in_canvas(0, 0)
	var r_alvo: Rect2 = board.cell_rect_in_canvas(2, 4)
	_check(r_alvo.position.x > r_ref.position.x, "coluna 4 (x=5) fica à direita da coluna 0 no tabuleiro")
	_check(r_alvo.position.y > r_ref.position.y, "linha 2 (y=3) fica abaixo da linha 0 no tabuleiro")
	_check(absi(int(round(r_alvo.get_center().x)) - int(round(r_ref.get_center().x))) > 0, "centros em colunas diferentes")
	board.queue_free()

	# 3) Nomes reais das cores + uma jogada por vez + blocos, em toda a
	#    sequência de resolução do 7x7.
	var st: Dictionary = HintEngine.state_from_regions(regions)
	var res: Dictionary = HintEngine.resolver(st, 300)
	var dicas: Array = res.get("dicas", [])
	_check(dicas.size() >= 5, "resolve o 7x7 com várias dicas (got %d)" % dicas.size())
	var nomes_palette := ["laranja", "azul claro", "verde", "amarelo", "azul", "salmão", "roxo", "cinza"]
	var achou_nome: bool = false
	var sem_cor_numero: bool = true
	var jogadas_curtas: bool = true
	var blocos_ok: bool = true
	var max_jogada: int = 0
	for d_variant in dicas:
		var d: Dictionary = d_variant
		var onde: String = String(d.get("onde_olhar", ""))
		var porque: String = String(d.get("porque", ""))
		var jogada: String = String(d.get("jogada", ""))
		if onde == "" or porque == "" or jogada == "":
			blocos_ok = false
		max_jogada = maxi(max_jogada, jogada.length())
		if jogada.length() > 90 or jogada.count("(") > 3:
			jogadas_curtas = false
		var tudo: String = "%s %s %s" % [onde, porque, jogada]
		for i in range(8):
			if tudo.contains("cor %d" % (i + 1)):
				sem_cor_numero = false
		for nome in nomes_palette:
			if tudo.contains(nome):
				achou_nome = true
		# "região" nunca recebe nome masculino (amarelo/roxo) depois dela.
		if tudo.contains("região amarelo") or tudo.contains("região roxo"):
			sem_cor_numero = false
	_check(sem_cor_numero, "nenhum texto usa 'cor N' (nem gênero errado após 'região')")
	_check(achou_nome, "textos usam os nomes reais das cores da paleta")
	_check(jogadas_curtas, "uma jogada por vez: bloco 'Sua jogada' curto, sem lista enorme de X (maior: %d chars)" % max_jogada)
	_check(blocos_ok, "todas as dicas têm Onde olhar / Por quê / Sua jogada agora")

	# 4) Elenco de nomes confere com a paleta real do jogo.
	var palette: Array = PuzzleGenerator.region_palette()
	_check(palette.size() >= 7, "paleta real tem as 7+ cores do tabuleiro (got %d)" % palette.size())
	_check(HintEngine.CORES_NOMES.size() == palette.size(), "um nome para cada cor da paleta (%d)" % HintEngine.CORES_NOMES.size())

	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)