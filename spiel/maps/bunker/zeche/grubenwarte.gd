class_name Grubenwarte
extends Zechenbau
## Die Grubenwarte (Bereich LEITSTAND): Von hier aus wurde die ganze Grube gesteuert. Teakholz an den Wänden, eine
## Lochdecke, grünes Linoleum. An der Nordwand das Grubenbild mit den drei Sohlen, auf der dritten brennen fast nur noch
## rote Lampen; davor das Steuerpult und der Hebel für den Schachtverschluss, dessen Plombe jemand abgerissen hat. In der
## Mitte schwebt das Lagebild über dem Tisch, im Osten das Glasbüro des Schichtleiters mit dem Ausweis der Direktion.
## 28 × 30,8 m, 6 m hoch. Türen: Westen (Hängebank, Lohnhalle), Norden (Werkschutz), Süden (Fernmeldezentrale).

const KALT := Color(0.78, 0.92, 0.95)
const PULT_Z := -13.4          ## Steuerpult (Welt z), die Bediener blicken nach Norden aufs Grubenbild
const LAGE := Vector2(30.0, -5.0)


func alles() -> void:
	_in("leitstand")
	_grubenbild()
	_steuerpult()
	_lagebild()
	_schichtleiter()
	_wandseiten()
	_licht()


## Grubenbild an der Nordwand (auf die freie Wand zwischen Rohr und Tür gestaucht), darüber die Lageanzeige.
func _grubenbild() -> void:
	var mitte := Vector3(28.6, _y, _r.position.y)
	_req("grubenbild", mitte, 0.0, {}, false, Vector3(0.9, 1.0, 1.0))
	_leuchtkasten("LAGE: KONTAKT ZUR 3. SOHLE ABGERISSEN", mitte + Vector3(0, 5.0, 0.05), Vector3(0, 0, 1), 8.6, Color(1.0, 0.35, 0.15), 0.5, 1.2)
	for x: float in [-3.9, -1.3, 2.0, 4.3]:
		_glimmen(mitte + Vector3(x, 2.4, 0.8), Color(1.0, 0.25, 0.12) if x < 0.0 else Color(0.3, 1.0, 0.5), 0.5, 3.5)
	_schild("SCHACHT 9 · ALLE SOHLEN", mitte + Vector3(0, 4.55, 0.04), Vector3(0, 0, 1), 0.0034, Color(0.85, 0.82, 0.7, 0.85), "messing")
	# Hebel des Schachtverschlusses: zu (unten), die Plombe ist ab
	var hebel := Vector3(32.2, _y, -16.6)
	bunker.anker["verschluss"] = hebel + Vector3(0,1.1,0.55)
	_req("schachtverschluss", hebel, 0.0, {}, true, Vector3.ONE, AABB(Vector3(-0.45, 0, -0.4), Vector3(0.9, 1.2, 0.8)))
	_schild("SCHACHTVERSCHLUSS", hebel + Vector3(0, 1.5, 0.42), Vector3(0, 0, 1), 0.0022, Color(0.95, 0.85, 0.5, 0.9), "email")
	_schild("NOTHALT  /  9 S", hebel + Vector3(0, 1.32, 0.42), Vector3(0, 0, 1), 0.0014, Color(0.95, 0.85, 0.5, 0.9), "email")
	_strahler(hebel + Vector3(0, 4.6, 1.6), hebel + Vector3(0, 1.0, 0), 3.5, 26.0, Color(1.0, 0.5, 0.35))


## Steuerpult: fünf Felder in einer Reihe, Stühle dahinter, Becher.
func _steuerpult() -> void:
	var lagen := []
	for i in 5:
		var x := 24.6 + i * 2.0
		lagen.append(_lage(Vector3(x, _y, PULT_Z), 0.0))
		_req("stuhl", Vector3(x + _zufall.randf_range(-0.3, 0.3), _y, PULT_Z + 0.95), 180.0 + _zufall.randf_range(-30.0, 30.0), {}, false)
	_viele_req("steuerpult", lagen, {}, true)
	_klotz(Vector3(28.6, _y, PULT_Z), Vector3(10.0, 1.15, 0.95))
	_ding("glas", 24.2, 0.77, PULT_Z + 0.25, 1)
	_ding("glas", 27.4, 0.77, PULT_Z + 0.3)
	_ding("dose", 31.1, 0.77, PULT_Z + 0.28, 1)
	_schild("WARTE · SCHICHTFÜHRUNG", Vector3(28.6, _y + 0.6, PULT_Z + 0.49), Vector3(0, 0, 1), 0.0018, Color(0.85, 0.82, 0.7, 0.85), "messing")
	# Fernsteuerung der Grube (werk/grubensteuerung.gd) vorn auf dem mittleren Feld, leicht schräg
	var schraeg := Basis(Vector3.RIGHT, deg_to_rad(10.0))
	Grubensteuerung.new().aufbauen(bunker, bau.wurzel, Transform3D(schraeg, Vector3(28.6, _y + 0.81, PULT_Z + 0.25)),
		Vector3(28.6, _y, _r.position.y), 0.9, bau.ebene)


