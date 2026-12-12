extends SceneTree
## Backt die Bilder aller Tarnungen nach waffen/tarnungen/<id>.png (Tarnmuster.bild). Danach `--import`.
##   godot --headless --path spiel --script res://waffen/tarnung_backen.gd

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Tarnmuster.ORDNER))
	for id: String in Herausforderungen.LACKIERUNGEN:
		if Herausforderungen.LACKIERUNGEN[id].get("art", "") == "motiv":
			continue  # handgestaltete Motive nicht überschreiben
		Tarnmuster.bild(id).save_png(ProjectSettings.globalize_path(Tarnmuster.ORDNER + id + ".png"))
		print("gebacken: %s" % id)
	quit()
