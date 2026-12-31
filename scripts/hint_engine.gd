class_name HintEngine
extends RefCounted
## Motor de dicas do Miatriz (1.3.0).
## Regras: eliminação por gato, casa única, confinamento K linhas/colunas,
## regra do Douglas, escassez por banda (com propagação), ponto de contato,
## escassez de célula. Uma dedução por vez, sem chute/resolvedor.
## Coordenadas internas 0-based (Vector2i(col,row)); texto 1-based.

# ----------------- estado -----------------
static func _state(n: int, grid: Array, regions: Array, cats: Array) -> Dictionary:
	var cor_da_casa: Dictionary = {}
	var casas_da_cor: Dictionary = {}
	for row in range(n):
		for col in range(n):
			var key: String = _k(col, row)
			var cor: int = int(regions[row][col])
			cor_da_casa[key] = cor
			if not casas_da_cor.has(cor):
				casas_da_cor[cor] = []
			(casas_da_cor[cor] as Array).append(key)
	# cores em ordem de aparição
	var cores: Array = []
	for row in range(n):
		for col in range(n):
			var cor: int = int(regions[row][col])
			if not cores.has(cor):
				cores.append(cor)
	var gatos: Array = []
	for row in range(n):
		for col in range(n):
			if int(cats[row][col]) == 1:
				gatos.append(_k(col, row))
	# xs = marcados pelo jogador (grid==2) que não são gato
	var xs: Array = []
	for row in range(n):
		for col in range(n):
			if int(grid[row][col]) == 2 and int(cats[row][col]) != 1:
				xs.append(_k(col, row))
	return {"n": n, "grid": grid, "regions": regions, "cats": cats, "cor_da_casa": cor_da_casa, "casas_da_cor": casas_da_cor, "cores": cores, "gatos": gatos, "xs": xs}

static func _k(col: int, row: int) -> String:
	return "%d,%d" % [col, row]

static func _p(key: String) -> Vector2i:
	var parts: PackedStringArray = key.split(",")
	return Vector2i(int(parts[0]), int(parts[1]))

static func _casa(key: String) -> String:
	var v: Vector2i = _p(key)
	return "(%d, %d)" % [v.y + 1, v.x + 1]

static func _casas(keys: Array) -> String:
	var arr: Array = keys.duplicate()
	arr.sort()
	var parts: Array = []
	for k in arr:
		parts.append(_casa(String(k)))
	return _juntar(parts)

static func _juntar(itens: Array) -> String:
	if itens.is_empty():
		return ""
	if itens.size() == 1:
		return String(itens[0])
	var all_but: Array = []
	for i in range(itens.size() - 1):
		all_but.append(String(itens[i]))
	return ", ".join(all_but) + " e " + String(itens[itens.size() - 1])

static func _fmt_linhas(eixo: int, valores: Array) -> String:
	var vals: Array = valores.duplicate()
	vals.sort()
	var nome: String = "linha" if eixo == 0 else "coluna"
	if vals.size() == 1:
		return "%s %d" % [nome, int(vals[0])]
	var nums: Array = []
	for v in vals:
		nums.append(str(int(v)))
	return "%ss %s" % [nome, _juntar(nums)]

static func _nome_cor(cor: int) -> String:
	return "cor %d" % (cor + 1)

static func _agrupar_por_cor(st: Dictionary, keys: Array) -> String:
	var por: Dictionary = {}
	for key in keys:
		var cor: int = int(st["cor_da_casa"][String(key)])
		if not por.has(cor):
			por[cor] = []
		(por[cor] as Array).append(String(key))
	var cores: Array = por.keys()
	cores.sort()
	var parts: Array = []
	for cor in cores:
		var ks: Array = por[cor]
		ks.sort()
		parts.append("%s (%s)" % [_casas(ks), _nome_cor(int(cor))])
	return _juntar(parts)

static func _vizinhos(st: Dictionary, key: String) -> Array:
	var v: Vector2i = _p(key)
	var out: Array = []
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if dy == 0 and dx == 0:
				continue
			var nx: int = v.x + dx
			var ny: int = v.y + dy
			if nx >= 0 and ny >= 0 and nx < int(st["n"]) and ny < int(st["n"]):
				out.append(_k(nx, ny))
	return out

static func _atacadas_por(st: Dictionary, key: String) -> Array:
	var v: Vector2i = _p(key)
	var out: Dictionary = {}
	var n: int = int(st["n"])
	for i in range(n):
		out[_k(i, v.y)] = true
		out[_k(v.x, i)] = true
	var cor: int = int(st["cor_da_casa"][key])
	for k2 in (st["casas_da_cor"][cor] as Array):
		out[String(k2)] = true
	for k2 in _vizinhos(st, key):
		out[String(k2)] = true
	out.erase(key)
	return out.keys()

static func _cor_tem_gato(st: Dictionary, cor: int) -> bool:
	for g in (st["gatos"] as Array):
		if int(st["cor_da_casa"][String(g)]) == cor:
			return true
	return false

static func _candidatos(st: Dictionary) -> Array:
	var cores_com_gato: Dictionary = {}
	var linhas_com_gato: Dictionary = {}
	var cols_com_gato: Dictionary = {}
	for g in (st["gatos"] as Array):
		var v: Vector2i = _p(String(g))
		cores_com_gato[int(st["cor_da_casa"][String(g)])] = true
		linhas_com_gato[v.y] = true
		cols_com_gato[v.x] = true
	var out: Array = []
	for row in range(int(st["n"])):
		for col in range(int(st["n"])):
			var key: String = _k(col, row)
			var cor: int = int(st["cor_da_casa"][key])
			if (st["xs"] as Array).has(key):
				continue
			if (st["gatos"] as Array).has(key):
				continue
			if cores_com_gato.has(cor):
				continue
			if linhas_com_gato.has(row):
				continue
			if cols_com_gato.has(col):
				continue
			out.append(key)
	out.sort()
	return out

