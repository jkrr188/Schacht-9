class_name Ruestkammer
extends Einrichtung
## Rüstkammer und Anzugraum nördlich der Schachthalle: Hier rüstet man auf.
##
## Rüstkammer (Bereich WERKSTATT): In der Mitte steht die Resonanzkammer als Bühne unter einem Lichtrahmen, im Westen
## die Werkbank für Aufsätze und die Schießbahn zum Einschießen, im Osten die Waffenausgabe hinter Gitter mit allen
## Waffen des Bunkers als Schaustücken, dazu Wandwaffe, Munitionskiste, Kern-Granaten und eine Rohrpost-Station.
## Anzugraum (dahinter, durch die Dekon-Schleuse): die Anzugstation unter dem Lichtring, links und rechts Anzüge in
## Glasröhren, Prüfstand, Sauerstoff. Eine Sackgasse ohne Einstieg: gut zu halten, schlecht zu verlassen.
## Orte über _ort (Meter von der West- bzw. Nordwand, negativ von Ost bzw. Süd).

const BERNSTEIN := Color(1.0, 0.68, 0.3)
const ORANGE := Color(0.78, 0.42, 0.1)
const BLAU := Color(0.45, 0.72, 1.0)

var _rahmen: Material
var _blau: StandardMaterial3D


func alles() -> void:
	_rahmen = Stoffe.metall(Color(0.16, 0.18, 0.2), 0.45, 0.8)
	_blau = Stoffe.leucht(BLAU, 1.6)
	_gang("gang_ruestkammer", true)
	_in("gang_ruestkammer")
	licht.notlampe(_wand("w", 2.1, 2.4), Vector3(1, 0, 0))
	_in("ruestkammer")
	_buehne()
	_werkbank()
	_schiessbahn()
	_ausgabe()
	_halle()
	_leben_ruestkammer()
	_dekon()
	_in("anzugraum")
	_station()
	_roehren()
	_pruefstand()
	_sauerstoff()
	_bank_und_gefallener()
	_anzug_am_kran()
	_licht_anzugraum()


# --- Rüstkammer: 30,8 × 16,8 m, 6 m hoch. Süden: Gang zur Schachthalle, Norden: Dekon-Schleuse zum Anzugraum ---------

## Die Resonanzkammer (Stimmwerk) als Mittelpunkt: dunkle Platte, vier Masten, Lichtrahmen, Kabel, Strahler von vorn oben.
func _buehne() -> void:
	var k: Vector3 = BunkerPlan.PLAETZE.upgrade_maschine.ort + Vector3(0, 0, -0.5)   # der Platz selbst bleibt frei: Dort steht, wer die Kammer bedient
	bunker.anker["resonanzkammer"] = k
	bau.block(k + Vector3(0, 0.012, 0), Vector3(5.6, 0.02, 5.6), Stoffe.metall(Color(0.11, 0.12, 0.13), 0.5, 0.7), false, 0.0, false)
	for s in [-1.0, 1.0]:
		bau.block(k + Vector3(s * 2.8, 0.016, 0), Vector3(0.22, 0.03, 5.82), Stoffe.warnstreifen(), false, 0.0, false)
		bau.block(k + Vector3(0, 0.016, s * 2.8), Vector3(5.82, 0.03, 0.22), Stoffe.warnstreifen(), false, 0.0, false)
	var oben := 4.7
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var fuss: Vector3 = k + Vector3(sx * 2.8, 0, sz * 2.8)
			bau.block(fuss + Vector3(0, oben / 2.0, 0), Vector3(0.24, oben, 0.24), _rahmen, true)
			bau.block(fuss + Vector3(0, 0.2, 0), Vector3(0.5, 0.4, 0.5), _dunkel, false, 0.0, false)
			_leuchtband(fuss + Vector3(-sx * 0.13, 0.6, -sz * 0.13), fuss + Vector3(-sx * 0.13, oben - 0.4, -sz * 0.13), _blau, 0.04)
			_rohr(fuss + Vector3(0, oben, 0), k + Vector3(sx * 0.5, 3.86, sz * 0.5), 0.05, Stoffe.farbe(Color(0.06, 0.06, 0.07), 0.9))
	for s in [-1.0, 1.0]:
		bau.block(k + Vector3(s * 2.8, oben, 0), Vector3(0.2, 0.3, 5.84), _rahmen, false)
		bau.block(k + Vector3(0, oben, s * 2.8), Vector3(5.84, 0.3, 0.2), _rahmen, false)
		_leuchtband(k + Vector3(s * 2.68, oben - 0.17, -2.5), k + Vector3(s * 2.68, oben - 0.17, 2.5), _blau, 0.05)
	bau.zylinder(k + Vector3(0, 3.83, 0), 0.6, 0.12, _dunkel, Vector3.UP, false, 12)   # Kabelknoten auf dem Querhaupt des Stimmwerks
	_strahler(k + Vector3(0, 5.6, 1.7), k + Vector3(0, 1.2, 0), 10.0, 32.0, Color(0.7, 0.85, 1.0), true, true)
	_glimmen(k + Vector3(0, 4.2, 0), BLAU, 1.6, 9.0, _blau, 0.12)
	bunker.resonanzkammer_aufstellen(k, BunkerPlan.PLAETZE.upgrade_maschine.blick)
	# Laufkran quer durch die Halle, am Haken eine Waffenkiste
	var gelb := Stoffe.farbe(Color(0.72, 0.56, 0.1), 0.6)
	for z in [-0.8, 0.8]:
		bau.block(Vector3(_r.get_center().x, _y + 5.45, k.z + z), Vector3(_r.size.x, 0.3, 0.22), _stahl, false)
	var katze := k + Vector3(7.4, 5.2, 0)
	bau.block(katze, Vector3(0.7, 0.4, 1.9), gelb, false)
	_rohr(katze, katze + Vector3(0, -1.5, 0), 0.025, _dunkel)
	bau.block(katze + Vector3(0, -1.6, 0), Vector3(0.3, 0.22, 0.18), gelb, false, 0.0, false)
	bau.block(katze + Vector3(0, -2.05, 0), Vector3(1.5, 0.6, 0.7), Stoffe.farbe(Color(0.2, 0.26, 0.18), 0.8), false, 12.0)
	bau.block(katze + Vector3(0, -2.05, 0), Vector3(1.54, 0.08, 0.74), _dunkel, false, 12.0, false)


