extends RefCounted
## Tischwahl am Empfangspult des Spielsaals (Klub-Seiten „tische“ und „freier“, markt/klub.gd): der freie Tisch mit
## eigenen Regeln (Buy-in, Blinds, Bedenkzeit, Tempo, Variante) und Bajos Haustische mit Preis (Poker.HAUSTISCHE).
## Wer wählt, eröffnet den Pokertisch (Pokertisch.eroeffnen) und setzt sich auf den nächsten freien Platz.

const Auslage := preload("res://maps/bunker/markt/auslage.gd")

var ui: CanvasLayer               ## der Klub
var wahl := {"buyin": 10, "blinds": 0, "bedenk": 1, "tempo": "normal", "variante": "holdem"}


func einrichten(klub: CanvasLayer) -> void:
	ui = klub


func _tisch() -> Pokertisch:
	var n: Nebenraeume = ui.b.nebenraeume
	if n == null or n.boerse == null or n.boerse.saal == null:
		return null
	return n.boerse.saal.poker


func tische() -> void:
	var t := _tisch()
	ui._seite("Tische", Sprache.t("Vier Sessel, ein Geber, keine Fragen. Setz dich, Brate."))
	if t == null:
		return
	var a: Auslage = ui.a
	var k := ui.b.schicht.kristalle as int
	if not t.eroeffenbar():
		var reihe: HBoxContainer = ui._reihe()
		var name_ := _tischname(t.regeln)
		reihe.add_child(a.text(Sprache.t("Am Tisch wird gespielt: %s") % name_, 20, Auslage.GOLD))
		var knopf := a.knopf(Sprache.t("Platz nehmen · %d ◆") % int(t.regeln.buyin), "karte", Auslage.KRIEGT, false, 20)
		ui._verbinden(knopf, _setzen)
		reihe.add_child(knopf)
		return
	var g: GridContainer = ui._gitter(2)
	var frei := a.karte("Freier Tisch", Sprache.t("Deine Regeln: Buy-in, Blinds, Bedenkzeit, Tempo, Variante"), "karte", Auslage.KNOCHEN,
			a.tausch([ui._k("5–20")], [["kristall", Auslage.KRIEGT, Sprache.t("Chips")]], false, "", ""), false, "09")
	ui._verbinden(frei, ui.menue.bind("freier", "", true))
	g.add_child(frei)
	var welle: int = ui.b.regie.welle if ui.b.regie else 0
	for id: String in Poker.HAUSTISCHE:
		var h: Dictionary = Poker.HAUSTISCHE[id]
		var gesperrt: bool = welle < int(h.ab_welle)
		var knapp: bool = k < int(h.buyin)
		var vergeben: bool = t.preise.has("%s:%d" % [id, ui.b.spieler.get_instance_id()])
		var zeile := Sprache.t(h.zeile)
		if gesperrt:
			zeile = Sprache.t("Ab Welle %d") % int(h.ab_welle)
		elif vergeben:
			zeile = Sprache.t("Preis schon gewonnen · nur noch um Kristalle")
		var preis: Array = [] if vergeben else [[String(h.motiv), h.farbe as Color, Sprache.t("Preis")]]
		var karte := a.karte(String(h.name), zeile, String(h.motiv), h.farbe as Color,
				a.tausch([ui._k(int(h.buyin))], preis + [["kristall", Auslage.KRIEGT, "%d/%d" % [int(h.blinds[0]), int(h.blinds[1])]]], knapp, "", ""),
				false, "", gesperrt or knapp)
		ui._verbinden(karte, _haus.bind(id))
		g.add_child(karte)
	ui._melden(Sprache.t("Leer spielen: alle drei Stammgäste pleite. Rake 10 %, höchstens 3 ◆ je Hand."), 0)


func _tischname(r: Dictionary) -> String:
	if Poker.HAUSTISCHE.has(String(r.get("art", ""))):
		return Sprache.t(Poker.HAUSTISCHE[r.art].name)
	return Sprache.t("Freier Tisch") + " · " + Sprache.t(Poker.VARIANTEN_NAME[String(r.variante)]) + " · %d/%d" % [int(r.blinds[0]), int(r.blinds[1])]


