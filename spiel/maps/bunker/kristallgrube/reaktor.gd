class_name Reaktor
extends Grubenbau
## Der Kristallreaktor im Süden des Rings, die größte Halle der Grube (12 m hoch): Drei stählerne Klauen halten den
## Reaktorkristall, der zwischen den Zündlanzen schwebt. Er leuchtet auch ohne Strom; kommt der Strom, glühen die
## Leiter auf, der Kristall dreht schneller, und zwischen Lanzen und Kristall springen Lichtbögen.
## 30,8 × 25,2 m. Türen: Westen und Osten am Nordende (Bahnstollen, das Gleis läuft 3,5 m vor der Nordwand durch),
## Norden der Balkon zum Krater (Seilbahn Süd). In der Westwand der Ausguck der Kammer K. Im Run-Modus erscheint das
## Reaktorwesen südlich des Kerns (RunRegie.BOSS_ROH), die Munitionskiste steht an der Ostwand: beides bleibt frei.

const SCHRIFT := Color(0.8, 0.86, 0.9, 0.75)
const WARNUNG := Color(0.95, 0.75, 0.15, 0.85)
const KALT := Color(0.8, 0.9, 1.0)


func alles() -> void:
	_in("reaktor")
	var beton := Stoffe.schalbeton(Color(0.2, 0.22, 0.25), 3.4)
	for seite: String in ["n", "s", "w", "o"]:
		_lisenen(seite, beton, 5.1, 0.9, 0.35)
	_binder(5.0, 1.5, Color(0.13, 0.14, 0.16))
	var mitte := _mitte()
	_kern(mitte)
	_leitstand()
	_galerie()
	_halle(mitte)


## Der Reaktor selbst: Sockel, Klauen, Krone; der Kristall schwebt und dreht sich; Kühlleitungen zur Decke.
func _kern(mitte: Vector3) -> void:
	var h: float = _raum.hoehe
	var kern: StandardMaterial3D = Stoffe.leucht(KRISTALL, 5.0).duplicate()
	_req("kristallreaktor", mitte, 0.0, {"leucht-kern": kern}, false)
	_klotz(mitte, Vector3(7.0, 0.5, 7.0))
	_klotz(mitte, Vector3(7.0, 0.5, 7.0), 45.0)
	var lanzen := []
	for w: float in [90.0, 210.0, 330.0]:
		var d := Vector3(cos(deg_to_rad(w)), 0, -sin(deg_to_rad(w)))
		_klotz(mitte + d * 3.6, Vector3(0.7, 6.2, 1.7), rad_to_deg(atan2(d.x, d.z)))
		lanzen.append([mitte + d * 1.33 + Vector3(0, 5.2, 0), mitte + d * 0.35 + Vector3(0, 5.2 + randf_range(-0.5, 0.5), 0)])
		# Pult am Ende der Bodenleitung: Hier wurde jede Klaue einzeln gefahren
		var pult := mitte + d * 6.4
		_req("tankpult", pult, rad_to_deg(atan2(d.x, d.z)), {"leucht-pult": Stoffe.leucht(KRISTALL, 1.1)})
	_glimmen(mitte + Vector3(0, 4.6, 0), KRISTALL, 6.0, 26.0, kern, 0.1)
	# Der Kristall: leuchtet immer, schwebt, dreht sich langsam; mit dem Strom schneller
	var stoff: StandardMaterial3D = Stoffe.kristall(KRISTALL, 3.2).duplicate()
	var dreher := _dreher("reaktorkristall", Transform3D(Basis.IDENTITY, mitte + Vector3(0, 5.2, 0)), Vector3.UP, 0.12, {"leucht-kristall": stoff}, false)
	dreher.schweben = 0.16
	licht.strom_ist_an.connect(dreher.beschleunigen.bind(0.6, 9.0))
	bunker.anker["reaktorkristall"] = dreher
	_schein(mitte + Vector3(0, 5.2, 0), KRISTALL, 2.6, 18.0)
	_schein(mitte + Vector3(0, 1.2, 0), KRISTALL, 1.0, 7.0)
	var funken := Funkenstrecke.new()
	funken.strecken = lanzen
	bau.wurzel.add_child(funken)
	licht.strom_ist_an.connect(funken.starten)
	bunker.anker["reaktorfunken"] = funken
	_brummen(mitte + Vector3(0, 3.0, 0), "forceField_000.ogg", -10.0, 36.0)
	# Kühlleitungen von der Krone zu den Wänden, Warnring am Boden
	for w: float in [30.0, 150.0, 210.0, 330.0]:
		var o := Basis(Vector3.UP, deg_to_rad(w)) * Vector3(1.0, 0, 0)
		_rohr(mitte + o * 0.7 + Vector3(0, 10.9, 0), mitte + o * 12.5 + Vector3(0, h - 0.5, 0), 0.17)
	var warn := Stoffe.warnstreifen()
	for i in 12:
		var a := i * TAU / 12.0
		bau.block(mitte + Vector3(cos(a), 0, sin(a)) * 7.6 + Vector3(0, 0.012, 0), Vector3(4.05, 0.02, 0.22), warn, false, -rad_to_deg(a) + 90.0, false)
	_schild("ZÜNDKREIS · BEI BETRIEB NICHT BETRETEN", _wand("o", 20.0, 2.3) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.0042, WARNUNG, "email")


