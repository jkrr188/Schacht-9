class_name Einrichtung
extends RefCounted
## Baukasten der Einrichtung: was alle Etagen des Bunkers gemeinsam haben. Orte im aktuellen Raum (_in, _ort, _wand),
## Lampen, Rohre, Schilder, Regale, Maschinen, Kisten für Munition und Granaten. Die Räume selbst stehen in
## einrichtung_unten.gd (untere Etage), ruestkammer.gd (Rüstkammer und Anzugraum), einrichtung_oben.gd (mittlere Etage),
## fluegel.gd (Flügel beider Etagen) und chefetage.gd.
## Orte über _ort: Meter ab West- und Nordwand des Raums, negativ ab Ost- und Südwand.

const FABRIK := "res://assets/fabrik/"
const STATION := "res://assets/station/"
const PROPS := "res://assets/props/"
const KLANG := "res://assets/klang/"
const WAFFEN := "res://assets/waffen/"

var bunker: Bunker
var bau: Bau
var licht: Beleuchtung
var _zufall := RandomNumberGenerator.new()
var _rohr_stoff: Material
var _stahl: Material
var _blech: Material
var _dunkel: Material
## Raum, in dem gerade eingerichtet wird (_in), für Orte relativ zu seinen Wänden (_ort)
var _raum: Dictionary
var _r: Rect2
var _y := 0.0


func _init(b: Bunker) -> void:
	bunker = b
	bau = b.bau
	licht = b.licht
	_zufall.seed = 9
	_rohr_stoff = Stoffe.metall(Color(0.3, 0.27, 0.22), 0.45)
	_stahl = Stoffe.metall(Color(0.32, 0.33, 0.33), 0.45, 0.85)
	_blech = Stoffe.metall(Color(0.34, 0.36, 0.36), 0.5, 0.8)
	_dunkel = Stoffe.metall(Color(0.1, 0.1, 0.1), 0.6, 0.7)


## Ort aus dem Rohmaß des Grundrisses in Spielkoordinaten (siehe BunkerPlan.strecken).
func _s(v: Vector3) -> Vector3:
	return BunkerPlan.strecken(v)


func _bereich(b: int) -> void:
	bau.ebene = Bunker.ebene_von(b)


## Ab jetzt wird in diesem Raum gebaut: Render-Ebene seines Bereichs, Orte über _ort und _wand.
func _in(name: String) -> void:
	_raum = BunkerPlan.raum(name)
	_r = _raum.rechteck
	_y = _raum.y
	bau.ebene = Bunker.ebene_von(_raum.bereich)


## Ort im aktuellen Raum: x Meter von der Westwand, z Meter von der Nordwand, y über dem Boden.
## Negative Werte zählen von der Ost- bzw. Südwand.
func _ort(x: float, y: float, z: float) -> Vector3:
	return Vector3(_r.position.x + x if x >= 0.0 else _r.end.x + x, _y + y, _r.position.y + z if z >= 0.0 else _r.end.y + z)


## Mitte des aktuellen Raums in der Höhe y über dem Boden.
func _mitte(y := 0.0) -> Vector3:
	return Vector3(_r.get_center().x, _y + y, _r.get_center().y)


# --- Orte an Wänden, Baugruppen, Lampen --------------------------------------------------------------


## Mehrere Kästen um einen Ort, gemeinsam gedreht. teile: [Versatz, Größe, Stoff, fest (optional)].
func _teile(ort: Vector3, drehung: float, teile: Array) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	for t: Array in teile:
		var fest: bool = t.size() > 3 and t[3]
		bau.block(ort + b * (t[0] as Vector3), t[1], t[2], fest, drehung, (t[1] as Vector3).length() > 0.6)


## Punkt auf einer Wand des aktuellen Raums: seite n/s/w/o, t Meter entlang (ab West bzw. Nord), y über dem Boden.
func _wand(seite: String, t: float, y := 0.0) -> Vector3:
	match seite:
		"n":
			return _ort(t, y, 0.001)
		"s":
			return _ort(t, y, -0.001)
		"w":
			return _ort(0.001, y, t)
	return _ort(-0.001, y, t)


func _normale(seite: String) -> Vector3:
	return {"n": Vector3(0, 0, 1), "s": Vector3(0, 0, -1), "w": Vector3(1, 0, 0), "o": Vector3(-1, 0, 0)}[seite]


static func _dreh(normale: Vector3) -> float:
	return rad_to_deg(atan2(normale.x, normale.z))


## Lichtquelle am Netz mit warmem Schein (Kronleuchter, Wandleuchten). stoff = was mitleuchtet.
func _lampe(ort: Vector3, energie: float, weite: float, flackert := false, schatten := false, farbe := Beleuchtung.WARM,
		stoff: StandardMaterial3D = null) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = ort
	l.light_color = farbe
	l.light_energy = energie
	l.omni_range = weite
	l.omni_attenuation = 1.3
	l.light_size = 0.2
	l.light_volumetric_fog_energy = 1.4
	licht._schatten(l, schatten)
	Bau.ausblenden(l)
	l.light_cull_mask = bau.ebene | Beleuchtung.ALLGEMEIN
	bau.wurzel.add_child(l)
	licht._anmelden(l, stoff, true, flackert)
	return l


# --- Technik und Schrift -----------------------------------------------------------------------------


func _gang(name: String, laengs_z: bool) -> void:
	_in(name)
	var mitte := Vector3(_r.get_center().x, _y, _r.get_center().y)
	licht.neonroehre(mitte + Vector3(0, 3.0, 0), not laengs_z, false, name == "gang_archiv")
	if laengs_z:
		_rohr(Vector3(_r.position.x + 0.4, _y + 2.9, _r.position.y), Vector3(_r.position.x + 0.4, _y + 2.9, _r.end.y), 0.1)
		_kabelbahn(Vector3(_r.end.x - 0.35, _y + 3.2, _r.position.y), Vector3(_r.end.x - 0.35, _y + 3.2, _r.end.y))
	else:
		_rohr(Vector3(_r.position.x, _y + 2.9, _r.position.y + 0.4), Vector3(_r.end.x, _y + 2.9, _r.position.y + 0.4), 0.1)
		_kabelbahn(Vector3(_r.position.x, _y + 3.2, _r.end.y - 0.35), Vector3(_r.end.x, _y + 3.2, _r.end.y - 0.35))


## Schacht über der Halle: Betonwände zwischen den Etagen bis unter die Chefetage, Führungsschienen, Querstreben an
## den Wänden (die Mitte bleibt für den Korb frei) und das Arbeitslicht. Auf Höhe der Hängebank und der Empfangshalle
## stehen statt Beton die Gitter der Haltestellen (Foerderkorb).
func _schacht_oben(mitte: Vector3) -> void:
	var s := BunkerPlan.SCHACHT_GROESSE / 2.0
	var oben := BunkerPlan.CHEF_Y + float(BunkerPlan.raum("empfang").hoehe)   # der Schacht endet unter der Decke der Empfangshalle
	var wand := Stoffe.beton(Color(0.27, 0.27, 0.26), 0.9, 0.3)
	var decke_oben: float = BunkerPlan.ETAGE_HOEHE + float(BunkerPlan.raum("haengebank").hoehe)
	for stueck in [[6.0, BunkerPlan.ETAGE_HOEHE - 0.5], [decke_oben, BunkerPlan.CHEF_Y - 0.5]]:
		var unten: float = stueck[0]
		var hoehe: float = stueck[1] - unten
		for seite in [-1.0, 1.0]:
			bau.block(mitte + Vector3(0, unten + hoehe / 2.0, seite * (s + 0.2)), Vector3(2 * s + 0.8, hoehe, 0.4), wand, false)
			bau.block(mitte + Vector3(seite * (s + 0.2), unten + hoehe / 2.0, 0), Vector3(0.4, hoehe, 2 * s), wand, false)
	for x in [-1.0, 1.0]:
		bau.block(mitte + Vector3(x * (s - 0.07), oben / 2.0, 0), Vector3(0.1, oben, 0.22), _stahl, false)
	for y in [8.5, 10.5, 17.6, 19.0, 21.5]:
		bau.block(mitte + Vector3(0, y, -(s - 0.07)), Vector3(2 * s, 0.18, 0.14), _stahl, false)
		bau.block(mitte + Vector3(0, y + 0.5, s - 0.07), Vector3(2 * s, 0.18, 0.14), _stahl, false)
	# Arbeitslicht an der Nordwand des Schachts (der Korb fährt daran vorbei), strahlt nach unten in die Halle
	licht.schachtlicht(mitte + Vector3(0, 18.8, -(s - 0.15)), 18.0, 11.0)


