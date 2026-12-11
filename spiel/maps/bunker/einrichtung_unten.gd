class_name EinrichtungUnten
extends Einrichtung
## Die untere Etage („Ebene -3“) im Ring um den Schacht: Schachthalle mit Schleuse, Lager, Labor, Reaktorhalle,
## Generatorraum, Kantine mit Küche und die Gänge dazwischen. Jeder Raum hat ein Mittelstück, das man von der Tür aus
## sieht (Förderturm, Hochregalgasse mit hängendem Container, Tank mit Probe 7, Reaktor im leuchtenden Becken, zwei
## Aggregate mit Schwungrädern, Essensausgabe), dazu Kaufbares, Deckung und alles zum Anfassen und Zerschießen.
## Rüstkammer und Anzugraum stehen in ruestkammer.gd, die Flügel in fluegel.gd.
## Orte über _ort (Meter von der West- bzw. Nordwand, negativ von Ost bzw. Süd).

const KALT := Color(0.82, 0.92, 1.0)
const GIFT := Color(0.3, 1.0, 0.5)
const KERN := Color(0.25, 0.8, 1.0)


func alles() -> void:
	_schachthalle()
	_schleuse()
	_gang("gang_lager", false)
	_lager()
	_gang("gang_labor", true)
	_dampf("gang_labor", "w")
	_labor()
	_gang("gang_reaktor_west", false)
	_gang("gang_reaktor_ost", false)
	_reaktor()
	_gang("gang_generator", true)
	_dampf("gang_generator", "o")
	_generator()
	_gang("gang_kantine", false)
	_kantine()
	_kueche()
	_spukstellen()
	_geraeusche()


# --- Schachthalle: 22,4 × 16,8 m, 8 m hoch. Türen: Norden Rüstkammer, Westen Lager, Osten Kantine, Süden Schleuse ----

