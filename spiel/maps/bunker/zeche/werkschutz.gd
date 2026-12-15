class_name Werkschutz
extends Zechenbau
## Der Werkschutz (Bereich WERKSCHUTZ): die Wache der Zeche, später die Festung des Bunkers vor der Waffenkammer.
## Sichtbeton und Stahl. An der Nordwand drei Arrestzellen hinter Gittern, in
## einer liegt noch einer. Im Südwesten die Wache hinter Panzerglas mit den Kameras, im Osten Brustwehren aus Beton vor
## der Tür zur Waffenkammer und der Sicherungskasten, der sie erst mit drei Sicherungen öffnet.
## 25,2 × 25,2 m, 4,6 m hoch. Türen: Westen (Lohnhalle), Süden (Grubenwarte), Osten (Waffenkammer).

const KALT := Color(0.8, 0.9, 1.0)
const ZELLE := 3.0          ## Breite einer Arrestzelle
const ZELLE_TIEF := 3.0
const WACHE := Vector2(24.0, -28.4)   ## Glaswände der Wache: Ostwand x, Nordwand z
const STAND := Vector2(36.2, -38.8)   ## Fuß des Wasserwerfer-Stands (Rohr in Ruhe nach Westen)
const TANK := Vector2(39.8, -46.3)    ## Fuß des Wassertanks in der Nordostecke
const UNTERZUEGE := [-43.4, -39.2, -35.0, -30.8, -26.6]   ## z der Betonunterzüge unter der Decke


func alles() -> void:
	_in("werkschutz")
	_zellen()
	_wache()
	_festung()
	_wachanlage()
	_wandseiten()
	_ausbau()
	_licht()


## Drei Arrestzellen an der Nordwand: Gitterfront (Blender) mit Sturz, Trennwände aus Beton, Pritsche und Kübel.
func _zellen() -> void:
	var w := _r.position.x
	var n := _r.position.y
	var h: float = _raum.hoehe
	var beton := Stoffe.schalbeton(Color(0.42, 0.42, 0.4), 2.4)
	var vorn := n + ZELLE_TIEF
	var lagen := []
	for i in 3:
		var mx := w + ZELLE * (i + 0.5)
		lagen.append(_lage(Vector3(mx, _y, vorn), 0.0))
		bau.block(Vector3(w + ZELLE * (i + 1), _y + h / 2.0, n + ZELLE_TIEF / 2.0), Vector3(0.2, h, ZELLE_TIEF), beton)
		# Pritsche an der Nordwand, Kübel in der Ecke
		bau.block(Vector3(mx - 0.4, _y + 0.45, n + 0.45), Vector3(1.9, 0.08, 0.8), _eiche, false, 0.0, false)
		for s: float in [-0.85, 0.85]:
			bau.block(Vector3(mx - 0.4 + s, _y + 0.22, n + 0.45), Vector3(0.06, 0.44, 0.7), _dunkel, false, 0.0, false)
		bau.zylinder(Vector3(mx + 1.05, _y + 0.2, n + 0.4), 0.17, 0.4, _blech)
		_schild(tr("ZELLE %d") % (i + 1), Vector3(mx, _y + 3.2, vorn + 0.13), Vector3(0, 0, 1), 0.003, SCHABLONE, "schablone")
		licht.kaefiglampe(Vector3(mx, _y + 2.95, n + 0.3), 1.2, 4.5, i == 2, true, Color(1.0, 0.82, 0.6))
	_viele_req("zellengitter", lagen, {}, false)
	bau.kollision(Transform3D(Basis.IDENTITY, Vector3(w + ZELLE * 1.5, _y + h / 2.0, vorn)), Vector3(ZELLE * 3, h, 0.12))
	bau.block(Vector3(w + ZELLE * 1.5, _y + (h + 2.8) / 2.0, vorn), Vector3(ZELLE * 3 + 0.1, h - 2.8, 0.24), beton, false)
	_schild("ARREST", Vector3(w + ZELLE * 1.5, _y + 3.75, vorn + 0.13), Vector3(0, 0, 1), 0.007, SCHABLONE, "schablone")
	# Zelle 2: einer liegt noch auf der Pritsche. Zelle 3: Striche an der Wand, 41 Tage
	_blockmann(Vector3(w + ZELLE * 1.5 - 0.4, _y + 0.5, n + 0.45), 90.0, Color(0.5, 0.52, 0.44), true)
	_schild("IIII IIII IIII IIII IIII IIII IIII IIII I", Vector3(w + ZELLE * 3 - 0.11, _y + 1.4, n + 1.6), Vector3(-1, 0, 0), 0.0016, Color(0.82, 0.8, 0.74, 0.7), "ritz")
	_schild("SIE HABEN UNS VERGESSEN", Vector3(w + ZELLE * 3 - 0.11, _y + 1.1, n + 1.6), Vector3(-1, 0, 0), 0.0016, Color(0.82, 0.8, 0.74, 0.7), "ritz")


