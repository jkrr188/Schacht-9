class_name Blackjackpult
extends CanvasLayer
## Das Pult am Blackjack-Tisch für den eigenen Spieler (unten in der Mitte, Aussehen wie die Klub-Menüs): zwischen den
## Runden Einsatz wählen und „Geben“, in der Hand Karte, Halten, Verdoppeln; dazu die eigenen Karten als Bilder und
## was die Bank zeigt. Die Partie läuft weiter; Mausfang ist aus, solange man am Tisch steht.

const Auslage := preload("res://maps/bunker/markt/auslage.gd")

var b: Bunker
var tisch: Blackjacktisch
var platz := -1
var a := Auslage.new(1.0)
var feld := PanelContainer.new()
var bau := VBoxContainer.new()
var kopf := HBoxContainer.new()
var karten := HBoxContainer.new()
var reihe := HBoxContainer.new()
var unten := HBoxContainer.new()
var zeile := Label.new()
var balken := ColorRect.new()
var _stand := ""


func einrichten(welt: Bunker) -> void:
	b = welt
	layer = 75
	name = "Blackjackpult"
	add_child(feld)
	feld.add_child(bau)
	for c: Control in [kopf, karten, zeile, balken, reihe, unten]:
		bau.add_child(c)
	balken.custom_minimum_size.y = 4
	balken.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zeile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	visible = false


func zeigen(t: Blackjacktisch, i: int) -> void:
	tisch = t
	platz = i
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_stand = ""
	neu()


func verbergen() -> void:
	if not visible:
		return
	visible = false
	platz = -1
	if not b.regie.vorbei and not b.spieler.tot:
		Steuerung.fangen()


func _masse() -> void:
	a = Auslage.new(UiStil.masstab(get_viewport()))
	var stil := Auslage.flaeche(Color("0e1113ee"), Color(Auslage.MESSING, 0.6), 2)
	stil.border_width_top = a.px(3)
	stil.content_margin_left = a.px(18)
	stil.content_margin_right = a.px(18)
	stil.content_margin_top = a.px(12)
	stil.content_margin_bottom = a.px(12)
	feld.add_theme_stylebox_override("panel", stil)
	bau.add_theme_constant_override("separation", a.px(8))
	for c: BoxContainer in [kopf, karten, reihe, unten]:
		c.add_theme_constant_override("separation", a.px(8))
	reihe.alignment = BoxContainer.ALIGNMENT_CENTER
	karten.alignment = BoxContainer.ALIGNMENT_CENTER
	zeile.add_theme_font_override("font", Auslage.schrift("hand"))
	zeile.add_theme_font_size_override("font_size", a.px(24))
	zeile.add_theme_color_override("font_color", Auslage.GOLD)
	var platz_ := get_viewport().get_visible_rect().size
	feld.custom_minimum_size.x = minf(860.0 * a.k, platz_.x - 40)
	feld.reset_size()


func _process(_delta: float) -> void:
	if not visible or tisch == null or platz < 0:
		return
	var s: Dictionary = tisch.spots[platz]
	var anteil := 0.0
	if tisch.am_zug == platz:
		anteil = 1.0 - tisch.uhr / Blackjack.BEDENKZEIT
	balken.color = Color(Auslage.KRIEGT if anteil > 0.35 else Auslage.FEHLT, 0.8 if anteil > 0.0 else 0.0)
	balken.custom_minimum_size.x = bau.size.x * anteil   # nie breiter als der Inhalt, sonst wächst das Pult
	balken.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var stand := "%s|%d|%d|%s|%d|%s|%d|%s" % [tisch.phase, tisch.am_zug, int(s.einsatz), str(s.bereit), int(s.gesetzt), str(s.hand),
			tisch.bank.size(), str(tisch.verdeckt)]
	if stand != _stand:
		neu()
	var groesse := get_viewport().get_visible_rect().size
	feld.position = Vector2((groesse.x - feld.size.x) * 0.5, groesse.y - feld.size.y - a.px(24))


