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
	_bereich(BunkerPlan.KRANKENSTATION)
	_gang("gang_kranken_lager", false)
	_gang("gang_kranken_labor", false)
	_gang("gang_isolier", true)
	_krankenstation()
	_isolierstation()
	_bereich(BunkerPlan.PUMPWERK)
	_gang("gang_pumpwerk_kantine", false)
	_gang("gang_pumpwerk_generator", false)
	_pumpwerk()
	_bereich(BunkerPlan.UNTERKUENFTE)
	_gang("gang_unterkuenfte_west", true)
	_schlafsaal_west()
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


# --- Krankenstation: 16,8 × 25,2 m, Betten an den Wänden, Stationstresen in der Mitte ---------------
# Osten: Gang zum Lager (18,2 bis 22,4 m ab Nordwand). Norden: Gang zur Isolierstation (5,6 bis 9,8 m ab Westwand).

func _krankenstation() -> void:
	_in("krankenstation")
	var b := _r.size.x
	# Bettenreihen an West- und Ostwand, Vorhänge dazwischen; Lücke vor dem Lüftungsschacht im Westen
	for z in [2.6, 5.6, 15.2, 18.2, 21.2]:
		_krankenbett(_ort(1.3, 0, z), 90.0)
		_vorhang_bei(_ort(1.4, 0, z + 1.5), true)
	for z in [2.6, 5.6, 8.6, 11.6, 14.6]:
		_krankenbett(_ort(-1.3, 0, z), -90.0)
		_vorhang_bei(_ort(-1.4, 0, z + 1.5), true)
	# Stationstresen mit Rechner und Akten, Medikamentenschränke an der Südwand
	_tresen(_ort(b / 2.0, 0, 11.4))
	for x in [1.0, 2.1]:
		_schrank(_ort(x, 0, -0.001), Vector3(0, 0, -1), Color(0.78, 0.8, 0.78))
	_schrank(_ort(-1.0, 0, -0.001), Vector3(0, 0, -1), Color(0.78, 0.8, 0.78))
	# Operationstisch unter der OP-Leuchte im Südosten, umgestoßener Rollwagen
	_optisch(_ort(-4.6, 0, -5.4))
	bau.block(_ort(-6.6, 0.45, -3.6), Vector3(0.6, 0.9, 0.9), Stoffe.metall(Color(0.6, 0.62, 0.62), 0.4, 0.8), false, 24.0)
	_fleck(_ort(-5.2, 0, -4.2), Vector2(2.2, 1.4), 30.0, Color(0.22, 0.03, 0.02))
	bau.modell(PROPS + "blood_1.gltf", _ort(7.4, 0, 6.8), 60.0, 0.9, false)
	bau.modell(PROPS + "trashbag_1.gltf", _ort(0.8, 0, 11.0), 10.0, 1.1)
	# Aufbauspritze: Sanitätsschrank an der Südwand (zwischen den Medikamentenschränken und dem Rohr)
	_sanitaetsschrank(_ort(6.2, 0, -0.001), Vector3(0, 0, -1))
	_schild("KRANKENSTATION", _ort(b / 2.0, 3.55, 0.03), Vector3(0, 0, 1), 0.01, Color(0.85, 0.88, 0.85, 0.8))
	_schild("RUHE · KEINE BESUCHER", _ort(b / 2.0, 3.1, 0.03), Vector3(0, 0, 1), 0.0042, Color(0.9, 0.86, 0.7, 0.7))
	_schild("ISOLIERSTATION ↑", _ort(7.7, 3.85, 0.03), Vector3(0, 0, 1), 0.005, Color(0.95, 0.4, 0.2, 0.8))
	_kanal(_ort(3.4, 3.85, 0.5), _ort(3.4, 3.85, -0.5), 0.6, 0.4)
	_kabelbahn(_ort(-0.5, 3.95, 0), _ort(-0.5, 3.95, -0.001))
	_rinne(_ort(b / 2.0, 0, 15.0), _ort(b / 2.0, 0, 22.0))
	# Licht: kaltes Neon über den Betten, eine Röhre flackert; OP-Leuchte hängt am Netz
	for p: Vector3 in [Vector3(4.2, 0, 5.0), Vector3(-4.2, 0, 5.0), Vector3(4.2, 0, 17.5), Vector3(-4.2, 0, 14.0)]:
		licht.neonroehre(_ort(p.x, _raum.hoehe - 0.3, p.z), false, p.z > 15.0, p.x < 0.0 and p.z > 10.0, true,
			Color(0.84, 0.95, 0.94), 3.4, 12.0)
	licht.haengelampe(_ort(-4.6, 3.6, -5.4), true, false, 6.0, 40.0)
	# Blickfang: OP-Leuchte als Ring aus sieben Spiegeln über dem Tisch, grünes Kreuz über dem Tresen
	var op := _ort(-4.6, 2.9, -5.4)
	bau.zylinder(op, 0.85, 0.12, Stoffe.metall(Color(0.7, 0.72, 0.72), 0.3, 0.8))
	for i in 7:
		var w := i * TAU / 7.0
		bau.zylinder(op + Vector3(cos(w) * 0.55, -0.07, sin(w) * 0.55), 0.17, 0.03, Stoffe.leucht(Color(0.9, 1.0, 0.95), 3.0))
	_rohr(op + Vector3(0, 0.06, 0), _ort(-4.6, _raum.hoehe, -5.4), 0.05)
	_strahler(op + Vector3(0, -0.1, 0), _ort(-4.6, 0.9, -5.4), 10.0, 44.0, Color(0.9, 1.0, 0.96), true, true)
	_leuchtkasten("+", _wand("n", b / 2.0, 2.5), Vector3(0, 0, 1), 0.9, Color(0.3, 1.0, 0.5), 0.9, 1.5)
	_glimmen(_wand("n", b / 2.0, 2.5) + Vector3(0, 0, 1.2), Color(0.4, 1.0, 0.6), 1.8, 8.0)
	licht.notlampe(_ort(0.07, 2.7, 16.6), Vector3(1, 0, 0))
	licht.notlampe(_ort(-0.07, 2.7, 9.0), Vector3(-1, 0, 0), true)


