class_name Kantine
extends Grubenbau
## Die Kantine hinter der Kaue: klein, niedrig, grün gekachelt. Essensausgabe mit Küchenzeile im Süden (auf dem Herd
## steht noch der Eintopf), Tische, der Geburtstagstisch zur 1000. Schicht, Getränkeautomaten, die Schießbude.
## 16,8 × 15,4 m, 4,2 m hoch. Westen zur Kaue, Osten zur Kältekammer.

const SCHRIFT := Color(0.9, 0.86, 0.7, 0.8)


func alles() -> void:
	_in("gang_kantine")
	licht.neonroehre(_ort(_r.size.x / 2.0, float(_raum.hoehe) - 0.25, _r.size.y / 2.0), true, false, true, true, Beleuchtung.WEISS, 2.0, 7.0)
	_spuk("fall", _ort(_r.size.x / 2.0, 0, _r.size.y / 2.0 + 0.5), 90.0, float(_raum.hoehe) - 0.05)
	_in("kantine")
	_ausgabe()
	_saal()
	_waende()


## Essensausgabe: Theke quer vor der Küchenzeile, dahinter Herde, Haube, Regal; Kühlraumtür in der Ostwand.
func _ausgabe() -> void:
	var h: float = _raum.hoehe
	var laenge := 10.6
	var theke := _ort(0.6 + laenge / 2.0, 0, -3.0)
	bunker.anker["theke"] = theke
	bau.block(theke + Vector3(0, 0.48, 0), Vector3(laenge, 0.96, 0.9), Stoffe.fliesen(Color(0.6, 0.62, 0.56), 0.25))
	bau.block(theke + Vector3(0, 0.99, 0), Vector3(laenge + 0.1, 0.05, 1.0), Stoffe.metall(Color(0.6, 0.62, 0.62), 0.3, 0.8), false)
	bau.block(theke + Vector3(0, 0.86, -0.62), Vector3(laenge, 0.03, 0.26), Stoffe.metall(Color(0.5, 0.52, 0.52), 0.35, 0.8), false, 0.0, false)
	bau.block(theke + Vector3(-1.2, 1.32, -0.3), Vector3(laenge - 3.6, 0.6, 0.03), Stoffe.glas(), false, 0.0, false)
	for i in 4:
		bau.block(theke + Vector3(-laenge / 2.0 + 1.3 + i * 1.5, 1.03, 0.12), Vector3(1.1, 0.06, 0.5), _dunkel, false, 0.0, false)
		bau.block(theke + Vector3(-laenge / 2.0 + 1.3 + i * 1.5, 1.05, 0.12), Vector3(1.0, 0.04, 0.42), Stoffe.farbe([Color(0.42, 0.3, 0.14), Color(0.5, 0.44, 0.3), Color(0.3, 0.36, 0.16), Color(0.45, 0.2, 0.12)][i], 0.9), false, 0.0, false)
	_leuchtkasten("HEUTE: EINTOPF · MORGEN: EINTOPF", _wand("s", 6.0, 3.72), Vector3(0, 0, -1), 5.6, Color(1.0, 0.85, 0.55), 0.42)
	for i in 3:
		_dingo("flasche", theke + Vector3(laenge / 2.0 - 2.6 + i * 0.3, 1.02, -0.1 - 0.1 * (i % 2)), i)
	for i in 5:
		_dingo("glas", theke + Vector3(laenge / 2.0 - 1.5 + i * 0.26, 1.02, -0.2))
	_radio(theke + Vector3(-laenge / 2.0 + 0.5, 1.02, -0.1), 180.0)
	# Küchenzeile an der Südwand
	var edel := Stoffe.metall(Color(0.6, 0.62, 0.62), 0.3, 0.85)
	for i in 3:
		_req("herd", _ort(2.2 + i * 1.5, 0, -0.5), 180.0)
	_req("haube", _ort(3.7, h - 1.4, -0.5), 180.0, {}, false)
	var topf := _ort(3.7, 0.935, -0.45)
	var eintopf: StandardMaterial3D = Stoffe.fluessigkeit(Color(0.45, 0.95, 0.3), 1.6)
	_req("topf", topf, 20.0, {}, false)
	bau.zylinder(topf + Vector3(0, 0.425, 0), 0.315, 0.02, eintopf, Vector3.UP, false, 20)
	_glimmen(topf + Vector3(0, 0.9, 0), Color(0.45, 0.95, 0.3), 0.9, 3.5, eintopf, 0.5)
	bau.zylinder(_ort(2.0, 1.06, -0.5), 0.2, 0.28, _dunkel, Vector3.UP, false, 12)
	bau.zylinder(_ort(5.4, 1.0, -0.4), 0.24, 0.16, edel, Vector3.UP, false, 12)
	var regal := _ort(8.6, 0, -0.26)
	_req("kuechenregal", regal, 90.0, {}, false)
	_klotz(regal, Vector3(2.6, 1.8, 0.42))
	for i in 5:
		_dingo("dose", regal + Vector3(-1.0 + i * 0.42, 1.12, 0.0), i + 1)
	# Die frühere Attrappe ist jetzt die Schleuse zur Kältekammer.
	var tuer := _wand("o", -1.4)
	_fleck(tuer + Vector3(-0.9, 0, 0.1), Vector2(1.6, 0.9), 0.0, Color(0.22, 0.03, 0.02))
	_schild("KÜCHE · NUR PERSONAL", _wand("s", -2.4, 2.6) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.0045, SCHRIFT, "email")


