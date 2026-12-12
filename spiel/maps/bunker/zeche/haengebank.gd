class_name Haengebank
extends Zechenbau
## Die Hängebank: Hier kommt der Förderkorb auf der Zeche an. Eine Ziegelhalle mit Betonsockel, 9 m hoch, in der Mitte
## das genietete Schachtgerüst über dem Korb. Von Norden kommt das Gleis aus der Lohnhalle und endet am Prellbock neben
## dem Korb; auf dem Stumpfgleis im Westen steht der Kreiselwipper, der die vollen Hunte in den Schacht stürzte. In der
## Südostecke die Glasbude des Anschlägers, an der Ostwand die Signaltafel. Seit dem Befehl der Direktion fährt der Korb
## keine Seilfahrt mehr: Wer unten klingelte, wurde nicht geholt.
## 28 × 21 m. Türen: Norden (Gang zur Lohnhalle, das Gleis), Osten (Grubenwarte), Westen (Archiv).

const WIPPER := Vector3(-10.5, 0, 2.4)      ## Kreiselwipper auf dem Stumpfgleis (Welt x/z)


func alles() -> void:
	_in("haengebank")
	_schacht()
	_wipper()
	_anschlaeger()
	_halle()
	_licht()
	_kaufbares_und_leben()


## Schachtgerüst über dem Korb (Blender), Warnstreifen um den Schacht, Signaltafel an der Ostwand.
func _schacht() -> void:
	var m := BunkerPlan.SCHACHT + Vector3(0, _y, 0)
	_req("schachtgeruest", m, 0.0, {}, false)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_klotz(m + Vector3(sx * 2.55, 0, sz * 2.55), Vector3(0.62, 8.2, 0.62))
	var s0 := BunkerPlan.SCHACHT_GROESSE / 2.0 + 0.25
	for seite: float in [-1.0, 1.0]:
		bau.block(m + Vector3(0, 0.012, seite * s0), Vector3(2.0 * s0 + 0.5, 0.02, 0.5), Stoffe.warnstreifen(), false, 0.0, false)
		bau.block(m + Vector3(seite * s0, 0.012, 0), Vector3(0.5, 0.02, 2.0 * s0 - 0.5), Stoffe.warnstreifen(), false, 0.0, false)
	# Emailschild über der Korbtür (am Gerüst) und das, was die Direktion darüber genagelt hat
	_schild("SCHACHT 9 · HÄNGEBANK", m + Vector3(0, 4.25, 2.73), Vector3(0, 0, 1), 0.0034, DUNKEL, "druck")
	_schild("SEILFAHRT EINGESTELLT", m + Vector3(0, 3.55, 2.7), Vector3(0, 0, 1), 0.0042, ROT, "hand")
	_schild("BEFEHL DER DIREKTION", m + Vector3(0, 3.2, 2.7), Vector3(0, 0, 1), 0.0026, ROT, "hand")
	# Signaltafel mit Glocke und Signalzug an der Ostwand, gegenüber der Korbtür
	var tafel := _wand("o", 13.4)   # gegenüber der Korbtür, südlich der Tür zur Grubenwarte
	_req("signaltafel", tafel, -90.0, {}, false)
	_schild("SCHACHTSIGNALE", tafel + Vector3(-0.07, 2.42, 0), Vector3(-1, 0, 0), 0.0021, DUNKEL, "druck")
	_schild("1 × HALT\n2 × AUF\n3 × AB\n4 × LANGSAM\n9 × GEFAHR", tafel + Vector3(-0.07, 1.72, 0), Vector3(-1, 0, 0), 0.0019, DUNKEL, "druck")
	# Strahler von unten an zwei Stützen hinauf, Lampen am Gerüst
	for p: Vector3 in [Vector3(-2.55, 0, 10.95), Vector3(2.55, 0, 5.85)]:
		var fuss := Vector3(p.x, _y, p.z)
		var aussen := Vector3(signf(p.x), 0, signf(p.z - m.z))
		_strahler(fuss + aussen * 0.75 + Vector3(0, 0.5, 0), fuss + aussen * 0.4 + Vector3(0, 7.6, 0), 4.0, 36.0, WARM)
		bau.block(fuss + aussen * 0.75 + Vector3(0, 0.2, 0), Vector3(0.3, 0.4, 0.3), _dunkel, false, 45.0, false)