## Krankenbett: Bettgestell mit Matratze, Kopfteil zur Wand, daneben ein Infusionsständer. drehung: 90 = Kopf im Westen.
func _krankenbett(ort: Vector3, drehung: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	var gestell := Stoffe.metall(Color(0.55, 0.57, 0.56), 0.45, 0.85)
	bau.block(ort + b * Vector3(0, 0.42, 0.15), Vector3(0.95, 0.12, 2.0), gestell, false, drehung)
	bau.block(ort + b * Vector3(0, 0.55, 0.15), Vector3(0.88, 0.16, 1.92), _bett_stoff, false, drehung, false)
	bau.block(ort + b * Vector3(0, 0.66, -0.6), Vector3(0.6, 0.08, 0.35), Stoffe.farbe(Color(0.75, 0.76, 0.72), 0.9), false, drehung, false)
	bau.block(ort + b * Vector3(0, 0.7, -0.87), Vector3(0.95, 0.9, 0.05), gestell, false, drehung)
	for x in [-0.42, 0.42]:
		for z in [-0.8, 1.1]:
			bau.block(ort + b * Vector3(x, 0.2, z), Vector3(0.05, 0.4, 0.05), gestell, false, drehung, false)
	if _zufall.randf() < 0.5:
		bau.block(ort + b * Vector3(0.1, 0.66, 0.5), Vector3(0.7, 0.06, 0.9), Stoffe.farbe(Color(0.3, 0.06, 0.05), 0.9), false, drehung + 8.0, false)
	var staender := ort + b * Vector3(0.7, 0, -0.6)
	bau.zylinder(staender + Vector3(0, 0.9, 0), 0.02, 1.8, gestell)
	bau.block(staender + Vector3(0, 1.62, 0), Vector3(0.14, 0.22, 0.05), Stoffe.glas(Color(0.85, 0.95, 0.9, 0.5)), false, 0.0, false)
	bau.kollision(Transform3D(b, ort + b * Vector3(0, 0.45, 0.1)), Vector3(1.0, 0.9, 2.05))


## Vorhang zwischen zwei Betten (dünn, ohne Kollision): an einer Schiene von der Wand aus.
func _vorhang_bei(ort: Vector3, laengs_x: bool) -> void:
	var richtung := 1.0 if ort.x < _r.get_center().x else -1.0
	var mitte := ort + Vector3(richtung * 0.9, 0, 0)
	var groesse := Vector3(1.9, 2.0, 0.03) if laengs_x else Vector3(0.03, 2.0, 1.9)
	bau.block(mitte + Vector3(0, 1.25, 0), groesse, _vorhang, false, 0.0, false)
	bau.block(mitte + Vector3(0, 2.3, 0), Vector3(groesse.x, 0.03, 0.05) if laengs_x else Vector3(0.05, 0.03, groesse.z), _blech, false, 0.0, false)


## Stationstresen: U-förmige Theke mit Rechner, Ablage und Akten.
func _tresen(ort: Vector3) -> void:
	var holz := Stoffe.farbe(Color(0.34, 0.3, 0.24), 0.7)
	var platte := Stoffe.farbe(Color(0.62, 0.64, 0.6), 0.5)
	for teil: Array in [[Vector3(0, 0, -1.2), Vector3(3.4, 1.05, 0.5)], [Vector3(0, 0, 1.2), Vector3(3.4, 1.05, 0.5)], [Vector3(1.45, 0, 0), Vector3(0.5, 1.05, 1.9)]]:
		var lokal: Vector3 = teil[0]
		var g: Vector3 = teil[1]
		bau.block(ort + lokal + Vector3(0, g.y / 2.0, 0), g, holz)
		bau.block(ort + lokal + Vector3(0, g.y + 0.02, 0), Vector3(g.x + 0.1, 0.04, g.z + 0.1), platte, false, 0.0, false)
	bau.modell(STATION + "computer-screen.glb", ort + Vector3(-0.6, 1.09, -1.2), 180.0, 1.4, false)
	bau.modell(STATION + "computer.glb", ort + Vector3(0.8, 1.09, 1.2), 0.0, 1.4, false)
	bau.modell(STATION + "chair.glb", ort + Vector3(0.2, 0, 0), -90.0, 1.7, false)
	for i in 4:
		bau.block(ort + Vector3(-1.2 + i * 0.22, 1.13, 1.3), Vector3(0.18, 0.06, 0.26), Stoffe.farbe([Color(0.5, 0.18, 0.12), Color(0.2, 0.3, 0.42), Color(0.7, 0.66, 0.5)][i % 3], 0.9), false, i * 9.0, false)


## Operationstisch mit Leuchtschirm darüber (die Lampe selbst hängt am Netz).
func _optisch(ort: Vector3) -> void:
	var stahl := Stoffe.metall(Color(0.62, 0.64, 0.64), 0.35, 0.85)
	bau.zylinder(ort + Vector3(0, 0.45, 0), 0.16, 0.9, stahl, Vector3.UP, false, 12)
	bau.block(ort + Vector3(0, 0.95, 0), Vector3(0.75, 0.1, 2.1), stahl, false)
	bau.block(ort + Vector3(0, 1.02, 0), Vector3(0.7, 0.05, 2.0), Stoffe.farbe(Color(0.22, 0.3, 0.3), 0.6), false, 0.0, false)
	bau.block(ort + Vector3(0, 0.03, 0), Vector3(0.9, 0.06, 0.9), stahl, false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, ort + Vector3(0, 0.5, 0)), Vector3(0.8, 1.0, 2.1))


## Sanitätsschrank mit der Aufbauspritze: weißer Wandschrank mit grünem Kreuz, einmal pro Partie mehr Leben.
func _sanitaetsschrank(wand: Vector3, normale: Vector3) -> void:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	bau.block(wand + b * Vector3(0, 1.4, 0.2), Vector3(1.4, 1.6, 0.4), Stoffe.metall(Color(0.82, 0.84, 0.82), 0.4, 0.4), true, dreh)
	bau.block(wand + b * Vector3(0, 1.4, 0.41), Vector3(1.24, 1.44, 0.02), Stoffe.glas(Color(0.7, 0.9, 0.85, 0.3)), false, dreh, false)
	var kreuz := Stoffe.leucht(Color(0.2, 1.0, 0.45), 2.2)
	bau.block(wand + b * Vector3(0, 2.45, 0.05), Vector3(0.5, 0.14, 0.06), kreuz, false, dreh, false)
	bau.block(wand + b * Vector3(0, 2.45, 0.05), Vector3(0.14, 0.5, 0.06), kreuz, false, dreh, false)
	for i in 4:
		bau.zylinder(wand + b * Vector3(-0.45 + i * 0.3, 1.0, 0.22), 0.05, 0.22, Stoffe.fluessigkeit(Color(0.25, 0.95, 0.5), 1.2), Vector3.UP, false, 8)
	for y in [0.95, 1.55]:
		bau.block(wand + b * Vector3(0, y - 0.13, 0.22), Vector3(1.3, 0.03, 0.36), _blech, false, dreh, false)
	_schild(tr("AUFBAUSPRITZE · +%d LEBEN") % int(SPRITZE_LEBEN), wand + b * Vector3(0, 2.8, 0.06), normale, 0.0045, Color(0.7, 1.0, 0.8, 0.9))
	var l := OmniLight3D.new()
	l.position = wand + b * Vector3(0, 2.0, 0.8)
	l.light_color = Color(0.6, 1.0, 0.75)
	l.light_energy = 0.6
	l.omni_range = 2.4
	l.light_cull_mask = bau.ebene | Beleuchtung.ALLGEMEIN
	bau.wurzel.add_child(l)
	var k := Kaufpunkt.new()
	k.einrichten("Aufbauspritze (+50 Leben)", SPRITZE_PREIS, bunker.konto, 2.4)
	k.position = wand + b * Vector3(0, 1.3, 0.6)
	k.benutzt.connect(bunker.aufbauspritze.bind(k, SPRITZE_LEBEN, kreuz))   # nicht an diese Einrichtung binden: sie lebt nur beim Bauen
	bunker.add_child(k)