static func _candidatos_por_cor(st: Dictionary) -> Dictionary:
	var por: Dictionary = {}
	for cor in (st["cores"] as Array):
		por[int(cor)] = []
	for key in _candidatos(st):
		var cor: int = int(st["cor_da_casa"][String(key)])
		(por[cor] as Array).append(String(key))
	return por

static func _livres(st: Dictionary) -> Array:
	var out: Array = []
	for row in range(int(st["n"])):
		for col in range(int(st["n"])):
			var key: String = _k(col, row)
			if not (st["xs"] as Array).has(key) and not (st["gatos"] as Array).has(key):
				out.append(key)
	return out

static func _contradicao(st: Dictionary) -> Dictionary:
	var tab_cats: Array = (st["gatos"] as Array).duplicate()
	tab_cats.sort()
	for i in range(tab_cats.size()):
		for j in range(i + 1, tab_cats.size()):
			var a: String = String(tab_cats[i])
			var b: String = String(tab_cats[j])
			var va: Vector2i = _p(a)
			var vb: Vector2i = _p(b)
			var motivos: Array = []
			if va.y == vb.y:
				motivos.append("mesma linha")
			if va.x == vb.x:
				motivos.append("mesma coluna")
			if int(st["cor_da_casa"][a]) == int(st["cor_da_casa"][b]):
				motivos.append("mesma região")
			if absi(va.x - vb.x) <= 1 and absi(va.y - vb.y) <= 1:
				motivos.append("gatos se tocando")
			if not motivos.is_empty():
				return {"tipo": "gatos_em_conflito", "casas": [a, b], "motivos": motivos}
	var por_cor: Dictionary = _candidatos_por_cor(st)
	for cor in (st["cores"] as Array):
		var ci: int = int(cor)
		if not _cor_tem_gato(st, ci) and (por_cor[ci] as Array).is_empty():
			return {"tipo": "cor_sem_casa", "cor": ci}
	var cand: Array = _candidatos(st)
	for i in range(int(st["n"])):
		var tem_gato_linha: bool = false
		var tem_gato_col: bool = false
		for g in (st["gatos"] as Array):
			var v: Vector2i = _p(String(g))
			if v.y == i:
				tem_gato_linha = true
			if v.x == i:
				tem_gato_col = true
		if not tem_gato_linha:
			var tem_cand_linha := false
			for c in cand:
				if _p(String(c)).y == i:
					tem_cand_linha = true
					break
			if not tem_cand_linha:
				return {"tipo": "linha_sem_casa", "linha": i + 1}
		if not tem_gato_col:
			var tem_cand_col := false
			for c in cand:
				if _p(String(c)).x == i:
					tem_cand_col = true
					break
			if not tem_cand_col:
				return {"tipo": "coluna_sem_casa", "coluna": i + 1}
	return {}

static func _resolvido(st: Dictionary) -> bool:
	return (st["gatos"] as Array).size() == int(st["n"]) and _contradicao(st).is_empty()

static func _aplicar(st: Dictionary, passo: Dictionary) -> Dictionary:
	var novo: Dictionary = st.duplicate(false)
	novo["gatos"] = (st["gatos"] as Array).duplicate()
	novo["xs"] = (st["xs"] as Array).duplicate()
	for g in (passo.get("gatos", []) as Array):
		if not (novo["gatos"] as Array).has(String(g)):
			(novo["gatos"] as Array).append(String(g))
	for x in (passo.get("xs", []) as Array):
		if not (novo["xs"] as Array).has(String(x)) and not (novo["gatos"] as Array).has(String(x)):
			(novo["xs"] as Array).append(String(x))
	return novo

# ----------------- passos elementares -----------------
static func _xs_da_colocacao(st: Dictionary, gato: String) -> Array:
	var out: Array = []
	for casa in _atacadas_por(st, gato):
		if not (st["xs"] as Array).has(String(casa)) and not (st["gatos"] as Array).has(String(casa)):
			out.append(String(casa))
	out.sort()
	return out

static func _passo_eliminacao(st: Dictionary) -> Dictionary:
	var melhor: Dictionary = {}
	var melhor_n: int = -1
	var gatos: Array = (st["gatos"] as Array).duplicate()
	gatos.sort()
	for g in gatos:
		var pendentes: Array = _xs_da_colocacao(st, String(g))
		if not pendentes.is_empty() and pendentes.size() > melhor_n:
			melhor_n = pendentes.size()
			melhor = {"regra": "eliminacao_gato", "xs": pendentes, "gatos": [], "dados": {"gato": String(g)}}
	return melhor

static func _passo_casa_unica(st: Dictionary) -> Dictionary:
	var cand: Array = _candidatos(st)
	var por_cor: Dictionary = _candidatos_por_cor(st)
	var achados: Array = [] # [prioridade, key, dados]
	for cor in (st["cores"] as Array):
		var ci: int = int(cor)
		if not _cor_tem_gato(st, ci) and (por_cor[ci] as Array).size() == 1:
			var casa: String = String((por_cor[ci] as Array)[0])
			achados.append([0, casa, {"motivo": "cor", "cor": ci}])
	for eixo in [0, 1]:
		for i in range(int(st["n"])):
			var tem_gato: bool = false
			for g in (st["gatos"] as Array):
				var v: Vector2i = _p(String(g))
				if (v.y if eixo == 0 else v.x) == i:
					tem_gato = true
					break
			if tem_gato:
				continue
			var casas: Array = []
			for c in cand:
				var v: Vector2i = _p(String(c))
				if (v.y if eixo == 0 else v.x) == i:
					casas.append(String(c))
			if casas.size() == 1:
				achados.append([1 + eixo, String(casas[0]), {"motivo": "linha" if eixo == 0 else "coluna", "eixo": eixo, "indice": i + 1}])
	if achados.is_empty():
		return {}
	achados.sort_custom(func(a, b): return str(a[0]) + "|" + str(a[1]) < str(b[0]) + "|" + str(b[1]))
	var best = achados[0]
	var casa: String = String(best[1])
	var dados: Dictionary = (best[2] as Dictionary).duplicate()
	return {"regra": "casa_unica", "xs": _xs_da_colocacao(st, casa), "gatos": [casa], "dados": dados}

