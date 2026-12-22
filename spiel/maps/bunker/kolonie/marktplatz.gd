class_name Marktplatz
extends Koloniebau
## Marktplatz der Kolonie (Bereich der alten Grubenwarte): Felshalle 33,6 × 16,8 m, 13 m hoch, in der Mitte die
## Barbara-Kapelle mit der Heiligen davor, ringsum Häuser, Marktstände, Litfaßsäule, Bänke und Laternen. Nach Osten
## die Zechenverwaltung, nach Süden die Glückauf-Lichtspiele, nach Norden die Durchfahrt zum Werkschutz.


func alles() -> void:
	_platz()
	_kapelle()
	_verwaltung()


func _platz() -> void:
	_in("platz")
	# Nordseite (von Westen): Apotheke, Einstieg, Wohnhaus, Giebelhaus, Durchfahrt zum Werkschutz
	_haus("zechenhaus_laden", "n", 3.9, "warm")
	_hausschild("APOTHEKE", "n", 3.9 + 0.35, 3.66, 0.47, 0.007)
	_haus("zechenhaus", "n", 13.3, "fernseh")
	_haus("zechenhaus_giebel", "n", 20.3, "dunkel")
	_haus("hausdurchfahrt", "n", 27.3, "warm")
	_hausschild("WERKSCHUTZ", "n", 27.3, 3.78, 0.38)
	# Südseite: Konsum, Lichtspiele mit Leuchtreklame, Giebelhaus
	_haus("zechenhaus_laden", "s", 9.1, "hell")
	_hausschild("BÄCKEREI", "s", 9.1 - 0.35, 3.66, 0.47, 0.0072)
	_haus("hausdurchfahrt", "s", 18.9, "warm")
	(bunker.anker.umbau as Umbau).aussen("lichtspiele", func(raum: String) -> void:
		_hausschild(Raumvorrat.RAEUME[raum].schild, "s", 18.9, 3.78, 0.38, 0.0062 if raum == "lichtspiele" else 0.0050)
		if raum == "lichtspiele":
			_kinoreklame(_wand("s", 18.9, 5.0))
		else:
			_gartenreklame(_wand("s", 18.9, 5.0)))
	_haus("zechenhaus_giebel", "s", 25.9, "warm")
	# Ostseite: Zechenverwaltung
	_haus("hausdurchfahrt", "o", 7.7, "hell")
	_hausschild("ZECHENVERWALTUNG", "o", 7.7, 3.78, 0.38, 0.0048)
	_uhr(_wand("o", 7.7, 6.6))
	# Marktstände, Litfaßsäule, Bänke
	_req("marktstand", _ort(4.6, 0, 3.3), 0.0, {}, true, Vector3.ONE, AABB(Vector3(-1.45, 0, -0.65), Vector3(2.9, 2.5, 1.3)))
	_req("marktstand", _ort(13.1, 0, 3.3), 0.0, {}, true, Vector3.ONE, AABB(Vector3(-1.45, 0, -0.65), Vector3(2.9, 2.5, 1.3)))
	_req("litfass", _ort(-4.2, 0, -3.2), 0.0, {}, true, Vector3.ONE, AABB(Vector3(-0.7, 0, -0.7), Vector3(1.4, 3.6, 1.4)))
	_req("parkbank", _ort(-7.5, 0, 2.8), 0.0, {}, true, Vector3.ONE, AABB(Vector3(-0.95, 0, -0.3), Vector3(1.9, 1.0, 0.6)))
	_req("parkbank", _ort(25.0, 0, -2.6), 180.0, {}, true, Vector3.ONE, AABB(Vector3(-0.95, 0, -0.3), Vector3(1.9, 1.0, 0.6)))
	# Laternen, Lichterketten von der Kapelle zu den Häusern, Ausbaubögen an den Enden
	for p: Vector2 in [Vector2(3.0, 8.6), Vector2(10.0, 2.2), Vector2(10.0, 14.6), Vector2(24.5, 2.2), Vector2(24.5, 14.6), Vector2(31.4, 8.6)]:
		_laterne(_ort(p.x, 0, p.y), 3.4, 13.0, p == Vector2(10.0, 14.6))
	for x in [6.0, 27.0]:
		_fuell(_ort(x, 10.8, 8.4), 1.1, 22.0)
	var spitze := _ort(16.8 - 3.0, 9.8, 8.4)
	for ziel: Vector3 in [_ort(2.0, 7.4, 0.3), _ort(9.0, 7.4, 0.3), _ort(2.0, 7.4, -0.3), _ort(9.0, 7.4, -0.3),
			_ort(24.0, 7.4, 0.3), _ort(31.0, 7.4, -0.3)]:
		_lichterkette(spitze, ziel, 1.1)
	for t in [3.0, 30.6]:
		_ausbau(t, true)
	_felsnasen("n", 6, 9.4)
	_felsnasen("s", 6, 9.4)
	_gassenschild("Barbaraplatz", _wand("n", 9.8) + Vector3(0, 0, 0.05), Vector3.BACK)
	# Wandel: Rotlicht über der Durchfahrt zum Werkschutz in Akt II, Kristall in den Ecken
	_rotlicht(_wand("n", 27.3, 4.75) + Vector3(0, 0, 0.45), 2, 2)
	_kristallbruch(_ort(0.8, 0, 0.8), 0.7, 2)
	_kristallbruch(_ort(32.8, 0, 15.8), 0.65, 2)
	_kristallbruch(_wand("n", 23.8) + Vector3(0, 0, 0.35), 1.3, 3, 0.0, true)
	_kristallbruch(_ort(1.0, 0, 15.6), 1.2)
	_kristallbruch(_ort(32.6, 0, 0.9), 1.05)


