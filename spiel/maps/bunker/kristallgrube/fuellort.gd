class_name Fuellort
extends Grubenbau
## Der Füllort: die Schachthalle der Kristallgrube. Hier kam alles an und ging alles ab, was Schacht 9 je gefördert hat.
## Gekalktes Ziegelgewölbe mit zwei Gurtbögen, in der Mitte das Fördergerüst mit dem Korb, im Norden das Gleis der
## Grubenbahn (Bahnsteig), an der Westwand die Markentafel, in der Südostecke die Bude des Anschlägers.
## 28 × 16,8 m, 8 m hoch. Türen: Norden Rüstkammer, Westen und Osten die Bahnstollen, Süden der Balkon über dem Krater.

const WARM := Color(1.0, 0.8, 0.55)
const SCHRIFT := Color(0.16, 0.14, 0.12, 0.9)      ## Schablonenschrift auf der gekalkten Wand
const ROT := Color(0.62, 0.1, 0.07, 0.9)


func alles() -> void:
	_in("eingang")
	_schacht()
	_gewoelbe()
	_bahnsteig()
	_markentafel()
	_bude()
	_licht()
	_kaufbares_und_leben()


## Fördergerüst um den Schacht, Korb, Warnstreifen.
func _schacht() -> void:
	var m := BunkerPlan.SCHACHT
	var h: float = _raum.hoehe
	bunker.foerderkorb_aufstellen(m)
	_schacht_oben(m)
	_req("foerderturm", m, 0.0, {}, false)
	var a := 3.3
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var fuss: Vector3 = m + Vector3(sx * a, 0, sz * a)
			_klotz(fuss, Vector3(0.72, h, 0.72))
			_strahler(fuss + Vector3(sx * 0.75, 0.5, sz * 0.75), fuss + Vector3(sx * 0.5, h - 0.4, sz * 0.5), 5.0, 38.0, WARM)
			bau.block(fuss + Vector3(sx * 0.75, 0.2, sz * 0.75), Vector3(0.3, 0.4, 0.3), _dunkel, false, 45.0, false)
	var s0 := BunkerPlan.SCHACHT_GROESSE / 2.0 + 0.25
	for seite: float in [-1.0, 1.0]:
		bau.block(m + Vector3(0, 0.012, seite * s0), Vector3(2.0 * s0 + 0.5, 0.02, 0.5), Stoffe.warnstreifen(), false, 0.0, false)
		bau.block(m + Vector3(seite * s0, 0.012, 0), Vector3(0.5, 0.02, 2.0 * s0 - 0.5), Stoffe.warnstreifen(), false, 0.0, false)
	_schild("SEILFAHRT", m + Vector3(0, 4.55, s0 + 1.62), Vector3(0, 0, 1), 0.0055, Color(0.95, 0.82, 0.5, 0.9), "email")
	bau.modell(PROPS + "blood_2.gltf", m + Vector3(-3.4, 0.0, 4.9), 30.0, 1.0, false)


