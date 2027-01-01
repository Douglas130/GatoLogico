extends SceneTree
## Teste 1.3.1: rádio próxima/anterior de verdade.
## Prova: playlist com as 7 faixas (01,03,04,06,07,09,10), next/prev ciclam
## nos dois sentidos com wrap, o stream do player troca de verdade, e loop,
## on/off e volume são mantidos. Headless, sem depender de ouvir.
## Uso: godot --headless --path . -s tests/test_radio_131.gd

const ESPERADAS := ["01-piano-calmo", "03-caixa-de-musica", "04-violao-dedilhado", "06-marimba-fofa", "07-jazz-leve", "09-chiptune-calmo", "10-bossa-nova-leve"]

var _failures: int = 0

func _check(condition: bool, message: String) -> void:
	if condition:
		print("  ok  " + message)
	else:
		_failures += 1
		printerr("FALHA: " + message)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	print("=== Teste Miatriz 1.3.1: rádio next/prev ===")
	var sfx := SoundFx.new()
	root.add_child(sfx)
	await process_frame

	# 1) Playlist descoberta por completo: as 7 faixas reais, na ordem.
	_check(sfx.radio_track_count() == 7, "playlist tem 7 faixas (obtidas: %d)" % sfx.radio_track_count())
	_check(sfx.radio_track_names() == ESPERADAS, "faixas na ordem 01,03,04,06,07,09,10 (got %s)" % str(sfx.radio_track_names()))

	# 2) Próxima: percorre as 7 com wrap e o stream do player troca.
	var vistos := {}
	var streams := {}
	var idx0: int = sfx.get_radio_index()
	var trocou: bool = true
	var anterior: String = sfx.radio_playing_stream_path()
	for i in range(7):
		sfx.next_track()
		vistos[sfx.get_radio_index()] = true
		streams[sfx.current_track_path()] = true
		var agora: String = sfx.radio_playing_stream_path()
		if agora == anterior and i > 0:
			trocou = false
		anterior = agora
	_check(vistos.size() == 7, "next percorre os 7 índices (vistos: %d)" % vistos.size())
	_check(streams.size() == 7, "next percorre as 7 faixas distintas")
	_check(trocou, "o stream do player troca a cada próxima")
	sfx.next_track()
	_check(sfx.get_radio_index() == (idx0 + 8) % 7, "next dá wrap no 8º clique (idx %d)" % sfx.get_radio_index())

	# 3) Anterior: sentido inverso com wrap.
	var idx_before: int = sfx.get_radio_index()
	sfx.prev_track()
	_check(sfx.get_radio_index() == (idx_before - 1 + 7) % 7, "prev volta um índice com wrap")
	var idx_p1: int = sfx.get_radio_index()
	var nomes_prev := {}
	for i in range(7):
		sfx.prev_track()
		nomes_prev[sfx.get_radio_index()] = true
	_check(nomes_prev.size() == 7, "prev percorre as 7 faixas (vistos: %d)" % nomes_prev.size())
	_check(sfx.get_radio_index() == idx_p1, "prev retorna ao índice após volta completa (7 cliques)")
	sfx.prev_track()
	_check(sfx.get_radio_index() == (idx_p1 - 1 + 7) % 7, "prev continua voltando com wrap")

	# 4) On/off mantido: desligada, next muda o índice sem tocar; ao ligar,
	#    toca a faixa nova.
	sfx.set_music_enabled(false)
	var idx_off: int = sfx.get_radio_index()
	var stream_off: String = sfx.radio_playing_stream_path()
	sfx.next_track()
	_check(sfx.get_radio_index() == (idx_off + 1) % 7, "com rádio desligada o índice ainda muda")
	_check(sfx.radio_playing_stream_path() == stream_off, "com rádio desligada nenhum stream novo toca")
	sfx.set_music_enabled(true)
	_check(sfx.radio_playing_stream_path() == sfx.current_track_path(), "ao ligar, toca a faixa selecionada")

	# 5) Volume salvo atravessa next/prev.
	sfx.set_radio_volume_percent(40)
	sfx.next_track()
	sfx.prev_track()
	sfx.prev_track()
	_check(sfx.get_radio_volume_percent() == 40, "volume 40%% preservado após next/prev (got %d)" % sfx.get_radio_volume_percent())

	# 6) Loop mantido: fim de faixa avança com wrap.
	var idx_loop: int = sfx.get_radio_index()
	sfx.call("_on_radio_finished")
	_check(sfx.get_radio_index() == (idx_loop + 1) % 7, "fim de faixa avança (loop) com wrap")
	sfx.set_music_enabled(false)

	print("RESULTADO: %s" % ("TODOS OK" if _failures == 0 else "%d FALHAS" % _failures))
	quit(0 if _failures == 0 else 1)