class_name Lokschuppen
extends Grubenbau
## Lokschuppen östlich des Füllorts: Wellblech auf Stahlgerippe, das Gleis läuft im Bogen durch die Südwestecke.
## Auf dem Abstellgleis steht Lok 9 mit zwei Hunten, daneben das Ladegestell für ihre Akkus; im Norden die Werkstatt.
## 25,2 × 25,2 m, 7 m hoch. Türen: Westen der Bahnstollen zum Füllort, Süden der Stollen zur Kaue.

const WARM := Color(1.0, 0.84, 0.6)
const SCHRIFT := Color(0.9, 0.86, 0.7, 0.8)


func alles() -> void:
	_in("lokschuppen")
	var h: float = _raum.hoehe
	var stahl := Stoffe.metall(Color(0.2, 0.2, 0.2), 0.6, 0.8)
	for seite in ["n", "s", "w", "o"]:
		_lisenen(seite, stahl, 4.2, 0.22, 0.2)
	_binder(4.2, 1.1)
	# Arbeitsgrube unter dem Abstellgleis (abgedeckt): dunkle Roste zwischen den Schienen, gelber Rand
	bau.block(_ort(21.6, 0.012, 11.0), Vector3(0.74, 0.02, 7.0), Stoffe.gitter(), false, 0.0, false)
	for x: float in [-0.9, 0.9]:
		bau.block(_ort(21.6 + x, 0.008, 11.0), Vector3(0.14, 0.016, 7.4), Stoffe.warnstreifen(), false, 0.0, false)
	# Abstellgleis an der Ostseite: Schienen, Schwellen, Prellbock am Nordende
	var gx := 21.6
	var holz := Stoffe.holz(Color(0.16, 0.11, 0.07), 0.9, 1.4)
	var schiene := Stoffe.metall(Color(0.34, 0.3, 0.26), 0.38, 0.9)
	for x: float in [-0.45, 0.45]:
		bau.block(_ort(gx + x, 0.065, 10.6), Vector3(0.07, 0.13, 17.4), schiene, false, 0.0, false)
	var schwellen := []
	var z := 2.2
	while z < 19.2:
		schwellen.append(Transform3D(Basis.IDENTITY, _ort(gx, 0.045, z)))
		z += 0.68
	var schwelle := BoxMesh.new()
	schwelle.size = Vector3(1.5, 0.09, 0.2)
	schwelle.material = holz
	_viele(schwelle, schwellen)
	_req("prellbock", _ort(gx, 0, 1.7), 0.0)
	# Lok 9 und ihre zwei Hunte
	var lok := _ort(gx, 0.05, 11.0)
	_req("grubenlok", lok, 0.0, {}, false)
	_klotz(lok, Vector3(1.3, 1.8, 3.6))
	_schild("9", lok + Vector3(0.61, 1.0, -0.3), Vector3(1, 0, 0), 0.008, Color(0.95, 0.8, 0.3, 0.9))
	_schild("9", lok + Vector3(-0.61, 1.0, -0.3), Vector3(-1, 0, 0), 0.008, Color(0.95, 0.8, 0.3, 0.9))
	for i in 2:
		var hunt := _ort(gx, 0.05, 7.6 - i * 2.0)
		_req("hunt", hunt, 0.0, {"leucht-kristall": Stoffe.kristall(KRISTALL, 1.6)}, false)
		_klotz(hunt, Vector3(1.1, 1.15, 1.7))
	_schein(_ort(gx, 1.8, 6.6), KRISTALL, 0.7, 4.5)
	var hupe := Kaufpunkt.new()
	hupe.einrichten("Hupen", 0, null, 2.2)
	bunker.add_child(hupe)
	hupe.global_position = lok + Vector3(0, 1.3, 1.2)
	hupe.benutzt.connect(bunker.krach.bind(hupe.global_position, "hupe", 24.0))
	# Kran über dem Abstellgleis: Der Akkutrog hängt seit dem letzten Tag am Haken
	for kz: float in [12.1, 13.9]:
		bau.block(_ort(_r.size.x / 2.0, h - 0.6, kz), Vector3(_r.size.x, 0.4, 0.26), stahl, false)
	var katze := _ort(gx, h - 1.1, 13.0)
	_req("laufkatze", katze, 0.0, {}, false)
	for dx: float in [-0.5, 0.5]:
		_rohr(katze + Vector3(dx, -0.14, 0), katze + Vector3(dx * 1.1, -2.2, 0), 0.02, _dunkel)
	_req("kiste_stahl", katze + Vector3(0, -2.95, 0), 90.0, {}, false, Vector3(1.4, 1.2, 1.0))
	_schild("NICHT UNTER SCHWEBENDER LAST", _ort(gx - 1.6, 0.02, 13.0), Vector3(0, 1, 0), 0.0045, Color(0.75, 0.6, 0.12, 0.8)).rotation = Vector3(-PI / 2.0, PI / 2.0, 0)
	# Ladegestell an der Ostwand: die Akkus hängen noch am Strom
	var lade := _wand("o", 11.0) + Vector3(-0.55, 0, 0)
	_req("ladegestell", lade, -90.0, {}, true, Vector3.ONE, AABB(Vector3(-1.3, 0, -0.45), Vector3(2.6, 2.0, 0.9)))
	_leuchtkasten("AKKULADUNG", _wand("o", 11.0, 3.0), Vector3(-1, 0, 0), 2.2, Color(0.6, 1.0, 0.7), 0.4, 0.7)
	_schild("LOK 9 · LADEN 6 STD · NICHT KURZSCHLIESSEN", _wand("o", 11.0, 2.45) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.0026, Color(0.95, 0.85, 0.3, 0.85))
	# Werkstatt im Norden: Drehbank, Werkzeugschränke, Öl
	_req("drehbank", _ort(6.0, 0, 1.0), 0.0)
	_req("werkzeugschrank", _ort(9.4, 0, 0.35), 0.0)
	_req("werkzeugschrank", _ort(10.5, 0, 0.35), 0.0)
	_werkzeugtafel(_wand("n", 3.2, 1.7), Vector3(0, 0, 1))
	_req("fass", _ort(0.6, 0, 0.6), 0.0)
	_req("fass", _ort(1.3, 0, 0.55), 40.0)
	_kabeltrommel(_ort(14.4, 0, 1.2), 20.0)
	_fleck(_ort(8.0, 0, 3.4), Vector2(2.6, 1.6), 15.0)
	# Das verschüttete Tor zum Tagesstollen in der Ostwand
	_rolltor(_wand("o", 4.6), Vector3(-1, 0, 0), 4.0, 3.6, "TAGESSTOLLEN · VERSCHÜTTET")
	_req("geroell_2", _wand("o", 4.6) + Vector3(-1.2, 0, 0.6), -90.0, {}, true, Vector3.ONE, AABB(Vector3(-1.3, 0, -0.9), Vector3(2.6, 1.0, 1.8)))
	_schild("LOKSCHUPPEN", _wand("n", 12.6, 5.4) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.014, SCHRIFT)
	# Licht
	for p: Array in [[5.0, 5.0, false, false], [14.0, 6.0, true, false], [21.6, 5.4, false, true], [21.6, 16.6, false, false],
			[7.0, 19.6, false, false], [14.0, 14.0, false, false]]:
		licht.haengelampe(_ort(p[0], h - 1.1, p[1]), p[2], p[3], 8.0, 56.0)
	licht.scheinwerfer(_ort(17.6, 0, 16.4), lok + Vector3(0, 1.0, -1.0), 7.0, false)
	licht.notlampe(_wand("n", 18.0, 3.0) + Vector3(0, 0, 0.07), Vector3(0, 0, 1))
	licht.notlampe(_wand("w", 19.0, 3.0) + Vector3(0.07, 0, 0), Vector3(1, 0, 0), true)
	licht.notlampe(_wand("s", 6.0, 3.0) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
	_rohr(_ort(0.5, h - 0.6, 0), _ort(0.5, h - 0.6, -0.001), 0.14)
