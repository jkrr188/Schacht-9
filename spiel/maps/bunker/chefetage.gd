class_name Chefetage
extends Einrichtung
## Einrichtung und Licht der Chefetage („Ebene -1“, BunkerPlan.CHEFETAGE): die Räume der Bunkerleitung. Hier oben
## ist nichts aus Stahl und Beton – Marmor, dunkles Holz, Messing, Teppich. Und niemand hat aufgeräumt: Die Herren
## sitzen noch am Konferenztisch, im Speisesaal brennen die Kerzen, im Kamin der Bibliothek das Feuer.
##
## Was es hier gibt: die goldene Maschinenpistole „Wespe“ an der Wand der Direktion, hinter einem Bücherregal im
## Salon den Pokerraum (Geheimtuer, Pot zum Einstreichen), hinter der Direktion das Privatlabor des Direktors mit
## dem Prototyp der Wächterdrohne (spieler/waechterdrohne.gd). Den Ausweis, mit dem der Förderkorb überhaupt bis hier
## fährt, legt diese Klasse im Leitstand aus.
## Orte über _ort (Meter ab West- und Nordwand, negativ ab Ost- und Südwand).

const POT := 2500
const DROHNE_PREIS := 6000
const HELL := 2.0            ## Helligkeit der Kronleuchter (ein Wert für die ganze Etage: düster, aber spielbar)
const GRAUEN := Color(0.42, 0.47, 0.43)    ## Haut der Toten

var _holz: Material
var _holz_dunkel: Material
var _messing: Material
var _gold: Material
var _samt: Material
var _leder: Material
var _weiss: Material
var _schwarz: Material
var _anzug: Material


func alles() -> void:
	_holz = Stoffe.holz(Color(0.22, 0.12, 0.06))
	_holz_dunkel = Stoffe.holz(Color(0.12, 0.065, 0.04))
	_messing = Stoffe.metall(Color(0.72, 0.55, 0.22), 0.3, 1.0)
	_gold = Stoffe.metall(Color(1.0, 0.76, 0.3), 0.2, 1.0)
	_samt = Stoffe.farbe(Color(0.3, 0.05, 0.07), 0.95)
	_leder = Stoffe.farbe(Color(0.16, 0.08, 0.05), 0.55)
	_weiss = Stoffe.farbe(Color(0.78, 0.76, 0.7), 0.6)
	_schwarz = Stoffe.farbe(Color(0.04, 0.04, 0.045), 0.5)
	_anzug = Stoffe.farbe(Color(0.07, 0.07, 0.09), 0.85)
	_bereich(BunkerPlan.LEITSTAND)
	_in("leitstand")
	bunker.ausweis_auslegen(_ort(-3.85, 0.76, 8.4), 20.0)
	_bereich(BunkerPlan.EMPFANG)
	_empfang()
	_bereich(BunkerPlan.KONFERENZ)
	_flur("gang_konferenz")
	_konferenz()
	_bereich(BunkerPlan.SALON)
	_flur("gang_salon")
	_salon()
	_pokerraum()
	_bereich(BunkerPlan.BIBLIOTHEK)
	_flur("gang_bibliothek")
	_flur("gang_west")
	_bibliothek()
	_bereich(BunkerPlan.SPEISESAAL)
	_flur("gang_speisesaal")
	_flur("gang_ost")
	_speisesaal()
	_bereich(BunkerPlan.DIREKTION)
	_galerie()
	_flur("gang_bib_direktion")
	_direktion()
	_bereich(BunkerPlan.GEMAECHER)
	_flur("gang_gemaecher")
	_flur("gang_dienst")
	_flur("gang_bad")
	_gemaecher()
	_bad()
	_bereich(BunkerPlan.PRIVATLABOR)
	_privatlabor()
	_geraeusche_oben()


# --- Bausteine ---------------------------------------------------------------------------------------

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


## Flur zwischen zwei Räumen: Läufer und ein schwaches Wandlicht.
func _flur(name: String) -> void:
	_in(name)
	var mitte := Vector3(_r.get_center().x, _y, _r.get_center().y)
	_lampe(mitte + Vector3(0, float(_raum.hoehe) - 0.25, 0), 0.9, 6.0, name in ["gang_west", "gang_dienst"])
	bau.block(mitte + Vector3(0, float(_raum.hoehe) - 0.1, 0), Vector3(0.3, 0.12, 0.3), _messing, false, 0.0, false)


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


## Kronleuchter: Messingreif an einer Kette mit Kerzenbirnen. ort = Mitte des Reifs.
func _kronleuchter(ort: Vector3, energie := 3.2, weite := 13.0, flackert := false, schatten := false, radius := 0.7) -> void:
	var birne := Stoffe.leucht(Color(1.0, 0.78, 0.45), 4.0)
	bau.zylinder(ort, radius, 0.06, _messing, Vector3.UP, false, 16)
	bau.zylinder(ort + Vector3(0, 0.35, 0), radius * 0.45, 0.05, _messing, Vector3.UP, false, 12)
	bau.zylinder(ort + Vector3(0, 0.9, 0), 0.02, 1.8, _messing, Vector3.UP, false, 6)
	for i in 8:
		var w := i * TAU / 8.0
		var p := ort + Vector3(cos(w), 0, sin(w)) * radius
		bau.block(p + Vector3(0, 0.1, 0), Vector3(0.05, 0.16, 0.05), _weiss, false, 0.0, false)
		bau.block(p + Vector3(0, 0.22, 0), Vector3(0.045, 0.08, 0.045), birne, false, 0.0, false)
		bau.block(p + Vector3(0, -0.12, 0), Vector3(0.03, 0.14, 0.03), Stoffe.glas(Color(0.9, 0.9, 1.0, 0.35)), false, 45.0, false)
	_lampe(ort + Vector3(0, -0.3, 0), energie * HELL, weite + 2.0, flackert, schatten, Beleuchtung.WARM, birne)


## Wandleuchte: Messingarm mit Kerzenbirne (dieselbe Form wie der Griff der Geheimtür).
func _wandleuchte(wand: Vector3, normale: Vector3, hell := true) -> void:
	var birne := Stoffe.leucht(Color(1.0, 0.7, 0.35), 2.2)
	_teile(wand, _dreh(normale), [[Vector3(0, 1.75, 0.03), Vector3(0.12, 0.3, 0.06), _messing], [Vector3(0, 1.72, 0.13), Vector3(0.04, 0.04, 0.2), _messing],
		[Vector3(0, 1.8, 0.23), Vector3(0.06, 0.16, 0.06), _messing], [Vector3(0, 1.93, 0.23), Vector3(0.05, 0.1, 0.05), birne]])
	if hell:
		_lampe(wand + normale * 0.5 + Vector3(0, 1.95, 0), 1.6, 7.5, false, false, Color(1.0, 0.72, 0.42), birne)


## Kerze (leuchtet nur selbst, wirft kein Licht).
func _kerze(ort: Vector3, hoehe := 0.16) -> void:
	bau.block(ort + Vector3(0, hoehe / 2.0, 0), Vector3(0.03, hoehe, 0.03), _weiss, false, 0.0, false)
	bau.block(ort + Vector3(0, hoehe + 0.025, 0), Vector3(0.018, 0.045, 0.018), Stoffe.leucht(Color(1.0, 0.72, 0.3), 5.0), false, 0.0, false)


## Kerzenständer aus Messing mit drei Kerzen (auf Tischen).
func _kandelaber(ort: Vector3) -> void:
	bau.block(ort + Vector3(0, 0.02, 0), Vector3(0.14, 0.04, 0.14), _messing, false, 0.0, false)
	bau.block(ort + Vector3(0, 0.16, 0), Vector3(0.03, 0.26, 0.03), _messing, false, 0.0, false)
	bau.block(ort + Vector3(0, 0.28, 0), Vector3(0.34, 0.025, 0.03), _messing, false, 0.0, false)
	for x in [-0.16, 0.0, 0.16]:
		_kerze(ort + Vector3(x, 0.29, 0), 0.12 if x != 0.0 else 0.16)


## Teppich mit goldenem Rand, flach auf dem Boden.
func _teppich(mitte: Vector3, groesse: Vector2, farbe := Color(0.34, 0.05, 0.06)) -> void:
	bau.block(mitte + Vector3(0, 0.008, 0), Vector3(groesse.x, 0.016, groesse.y), Stoffe.farbe(Color(0.5, 0.38, 0.14), 0.95), false, 0.0, false)
	bau.block(mitte + Vector3(0, 0.014, 0), Vector3(groesse.x - 0.3, 0.016, groesse.y - 0.3), Stoffe.farbe(farbe, 1.0), false, 0.0, false)


## Marmorsäule mit Sockel und Kapitell.
func _saeule(fuss: Vector3, hoehe: float) -> void:
	var stein := Stoffe.beton(Color(0.6, 0.57, 0.5), 0.35, 0.5)
	bau.block(fuss + Vector3(0, 0.2, 0), Vector3(1.1, 0.4, 1.1), stein)
	bau.zylinder(fuss + Vector3(0, hoehe / 2.0, 0), 0.38, hoehe - 0.8, stein, Vector3.UP, false, 14)
	bau.block(fuss + Vector3(0, hoehe - 0.2, 0), Vector3(1.1, 0.4, 1.1), stein, false)
	bau.block(fuss + Vector3(0, hoehe - 0.45, 0), Vector3(0.9, 0.1, 0.9), _messing, false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, fuss + Vector3(0, hoehe / 2.0, 0)), Vector3(0.8, hoehe, 0.8))


## Ohrensessel aus Leder oder Samt; drehung 0 = Blick nach +z.
func _sessel(ort: Vector3, drehung: float, stoff: Material = null) -> void:
	var s: Material = stoff if stoff else _leder
	_teile(ort, drehung, [[Vector3(0, 0.25, 0), Vector3(0.85, 0.5, 0.8), s, true], [Vector3(0, 0.75, -0.33), Vector3(0.85, 1.0, 0.16), s],
		[Vector3(-0.39, 0.55, 0.02), Vector3(0.12, 0.3, 0.7), s], [Vector3(0.39, 0.55, 0.02), Vector3(0.12, 0.3, 0.7), s],
		[Vector3(0, 0.06, 0), Vector3(0.9, 0.06, 0.84), _holz_dunkel]])


## Stuhl mit hoher Lehne; drehung 0 = Blick nach +z. umgefallen: liegt auf der Seite.
func _stuhl(ort: Vector3, drehung: float, umgefallen := false) -> void:
	if umgefallen:
		_teile(ort, drehung, [[Vector3(0, 0.22, 0), Vector3(0.46, 0.44, 0.06), _samt], [Vector3(0.24, 0.22, 0.3), Vector3(0.06, 0.44, 0.6), _holz_dunkel],
			[Vector3(-0.2, 0.22, 0.6), Vector3(0.04, 0.4, 0.04), _holz_dunkel]])
		return
	_teile(ort, drehung, [[Vector3(0, 0.46, 0), Vector3(0.46, 0.06, 0.46), _samt], [Vector3(0, 0.85, -0.22), Vector3(0.46, 0.8, 0.05), _holz_dunkel],
		[Vector3(0, 0.95, -0.19), Vector3(0.36, 0.4, 0.03), _samt], [Vector3(-0.2, 0.22, 0.2), Vector3(0.04, 0.44, 0.04), _holz_dunkel],
		[Vector3(0.2, 0.22, 0.2), Vector3(0.04, 0.44, 0.04), _holz_dunkel], [Vector3(-0.2, 0.22, -0.2), Vector3(0.04, 0.44, 0.04), _holz_dunkel],
		[Vector3(0.2, 0.22, -0.2), Vector3(0.04, 0.44, 0.04), _holz_dunkel]])


## Schwerer Holztisch (Platte, Zarge, vier Beine). groesse = Länge (x) und Breite (z) vor dem Drehen.
func _holztisch(ort: Vector3, groesse: Vector2, drehung := 0.0, hoehe := 0.78) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	bau.block(ort + Vector3(0, hoehe - 0.04, 0), Vector3(groesse.x, 0.08, groesse.y), _holz, false, drehung)
	bau.block(ort + Vector3(0, hoehe - 0.16, 0), Vector3(groesse.x - 0.3, 0.16, groesse.y - 0.3), _holz_dunkel, false, drehung, false)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			bau.block(ort + b * Vector3(x * (groesse.x / 2.0 - 0.2), (hoehe - 0.08) / 2.0, z * (groesse.y / 2.0 - 0.2)), Vector3(0.14, hoehe - 0.08, 0.14), _holz_dunkel, false, drehung, false)
	bau.kollision(Transform3D(b, ort + Vector3(0, hoehe / 2.0, 0)), Vector3(groesse.x, hoehe, groesse.y))


