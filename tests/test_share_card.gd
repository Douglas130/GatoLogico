extends SceneTree
## Teste da montagem do cartão de conquista (build_spec e spec_to_scene).

var _failures: int = 0

func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok  " + message)
	else:
		_failures += 1
		printerr("FALHA: " + message)

func _init() -> void:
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

	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)

func _collect_labels(node: Node, acc: Array) -> void:
	for child in node.get_children():
		if child is Label:
			acc.append((child as Label).text)
		_collect_labels(child, acc)