## Tische: zwei Reihen, der Geburtstagstisch in der Mitte, zwei umgestürzte Tische als Barrikade zur Tür.
func _saal() -> void:
	for t: Array in [[5.0, 2.6, 4.0], [10.6, 2.9, -5.0], [4.6, 9.8, 3.0]]:
		_esstisch(_ort(t[0], 0, t[1]), t[2])
		_dingo("dose", _ort(t[0] - 0.3, 0.95, t[1] + 0.1), int(t[0]), true)
		_dingo("glas", _ort(t[0] + 0.35, 0.95, t[1] - 0.12), 0, true)
	_geburtstag(_ort(11.0, 0, 8.0))
	for t: Array in [[3.3, 5.6, 78.0], [3.6, 7.9, 104.0]]:
		_barrikadentisch(_ort(t[0], 0, t[1]), t[2])
	_req("stuhl", _ort(7.2, 0, 5.4), 140.0, {}, false)
	_req("stuhl", _ort(13.6, 0, 5.0), -60.0, {}, false)
	bau.modell(PROPS + "blood_2.gltf", _ort(7.6, 0.0, 7.4), 120.0, 1.1, false)


## Geburtstagstisch: Torte, Hütchen, Wimpelkette. Die Feier zur 1000. Schicht fand nicht mehr statt.
func _geburtstag(tisch: Vector3) -> void:
	var h: float = _raum.hoehe
	_esstisch(tisch, -4.0)
	var creme := Stoffe.farbe(Color(0.9, 0.86, 0.76), 0.6)
	bau.zylinder(tisch + Vector3(0, 0.81, 0), 0.17, 0.1, creme, Vector3.UP, false, 10)
	bau.zylinder(tisch + Vector3(0, 0.895, 0), 0.11, 0.07, Stoffe.farbe(Color(0.82, 0.45, 0.5), 0.6), Vector3.UP, false, 10)
	bau.block(tisch + Vector3(0, 0.96, 0), Vector3(0.012, 0.06, 0.012), Stoffe.farbe(Color(0.9, 0.9, 0.85), 0.5), false, 0.0, false)
	bau.block(tisch + Vector3(0, 1.0, 0), Vector3(0.014, 0.02, 0.014), Stoffe.leucht(Color(1.0, 0.7, 0.25), 2.5), false, 0.0, false)
	var bunt := [Color(0.75, 0.15, 0.12), Color(0.15, 0.4, 0.7), Color(0.85, 0.7, 0.15), Color(0.2, 0.55, 0.25)]
	for i in 3:
		var hut := tisch + Vector3(-0.7 + i * 0.6, 0.76, 0.28 - 0.5 * (i % 2))
		for stufe in 3:
			bau.block(hut + Vector3(0, 0.03 + stufe * 0.055, 0), Vector3.ONE * (0.11 - stufe * 0.035), Stoffe.farbe(bunt[i], 0.7), false, 20.0 * i, false)
	_dingo("glas", tisch + Vector3(0.5, 0.95, 0.2), 0, true)
	_dingo("glas", tisch + Vector3(-0.45, 0.95, -0.25), 0, true)
	_dingo("flasche", tisch + Vector3(0.75, 0.95, -0.2), 1, true)
	var a := tisch + Vector3(-2.5, 2.95, 0)
	var e := tisch + Vector3(2.5, 2.95, 0)
	_rohr(a, e, 0.006, _dunkel)
	for ende: Vector3 in [a, e]:
		bau.block(ende + Vector3(0, (h - 2.95) / 2.0, 0), Vector3(0.01, h - 2.95, 0.01), _dunkel, false, 0.0, false)
	for i in 13:
		bau.block(a.lerp(e, (i + 0.5) / 13.0) + Vector3(0, -0.1, 0), Vector3(0.16, 0.19, 0.008), Stoffe.farbe(bunt[i % 4], 0.8), false, 0.0, false)
	_schild("1000. SCHICHT · ALLES GUTE, KOWALKE", tisch + Vector3(0, 2.55, 0), Vector3(0, 0, -1), 0.0036, Color(0.92, 0.88, 0.75, 0.9), "hand")


