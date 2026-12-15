extends RefCounted
## Bausteine der Menüs im Klub 09: Bilder, Münzen (Bild + Zahl), Angebotskarten „Du gibst → Du bekommst“, Knöpfe mit
## Bild, Reiter, Spielkarten und die Druckuhr. Nur das Aussehen; was ein Klick tut, entscheidet der Klub.
## Alle Maße in Pixeln bei 1080 Zeilen, mal k (UiStil.masstab). Karten sind Knöpfe ohne eigenen Text: ihr Titel steht
## im Meta „titel“ (so finden ihn Tests und der Fokus nach dem Neuaufbau).

const Zeichnung := preload("res://maps/bunker/markt/marktbilder.gd")
const MESSING := Color("d9a55a")
const GOLD := Color("ffd794")
const KNOCHEN := Color("e6dcc2")
const GIBT := Color("e0664f")
const KRIEGT := Color("8fe0a6")
const FEHLT := Color("ff4d31")
const PUNKTE := Color("f2c46b")
const KRISTALL := Color("8be3f0")
const KERN := Color("ff6b45")
const STERN := Color("f5c04a")

enum { NEUTRAL, GEBEN, BEKOMMEN, KNAPP }

var k := 1.0


func _init(masstab: float) -> void:
	k = masstab


func px(v: float) -> int:
	return maxi(1, roundi(v * k))


static func schrift(art := "druck") -> Font:
	if art == "titel":
		return Zeichnung.stempelschrift()
	return Schilder.schrift(art)


func text(inhalt: String, groesse: float, farbe: Color, art := "druck") -> Label:
	var l := Label.new()
	l.text = inhalt
	l.add_theme_font_override("font", schrift(art))
	l.add_theme_font_size_override("font_size", px(groesse))
	l.add_theme_color_override("font_color", farbe)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func bild(motiv: String, farbe: Color, groesse: float) -> Bild:
	return Bild.new(motiv, farbe, px(groesse))


## Münze: Bild und Zahl in einem Kästchen. art: NEUTRAL (Börse), GEBEN (rot), BEKOMMEN (grün), KNAPP (fehlt, kräftig rot).
func muenze(motiv: String, farbe: Color, inhalt: String, art := NEUTRAL, groesse := 22.0) -> PanelContainer:
	var kasten := PanelContainer.new()
	var grund: Color = [Color(1, 1, 1, 0.05), Color(GIBT, 0.12), Color(KRIEGT, 0.1), Color(FEHLT, 0.22)][art]
	var kante: Color = [Color(1, 1, 1, 0.1), Color(GIBT, 0.45), Color(KRIEGT, 0.45), FEHLT][art]
	var stil := flaeche(grund, kante, 1)
	stil.set_corner_radius_all(px(3))
	stil.content_margin_left = px(7)
	stil.content_margin_right = px(10)
	stil.content_margin_top = px(3)
	stil.content_margin_bottom = px(3)
	kasten.add_theme_stylebox_override("panel", stil)
	kasten.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", px(6))
	reihe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kasten.add_child(reihe)
	var b := bild(motiv, farbe, groesse * 1.05)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reihe.add_child(b)
	if inhalt != "":
		reihe.add_child(text(inhalt, groesse, Color("ffb0a0") if art == KNAPP else KNOCHEN))
	return kasten


## Eine Reihe „Du gibst [Münzen] → Du bekommst [Münzen]“. gibt/kriegt: [[motiv, farbe, text], …]; knapp färbt die
## Münzen links kräftig rot (das fehlt dir). links/rechts: Beschriftung über den Seiten (leer = keine).
func tausch(gibt: Array, kriegt: Array, knapp := false, links := "Du gibst", rechts := "Du bekommst") -> HBoxContainer:
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", px(7))
	reihe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if links != "":
		reihe.add_child(_klein(links))
	for m: Array in gibt:
		reihe.add_child(muenze(m[0], m[1], m[2], KNAPP if knapp else GEBEN))
	var p := bild("pfeil", MESSING, 26)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reihe.add_child(p)
	if rechts != "":
		reihe.add_child(_klein(rechts))
	for m: Array in kriegt:
		reihe.add_child(muenze(m[0], m[1], m[2], BEKOMMEN))
	return reihe


