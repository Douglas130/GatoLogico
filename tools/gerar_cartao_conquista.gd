extends SceneTree
## Gera o cartão de conquista de exemplo em build/cartao_conquista.png.
## Uso: godot --path . -s tools/gerar_cartao_conquista.gd (precisa de display para capturar).

const OUT_PATH := "res://build/cartao_conquista.png"

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var spec: Dictionary = ConquistaCard.build_spec("Douglas", "Ouro II", 42, "Cheguei no Ouro II no Gato Lógico! Quem manda aqui é o Douglas.")
	var card := ConquistaCard.new()
	var img: Image = await card.capture(spec)
	if img == null:
		push_error("ConquistaCard.capture não retornou imagem (sem display?)")
		quit(1)
		return
	var path: String = ProjectSettings.globalize_path(OUT_PATH)
	var err: int = img.save_png(path)
	if err != OK:
		push_error("Falha ao salvar o cartão: %d" % err)
		quit(1)
		return
	print("CARTAO %s %dx%d" % [path, img.get_width(), img.get_height()])
	print("RESULTADO: TODOS OK")
	quit(0)
