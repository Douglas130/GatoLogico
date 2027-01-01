class_name BoardView
extends Control
## Tabuleiro visual e interativo do Gato Lógico.
## Reconhece toque simples (X), toque duplo (gato), arrasto para pintar X,
## e anima gatos, X, ondas de linha/coluna e revelações.

signal single_tapped(row: int, col: int)
signal double_tapped(row: int, col: int)
signal long_pressed(row: int, col: int)
signal drag_begin(row: int, col: int)
signal drag_cells(cells: Array)
signal drag_finished()

enum CellState { EMPTY, CAT, MARK, ERROR }

## Janela humana tolerante para dois toques no mesmo alvo (ou vizinho muito próximo).
const DOUBLE_TAP_WINDOW_MS := 450
const LONG_PRESS_MS := 450
const TAP_MAX_MS := 700
const CAT_POP_MS := 320
const X_DRAW_MS := 180
const LINE_WAVE_MS := 950
const REVEAL_FLASH_MS := 1500

var board_n: int = 5
var regions: Array = []
var cells: Array = []
var palette: Array = []
var highlight_cell: Vector2i = Vector2i(-1, -1)
var input_enabled: bool = true
## 1.3.2: modo daltônico — símbolo/letra distinto dentro de cada região,
## além da cor, legível diretamente no tabuleiro.
var colorblind_mode: bool = false
const REGION_SYMBOLS := ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J"]

func set_colorblind_mode(enabled: bool) -> void:
	colorblind_mode = enabled
	queue_redraw()

var _tile_styles: Array = []
var _pending_single_active: bool = false
var _pending_cell: Vector2i = Vector2i(-1, -1)
var _pending_pos: Vector2 = Vector2.ZERO
var _pending_time_ms: int = 0
var _pointer_active: bool = false
var _pointer_start_pos: Vector2 = Vector2.ZERO
var _pointer_start_cell: Vector2i = Vector2i(-1, -1)
var _press_time_ms: int = 0
var _dragging: bool = false
var _drag_last_cell: Vector2i = Vector2i(-1, -1)
var _drag_visited: Dictionary = {}
var _double_candidate: bool = false
var _long_press_fired: bool = false
var _last_touch_input_ms: int = -10000
var _cat_pops: Dictionary = {}
var _x_draws: Dictionary = {}
var _line_waves: Array = []
var _flash_cells: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(260, 260)
	focus_mode = Control.FOCUS_NONE
	clip_contents = false
	palette = PuzzleGenerator.region_palette()
	resized.connect(queue_redraw)
	set_process(true)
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
	_cat_pops.clear()
	_x_draws.clear()
	_line_waves.clear()
	_flash_cells.clear()
	_build_tile_styles()
	input_enabled = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_cancel_gestures()
	queue_redraw()

func _build_tile_styles() -> void:
	_tile_styles = []
	var base_radius: float = 7.0
	for r in range(board_n):
		var row_styles: Array = []
		for c in range(board_n):
			var sb := StyleBoxFlat.new()
			sb.bg_color = palette[int(regions[r][c]) % palette.size()]
			sb.anti_aliasing = true
			var inner_radius: int = int(maxf(3.0, base_radius * 0.55))
			sb.corner_radius_top_left = inner_radius
			sb.corner_radius_top_right = inner_radius
			sb.corner_radius_bottom_left = inner_radius
			sb.corner_radius_bottom_right = inner_radius
			# Cantos externos bem arredondados, como um tabuleiro de verdade.
			var big_radius: int = 28
			if r == 0 and c == 0:
				sb.corner_radius_top_left = big_radius
			if r == 0 and c == board_n - 1:
				sb.corner_radius_top_right = big_radius
			if r == board_n - 1 and c == 0:
				sb.corner_radius_bottom_left = big_radius
			if r == board_n - 1 and c == board_n - 1:
				sb.corner_radius_bottom_right = big_radius
			row_styles.append(sb)
		_tile_styles.append(row_styles)

