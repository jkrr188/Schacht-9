class_name Kneipe
extends Koloniebau
## Kneipe „Zum Förderkorb“ (Bereich des alten Archivs) mit Theke, Kegelbahn und Billard, dahinter der Hinterhof der
## Kolonie mit Taubenschlag, Wäscheleinen und dem Kristallbeet (eine Druse, die jede Welle nachwächst).
## Wandel: In Akt II brennt die Kneipe (drei Brandherde, die Spieler und Zombies verbrennen, Rauch unter der Decke), ab
## Akt III ist sie ausgebrannt (Glut, Ruß) und Kristall wächst aus der Kegelbahn; das Beet im Hof wuchert.


func alles() -> void:
	_kneipe()
	_hinterhof()


func _kneipe() -> void:
	_in("kneipe")
	var r := _r
	# Theke an der Nordwand, Hocker davor
	var theke := Vector3(r.position.x + 7.7, _y, r.position.y + 2.0)
	_req("kneipentheke", theke, 0.0, {}, true, Vector3.ONE, AABB(Vector3(-2.6, 0, -2.0), Vector3(5.2, 3.3, 2.0)))
	for i in 5:
		_req("barhocker", theke + Vector3(-2.0 + i * 1.0, 0, 0.55), _zufall.randf_range(-30, 30), {}, false)
	var pils := _neonschrift("PILS", _wand("n", 3.0, 2.6), Vector3.BACK, 0.008, KOHLE)
	var glueck := _neonschrift("GLÜCK AUF", _wand("n", 12.6, 2.7), Vector3.BACK, 0.0052, NEON)
	var w := _wandel()
	if w:
		w.gruppe = "brand"
		var aus := Color(0.12, 0.08, 0.06)
		w.text(pils, ["PILS", "PILS", "PILS"], [KOHLE, Color(1.0, 0.18, 0.05), aus])
		w.text(glueck, ["GLÜCK AUF", "GLÜCK AUF", "GLÜCK AUF"], [NEON, Color(0.4, 0.2, 0.15), aus])
		w.gruppe = ""
	# Kegelbahn an der Südwand, Kegel am Ende in der Raute
	var bahn := Vector3(r.position.x + 0.6, _y, r.end.y - 0.95)
	_req("kegelbahn", bahn, 0.0, {}, true, Vector3.ONE, AABB(Vector3(0, 0, -1.1), Vector3(13.4, 0.4, 1.95)))
	for p: Vector2 in [Vector2(0, 0), Vector2(0.35, 0.35), Vector2(0.35, -0.35), Vector2(0.7, 0.7), Vector2(0.7, 0), Vector2(0.7, -0.7),
			Vector2(1.05, 0.35), Vector2(1.05, -0.35), Vector2(1.4, 0)]:
		_req("kegel", bahn + Vector3(11.7 + p.x * 0.75, 0.1, p.y * 0.75), _zufall.randf_range(0, 360), {}, false)
	_schild("9 HOLZ  ·  ALLE NEUNE", bahn + Vector3(12.4, 2.25, 0.82), Vector3.BACK, 0.0026, Color(1.0, 0.85, 0.5, 0.95), "kreide")
	# Billard an der Ostwand, zwei Tische mit Stühlen
	_req("billardtisch", Vector3(r.end.x - 2.6, _y, r.position.y + 2.4), 90.0)
	for x: float in [r.position.x + 3.6, r.end.x - 3.6]:
		_req("tisch_kantine", Vector3(x, _y, r.end.y - 3.9), 0.0, {}, true, Vector3.ONE, AABB(Vector3(-1.3, 0, -0.5), Vector3(2.6, 0.8, 1.0)))
		for dx in [-0.7, 0.7]:
			for s in [-1.0, 1.0]:
				_req("stuhl", Vector3(x + dx, _y, r.end.y - 3.9 + s * 0.85), (0.0 if s < 0 else 180.0) + _zufall.randf_range(-15, 15), {}, false)
	# Wände: Bilder, Wandleuchten, Grubenlampen
	for t in [3.0, 12.4]:
		_wandleuchte(_wand("w", t), Vector3.RIGHT, t == 3.0)
		_wandleuchte(_wand("o", t), Vector3.LEFT, t == 12.4)
	_req("goldrahmen", _wand("w", 12.6, 1.6) + Vector3(0.03, 0, 0), 90.0, {}, false)
	_req("goldrahmen_quer", _wand("o", 3.2, 1.7) + Vector3(-0.03, 0, 0), -90.0, {}, false)
	_req("lampenregal", _wand("n", 13.8) + Vector3(0, 0, 0.3), 0.0)
	for p: Vector3 in [theke + Vector3(0, 3.9, 0.4), Vector3(r.end.x - 2.6, _y + 3.9, r.position.y + 2.4),
			Vector3(r.position.x + 3.6, _y + 3.9, r.end.y - 3.9), Vector3(r.end.x - 3.6, _y + 3.9, r.end.y - 3.9),
			Vector3(r.position.x + 7.0, _y + 3.9, r.end.y - 1.0)]:
		_hallenlampe(p, p == theke + Vector3(0, 3.9, 0.4), false, 5.5, 62.0)
	_schild("ZUM FÖRDERKORB  ·  SEIT 1921", _wand("o", 7.7, 3.7), Vector3.LEFT, 0.0045, DUNKEL, "schablone")
	_brennt()


