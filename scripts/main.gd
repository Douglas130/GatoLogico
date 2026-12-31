extends Control
## Interface e fluxo do Gato Lógico: tela inicial, tabuleiro, vitória e falha.

var _profile: Dictionary = {}
var _game: GameLogic = null
var _in_session: bool = false
var _mark_mode: bool = false
var _overlay_mode: String = ""
var _overlay_token: int = 0

# Tela inicial
var _home_root: MarginContainer
var _progress_label: Label

# Tela do jogo
var _game_root: MarginContainer
var _level_label: Label
var _size_label: Label
var _hearts: Array = []
var _board: BoardView
var _hint_label: Label
var _mode_cat_btn: Button
var _mode_x_btn: Button
var _undo_btn: Button

# Sobreposição de vitória/falha
var _overlay_root: Control
var _overlay_title: Label
var _overlay_subtitle: Label
var _coords_panel: PanelContainer
var _coords_label: Label
var _overlay_primary: Button
var _overlay_secondary: Button

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	_profile = SaveManager.load_data()
	_build_home()
	_build_game()
	_build_overlay()
	_show_home()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), AppTheme.BG, true)
	# Formas suaves de fundo, desenhadas por código.
	draw_circle(Vector2(size.x * 1.02, -size.y * 0.015), 190.0, Color(0.96, 0.79, 0.67, 0.34))
	draw_circle(Vector2(-size.x * 0.05, size.y * 0.80), 170.0, Color(0.64, 0.82, 0.80, 0.26))
	draw_circle(Vector2(size.x * 0.94, size.y * 0.985), 125.0, Color(0.93, 0.86, 0.55, 0.24))

# ---------------------------------------------------------------------------
# Construção da interface
# ---------------------------------------------------------------------------

func _full_rect(node: Control) -> void:
	add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _build_home() -> void:
	_home_root = MarginContainer.new()
	_full_rect(_home_root)
	_home_root.add_theme_constant_override("margin_left", 28)
	_home_root.add_theme_constant_override("margin_right", 28)
	_home_root.add_theme_constant_override("margin_top", 26)
	_home_root.add_theme_constant_override("margin_bottom", 24)
	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 10)
	_home_root.add_child(vbox)

	var top_spacer := Control.new()
	top_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_spacer.size_flags_stretch_ratio = 0.55
	vbox.add_child(top_spacer)

	var cat_wrap := CenterContainer.new()
	cat_wrap.custom_minimum_size = Vector2(0, 168)
	vbox.add_child(cat_wrap)
	var cat := CatArt.new()
	cat.glow = true
	cat.custom_minimum_size = Vector2(168, 168)
	cat.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cat_wrap.add_child(cat)

	var title := Label.new()
	title.text = "Gato Lógico"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_color_override("font_color", AppTheme.INK)
	title.add_theme_color_override("font_shadow_color", Color(0.91, 0.53, 0.35, 0.30))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 4)
	vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Gatos, lógica e coordenadas."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 21)
	subtitle.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	vbox.add_child(subtitle)

	var rules := PanelContainer.new()
	AppTheme.style_panel(rules, AppTheme.SURFACE, 24, AppTheme.BORDER, 2, true, 20, 18)
	vbox.add_child(rules)
	var rules_vbox := VBoxContainer.new()
	rules_vbox.add_theme_constant_override("separation", 12)
	rules.add_child(rules_vbox)
	var lines: Array = [
		"Toque numa casa para colocar um gato: um por linha, coluna e região, sem encostar na diagonal.",
		"Toque de novo para marcar X. O modo X marca sem arriscar um coração.",
		"Gato errado custa 1 dos 3 corações. Dica, Desfazer e Reiniciar ajudam você.",
	]
	for i in range(lines.size()):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		rules_vbox.add_child(row)
		var badge := Label.new()
		badge.text = str(i + 1)
		badge.custom_minimum_size = Vector2(30, 30)
		badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		badge.add_theme_font_size_override("font_size", 17)
		badge.add_theme_color_override("font_color", Color.WHITE)
		var badge_sb := StyleBoxFlat.new()
		badge_sb.bg_color = AppTheme.TEAL
		badge_sb.set_corner_radius_all(15)
		badge.add_theme_stylebox_override("normal", badge_sb)
		row.add_child(badge)
		var text := Label.new()
		text.text = String(lines[i])
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.add_theme_font_size_override("font_size", 19)
		text.add_theme_color_override("font_color", AppTheme.INK)
		text.add_theme_constant_override("line_spacing", 2)
		row.add_child(text)

	var progress_pill := PanelContainer.new()
	progress_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var pill_sb := StyleBoxFlat.new()
	pill_sb.bg_color = AppTheme.TEAL_LIGHT
	pill_sb.set_corner_radius_all(16)
	pill_sb.content_margin_left = 16
	pill_sb.content_margin_right = 16
	pill_sb.content_margin_top = 7
	pill_sb.content_margin_bottom = 7
	progress_pill.add_theme_stylebox_override("panel", pill_sb)
	_progress_label = Label.new()
	_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress_label.add_theme_font_size_override("font_size", 17)
	_progress_label.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	progress_pill.add_child(_progress_label)
	vbox.add_child(progress_pill)

	var play_btn := AppTheme.make_button("Jogar", true, 28)
	play_btn.custom_minimum_size = Vector2(0, 76)
	play_btn.pressed.connect(_on_play_pressed)
	vbox.add_child(play_btn)

	var footer := Label.new()
	footer.text = "Sem anúncios • Sem cadastro • Progresso salvo no aparelho"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_theme_font_size_override("font_size", 14)
	footer.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	vbox.add_child(footer)

	var bottom_spacer := Control.new()
	bottom_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bottom_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom_spacer.size_flags_stretch_ratio = 0.70
	vbox.add_child(bottom_spacer)