## Seite „freier“: Regeln wählen, jede Zeile ist ein Knopf, der weiterschaltet.
func freier() -> void:
	ui._seite("Freier Tisch", Sprache.t("Deine Regeln. Meine Karten."), "", false)
	var a: Auslage = ui.a
	var zeilen := [
		["buyin", Sprache.t("Buy-in: %d ◆") % int(wahl.buyin), "kristall"],
		["blinds", Sprache.t("Blinds: %d / %d Chips") % Poker.BLINDS[int(wahl.blinds)], "kern"],
		["bedenk", Sprache.t("Bedenkzeit: %d s") % int(Poker.BEDENKZEIT[int(wahl.bedenk)]), "druck"],
		["tempo", Sprache.t("Tempo: %s") % Sprache.t(String(wahl.tempo)), "pfeil"],
		["variante", Sprache.t("Variante: %s") % Sprache.t(Poker.VARIANTEN_NAME[String(wahl.variante)]), "karte"],
	]
	for z: Array in zeilen:
		var knopf := a.knopf(String(z[1]), String(z[2]), Auslage.KNOCHEN, true, 21)
		knopf.set_meta("titel", String(z[0]))
		ui._verbinden(knopf, _weiter.bind(String(z[0])))
		ui.liste.add_child(knopf)
	if String(wahl.variante) == "grubenpoker":
		ui.liste.add_child(a.text(Sprache.t("Grubenpoker: fünf Karten auf die Hand, setzen, bis zu drei Karten tauschen, setzen, zeigen."), 16,
				Color(Auslage.KNOCHEN, 0.6)))
	var knapp: bool = ui.b.schicht.kristalle < int(wahl.buyin)
	var los := a.knopf(Sprache.t("Tisch eröffnen · Platz nehmen"), "haken", Auslage.FEHLT if knapp else Auslage.KRIEGT, true, 23)
	ui._verbinden(los, _frei_eroeffnen)
	ui.liste.add_child(los)
	var zurueck := a.knopf("Zurück", "zurueck", Auslage.KNOCHEN, false, 17)
	ui._verbinden(zurueck, ui.menue.bind("tische", "", true))
	ui.knoepfe.add_child(zurueck)
	ui.knoepfe.move_child(zurueck, 0)


func _weiter(was: String) -> void:
	match was:
		"buyin":
			var i := Poker.BUYINS.find(int(wahl.buyin))
			wahl.buyin = Poker.BUYINS[(i + 1) % Poker.BUYINS.size()]
		"blinds":
			wahl.blinds = (int(wahl.blinds) + 1) % Poker.BLINDS.size()
		"bedenk":
			wahl.bedenk = (int(wahl.bedenk) + 1) % Poker.BEDENKZEIT.size()
		"tempo":
			wahl.tempo = "schnell" if wahl.tempo == "normal" else "normal"
		"variante":
			var i := Poker.VARIANTEN.find(String(wahl.variante))
			wahl.variante = Poker.VARIANTEN[(i + 1) % Poker.VARIANTEN.size()]
	ui.menue("freier")


func _frei_eroeffnen() -> void:
	var r := Pokertisch.frei_regeln(int(wahl.buyin), Poker.BLINDS[int(wahl.blinds)], float(Poker.BEDENKZEIT[int(wahl.bedenk)]),
			String(wahl.tempo), String(wahl.variante))
	_eroeffnen(r, "freier")


func _haus(id: String) -> void:
	var h: Dictionary = Poker.HAUSTISCHE[id]
	var welle: int = ui.b.regie.welle if ui.b.regie else 0
	if welle < int(h.ab_welle):
		ui.menue("tische", Sprache.t("Ab Welle %d") % int(h.ab_welle), false)
		return
	_eroeffnen(Pokertisch.haus_regeln(id), "tische")


func _eroeffnen(r: Dictionary, seite: String) -> void:
	var t := _tisch()
	if ui.b.schicht.kristalle < int(r.buyin):
		ui.menue(seite, Sprache.t("Zu wenig Rohkristalle"), false)
		return
	if not t.eroeffnen(r):
		ui.menue("tische", Sprache.t("Am Tisch wird schon gespielt"), false)
		return
	_setzen()


## Auf den freien Platz, der dem Spieler am nächsten ist.
func _setzen() -> void:
	var t: Pokertisch = _tisch()
	var sp: Spieler = ui.b.spieler
	var beste := -1
	var weite := INF
	for i in Poker.SITZE:
		if t._sitz_frei(sp, i) != "":
			continue
		var d: float = sp.global_position.distance_to(t.plaetze[i].global_position)
		if d < weite:
			weite = d
			beste = i
	if beste < 0:
		ui.menue("tische", Sprache.t("Kein Platz frei"), false)
		return
	ui.zu()
	t.platz_nehmen(sp, beste)
