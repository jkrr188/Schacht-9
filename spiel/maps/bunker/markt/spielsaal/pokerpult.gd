class_name Pokerpult
extends Tischpult
## Das Pult am Pokertisch für den eigenen Spieler: unten in der Mitte Topf, was zu zahlen ist, der eigene Stapel und die
## Bedenkzeit, darunter die Züge (Passen, Schieben/Mitgehen, Erhöhen mit Betrag, Alles) und Aufstehen. Beim Grubenpoker
## wählt man hier die Karten zum Tauschen, an Bajos Lohntüte die Gabe. Aussehen wie die Klub-Menüs (auslage.gd).
## Die Partie läuft weiter; Mausfang ist aus, solange man sitzt (Maus, Umsehen und ruhiges HUD: tischpult.gd).

var tisch: Pokertisch
var platz := -1
var tausch: Array = []            ## Grubenpoker: markierte Stellen
var erhoehen := 0                 ## gewählter Einsatz nach dem Erhöhen
var gabe_offen := false
var feld := PanelContainer.new()
var bau := VBoxContainer.new()
var kopf := HBoxContainer.new()
var reihe := HBoxContainer.new()
var unten := HBoxContainer.new()
var zeile := Label.new()
var balken := ColorRect.new()
var _stand := ""


func einrichten(welt: Bunker) -> void:
	b = welt
	layer = 75
	name = "Pokerpult"
	add_child(feld)
	feld.add_child(bau)
	bau.add_child(kopf)
	bau.add_child(zeile)
	balken.custom_minimum_size.y = 4
	balken.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bau.add_child(balken)
	bau.add_child(reihe)
	bau.add_child(unten)
	zeile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	visible = false


func zeigen(t: Pokertisch, i: int) -> void:
	tisch = t
	platz = i
	tausch = []
	gabe_offen = false
	oeffnen()
	_stand = ""
	neu()


func verbergen() -> void:
	if not visible:
		return
	platz = -1
	schliessen()


func gabe_waehlen() -> void:
	gabe_offen = true
	_stand = ""
	neu()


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
	kopf.add_theme_constant_override("separation", a.px(10))
	reihe.add_theme_constant_override("separation", a.px(8))
	unten.add_theme_constant_override("separation", a.px(8))
	reihe.alignment = BoxContainer.ALIGNMENT_CENTER
	zeile.add_theme_font_override("font", Auslage.schrift("hand"))
	zeile.add_theme_font_size_override("font_size", a.px(24))
	zeile.add_theme_color_override("font_color", Auslage.GOLD)
	var platz_ := get_viewport().get_visible_rect().size
	feld.custom_minimum_size.x = minf(980.0 * a.k, platz_.x - 40)
	feld.reset_size()
	feld.position = Vector2((platz_.x - feld.size.x) * 0.5, platz_.y - feld.size.y - a.px(24))


func _process(delta: float) -> void:
	super(delta)
	if not visible or tisch == null or tisch.runde == null:
		return
	var r := tisch.runde
	var anteil := 0.0
	if tisch.mein_zug():
		anteil = 1.0 - tisch.uhr / float(tisch.regeln.bedenk)
	balken.color = Color(Auslage.KRIEGT if anteil > 0.35 else Auslage.FEHLT, 0.8 if anteil > 0.0 else 0.0)
	balken.custom_minimum_size.x = bau.size.x * anteil   # nie breiter als der Inhalt, sonst wächst das Pult
	balken.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	# Neuaufbau nur, wenn sich etwas geändert hat
	var stand := "%d|%d|%d|%d|%s|%d|%s|%s|%d" % [r.hand_nr, r.am_zug, r.topf(), r.phase, str(tisch.mein_zug()), erhoehen, str(tausch),
		str(gabe_offen), tisch.brett_offen().size()]
	if stand != _stand:
		neu()
	feld.position = Vector2((get_viewport().get_visible_rect().size.x - feld.size.x) * 0.5,
			get_viewport().get_visible_rect().size.y - feld.size.y - a.px(24))


