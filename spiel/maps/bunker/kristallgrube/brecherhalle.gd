class_name Brecherhalle
extends Grubenbau
## Die Brecherhalle westlich des Füllorts: Hier wurde der Rohkristall aus dem Gestein geschlagen. Wellblech auf
## Betonsockel, 10 m hoch. Der Weg des Gesteins: Aufgabe im Norden – Steigband – Backenbrecher – Siebtrommel –
## Verladebunker über dem Gleis. Mit dem Strom laufen Schwungräder und Trommel wieder an.
## 25,2 × 25,2 m. Türen: Osten der Bahnstollen zum Füllort, Süden der Stollen zum Stimmlabor (das Gleis läuft im Bogen),
## Norden die Zahnradrampe hinauf zur Zeche (Rampe, mit der Weiche „zeche“ im Nordwesten).

const WARM := Color(1.0, 0.82, 0.58)
const SCHRIFT := Color(0.9, 0.86, 0.7, 0.8)
const WARNUNG := Color(0.95, 0.8, 0.25, 0.9)


func alles() -> void:
	_in("brecherhalle")
	var h: float = _raum.hoehe
	var stahl := Stoffe.metall(Color(0.2, 0.2, 0.2), 0.6, 0.8)
	for seite in ["n", "s", "w", "o"]:
		_lisenen(seite, stahl, 4.2, 0.24, 0.22)
	_binder(4.2, 1.3)
	var glut := {"leucht-kristall": Stoffe.kristall(KRISTALL, 2.0)}
	# Backenbrecher an der Westseite, Schurre nach Süden zur Siebtrommel
	var brecher := _ort(3.7, 0, 11.0)
	_req("backenbrecher", brecher, 0.0, {}, false)
	_klotz(brecher + Vector3(0, 0, -0.1), Vector3(3.5, 4.8, 5.0))
	_klotz(brecher + Vector3(-2.05, 0, 0.2), Vector3(1.0, 3.4, 3.3))
	for sx: float in [-1.0, 1.0]:
		_dreher("brecherrad", Transform3D(Basis.IDENTITY, brecher + Vector3(sx * 1.62, 2.5, -0.5)), Vector3.RIGHT, 2.4, {}, true, 7.0)
	_schild("BRECHER 2", brecher + Vector3(0, 2.6, 1.61), Vector3(0, 0, 1), 0.0034, Color(0.12, 0.08, 0.03, 0.95))
	_schild("NICHT IN DEN TRICHTER STEIGEN", brecher + Vector3(1.4, 1.6, 1.3), Vector3(1, 0, 0), 0.0036, WARNUNG, "email")
	# Steigband von der Aufgabe im Norden hinauf zum Trichter
	var band := _ort(3.7, 0, 4.0)
	_req("foerderband", band, 180.0, glut, false, Vector3(1.0, 1.16, 1.0))
	_klotz(band + Vector3(0, 0, 1.0), Vector3(1.6, 3.2, 6.6))
	_klotz(band + Vector3(0, 0, -3.6), Vector3(1.8, 2.0, 2.2))
	_kristall("kristall_1", band + Vector3(0.2, 2.2, 1.0), 0.0, 0.01, KRISTALL, 0.7, 5.0)
	_req("kristallhaufen", _ort(1.4, 0, 6.9), 30.0, glut, true, Vector3.ONE, AABB(Vector3(-1.1, 0, -1.1), Vector3(2.2, 0.8, 2.2)))
	# Siebtrommel südlich des Brechers (Achse längs z), dreht sich mit dem Strom
	var sieb := _ort(3.7, 0, 17.2)
	_req("siebtrommel", sieb, 0.0, {}, false)
	_klotz(sieb, Vector3(2.6, 3.4, 5.2))
	_klotz(sieb + Vector3(1.55, 0, -1.3), Vector3(0.6, 1.3, 1.6))
	_dreher("siebtrommel_trommel", Transform3D(Basis.IDENTITY, sieb + Vector3(0, 2.45, 0)), Vector3.FORWARD, 0.8, {}, true, 9.0)
	_req("kristallhaufen", sieb + Vector3(0.2, 0, 3.9), 200.0, glut, true, Vector3(0.8, 0.8, 0.8), AABB(Vector3(-1.1, 0, -1.1), Vector3(2.2, 0.8, 2.2)))
	_schein(sieb + Vector3(0.2, 1.0, 3.9), KRISTALL, 0.8, 5.0)
	# Verladebunker über dem Gleis: Hier wurden die Hunte gefüllt
	var silo := Vector3(-36.4, 0, 13.0)
	_req("silo", silo, 0.0, glut, false)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_klotz(silo + Vector3(sx * 1.8, 0, sz * 1.5), Vector3(0.3, 5.0, 0.3))
	bau.kollision(Transform3D(Basis.IDENTITY, silo + Vector3(0, 4.9, 0)), Vector3(4.0, 3.4, 4.0))
	_schein(silo + Vector3(0, 7.0, 0), KRISTALL, 1.3, 8.0)
	_schein(silo + Vector3(0, 2.4, 0), KRISTALL, 0.6, 3.5)
	_schild("VERLADUNG", silo + Vector3(0, 5.75, 2.02), Vector3(0, 0, 1), 0.0085, SCHRIFT)
	_schild("VERLADUNG", silo + Vector3(0, 5.75, -2.02), Vector3(0, 0, -1), 0.0085, SCHRIFT)
	# Rutsche von der Siebtrommel in den Bunker
	_rohr(sieb + Vector3(1.0, 2.9, 0.4), silo + Vector3(-1.4, 6.6, 0.2), 0.34, stahl)
	# Steuerstand an der Nordwand (östlich der Zahnradrampe): Pult mit Blick auf die Halle
	var pult := _ort(15.0, 0, 0.75)
	_req("wartenpult", pult, 0.0)
	_schirm(_wand("n", 15.0, 2.3), Vector3(0, 0, 1), 1.5, "zahlen")
	_schild("STEUERSTAND BRECHER", _wand("n", 15.0, 3.2) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.004, SCHRIFT, "email")
	# Fertiges Gut im Nordosten: ein Container Rohkristall, Haufwerk
	var kasten := _ort(-3.6, 0, 3.2)
	_req("container", kasten, 90.0)
	_schild("ROHKRISTALL · GÜTE III", kasten + Vector3(-1.24, 1.7, 0), Vector3(-1, 0, 0), 0.0055, SCHRIFT, "schablone")
	_req("kristallhaufen", _ort(-3.0, 0, 1.5), 80.0, glut, true, Vector3.ONE, AABB(Vector3(-1.1, 0, -1.1), Vector3(2.2, 0.8, 2.2)))
	_schein(_ort(-3.0, 1.2, 1.5), KRISTALL, 0.9, 5.5)
	# Im Bogen des Gleises: Deckung aus Abschirmblöcken und einem Haufen
	_req("abschirmblock", _ort(-6.0, 0, -8.4), 20.0, {}, true, Vector3.ONE, AABB(Vector3(-1.2, 0, -0.55), Vector3(2.4, 1.2, 1.1)))
	_req("abschirmblock", _ort(-3.4, 0, 16.6), 96.0, {}, true, Vector3.ONE, AABB(Vector3(-1.2, 0, -0.55), Vector3(2.4, 1.2, 1.1)))
	_req("kristallhaufen", _ort(-9.4, 0, -2.4), 140.0, glut, true, Vector3(1.2, 1.2, 1.2), AABB(Vector3(-1.1, 0, -1.1), Vector3(2.2, 0.8, 2.2)))
	_schein(_ort(-9.4, 1.3, -2.4), KRISTALL, 0.9, 5.5)
	# Schrift
	_schild("BRECHERHALLE", _wand("o", 19.4, 7.2) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.02, SCHRIFT)
	_schild("GEHÖRSCHUTZ TRAGEN", _wand("o", 19.4, 5.7) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.0065, WARNUNG, "email")
	_schild("TAGESLEISTUNG 400 t\nHEUTE: 0", _wand("n", 19.0, 5.0) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.007, SCHRIFT)
	bau.modell(PROPS + "blood_3.gltf", _ort(-5.0, 0.0, 12.0), 80.0, 1.0, false)
	# Licht: Hängelampen hoch über der Halle, ein Akku-Scheinwerfer auf den Brecher
	for p: Array in [[3.7, 4.6, false, false], [3.7, 13.6, true, false], [12.6, 5.0, false, true], [20.6, 4.6, false, false],
			[13.6, 13.6, false, false], [20.0, 20.6, false, true], [9.0, 21.6, false, false]]:
		licht.haengelampe(_ort(p[0], h - 1.4, p[1]), p[2], p[3], 10.0, 58.0)
	licht.scheinwerfer(_ort(11.0, 0, 15.6), brecher + Vector3(0, 3.0, 0), 8.0, false)
	licht.notlampe(_wand("w", 21.0, 3.0) + Vector3(0.07, 0, 0), Vector3(1, 0, 0))
	licht.notlampe(_wand("o", 18.0, 3.0) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0), true)
	licht.notlampe(_wand("n", 3.0, 3.0) + Vector3(0, 0, 0.07), Vector3(0, 0, 1))
	licht.notlampe(_wand("s", 16.0, 3.0) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
	licht.rundumlicht(brecher + Vector3(0, 5.9, 0.5), 7.0)
	_rohr(_ort(0, h - 0.7, 0.6), _ort(-0.001, h - 0.7, 0.6), 0.2)
	_rohr(_ort(-0.6, h - 0.9, 0), _ort(-0.6, h - 0.9, -0.001), 0.16)
	_brummen(brecher + Vector3(0, 2.0, 0), "spaceEngineLow_000.ogg", -7.0, 38.0, 0.8)
	# Fallhammer (Zweig Eisen) an der Ostwand südlich des Bahnstollens, vor der Wandvorlage
	_maschine("eisen", _wand("o", 23.5) + Vector3(-0.26, 0, 0), _dreh(_normale("o")), -1.0)
	# Kaufbares und Leben
	bunker.wandkauf("pumpgun", _wand("w", 3.0), Vector3(1, 0, 0))
	_granatkiste(_wand("o", 2.8), Vector3(-1, 0, 0), "hand")
	_schalter(_wand("o", 7.6, 1.35), Vector3(-1, 0, 0), BunkerPlan.BRECHER)
	_schild("LICHT AUS = LEBEN", _wand("o", 6.7, 1.9) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.004, Color(0.8, 0.14, 0.1, 0.85), "hand")
	_dingo("gas", _ort(-0.6, 0, 16.4))
	_dingo("gas", _ort(-0.6, 0, 17.05))
	_schild("PROPAN · FEUER UND FUNKEN VERBOTEN", _wand("o", 16.7, 1.9) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.003, WARNUNG, "email")
	_notiz("gas", _wand("o", 15.2, 1.5), Vector3(-1, 0, 0))
	_wichtel(brecher + Vector3(-2.3, 3.33, -1.2), 90.0)
	var rappel := _ort(17.6, 0, 0.7)
	_schreck("kiste", rappel, 4.0)
	_schild("LEBENDE PROBEN", rappel + Vector3(0, 0.42, 0.315), Vector3(0, 0, 1), 0.0026, Color(0.9, 0.85, 0.6, 0.85))
