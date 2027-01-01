extends Control

const GameDialogScript := preload("res://scripts/game_dialog.gd")
## Interface e fluxo do Miatriz: tela inicial, tabuleiro com gestos,
## dica explicada, desafio de matemática, revelação de gato, vitória e falha.

const COLOR_OK := Color("#2F8F5B")
const COLOR_ERR := Color("#C24B4B")
const APP_VERSION := "1.3.8"
const APP_VERSION_CODE := 13

var _profile: Dictionary = {}
var _game: GameLogic = null
var _in_session: bool = false
var _sound: SoundFx = null
var _rng := RandomNumberGenerator.new()

var _overlay_mode: String = ""
var _overlay_token: int = 0
var _hint_token: int = 0
var _challenge_token: int = 0

var _pending_hint: Dictionary = {}
var _hint_mode: String = ""
var _recent_questions: Array = []

# Tela inicial
var _home_root: MarginContainer
var _progress_label: Label
var _play_btn: Button
var _daily_btn: Button
var _home_name_label: Label
var _home_avatar: AvatarArt

# Configurações, perfil e termos
var _settings_root: Control
var _music_switch: CheckButton
var _sounds_switch: CheckButton
var _vibration_switch: CheckButton
var _settings_status: Label
var _radio_track_label: Label = null
var _radio_volume_slider: HSlider = null
var _profile_root: Control
var _name_edit: LineEdit
var _profile_preview: AvatarArt
var _profile_status: Label
var _avatar_choice_buttons: Array = []
var _frame_choice_buttons: Array = []
var _bg_choice_buttons: Array = []
var _colorblind_switch: CheckButton
var _font_btn: Button
var _medal_progress_label: Label
var _medal_progress_bar: ProgressBar
var _medal_progress_panel: PanelContainer
var _terms_root: Control
var _terms_scroll: ScrollContainer
var _terms_label: Label

# Tela do jogo
var _game_root: MarginContainer
var _level_label: Label
var _size_label: Label
var _score_label: Label
var _hearts: Array = []
var _board: BoardView
var _hint_label: Label
var _hint_btn: Button
var _reveal_btn: Button
var _undo_btn: Button
var _drag_painted: bool = false
var _drag_count: int = 0
var _drag_erase_mode: bool = false
var _is_replay: bool = false
var _replay_level: int = -1
var _replay_seed: int = 0
var _levels_root: Control
var _levels_btn: Button
var _medal_label: Label

# Sobreposição de vitória/falha
var _overlay_root: Control
var _overlay_title: Label
var _overlay_subtitle: Label
var _overlay_stats_label: Label
var _coords_panel: PanelContainer
var _coords_label: Label
var _overlay_primary: Button
var _overlay_secondary: Button

# Sobreposição de dica explicada
var _hint_root: Control
var _hint_glow: HintGlow
var _hint_kind_label: Label
var _hint_title: Label
var _hint_text: Label
var _hint_primary: Button
var _hint_secondary: Button
# Três blocos da dica nova: Onde olhar / Por quê / Sua jogada agora.
var _hint_block_panels: Array = []
var _hint_block_bodies: Array = []
# 1.3.1: cartão da dica (para medir a altura), espaço reservado no layout do
# jogo (o tabuleiro encolhe para a dica nunca tampar) e nota da coordenada
# (x, y) exibida apenas na primeira dica da partida.
var _hint_card: PanelContainer = null
var _hint_space: Control = null
var _hint_coord_note: Label = null
var _hint_first_of_game: bool = true
# 1.3.1: diálogo da verificação de atualização (mantido p/ testes).
var _update_dialog: Control = null

# Sobreposição de desafio (conta ou múltipla escolha)
var _challenge_root: Control
var _player_level_badge: Label
var _challenge_level_badge: Label
var _challenge_title: Label
var _challenge_subtitle: Label
var _challenge_back_btn: Button
var _challenge_feedback: Label
var _challenge_hearts: Array = []
var _math_box: VBoxContainer
var _math_prompt: Label
var _answer_label: Label
var _math_check_btn: Button
var _mc_box: VBoxContainer
var _mc_question_label: Label
var _mc_options_box: VBoxContainer
var _mc_buttons: Array = []
var _challenge_mode: String = ""  # "hint_math" | "reveal_mc"
var _challenge_band: int = 1
var _challenge_shown_ms: int = 0
var _math_input: String = ""
var _math_locked: bool = false
var _math_current: Dictionary = {}
var _mc_current: Dictionary = {}
var _mc_locked: bool = false

var _update_toast: Label = null
var _update_toast_timer: Timer = null
var _opening_root: Control = null
var _opening_anim: AnimatedSprite2D = null
var _howto_root: Control = null
var _howto_play_btn: Button = null
# 1.3.1 (regressão corrigida): o Como jogar volta a ser o vídeo aprovado
# (como-jogar-v3: 9 cenas, voz Mayla sincronizada, música baixa) com movimento
# contínuo — o que tinha entrado na 1.3.0 eram slides parados (1 PNG por cena)
# com MP3 por cima. O vídeo final foi convertido para ogv (Theora+Vorbis) e
# embutido; nada de frames estáticos.
var _howto_video: VideoStreamPlayer = null
var _howto_paused: bool = false
var _howto_pause_pos: float = 0.0
# Duração de cada cena da v3 (tabela oficial do vídeo, em segundos).
const HOWTO_DURS := [3.85, 3.13, 2.97, 4.59, 4.57, 4.27, 5.19, 5.09, 3.28]
var _mascote_tex: TextureRect = null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	_rng.randomize()
	_profile = SaveManager.load_data()
	_recent_questions = (_profile.get("recent_question_ids", []) as Array).duplicate()
	_sound = SoundFx.new()
	_sound.name = "SoundFx"
	add_child(_sound)
	_sound.configure(_profile.get("settings", {}))
	_build_home()
	_build_game()
	_build_overlay()
	_build_hint_overlay()
	_build_challenge_overlay()
	_build_profile_overlay()
	_build_settings_overlay()
	_build_terms_overlay()
	_build_opening_overlay()
	_wire_button_sounds(self)
	_apply_font_scale_to_all()
	_sync_board_colorblind()
	_sync_board_colorblind()
	_apply_font_scale_to_all()
	_refresh_profile_header()
	_update_home_progress()
	_show_home()
	_show_opening()
	call_deferred("_start_background_update_check")


## 1.3.2: fonte maior (acessibilidade) aplicada às telas principais e dicas.
func _font_scale() -> float:
	var settings: Dictionary = _profile.get("settings", {})
	return 1.15 if bool(settings.get("large_font", false)) else 1.0

func _apply_font_scale_to_all() -> void:
	var roots: Array = [_home_root, _game_root, _overlay_root, _hint_root,
		_challenge_root, _profile_root, _settings_root, _terms_root, _levels_root]
	for r in roots:
		if r is Control:
			_apply_font_scale(r as Control)

func _apply_font_scale(node: Control) -> void:
	var scale_value: float = _font_scale()
	if node.has_meta("fs_base"):
		var base: int = int(node.get_meta("fs_base"))
		node.add_theme_font_size_override("font_size", int(round(float(base) * scale_value)))
	elif node.has_theme_font_size_override("font_size"):
		var base: int = node.get_theme_font_size("font_size")
		node.set_meta("fs_base", base)
		node.add_theme_font_size_override("font_size", int(round(float(base) * scale_value)))
	for child in node.get_children():
		if child is Control:
			_apply_font_scale(child as Control)

func _sync_board_colorblind() -> void:
	if _board == null:
		return
	var settings: Dictionary = _profile.get("settings", {})
	_board.set_colorblind_mode(bool(settings.get("colorblind", false)))

func _close_update_dialog() -> void:
	if _update_dialog != null and is_instance_valid(_update_dialog):
		var d: Control = _update_dialog
		_update_dialog = null
		d.hide()
		d.queue_free()

func _build_opening_overlay() -> void:
	if _opening_root != null:
		return
	_opening_root = Control.new()
	_opening_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_full_rect(_opening_root)
	# Os quadros da abertura (450x800) já trazem o Prof. Douglas, o gato e o
	# título Miatriz; em 540x960 o scale 1.2 preenche a tela inteira.
	var sf_path := "res://assets/animacoes/abertura/abertura-spriteframes.tres"
	if ResourceLoader.exists(sf_path):
		_opening_anim = AnimatedSprite2D.new()
		_opening_anim.sprite_frames = load(sf_path)
		_opening_anim.animation = "abertura"
		_opening_anim.centered = true
		_opening_anim.position = Vector2(270, 480)
		_opening_anim.scale = Vector2(1.2, 1.2)
		_opening_root.add_child(_opening_anim)
	else:
		var bg := ColorRect.new()
		bg.color = Color(0.16, 0.33, 0.28, 1.0)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_opening_root.add_child(bg)
		var fallback := Label.new()
		fallback.text = "Prof. Douglas apresenta\nMiatriz"
		fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		fallback.add_theme_font_size_override("font_size", 44)
		fallback.add_theme_color_override("font_color", Color.WHITE)
		fallback.position = Vector2(30, 360)
		fallback.size = Vector2(480, 180)
		_opening_root.add_child(fallback)
	# 1.3.2: entrada suave (fade + leve zoom), pulável como antes.
	_opening_root.modulate = Color(1, 1, 1, 0)
	_opening_root.scale = Vector2(1.035, 1.035)
	_opening_root.pivot_offset = Vector2(270, 480)
	var fade_in := create_tween()
	fade_in.set_parallel(true)
	fade_in.tween_property(_opening_root, "modulate:a", 1.0, 0.45).set_ease(Tween.EASE_OUT)
	fade_in.tween_property(_opening_root, "scale", Vector2(1.0, 1.0), 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	# Pílula com "toque para começar" sobre a área clara inferior do quadro.
	var hint := Label.new()
	hint.text = "Toque para começar"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 22)
	hint.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	hint.add_theme_color_override("font_shadow_color", Color(1, 1, 1, 0.65))
	hint.add_theme_constant_override("shadow_offset_y", 2)
	hint.position = Vector2(70, 872)
	hint.size = Vector2(400, 36)
	_opening_root.add_child(hint)
	var skip := AppTheme.make_button("Pular  ›", false, 16)
	skip.custom_minimum_size = Vector2(104, 44)
	skip.position = Vector2(540 - 104 - 14, 16)
	skip.size = Vector2(104, 44)
	skip.pressed.connect(_hide_opening)
	_opening_root.add_child(skip)
	_opening_root.gui_input.connect(_on_opening_input)

func _show_opening() -> void:
	if _opening_root == null:
		return
	_opening_root.visible = true
	_opening_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_opening_root.modulate = Color(1, 1, 1, 1)
	if _opening_anim != null and _opening_anim.sprite_frames != null:
		_opening_anim.stop()
		_opening_anim.frame = 0
		_opening_anim.play("abertura")
	# 30 quadros a 12 fps = 2,5 s; deixa o cartão final por ~1,9 s.
	var tw := create_tween()
	tw.tween_interval(4.4)
	tw.tween_callback(_hide_opening)

func _on_opening_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_hide_opening()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_hide_opening()

func _hide_opening() -> void:
	if _opening_root == null or not _opening_root.visible:
		return
	# Libera toque imediatamente durante o fade-out (não bloqueia cliques).
	_opening_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw_out := create_tween()
	tw_out.tween_property(_opening_root, "modulate:a", 0.0, 0.28)
	tw_out.tween_callback(func() -> void:
		_opening_root.visible = false)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), AppTheme.BG, true)
	# Padrão discreto de patinhas de gato no fundo.
	_draw_paw_pattern()
	# Formas suaves de fundo, desenhadas por código.
	draw_circle(Vector2(size.x * 1.02, -size.y * 0.015), 190.0, Color(0.96, 0.79, 0.67, 0.34))
	draw_circle(Vector2(-size.x * 0.05, size.y * 0.80), 170.0, Color(0.64, 0.82, 0.80, 0.26))
	draw_circle(Vector2(size.x * 0.94, size.y * 0.985), 125.0, Color(0.93, 0.86, 0.55, 0.24))

func _draw_paw_pattern() -> void:
	var step_x: float = 118.0
	var step_y: float = 126.0
	var row := 0
	var y: float = 42.0
	while y < size.y + 80.0:
		var x: float = 34.0 + (step_x * 0.5 if row % 2 else 0.0)
		while x < size.x + 80.0:
			_draw_paw(Vector2(x, y), 1.0, Color(0.55, 0.43, 0.32, 0.055))
			x += step_x
		y += step_y
		row += 1

func _draw_paw(center: Vector2, scale_value: float, color: Color) -> void:
	var pad := Vector2(0, 5) * scale_value
	draw_circle(center + pad, 8.0 * scale_value, color)
	for offset in [Vector2(-10, -5), Vector2(-3.5, -10), Vector2(3.5, -10), Vector2(10, -5)]:
		draw_circle(center + offset * scale_value, 3.6 * scale_value, color)

func _full_rect(node: Control) -> void:
	add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _wire_button_sounds(node: Node) -> void:
	for child in node.get_children():
		if child is Button:
			var button: Button = child
			if not button.pressed.is_connected(_play_button_sound):
				button.pressed.connect(_play_button_sound)
		_wire_button_sounds(child)

func _play_button_sound() -> void:
	if _sound != null:
		_sound.play_button()

# ---------------------------------------------------------------------------
# Construção da interface
# ---------------------------------------------------------------------------

