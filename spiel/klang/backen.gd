extends SceneTree
## Backt Zombie-Stimmen (Stimme) und Geräusche der Ferne (Atmo) als WAV nach klang/gebacken/.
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
	print("fertig in %.1f s" % ((Time.get_ticks_msec() - start) / 1000.0))
	quit()