## Werkbank an der Westwand (Aufsätze), daneben Werkzeug, Drehbank, Regale mit Teilen.
func _werkbank() -> void:
	var ort: Vector3 = BunkerPlan.PLAETZE.werkbank.ort
	var blick: Vector3 = BunkerPlan.PLAETZE.werkbank.blick
	var wand := BunkerPlan.wand_hinter(ort, blick)
	bunker.werkbank_aufstellen(wand, blick)
	var gelb := Stoffe.farbe(Color(0.75, 0.6, 0.12))
	for s in [-1.0, 1.0]:
		bau.block(wand + Vector3(1.2, 0.012, s * 1.5), Vector3(2.4, 0.02, 0.1), gelb, false, 0.0, false)
	bau.block(wand + Vector3(2.4, 0.012, 0), Vector3(0.1, 0.02, 3.1), gelb, false, 0.0, false)
	_leuchtkasten("WERKBANK · AUFSÄTZE", wand + Vector3(0, 3.25, 0), blick, 2.8, BERNSTEIN, 0.42)
	licht.haengelampe(wand + Vector3(1.3, 3.9, 0), false, false, 5.0, 46.0)
	_werkzeugtafel(wand + Vector3(0.02, 1.9, -2.6), blick)
	# Drehbank und Teileregale im Nordwesten (die Ecke am Lüftungsschacht bleibt frei)
	_req("drehbank", _ort(5.2, 0, 4.6), 90.0)
	_regal(_ort(7.0, 0, 1.45))
	_regal(_ort(11.4, 0, 1.45))
	_req("werkzeugschrank", _ort(0.3, 0, 5.4), 90.0)
	_schild("AUFSATZ MONTIERT? ZWEIMAL PRÜFEN.", _wand("w", 5.8, 3.0) + Vector3(0.03, 0, 0), Vector3(1, 0, 0), 0.0032, Color(0.9, 0.86, 0.7, 0.75), "email")