## Toter aus Kästen (wie die Blockmänner, aber im Anzug und still): sitzt vornüber auf den Tisch gesunken.
## ort = Sitzplatz am Boden, drehung 0 = Blick nach +z (zum Tisch). liegend: liegt auf dem Boden.
func _toter(ort: Vector3, drehung: float, liegend := false, kleidung: Material = null) -> void:
	var k: Material = kleidung if kleidung else _anzug
	var haut := Stoffe.farbe(GRAUEN, 0.8)
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	if liegend:
		_teile(ort, drehung, [[Vector3(0, 0.12, 0), Vector3(0.5, 0.24, 0.7), k], [Vector3(0, 0.13, 0.5), Vector3(0.27, 0.26, 0.27), haut],
			[Vector3(-0.14, 0.1, -0.75), Vector3(0.18, 0.18, 0.8), k], [Vector3(0.16, 0.1, -0.7), Vector3(0.18, 0.18, 0.75), k],
			[Vector3(-0.5, 0.07, 0.25), Vector3(0.6, 0.12, 0.14), k], [Vector3(0.36, 0.07, -0.05), Vector3(0.14, 0.12, 0.6), k]])
		bau.modell(PROPS + "blood_2.gltf", ort + b * Vector3(0.2, 0.0, 0.3), drehung, 0.9, false)
		return
	_teile(ort, drehung, [[Vector3(0, 0.52, 0.12), Vector3(0.42, 0.16, 0.5), k], [Vector3(-0.12, 0.25, 0.34), Vector3(0.15, 0.5, 0.15), k],
		[Vector3(0.12, 0.25, 0.34), Vector3(0.15, 0.5, 0.15), k], [Vector3(-0.3, 0.86, 0.62), Vector3(0.12, 0.1, 0.55), k],
		[Vector3(0.3, 0.86, 0.5), Vector3(0.12, 0.1, 0.5), k]])
	var rumpf := bau.block(ort + b * Vector3(0, 0.82, 0.2), Vector3(0.46, 0.62, 0.24), k, false, drehung)
	rumpf.rotation_degrees.x = 58.0
	var kopf := bau.block(ort + b * Vector3(0.04, 0.93, 0.58), Vector3(0.27, 0.27, 0.27), haut, false, drehung + 25.0)
	kopf.rotation_degrees.z = 70.0


## Porträt im Goldrahmen: dunkles Ölbild mit dem Schatten eines Mannes. augen: Die Augen glimmen rot.
func _portraet(wand: Vector3, normale: Vector3, breite := 1.1, hoehe := 1.5, augen := false, zerschnitten := false) -> void:
	var d := _dreh(normale)
	var bild := Stoffe.farbe(Color(0.09, 0.075, 0.06), 0.6)
	var teile := [[Vector3(0, 0, 0.03), Vector3(breite + 0.16, hoehe + 0.16, 0.06), _gold], [Vector3(0, 0, 0.065), Vector3(breite, hoehe, 0.02), bild],
		[Vector3(0, -hoehe * 0.22, 0.078), Vector3(breite * 0.62, hoehe * 0.5, 0.01), _anzug],
		[Vector3(0, hoehe * 0.16, 0.08), Vector3(breite * 0.3, hoehe * 0.24, 0.01), Stoffe.farbe(Color(0.3, 0.26, 0.22), 0.7)]]
	if zerschnitten:
		teile.append([Vector3(0.02, 0.05, 0.085), Vector3(0.03, hoehe * 0.8, 0.01), Stoffe.farbe(Color(0.3, 0.02, 0.02), 0.5)])
	_teile(wand + Vector3(0, 0, 0), d, teile)
	if augen:
		for x in [-0.045, 0.045]:
			_teile(wand, d, [[Vector3(x * breite / 1.1, hoehe * 0.19, 0.088), Vector3(0.025, 0.018, 0.006), Stoffe.leucht(Color(1.0, 0.1, 0.05), 2.5)]])


## Bücherregal an der Wand (wie die Geheimtür gebaut). wand = Mitte am Boden auf der Wandlinie.
func _regal_wand(wand: Vector3, normale: Vector3, breite: float, hoehe: float, saat: int) -> void:
	var halter := Node3D.new()
	halter.position = wand
	halter.rotation.y = atan2(normale.x, normale.z)
	bau.wurzel.add_child(halter)
	Geheimtuer.regal(halter, breite, hoehe, bau.ebene, saat)
	bau.kollision(Transform3D(halter.basis, wand + normale * 0.2 + Vector3(0, hoehe / 2.0, 0)), Vector3(breite, hoehe, 0.4))


## Frei stehendes Regal, von beiden Seiten voller Bücher (Deckung in der Bibliothek). laengs_z: steht entlang z.
func _regal_frei(mitte: Vector3, laenge: float, hoehe: float, laengs_z: bool, saat: int) -> void:
	for seite in [-1.0, 1.0]:
		var halter := Node3D.new()
		halter.position = mitte
		halter.rotation.y = (PI / 2.0 if laengs_z else 0.0) + (PI if seite < 0.0 else 0.0)
		bau.wurzel.add_child(halter)
		Geheimtuer.regal(halter, laenge, hoehe, bau.ebene, saat + int(seite) * 3)
	bau.kollision(Transform3D(Basis.IDENTITY, mitte + Vector3(0, hoehe / 2.0, 0)), Vector3(0.84, hoehe, laenge) if laengs_z else Vector3(laenge, hoehe, 0.84))


## Stapel Pokerchips (ein Zylinder je Stapel).
func _chips(ort: Vector3, anzahl: int, farbe: Color) -> void:
	var h := anzahl * 0.006
	var z := bau.zylinder(ort + Vector3(0, h / 2.0, 0), 0.022, h, Stoffe.farbe(farbe, 0.4), Vector3.UP, false, 8)
	z.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- Empfangshalle: 19,6 × 28 m, 7 m hoch. Der Förderkorb kommt im Norden an, Tor nach Süden -----------------
# West: Schott zum Konferenzsaal (11,2 bis 15,4 m ab Nordwand) und zur Bibliothek (23,1 bis 27,3 m). Ost: Salon und
# Speisesaal spiegelbildlich. Süd: Schott zur Ahnengalerie und Direktion (6,3 bis 13,3 m ab Westwand).

func _empfang() -> void:
	_in("empfang")
	var b := _r.size.x
	var schacht := BunkerPlan.SCHACHT + Vector3(0, _y, 0)
	var s := Foerderkorb.HALB + 0.35
	# Messingrahmen im Boden um den Schacht, roter Läufer vom Tor bis zum Schott der Direktion
	for seite in [-1.0, 1.0]:
		bau.block(schacht + Vector3(0, 0.012, seite * s), Vector3(2.0 * s + 0.3, 0.02, 0.3), _messing, false, 0.0, false)
		bau.block(schacht + Vector3(seite * s, 0.012, 0), Vector3(0.3, 0.02, 2.0 * s - 0.3), _messing, false, 0.0, false)
	var tor_z := schacht.z + s + 0.4
	_teppich(Vector3(schacht.x, _y, (tor_z + _r.end.y - 0.4) / 2.0), Vector2(3.2, _r.end.y - 0.4 - tor_z))
	# Sechs Marmorsäulen links und rechts des Läufers
	for x in [5.0, b - 5.0]:
		for z in [11.0, 17.5, 24.0]:
			_saeule(_ort(x, 0, z), float(_raum.hoehe))
	# Empfangstresen im Westen: dunkles Holz mit Marmorplatte, Klingel, Gästebuch, umgekippter Stuhl
	_teile(_ort(3.4, 0, 19.3), 90.0, [[Vector3(0, 0.55, 0), Vector3(4.2, 1.1, 0.8), _holz, true], [Vector3(0, 1.13, 0.05), Vector3(4.4, 0.06, 1.0), Stoffe.beton(Color(0.62, 0.6, 0.55), 0.3, 0.5)],
		[Vector3(0, 0.55, 0.41), Vector3(3.8, 0.7, 0.02), _holz_dunkel], [Vector3(0.9, 1.2, 0.1), Vector3(0.1, 0.07, 0.1), _messing],
		[Vector3(-0.6, 1.18, 0.05), Vector3(0.5, 0.04, 0.36), _leder], [Vector3(-0.6, 1.205, 0.05), Vector3(0.46, 0.01, 0.32), _weiss]])
	_stuhl(_ort(1.6, 0, 18.4), 140.0, true)
	_schild("EMPFANG", _ort(0.03, 3.3, 19.3), Vector3(1, 0, 0), 0.007, Color(0.9, 0.78, 0.45, 0.85))
	_schild("ZUTRITT NUR FÜR DIE BUNKERLEITUNG", _ort(0.03, 2.85, 19.3), Vector3(1, 0, 0), 0.003, Color(0.9, 0.82, 0.6, 0.7))
	# Wappen der Leitung an der Nordwand hinter dem Schacht
	_teile(_ort(b / 2.0, 4.9, 0.0), 0.0, [[Vector3(0, 0, 0.05), Vector3(2.6, 2.6, 0.1), _holz_dunkel], [Vector3(0, 0, 0.11), Vector3(2.3, 2.3, 0.04), _gold]])
	_schild("9", _ort(b / 2.0, 4.9, 0.15), Vector3(0, 0, 1), 0.02, Color(0.1, 0.06, 0.03, 1.0))
	_schild("BUNKERLEITUNG", _ort(b / 2.0, 3.25, 0.03), Vector3(0, 0, 1), 0.009, Color(0.9, 0.78, 0.45, 0.85))
	_schild("EBENE -1", _ort(b / 2.0, 2.75, 0.03), Vector3(0, 0, 1), 0.005, Color(0.9, 0.82, 0.6, 0.7))
	# Wegweiser über den Schotten
	_schild("← KONFERENZSAAL", _ort(0.03, 3.9, 13.3), Vector3(1, 0, 0), 0.005, Color(0.9, 0.78, 0.45, 0.8))
	_schild("← BIBLIOTHEK", _ort(0.03, 3.9, 25.2), Vector3(1, 0, 0), 0.005, Color(0.9, 0.78, 0.45, 0.8))
	_schild("SALON →", _ort(-0.03, 3.9, 13.3), Vector3(-1, 0, 0), 0.005, Color(0.9, 0.78, 0.45, 0.8))
	_schild("SPEISESAAL →", _ort(-0.03, 3.9, 25.2), Vector3(-1, 0, 0), 0.005, Color(0.9, 0.78, 0.45, 0.8))
	_schild("DIREKTION", _ort(b / 2.0, 5.1, -0.03), Vector3(0, 0, -1), 0.008, Color(0.9, 0.78, 0.45, 0.85))
	# Sitzgruppen an den Wänden, Büste des Gründers, liegen gelassenes Gepäck: Hier wollte jemand noch weg
	bau.modell(PROPS + "couch.gltf", _ort(1.1, 0, 7.6), 90.0, 1.3)
	bau.modell(PROPS + "couch.gltf", _ort(-1.1, 0, 20.0), -90.0, 1.3)
	_holztisch(_ort(2.6, 0, 7.6), Vector2(0.8, 1.6), 0.0, 0.45)
	_bueste(_ort(-3.0, 0, 7.4), "DER GRÜNDER")
	for koffer: Array in [[Vector3(-6.4, 0, 13.0), 20.0, Vector3(0.8, 0.5, 0.3)], [Vector3(-5.6, 0, 13.6), -35.0, Vector3(0.6, 0.22, 0.42)],
			[Vector3(7.2, 0, 26.4), 70.0, Vector3(0.7, 0.24, 0.45)]]:
		var k: Vector3 = koffer[0]
		var g: Vector3 = koffer[2]
		_teile(_ort(k.x, 0, k.z), koffer[1], [[Vector3(0, g.y / 2.0, 0), g, _leder], [Vector3(0, g.y / 2.0, 0), Vector3(g.x + 0.01, 0.04, g.z + 0.01), _messing]])
	bau.modell(PROPS + "blood_3.gltf", _ort(b / 2.0 + 0.4, 0.02, 20.5), 80.0, 1.2, false)
	bau.modell(PROPS + "blood_1.gltf", _ort(b / 2.0 - 0.3, 0.02, 25.5), 10.0, 1.0, false)
	_toter(_ort(b / 2.0 - 2.6, 0, 26.6), 200.0, true)
	# Licht: ein großer Kronleuchter, der flackert, Wandleuchten zwischen den Schotten; die Ecken bleiben dunkel
	_kronleuchter(_ort(b / 2.0, 5.2, 18.5), 5.5, 17.0, true, true, 1.3)
	_kronleuchter(_ort(b / 2.0, 5.6, 4.0), 2.2, 10.0, false, false, 0.6)
	for z in [9.0, 18.0, 21.5]:
		_wandleuchte(_wand("w", z), Vector3(1, 0, 0), z != 18.0)
		_wandleuchte(_wand("o", z), Vector3(-1, 0, 0), z == 18.0)
	licht.notlampe(_ort(0.07, 3.0, 5.0), Vector3(1, 0, 0), true)
	licht.notlampe(_ort(-3.0, 3.0, -0.07), Vector3(0, 0, -1))
	# Munition gibt es gleich bei der Ankunft
	_munitionskiste(_ort(-4.2, 0, 0.001), Vector3(0, 0, 1))


