extends SceneTree
## Backt Zombie-Stimmen (Stimme), Geräusche der Ferne (Atmo), das Stimmwerk der Resonanzkammer (Kammerklang) und
## Schüsse (Schussklang) als WAV nach klang/gebacken/.
##   godot --headless --path spiel --script res://klang/backen.gd
## Danach einmal importieren (godot --headless --path spiel --import) und die .wav samt .import einchecken.


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Stimme.ORDNER))
	var start := Time.get_ticks_msec()
	for art in Stimme.ARTEN:
		for v in Stimme.VARIANTEN:
			var wav := Stimme.rechnen(art, v)
			wav.save_to_wav(ProjectSettings.globalize_path(Stimme.pfad(art, v)))
			print("%s_%d: %.2f s, Anteil unter 150 Hz %.3f" % [art, v, wav.data.size() / 2.0 / Stimme.RATE, Stimme.anteil_tief(wav)])
	for art in Atmo.ARTEN:
		for v in (1 if art == "grundton" else Atmo.VARIANTEN):
			Atmo.rechnen(art, v).save_to_wav(ProjectSettings.globalize_path(Atmo.pfad(art, v)))
	for art in Kammerklang.ARTEN:
		Kammerklang.rechnen(art).save_to_wav(ProjectSettings.globalize_path(Kammerklang.pfad(art)))
		print("kammer_%s gebacken" % art)
	for art in Schussklang.ARTEN:
		for v in Schussklang.VARIANTEN:
			var wav := Schussklang.rechnen(art, v)
			wav.save_to_wav(ProjectSettings.globalize_path(Schussklang.pfad(art, v)))
			print("schuss_%s_%d: %.2f s, Anteil unter 160 Hz %.2f, Dichte %.2f" % [art, v, wav.data.size() / 2.0 / Schussklang.RATE,
				Schussklang.anteil_tief(wav), Schussklang.dichte(wav)])
	print("fertig in %.1f s" % ((Time.get_ticks_msec() - start) / 1000.0))
	quit()