func _flutlicht(ort: Vector3, ziel: Vector3, schatten: bool) -> void:
	var kopf := Node3D.new()
	kopf.position = ort
	bau.wurzel.add_child(kopf)
	kopf.look_at(ziel, Vector3.UP)
	var gehaeuse := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.7, 0.5, 0.4)
	box.material = Stoffe.metall(Color(0.2, 0.2, 0.2), 0.5)
	gehaeuse.mesh = box
	gehaeuse.layers = bau.ebene
	kopf.add_child(gehaeuse)
	var stoff := Stoffe.leucht(Beleuchtung.WEISS, 8.0)
	var scheibe := MeshInstance3D.new()
	var flaeche := BoxMesh.new()
	flaeche.size = Vector3(0.62, 0.42, 0.02)
	flaeche.material = stoff
	scheibe.mesh = flaeche
	scheibe.position.z = -0.21
	scheibe.layers = bau.ebene
	kopf.add_child(scheibe)
	var l := SpotLight3D.new()
	l.position.z = -0.25
	l.light_color = Color(0.9, 0.95, 1.0)
	l.light_energy = 14.0
	l.spot_range = 32.0
	l.spot_angle = 32.0
	l.spot_attenuation = 0.8
	l.light_volumetric_fog_energy = 2.5
	l.shadow_enabled = schatten
	if schatten:
		l.add_to_group(Grafik.GRUPPE_SCHATTEN)
	l.light_cull_mask = bau.ebene | Beleuchtung.ALLGEMEIN
	Bau.ausblenden(l, 40.0)
	kopf.add_child(l)
	licht.am_netz(l, stoff)


## Kabelbahn unter der Decke: flache Blechrinne mit schwarzen Kabeln, gerade von a nach b (entlang x oder z).
func _kabelbahn(a: Vector3, b: Vector3) -> void:
	var d := b - a
	var laengs_x := absf(d.x) > absf(d.z)
	var laenge := d.length()
	var mitte := (a + b) / 2.0
	bau.block(mitte, Vector3(laenge, 0.04, 0.34) if laengs_x else Vector3(0.34, 0.04, laenge), Stoffe.metall(Color(0.3, 0.31, 0.3), 0.55, 0.8), false, 0.0, false)
	for versatz in [-0.09, 0.02, 0.1]:
		var quer := Vector3(0, 0.05, versatz) if laengs_x else Vector3(versatz, 0.05, 0)
		bau.block(mitte + quer, Vector3(laenge, 0.05, 0.06) if laengs_x else Vector3(0.06, 0.05, laenge), Stoffe.farbe(Color(0.05, 0.05, 0.05), 0.8), false, 0.0, false)


## Gerades Rohr von a nach b.
func _rohr(a: Vector3, b: Vector3, radius: float, stoff: Material = null) -> void:
	var richtung := b - a
	var netz := bau.zylinder((a + b) / 2.0, radius, richtung.length(), stoff if stoff else _rohr_stoff, Vector3.UP, false, 12)
	var y := richtung.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	netz.transform = Transform3D(Basis(x, y, z), (a + b) / 2.0)
	netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if radius > 0.09 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Schrift an der Wand; normale zeigt aus der Wand in den Raum.
func _schild(text: String, ort: Vector3, normale: Vector3, groesse := 0.006, farbe := Color(0.9, 0.86, 0.7, 0.85)) -> Label3D:
	var s := Label3D.new()
	s.text = text
	s.font_size = 96
	s.pixel_size = groesse
	s.modulate = farbe
	s.outline_size = 0
	s.position = ort
	s.rotation.y = atan2(normale.x, normale.z)
	s.layers = bau.ebene
	s.shaded = true
	s.double_sided = false
	bau.wurzel.add_child(s)
	return s


## Gelbe Linie am Boden von a nach b (nur Farbe, keine Kollision).
func _bodenlinie(a: Vector3, b: Vector3) -> void:
	var d := b - a
	var dreh := rad_to_deg(atan2(d.x, d.z))
	bau.block((a + b) / 2.0 + Vector3(0, 0.012, 0), Vector3(0.08, 0.01, d.length()), Stoffe.farbe(Color(0.85, 0.65, 0.1), 0.7), false, dreh, false)


# --- Technik an Wänden, Boden, Schränke --------------------------------------------------------------


## Lüftungskanal aus Blech unter der Decke, gerade von a nach b (entlang x oder z), mit Flanschen und Gittern.
func _kanal(a: Vector3, b: Vector3, breite := 0.7, hoehe := 0.45) -> void:
	var d := b - a
	var laengs_x := absf(d.x) > absf(d.z)
	var laenge := d.length()
	var mitte := (a + b) / 2.0
	bau.block(mitte, Vector3(laenge, hoehe, breite) if laengs_x else Vector3(breite, hoehe, laenge), _blech, false)
	var t := 1.2
	var n := 0
	while t < laenge - 0.6:
		var ort := a + d.normalized() * t
		bau.block(ort, Vector3(0.06, hoehe + 0.08, breite + 0.08) if laengs_x else Vector3(breite + 0.08, hoehe + 0.08, 0.06), _dunkel, false, 0.0, false)
		if n % 2 == 1:
			var gitter := ort + d.normalized() * 1.1 + Vector3(0, -hoehe / 2.0 - 0.01, 0)
			bau.block(gitter, Vector3(0.7, 0.02, breite * 0.7) if laengs_x else Vector3(breite * 0.7, 0.02, 0.7), Stoffe.dunkel(), false, 0.0, false)
		t += 2.2
		n += 1


## Schaltkasten an der Wand mit Leitungsrohr nach oben (bis zur Höhe hoch, z. B. zur Kabelbahn).
func _wandkasten(wand: Vector3, normale: Vector3, hoch: float) -> void:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	bau.block(wand + b * Vector3(0, 1.5, 0.09), Vector3(0.7, 0.9, 0.18), Stoffe.metall(Color(0.28, 0.3, 0.29), 0.55, 0.6), false, dreh, false)
	bau.block(wand + b * Vector3(0, 1.5, 0.185), Vector3(0.6, 0.8, 0.01), Stoffe.metall(Color(0.2, 0.22, 0.21), 0.5, 0.6), false, dreh, false)
	bau.block(wand + b * Vector3(0.2, 1.75, 0.195), Vector3(0.06, 0.06, 0.02), Stoffe.leucht(Color(1.0, 0.7, 0.15), 1.5), false, dreh, false)
	bau.block(wand + b * Vector3(-0.12, 1.42, 0.195), Vector3(0.22, 0.14, 0.005), Stoffe.warnstreifen(), false, dreh, false)
	for x in [-0.2, 0.0, 0.2]:
		_rohr(wand + b * Vector3(x, 1.95, 0.07), wand + b * Vector3(x, hoch, 0.07), 0.025, _dunkel)


## Bodenrinne mit Gitterrost von a nach b (flach, keine Kollision).
func _rinne(a: Vector3, b: Vector3) -> void:
	var d := b - a
	var laengs_x := absf(d.x) > absf(d.z)
	var mitte := (a + b) / 2.0
	bau.block(mitte + Vector3(0, 0.006, 0), Vector3(d.length(), 0.012, 0.42) if laengs_x else Vector3(0.42, 0.012, d.length()), Stoffe.dunkel(), false, 0.0, false)
	var rost := bau.block(mitte + Vector3(0, 0.014, 0), Vector3(d.length(), 0.012, 0.36) if laengs_x else Vector3(0.36, 0.012, d.length()), Stoffe.gitter(), false, 0.0, false)
	rost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Fleck oder Pfütze am Boden: flach, glänzend, wirft keinen Schatten. leuchten > 0: ausgelaufene Laborflüssigkeit.
func _fleck(ort: Vector3, groesse: Vector2, drehung: float, farbe := Color(0.05, 0.06, 0.06), leuchten := 0.0) -> void:
	var stoff: Material = Stoffe.fluessigkeit(farbe, leuchten) if leuchten > 0.0 else _fleck_stoff(farbe)
	for i in 2:
		var teil := groesse * (1.0 if i == 0 else 0.6)
		var versatz := Vector3(0, 0, 0) if i == 0 else Vector3(groesse.x * 0.35, 0, groesse.y * 0.3).rotated(Vector3.UP, deg_to_rad(drehung))
		var netz := bau.zylinder(ort + versatz + Vector3(0, 0.006 + i * 0.001, 0), 0.5, 0.004, stoff, Vector3.UP, false, 14)
		netz.scale = Vector3(teil.x, 1.0, teil.y)
		netz.rotation_degrees.y = drehung
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static var _flecken := {}


static func _fleck_stoff(farbe: Color) -> StandardMaterial3D:
	if not _flecken.has(farbe):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(farbe.r, farbe.g, farbe.b, 0.82)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.08
		m.metallic = 0.3
		_flecken[farbe] = m
	return _flecken[farbe]


