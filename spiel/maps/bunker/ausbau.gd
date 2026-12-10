class_name Ausbau
extends Einrichtung
## Zweite Ausbaustufe der unteren Etage: Schachthalle, Werkstatt, Labor und Generatorraum bekommen Technik und
## Gebrauchsspuren – Lüftungskanäle, Kabelbahnen, Schaltkästen, Bodenrinnen, Flecken, Schränke, Tanks, Markierungen.
## Bewusst ohne eine einzige neue Lampe (Leistung): Meldeleuchten und Anzeigen leuchten nur selbst.
## Orte im Rohmaß des Grundrisses (_s), wie in einrichtung.gd. Festes steht an Wänden oder abseits der Laufwege.

var _blech: Material
var _dunkel: Material


func alles() -> void:
	_blech = Stoffe.metall(Color(0.34, 0.36, 0.36), 0.5, 0.8)
	_dunkel = Stoffe.metall(Color(0.1, 0.1, 0.1), 0.6, 0.7)
	_bereich(BunkerPlan.EINGANG)
	_schachthalle()
	_bereich(BunkerPlan.WERKSTATT)
	_werkstatt_ausbau()
	_bereich(BunkerPlan.LABOR)
	_labor_ausbau()
	_bereich(BunkerPlan.GENERATOR)
	_generator_ausbau()


# --- Schachthalle ------------------------------------------------------------------------------

func _schachthalle() -> void:
	# Lüftung quer unter der Decke, Kabelbahnen an Nord- und Südwand
	_kanal(_s(Vector3(-7, 5.55, 10.6)), _s(Vector3(7, 5.55, 10.6)))
	_kanal(_s(Vector3(-5.2, 5.55, 1.4)), _s(Vector3(-5.2, 5.55, 10.4)), 0.5, 0.4)
	_kabelbahn(_s(Vector3(-7, 4.9, 0.35)), _s(Vector3(7, 4.9, 0.35)))
	_kabelbahn(_s(Vector3(-7, 4.75, 11.65)), _s(Vector3(7, 4.75, 11.65)))
	# Schaltkästen mit Leitungen zur Kabelbahn
	_wandkasten(_s(Vector3(5.5, 0, 0)), Vector3(0, 0, 1), 4.9)
	_wandkasten(_s(Vector3(-5.6, 0, 12)), Vector3(0, 0, -1), 4.75)
	# Bodenrinne mit Gitterrost vor der Nordwand, Pfützen am Rohr und unter dem Schacht
	_rinne(_s(Vector3(-6.2, 0, 2.3)), _s(Vector3(6.2, 0, 2.3)))
	_fleck(_s(Vector3(5.4, 0, 2.9)), Vector2(1.9, 1.3), 20.0)
	_fleck(_s(Vector3(-1.9, 0, 6.6)) + Vector3(-1.2, 0, 0), Vector2(1.2, 1.6), -15.0)
	_fleck(_s(Vector3(2.4, 0, 9.0)), Vector2(1.5, 1.0), 50.0)
	# Schablonenschrift an der Südwand, Hinweise am Schacht
	_schild("9", _s(Vector3(5.1, 3.6, 11.97)), Vector3(0, 0, -1), 0.03, Color(0.75, 0.72, 0.62, 0.35))
	_schild("EBENE -3", _s(Vector3(-5.0, 3.9, 11.97)), Vector3(0, 0, -1), 0.012, Color(0.75, 0.72, 0.62, 0.4))
	_schild("HÄNGEBANK ↑ EBENE -2", BunkerPlan.SCHACHT + Vector3(0, 3.62, Foerderkorb.HALB + 0.2), Vector3(0, 0, 1), 0.0022, Color(0.9, 0.82, 0.55, 0.8))
	# Absperrung und Bauschutt als Deckung auf der Ostseite
	bau.modell(PROPS + "plasticbarrier.gltf", _s(Vector3(2.9, 0, 3.4)), 15.0, 1.3)
	bau.modell(PROPS + "cinderblock.gltf", _s(Vector3(-5.9, 0, 7.6)), 30.0, 1.3, false)
	bau.modell(PROPS + "cinderblock.gltf", _s(Vector3(-6.3, 0, 7.9)), 75.0, 1.3, false)
	bau.modell(PROPS + "pallet_broken.gltf", _s(Vector3(5.9, 0, 3.0)), 70.0, 1.2, false)
	# Ketten vom Träger neben dem Schacht
	for x in [-2.6, 2.7]:
		_rohr(_s(Vector3(x, 6.3, 6.0)), _s(Vector3(x, 6.3, 6.0)) + Vector3(0, -2.2 - absf(x) * 0.2, 0), 0.02, _dunkel)


# --- Werkstatt ---------------------------------------------------------------------------------

