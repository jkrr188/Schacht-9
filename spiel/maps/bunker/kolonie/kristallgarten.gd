class_name Kristallgarten
extends Koloniebau
## Barbaras Kristallgarten (Raumvorrat, Bauplatz der Lichtspiele südlich vom Marktplatz): Die Kolonie zieht hier Kristall
## wie Gemüse. Drei Reihen Hochbeete unter violetten Treiblampen, an jeder Reihe eine Druse (bricht wie in der Grube,
## wächst jede Welle nach), im Süden ein Anlehn-Glashaus mit dem Mutterkristall, Nebelrohre an den Wänden. Am
## Schaltschrank legt man das Treiblicht um (Treiblicht: Drusen sofort reif, einmal je Welle, lockt Zombies).
## Wandel: Akt II Notstrom (die Lampen glühen rot), Akt III wuchert der Kristall aus Beeten und Boden.

const TREIB := Color(0.78, 0.46, 1.0)
const MK_TREIB := [Color(0.78, 0.46, 1.0), Color(1.0, 0.26, 0.12), Color(0.62, 0.36, 1.0)]
## Reihen der Beete (x ab Westwand), je Reihe zwei Beete (Mitte z ab Nordwand); die Druse steht am Nordende
const REIHEN := [4.8, 11.2, 17.6]
const BEETE := [11.5, 17.0]
const HAENGEN := 1.0                  ## so tief unter der Decke hängen die Treiblampen an ihren Stangen


