extends SceneTree
## Teste de gestos do tabuleiro por simulação direta dos eventos de ponteiro:
## toque simples (X), toque duplo (gato), arrasto (X em sequência) e janela
## de toque duplo. Não precisa de display gráfico.

var _failures: int = 0
var _events: Array = []

func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok  " + message)
	else:
		_failures += 1
		printerr("FALHA: " + message)

func _initialize() -> void:
	_run.call_deferred()

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout

func _on_single(row: int, col: int) -> void:
	_events.append({"kind": "single", "row": row, "col": col})

func _on_double(row: int, col: int) -> void:
	_events.append({"kind": "double", "row": row, "col": col})

func _on_drag_begin(row: int, col: int) -> void:
	_events.append({"kind": "drag_begin", "row": row, "col": col})

func _on_drag_cells(cells: Array) -> void:
	_events.append({"kind": "drag_cells", "cells": cells.duplicate()})

func _on_drag_finished() -> void:
	_events.append({"kind": "drag_finished"})

func _count(kind: String) -> int:
	var total := 0
	for ev in _events:
		if String((ev as Dictionary)["kind"]) == kind:
			total += 1
	return total

func _tap_cell(board: BoardView, row: int, col: int) -> void:
	var center: Vector2 = board.cell_center_local(row, col)
	board._pointer_down(center)
	board._pointer_up(center)

func _run() -> void:
	print("=== Teste Gato Lógico: gestos do tabuleiro ===")
	var regions: Array = [
		[0, 0, 1, 1, 1],
		[0, 0, 1, 1, 1],
		[0, 2, 2, 2, 1],
		[0, 2, 2, 2, 3],
		[0, 2, 3, 3, 3],
	]
	var board := BoardView.new()
	root.add_child(board)
	board.position = Vector2.ZERO
	board.size = Vector2(420, 420)
	await process_frame
	board.setup_board(5, regions)
	board.single_tapped.connect(_on_single)
	board.double_tapped.connect(_on_double)
	board.drag_begin.connect(_on_drag_begin)
	board.drag_cells.connect(_on_drag_cells)
	board.drag_finished.connect(_on_drag_finished)
	await process_frame

	# 1) Toque simples: só vira X depois da janela de toque duplo.
	_events.clear()
	_tap_cell(board, 2, 3)
	await process_frame
	_check(_events.is_empty(), "toque simples não dispara antes da janela de toque duplo")
	await _wait(0.34)
	_check(_count("single") == 1 and _count("double") == 0, "toque simples vira X depois da janela")
	if _count("single") == 1:
		var ev: Dictionary = _events[0]
		_check(int(ev["row"]) == 2 and int(ev["col"]) == 3, "toque simples aponta a casa certa")

	# 2) Toque duplo dentro da janela: vira gato, sem X.
	_events.clear()
	_tap_cell(board, 1, 4)
	await process_frame
	_tap_cell(board, 1, 4)
	await process_frame
	_check(_count("double") == 1 and _count("single") == 0, "toque duplo emite gato imediatamente, sem X")
	if _count("double") == 1:
		var ev2: Dictionary = _events[0]
		_check(int(ev2["row"]) == 1 and int(ev2["col"]) == 4, "toque duplo aponta a casa certa")
	await _wait(0.34)
	_check(_count("single") == 0, "toque duplo não deixa X atrasado para trás")

	# 3) Toques rápidos em casas diferentes: cada um vira X.
	_events.clear()
	_tap_cell(board, 0, 0)
	await process_frame
	_tap_cell(board, 0, 1)
	await process_frame
	var single_immediate := _count("single")
	_tap_cell(board, 0, 2)
	await _wait(0.34)
	_check(single_immediate == 1, "tocar em outra casa resolve o X pendente na hora")
	_check(_count("single") == 3 and _count("double") == 0, "três toques em casas diferentes geram três X")

	# 4) Arrasto: dispara pintura a partir do limiar e interpola casas.
	_events.clear()
	var start: Vector2 = board.cell_center_local(3, 0)
	var mid: Vector2 = board.cell_center_local(3, 2)
	var end: Vector2 = board.cell_center_local(4, 4)
	board._pointer_down(start)
	board._pointer_move(start + Vector2(2, 0))
	await process_frame
	_check(_count("drag_begin") == 0, "micro-movimento abaixo do limiar não inicia arrasto")
	board._pointer_move(mid)
	await process_frame
	_check(_count("drag_begin") == 1, "arrasto começa ao passar do limiar")
	var first_move: Dictionary = {}
	for ev in _events:
		if String((ev as Dictionary)["kind"]) == "drag_cells":
			first_move = ev
			break
	_check(not first_move.is_empty(), "arrasto emite casas ao se mover")
	if not first_move.is_empty():
		var cells1: Array = first_move["cells"]
		_check(cells1.has(Vector2i(3, 1)) and cells1.has(Vector2i(3, 2)), "arrasto interpola as casas do caminho")
	board._pointer_move(end)
	await process_frame
	var all_drag_cells: Array = []
	for ev in _events:
		if String((ev as Dictionary)["kind"]) == "drag_cells":
			all_drag_cells.append_array((ev as Dictionary)["cells"])
	_check(all_drag_cells.has(Vector2i(4, 3)) and all_drag_cells.has(Vector2i(4, 4)), "arrasto continua a pintar até o dedo levantar")
	board._pointer_up(end)
	await process_frame
	_check(_count("drag_finished") == 1, "soltar o dedo encerra o arrasto")
	await _wait(0.34)
	_check(_count("single") == 0 and _count("double") == 0, "arrasto não gera toque simples nem duplo")

	# 5) Desligar a entrada cancela toque pendente e ignora novos gestos.
	_events.clear()
	_tap_cell(board, 4, 0)
	await process_frame
	board.set_input_enabled(false)
	await _wait(0.34)
	_check(_count("single") == 0, "desligar entrada cancela toque simples pendente")
	_check(not board.input_enabled and board.mouse_filter == Control.MOUSE_FILTER_IGNORE, "tabuleiro desligado ignora o mouse")
	board.set_input_enabled(true)
	await process_frame

	# 6) Toque duplo lento (fora da janela) vira dois X.
	_events.clear()
	_tap_cell(board, 2, 2)
	await _wait(0.32)
	_tap_cell(board, 2, 2)
	await _wait(0.34)
	_check(_count("single") == 2 and _count("double") == 0, "dois toques espaçados viram X, não gato")

	board.queue_free()
	await process_frame
	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)
