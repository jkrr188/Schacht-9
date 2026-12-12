class_name Fundort
extends Grubenbau
## Der Alte Stollen hinter dem Lazarett und an seinem Ende der Fundort: Hier schlug 1961 ein Hauer die erste Ader an.
## Kein Strom, kein Beton: Türstöcke aus Holz, Versturz, und je tiefer man kommt, desto mehr Kristalle im Fels. Die
## Kaverne leuchtet nur aus sich selbst und von den Kerzen am Schrein der heiligen Barbara. Der Hauer sitzt noch da.
## Fundort 19,6 × 14 m, 5 m hoch; einziger Zugang im Süden (Alter Stollen, 9,8–14 m ab West).

const KERZE := Color(1.0, 0.68, 0.32)
const RITZ := Color(0.82, 0.8, 0.74, 0.7)


func alles() -> void:
	_alter_stollen()
	_in("fundort")
	_felswaende(0.85, Bunker.FELS_ALT)
	_kaverne()
	_schrein()
	_hauer()


## Der Weg dorthin: Versturz am Knick, Warnungen, die ersten kleinen Drusen an den Wänden.
func _alter_stollen() -> void:
	var fels := {"fels": Stoffe.fels(Bunker.FELS_ALT)}
	_in("stollen_alt_1")
	_req("geroell_1", _ort(5.2, 0, 0.9), 20.0, fels, true, Vector3.ONE, AABB(Vector3(-1.1, 0, -0.8), Vector3(2.2, 0.6, 1.6)))
	_schild("ALTER MANN · BETRETEN VERBOTEN", _ort(-2.4, 2.1, 0.06), Vector3(0, 0, 1), 0.0042, Color(0.8, 0.14, 0.1, 0.9), "email")
	bau.block(_ort(-2.4, 2.1, 0.035), Vector3(2.6, 0.5, 0.04), Stoffe.holz(Color(0.3, 0.22, 0.14), 0.8), false, 0.0, false)
	_kristall("kristall_wand", _wand("s", 9.6, 1.1), 180.0, 0.7, KRISTALL, 0.5, 4.5)
	_kristall("kristall_1", _ort(1.2, 0, -0.7), 40.0, 0.8, KRISTALL, 0.5, 4.5)
	_in("stollen_alt_2")
	_req("geroell_2", _ort(0.9, 0, -3.2), 80.0, fels, true, Vector3(0.7, 0.8, 0.7), AABB(Vector3(-1.7, 0, -1.2), Vector3(3.4, 1.2, 2.4)))
	_kristall("kristall_wand", _wand("w", 13.4, 1.4), 90.0, 0.9, KRISTALL, 0.6, 5.0)
	_kristall("kristall_wand", _wand("o", 8.6, 0.8), -90.0, 1.1, KRISTALL, 0.7, 5.0)
	_kristall("kristall_2", _ort(0.8, 0, 3.4), 10.0, 0.7, KRISTALL, 0.8, 5.5)
	_kristall("kristall_wand", _wand("w", 4.2, 1.8), 90.0, 1.2, KRISTALL, 0.8, 5.5)
	_schild("ES WIRD HELLER, JE TIEFER MAN GEHT", _wand("o", 14.8, 1.5) + Vector3(-0.05, 0, 0), Vector3(-1, 0, 0), 0.003, RITZ, "ritz")
	_req("felsspalt", _wand("o", 4.6), -90.0, fels, false)
	var tropfen := []
	for n: String in ["drip1", "drip2", "drip3", "drip4"]:
		tropfen.append(load(KLANG + n + ".ogg"))
	bunker.umgebungsgeraeusch(tropfen, [_ort(2.0, 2.5, 4.0), _ort(2.0, 2.5, 15.0)], Vector2(2.0, 6.0), -10.0)