## Büste auf einem Marmorsockel mit Messingschild.
func _bueste(ort: Vector3, name: String) -> void:
	var stein := Stoffe.beton(Color(0.62, 0.6, 0.55), 0.3, 0.5)
	var bronze := Stoffe.metall(Color(0.3, 0.22, 0.12), 0.4, 0.9)
	bau.block(ort + Vector3(0, 0.6, 0), Vector3(0.6, 1.2, 0.6), stein)
	bau.block(ort + Vector3(0, 1.36, 0), Vector3(0.5, 0.3, 0.3), bronze, false)
	bau.block(ort + Vector3(0, 1.68, 0), Vector3(0.28, 0.34, 0.28), bronze, false)
	_schild(name, ort + Vector3(0, 0.9, 0.31), Vector3(0, 0, 1), 0.002, Color(0.9, 0.78, 0.45, 0.9))


# --- Konferenzsaal: 22,4 × 18,2 m. Langer Tisch, die Leitung sitzt noch ----------------------------------------
# Ost: Schott zur Empfangshalle (9,8 bis 14 m ab Nordwand). Süd: Flur zur Bibliothek (8,4 bis 12,6 m ab Westwand).

func _konferenz() -> void:
	_in("konferenz")
	var mitte := _ort(11.0, 0, 6.6)
	_teppich(mitte, Vector2(13.6, 5.6), Color(0.06, 0.14, 0.1))
	_holztisch(mitte, Vector2(11.0, 2.2))
	# Stühle zu beiden Seiten; auf manchen sitzt noch jemand, vornüber auf seine Akte gesunken
	for i in 6:
		var x := -4.5 + i * 1.8
		for seite in [-1.0, 1.0]:
			var platz := mitte + Vector3(x, 0, seite * 1.55)
			var dreh := 0.0 if seite < 0.0 else 180.0
			var wer := i * 2 + (0 if seite < 0.0 else 1)
			if wer in [2, 9]:
				_stuhl(platz + Vector3(0.3, 0, seite * 0.9), dreh + 70.0, true)
				continue
			_stuhl(platz, dreh)
			if wer in [0, 3, 5, 6, 8, 11]:
				_toter(platz, dreh)
			bau.block(mitte + Vector3(x, 0.79, seite * 0.7), Vector3(0.3, 0.015, 0.42), _weiss, false, _zufall.randf_range(-12, 12), false)
	# Platz des Direktors am Kopfende: hoher Ledersessel, leer. Davor die Abstimmung.
	_sessel(mitte + Vector3(-6.4, 0, 0), 90.0)
	bau.block(mitte + Vector3(-5.0, 0.8, 0), Vector3(0.4, 0.03, 0.5), _leder, false, 0.0, false)
	_kandelaber(mitte + Vector3(-2.0, 0.78, 0))
	_kandelaber(mitte + Vector3(2.6, 0.78, 0))
	bau.modell(PROPS + "blood_1.gltf", mitte + Vector3(3.2, 0.79, 0.3), 30.0, 0.5, false)
	# Leinwand an der Nordwand: das letzte Protokoll
	_teile(_wand("n", 9.0, 2.6), 0.0, [[Vector3(0, 0, 0.04), Vector3(5.4, 2.6, 0.06), _schwarz], [Vector3(0, 0, 0.075), Vector3(5.1, 2.3, 0.02), Stoffe.leucht(Color(0.55, 0.6, 0.55), 0.35)]])
	_schild("SITZUNG 114 · TAGESORDNUNGSPUNKT 1", _ort(9.0, 3.35, 0.1), Vector3(0, 0, 1), 0.0034, Color(0.05, 0.05, 0.05, 1.0))
	_schild("ÖFFNUNG DER UNTEREN EBENEN", _ort(9.0, 2.85, 0.1), Vector3(0, 0, 1), 0.0052, Color(0.05, 0.05, 0.05, 1.0))
	_schild("ABGELEHNT · 12 : 0", _ort(9.0, 2.2, 0.1), Vector3(0, 0, 1), 0.007, Color(0.5, 0.03, 0.02, 1.0))
	_schild("„Sie bleiben unten. Wir bleiben oben.“", _ort(9.0, 1.7, 0.1), Vector3(0, 0, 1), 0.003, Color(0.05, 0.05, 0.05, 1.0))
	# Anrichte an der Südwand, Karte des Bunkers an der Westwand, Porträts
	_teile(_wand("s", 17.5), 180.0, [[Vector3(0, 0.5, 0.35), Vector3(3.6, 1.0, 0.6), _holz, true], [Vector3(0, 1.02, 0.35), Vector3(3.7, 0.04, 0.66), _holz_dunkel],
		[Vector3(-1.0, 1.16, 0.35), Vector3(0.14, 0.26, 0.14), Stoffe.glas(Color(0.6, 0.3, 0.1, 0.5))], [Vector3(-0.7, 1.09, 0.4), Vector3(0.07, 0.1, 0.07), Stoffe.glas()],
		[Vector3(0.8, 1.1, 0.35), Vector3(0.6, 0.12, 0.4), _messing]])
	_portraet(_wand("s", 4.0, 2.4), Vector3(0, 0, -1), 1.2, 1.6, true)
	_portraet(_wand("n", 3.0, 2.4), Vector3(0, 0, 1))
	_portraet(_wand("n", 15.0, 2.4), Vector3(0, 0, 1), 1.1, 1.5, false, true)
	_teile(_wand("w", 14.5, 2.3), 90.0, [[Vector3(0, 0, 0.03), Vector3(3.4, 2.2, 0.05), _holz_dunkel], [Vector3(0, 0, 0.06), Vector3(3.2, 2.0, 0.02), Stoffe.farbe(Color(0.5, 0.45, 0.32), 0.8)]])
	_schild("SCHACHT 9 · DREI EBENEN", _ort(0.1, 3.05, 14.5), Vector3(1, 0, 0), 0.003, Color(0.1, 0.08, 0.05, 1.0))
	# Licht: zwei Kronleuchter über dem Tisch, der hintere flackert
	_kronleuchter(mitte + Vector3(-3.0, 3.6, 0), 3.0, 12.0, false, true)
	_kronleuchter(mitte + Vector3(3.6, 3.6, 0), 2.6, 11.0, true)
	_wandleuchte(_wand("o", 7.5), Vector3(-1, 0, 0))
	_wandleuchte(_wand("s", 14.0), Vector3(0, 0, -1), false)
	licht.notlampe(_ort(0.07, 2.8, 4.0), Vector3(1, 0, 0))


# --- Salon: 22,4 × 18,2 m. Bar, Flügel, Billard – und eine Bücherwand im Osten -------------------------------------
# West: Schott zur Empfangshalle (9,8 bis 14 m ab Nordwand). Süd: Flur zum Speisesaal (9,8 bis 14 m ab Westwand).
# Ost: hinter dem mittleren Regal (7 bis 10,5 m ab Nordwand) liegt der Pokerraum.

func _salon() -> void:
	_in("salon")
	var b := _r.size.x
	# Bar an der Nordwand: Tresen mit Messingstange, Flaschenwand mit bernsteinfarbenem Licht, Hocker
	_teile(_ort(5.2, 0, 2.2), 0.0, [[Vector3(0, 0.55, 0), Vector3(6.4, 1.1, 0.7), _holz, true], [Vector3(0, 1.13, 0.03), Vector3(6.6, 0.06, 0.86), _holz_dunkel],
		[Vector3(0, 0.25, 0.4), Vector3(6.2, 0.04, 0.04), _messing]])
	var glut := Stoffe.leucht(Color(1.0, 0.55, 0.18), 0.55)
	_teile(_wand("n", 5.2), 0.0, [[Vector3(0, 1.6, 0.2), Vector3(6.4, 2.4, 0.4), _holz_dunkel, true], [Vector3(0, 1.7, 0.41), Vector3(6.0, 1.6, 0.02), glut]])
	for i in 22:
		var farbe: Color = [Color(0.5, 0.25, 0.06, 0.6), Color(0.1, 0.3, 0.12, 0.6), Color(0.6, 0.55, 0.4, 0.5), Color(0.3, 0.05, 0.05, 0.6)][i % 4]
		bau.block(_ort(2.5 + (i % 11) * 0.54, 1.38 + int(i / 11.0) * 0.72, 0.52), Vector3(0.1, 0.34 + (i % 3) * 0.05, 0.1), Stoffe.glas(farbe), false, 0.0, false)
	for y in [1.2, 1.92]:
		bau.block(_ort(5.2, y, 0.52), Vector3(6.0, 0.03, 0.2), _messing, false, 0.0, false)
	_lampe(_ort(5.2, 2.2, 1.6), 1.4, 6.0, false, false, Color(1.0, 0.62, 0.25), glut)
	for x in [2.8, 4.4, 6.0, 7.6]:
		bau.zylinder(_ort(x, 0.4, 3.2), 0.04, 0.8, _messing, Vector3.UP, false, 6)
		bau.zylinder(_ort(x, 0.82, 3.2), 0.2, 0.08, _leder, Vector3.UP, false, 10)
	for glas: Vector3 in [Vector3(3.0, 1.16, 2.3), Vector3(4.7, 1.16, 2.15), Vector3(6.3, 1.16, 2.35)]:
		bau.block(_ort(glas.x, glas.y + 0.05, glas.z), Vector3(0.07, 0.1, 0.07), Stoffe.glas(), false, 0.0, false)
	_toter(_ort(6.0, 0.36, 3.05), 180.0)
	# Flügel im Südwesten (Deckel offen), Hocker
	_fluegel(_ort(4.2, 0, 14.4))
	# Sitzgruppe in der Mitte um einen niedrigen Tisch
	_teppich(_ort(10.6, 0, 9.0), Vector2(6.0, 5.0), Color(0.1, 0.1, 0.2))
	_holztisch(_ort(10.6, 0, 9.0), Vector2(1.6, 0.9), 0.0, 0.45)
	bau.modell(PROPS + "couch.gltf", _ort(10.6, 0, 7.0), 0.0, 1.3)
	_sessel(_ort(8.3, 0, 9.2), 90.0, _samt)
	_sessel(_ort(12.9, 0, 9.4), -100.0, _samt)
	bau.block(_ort(10.3, 0.47, 9.0), Vector3(0.3, 0.02, 0.3), _messing, false, 0.0, false)
	_kerze(_ort(10.9, 0.45, 8.9), 0.2)
	# Billardtisch im Südosten
	_teile(_ort(16.5, 0, 14.0), 0.0, [[Vector3(0, 0.45, 0), Vector3(2.9, 0.9, 1.6), _holz_dunkel, true], [Vector3(0, 0.91, 0), Vector3(2.6, 0.03, 1.3), Stoffe.farbe(Color(0.05, 0.25, 0.12), 0.95)],
		[Vector3(0.5, 0.95, 0.2), Vector3(1.5, 0.03, 0.03), _holz]])
	for kugel: Array in [[Vector3(-0.6, 0, 0.1), Color(0.8, 0.1, 0.1)], [Vector3(0.2, 0, -0.3), Color(0.9, 0.85, 0.7)], [Vector3(0.9, 0, 0.35), Color(0.05, 0.05, 0.05)],
			[Vector3(-0.1, 0, 0.4), Color(0.85, 0.7, 0.1)]]:
		bau.block(_ort(16.5, 0.96, 14.0) + (kugel[0] as Vector3), Vector3(0.06, 0.06, 0.06), Stoffe.farbe(kugel[1], 0.2), false, 30.0, false)
	licht.haengelampe(_ort(16.5, 2.6, 14.0), false, false, 3.0, 50.0)
	# Bücherwand im Osten: drei Regale, das mittlere ist die Tür zum Pokerraum. Alle drei Leuchter sehen gleich aus.
	var tuer_von := 7.0
	var tuer_breite := 3.5
	_regal_wand(_wand("o", tuer_von - tuer_breite / 2.0 - 0.02), Vector3(-1, 0, 0), tuer_breite, 2.6, 21)
	_regal_wand(_wand("o", tuer_von + tuer_breite * 1.5 + 0.02), Vector3(-1, 0, 0), tuer_breite, 2.6, 22)
	bau.block(_ort(-0.2, 2.68, tuer_von + tuer_breite / 2.0), Vector3(0.44, 0.16, tuer_breite * 3.0 + 0.1), _holz_dunkel, false, 0.0, false)
	var tuer := Geheimtuer.new()
	bunker.add_child(tuer)
	tuer.bauen(bunker, _wand("o", tuer_von + tuer_breite / 2.0), Vector3(-1, 0, 0), tuer_breite, 2.6, bau.ebene, 1.0)
	bunker.geheimtueren.append(tuer)
	_wandleuchte(_wand("o", 15.2), Vector3(-1, 0, 0))
	# Hinweise für Aufmerksame: Licht unter dem Regal, eine Spielkarte davor, Chips auf dem Boden
	bau.block(_ort(-0.42, 0.012, tuer_von + tuer_breite / 2.0), Vector3(0.05, 0.02, tuer_breite - 0.3), Stoffe.leucht(Color(1.0, 0.75, 0.4), 1.2), false, 0.0, false)
	_karte(_ort(-1.2, 0.02, tuer_von + 1.1), 25.0, true)
	_chips(_ort(-0.8, 0.0, tuer_von + 2.3), 1, Color(0.7, 0.1, 0.1))
	_chips(_ort(-1.7, 0.0, tuer_von + 1.9), 1, Color(0.1, 0.12, 0.5))
	# Wände: Porträts, Schilder, Licht
	_portraet(_wand("s", 4.2, 2.4), Vector3(0, 0, -1), 1.3, 1.7)
	_portraet(_wand("w", 4.5, 2.4), Vector3(1, 0, 0), 1.0, 1.4, true)
	_schild("SALON", _ort(0.03, 3.6, 11.9), Vector3(1, 0, 0), 0.007, Color(0.9, 0.78, 0.45, 0.85))
	_kronleuchter(_ort(10.6, 3.9, 9.0), 2.6, 12.0, false, true)
	_kronleuchter(_ort(-4.6, 3.9, 8.8), 2.0, 10.0, false, false, 0.55)   # vor der Bücherwand
	_wandleuchte(_wand("w", 7.6), Vector3(1, 0, 0))
	_wandleuchte(_wand("s", 17.0), Vector3(0, 0, -1), false)
	licht.notlampe(_ort(16.0, 2.8, 0.07), Vector3(0, 0, 1), true)
	bau.modell(PROPS + "blood_2.gltf", _ort(14.0, 0.02, 5.2), 60.0, 1.0, false)
	if b < 1.0:
		push_error("Salon ohne Breite")


