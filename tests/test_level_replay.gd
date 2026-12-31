extends SceneTree
## Teste da seleção de níveis, sementres e replay determinístico.

var _failures: int = 0

func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok  " + message)
	else:
		_failures += 1
		printerr("FALHA: " + message)

func _grids_equal(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for r in range(a.size()):
		if a[r].size() != b[r].size():
			return false
		for c in range(a[r].size()):
			if int(a[r][c]) != int(b[r][c]):
				return false
	return true

func _init() -> void:
	print("=== Teste Gato Lógico: seleção de níveis e sementres ===")
	# 1) create_for_level define seed.
	var g0: GameLogic = GameLogic.create_for_level(1)
	_check(g0 != null and g0.seed > 0, "create_for_level define seed")

	# 2) create_for_level_with_seed recria o mesmo tabuleiro com a mesma seed.
	if g0 != null:
		var g1: GameLogic = GameLogic.create_for_level_with_seed(1, g0.seed)
		_check(g1 != null and g1.seed == g0.seed, "replay com a mesma seed usa a mesma seed")
		if g1 != null:
			_check(_grids_equal(g1.regions, g0.regions), "replay reproduz as mesmas regiões")
			_check(g1.solution == g0.solution, "replay reproduz a mesma solução")

	# 3) seed_for_level retorna a seed primária.
	_check(GameLogic.seed_for_level(1) == 1 * 1000003 + 424242, "seed_for_level retorna a seed primária")

	# 4) find_seed sem semente.
	var profile: Dictionary = SaveManager.default_data()
	profile["current_level"] = 3
	profile["completed_levels"] = 2
	_check(LevelSelection.find_seed(profile, 2) == 0, "nível sem semente retorna 0")
	var list: Array = LevelSelection.build_list(profile)
	_check(list.size() == 3, "build_list lista 3 níveis")
	if list.size() == 3:
		_check(int(list[0]["level"]) == 1 and bool(list[0]["completed"]) and not bool(list[0]["current"]), "nível 1 concluído")
		_check(not bool(list[2]["completed"]) and bool(list[2]["current"]), "nível 3 atual e não concluído")

	# 5) Salvar a semente de um nível concluído.
	if g0 != null:
		profile["level_seeds"] = {"1": g0.seed}
		_check(LevelSelection.find_seed(profile, 1) == g0.seed, "find_seed encontra a semente salva")
		var g2: GameLogic = GameLogic.create_for_level_with_seed(1, g0.seed)
		_check(g2 != null and _grids_equal(g2.regions, g0.regions), "replay com semente salva reproduz o tabuleiro")

	# 6) Sanitização das sementes.
	var sanitized: Dictionary = SaveManager._sanitize_level_seeds({"1": 111, "x": "abc", 2: 222, "3": 0, "bad": "texto"})
	_check(sanitized.size() == 2 and sanitized.has("1") and sanitized.has("2") and int(sanitized["1"]) == 111 and int(sanitized["2"]) == 222, "sanitização aceita entradas válidas e ignora inválidas")
	var sanitized2: Dictionary = SaveManager._sanitize_level_seeds(null)
	_check(sanitized2.is_empty(), "sanitização nula vazia")
	var sanitized3: Dictionary = SaveManager._sanitize_level_seeds([{"level": 1, "seed": 55}, {"level": 0, "seed": 1}])
	_check(sanitized3.size() == 1 and int(sanitized3["1"]) == 55, "sanitização de lista de entradas")

	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)