## Wache im Südwesten hinter Panzerglas: Pult mit Kameras, Waffengestell, Wachbuch, Stechuhr an der Wand.
func _wache() -> void:
	var w := _r.position.x
	var s := _r.end.y
	_glaswand(Vector3(WACHE.x, _y, WACHE.y), Vector3(WACHE.x, _y, s), [], "panzer")
	_glaswand(Vector3(w, _y, WACHE.y), Vector3(WACHE.x, _y, WACHE.y), [2], "panzer")
	var tisch := Vector3(WACHE.x - 1.0, _y, -25.4)
	_req("schreibtisch", tisch, 90.0)
	_req("stuhl", tisch + Vector3(-0.9, 0, 0.1), 90.0 + _zufall.randf_range(-20.0, 20.0), {}, false)
	_radio(tisch + Vector3(0.1, 0.76, -0.55), 80.0)
	_ding("glas", tisch.x - 0.1, 0.76, tisch.z + 0.45)
	_schirm(Vector3(w + 4.4, _y + 1.9, s), Vector3(0, 0, -1), 1.3, "kamera")
	_schirm(Vector3(w + 5.95, _y + 1.9, s), Vector3(0, 0, -1), 1.3, "kamera")
	_schild("KAMERAS · ALLE SOHLEN", Vector3(w + 5.2, _y + 2.65, s - 0.03), Vector3(0, 0, -1), 0.0036, KALT, "email")
	_req("gestell", Vector3(w + 0.17, _y, -26.0), 90.0, {}, true, Vector3.ONE, AABB(Vector3(-1.4, 0, -0.15), Vector3(2.8, 2.4, 0.3)))
	_tafel("WACHBUCH\n04:10  TÜR ZELLE 2 OFFEN?\n04:12  NEIN. GESCHLOSSEN.\n04:30  ER KLOPFT WIEDER\n05:00  ER KLOPFT NICHT MEHR", Vector3(w, _y + 1.75, -23.35), Vector3(1, 0, 0), Vector2(1.5, 1.1), 0.0019, false)
	_schild("WERKSCHUTZ · WACHE", Vector3(WACHE.x - 3.6, _y + 2.65, WACHE.y - 0.08), Vector3(0, 0, -1), 0.0024, MESSING, "messing")
	_hallenlampe(Vector3(w + 3.6, _y + 3.6, -25.4), false, false, 4.0, 64.0)


## Vor der Tür zur Waffenkammer: zwei Brustwehren aus Beton (Blender) mit Panzerschild, dazwischen der Stand des
## Wasserwerfers (werk/wasserwerfer.gd), sein Tank in der Nordostecke, der Sicherungskasten, die Rundumleuchte.
func _festung() -> void:
	var o := _r.end.x
	for p: Array in [[Vector3(o - 4.6, _y, -43.6), 180.0], [Vector3(o - 4.0, _y, -34.4), 180.0]]:
		_req("brustwehr", p[0], p[1], {}, true, Vector3.ONE, AABB(Vector3(-1.5, 0, -0.33), Vector3(3.0, 1.02, 0.66)))
	_wasserwerfer()
	bunker.sicherungskasten_aufhaengen(_wand("o", 12.1), Vector3(-1, 0, 0))
	_schild("WAFFENKAMMER →", _wand("o", 12.1, 3.55) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.0065, WARNUNG, "schablone")
	_schild("ZUTRITT NUR MIT DREI SICHERUNGEN", _wand("o", 12.1, 2.85) + Vector3(-0.03, 0, 0), Vector3(-1, 0, 0), 0.0034, Color(0.95, 0.4, 0.2, 0.85), "email")
	licht.rundumlicht(_wand("o", 3.9, 3.6) + Vector3(-0.15, 0, 0), 6.0)


