extends SceneTree
## Teste da escada de medalhas com divisões I, II e III.

var _failures: int = 0

func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok  " + message)
	else:
		_failures += 1
		printerr("FALHA: " + message)

func _init() -> void:
	print("=== Teste Gato Lógico: medalhas e divisões ===")
	var ladder: Array = MedalRanks.build_ladder()
	_check(ladder.size() == 24, "escada tem 24 ranks (8 medalhas x 3 divisões)")
	_check(MedalRanks.current_rank(2) == -1 and MedalRanks.rank_label(2) == "", "abaixo de Bronze I não há rank")
	_check(MedalRanks.rank_label(3) == "Bronze I", "Bronze I no nível 3")
	_check(MedalRanks.rank_label(6) == "Bronze II", "Bronze II no nível 6")
	_check(MedalRanks.rank_label(9) == "Bronze III", "Bronze III no nível 9")
	_check(MedalRanks.rank_label(12) == "Prata I", "Prata I no nível 12")
	_check(MedalRanks.rank_label(30) == "Ouro I", "Ouro I no nível 30")
	_check(MedalRanks.rank_label(50) == "Ouro III", "Ouro III no nível 50")
	_check(MedalRanks.rank_label(145) == "Diamante III", "Diamante III no nível 145")
	_check(MedalRanks.rank_label(165) == "Elite I", "Elite I no nível 165")
	_check(MedalRanks.rank_label(310) == "Campeão III", "Campeão III no nível 310")
	_check(MedalRanks.rank_label(350) == "Mestre dos Gatos I", "Mestre dos Gatos I no nível 350")
	_check(MedalRanks.rank_label(450) == "Mestre dos Gatos III", "Mestre dos Gatos III no nível 450")
	_check(MedalRanks.is_unlocked(3) and not MedalRanks.is_unlocked(2), "desbloqueio do rank 3")
	var data: Dictionary = MedalRanks.data_for_count(6)
	_check(String(data["medal"]) == "Bronze" and String(data["division"]) == "II", "data_for_count Bronze II")
	_check(MedalRanks.rank_for_label("Ouro II") >= 0, "rank_for_label encontra Ouro II")
	_check(MedalRanks.rank_for_label("Inexistente") == -1, "rank_for_label inexistente")

	# Progressão monotônica: thresholds distintos e estritamente crescentes.
	var prev_t: int = -1
	var monotonic: bool = true
	for i in range(ladder.size()):
		var t: int = int(ladder[i]["threshold"])
		if t <= prev_t:
			monotonic = false
		prev_t = t
	_check(monotonic, "thresholds estritamente crescentes e distintos")

	# Cada divisão desbloqueia num nível próprio (mudança de rank no threshold).
	var distinct: bool = true
	for i in range(ladder.size()):
		var t: int = int(ladder[i]["threshold"])
		if i > 0 and MedalRanks.rank_label(t - 1) == MedalRanks.rank_label(t):
			distinct = false
	_check(distinct, "cada divisão desbloqueia em nível distinto")

	# Quanto falta para a próxima divisão.
	var info: Dictionary = MedalRanks.progress_for_count(8)
	_check(String(info["current"]) == "Bronze II" and String(info["next"]) == "Bronze III" and int(info["remaining"]) == 1, "quanto falta: 8 concluídos -> falta 1 para Bronze III")
	var info2: Dictionary = MedalRanks.progress_for_count(450)
	_check(String(info2["current"]) == "Mestre dos Gatos III" and String(info2["next"]) == "" and int(info2["remaining"]) == 0, "no topo não falta próxima divisão")

	var d0: Dictionary = SaveManager.default_data()
	_check(d0["medal"] is Dictionary and String(d0["medal"]["medal"]) == "" and String(d0["medal"]["division"]) == "", "sem níveis concluídos a medalha está vazia")
	var derived: Dictionary = MedalRanks.data_for_count(6)
	_check(String(derived["medal"]) == "Bronze" and String(derived["division"]) == "II", "medal derivada Bronze II (6 níveis)")

	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)
