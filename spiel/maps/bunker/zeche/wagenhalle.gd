class_name Wagenhalle
extends Zechenbau
## Die Wagenhalle: Hier wurden die Hunte gesammelt, gewendet und repariert, bevor sie über die Lohnhalle zur Hängebank
## liefen. Dunkler Ziegel, 9 m hoch, Fachwerkbinder unter dem Dach, ein gelber Brückenkran über die ganze Breite. Das
## Gleis kommt von Süden die Zahnradrampe aus der Brecherhalle herauf (oben ein Schott, daneben das Rampensignal),
## wendet in einer großen Kehre und läuft nach Süden in die Lohnhalle. In der Kehre die Drehscheibe, an der Nordwand
## eine Reihe abgestellter Hunte, im Südwesten die Glasbude des Wagenmeisters.
## 42 × 22,4 m. Türen: Süden (Lohnhalle, Gleis), Osten (Grubenwehr).

const KRAN_X := -23.8         ## Lage des Brückenkrans (zwischen zwei Bindern)
const DREHSCHEIBE := Vector2(-27.0, -45.5)


func alles() -> void:
	_in("wagenhalle")
	_dach()
	_rampe()
	_drehscheibe()
	_hunte()
	_kran()
	_meisterbude()
	_werkstatt()
	_licht()


func _dach() -> void:
	_binder(6.0, 1.0, Color(0.15, 0.14, 0.13))
	var stein := Stoffe.ziegel(Color(0.3, 0.13, 0.09))
	_lisenen("n", stein, 6.0, 0.6, 0.16)
	_schild("WAGENHALLE", _wand("n", 21.0, 6.4) + Vector3(0, 0, 0.18), Vector3(0, 0, 1), 0.012, SCHABLONE)
	_schild("ZECHE SCHACHT 9", _wand("n", 21.0, 5.4) + Vector3(0, 0, 0.18), Vector3(0, 0, 1), 0.005, SCHABLONE, "schablone")
	_kabelbahn(_ort(0, 7.2, -0.6), _ort(-0.001, 7.2, -0.6))
	_rohr(_ort(0.5, 7.6, 0), _ort(0.5, 7.6, -0.001), 0.14)


## Oben an der Zahnradrampe (Südwand): Das Schott schließt sie (Bunker._schotte), daneben das Rampensignal, das rot
## zeigt, bis das Schott offen ist (Rampe.signal_stellen). Dahinter geht es hinab zur Brecherhalle.
func _rampe() -> void:
	var tor := Vector3(BunkerPlan.RAMPE_X_ROH * BunkerPlan.SKALA, _y, _r.end.y)
	_schild("ZAHNRADRAMPE · BRECHERHALLE ↓", tor + Vector3(0, 5.6, -0.05), Vector3(0, 0, -1), 0.0055, SCHABLONE, "schablone")
	_schild("STEIGUNG 43 % · NUR MIT ZAHNRAD", tor + Vector3(4.6, 3.4, -0.04), Vector3(0, 0, -1), 0.0022, WARNUNG, "email")
	licht.rundumlicht(tor + Vector3(3.3, 5.0, -0.3), 6.0)
	var rot := Stoffe.leucht(Color(1.0, 0.18, 0.1), 2.4)
	var gruen := Stoffe.leucht(Color(0.3, 1.0, 0.45), 0.15)
	_req("rampensignal", tor + Vector3(3.4, 0, -0.5), 180.0, {"leucht-rot": rot, "leucht-gruen": gruen}, true, Vector3.ONE,
		AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 2.4, 0.4)))
	var rampe: Rampe = bunker.anker.get("rampe")
	if rampe != null:
		rampe.signale.append({"rot": rot, "gruen": gruen})