## Konzertflügel: schwarzer Lack, offener Deckel, Tasten, Hocker.
func _fluegel(ort: Vector3) -> void:
	var lack := Stoffe.farbe(Color(0.02, 0.02, 0.025), 0.12)
	_teile(ort, 0.0, [[Vector3(0, 0.85, 0), Vector3(1.5, 0.3, 2.2), lack, true], [Vector3(0, 0.78, 1.2), Vector3(1.5, 0.12, 0.3), lack],
		[Vector3(0, 0.86, 1.22), Vector3(1.3, 0.02, 0.2), _weiss], [Vector3(-0.6, 0.35, 0.9), Vector3(0.1, 0.7, 0.1), lack], [Vector3(0.6, 0.35, 0.9), Vector3(0.1, 0.7, 0.1), lack],
		[Vector3(0, 0.35, -0.9), Vector3(0.1, 0.7, 0.1), lack], [Vector3(0, 0.3, 1.9), Vector3(0.7, 0.08, 0.36), _leder], [Vector3(0, 0.14, 1.9), Vector3(0.5, 0.28, 0.2), lack]])
	var deckel := bau.block(ort + Vector3(-0.35, 1.45, 0), Vector3(1.5, 0.04, 2.1), lack, false)
	deckel.rotation_degrees.z = -50.0
	_kandelaber(ort + Vector3(0.45, 1.0, 0.7))


## Spielkarte (flach). offen: Bildseite mit rotem Zeichen oben.
func _karte(ort: Vector3, drehung: float, offen: bool) -> void:
	bau.block(ort, Vector3(0.06, 0.003, 0.09), _weiss if offen else Stoffe.farbe(Color(0.45, 0.06, 0.08), 0.5), false, drehung, false)
	if offen:
		bau.block(ort + Vector3(0, 0.002, 0), Vector3(0.022, 0.002, 0.03), Stoffe.farbe(Color(0.7, 0.05, 0.05) if int(drehung) % 2 == 0 else Color(0.03, 0.03, 0.03), 0.5), false, drehung, false)


# --- Pokerraum: 12,6 m im Quadrat, niedrig, verraucht. Nur durch das Bücherregal im Salon zu erreichen ------------
# West: Flur vom Salon (4,2 bis 7,7 m ab Nordwand).

func _pokerraum() -> void:
	_flur("gang_poker")
	_in("pokerraum")
	var mitte := _ort(6.6, 0, 6.3)
	var filz := Stoffe.farbe(Color(0.04, 0.24, 0.12), 0.95)
	# Runder Tisch: Holzrand, grüner Filz, Messingfuß
	bau.zylinder(mitte + Vector3(0, 0.38, 0), 0.35, 0.76, _holz_dunkel, Vector3.UP, false, 12)
	bau.zylinder(mitte + Vector3(0, 0.78, 0), 1.75, 0.1, _holz, Vector3.UP, false, 24)
	bau.zylinder(mitte + Vector3(0, 0.835, 0), 1.55, 0.02, filz, Vector3.UP, false, 24)
	bau.kollision(Transform3D(Basis.IDENTITY, mitte + Vector3(0, 0.42, 0)), Vector3(2.6, 0.84, 2.6))
	var tisch := mitte + Vector3(0, 0.846, 0)
	var chipfarben := [Color(0.72, 0.08, 0.08), Color(0.08, 0.12, 0.5), Color(0.06, 0.35, 0.15), Color(0.04, 0.04, 0.04), Color(0.85, 0.83, 0.76), Color(0.85, 0.62, 0.15)]
	# Der Pot in der Mitte: ein Haufen Stapel, ungezählt
	for i in 26:
		var w := _zufall.randf() * TAU
		var r := sqrt(_zufall.randf()) * 0.42
		_chips(tisch + Vector3(cos(w) * r, 0, sin(w) * r), _zufall.randi_range(3, 22), chipfarben[_zufall.randi() % 6])
	for i in 14:   # lose Chips rund um den Pot
		var w := _zufall.randf() * TAU
		_chips(tisch + Vector3(cos(w), 0, sin(w)) * _zufall.randf_range(0.45, 0.75), 1, chipfarben[_zufall.randi() % 6])
	# Sechs Plätze: Stapel in Reihen, zwei Karten, ein Glas. Zwei Stühle sind umgeworfen, einer ist noch besetzt.
	for platz in 6:
		var w := platz * TAU / 6.0 + 0.3
		var aussen := Vector3(cos(w), 0, sin(w))
		var quer := Vector3(-aussen.z, 0, aussen.x)
		var dreh := rad_to_deg(atan2(-aussen.x, -aussen.z))
		var reich := 2 + (platz * 5) % 7   # wie viele Stapel hier liegen: Manche hatten Glück
		for i in reich:
			_chips(tisch + aussen * (1.05 + int(i / 4.0) * 0.06) + quer * (-0.1 + (i % 4) * 0.055), 6 + (i * 7 + platz * 3) % 16, chipfarben[(i + platz) % 6])
		_karte(tisch + aussen * 0.82 + quer * 0.2, dreh + 8.0, platz % 2 == 0)
		_karte(tisch + aussen * 0.84 + quer * 0.28, dreh - 14.0, platz % 3 == 0)
		bau.block(tisch + aussen * 1.2 + quer * 0.36 + Vector3(0, 0.05, 0), Vector3(0.07, 0.1, 0.07), Stoffe.glas(Color(0.7, 0.45, 0.15, 0.45)), false, 0.0, false)
		var stuhl := mitte + aussen * 2.35
		if platz in [1, 4]:
			_stuhl(stuhl + aussen * 0.7, dreh + 80.0, true)
		else:
			_stuhl(stuhl, dreh)
		if platz == 3:
			_toter(stuhl, dreh, false, Stoffe.farbe(Color(0.3, 0.3, 0.32), 0.8))
		if platz == 0:
			_aschenbecher(tisch + aussen * 1.15 - quer * 0.38)
		if platz == 2:
			_spiegel(tisch + aussen * 1.1 - quer * 0.36, dreh)
	for i in 9:   # Chips, die vom Tisch gerollt sind
		var w := _zufall.randf() * TAU
		_chips(mitte + Vector3(cos(w), 0, sin(w)) * _zufall.randf_range(2.0, 4.2), 1, chipfarben[_zufall.randi() % 6])
	# Die offenen Karten in der Mitte und der Kartenstapel
	for i in 5:
		_karte(tisch + Vector3(-0.3 + i * 0.1, 0.002, -0.62), 0.0 + i, true)
	bau.block(tisch + Vector3(0.45, 0.012, -0.62), Vector3(0.06, 0.024, 0.09), Stoffe.farbe(Color(0.45, 0.06, 0.08), 0.5), false, 12.0, false)
	# Pot einstreichen: einmal Punkte für den, der den Raum findet
	var pot := Kaufpunkt.new()
	pot.einrichten("Pot einstreichen", 0, bunker.konto, 2.6)
	pot.position = tisch + Vector3(0, 0.1, 0)
	bunker.add_child(pot)
	pot.benutzt.connect(bunker.pot_einstreichen.bind(pot, POT))
	# Einrichtung: Barwagen, Tresor (offen und leer), Ledersofa, Bilder
	_teile(_wand("n", 3.0), 0.0, [[Vector3(0, 0.45, 0.4), Vector3(1.2, 0.06, 0.6), _messing], [Vector3(0, 0.85, 0.4), Vector3(1.2, 0.04, 0.6), _messing],
		[Vector3(-0.56, 0.45, 0.4), Vector3(0.04, 0.9, 0.56), _messing], [Vector3(0.56, 0.45, 0.4), Vector3(0.04, 0.9, 0.56), _messing],
		[Vector3(-0.3, 1.02, 0.4), Vector3(0.1, 0.3, 0.1), Stoffe.glas(Color(0.5, 0.25, 0.06, 0.6))], [Vector3(0.0, 1.0, 0.45), Vector3(0.1, 0.26, 0.1), Stoffe.glas(Color(0.3, 0.05, 0.05, 0.6))],
		[Vector3(0.3, 0.92, 0.35), Vector3(0.07, 0.1, 0.07), Stoffe.glas()]])
	bau.kollision(Transform3D(Basis.IDENTITY, _ort(3.0, 0.5, 0.4)), Vector3(1.2, 1.0, 0.6))
	_teile(_wand("o", 9.6), -90.0, [[Vector3(0, 0.8, 0.4), Vector3(1.3, 1.6, 0.8), Stoffe.metall(Color(0.16, 0.17, 0.18), 0.4, 0.9), true],
		[Vector3(0, 0.8, 0.805), Vector3(1.0, 1.3, 0.02), _schwarz], [Vector3(0.95, 0.8, 1.1), Vector3(0.1, 1.5, 0.9), Stoffe.metall(Color(0.2, 0.21, 0.22), 0.4, 0.9)],
		[Vector3(0.95, 0.8, 1.56), Vector3(0.3, 0.3, 0.06), _messing]])
	bau.modell(PROPS + "couch.gltf", _ort(6.3, 0, -1.0), 180.0, 1.3)
	_portraet(_wand("s", 2.6, 2.0), Vector3(0, 0, -1), 0.9, 1.1, true)
	_portraet(_wand("o", 3.2, 2.0), Vector3(-1, 0, 0), 1.4, 1.0)
	_schild("HAUS GEWINNT IMMER", _ort(6.3, 2.9, 0.03), Vector3(0, 0, 1), 0.004, Color(0.9, 0.78, 0.45, 0.7))
	bau.modell(PROPS + "blood_3.gltf", mitte + Vector3(-2.4, 0.02, 1.6), 20.0, 0.9, false)
	# Licht: eine tief hängende Lampe über dem Filz, sonst nur Glut und eine Wandleuchte
	licht.haengelampe(mitte + Vector3(0, 2.3, 0), true, false, 7.0, 70.0)
	_wandleuchte(_wand("w", 10.2), Vector3(1, 0, 0))