## Zwei Gurtbögen quer durch die Halle, Wandvorlagen dazwischen, der Sockel ist geteert. Unter dem Westbogen hängt
## die Schichtuhr, unter dem Ostbogen das Stationsschild.
func _gewoelbe() -> void:
	var mitte_z := _r.get_center().y
	for x: float in [-8.2, 8.2]:
		_req("gewoelbebogen", Vector3(x, 0, mitte_z), 90.0, {}, false)
		for z: float in [_r.position.y + 0.42, _r.end.y - 0.42]:
			_klotz(Vector3(x, 0, z), Vector3(0.6, 8.0, 0.84))
	_lisenen("n", Stoffe.ziegel(), 28.0 / 6.0, 0.7, 0.14)
	_lisenen("s", Stoffe.ziegel(), 28.0 / 6.0, 0.7, 0.14)
	# Kappendecke: eiserne Träger von Bogen zu Bogen
	var eisen := Stoffe.metall(Color(0.16, 0.14, 0.13), 0.7, 0.7)
	var h: float = _raum.hoehe
	for i in 6:
		var z := _r.position.y + (i + 0.5) * _r.size.y / 6.0
		if absf(z - BunkerPlan.SCHACHT.z) < 2.2:
			for x: float in [-8.6, 8.6]:
				bau.block(Vector3(x, h - 0.13, z), Vector3(10.8, 0.26, 0.16), eisen, false, 0.0, false)
		else:
			bau.block(Vector3(0, h - 0.13, z), Vector3(_r.size.x, 0.26, 0.16), eisen, false, 0.0, false)
	# Schichtuhr unter dem Scheitel des Westbogens (Zifferblätter nach Ost und West), sie leuchtet am Netz
	var blatt: StandardMaterial3D = Stoffe.leucht(Color(1.0, 0.9, 0.7), 1.1)
	var uhr := Vector3(-8.2, 7.1, mitte_z)
	_req("schichtuhr", uhr, 90.0, {"leucht-uhr": blatt}, false)
	_glimmen(uhr + Vector3(0, -1.72, 0), Color(1.0, 0.9, 0.7), 0.9, 5.5, blatt, 0.08)
	# Stationsschild unter dem Ostbogen
	var tafel := Vector3(8.2, 5.0, mitte_z)
	bau.block(tafel, Vector3(0.08, 0.9, 4.6), Stoffe.farbe(Color(0.1, 0.13, 0.2), 0.5), false, 0.0, false)
	for z: float in [-1.9, 1.9]:
		_rohr(tafel + Vector3(0, 0.45, z), tafel + Vector3(0, 1.9, z), 0.014, _dunkel)
	for seite: float in [-1.0, 1.0]:
		_schild("FÜLLORT", tafel + Vector3(seite * 0.05, 0.1, 0), Vector3(seite, 0, 0), 0.0125, Color(0.92, 0.9, 0.82, 0.95), "druck")
		_schild("SCHACHT 9 · 3. SOHLE · 612 m", tafel + Vector3(seite * 0.05, -0.3, 0), Vector3(seite, 0, 0), 0.0036, Color(0.92, 0.9, 0.82, 0.8))
	# Schablonenschrift an der Nordwand, die Sohle riesig
	_schild("SCHACHT 9", _wand("n", 7.2, 6.4) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.017, SCHRIFT)
	_schild("KRISTALLGRUBE · ANGEFAHREN 1961", _wand("n", 7.2, 5.5) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0046, SCHRIFT, "schablone")
	_schild("3", _wand("n", 21.0, 5.6) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.03, Color(0.62, 0.1, 0.07, 0.75))
	_schild("SOHLE", _wand("n", 21.0, 7.2) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.006, Color(0.62, 0.1, 0.07, 0.8), "schablone")
	_schild("GLÜCK AUF", _wand("s", 21.0, 6.3) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.013, SCHRIFT)
	_schild("SIE HÖREN DICH RENNEN", _wand("s", 21.0, 1.7) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.0046, ROT, "hand")


