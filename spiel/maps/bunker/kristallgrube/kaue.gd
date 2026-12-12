class_name Kaue
extends Grubenbau
## Die Kaue im Osten des Rings: Hier zogen sich die Kumpel um. Ein hoher, gekachelter Saal (8 m); die Kleider hängen
## an Haken, die an Ketten unter die Decke gezogen sind: Straßenzeug, Kluft, Helme, Stiefel, eine ganze Schicht, die
## nie wieder heruntergelassen wurde. Darunter die Bänke mit den Kettenschlössern, an der Südwand die Brausen, an der
## Nordwand die Lampenstube. Durch die Osttür geht es in die Kantine (eigener Raum, gleicher Bereich).
## Kaue 25,2 × 19,6 m. Türen: Norden und Süden am Westende (Bahnstollen, das Gleis läuft 2,8 m vor der Westwand durch),
## Westen der Aussichtsstollen zum Krater, Osten der Gang zur Kantine.

const WARM := Color(1.0, 0.86, 0.66)
const SCHRIFT := Color(0.12, 0.16, 0.24, 0.85)
const REIHEN := [4.4, 15.2]         ## Bankreihen (m ab Nordwand), dazwischen der Weg zur Kantine
const BANK_AB := 7.2                ## die Reihen beginnen so weit östlich der Westwand
const BAENKE := 6                   ## Bänke je Reihe und Seite (je 2,6 m)


func alles() -> void:
	_in("kaue")
	_baenke_und_haken()
	_brausen()
	_lampenstube()
	_licht_und_leben()
	_karussell()
	Kantine.new(bunker).alles()


## Bänke Rücken an Rücken in zwei Reihen, darüber die Kleiderhaken an ihren Ketten (drei Modelle, je ein MultiMesh).
func _baenke_und_haken() -> void:
	var h: float = _raum.hoehe
	var baenke := []
	var haken := {"kleiderhaken_1": [], "kleiderhaken_2": [], "kleiderhaken_3": []}
	var ketten := []
	var lang := BAENKE * 2.6
	for reihe: float in REIHEN:
		for i in BAENKE:
			var x := BANK_AB + 1.3 + i * 2.6
			baenke.append(_lage(_ort(x, 0, reihe + 0.36), 0.0))
			baenke.append(_lage(_ort(x, 0, reihe - 0.36), 180.0))
		_klotz(_ort(BANK_AB + lang / 2.0, 0, reihe), Vector3(lang, 1.25, 1.5))
		for seite: float in [-1.0, 1.0]:
			var n := int(lang / 0.98)
			for i in n:
				var art: String = ["kleiderhaken_2", "kleiderhaken_3", "kleiderhaken_1", "kleiderhaken_3", "kleiderhaken_2"][_zufall.randi() % 5]
				var tief := _zufall.randf() < 0.14
				var oben := _zufall.randf_range(3.5, 4.3) if tief else _zufall.randf_range(5.9, 7.5)
				var ort := _ort(BANK_AB + 0.5 + i * 0.98 + _zufall.randf_range(-0.08, 0.08), oben, reihe + seite * 0.62)
				(haken[art] as Array).append(_lage(ort, _zufall.randf_range(-25.0, 25.0) + (0.0 if seite > 0.0 else 180.0)))
				ketten.append([ort, Vector3(ort.x, h, ort.z)])
				if i % 4 == 1:   # die Kette läuft oben über die Rolle und schräg hinab zum Schloss an der Bank
					ketten.append([Vector3(ort.x, h - 0.05, ort.z), _ort(BANK_AB + 0.5 + i * 0.98, 1.2, reihe + seite * 0.08)])
	_viele_req("kauenbank", baenke, {}, true)
	for art: String in haken:
		_viele_req(art, haken[art], {}, true)
	_staebe(ketten, 0.011, Stoffe.metall(Color(0.2, 0.19, 0.17), 0.6, 0.7), 4)
	# Drei Haken am Mittelgang hängen tiefer und schwingen noch ganz leicht
	for p: Array in [[9.0, 8.2, "kleiderhaken_1"], [15.6, 11.3, "kleiderhaken_3"], [20.2, 8.4, "kleiderhaken_2"]]:
		var pendel := Pendel.new()
		pendel.position = _ort(p[0], 5.1, p[1])
		pendel.dauer = _zufall.randf_range(3.6, 4.8)
		bau.wurzel.add_child(pendel)
		var teil := _req(p[2], pendel.position, _zufall.randf_range(0.0, 360.0), {}, false)
		if teil:
			var dreh := teil.rotation
			teil.reparent(pendel, false)
			teil.position = Vector3.ZERO
			teil.rotation = dreh
		_staebe([[pendel.position, Vector3(pendel.position.x, h, pendel.position.z)]], 0.011, Stoffe.metall(Color(0.2, 0.19, 0.17), 0.6, 0.7), 4)
	# Tragrohre unter der Decke, an denen die Rollen sitzen
	for reihe: float in REIHEN:
		for seite: float in [-1.0, 1.0]:
			_rohr(_ort(BANK_AB - 0.4, h - 0.06, reihe + seite * 0.62), _ort(BANK_AB + lang + 0.4, h - 0.06, reihe + seite * 0.62), 0.04, _dunkel)
	# Emailleschilder an den Stirnseiten der Reihen
	var email := Stoffe.farbe(Color(0.82, 0.8, 0.7), 0.4)
	var texte := ["SCHICHT B · HAKEN 101–196\nKETTE NIE LOSLASSEN", "SCHICHT C · HAKEN 201–296\nKETTE NIE LOSLASSEN"]
	for i in REIHEN.size():
		bau.block(_ort(BANK_AB - 0.03, 1.02, REIHEN[i]), Vector3(0.03, 0.4, 1.3), email, false, 0.0, false)
		_schild(texte[i], _ort(BANK_AB - 0.05, 1.02, REIHEN[i]), Vector3(-1, 0, 0), 0.0015, SCHRIFT)


