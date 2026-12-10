extends SceneTree
## Backt für jede Waffe eine Normal-Map aus ihrem Farbatlas (Maserung, Riffelung, Kratzer, Lackkanten als feines Relief):
##   godot --headless --path spiel --script res://waffen/optik_backen.gd      danach:  godot --headless --path spiel --import
## Ergebnis: assets/waffen/werkstoff/<waffe>_normal.png. Neu backen, wenn sich ein Farbatlas ändert.

const ORDNER := "res://assets/waffen/werkstoff/"
const TIEFE := 18.0          ## Stärke des Reliefs
const WEICH := 12            ## Teiler für die Unschärfe: nur Feines zählt, Farbflächen bleiben eben


func _init() -> void:
	for kennung: String in Arsenal.ALLE:
		var quelle := ProjectSettings.globalize_path(ORDNER + kennung + "_farbe.png")
		if not FileAccess.file_exists(quelle):
			continue
		var farbe := Image.load_from_file(quelle)
		farbe.convert(Image.FORMAT_RGB8)
		# halbe Auflösung: Pixelrauschen des Atlas würde als Glitzern auf dem Stahl enden, Maserung und Riffelung bleiben
		farbe.resize(farbe.get_width() / 2, farbe.get_height() / 2, Image.INTERPOLATE_LANCZOS)
		var b := farbe.get_width()
		var h := farbe.get_height()
		var grob := farbe.duplicate() as Image
		grob.resize(b / WEICH, h / WEICH, Image.INTERPOLATE_LANCZOS)
		grob.resize(b, h, Image.INTERPOLATE_CUBIC)
		var fein := farbe.get_data()
		var weich := grob.get_data()
		var hoehe := PackedFloat32Array()
		hoehe.resize(b * h)
		for i in b * h:
			var j := i * 3
			var hell := 0.3 * fein[j] + 0.59 * fein[j + 1] + 0.11 * fein[j + 2]
			var mittel := 0.3 * weich[j] + 0.59 * weich[j + 1] + 0.11 * weich[j + 2]
			hoehe[i] = clampf((hell - mittel) / 255.0, -0.25, 0.25) + 0.5
		var relief := Image.create_from_data(b, h, false, Image.FORMAT_RF, hoehe.to_byte_array())
		relief.bump_map_to_normal_map(TIEFE)
		relief.convert(Image.FORMAT_RGB8)
		relief.save_png(ProjectSettings.globalize_path(ORDNER + kennung + "_normal.png"))
		print("gebacken: %s_normal.png" % kennung)
	quit()