func set_cell_state(row: int, col: int, state: int) -> void:
	if row < 0 or row >= board_n or col < 0 or col >= board_n:
		return
	var old: int = int(cells[row][col])
	cells[row][col] = state
	var now: int = Time.get_ticks_msec()
	var key := Vector2i(row, col)
	if state == CellState.CAT and old != CellState.CAT:
		_cat_pops[key] = now
		_x_draws.erase(key)
	elif state == CellState.MARK and old != CellState.MARK:
		_x_draws[key] = now
		_cat_pops.erase(key)
	elif state != CellState.CAT:
		_cat_pops.erase(key)
	elif state != CellState.MARK:
		_x_draws.erase(key)
	queue_redraw()

func sync_from_game(game_cells: Array) -> void:
	if game_cells.size() != board_n:
		return
	for r in range(board_n):
		for c in range(board_n):
			var new_state: int = int(game_cells[r][c])
			if new_state != int(cells[r][c]):
				set_cell_state(r, c, new_state)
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
	if not enabled:
		_cancel_gestures()
	queue_redraw()

func _cancel_gestures() -> void:
	_pending_single_active = false
	_pointer_active = false
	_dragging = false
	_double_candidate = false
	_long_press_fired = false
	_drag_visited.clear()

func _board_geometry() -> Dictionary:
	var w: float = size.x
	var h: float = size.y
	var side_avail: float = minf(w, h)
	var margin: float = clampf(side_avail * 0.065, 22.0, 34.0)
	var side: float = maxf(1.0, side_avail - margin * 2.0)
	var origin := Vector2((w - side) * 0.5, (h - side) * 0.5)
	return {"origin": origin, "side": side, "cell": side / float(board_n), "margin": margin}

## Retângulo da casa em coordenadas de canvas (para a sobreposição de dica).
func cell_rect_in_canvas(row: int, col: int) -> Rect2:
	if row < 0 or row >= board_n or col < 0 or col >= board_n:
		return Rect2()
	var geo: Dictionary = _board_geometry()
	var origin: Vector2 = geo["origin"]
	var cs: float = geo["cell"]
	var local := Rect2(origin + Vector2(col * cs, row * cs), Vector2(cs, cs))
	var xform: Transform2D = get_global_transform_with_canvas()
	var p1: Vector2 = xform * local.position
	var p2: Vector2 = xform * (local.position + local.size)
	return Rect2(p1, p2 - p1)

func cell_center_in_canvas(row: int, col: int) -> Vector2:
	var rect: Rect2 = cell_rect_in_canvas(row, col)
	return rect.get_center()

func cell_center_local(row: int, col: int) -> Vector2:
	var geo: Dictionary = _board_geometry()
	var origin: Vector2 = geo["origin"]
	var cs: float = geo["cell"]
	return origin + Vector2((col + 0.5) * cs, (row + 0.5) * cs)

func _cell_at(pos: Vector2) -> Vector2i:
	var geo: Dictionary = _board_geometry()
	var origin: Vector2 = geo["origin"]
	var side: float = geo["side"]
	var cs: float = geo["cell"]
	var local: Vector2 = pos - origin
	if local.x < 0.0 or local.y < 0.0 or local.x >= side or local.y >= side:
		return Vector2i(-1, -1)
	var col: int = int(local.x / cs)
	var row: int = int(local.y / cs)
	if col < 0 or col >= board_n or row < 0 or row >= board_n:
		return Vector2i(-1, -1)
	return Vector2i(row, col)

func play_line_wave(kind: String, index: int, color: Color = Color("#FFE7A3")) -> void:
	_line_waves.append({
		"kind": kind,
		"index": index,
		"start_ms": Time.get_ticks_msec(),
		"color": color,
	})
	queue_redraw()

func flash_cell(cell: Vector2i, color: Color = Color("#FFF4B8")) -> void:
	_flash_cells.append({
		"cell": cell,
		"start_ms": Time.get_ticks_msec(),
		"color": color,
	})
	queue_redraw()

