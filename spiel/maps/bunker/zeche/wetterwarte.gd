class_name Wetterwarte
extends Zechenbau
## Die Wetterwarte (Bereich LUEFTUNG): Von hier wurden die Wetter der Grube geführt, frische Luft hinunter, Grubengas
## hinaus. Eine hohe Ziegelhalle mit Betonsockel. In der Südwand sitzt der Hauptgrubenlüfter, 5,6 m im Durchmesser,
## dessen Läufer mit dem Strom anläuft; in der Ostwand zwei kleinere Lüfter des Bunkers. Im Westen die Wetterklappe,
## an der Nordwand die Gasmesstafel, in der Nordostecke die Glasbude des Wettermanns. Zwei Filterbänke geben Deckung.
## 25,2 × 19,6 m, 10 m hoch. Tür: Norden (Gang zur Markscheiderei).

const KALT := Color(0.7, 0.88, 1.0)
const LUEFTER := Vector3(-28.0, 0, 36.95)    ## Hauptlüfter (Welt x/z, Ursprung des Gehäuses)
const BUDE := Vector2(-21.4, 24.4)           ## Glasbude: Westwand x, Südwand z


func alles() -> void:
	_in("lueftung")
	_hauptluefter()
	_bunkerluefter()
	_wetter()
	_bude()
	_leben()
	_licht()


## Hauptgrubenlüfter in der Südwand: Gehäuse und Läufer aus Blender, davor ein Geländer, darüber das Emailschild.
func _hauptluefter() -> void:
	var ort := Vector3(LUEFTER.x, _y, LUEFTER.z)
	_req("hauptluefter", ort, 180.0, {}, false)
	bau.kollision(Transform3D(Basis.IDENTITY, ort + Vector3(0, 3.0, 1.1)), Vector3(5.9, 6.0, 2.3))
	bau.kollision(Transform3D(Basis.IDENTITY, ort + Vector3(0, 0.25, 0.6)), Vector3(5.4, 0.5, 3.2))
	_dreher("hauptluefter_rotor", Transform3D(Basis(Vector3.UP, PI), ort + Vector3(0, 3.1, -0.5)), Vector3(0, 0, 1), 5.5, {}, true, 9.0)
	_gelaender(ort + Vector3(-3.3, 0, -1.6), ort + Vector3(3.3, 0, -1.6))
	for s: float in [-1.0, 1.0]:
		_gelaender(ort + Vector3(s * 3.3, 0, -1.6), ort + Vector3(s * 3.3, 0, 1.0))
	_schild("HAUPTGRUBENLÜFTER", Vector3(ort.x, _y + 7.0, _r.end.y - 0.03), Vector3(0, 0, -1), 0.0072, Color(0.9, 0.86, 0.72, 0.85), "email")
	_schild("4200 m³/min · NICHT ABSCHALTEN", Vector3(ort.x, _y + 6.45, _r.end.y - 0.03), Vector3(0, 0, -1), 0.0036, Color(0.9, 0.86, 0.72, 0.85), "email")
	_schild("ABGESCHALTET AUF BEFEHL DER DIREKTION", Vector3(ort.x + 4.4, _y + 1.9, _r.end.y - 0.03), Vector3(0, 0, -1), 0.003, ROT, "hand")
	# kaltes Licht fällt von hinten durch den Lüfter in die Halle
	_strahler(ort + Vector3(0, 3.1, 0.6), ort + Vector3(0, 0.0, -9.0), 9.0, 46.0, KALT)
	_glimmen(ort + Vector3(0, 3.1, -1.4), Color(0.65, 0.85, 1.0), 2.6, 11.0)
	_brummen(ort + Vector3(0, 3.0, -1.0), "spaceEngineLow_000.ogg", -9.0, 36.0, 1.1)


