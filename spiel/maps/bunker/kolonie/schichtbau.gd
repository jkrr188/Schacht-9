class_name Schichtbau
extends Koloniebau
## Stellt in Bajos Börse auf, was beim Schichtwechsel gebraucht wird (Akte, modi/wellen/akte.gd): zwischen der Ankunft
## des Lastenaufzugs und der Grube stehen nebeneinander die Schichttafel mit drei Umbaukarten und der Schichtglocke und
## die Umschmelze mit drei Waffen am Gestell, beide mit der Front zur Ankunft. Die Logik dazu führt der Schichtwechsel (bunker.schichtwechsel), die Teile
## hängen als Schichtstand in bunker.anker.schichtstand.

const TAFEL := Vector3(-1.85, 0, -5.4)     ## von der Hallenmitte aus
const SCHMELZE := Vector3(1.9, 0, -5.4)
const KARTEN_X := [-0.82, 0.0, 0.82]       ## Kartenfächer auf der Tafel (wie blender/bunker/kolonie.py)
const HAKEN_Z := [1.85, 1.3, 0.75]         ## Sprossen des Waffengestells
const BEFEHL := Vector3(-7.0, 0, -1.9)     ## Tafel des Schichtbefehls im Bahnhof (Weltmaße, Front nach Süden zum Start)


func alles() -> void:
	_in("markt")
	var m := _mitte()
	var stand := Schichtstand.new()
	stand.name = "Schichtstand"
	bunker.add_child(stand)
	bunker.anker["schichtstand"] = stand
	stand.ebene = bau.ebene
	# Schichttafel mit Umbaukarten und Glocke
	var tafel := m + TAFEL
	var dreh_t := 180.0
	var b := Basis(Vector3.UP, deg_to_rad(dreh_t))
	stand.kartenlicht = leucht("karte", Color(1.0, 0.74, 0.4), 0.25).duplicate()
	_req("schichttafel", tafel, dreh_t, {"leucht-karte": stand.kartenlicht}, true, Vector3.ONE, AABB(Vector3(-1.45, 0, -0.3), Vector3(2.9, 3.2, 0.6)))
	stand.titel = _text(tafel + b * Vector3(0, 2.61, 0.1), b, 0.0013, Color(1.0, 0.78, 0.42))
	stand.titel.text = "SCHICHT I · FRÜHSCHICHT"
	for i in 3:
		var mitte := tafel + b * Vector3(KARTEN_X[i], 1.62, 0.1)
		var kopf := _text(mitte + b * Vector3(0, 0.36, 0.005), b, 0.0011, Color(0.12, 0.08, 0.05))
		stand.koepfe.append(kopf)
		var karte := _text(mitte + b * Vector3(0, -0.06, 0.005), b, 0.00076, Color(0.12, 0.08, 0.05))
		karte.width = 0.48 / karte.pixel_size
		karte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		karte.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		karte.line_spacing = 6.0
		karte.position += b * Vector3(0, 0.24, 0)
		stand.karten.append(karte)
		var k := Kaufpunkt.new().einrichten("Umbaukarte", 0, bunker.konto, 1.6)
		k.position = mitte + b * Vector3(0, -0.3, 0.45)
		k.aktiv = false
		bunker.add_child(k)
		stand.kartenpunkte.append(k)
	var glocke := Kaufpunkt.new().einrichten("Schichtglocke läuten · Tor öffnen", 0, bunker.konto, 2.0)
	glocke.position = tafel + b * Vector3(1.85, 1.6, 0.5)
	glocke.aktiv = false
	bunker.add_child(glocke)
	stand.glocke = glocke
	stand.glockenort = tafel + b * Vector3(1.85, 3.0, 0)
	_glimmen(tafel + b * Vector3(0, 2.2, 1.2), Color(1.0, 0.72, 0.4), 0.9, 5.0)
	# Umschmelze mit Waffengestell
	var schmelze := m + SCHMELZE
	var dreh_s := 180.0
	var bs := Basis(Vector3.UP, deg_to_rad(dreh_s))
	stand.glut = leucht("schmelzglut", Color(1.0, 0.42, 0.1), 0.6).duplicate()
	_req("umschmelze", schmelze, dreh_s, {"leucht-schmelzglut": stand.glut}, true, Vector3.ONE, AABB(Vector3(-1.4, 0, -0.65), Vector3(2.8, 3.6, 1.2)))
	stand.glutlicht = _glimmen(schmelze + bs * Vector3(-0.45, 1.6, 0.6), Color(1.0, 0.45, 0.15), 0.6, 4.5)
	var schild := _text(schmelze + bs * Vector3(-0.45, 2.95, 0.15), bs, 0.0036, Color(1.0, 0.62, 0.28))
	schild.text = "UMSCHMELZE"
	# Lampe über dem Gestell, damit die Waffen zur Wahl im Licht hängen
	stand.gestelllicht = _glimmen(schmelze + bs * Vector3(0.85, 2.3, 0.7), Color(1.0, 0.8, 0.55), 0.5, 3.0)
	for i in 3:
		var haken := schmelze + bs * Vector3(0.85, HAKEN_Z[i] + 0.1, -0.12)
		var halter := Node3D.new()
		halter.position = haken
		halter.rotation.y = deg_to_rad(dreh_s)
		stand.add_child(halter)
		stand.haken.append(halter)
		var k := Kaufpunkt.new().einrichten("Umschmelzen", 0, bunker.konto, 1.5)
		k.position = schmelze + bs * Vector3(0.85, HAKEN_Z[i], 0.5)
		k.aktiv = false
		bunker.add_child(k)
		stand.schmelzpunkte.append(k)
	_befehlstafel()