## Nordwand: Getränkeautomaten (der rote wirft noch Dosen aus) und der Fernseher; Ostwand: die Schießbude; Licht.
func _waende() -> void:
	var h: float = _raum.hoehe
	_automat(_wand("n", 12.6), Vector3(0, 0, 1), Color(0.45, 0.07, 0.06), Color(1.0, 0.75, 0.5))
	_automat(_wand("n", 14.0), Vector3(0, 0, 1), Color(0.08, 0.16, 0.32), Color(0.6, 0.85, 1.0))
	var automat := Dosenautomat.new().bauen(bunker, bau.ebene)
	bunker.add_child(automat)
	automat.global_position = _wand("n", 12.6) + Vector3(0, 0.3, 0.84)
	bunker.anker["kantinenautomat"] = automat
	_leuchtkasten("SPRINT  /  %d s" % int(Dosenautomat.DAUER),_wand("n",12.6,2.52),Vector3.BACK,1.26,Color("ffb454"),0.23)
	_schild("OFFLINE",_wand("n",14.0,2.5),Vector3.BACK,0.0026,Color("d79b7a"),"email")
	var tv := _schirm(_wand("n", 6.4, 2.25), Vector3(0, 0, 1), 1.6, "tanz")
	_umschalter(_wand("n", 6.4, 1.3), Vector3(0, 0, 1), [tv])
	_brett(_wand("w", 3.2, 1.55), Vector3(1, 0, 0))
	var bude := _wand("o", 4.6, 1.3)
	_wandbrett(bude, Vector3(-1, 0, 0), 1.4)
	bunker.anker["dosenstand"] = bude
	var nummer := 0
	for reihe in 4:
		for i in 4 - reihe:
			var d := _dingo("buechse", bude + Vector3(-0.15, reihe * 0.154, (i - (3 - reihe) / 2.0) * 0.128), nummer)
			nummer += 1
			bunker.sammlung.teil("bude")
			d.getroffen.connect(bunker.sammlung.treffer.bind("bude"))
	_leuchtkasten("SCHIESSBUDE", bude + Vector3(0, 1.3, 0), Vector3(-1, 0, 0), 2.0, Color(1.0, 0.7, 0.25), 0.4)
	# Die Anzeige folgt dem Sammelstand, nicht der Zahl der Schüsse.
	bau.block(bude+Vector3(-0.06,0.86,0),Vector3(0.1,0.35,2.06),_dunkel,false,0,false)
	var stand := _fertig_schild("00 / 10     +%d" % Leben.BUDE_LOHN,bude+Vector3(-0.12,0.86,0),Vector3.LEFT,0.0022,Color("ffd083"))
	stand.shaded = false
	bunker.anker["dosentafel"] = stand
	var sammlung := bunker.sammlung
	sammlung.fortschritt.connect(func(id: String, anzahl: int, gesamt: int):
		if id == "bude":
			stand.text = "%02d / %02d     +%d" % [anzahl,gesamt,Leben.BUDE_LOHN]
			if anzahl == gesamt:
				stand.modulate = Color("72ffc4")
	)
	for seite: float in [-1,1]:
		bau.block(bude+Vector3(-0.08,0.35,seite*0.83),Vector3(0.16,0.77,0.085),Stoffe.warnstreifen(),false,0,false)
	# Die Osttür ist ein echtes Schott. Die Ausgabeseite bleibt frei.
	_leuchtkasten("17   /   −40 °C   ←",_wand("s",-2.5,3.38),Vector3.FORWARD,2.85,Color("70ddff"),0.32)
	_req("sofa", _ort(0.6, 0, 11.6), 90.0, {"leder": Color(0.3, 0.2, 0.12)})
	for x: float in [4.4, 12.2]:
		for z: float in [3.2, 9.4]:
			licht.neonroehre(_ort(x, h - 0.25, z), false, x == 4.4 and z == 9.4, x == 12.2 and z == 3.2, true, Beleuchtung.WEISS, 2.4, 10.5)
	licht.neonroehre(_ort(6.0, h - 0.2, -1.4), true, false, true, true, Beleuchtung.WEISS, 2.0, 8.0)
	licht.notlampe(_wand("o", 9.0, 2.6) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0))
	licht.notlampe(_wand("n", 9.6, 2.6) + Vector3(0, 0, 0.07), Vector3(0, 0, 1), true)
	_rohr(_ort(0.45, h - 0.5, 0), _ort(0.45, h - 0.5, -0.001), 0.1)
