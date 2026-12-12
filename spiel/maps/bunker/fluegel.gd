class_name Fluegel
extends Einrichtung
## Einrichtung und Licht der Erweiterung: unten Krankenstation (West), Pumpwerk (Ost) und Unterkünfte (Südwest),
## oben Funkzentrale, Lüftungszentrale und die Waffenkammer. Orte über _ort (Meter ab West- und Nordwand).
##
## Die Flügel tragen das späte Spiel: In Unterkünften, Pumpwerk und Funkzentrale liegt je eine Sicherung
## (Bunker.sicherung_nehmen). Erst mit allen drei geht die Waffenkammer auf – dort hängen das Sturmgewehr und eine
## Munitionskiste (kaufen/munitionskiste.gd). In der Krankenstation gibt es die Aufbauspritze (mehr Leben).

const SPRITZE_PREIS := 2500
const SPRITZE_LEBEN := 50.0

var _fliese: Material
var _bett_stoff: Material
var _vorhang: Material


func alles() -> void:
	_blech = Stoffe.metall(Color(0.34, 0.36, 0.36), 0.5, 0.8)
	_dunkel = Stoffe.metall(Color(0.1, 0.1, 0.1), 0.6, 0.7)
	_fliese = Stoffe.fliesen(Color(0.72, 0.76, 0.74), 0.25)
	_bett_stoff = Stoffe.farbe(Color(0.62, 0.64, 0.6), 0.9)
	_vorhang = Stoffe.farbe(Color(0.38, 0.5, 0.48), 0.95)
	_bereich(BunkerPlan.FUNK)
	_gang("gang_funk_bank", false)
	_gang("gang_funk_leitstand", false)
	_funkzentrale()
	_bereich(BunkerPlan.LUEFTUNG)
	_gang("gang_lueftung", true)
	_lueftung()
	_bereich(BunkerPlan.WAFFENKAMMER)
	_gang("gang_waffenkammer", false)
	_waffenkammer()
	_geraeusche_fluegel()


# --- Funkzentrale (oben): 19,6 × 33,6 m, Funkgeräte an der Nordwand, Antennenschaltung, Kartenwand ------
# Westen: Gang zum Leitstand (11,2 bis 15,4 m ab Nordwand) und zur Hängebank (28 bis 32,2 m).

