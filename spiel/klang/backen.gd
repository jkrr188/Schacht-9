extends SceneTree
## Backt Zombie-Stimmen (Stimme), Geräusche der Ferne (Atmo), das Stimmwerk der Resonanzkammer (Kammerklang),
## Grubenbahn und Seilbahn (Bahnklang), Stationsmaschinen (Maschinenklang),
## Schüsse (Schussklang) und den Soundtrack (Musikstueck) als WAV nach klang/gebacken/.
##   godot --headless --path spiel --script res://klang/backen.gd            alles
##   godot --headless --path spiel --script res://klang/backen.gd -- musik   nur die Musik (gut eine halbe Minute)
##   godot --headless --path spiel --script res://klang/backen.gd -- bahn    nur Grubenbahn und Seilbahn
##   godot --headless --path spiel --script res://klang/backen.gd -- maschinen   nur die Stationsmaschinen
## Danach einmal importieren (godot --headless --path spiel --import) und die .wav samt .import einchecken.


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Stimme.ORDNER))
	var start := Time.get_ticks_msec()
	if "bahn" in OS.get_cmdline_user_args():
		for art in Bahnklang.ARTEN:
			Bahnklang.rechnen(art).save_to_wav(ProjectSettings.globalize_path(Bahnklang.pfad(art)))
		print("Bahnklänge fertig in %.1f s" % ((Time.get_ticks_msec() - start) / 1000.0))
		quit()
		return
	if "maschinen" in OS.get_cmdline_user_args():
		for art in Maschinenklang.ARTEN:
			Maschinenklang.rechnen(art).save_to_wav(ProjectSettings.globalize_path(Maschinenklang.pfad(art)))
		print("Maschinenklänge fertig in %.1f s" % ((Time.get_ticks_msec() - start) / 1000.0))
		quit()
		return
	if "musik" in OS.get_cmdline_user_args():
		_musik()
		print("fertig in %.1f s" % ((Time.get_ticks_msec() - start) / 1000.0))
		quit()
		return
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
	for art in Bahnklang.ARTEN:
		Bahnklang.rechnen(art).save_to_wav(ProjectSettings.globalize_path(Bahnklang.pfad(art)))
		print("bahn_%s gebacken" % art)
	for art in Maschinenklang.ARTEN:
		Maschinenklang.rechnen(art).save_to_wav(ProjectSettings.globalize_path(Maschinenklang.pfad(art)))
		print("maschine_%s gebacken" % art)
	for art in Schussklang.ARTEN:
		for v in Schussklang.VARIANTEN:
			var wav := Schussklang.rechnen(art, v)
			wav.save_to_wav(ProjectSettings.globalize_path(Schussklang.pfad(art, v)))
			print("schuss_%s_%d: %.2f s, Anteil unter 160 Hz %.2f, Dichte %.2f" % [art, v, wav.data.size() / 2.0 / Schussklang.RATE,
				Schussklang.anteil_tief(wav), Schussklang.dichte(wav)])
	_musik()
	print("fertig in %.1f s" % ((Time.get_ticks_msec() - start) / 1000.0))
	quit()


func _musik() -> void:
	for name: String in Musikstueck.alle():
		var wav := Musikstueck.rechnen(name)
		wav.save_to_wav(ProjectSettings.globalize_path(Musikstueck.pfad(name)))
		print("musik_%s: %.1f s" % [name, Musikstueck.proben(name) / float(Musikstueck.RATE)])