func _werkstatt_ausbau() -> void:
	_kanal(_s(Vector3(-11, 4.6, -4.0)), _s(Vector3(11, 4.6, -4.0)))
	_kabelbahn(_s(Vector3(-10.65, 4.4, -15)), _s(Vector3(-10.65, 4.4, -3)))
	_wandkasten(_s(Vector3(-11, 0, -11.6)), Vector3(1, 0, 0), 4.4)
	# Werkzeugschränke an der Südwand, Werkzeugtafel an der Nordwand
	_schrank(_s(Vector3(7.0, 0, -3)), Vector3(0, 0, -1), Color(0.36, 0.1, 0.08))
	_schrank(_s(Vector3(8.1, 0, -3)), Vector3(0, 0, -1), Color(0.36, 0.1, 0.08))
	_werkzeugtafel(_s(Vector3(-4.2, 1.7, -15)), Vector3(0, 0, 1))
	# Schweißplatz an der Ostwand: zwei Gasflaschen an der Kette, Schweißgerät, Brandflecken
	for i in 2:
		var fuss := _s(Vector3(10.7, 0, -11.2 - i * 0.45))
		bau.zylinder(fuss + Vector3(0, 0.75, 0), 0.14, 1.5, Stoffe.metall([Color(0.12, 0.2, 0.36), Color(0.5, 0.12, 0.08)][i], 0.5, 0.5), Vector3.UP, false, 12)
		bau.zylinder(fuss + Vector3(0, 1.56, 0), 0.05, 0.14, _dunkel, Vector3.UP, false, 8)
	bau.block(_s(Vector3(10.7, 1.05, -11.42)) + Vector3(-0.16, 0, 0), Vector3(0.02, 0.04, 1.0), _dunkel, false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, _s(Vector3(10.7, 0.8, -11.42))), Vector3(0.4, 1.6, 0.9))
	bau.block(_s(Vector3(10.2, 0.35, -12.4)) + Vector3(-0.3, 0, 0), Vector3(0.5, 0.7, 0.7), Stoffe.metall(Color(0.55, 0.42, 0.08), 0.55, 0.5), false)
	_fleck(_s(Vector3(8.6, 0, -11.4)), Vector2(1.4, 1.1), 30.0, Color(0.03, 0.03, 0.03))
	# Stahlträger gestapelt, Ölflecken, Laufweg zur Kammer
	for i in 3:
		var ort := _s(Vector3(4.4, 0, -4.9)) + Vector3(0, 0.12 + (0.24 if i == 2 else 0.0), -0.14 if i == 2 else (i * 0.3 - 0.3))
		bau.block(ort, Vector3(3.2, 0.22, 0.2), Stoffe.metall(Color(0.3, 0.21, 0.15), 0.75, 0.6), false, 4.0 * i - 3.0)
	bau.kollision(Transform3D(Basis.IDENTITY, _s(Vector3(4.4, 0.25, -4.9)) + Vector3(0, 0, -0.14)), Vector3(3.2, 0.5, 0.8))
	_fleck(_s(Vector3(-6.2, 0, -6.4)), Vector2(1.6, 1.2), 10.0, Color(0.02, 0.02, 0.02))
	_fleck(_s(Vector3(6.0, 0, -11.2)), Vector2(1.1, 1.5), 70.0, Color(0.02, 0.02, 0.02))
	_bodenlinie(_s(Vector3(-1.3, 0, -3.4)), _s(Vector3(-1.3, 0, -10.4)))
	_bodenlinie(_s(Vector3(1.3, 0, -3.4)), _s(Vector3(1.3, 0, -10.4)))
	_schild("AUGENSCHUTZ TRAGEN", _s(Vector3(10.97, 3.3, -11.4)), Vector3(-1, 0, 0), 0.004, Color(0.95, 0.75, 0.15, 0.8))
	bau.modell(PROPS + "pipes.gltf", _s(Vector3(-10.2, 0, -7.0)) + Vector3(0, 0, 2.6), 90.0, 1.2)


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


# --- Labor -------------------------------------------------------------------------------------