func _build_home() -> void:
	_home_root = MarginContainer.new()
	_full_rect(_home_root)
	_home_root.add_theme_constant_override("margin_left", 32)
	_home_root.add_theme_constant_override("margin_right", 32)
	_home_root.add_theme_constant_override("margin_top", 32)
	_home_root.add_theme_constant_override("margin_bottom", 32)
	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 7)
	_home_root.add_child(vbox)

	# Topo com perfil/avatar e engrenagem de configurações.
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	header.custom_minimum_size = Vector2(0, 66)
	vbox.add_child(header)
	var profile_btn := Button.new()
	profile_btn.flat = true
	profile_btn.focus_mode = Control.FOCUS_NONE
	profile_btn.custom_minimum_size = Vector2(230, 64)
	profile_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_btn.pressed.connect(_open_profile_overlay)
	header.add_child(profile_btn)
	var profile_row := HBoxContainer.new()
	profile_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	profile_row.add_theme_constant_override("separation", 10)
	profile_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	profile_btn.add_child(profile_row)
	_home_avatar = AvatarArt.new()
	_home_avatar.animal = String(_profile.get("avatar", "cat"))
	_home_avatar.frame = String(_profile.get("frame", "teal"))
	_home_avatar.background = String(_profile.get("avatar_bg", "cream"))
	_home_avatar.custom_minimum_size = Vector2(58, 58)
	_home_avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	profile_row.add_child(_home_avatar)
	var name_box := VBoxContainer.new()
	name_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.alignment = BoxContainer.ALIGNMENT_CENTER
	name_box.add_theme_constant_override("separation", -2)
	profile_row.add_child(name_box)
	_home_name_label = Label.new()
	_home_name_label.text = String(_profile.get("player_name", "Jogador"))
	_home_name_label.add_theme_font_size_override("font_size", 21)
	_home_name_label.add_theme_color_override("font_color", AppTheme.INK)
	_home_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_box.add_child(_home_name_label)
	var profile_hint := Label.new()
	profile_hint.text = "Toque para editar perfil"
	profile_hint.add_theme_font_size_override("font_size", 13)
	profile_hint.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	name_box.add_child(profile_hint)
	var settings_btn := Button.new()
	settings_btn.flat = true
	settings_btn.focus_mode = Control.FOCUS_NONE
	settings_btn.custom_minimum_size = Vector2(62, 62)
	settings_btn.tooltip_text = "Configurações"
	settings_btn.pressed.connect(_open_settings_overlay)
	header.add_child(settings_btn)
	var gear := GearArt.new()
	gear.color = AppTheme.INK
	gear.custom_minimum_size = Vector2(38, 38)
	gear.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	gear.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gear.mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_btn.add_child(gear)

	var top_spacer := Control.new()
	top_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	top_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_spacer.size_flags_stretch_ratio = 0.40
	vbox.add_child(top_spacer)

	var cat_wrap := CenterContainer.new()
	cat_wrap.custom_minimum_size = Vector2(0, 92)
	vbox.add_child(cat_wrap)
	var cat := CatArt.new()
	cat.glow = true
	cat.custom_minimum_size = Vector2(92, 92)
	cat.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cat_wrap.add_child(cat)

	var title := Label.new()
	title.text = "Miatriz"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 46)
	title.add_theme_color_override("font_color", AppTheme.INK)
	title.add_theme_color_override("font_shadow_color", Color(0.91, 0.53, 0.35, 0.30))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 4)
	vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Gatos, lógica, coordenadas e um pouquinho de matemática."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	vbox.add_child(subtitle)

	# Resumo curto; o tutorial completo é o botão "Como jogar" (v3 com voz).
	var quick_tip := Label.new()
	quick_tip.text = "Toque: X  •  Duplo toque/segure: gato  •  Arraste: marca/apaga X"
	quick_tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quick_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quick_tip.add_theme_font_size_override("font_size", 14)
	quick_tip.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	vbox.add_child(quick_tip)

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
	_progress_label.add_theme_font_size_override("font_size", 16)
	_progress_label.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	progress_pill.add_child(_progress_label)
	vbox.add_child(progress_pill)

	_play_btn = AppTheme.make_button("Jogar", true, 27)
	_play_btn.custom_minimum_size = Vector2(0, 68)
	_play_btn.pressed.connect(_on_play_pressed)
	vbox.add_child(_play_btn)

	_daily_btn = AppTheme.make_button("Desafio diário", false, 19, AppTheme.TEAL)
	_daily_btn.custom_minimum_size = Vector2(0, 56)
	_daily_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_daily_btn.pressed.connect(_on_daily_pressed)
	vbox.add_child(_daily_btn)

	var how_btn := AppTheme.make_button("Como jogar", false, 19, AppTheme.TEAL)
	how_btn.custom_minimum_size = Vector2(0, 52)
	how_btn.pressed.connect(_show_howto_overlay)
	vbox.add_child(how_btn)

	var levels_btn := AppTheme.make_button("Níveis", false, 19, AppTheme.TEAL)
	levels_btn.custom_minimum_size = Vector2(0, 56)
	levels_btn.pressed.connect(_on_levels_pressed)
	vbox.add_child(levels_btn)
	_levels_btn = levels_btn

	var medal_label := Label.new()
	medal_label.text = MedalRanks.rank_label(int(_profile.get("completed_levels", 0)))
	medal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	medal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	medal_label.add_theme_font_size_override("font_size", 14)
	medal_label.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	vbox.add_child(medal_label)
	_medal_label = medal_label

	# 1.3.2: barra + texto de progresso para a próxima divisão/medalha.
	_medal_progress_panel = PanelContainer.new()
	_medal_progress_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var mp_sb := StyleBoxFlat.new()
	mp_sb.bg_color = AppTheme.SURFACE
	mp_sb.set_corner_radius_all(14)
	mp_sb.border_color = AppTheme.BORDER
	mp_sb.set_border_width_all(1)
	mp_sb.content_margin_left = 14
	mp_sb.content_margin_right = 14
	mp_sb.content_margin_top = 6
	mp_sb.content_margin_bottom = 6
	_medal_progress_panel.add_theme_stylebox_override("panel", mp_sb)
	var mp_vbox := VBoxContainer.new()
	mp_vbox.add_theme_constant_override("separation", 3)
	_medal_progress_panel.add_child(mp_vbox)
	_medal_progress_label = Label.new()
	_medal_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_medal_progress_label.add_theme_font_size_override("font_size", 13)
	_medal_progress_label.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	mp_vbox.add_child(_medal_progress_label)
	_medal_progress_bar = ProgressBar.new()
	_medal_progress_bar.custom_minimum_size = Vector2(300, 12)
	_medal_progress_bar.max_value = 100.0
	_medal_progress_bar.show_percentage = false
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = AppTheme.FIELD
	bar_bg.set_corner_radius_all(6)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = AppTheme.TEAL
	bar_fill.set_corner_radius_all(6)
	_medal_progress_bar.add_theme_stylebox_override("background", bar_bg)
	_medal_progress_bar.add_theme_stylebox_override("fill", bar_fill)
	mp_vbox.add_child(_medal_progress_bar)
	vbox.add_child(_medal_progress_panel)

	# Mascote evolutivo (1.3.0): retângulo de tamanho fixo no VBox; a textura
	# ancora nos pés (pivô em ~97% da altura) e só escala sutilmente por
	# divisão, sem empurrar o layout nem dar "pulo".
	_mascote_tex = TextureRect.new()
	_mascote_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mascote_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mascote_tex.custom_minimum_size = Vector2(176, 190)
	_mascote_tex.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_mascote_tex.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_mascote_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_mascote_tex)
	_mascote_tex.resized.connect(_apply_mascote_transform)
	_update_mascote_sprite()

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
	bottom_spacer.size_flags_stretch_ratio = 0.55
	vbox.add_child(bottom_spacer)

func _build_game() -> void:
	_game_root = MarginContainer.new()
	_game_root.visible = false
	_full_rect(_game_root)
	_game_root.add_theme_constant_override("margin_left", 14)
	_game_root.add_theme_constant_override("margin_right", 14)
	_game_root.add_theme_constant_override("margin_top", 12)
	_game_root.add_theme_constant_override("margin_bottom", 12)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_game_root.add_child(vbox)

	# Barra superior: início, nível e corações.
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.custom_minimum_size = Vector2(0, 54)
	vbox.add_child(top)
	var home_btn := AppTheme.make_button("Início", false, 16)
	home_btn.custom_minimum_size = Vector2(80, 46)
	home_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	home_btn.pressed.connect(_on_home_pressed)
	top.add_child(home_btn)
	# Engrenagem durante o jogo (1.3.1): abre as mesmas Configurações em
	# overlay; fechar devolve a partida exatamente do mesmo ponto.
	var gear_btn := Button.new()
	gear_btn.name = "GameGearButton"
	gear_btn.tooltip_text = "Configurações"
	gear_btn.custom_minimum_size = Vector2(46, 46)
	gear_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gear_btn.focus_mode = Control.FOCUS_NONE
	var gear_sb := StyleBoxFlat.new()
	gear_sb.bg_color = AppTheme.SURFACE
	gear_sb.set_corner_radius_all(14)
	gear_sb.border_color = AppTheme.BORDER
	gear_sb.set_border_width_all(2)
	gear_btn.add_theme_stylebox_override("normal", gear_sb)
	var gear_sb_hover := gear_sb.duplicate()
	gear_sb_hover.bg_color = AppTheme.FIELD
	gear_btn.add_theme_stylebox_override("hover", gear_sb_hover)
	var gear_sb_pressed := gear_sb.duplicate()
	gear_sb_pressed.bg_color = AppTheme.FIELD
	gear_btn.add_theme_stylebox_override("pressed", gear_sb_pressed)
	var gear_icon := GearArt.new()
	gear_icon.custom_minimum_size = Vector2(30, 30)
	gear_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gear_btn.add_child(gear_icon)
	gear_btn.pressed.connect(_on_game_gear_pressed)
	top.add_child(gear_btn)
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.alignment = BoxContainer.ALIGNMENT_CENTER
	title_box.add_theme_constant_override("separation", -1)
	top.add_child(title_box)
	_level_label = Label.new()
	_level_label.text = "Nível 1"
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_label.add_theme_font_size_override("font_size", 26)
	_level_label.add_theme_color_override("font_color", AppTheme.INK)
	_level_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_box.add_child(_level_label)
	_size_label = Label.new()
	_size_label.text = "Tabuleiro 5x5"
	_size_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_size_label.add_theme_font_size_override("font_size", 14)
	_size_label.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	_size_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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

	# Faixa de pontuação e lembrete dos gestos.
	var hud_panel := PanelContainer.new()
	var hud_sb := StyleBoxFlat.new()
	hud_sb.bg_color = Color(1, 0.99, 0.97, 0.78)
	hud_sb.set_corner_radius_all(14)
	hud_sb.border_color = AppTheme.BORDER
	hud_sb.set_border_width_all(1)
	hud_sb.content_margin_left = 12
	hud_sb.content_margin_right = 12
	hud_sb.content_margin_top = 5
	hud_sb.content_margin_bottom = 5
	hud_panel.add_theme_stylebox_override("panel", hud_sb)
	vbox.add_child(hud_panel)
	var hud_row := HBoxContainer.new()
	hud_row.add_theme_constant_override("separation", 10)
	hud_panel.add_child(hud_row)
	_score_label = Label.new()
	_score_label.text = "Pontos: 0"
	_score_label.add_theme_font_size_override("font_size", 15)
	_score_label.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	hud_row.add_child(_score_label)
	var hud_sep := Label.new()
	hud_sep.text = "•"
	hud_sep.add_theme_font_size_override("font_size", 15)
	hud_sep.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	hud_row.add_child(hud_sep)
	var gesture_label := Label.new()
	gesture_label.text = "Toque = X • Dois toques/Segure = gato • Arraste marca/apaga X"
	gesture_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gesture_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gesture_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gesture_label.add_theme_font_size_override("font_size", 13)
	gesture_label.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	hud_row.add_child(gesture_label)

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
	_board.single_tapped.connect(_on_single_tapped)
	_board.double_tapped.connect(_on_double_tapped)
	_board.long_pressed.connect(_on_long_pressed)
	_board.drag_begin.connect(_on_drag_begin)
	_board.drag_cells.connect(_on_drag_cells)
	_board.drag_finished.connect(_on_drag_finished)
	aspect.add_child(_board)

	# Painel de mensagens.
	var hint_panel := PanelContainer.new()
	hint_panel.custom_minimum_size = Vector2(0, 84)
	AppTheme.style_panel(hint_panel, AppTheme.SURFACE, 20, AppTheme.BORDER, 2, true, 16, 10)
	vbox.add_child(hint_panel)
	_hint_label = Label.new()
	_hint_label.text = _default_tip()
	_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_hint_label.add_theme_font_size_override("font_size", 18)
	_hint_label.add_theme_color_override("font_color", AppTheme.INK)
	_hint_label.add_theme_constant_override("line_spacing", 2)
	hint_panel.add_child(_hint_label)

	# Botões principais.
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	vbox.add_child(actions)
	_hint_btn = AppTheme.make_button("Dica", true, 18)
	_hint_btn.custom_minimum_size = Vector2(0, 62)
	_hint_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_btn.pressed.connect(_on_hint_pressed)
	actions.add_child(_hint_btn)
	_reveal_btn = AppTheme.make_button("Revelar", true, 18, AppTheme.TEAL)
	_reveal_btn.custom_minimum_size = Vector2(0, 62)
	_reveal_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reveal_btn.pressed.connect(_on_reveal_pressed)
	actions.add_child(_reveal_btn)
	_undo_btn = AppTheme.make_button("Desfazer", false, 18)
	_undo_btn.custom_minimum_size = Vector2(0, 62)
	_undo_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_undo_btn.pressed.connect(_on_undo_pressed)
	actions.add_child(_undo_btn)
	var restart_btn := AppTheme.make_button("Reiniciar", false, 18)
	restart_btn.custom_minimum_size = Vector2(0, 62)
	restart_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	restart_btn.pressed.connect(_on_restart_pressed)
	actions.add_child(restart_btn)

	# Espaço reservado para o cartão de dica (1.3.1): invisível por padrão;
	# quando a dica abre, o tabuleiro encolhe e o cartão nunca o tampa.
	_hint_space = Control.new()
	_hint_space.visible = false
	_hint_space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(_hint_space)

func _build_overlay() -> void:
	_overlay_root = Control.new()
	_overlay_root.visible = false
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_full_rect(_overlay_root)
	var dim := ColorRect.new()
	dim.color = Color(0.18, 0.14, 0.11, 0.58)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	_overlay_root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	margin.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(440, 0)
	AppTheme.style_panel(card, AppTheme.SURFACE, 28, AppTheme.BORDER, 2, true, 24, 20)
	center.add_child(card)
	var cv := VBoxContainer.new()
	cv.alignment = BoxContainer.ALIGNMENT_CENTER
	cv.add_theme_constant_override("separation", 9)
	card.add_child(cv)

	var cat_wrap := CenterContainer.new()
	cv.add_child(cat_wrap)
	var cat := CatArt.new()
	cat.glow = true
	cat.custom_minimum_size = Vector2(104, 104)
	cat_wrap.add_child(cat)

	_overlay_title = Label.new()
	_overlay_title.text = "Parabéns!"
	_overlay_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_title.add_theme_font_size_override("font_size", 38)
	_overlay_title.add_theme_color_override("font_color", AppTheme.ACCENT_DARK)
	cv.add_child(_overlay_title)

	_overlay_subtitle = Label.new()
	_overlay_subtitle.text = ""
	_overlay_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_subtitle.add_theme_font_size_override("font_size", 19)
	_overlay_subtitle.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	cv.add_child(_overlay_subtitle)

	_overlay_stats_label = Label.new()
	_overlay_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_overlay_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_overlay_stats_label.add_theme_font_size_override("font_size", 16)
	_overlay_stats_label.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	cv.add_child(_overlay_stats_label)

	_coords_panel = PanelContainer.new()
	AppTheme.style_panel(_coords_panel, AppTheme.FIELD, 18, AppTheme.BORDER, 0, false, 16, 10)
	cv.add_child(_coords_panel)
	var cpv := VBoxContainer.new()
	cpv.add_theme_constant_override("separation", 4)
	_coords_panel.add_child(cpv)
	var coords_title := Label.new()
	coords_title.text = "Coordenadas dos gatos — (coluna, linha)"
	coords_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coords_title.add_theme_font_size_override("font_size", 15)
	coords_title.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	cpv.add_child(coords_title)
	_coords_label = Label.new()
	_coords_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coords_label.add_theme_font_size_override("font_size", 18)
	_coords_label.add_theme_color_override("font_color", AppTheme.INK)
	_coords_label.add_theme_constant_override("line_spacing", 2)
	cpv.add_child(_coords_label)

	_overlay_primary = AppTheme.make_button("Próximo nível", true, 23)
	_overlay_primary.custom_minimum_size = Vector2(0, 62)
	_overlay_primary.pressed.connect(_on_overlay_primary_pressed)
	cv.add_child(_overlay_primary)
	_overlay_secondary = AppTheme.make_button("Voltar ao início", false, 19)
	_overlay_secondary.custom_minimum_size = Vector2(0, 52)
	_overlay_secondary.pressed.connect(_on_overlay_secondary_pressed)
	cv.add_child(_overlay_secondary)

func _build_hint_overlay() -> void:
	_hint_root = Control.new()
	_hint_root.visible = false
	_hint_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_full_rect(_hint_root)
	var dim := ColorRect.new()
	# 1.3.1: escurecimento mais leve — o tabuleiro encolhe e continua bem
	# visível junto com a dica (casa destacada + texto ao mesmo tempo).
	dim.color = Color(0.15, 0.11, 0.09, 0.35)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_hint_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hint_glow = HintGlow.new()
	_hint_glow.board = _board
	_hint_root.add_child(_hint_glow)
	_hint_glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 22)
	_hint_root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vbox := VBoxContainer.new()
	vbox.alignment = BoxContainer.ALIGNMENT_END
	margin.add_child(vbox)
	var card := PanelContainer.new()
	card.size_flags_vertical = Control.SIZE_SHRINK_END
	AppTheme.style_panel(card, AppTheme.SURFACE, 26, Color("#F0DFC8"), 2, true, 20, 16)
	vbox.add_child(card)
	_hint_card = card
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	card.add_child(cv)

	_hint_kind_label = Label.new()
	_hint_kind_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_kind_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_hint_kind_label.add_theme_font_size_override("font_size", 13)
	_hint_kind_label.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	var kind_sb := StyleBoxFlat.new()
	kind_sb.bg_color = AppTheme.TEAL_LIGHT
	kind_sb.set_corner_radius_all(12)
	kind_sb.content_margin_left = 10
	kind_sb.content_margin_right = 10
	kind_sb.content_margin_top = 4
	kind_sb.content_margin_bottom = 4
	_hint_kind_label.add_theme_stylebox_override("normal", kind_sb)
	cv.add_child(_hint_kind_label)

	_hint_title = Label.new()
	_hint_title.text = "Dica explicada"
	_hint_title.add_theme_font_size_override("font_size", 25)
	_hint_title.add_theme_color_override("font_color", AppTheme.INK)
	cv.add_child(_hint_title)
	# Nota da coordenada (1.3.1): convenção (x, y) ensinada de forma curta na
	# primeira dica de cada partida.
	_hint_coord_note = Label.new()
	_hint_coord_note.text = "Coordenada (x, y): x = coluna (→), y = linha (↓). Ex.: (3, 5) = coluna 3, linha 5. Casa livre = casa que ainda pode receber gato."
	_hint_coord_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_coord_note.add_theme_font_size_override("font_size", 13)
	_hint_coord_note.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	_hint_coord_note.visible = false
	cv.add_child(_hint_coord_note)

	# Texto completo legado: fica oculto, mas continua disponível para testes
	# e para qualquer fluxo que leia _hint_text.text.
	_hint_text = Label.new()
	_hint_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint_text.add_theme_font_size_override("font_size", 18)
	_hint_text.add_theme_color_override("font_color", AppTheme.INK)
	_hint_text.add_theme_constant_override("line_spacing", 2)
	_hint_text.visible = false
	cv.add_child(_hint_text)

	# Dica nova em 3 blocos (Onde olhar / Por quê / Sua jogada agora).
	# 1.3.1: sem rolagem — textos curtos e cartão dimensionado pelo conteúdo.
	var blocks_box := VBoxContainer.new()
	blocks_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	blocks_box.add_theme_constant_override("separation", 7)
	cv.add_child(blocks_box)
	var block_titles := ["ONDE OLHAR", "POR QUÊ", "SUA JOGADA AGORA"]
	for block_i in range(3):
		var block_panel := PanelContainer.new()
		var block_sb := StyleBoxFlat.new()
		block_sb.bg_color = Color(0.985, 0.965, 0.915, 1.0) if block_i != 1 else Color(0.93, 0.965, 0.95, 1.0)
		block_sb.set_corner_radius_all(14)
		block_sb.set_border_width_all(1)
		block_sb.border_color = Color(AppTheme.TEAL_DARK, 0.16)
		block_sb.content_margin_left = 11
		block_sb.content_margin_right = 11
		block_sb.content_margin_top = 8
		block_sb.content_margin_bottom = 9
		block_panel.add_theme_stylebox_override("panel", block_sb)
		blocks_box.add_child(block_panel)
		var block_vbox := VBoxContainer.new()
		block_vbox.add_theme_constant_override("separation", 2)
		block_panel.add_child(block_vbox)
		var block_head := Label.new()
		block_head.text = block_titles[block_i]
		block_head.add_theme_font_size_override("font_size", 12)
		block_head.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
		block_head.add_theme_constant_override("letter_spacing", 1)
		block_vbox.add_child(block_head)
		var block_body := Label.new()
		block_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		block_body.add_theme_font_size_override("font_size", 15)
		block_body.add_theme_color_override("font_color", AppTheme.INK)
		block_body.add_theme_constant_override("line_spacing", 1)
		block_vbox.add_child(block_body)
		_hint_block_panels.append(block_panel)
		_hint_block_bodies.append(block_body)

	var hint_buttons := HBoxContainer.new()
	hint_buttons.add_theme_constant_override("separation", 8)
	cv.add_child(hint_buttons)
	_hint_primary = AppTheme.make_button("Aplicar automaticamente", true, 16)
	_hint_primary.custom_minimum_size = Vector2(0, 56)
	_hint_primary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_primary.size_flags_stretch_ratio = 1.35
	_hint_primary.pressed.connect(_on_hint_primary_pressed)
	hint_buttons.add_child(_hint_primary)
	_hint_secondary = AppTheme.make_button("Fechar sem aplicar", false, 14)
	_hint_secondary.custom_minimum_size = Vector2(0, 56)
	_hint_secondary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hint_secondary.size_flags_stretch_ratio = 1.0
	_hint_secondary.pressed.connect(_on_hint_secondary_pressed)
	hint_buttons.add_child(_hint_secondary)