func _build_game() -> void:
	_game_root = MarginContainer.new()
	_game_root.visible = false
	_full_rect(_game_root)
	_game_root.add_theme_constant_override("margin_left", 16)
	_game_root.add_theme_constant_override("margin_right", 16)
	_game_root.add_theme_constant_override("margin_top", 16)
	_game_root.add_theme_constant_override("margin_bottom", 18)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_game_root.add_child(vbox)

	# Barra superior: início, nível e corações.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	top.custom_minimum_size = Vector2(0, 52)
	vbox.add_child(top)
	var home_btn := AppTheme.make_button("Início", false, 17)
	home_btn.custom_minimum_size = Vector2(86, 48)
	home_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	home_btn.pressed.connect(_on_home_pressed)
	top.add_child(home_btn)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", 0)
	top.add_child(title_box)
	_level_label = Label.new()
	_level_label.text = "Nível 1"
	_level_label.add_theme_font_size_override("font_size", 25)
	_level_label.add_theme_color_override("font_color", AppTheme.INK)
	title_box.add_child(_level_label)
	_size_label = Label.new()
	_size_label.text = "Tabuleiro 5x5"
	_size_label.add_theme_font_size_override("font_size", 15)
	_size_label.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	title_box.add_child(_size_label)
	var hearts_box := HBoxContainer.new()
	hearts_box.add_theme_constant_override("separation", 2)
	hearts_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(hearts_box)
	for i in range(GameLogic.MAX_HEARTS):
		var heart := HeartArt.new()
		heart.custom_minimum_size = Vector2(34, 34)
		hearts_box.add_child(heart)
		_hearts.append(heart)

	# Tabuleiro quadrado que cresce para ocupar o espaço disponível.
	var aspect := AspectRatioContainer.new()
	aspect.ratio = 1.0
	aspect.stretch_mode = AspectRatioContainer.STRETCH_FIT
	aspect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	aspect.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(aspect)
	_board = BoardView.new()
	_board.custom_minimum_size = Vector2(120, 120)
	_board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_board.cell_tapped.connect(_on_cell_tapped)
	aspect.add_child(_board)

	# Seletor de modo: colocar gato ou marcar X com segurança.
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	vbox.add_child(mode_row)
	var mode_label := Label.new()
	mode_label.text = "Modo:"
	mode_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mode_label.add_theme_font_size_override("font_size", 17)
	mode_label.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	mode_row.add_child(mode_label)
	var mode_group := ButtonGroup.new()
	_mode_cat_btn = AppTheme.make_toggle_button("Gato", 18)
	_mode_cat_btn.button_group = mode_group
	_mode_cat_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_cat_btn.toggled.connect(_on_mode_cat_toggled)
	mode_row.add_child(_mode_cat_btn)
	_mode_x_btn = AppTheme.make_toggle_button("X", 18)
	_mode_x_btn.button_group = mode_group
	_mode_x_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mode_x_btn.toggled.connect(_on_mode_x_toggled)
	mode_row.add_child(_mode_x_btn)
	_mode_cat_btn.set_pressed_no_signal(true)

	# Painel de mensagens e dicas.
	var hint_panel := PanelContainer.new()
	hint_panel.custom_minimum_size = Vector2(0, 88)
	AppTheme.style_panel(hint_panel, AppTheme.SURFACE, 20, AppTheme.BORDER, 2, true, 16, 12)
	vbox.add_child(hint_panel)
	_hint_label = Label.new()
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hint_label.add_theme_font_size_override("font_size", 19)
	_hint_label.add_theme_color_override("font_color", AppTheme.INK)
	_hint_label.add_theme_constant_override("line_spacing", 2)
	hint_panel.add_child(_hint_label)

	# Botões principais grandes.
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	vbox.add_child(actions)
	var hint_btn := AppTheme.make_button("Dica", true, 21)
	hint_btn.custom_minimum_size = Vector2(0, 66)
	hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_btn.pressed.connect(_on_hint_pressed)
	actions.add_child(hint_btn)
	_undo_btn = AppTheme.make_button("Desfazer", false, 21)
	_undo_btn.custom_minimum_size = Vector2(0, 66)
	_undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_undo_btn.pressed.connect(_on_undo_pressed)
	actions.add_child(_undo_btn)
	var restart_btn := AppTheme.make_button("Reiniciar", false, 21)
	restart_btn.custom_minimum_size = Vector2(0, 66)
	restart_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	restart_btn.pressed.connect(_on_restart_pressed)
	actions.add_child(restart_btn)