## Schießbahn an der Südwand: Brüstung, Kugelfang aus Sandsäcken, Dosen und Flaschen auf dem Brett, zwei Pappkameraden.
func _schiessbahn() -> void:
	var beton := Stoffe.beton(Color(0.36, 0.36, 0.34), 0.9, 0.4)
	# Brüstung zwischen Halle und Bahn
	bau.block(_ort(6.9, 0.48, -3.0), Vector3(8.6, 0.96, 0.3), beton)
	bau.block(_ort(6.9, 0.98, -3.0), Vector3(8.7, 0.05, 0.42), Stoffe.holz(Color(0.33, 0.24, 0.14), 0.7), false, 0.0, false)
	bau.block(_ort(11.6, 0.012, -1.5), Vector3(0.14, 0.02, 2.6), Stoffe.farbe(Color(0.8, 0.14, 0.1)), false, 0.0, false)
	_schild("FEUERLINIE", _ort(11.9, 0.02, -1.5), Vector3(0, 1, 0), 0.004, Color(0.8, 0.14, 0.1, 0.8), "schablone").rotation = Vector3(-PI / 2.0, PI / 2.0, 0)
	# Kugelfang an der Westwand: Stahlplatte, davor Sandsäcke
	bau.block(_ort(0.08, 1.5, -1.5), Vector3(0.12, 3.0, 2.8), Stoffe.metall(Color(0.2, 0.19, 0.17), 0.7, 0.6), false)
	var sack := Stoffe.farbe(Color(0.42, 0.37, 0.26), 0.95)
	for reihe in 4:
		for i in 4 - (reihe % 2):
			bau.block(_ort(0.55 + 0.04 * (reihe % 2), 0.14 + reihe * 0.27, -2.55 + i * 0.7 + 0.35 * (reihe % 2)), Vector3(0.5, 0.26, 0.66), sack, false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, _ort(0.5, 0.55, -1.5)), Vector3(0.9, 1.1, 2.8))
	# Brett auf zwei Böcken mit Dosen und Flaschen
	var brett := _ort(2.1, 0, -1.5)
	bau.block(brett + Vector3(0, 1.08, 0), Vector3(0.3, 0.04, 2.3), Stoffe.holz(Color(0.36, 0.26, 0.15), 0.7), false, 0.0, false)
	for z in [-0.9, 0.9]:
		bau.block(brett + Vector3(0, 0.53, z), Vector3(0.26, 1.06, 0.08), _dunkel, false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, brett + Vector3(0, 0.55, 0)), Vector3(0.3, 1.1, 2.3))
	for i in 6:
		_dingo("dose", brett + Vector3(0, 1.1, -0.95 + i * 0.26), i)
	_dingo("flasche", brett + Vector3(0.02, 1.1, 0.75), 1)
	_dingo("flasche", brett + Vector3(-0.03, 1.1, 0.98), 0)
	# Pappkameraden an der Schiene
	_rohr(_ort(3.6, 3.2, -2.6), _ort(3.6, 3.2, -0.4), 0.03, _dunkel)
	_rohr(_ort(6.2, 3.2, -2.6), _ort(6.2, 3.2, -0.4), 0.03, _dunkel)
	_pappkamerad(_ort(3.6, 0, -2.0))
	_pappkamerad(_ort(6.2, 0, -1.0))
	_leuchtkasten("SCHIESSBAHN", _wand("s", 6.9, 3.6), Vector3(0, 0, -1), 2.6, Color(1.0, 0.35, 0.2), 0.42)
	_schild("NUR EIGENE WAFFE · GEHÖRSCHUTZ WAR MAL PFLICHT", _wand("s", 6.9, 3.15) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.0026, Color(0.9, 0.86, 0.7, 0.7), "email")
	licht.neonroehre(_ort(3.0, 5.6, -1.5), false, false, true)


## Zielscheibe in Menschenform an einer Schiene: flach, aus Pappe, mit Ringen auf der Brust.
func _pappkamerad(fuss: Vector3) -> void:
	var pappe := Stoffe.farbe(Color(0.5, 0.42, 0.3), 0.95)
	var o := fuss + Vector3(0, 0.5, 0)
	bau.block(o + Vector3(0, 0.75, 0), Vector3(0.02, 0.9, 0.56), pappe, false, 0.0, false)
	bau.block(o + Vector3(0, 1.4, 0), Vector3(0.02, 0.36, 0.3), pappe, false, 0.0, false)
	bau.block(o + Vector3(0.012, 0.85, 0), Vector3(0.005, 0.34, 0.34), Stoffe.farbe(Color(0.85, 0.82, 0.74), 0.9), false, 0.0, false)
	bau.block(o + Vector3(0.016, 0.85, 0), Vector3(0.005, 0.14, 0.14), Stoffe.farbe(Color(0.7, 0.12, 0.08), 0.9), false, 0.0, false)
	bau.block(o + Vector3(0, 2.15, 0), Vector3(0.015, 1.1, 0.015), _dunkel, false, 0.0, false)