## Wasserwerfer: Stand mit Treppe nach Osten, Rohr in Ruhe nach Westen auf die Tür zur Lohnhalle; der Tank steht in
## der Nordostecke, ein Schlauch liegt quer über den Boden zum Stand. Am Boden die Sperrlinie.
func _wasserwerfer() -> void:
	var stand_ort := Vector3(STAND.x, _y, STAND.y)
	var tank_ort := Vector3(TANK.x, _y, TANK.y)
	_req("wasserwerfer_stand", stand_ort, -90.0, {}, true, Vector3.ONE, AABB(Vector3(-1.2, 0, -1.2), Vector3(2.4, 0.8, 2.4)))   # bis zur Plattform: man kann hinaufspringen
	_req("wassertank", tank_ort, 0.0, {}, true, Vector3.ONE, AABB(Vector3(-0.9, 0, -0.9), Vector3(1.8, 3.3, 1.8)))
	var stand := Transform3D(Basis(Vector3.UP, deg_to_rad(-90.0)), stand_ort)
	var tank := Transform3D(Basis.IDENTITY, tank_ort)
	Wasserwerfer.new().aufbauen(bunker, bau.wurzel, stand, tank, bau.ebene)
	# Schlauch vom Abgang des Tanks (+x, in Bodennähe) zur Kupplung hinten links am Stand, leicht geschwungen
	var schlauch := Stoffe.farbe(Color(0.07, 0.07, 0.065), 0.75)
	var punkte: Array[Vector3] = [tank * Vector3(1.35, 0.07, 0), _p(41.1, 0.07, -44.6), _p(40.2, 0.07, -42.7),
		_p(38.7, 0.07, -41.4), stand * Vector3(-1.4, 0.07, -1.25), stand * Vector3(-0.9, 0.07, -1.25)]
	for i in punkte.size() - 1:
		_rohr(punkte[i], punkte[i + 1], 0.065, schlauch)
	for i in range(1, punkte.size() - 1):
		var k := bau.zylinder(punkte[i], 0.066, 0.13, schlauch, Vector3.UP, false, 12)
		k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Schauglas des Tanks glimmt blau, auf dem Kessel die Schablone
	_glimmen(tank * Vector3(0, 1.6, 1.3), Color(0.35, 0.65, 1.0), 0.8, 3.5)
	_schild("17.3.62  STREIK AN TOR 2\nDER WERFER HAT SIE ZURÜCKGEHALTEN", _wand("o", 3.2, 1.9) + Vector3(-0.03, 0, 0),
		Vector3(-1, 0, 0), 0.0016, Color(0.88, 0.86, 0.8, 0.75), "kreide")
	# Sperrlinie und Schrift am Boden vor dem Stand
	_bodenlinie(_p(33.4, 0.01, -45.0), _p(33.4, 0.01, -33.6))
	var halt := _schild("HALT · SPERRZONE", _p(32.6, 0.012, -39.3), Vector3(0, 0, 1), 0.0062, WARNUNG, "schablone")
	halt.rotation = Vector3(-PI / 2.0, deg_to_rad(-90.0), 0)