func _schachthalle() -> void:
	_in("eingang")
	var m := BunkerPlan.SCHACHT
	var h: float = _raum.hoehe
	bunker.foerderkorb_aufstellen(m)
	_schacht_oben(m)
	# Förderturm: vier Pfeiler um den Schacht, Ringbalken, Streben, Strahler die Pfeiler hinauf
	var a := 3.3
	var warm := Color(1.0, 0.8, 0.55)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var fuss: Vector3 = m + Vector3(sx * a, 0, sz * a)
			_pfeiler(fuss, 0.9, h)
			_strahler(fuss + Vector3(sx * 0.75, 0.5, sz * 0.75), fuss + Vector3(sx * 0.5, h - 0.4, sz * 0.5), 5.0, 38.0, warm)
			bau.block(fuss + Vector3(sx * 0.75, 0.2, sz * 0.75), Vector3(0.3, 0.4, 0.3), _dunkel, false, 45.0, false)
	for s in [-1.0, 1.0]:
		bau.block(m + Vector3(s * a, 5.6, 0), Vector3(0.5, 0.6, 2.0 * a), _stahl, false)
		bau.block(m + Vector3(0, 5.6, s * a), Vector3(2.0 * a, 0.6, 0.5), _stahl, false)
		bau.block(m + Vector3(s * a, 5.6, 0) + Vector3(s * 0.26, 0, 0), Vector3(0.02, 0.36, 2.0 * a - 1.2), Stoffe.warnstreifen(), false, 0.0, false)
	# Warnstreifen am Boden rund um den Schacht, Schienen vom Korb durch die Schleuse
	var s0 := BunkerPlan.SCHACHT_GROESSE / 2.0 + 0.25
	for seite in [-1.0, 1.0]:
		bau.block(m + Vector3(0, 0.012, seite * s0), Vector3(2.0 * s0 + 0.5, 0.02, 0.5), Stoffe.warnstreifen(), false, 0.0, false)
		bau.block(m + Vector3(seite * s0, 0.012, 0), Vector3(0.5, 0.02, 2.0 * s0 - 0.5), Stoffe.warnstreifen(), false, 0.0, false)
	var sued: float = (BunkerPlan.raum("schleuse").rechteck as Rect2).end.y - 0.8
	var nord := m.z + s0 + 0.4
	for x in [-0.55, 0.55]:
		bau.block(Vector3(m.x + x, 0.03, (nord + sued) / 2.0), Vector3(0.08, 0.06, sued - nord), _stahl, false, 0.0, false)
	var schwelle := nord + 0.3
	while schwelle < sued:
		bau.block(Vector3(m.x, 0.015, schwelle), Vector3(1.5, 0.03, 0.18), Stoffe.metall(Color(0.2, 0.16, 0.12), 0.8, 0.2), false, 0.0, false)
		schwelle += 1.3
	# Schrift: der Name groß über dem Tor zur Rüstkammer, die Sohle riesig an der Nordwand
	_schild("SCHACHT 9", _wand("n", _r.size.x / 2.0, 6.5) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.017, Color(0.85, 0.82, 0.72, 0.8))
	_schild("FORSCHUNGSBUNKER · EBENE -3", _wand("n", _r.size.x / 2.0, 5.6) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.005, Color(0.8, 0.78, 0.7, 0.7))
	_schild("-3", _wand("n", 5.6, 4.2) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.034, Color(0.75, 0.6, 0.12, 0.55))
	_schild("SOHLE", _wand("n", 5.6, 6.3) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.006, Color(0.75, 0.6, 0.12, 0.6))
	# Kranbahn im Süden mit einer Kiste am Haken
	var gelb := Stoffe.farbe(Color(0.72, 0.56, 0.1), 0.6)
	for z in [-3.9, -2.5]:
		bau.block(_ort(_r.size.x / 2.0, 6.9, z), Vector3(_r.size.x, 0.34, 0.24), _stahl, false)
	var katze := _ort(5.6, 6.6, -3.2)
	bau.block(katze, Vector3(0.8, 0.45, 1.7), gelb, false)
	for dx in [-0.5, 0.5]:
		_rohr(katze + Vector3(dx, 0, 0), katze + Vector3(dx * 1.2, -2.3, 0), 0.02, _dunkel)
	bau.block(katze + Vector3(0, -2.75, 0), Vector3(1.7, 0.9, 1.1), Stoffe.holz(Color(0.34, 0.25, 0.14), 0.8), false, 6.0)
	bau.block(katze + Vector3(0, -2.75, 0), Vector3(1.74, 0.1, 1.14), _dunkel, false, 6.0, false)
	_schild("9", katze + Vector3(0, -2.75, -0.57), Vector3(0, 0, -1), 0.006, Color(0.9, 0.85, 0.6, 0.7))
	# Anmeldung: Glaskabine in der Südostecke, drinnen brennt noch die Lampe über dem Schichtbuch
	_anmeldung()
	# Markenbrett an der Westwand: Wer einfährt, hängt seine Marke um. Ausgefahren ist keiner mehr.
	var brett := _wand("w", 2.7, 1.75)
	bau.block(brett + Vector3(0.03, 0, 0), Vector3(0.05, 1.3, 2.3), Stoffe.farbe(Color(0.16, 0.2, 0.17), 0.85), false, 0.0, false)
	var messing := Stoffe.metall(Color(0.7, 0.55, 0.25), 0.4, 0.9)
	for reihe in 5:
		for i in 9:
			if _zufall.randf() < 0.68:
				bau.block(brett + Vector3(0.07, 0.42 - reihe * 0.22, -0.92 + i * 0.23), Vector3(0.012, 0.07, 0.07), messing, false, 0.0, false)
	_schild("MARKENKONTROLLE", brett + Vector3(0.03, 0.9, 0), Vector3(1, 0, 0), 0.0045, Color(0.85, 0.82, 0.72, 0.8))
	_schild("EINGEFAHREN: 212 · AUSGEFAHREN: 0", brett + Vector3(0.03, -0.85, 0), Vector3(1, 0, 0), 0.0028, Color(0.8, 0.14, 0.1, 0.85))
	# Licht. Ohne Strom: Lichtsäule aus dem Schacht, Birne im Korb, die Kabine, ein Akku-Scheinwerfer, Notlicht.
	licht.scheinwerfer(_ort(17.6, 0, 1.5), m + Vector3(0, 1.5, 0), 7.5)
	for p: Array in [[4.4, 3.6, false, true], [-4.4, 3.6, false, false], [4.4, -3.4, true, false], [-6.6, -6.4, false, false]]:
		licht.haengelampe(_ort(p[0], 6.3, p[1]), p[2], p[3], 7.0, 50.0)
	licht.notlampe(_wand("w", 3.0, 3.3) + Vector3(0.07, 0, 0), Vector3(1, 0, 0))
	licht.notlampe(_wand("o", 10.9, 2.9) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0), true)
	licht.notlampe(_wand("s", 5.6, 3.0) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
	# Deckung im Ring um den Korb, Kisten und Spinde in den Ecken
	_leitwand(_ort(6.4, 0, 4.4), 0.0)
	_leitwand(_ort(-6.4, 0, 12.2), 8.0)
	_kabeltrommel(_ort(-5.4, 0, 3.4), 0.0)
	for z in [-1.4, -0.6]:
		bau.modell(STATION + "container-tall.glb", _ort(0.55, 0, z), 90.0, 1.9)
	bau.modell(PROPS + "blood_2.gltf", m + Vector3(-3.4, 0.0, 4.4), 30.0, 1.0, false)
	# Rohre: dick unter der Decke, eines auf halber Höhe an der Westwand (da oben sitzt jemand)
	_rohr(_ort(0, 7.3, 0.45), _ort(-0.001, 7.3, 0.45), 0.16)
	_rohr(_ort(0, 7.45, 0.9), _ort(-0.001, 7.45, 0.9), 0.08)
	_rohr(_ort(-0.45, 7.2, 0), _ort(-0.45, 7.2, -0.001), 0.12)
	_rohr(_ort(0.4, 4.5, 0), _ort(0.4, 4.5, -0.001), 0.12)
	_wichtel(_ort(0.4, 4.62, 10.2), 90.0)
	# Kaufbares: Wachpistole an der Südwand, Pistolenmunition an der Ostwand
	bunker.wandkauf("wachpistole", _wand("s", 4.6), Vector3(0, 0, -1))
	_munitionsschrank(_wand("o", 11.2), Vector3(-1, 0, 0))
	# Schichtglocke an der Nordwand: Wer sie trifft, ruft alles herbei
	var glocke := _wand("n", -4.4)
	bau.block(glocke + Vector3(0, 2.96, 0.22), Vector3(0.08, 0.08, 0.44), _dunkel, false, 0.0, false)
	_dingo("glocke", glocke + Vector3(0, 2.42, 0.36))
	_schild("SCHICHTGLOCKE", glocke + Vector3(0, 3.3, 0.03), Vector3(0, 0, 1), 0.0045, Color(0.85, 0.82, 0.72, 0.8))
	_schild("NICHT LÄUTEN.\nSIE HÖREN ES.", glocke + Vector3(0, 1.75, 0.03), Vector3(0, 0, 1), 0.0034, Color(0.8, 0.14, 0.1, 0.9))
	for d: Array in [[3.1, -0.5], [3.4, -0.9], [2.8, -1.2]]:
		_dingo("dose", _ort(d[0], 0, d[1]), int(d[0] * 10.0))
	_schild("SIE HÖREN DICH RENNEN", _wand("w", 14.2, 1.6) + Vector3(0.03, 0, 0), Vector3(1, 0, 0), 0.0046, Color(0.8, 0.14, 0.1, 0.85))


## Glaskabine der Anmeldung in der Südostecke: Brüstung, Glas, Dach, Pult mit Schichtbuch, Schlüsselbrett.
func _anmeldung() -> void:
	var w := 3.4
	var t := 3.2
	var glas := Stoffe.glas(Color(0.7, 0.85, 0.9, 0.2))
	var gruen := Stoffe.metall(Color(0.2, 0.27, 0.23), 0.6, 0.5)
	# Westseite ganz, Nordseite mit Türlücke am Ostende
	bau.block(_ort(-w, 0.5, -t / 2.0), Vector3(0.14, 1.0, t), gruen)
	bau.block(_ort(-w, 1.75, -t / 2.0), Vector3(0.04, 1.5, t), glas, true, 0.0, false)
	bau.block(_ort(-w + 1.05, 0.5, -t), Vector3(2.1, 1.0, 0.14), gruen)
	bau.block(_ort(-w + 1.05, 1.75, -t), Vector3(2.1, 1.5, 0.04), glas, true, 0.0, false)
	for p: Array in [[-w, -t], [-w, -0.1], [-w + 2.1, -t], [-0.1, -t]]:
		bau.block(_ort(p[0], 1.3, p[1]), Vector3(0.14, 2.6, 0.14), _dunkel, false)
	bau.block(_ort(-w / 2.0, 2.66, -t / 2.0), Vector3(w + 0.3, 0.12, t + 0.3), gruen, false)
	_leuchtkasten("ANMELDUNG", _ort(-w / 2.0 - 0.4, 3.02, -t - 0.1), Vector3(0, 0, -1), 2.0, Color(1.0, 0.8, 0.5), 0.4)
	# Pult an der Westscheibe, Rechner, Stuhl, Schlüsselbrett an der Ostwand
	var pult := _ort(-w + 0.55, 0, -t / 2.0 + 0.2)
	bau.block(pult + Vector3(0, 0.4, 0), Vector3(0.8, 0.8, 2.0), Stoffe.holz(Color(0.3, 0.22, 0.13), 0.7))
	bau.block(pult + Vector3(0, 0.82, 0), Vector3(0.86, 0.04, 2.06), Stoffe.holz(Color(0.22, 0.16, 0.1), 0.6), false, 0.0, false)
	bau.modell(STATION + "computer-screen.glb", pult + Vector3(-0.1, 0.84, -0.6), 90.0, 1.3, false)
	bau.modell(STATION + "chair.glb", pult + Vector3(1.0, 0, 0.2), -80.0, 1.7, false)
	var blatt := _notiz("schichtbuch", pult + Vector3(0.05, 0.85, 0.35), Vector3.ZERO)
	blatt.rotation.y = 0.2
	var bord := _wand("o", -1.3, 1.6)
	bau.block(bord + Vector3(-0.03, 0, 0), Vector3(0.04, 0.7, 1.1), Stoffe.holz(Color(0.3, 0.22, 0.13), 0.8), false, 0.0, false)
	for i in 10:
		bau.block(bord + Vector3(-0.06, 0.2 - (i / 5) * 0.3, -0.4 + (i % 5) * 0.2), Vector3(0.01, 0.09, 0.03), _blech, false, 0.0, false)
	_schild("BESUCHER MELDEN SICH AN.\nALLE ANDEREN AUCH.", _ort(-w - 0.08, 0.62, -t / 2.0), Vector3(-1, 0, 0), 0.0026, Color(0.9, 0.86, 0.7, 0.8))
	licht.kaefiglampe(_ort(-w / 2.0, 2.45, -t / 2.0), 1.5, 6.5, false, false, Color(1.0, 0.82, 0.55))


# --- Schleuse: 8,4 × 6,3 m. Das Tor nach draußen ist verriegelt ----------------------------------------------------

func _schleuse() -> void:
	_in("schleuse")
	var b := _r.size.x
	var tor := Stoffe.metall(Color(0.3, 0.31, 0.3), 0.5, 0.85)
	bau.block(_ort(b / 2.0, 1.55, -0.16), Vector3(b - 1.9, 3.1, 0.28), tor)
	for x in [0.85, b - 0.85]:
		bau.block(_ort(x, 1.6, -0.2), Vector3(0.3, 3.2, 0.4), Stoffe.warnstreifen(), false)
	for y in [0.8, 1.7, 2.6]:
		bau.block(_ort(b / 2.0, y, -0.34), Vector3(b - 2.2, 0.14, 0.1), Stoffe.metall(Color(0.18, 0.18, 0.18), 0.6), false)
	bau.zylinder(_ort(b / 2.0, 1.6, -0.36), 0.5, 0.12, Stoffe.metall(Color(0.22, 0.2, 0.17), 0.55), Vector3.BACK)
	_leuchtkasten("SCHLEUSE VERRIEGELT", _ort(b / 2.0, 3.3, -0.4), Vector3(0, 0, -1), 3.0, Color(1.0, 0.25, 0.15), 0.34, 1.4)
	_schild("DEKONTAMINATION", _wand("w", 3.1, 2.6) + Vector3(0.03, 0, 0), Vector3(1, 0, 0), 0.005, Color(0.85, 0.85, 0.75, 0.75))
	# Duschbogen der Dekontamination mit Düsen
	var rohr := Stoffe.metall(Color(0.55, 0.55, 0.5), 0.4, 0.8)
	for x in [0.4, b - 0.4]:
		bau.block(_ort(x, 1.5, 2.2), Vector3(0.12, 3.0, 0.12), rohr)
	_rohr(_ort(0.4, 3.0, 2.2), _ort(b - 0.4, 3.0, 2.2), 0.06, rohr)
	for i in 5:
		bau.block(_ort(1.4 + i * (b - 2.8) / 4.0, 2.88, 2.2), Vector3(0.1, 0.14, 0.1), _stahl, false, 0.0, false)
	# Lore auf den Schienen als Deckung, Spinde an der Ostwand
	_lore(_ort(b / 2.0, 0, 4.0))
	for z in [4.0, 5.05]:
		bau.modell(STATION + "container-tall.glb", _ort(-0.75, 0, z), -90.0, 1.9)
	licht.notlampe(_wand("w", 5.0, 2.3) + Vector3(0.07, 0, 0), Vector3(1, 0, 0), true, 1.2)
	licht.rundumlicht(_ort(b / 2.0, 3.35, -0.8), 6.0)
	licht.neonroehre(_ort(b / 2.0, 3.35, 1.4), true, false, true)


# --- Lager: 25,2 × 22,4 m, 7 m hoch. Hochregale links und rechts der Hauptgasse, darüber hängt ein Container ---------
# Türen: Osten Schachthalle (10,5–14,7 m ab Nord), Norden Labor (8,4–12,6 ab West), Westen Krankenstation (1,4–5,6),
# Süden Unterkünfte (18,2–22,4).

func _lager() -> void:
	_in("lager")
	var h: float = _raum.hoehe
	# Hochregale: Reihe Nord (mit Lücke vor dem Gang zum Labor), Block im Nordosten, Reihe Süd
	_hochregal(_ort(2.4, 0, 9.0), _ort(7.8, 0, 9.0))
	_hochregal(_ort(13.3, 0, 9.0), _ort(18.7, 0, 9.0))
	_hochregal(_ort(14.2, 0, 4.4), _ort(18.7, 0, 4.4))
	_hochregal(_ort(2.4, 0, 16.2), _ort(7.8, 0, 16.2))
	_hochregal(_ort(9.6, 0, 16.2), _ort(15.0, 0, 16.2))
	_wichtel(_ort(15.6, 5.07, 8.7), 180.0)
	for i in 2:
		_gassenschild(["1", "2"][i], _ort(10.6, 0, [9.0, 16.2][i]) + Vector3(0, 0, [0.9, -0.9][i]), Vector3(0, 0, [1.0, -1.0][i]))
	for z in [10.0, 15.2]:
		_bodenlinie(_ort(1.6, 0, z), _ort(24.0, 0, z))
	# Brückenkran über der Hauptgasse: Der rote Container hängt seit dem letzten Tag in den Ketten
	var gelb := Stoffe.farbe(Color(0.72, 0.56, 0.1), 0.6)
	for z in [11.7, 13.5]:
		bau.block(_ort(_r.size.x / 2.0, h - 0.6, z), Vector3(_r.size.x, 0.4, 0.26), _stahl, false)
	var katze := _ort(10.5, h - 0.95, 12.6)
	bau.block(katze, Vector3(2.4, 0.5, 2.2), gelb, false)
	var last := bau.modell(PROPS + "container_red.gltf", katze + Vector3(0, -3.6, 0), 90.0, 0.75, false)
	if last:
		var box := Bau.umriss(last)
		var oben: float = last.position.y + (box.position.y + box.size.y) * 0.75
		for dx in [-1.0, 1.0]:
			for dz in [-0.8, 0.8]:
				_rohr(Vector3(katze.x + dx, oben, katze.z + dz), katze + Vector3(dx * 0.6, 0, dz * 0.6), 0.025, _dunkel)
	_strahler(katze + Vector3(0, -0.3, 0), _ort(10.5, 0, 12.6), 5.0, 50.0, Color(1.0, 0.75, 0.4))
	_schild("NICHT UNTER SCHWEBENDER LAST", _ort(10.5, 0.02, 12.6), Vector3(0, 1, 0), 0.0055, Color(0.75, 0.6, 0.12, 0.8)).rotation = Vector3(-PI / 2.0, PI / 2.0, 0)
	# Ladezone im Südosten: Gabelstapler (die Hupe geht noch), Paletten, Fässer
	_gabelstapler(_ort(-2.2, 0, 17.6), 0.0)
	var hupe := Kaufpunkt.new()
	hupe.einrichten("Hupen", 0, null, 2.2)
	bunker.add_child(hupe)
	hupe.global_position = _ort(-2.2, 1.2, 17.6)
	hupe.benutzt.connect(bunker.krach.bind(hupe.global_position, "hupe", 24.0))
	_bodenlinie(_ort(-4.2, 0, 15.8), _ort(-0.4, 0, 15.8))
	_bodenlinie(_ort(-4.2, 0, 15.8), _ort(-4.2, 0, 19.6))
	# Nordbereich: Rolltor der Rampe an der Westwand, Container, Kram
	_rolltor(_wand("w", 9.4), Vector3(1, 0, 0))
	_schild("RAMPE WEST · AUSSER BETRIEB", _wand("w", 9.4, 3.8) + Vector3(0.03, 0, 0), Vector3(1, 0, 0), 0.0042, Color(0.9, 0.86, 0.7, 0.7))
	bau.modell(PROPS + "wheels_stack.gltf", _ort(0.9, 0, -0.9), 0.0, 1.6)
	bau.modell(PROPS + "pallet_broken.gltf", _ort(11.0, 0, 20.4), 25.0, 1.3, false)
	bau.modell(PROPS + "blood_3.gltf", _ort(16.4, 0.0, 12.2), 80.0, 1.0, false)
	_schild("LAGER B-2", _wand("w", 17.5, 5.2) + Vector3(0.03, 0, 0), Vector3(1, 0, 0), 0.014, Color(0.85, 0.82, 0.72, 0.75))
	# Licht: Hängelampen hoch über den Gassen, Akku-Scheinwerfer in die Hauptgasse
	for p: Array in [[4.6, 12.6, true, false], [18.4, 12.6, false, true], [7.2, 5.2, false, false], [21.6, 6.6, false, false],
			[8.6, 19.6, false, true], [20.6, 19.4, false, false]]:
		licht.haengelampe(_ort(p[0], h - 1.2, p[1]), p[2], p[3], 8.0)
	licht.scheinwerfer(_ort(-1.2, 0, 10.0), _ort(8.0, 1.2, 12.6), 7.0, false)
	licht.notlampe(_wand("w", 19.0, 3.0) + Vector3(0.07, 0, 0), Vector3(1, 0, 0))
	licht.notlampe(_wand("o", 4.0, 3.0) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0))
	licht.notlampe(_wand("n", 23.0, 3.0) + Vector3(0, 0, 0.07), Vector3(0, 0, 1), true)
	licht.notlampe(_wand("s", 12.0, 3.0) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
	_rohr(_ort(0, h - 0.5, 0.5), _ort(-0.001, h - 0.5, 0.5), 0.18)
	_rohr(_ort(0.5, h - 0.6, 0), _ort(0.5, h - 0.6, -0.001), 0.14)
	# Kaufbares: Pumpgun an der Nordwand, Handgranaten an der Ostwand
	bunker.wandkauf("pumpgun", _wand("n", 5.0), Vector3(0, 0, 1))
	_granatkiste(_wand("o", 2.8), Vector3(-1, 0, 0), "hand")
	# Leben: Lichtschalter, Propan, Lieferschein, Leergut, die Kiste mit den „lebenden Proben“
	_schalter(_wand("o", 9.9, 1.35), Vector3(-1, 0, 0), BunkerPlan.LAGER)
	_schild("LICHT AUS = LEBEN", _wand("o", 9.0, 1.9) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.004, Color(0.8, 0.14, 0.1, 0.85))
	_dingo("gas", _ort(0.6, 0, 6.4))
	_dingo("gas", _ort(0.6, 0, 7.05))
	_dingo("gas", _ort(-0.7, 0, 20.0))
	_schild("PROPAN · FEUER UND FUNKEN VERBOTEN", _wand("w", 6.7, 1.9) + Vector3(0.03, 0, 0), Vector3(1, 0, 0), 0.003, Color(0.95, 0.85, 0.3, 0.85))
	_notiz("gas", _wand("n", 6.6, 1.5), Vector3(0, 0, 1))
	var kiste := _ort(8.6, 0, -0.45)
	_holzkiste(kiste, Vector3(1.0, 0.6, 0.6), 4.0)
	for i in 3:
		_dingo("flasche", kiste + Vector3(-0.35 + i * 0.2, 0.6, -0.05 + 0.06 * (i % 2)), i)
	_dingo("dose", kiste + Vector3(0.3, 0.6, -0.15), 3)
	_dingo("dose", kiste + Vector3(0.4, 0.6, 0.05), 0)
	var rappel := _ort(-3.6, 0, 8.6)
	_schreck("kiste", rappel, 12.0)
	_schild("LEBENDE PROBEN", rappel + Vector3(0, 0.42, 0) + Basis(Vector3.UP, deg_to_rad(12.0)) * Vector3(0, 0, 0.312), Basis(Vector3.UP, deg_to_rad(12.0)) * Vector3(0, 0, 1),
		0.0026, Color(0.9, 0.85, 0.6, 0.85))


## Hochregal von a nach b (Bodenpunkte, längs x oder z): 5,2 m hoch, vier Böden voller Kisten und Fässer.
func _hochregal(a: Vector3, b: Vector3) -> void:
	var blau := Stoffe.metall(Color(0.12, 0.2, 0.36), 0.55, 0.6)
	var orange := Stoffe.metall(Color(0.65, 0.32, 0.08), 0.55, 0.6)
	var boden := Stoffe.metall(Color(0.3, 0.3, 0.29), 0.6, 0.6)
	var laenge := a.distance_to(b)
	var gier := atan2(b.x - a.x, b.z - a.z)
	var basis := Basis(Vector3.UP, gier)
	var dreh := rad_to_deg(gier)
	var mitte := (a + b) / 2.0
	var felder := maxi(1, int(round(laenge / 2.7)))
	for i in felder + 1:
		var z := -laenge / 2.0 + i * laenge / felder
		for x in [-0.5, 0.5]:
			bau.block(mitte + basis * Vector3(x, 2.6, z), Vector3(0.1, 5.2, 0.1), blau, false, dreh)
		bau.block(mitte + basis * Vector3(0, 5.1, z), Vector3(1.0, 0.08, 0.08), blau, false, dreh, false)
	var kisten := ["box-large.glb", "box-long.glb", "box-small.glb", "box-wide.glb"]
	for y in [0.15, 1.6, 3.05, 4.5]:
		bau.block(mitte + basis * Vector3(0, y, 0), Vector3(1.1, 0.06, laenge), boden, false, dreh)
		for x in [-0.52, 0.52]:
			bau.block(mitte + basis * Vector3(x, y - 0.07, 0), Vector3(0.06, 0.12, laenge), orange, false, dreh, false)
		var z := -laenge / 2.0 + 0.5
		while z < laenge / 2.0 - 0.4:
			var wurf := _zufall.randf()
			var ort := mitte + basis * Vector3(_zufall.randf_range(-0.1, 0.1), y + 0.03, z)
			if wurf < 0.16:
				bau.modell(PROPS + "barrel.gltf", ort, _zufall.randf_range(0, 90), 0.95, false)
			elif wurf < 0.8:
				bau.modell(FABRIK + kisten[_zufall.randi() % kisten.size()], ort, dreh + 90.0 + _zufall.randf_range(-8, 8), _zufall.randf_range(0.85, 1.15), false)
			z += _zufall.randf_range(0.75, 1.0)
	bau.kollision(Transform3D(basis, mitte + Vector3(0, 2.6, 0)), Vector3(1.15, 5.2, laenge))


# --- Labor: 25,2 × 25,2 m, 4,8 m hoch. In der Mitte der Tank mit Probe 7 ----------------------------------------------
# Türen: Süden Lager (11,2–15,4 m ab West), Osten Reaktor (0–4,2 ab Nord), Westen Isolierstation (9,1–13,3).
# In der Nordwand bei 19,6–23,8 m sitzt die Geheimtür (geheimkammer.gd): Die Wand dort bleibt frei.

func _labor() -> void:
	_in("labor")
	var h: float = _raum.hoehe
	_grosstank(_mitte())
	# Tankreihe an der Westwand hinter Glas
	var farben := [Color(0.25, 1.0, 0.45), Color(0.2, 0.85, 1.0), Color(0.6, 1.0, 0.2)]
	for i in 3:
		_tank(_ort(1.5, 0, 2.2 + i * 2.5), farben[i])
	for i in 4:
		bau.block(_ort(3.2, 1.45, 0.9 + i * 2.3), Vector3(0.1, 2.9, 0.1), _stahl, true)
		if i < 3:
			bau.block(_ort(3.2, 1.4, 2.05 + i * 2.3), Vector3(0.04, 2.8, 2.2), Stoffe.glas(), true, 0.0, false)
	bau.block(_ort(3.2, 2.9, 4.35), Vector3(0.12, 0.1, 7.0), _stahl, false)
	# Arbeitsplätze: Labortische, Abzug, Probenregale, Scanner, Roboterarm
	_labortisch(_ort(6.4, 0, 17.6), 0.0)
	_labortisch(_ort(6.4, 0, 21.2), 0.0)
	_labortisch(_ort(21.2, 0, 9.0), 90.0)
	_abzug(_wand("s", 5.0), Vector3(0, 0, -1))
	_probenregal(_wand("s", 8.4), Vector3(0, 0, -1))
	_probenregal(_wand("o", 9.4), Vector3(-1, 0, 0))
	bau.modell(FABRIK + "scanner-high.glb", _ort(-1.6, 0, 6.6), -90.0, 1.7)
	bau.modell(FABRIK + "robot-arm-a.glb", _ort(8.4, 0, 7.6), 30.0, 0.9)
	# Seziertisch im Südosten unter der Lampe
	var tisch := _ort(-4.6, 0, -4.4)
	var stahl := Stoffe.metall(Color(0.62, 0.64, 0.64), 0.35, 0.85)
	bau.zylinder(tisch + Vector3(0, 0.45, 0), 0.16, 0.9, stahl, Vector3.UP, false, 12)
	bau.block(tisch + Vector3(0, 0.95, 0), Vector3(0.85, 0.1, 2.2), stahl, false)
	bau.kollision(Transform3D(Basis.IDENTITY, tisch + Vector3(0, 0.5, 0)), Vector3(0.9, 1.0, 2.2))
	_blockmann(tisch + Vector3(0, 1.14, 0.95), 0.0, Color(0.36, 0.42, 0.34), true)
	for i in 3:
		bau.block(tisch + Vector3(-0.3 + i * 0.3, 1.2, 0.1 - i * 0.5), Vector3(0.5, 0.04, 0.06), Stoffe.farbe(Color(0.3, 0.26, 0.2), 0.8), false, 0.0, false)
	_fleck(tisch + Vector3(0.6, 0, 0.4), Vector2(1.8, 1.2), 30.0, Color(0.22, 0.03, 0.02))
	licht.haengelampe(tisch + Vector3(0, 3.4, 0), true, false, 6.0, 40.0)
	_schild("OBDUKTION · PROBE 12", _wand("o", -4.4, 2.6) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.0045, Color(0.85, 0.88, 0.9, 0.8))
	# Schrift an der Nordwand
	bau.modell(FABRIK + "screen-panel-wide.glb", _wand("n", 4.6, 1.3) + Vector3(0, 0, 0.25), 0.0, 1.0, false)
	_schild("LABOR 3 · BIOCHEMIE", _wand("n", 12.6, 3.9) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.009, Color(0.85, 0.88, 0.9, 0.8))
	_schild("ZUTRITT NUR MIT SCHUTZANZUG", _wand("n", 12.6, 3.4) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.004, Color(0.95, 0.4, 0.2, 0.85))
	bau.modell(PROPS + "blood_1.gltf", _ort(15.4, 0.0, 19.6), 10.0, 0.7, false)
	# Licht: kaltes Neon im Raster (die Mitte gehört dem Tank), eine Röhre flackert
	for x in [4.6, 12.6, 20.6]:
		for z in [4.6, 12.6, 20.6]:
			if x == 12.6 and z == 12.6:
				continue
			licht.neonroehre(_ort(x, h - 0.25, z), false, x == 12.6 and z == 20.6, x == 20.6 and z == 4.6, true, KALT, 2.4, 10.5)
	licht.notlampe(_wand("w", 15.0, 2.8) + Vector3(0.07, 0, 0), Vector3(1, 0, 0))
	licht.notlampe(_wand("o", 16.0, 2.8) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0), true)
	licht.notlampe(_wand("n", 16.0, 2.8) + Vector3(0, 0, 0.07), Vector3(0, 0, 1))
	_rohr(_ort(0, h - 0.4, 0.4), _ort(-0.001, h - 0.4, 0.4), 0.1)
	# Kaufbares: Doppelflinte an der Südwand
	bunker.wandkauf("doppelflinte", _wand("s", 18.6), Vector3(0, 0, -1))
	# Leben: Schalter, Schirm, Laborglas, Laborbuch, ein Wichtel in der Ecke
	_schalter(_wand("s", 16.3, 1.35), Vector3(0, 0, -1), BunkerPlan.LABOR)
	_schirm(_wand("n", 12.6, 2.0), Vector3(0, 0, 1), 1.6, "laden")
	for tz in [17.6, 21.2]:
		var nr := 0
		for dx in [-1.2, 0.1, 1.3]:
			_dingo("glas" if nr != 1 else "flasche", _ort(6.4 + dx, 0.915, tz + 0.3), 2)
			nr += 1
	var blatt := _notiz("labor", _ort(7.2, 0.915, 20.95), Vector3.ZERO)
	blatt.rotation.y = 0.3
	_wichtel(_ort(0.45, 0, -0.45), 45.0)