## Waffenausgabe im Osten: Tresen mit Gitter bis unter die Decke, dahinter an der Wand die Waffen des Bunkers.
func _ausgabe() -> void:
	var tief := 10.0
	var z0 := 3.4
	var mitte := _ort(-3.4, 0, z0 + tief / 2.0)
	var gitter := Stoffe.gitter()
	bau.block(mitte + Vector3(0, 0.5, 0), Vector3(0.6, 1.0, tief), Stoffe.metall(Color(0.2, 0.23, 0.22), 0.5, 0.7))
	bau.block(mitte + Vector3(0, 1.03, 0), Vector3(0.75, 0.06, tief + 0.1), Stoffe.metall(Color(0.42, 0.43, 0.42), 0.35, 0.85), false, 0.0, false)
	for i in 6:
		var z := -tief / 2.0 + i * tief / 5.0
		bau.block(mitte + Vector3(0, 2.25, z), Vector3(0.1, 2.4, 0.1), _rahmen, false)
	bau.block(mitte + Vector3(0, 3.5, 0), Vector3(0.14, 0.14, tief + 0.1), _rahmen, false)
	for i in 5:
		if i == 2:
			continue   # Ausgabefenster
		bau.block(mitte + Vector3(0, 2.28, -tief / 2.0 + (i + 0.5) * tief / 5.0), Vector3(0.03, 2.4, tief / 5.0 - 0.1), gitter, false, 0.0, false)
	bau.block(mitte + Vector3(0, 3.0, 0), Vector3(0.03, 0.96, tief / 5.0 - 0.1), gitter, false, 0.0, false)
	_leuchtkasten("AUSGABE", mitte + Vector3(-0.08, 3.86, 0), Vector3(-1, 0, 0), 2.2, BERNSTEIN, 0.46)
	_schild("WAFFE NUR GEGEN MARKE", mitte + Vector3(-0.32, 0.72, 0), Vector3(-1, 0, 0), 0.003, Color(0.9, 0.86, 0.7, 0.7), "email")
	# Waffenwand dahinter: Lochblech, zwei Reihen, Leuchtleiste darüber
	var wand := _wand("o", z0 + tief / 2.0)
	var leiste := Stoffe.leucht(BERNSTEIN, 1.4)
	bau.block(wand + Vector3(-0.05, 1.9, 0), Vector3(0.08, 2.9, tief), Stoffe.metall(Color(0.12, 0.13, 0.13), 0.6, 0.6), false, 0.0, false)
	bau.block(wand + Vector3(-0.16, 3.42, 0), Vector3(0.16, 0.08, tief), _rahmen, false, 0.0, false)
	bau.block(wand + Vector3(-0.16, 3.36, 0), Vector3(0.1, 0.03, tief - 0.2), leiste, false, 0.0, false)
	var waffen := Arsenal.ALLE
	for reihe in 2:
		for i in 6:
			var kennung: String = waffen[(i + reihe * 3) % waffen.size()]
			var lang := 0.55 if kennung.contains("pistole") or kennung == "revolver" else 1.05
			var ort := wand + Vector3(-0.2, 1.35 + reihe * 1.0, -tief / 2.0 + 0.95 + i * 1.62)
			_schauwaffe(kennung, ort, 90.0, lang)
			for dz in [-0.25, 0.25]:
				bau.block(ort + Vector3(0.08, -0.14, dz), Vector3(0.18, 0.03, 0.03), _blech, false, 0.0, false)
	for z in [1.8, 5.0, 8.2]:
		_glimmen(wand + Vector3(-1.1, 2.4, z - tief / 2.0), BERNSTEIN, 6.0, 8.0, leiste, 0.0)
	# Munitionskisten hinter dem Tresen, Helme auf dem Bord
	for p: Array in [[-1.6, z0 + 1.0, 8.0], [-1.7, z0 + 1.9, -5.0], [-1.6, z0 + 8.6, 3.0]]:
		_req("kiste_stahl", _ort(p[0], 0, p[1]), p[2] + 90.0)
	_req("munitionsdose", _ort(-1.65, 0.45, z0 + 1.0), 94.0, {}, false)
	# Kaufbares im Osten: Wandwaffe und Munitionskiste an der Südwand, Kern-Granaten an der Nordwand
	bunker.wandkauf("schnellfeuerpistole", _wand("s", 22.6), Vector3(0, 0, -1))
	_munitionskiste(_wand("s", -2.2), Vector3(0, 0, -1))
	_granatkiste(_wand("n", 20.0), Vector3(0, 0, 1), "kern")


