class_name MedalRanks
extends RefCounted
## Escada de medalhas com divisões I, II e III, derivada dos níveis concluídos.
## Cada entrada tem o nome da medalha, a divisão e o número de níveis
## concluídos necessário para desbloquear o rank.

const LADDER: Array = [
	{"medal": "Bronze", "division": "I", "threshold": 3},
	{"medal": "Bronze", "division": "II", "threshold": 6},
	{"medal": "Bronze", "division": "III", "threshold": 9},
	{"medal": "Prata", "division": "I", "threshold": 12},
	{"medal": "Prata", "division": "II", "threshold": 18},
	{"medal": "Prata", "division": "III", "threshold": 24},
	{"medal": "Ouro", "division": "I", "threshold": 30},
	{"medal": "Ouro", "division": "II", "threshold": 40},
	{"medal": "Ouro", "division": "III", "threshold": 50},
	{"medal": "Platina", "division": "I", "threshold": 60},
	{"medal": "Platina", "division": "II", "threshold": 75},
	{"medal": "Platina", "division": "III", "threshold": 90},
	{"medal": "Diamante", "division": "I", "threshold": 105},
	{"medal": "Diamante", "division": "II", "threshold": 125},
	{"medal": "Diamante", "division": "III", "threshold": 145},
	{"medal": "Elite", "division": "I", "threshold": 165},
	{"medal": "Elite", "division": "II", "threshold": 190},
	{"medal": "Elite", "division": "III", "threshold": 215},
	{"medal": "Campeão", "division": "I", "threshold": 240},
	{"medal": "Campeão", "division": "II", "threshold": 275},
	{"medal": "Campeão", "division": "III", "threshold": 310},
	{"medal": "Mestre dos Gatos", "division": "I", "threshold": 350},
	{"medal": "Mestre dos Gatos", "division": "II", "threshold": 400},
	{"medal": "Mestre dos Gatos", "division": "III", "threshold": 450},
]

## Índice (0-based) do rank alcançado com `count` níveis concluídos; -1 se nenhum.
static func current_rank(count: int) -> int:
	if count < int(LADDER[0]["threshold"]):
		return -1
	var rank: int = -1
	for i in range(LADDER.size()):
		if count >= int(LADDER[i]["threshold"]):
			rank = i
	return rank

## Nome completo do rank atual, ex. "Ouro II"; "" se nenhum.
static func rank_label(count: int) -> String:
	var rank: int = current_rank(count)
	if rank < 0:
		return ""
	return "%s %s" % [String(LADDER[rank]["medal"]), String(LADDER[rank]["division"])]

## true se `count` níveis concluídos desbloqueiam ao menos um rank.
static func is_unlocked(count: int) -> bool:
	return current_rank(count) >= 0

## Dados da medalha atual: {"medal": String, "division": String}.
static func data_for_count(count: int) -> Dictionary:
	var label: String = rank_label(count)
	if label == "":
		return {"medal": "", "division": ""}
	var rank: int = current_rank(count)
	return {"medal": String(LADDER[rank]["medal"]), "division": String(LADDER[rank]["division"])}

## Índice do rank cujo nome é `label` (ex. "Ouro II"); -1 se não achar.
static func rank_for_label(label: String) -> int:
	for i in range(LADDER.size()):
		var candidate: String = "%s %s" % [String(LADDER[i]["medal"]), String(LADDER[i]["division"])]
		if candidate == label:
			return i
	return -1

## Progresso para a próxima divisão: current, next, remaining (níveis que faltam).
static func progress_for_count(count: int) -> Dictionary:
	var cur_label: String = rank_label(count)
	var next_label: String = ""
	var remaining: int = 0
	for entry in LADDER:
		var t: int = int(entry["threshold"])
		if count < t:
			next_label = "%s %s" % [String(entry["medal"]), String(entry["division"])]
			remaining = t - count
			break
	return {"current": cur_label, "next": next_label, "remaining": remaining}

## A escada completa como Array de dicionários.
static func build_ladder() -> Array:
	var out: Array = []
	for entry in LADDER:
		out.append({
			"medal": String(entry["medal"]),
			"division": String(entry["division"]),
			"threshold": int(entry["threshold"]),
		})
	return out