func _klein(inhalt: String) -> Label:
	var l := text(Sprache.t(inhalt).to_upper(), 13, Color(KNOCHEN, 0.5))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## Angebotskarte: links das große Bild, rechts Titel, eine Zeile und die Tauschreihe. stehend = Bild oben (Casino).
## siegel: „09“ (echt, Messing) oder „90“ (falsch, rot) als Stempel in der Ecke. aus = blass (geht gerade nicht).
## zeile2: eine zweite Zeile darunter (Nebenwirkung der Implantate), in zeile2_farbe.
func karte(titel: String, zeile: String, motiv: String, farbe: Color, reihe: Control, stehend := false, siegel := "",
		aus := false, zeile_farbe := Color(KNOCHEN, 0.6), zeile2 := "", zeile2_farbe := GIBT) -> Button:
	var knopf := _knopf_grund(titel)
	var innen := MarginContainer.new()
	for seite in ["left", "right", "top", "bottom"]:
		innen.add_theme_constant_override("margin_" + seite, px(12 if seite in ["top", "bottom"] else 14))
	innen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	knopf.add_child(innen)
	var reihen: BoxContainer = VBoxContainer.new() if stehend else HBoxContainer.new()
	reihen.add_theme_constant_override("separation", px(8 if stehend else 14))
	innen.add_child(reihen)
	var kachel := PanelContainer.new()
	kachel.add_theme_stylebox_override("panel", flaeche(Color(farbe, 0.07), Color(1, 1, 1, 0.06), 1))
	kachel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kachel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER if stehend else Control.SIZE_FILL
	kachel.add_child(bild(motiv, farbe, 54 if stehend else 70))
	reihen.add_child(kachel)
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", px(3))
	spalte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reihen.add_child(spalte)
	var name := text(titel, 24 if not stehend else 21, Color("f1e8d2"))
	if stehend:
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spalte.add_child(name)
	if zeile != "":
		var z := text(zeile, 16, zeile_farbe)
		z.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		z.custom_minimum_size.x = px(120)
		if stehend:
			z.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		spalte.add_child(z)
	if zeile2 != "":
		var z2 := text(zeile2, 16, zeile2_farbe)
		z2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		z2.custom_minimum_size.x = px(120)
		if stehend:
			z2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		spalte.add_child(z2)
	if reihe:
		var luft := Control.new()
		luft.custom_minimum_size.y = px(3)
		spalte.add_child(luft)
		if stehend:
			var mitte := CenterContainer.new()
			mitte.add_child(reihe)
			spalte.add_child(mitte)
		else:
			spalte.add_child(reihe)
	if siegel != "":
		var stempel := Stempel.new(siegel, px(46))
		# liegend unten rechts, stehend oben rechts (dort liegt unten die Tauschreihe)
		var oben := 0.0 if stehend else 1.0
		stempel.anchor_left = 1.0
		stempel.anchor_top = oben
		stempel.anchor_right = 1.0
		stempel.anchor_bottom = oben
		stempel.offset_left = -px(58)
		stempel.offset_top = px(12) if stehend else -px(58)
		stempel.offset_right = -px(12)
		stempel.offset_bottom = px(58) if stehend else -px(12)
		knopf.add_child(stempel)
	if aus:
		innen.modulate = Color(1, 1, 1, 0.5)
	_durchlassen(innen)
	# Knöpfe legen ihre Kinder nicht aus: Die Mindestgröße kommt vom Inhalt.
	var anpassen := func() -> void: knopf.custom_minimum_size = innen.get_combined_minimum_size()
	innen.minimum_size_changed.connect(anpassen)
	anpassen.call()
	return knopf


