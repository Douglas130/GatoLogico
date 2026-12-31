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

func _on_long(row: int, col: int) -> void:
	_events.append({"kind": "long", "row": row, "col": col})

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
	_tap_pos(board, center)

func _tap_pos(board: BoardView, pos: Vector2) -> void:
	board._pointer_down(pos)
	board._pointer_up(pos)

func _touch_event(pressed: bool, pos: Vector2) -> InputEventScreenTouch:
	var ev := InputEventScreenTouch.new()
	ev.pressed = pressed
	ev.position = pos
	return ev

func _mouse_event(pressed: bool, pos: Vector2) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = pos
	return ev

## Toque físico no Android: ScreenTouch + MouseButton emulado chegando juntos.
func _physical_tap(board: BoardView, pos: Vector2) -> void:
	board._gui_input(_touch_event(true, pos))
	board._gui_input(_mouse_event(true, pos))
	await process_frame
	board._gui_input(_touch_event(false, pos))
	board._gui_input(_mouse_event(false, pos))
	await process_frame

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
	board.long_pressed.connect(_on_long)
	board.drag_begin.connect(_on_drag_begin)
	board.drag_cells.connect(_on_drag_cells)
	board.drag_finished.connect(_on_drag_finished)
	await process_frame

	# 1) Toque simples: só vira X depois da janela de toque duplo.
	_events.clear()
	_tap_cell(board, 2, 3)
	await process_frame
	_check(_events.is_empty(), "toque simples não dispara antes da janela de toque duplo")
	await _wait(0.52)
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
	await _wait(0.52)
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
	await _wait(0.52)
	_check(_count("single") == 0, "desligar entrada cancela toque simples pendente")
	_check(not board.input_enabled and board.mouse_filter == Control.MOUSE_FILTER_IGNORE, "tabuleiro desligado ignora o mouse")
	board.set_input_enabled(true)
	await process_frame

	# 6) Toque duplo lento (fora da janela) vira dois X.
	_events.clear()
	_tap_cell(board, 2, 2)
	await _wait(0.52)
	_tap_cell(board, 2, 2)
	await _wait(0.55)
	_check(_count("single") == 2 and _count("double") == 0, "dois toques espaçados viram X, não gato")

	# 7) Intervalos humanos realistas dentro da janela de 450 ms.
	for interval in [0.15, 0.25, 0.35, 0.40]:
		_events.clear()
		var human_row: int = int(interval * 100.0) % 5
		_tap_cell(board, human_row, 4)
		await _wait(interval)
		_tap_cell(board, human_row, 4)
		await _wait(0.05)
		_check(_count("double") == 1 and _count("single") == 0, "duplo toque em %d ms vira gato" % int(interval * 1000.0))
		await _wait(0.50)

	# 8) Duplo toque levemente deslocado na borda entre duas casas vizinhas.
	_events.clear()
	var geo: Dictionary = board._board_geometry()
	var origin: Vector2 = geo["origin"]
	var cs: float = geo["cell"]
	var boundary_x: float = origin.x + 2.0 * cs
	var edge_y: float = origin.y + 2.5 * cs
	var pos_left := Vector2(boundary_x - 8.0, edge_y)
	var pos_right := Vector2(boundary_x + 8.0, edge_y)
	_tap_pos(board, pos_left)
	await _wait(0.18)
	_tap_pos(board, pos_right)
	await _wait(0.05)
	_check(_count("double") == 1, "duplo toque com leve deslocamento é aceito")
	if _count("double") == 1:
		var displaced: Dictionary = _events[0]
		_check(int(displaced["row"]) == 2 and int(displaced["col"]) == 2, "gato vai na casa do segundo toque")
	await _wait(0.50)

	# 9) Toque longo parado coloca gato sem gerar X.
	_events.clear()
	var long_pos: Vector2 = board.cell_center_local(1, 1)
	board._pointer_down(long_pos)
	await _wait(0.52)
	board._pointer_up(long_pos)
	await process_frame
	_check(_count("long") == 1 and _count("double") == 0 and _count("single") == 0, "segurar 450 ms emite toque longo para gato")
	await _wait(0.50)

	# 10) Toque físico Android: ScreenTouch e mouse emulado duplicados não duplicam ação.
	_events.clear()
	var android_pos: Vector2 = board.cell_center_local(4, 3)
	await _physical_tap(board, android_pos)
	await _wait(0.18)
	await _physical_tap(board, android_pos)
	await _wait(0.08)
	_check(_count("double") == 1 and _count("single") == 0, "eventos touch+mouse duplicados reconhecem um duplo toque")
	await _wait(0.50)

	board.queue_free()
	await process_frame
	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)
