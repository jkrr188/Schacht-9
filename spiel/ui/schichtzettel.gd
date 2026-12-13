class_name Schichtzettel
extends VBoxContainer
## Schichtzettel im HUD (rechts oben, links steht die Zielleiste): die Marke, die man trägt, die Rohkristalle in der Tasche und darunter die
## Meisterstücke aus den Stationsmaschinen, jedes in der Farbe seines Zweigs; darunter, sobald man ihr auf der Spur ist, der Stand der Geheimquest. Ohne Marke,
## Ausbau und Quest bleibt er unsichtbar.

const SCHRIFT := 17

var schicht: Schichtwerk


func verbinden(s: Schichtwerk) -> Schichtzettel:
	schicht = s
	s.marke_genommen.connect(func(_k: String): zeigen())
	s.ausbau_genommen.connect(func(_k: String): zeigen())
	s.kristalle_geaendert.connect(func(_n: int): zeigen())
	return self


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_left = -300
	offset_right = -24
	offset_top = 84
	alignment = BoxContainer.ALIGNMENT_BEGIN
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
	if schicht.kristalle_gefunden > 0:
		liste.append([tr("Rohkristalle ×%d") % schicht.kristalle, Grubenbau.KRISTALL.lightened(0.3)])
	for kennung in schicht.ausbauten:
		var a: Dictionary = Zweige.AUSBAUTEN[kennung]
		liste.append(["· " + tr(a.name), (Zweige.ZWEIGE[a.zweig].farbe as Color).lightened(0.35)])
	# Geheimquest (quest/questwerk.gd): erst sichtbar, wenn man ihr auf der Spur ist
	var quest: Questwerk = schicht.bunker.quest if schicht.bunker != null else null
	if quest != null:
		var zeilen_quest := quest.zettel()
		for i in zeilen_quest.size():
			liste.append([zeilen_quest[i], Color(0.6, 0.93, 1.0) if i == 0 else Color(0.78, 0.9, 0.95)])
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