## Knopf mit Bild links vor dem Text (Annehmen, Feilschen, Karte ziehen …). breit = füllt die Zeile, sonst so breit
## wie der Text, mindestens mindest (Pixel bei 1080 Zeilen).
func knopf(titel: String, motiv: String, farbe: Color, breit := false, groesse := 21.0, mindest := 0.0) -> Button:
	var k_ := _knopf_grund(titel)
	k_.text = titel
	k_.add_theme_font_override("font", schrift())
	k_.add_theme_font_size_override("font_size", px(groesse))
	k_.alignment = HORIZONTAL_ALIGNMENT_LEFT if motiv != "" else HORIZONTAL_ALIGNMENT_CENTER
	k_.custom_minimum_size = Vector2(px(mindest), px(groesse * 2.1))
	if breit:
		k_.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	else:
		k_.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if motiv != "":
		for zustand in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			var s := k_.get_theme_stylebox(zustand).duplicate() as StyleBoxFlat
			s.content_margin_left = px(groesse * 2.4)
			k_.add_theme_stylebox_override(zustand, s)
		var b := bild(motiv, farbe, groesse * 1.25)
		b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
		b.position = Vector2(px(groesse * 0.65), -b.custom_minimum_size.y * 0.5)
		k_.add_child(b)
	return k_


## Reiter oben (Handel, Waren …): an = gerade offen, zu = noch gesperrt (Schloss statt Bild).
func reiter(titel: String, motiv: String, an: bool, zu := false) -> Button:
	var r := Button.new()
	r.set_meta("titel", titel)
	r.text = Sprache.t(titel).to_upper()
	r.add_theme_font_override("font", schrift())
	r.add_theme_font_size_override("font_size", px(18))
	var grund := flaeche(Color(MESSING, 0.14) if an else Color(0, 0, 0, 0), Color(MESSING, 0.5) if an else Color(0, 0, 0, 0), 1)
	grund.border_width_top = px(3) if an else 0
	grund.border_color = MESSING if an else Color(0, 0, 0, 0)
	grund.content_margin_left = px(40)
	grund.content_margin_right = px(16)
	grund.content_margin_top = px(6)
	grund.content_margin_bottom = px(6)
	var schwebt := grund.duplicate() as StyleBoxFlat
	schwebt.bg_color = Color(MESSING, 0.2)
	var fokus := flaeche(Color(0, 0, 0, 0), GOLD, 1)
	r.add_theme_stylebox_override("normal", grund)
	r.add_theme_stylebox_override("hover", schwebt)
	r.add_theme_stylebox_override("pressed", schwebt)
	r.add_theme_stylebox_override("hover_pressed", schwebt)
	r.add_theme_stylebox_override("focus", fokus)
	var schrift_farbe := GOLD if an else Color(KNOCHEN, 0.32 if zu else 0.62)
	for f in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		r.add_theme_color_override(f, schrift_farbe if f == "font_color" else GOLD)
	r.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var b := bild("schloss" if zu else motiv, schrift_farbe, 20)
	b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	b.position = Vector2(px(13), -b.custom_minimum_size.y * 0.5)
	r.add_child(b)
	return r


## Taste als kleines Schild (Esc, B …) vor einem Knopf.
func taste(inhalt: String) -> PanelContainer:
	var kasten := PanelContainer.new()
	var stil := flaeche(Color(1, 1, 1, 0.04), Color(KNOCHEN, 0.4), 1)
	stil.set_corner_radius_all(px(3))
	stil.content_margin_left = px(7)
	stil.content_margin_right = px(7)
	kasten.add_theme_stylebox_override("panel", stil)
	kasten.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kasten.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kasten.add_child(text(inhalt, 14, Color(KNOCHEN, 0.75)))
	return kasten


func _knopf_grund(titel: String) -> Button:
	var knopf := Button.new()
	knopf.set_meta("titel", titel)
	knopf.focus_mode = Control.FOCUS_ALL
	knopf.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	knopf.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var normal := flaeche(Color(1, 1, 1, 0.035), Color(1, 1, 1, 0.08), 1)
	normal.border_width_left = px(4)
	normal.border_color = Color(1, 1, 1, 0.12)
	var schwebt := flaeche(Color(MESSING, 0.1), Color(MESSING, 0.55), 1)
	schwebt.border_width_left = px(4)
	var fokus := flaeche(Color(MESSING, 0.08), MESSING, maxi(2, px(2)))
	fokus.border_width_left = px(5)
	fokus.border_color = GOLD
	var gedrueckt := flaeche(Color(MESSING, 0.22), GOLD, 1)
	gedrueckt.border_width_left = px(5)
	for paar in [["normal", normal], ["hover", schwebt], ["focus", fokus], ["pressed", gedrueckt], ["hover_pressed", gedrueckt],
			["disabled", normal]]:
		var s := paar[1] as StyleBoxFlat
		s.content_margin_left = px(14)
		s.content_margin_right = px(14)
		knopf.add_theme_stylebox_override(paar[0], s)
	for f in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		knopf.add_theme_color_override(f, KNOCHEN if f == "font_color" else Color("fff4dc"))
	return knopf


