extends SceneTree
## Prints de conferência 1.3.0 em prints-1.3.0/.
## Uso (com display):
##   DISPLAY=:0 XAUTHORITY=/run/user/1000/xauth_qqiURe \
##   godot --path . -s tests/screenshot_130.gd

const OUT_DIR := "res://prints-1.3.0/"

func _initialize() -> void:
	_run.call_deferred()

func _wait_frames(count: int = 3) -> void:
	for i in range(count):
		await process_frame

func _sleep(seconds: float) -> void:
	await create_timer(seconds).timeout

func _shot(file_name: String) -> void:
	await _wait_frames(3)
	RenderingServer.force_draw(true)
	await process_frame
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(OUT_DIR + file_name)
	var err: int = image.save_png(path)
	print("PRINT %s %dx%d err=%d" % [path, image.get_width(), image.get_height(), err])

func _cat(main: Node, game: GameLogic, row: int) -> void:
	main.call("_on_double_tapped", row, int(game.solution[row]))

func _mark(main: Node, row: int, col: int) -> void:
	main.call("_on_single_tapped", row, col)

func _type_answer(main: Node, answer: int) -> void:
	var text: String = str(answer)
	if answer < 0:
		main.call("_on_key_pressed", "±")
		text = str(absi(answer))
	for i in range(text.length()):
		main.call("_on_key_pressed", text[i])

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	SaveManager.delete_save()
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait_frames(8)
	# A abertura tem 30 quadros a 12 fps (~2,5s); capturamos o cartão final,
	# com "Douglas" completo, e então a fechamos.
	await _sleep(2.6)
	await _shot("02_abertura_prof_douglas.png")
	main.call("_hide_opening")
	await _wait_frames(4)

	# Perfil com medalha Ouro II para o mascote aparecer evoluído.
	main.call("_open_profile_overlay")
	await _wait_frames(3)
	var name_edit: LineEdit = main.get("_name_edit")
	name_edit.text = "Douglas"
	main.call("_on_name_changed", "Douglas")
	main.call("_on_avatar_chosen", "fox")
	main.call("_on_frame_chosen", "purple")
	await _wait_frames(2)
	main.call("_close_profile_overlay")
	await _wait_frames(3)
	# Medalha Ouro II para o mascote aparecer evoluído.
	var profile: Dictionary = main.get("_profile")
	profile["completed_levels"] = 40
	profile["current_level"] = 41
	SaveManager.save_data(profile)
	main.set("_profile", profile)
	main.call("_update_home_progress")
	await _wait_frames(6)
	await _shot("01_home_mascote.png")

	# Como jogar v3: cena 7 (arraste) como quadro representativo.
	main.call("_howto_jump_scene", 6)
	await _wait_frames(6)
	await _shot("03_como_jogar_v3.png")
	main.call("_close_howto_v3")
	await _wait_frames(3)

	# Tabuleiro com dica nova em 3 blocos.
	main.call("_on_play_pressed")
	await _wait_frames(5)
	var game: GameLogic = main.get("_game")
	# Prepara um estado com gatos para a primeira dica ser eliminação.
	_cat(main, game, 0)
	await _sleep(0.25)
	_cat(main, game, 1)
	await _sleep(0.25)
	_mark(main, 2, (int(game.solution[2]) + 1) % game.size)
	_mark(main, 3, (int(game.solution[3]) + 1) % game.size)
	await _sleep(0.4)
	main.call("_on_hint_pressed")
	await _wait_frames(4)
	var math_cur: Dictionary = main.get("_math_current")
	_type_answer(main, int(math_cur.get("answer", 0)))
	await _wait_frames(2)
	main.call("_on_math_check_pressed")
	await _sleep(0.95)
	await _wait_frames(4)
	await _shot("04_dica_3_blocos.png")
	# Fecha a dica sem aplicar.
	if bool(main.get("_hint_root").visible):
		main.call("_on_hint_secondary_pressed")
	await _wait_frames(2)

	# Cartão de conquista Miatriz.
	var spec: Dictionary = ConquistaCard.build_spec("Douglas", "Ouro II", 42, "Cheguei no Ouro II no Miatriz!")
	var card := ConquistaCard.new()
	var img: Image = await card.capture(spec)
	if img != null:
		var cp := ProjectSettings.globalize_path(OUT_DIR + "05_cartao_conquista_miatriz.png")
		img.save_png(cp)
		print("PRINT CARTAO %s %dx%d" % [cp, img.get_width(), img.get_height()])
	else:
		print("CARTAO FALHOU")

	SaveManager.delete_save()
	print("PRINTS 1.3.0 CONCLUIDOS")
	quit(0)