## Der große Tank: Glas vom Sockel bis zur Decke, darin schwebt Probe 7. Vier Pulte mit Schläuchen drum herum.
## Das Grün glimmt auch ohne Strom ein wenig: Man sieht die Gestalt schon von der Tür.
func _grosstank(m: Vector3) -> void:
	var h: float = _raum.hoehe
	var glut: StandardMaterial3D = Stoffe.leucht(GIFT, 2.4)
	bau.zylinder(m + Vector3(0, 0.3, 0), 2.2, 0.6, _dunkel, Vector3.UP, false, 24)
	bau.zylinder(m + Vector3(0, 0.62, 0), 1.6, 0.04, glut, Vector3.UP, false, 24)
	var glas := bau.zylinder(m + Vector3(0, (h + 0.6) / 2.0 - 0.2, 0), 1.75, h - 1.0, Stoffe.glas(Color(0.35, 0.95, 0.6, 0.16)), Vector3.UP, false, 24)
	glas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bau.zylinder(m + Vector3(0, h - 0.3, 0), 2.2, 0.6, _dunkel, Vector3.UP, false, 24)
	bau.zylinder(m + Vector3(0, h - 0.62, 0), 1.6, 0.04, glut, Vector3.UP, false, 24)
	for w in [30.0, 150.0, 270.0]:
		var o := Basis(Vector3.UP, deg_to_rad(w)) * Vector3(1.8, 0, 0)
		bau.block(m + o + Vector3(0, h / 2.0, 0), Vector3(0.1, h - 1.2, 0.1), _stahl, false, -w)
	for w in [0.0, 45.0]:
		bau.kollision(Transform3D(Basis(Vector3.UP, deg_to_rad(w)), m + Vector3(0, h / 2.0, 0)), Vector3(3.7, h, 3.7))
	# Probe 7: schwebt, den Kopf gesenkt, ein Arm an der Scheibe; Schläuche vom Deckel
	_spuk("blick", m + Vector3(0, 1.25, 0), 180.0)
	for dx in [-0.25, 0.3]:
		_rohr(m + Vector3(dx, h - 0.7, 0.1), m + Vector3(dx * 0.4, 3.0, -0.1), 0.03, _dunkel)
	_glimmen(m + Vector3(0, 2.4, 0), GIFT, 3.2, 11.0, glut, 0.28)
	_schild("PROBE 7", m + Vector3(0, h - 0.3, 2.22), Vector3(0, 0, 1), 0.007, Color(0.6, 1.0, 0.7, 0.9))
	_schild("PROBE 7", m + Vector3(0, h - 0.3, -2.22), Vector3(0, 0, -1), 0.007, Color(0.6, 1.0, 0.7, 0.9))
	# Warnrahmen am Boden, vier Pulte in den Diagonalen, Schläuche zum Sockel
	for s in [-1.0, 1.0]:
		bau.block(m + Vector3(s * 3.3, 0.012, 0), Vector3(0.2, 0.02, 6.8), Stoffe.warnstreifen(), false, 0.0, false)
		bau.block(m + Vector3(0, 0.012, s * 3.3), Vector3(6.8, 0.02, 0.2), Stoffe.warnstreifen(), false, 0.0, false)
	var pult := Stoffe.metall(Color(0.24, 0.28, 0.27), 0.5, 0.7)
	for w in [45.0, 135.0, 225.0, 315.0]:
		var basis := Basis(Vector3.UP, deg_to_rad(w))
		var ort := m + basis * Vector3(0, 0, 3.9)
		bau.block(ort + Vector3(0, 0.5, 0), Vector3(1.3, 1.0, 0.6), pult, true, w)
		bau.block(ort + basis * Vector3(0, 1.12, 0.12), Vector3(1.2, 0.3, 0.06), _dunkel, false, w, false)
		bau.block(ort + basis * Vector3(0, 1.12, 0.085), Vector3(1.0, 0.2, 0.01), Stoffe.leucht(GIFT if w != 225.0 else Color(1.0, 0.3, 0.15), 1.1), false, w, false)
		_rohr(ort + basis * Vector3(0.3, 0.07, -0.3), m + basis * Vector3(0.3, 0.07, 2.2), 0.06, Stoffe.farbe(Color(0.07, 0.07, 0.08), 0.9))
		_rohr(ort + basis * Vector3(-0.3, 0.07, -0.3), m + basis * Vector3(-0.3, 0.07, 2.2), 0.045, Stoffe.farbe(Color(0.3, 0.08, 0.06), 0.9))


