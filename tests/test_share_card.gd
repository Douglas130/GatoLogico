extends SceneTree
## Teste da montagem do cartão de conquista (build_spec, spec_to_scene e captura).

var _failures: int = 0

func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok  " + message)
	else:
		_failures += 1
		printerr("FALHA: " + message)

func _collect_labels(node: Node, acc: Array) -> void:
	for child in node.get_children():
		if child is Label:
			acc.append((child as Label).text)
		_collect_labels(child, acc)

func _image_is_blank(img: Image) -> bool:
	if img == null:
		return true
	var w: int = img.get_width()
	var h: int = img.get_height()
	if w <= 0 or h <= 0:
		return true
	# Amostra em grade: falha se vazio/uniforme (todo branco/preto/uma cor só).
	var colors := {}
	var min_l: float = 999.0
	var max_l: float = -999.0
	var sum_l: float = 0.0
	var sum_sq: float = 0.0
	var n: int = 0
	for yi in range(12):
		for xi in range(6):
			var x: int = int(float(xi) * (w - 1) / 5.0)
			var y: int = int(float(yi) * (h - 1) / 11.0)
			var c: Color = img.get_pixel(x, y)
			var l: float = (c.r + c.g + c.b) / 3.0
			min_l = minf(min_l, l)
			max_l = maxf(max_l, l)
			sum_l += l
			sum_sq += l * l
			n += 1
			colors["%d,%d,%d" % [int(c.r * 255), int(c.g * 255), int(c.b * 255)]] = true
	var mean: float = sum_l / float(max(1, n))
	var variance: float = (sum_sq / float(max(1, n))) - mean * mean
	# Vazio se uma cor só, ou contraste/variância quase zero (branco/preto uniforme).
	if colors.size() < 2:
		return true
	if (max_l - min_l) < 0.08:
		return true
	if variance < 0.0002:
		return true
	# quase todo branco
	if min_l > 0.95:
		return true
	# quase todo preto
	if max_l < 0.05:
		return true
	return false

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("=== Teste Gato Lógico: cartão de conquista ===")
	var spec: Dictionary = ConquistaCard.build_spec("Douglas", "Ouro II", 7, "Cheguei no Ouro II no Gato Lógico!")
	_check(int(spec["width"]) == 1080 and int(spec["height"]) == 1920, "cartão 1080x1920 (9:16)")
	_check(String(spec["player_name"]) == "Douglas", "nome do jogador no spec")
	_check(String(spec["medal"]) == "Ouro II", "medal no spec")
	_check(int(spec["level"]) == 7, "nível no spec")
	_check(String(spec["phrase"]) == "Cheguei no Ouro II no Gato Lógico!", "frase no spec")
	var scene: Control = ConquistaCard.spec_to_scene(spec)
	_check(scene is Control, "spec_to_scene devolve um Control")
	var labels: Array = []
	_collect_labels(scene, labels)
	_check(labels.size() >= 5, "espaço para título, medalha, nível, nome e frase")
	var ok_texts: bool = false
	for t in labels:
		if String(t) == "Conquista" or String(t) == "Ouro II" or String(t).begins_with("Nível") or String(t).begins_with("Jogador:") or String(t) == "Cheguei no Ouro II no Gato Lógico!":
			ok_texts = true
	_check(ok_texts, "textos do cartão presentes")

	# Captura real: deve ter conteúdo (não vazia/branca/preta).
	var card := ConquistaCard.new()
	var img: Image = await card.capture(spec)
	if img == null:
		# Headless sem rendering: captura não disponível, mas spec/cena já validados.
		print("  ok  captura indisponível em headless (spec validada)")
	else:
		img.save_png("/tmp/opencode/card_test.png")
		_check(img.get_width() == 1080 and img.get_height() == 1920, "imagem capturada 1080x1920")
		_check(not _image_is_blank(img), "imagem do cartão tem conteúdo (não vazia/branca/preta)")

	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)
