extends SceneTree
## Suíte 1.3.2: versão, fundo avatar, estrelas/melhor marca, streak,
## daltônico, fonte maior, janela atualização, grade níveis, compartilhar.

var _failures: int = 0

func _check(cond: bool, msg: String) -> void:
	if cond:
		print("  ok  " + msg)
	else:
		_failures += 1
		printerr("FALHA: " + msg)

func _wait(n: int = 3) -> void:
	for i in range(n):
		await process_frame

func _click(btn: Button) -> void:
	var pos: Vector2 = btn.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = pos; motion.global_position = pos
	root.push_input(motion, true)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT; down.pressed = true
	down.position = pos; down.global_position = pos
	root.push_input(down, true)
	await process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT; up.pressed = false
	up.position = pos; up.global_position = pos
	root.push_input(up, true)
	await _wait(2)

func _run() -> void:
	print("=== Teste Miatriz 1.3.2 ===")
	SaveManager.delete_save()
	var main: Control = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait(8)
	main.call("_hide_opening")
	await _wait(8)

	# 1) Versão.
	_check(int(main.get("APP_VERSION_CODE")) == 13, "versionCode 13")
	_check(String(main.get("APP_VERSION")) == "1.3.8", "versionName 1.3.8")

	# 2) Avatar background persiste.
	var profile: Dictionary = SaveManager.default_data()
	_check(String(profile.get("avatar_bg", "")) == "cream", "fundo padrão cream")
	main.call("_open_profile_overlay")
	_check(main.get("_bg_choice_buttons").size() == AvatarArt.BACKGROUNDS.size(), "6 botões de cor de fundo")
	main.call("_on_background_chosen", "lavender")
	_check(String(main.get("_profile").get("avatar_bg", "")) == "lavender", "fundo aplicado no perfil")
	_check(String(main.get("_profile_preview").background) == "lavender", "prévia imediata do fundo")
	main.call("_close_profile_overlay")
	main.call("_show_home")
	_check(String(main.get("_home_avatar").background) == "lavender", "fundo aplicado no avatar da home")
	_check(String(SaveManager.load_data().get("avatar_bg", "")) == "lavender", "fundo persiste no save")
	SaveManager.save_data(SaveManager.default_data())

	# 3) Estrelas: melhor marca nunca piora.
	var p2: Dictionary = SaveManager.default_data()
	_check(SaveManager.stars_for_level(p2, 1) == 0, "sem estrela inventada para nível novo")
	_check(SaveManager.record_level_stars(p2, 1, 3), "registra 3 estrelas")
	_check(not SaveManager.record_level_stars(p2, 1, 2), "rejogar pior não rebaixa marca")
	_check(SaveManager.stars_for_level(p2, 1) == 3, "melhor marca preservada (3)")
	_check(SaveManager.record_level_stars(p2, 1, 3) == false, "mesma marca não altera")
	SaveManager.save_data(p2)
	_check(SaveManager.stars_for_level(SaveManager.load_data(), 1) == 3, "estrelas persistem")

	# 4) Streak: ontem/hoje/quebra (datas fixas).
	var d0 := "2026-12-30"
	var d1 := "2026-12-31"
	var d2 := "2027-01-01"
	_check(DailyChallenge.prev_key(d1) == d0, "prev_key calcula dia anterior")
	_check(DailyChallenge.current_streak([d0, d1], d1) == 2, "streak 2 em dois dias seguidos")
	_check(DailyChallenge.current_streak([d0, d1], d2) == 2, "sem punição: hoje sem jogar conta até ontem")
	_check(DailyChallenge.current_streak([d0, d2], d2) == 1, "quebra de sequência reinicia em 1")
	_check(DailyChallenge.current_streak([], d2) == 0, "sem dias = streak 0")

	# 5) Daltônico e fonte maior persistem + aplicação.
	var p3: Dictionary = SaveManager.default_data()
	p3["settings"]["colorblind"] = true
	p3["settings"]["large_font"] = true
	_check(SaveManager.save_data(p3), "salva acessibilidade")
	var loaded: Dictionary = SaveManager.load_data()
	_check(bool(loaded["settings"]["colorblind"]), "modo daltônico persiste")
	_check(bool(loaded["settings"]["large_font"]), "fonte grande persiste")
	main.set("_profile", loaded)
	main.call("_sync_board_colorblind")
	_check(bool(main.get("_board").colorblind_mode), "tabuleiro recebe modo daltônico")
	_check(main.call("_font_scale") > 1.0, "escala de fonte grande aplicada")
	main.call("_apply_font_scale_to_all")

	# 6) Menu: progresso da medalha.
	p3["completed_levels"] = 5
	main.set("_profile", p3)
	main.call("_show_home")
	var mp: String = String(main.get("_medal_progress_label").text)
	_check(mp.contains("Falta") and mp.contains("Bronze II"), "texto de progresso: %s" % mp)
	# Nota: versao 1.3.3 usa plural condicional "1 nível"/"N níveis" via main.gd
	_check(main.get("_medal_progress_bar").value > 0.0, "barrinha de progresso preenchida")

	# 7) Grade de níveis com rolagem e estrelas.
	p3["current_level"] = 30
	p3["completed_levels"] = 29
	p3["stars"] = {"1": 3, "2": 2}
	main.call("_on_levels_pressed")
	await _wait(5)
	var sc: Node = main.get("_levels_root").find_child("LevelsScroll", true, false)
	_check(sc is ScrollContainer, "ScrollContainer presente na grade de níveis")
	_check(sc.get_v_scroll_bar().max_value > 0.0, "rolagem vertical ativa até o nível 30")
	var texts: Array = []
	for child in sc.get_node("LevelsGrid").get_children():
		if child is Button:
			texts.append((child as Button).text)
	_check(texts.size() == 30, "30 níveis na grade")
	_check(String(texts[0]).contains("★★★"), "estrelas exibidas no nível 1")
	main.call("_close_levels_overlay")

	# 8) Janela de atualização: 3 retornos + fechar.
	UpdateChecker.set_transport(func(url: String) -> Dictionary:
		return {"ok": true, "data": "{\"version\": \"1.9.9\", \"versionCode\": 99, \"apkUrl\": \"https://exemplo/a.apk\", \"notes\": \"Novidades\"}"})
	main.call("_on_check_update_pressed")
	await _wait(3)
	_check(main.get("_update_dialog") != null, "diálogo de versão nova criado")
	_check(String(main.get("_update_dialog").get("dialog_text")).contains("Versão 1.9.9 disponível"), "mensagem de versão nova")
	main.call("_close_update_dialog")
	_check(main.get("_update_dialog") == null and main.get("_update_dim") == null, "fechamento limpa diálogo e dim")
	UpdateChecker.set_transport(func(url: String) -> Dictionary:
		return {"ok": true, "data": "{\"version\": \"1.3.1\", \"versionCode\": 6}"})
	main.call("_on_check_update_pressed")
	await _wait(3)
	_check(String(main.get("_update_dialog").get("dialog_text")).contains("versão mais nova"), "retorno já está na mais nova")
	main.call("_close_update_dialog")
	UpdateChecker.set_transport(func(url: String) -> Dictionary:
		return {"ok": false, "error": "sem conexão"})
	main.call("_on_check_update_pressed")
	await _wait(3)
	_check(String(main.get("_update_dialog").get("dialog_text")).contains("Não foi possível"), "retorno offline")
	main.call("_close_update_dialog")
	UpdateChecker.set_transport(Callable())

	# 9) Compartilhar conquista: nunca botão morto (resultado visível).
	main.call("_on_share_conquest_pressed")
	await _wait(8)
	var dlg_found: bool = false
	for child in main.get_children():
		if child.has_method("close_dialog") and String(child.get("title_text")) == "Cartão de conquista" and String(child.get("dialog_text")) != "":
			dlg_found = true
	_check(dlg_found, "retorno visível de sucesso/erro do compartilhar")

	SaveManager.delete_save()
	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)

func _init() -> void:
	_run.call_deferred()
