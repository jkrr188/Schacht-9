class_name Barbarastrasse
extends Koloniebau
## Barbarastraße, die Hauptstraße der Kolonie (Bereich der alten Lohnhalle): Felshalle 16,8 × 35 m, an beiden Wänden
## Zechenhäuser, unten Durchfahrten zum Lohnbüro und zur Kneipe „Zum Förderkorb“, Gaslaternen, Lichterketten,
## Trinkhalle an der Ecke zum Marktplatz, das Gleis vom Depot bis in den Bahnhof und über allem das Zeichen von
## Schacht 09. Dazu das Bahnhofsportal, das Lohnbüro (baut der Umbau auf seinen Bauplatz) und die Hintergasse.


const HAUSNAMEN := {"lohnbuero": 0.0062, "schaltwarte": 0.0056}   ## Schriftgröße über der Durchfahrt (sonst 0,0046)


func alles() -> void:
	_strasse()
	_portal()
	_gasse()


func _strasse() -> void:
	_in("strasse")
	# Westseite (von Norden): Durchfahrt zum Lohnbüro, Giebelhaus, Durchfahrt zur Kneipe, Laden
	_haus("hausdurchfahrt", "w", 7.7, "dunkel")
	(bunker.anker.umbau as Umbau).aussen("lohnbuero", func(raum: String) -> void:
		_hausschild(Raumvorrat.RAEUME[raum].schild, "w", 7.7, 3.76, 0.6, HAUSNAMEN.get(raum, 0.0046))
		if raum == "schaltwarte":
			Schaltwarte.new(bunker).strassenfallen())
	_haus("zechenhaus_giebel", "w", 14.7, "warm")
	_haus("hausdurchfahrt", "w", 23.1, "hell")
	_hausschild("ZUM FÖRDERKORB", "w", 23.1, 3.76, 0.6, 0.0056)
	_schildkasten(_wand("w", 23.1, 5.5) + Vector3(0.52, 0, 0), Vector3.RIGHT, Vector2(4.0, 1.15))
	var kneipe := _neonschrift("KNEIPE", _wand("w", 23.1, 5.5) + Vector3(0.6, 0, 0), Vector3.RIGHT, 0.009, KOHLE)
	_haus("zechenhaus_laden", "w", 30.1, "fernseh")
	_hausschild("KONSUM", "w", 30.1 + 0.35, 3.66, 0.47, 0.0075)
	# Ostseite: Wohnhaus, Gasse mit Einstieg, Kolonialwaren; an der Ecke zum Platz die Trinkhalle
	_haus("zechenhaus", "o", 3.5, "warm")
	_haus("zechenhaus_laden", "o", 13.3, "hell")
	_hausschild("KOLONIALWAREN", "o", 13.3 + 0.35, 3.66, 0.47, 0.0052)
	var bude := _wand("o", 18.4) + Vector3(-1.45, 0, 0)
	var auslage := leucht("auslage", Color(1.0, 0.82, 0.58), 1.6)
	_auslage_wandeln(auslage)
	_req("trinkhalle", bude, -90.0, {"leucht-auslage": auslage}, true, Vector3.ONE,
		AABB(Vector3(-1.7, 0, -1.4), Vector3(3.4, 3.4, 2.8)))
	_schild("TRINKHALLE", bude + Vector3(-1.48, 3.38, 0), Vector3.LEFT, 0.0042, Color(1.0, 0.85, 0.5, 0.95), "messing")
	_glimmen(bude + Vector3(-2.2, 1.8, 0), Color(1.0, 0.8, 0.5), 1.4, 6.0)
	# Nordwand zwischen Depot und Rüstwerk: das Zeichen von Schacht 09
	var zeichen := _wand("n", 8.4, 5.2)
	_req("zeichen09", zeichen + Vector3(0, -1.3, 0.02), 0.0, {"leucht-neon": leucht("neon", NEON, 3.2), "leucht-glut": leucht("glut", KOHLE, 3.0)}, false)
	_glimmen(zeichen + Vector3(0, 0, 1.6), NEON, 2.2, 12.0)
	_neonschrift("ZECHENKOLONIE  SCHACHT 09", zeichen + Vector3(0, -1.95, 0.55), Vector3.BACK, 0.0068, NEON, false)
	var gruss := _neonschrift("GLÜCK AUF", zeichen + Vector3(0, 1.75, 0.02), Vector3.BACK, 0.0058, KOHLE, false)
	# Südwand neben dem Bahnhofsportal: ein Wohnhaus
	_haus("zechenhaus", "s", 13.3, "dunkel")
	_gassenschild("Barbarastraße", _wand("o", 7.4) + Vector3(-0.45, 0, 0), Vector3.LEFT)
	_gassenschild("Barbarastraße", _wand("w", 18.9) + Vector3(0.45, 0, 0), Vector3.RIGHT)
	# Gaslaternen an beiden Seiten, Lichterketten im Zickzack, Ausbaubögen unter dem Fels
	for p: Vector2 in [Vector2(-6.9, -35.5), Vector2(-6.9, -26.9), Vector2(-6.9, -11.0), Vector2(6.9, -36.0), Vector2(6.9, -25.4)]:
		_laterne(Vector3(p.x, _y, p.y), 3.4, 13.0, p.y == -26.9)
	_laterne(Vector3(-2.6, _y, -6.2), 3.0, 11.0)
	for z in [-34.0, -22.0, -10.0]:
		_fuell(Vector3(0, _y + 9.4, z))
	for z: Array in [[-37.5, -32.5], [-28.0, -23.0], [-18.6, -21.0]]:
		_lichterkette(Vector3(_r.position.x + 0.5, _y + 7.0, z[0]), Vector3(_r.end.x - 0.5, _y + 7.0, z[1]), 0.9)
	for t in [5.5, 15.0, 24.5, 33.5]:
		_ausbau(t)
	_felsnasen("w", 4, 9.1)
	_felsnasen("o", 3, 9.1)
	# Bordsteine und Rinnen, das alte Gleis in der Mitte
	var bord := Stoffe.beton(Color(0.36, 0.35, 0.33), 0.9, 0.3)
	var rinne := Stoffe.farbe(Color(0.06, 0.06, 0.06), 0.4)
	for x: float in [-5.4, 5.4]:
		bau.block(Vector3(x, _y + 0.03, _r.get_center().y), Vector3(0.28, 0.06, _r.size.y - 0.2), bord, false, 0.0, false)
		bau.block(Vector3(x - signf(x) * 0.3, _y + 0.006, _r.get_center().y), Vector3(0.3, 0.012, _r.size.y - 0.2), rinne, false, 0.0, false)
	_gleisstueck(Vector3(-1.4, _y, _r.position.y + 0.4), Vector3(-1.4, _y, _r.end.y - 0.2))
	_strasse_wandel(kneipe, gruss)


