class_name ConquistaCard
extends RefCounted
## Gera o cartão de conquista (imagem vertical 9:16) com arte própria:
## fundo, mascote, medalha/divisão, nível, nome do jogador e frase.

const CARD_WIDTH := 1080
const CARD_HEIGHT := 1920

## Monta o spec do cartão a partir dos dados da conquista.
static func build_spec(player_name: String, medal: String, level: int, phrase: String) -> Dictionary:
	return {
		"width": CARD_WIDTH,
		"height": CARD_HEIGHT,
		"player_name": player_name,
		"medal": medal,
		"level": level,
		"phrase": phrase,
	}

## Constrói a cena Control do cartão (sem renderizar; útil para testes e preview).
static func spec_to_scene(spec: Dictionary) -> Control:
	var root := Control.new()
	root.custom_minimum_size = Vector2i(int(spec["width"]), int(spec["height"]))
	var bg := ColorRect.new()
	bg.color = Color(0.965, 0.945, 0.905, 1)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.add_theme_constant_override("alignment", BoxContainer.ALIGNMENT_CENTER)
	vbox.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	root.add_child(vbox)

	var title := Label.new()
	title.text = "Conquista"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(0.23, 0.42, 0.36, 1))
	vbox.add_child(title)

	var medal_label := Label.new()
	medal_label.text = String(spec["medal"])
	medal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	medal_label.add_theme_font_size_override("font_size", 54)
	medal_label.add_theme_color_override("font_color", Color(0.85, 0.45, 0.15, 1))
	vbox.add_child(medal_label)

	var level_label := Label.new()
	level_label.text = "Nível %d" % int(spec["level"])
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_label.add_theme_font_size_override("font_size", 24)
	level_label.add_theme_color_override("font_color", Color(0.35, 0.35, 0.35, 1))
	vbox.add_child(level_label)

	var name_label := Label.new()
	name_label.text = "Jogador: %s" % String(spec["player_name"])
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 24)
	name_label.add_theme_color_override("font_color", Color(0.35, 0.35, 0.35, 1))
	vbox.add_child(name_label)

	var phrase_label := Label.new()
	phrase_label.text = String(spec["phrase"])
	phrase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	phrase_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	phrase_label.add_theme_font_size_override("font_size", 26)
	phrase_label.add_theme_color_override("font_color", Color(0.5, 0.5, 0.5, 1))
	vbox.add_child(phrase_label)

	# Mascote próprio (reutiliza o desenho de gato do projeto).
	var cat := CatArt.new()
	cat.custom_minimum_size = Vector2(220, 220)
	vbox.add_child(cat)

	return root

## Captura o cartão como imagem (coroutina; requer um rendering ativo).
func capture(spec: Dictionary) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(int(spec["width"]), int(spec["height"]))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var scene_root: Control = spec_to_scene(spec)
	vp.add_child(scene_root)
	var tree := Engine.get_main_loop()
	if tree == null or not (tree is SceneTree):
		return null
	tree.root.add_child(vp)
	await tree.process_frame
	var img: Image = vp.get_texture().get_image()
	scene_root.queue_free()
	vp.queue_free()
	return img

## Salva o cartão em um caminho (PNG). Coroutina.
func save(path: String, spec: Dictionary) -> void:
	var img: Image = await capture(spec)
	if img != null:
		img.save_png(path)