## Pfeiler, Schrift, Licht und Rohre der Halle.
func _halle() -> void:
	for x in [8.6, 22.2]:
		for z in [4.4, 12.0]:
			_pfeiler(_ort(x, 0, z), 0.8, float(_raum.hoehe))
	_schild("RÜSTKAMMER", _wand("n", 6.6, 4.6) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.016, Color(0.85, 0.82, 0.72, 0.75))
	_schild("WAFFE · WERKZEUG · ANZUG", _wand("n", 6.6, 3.75) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0048, Color(0.85, 0.82, 0.72, 0.6), "schablone")
	_leuchtkasten("ANZUGRAUM ↑", _wand("n", _r.size.x / 2.0, 4.0), Vector3(0, 0, 1), 3.0, Color(1.0, 0.55, 0.2), 0.5)
	_schild("SCHACHTHALLE ↓", _wand("s", _r.size.x / 2.0, 4.0) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.005, Color(0.9, 0.86, 0.7, 0.85), "email")
	for p: Array in [[5.0, 6.0, false], [12.0, 11.6, true], [19.6, 3.4, false], [20.4, 13.0, false], [26.0, 14.4, false]]:
		licht.haengelampe(_ort(p[0], 4.7, p[1]), false, p[2], 6.5)
	for x in [5.2, 15.4, 25.6]:
		for z in [3.2, 13.4]:
			licht.neonroehre(_ort(x, 5.7, z), true, false, x == 25.6 and z == 3.2, true, Color(0.86, 0.93, 1.0), 5.0, 16.0)
	licht.scheinwerfer(_ort(19.4, 0, 14.6), BunkerPlan.PLAETZE.upgrade_maschine.ort + Vector3(0, 1.2, 0), 7.0, false)
	licht.notlampe(_wand("w", 12.2, 2.8) + Vector3(0.07, 0, 0), Vector3(1, 0, 0))
	licht.notlampe(_wand("o", 1.6, 2.8) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0), true)
	licht.notlampe(_wand("s", 11.6, 2.8) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
	_rohr(_ort(0, 5.5, 0.5), _ort(-0.001, 5.5, 0.5), 0.16)
	_rohr(_ort(-0.5, 5.2, 0), _ort(-0.5, 5.2, -0.001), 0.12)
	_kabelbahn(_ort(0, 5.6, -0.5), _ort(-0.001, 5.6, -0.5))
	bau.modell(PROPS + "blood_3.gltf", _ort(17.6, 0.0, 12.6), 140.0, 1.0, false)


func _leben_ruestkammer() -> void:
	_schalter(_wand("s", 18.05, 1.35), Vector3(0, 0, -1), BunkerPlan.WERKSTATT)
	# Feierabendbrett an der Südwand: Dosen, zwei Flaschen, das Radio
	var brett := _wand("s", 19.8, 1.25)
	_wandbrett(brett, Vector3(0, 0, -1), 1.9)
	for i in 5:
		_dingo("dose", brett + Vector3(0.75 - i * 0.16, 0, -0.14), i)
	_dingo("flasche", brett + Vector3(-0.25, 0, -0.17), 1)
	_dingo("flasche", brett + Vector3(-0.4, 0, -0.12), 0)
	_radio(brett + Vector3(-0.75, 0, -0.16), 180.0)
	_notiz("wichtel", _wand("w", 5.0, 1.5), Vector3(1, 0, 0))
	# Propan in der Nordostecke hinter dem Tresen
	_dingo("gas", _ort(-0.6, 0, 2.2))
	_dingo("gas", _ort(-1.2, 0, 2.5))
	# zwei Spinde zwischen den Regalen an der Nordwand: Munition und ein Wichtel
	_spind(_wand("n", 8.9), Vector3(0, 0, 1), "munition")
	_spind(_wand("n", 9.55), Vector3(0, 0, 1), "wichtel")


## Dekon-Schleuse im Gang zum Anzugraum: zwei gelbe Bögen mit Düsen, Gitterrost, kaltes Licht.
func _dekon() -> void:
	_in("gang_anzugraum")
	var gelb := Stoffe.farbe(Color(0.72, 0.56, 0.1), 0.6)
	var b := _r.size.x
	bau.block(_ort(b / 2.0, 0.011, _r.size.y / 2.0), Vector3(b - 0.8, 0.02, _r.size.y), Stoffe.metall(Color(0.2, 0.21, 0.2), 0.5, 0.7), false, 0.0, false)
	for z in [0.5, _r.size.y - 0.5]:
		for x in [0.22, b - 0.22]:
			bau.block(_ort(x, 1.4, z), Vector3(0.2, 2.8, 0.2), gelb, false)
			for y in [0.8, 1.5, 2.2]:
				bau.block(_ort(x + (0.13 if x < 1.0 else -0.13), y, z), Vector3(0.08, 0.06, 0.08), _dunkel, false, 0.0, false)
		bau.block(_ort(b / 2.0, 2.86, z), Vector3(b - 0.24, 0.2, 0.2), gelb, false)
		for i in 5:
			bau.block(_ort(0.9 + i * (b - 1.8) / 4.0, 2.73, z), Vector3(0.08, 0.08, 0.08), _dunkel, false, 0.0, false)
	_schild("DEKONTAMINATION", _wand("w", _r.size.y / 2.0, 2.2) + Vector3(0.03, 0, 0), Vector3(1, 0, 0), 0.0034, Color(0.95, 0.85, 0.3, 0.85), "email")
	licht.neonroehre(_ort(b / 2.0, 3.0, _r.size.y / 2.0), true, false, false, true, Color(0.8, 0.92, 1.0), 1.8, 7.0)


# --- Anzugraum: 16,8 × 11,2 m, 6,5 m hoch. Einziger Zugang ist die Dekon-Schleuse im Süden --------------------------

## Anzugstation an der Nordwand, davor das markierte Feld, darüber der Lichtring, links und rechts Ladesäulen.
func _station() -> void:
	var mx := _r.size.x / 2.0
	bunker.anzugstation_aufstellen(_wand("n", mx), Vector3(0, 0, 1))
	bunker.anker["anzugstation"] = _ort(mx, 0, 1.6)
	var feld := _ort(mx, 0.012, 2.1)
	bau.block(feld, Vector3(5.4, 0.02, 3.8), Stoffe.metall(Color(0.12, 0.13, 0.14), 0.5, 0.65), false, 0.0, false)
	for x in [-2.7, 2.7]:
		bau.block(feld + Vector3(x, 0.006, 0), Vector3(0.16, 0.022, 3.8), Stoffe.warnstreifen(), false, 0.0, false)
	bau.block(feld + Vector3(0, 0.006, 1.9), Vector3(5.56, 0.022, 0.16), Stoffe.warnstreifen(), false, 0.0, false)
	for s in [-1.0, 1.0]:
		var fuss := _ort(mx + s * 2.4, 0, 0.34)
		bau.block(fuss + Vector3(0, 2.1, 0), Vector3(0.62, 4.2, 0.62), _rahmen, true)
		bau.block(fuss + Vector3(0, 2.0, 0.315), Vector3(0.1, 3.2, 0.02), _blau, false, 0.0, false)
		bau.block(fuss + Vector3(0, 0.5, 0.32), Vector3(0.42, 0.5, 0.03), Stoffe.warnstreifen(), false, 0.0, false)
		bau.block(fuss + Vector3(0, 4.25, 0), Vector3(0.74, 0.1, 0.74), _dunkel, false, 0.0, false)
		_rohr(fuss + Vector3(0, 4.3, 0.1), _ort(mx + s * 1.9, 4.5, 2.2), 0.05, Stoffe.farbe(Color(0.08, 0.08, 0.09), 0.9))
	# Lichtring: Rahmen an vier Stangen, darunter Leuchtfelder, in der Mitte die Lampe
	var ring := _ort(mx, 4.5, 2.2)
	var hell := Stoffe.leucht(Color(0.85, 0.92, 1.0), 2.2)
	for s in [-1.9, 1.9]:
		bau.block(ring + Vector3(0, 0, s), Vector3(3.96, 0.16, 0.16), _dunkel, false, 0.0, false)
		bau.block(ring + Vector3(s, 0, 0), Vector3(0.16, 0.16, 3.96), _dunkel, false, 0.0, false)
		bau.block(ring + Vector3(0, -0.09, s), Vector3(3.2, 0.03, 0.1), hell, false, 0.0, false)
		bau.block(ring + Vector3(s, -0.09, 0), Vector3(0.1, 0.03, 3.2), hell, false, 0.0, false)
	for x in [-1.9, 1.9]:
		for z in [-1.9, 1.9]:
			_rohr(ring + Vector3(x, 0, z), ring + Vector3(x, float(_raum.hoehe) - 4.5, z), 0.03, _dunkel)
	licht.haengelampe(ring + Vector3(0, 0.1, 0), true, false, 8.0, 62.0)
	_schild("ANZUGRAUM", _wand("n", mx, 5.3) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.013, Color(0.85, 0.82, 0.72, 0.75))
	_leuchtkasten("AUSGABE · PRÜFUNG · AUFRÜSTUNG", _wand("n", mx, 3.3), Vector3(0, 0, 1), 4.4, Color(1.0, 0.55, 0.2), 0.4)


## Sechs Glasröhren an West- und Ostwand: Anzüge im Schwebelicht. Röhre 4 ist leer, in Röhre 6 hängt der Anzug schief.
func _roehren() -> void:
	var nr := 0
	for seite in ["w", "o"]:
		var s := 1.0 if seite == "w" else -1.0
		var glut: StandardMaterial3D = Stoffe.leucht(Color(0.35, 0.95, 0.85), 1.5)
		for z in [1.7, 4.1, 6.5]:
			nr += 1
			var fuss := _ort(s * 1.15, 0, z)
			var leer := nr == 4
			var farbe: Material = Stoffe.leucht(Color(1.0, 0.15, 0.08), 2.2) if leer else glut
			_glasroehre(fuss, 0.62, 3.0)
			bau.zylinder(fuss + Vector3(0, 0.31, 0), 0.52, 0.03, farbe, Vector3.UP, false, 16)
			bau.zylinder(fuss + Vector3(0, 2.74, 0), 0.52, 0.03, farbe, Vector3.UP, false, 16)
			_fertig_schild("%02d" % nr, fuss + Vector3(s * 0.75, 0.16, 0), Vector3(s, 0, 0), 0.0024, Color(0.9, 0.85, 0.6))
			_rohr(fuss + Vector3(-s * 0.3, 2.9, 0), fuss + Vector3(-s * 1.1, 4.0, 0), 0.06, _dunkel)
			if leer:
				bau.block(fuss + Vector3(s * 0.9, 0.012, 0.5), Vector3(0.5, 0.01, 0.34), Stoffe.glas(Color(0.8, 0.9, 0.95, 0.4)), false, 25.0, false)
				continue
			_schutzanzug(fuss + Vector3(0, 0.36, 0), 90.0 * s + (22.0 if nr == 6 else 0.0), Color(0.3, 1.0, 0.45) if nr != 2 else Color(1.0, 0.7, 0.1))
		_glimmen(_ort(s * 2.3, 1.9, 4.1), Color(0.35, 0.95, 0.85), 2.6, 8.0, glut, 0.25)
		_rohr(_ort(s * 0.05, 4.0, 0.6), _ort(s * 0.05, 4.0, 7.6), 0.09, _dunkel)


## Prüfstand an der Südwand im Westen: Tisch mit Handschuhkasten, darin ein Anzugarm, Messschirm, Werkzeug.
func _pruefstand() -> void:
	var m := _ort(3.2, 0, -0.5)
	bau.block(m + Vector3(0, 0.45, 0), Vector3(3.0, 0.9, 0.9), _rahmen, true)
	bau.block(m + Vector3(0, 0.92, 0), Vector3(3.06, 0.05, 0.96), _blech, false, 0.0, false)
	bau.block(m + Vector3(-0.6, 1.3, 0), Vector3(1.2, 0.7, 0.7), Stoffe.glas(Color(0.7, 0.85, 0.9, 0.16)), false, 0.0, false)
	for x in [-1.2, 0.0]:
		bau.block(m + Vector3(x, 1.3, 0), Vector3(0.04, 0.74, 0.74), _rahmen, false, 0.0, false)
	bau.block(m + Vector3(-0.6, 1.06, 0), Vector3(0.8, 0.16, 0.18), Stoffe.farbe(ORANGE, 0.7), false, 0.0, false)
	bau.block(m + Vector3(-0.12, 1.07, 0), Vector3(0.22, 0.2, 0.2), _dunkel, false, 0.0, false)
	bau.block(m + Vector3(0.8, 1.4, 0.2), Vector3(0.9, 0.6, 0.08), _dunkel, false, 0.0, false)
	bau.block(m + Vector3(0.8, 1.4, 0.155), Vector3(0.8, 0.5, 0.01), Stoffe.leucht(Color(0.25, 0.9, 0.5), 1.2), false, 0.0, false)
	_werkzeugtafel(_wand("s", 3.2, 2.3) + Vector3(0, 0, -0.02), Vector3(0, 0, -1))
	_schild("PRÜFSTAND", _wand("s", 3.2, 3.2) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.005, Color(0.9, 0.86, 0.7, 0.85), "email")


## Sauerstoffflaschen im Gestell an der Südwand im Osten, darüber ein Brett mit Helmen.
func _sauerstoff() -> void:
	var m := _ort(-3.2, 0, -0.32)
	var weiss := Stoffe.farbe(Color(0.8, 0.8, 0.76), 0.5)
	var kappe := Stoffe.farbe(Color(0.15, 0.3, 0.6), 0.5)
	for i in 7:
		var x := -1.35 + i * 0.45
		bau.zylinder(m + Vector3(x, 0.75, 0), 0.15, 1.3, weiss, Vector3.UP, false, 12)
		bau.zylinder(m + Vector3(x, 1.47, 0), 0.07, 0.14, kappe, Vector3.UP, false, 10)
	for y in [0.5, 1.15]:
		bau.block(m + Vector3(0, y, -0.2), Vector3(3.2, 0.06, 0.04), _rahmen, false, 0.0, false)
	for x in [-1.62, 1.62]:
		bau.block(m + Vector3(x, 0.8, 0), Vector3(0.06, 1.6, 0.56), _rahmen, false, 0.0, false)
	bau.block(m + Vector3(0, 0.05, 0), Vector3(3.3, 0.1, 0.6), _dunkel, false, 0.0, false)
	bau.block(m + Vector3(0, 2.0, 0.08), Vector3(3.3, 0.05, 0.42), _blech, false, 0.0, false)
	for i in 4:
		var h := m + Vector3(-1.2 + i * 0.8, 2.2, 0.08)
		bau.block(h, Vector3(0.34, 0.34, 0.32), Stoffe.farbe(Color(0.82, 0.8, 0.74), 0.6), false, (i - 1.5) * 9.0, false)
		bau.block(h + Vector3(0, 0.02, -0.165), Vector3(0.26, 0.16, 0.01), Stoffe.metall(Color(0.05, 0.07, 0.09), 0.15, 0.9), false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, m + Vector3(0, 0.9, 0)), Vector3(3.3, 1.8, 0.6))
	_schild("O₂", m + Vector3(0, 2.9, 0.29), Vector3(0, 0, -1), 0.012, Color(0.6, 0.75, 0.95, 0.8), "druck")


