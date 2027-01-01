extends SceneTree
## Prints REAIS 1.3.2 (540x960, captura do viewport com display X).
## Uso: DISPLAY=:0 godot --path . -s tests/screenshot_132.gd

const OUT_DIR := "res://prints-1.3.3/"

var _failures: int = 0

func _initialize() -> void:
	_run.call_deferred()

func _wait_frames(count: int = 3) -> void:
	for i in range(count):
		await process_frame

func _sleep(seconds: float) -> void:
	await create_timer(seconds).timeout

func _shot(file_name: String) -> void:
	await _wait_frames(4)
	RenderingServer.force_draw(true)
	await process_frame
	var image: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path(OUT_DIR + file_name)
	var err: int = image.save_png(path)
	print("PRINT %s %dx%d err=%d" % [path, image.get_width(), image.get_height(), err])
	if err != OK or image.get_width() != 540 or image.get_height() != 960:
		_failures += 1

func _capture_dialog(main: Node) -> void:
	var dlg: Control = main.get("_update_dialog")
	if dlg == null:
		print("FALHA: _update_dialog ausente")
		_failures += 1
		return
	dlg.show()
	await _wait_frames(3)

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	SaveManager.delete_save()
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait_frames(6)

	# 07) Frame da abertura Prof. Douglas (quadro final com título, antes de pular).
	await _sleep(2.6)
	await _shot("07_abertura_douglas.png")
	main.call("_hide_opening")
	await _sleep(0.4)
	await _wait_frames(4)

	# Perfil Douglas com fundo lavender.
	main.call("_open_profile_overlay")
	await _wait_frames(3)
	var name_edit: LineEdit = main.get("_name_edit")
	name_edit.text = "Douglas"
	main.call("_on_name_changed", "Douglas")
	main.call("_on_avatar_chosen", "fox")
	main.call("_on_frame_chosen", "purple")
	main.call("_on_background_chosen", "lavender")
	await _wait_frames(3)
	# 04) Perfil com cor de fundo escolhida.
	await _shot("04_perfil_fundo_avatar.png")
	main.call("_close_profile_overlay")
	await _wait_frames(3)

	# Progresso de medalha (5 concluídos faltam 1 para Bronze II).
	var p: Dictionary = main.get("_profile")
	p["completed_levels"] = 5
	p["current_level"] = 6
	p["stars"] = {"1": 3, "2": 3, "3": 2, "4": 3, "5": 1}
	p["daily"]["streak"] = 3
	SaveManager.save_data(p)
	main.set("_profile", p)
	main.call("_show_home")
	await _wait_frames(4)
	# 01) Menu com progresso da medalha (barrinha + texto + streak 🔥).
	await _shot("01_menu_progresso_medalha.png")

	# 02) Janela de atualização nova (visual do jogo).
	UpdateChecker.set_transport(func(url: String) -> Dictionary:
		return {"ok": true, "data": "{\"version\": \"1.9.9\", \"versionCode\": 99, \"apkUrl\": \"https://exemplo/Miatriz-1.9.9.apk\", \"notes\": \"Novidades de teste: mais fases e estrelas!\"}"})
	main.call("_on_check_update_pressed")
	await _wait_frames(4)
	await _capture_dialog(main)
	await _shot("02_update_janela_nova.png")
	main.call("_close_update_dialog")
	UpdateChecker.set_transport(Callable())
	await _wait_frames(3)

	# 03) Grade de níveis com rolagem + estrelas (30 níveis liberados).
	p["current_level"] = 30
	p["completed_levels"] = 29
	SaveManager.save_data(p)
	main.set("_profile", p)
	main.call("_on_levels_pressed")
	await _wait_frames(6)
	await _shot("03_grade_niveis_estrelas.png")
	main.call("_close_levels_overlay")
	await _wait_frames(3)

	# 05) Tabuleiro com modo daltônico (letras A/B/C... nas regiões).
	p["settings"]["colorblind"] = true
	SaveManager.save_data(p)
	main.set("_profile", p)
	main.call("_start_level", 1)
	await _wait_frames(8)
	await _shot("05_tabuleiro_daltonico.png")

	# 06) Fonte grande (configurações abertas via engrenagem / menu).
	p["settings"]["large_font"] = true
	SaveManager.save_data(p)
	main.set("_profile", p)
	main.call("_sync_settings_switches")
	main.call("_apply_font_scale_to_all")
	main.call("_open_settings_overlay")
	await _wait_frames(5)
	await _shot("06_fonte_grande.png")

	SaveManager.delete_save()
	print("PRINTS 1.3.2 CONCLUIDOS — falhas: %d" % _failures)
	quit(0 if _failures == 0 else 1)