## Wandel der Straße: In Akt II brennt die Kneipe (Rundumleuchte über der Durchfahrt, die Leuchtschrift zuckt nur noch),
## der Gruß über dem Zeichen 09 wird zur Losung des Akts; ab Akt II keimt Kristall in den Rinnen, in Akt III bricht er
## mannshoch durchs Pflaster.
func _strasse_wandel(kneipe: Label3D, gruss: Label3D) -> void:
	var w := _wandel()
	if w == null:
		return
	w.text(kneipe, ["KNEIPE", "KNEIPE", "KNEIPE"], [KOHLE, Color(1.0, 0.2, 0.06), Color(0.16, 0.1, 0.08)])
	w.text(gruss, ["GLÜCK AUF", "SCHICHT HÄLT", "ES WÄCHST"], [KOHLE, Color(1.0, 0.24, 0.08), VIOLETT])
	_rotlicht(_wand("w", 23.1, 4.75) + Vector3(0.45, 0, 0), 2, 2)
	_rotlicht(_wand("n", 3.0, 6.2) + Vector3(0, 0, 0.4), 2, 2, 7.0)
	_kristallbruch(Vector3(5.1, _y, -33.0), 0.6, 2)
	_kristallbruch(Vector3(-5.1, _y, -17.4), 0.55, 2)
	_kristallbruch(Vector3(5.0, _y, -23.8), 1.3)
	_kristallbruch(Vector3(-5.0, _y, -31.0), 1.45)
	_kristallbruch(Vector3(-5.2, _y, -8.6), 1.1)
	_kristallbruch(_wand("n", 1.6) + Vector3(0, 0, 0.3), 1.2, 3, 0.0, true)
	_kristallbruch(_wand("o", 24.2) + Vector3(-0.3, 0, 0), 1.0, 3, -90.0, true)