## Aschenbecher mit einer Zigarre, die noch brennt: Glut und ein dünner Rauchfaden.
func _aschenbecher(ort: Vector3) -> void:
	bau.zylinder(ort + Vector3(0, 0.012, 0), 0.08, 0.024, Stoffe.glas(Color(0.6, 0.7, 0.7, 0.5)), Vector3.UP, false, 10).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var zigarre := bau.block(ort + Vector3(0.03, 0.035, 0), Vector3(0.15, 0.022, 0.022), Stoffe.farbe(Color(0.26, 0.15, 0.08), 0.8), false, 25.0, false)
	zigarre.rotation_degrees.z = 8.0
	var spitze := ort + Basis(Vector3.UP, deg_to_rad(25.0)) * Vector3(0.11, 0.046, 0)
	var glut := Stoffe.leucht(Color(1.0, 0.35, 0.05), 4.0)
	bau.block(spitze, Vector3(0.02, 0.024, 0.024), glut, false, 25.0, false)
	bau.block(spitze + Vector3(-0.012, 0, 0.004), Vector3(0.02, 0.023, 0.023), Stoffe.farbe(Color(0.6, 0.6, 0.6), 0.9), false, 25.0, false)
	var puls := bau.wurzel.create_tween().set_loops()
	puls.tween_property(glut, "emission_energy_multiplier", 1.5, 1.4)
	puls.tween_property(glut, "emission_energy_multiplier", 4.5, 0.9)
	var p := GPUParticles3D.new()
	p.amount = 14
	p.lifetime = 4.0
	p.layers = bau.ebene
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = spitze + Vector3(0, 0.02, 0)
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0, 1, 0)
	m.spread = 6.0
	m.initial_velocity_min = 0.09
	m.initial_velocity_max = 0.14
	m.gravity = Vector3(0.012, 0.01, 0)
	m.scale_min = 0.5
	m.scale_max = 1.3
	m.color = Color(0.8, 0.8, 0.82, 0.16)
	p.process_material = m
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	var s := StandardMaterial3D.new()
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	s.vertex_color_use_as_albedo = true
	q.material = s
	p.draw_pass_1 = q
	p.visibility_aabb = AABB(Vector3(-0.5, -0.1, -0.5), Vector3(1.0, 1.4, 1.0))
	bau.wurzel.add_child(p)


## Der Gag am Platz des Glückspilzes: ein Taschenspiegel, eine weiße Linie, ein gerollter Schein. Vergessen.
func _spiegel(ort: Vector3, drehung: float) -> void:
	_teile(ort, drehung, [[Vector3(0, 0.004, 0), Vector3(0.2, 0.008, 0.13), Stoffe.metall(Color(0.85, 0.88, 0.9), 0.05, 1.0)],
		[Vector3(-0.02, 0.01, 0.01), Vector3(0.1, 0.004, 0.008), Stoffe.farbe(Color(0.97, 0.97, 0.97), 0.9)],
		[Vector3(0.02, 0.01, -0.03), Vector3(0.05, 0.004, 0.007), Stoffe.farbe(Color(0.97, 0.97, 0.97), 0.9)],
		[Vector3(0.14, 0.012, 0.03), Vector3(0.1, 0.02, 0.02), Stoffe.farbe(Color(0.4, 0.5, 0.38), 0.8)]])


# --- Bibliothek: 22,4 × 19,6 m, 6 m hoch. Regalreihen als Deckung, Kamin im Süden ---------------------------------
# Ost: Schott zur Empfangshalle (0,7 bis 4,9 m ab Nordwand) und zur Direktion (15,4 bis 18,9 m). Nord: Flur zum
# Konferenzsaal (8,4 bis 12,6 m ab Westwand).

func _bibliothek() -> void:
	_in("bibliothek")
	# Vier Regalreihen, dazwischen Gassen; in der Mitte bleibt der Weg vom Flur zum Kamin frei
	var saat := 40
	for x in [4.0, 7.4, 13.8, 17.2]:
		_regal_frei(_ort(x, 0, 8.6), 6.6, 3.2, true, saat)
		saat += 7
	# Regale an den Wänden (nicht vor den Einstiegen)
	for z in [3.0, 15.0]:
		_regal_wand(_wand("w", z), Vector3(1, 0, 0), 4.6, 4.0, saat)
		saat += 1
	_regal_wand(_wand("n", 4.2), Vector3(0, 0, 1), 6.0, 4.0, saat)
	_regal_wand(_wand("n", 17.2), Vector3(0, 0, 1), 7.4, 4.0, saat + 1)
	_regal_wand(_wand("o", 10.2), Vector3(-1, 0, 0), 8.2, 4.0, saat + 2)
	# Leiter an einem Regal, heruntergefallene Bücher
	var leiter := bau.block(_ort(8.3, 1.6, 6.6), Vector3(0.5, 3.4, 0.06), _holz, false, 90.0, false)
	leiter.rotation_degrees.z = 14.0
	for buch: Vector3 in [Vector3(10.2, 0, 7.0), Vector3(10.9, 0, 9.4), Vector3(9.9, 0, 10.6), Vector3(15.6, 0, 6.2), Vector3(5.7, 0, 11.4)]:
		bau.block(_ort(buch.x, 0.03, buch.z), Vector3(0.22, 0.05, 0.3), Stoffe.farbe([Color(0.3, 0.07, 0.06), Color(0.1, 0.11, 0.2), Color(0.33, 0.24, 0.1)][int(buch.x) % 3], 0.8), false,
			_zufall.randf_range(0, 180), false)
	# Kamin an der Südwand: Das Feuer brennt. Zwei Sessel davor, zwischen ihnen ein Tischchen mit einem aufgeschlagenen Buch.
	_kamin(_wand("s", 9.6), Vector3(0, 0, -1))
	_teppich(_ort(9.6, 0, -3.4), Vector2(5.0, 3.4), Color(0.2, 0.1, 0.05))
	_sessel(_ort(8.0, 0, -3.6), 200.0)
	_sessel(_ort(11.2, 0, -3.6), 160.0)
	_holztisch(_ort(9.6, 0, -3.9), Vector2(0.7, 0.7), 0.0, 0.5)
	bau.block(_ort(9.6, 0.52, -3.9), Vector3(0.34, 0.03, 0.24), _weiss, false, 15.0, false)
	_toter(_ort(11.2, 0.36, -3.55), 160.0)
	# Lesetisch mit grüner Lampe, Globus
	_holztisch(_ort(10.5, 0, 14.2), Vector2(3.0, 1.2))
	_leselampe(_ort(10.0, 0.78, 14.2))
	_stuhl(_ort(10.5, 0, 13.2), 0.0)
	_stuhl(_ort(11.6, 0, 15.3), 200.0)
	_globus(_ort(19.6, 0, 3.4))
	_schild("BIBLIOTHEK", _ort(-0.03, 4.6, 2.8), Vector3(-1, 0, 0), 0.007, Color(0.9, 0.78, 0.45, 0.85))
	_schild("RUHE", _ort(10.5, 4.3, 0.03), Vector3(0, 0, 1), 0.006, Color(0.9, 0.78, 0.45, 0.6))
	_portraet(_wand("s", 15.0, 2.6), Vector3(0, 0, -1), 1.2, 1.6, true)
	bau.modell(PROPS + "blood_2.gltf", _ort(10.6, 0.02, 4.0), 140.0, 1.0, false)
	# Licht: Das meiste kommt vom Kamin; zwei schwache Kronleuchter, zwischen den Regalen ist es dunkel
	_kronleuchter(_ort(10.5, 4.6, 5.0), 2.4, 11.0, true)
	_kronleuchter(_ort(10.5, 4.6, 13.5), 2.2, 11.0, false, true)
	_wandleuchte(_wand("o", 5.6), Vector3(-1, 0, 0))
	licht.notlampe(_ort(0.07, 3.0, 12.0), Vector3(1, 0, 0), true)


## Kamin: Marmorsims, schwarze Feuerstelle, Scheite und ein Feuer, das flackert (brennt auch ohne Strom).
func _kamin(wand: Vector3, normale: Vector3) -> void:
	var stein := Stoffe.beton(Color(0.56, 0.54, 0.5), 0.35, 0.5)
	var feuer := Stoffe.leucht(Color(1.0, 0.45, 0.1), 3.5)
	_teile(wand, _dreh(normale), [[Vector3(-1.3, 0.9, 0.3), Vector3(0.5, 1.8, 0.6), stein, true], [Vector3(1.3, 0.9, 0.3), Vector3(0.5, 1.8, 0.6), stein, true],
		[Vector3(0, 1.95, 0.32), Vector3(3.4, 0.3, 0.7), stein], [Vector3(0, 3.6, 0.22), Vector3(2.4, 3.0, 0.44), stein],
		[Vector3(0, 0.75, 0.06), Vector3(2.1, 1.5, 0.1), _schwarz], [Vector3(0, 0.08, 0.5), Vector3(3.2, 0.16, 1.0), stein],
		[Vector3(-0.2, 0.26, 0.32), Vector3(0.9, 0.14, 0.16), _holz_dunkel], [Vector3(0.25, 0.3, 0.26), Vector3(0.8, 0.14, 0.16), _holz_dunkel],
		[Vector3(0, 0.42, 0.3), Vector3(0.5, 0.36, 0.1), feuer], [Vector3(-0.3, 0.36, 0.34), Vector3(0.25, 0.24, 0.08), feuer], [Vector3(0.32, 0.38, 0.28), Vector3(0.22, 0.28, 0.08), feuer]])
	_kerze(wand + normale * 0.4 + Vector3(-1.2, 2.1, 0) , 0.2)
	_kerze(wand + normale * 0.4 + Vector3(1.2, 2.1, 0), 0.14)
	var l := licht.kaefiglampe(wand + normale * 0.9 + Vector3(0, 0.6, 0), 3.4, 11.0, true, false, Color(1.0, 0.5, 0.18))
	l.shadow_enabled = false


## Leselampe mit grünem Glasschirm.
func _leselampe(ort: Vector3) -> void:
	var gruen := Stoffe.leucht(Color(0.2, 0.8, 0.4), 1.2)
	bau.block(ort + Vector3(0, 0.02, 0), Vector3(0.16, 0.04, 0.12), _messing, false, 0.0, false)
	bau.block(ort + Vector3(0, 0.16, 0), Vector3(0.025, 0.26, 0.025), _messing, false, 0.0, false)
	bau.block(ort + Vector3(0, 0.31, 0), Vector3(0.34, 0.08, 0.14), gruen, false, 0.0, false)
	_lampe(ort + Vector3(0, 0.5, 0.2), 0.7, 3.5, false, false, Color(0.7, 1.0, 0.75), gruen)


func _globus(ort: Vector3) -> void:
	bau.block(ort + Vector3(0, 0.4, 0), Vector3(0.12, 0.8, 0.12), _holz_dunkel)
	bau.block(ort + Vector3(0, 0.04, 0), Vector3(0.6, 0.08, 0.6), _holz_dunkel, false)
	var kugel := MeshInstance3D.new()
	var form := SphereMesh.new()
	form.radius = 0.42
	form.height = 0.84
	form.radial_segments = 14
	form.rings = 7
	form.material = Stoffe.farbe(Color(0.22, 0.3, 0.3), 0.5)
	kugel.mesh = form
	kugel.position = ort + Vector3(0, 1.2, 0)
	kugel.layers = bau.ebene
	bau.wurzel.add_child(kugel)
	bau.zylinder(ort + Vector3(0, 1.2, 0), 0.46, 0.03, _messing, Vector3(0.3, 1, 0).normalized(), false, 16)


# --- Speisesaal: 22,4 × 19,6 m. Die Tafel ist gedeckt, ein Kronleuchter liegt darauf -------------------------------
# West: Schott zur Empfangshalle (0,7 bis 4,9 m ab Nordwand). Nord: Flur zum Salon (9,8 bis 14 m ab Westwand).
# Süd: Schott zu den Privatgemächern (14 bis 18,2 m ab Westwand).