func _build_profile_overlay() -> void:
	_profile_root = Control.new()
	_profile_root.visible = false
	_profile_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_full_rect(_profile_root)
	var dim := ColorRect.new()
	dim.color = Color(0.16, 0.12, 0.10, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_profile_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	_profile_root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	margin.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(470, 0)
	AppTheme.style_panel(card, AppTheme.SURFACE, 28, AppTheme.BORDER, 2, true, 22, 18)
	center.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 9)
	var pscroll := ScrollContainer.new()
	pscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pscroll.custom_minimum_size = Vector2(0, 780)
	card.add_child(pscroll)
	pscroll.add_child(cv)

	var title := Label.new()
	title.text = "Seu perfil"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", AppTheme.INK)
	cv.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "Escolha um nome, um bichinho e uma moldura. Tudo fica salvo no aparelho."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.add_theme_font_size_override("font_size", 15)
	subtitle.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	cv.add_child(subtitle)

	var preview_wrap := CenterContainer.new()
	preview_wrap.custom_minimum_size = Vector2(0, 112)
	cv.add_child(preview_wrap)
	_profile_preview = AvatarArt.new()
	_profile_preview.custom_minimum_size = Vector2(104, 104)
	preview_wrap.add_child(_profile_preview)

	var name_caption := Label.new()
	name_caption.text = "Nome do jogador"
	name_caption.add_theme_font_size_override("font_size", 15)
	name_caption.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	cv.add_child(name_caption)
	_name_edit = LineEdit.new()
	_name_edit.max_length = 24
	_name_edit.placeholder_text = "Digite seu nome"
	_name_edit.custom_minimum_size = Vector2(0, 52)
	_name_edit.add_theme_font_size_override("font_size", 20)
	_name_edit.add_theme_color_override("font_color", AppTheme.INK)
	_name_edit.add_theme_color_override("font_placeholder_color", AppTheme.INK_SOFT)
	_name_edit.add_theme_color_override("caret_color", AppTheme.TEAL_DARK)
	var edit_sb := StyleBoxFlat.new()
	edit_sb.bg_color = AppTheme.FIELD
	edit_sb.set_corner_radius_all(14)
	edit_sb.border_color = AppTheme.BORDER
	edit_sb.set_border_width_all(2)
	edit_sb.content_margin_left = 14
	edit_sb.content_margin_right = 14
	_name_edit.add_theme_stylebox_override("normal", edit_sb)
	var edit_focus := edit_sb.duplicate()
	edit_focus.border_color = AppTheme.TEAL
	edit_focus.set_border_width_all(2)
	_name_edit.add_theme_stylebox_override("focus", edit_focus)
	_name_edit.add_theme_stylebox_override("read_only", edit_sb)
	_name_edit.text_changed.connect(_on_name_changed)
	cv.add_child(_name_edit)

	var animal_caption := Label.new()
	animal_caption.text = "Bichinho do avatar"
	animal_caption.add_theme_font_size_override("font_size", 15)
	animal_caption.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	cv.add_child(animal_caption)
	var animal_grid := GridContainer.new()
	animal_grid.columns = 3
	animal_grid.add_theme_constant_override("h_separation", 8)
	animal_grid.add_theme_constant_override("v_separation", 8)
	cv.add_child(animal_grid)
	for animal_id in AvatarArt.ANIMALS:
		var btn := AppTheme.make_button(String(AvatarArt.ANIMAL_NAMES[animal_id]), false, 16)
		btn.custom_minimum_size = Vector2(0, 48)
		btn.toggle_mode = true
		btn.set_meta("animal", animal_id)
		btn.pressed.connect(_on_avatar_chosen.bind(animal_id))
		animal_grid.add_child(btn)
		_avatar_choice_buttons.append(btn)

	var frame_caption := Label.new()
	frame_caption.text = "Cor da moldura"
	frame_caption.add_theme_font_size_override("font_size", 15)
	frame_caption.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	cv.add_child(frame_caption)
	var frame_row := HBoxContainer.new()
	frame_row.alignment = BoxContainer.ALIGNMENT_CENTER
	frame_row.add_theme_constant_override("separation", 10)
	cv.add_child(frame_row)
	for frame_id in AvatarArt.FRAMES:
		var fbtn := Button.new()
		fbtn.toggle_mode = true
		fbtn.focus_mode = Control.FOCUS_NONE
		fbtn.custom_minimum_size = Vector2(46, 46)
		fbtn.set_meta("frame", frame_id)
		var col: Color = AvatarArt.FRAME_COLORS[frame_id]
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.set_corner_radius_all(23)
		sb.border_color = Color.WHITE
		sb.set_border_width_all(3)
		fbtn.add_theme_stylebox_override("normal", sb)
		var sb_pressed := sb.duplicate()
		sb_pressed.border_color = AppTheme.INK
		sb_pressed.set_border_width_all(4)
		fbtn.add_theme_stylebox_override("pressed", sb_pressed)
		fbtn.add_theme_stylebox_override("hover", sb_pressed)
		fbtn.pressed.connect(_on_frame_chosen.bind(frame_id))
		frame_row.add_child(fbtn)
		_frame_choice_buttons.append(fbtn)

	var bg_caption := Label.new()
	bg_caption.text = "Cor do fundo do bichinho"
	bg_caption.add_theme_font_size_override("font_size", 15)
	bg_caption.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	cv.add_child(bg_caption)
	var bg_row := HBoxContainer.new()
	bg_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bg_row.add_theme_constant_override("separation", 10)
	cv.add_child(bg_row)
	for bg_id in AvatarArt.BACKGROUNDS:
		var cbtn := Button.new()
		cbtn.toggle_mode = true
		cbtn.focus_mode = Control.FOCUS_NONE
		cbtn.custom_minimum_size = Vector2(46, 46)
		cbtn.set_meta("bg", bg_id)
		var sb := StyleBoxFlat.new()
		sb.bg_color = AvatarArt.BACKGROUND_COLORS[bg_id]
		sb.set_corner_radius_all(23)
		sb.border_color = Color.WHITE
		sb.set_border_width_all(3)
		cbtn.add_theme_stylebox_override("normal", sb)
		var sb_pressed := sb.duplicate()
		sb_pressed.border_color = AppTheme.INK
		sb_pressed.set_border_width_all(4)
		cbtn.add_theme_stylebox_override("pressed", sb_pressed)
		cbtn.add_theme_stylebox_override("hover", sb_pressed)
		cbtn.pressed.connect(_on_background_chosen.bind(bg_id))
		bg_row.add_child(cbtn)
		_bg_choice_buttons.append(cbtn)

	var medal_caption := Label.new()
	medal_caption.text = "Medalha atual"
	medal_caption.add_theme_font_size_override("font_size", 15)
	medal_caption.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	cv.add_child(medal_caption)
	var medal_label := Label.new()
	medal_label.text = MedalRanks.rank_label(int(_profile.get("completed_levels", 0)))
	medal_label.add_theme_font_size_override("font_size", 20)
	medal_label.add_theme_color_override("font_color", AppTheme.ACCENT_DARK)
	cv.add_child(medal_label)
	var share_conquest_btn := AppTheme.make_button("Compartilhar conquista", false, 18)
	share_conquest_btn.custom_minimum_size = Vector2(0, 50)
	share_conquest_btn.pressed.connect(_on_share_conquest_pressed)
	cv.add_child(share_conquest_btn)

	_profile_status = Label.new()
	_profile_status.text = ""
	_profile_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_profile_status.add_theme_font_size_override("font_size", 14)
	_profile_status.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	cv.add_child(_profile_status)
	var done_btn := AppTheme.make_button("Concluído", true, 21)
	done_btn.custom_minimum_size = Vector2(0, 56)
	done_btn.pressed.connect(_close_profile_overlay)
	cv.add_child(done_btn)

func _build_settings_overlay() -> void:
	_settings_root = Control.new()
	_settings_root.visible = false
	_settings_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_full_rect(_settings_root)
	var dim := ColorRect.new()
	dim.color = Color(0.16, 0.12, 0.10, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 24)
	_settings_root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	margin.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(468, 0)
	AppTheme.style_panel(card, AppTheme.SURFACE, 28, AppTheme.BORDER, 2, true, 22, 18)
	center.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	card.add_child(cv)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	cv.add_child(header)
	var title := Label.new()
	title.text = "Configurações"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", AppTheme.INK)
	header.add_child(title)
	var close_btn := AppTheme.make_button("Fechar", false, 16)
	close_btn.custom_minimum_size = Vector2(92, 44)
	close_btn.pressed.connect(_close_settings_overlay)
	header.add_child(close_btn)

	_music_switch = _make_setting_row(cv, "Música de fundo suave")
	_sounds_switch = _make_setting_row(cv, "Sons dos toques e acertos")
	_vibration_switch = _make_setting_row(cv, "Vibrar ao errar ou perder vida")
	_colorblind_switch = _make_setting_row(cv, "Modo daltônico (letras nas regiões)")
	_music_switch.toggled.connect(_on_setting_toggled.bind("music"))
	_sounds_switch.toggled.connect(_on_setting_toggled.bind("sounds"))
	_vibration_switch.toggled.connect(_on_setting_toggled.bind("vibration"))
	_colorblind_switch.toggled.connect(_on_setting_toggled.bind("colorblind"))
	var font_row := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = AppTheme.FIELD
	fsb.set_corner_radius_all(16)
	fsb.border_color = AppTheme.BORDER
	fsb.set_border_width_all(1)
	fsb.content_margin_left = 16
	fsb.content_margin_right = 12
	fsb.content_margin_top = 8
	fsb.content_margin_bottom = 8
	font_row.add_theme_stylebox_override("panel", fsb)
	cv.add_child(font_row)
	var font_hbox := HBoxContainer.new()
	font_hbox.add_theme_constant_override("separation", 10)
	font_row.add_child(font_hbox)
	var font_lbl := Label.new()
	font_lbl.text = "Tamanho da fonte"
	font_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	font_lbl.add_theme_font_size_override("font_size", 17)
	font_lbl.add_theme_color_override("font_color", AppTheme.INK)
	font_hbox.add_child(font_lbl)
	_font_btn = AppTheme.make_toggle_button("Normal", 16)
	_font_btn.custom_minimum_size = Vector2(110, 40)
	_font_btn.toggled.connect(_on_font_toggled)
	font_hbox.add_child(_font_btn)

	# Rádio: próxima/anterior e volume separado (preferência salva).
	var radio_panel := PanelContainer.new()
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = AppTheme.FIELD
	rsb.set_corner_radius_all(16)
	rsb.border_color = AppTheme.BORDER
	rsb.set_border_width_all(1)
	rsb.content_margin_left = 14
	rsb.content_margin_right = 14
	rsb.content_margin_top = 10
	rsb.content_margin_bottom = 10
	radio_panel.add_theme_stylebox_override("panel", rsb)
	cv.add_child(radio_panel)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	radio_panel.add_child(rv)
	var radio_title := Label.new()
	radio_title.text = "Rádio do jogo"
	radio_title.add_theme_font_size_override("font_size", 17)
	radio_title.add_theme_color_override("font_color", AppTheme.INK)
	rv.add_child(radio_title)
	_radio_track_label = Label.new()
	_radio_track_label.text = "Faixa: —"
	_radio_track_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_radio_track_label.add_theme_font_size_override("font_size", 13)
	_radio_track_label.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	rv.add_child(_radio_track_label)
	var radio_row := HBoxContainer.new()
	radio_row.add_theme_constant_override("separation", 8)
	rv.add_child(radio_row)
	var prev_btn := AppTheme.make_button("◀ Anterior", false, 15)
	prev_btn.custom_minimum_size = Vector2(0, 44)
	prev_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev_btn.pressed.connect(_on_radio_prev_pressed)
	radio_row.add_child(prev_btn)
	var next_btn := AppTheme.make_button("Próxima ▶", false, 15)
	next_btn.custom_minimum_size = Vector2(0, 44)
	next_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_btn.pressed.connect(_on_radio_next_pressed)
	radio_row.add_child(next_btn)
	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 10)
	rv.add_child(vol_row)
	var vol_lbl := Label.new()
	vol_lbl.text = "Volume"
	vol_lbl.add_theme_font_size_override("font_size", 14)
	vol_lbl.add_theme_color_override("font_color", AppTheme.INK)
	vol_row.add_child(vol_lbl)
	_radio_volume_slider = HSlider.new()
	_radio_volume_slider.min_value = 0
	_radio_volume_slider.max_value = 100
	_radio_volume_slider.step = 1
	_radio_volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_radio_volume_slider.custom_minimum_size = Vector2(0, 36)
	_radio_volume_slider.value_changed.connect(_on_radio_volume_changed)
	vol_row.add_child(_radio_volume_slider)

	var share_btn := AppTheme.make_button("Compartilhar com amigos", true, 19, AppTheme.TEAL)
	share_btn.custom_minimum_size = Vector2(0, 56)
	share_btn.pressed.connect(_on_share_pressed)
	cv.add_child(share_btn)
	var terms_btn := AppTheme.make_button("Termos e privacidade", false, 18)
	terms_btn.custom_minimum_size = Vector2(0, 50)
	terms_btn.pressed.connect(_open_terms_overlay)
	cv.add_child(terms_btn)
	var update_btn := AppTheme.make_button("Verificar atualização", false, 18)
	update_btn.custom_minimum_size = Vector2(0, 50)
	update_btn.pressed.connect(_on_check_update_pressed)
	cv.add_child(update_btn)
	_settings_status = Label.new()
	_settings_status.text = ""
	_settings_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_settings_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_settings_status.add_theme_font_size_override("font_size", 14)
	_settings_status.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	cv.add_child(_settings_status)
	var version := Label.new()
	version.text = "Miatriz • versão %s" % APP_VERSION
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	version.add_theme_font_size_override("font_size", 13)
	version.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	cv.add_child(version)

func _make_setting_row(parent: Node, text_value: String) -> CheckButton:
	var row := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = AppTheme.FIELD
	sb.set_corner_radius_all(16)
	sb.border_color = AppTheme.BORDER
	sb.set_border_width_all(1)
	sb.content_margin_left = 16
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	row.add_theme_stylebox_override("panel", sb)
	parent.add_child(row)
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	row.add_child(hbox)
	var label := Label.new()
	label.text = text_value
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", AppTheme.INK)
	hbox.add_child(label)
	var switch := CheckButton.new()
	switch.focus_mode = Control.FOCUS_NONE
	switch.custom_minimum_size = Vector2(64, 38)
	hbox.add_child(switch)
	return switch