# --- Isolierstation: 16,8 × 19,6 m, Glaszellen im Norden, Dekontamination im Süden ------------------
# Süden: Gang zur Krankenstation (5,6 bis 9,8 m ab Westwand). Osten: Gang zum Labor (11,9 bis 16,1 m ab Nordwand).

func _isolierstation() -> void:
	_in("isolierstation")
	var b := _r.size.x
	# zwei Glaszellen an der Nordwand, dazwischen das Rohr, aus dem Zombies kommen; eine Zelle ist aufgebrochen
	for zelle: Array in [[0.0, 6.2, false], [10.6, 16.8, true]]:
		_zelle(zelle[0], zelle[1], 4.4, zelle[2])
	# Dekontamination: Duschgestell mit Wanne an der Westwand, gelbe Bodenmarkierung
	var dusche := _ort(0.9, 0, -4.0)
	bau.block(dusche + Vector3(0, 0.05, 0), Vector3(1.6, 0.1, 2.2), _fliese, false, 0.0, false)
	for z in [-0.9, 0.9]:
		_rohr(dusche + Vector3(0.6, 0, z), dusche + Vector3(0.6, 2.6, z), 0.04)
	_rohr(dusche + Vector3(0.6, 2.6, -0.9), dusche + Vector3(0.6, 2.6, 0.9), 0.04)
	for z in [-0.5, 0.0, 0.5]:
		bau.zylinder(dusche + Vector3(0.6, 2.5, z), 0.09, 0.05, _blech)
	_bodenlinie(_ort(0.2, 0, -6.0), _ort(3.2, 0, -6.0))
	_bodenlinie(_ort(3.2, 0, -6.0), _ort(3.2, 0, -1.8))
	_schild("DEKONTAMINATION", _ort(0.03, 3.0, -4.0), Vector3(1, 0, 0), 0.0055, Color(0.95, 0.85, 0.3, 0.85))
	# Laborschränke und Probenregal an der Ostwand, Kisten mit Warnzeichen, Leiche unter Plane
	for z in [3.0, 4.1, 17.0]:
		_schrank(_ort(-0.001, 0, z), Vector3(-1, 0, 0), Color(0.6, 0.64, 0.62))
	bau.modell(PROPS + "container_red.gltf", _ort(-2.0, 0, -2.0), 90.0, 0.9)
	bau.block(_ort(8.6, 0.18, 11.0), Vector3(0.9, 0.36, 1.9), Stoffe.farbe(Color(0.24, 0.3, 0.22), 0.95), false, 12.0)
	_fleck(_ort(8.4, 0, 12.4), Vector2(1.6, 1.0), 70.0, Color(0.2, 0.03, 0.02))
	_fleck(_ort(14.0, 0, 6.0), Vector2(2.6, 1.6), 20.0, Color(0.25, 0.8, 0.3), 0.9)
	_schild("ISOLIERSTATION · STUFE 4", _ort(b / 2.0, 3.45, -0.03), Vector3(0, 0, -1), 0.007, Color(0.95, 0.4, 0.2, 0.85))
	_schild("PROBE 9 ENTWICHEN", _ort(13.7, 2.2, 4.45), Vector3(0, 0, 1), 0.004, Color(1.0, 0.3, 0.2, 0.9))
	_kabelbahn(_ort(0, 3.75, 5.2), _ort(-0.001, 3.75, 5.2))
	# Licht: wenig und kalt; in der aufgebrochenen Zelle flackert es, Notlicht rot
	licht.neonroehre(_ort(3.1, 3.7, 2.2), true, false, false, true, Color(0.8, 0.95, 1.0), 1.8, 7.0)
	licht.neonroehre(_ort(13.7, 3.7, 2.2), true, false, true, true, Color(0.8, 0.95, 1.0), 1.8, 7.0)
	licht.neonroehre(_ort(b / 2.0, 3.7, 11.5), false, true, false, true, Color(0.84, 0.95, 0.94), 2.2, 10.0)
	licht.notlampe(_ort(-0.07, 2.6, 7.5), Vector3(-1, 0, 0), true)
	licht.notlampe(_ort(2.0, 2.6, -0.07), Vector3(0, 0, -1))
	# Blickfang: Probe 8 steht noch in ihrer Röhre mitten im Raum, grün angestrahlt; die Röhre daneben ist geborsten
	var gift := Color(0.3, 1.0, 0.45)
	for i in 2:
		var fuss: Vector3 = _ort(b / 2.0 - 1.3 + i * 2.6, 0, 9.0)
		bau.zylinder(fuss + Vector3(0, 0.2, 0), 0.75, 0.4, _dunkel, Vector3.UP, true)
		bau.zylinder(fuss + Vector3(0, 0.42, 0), 0.6, 0.04, Stoffe.leucht(gift, 2.0))
		bau.zylinder(fuss + Vector3(0, 3.0, 0), 0.75, 0.3, _dunkel)
		if i == 0:
			_glasroehre(fuss + Vector3(0, 0.4, 0), 0.62, 2.5, false)
			_blockmann(fuss + Vector3(0, 0.45, 0), 160.0, Color(0.5, 0.62, 0.45))
			_schild("PROBE 8", fuss + Vector3(0, 0.2, 0.77), Vector3(0, 0, 1), 0.004, Color(0.3, 1.0, 0.5, 0.9))
		else:
			bau.block(fuss + Vector3(0.2, 0.9, 0.1), Vector3(0.9, 1.0, 0.02), Stoffe.glas(), false, 35.0, false)
			_fleck(fuss + Vector3(0.9, 0, 1.2), Vector2(2.4, 1.5), 40.0, Color(0.25, 0.8, 0.3), 0.9)
			_schild("PROBE 9", fuss + Vector3(0, 0.2, 0.77), Vector3(0, 0, 1), 0.004, Color(1.0, 0.3, 0.2, 0.9))
		_glimmen(fuss + Vector3(0, 1.6, 0.9), gift, 2.4, 8.0, null, 0.4)