func neu() -> void:
	if not visible or tisch == null or tisch.runde == null or platz < 0:
		return
	var r := tisch.runde
	_stand = "%d|%d|%d|%d|%s|%d|%s|%s|%d" % [r.hand_nr, r.am_zug, r.topf(), r.phase, str(tisch.mein_zug()), erhoehen, str(tausch),
		str(gabe_offen), tisch.brett_offen().size()]
	_masse()
	for k in kopf.get_children() + reihe.get_children() + unten.get_children():
		k.get_parent().remove_child(k)
		k.queue_free()
	var s: Dictionary = r.sitze[platz]
	var m := r.moeglich(platz)
	var haus := Poker.HAUSTISCHE.get(String(tisch.regeln.art), {}) as Dictionary
	var titel := Sprache.t(haus.name) if not haus.is_empty() else Sprache.t("Freier Tisch")
	kopf.add_child(a.text(titel.to_upper() + "  ·  " + Sprache.t(Poker.VARIANTEN_NAME[r.variante]) + "  ·  %d/%d" % [r.klein, r.gross],
			18, Color(Auslage.KNOCHEN, 0.65)))
	var brett := tisch.brett_offen()
	if not brett.is_empty():
		# das Brett noch einmal klein, damit man es vom Sessel nicht entziffern muss
		var karten := HBoxContainer.new()
		karten.add_theme_constant_override("separation", a.px(3))
		var rand := MarginContainer.new()
		rand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rand.add_theme_constant_override("margin_left", a.px(18))
		rand.add_child(karten)
		for k: int in brett:
			karten.add_child(Auslage.Spielkarte.new(1 if Poker.rang(k) == 12 else Poker.rang(k) + 2, Kartenbild.FARBE_BILD[Poker.farbe(k)], a.px(44)))
		kopf.add_child(rand)
	var luft := Control.new()
	luft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kopf.add_child(luft)
	kopf.add_child(a.muenze("kristall", Auslage.KRISTALL, Sprache.t("Topf %d") % r.topf(), Auslage.NEUTRAL, 20))
	kopf.add_child(a.muenze("kristall", Auslage.KRIEGT, Sprache.t("Dein Stapel %d") % int(s.chips), Auslage.NEUTRAL, 20))
	if gabe_offen:
		_gaben()
		return
	zeile.text = _lage()
	if tisch.mein_zug() and r.phase == Pokerrunde.Phase.TAUSCH:
		_tausch_reihe()
	elif tisch.mein_zug():
		var zu := int(m.zu_zahlen)
		_knopf("Passen", "kreuz", Auslage.GIBT, func() -> void: tisch.zug("passen"))
		if zu <= 0:
			_knopf("Schieben", "haken", Auslage.KNOCHEN, func() -> void: tisch.zug("schieben"))
		else:
			_knopf(Sprache.t("Mitgehen %d") % zu, "haken", Auslage.KNOCHEN, func() -> void: tisch.zug("mitgehen"))
		if bool(m.kann_erhoehen):
			erhoehen = clampi(erhoehen if erhoehen > int(m.hoechst) else int(m.min_ziel), int(m.min_ziel), int(m.max))
			var schritt := maxi(r.gross, 1)
			_knopf("−", "", Auslage.KNOCHEN, func() -> void: erhoehen = maxi(int(m.min_ziel), erhoehen - schritt * 2))
			_knopf(Sprache.t("Erhöhen auf %d") % erhoehen, "pfeil", Auslage.KRIEGT, func() -> void: tisch.zug("erhoehen", erhoehen))
			_knopf("+", "", Auslage.KNOCHEN, func() -> void: erhoehen = mini(int(m.max), erhoehen + schritt * 2))
			_knopf(Sprache.t("Alles %d") % int(m.max), "kern", Auslage.KERN, func() -> void: tisch.zug("alles"))
	var raus := a.knopf("Aufstehen", "tuer", Auslage.KNOCHEN, false, 17)
	raus.pressed.connect(func() -> void: tisch.aufstehen(platz))
	unten.add_child(raus)
	var luft2 := Control.new()
	luft2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unten.add_child(luft2)
	unten.add_child(_hinweise(Sprache.t("Aufstehen nimmt den Stapel mit · Bajo nimmt 10 % vom Topf, höchstens 3 ◆")))
	var erster := reihe.get_child(0) as Button if reihe.get_child_count() > 0 else raus
	_fokus.call_deferred(erster)