## Leuchtreklame der Glückauf-Lichtspiele über der Durchfahrt: Kasten mit Glühbirnenrand und Schrift.
func _kinoreklame(ort: Vector3) -> void:
	var n := Vector3.FORWARD
	bau.block(ort + n * 0.55, Vector3(5.4, 1.5, 0.3), _dunkel, false, 0.0, false)
	var rot := leucht("kinorot", Color(0.95, 0.16, 0.1), 2.2)
	bau.block(ort + n * 0.71, Vector3(5.2, 1.3, 0.02), rot, false, 0.0, false)
	_schild("GLÜCKAUF", ort + n * 0.73 + Vector3(0, 0.22, 0), n, 0.0085, Color(1.0, 0.94, 0.8, 1.0), "druck").shaded = false
	var unten := _schild("LICHTSPIELE", ort + n * 0.73 + Vector3(0, -0.36, 0), n, 0.0046, Color(1.0, 0.94, 0.8, 1.0), "druck")
	unten.shaded = false
	if _wandel():
		var creme := Color(1.0, 0.94, 0.8, 1.0)
		_wandel().text(unten, ["LICHTSPIELE", "SPÄTVORSTELLUNG", "LETZTE VORSTELLUNG"], [creme, creme, Color(0.92, 0.86, 1.0, 1.0)])
		_wandel().stoff(rot, [Color(0.95, 0.16, 0.1), Color(1.0, 0.1, 0.04), Color(0.45, 0.16, 0.85)], [2.2, 2.6, 2.4], 0.0)
	var lagen := []
	for i in 23:
		lagen.append(Transform3D(Basis.IDENTITY, ort + n * 0.74 + Vector3(-2.6 + i * 5.2 / 22.0, 0.72, 0)))
		lagen.append(Transform3D(Basis.IDENTITY, ort + n * 0.74 + Vector3(-2.6 + i * 5.2 / 22.0, -0.72, 0)))
	_viele_req("boerse_birne", lagen, {"leucht-kette": leucht("kette", Color(1.0, 0.85, 0.5), 3.0)})
	_glimmen(ort + n * 2.0, Color(1.0, 0.4, 0.25), 1.6, 9.0)