## Glaszelle an der Nordwand von x0 bis x1 (m ab Westwand), tief: Glasfront mit Tür in der Mitte, Liege, Wandleuchte.
func _zelle(x0: float, x1: float, tief: float, offen: bool) -> void:
	var breite := x1 - x0
	var tuer := 1.4
	var stuecke := [[x0, x0 + (breite - tuer) / 2.0], [x0 + (breite + tuer) / 2.0, x1]]
	for s: Array in stuecke:
		var a: float = s[0]
		var e: float = s[1]
		if e - a < 0.1:
			continue
		if offen and a > x0 + 0.1:
			# aufgebrochen: Scherben am Boden statt Glas, verbogener Rahmen
			for i in 5:
				bau.block(_ort(_zufall.randf_range(a, e), 0.01, tief + _zufall.randf_range(-0.4, 0.9)), Vector3(0.3, 0.01, 0.2),
					Stoffe.glas(Color(0.8, 0.9, 0.95, 0.4)), false, _zufall.randf_range(0, 180), false)
		else:
			bau.block(_ort((a + e) / 2.0, 1.5, tief), Vector3(e - a, 3.0, 0.04), Stoffe.glas(Color(0.75, 0.88, 0.9, 0.22)), true, 0.0, false)
		bau.block(_ort(a, 1.55, tief), Vector3(0.1, 3.1, 0.1), _stahl, true)
		bau.block(_ort(e, 1.55, tief), Vector3(0.1, 3.1, 0.1), _stahl, true)
	bau.block(_ort((x0 + x1) / 2.0, 3.1, tief), Vector3(breite, 0.12, 0.12), _stahl, false)
	# Trennwand zur Nachbarzelle bzw. zum Gang, Liege, Waschbecken
	for x in [x0, x1]:
		if x > 0.2 and x < _r.size.x - 0.2:
			bau.block(_ort(x, 1.5, tief / 2.0), Vector3(0.15, 3.0, tief), Stoffe.beton(Color(0.5, 0.52, 0.5), 0.85, 0.35))
	var liege := _ort((x0 + x1) / 2.0, 0, 1.0)
	bau.block(liege + Vector3(0, 0.25, 0), Vector3(2.0, 0.5, 0.9), _fliese)
	bau.block(liege + Vector3(0, 0.53, 0), Vector3(1.9, 0.06, 0.8), _bett_stoff, false, 0.0, false)
	bau.block(_ort(x0 + 0.6, 0.85, 0.25), Vector3(0.5, 0.15, 0.4), Stoffe.metall(Color(0.65, 0.67, 0.67), 0.3, 0.9), false)
	if offen:
		_fleck(_ort((x0 + x1) / 2.0, 0, 2.6), Vector2(2.4, 1.6), 10.0, Color(0.22, 0.03, 0.02))
		bau.modell(PROPS + "blood_2.gltf", _ort((x0 + x1) / 2.0 - 1.0, 0, 3.2), 140.0, 1.0, false)


# --- Pumpwerk: Halle 19,6 × 44,8 m, 8 m hoch. Drei Pumpen in der Mitte, Becken an der Ostwand -------------
# Westen: Gang zum Generatorraum (9,8 bis 14 m ab Nordwand) und zur Kantine (37,8 bis 42 m).