## Kreiselwipper auf dem Stumpfgleis: Ein Hunt steckt noch in der Trommel. Mit dem Strom kippt die Trommel alle paar
## Sekunden einmal ganz herum (der Hunt mit) und rumpelt.
func _wipper() -> void:
	var ort := Vector3(WIPPER.x, _y, WIPPER.z)
	_gleisstueck(Vector3(ort.x, _y, _r.position.y + 1.4), Vector3(ort.x, _y, ort.z + 4.6))
	_req("prellbock", Vector3(ort.x, _y, _r.position.y + 0.9), 0.0)
	_req("kreiselwipper", ort, 0.0, {}, false)
	_klotz(ort, Vector3(3.2, 2.7, 2.8))
	var achse := Node3D.new()
	achse.position = ort + Vector3(0, 1.25, 0)
	bau.wurzel.add_child(achse)
	var trommel := _req("kreiselwipper_trommel", achse.position, 0.0, {}, false)
	if trommel:
		trommel.reparent(achse, false)
		trommel.transform = Transform3D.IDENTITY
	var hunt := _req("hunt", achse.position + Vector3(0, -1.12, 0), 0.0, {"leucht-kristall": Stoffe.kristall(KRISTALL, 1.2)}, false)
	if hunt:
		hunt.reparent(achse, false)
		hunt.position = Vector3(0, -1.12, 0)
	var wippe := Wippe.new()
	wippe.achse = achse
	wippe.position = achse.position
	bau.wurzel.add_child(wippe)
	licht.strom_ist_an.connect(wippe.starten)
	# zweiter Hunt wartet auf dem Stumpfgleis, ein dritter ist umgekippt
	_req("hunt", Vector3(ort.x, _y, ort.z + 3.4), 0.0, {}, true, Vector3.ONE, AABB(Vector3(-0.6, 0, -0.9), Vector3(1.2, 1.1, 1.8)))
	var kipp := _req("hunt", Vector3(-8.6, _y + 0.55, 7.8), 70.0, {}, false)
	if kipp:
		kipp.rotation_degrees.z = 84.0
	_klotz(Vector3(-8.6, _y, 7.8), Vector3(1.4, 1.2, 1.4), 70.0)
	_schild("KREISELWIPPER", ort + Vector3(1.62, 2.1, 0), Vector3(1, 0, 0), 0.0034, WARNUNG, "email")
	_schild("NICHT IN DIE TROMMEL STEIGEN", ort + Vector3(1.62, 1.75, 0), Vector3(1, 0, 0), 0.0022, WARNUNG, "email")


## Bude des Anschlägers in der Südostecke: Glaswand mit Tür, drinnen Pult, Telefon und das Schichtbuch.
func _anschlaeger() -> void:
	var ost := _r.end.x
	var sued := _r.end.y
	var x0 := ost - 4.0
	var z0 := sued - 4.8
	_glaswand(Vector3(x0, _y, sued), Vector3(x0, _y, z0))
	_glaswand(Vector3(x0, _y, z0), Vector3(ost - 1.6, _y, z0))
	bau.block(Vector3(ost - 0.8, _y + 2.65, z0), Vector3(1.6, 0.5, 0.12), _eiche, false, 0.0, false)
	var pult := Vector3(ost - 0.55, _y, sued - 2.4)
	_req("schreibtisch", pult, -90.0)
	_req("stuhl", pult + Vector3(-0.85, 0, 0.1), 90.0, {}, false)
	_radio(pult + Vector3(0.05, 0.76, -0.45), -90.0)
	_req("aktenschrank", Vector3(ost - 0.33, _y, sued - 0.45), -90.0)
	_schild("ANSCHLÄGER", Vector3(x0 + 1.2, _y + 2.62, z0 - 0.07), Vector3(0, 0, -1), 0.0035, MESSING, "messing")
	_tafel("SCHICHT 3 · SEILFAHRT\n06:00  42 MANN AB\n14:00  —\n22:00  —", _wand("o", 18.6, 1.75),
		Vector3(-1, 0, 0), Vector2(1.2, 0.9), 0.0024)
	_glimmen(Vector3(ost - 1.2, _y + 1.6, sued - 2.4), Color(1.0, 0.8, 0.5), 1.2, 5.0)