static func _passo_confinamento(st: Dictionary) -> Dictionary:
	var por_cor: Dictionary = _candidatos_por_cor(st)
	var restantes: Array = []
	for cor in (st["cores"] as Array):
		var ci: int = int(cor)
		if not _cor_tem_gato(st, ci) and not (por_cor[ci] as Array).is_empty():
			restantes.append(ci)
	var livres: Array = _livres(st)
	var melhor: Dictionary = {}
	var melhor_chave: String = ""
	for k_count in range(2, restantes.size()):
		# combinations of k_count
		var combos: Array = _combinations(restantes, k_count)
		for combo in combos:
			for eixo in [0, 1]:
				var linhas_set: Dictionary = {}
				for cor in combo:
					for c in (por_cor[int(cor)] as Array):
						var v: Vector2i = _p(String(c))
						var lin: int = v.y if eixo == 0 else v.x
						linhas_set[lin] = true
				if linhas_set.size() != k_count:
					continue
				var invasoras: Array = []
				for casa in livres:
					var v: Vector2i = _p(String(casa))
					var lin: int = v.y if eixo == 0 else v.x
					if not linhas_set.has(lin):
						continue
					var cor_casa: int = int(st["cor_da_casa"][String(casa)])
					if not combo.has(cor_casa):
						invasoras.append(String(casa))
				if invasoras.is_empty():
					continue
				var combo_key: String = str(combo)
				var chave: String = "%03d|%d|%d|%s" % [999 - invasoras.size(), k_count, eixo, combo_key]
				if melhor_chave == "" or chave < melhor_chave:
					melhor_chave = chave
					var linhas_arr: Array = linhas_set.keys()
					linhas_arr.sort()
					var linhas_1: Array = []
					for l in linhas_arr:
						linhas_1.append(int(l) + 1)
					melhor = {"regra": "confinamento", "xs": invasoras, "gatos": [], "dados": {"cores": combo.duplicate(), "eixo": eixo, "linhas": linhas_1}}
	return melhor

static func _combinations(arr: Array, k: int) -> Array:
	var out: Array = []
	_comb_rec(arr, k, 0, [], out)
	return out

static func _comb_rec(arr: Array, k: int, start: int, cur: Array, out: Array) -> void:
	if cur.size() == k:
		out.append(cur.duplicate())
		return
	for i in range(start, arr.size()):
		cur.append(arr[i])
		_comb_rec(arr, k, i + 1, cur, out)
		cur.pop_back()

static func _passo_douglas(st: Dictionary) -> Dictionary:
	var por_cor: Dictionary = _candidatos_por_cor(st)
	var livres: Array = _livres(st)
	var melhor: Dictionary = {}
	var melhor_chave: String = ""
	for cor in (st["cores"] as Array):
		var ci: int = int(cor)
		var casas: Array = por_cor[ci]
		if _cor_tem_gato(st, ci) or casas.is_empty():
			continue
		for eixo in [0, 1]:
			var linhas_set: Dictionary = {}
			for c in casas:
				var v: Vector2i = _p(String(c))
				linhas_set[v.y if eixo == 0 else v.x] = true
			if linhas_set.size() != 1:
				continue
			var linha: int = int(linhas_set.keys()[0])
			var xs: Array = []
			for casa in livres:
				var v: Vector2i = _p(String(casa))
				var lin: int = v.y if eixo == 0 else v.x
				var cor_casa: int = int(st["cor_da_casa"][String(casa)])
				if (lin == linha and cor_casa != ci) or (lin != linha and cor_casa == ci):
					xs.append(String(casa))
			if xs.is_empty():
				continue
			var chave: String = "%03d|%03d|%d|%d" % [999 - xs.size(), casas.size(), eixo, ci]
			if melhor_chave == "" or chave < melhor_chave:
				melhor_chave = chave
				xs.sort()
				melhor = {"regra": "douglas", "xs": xs, "gatos": [], "dados": {"cor": ci, "eixo": eixo, "linha": linha + 1}}
	return melhor

static func _passo_ponto_contato(st: Dictionary) -> Dictionary:
	var cand: Array = _candidatos(st)
	var por_cor: Dictionary = _candidatos_por_cor(st)
	var melhor: Dictionary = {}
	var melhor_chave: String = ""
	for cor in (st["cores"] as Array):
		var ci: int = int(cor)
		var casas: Array = por_cor[ci]
		if _cor_tem_gato(st, ci) or casas.size() < 2:
			continue
		var comum: Dictionary = {}
		var first: bool = true
		for casa in casas:
			var viz_set: Dictionary = {}
			for v in _vizinhos(st, String(casa)):
				if cand.has(String(v)) and int(st["cor_da_casa"][String(v)]) != ci:
					viz_set[String(v)] = true
			if first:
				comum = viz_set
				first = false
			else:
				var novo: Dictionary = {}
				for k2 in comum.keys():
					if viz_set.has(k2):
						novo[k2] = true
				comum = novo
		if not comum.is_empty():
			var comuns: Array = comum.keys()
			comuns.sort()
			var chave: String = "%03d|%03d|%d" % [999 - comuns.size(), casas.size(), ci]
			if melhor_chave == "" or chave < melhor_chave:
				melhor_chave = chave
				var casas_sorted: Array = casas.duplicate()
				casas_sorted.sort()
				melhor = {"regra": "ponto_contato", "xs": comuns, "gatos": [], "dados": {"cor": ci, "casas_da_cor": casas_sorted}}
	return melhor