func _pumpwerk() -> void:
	_in("pumpwerk")
	var b := _r.size.x
	var t := _r.size.y
	var h: float = _raum.hoehe
	for z in [8.0, 20.0, 33.0]:
		_pumpe(_ort(10.2, 0, z), h)
	# Hauptleitung unter der Decke von Nord nach Süd, Abzweige zu den Pumpen
	_rohr(_ort(10.2, h - 1.2, 0.0), _ort(10.2, h - 1.2, -0.001), 0.55)
	_rohr(_ort(-1.0, h - 0.8, 0.0), _ort(-1.0, h - 0.8, -0.001), 0.3)
	_rohr(_ort(1.0, h - 0.7, 0.0), _ort(1.0, h - 0.7, -0.001), 0.2)
	# Becken an der Ostwand: hüfthohe Betonwanne mit dunklem Wasser, Geländer
	var becken_a := 15.0
	var becken_b := 31.0
	var becken := _ort(-1.6, 0, (becken_a + becken_b) / 2.0)
	var laenge := becken_b - becken_a
	var beton := Stoffe.beton(Color(0.36, 0.37, 0.36), 0.9, 0.35)
	bau.block(becken + Vector3(-1.4, 0.45, 0), Vector3(0.3, 0.9, laenge), beton)
	for s in [-1.0, 1.0]:
		bau.block(becken + Vector3(0, 0.45, s * laenge / 2.0), Vector3(3.1, 0.9, 0.3), beton)
	bau.block(becken + Vector3(0.1, 0.62, 0), Vector3(2.9, 0.04, laenge - 0.3), Stoffe.fluessigkeit(Color(0.1, 0.5, 0.45), 0.9), false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, becken + Vector3(0, 0.45, 0)), Vector3(3.1, 0.9, laenge))
	for z in range(int(becken_a) + 1, int(becken_b), 3):
		bau.block(_ort(-3.15, 0.55, float(z)), Vector3(0.05, 1.1, 0.05), Stoffe.warnstreifen(), false, 0.0, false)
	bau.block(becken + Vector3(-1.55, 1.1, 0), Vector3(0.06, 0.06, laenge), _stahl, false, 0.0, false)
	# Schaltwarte in der Nordwestecke: Glaskanzel, darin Pult und die Sicherung
	_schaltwarte()
	# Deckung und Kram: Fässer, Kabeltrommeln, Palette, Lore, Pfützen
	_kabeltrommel(_ort(3.0, 0, 25.0), 15.0)
	_kistenstapel(_ort(-3.2, 0, 4.0))
	_palette(_ort(3.4, 0, 31.0), 80.0)
	for p: Vector3 in [Vector3(1.0, 0, 18.0), Vector3(1.7, 0, 18.6), Vector3(-1.0, 0, 37.5)]:
		bau.modell(PROPS + "barrel.gltf", _ort(p.x, 0, p.z), _zufall.randf_range(0, 90), 1.15)
	_fleck(_ort(7.0, 0, 14.0), Vector2(3.4, 2.2), 15.0)
	_fleck(_ort(12.5, 0, 27.0), Vector2(4.0, 2.6), -20.0)
	_fleck(_ort(6.0, 0, 39.0), Vector2(2.8, 1.8), 40.0)
	_rinne(_ort(10.2, 0, 2.5), _ort(10.2, 0, -2.5))
	_schild("PUMPWERK · SÜMPFUNG", _ort(-0.03, 5.6, t / 2.0), Vector3(-1, 0, 0), 0.014, Color(0.85, 0.82, 0.72, 0.75))
	_schild("PUMPE 1", _ort(10.2, 3.9, 6.25), Vector3(0, 0, -1), 0.006, Color(0.95, 0.85, 0.3, 0.85))
	_schild("PUMPE 2", _ort(10.2, 3.9, 18.25), Vector3(0, 0, -1), 0.006, Color(0.95, 0.85, 0.3, 0.85))
	_schild("PUMPE 3", _ort(10.2, 3.9, 31.25), Vector3(0, 0, -1), 0.006, Color(0.95, 0.85, 0.3, 0.85))
	_schild("NICHT BETRETEN", becken + Vector3(-1.58, 1.0, 0), Vector3(-1, 0, 0), 0.005, Color(0.95, 0.4, 0.2, 0.85))
	_schild("← GENERATOR 2", _ort(0.03, 4.0, 11.9), Vector3(1, 0, 0), 0.006)
	_schild("← KANTINE", _ort(0.03, 4.0, 39.9), Vector3(1, 0, 0), 0.006)
	# Licht: Hängelampen hoch oben, Rundumleuchte an der Schaltwarte, rotes Notlicht an den Wänden
	for z in [8.0, 20.0, 33.0]:
		licht.haengelampe(_ort(5.2, h - 2.2, z), z == 20.0, z == 33.0, 12.0, 66.0)
		bau.zylinder(_ort(5.2, h - 1.0, z), 0.012, 2.0, _dunkel)   # längeres Seil bis zur Decke
	licht.haengelampe(_ort(-3.6, h - 2.2, 23.0), false, false, 10.0, 60.0)
	bau.zylinder(_ort(-3.6, h - 1.0, 23.0), 0.012, 2.0, _dunkel)
	licht.rundumlicht(_ort(4.6, 3.3, 5.6), 6.0)
	# Blickfang: das Becken leuchtet von unten, Strahler die Pumpen hinauf
	for z in [18.0, 23.0, 28.0]:
		_glimmen(becken + Vector3(0, 1.3, z - 23.0), Color(0.3, 1.0, 0.85), 2.6, 10.0, null, 0.35)
	for z in [8.0, 20.0, 33.0]:
		_strahler(_ort(7.6, 0.4, z + 1.6), _ort(10.2, h - 1.5, z), 6.0, 42.0, Color(1.0, 0.8, 0.55))
	licht.notlampe(_ort(-0.07, 3.0, 4.0), Vector3(-1, 0, 0))
	licht.notlampe(_ort(0.07, 3.0, 26.0), Vector3(1, 0, 0), true)
	licht.notlampe(_ort(b / 2.0, 3.0, -0.07), Vector3(0, 0, -1))


## Pumpe: Betonsockel, stehender Kessel, liegender Motor und ein dickes Rohr hoch zur Hauptleitung.
func _pumpe(ort: Vector3, h: float) -> void:
	var gruen := Stoffe.metall(Color(0.26, 0.38, 0.3), 0.6, 0.3)
	var dunkel := Stoffe.metall(Color(0.16, 0.16, 0.16), 0.6, 0.5)
	bau.block(ort + Vector3(0, 0.25, 0), Vector3(3.6, 0.5, 3.6), Stoffe.beton(Color(0.32, 0.32, 0.31), 0.9, 0.4))
	bau.zylinder(ort + Vector3(0, 1.9, 0), 1.15, 2.8, gruen, Vector3.UP, true, 20)
	for y in [0.9, 1.9, 2.9]:
		bau.zylinder(ort + Vector3(0, y, 0), 1.2, 0.1, dunkel, Vector3.UP, false, 20)
	bau.zylinder(ort + Vector3(0, 3.45, 0), 0.7, 0.3, dunkel, Vector3.UP, false, 16)
	bau.zylinder(ort + Vector3(0, 1.1, 1.55), 0.45, 1.0, dunkel, Vector3.BACK, false, 14)
	bau.block(ort + Vector3(0, 0.75, 1.55), Vector3(0.9, 0.5, 1.0), gruen, false)
	_rohr(ort + Vector3(0, 3.5, 0), ort + Vector3(0, h - 1.2, 0), 0.4)
	bau.zylinder(ort + Vector3(0, h - 1.9, 0), 0.5, 0.12, dunkel)
	# Handrad an der Seite und eine Druckanzeige, die schwach leuchtet
	bau.zylinder(ort + Vector3(-1.3, 1.6, 0), 0.32, 0.05, Stoffe.metall(Color(0.55, 0.1, 0.06), 0.5, 0.6), Vector3.RIGHT, false, 14)
	bau.block(ort + Vector3(1.2, 2.2, 0), Vector3(0.06, 0.32, 0.32), Stoffe.leucht(Color(0.9, 0.75, 0.4), 0.8), false, 0.0, false)