func _funkzentrale() -> void:
	_in("funkzentrale")
	var b := _r.size.x
	var t := _r.size.y
	var h: float = _raum.hoehe
	# Funkgeräte-Schränke an der Nordwand (Lücke am Rohr bei 11,2 m)
	for x in [1.0, 2.6, 4.2, 5.8, 15.0, 16.6, 18.2]:
		_req("rechnerschrank", _ort(x, 0, 0.6), 0.0)
	for x in [3.0, 17.0]:
		_tisch(_ort(x, 0, 2.6), 180.0, ["monitor", "rechner"])
	# Funkpult in der Mitte: zwei Pulte Rücken an Rücken, darüber das Antennenkabel
	for z in [10.5, 12.3]:
		_pultreihe(_ort(9.8, 0, z), 180.0 if z < 11.0 else 0.0)
	_rohr(_ort(9.8, 1.4, 11.4), _ort(9.8, h, 11.4), 0.18, _dunkel)
	# Kartenwand an der Ostwand: große Leuchtfläche mit Gitter, Nadeln
	var karte := _ort(-0.06, 2.1, 6.0)
	bau.block(karte, Vector3(0.06, 1.8, 5.0), Stoffe.leucht(Color(0.1, 0.26, 0.24), 0.7), false, 0.0, false)
	for i in 6:
		bau.block(karte + Vector3(-0.01, -0.9 + i * 0.36, 0), Vector3(0.02, 0.015, 5.0), Stoffe.leucht(Color(0.3, 0.8, 0.7), 1.2), false, 0.0, false)
	for i in 8:
		bau.block(karte + Vector3(-0.02, _zufall.randf_range(-0.7, 0.7), _zufall.randf_range(-2.2, 2.2)), Vector3(0.04, 0.06, 0.06), Stoffe.leucht(Color(1.0, 0.25, 0.1), 2.5), false, 0.0, false)
	_schild("FUNKZENTRALE · SCHACHT 9", _ort(-0.03, 3.6, 6.0), Vector3(-1, 0, 0), 0.008, Color(0.8, 0.88, 0.85, 0.8), "schablone")
	_schild("LETZTER KONTAKT: OBERFLÄCHE, VOR 41 TAGEN", _ort(-0.03, 3.2, 6.0), Vector3(-1, 0, 0), 0.0036, Color(0.95, 0.4, 0.2, 0.85), "hand")
	# Sicherungskasten an der Südwand: die Sicherung steckt noch
	var kasten := _ort(b / 2.0, 0, -0.001)
	bau.block(kasten + Vector3(0, 1.5, -0.12), Vector3(1.2, 1.4, 0.24), Stoffe.metall(Color(0.3, 0.33, 0.31), 0.55, 0.6), true)
	bau.block(kasten + Vector3(0.75, 1.5, -0.3), Vector3(0.04, 1.3, 0.6), Stoffe.metall(Color(0.3, 0.33, 0.31), 0.55, 0.6), false, 0.0, false)
	bunker.sicherung_auslegen(kasten + Vector3(0, 1.3, -0.3), 0.0)
	_schild("HAUPTVERTEILUNG F", kasten + Vector3(0, 2.4, -0.25), Vector3(0, 0, -1), 0.0045, Color(0.95, 0.85, 0.3, 0.85), "email")
	# Akkuregale und Deckung im Süden, Munitionsschrank an der Ostwand
	for z in [-8.0, -5.5]:
		_akkuregal(_ort(9.5, 0, z))   # westlich davon das Bodengitter
	bau.modell(PROPS + "blood_2.gltf", _ort(12.0, 0, 15.0), 300.0, 1.0, false)
	_munitionsschrank(_ort(-0.001, 0, 21.0), Vector3(-1, 0, 0))
	_kabelbahn(_ort(0, h - 0.5, 4.2), _ort(-0.001, h - 0.5, 4.2))
	_kanal(_ort(-2.0, h - 0.5, 0), _ort(-2.0, h - 0.5, -0.001), 0.6, 0.4)
	# Licht: Neon in zwei Reihen, Kartenwand leuchtet selbst
	for lz in [4.5, 15.0, 26.0]:
		for lx in [5.0, 14.6]:
			if lz > 20.0 and lx < 10.0:
				continue
			licht.neonroehre(_ort(lx, h - 0.3, lz), true, lz == 15.0 and lx < 10.0, lz == 26.0, true, Color(0.78, 0.92, 0.95), 3.6, 13.0)
	licht.notlampe(_ort(0.07, 2.8, 22.0), Vector3(1, 0, 0), true)
	# Blickfang: Röhrensender neben dem Funkpult, vier mannshohe Glaskolben glühen, sobald Strom da ist
	var sender := _ort(4.6, 0, 16.5)
	bau.block(sender + Vector3(0, 0.35, 0), Vector3(3.4, 0.7, 2.0), _dunkel, true)
	bau.block(sender + Vector3(0, 0.72, 0), Vector3(3.5, 0.05, 2.1), Stoffe.warnstreifen(), false, 0.0, false)
	for i in 4:
		var fuss: Vector3 = sender + Vector3(-1.2 + i * 0.8, 0.75, 0)
		_glasroehre(fuss, 0.3, 1.9, false)
		bau.zylinder(fuss + Vector3(0, 0.95, 0), 0.09, 1.5, Stoffe.leucht(Color(1.0, 0.5, 0.15), 2.6))
		bau.zylinder(fuss + Vector3(0, 0.95, 0), 0.18, 1.1, Stoffe.gitter(), Vector3.UP, false, 10)
	_rohr(sender + Vector3(0, 2.7, 0), sender + Vector3(0, h, 0), 0.22, _dunkel)
	_schild("SENDER 9 · 40 kW", sender + Vector3(0, 0.4, 1.02), Vector3(0, 0, 1), 0.0045, Color(0.95, 0.75, 0.3, 0.9), "email")
	_glimmen(sender + Vector3(0, 1.8, 1.2), Color(1.0, 0.55, 0.2), 3.0, 10.0)
	_glimmen(sender + Vector3(0, 1.8, -1.2), Color(1.0, 0.55, 0.2), 2.2, 9.0)
	_leuchtkasten("AUF SENDUNG", _wand("w", 16.5, 3.6), Vector3(1, 0, 0), 2.4, Color(1.0, 0.2, 0.12), 0.5, 1.4)
	licht.notlampe(_ort(-0.07, 2.8, t - 4.0), Vector3(-1, 0, 0))


