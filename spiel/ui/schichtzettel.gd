class_name Schichtzettel
extends VBoxContainer
## Schichtzettel im HUD (links oben): die Marke, die man trägt, und darunter die Ausbauten aus den Stationsmaschinen,
## jeder in der Farbe seines Zweigs. Ohne Marke und Ausbau bleibt er unsichtbar.

const SCHRIFT := 17

var schicht: Schichtwerk


func verbinden(s: Schichtwerk) -> Schichtzettel:
	schicht = s
	s.marke_genommen.connect(func(_k: String): zeigen())
	s.ausbau_genommen.connect(func(_k: String): zeigen())
	return self


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	offset_left = 20
	offset_top = 84
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 1)
	zeigen()


## Die Zeilen des Zettels: [Text, Farbe] (auch für Tests).
func zeilen() -> Array:
	var liste := []
	if schicht == null:
		return liste
	if schicht.marke != "":
		var m: Dictionary = Grubenmarken.MARKEN[schicht.marke]
		liste.append([tr("Marke %d · %s") % [int(m.nummer), tr(m.name)], (m.farbe as Color).lightened(0.3)])
	for kennung in schicht.ausbauten:
		var a: Dictionary = Zweige.AUSBAUTEN[kennung]
		liste.append(["· " + tr(a.name), (Zweige.ZWEIGE[a.zweig].farbe as Color).lightened(0.35)])
	return liste


func zeigen() -> void:
	for kind in get_children():
		kind.queue_free()
	var liste := zeilen()
	visible = not liste.is_empty()
	for zeile: Array in liste:
		var l := Label.new()
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		l.text = zeile[0]
		l.add_theme_font_size_override("font_size", SCHRIFT)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("outline_size", 4)
		l.modulate = Color(zeile[1], 0.85)
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(l)
