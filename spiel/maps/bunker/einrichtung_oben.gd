class_name EinrichtungOben
extends Einrichtung
## Einrichtung und Licht der oberen Etage („Ebene -2“): Hängebank (Ankunft des Förderkorbs), Leitstand und Archiv.
## Die Orte sind an den Wänden der Räume ausgerichtet (_ort: Abstand von West- und Nordwand in Metern), nicht im
## Rohmaß der unteren Etage. Der Förderkorb fährt nur mit Strom – hier oben hängen deshalb alle Lampen am Netz
## und brennen, sobald man ankommt; Notlicht gibt es trotzdem.

var _raum: Dictionary
var _r: Rect2
var _y := 0.0


func alles() -> void:
	_bereich(BunkerPlan.HAENGEBANK)
	_haengebank()
	_bereich(BunkerPlan.LEITSTAND)
	_gang("gang_leitstand", true)
	_leitstand()
	_bereich(BunkerPlan.ARCHIV)
	_gang("gang_archiv", false)
	_gang("gang_archiv_nord", true)
	_archiv()
	_geraeusche_oben()


func _in(name: String) -> void:
	_raum = BunkerPlan.raum(name)
	_r = _raum.rechteck
	_y = _raum.y


## Ort im aktuellen Raum: x Meter von der Westwand, z Meter von der Nordwand, y über dem Boden.
## Negative Werte zählen von der Ost- bzw. Südwand.
func _ort(x: float, y: float, z: float) -> Vector3:
	return Vector3(_r.position.x + x if x >= 0.0 else _r.end.x + x, _y + y, _r.position.y + z if z >= 0.0 else _r.end.y + z)


# --- Gänge ---------------------------------------------------------------------------------------

func _gang(name: String, laengs_z: bool) -> void:
	_in(name)
	var mitte := Vector3(_r.get_center().x, _y, _r.get_center().y)
	licht.neonroehre(mitte + Vector3(0, 3.0, 0), not laengs_z, false, name == "gang_archiv")
	if laengs_z:
		_rohr(Vector3(_r.position.x + 0.4, _y + 2.9, _r.position.y), Vector3(_r.position.x + 0.4, _y + 2.9, _r.end.y), 0.1)
		_kabelbahn(Vector3(_r.end.x - 0.35, _y + 3.2, _r.position.y), Vector3(_r.end.x - 0.35, _y + 3.2, _r.end.y))
	else:
		_rohr(Vector3(_r.position.x, _y + 2.9, _r.position.y + 0.4), Vector3(_r.end.x, _y + 2.9, _r.position.y + 0.4), 0.1)
		_kabelbahn(Vector3(_r.position.x, _y + 3.2, _r.end.y - 0.35), Vector3(_r.end.x, _y + 3.2, _r.end.y - 0.35))


# --- Hängebank: Ankunft des Förderkorbs, Schacht in der Mitte ---------------------------------------
# Nach Norden führt ein Schott zum Leitstand, nach Westen eins ins Archiv. Im Süden die Fördermaschine.