## Drehscheibe in der Kehre, daran ein kurzes Abstellgleis nach Osten mit zwei Hunten.
func _drehscheibe() -> void:
	var m := Vector3(DREHSCHEIBE.x, _y, DREHSCHEIBE.y)
	_req("drehscheibe", m, 90.0, {}, false)
	_gleisstueck(m + Vector3(2.7, 0, 0), m + Vector3(9.4, 0, 0))
	_req("prellbock", m + Vector3(9.8, 0, 0), -90.0)
	for x: float in [5.0, 7.3]:
		_req("hunt", m + Vector3(x, 0, 0), 90.0, {"leucht-kristall": Stoffe.kristall(KRISTALL, 1.0)}, true, Vector3.ONE, AABB(Vector3(-0.6, 0, -0.9), Vector3(1.2, 1.1, 1.8)))
	_req("hunt", m + Vector3(0.4, 0, 0.1), 12.0, {}, true, Vector3.ONE, AABB(Vector3(-0.6, 0, -0.9), Vector3(1.2, 1.1, 1.8)))
	_schild("HUNTE NICHT ÜBER DIE DREHSCHEIBE SCHIEBEN", _wand("s", 17.8, 2.4) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.0028, WARNUNG, "email")


## Abgestellte Hunte auf einem Gleis an der Nordwand, einige noch mit Kristall beladen.
func _hunte() -> void:
	var z := _r.position.y + 2.2
	_gleisstueck(Vector3(_r.position.x + 2.6, _y, z), Vector3(-22.0, _y, z))
	_req("prellbock", Vector3(_r.position.x + 2.2, _y, z), 90.0)
	var glut := {"leucht-kristall": Stoffe.kristall(KRISTALL, 1.4)}
	for i in 5:
		var x := _r.position.x + 4.6 + i * 2.15
		_req("hunt", Vector3(x, _y, z), 90.0, glut if i % 2 == 0 else {}, true, Vector3.ONE, AABB(Vector3(-0.6, 0, -0.9), Vector3(1.2, 1.1, 1.8)))
	_schein(Vector3(_r.position.x + 6.8, _y + 1.4, z), KRISTALL, 0.6, 4.0)
	_schild("PROBEN · NICHT ENTLADEN", _wand("n", 9.0, 2.4) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.003, SCHABLONE, "schablone")


## Brückenkran über die ganze Breite (Kranbahn an Nord- und Südwand), am Haken hängt ein Hunt an der Traverse.
func _kran() -> void:
	var kranbahn := 6.0
	var stahl := Stoffe.metall(Color(0.18, 0.17, 0.15), 0.6, 0.7)
	for z: float in [_r.position.y + 0.35, _r.end.y - 0.35]:
		bau.block(Vector3(_r.get_center().x, _y + kranbahn - 0.2, z), Vector3(_r.size.x, 0.4, 0.3), stahl, false)
		for i in 8:
			var x := _r.position.x + 2.6 + i * (_r.size.x - 5.2) / 7.0
			if absf(x - BunkerPlan.RAMPE_X_ROH * BunkerPlan.SKALA) < 3.4:
				continue   # über dem Rampentor hängt die Schrift
			bau.block(Vector3(x, _y + kranbahn - 0.8, z), Vector3(0.3, 0.8, 0.3), stahl, false, 0.0, false)
	var kran := Vector3(KRAN_X, _y + kranbahn, _r.get_center().y)
	_req("brueckenkran", kran, 90.0, {}, false)
	_schild("10 t", kran + Vector3(0.88, 0.4, 3.0), Vector3(1, 0, 0), 0.006, Color(0.12, 0.1, 0.05, 0.95), "schablone")
	_schild("10 t", kran + Vector3(-0.88, 0.4, -3.0), Vector3(-1, 0, 0), 0.006, Color(0.12, 0.1, 0.05, 0.95), "schablone")
	var haken := Vector3(KRAN_X, _y, _r.get_center().y)
	# der Haken hängt 3,6 m unter der Brücke; darunter die Traverse mit einem Hunt an vier Ketten
	_req("krantraverse", haken + Vector3(0, 2.15, 0), 90.0, {}, false)
	var hunt := _req("hunt", haken + Vector3(0, 0.75, 0), 90.0, {"leucht-kristall": Stoffe.kristall(KRISTALL, 1.2)}, false)
	if hunt:
		hunt.rotation_degrees.x = 5.0
	bau.kollision(Transform3D(Basis(Vector3.UP, PI / 2.0), haken + Vector3(0, 1.3, 0)), Vector3(1.2, 1.1, 1.8))
	var ketten := []
	for sx: float in [-0.75, 0.75]:
		for sz: float in [-0.45, 0.45]:
			ketten.append([haken + Vector3(sx, 1.82, sz), haken + Vector3(sx * 0.6, 2.12, sz * 0.4)])
	_staebe(ketten, 0.015, stahl, 4)
	_strahler(kran + Vector3(0, -0.2, 1.6), haken + Vector3(0, 1.0, 0), 5.0, 34.0, WARM)