## Schaltschrank an der Wand: grauer Blechschrank mit Türspalt, Griff und drei Meldeleuchten.
func _schaltschrank(wand: Vector3, normale: Vector3, nummer: int) -> void:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	bau.block(wand + b * Vector3(0, 1.05, 0.25), Vector3(0.88, 2.1, 0.5), Stoffe.metall(Color(0.3, 0.33, 0.31), 0.55, 0.6), true, dreh)
	bau.block(wand + b * Vector3(0, 1.05, 0.505), Vector3(0.02, 1.9, 0.01), _dunkel, false, dreh, false)
	bau.block(wand + b * Vector3(0.12, 1.1, 0.52), Vector3(0.04, 0.2, 0.03), _dunkel, false, dreh, false)
	var farben := [Color(0.3, 1.0, 0.4), Color(1.0, 0.7, 0.15), Color(1.0, 0.2, 0.1)]
	for i in 3:
		bau.block(wand + b * Vector3(-0.25 + i * 0.12, 1.75, 0.505), Vector3(0.06, 0.06, 0.02), Stoffe.leucht(farben[(i + nummer) % 3], 1.5), false, dreh, false)
	bau.block(wand + b * Vector3(-0.2, 1.45, 0.505), Vector3(0.3, 0.16, 0.01), Stoffe.farbe(Color(0.8, 0.78, 0.7), 0.8), false, dreh, false)


## Werkzeug- oder Spindschrank an der Wand: Blechkasten mit zwei Türen und Griffen.
func _schrank(wand: Vector3, normale: Vector3, farbe: Color) -> void:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	bau.block(wand + b * Vector3(0, 0.95, 0.25), Vector3(1.0, 1.9, 0.5), Stoffe.metall(farbe, 0.6, 0.5), true, dreh)
	bau.block(wand + b * Vector3(0, 0.95, 0.505), Vector3(0.02, 1.8, 0.01), _dunkel, false, dreh, false)
	for s in [-0.08, 0.08]:
		bau.block(wand + b * Vector3(s, 1.0, 0.52), Vector3(0.03, 0.16, 0.03), _blech, false, dreh, false)
	bau.block(wand + b * Vector3(0, 1.93, 0.25), Vector3(1.04, 0.05, 0.54), _dunkel, false, dreh, false)


## Werkzeugtafel: Lochblech mit Umrissen und ein paar hängenden Werkzeugen (Blöcke).
func _werkzeugtafel(ort: Vector3, normale: Vector3) -> void:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	bau.block(ort + normale * 0.03, Vector3(2.2, 1.3, 0.05), Stoffe.farbe(Color(0.2, 0.22, 0.2), 0.8), false, dreh, false)
	var stahl := Stoffe.metall(Color(0.5, 0.5, 0.48), 0.4, 0.9)
	var griff := Stoffe.farbe(Color(0.45, 0.12, 0.08), 0.7)
	for i in 7:
		var x := -0.9 + i * 0.3
		var laenge := 0.3 + 0.12 * (i % 3)
		bau.block(ort + b * Vector3(x, 0.25 - laenge / 2.0, 0.07), Vector3(0.05, laenge, 0.03), stahl, false, dreh, false)
		bau.block(ort + b * Vector3(x, 0.25 - laenge - 0.07, 0.07), Vector3(0.07, 0.16, 0.04), griff if i % 2 == 0 else _dunkel, false, dreh, false)
	bau.block(ort + b * Vector3(0.75, 0.42, 0.07), Vector3(0.5, 0.08, 0.03), stahl, false, dreh, false)
	bau.block(ort + b * Vector3(-0.5, 0.45, 0.07), Vector3(0.36, 0.12, 0.04), _dunkel, false, dreh, false)
	_schild("WERKZEUG ZURÜCKHÄNGEN", ort + b * Vector3(0, 0.82, 0.03), normale, 0.0035, Color(0.9, 0.86, 0.7, 0.7))


## Abzug: Laborkasten an der Wand mit Glasfront, innen dunkel, oben ein Abluftrohr.
func _abzug(wand: Vector3, normale: Vector3) -> void:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	var weiss := Stoffe.farbe(Color(0.62, 0.65, 0.64), 0.6)
	bau.block(wand + b * Vector3(0, 0.45, 0.4), Vector3(1.6, 0.9, 0.8), weiss, false, dreh)
	bau.block(wand + b * Vector3(0, 2.25, 0.4), Vector3(1.6, 0.5, 0.8), weiss, false, dreh)
	for s in [-0.77, 0.77]:
		bau.block(wand + b * Vector3(s, 1.45, 0.4), Vector3(0.06, 1.1, 0.8), weiss, false, dreh)
	bau.block(wand + b * Vector3(0, 1.45, 0.06), Vector3(1.5, 1.1, 0.04), Stoffe.dunkel(), false, dreh, false)
	bau.block(wand + b * Vector3(0, 1.6, 0.78), Vector3(1.48, 0.8, 0.02), Stoffe.glas(), false, dreh, false)
	bau.block(wand + b * Vector3(0, 0.93, 0.42), Vector3(1.5, 0.04, 0.76), Stoffe.metall(Color(0.2, 0.2, 0.2), 0.4, 0.6), false, dreh, false)
	for i in 3:
		bau.zylinder(wand + b * Vector3(-0.4 + i * 0.35, 1.08, 0.4), 0.05, 0.24, Stoffe.glas(Color(0.5, 0.8, 0.6, 0.4)), Vector3.UP, false, 8)
	_rohr(wand + b * Vector3(0, 2.5, 0.4), wand + b * Vector3(0, 3.9, 0.4), 0.14, _blech)
	bau.kollision(Transform3D(b, wand + b * Vector3(0, 1.25, 0.4)), Vector3(1.6, 2.5, 0.8))


## Probenregal: offenes Stahlregal mit Gläsern und Kanistern.
func _probenregal(wand: Vector3, normale: Vector3) -> void:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	for s in [-0.85, 0.85]:
		bau.block(wand + b * Vector3(s, 1.1, 0.25), Vector3(0.05, 2.2, 0.45), _blech, false, dreh)
	for i in 4:
		var y := 0.25 + i * 0.6
		bau.block(wand + b * Vector3(0, y, 0.25), Vector3(1.7, 0.04, 0.45), _blech, false, dreh, false)
		for k in 5:
			if _zufall.randf() < 0.25:
				continue
			var x := -0.68 + k * 0.34 + _zufall.randf_range(-0.04, 0.04)
			if _zufall.randf() < 0.6:
				var farbe: Color = [Color(0.5, 0.8, 0.6, 0.45), Color(0.8, 0.7, 0.3, 0.45), Color(0.6, 0.7, 0.85, 0.4)][_zufall.randi() % 3]
				bau.zylinder(wand + b * Vector3(x, y + 0.16, 0.25), 0.07, 0.28, Stoffe.glas(farbe), Vector3.UP, false, 8)
			else:
				bau.block(wand + b * Vector3(x, y + 0.15, 0.25), Vector3(0.2, 0.26, 0.26), Stoffe.farbe(Color(0.75, 0.75, 0.7), 0.7), false, dreh, false)
	bau.kollision(Transform3D(b, wand + b * Vector3(0, 1.1, 0.25)), Vector3(1.75, 2.2, 0.5))


# --- Möbel, Maschinen, Lagergut ----------------------------------------------------------------------


## Betonleitwand (New-Jersey-Profil aus zwei Stufen): hüfthohe Deckung.
func _leitwand(ort: Vector3, drehung: float) -> void:
	var beton := Stoffe.beton(Color(0.55, 0.54, 0.5), 0.9, 0.5)
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	bau.block(ort + Vector3(0, 0.2, 0), Vector3(2.4, 0.4, 0.62), beton, false, drehung)
	bau.block(ort + Vector3(0, 0.62, 0), Vector3(2.4, 0.46, 0.3), beton, false, drehung)
	bau.block(ort + b * Vector3(0, 0.32, 0.315), Vector3(2.4, 0.12, 0.01), Stoffe.warnstreifen(), false, drehung, false)
	bau.kollision(Transform3D(b, ort + Vector3(0, 0.45, 0)), Vector3(2.4, 0.9, 0.62))


## Große Kabeltrommel aus Holz auf der Seite liegend.
func _kabeltrommel(ort: Vector3, drehung: float) -> void:
	var holz := Stoffe.farbe(Color(0.36, 0.25, 0.15), 0.9)
	var achse := Basis(Vector3.UP, deg_to_rad(drehung))
	for seite in [-0.45, 0.45]:
		var scheibe := bau.zylinder(ort + achse * Vector3(seite, 0.85, 0), 0.85, 0.08, holz, Vector3.RIGHT, false, 18)
		scheibe.rotation_degrees.y = drehung
	var kern := bau.zylinder(ort + Vector3(0, 0.85, 0), 0.55, 0.82, Stoffe.metall(Color(0.08, 0.08, 0.08), 0.7, 0.3), Vector3.RIGHT, false, 18)
	kern.rotation_degrees.y = drehung
	bau.kollision(Transform3D(achse, ort + Vector3(0, 0.85, 0)), Vector3(1.0, 1.7, 1.6))


## Kisten auf Paletten in einer Ecke: dahinter ist es dunkel.
func _kistenstapel(ort: Vector3) -> void:
	_palette(ort, 8.0)
	bau.modell(FABRIK + "box-large.glb", ort + Vector3(1.2, 0, 0.3), -15.0, 1.1)
	bau.modell(FABRIK + "box-large.glb", ort + Vector3(1.1, 0.55, 0.2), 20.0, 1.0)
	bau.modell(FABRIK + "box-wide.glb", ort + Vector3(0.2, 0, 1.4), 80.0, 1.0)