## Die Kaverne: die große Druse auf dem Versturz, Wanddrusen, Stempel aus Grubenholz, ein umgekippter Hunt.
func _kaverne() -> void:
	var h: float = _raum.hoehe
	var fels := {"fels": Stoffe.fels(Bunker.FELS_ALT)}
	# Die erste Ader: große Druse im Nordwesten, um sie herum kleinere
	var ader := _ort(6.0, 0, 4.2)
	_req("geroell_2", ader, 15.0, fels, true, Vector3.ONE, AABB(Vector3(-1.7, 0, -1.2), Vector3(3.4, 1.0, 2.4)))
	_kristall("kristall_3", ader + Vector3(0.2, 0.5, -0.2), 30.0, 1.5, KRISTALL, 2.6, 13.0)
	_kristall("kristall_2", ader + Vector3(-2.4, 0, 1.0), 110.0, 1.0, KRISTALL, 0.9, 6.0)
	_kristall("kristall_1", ader + Vector3(2.3, 0, -1.2), 200.0, 1.3, KRISTALL, 0.6, 5.0)
	_kristall("kristall_1", ader + Vector3(1.4, 0, 1.9), 300.0, 0.9)
	bunker.anker["erste_ader"] = ader
	for w: Array in [["n", 3.4, 1.6, 1.4], ["n", 9.4, 2.6, 1.0], ["n", 15.4, 1.2, 1.3], ["w", 3.4, 2.2, 1.2], ["w", 10.4, 1.0, 0.9], ["o", 3.6, 1.9, 1.1]]:
		var seite: String = w[0]
		_kristall("kristall_wand", _wand(seite, w[1], w[2]) + _normale(seite) * 0.35, _dreh(_normale(seite)), w[3], KRISTALL, 0.7, 5.5)
	_kristall("kristall_2", _ort(16.4, 0, 2.6), 60.0, 1.1, KRISTALL, 1.0, 6.5)
	_req("geroell_1", _ort(17.6, 0, 11.6), 140.0, fels, true, Vector3.ONE, AABB(Vector3(-1.1, 0, -0.8), Vector3(2.2, 0.6, 1.6)))
	_req("geroell_1", _ort(2.2, 0, 12.2), 10.0, fels, true, Vector3.ONE, AABB(Vector3(-1.1, 0, -0.8), Vector3(2.2, 0.6, 1.6)))
	# Stempel: einzelne Stützen aus Grubenholz unter der Firste, zwei davon geknickt
	var holz := Stoffe.holz(Color(0.2, 0.14, 0.09), 0.85)
	for p: Array in [[9.4, 9.6, 0.0], [13.6, 5.0, 0.0], [3.6, 8.0, 0.0], [15.6, 9.0, 7.0], [10.4, 2.6, -5.0]]:
		var fuss := _ort(p[0], 0, p[1])
		var stempel := bau.zylinder(fuss + Vector3(0, h / 2.0, 0), 0.13, h, holz, Vector3.UP, true, 8)
		stempel.rotation_degrees.z = p[2]
		bau.block(fuss + Vector3(0, h - 0.06, 0), Vector3(0.7, 0.1, 0.3), holz, false, p[0] * 20.0, false)
	_req("tuerstock", _ort(11.9, 0, -0.35), 0.0, {}, false, Vector3(4.0 / 4.72, (h - 0.4) / 3.6, 1.0))
	# Umgekippter Hunt mit dem letzten Fördergut
	var hunt := _ort(14.6, 0, 6.6)
	_req("hunt", hunt, 35.0, {}, true, Vector3.ONE, AABB(Vector3(-0.6, 0, -0.9), Vector3(1.2, 1.1, 1.8)))
	_kristall("kristall_1", hunt + Vector3(0, 0.75, 0), 0.0, 0.6, KRISTALL, 0.5, 3.5)
	# Der Kristall singt leise, auch ohne Strom
	var singen := AudioStreamPlayer3D.new()
	singen.position = ader + Vector3(0, 1.6, 0)
	singen.stream = Klang.schleife(KLANG + "forceField_000.ogg")
	singen.volume_db = -17.0
	singen.pitch_scale = 1.7
	singen.unit_size = 4.0
	singen.max_distance = 20.0
	singen.bus = &"Raum"
	singen.autoplay = true
	bunker.add_child(singen)
	_schild("3. 3. 1961 · HIER SANG ES ZUERST", _wand("n", 11.2, 4.1) + Vector3(0, 0, 0.5), Vector3(0, 0, 1), 0.005, RITZ, "ritz")


## Schrein der heiligen Barbara an der Ostwand: Kerzen, die nie ausgingen, Marken derer, die blieben.
func _schrein() -> void:
	var stein := Stoffe.fels(Bunker.FELS_ALT.lightened(0.08))
	var wand := _wand("o", 9.0)
	bau.block(wand + Vector3(-0.35, 0.45, 0), Vector3(0.7, 0.9, 1.6), stein, true)
	_req("barbaraschrein", wand + Vector3(-0.02, 1.25, 0), -90.0, {"leucht-flamme": Stoffe.leucht(KERZE, 3.0)}, false)
	var flamme := {"leucht-flamme": Stoffe.leucht(KERZE, 3.0)}
	_req("kerzen", wand + Vector3(-0.38, 0.9, -0.5), -90.0, flamme, false)
	_req("kerzen", wand + Vector3(-0.42, 0.9, 0.52), -70.0, flamme, false)
	_req("kerzen", wand + Vector3(-1.1, 0.0, 0.1), -100.0, flamme, false)
	_schein(wand + Vector3(-0.8, 1.3, 0), KERZE, 1.3, 6.0)
	_schild("GLÜCK AUF, UND KOMMT WIEDER", wand + Vector3(-0.05, 2.5, 0), Vector3(-1, 0, 0), 0.0036, RITZ, "ritz")
	# Alter Tisch mit der Sicherung, die der Elektriker hier zurückließ
	var tisch := _ort(-4.0, 0, 4.4)
	bau.block(tisch + Vector3(0, 0.72, 0), Vector3(1.3, 0.06, 0.7), Stoffe.holz(Color(0.3, 0.21, 0.13), 0.8), true, 12.0)
	for x: float in [-0.55, 0.55]:
		bau.block(tisch + Basis(Vector3.UP, deg_to_rad(12.0)) * Vector3(x, 0.35, 0), Vector3(0.08, 0.7, 0.6), Stoffe.holz(Color(0.24, 0.17, 0.1), 0.8), false, 12.0, false)
	bunker.sicherung_auslegen(tisch + Vector3(0.1, 0.77, 0), 30.0)
	_req("kaefiglampe", tisch + Vector3(-0.4, 0.75, 0.05), 0.0, {}, false, Vector3.ONE * 0.6)


## Der Hauer, der die Ader anschlug, sitzt an der Südwand und schaut auf seine Druse. Eine Kerze brennt neben ihm.
func _hauer() -> void:
	var platz := _ort(5.2, 0, -0.9)
	_blockmann(platz + Vector3(0, -0.42, 0), 180.0, Color(0.3, 0.27, 0.22))
	_req("kerzen", platz + Vector3(0.9, 0, -0.3), 160.0, {"leucht-flamme": Stoffe.leucht(KERZE, 3.0)}, false)
	_schein(platz + Vector3(0.9, 0.5, -0.5), KERZE, 0.7, 3.5)
	_schild("WIR HABEN ES GEWECKT", _wand("s", 5.2, 2.4) + Vector3(0, 0, -0.5), Vector3(0, 0, -1), 0.0045, Color(0.75, 0.12, 0.08, 0.85), "hand")
