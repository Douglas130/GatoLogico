extends SceneTree
## Teste headless das contas por faixa, do banco oficial JSON de 300 perguntas,
## da combinação entre nivelamento adaptativo e escalada por uso, e da
## persistência do nível.

var _failures: int = 0

func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok  " + message)
	else:
		_failures += 1
		printerr("FALHA: " + message)

func _init() -> void:
	print("=== Teste Gato Lógico: contas, banco oficial e nivelamento ===")
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261230

	# 1) Contas: correção e faixas bem separadas.
	for band in range(3):
		var ok_math := true
		var div_exact := true
		var ranges_ok := true
		var op_seen := {}
		for i in range(400):
			var c: Dictionary = MathChallenge.generate(band, rng)
			op_seen[String(c["operation"])] = true
			var left: int = int(c["left"])
			var right: int = int(c["right"])
			var answer: int = int(c["answer"])
			var expected: int = 0
			match String(c["operation"]):
				"add": expected = left + right
				"sub": expected = left - right
				"mul": expected = left * right
				"div":
					if right == 0 or left % right != 0:
						div_exact = false
					expected = left / right if right != 0 else 0
			if answer != expected or int(c["band"]) != band:
				ok_math = false
			match band:
				0:
					match String(c["operation"]):
						"add": ranges_ok = ranges_ok and left >= 1 and left <= 10 and right >= 1 and right <= 10 and answer >= 2 and answer <= 20
						"sub": ranges_ok = ranges_ok and left >= 5 and left <= 18 and right >= 1 and right <= 4 and answer >= 0
						"mul": ranges_ok = ranges_ok and left >= 1 and left <= 5 and right >= 1 and right <= 5
						"div": ranges_ok = ranges_ok and left >= 2 and left <= 25 and right >= 2 and right <= 5 and answer >= 1 and answer <= 5
				1:
					match String(c["operation"]):
						"add": ranges_ok = ranges_ok and left >= 10 and left <= 49 and right >= 10 and right <= 49
						"sub": ranges_ok = ranges_ok and left >= 20 and left <= 99 and right >= 5 and right <= 19 and answer >= 0
						"mul": ranges_ok = ranges_ok and left >= 11 and left <= 25 and right >= 2 and right <= 9
						"div": ranges_ok = ranges_ok and right >= 3 and right <= 12 and answer >= 3 and answer <= 12
				2:
					match String(c["operation"]):
						"add": ranges_ok = ranges_ok and left >= 125 and left <= 899 and right >= 125 and right <= 899
						"sub": ranges_ok = ranges_ok and left >= 20 and left <= 600 and right >= 100 and right <= 700
						"mul": ranges_ok = ranges_ok and left >= 11 and left <= 29 and right >= 11 and right <= 29
						"div": ranges_ok = ranges_ok and right >= 11 and right <= 25 and answer >= 12 and answer <= 35
			if String(c["text"]).find("?") < 0 or not String(c["prompt"]).contains("="):
				ok_math = false
		_check(ok_math, "faixa %s: 400 contas com resposta e operação corretas" % MathChallenge.band_name(band))
		_check(div_exact, "faixa %s: divisão sempre exata" % MathChallenge.band_name(band))
		_check(ranges_ok, "faixa %s: números dentro da faixa esperada" % MathChallenge.band_name(band))
		_check(op_seen.size() == 4, "faixa %s: as quatro operações aparecem" % MathChallenge.band_name(band))
	var neg_easy_medium := false
	for i in range(400):
		for band in [0, 1]:
			var c2: Dictionary = MathChallenge.generate(band, rng)
			if String(c2["operation"]) == "sub" and int(c2["answer"]) < 0:
				neg_easy_medium = true
	_check(not neg_easy_medium, "subtração negativa não aparece em Fácil/Médio")

	# Exemplos reais de cada faixa para o relatório.
	print("  Exemplos de contas:")
	for band in range(3):
		var examples: Array = []
		for i in range(4):
			var ex: Dictionary = MathChallenge.generate(band, rng)
			examples.append(String(ex["prompt"]).replace(" = ?", " = %d" % int(ex["answer"])))
		print("    %s: %s" % [MathChallenge.band_name(band), " | ".join(examples)])

	# 2) Estágios de uso e pisos/tetos do nivelamento.
	_check(MathChallenge.usage_stage(0, 0) == 1 and MathChallenge.usage_stage(2, 0) == 1, "estágio 1: até 2 pontos")
	_check(MathChallenge.usage_stage(1, 2) == 2 and MathChallenge.usage_stage(6, 0) == 2, "estágio 2: 3 a 6 pontos")
	_check(MathChallenge.usage_stage(7, 0) == 3 and MathChallenge.usage_stage(11, 0) == 3, "estágio 3: 7 a 11 pontos")
	_check(MathChallenge.usage_stage(12, 0) == 4 and MathChallenge.usage_stage(17, 0) == 4, "estágio 4: 12 a 17 pontos")
	_check(MathChallenge.usage_stage(18, 0) == 5 and MathChallenge.usage_stage(10, 9) == 5, "estágio 5: 18 pontos ou mais")
	var easy_cap_ok := true
	for total in [0, 5, 20, 99]:
		for session in [0, 10, 50]:
			if MathChallenge.combine_band(0, total, session) > 1:
				easy_cap_ok = false
	_check(easy_cap_ok, "jogador com dificuldade (Fácil) nunca recebe pergunta Avançada")
	_check(MathChallenge.combine_band(0, 0, 0) == 0 and MathChallenge.combine_band(0, 20, 0) == 1, "Fácil começa no Fácil e sobe no máximo até Médio")
	var adv_floor_ok := true
	for total in [0, 1, 5, 20]:
		for session in [0, 3, 9]:
			if MathChallenge.combine_band(2, total, session) < 1:
				adv_floor_ok = false
	_check(adv_floor_ok, "jogador bom (Avançado) nunca recebe pergunta Fácil")
	_check(MathChallenge.combine_band(2, 0, 0) == 1 and MathChallenge.combine_band(2, 20, 0) == 2, "Avançado fica no Médio sem uso e vai ao Avançado com uso")
	_check(MathChallenge.combine_band(1, 0, 0) == 0, "Médio começa no Fácil com pouco uso")
	_check(MathChallenge.combine_band(1, 3, 0) == 1, "Médio no Médio com uso intermediário")
	_check(MathChallenge.combine_band(1, 12, 0) == 2, "Médio chega ao Avançado com uso alto")

	# 3) Banco oficial JSON: 300, 5 unidades × 60, 20/20/20.
	var report: Dictionary = QuestionBank.validate()
	print("  Banco oficial: total=%d | faixas=%s" % [int(report["total"]), str(report["band_counts"])])
	for unit in QuestionBank.UNITS:
		var parts: Array = []
		for band in range(3):
			parts.append("%s=%d" % [QuestionBank.BAND_TO_DIFFICULTY[band], QuestionBank.count_for_unit_band(unit, band)])
		print("    %s: total=%d (%s)" % [unit, QuestionBank.count_for_unit(unit), ", ".join(parts)])
	_check(bool(report["ok"]), "banco oficial válido: 300 perguntas, contagens, alternativas e gabarito")
	if not bool(report["ok"]):
		for err in report["errors"]:
			printerr("    " + String(err))
	_check(int(report["total"]) == 300, "banco oficial carrega 300 perguntas do JSON")
	_check(QuestionBank.count_for_band(0) == 100 and QuestionBank.count_for_band(1) == 100 and QuestionBank.count_for_band(2) == 100, "100 perguntas por dificuldade no total")
	for unit in QuestionBank.UNITS:
		_check(QuestionBank.count_for_unit(unit) == 60, "unidade %s tem 60 perguntas" % unit)
		for band in range(3):
			_check(QuestionBank.count_for_unit_band(unit, band) == 20, "%s/%s tem 20" % [unit, QuestionBank.BAND_TO_DIFFICULTY[band]])

	# pick respeita faixa, evita repetir e varia unidade.
	var pick_band_ok := true
	var units_seen: Dictionary = {}
	var recent: Array = []
	for i in range(60):
		var picked: Dictionary = QuestionBank.pick(1, recent, rng)
		if int(picked.get("band", -1)) != 1:
			pick_band_ok = false
		units_seen[String(picked.get("unit", ""))] = true
		recent.append(String(picked.get("id", "")))
		if recent.size() > 12:
			recent.pop_front()
	_check(pick_band_ok, "pick devolve sempre pergunta da faixa pedida")
	_check(units_seen.size() >= 3, "pick varia unidades temáticas (viu %d)" % units_seen.size())
	var easy: Dictionary = QuestionBank.pick(0, [], rng)
	var medium: Dictionary = QuestionBank.pick(1, [], rng)
	var advanced: Dictionary = QuestionBank.pick(2, [], rng)
	_check(int(easy["band"]) == 0 and int(medium["band"]) == 1 and int(advanced["band"]) == 2, "uma pergunta de cada dificuldade pode ser servida")
	_check(String(easy.get("explanation", "")) != "" and String(medium.get("explanation", "")) != "" and String(advanced.get("explanation", "")) != "", "perguntas trazem explicação")

	# 4) Persistência do nivelamento.
	SaveManager.delete_save()
	var good: Dictionary = SaveManager.default_data()
	for i in range(4):
		SaveManager.record_challenge_result(good, true, 1800)
	_check(int(good["player_level"]) == 2, "jogador bom sobe para Avançado com acertos rápidos")
	_check(SaveManager.save_data(good), "perfil do jogador bom salvo")
	var reloaded: Dictionary = SaveManager.load_data()
	_check(int(reloaded.get("player_level", -1)) == 2, "nível adaptativo persiste ao reabrir")
	_check((reloaded.get("recent_results", []) as Array).size() == 4, "janela de resultados persiste")
	var weak: Dictionary = SaveManager.default_data()
	for i in range(3):
		SaveManager.record_challenge_result(weak, false, 5000)
	_check(int(weak["player_level"]) == 0, "jogador com dificuldade fica no Fácil")
	SaveManager.delete_save()

	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)