func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_msec()
	var needs_redraw := false
	if _pending_single_active and now - _pending_time_ms >= DOUBLE_TAP_WINDOW_MS:
		var cell: Vector2i = _pending_cell
		_pending_single_active = false
		single_tapped.emit(cell.x, cell.y)
	# Toque longo parado: alternativa acessível ao duplo toque para colocar gato.
	if _pointer_active and not _dragging and not _long_press_fired \
			and now - _press_time_ms >= LONG_PRESS_MS:
		_long_press_fired = true
		_double_candidate = false
		long_pressed.emit(_pointer_start_cell.x, _pointer_start_cell.y)
		needs_redraw = true
	# Limpa animações concluídas.
	for key in _cat_pops.keys():
		if now - int(_cat_pops[key]) >= CAT_POP_MS:
			_cat_pops.erase(key)
		else:
			needs_redraw = true
	for key in _x_draws.keys():
		if now - int(_x_draws[key]) >= X_DRAW_MS:
			_x_draws.erase(key)
		else:
			needs_redraw = true
	var keep_waves: Array = []
	for wave_variant in _line_waves:
		var wave: Dictionary = wave_variant
		if now - int(wave["start_ms"]) < LINE_WAVE_MS:
			keep_waves.append(wave)
			needs_redraw = true
	_line_waves = keep_waves
	var keep_flashes: Array = []
	for flash_variant in _flash_cells:
		var flash: Dictionary = flash_variant
		if now - int(flash["start_ms"]) < REVEAL_FLASH_MS:
			keep_flashes.append(flash)
			needs_redraw = true
	_flash_cells = keep_flashes
	if needs_redraw:
		queue_redraw()

func _draw() -> void:
	if board_n <= 0 or regions.size() != board_n:
		return
	var geo: Dictionary = _board_geometry()
	var origin: Vector2 = geo["origin"]
	var side: float = geo["side"]
	var cs: float = geo["cell"]
	var board_rect := Rect2(origin, Vector2(side, side))
	# Sombra e moldura arredondada do tabuleiro.
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#FFFDF8")
	frame.set_corner_radius_all(30)
	frame.shadow_color = Color(0.24, 0.20, 0.16, 0.22)
	frame.shadow_size = 11
	frame.shadow_offset = Vector2(0, 5)
	draw_style_box(frame, board_rect.grow(5.5))
	# Casas com cantos arredondados e espaçamento maior entre regiões.
	var gap: float = clampf(cs * 0.025, 0.8, 1.7)
	for r in range(board_n):
		for c in range(board_n):
			var reg: int = int(regions[r][c])
			var col: Color = palette[reg % palette.size()]
			var state: int = int(cells[r][c])
			if state == CellState.CAT:
				col = col.lerp(Color.WHITE, 0.12)
			elif state == CellState.ERROR:
				col = col.lerp(Color("#D9534F"), 0.40)
			var left: float = gap
			var right: float = gap
			var top: float = gap
			var bottom: float = gap
			if c > 0 and int(regions[r][c - 1]) != reg:
				left += gap * 1.8
			if c < board_n - 1 and int(regions[r][c + 1]) != reg:
				right += gap * 1.8
			if r > 0 and int(regions[r - 1][c]) != reg:
				top += gap * 1.8
			if r < board_n - 1 and int(regions[r + 1][c]) != reg:
				bottom += gap * 1.8
			var tile_rect := Rect2(
				origin + Vector2(c * cs + left * 0.5, r * cs + top * 0.5),
				Vector2(cs - (left + right) * 0.5, cs - (top + bottom) * 0.5)
			)
			var style: StyleBoxFlat = _tile_styles[r][c]
			style.bg_color = col
			draw_style_box(style, tile_rect)
	# Modo daltônico: letra/símbolo da região em cada casa, além da cor.
	if colorblind_mode:
		_draw_region_letters(origin, cs)
	# Coordenadas: colunas no topo, linhas à esquerda.
	_draw_coordinates(origin, cs, float(geo["margin"]))
	# Conteúdo das casas (gatos, X, erros).
	var now: int = Time.get_ticks_msec()
	for r in range(board_n):
		for c in range(board_n):
			var state: int = int(cells[r][c])
			var center: Vector2 = origin + Vector2((c + 0.5) * cs, (r + 0.5) * cs)
			var key := Vector2i(r, c)
			if state == CellState.CAT:
				var scale: float = 1.0
				if _cat_pops.has(key):
					var u: float = clampf(float(now - int(_cat_pops[key])) / float(CAT_POP_MS), 0.0, 1.0)
					# Pop com leve passada além de 1 e acomodação.
					scale = 0.65 + 0.50 * sin(u * PI * 0.72) + 0.20 * sin(u * PI)
				CatArt.draw_cat(self, center + Vector2(0, cs * 0.01), cs * 0.285 * scale)
			elif state == CellState.MARK:
				var progress: float = 1.0
				if _x_draws.has(key):
					progress = clampf(float(now - int(_x_draws[key])) / float(X_DRAW_MS), 0.0, 1.0)
				_draw_x_animated(center, cs, Color(0.32, 0.27, 0.23, 0.76), maxf(2.2, cs * 0.075), progress)
			elif state == CellState.ERROR:
				_draw_x_animated(center, cs, Color("#B93D45"), maxf(3.0, cs * 0.095), 1.0, 0.24)
				draw_circle(center, cs * 0.38, Color(0.78, 0.24, 0.24, 0.10))
	# Destaque antigo (compatibilidade com chamadas de dica simples).
	if highlight_cell.x >= 0 and highlight_cell.x < board_n and highlight_cell.y >= 0 and highlight_cell.y < board_n:
		var hr := Rect2(origin + Vector2(highlight_cell.y * cs, highlight_cell.x * cs), Vector2(cs, cs)).grow(-4.0)
		draw_rect(hr, Color("#2A8C8C"), false, maxf(3.5, cs * 0.065))
	# Ondas luminosas de linha/coluna completa.
	for wave_variant in _line_waves:
		_draw_line_wave(wave_variant, origin, cs, now)
	# Brilho de gato revelado.
	for flash_variant in _flash_cells:
		_draw_reveal_flash(flash_variant, origin, cs, now)

