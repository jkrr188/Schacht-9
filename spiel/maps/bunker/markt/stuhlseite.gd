extends RefCounted
## Seite „Der Stuhl“ im Klub 09 (Klub-Seite „stuhl“, markt/klub.gd): Bajos Implantate (Implantate, Wirkung in Langnacht).
## Oben der Körper mit den drei Steckplätzen und je Platz eine Tafel (was steckt, Nachschärfen, Ausbauen), darunter je
## Platz die vier Implantate als Karten: Bild, Vorteil (grün), Nebenwirkung (rot), „Du gibst Punkte → Du bekommst …“.

const Auslage := preload("res://maps/bunker/markt/auslage.gd")

var ui: CanvasLayer               ## der Klub


func einrichten(klub: CanvasLayer) -> void:
	ui = klub


func _nacht() -> Langnacht:
	return ui.b.nacht


func zeigen() -> void:
	var n := _nacht()
	if n == null:
		return
	var a: Auslage = ui.a
	var satz := Sprache.t("Eins in den Kopf, eins ins Herz, eins in die Hand. Mehr hält keiner aus, Brate.")
	if n.guthaben > 0:
		satz = Sprache.t("Jebiga. Ich hab dich gestern begraben. 900 Rabatt.")
	elif n.teile.size() == 3:
		satz = Sprache.t("Jebiga. Jetzt kennen sie deinen Namen.")
	ui._seite("Der Stuhl", satz, "", true)
	var oben: HBoxContainer = ui._reihe(false)
	oben.add_theme_constant_override("separation", a.px(18))
	var belegt := {}
	for i in n.teile:
		belegt[Implantate.platz(i)] = [Implantate.bild(i), Implantate.farbe(i), n.stufe_von(i)]
	var koerper := Auslage.Koerper.new(belegt, a.px(300))
	koerper.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	oben.add_child(koerper)
	var tafeln := VBoxContainer.new()
	tafeln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tafeln.add_theme_constant_override("separation", a.px(8))
	oben.add_child(tafeln)
	for p: String in Implantate.PLAETZE:
		tafeln.add_child(_tafel(p))
	for p: String in Implantate.PLAETZE:
		var kopf: HBoxContainer = ui._reihe(false)
		kopf.add_child(a.text(Implantate.platz_name(p).to_upper(), 20, Auslage.MESSING, "druck"))
		var strich := ColorRect.new()
		strich.color = Color(Auslage.MESSING, 0.25)
		strich.custom_minimum_size.y = a.px(2)
		strich.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		strich.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		strich.mouse_filter = Control.MOUSE_FILTER_IGNORE
		kopf.add_child(strich)
		var g: GridContainer = ui._gitter(4)
		for i in Implantate.anzahl():
			if Implantate.platz(i) == p:
				g.add_child(_karte(i))
	if ui.meldung.get_child_count() == 0:
		ui._melden(Sprache.t("Angebot der Runde: %s · Stempel 09") % Implantate.titel(Implantate.angebot(n.runde())), 0)


## Tafel eines Steckplatzes: was drin steckt (oder frei), dazu Nachschärfen und Ausbauen.
func _tafel(p: String) -> PanelContainer:
	var n := _nacht()
	var a: Auslage = ui.a
	var i := Implantate.im_platz(n.teile, p)
	var farbe := Implantate.farbe(i) if i >= 0 else Color(Auslage.KNOCHEN, 0.35)
	var kasten := PanelContainer.new()
	var stil := Auslage.flaeche(Color(farbe, 0.06 if i >= 0 else 0.02), Color(farbe, 0.4 if i >= 0 else 0.15), 1)
	stil.border_width_left = a.px(5)
	stil.border_color = Color(farbe, 0.85 if i >= 0 else 0.25)
	stil.content_margin_left = a.px(14)
	stil.content_margin_right = a.px(12)
	stil.content_margin_top = a.px(8)
	stil.content_margin_bottom = a.px(8)
	kasten.add_theme_stylebox_override("panel", stil)
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", a.px(12))
	kasten.add_child(reihe)
	var bild := a.bild(Implantate.bild(i) if i >= 0 else "schloss", farbe, 52)
	bild.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reihe.add_child(bild)
	var spalte := VBoxContainer.new()
	spalte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spalte.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	spalte.add_theme_constant_override("separation", a.px(1))
	reihe.add_child(spalte)
	var platz := Implantate.platz_name(p).to_upper()
	if i < 0:
		spalte.add_child(a.text(platz + "  ·  " + Sprache.t("frei"), 21, Color(Auslage.KNOCHEN, 0.55)))
		spalte.add_child(a.text(Sprache.t("Wähle unten ein Implantat für diesen Platz."), 15, Color(Auslage.KNOCHEN, 0.4)))
		return kasten
	var stufe := n.stufe_von(i)
	spalte.add_child(a.text("%s  ·  %s%s" % [platz, Implantate.titel(i), "  II" if stufe >= 2 else ""], 21, farbe.lerp(Color.WHITE, 0.25)))
	var zeile := a.text("%s  ·  %s" % [Implantate.vorteil(i, stufe), n.zustand(i)], 15, Color(Auslage.KRIEGT, 0.85))
	zeile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	spalte.add_child(zeile)
	var knoepfe := HBoxContainer.new()
	knoepfe.add_theme_constant_override("separation", a.px(6))
	knoepfe.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reihe.add_child(knoepfe)
	var kr: int = ui.b.schicht.kristalle
	if stufe < Implantate.STUFEN:
		var schaerfen := a.knopf(Sprache.t("Nachschärfen · %d ◆") % Implantate.NACHSCHAERFEN, "stern", Auslage.STERN, false, 17)
		schaerfen.set_meta("titel", "nachschaerfen:%d" % i)
		schaerfen.tooltip_text = Implantate.vorteil(i, 2)
		if kr < Implantate.NACHSCHAERFEN:
			schaerfen.modulate = Color(1, 1, 1, 0.5)
		ui._verbinden(schaerfen, _schaerfen.bind(i))
		knoepfe.add_child(schaerfen)
	var raus := a.knopf(Sprache.t("Ausbauen · %d ◆") % Implantate.AUSBAU, "kreuz", Color("ff8a70"), false, 17)
	raus.set_meta("titel", "ausbauen:%d" % i)
	if kr < Implantate.AUSBAU:
		raus.modulate = Color(1, 1, 1, 0.5)
	ui._verbinden(raus, _ausbauen.bind(i))
	knoepfe.add_child(raus)
	return kasten