func _build_overlay() -> void:
	_overlay_root = Control.new()
	_overlay_root.visible = false
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_full_rect(_overlay_root)
	var dim := ColorRect.new()
	dim.color = Color(0.18, 0.14, 0.11, 0.55)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	_overlay_root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	margin.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(430, 0)
	AppTheme.style_panel(card, AppTheme.SURFACE, 28, AppTheme.BORDER, 2, true, 24, 22)
	center.add_child(card)
	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 10)
	card.add_child(cv)

	var cat_wrap := CenterContainer.new()
	cv.add_child(cat_wrap)
	var cat := CatArt.new()
	cat.glow = true
	cat.custom_minimum_size = Vector2(108, 108)
	cat_wrap.add_child(cat)

	_overlay_title = Label.new()
	_overlay_title.text = "Parabéns!"
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_title.add_theme_font_size_override("font_size", 40)
	_overlay_title.add_theme_color_override("font_color", AppTheme.ACCENT_DARK)
	cv.add_child(_overlay_title)

	_overlay_subtitle = Label.new()
	_overlay_subtitle.text = ""
	_overlay_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_subtitle.add_theme_font_size_override("font_size", 20)
	_overlay_subtitle.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	cv.add_child(_overlay_subtitle)

	_coords_panel = PanelContainer.new()
	AppTheme.style_panel(_coords_panel, AppTheme.FIELD, 18, AppTheme.BORDER, 0, false, 16, 12)
	cv.add_child(_coords_panel)
	var cpv := VBoxContainer.new()
	cpv.add_theme_constant_override("separation", 6)
	_coords_panel.add_child(cpv)
	var coords_title := Label.new()
	coords_title.text = "Coordenadas dos gatos — (coluna, linha)"
	coords_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coords_title.add_theme_font_size_override("font_size", 16)
	coords_title.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	cpv.add_child(coords_title)
	_coords_label = Label.new()
	_coords_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coords_label.add_theme_font_size_override("font_size", 19)
	_coords_label.add_theme_color_override("font_color", AppTheme.INK)
	_coords_label.add_theme_constant_override("line_spacing", 3)
	cpv.add_child(_coords_label)

	_overlay_primary = AppTheme.make_button("Próximo nível", true, 24)
	_overlay_primary.pressed.connect(_on_overlay_primary_pressed)
	cv.add_child(_overlay_primary)
	_overlay_secondary = AppTheme.make_button("Voltar ao início", false, 20)
	_overlay_secondary.custom_minimum_size = Vector2(0, 58)
	_overlay_secondary.pressed.connect(_on_overlay_secondary_pressed)
	cv.add_child(_overlay_secondary)

# ---------------------------------------------------------------------------
# Navegação e estado
# ---------------------------------------------------------------------------

func _default_tip() -> String:
	return "Toque numa casa para colocar um gato. Toque de novo para marcar X."

