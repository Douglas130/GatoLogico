extends Control
## Janela clara no padrão visual do Miatriz (1.3.2): cantos arredondados,
## título e texto legíveis, botões do jogo, fechar pelo botão X ou toque fora.
## Compatível com o contrato usado pelos testes de diálogo (dialog_text,
## add_button, custom_action, get_ok_button, popup_centered).

signal custom_action(action: String)
signal canceled
signal close_requested

var dialog_text: String = "":
	set(value):
		dialog_text = value
		if _message != null:
			_message.text = value
var title_text: String = "":
	set(value):
		title_text = value
		if _title != null:
			_title.text = value
var _title: Label = null
var _message: Label = null
var _buttons: HBoxContainer = null
var _dummy_ok: Button = null
var _panel: PanelContainer = null

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := ColorRect.new()
	dim.color = Color(0.16, 0.12, 0.10, 0.58)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(func(event: InputEvent) -> void:
		if (event is InputEventMouseButton and (event as InputEventMouseButton).pressed) \
				or (event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed):
			close_dialog())
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	_panel.custom_minimum_size = Vector2(460, 0)
	AppTheme.style_panel(_panel, AppTheme.SURFACE, 28, AppTheme.TEAL, 2, true, 24, 22)
	center.add_child(_panel)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_panel.add_child(vbox)
	var header := HBoxContainer.new()
	vbox.add_child(header)
	_title = Label.new()
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_font_size_override("font_size", 23)
	_title.add_theme_color_override("font_color", AppTheme.INK)
	header.add_child(_title)
	var close_btn := AppTheme.make_button("✕", false, 18)
	close_btn.custom_minimum_size = Vector2(44, 44)
	close_btn.pressed.connect(close_dialog)
	header.add_child(close_btn)
	_message = Label.new()
	_message.text = dialog_text
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.add_theme_font_size_override("font_size", 17)
	_message.add_theme_color_override("font_color", AppTheme.INK)
	vbox.add_child(_message)
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("separation", 12)
	vbox.add_child(_buttons)
	_dummy_ok = Button.new()
	_dummy_ok.visible = false
	add_child(_dummy_ok)
	_title.text = title_text
	_message.text = dialog_text

func add_button(text: String, primary: bool = false) -> Button:
	var b := AppTheme.make_button(text, primary, 17, AppTheme.TEAL)
	b.custom_minimum_size = Vector2(0, 52)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(func() -> void:
		custom_action.emit(text)
		close_dialog())
	_buttons.add_child(b)
	return b

func get_ok_button() -> Button:
	return _dummy_ok

func popup_centered(_minsize: Vector2i = Vector2i.ZERO) -> void:
	visible = true
	show()

func close_dialog() -> void:
	if not visible:
		return
	canceled.emit()
	close_requested.emit()
	queue_free()