func _schaltwarte() -> void:
	var w := 4.6
	var t := 5.2
	var glas := Stoffe.glas(Color(0.7, 0.85, 0.9, 0.2))
	# Brüstung und Glas zur Halle (Süden und Osten), Tür im Süden
	for stueck: Array in [[Vector3(w, 0, 0.6), Vector3(w, 0, t - 0.4)]]:
		var a: Vector3 = stueck[0]
		var e: Vector3 = stueck[1]
		bau.block(_ort(a.x, 0.5, (a.z + e.z) / 2.0), Vector3(0.15, 1.0, e.z - a.z), _blech)
		bau.block(_ort(a.x, 1.95, (a.z + e.z) / 2.0), Vector3(0.04, 1.9, e.z - a.z), glas, true, 0.0, false)
	bau.block(_ort(w / 2.0 + 0.9, 0.5, t), Vector3(w - 1.8, 1.0, 0.15), _blech)
	bau.block(_ort(w / 2.0 + 0.9, 1.95, t), Vector3(w - 1.8, 1.9, 0.04), glas, true, 0.0, false)
	for p: Vector3 in [Vector3(w, 0, t), Vector3(w, 0, 0.6), Vector3(1.6, 0, t)]:
		bau.block(_ort(p.x, 1.45, p.z), Vector3(0.12, 2.9, 0.12), _stahl, true)
	bau.block(_ort(w / 2.0, 2.95, t), Vector3(w, 0.12, 0.14), _stahl, false)
	bau.block(_ort(w, 2.95, t / 2.0), Vector3(0.14, 0.12, t), _stahl, false)
	bau.block(_ort(w / 2.0, 3.0, t / 2.0), Vector3(w + 0.2, 0.1, t + 0.2), _blech, false)
	# Pult mit Anzeigen an der Nordwand, Schaltschränke an der Westwand
	var pult := _ort(2.6, 0, 0.7)
	bau.block(pult + Vector3(0, 0.5, 0), Vector3(2.4, 1.0, 0.8), Stoffe.metall(Color(0.22, 0.26, 0.24), 0.5, 0.6))
	for i in 5:
		bau.block(pult + Vector3(-0.9 + i * 0.45, 1.03, 0.1), Vector3(0.3, 0.03, 0.2), Stoffe.leucht([Color(0.3, 1.0, 0.4), Color(1.0, 0.7, 0.15), Color(1.0, 0.2, 0.1)][i % 3], 1.2), false, 0.0, false)
	bau.modell(FABRIK + "screen-small.glb", pult + Vector3(0.6, 1.0, -0.2), 0.0, 1.0, false)
	_schaltschrank(_ort(0.001, 0, 2.4), Vector3(1, 0, 0), 1)
	_schaltschrank(_ort(0.001, 0, 3.4), Vector3(1, 0, 0), 2)
	bunker.sicherung_auslegen(pult + Vector3(-0.7, 1.05, 0.15), 10.0)
	_schild("SCHALTWARTE", _ort(w / 2.0, 3.2, t + 0.1), Vector3(0, 0, 1), 0.006, Color(0.85, 0.88, 0.85, 0.8))
	licht.kaefiglampe(_ort(w / 2.0, 2.8, t / 2.0), 1.2, 4.5, false, true)


# --- Unterkünfte: ein Schlafsaal (25,2 × 16,8 m) als Sackgasse hinter dem Lager -----------------------

## Schlafsaal: Stockbetten in Reihen, Spinde in der Mitte, an der Ostwand die Wache mit der Sicherung.
func _schlafsaal_west() -> void:
	_in("schlafsaal_west")
	var b := _r.size.x
	for x in [2.0, 4.6, 7.2, 9.8, 12.4, 15.0]:
		_stockbett(_ort(x, 0, 1.4))
	for x in [2.0, 4.6, 7.2, 9.8, 12.4, 18.6, 21.2]:
		_stockbett(_ort(x, 0, -1.4))
	# Spindreihe Rücken an Rücken in der Mitte, Lücke zum Durchlaufen
	for i in 5:
		if i == 2:
			continue
		_spinde(_ort(5.0 + i * 1.22, 0, 7.9), Vector3(0, 0, -1), i == 3)
		_spinde(_ort(5.0 + i * 1.22, 0, 8.9), Vector3(0, 0, 1), i == 0)
	_tisch(_ort(15.8, 0, 8.6), 0.0, [STATION + "computer.glb"])
	bau.modell(STATION + "chair.glb", _ort(15.4, 0, 9.8), 190.0, 1.7, false)
	bau.modell(PROPS + "couch.gltf", _ort(21.6, 0, 5.0), 90.0, 1.1)
	bau.modell(PROPS + "trashbag_2.gltf", _ort(0.8, 0, 13.0), 40.0, 1.2)
	bau.modell(PROPS + "blood_3.gltf", _ort(10.5, 0, 12.0), 210.0, 1.0, false)
	_munitionsschrank(_ort(-0.001, 0, 13.0), Vector3(-1, 0, 0))
	# Wache an der Ostwand: Tisch mit Funkgerät, darauf liegt die Sicherung
	_tisch(_ort(-1.3, 0, 8.2), 90.0, [STATION + "computer-screen.glb"])
	bau.modell(STATION + "chair.glb", _ort(-2.6, 0, 8.4), 90.0, 1.7, false)
	bunker.sicherung_auslegen(_ort(-1.3, 0.78, 9.2), 30.0)
	_schild("WACHE", _ort(-0.03, 2.8, 8.2), Vector3(-1, 0, 0), 0.007, Color(0.85, 0.82, 0.72, 0.75))
	_schild("UNTERKÜNFTE · SCHLAFSAAL", _ort(b / 2.0, 3.1, 0.03), Vector3(0, 0, 1), 0.009, Color(0.85, 0.82, 0.72, 0.75))
	_kabelbahn(_ort(0, 3.45, 0.5), _ort(-0.001, 3.45, 0.5))
	for x in [5.5, 12.6, 19.7]:
		licht.neonroehre(_ort(x, 3.5, 8.4), false, x == 12.6, x == 19.7, true, Color(0.95, 0.9, 0.8), 3.2, 12.0)
	licht.notlampe(_ort(0.07, 2.6, 4.0), Vector3(1, 0, 0), true)
	# Blickfang: Lichterkette der letzten Feier quer durch den Saal, bunte Birnen an einem durchhängenden Kabel
	var bunt := [Color(1.0, 0.35, 0.2), Color(1.0, 0.8, 0.3), Color(0.35, 1.0, 0.5), Color(0.4, 0.7, 1.0)]
	for i in 22:
		var f := i / 21.0
		var birne := _ort(1.2 + f * (b - 2.4), 3.1 - sin(f * PI * 3.0) ** 2 * 0.45, 4.6 + sin(f * PI) * 1.2)
		bau.block(birne, Vector3(0.09, 0.13, 0.09), Stoffe.leucht(bunt[i % 4], 2.4), false, 0.0, false)
		if i % 5 == 2:
			_glimmen(birne + Vector3(0, -0.3, 0), bunt[i % 4].lerp(Color(1.0, 0.85, 0.6), 0.5), 1.8, 7.0)
	_leuchtkasten("SCHICHT C · 500 TAGE UNTER TAGE", _wand("s", b / 2.0, 2.9), Vector3(0, 0, -1), 5.0, Color(1.0, 0.85, 0.55), 0.5, 1.0)


# --- Funkzentrale (oben): 19,6 × 33,6 m, Funkgeräte an der Nordwand, Antennenschaltung, Kartenwand ------
# Westen: Gang zum Leitstand (11,2 bis 15,4 m ab Nordwand) und zur Hängebank (28 bis 32,2 m).