## Akt II: Feuer an der Theke, am Billard und an den Tischen (der Weg von der Straße in den Hof bleibt frei), Rauch
## unter der Decke. Ab Akt III Glut und Ruß an denselben Stellen, Kristall wächst aus der Kegelbahn.
func _brennt() -> void:
	var r := _r
	var herde: Array[Vector3] = [Vector3(r.position.x + 3.0, _y, r.position.y + 3.0), Vector3(r.end.x - 2.6, _y, r.position.y + 3.6),
		Vector3(r.position.x + 3.6, _y, r.end.y - 3.4)]
	for i in herde.size():
		_brand(herde[i], 1.25 if i == 0 else 1.05, 2, 2)
		_brand(herde[i], 1.2, 3, 99, true)
	var russ := Stoffe.farbe(Color(0.02, 0.018, 0.016), 1.0)
	var rauch := StandardMaterial3D.new()
	rauch.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rauch.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rauch.albedo_color = Color(0.05, 0.045, 0.04, 0.55)
	rauch.cull_mode = BaseMaterial3D.CULL_DISABLED
	var h: float = _raum.hoehe
	_gruppe("brand")
	_ab_akt(2, 2, func():
		for k in 2:
			var decke := bau.block(_mitte(h - 0.35 - k * 0.45), Vector3(r.size.x - 0.2, 0.02, r.size.y - 0.2), rauch, false, 0.0, false)
			decke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_ab_akt(3, 99, func():
		for p in herde:
			bau.block(p + Vector3(0, 0.006, 0), Vector3(2.6, 0.012, 2.2), russ, false, fposmod(p.x * 31.0, 90.0), false))
	_gruppe("")
	var bahn := Vector3(r.position.x + 0.6, _y, r.end.y - 0.95)
	_kristallbruch(bahn + Vector3(12.1, 0.1, 0.0), 1.15)
	_kristallbruch(bahn + Vector3(6.0, 0.1, 0.0), 0.5, 2)


## Hinterhof: Felshof hinter den Häusern mit Taubenschlag, Waschkessel, Wäscheleinen, Kristallbeet und Bänken.
func _hinterhof() -> void:
	_in("hinterhof")
	var r := _r
	_req("taubenschlag", _ort(-3.2, 0, 3.0), -90.0, {}, true, Vector3.ONE, AABB(Vector3(-1.3, 0, -1.4), Vector3(2.6, 4.6, 2.4)))
	_req("waschkessel", _ort(1.2, 0, 6.0), 90.0)
	for z in [4.5, 8.0]:
		_waesche(_ort(1.0, 2.9, z), _ort(-6.0, 3.0, z + 0.8))
	# Kristallbeet: gemauertes Beet, darin eine Druse, die jede Welle nachwächst (Rohkristalle wie in der Grube)
	var beet := _ort(6.5, 0, -5.0)
	var ziegel := Stoffe.ziegel(Color(0.36, 0.15, 0.1))
	bau.block(beet + Vector3(0, 0.25, 0), Vector3(3.4, 0.5, 2.2), ziegel)
	bau.block(beet + Vector3(0, 0.51, 0), Vector3(3.1, 0.03, 1.9), Stoffe.farbe(Color(0.08, 0.06, 0.05), 1.0), false, 0.0, false)
	_druse(beet + Vector3(0, 0.5, 0), 20.0, 1.0, 1.4, 7.0)
	for k in 4:
		_kristall("kristall_%d" % (1 + k % 3), beet + Vector3(-1.2 + k * 0.8, 0.52, 0.6 * (1 if k % 2 else -1)), k * 70.0, 0.35, KRISTALL, 0.0)
	# das Beet wuchert: ab Akt II sprengt es die Ziegel, in Akt III steht ein Kristallbaum im Hof
	_kristallbruch(beet + Vector3(-2.3, 0, 1.6), 0.7, 2)
	_kristallbruch(beet + Vector3(2.4, 0, -0.4), 1.5)
	_kristallbruch(_ort(0.9, 0, -0.9), 1.1)
	_req("parkbank", _ort(12.5, 0, -1.6), 180.0, {}, true, Vector3.ONE, AABB(Vector3(-0.95, 0, -0.3), Vector3(1.9, 1.0, 0.6)))
	_laterne(_ort(2.5, 0, 12.0), 3.8, 13.0, true)
	_laterne(_ort(-2.0, 0, -2.0), 3.8, 13.0)
	_fuell(_mitte(7.2), 1.0, 18.0)
	for t in [5.0, 15.5]:
		_ausbau(t)
	# Rückseiten der Zechenhäuser an der Westwand (zwischen ihnen der Einstieg bei 12,6 m)
	_haus("zechenhaus", "w", 4.5, "warm")
	_haus("zechenhaus_giebel", "w", 17.4, "fernseh")
	for k in 3:
		_lichterkette(_wand("w", 2.0 + k * 7.0, 7.0) + Vector3(0.6, 0, 0), _wand("o", 5.0 + k * 6.5, 6.6) + Vector3(-0.4, 0, 0), 1.0)
	_felsnasen("s", 3, 6.2)
	_gassenschild("Hinterhof", _wand("o", 4.0) + Vector3(-0.05, 0, 0), Vector3.LEFT)


## Wäscheleine von a nach b mit Laken und Hemden (Stoffstücke ohne Kollision).
func _waesche(a: Vector3, b: Vector3) -> void:
	var paare := _seil(a, b, 0.25, 10)
	_staebe(paare, 0.008, Stoffe.farbe(Color(0.7, 0.68, 0.6), 0.8), 4)
	var farben := [Color(0.82, 0.8, 0.74), Color(0.28, 0.34, 0.5), Color(0.7, 0.62, 0.48), Color(0.5, 0.18, 0.14)]
	var richtung := (b - a).normalized()
	var dreh := rad_to_deg(atan2(richtung.x, richtung.z)) + 90.0
	for i in range(1, paare.size() - 1, 2):
		var p: Vector3 = paare[i][0]
		var gross := Vector3(0.7 if i % 4 == 1 else 0.45, 0.9 if i % 4 == 1 else 0.6, 0.02)
		bau.block(p - Vector3(0, gross.y / 2.0, 0), gross, Stoffe.farbe(farben[(i / 2) % farben.size()], 0.95), false, dreh, false)