# --- Reaktorhalle: 33,6 × 29,4 m, 11 m hoch. Der Kern steht im leuchtenden Becken -------------------------------------
# Türen in der Südwest- und Südostecke (Labor, Generatorraum). In der Westwand bei 8,4–19,6 m der Ausguck der Kammer K.

func _reaktor() -> void:
	_in("reaktor")
	var h: float = _raum.hoehe
	var mitte := _mitte()
	var dunkel := Stoffe.metall(Color(0.16, 0.17, 0.18), 0.45, 0.9)
	var beton := Stoffe.beton(Color(0.3, 0.3, 0.3), 0.8, 0.3)
	# Becken: sechseckiger Rand, darin das Wasser, das blau aus sich heraus leuchtet
	var wasser: StandardMaterial3D = Stoffe.fluessigkeit(KERN, 3.4)
	for i in 3:
		var basis := Basis(Vector3.UP, deg_to_rad(i * 60.0))
		bau.kollision(Transform3D(basis, mitte + Vector3(0, 0.55, 0)), Vector3(10.6, 1.1, 6.12))
		var flaeche := bau.block(mitte + Vector3(0, 0.74 + i * 0.002, 0), Vector3(10.2, 0.03, 5.89), wasser, false, i * 60.0, false)
		flaeche.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in [-1.0, 1.0]:
			bau.block(mitte + basis * Vector3(s * 5.2, 0.5, 0), Vector3(0.4, 1.0, 6.24), beton, false, i * 60.0)
			bau.block(mitte + basis * Vector3(s * 5.2, 1.02, 0), Vector3(0.5, 0.05, 6.3), Stoffe.warnstreifen(), false, i * 60.0, false)
			bau.block(mitte + basis * Vector3(s * 5.25, 1.55, 0), Vector3(0.06, 0.06, 6.2), Stoffe.farbe(Color(0.72, 0.58, 0.12), 0.5), false, i * 60.0, false)
			for z in [-3.0, 0.0, 3.0]:
				bau.block(mitte + basis * Vector3(s * 5.25, 1.3, z), Vector3(0.05, 0.56, 0.05), Stoffe.farbe(Color(0.72, 0.58, 0.12), 0.5), false, i * 60.0, false)
	# Kern: dunkler Zylinder mit leuchtenden Ringen, Haube, Kühlrohre zu den Wänden
	bau.zylinder(mitte + Vector3(0, 5.0, 0), 2.3, 9.0, dunkel, Vector3.UP, false, 32)
	var kern: StandardMaterial3D = Stoffe.leucht(KERN, 6.0)
	for y in [1.5, 3.2, 4.9, 6.6, 8.3]:
		var ring := bau.zylinder(mitte + Vector3(0, y, 0), 2.36, 0.22, kern, Vector3.UP, false, 32)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 12:
		var o := Basis(Vector3.UP, TAU * i / 12.0) * Vector3(2.9, 0, 0)
		bau.zylinder(mitte + o + Vector3(0, 0.95, 0), 0.14, 1.9, _stahl, Vector3.UP, false, 8)
	bau.zylinder(mitte + Vector3(0, 9.7, 0), 2.9, 0.6, _stahl, Vector3.UP, false, 32)
	for w in [30.0, 150.0, 210.0, 330.0]:
		var o := Basis(Vector3.UP, deg_to_rad(w)) * Vector3(2.2, 0, 0)
		_rohr(mitte + o + Vector3(0, 9.6, 0), mitte + o * 7.4 + Vector3(0, h - 0.6, 0), 0.34)
	_glimmen(mitte + Vector3(0, 4.6, 0), KERN, 7.0, 26.0, kern, 0.12)
	for s in [-1.0, 1.0]:
		_glimmen(mitte + Vector3(s * 4.0, 1.6, s * 2.0), KERN, 4.0, 13.0, wasser, 0.2)
	var summen := AudioStreamPlayer3D.new()
	summen.position = mitte + Vector3(0, 3.0, 0)
	summen.stream = Klang.schleife(KLANG + "forceField_000.ogg")
	summen.volume_db = -10.0
	summen.unit_size = 6.0
	summen.max_distance = 36.0
	summen.bus = &"Raum"
	bunker.add_child(summen)
	licht.strom_ist_an.connect(func(): summen.play())
	# Leitpult im Süden mit Blick auf den Kern
	var pult := _ort(_r.size.x / 2.0, 0, -4.6)
	var blech := Stoffe.metall(Color(0.26, 0.29, 0.28), 0.5, 0.7)
	bau.block(pult + Vector3(0, 0.5, 0), Vector3(4.4, 1.0, 0.8), blech)
	bau.block(pult + Vector3(0, 1.04, -0.08), Vector3(4.4, 0.06, 0.6), _dunkel, false, 0.0, false)
	bau.block(pult + Vector3(0, 1.7, 0.36), Vector3(4.4, 1.3, 0.08), blech, false)
	for i in 9:
		bau.block(pult + Vector3(-1.8 + i * 0.45, 1.09, -0.1), Vector3(0.16, 0.03, 0.16), Stoffe.leucht([Color(1.0, 0.3, 0.15), KERN, Color(0.95, 0.75, 0.15)][i % 3], 1.3), false, 0.0, false)
	_schirm(pult + Vector3(-1.2, 1.75, 0.32), Vector3(0, 0, -1), 1.5, "ekg")
	_schirm(pult + Vector3(1.2, 1.75, 0.32), Vector3(0, 0, -1), 1.5, "zahlen")
	_schild("REAKTORLEITSTAND", pult + Vector3(0, 2.2, 0.41), Vector3(0, 0, 1), 0.005, Color(0.85, 0.85, 0.8, 0.75))
	# Galerie unter der Nordwand und an der Ostwand: unerreichbar, seit die Leiter fehlt
	var rost := Stoffe.gitter()
	bau.block(_ort(_r.size.x / 2.0, 5.2, 0.8), Vector3(_r.size.x, 0.08, 1.6), rost, false)
	bau.block(_ort(-0.8, 5.2, 9.0), Vector3(1.6, 0.08, 14.8), rost, false)
	_gelaender(_ort(0, 5.24, 1.6), _ort(-1.6, 5.24, 1.6), false)
	_gelaender(_ort(-1.6, 5.24, 1.6), _ort(-1.6, 5.24, 16.4), false)
	for x in [4.0, 12.0, 21.6, 29.6]:
		bau.block(_ort(x, 4.9, 0.8), Vector3(0.14, 0.5, 1.6), _stahl, false, 0.0, false)
	for z in [5.0, 10.0, 15.0]:
		bau.block(_ort(-0.8, 4.9, z), Vector3(1.6, 0.5, 0.14), _stahl, false, 0.0, false)
	for i in 9:   # die Leiter: unten fehlen die Sprossen
		bau.block(_ort(-1.7, 2.6 + i * 0.32, 16.2), Vector3(0.05, 0.04, 0.5), _stahl, false, 0.0, false)
	for dz in [-0.26, 0.26]:
		bau.block(_ort(-1.7, 3.8, 16.2 + dz), Vector3(0.05, 2.9, 0.05), _stahl, false, 0.0, false)
	# Deckung: Abschirmblöcke, Container, Kisten
	for p: Array in [[6.0, 6.0, 20.0], [-6.4, 7.4, -30.0], [7.0, -7.6, 70.0], [-8.4, -9.6, 10.0]]:
		var ort := _ort(p[0], 0, p[1])
		bau.block(ort + Vector3(0, 0.6, 0), Vector3(2.4, 1.2, 1.1), beton, true, p[2])
		bau.block(ort + Vector3(0, 1.22, 0), Vector3(2.44, 0.05, 0.3), Stoffe.warnstreifen(), false, p[2], false)
	_schild("REAKTORHALLE", _wand("n", _r.size.x / 2.0, 8.6) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.02, Color(0.85, 0.85, 0.8, 0.75))
	_schild("ACHTUNG STRAHLUNG", _wand("n", _r.size.x / 2.0, 7.4) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.008, Color(0.95, 0.75, 0.15, 0.85))
	# Flutlichter oben in den Ecken, aufs Becken gerichtet
	for p: Array in [[0.5, 0.5], [-0.5, 0.5], [0.5, -0.5], [-0.5, -0.5]]:
		var ort := _ort(p[0], h - 1.6, p[1])
		_flutlicht(ort, mitte + Vector3(0, 1.0, 0), p[1] < 0.0)
	for p: Array in [[-11.5, -9.5], [11.5, -9.5], [-11.5, 9.5], [11.5, 9.5], [0.0, -11.5], [0.0, 11.5]]:
		_strahler(mitte + Vector3(p[0], h - 1.0, p[1]), mitte + Vector3(p[0], 0, p[1]), 9.0, 58.0, Color(0.8, 0.9, 1.0))
	licht.notlampe(_wand("w", 22.0, 3.0) + Vector3(0.07, 0, 0), Vector3(1, 0, 0), true)
	licht.notlampe(_wand("o", 22.0, 3.0) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0))
	licht.notlampe(_wand("n", 13.0, 3.0) + Vector3(0, 0, 0.07), Vector3(0, 0, 1))
	licht.notlampe(_wand("s", 21.0, 3.0) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
	licht.rundumlicht(_ort(_r.size.x / 2.0, h - 1.2, -0.7), 9.0)


# --- Generatorraum: 22,4 × 25,2 m, 7 m hoch. Zwei Aggregate, dazwischen die Gasse zum Hauptstromhebel --------------
# Türen: Westen Reaktor (0–4,2 m ab Nord), Süden Kantine (9,8–14 ab West), Osten Pumpwerk (9,8–14 ab Nord).

func _generator() -> void:
	_in("generator")
	var h: float = _raum.hoehe
	licht.generator = _ort(11.2, 1.5, 11.5)
	_aggregat(_ort(6.4, 0, 11.5), 1)
	_aggregat(_ort(16.0, 0, 11.5), 2)
	_rohr(_ort(0, h - 0.9, 0.6), _ort(-0.001, h - 0.9, 0.6), 0.25)
	_rohr(_ort(-0.6, h - 1.1, 0), _ort(-0.6, h - 1.1, -0.001), 0.2)
	_kabelbahn(_ort(1.2, h - 1.3, 11.5), _ort(-1.2, h - 1.3, 11.5))
	# Schaltpult mit dem Hauptstromhebel an der Nordwand, am Ende der Gasse
	var pult := _ort(11.2, 0, 0.65)
	bau.block(pult + Vector3(0, 0.6, 0), Vector3(1.8, 1.2, 0.7), Stoffe.metall(Color(0.28, 0.3, 0.29), 0.5, 0.7))
	bau.block(pult + Vector3(0, 1.22, 0.1), Vector3(1.8, 0.06, 0.5), Stoffe.metall(Color(0.15, 0.15, 0.15), 0.5), false)
	bau.block(pult + Vector3(0, 2.1, -0.3), Vector3(1.6, 1.0, 0.1), Stoffe.metall(Color(0.2, 0.21, 0.2), 0.5), false)
	var anzeige := Stoffe.leucht(Color(1.0, 0.25, 0.1), 2.5)
	for i in 4:
		bau.block(pult + Vector3(-0.6 + i * 0.4, 2.2, -0.24), Vector3(0.22, 0.16, 0.02), anzeige, false, 0.0, false)
	bau.modell(FABRIK + "lever-single.glb", pult + Vector3(0, 1.25, 0.12), 180.0, 2.0, false, 0.4)
	_leuchtkasten("HAUPTSTROM", _wand("n", 11.2, 3.2), Vector3(0, 0, 1), 2.4, Color(1.0, 0.8, 0.3), 0.46, 1.2)
	var hebel := Kaufpunkt.new()
	hebel.position = pult + Vector3(0, 1.3, 0.5)
	bunker.add_child(hebel)
	bunker.stromhebel(hebel)
	licht.rundumlicht(_ort(11.2, 4.0, 0.5), 7.0)
	for s in [-1.0, 1.0]:
		bau.block(pult + Vector3(s * 1.6, 0.012, 2.4), Vector3(0.16, 0.02, 4.4), Stoffe.warnstreifen(), false, 0.0, false)
	# Schaltschränke an der Westwand, Dieseltank im Südosten, Trichter in der Südwestecke
	for i in 6:
		_schaltschrank(_wand("w", 7.6 + i * 0.95), Vector3(1, 0, 0), i + 1)
	var tank := _ort(-2.0, 0, -4.4)
	var rost := Stoffe.metall(Color(0.34, 0.25, 0.16), 0.7, 0.6)
	bau.zylinder(tank + Vector3(0, 1.75, 0), 1.25, 5.4, rost, Vector3.BACK, false, 20)
	for z in [-1.8, 1.8]:
		bau.block(tank + Vector3(0, 0.3, z), Vector3(2.2, 0.6, 0.5), Stoffe.beton(Color(0.32, 0.32, 0.31), 0.9, 0.4), false)
		bau.zylinder(tank + Vector3(0, 1.75, z), 1.3, 0.12, _dunkel, Vector3.BACK, false, 20)
	bau.kollision(Transform3D(Basis.IDENTITY, tank + Vector3(0, 1.5, 0)), Vector3(2.5, 3.0, 5.4))
	_schild("DIESEL · 8000 L", tank + Vector3(-1.27, 1.9, 0), Vector3(-1, 0, 0), 0.0075, Color(0.95, 0.85, 0.3, 0.85))
	_rohr(tank + Vector3(0, 3.0, -1.0), tank + Vector3(0, h - 1.1, -1.0), 0.1)
	bau.modell(FABRIK + "hopper-high-round.glb", _ort(1.7, 0, -1.6), 0.0, 1.7, true, 0.45)
	_fleck(_ort(-4.6, 0, -6.4), Vector2(3.0, 1.8), 25.0)
	_schild("GENERATORRAUM", _wand("o", 19.4, 5.0) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.012, Color(0.85, 0.82, 0.72, 0.75))
	# Licht
	for p: Array in [[3.0, 6.0, false, false], [11.2, 8.0, true, false], [11.2, 17.6, false, true], [19.6, 17.0, false, false], [4.0, 20.4, false, false]]:
		licht.haengelampe(_ort(p[0], h - 1.3, p[1]), p[2], p[3], 10.0, 65.0)
	for p: Array in [[6.0, 7.0], [16.5, 7.0], [11.2, 15.0]]:
		_glimmen(_ort(p[0], 4.6, p[1]), Color(1.0, 0.82, 0.6), 2.6, 13.0)
	for z in [8.6, 11.9]:
		licht.neonroehre(_ort(1.3, 3.3, z), false, false, z > 10.0, true, Beleuchtung.WEISS, 2.4, 9.0)
	licht.notlampe(_wand("w", 16.5, 3.0) + Vector3(0.07, 0, 0), Vector3(1, 0, 0))
	licht.notlampe(_wand("o", 6.0, 3.0) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0), true)
	licht.notlampe(_wand("s", 5.0, 3.0) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
	# Kaufbares und Leben
	bunker.wandkauf("revolver", _wand("s", 17.4), Vector3(0, 0, -1))
	_dingo("gas", _ort(-0.7, 0, 15.6))
	_dingo("gas", _ort(-0.75, 0, 16.25))
	_notiz("dampf", _wand("n", 14.6, 1.5), Vector3(0, 0, 1))
	var brummen := AudioStreamPlayer3D.new()
	brummen.position = licht.generator
	brummen.stream = Klang.schleife(KLANG + "spaceEngineLow_000.ogg")
	brummen.volume_db = -6.0
	brummen.unit_size = 5.0
	brummen.max_distance = 40.0
	brummen.bus = &"Raum"
	bunker.add_child(brummen)
	licht.strom_ist_an.connect(func(): brummen.play())


## Aggregat auf Betonsockel (längs z): Dieselblock im Norden, Schwungrad, Generatortrommel im Süden, Auspuff zur Decke.
## Das Schwungrad dreht sich, sobald der Strom läuft.
func _aggregat(fuss: Vector3, nummer: int) -> void:
	var h: float = _raum.hoehe
	var gruen := Stoffe.metall(Color(0.22, 0.34, 0.27), 0.6, 0.35)
	var dunkel := Stoffe.metall(Color(0.14, 0.14, 0.15), 0.6, 0.6)
	bau.block(fuss + Vector3(0, 0.2, 0), Vector3(3.2, 0.4, 8.2), Stoffe.beton(Color(0.32, 0.32, 0.31), 0.9, 0.4), false)
	bau.block(fuss + Vector3(0, 0.41, 0), Vector3(3.24, 0.02, 8.24), Stoffe.warnstreifen(), false, 0.0, false)
	# Dieselblock mit Zylinderköpfen
	bau.block(fuss + Vector3(0, 1.4, -2.1), Vector3(1.9, 2.0, 3.4), gruen, false)
	for i in 6:
		bau.block(fuss + Vector3(0, 2.55, -3.5 + i * 0.56), Vector3(1.5, 0.3, 0.36), dunkel, false, 0.0, false)
	for s in [-1.0, 1.0]:
		_rohr(fuss + Vector3(s * 1.0, 2.2, -3.6), fuss + Vector3(s * 1.0, 2.2, -0.6), 0.1, dunkel)
	_rohr(fuss + Vector3(0, 2.7, -3.2), fuss + Vector3(0, h - 0.9, -3.2), 0.28)
	bau.zylinder(fuss + Vector3(0, 4.4, -3.2), 0.42, 1.2, dunkel, Vector3.UP, false, 14)
	# Generatortrommel
	bau.zylinder(fuss + Vector3(0, 1.75, 2.3), 1.25, 2.8, Stoffe.metall(Color(0.3, 0.31, 0.32), 0.5, 0.8), Vector3.BACK, false, 20)
	for z in [1.0, 3.6]:
		bau.zylinder(fuss + Vector3(0, 1.75, z), 1.32, 0.14, dunkel, Vector3.BACK, false, 20)
	bau.block(fuss + Vector3(0, 0.7, 2.3), Vector3(2.0, 0.6, 2.6), dunkel, false)
	bau.block(fuss + Vector3(0, 3.2, 2.3), Vector3(0.8, 0.5, 1.0), gruen, false, 0.0, false)
	var lampe: StandardMaterial3D = Stoffe.leucht(Color(1.0, 0.5, 0.1), 3.0)
	for s in [-1.0, 1.0]:
		bau.block(fuss + Vector3(s * 0.96, 2.0, -1.2), Vector3(0.03, 0.12, 0.12), lampe, false, 0.0, false)
	_schild(tr("AGGREGAT %d") % nummer, fuss + Vector3(0, 1.6, 3.72), Vector3(0, 0, 1), 0.0042, Color(0.95, 0.85, 0.3, 0.85))
	# Schwungrad zwischen Motor und Trommel
	var rad := Node3D.new()
	rad.position = fuss + Vector3(0, 1.75, 0.15)
	bau.wurzel.add_child(rad)
	var reif := MeshInstance3D.new()
	var form := CylinderMesh.new()
	form.top_radius = 1.55
	form.bottom_radius = 1.55
	form.height = 0.26
	form.radial_segments = 24
	form.material = Stoffe.metall(Color(0.36, 0.1, 0.07), 0.5, 0.7)
	reif.mesh = form
	reif.rotation.x = PI / 2.0
	reif.layers = bau.ebene
	rad.add_child(reif)
	for i in 3:
		var speiche := MeshInstance3D.new()
		var kasten := BoxMesh.new()
		kasten.size = Vector3(2.9, 0.22, 0.3)
		kasten.material = dunkel
		speiche.mesh = kasten
		speiche.rotation.z = i * PI / 3.0
		speiche.layers = bau.ebene
		speiche.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rad.add_child(speiche)
	for z in [-2.6, 2.6]:
		_strahler(fuss + Vector3(0, h - 0.7, z), fuss + Vector3(0, 1.5, z), 10.0, 52.0, Color(1.0, 0.86, 0.66))
	_glimmen(fuss + Vector3(0, 2.4, -0.9), Color(1.0, 0.5, 0.1), 2.4, 6.0, lampe, 0.0)
	licht.strom_ist_an.connect(func(): rad.create_tween().set_loops().tween_property(rad, "rotation:z", TAU, 1.1).as_relative())
	bau.kollision(Transform3D(Basis.IDENTITY, fuss + Vector3(0, 1.6, 0)), Vector3(3.2, 3.2, 8.2))


# --- Kantine: 25,2 × 22,4 m, 4,2 m hoch, Schachbrettboden. Im Süden die Essensausgabe vor der Küche -----------------
# Türen: Westen Schachthalle (10,5–14,7 m ab Nord), Norden Generatorraum (12,6–16,8 ab West), Osten Pumpwerk (1,4–5,6).

func _kantine() -> void:
	_in("kantine")
	var h: float = _raum.hoehe
	var kueche: Rect2 = BunkerPlan.raum("kueche").rechteck
	var k0 := kueche.position.x - _r.position.x
	var k1 := kueche.end.x - _r.position.x
	# Essensausgabe: Theke vor der Küche (Durchgang am Ostende), Glasaufsatz, Tablettrutsche, Wärmewannen
	var laenge := k1 - k0 - 3.2
	var theke := _ort(k0 + 0.3 + laenge / 2.0, 0, -0.6)
	bunker.anker["theke"] = theke
	bau.block(theke + Vector3(0, 0.48, 0), Vector3(laenge, 0.96, 0.9), Stoffe.fliesen(Color(0.6, 0.62, 0.56), 0.25))
	bau.block(theke + Vector3(0, 0.99, 0), Vector3(laenge + 0.1, 0.05, 1.0), Stoffe.metall(Color(0.6, 0.62, 0.62), 0.3, 0.8), false)
	bau.block(theke + Vector3(0, 0.86, -0.62), Vector3(laenge, 0.03, 0.26), Stoffe.metall(Color(0.5, 0.52, 0.52), 0.35, 0.8), false, 0.0, false)
	bau.block(theke + Vector3(-1.2, 1.32, -0.3), Vector3(laenge - 3.6, 0.6, 0.03), Stoffe.glas(), false, 0.0, false)
	for i in 4:
		bau.block(theke + Vector3(-laenge / 2.0 + 1.3 + i * 1.5, 1.03, 0.12), Vector3(1.1, 0.06, 0.5), _dunkel, false, 0.0, false)
		bau.block(theke + Vector3(-laenge / 2.0 + 1.3 + i * 1.5, 1.05, 0.12), Vector3(1.0, 0.04, 0.42), Stoffe.farbe([Color(0.42, 0.3, 0.14), Color(0.5, 0.44, 0.3), Color(0.3, 0.36, 0.16), Color(0.45, 0.2, 0.12)][i], 0.9), false, 0.0, false)
	_leuchtkasten("HEUTE: EINTOPF · MORGEN: EINTOPF", _wand("s", (k0 + k1) / 2.0, 3.72), Vector3(0, 0, -1), 5.6, Color(1.0, 0.85, 0.55), 0.42)
	for i in 3:
		_dingo("flasche", theke + Vector3(laenge / 2.0 - 2.6 + i * 0.3, 1.02, -0.1 - 0.1 * (i % 2)), i)
	for i in 5:
		_dingo("glas", theke + Vector3(laenge / 2.0 - 1.5 + i * 0.26, 1.02, -0.2))
	_radio(theke + Vector3(-laenge / 2.0 + 0.5, 1.02, -0.1), 180.0)
	# Tische: zwei Blöcke links und rechts der Gasse zur Schachthalle, im Südosten der Geburtstagstisch
	for t: Array in [[5.0, 3.6, 4.0], [9.4, 6.6, -5.0], [5.4, 17.6, 86.0], [10.4, 17.0, 6.0], [20.4, 9.6, 92.0]]:
		_esstisch(_ort(t[0], 0, t[1]), t[2])
		_dingo("dose", _ort(t[0] - 0.3, 0.95, t[1] + 0.1), int(t[0]), true)
		_dingo("glas", _ort(t[0] + 0.35, 0.95, t[1] - 0.12), 0, true)
	_geburtstag(_ort(20.6, 0, 16.4))
	for t: Array in [[9.8, 2.6, 18.0], [12.0, 3.4, -4.0]]:
		_barrikadentisch(_ort(t[0], 0, t[1]), t[2])
	bau.modell(STATION + "chair.glb", _ort(11.6, 0, 5.2), 140.0, 1.7, false)
	bau.modell(STATION + "chair.glb", _ort(17.4, 0, 4.4), -60.0, 1.7, false)
	bau.modell(PROPS + "couch.gltf", _ort(1.2, 0, 19.6), 90.0, 1.0)
	bau.modell(PROPS + "blood_2.gltf", _ort(14.6, 0.0, 9.6), 120.0, 1.1, false)
	# Nordwand: Getränkeautomaten (der rote wirft noch Dosen aus), Fernseher mit Knopf
	_automat(_wand("n", 8.0), Vector3(0, 0, 1), Color(0.45, 0.07, 0.06), Color(1.0, 0.75, 0.5))
	_automat(_wand("n", 9.4), Vector3(0, 0, 1), Color(0.08, 0.16, 0.32), Color(0.6, 0.85, 1.0))
	var automat := Dosenautomat.new().bauen(bunker, bau.ebene)
	bunker.add_child(automat)
	automat.global_position = _wand("n", 8.0) + Vector3(0, 0.3, 0.84)
	var tv := _schirm(_wand("n", 21.0, 2.25), Vector3(0, 0, 1), 1.6, "tanz")
	_umschalter(_wand("n", 21.0, 1.3), Vector3(0, 0, 1), [tv])
	# Westwand: schwarzes Brett, Lichtschalter; Ostwand: die Schießbude
	_brett(_wand("w", 8.2, 1.55), Vector3(1, 0, 0))
	_schalter(_wand("w", 9.9, 1.35), Vector3(1, 0, 0), BunkerPlan.KANTINE)
	var bude := _wand("o", 10.6, 1.3)
	_wandbrett(bude, Vector3(-1, 0, 0), 1.4)
	var nummer := 0
	for reihe in 4:
		for i in 4 - reihe:
			var d := _dingo("buechse", bude + Vector3(-0.15, reihe * 0.154, (i - (3 - reihe) / 2.0) * 0.128), nummer)
			nummer += 1
			bunker.sammlung.teil("bude")
			d.getroffen.connect(bunker.sammlung.treffer.bind("bude"))
	_leuchtkasten("SCHIESSBUDE", bude + Vector3(0, 1.3, 0), Vector3(-1, 0, 0), 2.0, Color(1.0, 0.7, 0.25), 0.4)
	_schild("ALLE ZEHN TREFFEN", bude + Vector3(-0.03, 0.88, 0), Vector3(-1, 0, 0), 0.0032, Color(0.9, 0.86, 0.7, 0.8))
	# Spinde an der Südwand
	_spind(_wand("s", 4.8), Vector3(0, 0, -1), "punkte", 150)
	_spind(_wand("s", 5.45), Vector3(0, 0, -1), "schreck")
	# Licht: weißes Neon im Raster, Notlicht
	for x in [5.0, 12.6, 20.2]:
		for z in [4.2, 11.4, 18.4]:
			licht.neonroehre(_ort(x, h - 0.25, z), false, x == 5.0 and z == 11.4, x == 20.2 and z == 4.2, true, Beleuchtung.WEISS, 2.4, 10.5)
	licht.notlampe(_wand("o", 8.0, 2.6) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0))
	licht.notlampe(_wand("s", 2.0, 2.6) + Vector3(0, 0, -0.07), Vector3(0, 0, -1), true)
	licht.notlampe(_wand("n", 11.4, 2.6) + Vector3(0, 0, 0.07), Vector3(0, 0, 1))
	_rohr(_ort(0.45, h - 0.5, 0), _ort(0.45, h - 0.5, -0.001), 0.1)
	bunker.wandkauf("maschinenpistole", _wand("w", 5.6), Vector3(1, 0, 0))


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
	for ende in [a, e]:
		bau.block(ende + Vector3(0, (h - 2.95) / 2.0, 0), Vector3(0.01, h - 2.95, 0.01), _dunkel, false, 0.0, false)
	for i in 13:
		bau.block(a.lerp(e, (i + 0.5) / 13.0) + Vector3(0, -0.1, 0), Vector3(0.16, 0.19, 0.008), Stoffe.farbe(bunt[i % 4], 0.8), false, 0.0, false)
	_schild("1000. SCHICHT · ALLES GUTE, KOWALKE", tisch + Vector3(0, 2.55, 0), Vector3(0, 0, -1), 0.0036, Color(0.92, 0.88, 0.75, 0.9))