## Decke aus Sichtbeton mit Unterzügen von West nach Ost, an der Westwand das Wappen des Werkschutzes im Strahler,
## zwei Überwachungskameras, die langsam schwenken, das Schlüsselbrett neben den Spinden.
func _ausbau() -> void:
	var h: float = _raum.hoehe
	var beton := Stoffe.schalbeton(Color(0.36, 0.37, 0.34), 2.4)
	for z: float in UNTERZUEGE:
		bau.block(Vector3((_r.position.x + _r.end.x) / 2.0, _y + h - 0.22, z), Vector3(_r.size.x, 0.44, 0.4), beton, false)
	var wappen := _wand("w", 6.5, 1.9)
	_req("wappen", wappen + Vector3(0.04, 0, 0), _dreh(Vector3(1, 0, 0)), {}, false)
	_strahler(wappen + Vector3(1.6, h - 0.8, 0), wappen + Vector3(0, 0.65, 0), 3.2, 24.0, Color(1.0, 0.86, 0.62))
	_schild("WERKSCHUTZ SCHACHT 9 · SEIT 1921", wappen + Vector3(0.04, -0.28, 0), Vector3(1, 0, 0), 0.0026, MESSING, "messing")
	for k: Array in [[_wand("n", 14.7, 3.7), Vector3(0, 0, 1), 0.0], [_wand("w", 11.0, 3.7), Vector3(1, 0, 0), 1.7]]:
		_kamera(k[0], k[1], k[2])
	_req("schluesselbrett", _wand("s", 8.5, 1.3), _dreh(Vector3(0, 0, -1)), {}, false)
	_schild("SCHLÜSSEL NUR GEGEN QUITTUNG", _wand("s", 8.5, 1.98) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.0018, DUNKEL, "druck")


## Überwachungskamera an der Wand: Halter fest, der Kopf schwenkt langsam hin und her (versetzt um verzug Sekunden).
func _kamera(wand: Vector3, normale: Vector3, verzug: float) -> void:
	var dreh := _dreh(normale)
	_req("wachkamera", wand, dreh, {}, false)
	var kopf := Node3D.new()
	kopf.position = wand + Basis(Vector3.UP, deg_to_rad(dreh)) * Vector3(0, -0.12, 0.42)
	kopf.rotation.y = deg_to_rad(dreh)
	bau.wurzel.add_child(kopf)
	var teil := Requisit.teil("wachkamera_kopf", {"leucht-kamera": Stoffe.leucht(Color(1.0, 0.15, 0.1), 3.0)}, bau.ebene)
	if teil:
		teil.rotation.x = deg_to_rad(22.0)   # Objektiv (+z) schräg nach unten in den Raum
		kopf.add_child(teil)
	var t := kopf.create_tween().set_loops()
	t.tween_interval(verzug)
	t.tween_property(kopf, "rotation:y", deg_to_rad(dreh + 38.0), 4.5).set_trans(Tween.TRANS_SINE)
	t.tween_interval(1.2)
	t.tween_property(kopf, "rotation:y", deg_to_rad(dreh - 38.0), 6.0).set_trans(Tween.TRANS_SINE)
	t.tween_interval(1.2)
	t.tween_property(kopf, "rotation:y", deg_to_rad(dreh), 3.0).set_trans(Tween.TRANS_SINE)


## Wachanlage (werk/wachanlage.gd): Alarmkasten in der Wache, zwei Selbstschussanlagen unter der Decke.
func _wachanlage() -> void:
	var h: float = _raum.hoehe
	var kasten := Vector3(_r.position.x + 2.0, _y + 1.0, _r.end.y)
	_req("alarmkasten", kasten, 180.0, {}, false)
	_schild("ALARM", kasten + Vector3(0, 0.45, -0.14), Vector3(0, 0, -1), 0.0016, Color(0.15, 0.05, 0.04), "druck")
	_schild("SELBSTSCHUSSANLAGE · NUR BEI DURCHBRUCH", kasten + Vector3(0, 0.82, -0.03), Vector3(0, 0, -1), 0.0012, WARNUNG, "email")
	var decke: Array[Vector3] = [Vector3(25.5, _y + h, -40.0), Vector3(34.0, _y + h, -29.0)]
	for d in decke:
		_req("selbstschuss", d, 0.0, {}, false, Vector3.ONE * Wachanlage.GROESSE)
	Wachanlage.new().aufbauen(bunker, bau.wurzel, kasten + Vector3(0, 0.23, -0.15), Vector3(0, 0, -1), decke, bau.ebene)