func _haengebank() -> void:
	_in("haengebank")
	var schacht := BunkerPlan.SCHACHT + Vector3(0, _y, 0)
	var s := Foerderkorb.HALB + 0.35
	# Warnstreifen rund um den Schacht, Schienen vom Tor nach Süden zur Lore
	for seite in [-1.0, 1.0]:
		bau.block(schacht + Vector3(0, 0.012, seite * s), Vector3(2.0 * s + 0.5, 0.02, 0.5), Stoffe.warnstreifen(), false, 0.0, false)
		bau.block(schacht + Vector3(seite * s, 0.012, 0), Vector3(0.5, 0.02, 2.0 * s - 0.5), Stoffe.warnstreifen(), false, 0.0, false)
	var sued := _r.end.y - schacht.z
	for x in [-0.55, 0.55]:
		bau.block(schacht + Vector3(x, 0.03, s + (sued - s - 1.4) / 2.0), Vector3(0.08, 0.06, sued - s - 1.4), _stahl, false, 0.0, false)
	var z := s + 0.4
	while z < sued - 1.5:
		bau.block(schacht + Vector3(0, 0.015, z), Vector3(1.5, 0.03, 0.18), Stoffe.metall(Color(0.2, 0.16, 0.12), 0.8, 0.2), false, 0.0, false)
		z += 0.75
	_lore(_ort(_r.size.x / 2.0, 0, -2.2))
	# Fördermaschine in der Südostecke: Seiltrommel auf Sockel, Motorblock, Schaltkasten
	_foerdermaschine(_ort(-2.2, 0, -2.0))
	# Deckung und Kram
	_kabeltrommel(_ort(3.0, 0, 3.2), 35.0)
	_kistenstapel(_ort(-4.6, 0, 0.9))
	_leitwand(_ort(-3.2, 0, 5.6), 90.0)
	for zz in [1.0, 1.75]:
		bau.modell(STATION + "container-tall.glb", _ort(0.55, 0, zz + 1.2), 90.0, 1.9)
	bau.modell(PROPS + "barrel.gltf", _ort(-1.0, 0, 1.0), 0.0, 1.15)
	bau.modell(PROPS + "barrel.gltf", _ort(-1.75, 0, 0.9), 50.0, 1.15)
	bau.modell(PROPS + "trashbag_2.gltf", _ort(0.9, 0, -0.9), 10.0, 1.2)
	bau.modell(PROPS + "blood_2.gltf", _ort(5.2, 0, -5.0), 110.0, 1.0, false)
	# Schilder
	_schild("HÄNGEBANK", _ort(_r.size.x / 2.0, 4.0, 0.03), Vector3(0, 0, 1), 0.011, Color(0.85, 0.82, 0.72, 0.8))
	_schild("EBENE -2 · LEITSTAND ↑", _ort(_r.size.x / 2.0, 3.45, 0.03), Vector3(0, 0, 1), 0.005, Color(0.8, 0.78, 0.7, 0.7))
	_schild("← ARCHIV", _ort(0.03, 3.75, 7.7), Vector3(1, 0, 0), 0.006)
	_schild("FÖRDERMASCHINE 2", _ort(-0.03, 3.3, -2.0), Vector3(-1, 0, 0), 0.005, Color(0.95, 0.75, 0.15, 0.85))
	# Licht: zwei Hängelampen (am Netz), Notlicht. Die Ecken bleiben dunkel.
	licht.haengelampe(_ort(4.4, 4.2, -4.2), true, false, 8.0, 56.0)
	licht.haengelampe(_ort(-4.4, 4.2, 3.8), false, true, 7.5, 56.0)
	licht.notlampe(_ort(0.07, 2.7, 3.0), Vector3(1, 0, 0))
	licht.notlampe(_ort(-0.07, 2.7, -6.0), Vector3(-1, 0, 0), true)
	# Rohre und Kabelbahn unter der Decke
	_rohr(_ort(0, 4.5, 0.5), _ort(-0.001, 4.5, 0.5), 0.14)
	_rohr(_ort(0.5, 4.3, 0), _ort(0.5, 4.3, -0.001), 0.1)
	_kabelbahn(_ort(-0.6, 4.55, 0), _ort(-0.6, 4.55, -0.001))
	# Munitionsschrank an der Südwand westlich der Schienen
	_munitionsschrank(_ort(5.6, 0, -0.001), Vector3(0, 0, -1))