func _funkzentrale() -> void:
	_in("funkzentrale")
	var b := _r.size.x
	var t := _r.size.y
	var h: float = _raum.hoehe
	# Funkgeräte-Schränke an der Nordwand (Lücke am Rohr bei 11,2 m)
	for x in [1.0, 2.6, 4.2, 5.8, 15.0, 16.6, 18.2]:
		bau.modell(STATION + "computer-system.glb", _ort(x, 0, 0.6), 0.0, 1.8)
	for x in [3.0, 17.0]:
		_tisch(_ort(x, 0, 2.6), 0.0, [STATION + "computer-screen.glb", STATION + "computer.glb"])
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
	_schild("FUNKZENTRALE · SCHACHT 9", _ort(-0.03, 3.6, 6.0), Vector3(-1, 0, 0), 0.008, Color(0.8, 0.88, 0.85, 0.8))
	_schild("LETZTER KONTAKT: OBERFLÄCHE, VOR 41 TAGEN", _ort(-0.03, 3.2, 6.0), Vector3(-1, 0, 0), 0.0036, Color(0.95, 0.4, 0.2, 0.85))
	# Sicherungskasten an der Südwand: die Sicherung steckt noch
	var kasten := _ort(b / 2.0, 0, -0.001)
	bau.block(kasten + Vector3(0, 1.5, -0.12), Vector3(1.2, 1.4, 0.24), Stoffe.metall(Color(0.3, 0.33, 0.31), 0.55, 0.6), true)
	bau.block(kasten + Vector3(0.75, 1.5, -0.3), Vector3(0.04, 1.3, 0.6), Stoffe.metall(Color(0.3, 0.33, 0.31), 0.55, 0.6), false, 0.0, false)
	bunker.sicherung_auslegen(kasten + Vector3(0, 1.3, -0.3), 0.0)
	_schild("HAUPTVERTEILUNG F", kasten + Vector3(0, 2.4, -0.25), Vector3(0, 0, -1), 0.0045, Color(0.95, 0.85, 0.3, 0.85))
	# Akkuregale und Deckung im Süden, Munitionsschrank an der Ostwand
	for z in [-8.0, -5.5]:
		_akkuregal(_ort(9.5, 0, z))   # westlich davon das Bodengitter
	_kistenstapel(_ort(-4.0, 0, -6.0))
	bau.modell(PROPS + "barrel.gltf", _ort(14.5, 0, 20.0), 20.0, 1.15)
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
	_schild("SENDER 9 · 40 kW", sender + Vector3(0, 0.4, 1.02), Vector3(0, 0, 1), 0.0045, Color(0.95, 0.75, 0.3, 0.9))
	_glimmen(sender + Vector3(0, 1.8, 1.2), Color(1.0, 0.55, 0.2), 3.0, 10.0)
	_glimmen(sender + Vector3(0, 1.8, -1.2), Color(1.0, 0.55, 0.2), 2.2, 9.0)
	_leuchtkasten("AUF SENDUNG", _wand("w", 16.5, 3.6), Vector3(1, 0, 0), 2.4, Color(1.0, 0.2, 0.12), 0.5, 1.4)
	licht.notlampe(_ort(-0.07, 2.8, t - 4.0), Vector3(-1, 0, 0))


## Pult der Funkzentrale (ohne Leitstand-Datei): Tisch mit Funkgerät und Kopfhörern, drehung 0 = Blick nach Norden.
func _pultreihe(ort: Vector3, drehung: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	var blech := Stoffe.metall(Color(0.3, 0.36, 0.34), 0.6, 0.3)
	bau.block(ort + Vector3(0, 0.42, 0), Vector3(4.2, 0.84, 0.75), blech, false, drehung)
	bau.block(ort + b * Vector3(0, 0.88, 0), Vector3(4.3, 0.05, 0.85), Stoffe.metall(Color(0.12, 0.13, 0.13), 0.5, 0.6), false, drehung, false)
	for x in [-1.4, 0.0, 1.4]:
		bau.block(ort + b * Vector3(x, 1.1, -0.15), Vector3(0.9, 0.4, 0.35), Stoffe.metall(Color(0.14, 0.15, 0.14), 0.5, 0.7), false, drehung, false)
		bau.block(ort + b * Vector3(x, 1.12, 0.03), Vector3(0.5, 0.14, 0.02), Stoffe.leucht(Color(0.9, 0.55, 0.15), 1.0), false, drehung, false)
	bau.kollision(Transform3D(b, ort + Vector3(0, 0.6, 0)), Vector3(4.2, 1.2, 0.8))


## Regal mit Akkublöcken (Notstrom des Funks): schmal, längs x.
func _akkuregal(ort: Vector3) -> void:
	var rahmen := Stoffe.metall(Color(0.2, 0.22, 0.22), 0.55, 0.7)
	for y in [0.1, 0.8, 1.5]:
		bau.block(ort + Vector3(0, y, 0), Vector3(3.0, 0.05, 0.7), rahmen, false, 0.0, false)
		for i in 5:
			bau.block(ort + Vector3(-1.2 + i * 0.6, y + 0.25, 0), Vector3(0.45, 0.42, 0.55), Stoffe.metall(Color(0.26, 0.3, 0.34), 0.6, 0.25), false, 0.0, false)
			bau.block(ort + Vector3(-1.2 + i * 0.6, y + 0.36, 0.28), Vector3(0.06, 0.04, 0.01), Stoffe.leucht(Color(0.3, 1.0, 0.4) if (i + int(y * 10)) % 3 else Color(1.0, 0.2, 0.1), 1.2), false, 0.0, false)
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
	_schild("ZUTRITT NUR MIT DREI SICHERUNGEN", _ort(-0.03, 3.55, 9.1), Vector3(-1, 0, 0), 0.0042, Color(0.95, 0.4, 0.2, 0.85))
	_schild("LÜFTUNGSZENTRALE", _ort(b / 2.0, 5.2, -0.03), Vector3(0, 0, -1), 0.014, Color(0.85, 0.82, 0.72, 0.75))
	_kistenstapel(_ort(-4.0, 0, -3.0))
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
	var ring := Stoffe.metall(Color(0.24, 0.25, 0.25), 0.5, 0.8)
	bau.block(mitte + Vector3(0, 0, 0.15), Vector3(2 * r + 0.8, 2 * r + 0.8, 0.3), Stoffe.metall(Color(0.2, 0.21, 0.21), 0.55, 0.7), true)
	bau.zylinder(mitte + Vector3(0, 0, 0.33), r + 0.1, 0.06, ring, Vector3.BACK, false, 24)
	# Warnlicht hinter dem Rotor: die Flügel stehen als Schatten davor (leuchtet selbst, keine Lampe)
	bau.zylinder(mitte + Vector3(0, 0, 0.38), r - 0.1, 0.02, Stoffe.leucht(Color(0.9, 0.38, 0.12), 0.6), Vector3.BACK, false, 24)
	var rotor := Node3D.new()
	rotor.position = mitte + Vector3(0, 0, 0.5)
	bau.wurzel.add_child(rotor)
	var fluegel_stoff := Stoffe.metall(Color(0.22, 0.23, 0.22), 0.5, 0.5)
	for i in 4:
		var f := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.55, r - 0.3, 0.05)
		box.material = fluegel_stoff
		f.mesh = box
		f.position = Vector3(0, (r - 0.3) / 2.0 + 0.2, 0).rotated(Vector3.BACK, i * PI / 2.0)
		f.rotation = Vector3(0, 0.35, i * PI / 2.0)
		f.layers = bau.ebene
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rotor.add_child(f)
	var nabe := MeshInstance3D.new()
	var zyl := CylinderMesh.new()
	zyl.top_radius = 0.35
	zyl.bottom_radius = 0.35
	zyl.height = 0.3
	zyl.material = ring
	nabe.mesh = zyl
	nabe.rotation.x = PI / 2.0
	nabe.layers = bau.ebene
	rotor.add_child(nabe)
	var dreh := rotor.create_tween().set_loops()
	dreh.tween_property(rotor, "rotation:z", TAU, 1.6).as_relative()
	# Schutzgitter davor: waagrechte Stäbe
	for k in 9:
		var y := -r + 0.25 + k * (2.0 * r - 0.5) / 8.0
		bau.block(mitte + Vector3(0, y, 0.75), Vector3(2.0 * sqrt(maxf(r * r - y * y, 0.1)), 0.04, 0.04), _dunkel, false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, mitte + Vector3(0, 0, 0.45)), Vector3(2 * r + 0.8, 2 * r + 0.8, 0.7))


