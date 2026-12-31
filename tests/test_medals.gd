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
	_check(MedalRanks.rank_label(24) == "Prata III", "Prata III no nível 24")
	_check(MedalRanks.rank_label(30) == "Ouro I", "Ouro I no nível 30")
	_check(MedalRanks.rank_label(60) == "Ouro III", "Ouro III no nível 60")
	_check(MedalRanks.rank_label(105) == "Platina III", "Platina III no nível 105")
	_check(MedalRanks.rank_label(135) == "Diamante II", "Diamante II no nível 135")
	_check(MedalRanks.rank_label(150) == "Mestre dos Gatos III", "Mestre dos Gatos III no nível 150")
	_check(MedalRanks.is_unlocked(3) and not MedalRanks.is_unlocked(2), "desbloqueio do rank 3")
	var data: Dictionary = MedalRanks.data_for_count(6)
	_check(String(data["medal"]) == "Bronze" and String(data["division"]) == "II", "data_for_count Bronze II")
	_check(MedalRanks.rank_for_label("Ouro II") >= 0, "rank_for_label encontra Ouro II")
	_check(MedalRanks.rank_for_label("Inexistente") == -1, "rank_for_label inexistente")
	var d0: Dictionary = SaveManager.default_data()
	_check(d0["medal"] is Dictionary and String(d0["medal"]["medal"]) == "" and String(d0["medal"]["division"]) == "", "sem níveis concluídos a medalha está vazia")
	var derived: Dictionary = MedalRanks.data_for_count(6)
	_check(String(derived["medal"]) == "Bronze" and String(derived["division"]) == "II", "medal derivada Bronze II (6 níveis)")
	var derived9: Dictionary = MedalRanks.data_for_count(9)
	_check(String(derived9["medal"]) == "Bronze" and String(derived9["division"]) == "III", "medal derivada Bronze III (9 níveis)")

	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)
