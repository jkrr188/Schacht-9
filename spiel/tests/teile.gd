extends SceneTree
## Hilfswerkzeug für Halterungen.WAFFEN: listet die Einzelteile eines Waffenmodells mit Umriss in Modelleinheiten
## (x = Lauf nach vorn, y = oben, z = Seite). Daraus liest man Mündung, Magazin, Schaft und Abzug ab.
##   godot --headless --path spiel --script res://tests/teile.gd -- sturmgewehr

func _init() -> void:
	var argumente := OS.get_cmdline_user_args()
	for kennung in (argumente if not argumente.is_empty() else Arsenal.ALLE):
		var d := Arsenal.daten(kennung)
		var modell := (load(d.modell) as PackedScene).instantiate()
		var netz := (modell.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		var arrays := netz.surface_get_arrays(0)
		var zerlegt := Halterungen._einzelteile(arrays[Mesh.ARRAY_VERTEX], arrays[Mesh.ARRAY_INDEX])
		print("%s (%d Teile)" % [kennung, zerlegt.teile.size()])
		var teile: Array = zerlegt.teile.values()
		teile.sort_custom(func(a: AABB, b: AABB): return a.position.x < b.position.x)
		for box: AABB in teile:
			print("  x %6.2f .. %6.2f   y %6.2f .. %6.2f   z %5.2f .. %5.2f   Mitte (%.2f, %.2f)" % [box.position.x, box.end.x,
				box.position.y, box.end.y, box.position.z, box.end.z, box.get_center().x, box.get_center().y])
		modell.free()
	quit()