## Brausen an der Südwand: zehn Plätze, einer tropft noch. Rinne davor, nasse Kacheln.
func _brausen() -> void:
	var lagen := []
	for i in 10:
		var x := 8.9 + i * 1.1
		lagen.append(_lage(_wand("s", x), 180.0))
		_klotz(_ort(x - 0.5, 0, -0.5), Vector3(0.1, 1.95, 0.95))
	_viele_req("brause", lagen)
	_rinne(_ort(8.4, 0, -1.25), _ort(19.4, 0, -1.25))
	for p: Array in [[10.6, 2.6, 1.6], [15.0, 3.4, 1.2], [17.8, 2.2, 1.5]]:
		_fleck(_ort(p[0], 0, -1.0), Vector2(p[1], p[2]), 0.0, Color(0.1, 0.12, 0.12))
	_schild("BRAUSEN · WASSER SPAREN", _wand("s", 15.0, 2.95) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.005, SCHRIFT, "email")
	bau.modell(PROPS + "blood_2.gltf", _ort(12.8, 0.0, -1.4), 30.0, 0.9, false)
	var tropfen := []
	for n: String in ["drip1", "drip2", "drip3", "drip4"]:
		tropfen.append(load(KLANG + n + ".ogg"))
	bunker.umgebungsgeraeusch(tropfen, [_ort(11.1, 2.0, -0.4), _ort(16.6, 2.0, -0.4), _ort(4.0, 6.0, 4.0)], Vector2(1.5, 4.5), -9.0)
	# Steigerbad hinter Milchglas an der Ostwand: Dort duscht noch jemand
	_spuk("schatten", _wand("o", 15.7), -90.0, 3.4)
	_schild("STEIGERBAD · BESETZT", _wand("o", 15.7, 2.95) + Vector3(-0.04, 0, 0), Vector3(-1, 0, 0), 0.0032, SCHRIFT, "email")


## Lampenstube an der Nordwand: drei Regale voller Grubenlampen hinter dem Ausgabetresen. Wer einfuhr, nahm seine
## Lampe mit; die Lücken sind die, die nicht zurückkamen. Ein paar brennen noch.
func _lampenstube() -> void:
	var lampe := {"leucht-lampe": Stoffe.leucht(GLUT, 2.6)}
	for x: float in [9.3, 12.1, 14.9]:
		_req("lampenregal", _ort(x, 0, 0.32), 0.0, lampe, true, Vector3.ONE, AABB(Vector3(-1.3, 0, -0.25), Vector3(2.6, 2.1, 0.5)))
	_schein(_ort(12.1, 1.4, 1.1), GLUT, 1.1, 5.5)
	var holz := Stoffe.holz(Color(0.3, 0.2, 0.11), 0.6)
	var tresen := _ort(12.1, 0, 2.3)
	bau.block(tresen + Vector3(0, 0.5, 0), Vector3(8.4, 1.0, 0.5), holz)
	bau.block(tresen + Vector3(0, 1.03, 0), Vector3(8.6, 0.06, 0.66), Stoffe.metall(Color(0.45, 0.4, 0.3), 0.4, 0.8), false, 0.0, false)
	for x: float in [-4.2, 4.2]:
		bau.block(tresen + Vector3(x, 0.5, -1.0), Vector3(0.12, 1.0, 1.5), holz)
	bunker.anker["lampenstube"] = tresen + Vector3(0, 1.06, 0)
	_leuchtkasten("LAMPENSTUBE", _wand("n", 12.1, 3.1), Vector3(0, 0, 1), 3.0, Color(1.0, 0.8, 0.45), 0.5, 1.0)
	_schild("OHNE LAMPE KEINE SEILFAHRT", _wand("n", 12.1, 2.5) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0042, SCHRIFT, "email")
	_schild("AUSGEGEBEN: 212 · ZURÜCK: 0", tresen + Vector3(0, 0.62, 0.26), Vector3(0, 0, 1), 0.0026, Color(0.9, 0.86, 0.7, 0.8))
	_req("kaefiglampe", tresen + Vector3(-2.4, 1.06, 0.0), 0.0, {}, false, Vector3.ONE * 0.6)
	_dingo("dose", tresen + Vector3(2.6, 1.07, 0.05), 3)


