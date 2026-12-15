class_name Schiessbahn
extends Node
## Die Schießbahn der Waffenkammer (Werk, Paket 9): drei Bahnen mit je drei Klappscheiben vor dem Kugelfang. Am Startpult
## auf dem mittleren Stand zahlt man Werk.BAHN_PREIS, die Ampel zählt herunter, dann klappen Werk.BAHN_DAUER Sekunden
## lang Scheiben hoch, immer schneller und kürzer (Werk.bahn_takt/bahn_offen). Zombie-Scheiben bringen Punkte auf der
## Tafel (Kopf mehr, schnelle Treffer mehr), Kumpel-Scheiben kosten. Am Ende läutet die Glocke: ab Silber fällt ein
## Rohkristall aus dem Pult, ab Gold zwei (je Welle höchstens zwei, Werk.bahn_lohn); das Ergebnis kommt auf die
## Bestentafel. Die Glocke ist laut (Tarnung.laerm): Wer mitten in der Welle schießt, bekommt Besuch. Im Koop zählen die
## Treffer aller. Braucht Strom. Ein Node ohne Ort: Scheiben, Tafel, Ampel und Pult hängen in der Waffenkammer.

signal beendet(punkte: int, lohn: int)

enum { BEREIT, VORLAUF, LAEUFT }

var bunker: Bunker
var scheiben: Array[Klappscheibe] = []
var zustand := BEREIT
var zeit := 0.0                ## Sekunden seit dem Start (im Vorlauf: bis zum Start, negativ)
var punkte := 0
var treffer := 0
var kopftreffer := 0
var liste: Array = []          ## Bestenliste dieser Partie: {punkte, welle}
var lohn_welle := -1           ## Welle, in der zuletzt Lohn gezahlt wurde …
var lohn_gezahlt := 0          ## … und wie viele Rohkristalle
var start: Kaufpunkt
var wurf_fest := -1            ## Tests: Samen des Würfels (−1 = zufällig)

var _zufall := RandomNumberGenerator.new()
var _bis_naechste := 0.0
var _pult := Transform3D.IDENTITY
var _ampel: Array[StandardMaterial3D] = []
var _knopf: StandardMaterial3D
var _silber: StandardMaterial3D
var _gold: StandardMaterial3D
var _zeit_text: Label3D
var _punkte_text: Label3D
var _best_text: Label3D
var _pult_text: Label3D
var _zeilen: Array[Label3D] = []
var _blinken := 0.0
var _letzte_sekunde := -1


## ziele = Fuß jeder Scheibe (Basis: +z zeigt zum Schützen), pult = Fuß des Startpults (+z zum Schützen), tafel = Aufhängung
## der Anzeigetafel (+z zum Schützen), ampel = Fuß der Ampel, liste = Wand der Bestentafel (+z in den Raum).
func aufbauen(b: Bunker, bau: Bau, ziele: Array[Transform3D], pult: Transform3D, tafel: Transform3D, ampel: Transform3D,
		bestenliste: Transform3D, ebene: int) -> Schiessbahn:
	bunker = b
	name = "Schiessbahn"
	b.add_child(self)
	b.anker["schiessbahn"] = self
	_pult = pult
	for i in ziele.size():
		var s := Klappscheibe.new()
		var t: Transform3D = ziele[i]
		s.aufstellen(bau, t.origin, rad_to_deg(t.basis.get_euler().y), i, ebene)
		s.getroffen.connect(_getroffen)
		scheiben.append(s)
	_knopf = Stoffe.leucht(Color(1.0, 0.2, 0.08), 1.6)
	_teil(bau, "bahnpult", pult, {"leucht-pultknopf": _knopf}, ebene)
	_pult_text = _schrift(bau, pult * Vector3(-0.15, 0.162, -0.04), pult.basis, 26, Color(1.0, 0.55, 0.15), ebene, -69.4)
	for f: Color in [Color(1.0, 0.16, 0.06), Color(1.0, 0.7, 0.12), Color(0.3, 1.0, 0.35)]:
		_ampel.append(Stoffe.leucht(f, 0.0))
	_teil(bau, "bahnampel", ampel, {"leucht-ampelrot": _ampel[0], "leucht-ampelgelb": _ampel[1],
		"leucht-ampelgruen": _ampel[2]}, ebene)
	_silber = Stoffe.leucht(Color(0.82, 0.86, 0.92), 0.0)
	_gold = Stoffe.leucht(Color(1.0, 0.74, 0.26), 0.0)
	_teil(bau, "bahntafel", tafel, {"leucht-silber": _silber, "leucht-gold": _gold}, ebene)
	var rot := Color(1.0, 0.42, 0.12)
	_zeit_text = _schrift(bau, tafel * Vector3(-0.82, -0.73, 0.07), tafel.basis, 130, rot, ebene)
	_punkte_text = _schrift(bau, tafel * Vector3(0.0, -0.73, 0.07), tafel.basis, 130, rot, ebene)
	_best_text = _schrift(bau, tafel * Vector3(0.82, -0.73, 0.07), tafel.basis, 130, Color(0.95, 0.8, 0.45), ebene)
	var klein := Color(0.85, 0.8, 0.66, 0.85)
	for e: Array in [["ZEIT", -0.82], ["PUNKTE", 0.0], ["BESTWERT", 0.82]]:
		_schrift(bau, tafel * Vector3(e[1], -0.44, 0.06), tafel.basis, 56, klein, ebene).text = tr(e[0])
	_schrift(bau, tafel * Vector3(-0.47, -1.06, 0.06), tafel.basis, 50, klein, ebene).text = "%d" % Werk.BAHN_SILBER
	_schrift(bau, tafel * Vector3(0.47, -1.06, 0.06), tafel.basis, 50, klein, ebene).text = "%d" % Werk.BAHN_GOLD
	bestenliste = bestenliste.translated_local(Vector3(0, 0, 0.07))   # vor die Wandverkleidung
	Requisit.stellen(bau, "bestentafel", bestenliste.origin, rad_to_deg(bestenliste.basis.get_euler().y), {}, false)
	var titel := _schrift(bau, bestenliste * Vector3(0, 0.95, 0.065), bestenliste.basis, 44, Color(1.0, 0.86, 0.55), ebene)
	titel.text = tr("BESTENLISTE")
	titel.font = Schilder.schrift("messing")
	for k in Werk.BAHN_LISTE:
		var z := _schrift(bau, bestenliste * Vector3(0.05, 0.74 - k * 0.15, 0.062), bestenliste.basis, 40,
			Color(0.95, 0.82, 0.5) if k == 0 else Color(0.85, 0.82, 0.74), ebene)
		_zeilen.append(z)
	start = Kaufpunkt.new()
	start.einrichten("Schießbahn starten", Werk.BAHN_PREIS, b.konto, 2.2)
	start.position = pult * Vector3(0, 0.3, 0.45)
	start.pruefung = func(_sp: Spieler) -> String: return hindernis()
	start.benutzt.connect(func(_sp: Spieler) -> void: starten())
	bau.wurzel.add_child(start)
	_tafel_zeigen()
	_liste_zeigen()
	return self