## Fördermaschine: Seiltrommel zwischen zwei Lagerböcken, Motor, Schaltkasten mit Leuchten.
func _foerdermaschine(ort: Vector3) -> void:
	var gruen := Stoffe.metall(Color(0.16, 0.24, 0.2), 0.55, 0.6)
	var dunkel := Stoffe.metall(Color(0.1, 0.1, 0.1), 0.6, 0.7)
	bau.block(ort + Vector3(0, 0.15, 0), Vector3(3.4, 0.3, 2.6), Stoffe.beton(Color(0.3, 0.3, 0.29), 0.9, 0.5), false)
	for x in [-1.0, 1.0]:
		bau.block(ort + Vector3(x, 0.95, 0), Vector3(0.3, 1.3, 1.0), gruen, false)
	bau.zylinder(ort + Vector3(0, 1.25, 0), 0.75, 1.5, Stoffe.metall(Color(0.22, 0.2, 0.17), 0.6, 0.7), Vector3.RIGHT, false, 18)
	for x in [-0.78, 0.78]:
		bau.zylinder(ort + Vector3(x, 1.25, 0), 0.95, 0.06, dunkel, Vector3.RIGHT, false, 18)
	bau.block(ort + Vector3(-0.2, 0.75, -0.95), Vector3(1.6, 0.9, 0.6), gruen, false)
	bau.zylinder(ort + Vector3(0.9, 0.75, -0.95), 0.32, 0.7, dunkel, Vector3.RIGHT, false, 14)
	bau.block(ort + Vector3(1.35, 1.1, 0.95), Vector3(0.5, 1.6, 0.4), Stoffe.metall(Color(0.26, 0.29, 0.27), 0.5, 0.7), false)
	for i in 3:
		bau.block(ort + Vector3(1.35, 1.6 - i * 0.2, 0.74), Vector3(0.1, 0.08, 0.02), Stoffe.leucht([Color(0.3, 1.0, 0.4), Color(1.0, 0.7, 0.15), Color(1.0, 0.2, 0.1)][i], 2.0), false, 0.0, false)
	bau.block(ort + Vector3(0, 0.33, 1.25), Vector3(3.4, 0.06, 0.1), Stoffe.warnstreifen(), false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, ort + Vector3(0, 1.1, -0.1)), Vector3(3.4, 2.2, 2.4))


# --- Leitstand: lang gestreckter Kontrollraum, Anzeigewand im Norden ---------------------------------
# Zwei Reihen Pulte mit Blick auf die Wand, Lagetisch in der Mitte, Funkraum hinter Glas im Osten.

