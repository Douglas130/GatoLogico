class_name BoardView
extends Control
## Tabuleiro visual e interativo do Gato Lógico.
## Desenha regiões, coordenadas, gatos, X, erros e destaque de dica.

signal cell_tapped(row: int, col: int)

enum CellState { EMPTY, CAT, MARK, ERROR }

var board_n: int = 5
var regions: Array = []
var cells: Array = []
var palette: Array = []
var highlight_cell: Vector2i = Vector2i(-1, -1)
var input_enabled: bool = true
var _last_tap_ms: int = -1000

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(260, 260)
	focus_mode = Control.FOCUS_NONE
	palette = PuzzleGenerator.region_palette()
	resized.connect(queue_redraw)
	queue_redraw()

func setup_board(new_n: int, new_regions: Array, states_data: Array = []) -> void:
	board_n = new_n
	palette = PuzzleGenerator.region_palette()
	regions = []
	for r in range(board_n):
		var row: Array = []
		row.resize(board_n)
		for c in range(board_n):
			row[c] = int(new_regions[r][c])
		regions.append(row)
	cells = []
	for r in range(board_n):
		var st: Array = []
		st.resize(board_n)
		for c in range(board_n):
			var v: int = int(states_data[r][c]) if states_data.size() == board_n and (states_data[r] as Array).size() == board_n else CellState.EMPTY
			st[c] = v
		cells.append(st)
	highlight_cell = Vector2i(-1, -1)
	input_enabled = true
	queue_redraw()

func set_cell_state(row: int, col: int, state: int) -> void:
	if row < 0 or row >= board_n or col < 0 or col >= board_n:
		return
	cells[row][col] = state
	queue_redraw()

func get_cell_state(row: int, col: int) -> int:
	if row < 0 or row >= board_n or col < 0 or col >= board_n:
		return CellState.EMPTY
	return int(cells[row][col])

func set_highlight(cell: Vector2i) -> void:
	highlight_cell = cell
	queue_redraw()

func set_input_enabled(enabled: bool) -> void:
	input_enabled = enabled
	mouse_filter = Control.MOUSE_FILTER_STOP if enabled else Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func _board_geometry() -> Dictionary:
	var w: float = size.x
	var h: float = size.y
	var side_avail: float = minf(w, h)
	var margin: float = clampf(side_avail * 0.065, 22.0, 34.0)
	var side: float = maxf(1.0, side_avail - margin * 2.0)
	var origin := Vector2((w - side) * 0.5, (h - side) * 0.5)
	return {"origin": origin, "side": side, "cell": side / float(board_n), "margin": margin}