## Was gerade los ist, in einem Satz.
func _lage() -> String:
	var r := tisch.runde
	var s: Dictionary = r.sitze[platz]
	var teile: Array[String] = []
	var karten: Array = s.karten
	if not karten.is_empty() and not bool(s.raus):
		teile.append(Sprache.t("Du hast: %s") % Poker.kategorie_name(Poker.wert(karten + r.tisch)) if karten.size() + r.tisch.size() >= 5
				else Sprache.t("Deine Karten: %s") % " ".join(karten.map(func(k: int) -> String: return Poker.zeichen(k))))
	if not r.laeuft():
		teile.append(Sprache.t("Gleich kommt die nächste Hand"))
	elif tisch.mein_zug():
		teile.append(Sprache.t("Du bist dran") if r.phase == Pokerrunde.Phase.SETZEN else Sprache.t("Wähle bis zu drei Karten zum Tauschen"))
	elif r.am_zug >= 0:
		teile.append(Sprache.t("%s überlegt") % String(r.sitze[r.am_zug].name))
	if tisch.letzte:
		teile.append(Sprache.t("Letzte Hand"))
	return "  ·  ".join(teile)


func _tausch_reihe() -> void:
	var karten: Array = tisch.runde.sitze[platz].karten
	for j in karten.size():
		var k: int = karten[j]
		var knopf := Button.new()
		knopf.set_meta("titel", "Karte %d" % (j + 1))
		knopf.toggle_mode = true
		knopf.button_pressed = j in tausch
		knopf.custom_minimum_size = Vector2(a.px(70), a.px(100))
		knopf.flat = true
		var bild := Auslage.Spielkarte.new(1 if Poker.rang(k) == 12 else Poker.rang(k) + 2, Kartenbild.FARBE_BILD[Poker.farbe(k)], a.px(64))
		bild.position = Vector2(a.px(3), a.px(8) if j in tausch else a.px(14))
		bild.modulate = Color(1, 1, 1, 0.55) if j in tausch else Color.WHITE
		knopf.add_child(bild)
		knopf.pressed.connect(_markieren.bind(j))
		reihe.add_child(knopf)
	_knopf(Sprache.t("Tauschen (%d)") % tausch.size() if not tausch.is_empty() else Sprache.t("Behalten"), "karte", Auslage.KRIEGT,
			func() -> void:
				var weg := tausch.duplicate()
				tausch = []
				tisch.zug_tauschen(weg))


func _markieren(j: int) -> void:
	if j in tausch:
		tausch.erase(j)
	elif tausch.size() < Poker.TAUSCH_MAX:
		tausch.append(j)
	tisch._hand_neu()


func _gaben() -> void:
	zeile.text = Sprache.t("Tisch leer gespielt · Bajos Lohntüte: such dir eine Gabe aus")
	var gitter := GridContainer.new()
	gitter.columns = 3
	gitter.add_theme_constant_override("h_separation", a.px(8))
	gitter.add_theme_constant_override("v_separation", a.px(8))
	reihe.add_child(gitter)
	for i in Poker.LOHNTUETE.size():
		_knopf(Poker.LOHNTUETE[i], "beutel", Auslage.GOLD, func() -> void:
			gabe_offen = false
			tisch.gabe_geben(b.spieler, i)
			neu(), gitter)
	_fokus.call_deferred(gitter.get_child(0))


func _fokus(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree() and not c.is_queued_for_deletion():
		c.grab_focus()


func _knopf(titel: String, motiv: String, farbe: Color, tat: Callable, ziel: Control = null) -> void:
	var k := a.knopf(titel, motiv, farbe, false, 19)
	k.set_meta("titel", titel)
	k.pressed.connect(tat)
	k.pressed.connect(func() -> void: _stand = "")
	(ziel if ziel else reihe).add_child(k)