func _teil(bau: Bau, modell: String, ort: Transform3D, stoffe: Dictionary, ebene: int) -> void:
	var t := Requisit.teil(modell, stoffe, ebene)
	if t:
		t.transform = ort
		bau.wurzel.add_child(t)


func _schrift(bau: Bau, ort: Vector3, basis: Basis, groesse: int, farbe: Color, ebene: int, kippen := 0.0) -> Label3D:
	var l := Label3D.new()
	l.font = Schilder.schrift("druck")
	l.font_size = groesse
	l.pixel_size = 0.0022 if groesse >= 100 else 0.0013
	l.outline_size = 0
	l.modulate = farbe
	l.shaded = false
	l.double_sided = false
	l.layers = ebene
	bau.wurzel.add_child(l)
	l.transform = Transform3D(basis * Basis(Vector3.RIGHT, deg_to_rad(kippen)), ort)
	return l


func _strom() -> bool:
	return bunker.licht == null or bunker.licht.strom


func hindernis() -> String:
	return Werk.hindernis_bahn(_strom(), zustand != BEREIT)


func laeuft() -> bool:
	return zustand != BEREIT


## Startet einen Durchgang (der Kaufpunkt hat schon bezahlt).
func starten() -> void:
	if zustand != BEREIT:
		return
	if wurf_fest >= 0:
		_zufall.seed = wurf_fest
	else:
		_zufall.randomize()
	zustand = VORLAUF
	zeit = -Werk.BAHN_VORLAUF
	punkte = 0
	treffer = 0
	kopftreffer = 0
	_letzte_sekunde = -1
	_silber.emission_energy_multiplier = 0.0
	_gold.emission_energy_multiplier = 0.0
	for s in scheiben:
		s.runter(true)
	_tafel_zeigen()


## Bricht ab, ohne zu werten (Tests, Partie-Ende).
func abbrechen() -> void:
	zustand = BEREIT
	for s in scheiben:
		s.runter(true)
	_ampel_setzen(-1)
	_tafel_zeigen()


func _physics_process(delta: float) -> void:
	_blinken += delta
	if zustand == BEREIT:
		var an := hindernis() == ""
		_knopf.emission_energy_multiplier = (0.6 + 1.4 * float(fposmod(_blinken, 1.2) < 0.6)) if an else 0.05
		return
	zeit += delta
	if zustand == VORLAUF:
		var rest := ceili(-zeit)
		if rest != _letzte_sekunde:
			_letzte_sekunde = rest
			if rest > 0:
				_ampel_setzen(0 if rest > 1 else 1)
				Effekte.klang_bei(bunker, Klang.zeche("klapp"), _pult.origin + Vector3(0, 1.0, 0), -12.0, 1.6)
		if zeit >= 0.0:
			zustand = LAEUFT
			zeit = 0.0
			_bis_naechste = 0.2
			_ampel_setzen(2)
			_glocke()
		_tafel_zeigen()
		return
	for s in scheiben:
		if s.oben:
			s.alter += delta
			if s.alter >= s.offen:
				s.runter()
	_bis_naechste -= delta
	if _bis_naechste <= 0.0:
		_bis_naechste = Werk.bahn_takt(zeit)
		_naechste()
	_tafel_zeigen()
	if zeit >= Werk.BAHN_DAUER:
		_ende()