func _speisesaal() -> void:
	_in("speisesaal")
	var mitte := _ort(10.4, 0, 10.2)
	_teppich(mitte, Vector2(14.0, 5.4), Color(0.08, 0.1, 0.22))
	_holztisch(mitte, Vector2(11.6, 1.9))
	bau.block(mitte + Vector3(0, 0.785, 0), Vector3(11.2, 0.012, 1.3), _weiss, false, 0.0, false)   # Tischläufer
	for i in 7:
		var x := -4.8 + i * 1.6
		for seite in [-1.0, 1.0]:
			var platz := mitte + Vector3(x, 0, seite * 1.4)
			var dreh := 0.0 if seite < 0.0 else 180.0
			var wer := i * 2 + (0 if seite < 0.0 else 1)
			# Gedeck: Teller, Glas, Besteck
			var teller := bau.zylinder(mitte + Vector3(x, 0.8, seite * 0.62), 0.15, 0.015, _weiss, Vector3.UP, false, 12)
			teller.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bau.block(mitte + Vector3(x + 0.26, 0.85, seite * 0.5), Vector3(0.06, 0.13, 0.06), Stoffe.glas(Color(0.5, 0.08, 0.1, 0.5) if wer % 3 == 0 else Color(0.8, 0.85, 0.9, 0.3)), false, 0.0, false)
			bau.block(mitte + Vector3(x - 0.22, 0.795, seite * 0.62), Vector3(0.02, 0.006, 0.2), _messing, false, 0.0, false)
			if wer in [4, 7, 12]:
				_stuhl(platz + Vector3(-0.4, 0, seite * 0.8), dreh + 100.0, true)
				continue
			_stuhl(platz, dreh)
			if wer in [1, 6, 9]:
				_toter(platz, dreh, false, Stoffe.farbe([Color(0.25, 0.05, 0.08), Color(0.07, 0.07, 0.09), Color(0.3, 0.28, 0.2)][wer % 3], 0.85))
	for x in [-4.0, 4.4]:
		_kandelaber(mitte + Vector3(x, 0.79, 0))
	_lampe(mitte + Vector3(-4.0, 1.5, 0), 0.9, 5.0, false, false, Color(1.0, 0.7, 0.35))
	# Silberne Hauben; unter einer leuchtet es rot hervor
	for haube: Array in [[-2.2, false], [1.0, true], [2.6, false]]:
		_haube(mitte + Vector3(haube[0], 0.79, 0.05), haube[1])
	# Der abgestürzte Kronleuchter liegt quer auf der Tafel, die Kette hängt noch von der Decke
	var reif := bau.zylinder(mitte + Vector3(-0.6, 1.02, 0.1), 0.9, 0.07, _messing, Vector3(0.25, 1, 0.1).normalized(), false, 16)
	reif.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	bau.zylinder(mitte + Vector3(-0.6, float(_raum.hoehe) - 0.7, 0.1), 0.02, 1.4, _messing, Vector3.UP, false, 6)
	for i in 6:
		bau.block(mitte + Vector3(-0.6 + cos(i * 1.05) * 0.9, 0.84, 0.1 + sin(i * 1.05) * 0.8), Vector3(0.05, 0.05, 0.16), _weiss, false, i * 40.0, false)
	bau.modell(PROPS + "blood_1.gltf", mitte + Vector3(-0.2, 0.795, -0.2), 50.0, 0.7, false)
	# Anrichte an der Ostwand im Süden, Standuhr an der Westwand, Servierwagen
	_teile(_wand("o", 15.6), -90.0, [[Vector3(0, 0.5, 0.35), Vector3(4.4, 1.0, 0.6), _holz, true], [Vector3(0, 1.02, 0.35), Vector3(4.5, 0.04, 0.66), _holz_dunkel],
		[Vector3(-1.4, 1.1, 0.35), Vector3(0.5, 0.12, 0.34), _messing], [Vector3(0.2, 1.2, 0.35), Vector3(0.14, 0.3, 0.14), Stoffe.glas(Color(0.1, 0.3, 0.12, 0.6))],
		[Vector3(1.3, 1.16, 0.35), Vector3(0.4, 0.24, 0.3), _weiss]])
	_standuhr(_wand("w", 9.8), Vector3(1, 0, 0))
	_teile(_ort(18.6, 0, 6.2), 30.0, [[Vector3(0, 0.75, 0), Vector3(1.0, 0.04, 0.6), _messing], [Vector3(0, 0.3, 0), Vector3(1.0, 0.04, 0.6), _messing],
		[Vector3(-0.46, 0.4, 0), Vector3(0.04, 0.8, 0.56), _messing], [Vector3(0.46, 0.4, 0), Vector3(0.04, 0.8, 0.56), _messing], [Vector3(0.1, 0.84, 0), Vector3(0.3, 0.14, 0.3), _weiss]])
	_portraet(_wand("s", 6.0, 2.6), Vector3(0, 0, -1), 2.4, 1.6)
	_portraet(_wand("n", 18.4, 2.5), Vector3(0, 0, 1), 1.1, 1.5, true)
	_schild("SPEISESAAL", _ort(0.03, 3.6, 2.8), Vector3(1, 0, 0), 0.007, Color(0.9, 0.78, 0.45, 0.85))
	_schild("PRIVAT →", _ort(13.0, 3.6, -0.03), Vector3(0, 0, -1), 0.005, Color(0.9, 0.78, 0.45, 0.8))
	# Licht: ein Kronleuchter hängt noch, dazu die Kerzen
	_kronleuchter(mitte + Vector3(4.4, 3.9, 0), 3.0, 13.0, true, true)
	_wandleuchte(_wand("n", 6.5), Vector3(0, 0, 1))
	_wandleuchte(_wand("s", 20.4), Vector3(0, 0, -1))
	licht.notlampe(_ort(-0.07, 2.9, 4.0), Vector3(-1, 0, 0), true)
	bau.modell(PROPS + "blood_3.gltf", _ort(16.0, 0.02, 15.6), 100.0, 1.1, false)


## Silberne Servierhaube. offen: leicht angehoben, darunter glimmt es rot.
func _haube(ort: Vector3, offen: bool) -> void:
	var silber := Stoffe.metall(Color(0.8, 0.82, 0.84), 0.15, 1.0)
	var kuppel := MeshInstance3D.new()
	var form := SphereMesh.new()
	form.radius = 0.26
	form.height = 0.26
	form.is_hemisphere = true
	form.radial_segments = 12
	form.rings = 5
	form.material = silber
	kuppel.mesh = form
	kuppel.position = ort + Vector3(0, 0.03 + (0.07 if offen else 0.0), 0)
	if offen:
		kuppel.rotation_degrees.z = 12.0
	kuppel.layers = bau.ebene
	bau.wurzel.add_child(kuppel)
	bau.zylinder(ort + Vector3(0, 0.012, 0), 0.3, 0.02, silber, Vector3.UP, false, 12)
	bau.block(ort + Vector3(0, 0.3 + (0.07 if offen else 0.0), 0), Vector3(0.05, 0.05, 0.05), _messing, false, 0.0, false)
	if offen:
		bau.block(ort + Vector3(0, 0.05, 0), Vector3(0.22, 0.06, 0.22), Stoffe.leucht(Color(0.9, 0.05, 0.02), 1.8), false, 0.0, false)


## Standuhr: hoher Holzkasten, Zifferblatt, Pendel. Sie steht.
func _standuhr(wand: Vector3, normale: Vector3) -> void:
	_teile(wand, _dreh(normale), [[Vector3(0, 1.15, 0.25), Vector3(0.6, 2.3, 0.45), _holz_dunkel, true], [Vector3(0, 2.4, 0.25), Vector3(0.74, 0.14, 0.55), _holz],
		[Vector3(0, 1.95, 0.48), Vector3(0.4, 0.4, 0.02), _weiss], [Vector3(0, 1.98, 0.495), Vector3(0.02, 0.16, 0.01), _schwarz],
		[Vector3(0.05, 1.93, 0.495), Vector3(0.12, 0.02, 0.01), _schwarz], [Vector3(0, 1.0, 0.48), Vector3(0.3, 1.1, 0.02), Stoffe.glas(Color(0.7, 0.75, 0.7, 0.2))],
		[Vector3(0.04, 1.1, 0.44), Vector3(0.02, 0.8, 0.02), _messing], [Vector3(0.04, 0.66, 0.44), Vector3(0.14, 0.14, 0.03), _messing]])


# --- Ahnengalerie: 7 × 8,4 m. Die Direktoren schauen auf jeden, der zum Chef will --------------------------------

func _galerie() -> void:
	_in("galerie")
	var l := _r.size.y
	_teppich(_ort(_r.size.x / 2.0, 0, l / 2.0), Vector2(3.0, l - 0.2))
	var namen := ["DIREKTOR I", "DIREKTOR II", "DIREKTOR III", "DIREKTOR IV", "DIREKTOR V", "DER LETZTE"]
	for i in 3:
		var z := 1.5 + i * 2.7
		_portraet(_wand("w", z, 2.3), Vector3(1, 0, 0), 1.1, 1.5, i == 1)
		_portraet(_wand("o", z, 2.3), Vector3(-1, 0, 0), 1.1, 1.5, false, i == 2)
		_schild(namen[i], _ort(0.05, 1.35, z), Vector3(1, 0, 0), 0.0022, Color(0.9, 0.78, 0.45, 0.9))
		_schild(namen[i + 3], _ort(-0.05, 1.35, z), Vector3(-1, 0, 0), 0.0022, Color(0.9, 0.78, 0.45, 0.9))
	_lampe(_ort(_r.size.x / 2.0, 3.9, l / 2.0), 1.3, 8.0, true)
	bau.block(_ort(_r.size.x / 2.0, 4.3, l / 2.0), Vector3(0.4, 0.14, 0.4), _messing, false, 0.0, false)
	bau.modell(PROPS + "blood_1.gltf", _ort(_r.size.x / 2.0 + 0.5, 0.03, 5.6), 170.0, 1.0, false)


# --- Direktion: 25,2 × 18,2 m, 6 m hoch. Der Schreibtisch, die goldene Wespe, dahinter die Tür zum Labor ----------
# Nord: Ahnengalerie (9,1 bis 16,1 m ab Westwand). West: Schott zur Bibliothek (1,4 bis 4,9 m ab Nordwand).
# Ost: Schott zu den Privatgemächern (9,8 bis 14 m). Süd: Schott zum Privatlabor (10,5 bis 14,7 m ab Westwand).

func _direktion() -> void:
	_in("direktion")
	var b := _r.size.x
	var mitte := _ort(b / 2.0, 0, 10.6)
	_teppich(_ort(b / 2.0, 0, 9.0), Vector2(9.0, 8.0), Color(0.22, 0.04, 0.05))
	# Schreibtisch quer vor dem Schott zum Labor, Blick zur Galerie: Platte aus Marmor, Front mit Goldleiste
	_teile(mitte, 0.0, [[Vector3(0, 0.4, 0), Vector3(4.6, 0.8, 1.5), _holz_dunkel, true], [Vector3(0, 0.83, 0), Vector3(4.9, 0.07, 1.7), Stoffe.beton(Color(0.1, 0.1, 0.11), 0.2, 0.6)],
		[Vector3(0, 0.45, -0.76), Vector3(4.2, 0.5, 0.02), _holz], [Vector3(0, 0.72, -0.765), Vector3(4.6, 0.04, 0.02), _gold], [Vector3(0, 0.1, -0.765), Vector3(4.6, 0.04, 0.02), _gold],
		[Vector3(-1.5, 0.89, 0.1), Vector3(0.5, 0.03, 0.7), _leder], [Vector3(-1.5, 0.91, 0.1), Vector3(0.42, 0.01, 0.6), _weiss],
		[Vector3(0.5, 0.92, -0.3), Vector3(0.24, 0.1, 0.2), _schwarz], [Vector3(1.7, 0.95, 0.2), Vector3(0.3, 0.16, 0.3), _gold],
		[Vector3(-0.3, 0.9, -0.5), Vector3(0.5, 0.06, 0.1), _messing]])
	_schild("DER DIREKTOR", mitte + Vector3(0, 0.45, -0.78), Vector3(0, 0, -1), 0.003, Color(0.9, 0.78, 0.45, 0.9))
	_leselampe(mitte + Vector3(-0.6, 0.865, 0.2))
	# Sein Sessel: Er sitzt noch darin, die Stirn auf dem Tisch
	_sessel(mitte + Vector3(0.2, 0, 1.4), 180.0)
	_toter(mitte + Vector3(0.2, 0.3, 1.35), 180.0, false, Stoffe.farbe(Color(0.2, 0.02, 0.04), 0.7))
	bau.modell(PROPS + "blood_1.gltf", mitte + Vector3(0.5, 0.87, 0.3), 0.0, 0.5, false)
	_schild("ICH HABE NUR DIE TÜR GESCHLOSSEN.", mitte + Vector3(-1.5, 0.92, 0.1), Vector3(0, 1, 0), 0.0006, Color(0.1, 0.05, 0.05, 1.0))
	for x in [-1.3, 1.3]:
		_sessel(mitte + Vector3(x, 0, -2.6), 0.0, _samt)
	# Fahnen links und rechts des Schotts zum Labor
	for x in [9.4, 15.8]:
		bau.block(_ort(x, 1.6, -0.5), Vector3(0.05, 3.2, 0.05), _messing, false, 0.0, false)
		bau.block(_ort(x + 0.02, 2.5, -0.5), Vector3(0.04, 1.4, 0.7), Stoffe.farbe(Color(0.3, 0.03, 0.04), 0.9), false, 12.0, false)
	# Die goldene Wespe an der Südwand links vom Schott, auf Samt und im eigenen Licht
	var wand := _wand("s", 6.2)
	_teile(wand, 180.0, [[Vector3(0, 1.5, 0.03), Vector3(2.2, 1.6, 0.05), _holz_dunkel], [Vector3(0, 1.5, 0.045), Vector3(1.9, 1.3, 0.03), _samt],
		[Vector3(0, 2.36, 0.05), Vector3(2.3, 0.08, 0.1), _gold], [Vector3(0, 0.64, 0.05), Vector3(2.3, 0.08, 0.1), _gold]])
	_schild("EINZELSTÜCK · „WESPE“", wand + Vector3(0, 2.62, -0.05), Vector3(0, 0, -1), 0.0036, Color(1.0, 0.82, 0.4, 0.95))
	bunker.wandkauf("wespe", wand + Vector3(0, 0, -0.03), Vector3(0, 0, -1))
	_lampe(wand + Vector3(0, 2.9, -1.2), 1.6, 4.5, false, false, Color(1.0, 0.85, 0.5))
	# Großes Porträt des Direktors rechts vom Schott (die Augen folgen einem), darunter der Tresor: offen, Goldbarren
	_portraet(_wand("s", 18.6, 2.9), Vector3(0, 0, -1), 2.0, 2.6, true)
	_teile(_wand("s", 21.8), 180.0, [[Vector3(0, 0.6, 0.4), Vector3(1.3, 1.2, 0.8), Stoffe.metall(Color(0.16, 0.17, 0.18), 0.4, 0.9), true],
		[Vector3(0, 0.6, 0.805), Vector3(1.0, 0.9, 0.02), _schwarz], [Vector3(-0.9, 0.6, 1.0), Vector3(0.1, 1.1, 0.8), Stoffe.metall(Color(0.2, 0.21, 0.22), 0.4, 0.9)]])
	for i in 7:
		bau.block(_wand("s", 21.8) + Vector3(-0.3 + (i % 4) * 0.2 + (0.1 if i > 3 else 0.0), 0.28 + int(i / 4.0) * 0.09, -0.86), Vector3(0.18, 0.08, 0.09), _gold, false, 0.0, false)
	# Besprechungsecke im Westen, Regale an der Westwand, Globus, Büste
	_regal_wand(_wand("w", 9.2), Vector3(1, 0, 0), 6.8, 4.2, 71)
	_holztisch(_ort(4.6, 0, 8.4), Vector2(1.0, 1.0), 0.0, 0.5)
	_sessel(_ort(3.0, 0, 8.4), 90.0)
	_sessel(_ort(6.2, 0, 8.6), -80.0)
	bau.block(_ort(4.6, 0.56, 8.4), Vector3(0.12, 0.1, 0.12), Stoffe.glas(Color(0.5, 0.25, 0.06, 0.6)), false, 0.0, false)
	_globus(_ort(-3.2, 0, 6.2))
	_bueste(_ort(-2.2, 0, -1.4), "ER SELBST")
	_munitionskiste(_ort(-0.001, 0, 16.2), Vector3(-1, 0, 0))
	_schild("PRIVATLABOR · KEIN ZUTRITT", _ort(b / 2.0, 3.7, -0.03), Vector3(0, 0, -1), 0.0045, Color(0.5, 0.9, 1.0, 0.8))
	_portraet(_wand("n", 4.5, 2.8), Vector3(0, 0, 1), 1.6, 2.0)
	_portraet(_wand("n", 20.6, 2.8), Vector3(0, 0, 1), 1.6, 2.0, false, true)
	# Licht: Kronleuchter über dem Schreibtisch, Wandleuchten; die Ecken dunkel
	_kronleuchter(_ort(b / 2.0, 4.6, 8.6), 4.2, 15.0, false, true, 1.1)
	_wandleuchte(_wand("w", 14.6), Vector3(1, 0, 0))
	_wandleuchte(_wand("o", 7.0), Vector3(-1, 0, 0))
	_wandleuchte(_wand("n", 7.4), Vector3(0, 0, 1), false)
	licht.notlampe(_ort(-0.07, 3.2, 15.0), Vector3(-1, 0, 0), true)


