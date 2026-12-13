class_name Questbau
extends Grubenbau
## Stellt die Geräte der Geheimquest „Die letzte Schicht“ in die Stationen der Kristallgrube: sechs Tonbandgeräte,
## drei Stellräder, vier Klangstäbe im Stimmlabor, die Haspel mit Ausleger auf der Förderinsel und den Pfropfen in der
## Mutterader. Läuft am Ende von Kristallgrube.alles() (die Geräte schlafen mit ihrem Bereich); verbunden und geführt
## werden sie vom Questwerk (bunker.anker.quest → quest/questwerk.gd).

## Tonbänder: Raum, Wand, Meter entlang der Wand (Reihenfolge wie LetzteSchicht.BAENDER)
const BAENDER := [["eingang", "s", 3.3], ["brecherhalle", "s", 21.6], ["stimmlabor", "w", 13.6], ["lazarett", "n", 4.4],
	["kaue", "s", 7.0], ["fundort", "n", 12.2]]
## Stellräder: Kennung, Raum, Wand, Meter
const RAEDER := [["brecher", "brecherhalle", "w", 4.2], ["turbine", "turbinenhalle", "o", 4.6], ["reaktor", "reaktor", "w", 5.2]]
## Klangstäbe: Raum, Wand, Meter des ersten, Abstand
const STAEBE := ["stimmlabor", "n", 8.68, 0.525]   # zwischen den Wandstreben (alle 1,05 m)
const HASPEL := Vector3(2.3, 0, 2.3)        ## auf der Förderinsel, vom Mittelpunkt aus
const HASPEL_DREHUNG := -135.0
const AUSLEGER := Vector3(5.0, 2.3, 2.8)   ## Rolle am Ausleger über dem Rand der Insel
const PFROPFEN_HOCH := 4.5                  ## Öse des Pfropfens über dem Fuß der Ader, solange er steckt


func alles() -> void:
	var teile := {"baender": [], "raeder": [], "staebe": []}
	for i in BAENDER.size():
		teile.baender.append(_tonband(i))
	for r: Array in RAEDER:
		teile.raeder.append(_stellrad(r))
	_klangstaebe(teile)
	_haspel(teile)
	bunker.anker["quest"] = teile


func _an_wand(knoten: Node3D, seite: String, t: float) -> void:
	knoten.position = _wand(seite, t)
	knoten.rotation.y = deg_to_rad(_dreh(_normale(seite)))
	bau.wurzel.add_child(knoten)


func _tonband(i: int) -> Tonband:
	var b: Array = BAENDER[i]
	_in(b[0])
	var n := _normale(b[1])
	var band := Tonband.new()
	_an_wand(band, b[1], b[2])
	band.bauen(bunker, bau.ebene, i)
	var ort := _wand(b[1], b[2])
	bau.kollision(Transform3D(Basis(Vector3.UP, band.rotation.y), ort + n * 0.18 + Vector3(0, 1.0, 0)), Vector3(0.62, 0.5, 0.36))
	_fertig_schild(Sprache.t("SCHICHT 3 · BAND %d") % (i + 1), ort + n * 0.012 + Vector3(0, 1.52, 0), n, 0.00055, Color(0.85, 0.78, 0.6, 0.9))
	_schein(ort + n * 0.5 + Vector3(0, 1.5, 0), Color(1.0, 0.72, 0.42), 0.35, 2.6)
	return band


func _stellrad(r: Array) -> Stellrad:
	_in(r[1])
	var n := _normale(r[2])
	var rad := Stellrad.new()
	_an_wand(rad, r[2], r[3])
	rad.bauen(bunker, bau.ebene, r[0], 1)
	var ort := _wand(r[2], r[3])
	bau.kollision(Transform3D(Basis(Vector3.UP, rad.rotation.y), ort + n * 0.2 + Vector3(0, 0.9, 0)), Vector3(0.5, 1.8, 0.4))
	_fertig_schild(Sprache.t("Schieber %s") % Sprache.t(LetzteSchicht.SCHIEBER_NAMEN[r[0]]), ort + n * 0.012 + Vector3(0, 1.95, 0), n, 0.0007,
		Color(0.9, 0.82, 0.55, 0.9))
	_schein(ort + n * 0.7 + Vector3(0, 1.7, 0), Color(1.0, 0.72, 0.42), 0.4, 3.0)
	return rad


func _klangstaebe(teile: Dictionary) -> void:
	_in(STAEBE[0])
	var n := _normale(STAEBE[1])
	for i in LetzteSchicht.STAEBE:
		var stab := Klangstab.new()
		_an_wand(stab, STAEBE[1], float(STAEBE[2]) + i * float(STAEBE[3]))
		stab.bauen(bunker, bau.ebene, i + 1)
		teile.staebe.append(stab)
	var mitte := _wand(STAEBE[1], float(STAEBE[2]) + 0.5 * float(STAEBE[3]))   # über den ersten beiden: In der Mitte säße es auf einer Strebe
	_fertig_schild("STIMMSTÄBE", mitte + n * 0.012 + Vector3(0, 2.14, 0), n, 0.0008, Color(0.85, 0.8, 0.62, 0.9))