## Leuchtschrift des Kristallgartens über der Durchfahrt (statt der Kinoreklame, Raumvorrat): Glaskasten mit violettem
## Rand und Kristallen, die Schrift wechselt mit dem Akt.
func _gartenreklame(ort: Vector3) -> void:
	var n := Vector3.FORWARD
	bau.block(ort + n * 0.55, Vector3(5.4, 1.5, 0.3), _dunkel, false, 0.0, false)
	var grund := leucht("gartenrot", Color(0.22, 0.5, 0.3), 1.2)
	bau.block(ort + n * 0.71, Vector3(5.2, 1.3, 0.02), grund, false, 0.0, false)
	_schild("BARBARAS", ort + n * 0.73 + Vector3(0, 0.26, 0), n, 0.0062, Color(0.92, 1.0, 0.9, 1.0), "druck").shaded = false
	var unten := _schild("KRISTALLGARTEN", ort + n * 0.73 + Vector3(0, -0.3, 0), n, 0.0046, Color(0.92, 1.0, 0.9, 1.0), "druck")
	unten.shaded = false
	if _wandel():
		_wandel().text(unten, ["KRISTALLGARTEN", "TREIBHAUS", "ES BLÜHT"], [Color(0.92, 1.0, 0.9), Color(1.0, 0.86, 0.8), Color(0.9, 0.82, 1.0)])
		_wandel().stoff(grund, [Color(0.22, 0.5, 0.3), Color(0.6, 0.14, 0.08), Color(0.45, 0.2, 0.85)], [1.2, 1.4, 2.0], 0.0)
	var lagen := []
	for i in 23:
		lagen.append(Transform3D(Basis.IDENTITY, ort + n * 0.74 + Vector3(-2.6 + i * 5.2 / 22.0, 0.72, 0)))
		lagen.append(Transform3D(Basis.IDENTITY, ort + n * 0.74 + Vector3(-2.6 + i * 5.2 / 22.0, -0.72, 0)))
	_viele_req("boerse_birne", lagen, {"leucht-kette": leucht("gartenkette", Color(0.78, 0.6, 1.0), 3.0)})
	for s: float in [-1.0, 1.0]:
		_kristall("kristall_wand", ort + n * 0.6 + Vector3(s * 2.9, -0.75, 0), 180.0 + s * 20.0, 0.32, VIOLETT, 0.4, 3.0)
	_glimmen(ort + n * 2.0, Color(0.7, 0.5, 1.0), 1.6, 9.0)


## Uhr über der Verwaltung (zwei Zifferblätter wie in der Lohnhalle, stehen auf 6:12).
func _uhr(ort: Vector3) -> void:
	_req("hallenuhr", ort + Vector3(-0.7, 0.9, 0), 90.0, {"leucht-ziffer": leucht("ziffer", Color(0.95, 0.92, 0.8), 0.9)}, false)


## Barbara-Kapelle in der Mitte des Platzes (Portal nach Westen zur Straße), davor die Heilige mit Kerzen. Die bunten
## Fenster leuchten nach außen.
func _kapelle() -> void:
	_in("platz")
	var mitte := _ort(16.8 + 1.2, 0, 8.4)
	_req("kapelle", mitte, -90.0, {}, true, Vector3.ONE, AABB(Vector3(-3.75, 0, -5.2), Vector3(7.5, 9.0, 11.2)))
	_req("barbara", mitte + Vector3(-7.6, 0, 0), -90.0, {"leucht-laterne": leucht("kerze", Color(1.0, 0.7, 0.35), 2.6)}, true,
		Vector3.ONE, AABB(Vector3(-0.45, 0, -0.5), Vector3(0.9, 2.6, 1.0)))
	var kerzenschein := _glimmen(mitte + Vector3(-8.2, 1.2, 0), Color(1.0, 0.68, 0.32), 1.2, 4.0)
	_strahler(mitte + Vector3(-10.5, 6.5, 0), mitte + Vector3(-7.6, 1.8, 0), 6.0, 22.0, Color(1.0, 0.86, 0.66))
	for s: float in [-1.0, 1.0]:
		for k in 3:
			var x: float = [-2.93, 0.0, 2.93][k]
			var bunt: Color = [Color(0.9, 0.2, 0.1), Color(1.0, 0.65, 0.2), Color(0.2, 0.35, 0.95)][k]
			var fenster := _glimmen(mitte + Vector3(x, 3.4, s * 4.6), bunt, 0.9, 4.5)
			if _wandel():
				_wandel().licht_faktor(fenster, [bunt, bunt, VIOLETT], [1.0, 1.0, 1.6])
	_glimmen(mitte + Vector3(-6.0, 7.2, 0), Color(1.0, 0.65, 0.2), 1.0, 5.0)
	_schild("ST. BARBARA", mitte + Vector3(-5.12, 5.25, 0), Vector3.LEFT, 0.005, MESSING, "messing")
	# Rückseite zur Verwaltung: zwei Spitzfenster aus Buntglas, dazwischen die Gedenktafel mit Grablichtern
	var hinten := mitte + Vector3(5.22, 0, 0)
	for z: float in [-2.1, 2.1]:
		var farbe := Color(0.85, 0.35, 0.15) if z < 0 else Color(0.25, 0.35, 0.9)
		var glas := leucht("kapellfenster_%d" % int(z), farbe, 0.7)
		bau.block(hinten + Vector3(0.02, 3.6, z), Vector3(0.06, 2.6, 0.8), glas, false, 0.0, false)
		bau.block(hinten + Vector3(0.03, 5.05, z), Vector3(0.06, 0.5, 0.5), glas, false, 45.0, false)
		bau.block(hinten + Vector3(0.06, 3.6, z), Vector3(0.05, 2.7, 0.05), Stoffe.farbe(Color(0.06, 0.05, 0.04), 0.8), false, 0.0, false)
		var schein := _glimmen(hinten + Vector3(1.0, 3.6, z), farbe, 0.7, 4.0)
		if _wandel():
			_wandel().stoff(glas, [farbe, farbe, VIOLETT], [0.7, 0.7, 1.6], 0.0)
			_wandel().licht_faktor(schein, [farbe, farbe, VIOLETT], [1.0, 1.0, 1.7])
	_tafel("GLÜCK AUF\nDEN KUMPELN\nVON SCHACHT 9", hinten + Vector3(0.05, 2.1, 0), Vector3.RIGHT, Vector2(1.4, 1.0), 0.003, true)
	var flamme := {"leucht-flamme": Stoffe.leucht(Color(1.0, 0.62, 0.3), 3.0)}
	_req("kerzen", hinten + Vector3(0.4, 0, -0.3), 90.0, flamme, false)
	_req("kerzen", hinten + Vector3(0.45, 0, 0.4), 70.0, flamme, false)
	_glimmen(hinten + Vector3(0.6, 0.6, 0), Color(1.0, 0.4, 0.15), 1.0, 3.5)
	_altar(mitte, kerzenschein)


