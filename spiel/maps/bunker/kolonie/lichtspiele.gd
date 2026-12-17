class_name Lichtspiele
extends Koloniebau
## Glückauf-Lichtspiele (Bereich der alten Fernmeldezentrale): Kinosaal 22,4 × 25,2 m mit Bühne und Leinwand im Süden,
## auf der ein alter Film läuft (Kinoleinwand), zwölf Sitzreihen in zwei Blöcken, Projektor im Norden, dessen Kegel
## durch den Saal fällt, Wandleuchten und grüne Notausgänge.


func alles() -> void:
	_in("lichtspiele")
	var r := _r
	var mitte_x := r.position.x + 11.2
	var buehne := Vector3(mitte_x, _y, r.end.y)
	_req("kinobuehne", buehne, 180.0, {}, true, Vector3.ONE, AABB(Vector3(-5.5, 0, 0), Vector3(11.0, 0.9, 1.85)))
	# Leinwand mit Film in der Öffnung der Bühne (8,0 × 3,6 m, Unterkante 1,1 m)
	var leinwand := Kinoleinwand.new().bauen(8.0, 3.6, bau.ebene)
	leinwand.position = buehne + Vector3(0, 2.9, -0.16)
	leinwand.rotation.y = PI
	var ziel := leinwand.position
	var projektor := Vector3(mitte_x + 6.0, _y + 2.9, r.position.y + 2.2)   # neben dem Eingang, der frei bleibt
	leinwand.licht = _strahler(projektor + Vector3(0, 1.1, -0.5), ziel, 5.0, 14.0, Color(1.0, 0.95, 0.82), false)
	leinwand.schein = _glimmen(ziel + Vector3(0, -0.4, -3.0), Color(0.9, 0.88, 0.8), 1.4, 14.0)
	bau.wurzel.add_child(leinwand)
	var w := _wandel()
	if w:
		leinwand.titel_fuer(w.akt)
		w.gewandelt.connect(leinwand.titel_fuer)
	# Vorführkabine: Podest mit Projektor über dem Eingang
	var holz := Stoffe.holz(Color(0.2, 0.11, 0.06), 0.5)
	bau.block(projektor + Vector3(0, -0.95, 0.4), Vector3(3.6, 0.3, 2.4), holz)
	for s: float in [-1.0, 1.0]:
		bau.block(projektor + Vector3(s * 1.65, -1.95, 0.4), Vector3(0.25, 1.9, 2.3), holz)
	_req("projektor", projektor + Vector3(0, -0.8, 0.6), 0.0, {"leucht-laterne": leucht("projektor", Color(1.0, 0.95, 0.8), 4.0)}, false)
	# Sitzreihen in zwei Blöcken mit Mittelgang
	for reihe in 8:
		var z := r.position.y + 7.0 + reihe * 1.45
		for x: float in [mitte_x - 3.4, mitte_x + 3.4]:
			_req("kinosessel", Vector3(x, _y, z), 0.0, {}, true, Vector3.ONE, AABB(Vector3(-1.7, 0, -0.35), Vector3(3.4, 1.0, 0.7)))
	# Wandleuchten, Notausgänge, Teppichläufer
	for t in [5.0, 11.0, 17.0, 23.0]:
		_wandleuchte(_wand("w", t), Vector3.RIGHT, t in [11.0, 23.0])
		_wandleuchte(_wand("o", t), Vector3.LEFT, t in [5.0, 17.0])
	# Sternenhimmel an der schwarzen Decke, dazu ein schwaches rotes Fülllicht
	var sterne := []
	for i in 140:
		sterne.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * _zufall.randf_range(0.35, 0.8)),
			Vector3(_zufall.randf_range(r.position.x + 0.5, r.end.x - 0.5), _y + float(_raum.hoehe) - 0.08, _zufall.randf_range(r.position.y + 0.5, r.end.y - 0.5))))
	_viele_req("boerse_birne", sterne, {"leucht-kette": leucht("stern", Color(1.0, 0.9, 0.75), 2.2)})
	_fuell(_mitte(4.8), 0.8, 20.0, Color(1.0, 0.5, 0.4))
	_leuchtkasten("NOTAUSGANG", _wand("w", 7.7, 3.6), Vector3.RIGHT, 1.6, Color(0.2, 0.9, 0.4), 0.36)
	_leuchtkasten("NOTAUSGANG", _wand("n", 10.4, 3.6), Vector3.BACK, 1.6, Color(0.2, 0.9, 0.4), 0.36)
	bau.block(Vector3(mitte_x, _y + 0.01, (r.position.y + r.end.y) / 2.0), Vector3(1.6, 0.02, r.size.y - 4.0),
		Stoffe.farbe(Color(0.32, 0.05, 0.05), 1.0), false, 0.0, false)
	_schild("GLÜCKAUF-LICHTSPIELE", _wand("n", 18.0, 3.4), Vector3.BACK, 0.0055, MESSING, "messing")