## Pult der Funkzentrale (ohne Leitstand-Datei): Tisch mit Funkgerät und Kopfhörern, drehung 0 = Blick nach Norden.
func _pultreihe(ort: Vector3, drehung: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	_req("funkpult", ort, drehung, {}, false)
	bau.kollision(Transform3D(b, ort + Vector3(0, 0.6, 0)), Vector3(4.2, 1.2, 0.8))


## Regal mit Akkublöcken (Notstrom des Funks): schmal, längs x.
func _akkuregal(ort: Vector3) -> void:
	_req("akkuregal", ort, 0.0, {}, false)
	bau.kollision(Transform3D(Basis.IDENTITY, ort + Vector3(0, 0.9, 0)), Vector3(3.0, 1.8, 0.7))


# --- Lüftungszentrale (oben): 28 × 19,6 m, 8 m hoch. Zwei Riesenlüfter in der Nordwand, Filterbänke -------
# Süden: Gang zum Leitstand (9,8 bis 14 m ab Westwand). Osten: Gang zur Waffenkammer (7 bis 11,2 m ab Nordwand).

func _lueftung() -> void:
	_in("lueftung")
	var b := _r.size.x
	var t := _r.size.y
	var h: float = _raum.hoehe
	for x in [6.0, 15.2]:
		_luefter(_ort(x, 3.6, 0.0))
	# Filterbänke: hohe Blechkästen mit Gittern, quer im Raum (Deckung und Sichtschutz)
	for p: Vector3 in [Vector3(5.0, 0, 9.5), Vector3(14.6, 0, 9.5), Vector3(5.0, 0, 15.0)]:
		_filterbank(_ort(p.x, 0, p.z))
	# Kanäle aus den Lüftern unter der Decke nach Süden, Hauptkanal entlang der Ostwand
	for x in [6.0, 15.2]:
		_kanal(_ort(x, h - 0.9, 3.4), _ort(x, h - 0.9, -0.001), 1.4, 1.0)
	_kanal(_ort(-1.2, h - 1.2, 0), _ort(-1.2, h - 1.2, -0.001), 1.0, 0.8)
	_rohr(_ort(0.6, h - 0.6, 0), _ort(0.6, h - 0.6, -0.001), 0.25)
	# Sicherungskasten der Waffenkammer an der Ostwand neben dem Gang
	bunker.sicherungskasten_aufhaengen(_ort(-0.001, 0, 4.2), Vector3(-1, 0, 0))
	_schild("WAFFENKAMMER →", _ort(-0.03, 4.0, 9.1), Vector3(-1, 0, 0), 0.007, Color(0.95, 0.85, 0.3, 0.85))
	_schild("ZUTRITT NUR MIT DREI SICHERUNGEN", _ort(-0.03, 3.4, 9.1), Vector3(-1, 0, 0), 0.0042, Color(0.95, 0.4, 0.2, 0.85), "email")
	_schild("LÜFTUNGSZENTRALE", _ort(b / 2.0, 5.2, -0.03), Vector3(0, 0, -1), 0.014, Color(0.85, 0.82, 0.72, 0.75))
	_kabeltrommel(_ort(22.0, 0, 14.0), 60.0)
	_fleck(_ort(10.0, 0, 6.0), Vector2(3.0, 2.0), 30.0)
	bau.modell(PROPS + "blood_3.gltf", _ort(19.0, 0, 5.0), 130.0, 1.0, false)
	# Licht: Hängelampen hoch oben, die Lüfter werfen ihr Flattern nicht (Schattenkosten), Notlicht
	for lampe: Vector3 in [Vector3(6.0, 0, 7.0), Vector3(18.0, 0, 7.0), Vector3(12.0, 0, 15.5)]:
		licht.haengelampe(_ort(lampe.x, h - 2.4, lampe.z), lampe.x < 10.0, lampe.x > 15.0, 11.0, 64.0)
		bau.zylinder(_ort(lampe.x, h - 1.2, lampe.z), 0.012, 2.2, _dunkel)
	licht.notlampe(_ort(0.07, 3.0, 6.0), Vector3(1, 0, 0))
	# Blickfang: kaltes Licht fällt durch die Lüfter in die Halle
	for x in [6.0, 15.2]:
		_strahler(_ort(x, 3.6, 0.5), _ort(x, 0.0, 9.0), 9.0, 46.0, Color(0.7, 0.88, 1.0))
		_glimmen(_ort(x, 3.6, 1.6), Color(0.65, 0.85, 1.0), 2.6, 11.0)
	licht.notlampe(_ort(b / 2.0, 3.0, -0.07), Vector3(0, 0, -1), true)


## Riesenlüfter in der Nordwand: Ring, Gitter, Nabe und vier Flügel, die sich drehen (ohne Schatten).
func _luefter(mitte: Vector3) -> void:
	var r := 2.2
	# Rahmen mit Düsenring, Warnlicht und Schutzgitter, davor der Rotor (beides Blender); der Rotor dreht sich
	_req("luefter_rahmen", mitte, 0.0, {}, false)
	var rotor := Node3D.new()
	rotor.position = mitte + Vector3(0, 0, 0.5)
	bau.wurzel.add_child(rotor)
	var fluegel := _req("luefter_rotor", rotor.position, 0.0, {}, false)
	if fluegel:
		fluegel.reparent(rotor, false)
		fluegel.transform = Transform3D.IDENTITY
		fluegel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dreh := rotor.create_tween().set_loops()
	dreh.tween_property(rotor, "rotation:z", TAU, 1.6).as_relative()
	bau.kollision(Transform3D(Basis.IDENTITY, mitte + Vector3(0, 0, 0.45)), Vector3(2 * r + 0.8, 2 * r + 0.8, 0.7))


func _filterbank(ort: Vector3) -> void:
	_req("filterbank", ort, 0.0, {}, true, Vector3.ONE, AABB(Vector3(-2.15, 0, -0.65), Vector3(4.3, 2.92, 1.3)))


# --- Waffenkammer (oben): 16,8 m im Quadrat. Waffengestelle, Munitionskiste, das Sturmgewehr ------------
# Westen: Gang zur Lüftungszentrale (7 bis 11,2 m ab Nordwand).

func _waffenkammer() -> void:
	_in("waffenkammer")
	var b := _r.size.x
	var t := _r.size.y
	# Gitterkäfige an der Nordwand (leere Gestelle, ein paar Waffen als Deko)
	for x in [2.4, 6.0]:
		_gestell(_ort(x, 0, 0.5))
	_gestell(_ort(14.6, 0, 0.5))
	for x in [1.0, 15.8]:
		bau.block(_ort(x, 1.5, 3.0), Vector3(0.05, 3.0, 4.6), Stoffe.gitter(), true, 0.0, false)
	# Tisch in der Mitte mit Kisten, Kisten an den Wänden
	bau.block(_ort(b / 2.0, 0.45, 9.6), Vector3(3.4, 0.9, 1.6), Stoffe.metall(Color(0.22, 0.24, 0.22), 0.6, 0.6))
	_req("kiste_stahl", _ort(b / 2.0 - 0.6, 0.9, 9.4), 5.0, {}, false)
	_req("munitionsdose", _ort(b / 2.0 + 0.9, 0.9, 9.9), -12.0, {}, false)
	# Sturmgewehr an der Südwand, Munitionskiste für jede Waffe an der Ostwand
	bunker.wandkauf("sturmgewehr", _ort(b / 2.0, 0, -0.001), Vector3(0, 0, -1))
	_munitionskiste(_ort(-0.001, 0, 13.4), Vector3(-1, 0, 0))
	_granatkiste(_ort(-0.001, 0, 9.4), Vector3(-1, 0, 0), "kern")
	_schild("WAFFENKAMMER", _ort(b / 2.0, 3.8, -0.03), Vector3(0, 0, -1), 0.01, Color(0.85, 0.82, 0.72, 0.8))
	_schild("AUSGABE NUR AN BEFUGTE", _ort(b / 2.0, 3.2, -0.03), Vector3(0, 0, -1), 0.0042, Color(0.9, 0.86, 0.7, 0.7), "email")
	_kabelbahn(_ort(0, 4.05, 0.5), _ort(-0.001, 4.05, 0.5))
	# Licht: warmes Neon, eine Rundumleuchte über der Tür
	for p: Vector3 in [Vector3(4.2, 0, 5.0), Vector3(12.6, 0, 5.0), Vector3(4.2, 0, 12.5), Vector3(12.6, 0, 12.5)]:
		licht.neonroehre(_ort(p.x, _raum.hoehe - 0.3, p.z), true, p.x < 8.0 and p.z < 8.0, false, true, Color(1.0, 0.9, 0.75), 3.4, 12.0)
	licht.notlampe(_ort(-0.07, 2.8, 3.0), Vector3(-1, 0, 0))
	# Blickfang: Waffenwand im Westen unter Bernsteinlicht, Strahler auf den Tisch
	var kennungen := ["sturmgewehr", "pumpgun", "maschinenpistole", "doppelflinte", "revolver", "schnellfeuerpistole"]
	bau.block(_wand("w", 9.5, 1.7) + Vector3(0.04, 0, 0), Vector3(0.06, 2.4, 7.4), Stoffe.metall(Color(0.16, 0.17, 0.16), 0.6, 0.6), false, 0.0, false)
	for i in kennungen.size():
		_schauwaffe(kennungen[i], _wand("w", 6.6 + (i % 3) * 2.9, 2.3 - floorf(i / 3.0)) + Vector3(0.14, 0, 0), 90.0)
	_leuchtband(_wand("w", 5.9, 3.0) + Vector3(0.1, 0, 0), _wand("w", 13.1, 3.0) + Vector3(0.1, 0, 0), Stoffe.leucht(Color(1.0, 0.7, 0.3), 2.0))
	_glimmen(_wand("w", 9.5, 2.2) + Vector3(1.4, 0, 0), Color(1.0, 0.72, 0.4), 3.4, 9.0)
	_strahler(_ort(b / 2.0, _raum.hoehe - 0.3, 9.6), _ort(b / 2.0, 0.9, 9.6), 7.0, 40.0, Color(1.0, 0.9, 0.75))


## Waffengestell im Gitterkäfig: Rahmen mit Halterungen, auf einigen Plätzen liegt eine Waffe (nur Deko).
func _gestell(ort: Vector3) -> void:
	_req("gestell", ort, 0.0, {}, true, Vector3.ONE, AABB(Vector3(-1.4, 0, -0.15), Vector3(2.8, 2.4, 0.3)))
	var waffen := ["res://assets/waffen/sturmgewehr.glb", "res://assets/waffen/pumpgun.glb", "res://assets/waffen/maschinenpistole.glb"]
	for i in 3:
		if _zufall.randf() < 0.45:
			continue
		var w := bau.modell(waffen[_zufall.randi() % waffen.size()], ort + Vector3(-0.9 + i * 0.9, 1.25, 0.22), 90.0, 0.55, false, -1.0)
		if w:
			w.rotation_degrees.z = 75.0


# --- Geräusche -------------------------------------------------------------------------------------

func _geraeusche_fluegel() -> void:
	# Die Lüfter brummen, sobald der Strom läuft
	var lueftung := BunkerPlan.raum("lueftung")
	var l: Rect2 = lueftung.rechteck
	for brumm: Array in [[Vector3(l.get_center().x, lueftung.y + 3.5, l.position.y + 1.0), 1.3, -9.0]]:
		var p := AudioStreamPlayer3D.new()
		p.position = brumm[0]
		p.stream = Klang.schleife(KLANG + "spaceEngineLow_000.ogg")
		p.pitch_scale = brumm[1]
		p.volume_db = brumm[2]
		p.unit_size = 6.0
		p.max_distance = 36.0
		p.bus = &"Raum"
		bunker.add_child(p)
		licht.strom_ist_an.connect(p.play.bind(0.0))