func _build_terms_overlay() -> void:
	_terms_root = Control.new()
	_terms_root.visible = false
	_terms_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_full_rect(_terms_root)
	var dim := ColorRect.new()
	dim.color = Color(0.14, 0.10, 0.08, 0.70)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_terms_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_top", 46)
	margin.add_theme_constant_override("margin_bottom", 30)
	_terms_root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	AppTheme.style_panel(card, AppTheme.SURFACE, 26, AppTheme.BORDER, 2, true, 22, 18)
	margin.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 10)
	card.add_child(cv)
	var title := Label.new()
	title.text = "Termos e privacidade"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", AppTheme.INK)
	cv.add_child(title)
	_terms_scroll = ScrollContainer.new()
	_terms_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_terms_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cv.add_child(_terms_scroll)
	_terms_label = Label.new()
	_terms_label.text = _terms_text()
	_terms_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_terms_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_terms_label.add_theme_font_size_override("font_size", 16)
	_terms_label.add_theme_color_override("font_color", AppTheme.INK)
	_terms_scroll.add_child(_terms_label)
	var close_btn := AppTheme.make_button("Voltar às configurações", true, 19)
	close_btn.custom_minimum_size = Vector2(0, 54)
	close_btn.pressed.connect(_close_terms_overlay)
	cv.add_child(close_btn)

func _terms_text() -> String:
	return "O Miatriz é um jogo educativo local, feito por código e com arte e sons próprios.\n\n" \
		+ "1. Sem coleta de dados: o jogo não envia nome, respostas, progresso ou qualquer informação para a internet.\n" \
		+ "2. Internet só para atualização: o APK usa a permissão de internet apenas para consultar, quando o jogador tocar em 'Verificar atualização', o arquivo update.json publicado no repositório do projeto e saber se existe uma versão mais nova. Nenhum dado pessoal é enviado.\n" \
		+ "3. Sem anúncios e sem rastreamento: o jogo não mostra propaganda e não usa serviços de rastreamento.\n" \
		+ "4. Salvamento no aparelho: nível, partida em andamento, vidas, perfil, avatar, configurações, desafio diário, medalhas e estatísticas ficam apenas em um arquivo JSON local do próprio jogo.\n" \
		+ "5. Desafios: dicas explicadas e revelação de gato usam contas e perguntas de matemática. Errar uma resposta pode custar um coração, como no jogo; acertar libera o conteúdo.\n" \
		+ "6. Compartilhar: o botão copia um texto próprio do jogo para a área de transferência. O cartão de conquista é salvo como imagem no aparelho para você compartilhar no story.\n" \
		+ "7. Conteúdo: perguntas, sons, desenhos e código foram produzidos para este projeto, sem copiar bancos de perguntas, imagens ou áudios de terceiros.\n" \
		+ "8. Uso: o jogo é oferecido como está, para estudo e entretenimento. O progresso pode ser apagado pelos dados do aplicativo ou ao desinstalar.\n\n" \
		+ "Versão %s." % APP_VERSION

func _build_levels_overlay() -> void:
	if _levels_root != null:
		return
	_levels_root = Control.new()
	_levels_root.visible = false
	_levels_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_full_rect(_levels_root)
	var dim := ColorRect.new()
	dim.color = Color(0.16, 0.12, 0.10, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_levels_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 34)
	margin.add_theme_constant_override("margin_bottom", 24)
	_levels_root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	margin.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(400, 0)
	AppTheme.style_panel(card, AppTheme.SURFACE, 28, AppTheme.BORDER, 2, true, 22, 18)
	center.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	card.add_child(cv)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	cv.add_child(header)
	var title := Label.new()
	title.text = "Níveis"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", AppTheme.INK)
	header.add_child(title)
	var close_btn := AppTheme.make_button("Fechar", false, 16)
	close_btn.custom_minimum_size = Vector2(92, 44)
	close_btn.pressed.connect(_close_levels_overlay)
	header.add_child(close_btn)
	var list_label := Label.new()
	list_label.text = "Toque em um nível para jogar ou rejogar. Estrelas = corações que sobraram."
	list_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list_label.add_theme_font_size_override("font_size", 14)
	list_label.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	cv.add_child(list_label)
	# 1.3.2: grade com rolagem vertical até o nível mais alto liberado.
	var sc := ScrollContainer.new()
	sc.name = "LevelsScroll"
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	sc.custom_minimum_size = Vector2(460, 560)
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cv.add_child(sc)
	var grid := GridContainer.new()
	grid.name = "LevelsGrid"
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	sc.add_child(grid)
	for entry_variant in LevelSelection.build_list(_profile):
		var entry: Dictionary = entry_variant
		var lvl: int = int(entry["level"])
		var btn := AppTheme.make_button("Nível %d • %dx%d" % [lvl, int(entry["size"]), int(entry["size"])], false, 15)
		btn.custom_minimum_size = Vector2(0, 56)
		var stars: int = SaveManager.stars_for_level(_profile, lvl)
		var status: String = ""
		if stars > 0:
			status = "\n" + "★".repeat(stars) + "☆".repeat(3 - stars)
		elif bool(entry["completed"]):
			status = "\nConcluído"
		elif bool(entry["current"]):
			status = "\nAtual"
		btn.text = String(btn.text) + status
		btn.pressed.connect(_on_level_selected.bind(lvl))
		grid.add_child(btn)

## Início de cada cena do vídeo oficial (soma das durações aprovadas).
func _howto_scene_start(scene_index: int) -> float:
	var t: float = 0.0
	for k in range(clampi(scene_index, 0, 8)):
		t += float(HOWTO_DURS[k])
	return t

func _show_howto_overlay() -> void:
	_build_howto_v3()
	if _howto_root == null:
		return
	_howto_root.visible = true
	_howto_paused = false
	if _sound != null:
		_sound.start_music()
		_sound.set_music_ducked(true)
	if _howto_video != null:
		_howto_video.stream_position = 0.0
		_howto_video.play()
	if _howto_play_btn != null:
		_howto_play_btn.text = "Pausar"

## Player "Como jogar" v3 oficial: vídeo completo (9 cenas com movimento
## contínuo, voz Mayla sincronizada e música baixa já mixadas), com ducking do
## rádio do jogo durante a exibição.
func _build_howto_v3() -> void:
	if _howto_root != null:
		return
	_howto_root = Control.new()
	_howto_root.visible = false
	_howto_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_full_rect(_howto_root)
	var dim := ColorRect.new()
	dim.color = Color(0.10, 0.08, 0.06, 0.80)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_howto_root.add_child(dim)
	dim.gui_input.connect(_on_howto_dim_input)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_howto_root.add_child(center)
	var card := PanelContainer.new()
	AppTheme.style_panel(card, AppTheme.SURFACE, 26, AppTheme.BORDER, 2, true, 14, 14)
	card.custom_minimum_size = Vector2(392, 0)
	center.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 9)
	card.add_child(cv)
	# O vídeo aprovado (720x1280) ocupa a área do antigo slide.
	_howto_video = VideoStreamPlayer.new()
	_howto_video.custom_minimum_size = Vector2(360, 640)
	# 1.3.1: expand obrigatório — sem ele o vídeo 720x1280 é desenhado no
	# tamanho nativo, cortado e por cima do cartão/botões.
	_howto_video.expand = true
	_howto_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cv.add_child(_howto_video)
	# Legenda de coordenadas (1.3.1, revisão do aluno de 14 anos): o vídeo
	# aprovado não muda, mas o overlay já avisa a convenção das dicas.
	var howto_coord := Label.new()
	howto_coord.text = "As dicas mostram a casa como (x, y): x = coluna, y = linha. Ex.: (3, 5) = coluna 3, linha 5."
	howto_coord.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	howto_coord.add_theme_font_size_override("font_size", 13)
	howto_coord.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	howto_coord.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cv.add_child(howto_coord)
	var video_stream: Variant = load("res://assets/animacoes/como-jogar-v3/como-jogar-v3-full.ogv")
	if video_stream is VideoStream:
		_howto_video.stream = video_stream as VideoStream
		_howto_video.finished.connect(_on_howto_finished)
	else:
		push_warning("Miatriz: vídeo do como-jogar não carregou")
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	cv.add_child(row)
	var replay := AppTheme.make_button("Repetir", false, 15)
	replay.custom_minimum_size = Vector2(0, 48)
	replay.pressed.connect(_on_howto_replay)
	row.add_child(replay)
	_howto_play_btn = AppTheme.make_button("Pausar", false, 15)
	_howto_play_btn.custom_minimum_size = Vector2(0, 48)
	_howto_play_btn.pressed.connect(_on_howto_pause_toggle)
	row.add_child(_howto_play_btn)
	var close_btn := AppTheme.make_button("Fechar", true, 15)
	close_btn.custom_minimum_size = Vector2(0, 48)
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_btn.pressed.connect(_close_howto_v3)
	row.add_child(close_btn)

func _on_howto_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_close_howto_v3()
	elif event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		_close_howto_v3()

func _on_howto_replay() -> void:
	if _howto_video == null:
		return
	_howto_video.stream_position = 0.0
	_howto_video.play()
	_howto_paused = false
	if _howto_play_btn != null:
		_howto_play_btn.text = "Pausar"

func _on_howto_pause_toggle() -> void:
	if _howto_video == null:
		return
	if not _howto_paused:
		_howto_pause_pos = _howto_video.get_stream_position()
		_howto_video.stop()
		_howto_paused = true
		if _howto_play_btn != null:
			_howto_play_btn.text = "Continuar"
	else:
		_howto_video.stream_position = _howto_pause_pos
		_howto_video.play()
		_howto_paused = false
		if _howto_play_btn != null:
			_howto_play_btn.text = "Pausar"

func _on_howto_finished() -> void:
	_howto_paused = false
	if _howto_play_btn != null:
		_howto_play_btn.text = "Repetir"

func _close_howto_v3() -> void:
	if _howto_video != null:
		_howto_video.stop()
	_howto_paused = false
	if _sound != null:
		_sound.set_music_ducked(false)
	if _howto_root != null:
		_howto_root.visible = false

## Estado estável para captura de tela: busca o vídeo até o tempo pedido e
## congela naquele quadro (movimento real do vídeo, não slide).
func _howto_seek(seconds: float) -> void:
	_build_howto_v3()
	if _howto_root == null or _howto_video == null:
		return
	_howto_root.visible = true
	_howto_video.stop()
	_howto_video.stream_position = clampf(seconds, 0.0, 36.9)
	_howto_paused = true
	if _howto_play_btn != null:
		_howto_play_btn.text = "Continuar"
	if _sound != null:
		_sound.set_music_ducked(false)

## Compatibilidade: salta para o início de uma das 9 cenas aprovadas.
func _howto_jump_scene(i: int) -> void:
	_howto_seek(_howto_scene_start(clampi(i, 0, 8)) + 0.5)


func _on_levels_pressed() -> void:
	if _home_root == null or not _home_root.visible:
		return
	# Reconstroi para refletir o progresso atual.
	if _levels_root != null:
		_levels_root.queue_free()
		_levels_root = null
	_build_levels_overlay()
	_levels_root.visible = true

func _close_levels_overlay() -> void:
	if _levels_root != null:
		_levels_root.visible = false

func _on_level_selected(level_value: int) -> void:
	_close_levels_overlay()
	var current: int = int(_profile.get("current_level", 1))
	if level_value == current:
		_start_level(level_value)
	else:
		_start_replay(level_value)

## Inicia o replay de um nível concluído, usando a seed salva.
## O replay não altera o progresso (nível atual, vitórias, sementres).
func _start_replay(level_value: int) -> void:
	var seed: int = LevelSelection.find_seed(_profile, level_value)
	var new_game: GameLogic
	if seed > 0:
		new_game = GameLogic.create_for_level_with_seed(level_value, seed)
	else:
		# Nível concluído antes desta versão: novo tabuleiro do mesmo tamanho;
		# a semente passa a ser salva para permitir replay exato depois.
		new_game = GameLogic.create_for_level(level_value)
		if new_game != null:
			if not (_profile.get("level_seeds", {}) is Dictionary):
				_profile["level_seeds"] = {}
			_profile["level_seeds"][str(level_value)] = new_game.seed
			SaveManager.save_data(_profile)
	if new_game == null:
		push_error("Miatriz: falha ao criar o replay do nível %d" % level_value)
		return
	_game = new_game
	_is_replay = true
	_replay_level = int(new_game.level)
	_replay_seed = int(new_game.seed)
	# O progresso permanece intacto: não atualiza current_level nem session.
	_open_game_screen()

func _open_settings_overlay() -> void:
	_sync_settings_switches()
	if _settings_status != null:
		_settings_status.text = ""
	_settings_root.visible = true

func _close_settings_overlay() -> void:
	_settings_root.visible = false

## 1.3.1: engrenagem durante o jogo — abre as Configurações em overlay por
## cima da partida; nada é reiniciado e fechar continua do mesmo ponto
## (X, gatos, pontos, vidas e nível intactos).
func _on_game_gear_pressed() -> void:
	if _sound != null:
		_sound.play_button()
	_open_settings_overlay()

func _sync_settings_switches() -> void:
	var settings: Dictionary = _profile.get("settings", {})
	_music_switch.set_pressed_no_signal(bool(settings.get("music", true)))
	_sounds_switch.set_pressed_no_signal(bool(settings.get("sounds", true)))
	_vibration_switch.set_pressed_no_signal(bool(settings.get("vibration", true)))
	if _colorblind_switch != null:
		_colorblind_switch.set_pressed_no_signal(bool(settings.get("colorblind", false)))
	if _font_btn != null:
		_font_btn.set_pressed_no_signal(bool(settings.get("large_font", false)))
		_font_btn.text = "Grande" if bool(settings.get("large_font", false)) else "Normal"
	if _radio_volume_slider != null:
		_radio_volume_slider.set_value_no_signal(float(int(settings.get("radio_volume", 70))))
	_refresh_radio_label()

func _on_setting_toggled(pressed: bool, key: String) -> void:
	if typeof(_profile.get("settings", null)) != TYPE_DICTIONARY:
		_profile["settings"] = SaveManager.DEFAULT_SETTINGS.duplicate()
	(_profile["settings"] as Dictionary)[key] = pressed
	SaveManager.save_data(_profile)
	if key == "music" and _sound != null:
		_sound.set_music_enabled(pressed)
	elif key == "sounds" and _sound != null:
		_sound.set_sfx_enabled(pressed)
	elif key == "colorblind":
		_sync_board_colorblind()
	_refresh_radio_label()
	if _settings_status != null:
		_settings_status.text = "Configuração salva automaticamente."

func _on_font_toggled(pressed: bool) -> void:
	if typeof(_profile.get("settings", null)) != TYPE_DICTIONARY:
		_profile["settings"] = SaveManager.DEFAULT_SETTINGS.duplicate()
	(_profile["settings"] as Dictionary)["large_font"] = pressed
	_font_btn.text = "Grande" if pressed else "Normal"
	_apply_font_scale_to_all()
	SaveManager.save_data(_profile)
	if _settings_status != null:
		_settings_status.text = "Configuração salva automaticamente."

func _refresh_radio_label() -> void:
	if _radio_track_label == null or _sound == null:
		return
	var name: String = _sound.current_track_name()
	if name == "":
		name = "(sem faixa)"
	var status: String = "tocando" if bool(_profile.get("settings", {}).get("music", true)) else "desligada"
	_radio_track_label.text = "Faixa: %s  •  %s" % [name, status]

func _on_radio_prev_pressed() -> void:
	if _sound == null:
		return
	_sound.prev_track()
	_refresh_radio_label()
	if _settings_status != null:
		_settings_status.text = "Faixa anterior."

func _on_radio_next_pressed() -> void:
	if _sound == null:
		return
	_sound.next_track()
	_refresh_radio_label()
	if _settings_status != null:
		_settings_status.text = "Próxima faixa."

func _on_radio_volume_changed(value: float) -> void:
	if typeof(_profile.get("settings", null)) != TYPE_DICTIONARY:
		_profile["settings"] = SaveManager.DEFAULT_SETTINGS.duplicate()
	(_profile["settings"] as Dictionary)["radio_volume"] = int(value)
	SaveManager.save_data(_profile)
	if _sound != null:
		_sound.set_radio_volume_percent(int(value))
	if _settings_status != null:
		_settings_status.text = "Volume da rádio salvo automaticamente."

func _open_profile_overlay() -> void:
	_name_edit.text = String(_profile.get("player_name", "Jogador"))
	_profile_preview.animal = String(_profile.get("avatar", "cat"))
	_profile_preview.frame = String(_profile.get("frame", "teal"))
	_profile_preview.background = String(_profile.get("avatar_bg", "cream"))
	_sync_avatar_buttons()
	_sync_frame_buttons()
	_sync_bg_buttons()
	_profile_status.text = ""
	_profile_root.visible = true

func _close_profile_overlay() -> void:
	_save_profile_from_ui()
	_profile_root.visible = false

func _sync_avatar_buttons() -> void:
	var current: String = String(_profile.get("avatar", "cat"))
	for btn_variant in _avatar_choice_buttons:
		var btn: Button = btn_variant
		btn.button_pressed = String(btn.get_meta("animal", "")) == current

func _sync_frame_buttons() -> void:
	var current: String = String(_profile.get("frame", "teal"))
	for btn_variant in _frame_choice_buttons:
		var btn: Button = btn_variant
		btn.button_pressed = String(btn.get_meta("frame", "")) == current

func _sync_bg_buttons() -> void:
	var current: String = String(_profile.get("avatar_bg", "cream"))
	for btn_variant in _bg_choice_buttons:
		var btn: Button = btn_variant
		btn.button_pressed = String(btn.get_meta("bg", "")) == current