# ----------------- propagação elementar (base da escassez) -----------------
static func _propagar(st: Dictionary) -> Dictionary:
	var estado: Dictionary = _aplicar(st, {"xs": [], "gatos": []})
	var rastro: Array = []
	for _i in range(4 * int(estado["n"]) * int(estado["n"])):
		var contra: Dictionary = _contradicao(estado)
		if not contra.is_empty():
			return {"estado": estado, "contradicao": contra, "rastro": rastro}
		var passo: Dictionary = _passo_eliminacao(estado)
		if passo.is_empty():
			passo = _passo_casa_unica(estado)
		if passo.is_empty():
			passo = _passo_confinamento(estado)
		if passo.is_empty():
			passo = _passo_douglas(estado)
		if passo.is_empty():
			passo = _passo_ponto_contato(estado)
		if passo.is_empty():
			return {"estado": estado, "contradicao": {}, "rastro": rastro}
		rastro.append(passo)
		estado = _aplicar(estado, passo)
	return {"estado": estado, "contradicao": {"tipo": "nao_estabilizou"}, "rastro": rastro}

static func _casas_impossiveis(st: Dictionary) -> Dictionary:
	var impossiveis: Dictionary = {}
	for casa in _candidatos(st):
		var hipotese: Dictionary = _aplicar(st, {"xs": [], "gatos": [String(casa)]})
		var res: Dictionary = _propagar(hipotese)
		if not (res["contradicao"] as Dictionary).is_empty():
			impossiveis[String(casa)] = res
	return impossiveis

# ----------------- escassez por banda -----------------
static func _hipoteses_escassez(st: Dictionary) -> Dictionary:
	var por_cor: Dictionary = _candidatos_por_cor(st)
	var impossiveis: Dictionary = _casas_impossiveis(st)
	var cand: Array = _candidatos(st)
	var hipoteses: Array = []
	var n: int = int(st["n"])
	for cor in (st["cores"] as Array):
		var ci: int = int(cor)
		var casas: Array = por_cor[ci]
		if _cor_tem_gato(st, ci) or casas.is_empty():
			continue
		for eixo in [0, 1]:
			for a in range(0, n):
				for b in range(a, n):
					if b - a + 1 >= n:
						continue
					var restantes: Array = []
					var fora: Array = []
					for c in casas:
						var v: Vector2i = _p(String(c))
						var lin: int = v.y if eixo == 0 else v.x
						if lin >= a and lin <= b:
							restantes.append(String(c))
						else:
							fora.append(String(c))
					if restantes.is_empty() or fora.is_empty():
						continue
					# banda canônica
					var min_lin: int = 999
					var max_lin: int = -1
					for c in restantes:
						var v: Vector2i = _p(String(c))
						var lin: int = v.y if eixo == 0 else v.x
						min_lin = mini(min_lin, lin)
						max_lin = maxi(max_lin, lin)
					if min_lin != a or max_lin != b:
						continue
					var all_impossible := true
					for c in fora:
						if not impossiveis.has(String(c)):
							all_impossible = false
							break
					if not all_impossible:
						continue
					var cores_grupo: Dictionary = {}
					for c in cand:
						var v: Vector2i = _p(String(c))
						var lin: int = v.y if eixo == 0 else v.x
						if lin >= a and lin <= b:
							var cc: int = int(st["cor_da_casa"][String(c)])
							if cc != ci:
								cores_grupo[cc] = true
					var apertado: bool = cores_grupo.size() == (b - a + 1)
					var grupo: bool = apertado and (b - a + 1) >= 2
					var tier: int = 3
					if grupo and (b - a + 1) >= 3 and fora.size() >= 3:
						tier = 0
					elif restantes.size() == 1:
						tier = 1
					elif grupo:
						tier = 2
					else:
						tier = 3
					hipoteses.append({"cor": ci, "eixo": eixo, "banda_a": a, "banda_b": b, "restantes": restantes, "fora": fora, "cores_grupo": cores_grupo.keys(), "apertado": apertado, "tier": tier, "n_candidatas": casas.size(), "impossiveis": impossiveis})
	# ordenar
	hipoteses.sort_custom(func(x, y):
		var tx: int = int(x["tier"]); var ty: int = int(y["tier"])
		if tx != ty: return tx < ty
		if tx == 0:
			if int(x["eixo"]) != int(y["eixo"]): return int(x["eixo"]) < int(y["eixo"])
			if (x["fora"] as Array).size() != (y["fora"] as Array).size(): return (x["fora"] as Array).size() > (y["fora"] as Array).size()
			var sx: int = int(x["banda_b"]) - int(x["banda_a"])
			var sy: int = int(y["banda_b"]) - int(y["banda_a"])
			if sx != sy: return sx > sy
			return int(x["cor"]) < int(y["cor"])
		if tx == 1:
			if int(x["n_candidatas"]) != int(y["n_candidatas"]): return int(x["n_candidatas"]) < int(y["n_candidatas"])
			if (x["fora"] as Array).size() != (y["fora"] as Array).size(): return (x["fora"] as Array).size() > (y["fora"] as Array).size()
			return int(x["cor"]) < int(y["cor"])
		if tx == 2:
			if int(x["eixo"]) != int(y["eixo"]): return int(x["eixo"]) < int(y["eixo"])
			if (x["fora"] as Array).size() != (y["fora"] as Array).size(): return (x["fora"] as Array).size() > (y["fora"] as Array).size()
			return int(x["cor"]) < int(y["cor"])
		if (x["fora"] as Array).size() != (y["fora"] as Array).size(): return (x["fora"] as Array).size() > (y["fora"] as Array).size()
		return int(x["cor"]) < int(y["cor"])
	)
	return {"hipoteses": hipoteses, "impossiveis": impossiveis}