## Tafel des Schichtbefehls im Bahnhof, links vom Portal zur Barbarastraße, mit der Front zum Startpunkt.
func _befehlstafel() -> void:
	_in("haengebank")
	var ort := Vector3(BEFEHL.x, _y, BEFEHL.z)
	var t := Befehlstafel.new()
	t.name = "Befehlstafel"
	bunker.add_child(t)
	bunker.anker["befehlstafel"] = t
	t.licht_stoff = leucht("befehl", Color(1.0, 0.62, 0.22), 2.4).duplicate()
	_req("befehlstafel", ort, 0.0, {"leucht-befehl": t.licht_stoff}, true, Vector3.ONE, AABB(Vector3(-1.3, 0, -0.3), Vector3(2.6, 3.0, 0.6)))
	var b := Basis.IDENTITY
	t.kopf = _text(ort + Vector3(0, 2.4, 0.13), b, 0.0021, Color(0.92, 0.88, 0.8))
	t.titel = _text(ort + Vector3(0, 1.98, 0.08), b, 0.0042, Color(1.0, 0.7, 0.3))
	t.segen = _text(ort + Vector3(0, 1.42, 0.08), b, 0.0016, Color(0.55, 0.95, 0.6))
	t.fluch = _text(ort + Vector3(0, 1.08, 0.08), b, 0.0016, Color(1.0, 0.45, 0.35))
	for l in [t.segen, t.fluch]:
		l.width = 2.0 / l.pixel_size
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var marke := _text(ort + Vector3(0, 0.48, 0.09), b, 0.0016, Color(0.15, 0.1, 0.05))
	marke.text = "SCHACHT 09"
	t.schein = _glimmen(ort + Vector3(0, 2.5, 1.0), Color(1.0, 0.62, 0.22), 0.9, 5.0)
	t.zeigen("")


## Drehung (Grad) für ein Modell mit Front nach +z, das von ort zu ziel schaut.
static func _zu(ort: Vector3, ziel: Vector3) -> float:
	var d := ziel - ort
	return rad_to_deg(atan2(d.x, d.z))


## Beschriftung vor einer Fläche (Basis b, Front +z), Schrift der Börse.
func _text(ort: Vector3, b: Basis, groesse: float, farbe: Color) -> Label3D:
	var l := Label3D.new()
	l.font_size = 96
	l.pixel_size = groesse
	l.double_sided = false
	l.shaded = false
	l.layers = bau.ebene
	l.position = ort
	l.basis = b
	Schilder.gestalten(l, "druck", farbe)
	bau.wurzel.add_child(l)
	return l