func _draw_x_animated(center: Vector2, cs: float, color: Color, width: float, progress: float = 1.0, radius_scale: float = 1.0) -> void:
	var radius: float = cs * 0.225 * radius_scale
	if progress <= 0.0:
		return
	var p1: float = clampf(progress / 0.5, 0.0, 1.0)
	var p2: float = clampf((progress - 0.5) / 0.5, 0.0, 1.0)
	var a := center + Vector2(-radius, -radius)
	var b := center + Vector2(radius, radius)
	if p1 > 0.0:
		_draw_round_stroke(a, a.lerp(b, p1), color, width)
	var c := center + Vector2(radius, -radius)
	var d := center + Vector2(-radius, radius)
	if p2 > 0.0:
		_draw_round_stroke(c, c.lerp(d, p2), color, width)

func _draw_round_stroke(a: Vector2, b: Vector2, color: Color, width: float) -> void:
	if a.distance_squared_to(b) < 0.01:
		draw_circle(a, width * 0.5, color)
		return
	draw_line(a, b, color, width, true)
	draw_circle(a, width * 0.5, color)
	draw_circle(b, width * 0.5, color)

func _draw_line_wave(wave: Dictionary, origin: Vector2, cs: float, now: int) -> void:
	var progress: float = clampf(float(now - int(wave["start_ms"])) / float(LINE_WAVE_MS), 0.0, 1.0)
	var kind: String = String(wave["kind"])
	var index: int = int(wave["index"])
	var color: Color = wave["color"]
	var side: float = cs * float(board_n)
	var head: float = -0.15 + progress * 1.30
	var base_alpha: float = sin(progress * PI) * 0.85
	for i in range(board_n):
		var center_pos: float = (float(i) + 0.5) / float(board_n)
		var dist: float = absf(center_pos - head)
		var glow: float = exp(-pow(dist / 0.18, 2.0)) * base_alpha
		if glow <= 0.003:
			continue
		var cell_rect: Rect2
		if kind == "row":
			cell_rect = Rect2(origin + Vector2(i * cs, index * cs), Vector2(cs, cs)).grow(-2.0)
		else:
			cell_rect = Rect2(origin + Vector2(index * cs, i * cs), Vector2(cs, cs)).grow(-2.0)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(color.r, color.g, color.b, glow * 0.65)
		sb.set_corner_radius_all(8)
		sb.border_color = Color(1, 1, 1, glow * 0.85)
		sb.set_border_width_all(int(maxf(1.0, cs * 0.035)))
		draw_style_box(sb, cell_rect)
	# Feixe luminoso viajando.
	var beam_len: float = maxf(12.0, cs * 0.42)
	if kind == "row":
		var y: float = origin.y + (index + 0.5) * cs
		var x: float = origin.x + head * side
		draw_circle(Vector2(x, y), beam_len, Color(color.r, color.g, color.b, 0.20 * base_alpha))
		draw_circle(Vector2(x, y), beam_len * 0.55, Color(1, 1, 1, 0.55 * base_alpha))
		draw_line(Vector2(origin.x, y), Vector2(origin.x + side, y), Color(1, 1, 1, 0.28 * base_alpha), 3.0, true)
	else:
		var x: float = origin.x + (index + 0.5) * cs
		var y: float = origin.y + head * side
		draw_circle(Vector2(x, y), beam_len, Color(color.r, color.g, color.b, 0.20 * base_alpha))
		draw_circle(Vector2(x, y), beam_len * 0.55, Color(1, 1, 1, 0.55 * base_alpha))
		draw_line(Vector2(x, origin.y), Vector2(x, origin.y + side), Color(1, 1, 1, 0.28 * base_alpha), 3.0, true)