## Der Bahnsteig am Gleis im Norden: Kante, Wegweiser zu den Stationen, Fahrplan, die Draisine wartet.
func _bahnsteig() -> void:
	# Bahnsteigkante: helle Steinreihe südlich des Gleises (flach, man läuft darüber)
	var stein := Stoffe.beton(Color(0.52, 0.5, 0.44), 0.8, 0.5)
	bau.block(_ort(_r.size.x / 2.0, 0.008, 4.45), Vector3(_r.size.x - 1.0, 0.016, 0.3), stein, false, 0.0, false)
	bau.block(_ort(_r.size.x / 2.0, 0.01, 4.72), Vector3(_r.size.x - 1.0, 0.02, 0.12), Stoffe.warnstreifen(), false, 0.0, false)
	# Wegweiser über den Stollenmündungen
	_leuchtkasten("← BRECHERHALLE · STIMMLABOR", _wand("w", 2.8, 3.9), Vector3(1, 0, 0), 3.4, Color(1.0, 0.82, 0.5), 0.42, 0.8)
	_leuchtkasten("LOKSCHUPPEN · KAUE →", _wand("o", 2.8, 3.9), Vector3(-1, 0, 0), 3.0, Color(1.0, 0.82, 0.5), 0.42, 0.8)
	# Fahrplan der Seilfahrt an der Nordwand
	var plan := _wand("n", 21.0, 1.75)
	bau.block(plan + Vector3(0, 0, 0.025), Vector3(1.5, 1.1, 0.05), Stoffe.farbe(Color(0.1, 0.13, 0.2), 0.6), false, 0.0, false)
	_schild("SEILFAHRT", plan + Vector3(0, 0.38, 0.055), Vector3(0, 0, 1), 0.0045, Color(0.92, 0.9, 0.82, 0.95))
	_schild("FRÜH  6:00\nMITTAG  14:00\nNACHT  22:00", plan + Vector3(0, -0.02, 0.055), Vector3(0, 0, 1), 0.0032, Color(0.92, 0.9, 0.82, 0.9))
	_schild("letzte Ausfahrt: —", plan + Vector3(0, -0.42, 0.055), Vector3(0, 0, 1), 0.0026, Color(0.9, 0.35, 0.25, 0.9), "hand")
	# Die Draisine steht am Bahnsteig (fahren kann man sie mit der Grubenbahn)
	var wagen := Vector3(6.6, 0.0, 2.8)
	bunker.anker["draisine"] = wagen
	# Wartebank an der Nordwand, Kisten für die Seilfahrt
	_req("kauenbank", _wand("n", 5.2) + Vector3(0, 0, 0.5), 0.0, {}, true, Vector3.ONE, AABB(Vector3(-1.3, 0, -0.3), Vector3(2.6, 0.5, 0.6)))


## Markentafel an der Westwand: Wer einfährt, hängt seine Marke um.
func _markentafel() -> void:
	var tafel := _wand("w", 8.6)
	_req("markentafel", tafel, 90.0, {}, false)
	_schild("MARKENKONTROLLE", tafel + Vector3(0.09, 2.56, 0), Vector3(1, 0, 0), 0.0036, Color(0.12, 0.08, 0.03, 0.95))
	_schild("EINGEFAHREN: 212 · AUSGEFAHREN: 0", tafel + Vector3(0.06, 0.5, 0.4), Vector3(1, 0, 0), 0.003, ROT, "hand")
	licht.kaefiglampe(tafel + Vector3(0.35, 3.2, 0), 1.2, 4.5, false, true, WARM)
	bunker.anker["markentafel"] = tafel
	# Markenbrett mit den sechs Schichtmarken im Wandfeld der Südwand (zwischen Gurtbogen und Wandvorlage)
	var brett := Markenbrett.new()
	brett.position = _wand("s", 7.54)
	brett.rotation.y = PI
	bau.wurzel.add_child(brett)
	brett.bauen(bunker, bau.ebene)
	bunker.anker["markenbrett"] = brett
	_leuchtkasten("SCHICHTMARKEN", _wand("s", 7.54, 3.2), Vector3(0, 0, -1), 2.3, WARM, 0.4, 1.0)
	licht.kaefiglampe(_wand("s", 7.54, 2.95) + Vector3(0, 0, -0.5), 1.3, 4.5, false, true, WARM)
	_schein(_wand("s", 7.54, 1.95) + Vector3(0, 0, -1.5), WARM, 1.5, 4.2)