func _on_background_chosen(bg_id: String) -> void:
	_profile["avatar_bg"] = bg_id
	SaveManager.save_data(_profile)
	_profile_preview.background = bg_id
	_refresh_profile_header()
	_sync_bg_buttons()
	_profile_status.text = "Cor do fundo salva automaticamente."

func _on_name_changed(new_text: String) -> void:
	_profile["player_name"] = SaveManager._sanitize_name(new_text)
	SaveManager.save_data(_profile)
	_refresh_profile_header()
	if _profile_status != null:
		_profile_status.text = "Nome salvo automaticamente."

func _on_avatar_chosen(animal_id: String) -> void:
	_profile["avatar"] = animal_id
	SaveManager.save_data(_profile)
	_profile_preview.animal = animal_id
	_refresh_profile_header()
	_sync_avatar_buttons()
	_profile_status.text = "Avatar salvo automaticamente."

func _on_frame_chosen(frame_id: String) -> void:
	_profile["frame"] = frame_id
	SaveManager.save_data(_profile)
	_profile_preview.frame = frame_id
	_refresh_profile_header()
	_sync_frame_buttons()
	_profile_status.text = "Moldura salva automaticamente."

func _save_profile_from_ui() -> void:
	if _name_edit != null:
		_profile["player_name"] = SaveManager._sanitize_name(_name_edit.text)
	SaveManager.save_data(_profile)
	_refresh_profile_header()

func _open_terms_overlay() -> void:
	_terms_root.visible = true

func _close_terms_overlay() -> void:
	_terms_root.visible = false

func _on_share_pressed() -> void:
	var level_text: String = "nível %d" % int(_profile.get("current_level", 1))
	if _game != null and _game.kind == "daily":
		level_text = "desafio diário de hoje"
	var text: String = "Estou jogando Miatriz: gatos, lógica, coordenadas e matemática! " \
		+ "Jogo próprio em português, sem anúncios e sem internet. Estou no(a) %s. " \
		+ "Versão %s — instale o APK de teste e venha jogar!" % [level_text, APP_VERSION]
	DisplayServer.clipboard_set(text)
	if _settings_status != null:
		_settings_status.text = "Texto de compartilhar copiado! Cole no WhatsApp, Telegram ou outro app. (Sem plugin nativo, o jogo não abre o menu do Android direto.)"

func _start_background_update_check() -> void:
	_bg_update_check()

func _bg_update_check() -> void:
	# Verificação discreta em segundo plano: não trava a abertura.
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	var err := http.request(UpdateChecker.DEFAULT_URL)
	if err != OK:
		http.queue_free()
		return
	var result: Array = await http.request_completed
	http.queue_free()
	if result.size() < 4:
		return
	var req_result: int = int(result[0])
	var response_code: int = int(result[1])
	var body: PackedByteArray = result[3]
	if req_result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 300:
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var outcome: Dictionary = UpdateChecker.evaluate(parsed, APP_VERSION, APP_VERSION_CODE)
	if String(outcome.get("status", "")) != "newer":
		return
	var latest: String = String(outcome.get("version", ""))
	var last_notified: String = String(_profile.get("last_notified_version", ""))
	if latest == "" or latest == last_notified:
		return
	_profile["last_notified_version"] = latest
	SaveManager.save_data(_profile)
	_show_update_toast("Nova versão %s disponível. Abra Configurações > Verificar atualização." % latest)

func _show_update_toast(message: String) -> void:
	if _home_root == null:
		return
	var container: Node = _home_root
	# Coloca dentro do VBox da home quando existir.
	if _home_root.get_child_count() > 0:
		container = _home_root.get_child(0)
	if _update_toast == null:
		_update_toast = Label.new()
		_update_toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_update_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_update_toast.add_theme_font_size_override("font_size", 15)
		_update_toast.add_theme_color_override("font_color", Color(0.23, 0.42, 0.36, 1.0))
		container.add_child(_update_toast)
		container.move_child(_update_toast, 0)
		_update_toast_timer = Timer.new()
		_update_toast_timer.one_shot = true
		_update_toast_timer.timeout.connect(func() -> void:
			if _update_toast != null:
				_update_toast.visible = false
		)
		add_child(_update_toast_timer)
	_update_toast.text = message
	_update_toast.visible = true
	if _update_toast_timer != null:
		_update_toast_timer.start(8.0)

## 1.3.1 (bugfix): o callback antigo tratava o primeiro argumento de
## request_completed (result: int) como Dictionary (result.error,
## result.response.body) e comparava o código HTTP com RESULT_SUCCESS (0);
## na prática o retorno nunca aparecia. Agora o callback tem a assinatura
## correta e todo caminho dá retorno claro ao jogador.
func _on_check_update_pressed() -> void:
	if _settings_status != null:
		_settings_status.text = "Verificando atualização..."
	# Testes injetam UpdateChecker.set_transport(...); no aparelho o fluxo é
	# o HTTPRequest real abaixo.
	if UpdateChecker.transport.is_valid():
		_finish_update_check(UpdateChecker.check(UpdateChecker.DEFAULT_URL, APP_VERSION, APP_VERSION_CODE))
		return
	var http := HTTPRequest.new()
	http.timeout = 8.0
	add_child(http)
	http.request_completed.connect(func(res: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
		var outcome: Dictionary
		if res != HTTPRequest.RESULT_SUCCESS or code < 200 or code >= 300:
			outcome = {"status": "error", "message": "sem conexão"}
		else:
			var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
			if typeof(parsed) != TYPE_DICTIONARY:
				outcome = {"status": "error", "message": "resposta inválida"}
			else:
				outcome = UpdateChecker.evaluate(parsed, APP_VERSION, APP_VERSION_CODE)
		_finish_update_check(outcome)
		http.queue_free())
	var err := http.request(UpdateChecker.DEFAULT_URL)
	if err != OK:
		_finish_update_check({"status": "error", "message": "falha ao iniciar a verificação"})
		http.queue_free()

## Retorno claro da verificação: status na tela de Configurações + diálogo.
func _finish_update_check(outcome: Dictionary) -> void:
	var status: String = String(outcome.get("status", "error"))
	if _settings_status != null:
		match status:
			"newer":
				_settings_status.text = "Versão %s disponível. Toque em Baixar APK no aviso." % String(outcome.get("version", ""))
			"same":
				_settings_status.text = "Você já está na versão mais nova."
			_:
				_settings_status.text = "Não foi possível verificar agora. Confira a conexão e tente de novo."
	_show_update_result(outcome)

## 1.3.2: janela clara no padrão do jogo (GameDialog), fechamento pelo botão
## e por toque fora; 3 retornos: versão nova / já está na mais nova / offline.
func _show_update_result(outcome: Dictionary) -> void:
	_close_update_dialog()
	var status: String = String(outcome.get("status", "error"))
	var dlg: Control = GameDialogScript.new()
	dlg.title_text = "Verificação de atualização"
	match status:
		"newer":
			var ver: String = String(outcome.get("version", ""))
			dlg.dialog_text = "Versão %s disponível!\nNovidades:\n%s" % [ver, String(outcome.get("notes", ""))]
			dlg.add_button("Baixar APK", false)
			dlg.custom_action.connect(func(action: String) -> void:
				if action == "Baixar APK":
					OS.shell_open(String(outcome.get("apk_url", ""))))
			dlg.add_button("Continuar", true)
		"same":
			dlg.dialog_text = "Você já está na versão mais nova.\n\nO Miatriz está atualizado."
			dlg.add_button("Entendi", true)
		_:
			dlg.dialog_text = "Não foi possível verificar atualizações agora.\nConfira a conexão e tente de novo."
			dlg.add_button("Entendi", true)
	_update_dialog = dlg
	add_child(dlg)
	dlg.popup_centered(Vector2i(480, 300))

func _current_medal_text() -> String:
	var count: int = maxi(0, int(_profile.get("completed_levels", 0)))
	var info: Dictionary = MedalRanks.data_for_count(count)
	if String(info["medal"]) == "":
		return ""
	return "%s %s" % [String(info["medal"]), String(info["division"])]

func _show_rank_up_dialog(rank_label: String) -> void:
	if _sound != null:
		_sound.play("victory")
	var dlg := AcceptDialog.new()
	dlg.title = "Nova medalha!"
	dlg.dialog_text = "Parabéns! Você alcançou %s.\nA medalha atual aparece no perfil e na tela inicial." % rank_label
	# 1.3.2: AcceptDialog não emite "button_pressed" em Godot 4.8;
	# botões customizados emitem "custom_action" (causa do botão morto).
	dlg.add_button("Compartilhar conquista", true)
	dlg.add_button("Continuar")
	dlg.custom_action.connect(func(action: String) -> void:
		dlg.hide()
		dlg.queue_free()
		if action == "Compartilhar conquista":
			_on_share_conquest_pressed())
	dlg.get_ok_button().visible = false
	dlg.popup_centered(Vector2i(460, 260))

func _on_share_conquest_pressed() -> void:
	_do_share_conquest()

## 1.3.2: share nativo Android sem plugin/risco não é confiável; salva PNG
## em Downloads + user:// e mostra resultado VISÍVEL (sucesso com caminho ou erro).
func _do_share_conquest() -> void:
	var name: String = String(_profile.get("player_name", "Jogador"))
	var medal_text: String = _current_medal_text()
	var level: int = maxi(1, int(_profile.get("current_level", 1)))
	var phrase: String = "Cheguei no %s no Miatriz!" % medal_text if medal_text != "" else "Completei níveis no Miatriz!"
	var spec: Dictionary = ConquistaCard.build_spec(name, medal_text, level, phrase)
	var card: ConquistaCard = ConquistaCard.new()
	var img: Image = await card.capture(spec)
	if img == null:
		_show_conquest_result(false, "Não foi possível gerar o cartão agora. Tente de novo.")
		return
	var saved_paths: Array = []
	var downloads: String = OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	if downloads != "":
		var p1 := downloads.path_join("Miatriz-conquista.png")
		if img.save_png(p1) == OK:
			saved_paths.append(p1)
	var p2: String = ProjectSettings.globalize_path("user://cartao_conquista.png")
	if img.save_png(p2) == OK:
		saved_paths.append(p2)
	if saved_paths.is_empty():
		_show_conquest_result(false, "Falhou ao salvar o cartão no aparelho. Verifique o espaço disponível.")
		return
	var dest: String = "Downloads/Miatriz-conquista.png" if downloads != "" and saved_paths[0].begins_with(downloads) else saved_paths[0]
	_show_conquest_result(true, "Cartão salvo em:\n%s\n\nAbra a imagem para compartilhar no story (WhatsApp/Instagram)." % dest)

func _show_conquest_result(ok: bool, message: String) -> void:
	var dlg: Control = GameDialogScript.new()
	dlg.title_text = "Cartão de conquista"
	dlg.dialog_text = message
	dlg.add_button("Entendi", true)
	add_child(dlg)
	dlg.popup_centered(Vector2i(480, 260))

func _haptic(duration_ms: int = 55) -> void:
	if _profile.is_empty():
		return
	var settings: Dictionary = _profile.get("settings", {})
	if bool(settings.get("vibration", true)):
		Input.vibrate_handheld(duration_ms)

func _build_challenge_overlay() -> void:
	_challenge_root = Control.new()
	_challenge_root.visible = false
	_challenge_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_full_rect(_challenge_root)
	var dim := ColorRect.new()
	dim.color = Color(0.16, 0.12, 0.10, 0.64)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_challenge_root.add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	_challenge_root.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	margin.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(456, 0)
	AppTheme.style_panel(card, AppTheme.SURFACE, 28, AppTheme.BORDER, 2, true, 20, 16)
	center.add_child(card)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 7)
	card.add_child(cv)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	cv.add_child(header)
	_challenge_back_btn = AppTheme.make_button("Voltar", false, 16)
	_challenge_back_btn.custom_minimum_size = Vector2(86, 42)
	_challenge_back_btn.pressed.connect(_on_challenge_back_pressed)
	header.add_child(_challenge_back_btn)
	var header_spacer := Control.new()
	header_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(header_spacer)
	_player_level_badge = Label.new()
	_player_level_badge.text = "Nível: Médio"
	_player_level_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_player_level_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_player_level_badge.add_theme_font_size_override("font_size", 13)
	_player_level_badge.add_theme_color_override("font_color", AppTheme.TEAL_DARK)
	var player_badge_sb := StyleBoxFlat.new()
	player_badge_sb.bg_color = AppTheme.TEAL_LIGHT
	player_badge_sb.set_corner_radius_all(13)
	player_badge_sb.content_margin_left = 10
	player_badge_sb.content_margin_right = 10
	player_badge_sb.content_margin_top = 6
	player_badge_sb.content_margin_bottom = 6
	_player_level_badge.add_theme_stylebox_override("normal", player_badge_sb)
	header.add_child(_player_level_badge)
	_challenge_level_badge = Label.new()
	_challenge_level_badge.text = "Pergunta: Média"
	_challenge_level_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_challenge_level_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_challenge_level_badge.add_theme_font_size_override("font_size", 13)
	_challenge_level_badge.add_theme_color_override("font_color", AppTheme.ACCENT_DARK)
	var badge_sb := StyleBoxFlat.new()
	badge_sb.bg_color = Color("#FBE7DA")
	badge_sb.set_corner_radius_all(13)
	badge_sb.content_margin_left = 10
	badge_sb.content_margin_right = 10
	badge_sb.content_margin_top = 6
	badge_sb.content_margin_bottom = 6
	_challenge_level_badge.add_theme_stylebox_override("normal", badge_sb)
	header.add_child(_challenge_level_badge)

	_challenge_title = Label.new()
	_challenge_title.text = "Dica explicada"
	_challenge_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_challenge_title.add_theme_font_size_override("font_size", 30)
	_challenge_title.add_theme_color_override("font_color", AppTheme.INK)
	cv.add_child(_challenge_title)

	_challenge_subtitle = Label.new()
	_challenge_subtitle.text = ""
	_challenge_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_challenge_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_challenge_subtitle.add_theme_font_size_override("font_size", 16)
	_challenge_subtitle.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	_challenge_subtitle.add_theme_constant_override("line_spacing", 1)
	cv.add_child(_challenge_subtitle)

	# Vidas visíveis na tela da pergunta: o jogador vê o risco antes de responder.
	var lives_row := HBoxContainer.new()
	lives_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lives_row.add_theme_constant_override("separation", 4)
	cv.add_child(lives_row)
	var lives_caption := Label.new()
	lives_caption.text = "Vidas:"
	lives_caption.add_theme_font_size_override("font_size", 14)
	lives_caption.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	lives_row.add_child(lives_caption)
	for i in range(GameLogic.MAX_HEARTS):
		var heart := HeartArt.new()
		heart.custom_minimum_size = Vector2(30, 30)
		lives_row.add_child(heart)
		_challenge_hearts.append(heart)

	# --- Conta de aritmética ---
	_math_box = VBoxContainer.new()
	_math_box.add_theme_constant_override("separation", 8)
	cv.add_child(_math_box)
	_math_prompt = Label.new()
	_math_prompt.text = "7 × 8 ="
	_math_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_math_prompt.add_theme_font_size_override("font_size", 42)
	_math_prompt.add_theme_color_override("font_color", AppTheme.ACCENT_DARK)
	_math_box.add_child(_math_prompt)

	var answer_panel := PanelContainer.new()
	AppTheme.style_panel(answer_panel, AppTheme.FIELD, 18, AppTheme.BORDER, 2, false, 14, 4)
	answer_panel.custom_minimum_size = Vector2(0, 70)
	_math_box.add_child(answer_panel)
	var answer_center := CenterContainer.new()
	answer_panel.add_child(answer_center)
	_answer_label = Label.new()
	_answer_label.text = "?"
	_answer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_answer_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_answer_label.add_theme_font_size_override("font_size", 38)
	_answer_label.add_theme_color_override("font_color", AppTheme.INK)
	answer_center.add_child(_answer_label)

	var keypad := GridContainer.new()
	keypad.columns = 3
	keypad.add_theme_constant_override("h_separation", 8)
	keypad.add_theme_constant_override("v_separation", 8)
	_math_box.add_child(keypad)
	var keys: Array = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "±", "0", "Apagar"]
	for key_variant in keys:
		var key_text: String = String(key_variant)
		var font_size: int = 17 if key_text == "Apagar" else 27
		var key_btn := AppTheme.make_key_button(key_text, font_size)
		key_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		key_btn.custom_minimum_size = Vector2(0, 54)
		key_btn.pressed.connect(_on_key_pressed.bind(key_text))
		keypad.add_child(key_btn)
	_math_check_btn = AppTheme.make_button("Conferir resposta", true, 22)
	_math_check_btn.custom_minimum_size = Vector2(0, 58)
	_math_check_btn.pressed.connect(_on_math_check_pressed)
	_math_box.add_child(_math_check_btn)

	# --- Múltipla escolha ---
	_mc_box = VBoxContainer.new()
	_mc_box.visible = false
	_mc_box.add_theme_constant_override("separation", 9)
	cv.add_child(_mc_box)
	var question_panel := PanelContainer.new()
	AppTheme.style_panel(question_panel, AppTheme.FIELD, 18, AppTheme.BORDER, 1, false, 16, 12)
	question_panel.custom_minimum_size = Vector2(0, 104)
	_mc_box.add_child(question_panel)
	_mc_question_label = Label.new()
	_mc_question_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mc_question_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_mc_question_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_mc_question_label.add_theme_font_size_override("font_size", 20)
	_mc_question_label.add_theme_color_override("font_color", AppTheme.INK)
	_mc_question_label.add_theme_constant_override("line_spacing", 2)
	question_panel.add_child(_mc_question_label)
	_mc_options_box = VBoxContainer.new()
	_mc_options_box.add_theme_constant_override("separation", 8)
	_mc_box.add_child(_mc_options_box)

	_challenge_feedback = Label.new()
	_challenge_feedback.text = ""
	_challenge_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_challenge_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_challenge_feedback.custom_minimum_size = Vector2(0, 42)
	_challenge_feedback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_challenge_feedback.add_theme_font_size_override("font_size", 16)
	_challenge_feedback.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	cv.add_child(_challenge_feedback)