func _draw_reveal_flash(flash: Dictionary, origin: Vector2, cs: float, now: int) -> void:
	var cell: Vector2i = flash["cell"]
	var color: Color = flash["color"]
	var u: float = clampf(float(now - int(flash["start_ms"])) / float(REVEAL_FLASH_MS), 0.0, 1.0)
	var alpha: float = (1.0 - u) * (0.65 + 0.35 * sin(u * TAU * 4.0))
	var center: Vector2 = origin + Vector2((cell.y + 0.5) * cs, (cell.x + 0.5) * cs)
	for ring in range(3):
		var phase: float = fmod(u * 1.8 + float(ring) * 0.28, 1.0)
		var radius: float = cs * (0.24 + phase * 0.55)
		var ring_alpha: float = (1.0 - phase) * alpha * 0.85
		draw_arc(center, radius, 0.0, TAU, 28, Color(color.r, color.g, color.b, ring_alpha), maxf(2.0, cs * 0.06), true)
	# Estrelinhas ao redor.
	for i in range(5):
		var ang: float = float(i) * TAU / 5.0 + u * 2.2
		var rad: float = cs * (0.38 + 0.10 * sin(u * 10.0 + i))
		var sp: Vector2 = center + Vector2(cos(ang), sin(ang)) * rad
		draw_circle(sp, maxf(1.4, cs * 0.045), Color(1, 1, 1, alpha * 0.9))

