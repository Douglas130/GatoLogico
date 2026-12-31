extends SceneTree
## Teste obrigatório 1.3.0: tabuleiro 7x7 do histórico (motor de dicas).
## Prova a sequência: confinamento colunas 5-7, confinamento linhas 1-2,
## escassez Azul Escuro, gato Amarelo em (4,3), resolução completa.

var _failures: int = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok  " + msg)
	else:
		_failures += 1
		printerr("FALHA: " + msg)

func _regions() -> Array:
	# Cores: 0=Laranja 1=Azul Claro 2=Verde 3=Azul Escuro 4=Amarelo 5=Salmão 6=Roxo
	var m := {
		"Laranja": [[1,1],[1,2],[1,3],[1,4],[1,5],[2,1],[2,3],[2,4]],
		"Azul Claro": [[1,6],[1,7],[2,5],[2,6]],
		"Verde": [[2,7],[3,6],[3,7],[4,7]],
		"Azul Escuro": [[2,2],[3,1],[3,2],[3,3],[4,1],[4,2],[5,1],[5,2],[5,3],[6,1],[6,2],[6,3],[7,1]],
		"Amarelo": [[3,4],[3,5],[4,3],[4,4],[4,5],[4,6],[5,4]],
		"Salmão": [[5,5],[5,6],[6,4],[6,5],[6,6],[7,2],[7,3],[7,4]],
		"Roxo": [[5,7],[6,7],[7,5],[7,6],[7,7]],
	}
	var names := ["Laranja","Azul Claro","Verde","Azul Escuro","Amarelo","Salmão","Roxo"]
	var grid: Array = []
	for r in range(7):
		var row := []
		for c in range(7):
			row.append(-1)
		grid.append(row)
	for i in range(names.size()):
		var nm: String = names[i]
		for p in (m[nm] as Array):
			var row: int = int(p[0]) - 1
			var col: int = int(p[1]) - 1
			grid[row][col] = i
	return grid

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("=== Teste Gato Lógico: motor de dicas 7x7 (histórico) ===")
	var regions: Array = _regions()
	var st: Dictionary = HintEngine.state_from_regions(regions)
	# dica 1
	var d1: Dictionary = HintEngine._next_hint(st)
	_check(String(d1.get("regra","")) == "confinamento", "dica 1 é confinamento")
	_check(int((d1.get("dados",{}) as Dictionary).get("eixo",-1)) == 1, "dica 1 eixo colunas")
	var l1: Array = ((d1.get("dados",{}) as Dictionary).get("linhas",[]) as Array)
	_check(l1 == [5,6,7] or l1 == [5, 6, 7], "dica 1 colunas 5-7")
	var xs1: Array = d1.get("xs", [])
	_check(xs1.size() == 8, "dica 1 marca 8 casas (8 X)")
	st = HintEngine._aplicar(st, {"xs": xs1, "gatos": d1.get("gatos", [])})
	# dica 2
	var d2: Dictionary = HintEngine._next_hint(st)
	_check(String(d2.get("regra","")) == "confinamento", "dica 2 é confinamento")
	_check(int((d2.get("dados",{}) as Dictionary).get("eixo",-1)) == 0, "dica 2 eixo linhas")
	var l2: Array = ((d2.get("dados",{}) as Dictionary).get("linhas",[]) as Array)
	_check(l2 == [1,2] or l2 == [1, 2], "dica 2 linhas 1-2")
	st = HintEngine._aplicar(st, {"xs": d2.get("xs", []), "gatos": d2.get("gatos", [])})
	# dica 3
	var d3: Dictionary = HintEngine._next_hint(st)
	_check(String(d3.get("regra","")) == "escassez", "dica 3 é escassez")
	_check(int((d3.get("dados",{}) as Dictionary).get("cor",-1)) == 3, "dica 3 cor Azul Escuro (id 3)")
	st = HintEngine._aplicar(st, {"xs": d3.get("xs", []), "gatos": d3.get("gatos", [])})
	# dica 4 (confinamento) + dica 5 (escassez Amarelo coloca gato em (4,3) = row3,col2)
	var d4: Dictionary = HintEngine._next_hint(st)
	_check(String(d4.get("regra","")) == "confinamento", "dica 4 é confinamento")
	st = HintEngine._aplicar(st, {"xs": d4.get("xs", []), "gatos": d4.get("gatos", [])})
	var d5: Dictionary = HintEngine._next_hint(st)
	_check(String(d5.get("regra","")) == "escassez", "dica 5 é escassez")
	var gatos5: Array = d5.get("gatos", [])
	_check(gatos5.size() == 1 and String(gatos5[0]) == "2,3", "dica 5 coloca gato Amarelo em (4,3) [col2,row3]")
	# resolver completo
	var full: Dictionary = HintEngine.resolver(HintEngine.state_from_regions(regions))
	var final_state: Dictionary = full.get("estado", {})
	var gatos: Array = (final_state.get("gatos", []) as Array).duplicate()
	gatos.sort()
	var expected := ["0,4", "1,0", "2,3", "3,5", "4,1", "5,6", "6,2"] # (5,1),(1,2),(4,3),(6,4),(2,5),(7,6),(3,7)
	_check(gatos == expected, "resolução completa bate com solução do histórico")
	_check((full.get("dicas", []) as Array).size() >= 5, "resolve com várias dicas")

	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)