# --- Küche: 14 × 7 m hinter der Theke. Auf dem Herd steht noch der Eintopf (er leuchtet) ------------------------------

func _kueche() -> void:
	_in("kueche")
	var b := _r.size.x
	var h: float = _raum.hoehe
	var edel := Stoffe.metall(Color(0.6, 0.62, 0.62), 0.3, 0.85)
	# Herdzeile an der Südwand mit Abzugshaube
	for i in 3:
		var herd := _ort(2.2 + i * 1.5, 0, -0.5)
		bau.block(herd + Vector3(0, 0.45, 0), Vector3(1.4, 0.9, 0.85), edel)
		for dx in [-0.35, 0.35]:
			for dz in [-0.2, 0.2]:
				bau.zylinder(herd + Vector3(dx, 0.91, dz), 0.14, 0.02, _dunkel, Vector3.UP, false, 10)
	bau.block(_ort(3.7, 2.3, -0.55), Vector3(4.8, 0.5, 1.0), edel, false)
	bau.block(_ort(3.7, 2.95, -0.4), Vector3(1.0, 0.9, 0.6), edel, false, 0.0, false)
	var topf := _ort(3.7, 0.92, -0.45)
	var eintopf: StandardMaterial3D = Stoffe.fluessigkeit(Color(0.45, 0.95, 0.3), 1.6)
	bau.zylinder(topf + Vector3(0, 0.22, 0), 0.34, 0.44, edel, Vector3.UP, false, 14)
	bau.zylinder(topf + Vector3(0, 0.44, 0), 0.31, 0.02, eintopf, Vector3.UP, false, 14)
	_glimmen(topf + Vector3(0, 0.9, 0), Color(0.45, 0.95, 0.3), 0.9, 3.5, eintopf, 0.5)
	bau.zylinder(_ort(2.0, 1.06, -0.5), 0.2, 0.28, _dunkel, Vector3.UP, false, 12)
	bau.zylinder(_ort(5.4, 1.0, -0.4), 0.24, 0.16, edel, Vector3.UP, false, 12)
	# Arbeitstisch in der Mitte, darüber die Pfannen an der Stange
	var tisch := _ort(4.6, 0, 3.0)
	bau.block(tisch + Vector3(0, 0.45, 0), Vector3(2.6, 0.9, 0.9), edel)
	bau.block(tisch + Vector3(-0.6, 0.93, 0), Vector3(0.6, 0.04, 0.4), Stoffe.holz(Color(0.45, 0.33, 0.2), 0.7), false, 0.0, false)
	bau.block(tisch + Vector3(-0.5, 0.97, 0.05), Vector3(0.3, 0.02, 0.05), edel, false, 30.0, false)
	_fleck(tisch + Vector3(0.9, 0, 0.9), Vector2(1.6, 1.0), 40.0, Color(0.22, 0.03, 0.02))
	_rohr(tisch + Vector3(-1.2, 2.4, 0), tisch + Vector3(1.2, 2.4, 0), 0.02, edel)
	for i in 5:
		var o := tisch + Vector3(-1.0 + i * 0.5, 2.15, 0)
		bau.block(o + Vector3(0, 0.12, 0), Vector3(0.02, 0.26, 0.02), _dunkel, false, 0.0, false)
		bau.zylinder(o + Vector3(0, -0.12, 0), 0.14 + 0.02 * (i % 2), 0.03, _dunkel, Vector3.BACK, false, 12)
	# Kühlraumtür in der Westwand, Regal mit Konserven an der Ostwand
	var tuer := _wand("w", 3.4)
	_schreck("tuer", tuer, 90.0)   # von innen schlägt etwas dagegen
	bau.zylinder(tuer + Vector3(0.2, 1.2, 0.4), 0.16, 0.05, _dunkel, Vector3.RIGHT, false, 12)
	_schild("KÜHLRAUM", tuer + Vector3(0.17, 1.9, 0), Vector3(1, 0, 0), 0.004, Color(0.2, 0.3, 0.4, 0.9))
	_fleck(tuer + Vector3(0.9, 0, 0.1), Vector2(1.6, 0.9), 0.0, Color(0.22, 0.03, 0.02))
	var regal := _wand("o", 2.6)
	for y in [0.5, 1.1, 1.7]:
		bau.block(regal + Vector3(-0.2, y, 0), Vector3(0.4, 0.04, 2.6), _blech, false, 0.0, false)
	for z in [-1.3, 1.3]:
		bau.block(regal + Vector3(-0.2, 0.9, z), Vector3(0.4, 1.8, 0.05), _blech, false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, regal + Vector3(-0.2, 0.9, 0)), Vector3(0.42, 1.8, 2.6))
	for i in 5:
		_dingo("dose", regal + Vector3(-0.2, 1.12, -1.0 + i * 0.42), i + 1)
	for i in 3:
		_dingo("buechse" if false else "dose", regal + Vector3(-0.22, 0.52, -0.8 + i * 0.6), i + 4)
	_schild("KÜCHE · NUR PERSONAL", _wand("s", b - 2.6, 2.6) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.0045, Color(0.9, 0.86, 0.7, 0.75))
	licht.neonroehre(_ort(4.0, h - 0.2, 3.4), true, false, true, true, Beleuchtung.WEISS, 2.2, 9.0)
	licht.neonroehre(_ort(10.4, h - 0.2, 3.4), true, false, false, true, Beleuchtung.WEISS, 2.2, 9.0)
	licht.notlampe(_wand("o", 5.6, 2.5) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0), true)