static func _descricao_gargalo(contradicao: Dictionary) -> String:
	var tipo: String = String(contradicao.get("tipo", ""))
	if tipo == "cor_sem_casa":
		return "a região %s fica sem casa" % _nome_cor(int(contradicao["cor"]))
	if tipo == "linha_sem_casa":
		return "a linha %d fica sem casa para o gato dela" % int(contradicao["linha"])
	if tipo == "coluna_sem_casa":
		return "a coluna %d fica sem casa para o gato dela" % int(contradicao["coluna"])
	if tipo == "gatos_em_conflito":
		var casas: Array = contradicao.get("casas", [])
		if casas.size() >= 2:
			return "os gatos %s e %s entram em conflito (%s)" % [_casa(String(casas[0])), _casa(String(casas[1])), _juntar(contradicao.get("motivos", []))]
	return "o tabuleiro não fecha"

static func _descricao_fora(h: Dictionary) -> String:
	var eixo: int = int(h["eixo"])
	var vals_set: Dictionary = {}
	for c in (h["fora"] as Array):
		var v: Vector2i = _p(String(c))
		vals_set[v.y if eixo == 0 else v.x] = true
	var vals: Array = vals_set.keys()
	for i in range(vals.size()):
		vals[i] = int(vals[i]) + 1
	vals.sort()
	var nome: String = "linha" if eixo == 0 else "coluna"
	if vals.size() == 1:
		return "na %s %d" % [nome, int(vals[0])]
	var nums: Array = []
	for v in vals: nums.append(str(int(v)))
	return "nas %ss %s" % [nome, _juntar(nums)]

static func _porque_escassez(st: Dictionary, h: Dictionary, impossiveis: Dictionary) -> String:
	var cor: int = int(h["cor"])
	var eixo: int = int(h["eixo"])
	var a: int = int(h["banda_a"])
	var b: int = int(h["banda_b"])
	var restantes: Array = h["restantes"]
	var fora: Array = h["fora"]
	var nome_eixo: String = "linhas" if eixo == 0 else "colunas"
	var frases: Array = []
	if bool(h.get("apertado", false)) and (b - a + 1) >= 2:
		var nums: Array = []
		for i in range(a, b + 1):
			nums.append(str(i + 1))
		var cores_nomes: Array = []
		var cg: Array = (h["cores_grupo"] as Array).duplicate()
		cg.sort()
		for cc in cg:
			cores_nomes.append(_nome_cor(int(cc)))
		var m: int = b - a + 1
		frases.append("Se o gato %s ficasse %s, as %s %s teriam de ser preenchidas só com %s: são %d cores para %d %s, sem folga — qualquer casa bloqueada quebra a conta." % [_nome_cor(cor), _descricao_fora(h), nome_eixo, _juntar(nums), _juntar(cores_nomes), m, m, nome_eixo])
	elif bool(h.get("apertado", false)) and (h["cores_grupo"] as Array).size() == 1:
		var unica: int = int((h["cores_grupo"] as Array)[0])
		frases.append("Se o gato %s ficasse %s, a %s só poderia ser preenchida pela região %s." % [_nome_cor(cor), _descricao_fora(h), _fmt_linhas(eixo, [a+1]), _nome_cor(unica)])
	else:
		frases.append("Se o gato %s ficasse %s (%s), o tabuleiro não fecharia." % [_nome_cor(cor), _descricao_fora(h), _casas(fora)])
	# gargalos
	var gargalos: Array = []
	for c in fora:
		var info: Dictionary = impossiveis.get(String(c), {})
		var contra: Dictionary = info.get("contradicao", {})
		var desc: String = _descricao_gargalo(contra)
		if desc != "" and not gargalos.has(desc):
			gargalos.append(desc)
	if gargalos.size() == 1:
		frases.append("No fim, %s." % String(gargalos[0]))
	elif gargalos.size() > 1:
		frases.append("Conforme a casa, o gargalo muda (%s), mas o resultado é o mesmo: não há como fechar o tabuleiro assim." % "; ".join(gargalos))
	# conclusão
	if restantes.size() == 1:
		frases.append("Logo, o gato %s não pode ficar %s e só sobra %s." % [_nome_cor(cor), _descricao_fora(h), _casa(String(restantes[0]))])
	else:
		var nums2: Array = []
		for i in range(a, b+1): nums2.append(str(i+1))
		if b > a:
			frases.append("Logo, o gato %s fica obrigatoriamente nas %s %s." % [_nome_cor(cor), nome_eixo, _juntar(nums2)])
		else:
			frases.append("Logo, o gato %s fica obrigatoriamente na %s." % [_nome_cor(cor), _fmt_linhas(eixo, [a+1])])
	return " ".join(frases)

static func _passo_escassez(st: Dictionary) -> Dictionary:
	var info: Dictionary = _hipoteses_escassez(st)
	var hipoteses: Array = info["hipoteses"]
	if hipoteses.is_empty():
		return {}
	var h: Dictionary = hipoteses[0]
	var restantes: Array = h["restantes"]
	var fora: Array = h["fora"]
	if restantes.size() == 1:
		var gato: String = String(restantes[0])
		var xs: Array = fora.duplicate()
		for x in _xs_da_colocacao(st, gato):
			if not xs.has(String(x)):
				xs.append(String(x))
		xs.sort()
		return {"regra": "escassez", "xs": xs, "gatos": [gato], "dados": h, "impossiveis": info["impossiveis"]}
	fora = fora.duplicate()
	fora.sort()
	return {"regra": "escassez", "xs": fora, "gatos": [], "dados": h, "impossiveis": info["impossiveis"]}