## Bank mit Stiefeln und Helm; daneben einer, der es nicht mehr in den Anzug geschafft hat.
func _bank_und_gefallener() -> void:
	var m := _ort(4.4, 0, 8.0)
	bau.block(m + Vector3(0, 0.44, 0), Vector3(2.8, 0.06, 0.5), Stoffe.holz(Color(0.4, 0.3, 0.2)), false)
	for x in [-1.2, 1.2]:
		bau.block(m + Vector3(x, 0.21, 0), Vector3(0.06, 0.42, 0.46), _rahmen, false, 0.0, false)
	bau.kollision(Transform3D(Basis.IDENTITY, m + Vector3(0, 0.24, 0)), Vector3(2.8, 0.48, 0.5))
	for i in 3:
		for s in [-0.12, 0.12]:
			bau.block(m + Vector3(-1.0 + i * 0.5 + s, 0.6, 0.02), Vector3(0.16, 0.26, 0.3), _dunkel, false, i * 7.0, false)
	bau.block(m + Vector3(0.95, 0.64, 0), Vector3(0.34, 0.34, 0.32), Stoffe.farbe(Color(0.82, 0.8, 0.74), 0.6), false, 25.0, false)
	var g := _ort(-4.2, 0, 8.4)
	var anzug := Stoffe.farbe(ORANGE, 0.7)
	bau.block(g + Vector3(0, 0.14, 0), Vector3(0.55, 0.26, 0.75), anzug, false, 35.0, false)
	bau.block(g + Vector3(-0.5, 0.11, 0.55), Vector3(0.22, 0.2, 0.8), anzug, false, 60.0, false)
	bau.block(g + Vector3(-0.1, 0.11, 0.75), Vector3(0.22, 0.2, 0.8), anzug, false, 20.0, false)
	bau.block(g + Vector3(0.5, 0.1, -0.35), Vector3(0.18, 0.18, 0.7), anzug, false, 80.0, false)
	bau.block(g + Vector3(0.9, 0.17, -0.9), Vector3(0.34, 0.34, 0.32), Stoffe.farbe(Color(0.82, 0.8, 0.74), 0.6), false, 130.0, false)
	bau.modell(PROPS + "blood_3.gltf", g + Vector3(0.2, 0.0, -0.1), 70.0, 1.1, false)