func _show_home() -> void:
	_overlay_token += 1
	_overlay_root.visible = false
	_game_root.visible = false
	_home_root.visible = true
	_update_home_progress()

func _update_home_progress() -> void:
	var session: Variant = _profile.get("session", null)
	if typeof(session) == TYPE_DICTIONARY:
		var lvl: int = int((session as Dictionary).get("level", 1))
		var sz: int = int((session as Dictionary).get("size", GameLogic.size_for_level(lvl)))
		_progress_label.text = "Continuar do nível %d • tabuleiro %dx%d" % [lvl, sz, sz]
	else:
		var cur: int = int(_profile.get("current_level", 1))
		var sz: int = GameLogic.size_for_level(cur)
		if cur > 1:
			_progress_label.text = "Próximo: nível %d • tabuleiro %dx%d" % [cur, sz, sz]
		else:
			_progress_label.text = "Nível 1 • tabuleiro 5x5"

func _open_game_screen() -> void:
	_home_root.visible = false
	_game_root.visible = true
	_overlay_root.visible = false
	_set_mark_mode(false)
	_refresh_board_from_state()
	_hint_label.text = _default_tip()
	_update_hud()
	if _game.completed:
		_show_victory_overlay()
	elif _game.game_over:
		_board.set_input_enabled(false)
		_show_fail_overlay()

func _start_level(level_value: int) -> void:
	_overlay_token += 1
	_overlay_root.visible = false
	var new_game: GameLogic = GameLogic.create_for_level(level_value)
	if new_game == null:
		push_error("Gato Lógico: falha ao criar o nível %d" % level_value)
		return
	_game = new_game
	_in_session = true
	_profile["current_level"] = _game.level
	_profile["session"] = _game.to_dict()
	SaveManager.save_data(_profile)
	_open_game_screen()

func _on_play_pressed() -> void:
	var session: Variant = _profile.get("session", null)
	if typeof(session) == TYPE_DICTIONARY:
		var loaded: GameLogic = GameLogic.from_dict(session)
		if loaded != null:
			_game = loaded
			_in_session = true
			_open_game_screen()
			return
		# Sessão inválida/corrompida: descarta e começa o nível atual.
		_profile["session"] = null
		SaveManager.save_data(_profile)
	_start_level(int(_profile.get("current_level", 1)))

func _on_home_pressed() -> void:
	_overlay_token += 1
	if _game != null and _in_session and _game.game_over:
		# Sair da tela de falha volta para o nível atual pronto para tentar de novo.
		_game.restart()
		_save_session()
	_show_home()

func _on_overlay_primary_pressed() -> void:
	if _overlay_mode == "win":
		_overlay_root.visible = false
		_start_level(int(_profile.get("current_level", 1)))
	elif _overlay_mode == "fail":
		_on_restart_pressed()

func _on_overlay_secondary_pressed() -> void:
	_on_home_pressed()

func _save_session() -> void:
	if _game == null:
		return
	_profile["current_level"] = _game.level
	_profile["session"] = _game.to_dict()
	SaveManager.save_data(_profile)

func _register_win() -> void:
	var won_level: int = _game.level
	_profile["current_level"] = won_level + 1
	_profile["completed_levels"] = maxi(int(_profile.get("completed_levels", 0)), won_level)
	_profile["total_wins"] = int(_profile.get("total_wins", 0)) + 1
	_profile["session"] = null
	_in_session = false
	SaveManager.save_data(_profile)

# ---------------------------------------------------------------------------
# Ações do tabuleiro
# ---------------------------------------------------------------------------

func _refresh_board_from_state() -> void:
	_board.setup_board(_game.size, _game.regions, _game.cells)
	_board.set_highlight(Vector2i(-1, -1))
	_board.set_input_enabled(not _game.completed and not _game.game_over)

func _update_hud() -> void:
	if _game == null:
		return
	_level_label.text = "Nível %d" % _game.level
	_size_label.text = "Tabuleiro %dx%d" % [_game.size, _game.size]
	for i in range(_hearts.size()):
		var heart: HeartArt = _hearts[i]
		heart.filled = i < _game.hearts
	_undo_btn.disabled = _game.undo_stack.is_empty()

func _set_mark_mode(mark: bool) -> void:
	_mark_mode = mark
	_mode_cat_btn.set_pressed_no_signal(not mark)
	_mode_x_btn.set_pressed_no_signal(mark)

func _on_mode_cat_toggled(pressed: bool) -> void:
	if pressed:
		_mark_mode = false

