extends SceneTree
## Teste headless: gera 20 tabuleiros de cada tamanho (5 a 8) e confirma
## solução única, validade da solução, N regiões contíguas e conectividade.

func _init() -> void:
	var sizes: Array = [5, 6, 7, 8]
	var per_size: int = 20
	var all_ok: bool = true
	var total_generated: int = 0
	print("=== Teste Gato Lógico: solução única ===")
	for size_variant in sizes:
		var size: int = int(size_variant)
		var ok_count: int = 0
		var total_attempts: int = 0
		var max_attempts: int = 0
		var max_ms: int = 0
		var t_start: int = Time.get_ticks_msec()
		for i in range(per_size):
			var seed_value: int = size * 100003 + i * 7919 + 17
			var t0: int = Time.get_ticks_msec()
			var board: Dictionary = PuzzleGenerator.generate(size, seed_value, 4000)
			var elapsed: int = Time.get_ticks_msec() - t0
			max_ms = maxi(max_ms, elapsed)
			if board.is_empty():
				printerr("FALHA: size=%d seed=%d não gerou" % [size, seed_value])
				continue
			var attempts: int = int(board.get("attempts", 0))
			total_attempts += attempts
			max_attempts = maxi(max_attempts, attempts)
			var regions: Array = board["regions"]
			var solution: Array = board["solution"]
			var count: int = PuzzleSolver.count_solutions(size, regions, 3)
			var valid: bool = PuzzleSolver.is_valid_solution(size, regions, solution)
			var connected: bool = PuzzleGenerator.regions_connected(size, regions)
			var region_ids: Dictionary = {}
			for r in range(size):
				for c in range(size):
					region_ids[int(regions[r][c])] = true
			var n_regions: int = region_ids.size()
			if count == 1 and valid and connected and n_regions == size:
				ok_count += 1
			else:
				printerr("FALHA: size=%d seed=%d soluções=%d valid=%s conectado=%s regiões=%d" % [
					size, seed_value, count, valid, connected, n_regions
				])
		total_generated += ok_count
		var total_time: int = Time.get_ticks_msec() - t_start
		print("Tamanho %dx%d: %d/%d com solução única | tentativas média=%.1f máx=%d | geração total=%d ms (máx %d ms)" % [
			size, size, ok_count, per_size,
			float(total_attempts) / maxf(1.0, float(ok_count)),
			max_attempts, total_time, max_ms,
		])
		if ok_count != per_size:
			all_ok = false
	print("Total de tabuleiros válidos: %d/%d" % [total_generated, sizes.size() * per_size])
	print("RESULTADO: %s" % ("TODOS OK" if all_ok else "HOUVE FALHAS"))
	quit(0 if all_ok else 1)