func _draw_region_letters(origin: Vector2, cs: float) -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	var font_size: int = clampi(int(cs * 0.28), 12, 22)
	for r in range(board_n):
		for c in range(board_n):
			var reg: int = int(regions[r][c])
			var symbol: String = REGION_SYMBOLS[reg % REGION_SYMBOLS.size()]
			var pos: Vector2 = origin + Vector2((c + 0.5) * cs, (r + 0.5) * cs)
			# Sombra clara + letra escura, no canto superior esquerdo da casa
			# (não cobre gato nem X no centro).
			var label_pos: Vector2 = origin + Vector2(c * cs + cs * 0.13, r * cs + cs * 0.36)
			draw_string(font, label_pos + Vector2(1, 1), symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 1, 1, 0.85))
			draw_string(font, label_pos, symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#3A3029"))
			# Borda discreta reforçando o contorno da região.
			var cell_rect := Rect2(origin + Vector2(c * cs, r * cs), Vector2(cs, cs)).grow(-2.0)
			draw_rect(cell_rect, Color("#4A3D33"), false, 1.0)

func _draw_coordinates(origin: Vector2, cs: float, margin: float) -> void:
	var font: Font = ThemeDB.fallback_font
	if font == null:
		return
	var font_size: int = clampi(int(cs * 0.29), 13, 21)
	var color := Color("#6D6054")
	for i in range(board_n):
		var text := str(i + 1)
		var col_x: float = origin.x + i * cs + cs * 0.5 - font_size * 0.30
		var col_y: float = origin.y - margin * 0.28
		draw_string(font, Vector2(col_x, col_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
		var row_y: float = origin.y + (i + 0.5) * cs + font_size * 0.36
		draw_string(font, Vector2(origin.x - margin * 0.72, row_y), text, HORIZONTAL_ALIGNMENT_CENTER, margin * 0.52, font_size, color)
	# Rótulos dos eixos (1.3.1): ensina a convenção (x, y) sem poluir.
	# "x →" no canto do topo (eixo horizontal = colunas) e "y ↓" no fim do
	# lado esquerdo (eixo vertical = linhas), nas margens livres.
	var side: float = board_n * cs
	var axis_size: int = maxi(10, font_size - 4)
	var axis_color := Color("#8A7B6C")
	var x_text := "x →"
	var y_text := "y ↓"
	# "x →" na margem direita, alinhado à linha dos números das colunas
	# (fora do tabuleiro, sem encostar no número da última coluna).
	draw_string(font, Vector2(origin.x + side + 2.0, origin.y - margin * 0.28), x_text, HORIZONTAL_ALIGNMENT_LEFT, -1, axis_size, axis_color)
	# "y ↓" logo abaixo do último número de linha (colado aos números das
	# linhas, não solto no canto como legenda de coluna).
	var last_row_baseline: float = origin.y + (float(board_n) - 0.5) * cs + float(font_size) * 0.36
	draw_string(font, Vector2(origin.x - margin * 0.86, last_row_baseline + float(axis_size) + 3.0), y_text, HORIZONTAL_ALIGNMENT_LEFT, -1, axis_size, axis_color)

func _gui_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	# No Android o Godot pode entregar o toque real e o mouse emulado.
	# A fonte touch manda; eventos de mouse repetidos perto de um toque são ignorados.
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_last_touch_input_ms = Time.get_ticks_msec()
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		if Time.get_ticks_msec() - _last_touch_input_ms < 900:
			return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_pointer_down(mb.position)
			else:
				_pointer_up(mb.position)
			accept_event()
	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if _pointer_active:
			_pointer_move(mm.position)
			accept_event()
	elif event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		if st.pressed:
			_pointer_down(st.position)
		else:
			_pointer_up(st.position)
		accept_event()
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		if _pointer_active:
			_pointer_move(sd.position)
			accept_event()

func _pointer_down(pos: Vector2) -> void:
	var cell: Vector2i = _cell_at(pos)
	if cell.x < 0:
		return
	var now: int = Time.get_ticks_msec()
	# Proteção extra contra down duplicado da emulação touch/mouse no mesmo instante.
	if _pointer_active and pos.distance_to(_pointer_start_pos) <= 2.0 and now - _press_time_ms <= 60:
		return
	var close_to_pending: bool = _pending_single_active and _is_close_double(
		_pending_cell, _pending_pos, cell, pos
	) and now - _pending_time_ms <= DOUBLE_TAP_WINDOW_MS
	# Um toque pendente em outra casa distante é confirmado como X antes do novo toque.
	if _pending_single_active and not close_to_pending:
		var old_cell: Vector2i = _pending_cell
		_pending_single_active = false
		single_tapped.emit(old_cell.x, old_cell.y)
	_pointer_active = true
	_pointer_start_pos = pos
	_pointer_start_cell = cell
	_press_time_ms = now
	_dragging = false
	_double_candidate = false
	_long_press_fired = false
	_drag_last_cell = cell
	_drag_visited.clear()
	if close_to_pending:
		# O segundo toque cancela o X pendente: só o gato será marcado no fim.
		# O gato vai na casa do segundo toque, inclusive com pequena migração de célula.
		_double_candidate = true
		_pending_single_active = false

## Tolerância para dedo humano: mesma casa ou casa vizinha imediata com deslocamento pequeno.
func _is_close_double(a_cell: Vector2i, a_pos: Vector2, b_cell: Vector2i, b_pos: Vector2) -> bool:
	if a_cell == b_cell:
		return true
	if absi(a_cell.x - b_cell.x) <= 1 and absi(a_cell.y - b_cell.y) <= 1:
		var cs: float = float(_board_geometry().get("cell", 72.0))
		return a_pos.distance_to(b_pos) <= maxf(26.0, cs * 0.34)
	return false

func _pointer_move(pos: Vector2) -> void:
	if not _pointer_active or _long_press_fired:
		return
	var geo: Dictionary = _board_geometry()
	var cs: float = geo["cell"]
	var threshold: float = maxf(9.0, cs * 0.16)
	if not _dragging:
		if pos.distance_to(_pointer_start_pos) < threshold:
			return
		_dragging = true
		# Cancelar um possível toque duplo pendente: arrasto é pintura de X.
		_double_candidate = false
		_drag_last_cell = _pointer_start_cell
		_drag_visited = {_pointer_start_cell: true}
		drag_begin.emit(_pointer_start_cell.x, _pointer_start_cell.y)
	_advance_drag_to(pos)

func _advance_drag_to(pos: Vector2) -> void:
	var cell: Vector2i = _cell_at(pos)
	if cell.x < 0:
		return
	if cell == _drag_last_cell:
		return
	var path: Array = _line_cells(_drag_last_cell, cell)
	var novel: Array = []
	for path_cell_variant in path:
		var path_cell: Vector2i = path_cell_variant
		if _drag_visited.has(path_cell):
			continue
		_drag_visited[path_cell] = true
		novel.append(path_cell)
	_drag_last_cell = cell
	if not novel.is_empty():
		drag_cells.emit(novel)

func _line_cells(a: Vector2i, b: Vector2i) -> Array:
	var out: Array = []
	var dr: int = b.x - a.x
	var dc: int = b.y - a.y
	var steps: int = maxi(absi(dr), absi(dc))
	if steps == 0:
		out.append(a)
		return out
	for i in range(steps + 1):
		var u: float = float(i) / float(steps)
		var r: int = int(round(float(a.x) + float(dr) * u))
		var c: int = int(round(float(a.y) + float(dc) * u))
		var cell := Vector2i(r, c)
		if out.is_empty() or out[-1] != cell:
			out.append(cell)
	return out

func _pointer_up(pos: Vector2) -> void:
	if not _pointer_active:
		return
	_pointer_active = false
	var now: int = Time.get_ticks_msec()
	var up_cell: Vector2i = _cell_at(pos)
	if _long_press_fired:
		_long_press_fired = false
		_double_candidate = false
		_dragging = false
		return
	if _dragging:
		if up_cell.x >= 0:
			_advance_drag_to(pos)
		_dragging = false
		drag_finished.emit()
		_double_candidate = false
		return
	var release_cell: Vector2i = up_cell if up_cell.x >= 0 else _pointer_start_cell
	if _double_candidate:
		var target_cell: Vector2i = _pointer_start_cell
		if release_cell.x >= 0 and _is_close_double(_pointer_start_cell, _pointer_start_pos, release_cell, pos):
			target_cell = release_cell
		_double_candidate = false
		_pending_single_active = false
		double_tapped.emit(target_cell.x, target_cell.y)
		return
	_double_candidate = false
	if now - _press_time_ms > TAP_MAX_MS:
		return
	# Toque simples: só será emitido depois da janela de toque duplo.
	if _pending_single_active:
		var old_cell: Vector2i = _pending_cell
		_pending_single_active = false
		single_tapped.emit(old_cell.x, old_cell.y)
	_pending_single_active = true
	_pending_cell = _pointer_start_cell
	_pending_pos = _pointer_start_pos
	_pending_time_ms = now