func _leitstand() -> void:
	_in("leitstand")
	var b := _r.size.x
	var t := _r.size.y
	# Anzeigewand im Norden: Bildschirme und Schalttafeln nebeneinander (leuchten selbst, sobald Strom da ist)
	_anzeigewand(6.0, b - 7.2)
	_schild("LEITSTAND · SCHACHT 9", _ort(b / 2.0, 3.65, 0.03), Vector3(0, 0, 1), 0.009, Color(0.8, 0.88, 0.85, 0.8))
	_schild("LAGE: KONTAKT ZU EBENE -3 ABGERISSEN", _ort(b / 2.0, 3.2, 0.03), Vector3(0, 0, 1), 0.0042, Color(0.95, 0.4, 0.2, 0.85))
	# Pulte: zwei Reihen, Lücken zum Durchlaufen
	for reihe in [4.6, 10.2]:
		for px in [7.0, 12.2, 20.0, 25.2, 30.4]:
			if reihe > 9.0 and absf(px - 25.2) < 1.0:
				continue   # Durchgang vom Schott zum Lagetisch
			_pult(_ort(px, 0, reihe))
	# Lagetisch in der Mitte: leuchtende Platte mit dem Grundriss
	_lagetisch(_ort(16.2, 0, 7.4))
	# Funkraum hinter Glas im Osten
	var glas_x := b - 6.2
	for stueck: Array in [[1.2, 3.0], [4.4, 3.0], [11.0, 3.0], [14.2, 2.4]]:   # dazwischen die Tür (7,6 bis 11 m)
		var gz: float = stueck[0]
		var laenge: float = stueck[1]
		bau.block(_ort(glas_x, 1.5, gz + 0.1 + laenge / 2.0), Vector3(0.04, 3.0, laenge), Stoffe.glas(), true, 0.0, false)
		bau.block(_ort(glas_x, 1.55, gz), Vector3(0.1, 3.1, 0.1), _stahl, true)
	bau.block(_ort(glas_x, 1.55, 7.6), Vector3(0.1, 3.1, 0.1), _stahl, true)
	bau.block(_ort(glas_x, 3.1, t / 2.0), Vector3(0.12, 0.1, t - 2.4), _stahl, false)
	bau.modell(STATION + "computer-system.glb", _ort(-2.0, 0, 0.6), 0.0, 1.8)
	bau.modell(STATION + "computer-system.glb", _ort(-4.0, 0, 0.6), 0.0, 1.8)
	_tisch(_ort(-3.4, 0, 13.0), 90.0, [STATION + "computer-screen.glb", STATION + "computer.glb"])
	bau.modell(STATION + "chair-cushion.glb", _ort(-4.6, 0, 13.2), 90.0, 1.7, false)
	_schild("FUNK", _ort(glas_x + 0.08, 2.6, 3.2), Vector3(1, 0, 0), 0.006, Color(0.8, 0.88, 0.85, 0.7))
	# Pfeiler, Aktenschränke und Deckung im Westteil
	for px in [10.0, 21.0]:
		bau.block(_ort(px, _raum.hoehe / 2.0, 12.6), Vector3(0.7, _raum.hoehe, 0.7), Stoffe.beton(Color(0.42, 0.42, 0.4), 0.85, 0.4))
		bau.block(_ort(px, 0.6, 12.6), Vector3(0.74, 1.2, 0.74), Stoffe.warnstreifen(), false, 0.0, false)
	for sz in [3.0, 3.75, 4.5]:
		bau.modell(STATION + "container-tall.glb", _ort(0.55, 0, sz), 90.0, 1.9)
	bau.modell(PROPS + "couch.gltf", _ort(12.0, 0, -1.0), 180.0, 1.3)
	_brett(_ort(15.5, 1.7, -0.001), Vector3(0, 0, -1))
	bau.modell(STATION + "chair.glb", _ort(13.0, 0, 11.6), 200.0, 1.7, false)
	bau.modell(PROPS + "blood_3.gltf", _ort(18.6, 0, 11.0), 40.0, 1.0, false)
	bau.modell(PROPS + "blood_1.gltf", _ort(30.2, 0, 7.4), 100.0, 0.8, false)
	# Licht: Neonröhren in zwei Reihen, kühl und sparsam; die Bildschirme leuchten selbst
	for lx in [6.5, 16.2, 26.0, 34.5]:
		for lz in [4.0, 11.5]:
			if lx > 30.0 and lz > 8.0:
				continue
			licht.neonroehre(_ort(lx, _raum.hoehe - 0.3, lz), true, lx == 16.2 and lz < 8.0, lx == 26.0 and lz > 8.0, true,
				Color(0.78, 0.92, 0.95), 2.2, 10.0)
	licht.notlampe(_ort(0.07, 2.7, 9.0), Vector3(1, 0, 0), true)
	licht.notlampe(_ort(-0.07, 2.7, 11.0), Vector3(-1, 0, 0))
	licht.notlampe(_ort(18.5, 2.7, -0.07), Vector3(0, 0, -1))
	_rohr(_ort(0, 3.8, 0.9), _ort(-0.001, 3.8, 0.9), 0.1)
	_kabelbahn(_ort(0, 3.85, -0.6), _ort(-0.001, 3.85, -0.6))
	_kabelbahn(_ort(16.2, 3.85, 0), _ort(16.2, 3.85, -0.001))