## Lagebild über dem Tisch: der Bunker als leuchtendes Modell aus drei Ebenen, dreht sich langsam (die Zeche
## bernsteinfarben, der Schacht rot).
func _lagebild() -> void:
	var h: float = _raum.hoehe
	var tisch := Vector3(LAGE.x, _y, LAGE.y)
	_req("lagetisch", tisch, 0.0, {}, false)
	bau.block(tisch + Vector3(0, 0.965, 0), Vector3(3.1, 0.01, 1.9), Stoffe.leucht(Color(0.08, 0.3, 0.26), 0.8), false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, tisch + Vector3(0, 0.5, 0)), Vector3(3.4, 1.0, 2.2))
	var grenze := Rect2()
	for raum: Dictionary in BunkerPlan.RAEUME:
		grenze = raum.rechteck if grenze.size == Vector2.ZERO else grenze.merge(raum.rechteck)
	var m := 2.8 / maxf(grenze.size.x, grenze.size.y)
	var c := grenze.get_center()
	var bild := Node3D.new()
	bild.position = tisch + Vector3(0, 1.55, 0)
	bau.wurzel.add_child(bild)
	var stoffe := [_lichtstoff(Color(0.25, 1.0, 0.85, 0.5)), _lichtstoff(Color(1.0, 0.75, 0.25, 0.75)), _lichtstoff(Color(0.5, 0.75, 1.0, 0.5))]
	for raum: Dictionary in BunkerPlan.RAEUME:
		var r: Rect2 = raum.rechteck
		var e: int = raum.etage
		var dick := 0.02 if raum.get("gang", false) else 0.07
		_lichtquader(bild, Vector3((r.get_center().x - c.x) * m, e * 0.62, (r.get_center().y - c.y) * m), Vector3(r.size.x * m - 0.01, dick, r.size.y * m - 0.01), stoffe[e])
	_lichtquader(bild, Vector3((BunkerPlan.SCHACHT.x - c.x) * m, 0.62, (BunkerPlan.SCHACHT.z - c.y) * m), Vector3(0.07, 1.5, 0.07), _lichtstoff(Color(1.0, 0.2, 0.1, 0.85)))
	var dreh := bild.create_tween().set_loops()
	dreh.tween_property(bild, "rotation:y", TAU, 60.0).from(0.0)
	bau.zylinder(tisch + Vector3(0, h - 0.25, 0), 0.9, 0.3, _dunkel)
	bau.zylinder(tisch + Vector3(0, h - 0.45, 0), 0.5, 0.12, Stoffe.leucht(Color(0.3, 1.0, 0.85), 2.2))
	_strahler(tisch + Vector3(0, h - 0.5, 0), tisch + Vector3(0, 1.0, 0), 4.5, 34.0, Color(0.4, 1.0, 0.88))
	_glimmen(tisch + Vector3(0, 2.2, 0), Color(0.35, 1.0, 0.85), 2.4, 9.0)
	for i in 4:
		var w := i * TAU / 4.0 + 0.4
		_req("stuhl", tisch + Vector3(cos(w) * 2.3, 0, sin(w) * 1.7), rad_to_deg(atan2(-cos(w), -sin(w))), {}, false)


func _lichtstoff(f: Color) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.albedo_color = f
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	return s


func _lichtquader(eltern: Node3D, ort: Vector3, groesse: Vector3, stoff: Material) -> void:
	var k := MeshInstance3D.new()
	var netz := BoxMesh.new()
	netz.size = groesse
	k.mesh = netz
	k.material_override = stoff
	k.position = ort
	k.layers = bau.ebene
	k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(k)