## Förderwagen (Lore) mit Schutt.
func _lore(ort: Vector3) -> void:
	var rost := Stoffe.metall(Color(0.32, 0.22, 0.14), 0.75, 0.6)
	bau.block(ort + Vector3(0, 0.75, 0), Vector3(1.1, 0.8, 1.7), rost, false)
	bau.block(ort + Vector3(0, 1.12, 0), Vector3(0.95, 0.06, 1.55), Stoffe.beton(Color(0.3, 0.29, 0.27), 0.95, 0.8), false, 0.0, false)
	for z in [-0.55, 0.55]:
		for x in [-0.55, 0.55]:
			bau.zylinder(ort + Vector3(x, 0.22, z), 0.2, 0.08, Stoffe.metall(Color(0.12, 0.12, 0.12), 0.6), Vector3.RIGHT)
	bau.kollision(Transform3D(Basis.IDENTITY, ort + Vector3(0, 0.6, 0)), Vector3(1.1, 1.2, 1.7))


func _tank(fuss: Vector3, farbe: Color) -> void:
	var r := 0.7
	bau.zylinder(fuss + Vector3(0, 0.2, 0), r + 0.15, 0.4, _stahl, Vector3.UP, true)
	bau.zylinder(fuss + Vector3(0, 3.05, 0), r + 0.15, 0.3, _stahl)
	var fluessig := Stoffe.fluessigkeit(farbe, 1.8)
	var inhalt := bau.zylinder(fuss + Vector3(0, 1.55, 0), r - 0.06, 2.3, fluessig)
	inhalt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var huelle := bau.zylinder(fuss + Vector3(0, 1.8, 0), r, 2.8, Stoffe.glas(Color(0.7, 0.85, 0.85, 0.12)), Vector3.UP, true)
	huelle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for w in [0.0, 120.0, 240.0]:
		var o := Basis(Vector3.UP, deg_to_rad(w)) * Vector3(r + 0.02, 0, 0)
		bau.block(fuss + o + Vector3(0, 1.8, 0), Vector3(0.06, 2.8, 0.06), _stahl, false, w)
	_rohr(fuss + Vector3(0, 3.2, 0), fuss + Vector3(0, 4.5, 0), 0.12)
	var l := OmniLight3D.new()
	l.position = fuss + Vector3(0, 1.6, 0) + Vector3(1.0, 0, 0).rotated(Vector3.UP, 0.0)
	l.light_color = farbe
	l.light_energy = 1.6
	l.omni_range = 5.0
	l.light_volumetric_fog_energy = 1.5
	l.light_cull_mask = bau.ebene | Beleuchtung.ALLGEMEIN
	Bau.ausblenden(l)
	bau.wurzel.add_child(l)
	licht.am_netz(l, fluessig, 0.3)