func _labor_ausbau() -> void:
	_kanal(_s(Vector3(-20.6, 4.0, -32)), _s(Vector3(-20.6, 4.0, -14)), 0.6, 0.4)
	_kabelbahn(_s(Vector3(-34, 4.05, -14.4)), _s(Vector3(-16, 4.05, -14.4)))
	# Abzüge an der Ostwand: Kasten mit Glasfront und Abluftrohr in den Kanal
	for z in [-16.0, -17.7]:
		_abzug(_s(Vector3(-16, 0, z)), Vector3(-1, 0, 0))
	# Probenregale an der Nordwand
	for x in [-27.6, -25.6]:
		_probenregal(_s(Vector3(x, 0, -32)), Vector3(0, 0, 1))
	# Notdusche neben der Tür zum Lager: Rohr, Brausekopf, gelbes Feld am Boden
	var dusche := _s(Vector3(-22.2, 0, -14.5))
	_rohr(dusche + Vector3(0, 0, 0.3), dusche + Vector3(0, 2.5, 0.3), 0.04, Stoffe.metall(Color(0.7, 0.6, 0.1), 0.5, 0.5))
	_rohr(dusche + Vector3(0, 2.5, 0.3), dusche + Vector3(0, 2.5, -0.3), 0.04, Stoffe.metall(Color(0.7, 0.6, 0.1), 0.5, 0.5))
	bau.zylinder(dusche + Vector3(0, 2.42, -0.3), 0.16, 0.06, _blech, Vector3.UP, false, 12)
	bau.block(dusche + Vector3(0, 0.012, -0.3), Vector3(1.0, 0.02, 1.0), Stoffe.warnstreifen(), false, 0.0, false)
	_schild("NOTDUSCHE", dusche + Vector3(0, 2.9, 0.47), Vector3(0, 0, -1), 0.004, Color(0.3, 0.9, 0.5, 0.85))
	# Untersuchungstisch mit Gurten und Blut, umgekippter Stuhl, Instrumentenwagen
	var tisch := _s(Vector3(-26.4, 0, -29.6))
	bau.block(tisch + Vector3(0, 0.85, 0), Vector3(2.1, 0.08, 0.8), Stoffe.metall(Color(0.6, 0.62, 0.62), 0.3, 0.8), false)
	for x in [-0.9, 0.9]:
		bau.block(tisch + Vector3(x, 0.42, 0), Vector3(0.08, 0.84, 0.6), _blech, false)
	for x in [-0.5, 0.3]:
		bau.block(tisch + Vector3(x, 0.9, 0), Vector3(0.1, 0.02, 0.84), Stoffe.farbe(Color(0.3, 0.22, 0.12), 0.9), false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, tisch + Vector3(0, 0.45, 0)), Vector3(2.1, 0.9, 0.8))
	bau.modell(PROPS + "blood_2.gltf", tisch + Vector3(0.3, 0.0, 1.0), 160.0, 0.9, false)
	var stuhl := bau.modell(STATION + "chair.glb", _s(Vector3(-21.0, 0.25, -19.6)), 40.0, 1.7, false)
	if stuhl:
		stuhl.rotation_degrees.x = 86.0
	var wagen := _s(Vector3(-24.6, 0, -29.4))
	bau.block(wagen + Vector3(0, 0.8, 0), Vector3(0.7, 0.04, 0.45), _blech, false)
	bau.block(wagen + Vector3(0, 0.3, 0), Vector3(0.7, 0.04, 0.45), _blech, false, 0.0, false)
	for x in [-0.32, 0.32]:
		for z in [-0.2, 0.2]:
			bau.block(wagen + Vector3(x, 0.4, z), Vector3(0.03, 0.8, 0.03), _blech, false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, wagen + Vector3(0, 0.42, 0)), Vector3(0.7, 0.84, 0.45))
	# Sperrlinie vor den Tanks, ausgelaufene Flüssigkeit, Schrift
	_bodenlinie(_s(Vector3(-28.3, 0, -31.4)), _s(Vector3(-28.3, 0, -25.4)))
	_fleck(_s(Vector3(-29.6, 0, -18.4)), Vector2(1.8, 1.3), 25.0, Color(0.1, 0.3, 0.14), 0.5)
	_schild("PROBEN 7–12 · NICHT ÖFFNEN", _s(Vector3(-26.6, 2.75, -31.97)), Vector3(0, 0, 1), 0.0035, Color(0.95, 0.4, 0.2, 0.8))
	_schild("ABZUG LÄUFT NUR MIT STROM", _s(Vector3(-16.03, 3.0, -16.85)), Vector3(-1, 0, 0), 0.0035, Color(0.85, 0.88, 0.9, 0.7))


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


# --- Generatorraum -----------------------------------------------------------------------------