# --- Gänge und Geräusche -------------------------------------------------------------------------------------------

## Dampfventil in einem Gang (längs z): Handrad an der Wand seite, der Dampf strömt quer durch den Gang.
func _dampf(gang: String, seite: String) -> void:
	_in(gang)
	var z := _r.size.y / 2.0 + 1.0
	var rad := _wand(seite, z - 2.4, 1.3)
	Dampfventil.new().bauen(bunker, bau.ebene, rad, _normale(seite), _ort(0.25, 0, z), _ort(-0.25, 0, z))
	_schild("DAMPF · HANDRAD NUR IM NOTFALL", _wand(seite, z - 2.4, 1.85) + _normale(seite) * 0.03, _normale(seite), 0.0028, Color(0.95, 0.85, 0.3, 0.85))


func _oben(name: String, x: float, y: float, z: float) -> Vector3:
	var r: Rect2 = BunkerPlan.raum(name).rechteck
	return Vector3(r.position.x + r.size.x * x, y, r.position.y + r.size.y * z)


func _geraeusche() -> void:
	var tropfen := []
	for n in ["drip1", "drip2", "drip3", "drip4"]:
		tropfen.append(load(KLANG + n + ".ogg"))
	bunker.umgebungsgeraeusch(tropfen, [_oben("eingang", 0.25, 5, 0.3), _oben("eingang", 0.75, 5, 0.15), BunkerPlan.SCHACHT + Vector3(0, 12, 0),
		_oben("ruestkammer", 0.2, 4, 0.3), _oben("ruestkammer", 0.8, 4, 0.7), _oben("lager", 0.3, 5, 0.7), _oben("lager", 0.8, 5, 0.3),
		_oben("gang_labor", 0.5, 3, 0.5), _oben("gang_generator", 0.5, 3, 0.5), _oben("generator", 0.3, 5, 0.6), _oben("reaktor", 0.2, 9, 0.3),
		_oben("reaktor", 0.8, 9, 0.8)], Vector2(2.0, 6.0), -10.0)
	var poltern := [load(KLANG + "impactMetal_heavy_000.ogg"), load(KLANG + "impactMetal_heavy_001.ogg"),
		load(KLANG + "impactPlate_heavy_000.ogg"), load(KLANG + "platesHit1.ogg")]
	bunker.umgebungsgeraeusch(poltern, [_oben("lager", 0.2, 3, 0.9), _oben("kantine", 0.8, 3, 0.9), _oben("labor", 0.2, 3, 0.1), _oben("generator", 0.8, 3, 0.1),
		_oben("reaktor", 0.5, 6, 0.1), _oben("gang_lager", 0.5, 2, 0.5), _oben("gang_kantine", 0.5, 2, 0.5), BunkerPlan.SCHACHT + Vector3(0, 16, 0),
		_oben("schleuse", 0.5, 3, 0.9)], Vector2(10.0, 26.0), -16.0)
	var rechner := [load(KLANG + "computerNoise_000.ogg"), load(KLANG + "computerNoise_001.ogg")]
	bunker.umgebungsgeraeusch(rechner, [_oben("labor", 0.25, 1.2, 0.7), _oben("labor", 0.78, 1.2, 0.33)], Vector2(3.0, 8.0), -18.0, true)