# ---------------------------------------------------------------------------
# Navegação e estado geral
# ---------------------------------------------------------------------------

func _default_tip() -> String:
	return "Toque = marca X • Dois toques ou segurar = coloca o gato • Arraste = marca vários X (se começar em cima de um X, apaga) • Dica e Revelar = aparece uma conta; acertando, ganha a dica."

func _has_blocking_overlay() -> bool:
	return _overlay_root.visible or _hint_root.visible or _challenge_root.visible \
		or _settings_root.visible or _profile_root.visible or _terms_root.visible

func _can_interact() -> bool:
	if _game == null or not _game_root.visible:
		return false
	if _game.completed or _game.game_over:
		return false
	if _has_blocking_overlay():
		return false
	return true

func _show_home() -> void:
	_is_replay = false
	_overlay_token += 1
	_hint_token += 1
	_challenge_token += 1
	_overlay_root.visible = false
	_hint_root.visible = false
	_hint_glow.clear_hint()
	_challenge_root.visible = false
	if _settings_root != null:
		_settings_root.visible = false
	if _profile_root != null:
		_profile_root.visible = false
	if _terms_root != null:
		_terms_root.visible = false
	_pending_hint = {}
	_hint_mode = ""
	_challenge_mode = ""
	_math_locked = false
	_mc_locked = false
	_game_root.visible = false
	_home_root.visible = true
	if _board != null:
		_board.set_input_enabled(false)
	_refresh_profile_header()
	_update_home_progress()


func _mascote_sprite_for_progress(completed: int) -> String:
	var idx := 1
	if completed >= 350: idx = 8
	elif completed >= 240: idx = 7
	elif completed >= 165: idx = 6
	elif completed >= 105: idx = 5
	elif completed >= 60: idx = 4
	elif completed >= 30: idx = 3
	elif completed >= 12: idx = 2
	else: idx = 1
	var names := ["","mascote-01-bronze.png","mascote-02-prata.png","mascote-03-ouro.png","mascote-04-platina.png","mascote-05-diamante.png","mascote-06-elite.png","mascote-07-campeao.png","mascote-08-mestre-dos-gatos.png"]
	return "res://assets/mascote/" + names[idx]

func _mascote_scale_for_progress(completed: int) -> float:
	# Escala sutil por DIVISÃO (I, II, III) dentro da medalha atual.
	var rank: int = MedalRanks.current_rank(completed)
	if rank < 0:
		return 0.92
	var divisao: int = rank % 3  # 0 = I, 1 = II, 2 = III
	return 0.94 + 0.03 * float(divisao)  # 0.94 / 0.97 / 1.00

## Aplica pivô nos pés e escala sem alterar o layout (a moldura é fixa).
func _apply_mascote_transform() -> void:
	if _mascote_tex == null:
		return
	var completed: int = maxi(0, int(_profile.get("completed_levels", 0)))
	var sc: float = _mascote_scale_for_progress(completed)
	var sz: Vector2 = _mascote_tex.size
	var pw: float = sz.x if sz.x > 1.0 else 176.0
	var ph: float = sz.y if sz.y > 1.0 else 190.0
	# A base dos pés fica em ~97% da altura do quadro (bbox dos PNGs).
	_mascote_tex.pivot_offset = Vector2(pw * 0.5, ph * 0.97)
	_mascote_tex.scale = Vector2(sc, sc)

func _update_mascote_sprite() -> void:
	if _mascote_tex == null:
		return
	var completed: int = maxi(0, int(_profile.get("completed_levels", 0)))
	var path := _mascote_sprite_for_progress(completed)
	if ResourceLoader.exists(path):
		_mascote_tex.texture = load(path)
	_apply_mascote_transform()

func _update_home_progress() -> void:
	_update_mascote_sprite()
	_refresh_profile_header()
	var completed: int = maxi(0, int(_profile.get("completed_levels", 0)))
	if _medal_label != null:
		_medal_label.text = MedalRanks.rank_label(completed)
	var prog: Dictionary = MedalRanks.progress_for_count(completed)
	if _medal_progress_label != null:
		if int(prog["remaining"]) > 0:
			var prev_threshold: int = int(MedalRanks.LADDER[MedalRanks.current_rank(completed)]["threshold"]) if MedalRanks.current_rank(completed) >= 0 else 0
			var next_threshold: int = prev_threshold + int(prog["remaining"])
			var frac: float = float(completed - prev_threshold) / float(maxi(1, next_threshold - prev_threshold))
			_medal_progress_bar.value = clampf(frac * 100.0, 0.0, 100.0)
			var remaining_text: String = "1 nivel" if int(prog["remaining"]) == 1 else "%d niveis" % int(prog["remaining"])
			_medal_progress_label.text = ("Falta %s para %s" if int(prog["remaining"]) == 1 else "Faltam %s para %s") % [remaining_text, String(prog["next"])]
		else:
			_medal_progress_bar.value = 100.0
			_medal_progress_label.text = "No topo da medalha! Máxima divisão alcançada."
	var session: Variant = _profile.get("session", null)
	var session_is_daily := false
	if typeof(session) == TYPE_DICTIONARY:
		session_is_daily = String((session as Dictionary).get("kind", "level")) == "daily"
	if session_is_daily:
		var date_key: String = String((session as Dictionary).get("daily_date", DailyChallenge.today_key()))
		_progress_label.text = "Desafio diário de %s em andamento" % _format_date_br(date_key)
		_play_btn.text = "Continuar desafio"
	elif typeof(session) == TYPE_DICTIONARY:
		var lvl: int = int((session as Dictionary).get("level", 1))
		var sz: int = int((session as Dictionary).get("size", GameLogic.size_for_level(lvl)))
		_progress_label.text = "Continuar do nível %d • tabuleiro %dx%d" % [lvl, sz, sz]
		_play_btn.text = "Continuar • Nível %d" % lvl
	else:
		var cur: int = int(_profile.get("current_level", 1))
		var sz: int = GameLogic.size_for_level(cur)
		if cur > 1:
			_progress_label.text = "Próximo: nível %d • tabuleiro %dx%d" % [cur, sz, sz]
		else:
			_progress_label.text = "Nível 1 • tabuleiro 5x5"
		_play_btn.text = "Jogar • Nível %d" % cur
	_update_daily_button()

func _format_date_br(key: String) -> String:
	if not DailyChallenge.valid_key(key):
		return key
	var parts: PackedStringArray = key.split("-")
	return "%s/%s" % [parts[2], parts[1]]

func _refresh_profile_header() -> void:
	if _home_name_label != null:
		_home_name_label.text = String(_profile.get("player_name", "Jogador"))
	if _home_avatar != null:
		_home_avatar.animal = String(_profile.get("avatar", "cat"))
		_home_avatar.frame = String(_profile.get("frame", "teal"))
		_home_avatar.background = String(_profile.get("avatar_bg", "cream"))

func _update_daily_button() -> void:
	if _daily_btn == null:
		return
	var today: String = DailyChallenge.today_key()
	if not DailyChallenge.is_unlocked(_profile):
		var need: int = DailyChallenge.UNLOCK_LEVEL
		_daily_btn.text = "🔒 Desafio diário • desbloqueia no nível %d" % need
		_daily_btn.disabled = false  # Clique mostra o marco; o cadeado fica no texto.
		return
	var streak: int = DailyChallenge.streak_for_profile(_profile)
	var streak_txt: String = "  🔥 %d dias seguidos" % streak if streak > 0 else ""
	if DailyChallenge.is_completed(_profile, today):
		_daily_btn.text = "✓ Desafio diário de %s concluído • jogar de novo%s" % [_format_date_br(today), streak_txt]
	else:
		_daily_btn.text = "📅 Desafio diário de hoje • %s%s" % [_format_date_br(today), streak_txt]
	_daily_btn.disabled = false

func _open_game_screen() -> void:
	_overlay_token += 1
	_hint_token += 1
	_challenge_token += 1
	_overlay_root.visible = false
	_hint_root.visible = false
	_hint_glow.clear_hint()
	_challenge_root.visible = false
	if _settings_root != null:
		_settings_root.visible = false
	if _profile_root != null:
		_profile_root.visible = false
	if _terms_root != null:
		_terms_root.visible = false
	_pending_hint = {}
	_challenge_mode = ""
	# Partida nova: a próxima dica volta a ensinar a coordenada (x, y).
	_hint_first_of_game = true
	_home_root.visible = false
	_game_root.visible = true
	_sync_board_colorblind()
	_apply_font_scale_to_all()
	_refresh_board_from_state()
	_hint_label.text = _default_tip()
	_update_hud()
	if _game.completed:
		_board.set_input_enabled(false)
		_show_victory_overlay()
	elif _game.game_over:
		_board.set_input_enabled(false)
		_show_fail_overlay()

func _start_level(level_value: int) -> void:
	_overlay_token += 1
	_hint_token += 1
	_challenge_token += 1
	_overlay_root.visible = false
	_hint_root.visible = false
	_hint_glow.clear_hint()
	_challenge_root.visible = false
	if _settings_root != null:
		_settings_root.visible = false
	if _profile_root != null:
		_profile_root.visible = false
	if _terms_root != null:
		_terms_root.visible = false
	_pending_hint = {}
	_challenge_mode = ""
	var new_game: GameLogic = GameLogic.create_for_level(level_value)
	if new_game == null:
		push_error("Miatriz: falha ao criar o nível %d" % level_value)
		return
	_game = new_game
	_in_session = true
	_profile["current_level"] = _game.level
	_profile["session"] = _game.to_dict()
	SaveManager.save_data(_profile)
	_open_game_screen()

func _on_play_pressed() -> void:
	if _home_root == null or not _home_root.visible:
		return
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

func _on_daily_pressed() -> void:
	if _home_root == null or not _home_root.visible:
		return
	if not DailyChallenge.is_unlocked(_profile):
		var dlg := AcceptDialog.new()
		dlg.title = "Desafio diário bloqueado"
		dlg.dialog_text = "O desafio diário abre quando você chegar ao nível %d. Continue jogando as fases! O nível atual é %d." % [DailyChallenge.UNLOCK_LEVEL, int(_profile.get("current_level", 1))]
		dlg.ok_button_text = "Entendi"
		add_child(dlg)
		dlg.popup_centered(Vector2i(420, 220))
		dlg.confirmed.connect(dlg.queue_free)
		dlg.canceled.connect(dlg.queue_free)
		return
	var key: String = DailyChallenge.today_key()
	var existing: Variant = _profile.get("session", null)
	if typeof(existing) == TYPE_DICTIONARY \
			and String((existing as Dictionary).get("kind", "level")) == "daily" \
			and String((existing as Dictionary).get("daily_date", "")) == key:
		var loaded_daily: GameLogic = GameLogic.from_dict(existing)
		if loaded_daily != null:
			_game = loaded_daily
			_in_session = true
			_open_game_screen()
			return
	var board: Dictionary = DailyChallenge.board_for_date(key)
	if board.is_empty():
		var err_dlg := AcceptDialog.new()
		err_dlg.title = "Desafio diário"
		err_dlg.dialog_text = "Não foi possível montar o tabuleiro de hoje. Tente novamente mais tarde."
		err_dlg.ok_button_text = "Fechar"
		add_child(err_dlg)
		err_dlg.popup_centered(Vector2i(420, 200))
		err_dlg.confirmed.connect(err_dlg.queue_free)
		return
	_overlay_token += 1
	_hint_token += 1
	_challenge_token += 1
	_overlay_root.visible = false
	_hint_root.visible = false
	_challenge_root.visible = false
	_pending_hint = {}
	_challenge_mode = ""
	var daily_game: GameLogic = GameLogic.create_from_board(
		DailyChallenge.BOARD_SIZE, board["regions"], board["solution"],
		DailyChallenge.UNLOCK_LEVEL, "daily", key
	)
	if daily_game == null:
		return
	_game = daily_game
	_in_session = true
	# Não altera current_level; a sessão diária é salva no mesmo campo session.
	_profile["session"] = _game.to_dict()
	SaveManager.save_data(_profile)
	_open_game_screen()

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
		if _game != null and _game.kind == "daily":
			_on_home_pressed()
		else:
			_start_level(int(_profile.get("current_level", 1)))
	elif _overlay_mode == "daily_win":
		_overlay_root.visible = false
		_on_home_pressed()
	elif _overlay_mode == "fail":
		_on_restart_pressed()

func _on_overlay_secondary_pressed() -> void:
	_on_home_pressed()

func _save_session() -> void:
	if _is_replay:
		return
	if _game == null:
		return
	# O desafio diário não altera o nível normal do jogador.
	if _game.kind != "daily":
		_profile["current_level"] = _game.level
	_profile["session"] = _game.to_dict()
	SaveManager.save_data(_profile)

func _register_win() -> void:
	if _game != null and _game.kind == "level":
		# 1.3.2: estrelas = corações restantes (3/2/1); melhor marca nunca piora.
		var earned: int = clampi(_game.hearts, 1, 3)
		if SaveManager.record_level_stars(_profile, _game.level, earned):
			SaveManager.save_data(_profile)
	if _is_replay:
		return
	if _game.kind == "daily":
		DailyChallenge.record_completion(_profile, _game.daily_date)
		_profile["total_score"] = int(_profile.get("total_score", 0)) + _game.score
		_profile["session"] = null
		_in_session = false
		SaveManager.save_data(_profile)
		return
	var won_level: int = _game.level
	var prev_completed: int = int(_profile.get("completed_levels", 0))
	# Guarda a semente do nível concluído para permitir replay exato.
	if not (_profile.get("level_seeds", {}) is Dictionary):
		_profile["level_seeds"] = {}
	_profile["level_seeds"][str(won_level)] = int(_game.seed)
	_profile["current_level"] = won_level + 1
	_profile["completed_levels"] = maxi(prev_completed, won_level)
	# Comemoração quando a medalha/divisão muda (sobe de divisão ou troca de medalha).
	var new_label: String = MedalRanks.rank_label(int(_profile["completed_levels"]))
	var old_label: String = MedalRanks.rank_label(prev_completed)
	if new_label != old_label and new_label != "":
		_show_rank_up_dialog(new_label)
	_profile["total_wins"] = int(_profile.get("total_wins", 0)) + 1
	_profile["total_score"] = int(_profile.get("total_score", 0)) + _game.score
	_profile["session"] = null
	_in_session = false
	SaveManager.save_data(_profile)

func _refresh_board_from_state() -> void:
	_board.setup_board(_game.size, _game.regions, _game.cells)
	_board.set_highlight(Vector2i(-1, -1))
	_board.set_input_enabled(not _game.completed and not _game.game_over)

func _update_hud() -> void:
	if _game == null:
		return
	if _game.kind == "daily":
		_level_label.text = "Desafio diário"
		_size_label.text = "%s • %dx%d" % [_format_date_br(_game.daily_date), _game.size, _game.size]
	else:
		_level_label.text = "Nível %d" % _game.level
		_size_label.text = "Tabuleiro %dx%d" % [_game.size, _game.size]
	_score_label.text = "Pontos: %d" % _game.score
	for i in range(_hearts.size()):
		var heart: HeartArt = _hearts[i]
		heart.filled = i < _game.hearts
	var locked: bool = _game.completed or _game.game_over
	_undo_btn.disabled = _game.undo_stack.is_empty() or locked
	_reveal_btn.disabled = locked or _game.count_cats() >= _game.size
	_hint_btn.disabled = locked

# ---------------------------------------------------------------------------
# Ações do tabuleiro
# ---------------------------------------------------------------------------

func _finish_action(message: String, won: bool = false, failed: bool = false) -> void:
	var line_notes: Array = _trigger_line_waves(not won)
	if not line_notes.is_empty():
		message += " " + " ".join(line_notes)
	if won:
		_sound.play("victory")
		_register_win()
		_update_hud()
		_board.set_input_enabled(false)
		_hint_label.text = message
		_schedule_victory_overlay()
	elif failed:
		_update_hud()
		_save_session()
		_board.set_input_enabled(false)
		_hint_label.text = message
		_schedule_fail_overlay()
	else:
		_update_hud()
		_save_session()
		_hint_label.text = message