## Leitstand in der Südostecke mit Blick auf den Kern: Pult, zwei Schirme, die Zündschlüssel stecken noch.
func _leitstand() -> void:
	var pult := _ort(-6.4, 0, -3.4)
	_req("reaktorpult", pult, 180.0)
	_schirm(pult + Vector3(-1.2, 1.75, 0.3), Vector3(0, 0, -1), 1.5, "ekg")
	_schirm(pult + Vector3(1.2, 1.75, 0.3), Vector3(0, 0, -1), 1.5, "zahlen")
	_schild("REAKTORLEITSTAND", pult + Vector3(0, 2.2, 0.41), Vector3(0, 0, 1), 0.005, SCHRIFT, "email")
	_req("stuhl", pult + Vector3(0.4, 0, -1.3), 160.0, {}, false)
	for s: float in [-1.0, 1.0]:
		bau.block(pult + Vector3(s * 2.3, 0.012, -1.6), Vector3(0.16, 0.02, 4.0), Stoffe.warnstreifen(), false, 0.0, false)
	_schild("ZÜNDUNG NUR MIT ZWEI SCHLÜSSELN", _wand("s", -6.4, 3.4) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.0046, WARNUNG, "email")
	_schild("SCHLÜSSEL 2: OBERSTEIGER", _wand("s", -6.4, 2.8) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.003, SCHRIFT, "email")


## Galerie an Süd- und Ostwand: unerreichbar, seit die Leiter fehlt.
func _galerie() -> void:
	var b := _r.size.x
	var t := _r.size.y
	var rost := Stoffe.gitter()
	bau.block(_ort(b / 2.0, 5.2, -0.8), Vector3(b, 0.08, 1.6), rost, false)
	bau.block(_ort(-0.8, 5.2, 8.4 + (t - 10.0) / 2.0), Vector3(1.6, 0.08, t - 10.0), rost, false)
	_gelaender(_ort(0, 5.24, -1.6), _ort(-1.6, 5.24, -1.6), false)
	_gelaender(_ort(-1.6, 5.24, 8.4), _ort(-1.6, 5.24, -1.6), false)
	for x: float in [4.0, 12.0, 19.0, 27.0]:
		bau.block(_ort(x, 4.9, -0.8), Vector3(0.14, 0.5, 1.6), _stahl, false, 0.0, false)
	for z: float in [10.0, 15.0, 20.0]:
		bau.block(_ort(-0.8, 4.9, z), Vector3(1.6, 0.5, 0.14), _stahl, false, 0.0, false)
	for i in 9:   # die Leiter: unten fehlen die Sprossen
		bau.block(_ort(-1.7, 2.6 + i * 0.32, 8.6), Vector3(0.05, 0.04, 0.5), _stahl, false, 0.0, false)
	for dz: float in [-0.26, 0.26]:
		bau.block(_ort(-1.7, 3.8, 8.6 + dz), Vector3(0.05, 2.9, 0.05), _stahl, false, 0.0, false)


## Deckung, Schrift, Licht.
func _halle(mitte: Vector3) -> void:
	var h: float = _raum.hoehe
	var b := _r.size.x
	for p: Array in [[5.6, 9.0, 20.0], [-5.8, 9.4, -30.0], [3.4, -9.6, 80.0], [-10.5, -4.6, 12.0]]:
		_req("abschirmblock", _ort(p[0], 0, p[1]), p[2], {}, true, Vector3.ONE, AABB(Vector3(-1.2, 0, -0.55), Vector3(2.4, 1.2, 1.1)))
	_schild("KRISTALLREAKTOR", _wand("s", b / 2.0, 8.8) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.022, SCHRIFT)
	_schild("BLOCK 1 · ZÜNDUNG 1961", _wand("s", b / 2.0, 7.2) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.008, SCHRIFT, "schablone")
	_schild("ER BRENNT NICHT. ER SINGT.", _wand("o", 20.0, 1.6) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.0042, Color(0.75, 0.12, 0.08, 0.9), "hand")
	bau.modell(PROPS + "blood_2.gltf", _ort(9.0, 0.0, -6.0), 40.0, 1.1, false)
	# Flutlichter oben in den Ecken auf den Kern, kalte Strahler von der Decke, Notlicht
	for p: Array in [[0.6, 6.4], [-0.6, 6.4], [0.6, -0.6], [-0.6, -0.6]]:
		_flutlicht(_ort(p[0], h - 1.8, p[1]), mitte + Vector3(0, 2.0, 0), p[1] < 0.0 and p[0] > 0.0)
	for p: Array in [[-11.0, -8.0], [11.0, -8.0], [-11.0, 8.5], [11.0, 8.5], [0.0, 10.5]]:
		_strahler(mitte + Vector3(p[0], h - 1.7, p[1]), mitte + Vector3(p[0], 0, p[1]), 9.0, 56.0, KALT)
	for x: float in [6.0, 24.8]:
		licht.haengelampe(_ort(x, h - 1.9, 3.5), false, false, 9.0, 60.0)
	licht.notlampe(_wand("w", 22.6, 3.0) + Vector3(0.07, 0, 0), Vector3(1, 0, 0), true)
	licht.notlampe(_wand("o", 16.0, 3.0) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0))
	licht.notlampe(_wand("n", 8.0, 3.0) + Vector3(0, 0, 0.07), Vector3(0, 0, 1))
	licht.notlampe(_wand("s", 9.0, 3.0) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
	licht.rundumlicht(_ort(b / 2.0, h - 1.7, -0.7), 9.0)
	_schalter(_wand("n", 20.4, 1.35), Vector3(0, 0, 1), BunkerPlan.REAKTOR)
	# Zündkammer (Zweig Glut) an der Ostwand im Süden der Halle
	_maschine("glut", _wand("o", 22.6), _dreh(_normale("o")), -1.0)