func _generator_ausbau() -> void:
	# Abgassammler über beiden Generatoren zur Ostwand, Kabelbahn von den Schaltschränken zum Pult
	_rohr(_s(Vector3(19.6, 5.6, -28.4)), _s(Vector3(32, 5.6, -28.4)), 0.22)
	_kabelbahn(_s(Vector3(16.4, 4.6, -32)), _s(Vector3(16.4, 4.6, -14)))
	_kabelbahn(_s(Vector3(16, 4.45, -31.0)), _s(Vector3(24, 4.45, -31.0)))
	# Schaltschränke an der Westwand mit Meldeleuchten
	for i in 3:
		_schaltschrank(_s(Vector3(16, 0, -15.2)) + Vector3(0, 0, -i * 0.92), Vector3(1, 0, 0), i)
	_schild("HOCHSPANNUNG · LEBENSGEFAHR", _s(Vector3(16.03, 2.6, -16.1)), Vector3(1, 0, 0), 0.0035, Color(0.95, 0.75, 0.15, 0.85))
	# Kraftstofftank auf Sätteln an der Nordwand, Leitung zu den Generatoren
	var tank := _s(Vector3(18.4, 0, -31.2))
	bau.zylinder(tank + Vector3(0, 0.95, 0), 0.6, 3.0, Stoffe.metall(Color(0.33, 0.3, 0.2), 0.6, 0.6), Vector3.RIGHT, false, 16)
	for x in [-1.0, 1.0]:
		bau.block(tank + Vector3(x, 0.2, 0), Vector3(0.25, 0.4, 1.0), Stoffe.beton(Color(0.3, 0.3, 0.29), 0.9, 0.5), false)
		bau.zylinder(tank + Vector3(x * 1.3, 0.95, 0), 0.63, 0.06, _dunkel, Vector3.RIGHT, false, 16)
	bau.block(tank + Vector3(0, 0.95, 0.61), Vector3(1.2, 0.3, 0.02), Stoffe.warnstreifen(), false, 0.0, false)
	_schild("DIESEL 4000 L", tank + Vector3(0, 1.45, 0.5), Vector3(0, 0, 1), 0.003, Color(0.95, 0.85, 0.3, 0.85))
	_rohr(tank + Vector3(1.2, 1.5, 0), tank + Vector3(1.2, 2.6, 0), 0.05)
	_rohr(tank + Vector3(1.2, 2.6, 0), tank + Vector3(1.2, 2.6, 2.6), 0.05)
	bau.kollision(Transform3D(Basis.IDENTITY, tank + Vector3(0, 0.8, 0)), Vector3(3.1, 1.6, 1.2))
	# Riffelblech über den Kabelgräben vor den Generatoren, Warnfelder, Ölflecken, Fässer
	var riffel := Stoffe.metall(Color(0.24, 0.25, 0.25), 0.6, 0.85)
	for x in [19.6, 26.2]:
		bau.block(_s(Vector3(x, 0.012, -25.6)), Vector3(0.7, 0.02, 2.4), riffel, false, 0.0, false)
		bau.block(_s(Vector3(x, 0.014, -26.5)), Vector3(3.6, 0.02, 0.24), Stoffe.warnstreifen(), false, 0.0, false)
	bau.block(_s(Vector3(22.9, 0.012, -24.6)), Vector3(9.6, 0.02, 0.6), riffel, false, 0.0, false)
	bau.block(_s(Vector3(22.9, 0.012, -27.6)), Vector3(0.6, 0.02, 6.0 * 1.2), riffel, false, 0.0, false)
	_fleck(_s(Vector3(21.2, 0, -25.4)), Vector2(1.5, 1.1), 35.0, Color(0.02, 0.02, 0.02))
	_fleck(_s(Vector3(27.6, 0, -24.9)), Vector2(1.2, 1.7), -20.0, Color(0.02, 0.02, 0.02))
	bau.modell(PROPS + "barrel.gltf", _s(Vector3(16.9, 0, -29.9)), 0.0, 1.15)
	bau.modell(PROPS + "barrel.gltf", _s(Vector3(16.9, 0, -29.1)) , 70.0, 1.15)
	bau.modell(PROPS + "wheels_stack.gltf", _s(Vector3(31.1, 0, -23.2)), 20.0, 1.3)
	# Kabel, die vom Abgassammler und der Decke zu den Maschinen hängen
	for x in [20.6, 27.2]:
		_rohr(_s(Vector3(x, 5.9, -27.4)), _s(Vector3(x, 3.2, -28.0)), 0.03, _dunkel)
	_schild("GEHÖRSCHUTZ", _s(Vector3(22.9, 3.9, -31.97)), Vector3(0, 0, 1), 0.006, Color(0.3, 0.6, 0.95, 0.75))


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


# --- Bausteine ---------------------------------------------------------------------------------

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


## Werkzeug- oder Spindschrank an der Wand: Blechkasten mit zwei Türen und Griffen.
func _schrank(wand: Vector3, normale: Vector3, farbe: Color) -> void:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	bau.block(wand + b * Vector3(0, 0.95, 0.25), Vector3(1.0, 1.9, 0.5), Stoffe.metall(farbe, 0.6, 0.5), true, dreh)
	bau.block(wand + b * Vector3(0, 0.95, 0.505), Vector3(0.02, 1.8, 0.01), _dunkel, false, dreh, false)
	for s in [-0.08, 0.08]:
		bau.block(wand + b * Vector3(s, 1.0, 0.52), Vector3(0.03, 0.16, 0.03), _blech, false, dreh, false)
	bau.block(wand + b * Vector3(0, 1.93, 0.25), Vector3(1.04, 0.05, 0.54), _dunkel, false, dreh, false)