## Halle: Gleis endet am Prellbock, Bahnsteigkante, Spinde, Rohre unter der Decke, große Schrift.
func _halle() -> void:
	var h: float = _raum.hoehe
	var gleis_x := BunkerPlan.ZECHE_GLEIS_OST_ROH * BunkerPlan.SKALA
	var ende := BunkerPlan.ZECHE_PRELLBOCK_ROH * BunkerPlan.SKALA
	_req("prellbock", Vector3(gleis_x, _y, ende + 0.45), 180.0)
	_schild("ENDE ZECHENBAHN", Vector3(gleis_x, _y + 1.7, ende + 1.2), Vector3(0, 0, -1), 0.0028, WARNUNG, "email")
	# weiße Kante entlang des Gleises auf der Seite des Schachts
	bau.block(Vector3(gleis_x + 1.55, _y + 0.012, (_r.position.y + ende) / 2.0), Vector3(0.12, 0.012, ende - _r.position.y), Stoffe.farbe(Color(0.82, 0.8, 0.72), 0.7), false, 0.0, false)
	var beton := Stoffe.schalbeton(Color(0.42, 0.41, 0.38))
	_lisenen("n", beton, 28.0 / 5.0, 0.5, 0.18)
	# Unterzüge aus Stahl längs unter der Decke (neben dem Schacht vorbei, der nach oben weiterläuft)
	for x: float in [-7.0, 7.0]:
		bau.block(Vector3(x, _y + h - 0.35, _r.get_center().y), Vector3(0.32, 0.7, _r.size.y), Stoffe.metall(Color(0.2, 0.26, 0.24), 0.55, 0.5), false)
	_spinde(_ort(19.0, 0, 0.26), Vector3(0, 0, 1))
	_spinde(_ort(20.2, 0, 0.26), Vector3(0, 0, 1), true)
	_kabeltrommel(_ort(-1.4, 0, 1.6), 20.0)
	_werkzeugtafel(_wand("w", 1.8, 1.6), Vector3(1, 0, 0))
	_rohr(_ort(0, h - 0.7, 0.5), _ort(-0.001, h - 0.7, 0.5), 0.16)
	_rohr(_ort(0.5, h - 0.9, 0), _ort(0.5, h - 0.9, -0.001), 0.12)
	_kabelbahn(_ort(-0.6, h - 0.75, 0), _ort(-0.6, h - 0.75, -0.001))
	_schild("HÄNGEBANK", _wand("n", 14.0, 6.9) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.009, SCHABLONE)
	_schild("ZECHE SCHACHT 9 · 2. SOHLE", _wand("n", 14.0, 6.0) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0045, SCHABLONE, "schablone")
	_leuchtkasten("LOHNHALLE · ZECHENBAHN", _wand("n", 7.7, 4.9), Vector3(0, 0, 1), 3.4, Color(1.0, 0.78, 0.35), 0.45, 1.0)
	_schild("SEILFAHRT NUR MIT ERLAUBNIS DER DIREKTION", _wand("s", 14.0, 3.6) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.005, ROT, "schablone")
	bau.modell(PROPS + "blood_2.gltf", _ort(9.4, 0, 9.4), 110.0, 1.0, false)


func _licht() -> void:
	var h: float = _raum.hoehe
	for p: Array in [[-8.0, 4.2, true, false], [8.0, 4.2, false, false], [-9.0, 14.4, false, true], [6.0, 14.0, false, false]]:
		_hallenlampe(_ort(14.0 + float(p[0]), h - 1.8, float(p[1]) + 2.8), p[2], p[3], 9.0, 60.0)
	licht.notlampe(_wand("w", 3.6, 2.8) + Vector3(0.07, 0, 0), Vector3(1, 0, 0))
	licht.notlampe(_wand("o", 11.8, 2.8) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0), true)
	licht.notlampe(_wand("s", 8.0, 2.8) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
	_glimmen(_wand("n", 14.0, 4.6) + Vector3(0, 0, 1.0), WARM, 2.0, 9.0)


func _kaufbares_und_leben() -> void:
	_munitionsschrank(_ort(16.0, 0, -0.001), Vector3(0, 0, -1))
	_granatkiste(_wand("w", 15.4), Vector3(1, 0, 0), "hand")
	_notiz("befehl", _wand("o", 15.0, 1.5), Vector3(-1, 0, 0))
	_schalter(_wand("o", 10.4, 1.35), Vector3(-1, 0, 0), BunkerPlan.HAENGEBANK)
	_ding("glas", _r.end.x - 0.5, 0.78, _r.end.y - 2.0)


## Bewegung des Kreiselwippers: alle paar Sekunden eine ganze Umdrehung, sobald Strom da ist (läuft mit seinem Bereich,
## schläft mit ihm).
class Wippe extends Node3D:
	const PAUSE := 9.0
	const DAUER := 4.5
	var achse: Node3D
	var _zeit := 3.0
	var _laeuft := false

	func _ready() -> void:
		set_process(false)

	func starten() -> void:
		_laeuft = true
		set_process(true)

	func _process(delta: float) -> void:
		if not _laeuft or not is_instance_valid(achse):
			return
		_zeit -= delta
		if _zeit > 0.0:
			return
		_zeit = PAUSE + DAUER
		var t := achse.create_tween()
		t.tween_property(achse, "rotation:z", achse.rotation.z + TAU, DAUER).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		Effekte.klang_bei(achse.get_parent(), load(Einrichtung.KLANG + "impactMetal_heavy_001.ogg"), achse.global_position, -10.0, 0.6)