## Unter der Decke hängt ein Anzug am Wartungskran: Man läuft darunter durch.
func _anzug_am_kran() -> void:
	var h: float = _raum.hoehe
	var mx := _r.size.x / 2.0
	bau.block(_ort(mx, h - 0.5, 6.6), Vector3(_r.size.x, 0.22, 0.18), _stahl, false)
	var haken := _ort(mx + 0.6, h - 0.75, 6.6)
	bau.block(haken, Vector3(0.5, 0.3, 0.5), Stoffe.farbe(Color(0.72, 0.56, 0.1), 0.6), false, 0.0, false)
	_rohr(haken, haken + Vector3(0, -0.6, 0), 0.02, _dunkel)
	_schutzanzug(haken + Vector3(0, -2.85, 0), 168.0, Color(1.0, 0.15, 0.08))


func _licht_anzugraum() -> void:
	var h: float = _raum.hoehe
	licht.neonroehre(_ort(4.6, h - 0.3, 8.4), false, false, true, true, Color(0.82, 0.92, 1.0), 4.5, 15.0)
	licht.neonroehre(_ort(-4.6, h - 0.3, 8.4), false, false, false, true, Color(0.82, 0.92, 1.0), 4.5, 15.0)
	licht.notlampe(_wand("s", 6.0, 3.2) + Vector3(0, 0, -0.07), Vector3(0, 0, -1))
	_schild("ANZUG ZU? VISIER ZU? DANN ERST DIE TÜR.", _wand("s", _r.size.x / 2.0, 3.4) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.0036, Color(0.9, 0.86, 0.7, 0.75), "email")