func alles() -> void:
	_in("lichtspiele")
	var r := _r
	var decke: float = float(_raum.hoehe)
	var roehren := leucht("treib", TREIB, 2.6)
	var w := _wandel()
	if w:
		w.stoff(roehren, MK_TREIB, [2.6, 1.6, 3.0], 0.0)
	# Glashaus an der Südwand mit dem Mutterkristall auf den Stufen
	var glashaus := _wand("s", 11.2)
	_req("glashaus", glashaus, 180.0, {}, true, Vector3.ONE, AABB(Vector3(-4.0, 0, 0), Vector3(8.0, 5.0, 3.05)))
	var mutter := glashaus + Vector3(0, 1.05, -1.6)
	_kristall("kristall_1", mutter, 30.0, 1.6, VIOLETT, 1.6, 9.0)
	_kristall("kristall_2", mutter + Vector3(-0.9, -0.25, 0.2), 110.0, 0.8, VIOLETT)
	_kristall("kristall_3", mutter + Vector3(0.9, -0.25, 0.1), 250.0, 0.9, VIOLETT)
	_schild("BARBARAS KRISTALLGARTEN", glashaus + Vector3(0, 5.85, -0.05), Vector3.FORWARD, 0.0058, MESSING, "messing")
	# Beete, Drusen, Lampen
	var tl := Treiblicht.new().aufbauen(bunker, Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), _wand("w", 16.2)), bau.ebene, roehren)
	bau.wurzel.add_child(tl)
	bunker.anker["treiblicht"] = tl
	var keim := Stoffe.kristall(Color(0.25, 0.62, 1.0), 0.55)
	for x: float in REIHEN:
		for z: float in BEETE:
			_req("pflanzbeet", _ort(x, 0, z), 90.0, {"leucht-kristall": keim}, true, Vector3.ONE,
				AABB(Vector3(-2.0, 0, -0.7), Vector3(4.0, 0.75, 1.4)))
			_req("treiblampe", _ort(x, decke - HAENGEN, z), 90.0, {"leucht-treib": roehren}, false)
			for dz: float in [-1.0, 1.0]:
				_rohr(_ort(x, decke, z + dz), _ort(x, decke - HAENGEN, z + dz), 0.012, _dunkel)
			tl.blitz(_ort(x, decke - 2.0, z), bau.ebene)
		tl.drusen.append(_druse(_ort(x, 0, BEETE[0] - 2.35), 180.0, 0.95, 1.2, 6.0))
		for z: float in BEETE:
			var l := _glimmen(_ort(x, decke - HAENGEN - 1.4, z), TREIB, 3.0, 8.0, null, 0.2)
			if w:
				w.licht_faktor(l, MK_TREIB, [1.0, 0.8, 1.4])
	# Schaltschrank des Treiblichts an der Westwand (südlich der Tür zum Bahnhof)
	_req("treibschrank", _wand("w", 16.2), 90.0, {"leucht-treib": roehren}, true, Vector3.ONE, AABB(Vector3(-0.55, 0, 0), Vector3(1.1, 2.0, 0.48)))
	_schild("TREIBLICHT", _wand("w", 16.2, 2.35) + Vector3(0.05, 0, 0), Vector3.RIGHT, 0.0042, Color(0.86, 0.72, 1.0, 0.95), "email")
	# Nebelrohre an Nord-, West- und Ostwand mit Düsen
	var messing := Stoffe.metall(Color(0.62, 0.46, 0.2), 0.35, 0.8)
	var gruen := Stoffe.metall(Color(0.1, 0.2, 0.14), 0.5, 0.4)
	var hoch := 3.6
	_rohr(_ort(0.3, hoch, 0.3), _ort(-0.3, hoch, 0.3), 0.05, gruen)
	_rohr(_ort(0.3, hoch, 0.3), _ort(0.3, hoch, -3.4), 0.05, gruen)
	_rohr(_ort(-0.3, hoch, 0.3), _ort(-0.3, hoch, -3.4), 0.05, gruen)
	for x: float in REIHEN:
		for z: float in BEETE:
			var d := _ort(x, decke - 0.4, z)
			_rohr(Vector3(d.x, _y + decke - 0.05, d.z), d, 0.015, messing)
			tl.duese(d + Vector3(0, -0.1, 0), bau.ebene)
	_rohr(_ort(REIHEN[0], decke - 0.15, BEETE[0]), _ort(REIHEN[2], decke - 0.15, BEETE[0]), 0.035, gruen)
	_rohr(_ort(REIHEN[0], decke - 0.15, BEETE[1]), _ort(REIHEN[2], decke - 0.15, BEETE[1]), 0.035, gruen)
	# Bänke und Wasserkessel am Eingang, Gießplan, Licht
	_req("parkbank", _ort(3.2, 0, 1.0), 0.0, {}, true, Vector3.ONE, AABB(Vector3(-0.9, 0, -0.35), Vector3(1.8, 0.9, 0.7)))
	_req("parkbank", _ort(-3.2, 0, 1.0), 0.0, {}, true, Vector3.ONE, AABB(Vector3(-0.9, 0, -0.35), Vector3(1.8, 0.9, 0.7)))
	_req("waschkessel", _ort(-1.2, 0, -1.4), 0.0)
	_tafel("GIESSPLAN\nMO  REIHE 1\nMI  REIHE 2\nFR  REIHE 3\nSA  BARBARA", _wand("n", 16.8, 1.9), Vector3.BACK, Vector2(1.5, 1.3), 0.003, true)
	_fuell(_mitte(decke - 0.6), 0.7, 22.0, Color(0.7, 0.62, 0.9))
	_kronleuchter(_ort(11.2, decke - 1.2, 3.2), 2.2, 10.0)
	_wandel_garten()


## Wandel: In Akt III wuchert der Kristall aus Beeten und Boden.
func _wandel_garten() -> void:
	for x: float in REIHEN:
		_kristallbruch(_ort(x + 1.3, 0, BEETE[1] + 2.6), 0.9)
	_kristallbruch(_ort(1.2, 0, 20.5), 1.3)
	_kristallbruch(_ort(-1.0, 0, 3.0), 1.0)
	_kristallbruch(_wand("n", 2.0) + Vector3(0, 0, 0.3), 1.1, 3, 0.0, true)
	_kristallbruch(_ort(8.0, 0, 6.0), 0.55, 2)