func _naechste() -> void:
	var frei: Array[int] = []
	var kumpel := false
	for s in scheiben:
		if s.oben:
			kumpel = kumpel or s.art == "kumpel"
		else:
			frei.append(s.nummer)
	var wahl := Werk.bahn_naechste(_zufall, frei, kumpel)
	if int(wahl[0]) >= 0:
		scheiben[int(wahl[0])].hoch(wahl[1], Werk.bahn_offen(zeit))


func _getroffen(s: Klappscheibe, kopf: bool) -> void:
	if zustand != LAEUFT:
		return
	var wert := Werk.bahn_wertung(s.art, kopf, s.alter)
	punkte = maxi(punkte + wert, 0)
	if s.art == "kumpel":
		Effekte.klang_bei(bunker, Klang.zeche("summer"), _pult.origin + Vector3(0, 1.2, 0), -6.0)
		Steuerung.melden(tr("Kumpel getroffen! %d") % Werk.BAHN_KUMPEL)
	else:
		treffer += 1
		kopftreffer += int(kopf)
	_punkte_text.modulate = Color(1.0, 0.9, 0.7) if wert > 0 else Color(1.0, 0.15, 0.1)
	create_tween().tween_property(_punkte_text, "modulate", Color(1.0, 0.42, 0.12), 0.4)


func _ende() -> void:
	zustand = BEREIT
	for s in scheiben:
		if s.oben:
			s.runter()
	_ampel_setzen(0)
	_glocke()
	var welle := int(bunker.regie.welle) if bunker.regie else 0
	if welle != lohn_welle:
		lohn_welle = welle
		lohn_gezahlt = 0
	var lohn := maxi(Werk.bahn_lohn(punkte) - lohn_gezahlt, 0)
	if bunker.schicht == null:
		lohn = 0
	lohn_gezahlt += lohn
	if lohn > 0:
		bunker.schicht.kristall_fallen(_pult * Vector3(0, 1.0, 0.5), lohn)
	_silber.emission_energy_multiplier = 1.6 if punkte >= Werk.BAHN_SILBER else 0.0
	_gold.emission_energy_multiplier = 1.8 if punkte >= Werk.BAHN_GOLD else 0.0
	var platz := Werk.bahn_eintragen(liste, punkte, welle)
	var medaille := tr("Gold") if punkte >= Werk.BAHN_GOLD else (tr("Silber") if punkte >= Werk.BAHN_SILBER else "")
	var text := tr("Schießbahn: %d Punkte") % punkte
	if medaille != "":
		text += " · " + medaille
	if lohn > 0:
		text += " · " + tr("+%d Rohkristall") % lohn
	elif medaille != "" and bunker.schicht != null:
		text += " · " + tr("Lohn dieser Welle schon abgeholt")
	if platz == 0 and liste.size() > 1:
		text += " · " + tr("Neuer Bestwert!")
	Steuerung.melden(text)
	_tafel_zeigen()
	_liste_zeigen()
	beendet.emit(punkte, lohn)


func _glocke() -> void:
	var ort := _pult.origin + Vector3(0, 2.0, 0)
	Effekte.klang_bei(bunker, Klang.zeche("glocke"), ort, -2.0)
	Tarnung.laerm(get_tree(), ort, 22.0)


## 0 = rot, 1 = gelb, 2 = grün, −1 = aus.
func _ampel_setzen(welches: int) -> void:
	for i in _ampel.size():
		_ampel[i].emission_energy_multiplier = 2.4 if i == welches else 0.0
		_ampel[i].albedo_color = _ampel[i].emission * (1.0 if i == welches else 0.25)


func _tafel_zeigen() -> void:
	match zustand:
		VORLAUF:
			_zeit_text.text = str(maxi(ceili(-zeit), 1))
			_pult_text.text = tr("ACHTUNG")
		LAEUFT:
			_zeit_text.text = "%d" % ceili(maxf(Werk.BAHN_DAUER - zeit, 0.0))
			_pult_text.text = "%02d" % ceili(maxf(Werk.BAHN_DAUER - zeit, 0.0))
		_:
			_zeit_text.text = "%d" % int(Werk.BAHN_DAUER)
			_pult_text.text = tr("BEREIT") if _strom() else tr("AUS")
	_punkte_text.text = str(punkte)
	_best_text.text = str(int(liste[0].punkte)) if not liste.is_empty() else "—"


func _liste_zeigen() -> void:
	for k in _zeilen.size():
		if k < liste.size():
			_zeilen[k].text = tr("%d.   %d   ·   WELLE %d") % [k + 1, int(liste[k].punkte), int(liste[k].welle)]
		else:
			_zeilen[k].text = "%d.   —" % (k + 1)