## Bude des Anschlägers in der Südostecke (Front nach Westen): Drinnen brennt noch die Lampe über dem Schichtbuch.
func _bude() -> void:
	var mitte := _ort(-1.55, 0, -1.75)
	var dreh := -90.0
	_req("anschlagbude", mitte, dreh, {}, false)
	# Wände: Westfront bis zur Tür, Nordseite
	_klotz(_bei(mitte, dreh, Vector3(-0.5, 0, 1.5)), Vector3(0.12, 2.5, 2.4))
	_klotz(_bei(mitte, dreh, Vector3(-1.7, 0, 0)), Vector3(3.0, 2.5, 0.12))
	_leuchtkasten("ANSCHLÄGER", _bei(mitte, dreh, Vector3(-0.6, 2.95, 1.9)), Vector3(-1, 0, 0), 1.9, WARM, 0.36)
	var blatt := _notiz("schichtbuch", _bei(mitte, dreh, Vector3(-0.9, 0.89, -1.2)), Vector3.ZERO)
	blatt.rotation.y = 0.3
	_req("monitor", _bei(mitte, dreh, Vector3(0.1, 0.885, -1.25)), dreh, {}, false)
	licht.kaefiglampe(mitte + Vector3(0, 2.3, 0), 1.5, 6.5, false, false, Color(1.0, 0.82, 0.55))
	_schild("SIGNALE\n1 × HALT\n2 × AUF\n3 × HÄNGEN\n4 × LANGSAM", _bei(mitte, dreh, Vector3(-1.1, 1.9, -1.44)), Vector3(-1, 0, 0), 0.0022, Color(0.9, 0.86, 0.7, 0.85), "email")


func _licht() -> void:
	var m := BunkerPlan.SCHACHT
	# Ohne Strom: Lichtsäule aus dem Schacht, Birne im Korb, die Bude, ein Akku-Scheinwerfer, Notlicht
	licht.scheinwerfer(_ort(-4.2, 0, 6.2), m + Vector3(0, 1.5, 0), 7.5)
	for p: Array in [[4.0, 5.6, false, true], [-4.0, 5.6, false, false], [4.0, -3.6, true, false], [-9.4, -4.4, false, false],
			[14.0, 12.6, false, false], [14.0, 1.8, false, false]]:
		licht.haengelampe(_ort(p[0], 6.6, p[1]), p[2], p[3], 7.0, 52.0)
	licht.notlampe(_wand("w", 6.4, 3.3) + Vector3(0.07, 0, 0), Vector3(1, 0, 0))
	licht.notlampe(_wand("o", 9.6, 2.9) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0), true)
	licht.notlampe(_wand("s", 11.6, 3.0) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
	licht.notlampe(_wand("n", 10.2, 3.0) + Vector3(0, 0, 0.07), Vector3(0, 0, 1))
	# Rohre unter der Decke, eines auf halber Höhe an der Südwand (da oben sitzt jemand)
	_rohr(_ort(0, 7.45, 0.5), _ort(-0.001, 7.45, 0.5), 0.14)
	_rohr(_ort(0, 4.5, -0.4), _ort(10.6, 4.5, -0.4), 0.12)
	_wichtel(_ort(4.4, 4.62, -0.4), 180.0)
	# Deckung: zwei Leitwände im Ring um den Korb
	_leitwand(_ort(8.6, 0, 6.2), 0.0)
	_leitwand(_ort(-8.4, 0, 11.6), 8.0)


func _kaufbares_und_leben() -> void:
	bunker.wandkauf("wachpistole", _wand("s", 4.6), Vector3(0, 0, -1))
	_munitionsschrank(_wand("o", 9.4), Vector3(-1, 0, 0))
	# Schichtglocke an der Nordwand: Wer sie trifft, ruft alles herbei
	var glocke := _wand("n", -4.4)
	bau.block(glocke + Vector3(0, 2.96, 0.22), Vector3(0.08, 0.08, 0.44), _dunkel, false, 0.0, false)
	_dingo("glocke", glocke + Vector3(0, 2.42, 0.36))
	_schild("SCHICHTGLOCKE", glocke + Vector3(0, 3.3, 0.03), Vector3(0, 0, 1), 0.0045, SCHRIFT, "email")
	_schild("NICHT LÄUTEN.\nSIE HÖREN ES.", glocke + Vector3(0, 1.75, 0.03), Vector3(0, 0, 1), 0.0034, ROT, "hand")
	for d: Array in [[3.1, -0.5], [3.4, -0.9], [2.8, -1.2]]:
		_dingo("dose", _ort(d[0], 0, d[1]), int(d[0] * 10.0))