## Anzeigewand an der Nordwand von x0 bis x1 (Meter ab Westwand): dunkle Schalttafel mit Bildschirmen, Zeigerfeldern
## und Meldeleuchten. Alles leuchtet selbst und nur schwach; ein paar Felder sind tot. Am Rohr bleibt eine Lücke.
func _anzeigewand(x0: float, x1: float) -> void:
	var tafel := Stoffe.metall(Color(0.11, 0.13, 0.13), 0.55, 0.6)
	var rahmen := Stoffe.metall(Color(0.2, 0.22, 0.22), 0.5, 0.8)
	var bilder := [Stoffe.leucht(Color(0.12, 0.55, 0.45), 1.1), Stoffe.leucht(Color(0.7, 0.45, 0.1), 0.9),
		Stoffe.leucht(Color(0.15, 0.4, 0.6), 1.0), Stoffe.metall(Color(0.03, 0.04, 0.04), 0.2, 0.3)]
	var x := x0
	var i := 0
	while x + 3.2 <= x1:
		if absf(x + 1.6 - 19.6) < 2.4:   # Rohr, aus dem Zombies kommen
			x += 3.4
			continue
		var m := _ort(x + 1.6, 0, 0)
		bau.block(m + Vector3(0, 1.6, 0.14), Vector3(3.2, 3.0, 0.28), tafel)
		bau.block(m + Vector3(0, 0.5, 0.5), Vector3(3.2, 1.0, 0.5), tafel)
		bau.block(m + Vector3(0, 1.02, 0.5), Vector3(3.2, 0.04, 0.54), rahmen, false, 0.0, false)
		# großer Schirm oben, darunter zwei kleine Felder und eine Reihe Meldeleuchten
		bau.block(m + Vector3(0, 2.25, 0.285), Vector3(2.6, 1.1, 0.02), bilder[_zufall.randi() % 4], false, 0.0, false)
		bau.block(m + Vector3(0, 2.25, 0.29), Vector3(2.72, 1.22, 0.012), rahmen, false, 0.0, false)
		for k in 2:
			bau.block(m + Vector3(-0.72 + k * 1.44, 1.38, 0.285), Vector3(1.1, 0.42, 0.02), bilder[(i + k) % 4], false, 0.0, false)
		for k in 8:
			var farbe: Color = [Color(1.0, 0.2, 0.1), Color(0.3, 1.0, 0.4), Color(1.0, 0.7, 0.15)][_zufall.randi() % 3]
			bau.block(m + Vector3(-1.2 + k * 0.34, 1.1, 0.74), Vector3(0.08, 0.03, 0.08), Stoffe.leucht(farbe, 1.2), false, 0.0, false)
		x += 3.4
		i += 1


## Pult des Leitstands: schräge Konsole mit Bildschirm, Blick nach Norden auf die Anzeigewand.
func _pult(ort: Vector3) -> void:
	var blech := Stoffe.metall(Color(0.2, 0.24, 0.23), 0.5, 0.6)
	bau.block(ort + Vector3(0, 0.45, 0), Vector3(2.6, 0.9, 0.9), blech, false)
	bau.block(ort + Vector3(0, 0.93, 0.05), Vector3(2.6, 0.06, 1.0), Stoffe.metall(Color(0.12, 0.13, 0.13), 0.5, 0.6), false, 0.0, false)
	var schraeg := bau.block(ort + Vector3(0, 1.12, -0.32), Vector3(2.5, 0.4, 0.06), blech, false, 0.0, false)
	schraeg.rotation_degrees.x = -28.0
	var tasten := bau.block(ort + Vector3(0, 1.13, -0.285), Vector3(1.5, 0.2, 0.02), Stoffe.leucht(Color(0.1, 0.4, 0.32), 0.6), false, 0.0, false)
	tasten.rotation_degrees.x = -28.0
	bau.modell(STATION + "computer-screen.glb", ort + Vector3(0.6, 0.96, -0.05), 0.0, 1.5, false)
	bau.kollision(Transform3D(Basis.IDENTITY, ort + Vector3(0, 0.6, 0)), Vector3(2.6, 1.2, 0.95))