func neu() -> void:
	if not visible or tisch == null or platz < 0:
		return
	var s: Dictionary = tisch.spots[platz]
	_stand = "%s|%d|%d|%s|%d|%s|%d|%s" % [tisch.phase, tisch.am_zug, int(s.einsatz), str(s.bereit), int(s.gesetzt), str(s.hand),
			tisch.bank.size(), str(tisch.verdeckt)]
	_masse()
	for k in kopf.get_children() + karten.get_children() + reihe.get_children() + unten.get_children():
		k.get_parent().remove_child(k)
		k.queue_free()
	kopf.add_child(a.text(Sprache.t("BLACKJACK · BANK ZIEHT BIS 16 UND AUF WEICHE 17"), 18, Color(Auslage.KNOCHEN, 0.65)))
	var luft := Control.new()
	luft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kopf.add_child(luft)
	kopf.add_child(a.muenze("kristall", Auslage.KRIEGT, Sprache.t("Rohkristalle %d") % b.schicht.kristalle, Auslage.NEUTRAL, 20))
	# Karten: Bank links, eigene rechts
	var hand: Array = s.hand
	if not tisch.bank.is_empty():
		karten.add_child(_blatt(Sprache.t("Bank · %d + ?") % Blackjack.wert([tisch.bank[0]]) if tisch.verdeckt
				else Sprache.t("Bank · %d") % Blackjack.wert(tisch.bank), tisch.bank, tisch.verdeckt))
	if not hand.is_empty():
		karten.add_child(_blatt(Sprache.t("Du · %d") % Blackjack.wert(hand), hand, false))
	zeile.text = _lage()
	match tisch.phase:
		"warten":
			if not bool(s.bereit):
				_knopf("−", "", Auslage.KNOCHEN, func() -> void: tisch.einsatz_zurueck(platz))
				reihe.add_child(a.muenze("kristall", Auslage.KRISTALL, Sprache.t("Einsatz %d ◆") % int(s.einsatz), Auslage.NEUTRAL, 22))
				_knopf("+", "", Auslage.KNOCHEN, func() -> void: tisch.einsatz_weiter(platz))
				_knopf("Geben", "karte", Auslage.KRIEGT if b.schicht.kristalle >= int(s.einsatz) else Auslage.FEHLT,
						func() -> void: tisch.bereit(platz))
		"spiel":
			if tisch.am_zug == platz:
				_knopf("Karte", "karte", Auslage.KNOCHEN, func() -> void: tisch.zug(platz, "ziehen"))
				_knopf("Halten", "haken", Auslage.KRIEGT, func() -> void: tisch.zug(platz, "halten"))
				if tisch.kann_doppeln(platz):
					_knopf(Sprache.t("Verdoppeln · %d ◆") % int(s.gesetzt), "kern", Auslage.KERN, func() -> void: tisch.zug(platz, "doppeln"))
	var raus := a.knopf("Wegtreten", "tuer", Auslage.KNOCHEN, false, 17)
	raus.set_meta("titel", "Wegtreten")
	raus.pressed.connect(func() -> void: tisch.aufstehen(platz))
	unten.add_child(raus)
	var luft2 := Control.new()
	luft2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unten.add_child(luft2)
	unten.add_child(a.text(Sprache.t("Blackjack zahlt 3 : 2 · Einsatz 1–20 ◆ · Wegtreten in der Hand: Einsatz weg"), 15, Color(Auslage.KNOCHEN, 0.5)))
	var erster := reihe.get_child(reihe.get_child_count() - 1) as Button if reihe.get_child_count() > 0 else raus
	if tisch.phase == "spiel" and reihe.get_child_count() > 0:
		erster = reihe.get_child(1) as Button   # Halten
	_fokus.call_deferred(erster)


func _lage() -> String:
	var s: Dictionary = tisch.spots[platz]
	match tisch.phase:
		"warten":
			return Sprache.t("Einsatz liegt · gleich gibt der Geber") if bool(s.bereit) else Sprache.t("Einsatz wählen, dann Geben")
		"geben":
			return Sprache.t("Der Geber teilt aus")
		"spiel":
			if tisch.am_zug == platz:
				return Sprache.t("Du bist dran")
			return String(s.zeile) if String(s.zeile) != "" else Sprache.t("Die anderen sind dran")
		"bank":
			return Sprache.t("Die Bank zieht")
	return String(s.zeile)


func _blatt(titel: String, liste: Array, verdeckt: bool) -> Control:
	var spalte := VBoxContainer.new()
	spalte.add_child(a.text(titel, 18, Auslage.KNOCHEN))
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", a.px(4))
	for j in liste.size():
		var k: int = liste[j]
		var rang := 0 if verdeckt and j == 1 else (1 if Poker.rang(k) == 12 else Poker.rang(k) + 2)
		var bild := Auslage.Spielkarte.new(rang, Kartenbild.FARBE_BILD[Poker.farbe(k)], a.px(46))
		r.add_child(bild)
	spalte.add_child(r)
	var rahmen := MarginContainer.new()
	rahmen.add_theme_constant_override("margin_right", a.px(30))
	rahmen.add_child(spalte)
	return rahmen


func _fokus(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree() and not c.is_queued_for_deletion():
		c.grab_focus()


func _knopf(titel: String, motiv: String, farbe: Color, tat: Callable) -> void:
	var k := a.knopf(titel, motiv, farbe, false, 19)
	k.set_meta("titel", titel)
	k.pressed.connect(tat)
	k.pressed.connect(func() -> void: _stand = "")
	reihe.add_child(k)