# --- Privatgemächer: 19,6 × 15,4 m. Himmelbett, Schrank, Frisiertisch -------------------------------------------
# West: Schott zur Direktion (1,4 bis 5,6 m ab Nordwand). Nord: Flur vom Speisesaal (12,6 bis 16,8 m ab Westwand).
# Ost: Flur zum Bad (5,6 bis 9,1 m ab Nordwand).

func _gemaecher() -> void:
	_in("gemaecher")
	# Himmelbett an der Südwand: Pfosten, Baldachin aus Samt, zerwühltes Laken mit einem dunklen Fleck
	var bett := _ort(12.6, 0, -1.9)
	_teile(bett, 0.0, [[Vector3(0, 0.3, 0), Vector3(2.4, 0.6, 3.0), _holz_dunkel, true], [Vector3(0, 0.68, 0.05), Vector3(2.2, 0.18, 2.8), _weiss],
		[Vector3(0, 1.1, 1.46), Vector3(2.4, 1.4, 0.1), _holz_dunkel], [Vector3(0.3, 0.79, -0.4), Vector3(1.5, 0.05, 1.7), Stoffe.farbe(Color(0.3, 0.05, 0.07), 0.9)],
		[Vector3(-0.6, 0.82, 1.0), Vector3(0.7, 0.14, 0.45), _weiss], [Vector3(0.5, 0.82, 1.05), Vector3(0.7, 0.14, 0.45), _weiss],
		[Vector3(0, 2.7, 0), Vector3(2.6, 0.08, 3.2), _samt]])
	for x in [-1.15, 1.15]:
		for z in [-1.45, 1.45]:
			bau.block(bett + Vector3(x, 1.35, z), Vector3(0.1, 2.7, 0.1), _holz_dunkel, false)
		bau.block(bett + Vector3(x * 1.1, 2.0, 0.9), Vector3(0.04, 1.4, 1.0), _samt, false, 0.0, false)
	bau.modell(PROPS + "blood_2.gltf", bett + Vector3(0.3, 0.8, -0.3), 40.0, 0.8, false)
	for x in [-1.9, 1.9]:
		_teile(bett + Vector3(x, 0, 1.1), 0.0, [[Vector3(0, 0.3, 0), Vector3(0.6, 0.6, 0.5), _holz, true]])
	_leselampe(bett + Vector3(-1.9, 0.6, 1.1))
	_kerze(bett + Vector3(1.9, 0.6, 1.1), 0.18)
	# Kleiderschrank an der Westwand im Süden (eine Tür steht offen), Frisiertisch mit Spiegel an der Nordwand
	_teile(_wand("w", 11.0), 90.0, [[Vector3(0, 1.25, 0.35), Vector3(2.6, 2.5, 0.7), _holz_dunkel, true], [Vector3(-0.65, 1.25, 0.71), Vector3(1.2, 2.3, 0.03), _holz],
		[Vector3(1.5, 1.25, 1.0), Vector3(0.04, 2.3, 1.2), _holz], [Vector3(-0.1, 1.25, 0.74), Vector3(0.04, 0.3, 0.04), _messing]])
	_teile(_wand("n", 5.0), 0.0, [[Vector3(0, 0.4, 0.3), Vector3(1.8, 0.8, 0.55), _holz, true], [Vector3(0, 1.5, 0.05), Vector3(1.2, 1.3, 0.06), _gold],
		[Vector3(0, 1.5, 0.085), Vector3(1.05, 1.15, 0.01), Stoffe.metall(Color(0.6, 0.65, 0.68), 0.05, 1.0)], [Vector3(0.5, 0.86, 0.3), Vector3(0.12, 0.12, 0.12), Stoffe.glas(Color(0.8, 0.5, 0.6, 0.5))]])
	_stuhl(_ort(5.0, 0, 1.3), 180.0)
	# Sitzecke, Teppich, Kommode
	_teppich(_ort(6.0, 0, 8.4), Vector2(5.0, 4.0), Color(0.12, 0.05, 0.12))
	_sessel(_ort(4.6, 0, 8.6), 80.0, _samt)
	_holztisch(_ort(6.2, 0, 8.4), Vector2(0.8, 0.8), 0.0, 0.5)
	_kandelaber(_ort(6.2, 0.5, 8.4))
	_teile(_wand("o", 2.6), -90.0, [[Vector3(0, 0.5, 0.3), Vector3(2.0, 1.0, 0.55), _holz, true], [Vector3(0, 1.02, 0.3), Vector3(2.1, 0.04, 0.6), _holz_dunkel]])
	_toter(_ort(8.8, 0, 12.0), 70.0, true, Stoffe.farbe(Color(0.5, 0.48, 0.42), 0.9))
	_portraet(_wand("n", 9.6, 2.3), Vector3(0, 0, 1), 1.0, 1.3)
	_portraet(_wand("s", 3.4, 2.3), Vector3(0, 0, -1), 1.4, 1.1, true)
	_schild("PRIVAT", _ort(0.03, 3.4, 3.5), Vector3(1, 0, 0), 0.006, Color(0.9, 0.78, 0.45, 0.8))
	_kronleuchter(_ort(8.0, 3.5, 7.4), 2.4, 11.0, true, true)
	_wandleuchte(_wand("o", 11.0), Vector3(-1, 0, 0), false)
	_wandleuchte(_wand("w", 7.6), Vector3(1, 0, 0))
	licht.notlampe(_ort(17.5, 2.8, 0.07), Vector3(0, 0, 1))


# --- Bad: 9,8 m im Quadrat, Marmor. Die Wanne ist voll ---------------------------------------------------------
# West: Flur von den Privatgemächern (2,8 bis 6,3 m ab Nordwand).

func _bad() -> void:
	_in("bad")
	var stein := Stoffe.beton(Color(0.7, 0.69, 0.66), 0.25, 0.5)
	# Frei stehende Wanne mit goldenen Füßen; darin steht es dunkelrot bis zum Rand
	var wanne := _ort(-3.0, 0, 5.0)
	_teile(wanne, 0.0, [[Vector3(0, 0.38, 0), Vector3(1.3, 0.6, 2.4), stein, true], [Vector3(0, 0.66, 0), Vector3(1.1, 0.06, 2.2), Stoffe.fluessigkeit(Color(0.35, 0.02, 0.02), 0.25)],
		[Vector3(0.75, 0.9, -1.0), Vector3(0.05, 0.5, 0.05), _gold], [Vector3(0.62, 1.12, -1.0), Vector3(0.3, 0.05, 0.05), _gold]])
	for x in [-0.5, 0.5]:
		for z in [-1.0, 1.0]:
			bau.block(wanne + Vector3(x, 0.05, z), Vector3(0.14, 0.1, 0.14), _gold, false, 0.0, false)
	bau.block(wanne + Vector3(-0.72, 0.62, 0.3), Vector3(0.16, 0.1, 0.5), Stoffe.farbe(GRAUEN, 0.8), false, 0.0, false)   # ein Arm über dem Rand
	bau.modell(PROPS + "blood_3.gltf", wanne + Vector3(-1.2, 0.02, 0.4), 0.0, 0.9, false)
	# Waschtisch mit Spiegel an der Nordwand; jemand hat mit dem Finger auf das Glas geschrieben
	_teile(_wand("n", 4.2), 0.0, [[Vector3(0, 0.45, 0.3), Vector3(2.4, 0.9, 0.6), stein, true], [Vector3(0, 0.92, 0.3), Vector3(0.6, 0.04, 0.4), _weiss],
		[Vector3(0, 1.05, 0.1), Vector3(0.05, 0.2, 0.05), _gold], [Vector3(0, 1.9, 0.04), Vector3(2.2, 1.4, 0.05), _gold],
		[Vector3(0, 1.9, 0.07), Vector3(2.05, 1.25, 0.01), Stoffe.metall(Color(0.6, 0.65, 0.68), 0.05, 1.0)]])
	_schild("ER HAT UNS", _ort(4.2, 2.15, 0.09), Vector3(0, 0, 1), 0.0042, Color(0.45, 0.02, 0.02, 1.0))
	_schild("EINGESCHLOSSEN", _ort(4.2, 1.72, 0.09), Vector3(0, 0, 1), 0.0042, Color(0.45, 0.02, 0.02, 1.0))
	# Kerzen am Wannenrand, Marmorbank, ein zweites Becken, nasse rote Spuren zur Tür
	for z in [-0.9, -0.3, 0.6]:
		_kerze(wanne + Vector3(0.58, 0.68, z), 0.1 + absf(z) * 0.06)
	_teile(_wand("o", 2.0), -90.0, [[Vector3(0, 0.25, 0.3), Vector3(2.2, 0.5, 0.55), stein, true], [Vector3(-0.5, 0.56, 0.3), Vector3(0.5, 0.12, 0.4), _weiss],
		[Vector3(0.4, 0.58, 0.3), Vector3(0.1, 0.16, 0.1), Stoffe.glas(Color(0.4, 0.6, 0.7, 0.5))]])
	_teile(_wand("s", 6.6), 180.0, [[Vector3(0, 0.45, 0.25), Vector3(0.7, 0.9, 0.5), stein, true], [Vector3(0, 1.0, 0.2), Vector3(0.5, 0.2, 0.36), _weiss]])
	for spur: Vector3 in [Vector3(4.6, 0, 5.2), Vector3(3.6, 0, 4.9), Vector3(2.5, 0, 4.7), Vector3(1.4, 0, 4.5)]:
		bau.block(_ort(spur.x, 0.012, spur.z), Vector3(0.28, 0.006, 0.12), Stoffe.farbe(Color(0.3, 0.02, 0.02), 0.3), false, 70.0 + spur.x * 9.0, false)
	# Handtücher, Paravent, kaltes Licht, das flackert
	_teile(_wand("s", 3.0), 180.0, [[Vector3(0, 1.3, 0.08), Vector3(1.2, 0.04, 0.04), _gold], [Vector3(-0.2, 1.0, 0.1), Vector3(0.5, 0.6, 0.04), _weiss],
		[Vector3(0.35, 1.05, 0.1), Vector3(0.4, 0.5, 0.04), Stoffe.farbe(Color(0.4, 0.05, 0.05), 0.9)]])
	bau.block(_ort(3.0, 1.0, 6.8), Vector3(0.05, 2.0, 2.2), Stoffe.farbe(Color(0.75, 0.72, 0.62), 0.9), true, 20.0)
	licht.neonroehre(_ort(4.9, float(_raum.hoehe) - 0.3, 4.9), true, true, true, true, Color(0.8, 0.95, 1.0), 2.4, 9.0)
	licht.notlampe(_ort(-0.07, 2.6, 8.0), Vector3(-1, 0, 0))