static func flaeche(grund: Color, kante: Color, breite: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = grund
	s.border_color = kante
	s.set_border_width_all(breite)
	return s


static func _durchlassen(wurzel: Node) -> void:
	if wurzel is Control:
		(wurzel as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for kind in wurzel.get_children():
		_durchlassen(kind)


## Ein Bild aus den Marktbildern als Steuerelement.
class Bild extends Control:
	const Bilder := preload("res://maps/bunker/markt/marktbilder.gd")
	var motiv := ""
	var farbe := Color.WHITE

	func _init(m: String, f: Color, groesse: int) -> void:
		motiv = m
		farbe = f
		custom_minimum_size = Vector2(groesse, groesse)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.46
		Bilder.zeichnen(self, motiv, size * 0.5, r, farbe, maxf(1.4, r * 0.15))


## Siegelstempel in der Ecke einer Ware: „09“ echt, „90“ gefälscht.
class Stempel extends Control:
	const Zeichnung := preload("res://maps/bunker/markt/marktbilder.gd")
	var zahl := ""

	func _init(z: String, groesse: int) -> void:
		zahl = z
		custom_minimum_size = Vector2(groesse, groesse)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		rotation = -0.25
		pivot_offset = size * 0.5

	func _draw() -> void:
		var f := Color("d9a55a") if zahl == "09" else Color("e04a35")
		var m := size * 0.5
		var r := size.x * 0.44
		draw_arc(m, r, 0, TAU, 32, Color(f, 0.9), r * 0.12, true)
		draw_arc(m, r * 0.78, 0, TAU, 32, Color(f, 0.4), r * 0.05, true)
		var s := Zeichnung.stempelschrift()
		var g := int(r * 0.9)
		var breite := s.get_string_size(zahl, HORIZONTAL_ALIGNMENT_LEFT, -1, g).x
		draw_string(s, m + Vector2(-breite * 0.5, g * 0.36), zahl, HORIZONTAL_ALIGNMENT_LEFT, -1, g, f)


## Spielkarte: rang 1–13, 0 = verdeckt.
class Spielkarte extends Control:
	const Bilder := preload("res://maps/bunker/markt/marktbilder.gd")
	var rang := 0
	var farbe := 0

	func _init(r: int, f: int, breite: int) -> void:
		rang = r
		farbe = f
		custom_minimum_size = Vector2(breite, roundi(breite * 1.42))
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Bilder.spielkarte(self, Rect2(Vector2.ZERO, size), rang, farbe, Schilder.schrift("druck"))


## Druckuhr des Grubendrucks: wert 0 … 1, zittert stärker, je höher der Druck.
class Druckuhr extends Control:
	const Bilder := preload("res://maps/bunker/markt/marktbilder.gd")
	var wert := 0.0
	var zittern := 0.0

	func _init(breite: int) -> void:
		custom_minimum_size = Vector2(breite, roundi(breite * 0.62))
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Bilder.druckuhr(self, Rect2(Vector2.ZERO, size), wert, zittern, Schilder.schrift("druck"))


## Der Körper am Stuhl mit drei Steckplätzen (Marktbilder.koerper); belegte Plätze atmen in ihrer Farbe.
class Koerper extends Control:
	const Bilder := preload("res://maps/bunker/markt/marktbilder.gd")
	var belegt := {}
	var _uhr := 0.0

	func _init(b: Dictionary, hoehe: int) -> void:
		belegt = b
		custom_minimum_size = Vector2(roundi(hoehe * 0.95), hoehe)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_uhr += delta
		queue_redraw()

	func _draw() -> void:
		var puls := 0.5 + 0.5 * sin(_uhr * 2.4)
		Bilder.koerper(self, Rect2(Vector2.ZERO, size), belegt, puls, Schilder.schrift("druck"))