func _trigger_line_waves(play_sound: bool = true) -> Array:
	if _game == null:
		return []
	var fresh: Array = _game.check_new_completed_lines()
	if fresh.is_empty():
		return []
	var notes: Array = []
	for item_variant in fresh:
		var item: Dictionary = item_variant
		var kind: String = String(item.get("kind", "row"))
		var index: int = int(item.get("index", 0))
		_board.play_line_wave(kind, index)
		if kind == "row":
			notes.append("Linha %d completa!" % (index + 1))
		else:
			notes.append("Coluna %d completa!" % (index + 1))
	if play_sound and _sound != null:
		_sound.play("line_complete", _rng.randf_range(0.96, 1.04))
	return notes

func _on_single_tapped(row: int, col: int) -> void:
	if not _can_interact():
		return
	var result: Dictionary = _game.single_tap(row, col)
	var kind: String = String(result.get("type", "blocked"))
	if kind == "blocked":
		return
	_board.sync_from_game(_game.cells)
	var message: String = ""
	if kind == "mark":
		_sound.play_mark_x()
		message = "X marcado em (coluna %d, linha %d). Toque de novo para limpar." % [col + 1, row + 1]
	elif kind == "clear":
		_sound.play("erase_x")
		var previous: int = int(result.get("previous", GameLogic.CellState.EMPTY))
		if previous == GameLogic.CellState.CAT:
			message = "Gato removido de (coluna %d, linha %d)." % [col + 1, row + 1]
		elif previous == GameLogic.CellState.ERROR:
			message = "X vermelho limpo em (coluna %d, linha %d)." % [col + 1, row + 1]
		else:
			message = "X removido de (coluna %d, linha %d)." % [col + 1, row + 1]
	_finish_action(message)

func _on_double_tapped(row: int, col: int) -> void:
	if not _can_interact():
		return
	var state_before: int = _game.get_cell(row, col)
	var result: Dictionary = _game.place_cat(row, col)
	var kind: String = String(result.get("type", "blocked"))
	if kind == "blocked":
		if state_before == GameLogic.CellState.ERROR:
			_hint_label.text = "Essa casa está com X vermelho. Toque uma vez para limpar."
		elif state_before == GameLogic.CellState.CAT:
			_hint_label.text = "Já tem um gato aqui. Toque uma vez para remover."
		return
	_board.sync_from_game(_game.cells)
	match kind:
		"cat":
			_sound.play("cat_correct")
			_finish_action("Miau! Gato em (coluna %d, linha %d)." % [col + 1, row + 1])
		"win":
			_sound.play("cat_correct")
			_finish_action("Parabéns! Todos os gatos estão no tabuleiro.", true, false)
		"wrong":
			_sound.play("cat_wrong")
			_haptic(65)
			_finish_action("Gato errado! Você perdeu 1 coração. Toque no X vermelho para limpar.", false, false)
		"fail":
			_sound.play("cat_wrong")
			_haptic(120)
			_finish_action("Gato errado! Seus corações acabaram.", false, true)

func _on_long_pressed(row: int, col: int) -> void:
	# O toque longo é uma alternativa ao duplo toque e usa as mesmas regras.
	_on_double_tapped(row, col)

func _on_drag_begin(row: int, col: int) -> void:
	if not _can_interact():
		return
	_drag_painted = false
	_drag_count = 0
	# O modo fica fixo na casa inicial: se começou sobre X, apaga; senão, marca.
	_drag_erase_mode = _game.get_cell(row, col) == GameLogic.CellState.MARK
	_apply_drag_cell(row, col)

func _on_drag_cells(cells: Array) -> void:
	if not _can_interact():
		return
	for cell_variant in cells:
		var cell: Vector2i = cell_variant
		_apply_drag_cell(cell.x, cell.y)

func _apply_drag_cell(row: int, col: int) -> void:
	var result: Dictionary
	if _drag_erase_mode:
		result = _game.erase_x(row, col)
	else:
		result = _game.paint_x(row, col)
	var result_type: String = String(result.get("type", ""))
	if result_type == "mark" or result_type == "erase":
		_drag_painted = true
		_drag_count += 1
		_board.set_cell_state(row, col, _game.get_cell(row, col))
		if result_type == "erase":
			_sound.play("erase_x", _rng.randf_range(0.94, 1.06))
		else:
			_sound.play_mark_x()

func _on_drag_finished() -> void:
	if not _drag_painted:
		_drag_erase_mode = false
		return
	var count: int = _drag_count
	var erase_mode: bool = _drag_erase_mode
	_drag_painted = false
	_drag_erase_mode = false
	if erase_mode:
		_finish_action("%d X apagado%s com o arrasto." % [count, "" if count == 1 else "s"])
	else:
		_finish_action("%d X marcado%s com o arrasto." % [count, "" if count == 1 else "s"])

func _on_undo_pressed() -> void:
	if not _can_interact():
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
	_hint_token += 1
	_challenge_token += 1
	_overlay_root.visible = false
	_hint_root.visible = false
	_hint_glow.clear_hint()
	_challenge_root.visible = false
	_pending_hint = {}
	_challenge_mode = ""
	_game.restart()
	_refresh_board_from_state()
	_update_hud()
	_hint_label.text = _default_tip()
	_save_session()

# ---------------------------------------------------------------------------
# Dica explicada e desafio de matemática
# ---------------------------------------------------------------------------

func _player_band() -> int:
	return clampi(int(_profile.get("player_level", 1)), SaveManager.PLAYER_LEVEL_MIN, SaveManager.PLAYER_LEVEL_MAX)

func _challenge_band_now() -> int:
	if _game == null:
		return 1
	var total: int = int(_profile.get("hints_used_total", 0)) + int(_profile.get("reveals_used_total", 0))
	var session: int = _game.hints_used + _game.reveals_used
	return MathChallenge.combine_band(_player_band(), total, session)

func _question_band_label(band_value: int) -> String:
	match clampi(band_value, 0, 2):
		0: return "Fácil"
		1: return "Média"
		_: return "Avançada"

func _update_challenge_badges() -> void:
	_player_level_badge.text = "Nível: %s" % MathChallenge.band_name(_player_band())
	_challenge_level_badge.text = "Pergunta: %s" % _question_band_label(_challenge_band)

## Recalcula a faixa da próxima pergunta (nivelamento adaptativo + uso)
## e atualiza os selos discretos da tela.
func _refresh_challenge_band() -> int:
	_challenge_band = _challenge_band_now()
	_update_challenge_badges()
	return _challenge_band

func _record_challenge_answer(correct: bool, elapsed_ms: int) -> void:
	SaveManager.record_challenge_result(_profile, correct, maxi(0, elapsed_ms))
	SaveManager.save_data(_profile)

func _sync_challenge_hearts() -> void:
	for i in range(_challenge_hearts.size()):
		var heart: HeartArt = _challenge_hearts[i]
		heart.scale = Vector2.ONE
		heart.modulate = Color.WHITE
		heart.filled = _game != null and i < _game.hearts

## Perde uma vida por erro na pergunta. Devolve true se o jogo acabou.
func _apply_challenge_mistake() -> bool:
	if _game == null:
		return false
	var hearts_before: int = _game.hearts
	var result: Dictionary = _game.register_challenge_mistake()
	var result_kind: String = String(result.get("type", "blocked"))
	if result_kind == "blocked":
		return false
	var lost_index: int = clampi(hearts_before - 1, 0, _challenge_hearts.size() - 1)
	for i in range(_challenge_hearts.size()):
		var heart: HeartArt = _challenge_hearts[i]
		if i == lost_index:
			_animate_lost_heart(heart)
		else:
			if not heart.filled:
				continue
			heart.filled = i < _game.hearts
	_update_hud()
	_save_session()
	return result_kind == "fail"