func _draw() -> void:
	if board_n <= 0 or regions.size() != board_n:
		return
	var geo: Dictionary = _board_geometry()
	var origin: Vector2 = geo["origin"]
	var side: float = geo["side"]
	var cs: float = geo["cell"]
	var board_rect := Rect2(origin, Vector2(side, side))
	# Moldura/sombra do tabuleiro
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#FFFDF8")
	frame.corner_radius_top_left = 20
	frame.corner_radius_top_right = 20
	frame.corner_radius_bottom_left = 20
	frame.corner_radius_bottom_right = 20
	frame.shadow_color = Color(0.24, 0.20, 0.16, 0.20)
	frame.shadow_size = 9
	frame.shadow_offset = Vector2(0, 4)
	draw_style_box(frame, board_rect.grow(6.0))
	# Células
	for r in range(board_n):
		for c in range(board_n):
			var reg: int = int(regions[r][c])
			var col: Color = palette[reg % palette.size()]
			var state: int = int(cells[r][c])
			if state == CellState.CAT:
				col = col.lerp(Color.WHITE, 0.10)
			elif state == CellState.ERROR:
				col = col.lerp(Color("#D9534F"), 0.42)
			var rect := Rect2(origin + Vector2(c * cs, r * cs), Vector2(cs + 0.5, cs + 0.5))
			draw_rect(rect, col, true)
	# Linhas de grade e fronteiras entre regiões
	var boundary_col := Color("#FFFDF8")
	var grid_col := Color(1, 1, 1, 0.24)
	for r in range(board_n):
		for c in range(board_n):
			var reg: int = int(regions[r][c])
			var x: float = origin.x + c * cs
			var y: float = origin.y + r * cs
			if c < board_n - 1:
				var right_reg: int = int(regions[r][c + 1])
				if right_reg != reg:
					draw_line(Vector2(x + cs, y), Vector2(x + cs, y + cs), boundary_col, maxf(2.4, cs * 0.055), true)
				else:
					draw_line(Vector2(x + cs, y), Vector2(x + cs, y + cs), grid_col, 1.0, true)
			if r < board_n - 1:
				var down_reg: int = int(regions[r + 1][c])
				if down_reg != reg:
					draw_line(Vector2(x, y + cs), Vector2(x + cs, y + cs), boundary_col, maxf(2.4, cs * 0.055), true)
				else:
					draw_line(Vector2(x, y + cs), Vector2(x + cs, y + cs), grid_col, 1.0, true)
	# Borda externa
	draw_rect(board_rect, boundary_col, false, maxf(3.0, cs * 0.065))
	# Conteúdo das células
	for r in range(board_n):
		for c in range(board_n):
			var state: int = int(cells[r][c])
			var center: Vector2 = origin + Vector2((c + 0.5) * cs, (r + 0.5) * cs)
			if state == CellState.CAT:
				CatArt.draw_cat(self, center + Vector2(0, cs * 0.015), cs * 0.285)
			elif state == CellState.MARK:
				_draw_x(center, cs * 0.23, Color(0.34, 0.29, 0.25, 0.68), maxf(2.2, cs * 0.055))
			elif state == CellState.ERROR:
				_draw_x(center, cs * 0.24, Color("#C63F3F"), maxf(3.0, cs * 0.075))
				draw_circle(center, cs * 0.37, Color(0.78, 0.24, 0.24, 0.10))
	# Destaque de dica
	if highlight_cell.x >= 0 and highlight_cell.x < board_n and highlight_cell.y >= 0 and highlight_cell.y < board_n:
		var hr := Rect2(origin + Vector2(highlight_cell.y * cs, highlight_cell.x * cs), Vector2(cs, cs)).grow(-3.0)
		draw_rect(hr, Color("#1F7A8C"), false, maxf(4.0, cs * 0.075))
		var dot_c: Vector2 = hr.position + Vector2(hr.size.x - 7.0, 7.0)
		draw_circle(dot_c, 4.5, Color("#1F7A8C"))
	# Coordenadas: colunas no topo, linhas à esquerda
	_draw_coordinates(origin, cs, float(geo["margin"]))

func _draw_x(center: Vector2, radius: float, color: Color, width: float) -> void:
	draw_line(center + Vector2(-radius, -radius), center + Vector2(radius, radius), color, width, true)
	draw_line(center + Vector2(radius, -radius), center + Vector2(-radius, radius), color, width, true)

func _draw_coordinates(origin: Vector2, cs: float, margin: float) -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	var font_size: int = clampi(int(cs * 0.30), 13, 21)
	var color := Color("#6D6054")
	for i in range(board_n):
		var text := str(i + 1)
		# Coluna acima da célula
		var col_x: float = origin.x + i * cs
		var col_y: float = origin.y - margin * 0.34
		draw_string(font, Vector2(col_x, col_y), text, HORIZONTAL_ALIGNMENT_CENTER, cs, font_size, color)
		# Linha à esquerda da célula
		var row_y: float = origin.y + (i + 0.5) * cs + font_size * 0.36
		draw_string(font, Vector2(origin.x - margin, row_y), text, HORIZONTAL_ALIGNMENT_CENTER, margin * 0.78, font_size, color)

func _gui_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	var pos := Vector2(-1, -1)
	var pressed: bool = false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		pos = event.position
		pressed = true
	elif event is InputEventScreenTouch and event.pressed:
		pos = event.position
		pressed = true
	if not pressed:
		return
	var now: int = Time.get_ticks_msec()
	if now - _last_tap_ms < 120:
		return
	_last_tap_ms = now
	var geo: Dictionary = _board_geometry()
	var origin: Vector2 = geo["origin"]
	var cs: float = geo["cell"]
	var local: Vector2 = pos - origin
	if local.x < 0.0 or local.y < 0.0:
		return
	var col: int = int(local.x / cs)
	var row: int = int(local.y / cs)
	if col < 0 or col >= board_n or row < 0 or row >= board_n:
		return
	cell_tapped.emit(row, col)