## Bude des Wagenmeisters im Südwesten: Glas über einer Brüstung, Schreibtisch, Wagenbuch.
func _meisterbude() -> void:
	var x0 := _r.position.x
	var x1 := -40.4
	var z1 := _r.end.y
	var z0 := z1 - 4.8
	_glaswand(Vector3(x1, _y, z1), Vector3(x1, _y, z0))
	_glaswand(Vector3(x0, _y, z0), Vector3(x1, _y, z0), [1])
	var tisch := Vector3(x0 + 0.5, _y, z1 - 2.6)
	_req("schreibtisch", tisch, 90.0)
	_req("stuhl", tisch + Vector3(0.95, 0, 0.0), -90.0, {}, false)
	_req("aktenschrank", Vector3(x0 + 2.6, _y, z1 - 0.35), 180.0)
	_req("leselampe", tisch + Vector3(0.0, 0.76, 0.5), 90.0, {}, false)
	_glimmen(tisch + Vector3(0.3, 1.2, 0.5), Color(1.0, 0.82, 0.55), 1.2, 4.5)
	_schild("WAGENMEISTER", Vector3(x1 + 0.07, _y + 2.62, z0 + 2.4), Vector3(1, 0, 0), 0.0032, MESSING, "messing")
	_tafel("WAGENBUCH\nHUNT 112  RAD AB\nHUNT 87  ACHSE\nHUNT 140  –\nALLE ANDEREN: UNTEN", _wand("w", 19.6, 1.8), Vector3(1, 0, 0), Vector2(1.3, 1.0), 0.0022)
	_ding("glas", tisch.x + 0.05, 0.76, tisch.z - 0.45)


## Werkstatt an der Westwand: Radsätze auf dem Bock, Drehbank, Werkzeugschrank, ein Hunt ohne Räder.
func _werkstatt() -> void:
	_req("radsatzbock", _ort(3.2, 0, 8.4), 90.0, {}, true)
	_req("drehbank", _ort(0.9, 0, 3.6), 90.0)
	_req("werkzeugschrank", _wand("w", 15.8) + Vector3(0.35, 0, 0), 90.0)
	_req("hunt", _ort(3.6, 0.0, 14.0), 0.0, {}, true, Vector3.ONE, AABB(Vector3(-0.6, 0, -0.9), Vector3(1.2, 1.1, 1.8)))
	_werkzeugtafel(_wand("w", 6.2, 1.5), Vector3(1, 0, 0))


func _licht() -> void:
	var h: float = _raum.hoehe
	for p: Array in [[6.0, 6.0, false], [18.0, 6.0, true], [30.0, 6.0, false], [36.0, 15.0, false], [12.0, 16.0, false], [24.0, 14.0, false]]:
		_hallenlampe(_ort(float(p[0]), h - 2.0, float(p[1])), p[2], int(p[0]) == 30, 9.0, 60.0)
	licht.notlampe(_wand("w", 3.0, 2.8) + Vector3(0.07, 0, 0), Vector3(1, 0, 0))
	licht.notlampe(_wand("o", 9.0, 2.8) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0), true)
	licht.notlampe(_wand("s", 30.0, 2.8) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