func _on_mode_x_toggled(pressed: bool) -> void:
	if pressed:
		_mark_mode = true

func _on_cell_tapped(row: int, col: int) -> void:
	if _game == null or _overlay_root.visible:
		return
	if _game.completed or _game.game_over:
		return
	_board.set_highlight(Vector2i(-1, -1))
	var result: Dictionary = _game.tap(row, col, _mark_mode)
	var kind: String = String(result.get("type", "blocked"))
	_board.set_cell_state(row, col, _game.get_cell(row, col))
	match kind:
		"cat":
			_hint_label.text = "Gato colocado em (coluna %d, linha %d)." % [col + 1, row + 1]
			_save_session()
		"mark":
			_hint_label.text = "X marcado em (coluna %d, linha %d). Toque de novo para limpar." % [col + 1, row + 1]
			_save_session()
		"clear":
			_hint_label.text = "Casa (coluna %d, linha %d) limpa." % [col + 1, row + 1]
			_save_session()
		"wrong":
			_hint_label.text = "Gato errado! Você perdeu 1 coração. Toque no X vermelho para limpar."
			_save_session()
		"fail":
			_hint_label.text = "Gato errado! Seus corações acabaram."
			_save_session()
			_update_hud()
			_board.set_input_enabled(false)
			_schedule_fail_overlay()
			return
		"win":
			_hint_label.text = "Parabéns! Todos os gatos estão no tabuleiro."
			_board.set_input_enabled(false)
			_register_win()
			_update_hud()
			_show_victory_overlay()
			return
	_update_hud()

func _schedule_fail_overlay() -> void:
	var token: int = _overlay_token
	await get_tree().create_timer(0.55).timeout
	if token != _overlay_token or not is_inside_tree():
		return
	if _game != null and _game.game_over and not _overlay_root.visible:
		_show_fail_overlay()

func _on_hint_pressed() -> void:
	if _game == null or _overlay_root.visible or _game.game_over or _game.completed:
		return
	var hint: Dictionary = HintEngine.next_hint(_game.size, _game.regions, _game.solution, _game.cells)
	if hint.is_empty():
		_hint_label.text = "Todos os gatos já estão no tabuleiro."
		return
	var cell: Vector2i = hint["cell"]
	var text: String = String(hint["text"])
	if _game.get_cell(cell.x, cell.y) == GameLogic.CellState.MARK:
		text += " A casa está com X: toque nela para limpar e depois coloque o gato."
	_board.set_highlight(cell)
	_hint_label.text = text

func _on_undo_pressed() -> void:
	if _game == null or _overlay_root.visible or _game.game_over or _game.completed:
		return
	if _game.undo():
		_refresh_board_from_state()
		_update_hud()
		_hint_label.text = "Último lance desfeito."
		_save_session()

func _on_restart_pressed() -> void:
	if _game == null:
		return
	_overlay_token += 1
	_overlay_root.visible = false
	_game.restart()
	_set_mark_mode(false)
	_refresh_board_from_state()
	_update_hud()
	_hint_label.text = _default_tip()
	_save_session()

# ---------------------------------------------------------------------------
# Vitória e falha
# ---------------------------------------------------------------------------

func _show_victory_overlay() -> void:
	_overlay_mode = "win"
	_overlay_title.text = "Parabéns!"
	_overlay_title.add_theme_color_override("font_color", AppTheme.ACCENT_DARK)
	_overlay_subtitle.text = "Nível %d concluído! Todos os gatos no lugar." % _game.level
	var lines: Array = []
	var index := 1
	for cell_variant in _game.cat_cells():
		var cell: Vector2i = cell_variant
		lines.append("Gato %d: (%d, %d)" % [index, cell.y + 1, cell.x + 1])
		index += 1
	_coords_label.text = "\n".join(lines)
	_coords_panel.visible = true
	_overlay_primary.text = "Próximo nível"
	_overlay_secondary.text = "Voltar ao início"
	_overlay_root.visible = true

func _show_fail_overlay() -> void:
	_overlay_mode = "fail"
	_overlay_title.text = "Fim dos corações"
	_overlay_title.add_theme_color_override("font_color", AppTheme.ACCENT_DARK)
	_overlay_subtitle.text = "Não foi dessa vez. Respire e tente de novo!"
	_coords_panel.visible = false
	_overlay_primary.text = "Tentar de novo"
	_overlay_secondary.text = "Voltar ao início"
	_overlay_root.visible = true