func _animate_lost_heart(heart: HeartArt) -> void:
	heart.pivot_offset = heart.size * 0.5
	heart.filled = true
	heart.scale = Vector2.ONE
	heart.modulate = Color.WHITE
	var tween: Tween = create_tween()
	tween.tween_property(heart, "scale", Vector2(1.38, 1.38), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(heart, "modulate", Color(1.0, 0.45, 0.42, 1.0), 0.12)
	tween.tween_callback(_mark_heart_empty.bind(heart))
	tween.tween_property(heart, "scale", Vector2(0.72, 0.72), 0.15)
	tween.parallel().tween_property(heart, "modulate", Color(1, 1, 1, 0.50), 0.15)
	tween.tween_property(heart, "scale", Vector2.ONE, 0.16)
	tween.parallel().tween_property(heart, "modulate", Color.WHITE, 0.16)

func _mark_heart_empty(heart: HeartArt) -> void:
	if is_instance_valid(heart):
		heart.filled = false

func _on_hint_pressed() -> void:
	if not _can_interact():
		return
	# Motor novo (1.3.0): dedução em 3 blocos, com coordenadas convertidas
	# para o contrato do jogo (Vector2i(linha, coluna)).
	var hint: Dictionary = HintEngine.dica_para_jogo(_game.size, _game.regions, _game.cells)
	if hint.is_empty():
		_hint_label.text = "Todos os gatos já estão no tabuleiro."
		return
	_pending_hint = hint
	if String(hint.get("type", "none")) == "none":
		# Sem regra segura: mostra a mensagem honesta direto, sem cobrar pergunta.
		_open_hint_overlay(hint)
		return
	_start_math_challenge()

func _start_math_challenge() -> void:
	_challenge_mode = "hint_math"
	_challenge_token += 1
	_math_locked = false
	_math_input = ""
	_challenge_title.text = "Dica explicada"
	_challenge_subtitle.text = "Resolva a conta para liberar a dica explicada. Cada erro custa uma vida; acertar não custa nada."
	_challenge_feedback.text = "Digite a resposta e toque em Conferir resposta."
	_challenge_feedback.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	_math_box.visible = true
	_mc_box.visible = false
	_sync_challenge_hearts()
	_new_math_problem()
	_challenge_root.visible = true
	_board.set_input_enabled(false)

func _new_math_problem() -> void:
	var band: int = _refresh_challenge_band()
	var previous_text: String = String(_math_current.get("text", ""))
	var chosen: Dictionary = {}
	for attempt in range(12):
		chosen = MathChallenge.generate(band, _rng)
		if String(chosen.get("text", "")) != previous_text:
			break
	_math_current = chosen
	_math_input = ""
	_challenge_shown_ms = Time.get_ticks_msec()
	_update_answer_display()
	_math_prompt.text = "%d %s %d =" % [int(chosen["left"]), String(chosen["symbol"]), int(chosen["right"])]

func _update_answer_display() -> void:
	if _math_input == "":
		_answer_label.text = "?"
	elif _math_input == "-":
		_answer_label.text = "−"
	else:
		_answer_label.text = _math_input.replace("-", "−")

func _on_key_pressed(key: String) -> void:
	if _challenge_mode != "hint_math" or _math_locked or not _challenge_root.visible:
		return
	if key == "Apagar":
		if _math_input.length() > 0:
			_math_input = _math_input.substr(0, _math_input.length() - 1)
	elif key == "±":
		if _math_input.begins_with("-"):
			_math_input = _math_input.substr(1)
		else:
			_math_input = "-" + _math_input
	elif key.length() == 1 and key >= "0" and key <= "9":
		var negative: bool = _math_input.begins_with("-")
		var digits: String = _math_input.trim_prefix("-")
		if digits == "0":
			digits = key
		elif digits.length() < 6:
			digits += key
		_math_input = ("-" if negative else "") + digits
	_update_answer_display()

func _on_math_check_pressed() -> void:
	if _challenge_mode != "hint_math" or _math_locked or not _challenge_root.visible:
		return
	if _math_input == "" or _math_input == "-":
		_challenge_feedback.add_theme_color_override("font_color", AppTheme.INK_SOFT)
		_challenge_feedback.text = "Digite sua resposta primeiro."
		return
	var given: int = int(_math_input)
	var expected: int = int(_math_current.get("answer", 0))
	var token: int = _challenge_token
	var elapsed: int = maxi(0, Time.get_ticks_msec() - _challenge_shown_ms)
	var is_correct: bool = given == expected
	_record_challenge_answer(is_correct, elapsed)
	if is_correct:
		_math_locked = true
		_challenge_feedback.add_theme_color_override("font_color", COLOR_OK)
		_challenge_feedback.text = "Isso! %d %s %d = %d. Dica liberada!" % [
			int(_math_current["left"]), String(_math_current["symbol"]), int(_math_current["right"]), expected
		]
		_sound.play("answer_right")
		await get_tree().create_timer(0.65).timeout
		if token != _challenge_token or not _challenge_root.visible:
			return
		_close_challenge_overlay()
		_open_hint_overlay(_pending_hint)
	else:
		_math_locked = true
		_challenge_feedback.add_theme_color_override("font_color", COLOR_ERR)
		_challenge_feedback.text = "Ops! Resposta errada — você perdeu uma vida. A conta era %d %s %d = %d." % [
			int(_math_current["left"]), String(_math_current["symbol"]), int(_math_current["right"]), expected
		]
		_sound.play("life_lost")
		_haptic(80)
		var ended: bool = _apply_challenge_mistake()
		await get_tree().create_timer(1.25).timeout
		if token != _challenge_token or not _challenge_root.visible:
			return
		if ended:
			_close_challenge_overlay()
			_show_fail_overlay()
			return
		_math_locked = false
		_new_math_problem()
		_challenge_feedback.add_theme_color_override("font_color", AppTheme.INK_SOFT)
		_challenge_feedback.text = "Aqui vai outra conta. Cada erro custa uma vida; você pode voltar ao tabuleiro quando quiser."

func _close_challenge_overlay() -> void:
	_challenge_root.visible = false
	_challenge_token += 1
	_challenge_mode = ""
	_math_locked = false
	_mc_locked = false
	if _can_interact():
		_board.set_input_enabled(true)

func _on_challenge_back_pressed() -> void:
	var was_mode: String = _challenge_mode
	var had_pending: bool = not _pending_hint.is_empty()
	_close_challenge_overlay()
	_pending_hint = {}
	if was_mode == "hint_math":
		_hint_label.text = "Dica cancelada. Nenhuma conta foi aplicada." if had_pending else "Dica cancelada."
	elif was_mode == "reveal_mc":
		_hint_label.text = "Revelação cancelada. Nenhum gato foi revelado."

func _open_hint_overlay(hint: Dictionary) -> void:
	_hint_token += 1
	_pending_hint = hint
	var kind: String = String(hint.get("type", "none"))
	_hint_root.visible = true
	_board.set_input_enabled(false)
	var targets: Array = []
	for cell_variant in hint.get("cells", []):
		targets.append(cell_variant)
	var context: Array = []
	for cell_variant in hint.get("context", []):
		if not context.has(cell_variant):
			context.append(cell_variant)
	for cell_variant in hint.get("highlight", []):
		if not targets.has(cell_variant) and not context.has(cell_variant):
			context.append(cell_variant)
	_hint_glow.set_hint(targets, context)
	_hint_text.text = String(hint.get("text", ""))
	_populate_hint_blocks(hint)
	var rule: String = String(hint.get("rule", ""))
	if kind == "none":
		_hint_mode = "none"
		_hint_kind_label.text = "NENHUMA REGRA SEGURA AGORA"
		_hint_title.text = "Sem dica segura agora"
		_hint_primary.text = "Revelar um gato"
		_hint_secondary.text = "Fechar"
	else:
		_hint_mode = "apply"
		_hint_kind_label.text = _rule_badge(rule, String(hint.get("unit", "")))
		_hint_title.text = "Dica explicada"
		_hint_primary.text = "Aplicar automaticamente"
		_hint_secondary.text = "Fechar sem aplicar"
	# Primeira dica da partida: ensina a convenção (x, y) de forma curta.
	if kind != "none" and _hint_first_of_game:
		_hint_first_of_game = false
		_hint_coord_note.visible = true
	else:
		_hint_coord_note.visible = false
	# Espera um quadro para o cartão medir o texto novo e reserva espaço em
	# baixo: o tabuleiro encolhe e a casa destacada fica sempre visível.
	await get_tree().process_frame
	_sync_hint_space()

## Remove emojis que a fonte padrão do Godot pode não ter (evita quadradinhos).
func _hint_clean_text(text: String) -> String:
	var out := text
	out = out.replace("🐱", "gato")
	out = out.replace("❌", "X")
	out = out.replace("🔎", "")
	out = out.replace("🧠", "")
	out = out.replace("✍️", "")
	out = out.replace("✍", "")
	return out

## Preenche os 3 blocos da dica; esconde os vazios. No caso de "none", joga o
## texto honesto no bloco do meio.
func _populate_hint_blocks(hint: Dictionary) -> void:
	var raw: Array = [
		String(hint.get("bloco_onde", hint.get("onde_olhar", ""))),
		String(hint.get("bloco_porque", hint.get("porque", ""))),
		String(hint.get("bloco_jogada", hint.get("jogada", ""))),
	]
	var any_block := false
	for i in range(3):
		var txt: String = _hint_clean_text(String(raw[i])).strip_edges()
		if i < _hint_block_bodies.size():
			(_hint_block_bodies[i] as Label).text = txt
		if i < _hint_block_panels.size():
			(_hint_block_panels[i] as PanelContainer).visible = txt != ""
		if txt != "":
			any_block = true
	if not any_block and _hint_block_bodies.size() >= 2:
		var fallback: String = _hint_clean_text(String(hint.get("text", ""))).strip_edges()
		(_hint_block_bodies[1] as Label).text = fallback
		if _hint_block_panels.size() >= 2:
			(_hint_block_panels[1] as PanelContainer).visible = fallback != ""

func _rule_badge(rule: String, unit: String) -> String:
	match rule:
		"eliminacao_gato":
			return "ELIMINAÇÃO PELO GATO"
		"casa_unica":
			return _unit_badge(unit)
		"confinamento":
			return "CONFINAMENTO LÓGICO"
		"douglas":
			return "REGRA DO DOUGLAS"
		"escassez":
			return "ESCASSEZ"
		"ponto_contato":
			return "PONTO DE CONTATO"
		"escassez_celula":
			return "ANÁLISE DE CÉLULA"
		"conflito":
			return "CONFLITO NO TABULEIRO"
		_:
			return _unit_badge(unit)

func _unit_badge(unit: String) -> String:
	match unit:
		"cat": return "ELIMINAÇÃO PELO GATO"
		"region": return "REGRA DA REGIÃO"
		"row": return "REGRA DA LINHA"
		"col": return "REGRA DA COLUNA"
		_: return "DICA DO MIATRIZ"

func _hide_hint_overlay(enable_board: bool = true) -> void:
	_hint_root.visible = false
	_hint_token += 1
	_hint_glow.clear_hint()
	_pending_hint = {}
	_hint_mode = ""
	if _hint_space != null:
		_hint_space.visible = false
	if enable_board and _can_interact():
		_board.set_input_enabled(true)

## 1.3.1: reserva embaixo do tabuleiro um espaço da altura do cartão de dica;
## assim o tabuleiro encolhe (AspectRatioContainer) e o cartão nunca o tampa.
func _sync_hint_space() -> void:
	if _hint_space == null or _hint_card == null:
		return
	var card_h: float = _hint_card.get_combined_minimum_size().y
	# Já existe abaixo do tabuleiro: hint_panel (84) + separação (8) + ações
	# (62) + separação (8) + margem inferior (12) = 174. A margem inferior do
	# overlay da dica é 22. O espaço extra é o que falta para o cartão caber.
	var needed: float = card_h + 22.0 - 174.0
	_hint_space.custom_minimum_size = Vector2(0, maxf(0.0, needed))
	_hint_space.visible = needed > 0.0

func _on_hint_primary_pressed() -> void:
	if not _hint_root.visible:
		return
	if _hint_mode == "none":
		_hide_hint_overlay(true)
		_on_reveal_pressed()
		return
	var hint: Dictionary = _pending_hint
	var result: Dictionary = _game.apply_hint(hint)
	var result_kind: String = String(result.get("type", "blocked"))
	var changed: int = 0
	if result_kind == "mark_many":
		changed = int(result.get("changed", 0))
	elif result_kind == "cat" or result_kind == "win" or result_kind == "wrong" or result_kind == "fail":
		changed = 1
	# A dica nova de gato traz também os X de eliminação calculados pelo motor.
	if result_kind == "cat" or result_kind == "win":
		var extra_marks: Array = hint.get("mark_cells", [])
		if not extra_marks.is_empty():
			var extra_result: Dictionary = _game.apply_hint({"type": "mark", "cells": extra_marks})
			if String(extra_result.get("type", "")) == "mark_many":
				changed += int(extra_result.get("changed", 0))
	_hide_hint_overlay(true)
	if changed <= 0:
		_hint_label.text = "Nada mudou: essa dica já estava aplicada no tabuleiro."
		return
	_game.hints_used += 1
	_profile["hints_used_total"] = int(_profile.get("hints_used_total", 0)) + 1
	_board.sync_from_game(_game.cells)
	var message: String = ""
	match result_kind:
		"mark_many":
			_sound.play_mark_x(1.0)
			message = "Dica aplicada: %d casa%s marcada%s com X." % [changed, "" if changed == 1 else "s", "" if changed == 1 else "s"]
		"cat":
			_sound.play("cat_correct")
			message = "Dica aplicada: gato colocado em (coluna %d, linha %d)." % [int(result.get("col", 0)) + 1, int(result.get("row", 0)) + 1]
		"win":
			_sound.play("cat_correct")
			message = "Dica aplicada! Todos os gatos estão no tabuleiro."
		"wrong", "fail":
			_sound.play("cat_wrong")
			message = "A dica tentou colocar um gato, mas a casa não era a certa."
		_:
			message = "Dica aplicada."
	_finish_action(message, result_kind == "win", result_kind == "fail")

func _on_hint_secondary_pressed() -> void:
	if not _hint_root.visible:
		return
	var was_none: bool = _hint_mode == "none"
	_hide_hint_overlay(true)
	if was_none:
		_hint_label.text = "Tudo bem. Você pode tentar a dica de novo quando quiser."
	else:
		_hint_label.text = "Dica fechada sem aplicar. A conta não foi cobrada."

# ---------------------------------------------------------------------------
# Revelar gato (pergunta de múltipla escolha)
# ---------------------------------------------------------------------------

func _on_reveal_pressed() -> void:
	if not _can_interact():
		return
	if _game.count_cats() >= _game.size:
		_hint_label.text = "Todos os gatos já estão no tabuleiro."
		return
	_start_mc_challenge()

func _start_mc_challenge() -> void:
	_challenge_mode = "reveal_mc"
	_challenge_token += 1
	_mc_locked = false
	_challenge_title.text = "Revelar um gato"
	_challenge_subtitle.text = "Acerte a pergunta para revelar uma casa com gato. Cada erro custa uma vida; acertar não custa nada."
	_challenge_feedback.text = "Escolha uma das alternativas."
	_challenge_feedback.add_theme_color_override("font_color", AppTheme.INK_SOFT)
	_math_box.visible = false
	_mc_box.visible = true
	_sync_challenge_hearts()
	_present_mc_question()
	_challenge_root.visible = true
	_board.set_input_enabled(false)

func _present_mc_question() -> void:
	_mc_locked = false
	_refresh_challenge_band()
	_mc_current = QuestionBank.pick(_challenge_band, _recent_questions, _rng)
	var question_id: String = String(_mc_current.get("id", ""))
	_recent_questions.append(question_id)
	if _recent_questions.size() > 40:
		_recent_questions.pop_front()
	_profile["recent_question_ids"] = _recent_questions.duplicate()
	SaveManager.save_data(_profile)
	_mc_question_label.text = String(_mc_current.get("text", ""))
	for child in _mc_options_box.get_children():
		_mc_options_box.remove_child(child)
		child.queue_free()
	_mc_buttons.clear()
	var options: Array = _mc_current.get("options", [])
	for i in range(options.size()):
		var option_btn := AppTheme.make_option_button(String(options[i]), 18)
		option_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		option_btn.pressed.connect(_on_mc_option_pressed.bind(i))
		_mc_options_box.add_child(option_btn)
		_mc_buttons.append(option_btn)
	_challenge_shown_ms = Time.get_ticks_msec()

func _on_mc_option_pressed(index: int) -> void:
	if _challenge_mode != "reveal_mc" or _mc_locked or not _challenge_root.visible:
		return
	_mc_locked = true
	var correct_index: int = int(_mc_current.get("answer", -1))
	var options: Array = _mc_current.get("options", [])
	for i in range(_mc_buttons.size()):
		var option_btn: Button = _mc_buttons[i]
		option_btn.disabled = true
		if i == correct_index:
			AppTheme.style_option_state(option_btn, "correct")
		elif i == index:
			AppTheme.style_option_state(option_btn, "wrong")
		else:
			AppTheme.style_option_state(option_btn, "normal")
	var token: int = _challenge_token
	var elapsed: int = maxi(0, Time.get_ticks_msec() - _challenge_shown_ms)
	var is_correct: bool = index == correct_index
	_record_challenge_answer(is_correct, elapsed)
	var explanation: String = String(_mc_current.get("explanation", ""))
	if is_correct:
		_challenge_feedback.add_theme_color_override("font_color", COLOR_OK)
		_challenge_feedback.text = "Isso mesmo! %s" % explanation
		_sound.play("answer_right")
		await get_tree().create_timer(1.55).timeout
		if token != _challenge_token or not _challenge_root.visible:
			return
		_close_challenge_overlay()
		_do_reveal_cat()
	else:
		_challenge_feedback.add_theme_color_override("font_color", COLOR_ERR)
		var correct_text: String = String(options[correct_index]) if correct_index >= 0 and correct_index < options.size() else ""
		_challenge_feedback.text = "Ops! Você perdeu uma vida. A resposta certa era: %s. %s" % [correct_text, explanation]
		_sound.play("life_lost")
		_haptic(80)
		var ended: bool = _apply_challenge_mistake()
		await get_tree().create_timer(3.4).timeout
		if token != _challenge_token or not _challenge_root.visible:
			return
		if ended:
			_close_challenge_overlay()
			_show_fail_overlay()
			return
		_present_mc_question()
		_challenge_feedback.add_theme_color_override("font_color", AppTheme.INK_SOFT)
		_challenge_feedback.text = "Aqui vai outra pergunta. Cada erro custa uma vida; você pode voltar ao tabuleiro quando quiser."

func _do_reveal_cat() -> void:
	if _game == null or _game.completed or _game.game_over:
		return
	var target := Vector2i(-1, -1)
	for r in range(_game.size):
		var c: int = int(_game.solution[r])
		if _game.get_cell(r, c) != GameLogic.CellState.CAT:
			target = Vector2i(r, c)
			break
	if target.x < 0:
		_hint_label.text = "Todos os gatos já estão no tabuleiro."
		return
	var result: Dictionary = _game.reveal_cat(target.x, target.y)
	var result_kind: String = String(result.get("type", "blocked"))
	if result_kind == "blocked":
		_hint_label.text = "Não foi possível revelar um gato agora."
		return
	_game.reveals_used += 1
	_profile["reveals_used_total"] = int(_profile.get("reveals_used_total", 0)) + 1
	_board.sync_from_game(_game.cells)
	_board.flash_cell(target, Color("#FFF1A8"))
	_sound.play("reveal")
	var message: String = "Gato revelado em (coluna %d, linha %d)." % [target.y + 1, target.x + 1]
	if result_kind == "win":
		message = "Gato revelado em (coluna %d, linha %d). Todos os gatos estão no tabuleiro!" % [target.y + 1, target.x + 1]
	_finish_action(message, result_kind == "win", false)

# ---------------------------------------------------------------------------
# Vitória e falha
# ---------------------------------------------------------------------------

func _schedule_victory_overlay() -> void:
	var token: int = _overlay_token
	await get_tree().create_timer(0.62).timeout
	if token != _overlay_token or not is_inside_tree():
		return
	if _game != null and _game.completed and _game_root.visible and not _hint_root.visible and not _challenge_root.visible:
		_show_victory_overlay()

func _schedule_fail_overlay() -> void:
	var token: int = _overlay_token
	await get_tree().create_timer(0.58).timeout
	if token != _overlay_token or not is_inside_tree():
		return
	if _game != null and _game.game_over and not _overlay_root.visible:
		_show_fail_overlay()

func _show_victory_overlay() -> void:
	if _is_replay:
		_show_replay_win_overlay()
		return
	var is_daily: bool = _game.kind == "daily"
	_overlay_mode = "daily_win" if is_daily else "win"
	_overlay_title.text = "Desafio diário!" if is_daily else "Parabéns!"
	_overlay_title.add_theme_color_override("font_color", AppTheme.ACCENT_DARK)
	if is_daily:
		var done_count: int = DailyChallenge.completed_count(_profile)
		_overlay_subtitle.text = "Você completou o tabuleiro de %s! Um gato por linha, coluna e região." % _format_date_br(_game.daily_date)
		_overlay_stats_label.text = "Pontuação: %d  •  Corações: %d\nDias diários completados: %d" % [_game.score, _game.hearts, done_count]
	else:
		_overlay_subtitle.text = "Nível %d concluído! Todos os gatos no lugar." % _game.level
		_overlay_stats_label.text = "Pontuação: %d  •  Corações: %d\nDicas: %d  •  Revelações: %d" % [
			_game.score, _game.hearts, _game.hints_used, _game.reveals_used
		]
	_overlay_stats_label.visible = true
	var lines: Array = []
	var index := 1
	for cell_variant in _game.cat_cells():
		var cell: Vector2i = cell_variant
		lines.append("Gato %d: (%d, %d)" % [index, cell.y + 1, cell.x + 1])
		index += 1
	_coords_label.text = "\n".join(lines)
	_coords_panel.visible = true
	_overlay_primary.text = "Voltar ao início" if is_daily else "Próximo nível"
	_overlay_secondary.text = "Compartilhar" if is_daily else "Voltar ao início"
	_overlay_secondary.visible = true
	# No diário, o botão secundário compartilha; nas fases, volta ao início.
	if not _overlay_secondary.pressed.is_connected(_on_daily_share_pressed):
		_overlay_secondary.pressed.connect(_on_daily_share_pressed)
	_overlay_root.visible = true

func _show_replay_win_overlay() -> void:
	_overlay_mode = "replay_win"
	_overlay_title.text = "Nível %d concluído (replay)!" % _replay_level
	_overlay_title.add_theme_color_override("font_color", AppTheme.ACCENT_DARK)
	_overlay_subtitle.text = "Você concluiu o nível %d de novo, sem alterar o progresso." % _replay_level
	_overlay_stats_label.visible = false
	_overlay_secondary.visible = false
	_overlay_primary.text = "Voltar à seleção"
	_overlay_primary.pressed.disconnect(_on_overlay_primary_pressed)
	_overlay_primary.pressed.connect(_on_replay_back_pressed)
	_overlay_root.visible = true

func _show_replay_fail_overlay() -> void:
	_overlay_mode = "replay_fail"
	_overlay_title.text = "Fim dos corações (replay)"
	_overlay_title.add_theme_color_override("font_color", AppTheme.ACCENT_DARK)
	_overlay_subtitle.text = "Não foi dessa vez no replay do nível %d." % _replay_level
	_overlay_stats_label.visible = false
	_overlay_primary.text = "Tentar de novo"
	_overlay_primary.pressed.disconnect(_on_overlay_primary_pressed)
	_overlay_primary.pressed.connect(_on_replay_retry_pressed)
	_overlay_secondary.text = "Voltar à seleção"
	_overlay_secondary.visible = true
	_overlay_secondary.pressed.disconnect(_on_overlay_secondary_pressed)
	_overlay_secondary.pressed.connect(_on_replay_back_pressed)
	_overlay_root.visible = true

func _on_replay_back_pressed() -> void:
	_is_replay = false
	_show_home()

func _on_replay_retry_pressed() -> void:
	_start_replay(_replay_level)

func _on_daily_share_pressed() -> void:
	if _overlay_mode == "daily_win":
		_on_share_pressed()
		# Mantém o overlay de conclusão visível; o status de compartilhar fica nas configurações.
		# Copia também uma mensagem específica da conquista.
		var text: String = "Completei o Desafio Diário do Miatriz de %s! 🐱🧩" % _format_date_br(_game.daily_date if _game != null else DailyChallenge.today_key())
		DisplayServer.clipboard_set(text)

func _show_fail_overlay() -> void:
	if _is_replay:
		_show_replay_fail_overlay()
		return
	_overlay_mode = "fail"
	_overlay_title.text = "Fim dos corações"
	_overlay_title.add_theme_color_override("font_color", AppTheme.ACCENT_DARK)
	_overlay_subtitle.text = "Não foi dessa vez. Respire e tente de novo!"
	_overlay_stats_label.visible = true
	_overlay_stats_label.text = "Pontuação: %d  •  Dicas: %d  •  Revelações: %d" % [
		_game.score, _game.hints_used, _game.reveals_used
	]
	_coords_panel.visible = false
	_overlay_primary.text = "Tentar de novo"
	_overlay_secondary.text = "Voltar ao início"
	_overlay_root.visible = true

# ---------------------------------------------------------------------------
# Teclado físico (opcional, para quem joga no computador)
# ---------------------------------------------------------------------------

func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event: InputEventKey = event
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_ESCAPE:
		if _challenge_root.visible:
			_on_challenge_back_pressed()
			get_viewport().set_input_as_handled()
		elif _hint_root.visible:
			_on_hint_secondary_pressed()
			get_viewport().set_input_as_handled()
		return
	if _challenge_mode != "hint_math" or _math_locked or not _challenge_root.visible:
		return
	var keycode: int = key_event.keycode
	if keycode >= KEY_0 and keycode <= KEY_9:
		_on_key_pressed(str(keycode - KEY_0))
		get_viewport().set_input_as_handled()
	elif keycode >= KEY_KP_0 and keycode <= KEY_KP_9:
		_on_key_pressed(str(keycode - KEY_KP_0))
		get_viewport().set_input_as_handled()
	elif keycode == KEY_MINUS or keycode == KEY_KP_SUBTRACT:
		_on_key_pressed("±")
		get_viewport().set_input_as_handled()
	elif keycode == KEY_BACKSPACE:
		_on_key_pressed("Apagar")
		get_viewport().set_input_as_handled()
	elif keycode == KEY_ENTER or keycode == KEY_KP_ENTER:
		_on_math_check_pressed()
		get_viewport().set_input_as_handled()
                    