## Bahnhofsportal: kurzer Torbogen vom Bahnhof in die Straße, mit Schild und zwei Laternen.
func _portal() -> void:
	_in("portal")
	var mitte := _mitte()
	var stein := Stoffe.beton(Color(0.5, 0.44, 0.34), 0.85, 0.3)
	for s: float in [-1.0, 1.0]:
		bau.block(mitte + Vector3(s * (_r.size.x / 2.0 - 0.2), 2.6, 0), Vector3(0.4, 5.2, _r.size.y + 0.1), stein, false, 0.0, false)
	bau.block(mitte + Vector3(0, 5.55, 0), Vector3(_r.size.x + 0.2, 0.7, _r.size.y + 0.2), stein, false, 0.0, false)
	_schild("BAHNHOF SCHACHT 9", mitte + Vector3(0, 5.55, -_r.size.y / 2.0 - 0.12), Vector3.FORWARD, 0.0062, MESSING, "messing")
	_schild("BARBARASTRASSE", mitte + Vector3(0, 5.55, _r.size.y / 2.0 + 0.12), Vector3.BACK, 0.0062, MESSING, "messing")


## Lohnbüro hinter der ersten Durchfahrt: Schalter mit Glas, Lohntüten, Tresor, Wartebank.
func lohnbuero() -> void:
	_in("lohnbuero")
	var r := _r
	# Schalterwand mit drei Schaltern quer durch den Raum, dahinter die Kasse
	var x := r.position.x + 5.0
	for i in 3:
		_req("lohnschalter", Vector3(x, _y, r.position.y + 2.4 + i * 3.4), 90.0, {"leucht-banker": leucht("banker", Color(0.3, 0.9, 0.5), 1.4)})
		_glimmen(Vector3(x + 1.6, _y + 2.2, r.position.y + 2.4 + i * 3.4), Color(0.55, 1.0, 0.7), 0.7, 4.5)
	_req("tresortuer", _wand("w", 6.3), 90.0, {}, true)
	_req("aktenschrank", _wand("n", 2.0) + Vector3(0, 0, 0.35), 0.0)
	_req("aktenschrank", _wand("n", 3.4) + Vector3(0, 0, 0.35), 0.0)
	_req("hallenbank", Vector3(r.end.x - 2.0, _y, r.position.y + 10.8), -90.0)
	_req("markenschrank", _wand("s", 12.0) + Vector3(0, 0, -0.3), 180.0)
	_tafel("LOHNTAG\nFREITAG 14 UHR\nNUR MIT MARKE", _wand("o", 10.6, 1.9), Vector3.LEFT, Vector2(1.6, 1.1), 0.003, true)
	_kronleuchter(_mitte(4.1), 3.2, 13.0, true)
	_schild("LOHNBÜRO", _wand("o", 2.2, 3.4), Vector3.LEFT, 0.006, DUNKEL, "schablone")


## Hintergasse: schmale Felsgasse hinter den Häusern, Rohre, Dampf, eine Laterne am Ende, Leinen mit Wäsche.
func _gasse() -> void:
	_in("gasse")
	var r := _r
	var mitte := _mitte()
	for t in [4.0, 13.0, 22.0, 31.0]:
		_ausbau(t)
	# Rohre an der Ostwand (über Kopf, damit der Weg frei bleibt)
	var rost := Stoffe.metall(Color(0.3, 0.2, 0.14), 0.7, 0.6)
	for k in 3:
		_rohr(Vector3(r.end.x - 0.35 - k * 0.32, _y + 3.6 + k * 0.4, r.position.y + 0.5), Vector3(r.end.x - 0.35 - k * 0.32, _y + 3.6 + k * 0.4, r.end.y - 0.5), 0.12 - k * 0.025, rost)
	for t in [6.0, 27.0, 32.5]:
		_req("waschkessel", _wand("w", t) + Vector3(0.75, 0, 0), 90.0)
	for z in [-34.0, -24.0, -14.0]:
		_lichterkette(Vector3(r.position.x + 0.3, _y + 5.2, z), Vector3(r.end.x - 0.3, _y + 5.4, z + 1.5), 0.6)
	_laterne(Vector3(mitte.x + 2.2, _y, r.position.y + 9.5), 2.6, 10.0, false, true)
	_laterne(Vector3(mitte.x - 2.2, _y, r.end.y - 6.0), 2.6, 10.0)
	_fuell(_mitte(7.5), 0.9, 18.0)
	_gassenschild("Hintergasse", _wand("o", 3.0) + Vector3(-0.05, 0, 0), Vector3.LEFT)
	_felsnasen("w", 5, 6.5)
	_kristallbruch(_wand("w", 9.0) + Vector3(0.35, 0, 0), 0.6, 2, 90.0, true)
	_kristallbruch(_wand("w", 19.5) + Vector3(0.35, 0, 0), 1.25, 3, 90.0, true)
	_kristallbruch(_wand("o", 28.5) + Vector3(-0.35, 0, 0), 0.9, 3, -90.0, true)