## Wandel der Kapelle: In Akt II stellt die Kolonie Kerzen zu Füßen der Heiligen auf (Schein wird größer), in Akt III
## wird sie zum Kristallaltar: Kristalle wachsen um die Heilige, violettes Licht fällt aus den Fenstern.
func _altar(mitte: Vector3, kerzenschein: OmniLight3D) -> void:
	var w := _wandel()
	if w == null:
		return
	var heilige := mitte + Vector3(-7.6, 0, 0)
	var flamme := {"leucht-flamme": Stoffe.leucht(Color(1.0, 0.62, 0.3), 3.0)}
	_ab_akt(2, 99, func():
		for k in 6:
			var winkel := deg_to_rad(-70.0 + k * 28.0)
			_req("kerzen", heilige + Vector3(-cos(winkel) * 1.05, 0, sin(winkel) * 1.05), k * 53.0, flamme, false))
	w.licht_faktor(kerzenschein, [Color(1.0, 0.68, 0.32), Color(1.0, 0.6, 0.26), VIOLETT], [1.0, 1.8, 1.6])
	for z: float in [-1.15, 1.15]:
		_kristallbruch(heilige + Vector3(0.35, 0, z), 0.95, 3, 90.0 if z > 0 else 270.0)
	_kristallbruch(heilige + Vector3(1.4, 0, 0), 1.35, 3, 270.0, true)


## Zechenverwaltung: Büro des Steigers mit Schreibtischen, Aktenschränken, Grubenbild und Kartentisch.
func _verwaltung() -> void:
	_in("verwaltung")
	var r := _r
	_req("schreibtisch_chef", _ort(-3.2, 0, 4.0), -90.0)
	_req("sessel", _ort(-1.9, 0, 4.0), -90.0, {}, false)
	for z in [8.0, 12.5, 17.0]:
		_req("schreibtisch", _ort(5.2, 0, z), 90.0)
		_req("stuhl", _ort(4.3, 0, z), 90.0, {}, false)
	for t in [1.5, 3.0, 4.5, 6.0]:
		_req("aktenschrank", _wand("n", t) + Vector3(0, 0, 0.35), 0.0)
	_req("grubenbild", _wand("o", 6.0) + Vector3(-0.05, 0, 0), -90.0, {}, false, Vector3.ONE * 0.6)
	_req("standuhr", _wand("s", 2.0) + Vector3(0, 0, -0.3), 180.0)
	_req("planschrank", _wand("s", 8.0) + Vector3(0, 0, -0.45), 180.0)
	for z in [5.0, 13.0, 19.0]:
		_hallenlampe(Vector3(r.get_center().x, _y + 4.6, r.position.y + z), z == 13.0, false, 5.0)
	_tafel("FÖRDERUNG\nSOLL  1200 t\nIST     0 t", _wand("o", 18.5, 1.9), Vector3.LEFT, Vector2(1.6, 1.1), 0.003, true)