# --- Privatlabor: 22,4 × 15,4 m. Kalt, sauber, Technik, die es im Rest des Bunkers nicht gibt ---------------------
# Nord: Schott von der Direktion (9,1 bis 13,3 m ab Westwand). Hier steht der Prototyp der Wächterdrohne.

func _privatlabor() -> void:
	_flur("gang_privatlabor")
	_in("privatlabor")
	var b := _r.size.x
	var t := _r.size.y
	var cyan := Color(0.3, 0.9, 1.0)
	var blech := Stoffe.metall(Color(0.75, 0.78, 0.8), 0.25, 0.7)
	var dunkel := Stoffe.metall(Color(0.06, 0.07, 0.08), 0.35, 0.8)
	# Leuchtbänder am Fuß der Wände und unter der Decke
	var band := Stoffe.leucht(cyan, 1.6)
	for teil: Array in [[_ort(b / 2.0, 0.06, 0.03), Vector3(b - 6.0, 0.05, 0.04), false], [_ort(b / 2.0, 0.06, -0.03), Vector3(b - 1.0, 0.05, 0.04), true],
			[_ort(0.03, 0.06, t / 2.0), Vector3(0.04, 0.05, t - 4.0), false], [_ort(-0.03, 0.06, t / 2.0), Vector3(0.04, 0.05, t - 4.0), false]]:
		bau.block(teil[0], teil[1], band, false, 0.0, false)
	# Holotisch in der Mitte: der ganze Bunker als Lichtmodell, Etage über Etage, dreht sich langsam
	var tisch := _ort(b / 2.0, 0, 6.2)
	bau.zylinder(tisch + Vector3(0, 0.45, 0), 1.5, 0.9, dunkel, Vector3.UP, true, 20)
	bau.zylinder(tisch + Vector3(0, 0.92, 0), 1.35, 0.04, Stoffe.leucht(cyan, 0.8), Vector3.UP, false, 20)
	bau.zylinder(tisch + Vector3(0, 0.3, 0), 1.56, 0.06, band, Vector3.UP, false, 20)
	_hologramm(tisch + Vector3(0, 1.15, 0), cyan)
	var schein := _lampe(tisch + Vector3(0, 2.2, 0), 1.8, 8.0, false, false, cyan)
	schein.light_volumetric_fog_energy = 2.5
	# Dock der Wächterdrohne an der Südwand: Podest mit Leuchtring, darüber schwebt der Prototyp
	var dock := _ort(b / 2.0, 0, -1.6)
	bau.zylinder(dock + Vector3(0, 0.25, 0), 0.9, 0.5, blech, Vector3.UP, true, 18)
	bau.zylinder(dock + Vector3(0, 0.51, 0), 0.7, 0.03, Stoffe.leucht(cyan, 2.5), Vector3.UP, false, 18)
	for x in [-1.3, 1.3]:
		bau.block(dock + Vector3(x, 1.4, 0.9), Vector3(0.16, 2.8, 0.16), blech)
		bau.block(dock + Vector3(x * 0.92, 1.4, 0.9), Vector3(0.03, 2.4, 0.03), band, false, 0.0, false)
	bau.block(dock + Vector3(0, 2.86, 0.9), Vector3(2.8, 0.14, 0.2), blech, false)
	var schau := Node3D.new()
	schau.position = dock + Vector3(0, 1.45, 0)
	schau.scale = Vector3.ONE * 1.6
	schau.rotation_degrees.y = 180.0
	bunker.add_child(schau)
	Waechterdrohne.modell(schau, bau.ebene)
	var wippen := schau.create_tween().set_loops()
	wippen.tween_property(schau, "position:y", schau.position.y + 0.12, 1.6).set_trans(Tween.TRANS_SINE)
	wippen.tween_property(schau, "position:y", schau.position.y, 1.6).set_trans(Tween.TRANS_SINE)
	_schild("PROTOTYP W-9", _ort(b / 2.0, 3.55, -0.03), Vector3(0, 0, -1), 0.008, Color(0.5, 0.95, 1.0, 0.9))
	_schild("WÄCHTERDROHNE · FOLGT IHREM TRÄGER · STICHT, WAS SICH NÄHERT", _ort(b / 2.0, 3.1, -0.03), Vector3(0, 0, -1), 0.0026, Color(0.5, 0.95, 1.0, 0.7))
	_lampe(dock + Vector3(0, 2.4, -0.6), 1.6, 5.0, false, false, Color(0.8, 0.95, 1.0))
	var kauf := Kaufpunkt.new()
	kauf.einrichten("Wächterdrohne W-9 starten", DROHNE_PREIS, bunker.konto, 3.0)
	kauf.position = dock + Vector3(0, 1.3, -0.9)
	bunker.add_child(kauf)
	kauf.benutzt.connect(bunker.drohne_starten.bind(kauf, schau))
	# Probenröhren an der Ostwand: was der Direktor von unten heraufholen ließ
	for i in 3:
		_tank(_ort(-1.6, 0, 2.6 + i * 2.6), [Color(0.2, 1.0, 0.5), cyan, Color(0.7, 0.3, 1.0)][i])
		var innen := _ort(-1.6, 0.9, 2.6 + i * 2.6)
		bau.block(innen + Vector3(0, 0.5, 0), Vector3(0.36, 0.6, 0.2), Stoffe.farbe(GRAUEN.darkened(0.3), 0.8), false, 30.0 * i, false)
		bau.block(innen + Vector3(0, 0.98, 0), Vector3(0.24, 0.24, 0.24), Stoffe.farbe(GRAUEN.darkened(0.2), 0.8), false, 30.0 * i + 15.0, false)
	_schild("PROBE 7 · PROBE 12 · PROBE 31", _ort(-0.03, 3.8, 5.2), Vector3(-1, 0, 0), 0.003, Color(0.5, 0.95, 1.0, 0.7))
	# Rechnerwand im Norden beiderseits des Schotts, Bildschirme
	for x in [1.2, 3.0, 4.8, 6.6, b - 6.6, b - 4.8, b - 3.0, b - 1.2]:
		bau.modell(STATION + "computer-system.glb", _ort(x, 0, 0.6), 0.0, 1.9)
		bau.block(_ort(x, 1.3, 1.02), Vector3(0.5, 0.03, 0.02), Stoffe.leucht([cyan, Color(0.3, 1.0, 0.5), Color(1.0, 0.6, 0.2)][int(x * 2.0) % 3], 2.0), false, 0.0, false)
	# Werkbank im Westen mit Roboterarm und einer zweiten, zerlegten Drohne; Tafel mit Notizen
	_teile(_ort(3.6, 0, 11.4), 0.0, [[Vector3(0, 0.45, 0), Vector3(4.4, 0.9, 1.3), dunkel, true], [Vector3(0, 0.92, 0), Vector3(4.5, 0.04, 1.4), blech]])
	bau.modell(FABRIK + "robot-arm-a.glb", _ort(2.2, 0.94, 11.4), 40.0, 0.9, false)
	var teile := Node3D.new()
	teile.position = _ort(4.4, 1.02, 11.3)
	teile.rotation_degrees = Vector3(0, 35, 8)
	bunker.add_child(teile)
	Waechterdrohne.modell(teile, bau.ebene)
	bau.block(_ort(5.3, 0.97, 11.7), Vector3(0.3, 0.05, 0.2), Stoffe.leucht(cyan, 1.0), false, 20.0, false)
	_teile(_wand("w", 11.4, 2.2), 90.0, [[Vector3(0, 0, 0.03), Vector3(3.0, 1.6, 0.05), blech], [Vector3(0, 0, 0.06), Vector3(2.8, 1.4, 0.01), Stoffe.farbe(Color(0.85, 0.87, 0.88), 0.4)]])
	_schild("PROJEKT WÄCHTER", _ort(0.08, 2.65, 11.4), Vector3(1, 0, 0), 0.0034, Color(0.05, 0.1, 0.2, 1.0))
	_schild("W-1 bis W-8: greifen den Träger an", _ort(0.08, 2.3, 11.4), Vector3(1, 0, 0), 0.0022, Color(0.05, 0.1, 0.2, 1.0))
	_schild("W-9: gehorcht. Noch.", _ort(0.08, 1.95, 11.4), Vector3(1, 0, 0), 0.0028, Color(0.5, 0.03, 0.02, 1.0))
	# Resonanzkerne gibt es hier auch, dazu ein Liegestuhl aus dem Untersuchungsraum
	_granatkiste(_ort(4.4, 0, -0.001), Vector3(0, 0, -1), "kern")
	_teile(_ort(-5.2, 0, 11.6), -20.0, [[Vector3(0, 0.4, 0), Vector3(0.9, 0.2, 2.2), blech, true], [Vector3(0, 0.2, 0), Vector3(0.3, 0.4, 0.5), dunkel],
		[Vector3(0, 0.53, -0.3), Vector3(0.94, 0.06, 0.1), _leder], [Vector3(0, 0.53, 0.5), Vector3(0.94, 0.06, 0.1), _leder]])
	bau.modell(PROPS + "blood_2.gltf", _ort(-5.0, 0.02, 10.0), 0.0, 0.9, false)
	# Licht: kaltes Neon, sparsam; das meiste leuchtet selbst
	for x in [5.0, b - 5.0]:
		licht.neonroehre(_ort(x, float(_raum.hoehe) - 0.3, 5.5), false, x < 8.0, x > 8.0, true, Color(0.75, 0.92, 1.0), 2.2, 10.0)
	licht.neonroehre(_ort(b / 2.0, float(_raum.hoehe) - 0.3, 12.0), true, false, false, true, Color(0.75, 0.92, 1.0), 2.0, 9.0)
	licht.notlampe(_ort(0.07, 2.8, 3.0), Vector3(1, 0, 0))


## Lichtmodell des Bunkers über dem Holotisch: jeder Raum ein flacher Glaskasten, die Etagen übereinander.
func _hologramm(ort: Vector3, farbe: Color) -> void:
	var halter := Node3D.new()
	halter.position = ort
	bunker.add_child(halter)
	var stoff := StandardMaterial3D.new()
	stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stoff.albedo_color = Color(farbe.r, farbe.g, farbe.b, 0.35)
	stoff.emission_enabled = true
	stoff.emission = farbe
	stoff.emission_energy_multiplier = 1.4
	stoff.cull_mode = BaseMaterial3D.CULL_DISABLED
	var hier := stoff.duplicate() as StandardMaterial3D
	hier.albedo_color = Color(1.0, 0.75, 0.3, 0.6)
	hier.emission = Color(1.0, 0.7, 0.25)
	var m := 0.014
	for raum: Dictionary in BunkerPlan.RAEUME:
		var r: Rect2 = raum.rechteck
		var netz := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(r.size.x * m, 0.02, r.size.y * m)
		box.material = hier if raum.name == "privatlabor" else stoff
		netz.mesh = box
		netz.position = Vector3(r.get_center().x * m, int(raum.etage) * 0.32, (r.get_center().y - 10.0) * m)
		netz.layers = bau.ebene
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halter.add_child(netz)
	var schacht := MeshInstance3D.new()
	var saeule := BoxMesh.new()
	saeule.size = Vector3(0.03, 0.7, 0.03)
	saeule.material = hier
	schacht.mesh = saeule
	schacht.position = Vector3(BunkerPlan.SCHACHT.x * m, 0.33, (BunkerPlan.SCHACHT.z - 10.0) * m)
	schacht.layers = bau.ebene
	schacht.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halter.add_child(schacht)
	var drehen := halter.create_tween().set_loops()
	drehen.tween_property(halter, "rotation:y", TAU, 40.0).from(0.0)


# --- Geräusche -----------------------------------------------------------------------------------------

func _geraeusche_oben() -> void:
	var poltern := [load(KLANG + "impactMetal_heavy_000.ogg"), load(KLANG + "impactPlate_heavy_000.ogg"), load(KLANG + "platesHit1.ogg")]
	var orte := []
	for name in ["konferenz", "bibliothek", "speisesaal", "gemaecher", "direktion"]:
		var raum := BunkerPlan.raum(name)
		var r: Rect2 = raum.rechteck
		orte.append(Vector3(r.get_center().x, float(raum.y) + 3.0, r.get_center().y))
	bunker.umgebungsgeraeusch(poltern, orte, Vector2(14.0, 32.0), -18.0)