# --- Schreckmomente -----------------------------------------------------------------------------------

func _spuk(art: String, ort: Vector3, drehung: float, masz := 4.0) -> Spuk:
	var s := Spuk.new().bauen(bunker, bau.ebene, art, masz)
	bunker.add_child(s)
	s.global_position = ort
	s.rotation.y = deg_to_rad(drehung)
	return s


## Schatten hinter Milchglas im Gang zum Lager, ein Körper fällt im Gang zur Kantine aus dem Schacht, im Lager fällt
## zwischen den Regalen kurz das Licht aus. Probe 7 steht beim Tank im Labor, die Kühlraumtür in der Küche.
func _spukstellen() -> void:
	_bereich(BunkerPlan.LAGER)
	_in("gang_lager")
	_spuk("schatten", _wand("n", _r.size.x / 2.0), 0.0, 4.4)
	_schild("DUSCHRAUM · GESPERRT", _wand("n", _r.size.x / 2.0, 2.9) + Vector3(0, 0, 0.04), Vector3(0, 0, 1), 0.0024, Color(0.95, 0.4, 0.2, 0.85))
	_in("lager")
	_spuk("lichtaus", _ort(_r.size.x / 2.0, 0, _r.size.y / 2.0), 0.0, _raum.hoehe)
	_bereich(BunkerPlan.KANTINE)
	_in("gang_kantine")
	_spuk("fall", _ort(_r.size.x / 2.0 + 0.6, 0, _r.size.y / 2.0), 90.0, _raum.hoehe - 0.05)
