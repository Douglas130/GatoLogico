class_name LevelSelection
extends RefCounted
## Lista de níveis desbloqueados (até o nível atual) e consulta do semente
## de um nível concluído, permitindo rejogar o mesmo tabuleiro.

## Retorna a lista de níveis 1..current_level com estado de conclusão.
static func build_list(profile: Dictionary) -> Array:
	var current: int = maxi(1, int(profile.get("current_level", 1)))
	var completed: int = maxi(0, int(profile.get("completed_levels", 0)))
	var list: Array = []
	for lvl in range(1, current + 1):
		list.append({
			"level": lvl,
			"size": GameLogic.size_for_level(lvl),
			"completed": lvl <= completed,
			"current": lvl == current,
		})
	return list

## Semente armazenada para um nível (0 se não houver).
static func find_seed(profile: Dictionary, level: int) -> int:
	var seeds: Variant = profile.get("level_seeds", {})
	if typeof(seeds) != TYPE_DICTIONARY or not seeds.has(str(level)):
		return 0
	return int(seeds[str(level)])