# ----------------- dica escassez (texto) -----------------
static func _dica_escassez(st: Dictionary) -> Dictionary:
	var passo: Dictionary = _passo_escassez(st)
	if passo.is_empty():
		return {}
	var h: Dictionary = passo.get("dados", {})
	var impossiveis: Dictionary = passo.get("impossiveis", {})
	var cor: int = int(h["cor"])
	var eixo: int = int(h["eixo"])
	var a: int = int(h["banda_a"])
	var b: int = int(h["banda_b"])
	var restantes: Array = h["restantes"]
	var fora: Array = h["fora"]
	var porque: String = _porque_escassez(st, h, impossiveis)
	var onde: String = ""
	var jogada: String = ""
	var gatos_out: Array = passo.get("gatos", [])
	var xs_out: Array = passo.get("xs", [])
	if restantes.size() == 1:
		var vals_fora_set: Dictionary = {}
		for c in fora:
			var v: Vector2i = _p(String(c))
			vals_fora_set[v.y if eixo == 0 else v.x] = true
		var vals_fora: Array = vals_fora_set.keys()
		for i in range(vals_fora.size()): vals_fora[i] = int(vals_fora[i]) + 1
		vals_fora.sort()
		onde = "A região %s e %s." % [_nome_cor(cor), ("as %s" % _fmt_linhas(eixo, vals_fora)) if vals_fora.size() > 1 else ("a %s" % _fmt_linhas(eixo, vals_fora))]
		var gato: String = String(restantes[0])
		var gv: Vector2i = _p(gato)
		jogada = "Marque ❌ em %s (%s). Depois coloque 🐱 em %s (%s) e marque ❌ na linha %d, na coluna %d, no resto da região %s e nas casas vizinhas: %s." % [_casas(fora), _nome_cor(cor), _casa(gato), _nome_cor(cor), gv.y + 1, gv.x + 1, _nome_cor(cor), _agrupar_por_cor(st, xs_out)]
		return {"regra":"escassez","onde_olhar":onde,"porque":porque,"jogada":jogada,"xs":xs_out,"gatos":gatos_out,"destaque":fora + restantes,"dados":h}
	else:
		var nums: Array = []
		for i in range(a, b+1): nums.append(i+1)
		onde = "A região %s e as %s (e as casas dela %s)." % [_nome_cor(cor), _fmt_linhas(eixo, nums), _descricao_fora(h)] if b>a else "A região %s e a %s (e as casas dela %s)." % [_nome_cor(cor), _fmt_linhas(eixo, nums), _descricao_fora(h)]
		jogada = "Marque ❌ em %s (%s)." % [_casas(fora), _nome_cor(cor)]
		return {"regra":"escassez","onde_olhar":onde,"porque":porque,"jogada":jogada,"xs":xs_out,"gatos":[],"destaque":fora + restantes,"dados":h}

# ----------------- dicas de texto -----------------
static func _dica_eliminacao(st: Dictionary) -> Dictionary:
	var passo: Dictionary = _passo_eliminacao(st)
	if passo.is_empty():
		return {}
	var gato: String = String((passo["dados"] as Dictionary)["gato"])
	var gv: Vector2i = _p(gato)
	var cor: int = int(st["cor_da_casa"][gato])
	var xs: Array = passo["xs"]
	return {"regra":"eliminacao_gato","onde_olhar":"O gato %s em %s." % [_nome_cor(cor), _casa(gato)],
		"porque":"Esse gato já ocupa a linha %d, a coluna %d e a região %s, e nenhum outro gato pode encostar nele, nem na diagonal. Todas essas casas estão bloqueadas." % [gv.y+1, gv.x+1, _nome_cor(cor)],
		"jogada":"Marque ❌ em %s." % _agrupar_por_cor(st, xs),
		"xs":xs,"gatos":[],"destaque":[gato] + xs,"dados":passo["dados"]}

static func _dica_casa_unica(st: Dictionary) -> Dictionary:
	var passo: Dictionary = _passo_casa_unica(st)
	if passo.is_empty():
		return {}
	var casa: String = String((passo["gatos"] as Array)[0])
	var cor: int = int(st["cor_da_casa"][casa])
	var dados: Dictionary = passo["dados"]
	var onde: String
	var porque: String
	if String(dados.get("motivo","")) == "cor":
		onde = "A região %s." % _nome_cor(cor)
		porque = "A região %s só tem 1 casa livre: %s. O gato dela só pode ir ali." % [_nome_cor(cor), _casa(casa)]
	else:
		var eixo: int = int(dados.get("eixo",0))
		var indice: int = int(dados.get("indice",1))
		var nome: String = "linha" if eixo == 0 else "coluna"
		onde = "A %s %d." % [nome, indice]
		porque = "Nessa %s só resta 1 casa livre: %s (%s). Como a %s precisa de 1 gato, ele só pode ir ali." % [nome, _casa(casa), _nome_cor(cor), nome]
	var xs: Array = passo["xs"]
	var gv: Vector2i = _p(casa)
	var jogada: String = "Coloque 🐱 em %s (%s)." % [_casa(casa), _nome_cor(cor)]
	if not xs.is_empty():
		jogada += " Depois marque ❌ na linha %d, na coluna %d, no resto da região %s e nas casas vizinhas: %s." % [gv.y+1, gv.x+1, _nome_cor(cor), _agrupar_por_cor(st, xs)]
	return {"regra":"casa_unica","onde_olhar":onde,"porque":porque,"jogada":jogada,"xs":xs,"gatos":[casa],"destaque":[casa],"dados":dados}

