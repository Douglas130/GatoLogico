extends SceneTree
## Teste obrigatório 1.3.0: tabuleiro 7x7 do histórico (motor de dicas Miatriz).
## Gabarito: confinamento colunas 5-7, confinamento linhas 1-2,
## escassez Azul Escuro, gato Amarelo em (4,3), resolução completa.

var _failures: int = 0

func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok  " + message)
	else:
		_failures += 1
		printerr("FALHA: " + message)

func _regions() -> Array:
	# Cores (ids): 0=Laranja,1=Azul Claro,2=Verde,3=Azul Escuro,4=Amarelo,5=Salmão,6=Roxo
	# Mapa 1-based do histórico convertido para 0-based (row, col).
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
	print("=== Teste Gato Lógico: motor de dicas 1.3.0 (histórico 7x7) ===")
	var regions: Array = _regions()
	var st: Dictionary = HintEngine.state_from_regions(regions)
	var res: Dictionary = HintEngine.resolver(st, 300)
	var dicas: Array = res.get("dicas", [])
	var estado: Dictionary = res.get("estado", {})

	_check(dicas.size() >= 5, "resolve com pelo menos 5 dicas (obtidas: %d)" % dicas.size())

	# 1) primeira dica: confinamento colunas 5-7 (0-based cols 4,5,6 => 1-based 5,6,7)
	if dicas.size() > 0:
		var d0: Dictionary = dicas[0]
		_check(String(d0.get("regra","")) == "confinamento", "dica 1 é confinamento")
		var dados0: Dictionary = d0.get("dados", {})
		_check(int(dados0.get("eixo", -1)) == 1, "dica 1 eixo é colunas")
		var linhas0: Array = dados0.get("linhas", [])
		_check(linhas0 == [5,6,7], "dica 1 colunas 5-7 (got %s)" % str(linhas0))

	# 2) segunda dica: confinamento linhas 1-2
	if dicas.size() > 1:
		var d1: Dictionary = dicas[1]
		_check(String(d1.get("regra","")) == "confinamento", "dica 2 é confinamento")
		var dados1: Dictionary = d1.get("dados", {})
		_check(int(dados1.get("eixo", -1)) == 0, "dica 2 eixo é linhas")
		var linhas1: Array = dados1.get("linhas", [])
		_check(linhas1 == [1,2], "dica 2 linhas 1-2 (got %s)" % str(linhas1))

	# 3) terceira dica: escassez Azul Escuro (cor 3)
	if dicas.size() > 2:
		var d2: Dictionary = dicas[2]
		_check(String(d2.get("regra","")) == "escassez", "dica 3 é escassez")
		var dados2: Dictionary = d2.get("dados", {})
		_check(int(dados2.get("cor", -1)) == 3, "dica 3 é Azul Escuro (cor 3)")

	# 5) gato Amarelo em (4,3) aparece (primeiro gato colocado pelo motor)
	var first_cat: String = ""
	var first_cat_rule: String = ""
	for d in dicas:
		var gatos: Array = d.get("gatos", [])
		if not gatos.is_empty():
			first_cat = String(gatos[0])
			first_cat_rule = String(d.get("regra",""))
			break
	_check(first_cat == "2,3", "primeiro gato é Amarelo em (linha 4,col 3) = 0-based (2,3), got %s" % first_cat)
	_check(first_cat_rule == "escassez", "primeiro gato vem de escassez")

	# resolução completa: 7 gatos e bate com solução histórica
	var gatos_final: Array = estado.get("gatos", [])
	gatos_final.sort()
	# Gabarito histórico em chaves "col,linha" (0-based), igual ao test_hint_7x7:
	# (linha,col) 1-based: (5,1),(1,2),(4,3),(6,4),(2,5),(7,6),(3,7).
	var sol := ["0,4","1,0","2,3","3,5","4,1","5,6","6,2"]
	sol.sort()
	_check(gatos_final.size() == 7, "resolução completa: 7 gatos (got %d)" % gatos_final.size())
	_check(gatos_final == sol, "solução bate com o histórico: %s" % str(gatos_final))

	# 3 blocos presentes em todas as dicas
	var all_blocks := true
	for d in dicas:
		if String(d.get("onde_olhar","")) == "" or String(d.get("porque","")) == "" or String(d.get("jogada","")) == "":
			all_blocks = false
	_check(all_blocks, "todas as dicas têm Onde olhar / Por quê / Sua jogada agora")

	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)