func _labortisch(ort: Vector3, drehung: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	bau.block(ort + b * Vector3(0, 0.88, 0), Vector3(3.2, 0.06, 1.0), Stoffe.metall(Color(0.6, 0.62, 0.62), 0.3, 0.7), false, drehung)
	bau.block(ort + b * Vector3(0, 0.45, 0), Vector3(3.0, 0.85, 0.9), Stoffe.farbe(Color(0.75, 0.77, 0.76), 0.6), false, drehung)
	bau.kollision(Transform3D(b, ort + Vector3(0, 0.46, 0)), Vector3(3.2, 0.92, 1.0))
	bau.modell(STATION + "computer-screen.glb", ort + b * Vector3(-0.8, 0.91, 0.1), drehung + 180.0, 1.6, false)
	bau.modell(STATION + "computer-wide.glb", ort + b * Vector3(0.7, 0.91, 0.0), drehung + 180.0, 1.6, false)
	var schirm := OmniLight3D.new()
	schirm.position = ort + b * Vector3(-0.8, 1.4, -0.6)
	schirm.light_color = Color(0.4, 0.75, 1.0)
	schirm.light_energy = 0.6
	schirm.omni_range = 2.5
	schirm.light_cull_mask = bau.ebene | Beleuchtung.ALLGEMEIN
	Bau.ausblenden(schirm)
	bau.wurzel.add_child(schirm)
	licht.am_netz(schirm)


func _esstisch(ort: Vector3, drehung := 0.0) -> void:
	bau.modell(STATION + "table-large.glb", ort, drehung, 1.85)
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	# Tablett mit Becher auf dem Tisch
	var tablett := ort + b * Vector3(_zufall.randf_range(-0.6, 0.6), 0.755, _zufall.randf_range(-0.2, 0.2))
	bau.block(tablett, Vector3(0.42, 0.02, 0.3), Stoffe.farbe(Color(0.5, 0.44, 0.32), 0.6), false, drehung + _zufall.randf_range(-15, 15), false)
	bau.zylinder(tablett + Vector3(0.08, 0.06, 0.04), 0.035, 0.1, Stoffe.farbe(Color(0.85, 0.84, 0.8), 0.4), Vector3.UP, false, 10)
	for x in [-0.8, 0.8]:
		for seite in [-1.0, 1.0]:
			var stuhl := ort + b * Vector3(x + _zufall.randf_range(-0.1, 0.1), 0, seite * 1.15)
			var umgekippt := _zufall.randf() < 0.15
			var m := bau.modell(STATION + "chair.glb", stuhl, drehung + (0.0 if seite < 0 else 180.0) + _zufall.randf_range(-20, 20), 1.7, false)
			if m and umgekippt:
				m.rotation.x = deg_to_rad(-80.0)
				m.position.y = 0.2


## Tisch auf die lange Kante gekippt, Platte nach vorn (lokal −Z): brusthohe Deckung.
func _barrikadentisch(ort: Vector3, drehung: float) -> void:
	var m := bau.modell(STATION + "table-large.glb", ort + Vector3(0, 0.675, 0), drehung, 1.5, false)
	if m:
		m.rotation = Vector3(deg_to_rad(-90.0), deg_to_rad(drehung), 0.0)
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	bau.kollision(Transform3D(b, ort + b * Vector3(0, 0.675, -0.3)), Vector3(2.1, 1.35, 0.6))


## Getränkeautomat an der Wand mit leuchtender Front (selbstleuchtend, keine Lampe).
func _automat(wand: Vector3, normale: Vector3, farbe: Color, licht_farbe: Color) -> void:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	var mitte := wand + normale * 0.42
	bau.block(mitte + Vector3(0, 0.95, 0), Vector3(1.0, 1.9, 0.8), Stoffe.metall(farbe, 0.4, 0.5), true, dreh)
	bau.block(mitte + b * Vector3(-0.12, 1.2, 0.405), Vector3(0.62, 1.1, 0.02), Stoffe.leucht(licht_farbe, 1.4), false, dreh, false)
	for y in [0.85, 1.1, 1.35]:
		bau.block(mitte + b * Vector3(-0.12, y, 0.418), Vector3(0.58, 0.025, 0.01), Stoffe.farbe(farbe.darkened(0.5), 0.6), false, dreh, false)
	bau.block(mitte + b * Vector3(0.33, 1.25, 0.405), Vector3(0.16, 0.5, 0.02), Stoffe.metall(Color(0.15, 0.15, 0.16), 0.4), false, dreh, false)
	bau.block(mitte + b * Vector3(0.0, 0.32, 0.405), Vector3(0.6, 0.2, 0.02), Stoffe.dunkel(), false, dreh, false)
	_schild("KALT", mitte + b * Vector3(-0.12, 1.82, 0.41), normale, 0.0028, Color(1, 1, 1, 0.8))


## Schwarzes Brett mit Zetteln an der Wand.
func _brett(ort: Vector3, normale: Vector3) -> void:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	bau.block(ort + normale * 0.03, Vector3(1.5, 0.95, 0.05), Stoffe.farbe(Color(0.42, 0.3, 0.18), 0.9), false, dreh, false)
	var papier := Stoffe.farbe(Color(0.82, 0.8, 0.72), 0.9)
	for i in 6:
		var p := Vector3(-0.5 + (i % 3) * 0.5 + _zufall.randf_range(-0.08, 0.08), 0.2 - int(i / 3.0) * 0.42 + _zufall.randf_range(-0.05, 0.05), 0.06)
		var zettel := bau.block(ort + b * p, Vector3(0.24, 0.3, 0.005), papier, false, dreh, false)
		zettel.rotate_object_local(Vector3.FORWARD, _zufall.randf_range(-0.15, 0.15))
	_schild("AUSHANG", ort + b * Vector3(0, 0.6, 0.03), normale, 0.003)


## Gassenschild an der Stirnseite eines Hochregals: gelbe Tafel mit Buchstabe.
func _gassenschild(name: String, ort: Vector3, normale: Vector3) -> void:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	bau.block(ort + Vector3(0, 3.95, 0) + normale * 0.02, Vector3(0.9, 0.5, 0.03), Stoffe.farbe(Color(0.85, 0.62, 0.1), 0.6), false, dreh, false)
	_schild(name, ort + Vector3(0, 3.92, 0) + normale * 0.04, normale, 0.004, Color(0.06, 0.06, 0.06))


## Rolltor in der Wand: geripptes Torblatt, Führungsschienen mit Warnstreifen, Kasten oben, Bedienkasten daneben.
func _rolltor(wand: Vector3, normale: Vector3, breite := 3.6, hoehe := 3.4) -> void:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	var blech := Stoffe.metall(Color(0.42, 0.44, 0.43), 0.55, 0.7)
	bau.block(wand + b * Vector3(0, hoehe / 2.0, 0.05), Vector3(breite, hoehe, 0.1), blech, true, dreh)
	var y := 0.25
	while y < hoehe:
		bau.block(wand + b * Vector3(0, y, 0.11), Vector3(breite - 0.04, 0.05, 0.03), Stoffe.metall(Color(0.33, 0.35, 0.34), 0.6, 0.7), false, dreh, false)
		y += 0.42
	for s in [-1.0, 1.0]:
		bau.block(wand + b * Vector3(s * (breite / 2.0 + 0.1), hoehe / 2.0, 0.1), Vector3(0.2, hoehe, 0.2), Stoffe.warnstreifen(), true, dreh)
	bau.block(wand + b * Vector3(0, hoehe + 0.25, 0.2), Vector3(breite + 0.4, 0.5, 0.4), Stoffe.metall(Color(0.2, 0.22, 0.24), 0.5, 0.7), true, dreh)
	var kasten := wand + b * Vector3(breite / 2.0 + 0.6, 1.35, 0.08)
	bau.block(kasten, Vector3(0.3, 0.42, 0.14), Stoffe.metall(Color(0.7, 0.55, 0.1), 0.5, 0.5), false, dreh, false)
	bau.block(kasten + b * Vector3(0, 0.08, 0.075), Vector3(0.07, 0.07, 0.02), Stoffe.leucht(Color(0.3, 1.0, 0.4), 1.5), false, dreh, false)
	bau.block(kasten + b * Vector3(0, -0.06, 0.075), Vector3(0.07, 0.07, 0.02), Stoffe.leucht(Color(1.0, 0.2, 0.1), 1.5), false, dreh, false)
	_schild("LADERAMPE 2", wand + b * Vector3(0, hoehe + 0.25, 0.41), normale, 0.005, Color(0.95, 0.85, 0.3, 0.85))


## Gabelstapler aus Kästen; Gabeln zeigen nach lokal +Z und tragen eine Palette mit Kisten.
func _gabelstapler(ort: Vector3, drehung: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	var gelb := Stoffe.metall(Color(0.85, 0.58, 0.08), 0.5, 0.35)
	var dunkel := Stoffe.metall(Color(0.12, 0.12, 0.13), 0.6, 0.6)
	var teil := func(lokal: Vector3, groesse: Vector3, stoff: Material, schatten := true) -> void:
		bau.block(ort + b * lokal, groesse, stoff, false, drehung, schatten)
	teil.call(Vector3(0, 0.6, 0), Vector3(1.1, 0.7, 1.8), gelb)
	teil.call(Vector3(0, 0.8, -0.8), Vector3(1.1, 0.9, 0.4), dunkel)
	teil.call(Vector3(0, 1.0, -0.1), Vector3(0.5, 0.12, 0.5), dunkel, false)
	teil.call(Vector3(0, 1.3, -0.35), Vector3(0.5, 0.5, 0.1), dunkel, false)
	teil.call(Vector3(0, 1.3, 0.5), Vector3(0.06, 0.4, 0.06), dunkel, false)
	for x in [-0.5, 0.5]:
		for z in [-0.6, 0.6]:
			teil.call(Vector3(x, 1.65, z), Vector3(0.06, 1.3, 0.06), dunkel, false)
		teil.call(Vector3(x * 0.8, 1.35, 1.0), Vector3(0.1, 2.5, 0.1), dunkel)
	teil.call(Vector3(0, 2.32, 0), Vector3(1.1, 0.05, 1.3), gelb)
	var gabel := 0.85
	teil.call(Vector3(0, gabel + 0.2, 1.08), Vector3(0.9, 0.4, 0.06), dunkel)
	for x in [-0.25, 0.25]:
		teil.call(Vector3(x, gabel, 1.6), Vector3(0.1, 0.05, 1.0), dunkel, false)
	for x in [-0.58, 0.58]:
		for z in [-0.6, 0.6]:
			var rad := bau.zylinder(ort + b * Vector3(x, 0.25, z), 0.25, 0.2, Stoffe.farbe(Color(0.06, 0.06, 0.06), 0.9), Vector3.RIGHT, false, 14)
			rad.basis = b * rad.basis
	bau.modell(PROPS + "pallet.gltf", ort + b * Vector3(0, gabel + 0.03, 1.6), drehung, 1.2, false)
	bau.modell(FABRIK + "box-large.glb", ort + b * Vector3(0, gabel + 0.2, 1.55), drehung + 4.0, 0.95, false)
	bau.kollision(Transform3D(b, ort + b * Vector3(0, 1.2, 0.35)), Vector3(1.2, 2.4, 2.9))


## Zwei Spinde nebeneinander (1,2 m breit), Türen zeigen zur normale; offen = eine Tür steht auf.
func _spinde(ort: Vector3, normale: Vector3, offen := false) -> void:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	var blech := Stoffe.metall(Color(0.3, 0.37, 0.34), 0.5, 0.6)
	bau.block(ort + Vector3(0, 0.95, 0), Vector3(1.2, 1.9, 0.5), blech, true, dreh)
	bau.block(ort + b * Vector3(0, 0.95, 0.255), Vector3(0.02, 1.86, 0.01), Stoffe.dunkel(), false, dreh, false)
	bau.block(ort + b * Vector3(0, 1.6, 0.256), Vector3(0.96, 0.1, 0.01), Stoffe.farbe(Color(0.1, 0.11, 0.11), 0.8), false, dreh, false)
	if offen:
		bau.block(ort + b * Vector3(-0.6, 0.95, 0.53), Vector3(0.02, 1.84, 0.56), blech, false, dreh + 12.0, false)
		bau.block(ort + b * Vector3(-0.3, 0.95, 0.252), Vector3(0.56, 1.84, 0.02), Stoffe.dunkel(), false, dreh, false)


func _stockbett(ort: Vector3) -> void:
	var rahmen := Stoffe.metall(Color(0.25, 0.3, 0.27), 0.55, 0.7)
	for x in [-0.55, 0.55]:
		for z in [-1.0, 1.0]:
			bau.block(ort + Vector3(x, 0.95, z), Vector3(0.06, 1.9, 0.06), rahmen, false)
	for y in [0.0, 1.05]:
		bau.modell(STATION + "bed-single.glb", ort + Vector3(0, y, 0), 0.0, 2.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, ort + Vector3(0, 0.95, 0)), Vector3(1.2, 1.9, 2.1))


## Schwerlastregal 2,5 m mit drei Böden, darauf Kisten und Fässer.
func _regal(ort: Vector3) -> void:
	var blau := Stoffe.metall(Color(0.12, 0.2, 0.36), 0.55, 0.6)
	var orange := Stoffe.metall(Color(0.65, 0.32, 0.08), 0.55, 0.6)
	for x in [-0.45, 0.45]:
		for z in [-1.2, 1.2]:
			bau.block(ort + Vector3(x, 1.8, z), Vector3(0.08, 3.6, 0.08), blau, false)
	for y in [0.15, 1.3, 2.45, 3.55]:
		bau.block(ort + Vector3(0, y, 0), Vector3(1.0, 0.06, 2.5), Stoffe.metall(Color(0.3, 0.3, 0.29), 0.6, 0.6), false)
		for x in [-0.47, 0.47]:
			bau.block(ort + Vector3(x, y - 0.06, 0), Vector3(0.06, 0.1, 2.5), orange, false)
	bau.kollision(Transform3D(Basis.IDENTITY, ort + Vector3(0, 1.8, 0)), Vector3(1.0, 3.6, 2.5))
	var kisten := ["box-large.glb", "box-long.glb", "box-small.glb", "box-wide.glb"]
	for y in [0.18, 1.33, 2.48]:
		var z := -1.05
		while z < 1.0:
			if _zufall.randf() < 0.75:
				var k: String = kisten[_zufall.randi() % kisten.size()]
				if _zufall.randf() < 0.18:
					bau.modell(PROPS + "barrel.gltf", ort + Vector3(_zufall.randf_range(-0.1, 0.1), y, z + 0.3), _zufall.randf_range(0, 90), 0.85, false)
				else:
					bau.modell(FABRIK + k, ort + Vector3(_zufall.randf_range(-0.12, 0.12), y, z + 0.3), 90.0 + _zufall.randf_range(-8, 8), 0.82, false)
			z += 0.68


func _palette(ort: Vector3, drehung: float) -> void:
	bau.modell(PROPS + "pallet.gltf", ort, drehung, 1.2, false)
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	bau.modell(FABRIK + "box-large.glb", ort + Vector3(0, 0.17, 0) + b * Vector3(-0.1, 0, -0.2), drehung + 5.0, 0.95, false)
	bau.modell(FABRIK + "box-small.glb", ort + Vector3(0, 0.17, 0) + b * Vector3(0.2, 0, 0.45), drehung - 12.0, 0.95, false)
	if _zufall.randf() < 0.6:
		bau.modell(FABRIK + "box-wide.glb", ort + Vector3(0, 0.7, 0) + b * Vector3(-0.1, 0, -0.1), drehung + 80.0, 0.9, false)
	bau.kollision(Transform3D(b, ort + Vector3(0, 0.6, 0)), Vector3(1.1, 1.2, 1.5))


func _tisch(ort: Vector3, drehung: float, geraete: Array) -> void:
	bau.modell(STATION + "table-large.glb", ort, drehung, 1.85)
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	for i in geraete.size():
		bau.modell(geraete[i], ort + Vector3(0, 0.74, 0) + b * Vector3(-0.5 + i * 1.0, 0, 0), drehung + 180.0, 1.6, false)


# --- Munition und Granaten ---------------------------------------------------------------------------


func _munitionsschrank(wand: Vector3, normale: Vector3) -> void:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	var ort := wand + Vector3(0, 0, 0)
	bau.block(ort + b * Vector3(0, 1.45, 0.18), Vector3(1.3, 1.5, 0.34), Stoffe.farbe(Color(0.22, 0.3, 0.2), 0.6), true, dreh)
	bau.block(ort + b * Vector3(0, 1.45, 0.36), Vector3(1.16, 1.36, 0.03), Stoffe.metall(Color(0.12, 0.13, 0.12), 0.5), false, dreh)
	bau.block(ort + b * Vector3(0, 1.05, 0.42), Vector3(1.1, 0.04, 0.16), Stoffe.metall(Color(0.3, 0.3, 0.3), 0.5), false, dreh)
	for i in 3:
		bau.modell(FABRIK + "box-small.glb", ort + b * Vector3(-0.35 + i * 0.35, 1.08, 0.42), dreh + 90.0, 0.4, false)
	var waffe := bau.modell("res://assets/waffen/dienstpistole.glb", ort + b * Vector3(0, 1.62, 0.4), dreh + 90.0, 0.32, false, -1.0)
	if waffe:
		waffe.rotation_degrees.z = 0.0
	_schild("PISTOLENMUNITION · 250", ort + b * Vector3(0, 2.38, 0.38), normale, 0.0052, Color(0.85, 0.95, 0.75))
	var l := OmniLight3D.new()
	l.position = ort + b * Vector3(0, 2.0, 0.8)
	l.light_color = Color(0.75, 1.0, 0.7)
	l.light_energy = 0.7
	l.omni_range = 2.2
	l.light_cull_mask = bau.ebene | Beleuchtung.ALLGEMEIN
	bau.wurzel.add_child(l)
	bunker.munitionsschrank(ort, normale)


## Munitionskiste an der Wand (kaufen/munitionskiste.gd): grüne Kiste mit Warnstreifen, füllt jede Waffe auf.
func _munitionskiste(wand: Vector3, normale: Vector3) -> Munitionskiste:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	var dunkel := Stoffe.metall(Color(0.1, 0.1, 0.1), 0.6, 0.7)
	bau.block(wand + b * Vector3(0, 0.45, 0.55), Vector3(1.8, 0.9, 1.0), Stoffe.metall(Color(0.22, 0.28, 0.2), 0.6, 0.5), true, dreh)
	bau.block(wand + b * Vector3(0, 0.92, 0.55), Vector3(1.85, 0.06, 1.05), dunkel, false, dreh, false)
	bau.block(wand + b * Vector3(0, 0.6, 1.06), Vector3(1.0, 0.25, 0.02), Stoffe.warnstreifen(), false, dreh, false)
	for i in 3:
		bau.modell(FABRIK + "box-small.glb", wand + b * Vector3(-0.5 + i * 0.5, 0.95, 0.5), dreh + 90.0, 0.45, false)
	_schild("MUNITIONSKISTE", wand + b * Vector3(0, 1.75, 0.16), normale, 0.0034, Color(0.85, 0.95, 0.75))
	_schild("ALLE WAFFEN", wand + b * Vector3(0, 1.48, 0.16), normale, 0.0022, Color(0.85, 0.95, 0.75, 0.8))
	var l := OmniLight3D.new()
	l.position = wand + b * Vector3(0, 1.8, 1.0)
	l.light_color = Color(0.75, 1.0, 0.7)
	l.light_energy = 0.7
	l.omni_range = 2.4
	l.light_cull_mask = bau.ebene | Beleuchtung.ALLGEMEIN
	bau.wurzel.add_child(l)
	var k := Munitionskiste.new()
	k.konto = bunker.konto
	k.reichweite = 2.4
	k.position = wand + b * Vector3(0, 1.1, 0.9)
	bunker.add_child(k)
	return k


## Granatkiste an der Wand (kaufen/granatkiste.gd). art "hand": offene Holzkiste voller Handgranaten, füllt den Gürtel auf.
## art "kern": dunkler Stahlkoffer mit leuchtenden Resonanzkernen, gibt einen Kern (nur mit Strom).
func _granatkiste(wand: Vector3, normale: Vector3, art: String) -> Granatkiste:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	var dunkel := Stoffe.metall(Color(0.07, 0.07, 0.07), 0.7, 0.4)
	if art == "kern":
		var koffer := Stoffe.metall(Color(0.13, 0.13, 0.15), 0.45, 0.8)
		bau.block(wand + b * Vector3(0, 0.4, 0.45), Vector3(1.3, 0.8, 0.8), koffer, true, dreh)
		bau.block(wand + b * Vector3(0, 0.82, 0.45), Vector3(1.34, 0.05, 0.84), dunkel, false, dreh, false)
		var farbe := Color(0.62, 0.3, 1.0)
		for i in 3:
			var ort := wand + b * Vector3(-0.4 + i * 0.4, 0.93, 0.45)
			bau.block(ort, Vector3(0.12, 0.12, 0.12), Wirkung._leucht(farbe.lerp(Color(0.25, 0.9, 1.0), i / 2.0), 0.95), false, dreh + 20.0 * i, false)
			bau.block(ort, Vector3(0.17, 0.17, 0.17), Stoffe.glas(Color(0.7, 0.7, 0.9, 0.15)), false, dreh, false)
		bau.block(wand + b * Vector3(0, 0.55, 0.86), Vector3(0.9, 0.08, 0.02), Stoffe.leucht(farbe, 2.0), false, dreh, false)
	else:
		var holz := Stoffe.farbe(Color(0.3, 0.22, 0.13), 0.85)
		bau.block(wand + b * Vector3(0, 0.35, 0.5), Vector3(1.4, 0.7, 0.9), holz, true, dreh)
		bau.block(wand + b * Vector3(0, 0.71, 0.5), Vector3(1.26, 0.02, 0.76), dunkel, false, dreh, false)
		bau.block(wand + b * Vector3(0, 1.05, 0.06), Vector3(1.4, 0.7, 0.06), holz, false, dreh, false)   # Deckel an der Wand
		bau.block(wand + b * Vector3(0, 0.35, 0.96), Vector3(0.8, 0.12, 0.02), Stoffe.farbe(Color(0.7, 0.66, 0.5), 0.8), false, dreh, false)
		var oliv := Stoffe.metall(Color(0.2, 0.22, 0.17), 0.6, 0.6)
		for i in 8:
			var ort := wand + b * Vector3(-0.48 + (i % 4) * 0.32, 0.77, 0.32 + int(i / 4.0) * 0.36)
			bau.block(ort, Vector3(0.1, 0.12, 0.1), oliv, false, dreh + _zufall.randf_range(-15, 15), false)
			bau.block(ort + Vector3(0, 0.08, 0), Vector3(0.04, 0.04, 0.04), dunkel, false, dreh, false)
	_schild("RESONANZKERNE" if art == "kern" else "HANDGRANATEN", wand + b * Vector3(0, 1.75, 0.16), normale, 0.0034,
		Color(0.8, 0.7, 1.0) if art == "kern" else Color(0.9, 0.85, 0.65))
	var l := OmniLight3D.new()
	l.position = wand + b * Vector3(0, 1.5, 0.9)
	l.light_color = Color(0.62, 0.3, 1.0) if art == "kern" else Color(1.0, 0.85, 0.6)
	l.light_energy = 0.8
	l.omni_range = 2.6
	l.light_cull_mask = bau.ebene | Beleuchtung.ALLGEMEIN
	bau.wurzel.add_child(l)
	var k := Granatkiste.new(art)
	k.konto = bunker.konto
	k.reichweite = 2.4
	if art == "kern":
		k.strom_da = Callable(licht, "get").bind("strom")
	k.position = wand + b * Vector3(0, 1.0, 0.9)
	bunker.add_child(k)
	return k


# --- Bühne: Strahler, Pfeiler, Leuchtkästen, Geländer, Glasröhren, Schauwaffen ------------------------------


## Schrift ohne Schattierung (für Leuchtkästen und kleine Nummern).
func _fertig_schild(text: String, ort: Vector3, normale: Vector3, groesse: float, farbe: Color) -> Label3D:
	var s := Label3D.new()
	s.text = text
	s.font_size = 96
	s.pixel_size = groesse
	s.modulate = farbe
	s.outline_size = 0
	s.position = ort
	s.rotation.y = atan2(normale.x, normale.z)
	s.layers = bau.ebene
	s.double_sided = false
	bau.wurzel.add_child(s)
	return s


## Leuchtkasten an der Wand: dunkler Rahmen, leuchtende Scheibe, dunkle Schrift. ort = Mitte auf der Wandlinie.
func _leuchtkasten(text: String, ort: Vector3, normale: Vector3, breite: float, farbe: Color, hoehe := 0.5, energie := 0.9) -> void:
	var dreh := _dreh(normale)
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	bau.block(ort + b * Vector3(0, 0, 0.05), Vector3(breite + 0.1, hoehe + 0.08, 0.1), _dunkel, false, dreh, false)
	bau.block(ort + b * Vector3(0, 0, 0.102), Vector3(breite, hoehe - 0.06, 0.01), Stoffe.leucht(farbe, energie), false, dreh, false)
	_fertig_schild(text, ort + b * Vector3(0, 0, 0.112), normale, hoehe * 0.0078, Color(0.04, 0.04, 0.04)).shaded = false


## Strahler: Kegel von ort nach ziel. netz = geht erst mit dem Strom an.
func _strahler(ort: Vector3, ziel: Vector3, energie := 8.0, winkel := 30.0, farbe := Color(0.85, 0.92, 1.0), netz := true,
		schatten := false, stoff: StandardMaterial3D = null) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.position = ort
	bau.wurzel.add_child(l)
	var hoch := Vector3.UP if absf((ziel - ort).normalized().y) < 0.98 else Vector3.FORWARD
	l.look_at_from_position(ort, ziel, hoch)
	l.light_color = farbe
	l.light_energy = energie
	l.spot_range = ort.distance_to(ziel) * 1.5 + 2.0
	l.spot_angle = winkel
	l.spot_attenuation = 0.8
	l.light_volumetric_fog_energy = 2.0
	l.light_cull_mask = bau.ebene | Beleuchtung.ALLGEMEIN
	licht._schatten(l, schatten)
	Bau.ausblenden(l, 34.0)
	if netz:
		licht.am_netz(l, stoff)
	return l


## Glimmen ohne Schatten (Tanks, Anzeigen, Becken). rest = Anteil, der auch ohne Strom leuchtet.
func _glimmen(ort: Vector3, farbe: Color, energie: float, weite: float, stoff: StandardMaterial3D = null, rest := 0.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = ort
	l.light_color = farbe
	l.light_energy = energie
	l.omni_range = weite
	l.omni_attenuation = 1.4
	l.light_volumetric_fog_energy = 1.4
	l.light_cull_mask = bau.ebene | Beleuchtung.ALLGEMEIN
	Bau.ausblenden(l, 30.0)
	bau.wurzel.add_child(l)
	licht.am_netz(l, stoff, rest)
	return l


## Betonpfeiler vom Boden bis hoehe, unten Warnanstrich, oben ein Stahlkragen.
func _pfeiler(fuss: Vector3, dicke: float, hoehe: float, warn := true) -> void:
	bau.block(fuss + Vector3(0, hoehe / 2.0, 0), Vector3(dicke, hoehe, dicke), Stoffe.beton(Color(0.4, 0.4, 0.38), 0.85, 0.4))
	if warn:
		bau.block(fuss + Vector3(0, 0.55, 0), Vector3(dicke + 0.04, 1.1, dicke + 0.04), Stoffe.warnstreifen(), false, 0.0, false)
	bau.block(fuss + Vector3(0, hoehe - 0.25, 0), Vector3(dicke + 0.3, 0.5, dicke + 0.3), _stahl, false, 0.0, false)


## Geländer von a nach b (Bodenpunkte): Pfosten alle 1,5 m, Handlauf und Knieleiste. fest = sperrt den Weg.
func _gelaender(a: Vector3, b: Vector3, fest := true, hoehe := 1.05) -> void:
	var gelb := Stoffe.farbe(Color(0.72, 0.58, 0.12), 0.5)
	var n := maxi(1, int(round(a.distance_to(b) / 1.5)))
	for i in n + 1:
		bau.zylinder(a.lerp(b, float(i) / n) + Vector3(0, hoehe / 2.0, 0), 0.035, hoehe, gelb, Vector3.UP, false, 8)
	_rohr(a + Vector3(0, hoehe, 0), b + Vector3(0, hoehe, 0), 0.035, gelb)
	_rohr(a + Vector3(0, hoehe * 0.5, 0), b + Vector3(0, hoehe * 0.5, 0), 0.022, gelb)
	if fest:
		var m := (a + b) / 2.0
		var gier := atan2(b.x - a.x, b.z - a.z)
		bau.kollision(Transform3D(Basis(Vector3.UP, gier), m + Vector3(0, hoehe / 2.0, 0)), Vector3(0.12, hoehe, a.distance_to(b)))


## Leuchtstreifen (dünner leuchtender Balken) von a nach b.
func _leuchtband(a: Vector3, b: Vector3, stoff: Material, dicke := 0.05) -> void:
	var m := (a + b) / 2.0
	var d := b - a
	if absf(d.y) > maxf(absf(d.x), absf(d.z)):
		bau.block(m, Vector3(dicke, d.length(), dicke), stoff, false, 0.0, false)
	else:
		bau.block(m, Vector3(dicke, dicke, d.length()), stoff, false, rad_to_deg(atan2(d.x, d.z)), false)


## Glasröhre vom Boden: Sockel, Deckel, Glas. Gibt die Mitte in halber Höhe zurück (für den Inhalt).
func _glasroehre(fuss: Vector3, radius: float, hoehe: float, fest := true) -> Vector3:
	bau.zylinder(fuss + Vector3(0, 0.15, 0), radius + 0.12, 0.3, _dunkel, Vector3.UP, false, 16)
	bau.zylinder(fuss + Vector3(0, hoehe - 0.12, 0), radius + 0.12, 0.24, _dunkel, Vector3.UP, false, 16)
	var glas := bau.zylinder(fuss + Vector3(0, hoehe / 2.0, 0), radius, hoehe - 0.5, Stoffe.glas(Color(0.7, 0.88, 0.9, 0.13)), Vector3.UP, false, 16)
	glas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if fest:
		bau.kollision(Transform3D(Basis.IDENTITY, fuss + Vector3(0, hoehe / 2.0, 0)), Vector3(radius * 1.8, hoehe, radius * 1.8))
	return fuss + Vector3(0, hoehe / 2.0, 0)


## Schutzanzug aus Kästen (hängt am Haken oder steht in der Röhre). fuss = unter den Stiefeln.
func _schutzanzug(fuss: Vector3, drehung: float, lampe: Color, farbe := Color(0.78, 0.42, 0.1)) -> void:
	var stoff := Stoffe.farbe(farbe, 0.7)
	var helm := Stoffe.farbe(Color(0.82, 0.8, 0.74), 0.6)
	var visier := Stoffe.metall(Color(0.05, 0.07, 0.09), 0.15, 0.9)
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	bau.block(fuss + Vector3(0, 1.45, 0), Vector3(0.52, 0.7, 0.26), stoff, false, drehung, false)
	for x in [-0.14, 0.14]:
		bau.block(fuss + b * Vector3(x, 0.7, 0), Vector3(0.2, 0.8, 0.22), stoff, false, drehung, false)
		bau.block(fuss + b * Vector3(x, 0.22, 0.03), Vector3(0.22, 0.2, 0.3), _dunkel, false, drehung, false)
	for x in [-0.36, 0.36]:
		bau.block(fuss + b * Vector3(x, 1.4, 0), Vector3(0.16, 0.74, 0.18), stoff, false, drehung, false)
		bau.block(fuss + b * Vector3(x, 0.97, 0.02), Vector3(0.18, 0.16, 0.2), _dunkel, false, drehung, false)
	bau.block(fuss + Vector3(0, 1.98, 0), Vector3(0.34, 0.34, 0.32), helm, false, drehung, false)
	bau.block(fuss + b * Vector3(0, 2.0, 0.165), Vector3(0.26, 0.16, 0.01), visier, false, drehung, false)
	bau.block(fuss + b * Vector3(0, 1.5, -0.2), Vector3(0.36, 0.5, 0.16), _dunkel, false, drehung, false)
	bau.block(fuss + b * Vector3(0.17, 1.62, 0.135), Vector3(0.05, 0.05, 0.01), Stoffe.leucht(lampe, 2.0), false, drehung, false)


## Waffe als Schaustück (ohne Kauf): Modell der Waffe, auf laenge gebracht. drehung um die Hochachse, neigung = Lauf nach oben.
func _schauwaffe(kennung: String, ort: Vector3, drehung: float, laenge := 0.9, neigung := 0.0) -> void:
	var d := Arsenal.daten(kennung)
	if d == null or d.modell == "" or not ResourceLoader.exists(d.modell):
		return
	var m := bau.modell(d.modell, ort, drehung, 1.0, false, -1.0)
	if m == null:
		return
	var box := Bau.umriss(m)
	var s := laenge / maxf(box.size.x, 0.05)
	m.scale = Vector3.ONE * s
	m.rotation_degrees = Vector3(0, drehung, neigung)
	m.position = ort - m.basis * box.get_center()


## Blockmann aus Kästen (Schaustück: im Tank, auf dem Seziertisch). farbe = Haut.
func _blockmann(fuss: Vector3, drehung: float, farbe: Color, liegend := false) -> void:
	var haut := Stoffe.farbe(farbe, 0.8)
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	if liegend:
		b = b * Basis(Vector3.RIGHT, -PI / 2.0)
	for t: Array in [[Vector3(0, 1.2, 0), Vector3(0.5, 0.7, 0.28)], [Vector3(0, 1.78, 0), Vector3(0.36, 0.36, 0.34)],
			[Vector3(-0.14, 0.45, 0), Vector3(0.2, 0.9, 0.22)], [Vector3(0.14, 0.45, 0), Vector3(0.2, 0.9, 0.22)],
			[Vector3(-0.36, 1.15, 0.05), Vector3(0.16, 0.8, 0.18)], [Vector3(0.36, 1.2, 0.12), Vector3(0.16, 0.74, 0.18)]]:
		var netz := bau.block(fuss + b * (t[0] as Vector3), t[1], haut, false, 0.0, false)
		netz.basis = b


# --- Leben: Dinge zum Anfassen, Zerschießen und Finden (Notizen und Sätze der Sammlung in leben.gd) -----------------------------------------------------------------------------------

## Echte Meter, y über dem Boden des Raums.
func _p(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, _y + y, z)


func _gier(normale: Vector3) -> float:
	return atan2(normale.x, normale.z)


func _ding(art: String, x: float, y: float, z: float, nummer := 0, absetzen := false) -> Schiessding:
	return Schiessding.neu(bunker, art, _p(x, y, z), bau.ebene, nummer, absetzen)


## Schiessding an einem Ort in Spielkoordinaten (für Orte aus _ort und _wand).
func _dingo(art: String, ort: Vector3, nummer := 0, absetzen := false) -> Schiessding:
	return Schiessding.neu(bunker, art, ort, bau.ebene, nummer, absetzen)


func _gas(x: float, z: float) -> Schiessding:
	return _ding("gas", x, 0.0, z)


## Ein Grubenwichtel: zählt für die Sammlung, sobald er getroffen ist.
func _wichtel(ort: Vector3, drehung: float) -> Schiessding:
	var w := Schiessding.neu(bunker, "wichtel", ort, bau.ebene)
	w.rotation.y = deg_to_rad(drehung)
	bunker.sammlung.teil("wichtel")
	w.getroffen.connect(bunker.sammlung.treffer.bind("wichtel"))
	return w


## Brett an der Wand mit zwei Winkeln; mitte = Punkt an der Wand auf Höhe der Oberkante.
func _wandbrett(mitte: Vector3, normale: Vector3, breite: float) -> void:
	var dreh := rad_to_deg(_gier(normale))
	var b := Basis(Vector3.UP, _gier(normale))
	bau.block(mitte + b * Vector3(0, -0.02, 0.15), Vector3(breite, 0.04, 0.3), Stoffe.holz(Color(0.36, 0.26, 0.15), 0.7), true, dreh, false)
	for x in [-breite / 2.0 + 0.15, breite / 2.0 - 0.15]:
		bau.block(mitte + b * Vector3(x, -0.14, 0.1), Vector3(0.03, 0.2, 0.2), _dunkel, false, dreh, false)


func _holzkiste(ort: Vector3, groesse: Vector3, drehung: float) -> void:
	var holz := Stoffe.holz(Color(0.32, 0.23, 0.13), 0.8)
	bau.block(ort + Vector3(0, groesse.y / 2.0, 0), groesse, holz, true, drehung)
	bau.block(ort + Vector3(0, groesse.y * 0.5, 0), Vector3(groesse.x + 0.02, 0.07, groesse.z + 0.02), Stoffe.holz(Color(0.25, 0.18, 0.1), 0.85), false, drehung, false)


func _schalter(wand: Vector3, normale: Vector3, bereich: int) -> Lichtschalter:
	var s := Lichtschalter.new().bauen(bunker, Bunker.ebene_von(bereich), BunkerPlan.etage_von(wand.y), bau.ebene)
	bunker.add_child(s)
	s.global_position = wand
	s.rotation.y = _gier(normale)
	return s


func _schirm(wand: Vector3, normale: Vector3, breite: float, programm: String) -> Bildschirm:
	var s := Bildschirm.new().bauen(bunker, breite, bau.ebene, programm)
	bunker.add_child(s)
	s.global_position = wand
	s.rotation.y = _gier(normale)
	return s


## Knopf, der Bildschirme weiterschaltet. kasten: kleiner Schaltkasten an der Wand (sonst nur der Bedienpunkt).
func _umschalter(ort: Vector3, normale: Vector3, schirme: Array, text := "Umschalten", kasten := true) -> Kaufpunkt:
	var b := Basis(Vector3.UP, _gier(normale))
	if kasten:
		bau.block(ort + b * Vector3(0, 0, 0.025), Vector3(0.14, 0.14, 0.05), Stoffe.metall(Color(0.2, 0.22, 0.22), 0.5, 0.7), false, rad_to_deg(_gier(normale)), false)
		bau.block(ort + b * Vector3(0, 0, 0.055), Vector3(0.06, 0.06, 0.02), Stoffe.leucht(Color(0.9, 0.3, 0.15), 1.2), false, rad_to_deg(_gier(normale)), false)
	var k := Kaufpunkt.new()
	k.einrichten(text, 0, null, 2.4)
	bunker.add_child(k)
	k.global_position = ort + b * Vector3(0, 0, 0.2)
	for s: Bildschirm in schirme:
		k.benutzt.connect(s.umschalten.unbind(1))
	k.benutzt.connect(bunker.krach.bind(k.global_position, "knack", 0.0))
	return k


func _radio(ort: Vector3, drehung: float) -> Radio:
	var r := Radio.new().bauen(bunker, bau.ebene)
	bunker.add_child(r)
	r.global_position = ort
	r.rotation.y = deg_to_rad(drehung)
	return r


func _notiz_knoten(schluessel: String) -> Notiz:
	var eintrag: Array = Leben.NOTIZEN[schluessel]
	bunker.sammlung.teil("notizen")
	return Notiz.new().bauen(bunker, bau.ebene, eintrag[0], eintrag[1])


## Zettel in der Map. normale = Wand, an der er hängt; Vector3.ZERO = liegt flach am Ort.
func _notiz(schluessel: String, ort: Vector3, normale: Vector3) -> Notiz:
	var n := _notiz_knoten(schluessel)
	bunker.add_child(n)
	if normale == Vector3.ZERO:
		n.global_position = ort
	else:
		n.global_position = ort + normale * 0.012
		n.rotation = Vector3(PI / 2.0, _gier(normale), 0)
	return n


## Spind mit dem Rücken an der Wand (wand = Punkt am Boden auf der Wandlinie). Zählt im Navigationsnetz als Kasten.
func _spind(wand: Vector3, normale: Vector3, inhalt: String, wert := 0) -> Spind:
	var s := Spind.new().bauen(bunker, bau.ebene, inhalt, wert)
	bunker.add_child(s)
	s.global_position = wand + normale * (Spind.TIEFE / 2.0 + 0.01)
	s.rotation.y = _gier(normale)
	bau.hindernisse.append({"xform": Transform3D(Basis(Vector3.UP, _gier(normale)), s.global_position + Vector3(0, Spind.HOEHE / 2.0, 0)),
		"groesse": Vector3(Spind.BREITE, Spind.HOEHE, Spind.TIEFE)})
	if inhalt == "wichtel":
		bunker.sammlung.teil("wichtel")
		s.wichtel.getroffen.connect(bunker.sammlung.treffer.bind("wichtel"))
	return s


func _schreck(art: String, ort: Vector3, drehung: float) -> Schreck:
	var s := Schreck.new().bauen(bunker, bau.ebene, art)
	bunker.add_child(s)
	s.global_position = ort
	s.rotation.y = deg_to_rad(drehung)
	if art != "tuer":
		var g := Vector3(0.62, 0.3, 1.9) if art == "sack" else Vector3(0.9, 0.6, 0.6)
		bau.kollision(Transform3D(Basis(Vector3.UP, deg_to_rad(drehung)), ort + Vector3(0, g.y / 2.0, 0)), g)
	return s