## Glasbüro des Schichtleiters im Osten: Linienschreiber, Schreibtisch, darauf der Ausweis der Bunkerleitung.
func _schichtleiter() -> void:
	var x0 := 38.0
	var z0 := -6.4
	var z1 := 3.2
	var ost := _r.end.x
	_glaswand(Vector3(x0, _y, z0), Vector3(x0, _y, z1), [2])
	_glaswand(Vector3(x0, _y, z0), Vector3(ost, _y, z0))
	_glaswand(Vector3(x0, _y, z1), Vector3(ost, _y, z1))
	var tisch := Vector3(ost - 0.5, _y, -2.6)
	_req("schreibtisch", tisch, -90.0)
	_req("stuhl", tisch + Vector3(-0.95, 0, 0.1), 80.0, {}, false)
	_req("leselampe", tisch + Vector3(0.05, 0.76, -0.5), -90.0, {}, false)
	_glimmen(tisch + Vector3(-0.3, 1.1, -0.5), Color(0.4, 1.0, 0.55), 1.2, 4.5)
	bunker.ausweis_auslegen(tisch + Vector3(-0.1, 0.76, 0.3), 20.0)
	for z: float in [0.9, 1.75]:
		_req("linienschreiber", Vector3(ost, _y, z), -90.0, {}, true, Vector3.ONE, AABB(Vector3(-0.41, 0, 0), Vector3(0.82, 2.1, 0.52)))
	_req("aktenschrank", Vector3(ost - 0.33, _y, -5.4), -90.0)
	_schild("SCHICHTLEITER", Vector3(x0 - 0.07, _y + 2.62, -3.8), Vector3(-1, 0, 0), 0.0032, MESSING, "messing")


## Linienschreiber und Schrift an der Westwand, Munitionskiste, Lichtschalter und Überwachung an der Südwand,
## Besprechungstisch im Südwesten.
func _wandseiten() -> void:
	for z: float in [-9.4, -8.55, -7.7]:
		_req("linienschreiber", Vector3(_r.position.x, _y, z), 90.0, {}, true, Vector3.ONE, AABB(Vector3(-0.41, 0, 0), Vector3(0.82, 2.1, 0.52)))
	_schild("GRUBENWARTE", _wand("w", 14.6, 4.2) + Vector3(0.03, 0, 0), Vector3(1, 0, 0), 0.0075, Color(0.85, 0.82, 0.7, 0.85), "messing")
	_munitionskiste(_wand("s", 3.7), Vector3(0, 0, -1))
	_schalter(_wand("s", 6.2, 1.35), Vector3(0, 0, -1), BunkerPlan.LEITSTAND)
	_schirm(_wand("s", 14.7, 1.9), Vector3(0, 0, -1), 1.3, "kamera")
	_schirm(_wand("s", 16.25, 1.9), Vector3(0, 0, -1), 1.3, "testbild")
	_schild("ÜBERWACHUNG", _wand("s", 15.5, 2.65) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.0045, KALT, "email")
	var tisch := _ort(5.0, 0, 19.6)
	_req("tisch_kantine", tisch, 0.0, {}, true)
	for i in 4:
		_req("stuhl", tisch + Vector3(-0.6 + (i % 2) * 1.2, 0, -0.75 if i < 2 else 0.75), 0.0 if i < 2 else 180.0, {}, false)
	_ding("glas", tisch.x + 0.3, 0.76, tisch.z - 0.1)
	bau.modell(PROPS + "blood_3.gltf", _ort(14.0, 0, 26.0), 40.0, 1.0, false)


func _licht() -> void:
	var h: float = _raum.hoehe
	for p: Vector2 in [Vector2(22.0, -15.5), Vector2(35.0, -15.5), Vector2(22.0, -3.0), Vector2(22.0, 7.5), Vector2(33.0, 6.5), Vector2(41.4, -1.6)]:
		licht.neonroehre(Vector3(p.x, _y + h - 0.25, p.y), true, p == Vector2(35.0, -15.5), p == Vector2(22.0, 7.5), true, KALT, 2.8, 12.0)
	licht.notlampe(_wand("w", 1.6, 2.8) + Vector3(0.07, 0, 0), Vector3(1, 0, 0), true)
	licht.notlampe(_wand("o", 7.0, 2.8) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0))
	_rohr(_ort(0, h - 0.4, 0.6), _ort(-0.001, h - 0.4, 0.6), 0.1)
	_kabelbahn(_ort(0, h - 0.3, -0.6), _ort(-0.001, h - 0.3, -0.6))