## Lagetisch: Leuchtplatte mit dem Grundriss der unteren Etage als Linien (selbstleuchtend, keine Lampe).
func _lagetisch(ort: Vector3) -> void:
	var blech := Stoffe.metall(Color(0.16, 0.17, 0.17), 0.5, 0.7)
	bau.block(ort + Vector3(0, 0.45, 0), Vector3(3.2, 0.9, 2.0), blech, false)
	bau.block(ort + Vector3(0, 0.93, 0), Vector3(3.4, 0.06, 2.2), Stoffe.metall(Color(0.1, 0.1, 0.1), 0.5, 0.6), false, 0.0, false)
	bau.block(ort + Vector3(0, 0.965, 0), Vector3(3.1, 0.01, 1.9), Stoffe.leucht(Color(0.08, 0.3, 0.26), 0.8), false, 0.0, false)
	# Räume der unteren Etage als helle Rahmen, der Schacht rot
	var linie := Stoffe.leucht(Color(0.4, 1.0, 0.8), 1.6)
	var m := 0.027   # Maßstab: Spielmeter -> Tisch
	for raum: Dictionary in BunkerPlan.RAEUME:
		if raum.etage != 0 or raum.get("gang", false):
			continue
		var r: Rect2 = raum.rechteck
		var mitte := ort + Vector3(r.get_center().x * m, 0.975, (r.get_center().y + 22.0) * m)
		for seite in [-1.0, 1.0]:
			bau.block(mitte + Vector3(0, 0, seite * r.size.y * m / 2.0), Vector3(r.size.x * m, 0.006, 0.02), linie, false, 0.0, false)
			bau.block(mitte + Vector3(seite * r.size.x * m / 2.0, 0, 0), Vector3(0.02, 0.006, r.size.y * m), linie, false, 0.0, false)
	bau.block(ort + Vector3(BunkerPlan.SCHACHT.x * m, 0.98, (BunkerPlan.SCHACHT.z + 22.0) * m), Vector3(0.09, 0.008, 0.09), Stoffe.leucht(Color(1.0, 0.25, 0.1), 2.5), false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, ort + Vector3(0, 0.5, 0)), Vector3(3.4, 1.0, 2.2))


# --- Archiv: Regalgassen, Aktenschränke, Lesetisch. Dunkel und verwinkelt ---------------------------

func _archiv() -> void:
	_in("archiv")
	var b := _r.size.x
	# Regalgassen quer durch den Raum (Regale stehen längs z), dazwischen Gänge zum Schleichen
	for rx in [3.6, 6.8, 10.0, 13.2]:
		for rz in [3.5, 5.95, 11.0, 13.45]:
			if rx > 13.0 and rz > 9.0:
				continue   # Leseecke
			if absf(rz - 5.95) < 0.1 and rx < 5.0:
				continue   # umgestürzt
			_aktenregal(_ort(rx, 0, rz))
	# umgestürztes Regal lehnt am nächsten, davor verstreute Kisten
	bau.block(_ort(4.3, 1.1, 5.95), Vector3(0.5, 2.6, 2.4), Stoffe.metall(Color(0.2, 0.2, 0.19), 0.6, 0.6), false, 0.0).rotation_degrees.z = -32.0
	bau.kollision(Transform3D(Basis.IDENTITY, _ort(4.5, 0.9, 5.95)), Vector3(1.6, 1.8, 2.4))
	bau.modell(FABRIK + "box-small.glb", _ort(5.6, 0, 5.2), 30.0, 1.0, false)
	bau.modell(FABRIK + "box-wide.glb", _ort(5.4, 0, 6.6), -20.0, 1.0, false)
	# Aktenschränke an der Westwand, Leseecke mit Tisch und Sofa im Südosten
	for sz in [2.0, 2.75, 3.5, 11.5, 12.25]:
		bau.modell(STATION + "container-tall.glb", _ort(0.55, 0, sz), 90.0, 1.9)
	_tisch(_ort(-3.6, 0, -4.4), 0.0, [STATION + "computer.glb"])
	bau.modell(STATION + "chair.glb", _ort(-3.4, 0, -3.2), 170.0, 1.7, false)
	bau.modell(PROPS + "couch.gltf", _ort(-4.0, 0, -1.0), 180.0, 1.3)
	_palette(_ort(-2.2, 0, 2.2), 15.0)
	bau.modell(PROPS + "trashbag_1.gltf", _ort(1.0, 0, -1.0), 60.0, 1.2)
	bau.modell(PROPS + "blood_2.gltf", _ort(9.2, 0, 8.6), 200.0, 1.0, false)
	_brett(_ort(b / 2.0, 1.7, 0.001), Vector3(0, 0, 1))
	_schild("ARCHIV", _ort(-0.03, 3.3, 4.0), Vector3(-1, 0, 0), 0.01, Color(0.85, 0.8, 0.68, 0.75))
	_schild("AKTEN NUR GEGEN UNTERSCHRIFT", _ort(-0.03, 2.8, 4.0), Vector3(-1, 0, 0), 0.004, Color(0.9, 0.86, 0.7, 0.7))
	for gi in 4:
		_schild(["A", "B", "C", "D"][gi], _ort(3.6 + gi * 3.2, 2.05, 2.26), Vector3(0, 0, -1), 0.005, Color(0.9, 0.82, 0.55, 0.85))
	# Licht: drei Hängelampen über den Quergängen, sonst Schatten zwischen den Regalen
	licht.haengelampe(_ort(8.4, 3.5, 8.5), true, false, 7.5, 58.0)
	licht.haengelampe(_ort(-4.0, 3.5, -3.6), false, false, 6.5, 54.0)
	licht.haengelampe(_ort(-5.0, 3.5, 1.4), false, true, 6.5, 54.0)
	licht.notlampe(_ort(0.07, 2.6, 6.0), Vector3(1, 0, 0))
	licht.notlampe(_ort(12.0, 2.6, -0.07), Vector3(0, 0, -1), true)
	_rohr(_ort(0, 3.6, 0.6), _ort(-0.001, 3.6, 0.6), 0.1)
	_kabelbahn(_ort(-0.6, 3.7, 0), _ort(-0.6, 3.7, -0.001))