## Karte eines Implantats zum Einbauen.
func _karte(i: int) -> Button:
	var n := _nacht()
	var a: Auslage = ui.a
	var farbe := Implantate.farbe(i)
	var grund := Implantate.hindernis(n.teile, i)
	var preis := n.preis(i)
	var knapp: bool = grund == "" and ui.b.konto.stand < preis
	var reihe: Control
	if i in n.teile:
		reihe = a.muenze("haken", Auslage.KRIEGT, Sprache.t("Eingebaut") + ("  II" if n.stufe_von(i) >= 2 else ""), Auslage.BEKOMMEN, 18)
	elif grund != "":
		reihe = a.muenze("schloss", Auslage.KNOCHEN, Sprache.t(grund), Auslage.NEUTRAL, 18)
	else:
		reihe = a.tausch([ui._p(preis)], [[Implantate.bild(i), farbe, "× 1"]], knapp, "", "")
	var siegel := "09" if i == Implantate.angebot(n.runde()) and i not in n.teile else ""
	var k := a.karte(Implantate.titel(i), "+ " + Implantate.vorteil(i), Implantate.bild(i), farbe, reihe, true, siegel,
			(grund != "" and i not in n.teile) or knapp, Color(Auslage.KRIEGT, 0.9), "− " + Implantate.neben(i), Color("ff8a70"))
	k.set_meta("titel", Implantate.titel(i))
	ui._verbinden(k, _einbauen.bind(i))
	return k


func _einbauen(i: int) -> void:
	var n := _nacht()
	var grund := Implantate.hindernis(n.teile, i)
	if grund != "":
		ui.menue("stuhl", Sprache.t(grund), false)
		return
	var preis := n.preis(i)
	if not n.kaufen(i):
		ui.menue("stuhl", Sprache.t("Zu wenig Punkte"), false)
		return
	Effekte.klang_bei(ui.b, Klang.kaufen(), ui.b.spieler.global_position, -8.0, 0.8)
	ui.menue("stuhl")
	ui._melden(Sprache.t("Eingebaut."), 1, [["punkte", Auslage.PUNKTE, "−%d" % preis, Auslage.GEBEN],
		[Implantate.bild(i), Implantate.farbe(i), Implantate.titel(i), Auslage.BEKOMMEN]])


func _schaerfen(i: int) -> void:
	var n := _nacht()
	if not n.nachschaerfen(i):
		ui.menue("stuhl", Sprache.t("Zu wenig Rohkristalle"), false)
		return
	Effekte.klang_bei(ui.b, Klang.kaufen(), ui.b.spieler.global_position, -8.0, 1.2)
	ui.menue("stuhl")
	ui._melden(Sprache.t("Nachgeschärft."), 1, [["kristall", Auslage.KRISTALL, "−%d" % Implantate.NACHSCHAERFEN, Auslage.GEBEN],
		[Implantate.bild(i), Implantate.farbe(i), Implantate.titel(i) + "  II", Auslage.BEKOMMEN]])


func _ausbauen(i: int) -> void:
	var n := _nacht()
	if not n.ausbauen(i):
		ui.menue("stuhl", Sprache.t("Zu wenig Rohkristalle"), false)
		return
	ui.menue("stuhl")
	ui._melden(Sprache.t("Ausgebaut. Der Platz ist frei."), 1, [["kristall", Auslage.KRISTALL, "−%d" % Implantate.AUSBAU, Auslage.GEBEN]])