## Wandseiten: Spinde des Werkschutzes, Durchsuchungstisch, Schilder.
func _wandseiten() -> void:
	var s := _r.end.y
	for x: float in [27.0, 28.25, 29.5]:
		_spinde(Vector3(x, _y, s - 0.26), Vector3(0, 0, -1), x == 28.25)
	var tisch := Vector3(30.0, _y, -32.0)
	_req("tisch_kantine", tisch, 90.0, {}, true)
	_req("kiste_stahl", tisch + Vector3(0.1, 0.76, -0.4), 8.0, {}, false)
	_req("munitionsdose", tisch + Vector3(-0.1, 0.76, 0.5), 80.0, {}, false)
	_ding("dose", tisch.x + 0.2, 0.76, tisch.z + 0.1, 4)
	_schild("WERKSCHUTZ", _wand("w", 3.4, 3.2) + Vector3(0.03, 0, 0), Vector3(1, 0, 0), 0.009, SCHABLONE, "schablone")
	_schild("AUSWEIS BEREITHALTEN", _wand("w", 3.4, 2.5) + Vector3(0.03, 0, 0), Vector3(1, 0, 0), 0.0034, WARNUNG, "email")
	_schild("BEI ALARM: TÜREN ZU, NIEMAND RAUS", _wand("s", 10.0, 2.6) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.0034, WARNUNG, "email")
	bau.modell(PROPS + "blood_2.gltf", Vector3(26.5, _y, -35.5), 210.0, 1.0, false)


func _licht() -> void:
	var h: float = _raum.hoehe
	# kaltes Licht nur noch an zwei Stellen zwischen den Unterzügen, dafür zwei Flutlichter hoch an den Wänden: eins auf
	# die Tür zur Lohnhalle, eins auf die Spinde und die Tür nach Süden
	for p: Vector2 in [Vector2(22.0, -37.1), Vector2(31.0, -32.9)]:
		licht.neonroehre(Vector3(p.x, _y + h - 0.25, p.y), false, false, p.x < 25.0, true, KALT, 2.2, 10.0)
	var glas := _wandflut(_wand("n", 21.4, 3.9), Vector3(0, 0, 1), _p(19.5, 0.0, -31.5), false)
	# Lichtleisten unter den Unterzügen (hängen mit dem Glas des Flutlichts am Netz): die Linien des Raums
	for z: float in UNTERZUEGE:
		_leuchtband(Vector3(_r.position.x + 0.4, _y + h - 0.445, z), Vector3(_r.end.x - 0.4, _y + h - 0.445, z), glas, 0.035)
	# Lichtinsel über dem Wasserwerfer: eine Hallenlampe zwischen den Unterzügen, die einzige neue Schattenlampe
	_hallenlampe(Vector3(STAND.x, _y + h - 0.55, -37.1), true, false, 7.0, 62.0)
	_wandflut(_wand("o", 19.0, 3.9), Vector3(-1, 0, 0), _p(29.0, 0.0, -24.5), false)
	licht.notlampe(_wand("w", 21.2, 2.8) + Vector3(0.07, 0, 0), Vector3(1, 0, 0), true)
	licht.notlampe(_wand("o", 22.0, 2.8) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0))
	_rohr(_ort(0, h - 0.35, 3.6), _ort(-0.001, h - 0.35, 3.6), 0.1)
	_kabelbahn(_ort(2.0, h - 0.3, 0), _ort(2.0, h - 0.3, -0.001))   # Luke des Wetterkanals bei x +0,6


## Flutlicht hoch an der Wand (Blender-Gehäuse, Glas am Netz), Kegel auf ziel.
func _wandflut(wand: Vector3, normale: Vector3, ziel: Vector3, schatten: bool) -> StandardMaterial3D:
	var glas := Stoffe.leucht(Color(0.9, 0.95, 1.0), 4.0)
	_req("wandflutlicht", wand, _dreh(normale), {"leucht-flut": glas}, false)
	_strahler(wand + normale * 0.45 + Vector3(0, -0.3, 0), ziel, 9.0, 46.0, Color(0.88, 0.93, 1.0), true, schatten, glas)
	return glas