## Aktenregal: 2,2 m hoch, vier Böden mit Ordnerreihen (bunte Rücken), läuft längs z.
func _aktenregal(ort: Vector3) -> void:
	var blech := Stoffe.metall(Color(0.2, 0.2, 0.19), 0.6, 0.6)
	for z in [-1.2, 1.2]:
		bau.block(ort + Vector3(0, 1.15, z), Vector3(0.5, 2.3, 0.05), blech, false)
	var farben := [Color(0.3, 0.26, 0.2), Color(0.2, 0.25, 0.22), Color(0.34, 0.2, 0.16), Color(0.42, 0.4, 0.34)]
	for i in 4:
		var y := 0.1 + i * 0.55
		bau.block(ort + Vector3(0, y, 0), Vector3(0.5, 0.04, 2.4), blech, false, 0.0, false)
		var z := -1.1
		while z < 1.0:
			var laenge := _zufall.randf_range(0.3, 0.7)
			if _zufall.randf() < 0.8:
				bau.block(ort + Vector3(0, y + 0.19, z + laenge / 2.0), Vector3(0.36, _zufall.randf_range(0.26, 0.34), laenge - 0.04),
					Stoffe.farbe(farben[_zufall.randi() % farben.size()], 0.85), false, 0.0, false)
			z += laenge
	bau.block(ort + Vector3(0, 2.3, 0), Vector3(0.5, 0.04, 2.4), blech, false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, ort + Vector3(0, 1.15, 0)), Vector3(0.5, 2.3, 2.45))


func _geraeusche_oben() -> void:
	var tropfen := []
	for n in ["drip1", "drip3"]:
		tropfen.append(load(KLANG + n + ".ogg"))
	var h := Vector3(0, BunkerPlan.ETAGE_HOEHE + 3.0, 0)
	bunker.umgebungsgeraeusch(tropfen, [BunkerPlan.SCHACHT + h, Vector3(-25, 0, 10) + h, Vector3(-5, 0, -12) + h], Vector2(3.0, 8.0), -12.0)
	var rechner := [load(KLANG + "computerNoise_000.ogg"), load(KLANG + "computerNoise_001.ogg")]
	bunker.umgebungsgeraeusch(rechner, [Vector3(-8, 0, -14) + h, Vector3(5, 0, -12) + h], Vector2(3.0, 8.0), -18.0, true)