func _filterbank(ort: Vector3) -> void:
	bau.block(ort + Vector3(0, 1.4, 0), Vector3(4.2, 2.8, 1.2), Stoffe.metall(Color(0.42, 0.44, 0.42), 0.6, 0.3))
	for x in [-1.4, 0.0, 1.4]:
		for s in [-1.0, 1.0]:
			bau.block(ort + Vector3(x, 1.4, s * 0.61), Vector3(1.1, 2.2, 0.02), Stoffe.gitter(), false, 0.0, false)
	bau.block(ort + Vector3(0, 2.86, 0), Vector3(4.3, 0.12, 1.3), _dunkel, false)
	bau.block(ort + Vector3(-1.9, 2.4, 0.62), Vector3(0.18, 0.1, 0.02), Stoffe.leucht(Color(1.0, 0.7, 0.15), 1.4), false, 0.0, false)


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
	bau.modell(FABRIK + "box-long.glb", _ort(b / 2.0 - 0.6, 0.9, 9.4), 5.0, 0.9, false)
	bau.modell(FABRIK + "box-small.glb", _ort(b / 2.0 + 0.9, 0.9, 9.9), -12.0, 0.9, false)
	_kistenstapel(_ort(-2.0, 0, -2.0))
	_palette(_ort(2.4, 0, -1.6), 10.0)
	# Sturmgewehr an der Südwand, Munitionskiste für jede Waffe an der Ostwand
	bunker.wandkauf("sturmgewehr", _ort(b / 2.0, 0, -0.001), Vector3(0, 0, -1))
	_munitionskiste(_ort(-0.001, 0, 13.4), Vector3(-1, 0, 0))
	_granatkiste(_ort(-0.001, 0, 9.4), Vector3(-1, 0, 0), "kern")
	_schild("WAFFENKAMMER", _ort(b / 2.0, 3.8, -0.03), Vector3(0, 0, -1), 0.01, Color(0.85, 0.82, 0.72, 0.8))
	_schild("AUSGABE NUR AN BEFUGTE", _ort(b / 2.0, 3.4, -0.03), Vector3(0, 0, -1), 0.0042, Color(0.9, 0.86, 0.7, 0.7))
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
	var rahmen := Stoffe.metall(Color(0.2, 0.22, 0.2), 0.55, 0.7)
	bau.block(ort + Vector3(0, 1.2, 0), Vector3(2.8, 2.4, 0.3), rahmen)
	for y in [0.9, 1.6]:
		bau.block(ort + Vector3(0, y, 0.2), Vector3(2.7, 0.06, 0.12), _dunkel, false, 0.0, false)
	var waffen := ["res://assets/waffen/sturmgewehr.glb", "res://assets/waffen/pumpgun.glb", "res://assets/waffen/maschinenpistole.glb"]
	for i in 3:
		if _zufall.randf() < 0.45:
			continue
		var w := bau.modell(waffen[_zufall.randi() % waffen.size()], ort + Vector3(-0.9 + i * 0.9, 1.25, 0.22), 90.0, 0.55, false, -1.0)
		if w:
			w.rotation_degrees.z = 75.0


# --- Geräusche -------------------------------------------------------------------------------------

func _geraeusche_fluegel() -> void:
	var tropfen := []
	for n in ["drip2", "drip4"]:
		tropfen.append(load(KLANG + n + ".ogg"))
	var pumpwerk := BunkerPlan.raum("pumpwerk").rechteck as Rect2
	var orte := [Vector3(pumpwerk.get_center().x, 4.0, pumpwerk.get_center().y), Vector3(pumpwerk.end.x - 2.0, 3.0, pumpwerk.get_center().y)]
	for name in ["isolierstation", "schlafsaal_west"]:
		var r: Rect2 = BunkerPlan.raum(name).rechteck
		orte.append(Vector3(r.get_center().x, 3.0, r.get_center().y))
	bunker.umgebungsgeraeusch(tropfen, orte, Vector2(2.0, 6.0), -10.0)
	# Pumpen und Lüfter brummen, sobald der Strom läuft
	var lueftung := BunkerPlan.raum("lueftung")
	var l: Rect2 = lueftung.rechteck
	for brumm: Array in [[Vector3(pumpwerk.get_center().x, 2.0, pumpwerk.get_center().y), 0.8, -8.0],
			[Vector3(l.get_center().x, lueftung.y + 3.5, l.position.y + 1.0), 1.3, -9.0]]:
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