## Zwei Lüfter des Bunkers in der Ostwand (Rahmen und Läufer aus Blender), Kanäle unter der Decke.
func _bunkerluefter() -> void:
	var o := _r.end.x
	var h: float = _raum.hoehe
	for z: float in [29.0, 35.4]:
		var mitte := Vector3(o, _y + 3.6, z)
		_req("luefter_rahmen", mitte, -90.0, {}, false)
		_dreher("luefter_rotor", Transform3D(Basis(Vector3.UP, -PI / 2.0), mitte + Vector3(-0.5, 0, 0)), Vector3(0, 0, 1), 3.9, {}, true, 3.0)
		bau.kollision(Transform3D(Basis.IDENTITY, mitte + Vector3(-0.45, 0, 0)), Vector3(0.7, 5.2, 5.2))
		_strahler(mitte + Vector3(-0.5, 0, 0), Vector3(o - 9.0, _y, z), 5.0, 40.0, KALT)
	_kanal(Vector3(o - 1.0, _y + h - 1.0, _r.position.y), Vector3(o - 1.0, _y + h - 1.0, 26.0), 1.2, 0.9)
	_kanal(Vector3(LUEFTER.x, _y + h - 1.2, _r.position.y), Vector3(LUEFTER.x, _y + h - 1.2, 34.0), 1.4, 1.0)
	_rohr(Vector3(_r.position.x + 0.6, _y + h - 0.6, _r.position.y), Vector3(_r.position.x + 0.6, _y + h - 0.6, _r.end.y), 0.25)
	_schild("WETTERKANAL · NUR FÜR DEN WETTERMANN", Vector3(o - 0.03, _y + 8.15, 24.6), Vector3(-1, 0, 0), 0.0026, Color(0.9, 0.86, 0.72, 0.85), "email")
	_schild("BUNKERLÜFTUNG · FILTERSTUFE 2", _wand("o", 12.6, 6.8) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.0042, SCHABLONE, "schablone")


## Wetterklappe an der Westwand, Gasmesstafel an der Nordwand, Filterbänke als Deckung, Wetterkreuze am Boden.
func _wetter() -> void:
	var klappe := _wand("w", 13.4)
	_req("wetterklappe", klappe, 90.0, {}, false)
	_schild("WETTERKLAPPE 3. SOHLE", klappe + Vector3(0.05, 3.5, 0), Vector3(1, 0, 0), 0.0034, SCHABLONE, "schablone")
	_schild("ZU", klappe + Vector3(0.05, 0.25, -1.0), Vector3(1, 0, 0), 0.006, ROT, "hand")
	var tafel := _wand("n", 4.2)
	_req("gasmesstafel", tafel, 0.0, {}, false)
	_schild("GASMESSUNG · ALLE SOHLEN", tafel + Vector3(0, 3.0, 0.03), Vector3(0, 0, 1), 0.0034, SCHABLONE, "schablone")
	_glimmen(tafel + Vector3(0.85, 2.7, 0.5), Color(1.0, 0.2, 0.1), 0.9, 4.0)
	_req("schreibtisch", tafel + Vector3(0, 0, 1.6), 180.0)
	_req("stuhl", tafel + Vector3(0.1, 0, 2.35), 190.0, {}, false)
	_req("leselampe", tafel + Vector3(-0.6, 0.76, 1.5), 180.0, {}, false)
	for p: Array in [[Vector3(-31.4, _y, 25.2), 0.0], [Vector3(-21.0, _y, 31.6), 90.0]]:
		_req("filterbank", p[0], p[1], {}, true, Vector3.ONE, AABB(Vector3(-2.15, 0, -0.65), Vector3(4.3, 2.92, 1.3)))
	# Frischwetter und Abwetter: Pfeile auf dem Boden (Schablone)
	for boden: Array in [["FRISCHWETTER", Vector3(-34.0, _y + 0.012, 31.0), Color(0.55, 0.8, 1.0, 0.55)], ["ABWETTER", Vector3(-28.0, _y + 0.012, 32.2), Color(1.0, 0.6, 0.3, 0.55)]]:
		var s := _schild(boden[0], boden[1], Vector3(0, 0, 1), 0.006, boden[2], "schablone")
		s.rotation = Vector3(-PI / 2.0, 0, 0)


