class_name Lokschuppen
extends Grubenbau
## Lokschuppen östlich des Füllorts: Wellblech auf Stahlgerippe, das Gleis läuft im Bogen durch die Südwestecke.
## Auf dem Abstellgleis steht Lok 9 mit zwei Hunten, daneben das Ladegestell für ihre Akkus; im Norden die Werkstatt.
## Von der Weiche am Bogen führt das Werkstattgleis nach Norden unter die Kranbahn: Dort wird die Grubenbahn ausgebaut
## (fahrzeuge/lokwerkstatt.gd), die Teile liegen auf Paletten bereit, der Akkutrog von Lok 9 hängt noch am Haken.
## 25,2 × 25,2 m, 7 m hoch. Türen: Westen der Bahnstollen zum Füllort, Süden der Stollen zur Kaue.

const WERKSTATT_X := 16.8      ## Werkstattgleis (im Raum, ab der Westwand)
const KRAN_Z := 7.0            ## Kranbahn quer darüber (ab der Nordwand)
const WEICHE_Z := 16.8         ## Weichenspitze: Hier endet der Bogen des Rings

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
	hupe.global_position = lok + Vector3(0.82, 1.3, 0.2)
	hupe.benutzt.connect(bunker.krach.bind(hupe.global_position, "hupe", 24.0))
	_werkstatt(h, stahl, schiene, holz)
	# Ladegestell an der Ostwand: die Akkus hängen noch am Strom
	var lade := _wand("o", 11.0) + Vector3(-0.55, 0, 0)
	_req("ladegestell", lade, -90.0, {}, true, Vector3.ONE, AABB(Vector3(-1.3, 0, -0.45), Vector3(2.6, 2.0, 0.9)))
	_leuchtkasten("AKKULADUNG", _wand("o", 11.0, 3.0), Vector3(-1, 0, 0), 2.2, Color(0.6, 1.0, 0.7), 0.4, 0.7)
	_schild("LOK 9 · LADEN 6 STD · NICHT KURZSCHLIESSEN", _wand("o", 11.0, 2.45) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.0026, Color(0.95, 0.85, 0.3, 0.85), "email")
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
	for p: Array in [[5.0, 5.0, false, false], [13.2, 3.6, true, false], [21.6, 5.4, false, true], [21.6, 16.6, false, false],
			[7.0, 19.6, false, false], [14.0, 14.0, false, false]]:
		licht.haengelampe(_ort(p[0], h - 1.1, p[1]), p[2], p[3], 8.0, 56.0)
	licht.scheinwerfer(_ort(19.5, 0, 15.2), lok + Vector3(0, 1.0, 0.5), 7.0, false)
	licht.notlampe(_wand("n", 18.0, 3.0) + Vector3(0, 0, 0.07), Vector3(0, 0, 1))
	licht.notlampe(_wand("w", 19.0, 3.0) + Vector3(0.07, 0, 0), Vector3(1, 0, 0), true)
	licht.notlampe(_wand("s", 6.0, 3.0) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
	_rohr(_ort(0.5, h - 0.6, 0), _ort(0.5, h - 0.6, -0.001), 0.14)


## Werkstattgleis mit Weiche, Kranbahn und den Ausbauteilen der Grubenbahn.
func _werkstatt(h: float, stahl: Material, schiene: Material, holz: Material) -> void:
	var netz: Bahnnetz = bunker.anker.bahnnetz
	var gleis := netz.abzweig("werkstatt")
	var lang := BunkerPlan.WERKSTATTGLEIS
	var gx := WERKSTATT_X
	# Gleis: von der Weichenspitze gerade nach Norden bis vor den Prellbock
	for x: float in [-0.45, 0.45]:
		bau.block(_ort(gx + x, 0.065, WEICHE_Z - lang / 2.0 - 0.1), Vector3(0.07, 0.13, lang + 0.2), schiene, false, 0.0, false)
	var schwellen := []
	var z := WEICHE_Z - 0.4
	while z > WEICHE_Z - lang:
		schwellen.append(Transform3D(Basis(Vector3.UP, _zufall.randf_range(-0.03, 0.03)), _ort(gx, 0.045, z)))
		z -= 0.68
	var schwelle := BoxMesh.new()
	schwelle.size = Vector3(1.5, 0.09, 0.2)
	schwelle.material = holz
	_viele(schwelle, schwellen)
	_req("prellbock", _ort(gx, 0, WEICHE_Z - lang - 0.45), 0.0)
	# Haltefeld unter dem Kran
	for x: float in [-0.98, 0.98]:
		bau.block(_ort(gx + x, 0.008, KRAN_Z), Vector3(0.12, 0.016, 5.4), Stoffe.warnstreifen(), false, 0.0, false)
	# Weiche: Bock mit Hebel und Laterne östlich des Gleises
	var bock := _ort(gx + 1.5, 0, WEICHE_Z + 0.5)
	_req("weichenbock", bock, 0.0)
	var weiche := Weiche.new()
	bunker.add_child(weiche)
	weiche.global_position = bock
	weiche.einrichten(bunker, netz, gleis, BunkerPlan.werkstattgleis()[0], Vector3(0, 0, -1), bau.ebene)
	bunker.anker["weiche_werkstatt"] = weiche
	_schild("WERKSTATT ↑", bock + Vector3(-0.3, 0.02, 1.0), Vector3(0, 1, 0), 0.0045, Color(0.75, 0.6, 0.12, 0.8), "schablone").rotation = Vector3(-PI / 2.0, 0, 0)
	# Kranbahn quer über beide Gleise: zwei Träger, darauf die Laufkatze (fährt in der Lokwerkstatt)
	for kz: float in [KRAN_Z - 0.9, KRAN_Z + 0.9]:
		bau.block(_ort(_r.size.x / 2.0, h - 0.6, kz), Vector3(_r.size.x, 0.4, 0.26), stahl, false)
	var werkstatt := Lokwerkstatt.new()
	bunker.add_child(werkstatt)
	werkstatt.einrichten(bunker, _ort(gx, 0, KRAN_Z), _ort(0, h - 1.1, 0).y, gleis, WEICHE_Z - KRAN_Z, bau.ebene)
	bunker.anker["lokwerkstatt"] = werkstatt
	# Paletten und Schilder der vier Teile (der Akkutrog hängt noch am Haken über seiner Palette)
	var tafel := Stoffe.metall(Color(0.16, 0.16, 0.15), 0.6, 0.5)
	for kennung: String in Bahnwerte.REIHENFOLGE:
		var platz := werkstatt.ruheplatz(kennung)
		_req("palette", platz, 90.0 if kennung == "pflug" else 0.0, {}, false)
		_klotz(platz, Vector3(1.2, 0.16, 1.7 if kennung == "pflug" else 1.0))
		var vorn := platz + Vector3(0, 0, 1.15 if kennung == "pflug" else 0.8)
		bau.block(vorn + Vector3(0, 0.44, 0), Vector3(1.0, 0.34, 0.02), tafel, false, 0.0, false)
		for x: float in [-0.42, 0.42]:
			bau.block(vorn + Vector3(x, 0.14, -0.02), Vector3(0.03, 0.28, 0.03), tafel, false, 0.0, false)
		var eintrag: Dictionary = Bahnwerte.AUSBAU[kennung]
		_schild((eintrag.name as String).to_upper(), vorn + Vector3(0, 0.53, 0.013), Vector3(0, 0, 1), 0.00085, Color(0.95, 0.8, 0.3, 0.95))
		var text := _schild(eintrag.text, vorn + Vector3(0, 0.4, 0.013), Vector3(0, 0, 1), 0.00042, SCHRIFT)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.width = 0.9 / text.pixel_size
	_schild("NICHT UNTER SCHWEBENDER LAST", werkstatt.ruheplatz("akku") + Vector3(0, 0.02, -1.0), Vector3(0, 1, 0), 0.0045, Color(0.75, 0.6, 0.12, 0.8), "schablone").rotation = Vector3(-PI / 2.0, 0, 0)
	# Hängetaster der Kranbahn, Leuchtkasten über dem Gleisende
	var taster := _ort(gx - 1.25, 1.2, KRAN_Z + 0.9)
	_req("haengetaster", taster, 90.0, {}, false)
	_rohr(taster + Vector3(0, 0.34, 0), _ort(gx - 1.25, h - 0.8, KRAN_Z + 0.9), 0.008, _dunkel)
	_leuchtkasten("LOKWERKSTATT", _wand("n", gx - 2.1, 3.4), Vector3(0, 0, 1), 2.6, Color(1.0, 0.8, 0.45), 0.4, 0.7)
	_schild("AUSBAU DER GRUBENBAHN", _wand("n", gx - 2.1, 2.95) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0022, Color(0.95, 0.85, 0.3, 0.85))
	_schild("BAHN UNTER DEN KRAN FAHREN · TEIL WÄHLEN", _wand("n", gx - 2.1, 2.68) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0012, SCHRIFT)