static func _dica_confinamento(st: Dictionary) -> Dictionary:
	var passo: Dictionary = _passo_confinamento(st)
	if passo.is_empty():
		return {}
	var dados: Dictionary = passo["dados"]
	var cores: Array = dados["cores"]
	var eixo: int = int(dados["eixo"])
	var linhas: Array = dados["linhas"]
	var kcount: int = cores.size()
	var nome_eixo: String = "linhas" if eixo == 0 else "colunas"
	var nomes: Array = []
	for c in cores: nomes.append(_nome_cor(int(c)))
	var onde: String = "%s e as regiões %s." % [_fmt_linhas(eixo, linhas).capitalize(), _juntar(nomes)]
	var porque: String = "As regiões %s estão 100%% presas dentro dessas %d %s: nenhuma casa livre delas fica fora. Como são %d cores para %d %s, cada uma dessas %s já tem dono — nenhuma outra cor pode ocupar casa ali." % [_juntar(nomes), kcount, nome_eixo, kcount, kcount, nome_eixo, nome_eixo]
	var xs: Array = passo["xs"]
	var jogada: String = "Marque ❌ nas casas invasoras dessas %s: %s." % [nome_eixo, _agrupar_por_cor(st, xs)]
	return {"regra":"confinamento","onde_olhar":onde,"porque":porque,"jogada":jogada,"xs":xs,"gatos":[],"destaque":xs,"dados":dados}

static func _dica_douglas(st: Dictionary) -> Dictionary:
	var passo: Dictionary = _passo_douglas(st)
	if passo.is_empty():
		return {}
	var dados: Dictionary = passo["dados"]
	var cor: int = int(dados["cor"])
	var eixo: int = int(dados["eixo"])
	var linha: int = int(dados["linha"])
	var nome: String = "linha" if eixo == 0 else "coluna"
	var casas: Array = (_candidatos_por_cor(st)[cor] as Array).duplicate()
	casas.sort()
	var xs: Array = passo["xs"]
	var onde: String = "A região %s e a %s %d." % [_nome_cor(cor), nome, linha]
	var porque: String = "Todas as casas livres da região %s (%s) estão na %s %d: o gato %s vai ocupar essa %s obrigatoriamente. Como cada %s só tem 1 gato, nenhuma outra cor pode ficar nela, e o resto da região %s fora dela também recebe ❌." % [_nome_cor(cor), _casas(casas), nome, linha, _nome_cor(cor), nome, nome, _nome_cor(cor)]
	var jogada: String = "Marque ❌ em %s." % _agrupar_por_cor(st, xs)
	return {"regra":"douglas","onde_olhar":onde,"porque":porque,"jogada":jogada,"xs":xs,"gatos":[],"destaque":casas+xs,"dados":dados}

static func _dica_ponto_contato(st: Dictionary) -> Dictionary:
	var passo: Dictionary = _passo_ponto_contato(st)
	if passo.is_empty():
		return {}
	var dados: Dictionary = passo["dados"]
	var cor: int = int(dados["cor"])
	var casas: Array = dados["casas_da_cor"]
	var xs: Array = passo["xs"]
	var onde: String = "A região %s e %s %s." % [_nome_cor(cor), "a casa" if xs.size()==1 else "as casas", _agrupar_por_cor(st, xs)]
	var porque: String = "As casas livres da região %s são %s. Todas são vizinhas de %s: onde quer que o gato %s fique, ele bloqueia %s pela vizinhança, incluindo a diagonal." % [_nome_cor(cor), _casas(casas), _casas(xs), _nome_cor(cor), "essa casa" if xs.size()==1 else "essas casas"]
	var jogada: String = "Marque ❌ em %s." % _agrupar_por_cor(st, xs)
	return {"regra":"ponto_contato","onde_olhar":onde,"porque":porque,"jogada":jogada,"xs":xs,"gatos":[],"destaque":casas+xs,"dados":dados}

static func _dica_escassez_celula(st: Dictionary) -> Dictionary:
	var impossiveis: Dictionary = _casas_impossiveis(st)
	if impossiveis.is_empty():
		return {}
	var por_cor: Dictionary = _candidatos_por_cor(st)
	var melhor: String = ""
	var melhor_chave: String = ""
	for casa in impossiveis.keys():
		var cor: int = int(st["cor_da_casa"][String(casa)])
		var chave: String = "%03d|%s" % [(por_cor[cor] as Array).size(), String(casa)]
		if melhor_chave == "" or chave < melhor_chave:
			melhor_chave = chave
			melhor = String(casa)
	if melhor == "":
		return {}
	var info: Dictionary = impossiveis[melhor]
	var contra: Dictionary = info.get("contradicao", {})
	var cor: int = int(st["cor_da_casa"][melhor])
	var porque: String = "Se o gato %s ficasse em %s, as regras elementares levariam a uma contradição: %s. Logo, %s não pode ter gato." % [_nome_cor(cor), _casa(melhor), _descricao_gargalo(contra), _casa(melhor)]
	return {"regra":"escassez","onde_olhar":"A região %s, casa %s." % [_nome_cor(cor), _casa(melhor)],
		"porque":porque,
		"jogada":"Marque ❌ em %s (%s)." % [_casa(melhor), _nome_cor(cor)],
		"xs":[melhor],"gatos":[],"destaque":[melhor],"dados":{"cor":cor,"subtipo":"celula"}}