func _haspel(teile: Dictionary) -> void:
	_in("krater")
	var m := BunkerPlan.krater_mitte() + Vector3(0, BunkerPlan.INSEL_Y, 0)
	var ort := m + HASPEL
	var haspel := Haspel.new()
	haspel.position = ort
	haspel.rotation.y = deg_to_rad(HASPEL_DREHUNG)
	bau.wurzel.add_child(haspel)
	haspel.bauen(bunker, bau.ebene, func() -> String:
		var grund: String = bunker.quest.haspel_hindernis() if bunker.quest != null else "-"
		return Sprache.t(grund) if grund.length() > 1 else grund)
	for k: Array in Haspel.kloetze():
		bau.kollision(Transform3D(Basis(Vector3.UP, haspel.rotation.y), _bei(ort, HASPEL_DREHUNG, k[0])), k[1])
	teile["haspel"] = haspel
	# Ausleger südlich des Oststegs, damit Seil und Pfropfen den Weg frei lassen.
	var spitze := m + AUSLEGER
	var stahl := Stoffe.metall(Color(0.26, 0.17, 0.11), 0.7, 0.6)
	var fuesse := [m + Vector3(4.0, 0, 1.85), m + Vector3(3.2, 0, 2.9)]
	_staebe([[fuesse[0], spitze], [fuesse[1], spitze], [m + Vector3(2.9, 0, 1.9), spitze + Vector3(-0.5, -0.4, 0)],
		[fuesse[0] + Vector3(0.5, 0.75, 0.2), fuesse[1] + Vector3(0.5, 0.75, -0.2)]], 0.05, stahl, 6)
	_staebe([[spitze + Vector3(0, 0, -0.14), spitze + Vector3(0, 0, 0.14)]], 0.16, Stoffe.metall(Color(0.2, 0.2, 0.2), 0.5, 0.8), 10)
	for f: Vector3 in fuesse:
		bau.kollision(Transform3D(Basis.IDENTITY, f + Vector3(0.1, 0.5, 0)), Vector3(0.3, 1.0, 0.3))
	# Seil: von der Trommel zur Rolle (fest), von der Rolle zum Pfropfen (folgt ihm)
	var seil_stoff := Stoffe.metall(Color(0.12, 0.12, 0.12), 0.5, 0.8)
	var trommel := _bei(ort, HASPEL_DREHUNG, Haspel.TROMMEL + Vector3(0, 0.34, 0))
	_staebe([[trommel, spitze + Vector3(0, 0.16, 0)]], 0.025, seil_stoff, 5)
	var seil := MeshInstance3D.new()
	var z := CylinderMesh.new()
	z.top_radius = 1.0
	z.bottom_radius = 1.0
	z.height = 1.0
	z.radial_segments = 5
	z.rings = 0
	z.material = seil_stoff
	seil.mesh = z
	seil.layers = bau.ebene
	seil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bau.wurzel.add_child(seil)
	teile["seil"] = seil
	teile["seil_oben"] = spitze + Vector3(0.16, 0, 0)
	# der Pfropfen steckt in der Mutterader
	var ader: Vector3 = bunker.anker.mutterader
	var pfropfen := Node3D.new()
	bau.wurzel.add_child(pfropfen)
	var glocke := Requisit.teil("aderpfropfen", {"leucht-knoten": Stoffe.kristall(KRISTALL, 2.8)}, bau.ebene)
	if glocke != null:
		pfropfen.add_child(glocke)
	var glut := OmniLight3D.new()
	glut.position = Vector3(0, -1.5, 0)
	glut.light_color = KRISTALL
	glut.light_energy = 1.4
	glut.omni_range = 9.0
	glut.omni_attenuation = 1.4
	glut.light_cull_mask = bau.ebene | Beleuchtung.ALLGEMEIN
	pfropfen.add_child(glut)
	teile["pfropfen"] = pfropfen
	teile["pfropfen_unten"] = ader + Vector3(0, PFROPFEN_HOCH, 0)
	teile["pfropfen_oben"] = spitze + Vector3(0.16, -0.5, 0)
	pfropfen.position = ader + Vector3(0, PFROPFEN_HOCH, 0)
	_schild("HASPEL 2\nVERRIEGELT · O.ST. VOLLRATH", _bei(ort, HASPEL_DREHUNG, Vector3(0.55, 0.62, 0.725)), Basis(Vector3.UP, deg_to_rad(HASPEL_DREHUNG)) * Vector3(0, 0, 1),
		0.0009, Color(0.9, 0.8, 0.5, 0.9))