## Lampenkarussell (Zweig Schatten): steht frei am Kopf des Mittelgangs und schaut nach Westen zum Gleis. Auf der
## Rückwand der Füllbank ein Emailleschild für alle, die aus der Kantine kommen.
func _karussell() -> void:
	var ort := _ort(8.4, 0, 9.8)
	_maschine("schatten", ort, -90.0)
	bau.block(ort + Vector3(0.012, 1.55, 0), Vector3(0.02, 0.5, 1.7), Stoffe.farbe(Color(0.82, 0.8, 0.7), 0.4), false, 0.0, false)
	_schild("LAMPENSTUBE · FÜLLBANK 2", ort + Vector3(0.026, 1.64, 0), Vector3(1, 0, 0), 0.0032, SCHRIFT)
	_schild("LAMPE VOLL · KOPF KLAR", ort + Vector3(0.026, 1.42, 0), Vector3(1, 0, 0), 0.002, SCHRIFT)


func _licht_und_leben() -> void:
	var h: float = _raum.hoehe
	# Hängelampen hoch über den Haken: Die Kleider werfen Schatten auf die Kacheln
	for p: Array in [[11.0, 4.4, true, false], [19.0, 4.4, false, false], [11.0, 15.2, false, true], [19.0, 15.2, true, false],
			[14.8, 9.8, false, false], [2.8, 5.0, false, false], [2.8, 14.6, false, false]]:
		licht.haengelampe(_ort(p[0], h - 0.5, p[1]), p[2], p[3], 11.0, 62.0)
	licht.notlampe(_wand("w", 10.6, 3.0) + Vector3(0.07, 0, 0), Vector3(1, 0, 0))
	licht.notlampe(_wand("o", 4.4, 3.0) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0), true)
	licht.notlampe(_wand("s", 6.6, 3.0) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
	_schild("KAUE", _wand("o", 9.8, 6.4) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.024, SCHRIFT)
	_schild("SAUBER EINFAHREN · SAUBER HEIMGEHEN", _wand("o", 9.8, 4.95) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.0055, SCHRIFT, "schablone")
	_leuchtkasten("KANTINE →", _wand("o", 9.8, 4.2), Vector3(-1, 0, 0), 2.4, Color(1.0, 0.85, 0.55), 0.46, 0.9)
	# Kaufbares und Leben
	bunker.wandkauf("maschinenpistole", _wand("w", 6.0), Vector3(1, 0, 0))
	_schalter(_wand("w", 8.4, 1.35), Vector3(1, 0, 0), BunkerPlan.KAUE)
	# Steigerspinde an der Ostwand nördlich der Tür: Erspartes, nichts, ein Brief, etwas fällt heraus, noch mehr Erspartes
	var inhalt := [["punkte", 250], ["leer", 0], ["notiz", 0], ["schreck", 0], ["punkte", 150]]
	for i in inhalt.size():
		var spind := _spind(_wand("o", 2.0 + i * 0.66), Vector3(-1, 0, 0), inhalt[i][0], inhalt[i][1])
		if inhalt[i][0] == "notiz":
			spind.notiz_einlegen(_notiz_knoten("brief"))
	_schild("STEIGER", _wand("o", 3.3, 2.2) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.0055, SCHRIFT, "email")
	_bodenlinie(_ort(4.5, 0, 0.3), _ort(4.5, 0, 13.6))