# ----------------- seleção da próxima dica -----------------
static func _to_legacy(hint: Dictionary, st: Dictionary) -> Dictionary:
	var tipo: String = "place_cat" if not (hint.get("gatos", []) as Array).is_empty() else "mark_x"
	var cells: Array = []
	for k in (hint.get("gatos", []) as Array):
		var v: Vector2i = _p(String(k))
		cells.append(Vector2i(v.x, v.y))
	for k in (hint.get("xs", []) as Array):
		var v: Vector2i = _p(String(k))
		cells.append(Vector2i(v.x, v.y))
	var destaque: Array = []
	for k in (hint.get("destaque", []) as Array):
		var v: Vector2i = _p(String(k))
		destaque.append(Vector2i(v.x, v.y))
	var onde: String = String(hint.get("onde_olhar", ""))
	var porque: String = String(hint.get("porque", ""))
	var jogada: String = String(hint.get("jogada", ""))
	var message: String = "%s\n\n%s\n\n%s" % [onde, porque, jogada]
	var out: Dictionary = {
		"type": tipo,
		"cells": cells,
		"message": message,
		"rule": String(hint.get("regra", "")),
		"onde_olhar": onde,
		"porque": porque,
		"sua_jogada": jogada,
		"destaque": destaque,
		"xs": hint.get("xs", []),
		"gatos": hint.get("gatos", []),
	}
	# compat legado
	var regra: String = String(hint.get("regra", ""))
	if regra == "casa_unica":
		var g: Array = hint.get("gatos", [])
		if not g.is_empty():
			var v: Vector2i = _p(String(g[0]))
			out["cause_row"] = v.y
			out["cause_group"] = int(st["cor_da_casa"][String(g[0])])
	elif regra == "eliminacao_gato":
		out["cause_cat"] = cells[0] if not cells.is_empty() else Vector2i.ZERO
	return out

# ----------------- API principal -----------------
static func _next_hint(st: Dictionary) -> Dictionary:
	var contra: Dictionary = _contradicao(st)
	if not contra.is_empty():
		# conflito: sem jogada automática
		if String(contra.get("tipo","")) == "gatos_em_conflito":
			var casas: Array = contra.get("casas", [])
			return {"regra":"conflito","onde_olhar":"Os gatos %s e %s." % [_casa(String(casas[0])), _casa(String(casas[1]))],
				"porque":"Eles estão em conflito: %s. Cada linha, coluna e região só pode ter 1 gato, e gatos não podem se tocar nem na diagonal." % _juntar(contra.get("motivos", [])),
				"jogada":"Revise um desses dois gatos antes de continuar.","xs":[],"gatos":[],"destaque":casas,"dados":{"contradicao":contra}}
		return {"regra":"conflito","onde_olhar":"O tabuleiro como está marcado.","porque":"Do jeito que está, %s — algum gato ou X marcado está errado." % _descricao_gargalo(contra),"jogada":"Revise os gatos e os X marcados antes de continuar.","xs":[],"gatos":[],"destaque":[],"dados":{"contradicao":contra}}
	if (st["gatos"] as Array).size() == int(st["n"]):
		return {}
	var d: Dictionary = _dica_eliminacao(st)
	if not d.is_empty(): return d
	d = _dica_casa_unica(st)
	if not d.is_empty(): return d
	d = _dica_confinamento(st)
	if not d.is_empty(): return d
	d = _dica_douglas(st)
	if not d.is_empty(): return d
	d = _dica_escassez(st)
	if not d.is_empty(): return d
	d = _dica_ponto_contato(st)
	if not d.is_empty(): return d
	d = _dica_escassez_celula(st)
	if not d.is_empty(): return d
	return {}

static func resolver(st: Dictionary, max_dicas: int = 300) -> Dictionary:
	var estado: Dictionary = _aplicar(st, {"xs":[],"gatos":[]})
	var dicas: Array = []
	for _i in range(max_dicas):
		var d: Dictionary = _next_hint(estado)
		if d.is_empty() or String(d.get("regra","")) == "conflito":
			break
		dicas.append(d)
		estado = _aplicar(estado, {"xs": d.get("xs", []), "gatos": d.get("gatos", [])})
	return {"dicas": dicas, "estado": estado}


static func compute_hint(grid: Array, regions: Array, cats: Array) -> Dictionary:
	var st: Dictionary = _state(int(grid.size()), grid, regions, cats)
	var hint: Dictionary = _next_hint(st)
	if hint.is_empty():
		return {}
	return _to_legacy(hint, st)

static func compute_hint_with_label(grid: Array, regions: Array, cats: Array, _group_label: String) -> Dictionary:
	return compute_hint(grid, regions, cats)

static func _to_legacy(hint: Dictionary, st: Dictionary) -> Dictionary:
	var tipo: String = "place_cat" if not (hint.get("gatos", []) as Array).is_empty() else "mark_x"
	var cells: Array = []
	for k in (hint.get("gatos", []) as Array):
		var v: Vector2i = _p(String(k))
		cells.append(Vector2i(v.x, v.y))
	for k in (hint.get("xs", []) as Array):
		var v: Vector2i = _p(String(k))
		cells.append(Vector2i(v.x, v.y))
	var destaque: Array = []
	for k in (hint.get("destaque", []) as Array):
		var v: Vector2i = _p(String(k))
		destaque.append(Vector2i(v.x, v.y))
	var onde: String = String(hint.get("onde_olhar", ""))
	var porque: String = String(hint.get("porque", ""))
	var jogada: String = String(hint.get("sua_jogada", ""))
	var message: String = "%s\n\n%s\n\n%s" % [onde, porque, jogada]
	var out: Dictionary = {"type": tipo, "cells": cells, "message": message, "rule": String(hint.get("regra", "")), "onde_olhar": onde, "porque": porque, "sua_jogada": jogada, "destaque": destaque, "xs": hint.get("xs", []), "gatos": hint.get("gatos", [])}
	var regra: String = String(hint.get("regra", ""))
	if regra == "casa_unica":
		var g: Array = hint.get("gatos", [])
		if not g.is_empty():
			var v: Vector2i = _p(String(g[0]))
			out["cause_row"] = v.y
			out["cause_group"] = int(st["cor_da_casa"][String(g[0])])
	elif regra == "eliminacao_gato":
		out["cause_cat"] = cells[0] if not cells.is_empty() else Vector2i.ZERO
	var dados: Dictionary = hint.get("dados", {})
	if dados.has("cores"): out["cause_regions"] = dados["cores"]
	if dados.has("cor"): out["cause_group"] = int(dados["cor"])
	return out