## Glasbude des Wettermanns in der Nordostecke: Messpult mit Blick in die Halle, Lichtschalter, Bandschreiber.
func _bude() -> void:
	var o := _r.end.x
	var n := _r.position.y
	_glaswand(Vector3(BUDE.x, _y, n), Vector3(BUDE.x, _y, BUDE.y))
	_glaswand(Vector3(BUDE.x, _y, BUDE.y), Vector3(o, _y, BUDE.y), [0])
	var pult := Vector3(BUDE.x + 1.0, _y, n + 2.4)
	_req("messpult", pult, 90.0, {}, true, Vector3.ONE, AABB(Vector3(-0.9, 0, -0.4), Vector3(1.8, 1.35, 0.8)))
	_req("stuhl", pult + Vector3(1.0, 0, 0.2), -80.0, {}, false)
	_glimmen(pult + Vector3(0.2, 1.3, 0), Color(0.4, 1.0, 0.55), 1.0, 4.0)
	_schalter(_wand("n", 23.4, 1.35), Vector3(0, 0, 1), BunkerPlan.LUEFTUNG)
	_req("linienschreiber", Vector3(o, _y, n + 1.6), -90.0, {}, true, Vector3.ONE, AABB(Vector3(-0.41, 0, 0), Vector3(0.82, 2.1, 0.52)))
	_req("aktenschrank", Vector3(o - 0.33, _y, n + 3.4), -90.0)
	_radio(Vector3(o - 0.35, _y + 1.37, n + 3.4), -90.0)
	_schild("WETTERMANN", Vector3(BUDE.x - 0.07, _y + 2.62, n + 1.2), Vector3(-1, 0, 0), 0.0032, MESSING, "messing")
	_hallenlampe(Vector3(o - 3.0, _y + 3.4, n + 2.4), false, false, 4.5, 64.0)


## Zum Zerschießen und Finden: zwei Gasflaschen an der Filterbank, Schnapsversteck, der Zettel am Lüfter.
func _leben() -> void:
	_gas(-22.4, 34.5)
	_gas(-22.35, 35.15)
	_notiz("glocke", _wand("o", 5.9, 1.5), Vector3(-1, 0, 0))
	for i in 4:
		_ding("flasche", _r.position.x + 0.5 + 0.2 * (i % 2), 0, _r.end.y - 0.4 - i * 0.16, i)
	_kabeltrommel(Vector3(-36.0, _y, 36.4), 60.0)
	bau.modell(PROPS + "blood_3.gltf", Vector3(-24.5, _y, 27.0), 130.0, 1.0, false)
	_schild("WETTERWARTE", _wand("w", 6.2, 6.4) + Vector3(0.03, 0, 0), Vector3(1, 0, 0), 0.012, Color(0.9, 0.86, 0.72, 0.8), "schablone")
	_schild("WETTERTÜREN GESCHLOSSEN HALTEN", _wand("n", 8.0, 3.6) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0034, WARNUNG, "email")


func _licht() -> void:
	var h: float = _raum.hoehe
	for p: Vector2 in [Vector2(-33.0, 27.5), Vector2(-24.0, 27.0), Vector2(-33.0, 34.5), Vector2(-19.0, 36.0)]:
		_hallenlampe(Vector3(p.x, _y + h - 2.6, p.y), p == Vector2(-33.0, 27.5), p == Vector2(-19.0, 36.0), 10.0, 62.0)
	licht.notlampe(_wand("w", 2.2, 3.0) + Vector3(0.07, 0, 0), Vector3(1, 0, 0), true)
	licht.notlampe(_wand("s", 4.0, 3.0) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
