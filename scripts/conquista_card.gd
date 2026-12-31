class_name ConquistaCard
extends RefCounted
## Gera o cartão de conquista (imagem vertical 9:16) com arte própria:
## fundo, mascote, medalha/divisão, nível, nome do jogador e frase.

const CARD_WIDTH := 1080
const CARD_HEIGHT := 1920

static func build_spec(player_name: String, medal: String, level: int, phrase: String) -> Dictionary:
	return {
		"width": CARD_WIDTH,
		"height": CARD_HEIGHT,
		"player_name": player_name,
		"medal": medal,
		"level": level,
		"phrase": phrase,
	}

static func spec_to_scene(spec: Dictionary) -> Control:
	var w: int = int(spec.get("width", CARD_WIDTH))
	var h: int = int(spec.get("height", CARD_HEIGHT))
	var root := Control.new()
	root.name = "ConquestCard"
	root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	root.position = Vector2.ZERO
	root.size = Vector2(w, h)
	root.custom_minimum_size = Vector2(w, h)

	# Fundo
	var bg := ColorRect.new()
	bg.color = Color(0.965, 0.945, 0.905, 1.0)
	bg.position = Vector2.ZERO
	bg.size = Vector2(w, h)
	root.add_child(bg)

	var top := ColorRect.new()
	top.color = Color(0.90, 0.95, 0.93, 1.0)
	top.position = Vector2.ZERO
	top.size = Vector2(w, h * 0.26)
	root.add_child(top)

	var bottom := ColorRect.new()
	bottom.color = Color(0.23, 0.42, 0.36, 1.0)
	bottom.position = Vector2(0, h * 0.76)
	bottom.size = Vector2(w, h * 0.24)
	root.add_child(bottom)

	var border := ReferenceRect.new()
	border.position = Vector2(30, 30)
	border.size = Vector2(w - 60, h - 60)
	border.border_color = Color(0.23, 0.42, 0.36, 0.25)
	border.border_width = 4.0
	border.editor_only = false
	root.add_child(border)

	var y: float = 140.0
	_add_label(root, "GATO LÓGICO", y, 72, Color(0.23, 0.42, 0.36, 1.0), w)
	y += 130
	_add_label(root, "CONQUISTA DESBLOQUEADA", y, 42, Color(0.35, 0.35, 0.35, 1.0), w)
	y += 180

	var medal: String = String(spec.get("medal", ""))
	if medal == "":
		medal = "JOGADOR"
	_add_label(root, medal, y, 100, Color(0.85, 0.45, 0.15, 1.0), w)
	y += 170
	_add_label(root, "Nível %d" % int(spec.get("level", 0)), y, 56, Color(0.18, 0.16, 0.14, 1.0), w)
	y += 120
	_add_label(root, "Jogador: %s" % String(spec.get("player_name", "Jogador")), y, 54, Color(0.23, 0.42, 0.36, 1.0), w)
	y += 150

	var phrase: String = String(spec.get("phrase", ""))
	_add_label(root, phrase, y, 46, Color(0.30, 0.30, 0.30, 1.0), w, true)
	# y += espaço para frase

	# Mascote
	var cat := CatArt.new()
	cat.position = Vector2(w * 0.5 - 170, h * 0.56)
	cat.size = Vector2(340, 340)
	cat.custom_minimum_size = Vector2(340, 340)
	root.add_child(cat)

	_add_label(root, "Chegue lá também!", h * 0.84, 52, Color(1, 1, 1, 0.96), w)
	_add_label(root, "Gato Lógico", h * 0.90, 38, Color(1, 1, 1, 0.86), w)

	return root

static func _add_label(root: Control, text: String, y: float, font_size: int, color: Color, w: float, wrap: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.position = Vector2(80, y)
	lbl.size = Vector2(w - 160, 140 if not wrap else 220)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if wrap else TextServer.AUTOWRAP_OFF
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	root.add_child(lbl)
	return lbl

## Captura o cartão como imagem (coroutina; requer rendering ativo).
func capture(spec: Dictionary) -> Image:
	var w: int = int(spec.get("width", CARD_WIDTH))
	var h: int = int(spec.get("height", CARD_HEIGHT))
	var vp := SubViewport.new()
	vp.size = Vector2i(w, h)
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR

	var scene_root: Control = spec_to_scene(spec)
	scene_root.position = Vector2.ZERO
	scene_root.size = Vector2(w, h)
	vp.add_child(scene_root)

	var tree := Engine.get_main_loop()
	if tree == null or not (tree is SceneTree):
		return null
	var st := tree as SceneTree
	st.root.add_child(vp)
	await st.process_frame
	await st.process_frame
	# força layout/desenho
	scene_root.queue_redraw()
	await st.process_frame
	RenderingServer.force_draw(true)
	await st.process_frame
	var img: Image = vp.get_texture().get_image()
	scene_root.queue_free()
	vp.queue_free()
	return img

func save(path: String, spec: Dictionary) -> void:
	var img: Image = await capture(spec)
	if img != null:
		img.save_png(path)
