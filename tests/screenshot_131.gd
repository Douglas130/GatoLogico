extends SceneTree
## Prints de conferência 1.3.1 em prints-1.3.1/.
## Cobertura: como-jogar em vídeo (4 quadros: proibido/X/gato/arrasto),
## tabuleiro com eixos (x→/y↓), dica 1.3.1 (casa destacada + textos visíveis
## juntos + nota da coordenada na 1ª dica), engrenagem no jogo, Configurações
## via engrenagem e os dois diálogos de atualização.
## Uso (com display):
##   DISPLAY=:0 XAUTHORITY=/run/user/1000/xauth_qqiURe \
##   godot --path . -s tests/screenshot_131.gd

const OUT_DIR := "res://prints-1.3.1/"

var _failures: int = 0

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
	if err != OK:
		_failures += 1

func _type_answer(main: Node, answer: int) -> void:
	var text: String = str(answer)
	if answer < 0:
		main.call("_on_key_pressed", "±")
		text = str(absi(answer))
	for i in range(text.length()):
		main.call("_on_key_pressed", text[i])

## Quadro do vídeo do como-jogar no tempo pedido (sem áudio no print).
func _video_frame(main: Node, scene_index: int, fname: String) -> void:
	main.call("_build_howto_v3")
	var hr: Control = main.get("_howto_root")
	if hr == null:
		print("FALHA: _howto_root ausente")
		_failures += 1
		return
	hr.visible = true
	var v: VideoStreamPlayer = main.get("_howto_video")
	if v == null:
		print("FALHA: _howto_video ausente")
		_failures += 1
		return
	var t: float = float(main.call("_howto_scene_start", scene_index)) + 0.7
	v.stop()
	v.stream_position = clampf(t, 0.0, 36.9)
	v.volume_db = -60.0
	v.play()
	await _sleep(0.55)
	await _shot(fname)
	v.stop()

## Diálogo de atualização capturável: exclusive=false só no harness de print.
func _capture_dialog(main: Node) -> void:
	var dlg: AcceptDialog = main.get("_update_dialog")
	if dlg == null:
		print("FALHA: _update_dialog ausente")
		_failures += 1
		return
	dlg.hide()
	dlg.exclusive = false
	dlg.popup_centered(Vector2i(480, 280))
	await _wait_frames(3)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	SaveManager.delete_save()
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait_frames(8)
	await _sleep(2.6)
	main.call("_hide_opening")
	await _wait_frames(4)

	# Perfil Douglas (como nos prints 1.3.0).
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
	await _shot("01_home.png")

	# ---- Como jogar em vídeo: 4 quadros de movimento contínuo ----
	await _video_frame(main, 3, "02_como_jogar_proibido.png")   # cena 4: não encostar
	await _video_frame(main, 4, "03_como_jogar_x.png")          # cena 5: um toque marca X
	await _video_frame(main, 5, "04_como_jogar_gato.png")       # cena 6: dois toques coloca o gato
	await _video_frame(main, 6, "05_como_jogar_arrasto.png")    # cena 7: arraste
	main.call("_close_howto_v3")
	await _wait_frames(3)

	# ---- Jogo: tabuleiro com eixos (x → / y ↓) ----
	main.call("_start_level", 1)
	await _wait_frames(6)
	await _shot("06_tabuleiro_eixos.png")

	var game: GameLogic = main.get("_game")
	main.call("_on_double_tapped", 0, int(game.solution[0]))
	await _sleep(0.4)

	# ---- Primeira dica: casa destacada + textos + nota da coordenada ----
	main.call("_on_hint_pressed")
	await _wait_frames(4)
	var math_cur: Dictionary = main.get("_math_current")
	_type_answer(main, int(math_cur.get("answer", 0)))
	await _wait_frames(2)
	main.call("_on_math_check_pressed")
	await _sleep(0.95)
	await _wait_frames(5)
	await _shot("07_dica_primeira.png")
	if bool(main.get("_hint_root").visible) and bool(main.get("_hint_coord_note").visible):
		print("OK dica 1: cartão visível e nota (x, y) visível")
	else:
		print("FALHA: dica 1 sem cartão/nota visível")
		_failures += 1
	main.call("_on_hint_secondary_pressed")
	await _wait_frames(3)

	# ---- Segunda dica: sem nota (curta, sem poluir) ----
	main.call("_on_hint_pressed")
	await _wait_frames(4)
	math_cur = main.get("_math_current")
	_type_answer(main, int(math_cur.get("answer", 0)))
	await _wait_frames(2)
	main.call("_on_math_check_pressed")
	await _sleep(0.95)
	await _wait_frames(5)
	await _shot("08_dica_segunda.png")
	main.call("_on_hint_secondary_pressed")
	await _wait_frames(3)

	# ---- Engrenagem no jogo + Configurações sem perder a partida ----
	await _shot("09_engrenagem_no_jogo.png")
	var gear: Node = main.get("_game_root").find_child("GameGearButton", true, false)
	if gear == null:
		print("FALHA: engrenagem ausente")
		_failures += 1
	else:
		(gear as Button).emit_signal("pressed")
	await _wait_frames(4)
	await _shot("10_config_via_engrenagem.png")
	main.call("_close_settings_overlay")
	await _wait_frames(3)

	# ---- Diálogos de atualização (defeito 1.3.0: nunca apareciam) ----
	UpdateChecker.set_transport(func(url: String) -> Dictionary:
		return {"ok": true, "data": "{\"version\": \"1.9.9\", \"versionCode\": 99, \"apkUrl\": \"https://exemplo/Miatriz-1.9.9.apk\", \"notes\": \"Novidades\"}"})
	main.call("_on_check_update_pressed")
	await _wait_frames(3)
	await _capture_dialog(main)
	await _shot("11_update_versao_nova.png")
	var dlg_a: AcceptDialog = main.get("_update_dialog")
	if dlg_a != null:
		dlg_a.queue_free()
	await _wait_frames(2)
	var real_text: String = ""
	var f := FileAccess.open("res://update.json", FileAccess.READ)
	if f != null:
		real_text = f.get_as_text()
		f.close()
	UpdateChecker.set_transport(func(url: String) -> Dictionary:
		return {"ok": true, "data": real_text})
	main.call("_on_check_update_pressed")
	await _wait_frames(3)
	await _capture_dialog(main)
	await _shot("12_update_versao_atual.png")
	UpdateChecker.set_transport(Callable())

	SaveManager.delete_save()
	print("PRINTS 1.3.1 CONCLUIDOS — falhas: %d" % _failures)
	quit(0 if _failures == 0 else 1)