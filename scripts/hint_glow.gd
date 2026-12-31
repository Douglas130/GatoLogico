class_name HintGlow
extends Control
## Camada acima do fundo escurecido que faz as casas da dica brilharem
## com contorno pulsante, usando a posição real do tabuleiro.

var board: BoardView = null
var highlight_cells: Array = []
var context_cells: Array = []
var _time: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(true)

func set_hint(new_highlight: Array, new_context: Array) -> void:
	highlight_cells = new_highlight.duplicate()
	context_cells = new_context.duplicate()
	_time = 0.0
	queue_redraw()

func clear_hint() -> void:
	highlight_cells.clear()
	context_cells.clear()
	queue_redraw()

func _process(delta: float) -> void:
	if not visible or highlight_cells.is_empty():
		return
	_time += delta
	queue_redraw()

func _local_rect(row: int, col: int) -> Rect2:
	if board == null or not is_instance_valid(board):
		return Rect2()
	var canvas_rect: Rect2 = board.cell_rect_in_canvas(row, col)
	if canvas_rect.size.x <= 0.0:
		return Rect2()
	var inv: Transform2D = get_global_transform_with_canvas().affine_inverse()
	var p1: Vector2 = inv * canvas_rect.position
	var p2: Vector2 = inv * (canvas_rect.position + canvas_rect.size)
	return Rect2(p1, p2 - p1)

func _draw() -> void:
	if board == null or not is_instance_valid(board):
		return
	for cell_variant in context_cells:
		var cell: Vector2i = cell_variant
		var rect: Rect2 = _local_rect(cell.x, cell.y).grow(-3.0)
		if rect.size.x <= 0.0:
			continue
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.60, 0.88, 0.86, 0.16)
		sb.border_color = Color(1, 1, 1, 0.38)
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(10)
		sb.anti_aliasing = true
		draw_style_box(sb, rect)
	var pulse: float = 0.5 + 0.5 * sin(_time * 5.2)
	for cell_variant in highlight_cells:
		var cell: Vector2i = cell_variant
		var base: Rect2 = _local_rect(cell.x, cell.y)
		if base.size.x <= 0.0:
			continue
		# Halo externo suave.
		var halo := StyleBoxFlat.new()
		halo.bg_color = Color(1.0, 0.90, 0.50, 0.06 + 0.08 * pulse)
		halo.border_color = Color(1.0, 0.83, 0.38, 0.24 + 0.24 * pulse)
		halo.set_border_width_all(int(round(6.0 + 4.0 * pulse)))
		halo.set_corner_radius_all(14)
		halo.anti_aliasing = true
		draw_style_box(halo, base.grow(-1.0))
		# Contorno principal bem visível sobre o fundo escurecido.
		var ring := StyleBoxFlat.new()
		ring.bg_color = Color(1.0, 0.94, 0.66, 0.14 + 0.08 * pulse)
		ring.border_color = Color(1.0, 0.90, 0.52, 0.95)
		ring.set_border_width_all(4)
		ring.set_corner_radius_all(11)
		ring.anti_aliasing = true
		draw_style_box(ring, base.grow(-3.5))
		# Brilho interno discreto.
		var shine := StyleBoxFlat.new()
		shine.bg_color = Color(1, 1, 1, 0.05 + 0.07 * pulse)
		shine.set_corner_radius_all(8)
		draw_style_box(shine, base.grow(-7.0))
