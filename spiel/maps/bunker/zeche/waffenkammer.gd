class_name Waffenkammer
extends Zechenbau
## Die Waffenkammer (Bereich WAFFENKAMMER): früher der Tresor der Zeche, in dem das Lohngeld lag, dann das Arsenal des
## Bunkers. Die runde Tresortür steht offen an ihrem Bock, sobald der Werkschutz drei Sicherungen bekommen hat. Innen
## die Waffenwand unter Bernsteinlicht, Gestelle, die Munitionskiste, der Koffer mit den Resonanzkernen, das Sturmgewehr
## an der Wand. In einem Gitter liegen noch die Lohntüten der dritten Sohle.
## Die Nordhälfte ist die Schießbahn des Werkschutzes (Werk: Schiessbahn): Schützenstand mit drei Ständen quer im Raum,
## dahinter neun Klappscheiben, zwei Hochblenden, die Anzeigetafel und der Kugelfang an der Ostwand.
## 16,8 × 16,8 m, 4,4 m hoch. Tür: Westen (Werkschutz).

const TRESOR_Z := -37.0      ## Scharnierbock der Tresortür an der Westwand (südlich der Tür)
const STAND_X := 50.0        ## Kante des Schützenstands (dort steht der Schütze, die Bahn liegt nach Osten)
const BAHNEN := [-45.9, -43.6, -41.3]   ## z der drei Bahnen (südlich davon frei: Einstieg an der Ostwand)
const ZIELE_X := [54.6, 57.0, 59.4]     ## Entfernungen der Klappscheiben …
const ZIELE_Z := [-0.6, 0.6, 0.0]       ## … und ihr Versatz quer zur Bahn
const BLENDEN_X := [52.6, 56.3]         ## Hochblenden unter der Decke

var _blendlicht: StandardMaterial3D      ## Lichtleisten der Blenden (hängen mit dem Spot der mittleren Bahn am Netz)


func alles() -> void:
	_in("waffenkammer")
	_tresortuer()
	_waffenwand()
	_ausgabe()
	_lohngeld()
	_schiessbahn()
	_licht()


## Runde Tresortür, offen: Bock an der Wand südlich der Tür, das Blatt steht quer in den Raum.
func _tresortuer() -> void:
	var w := _r.position.x
	var bock := Vector3(w, _y, TRESOR_Z)
	_req("tresortuer", bock, 90.0, {}, true, Vector3.ONE, AABB(Vector3(-0.2, 0, 0), Vector3(0.4, 2.7, 0.5)))
	bau.kollision(Transform3D(Basis.IDENTITY, Vector3(w + 1.6, _y + 1.35, TRESOR_Z - 0.45)), Vector3(2.3, 2.4, 0.5))
	_schild("TRESOR · LOHNKASSE", Vector3(w + 0.03, _y + 3.95, -40.0), Vector3(1, 0, 0), 0.0034, MESSING, "messing")
	_strahler(Vector3(w + 3.0, _y + 4.1, TRESOR_Z + 1.2), Vector3(w + 1.6, _y + 1.3, TRESOR_Z - 0.4), 3.0, 30.0, Color(1.0, 0.86, 0.66))


## Waffenwand an der Nordwand: sechs Waffen unter einem Bernsteinband, daneben Gestelle hinter Gittern.
func _waffenwand() -> void:
	var kennungen := ["sturmgewehr", "pumpgun", "maschinenpistole", "doppelflinte", "revolver", "schnellfeuerpistole"]
	var mitte := _wand("n", 8.4, 1.7)
	bau.block(mitte + Vector3(0, 0, 0.04), Vector3(7.4, 2.4, 0.06), Stoffe.metall(Color(0.16, 0.17, 0.16), 0.6, 0.6), false, 0.0, false)
	for i in kennungen.size():
		_schauwaffe(kennungen[i], _wand("n", 5.5 + (i % 3) * 2.9, 2.3 - floorf(i / 3.0)) + Vector3(0, 0, 0.14), 0.0)
	_leuchtband(_wand("n", 4.8, 3.0) + Vector3(0, 0, 0.1), _wand("n", 12.0, 3.0) + Vector3(0, 0, 0.1), Stoffe.leucht(Color(1.0, 0.7, 0.3), 2.0))
	_glimmen(mitte + Vector3(0, 0.5, 1.4), Color(1.0, 0.72, 0.4), 3.4, 9.0)
	_schild("WAFFENKAMMER", _wand("n", 8.4, 3.85) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0055, Color(0.85, 0.82, 0.72, 0.8), "schablone")
	_schild("AUSGABE NUR AN BEFUGTE", _wand("n", 8.4, 3.36) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0026, Color(0.9, 0.86, 0.7, 0.7), "email")
	for x: float in [55.4, 58.2]:
		_gestell(Vector3(x, _y, _r.end.y - 0.17), 180.0)


## Ausgabe: Sturmgewehr an der Ostwand, Munitionskiste und Koffer mit Resonanzkernen an der Südwand (die Nordhälfte
## ist Schießbahn).
func _ausgabe() -> void:
	bunker.wandkauf("sturmgewehr", _wand("o", 12.8), Vector3(-1, 0, 0))
	_munitionskiste(_wand("s", 5.6), Vector3(0, 0, -1))
	_granatkiste(_wand("s", 7.9), Vector3(0, 0, -1), "kern")
	_strahler(Vector3(52.0, _y + _raum.hoehe - 0.3, -33.0), Vector3(51.8, _y + 0.9, -31.2), 6.0, 44.0, Color(1.0, 0.9, 0.75))


## Schießbahn: Schützenstand quer im Raum (Blick nach Osten), neun Klappscheiben, zwei Hochblenden mit Lichtleisten,
## Anzeigetafel an der ersten Blende, Kugelfang an der Ostwand, Ampel auf einer Trennwand, Bestentafel an der Nordwand.
## Die Logik ist die Schiessbahn (werk/schiessbahn.gd, Anker „schiessbahn“).
func _schiessbahn() -> void:
	var mitte: float = BAHNEN[1]
	var zur_bahn := Basis(Vector3.UP, deg_to_rad(90.0))    # +z des Modells zeigt nach Osten (zur Bahn)
	var zum_schuetzen := Basis(Vector3.UP, deg_to_rad(-90.0))
	var stand := Vector3(STAND_X, _y, mitte)
	_req("schuetzenstand", stand, 90.0, {}, true, Vector3.ONE, AABB(Vector3(-3.45, 0, 0), Vector3(6.9, 0.95, 0.56)))
	for k: float in [-3.45, -1.15, 1.15, 3.45]:
		bau.kollision(Transform3D(zur_bahn, stand + zur_bahn * Vector3(k, 0.95, 0.08)), Vector3(0.12, 1.9, 1.45))
	_req("kugelfang", Vector3(_r.end.x, _y, mitte), -90.0, {}, true, Vector3.ONE, AABB(Vector3(-3.45, 0, 0), Vector3(6.9, 3.4, 1.22)))
	for i in 3:
		_schild(str(i + 1), Vector3(_r.end.x - 0.93, _y + 3.15, BAHNEN[i]), Vector3(-1, 0, 0), 0.0036, Color(0.95, 0.75, 0.2, 0.9), "schablone")
	_blendlicht = Stoffe.leucht(Color(1.0, 0.86, 0.66), 2.0)
	for x: float in BLENDEN_X:
		_req("blende", Vector3(x, _y + _raum.hoehe, mitte), -90.0, {"leucht-blende": _blendlicht}, false)
	var ziele: Array[Transform3D] = []
	for i in 3:
		for j in 3:
			ziele.append(Transform3D(zum_schuetzen, Vector3(ZIELE_X[j], _y, BAHNEN[i] + ZIELE_Z[j])))
	var tafel := Transform3D(zum_schuetzen, Vector3(BLENDEN_X[0] - 0.2, _y + _raum.hoehe - 0.8, mitte))
	var pult := Transform3D(zum_schuetzen, stand + Vector3(0.3, 0.95, 0.75))
	var ampel := Transform3D(zum_schuetzen, stand + zur_bahn * Vector3(-1.15, 1.95, 0.08))
	var liste := Transform3D(Basis.IDENTITY, _wand("n", 1.7, 1.25))
	Schiessbahn.new().aufbauen(bunker, bau, ziele, pult, tafel, ampel, liste, Bunker.ebene_von(BunkerPlan.WAFFENKAMMER))
	# Linien auf dem Boden: Schützenlinie und die Grenzen der Bahnen
	var gelb := Stoffe.farbe(Color(0.75, 0.55, 0.12), 0.7)
	for z: float in [mitte - 3.45, mitte - 1.15, mitte + 1.15, mitte + 3.45]:
		bau.block(Vector3((STAND_X + 0.6 + _r.end.x - 1.25) / 2.0, _y + 0.004, z), Vector3(_r.end.x - 1.25 - STAND_X - 0.6, 0.008, 0.06), gelb, false, 0.0, false)
	_schild("SCHIESSBAHN · NUR MIT GEHÖRSCHUTZ", _wand("n", 1.7, 2.75) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0024, Color(0.9, 0.86, 0.7, 0.8), "email")


## Hinter einem Gitter in der Südwestecke: Regal mit den Lohntüten der dritten Sohle, nie ausgezahlt.
func _lohngeld() -> void:
	var w := _r.position.x
	var s := _r.end.y
	bau.block(Vector3(w + 1.6, _y + 1.4, s - 2.2), Vector3(3.2, 2.8, 0.05), Stoffe.gitter(), true, 0.0, false)
	bau.block(Vector3(w + 3.2, _y + 1.4, s - 1.1), Vector3(0.05, 2.8, 2.2), Stoffe.gitter(), true, 0.0, false)
	var braun := Stoffe.farbe(Color(0.62, 0.5, 0.32), 0.9)
	for boden in 3:
		var y := 0.4 + boden * 0.6
		bau.block(Vector3(w + 1.5, _y + y, s - 0.3), Vector3(2.8, 0.03, 0.5), _eiche, false, 0.0, false)
		var tueten := []
		for i in 14:
			tueten.append(_lage(Vector3(w + 0.35 + i * 0.2, _y + y + 0.13, s - 0.3), _zufall.randf_range(-8.0, 8.0)))
		var tuete := BoxMesh.new()
		tuete.size = Vector3(0.14, 0.22, 0.3)
		tuete.material = braun
		_viele(tuete, tueten)
	_schild("LOHN 3. SOHLE · EINBEHALTEN", Vector3(w + 1.6, _y + 2.35, s - 2.23), Vector3(0, 0, -1), 0.0024, ROT, "hand")


## Waffengestell an der Wand: Rahmen mit Halterungen, auf einigen Plätzen liegt eine Waffe (nur Deko).
func _gestell(ort: Vector3, drehung: float) -> void:
	_req("gestell", ort, drehung, {}, true, Vector3.ONE, AABB(Vector3(-1.4, 0, -0.15), Vector3(2.8, 2.4, 0.3)))
	var b := Basis(Vector3.UP, deg_to_rad(drehung))
	var waffen := ["res://assets/waffen/sturmgewehr.glb", "res://assets/waffen/pumpgun.glb", "res://assets/waffen/maschinenpistole.glb"]
	for i in 3:
		if _zufall.randf() < 0.45:
			continue
		var w := bau.modell(waffen[_zufall.randi() % waffen.size()], ort + b * Vector3(-0.9 + i * 0.9, 1.25, 0.22), drehung + 90.0, 0.55, false, -1.0)
		if w:
			w.rotation_degrees.z = 75.0


## Licht: Neon nur noch im Eingang und vor der Ausgabe; die Bahn bekommt drei Spots vom Stand aus (der mittlere mit
## Schatten, die einzige Schattenlampe des Raums) und Lichtleisten unter den Blenden, die mit am Netz hängen.
func _licht() -> void:
	var h: float = _raum.hoehe
	for p: Vector2 in [Vector2(47.0, -43.0), Vector2(47.0, -35.0), Vector2(56.5, -34.0)]:
		licht.neonroehre(Vector3(p.x, _y + h - 0.3, p.y), true, false, p.y < -40.0, true, Color(1.0, 0.9, 0.75), 2.8, 11.0)
	for i in 3:
		var z: float = BAHNEN[i]
		_strahler(Vector3(STAND_X + 1.0, _y + h - 0.25, z), Vector3(57.4, _y + 0.9, z), 7.5, 24.0, Color(1.0, 0.9, 0.74), true, i == 1,
			_blendlicht if i == 1 else null)
	_strahler(Vector3(BLENDEN_X[1] + 0.3, _y + h - 0.85, BAHNEN[1]), Vector3(_r.end.x - 0.6, _y + 1.2, BAHNEN[1]), 7.5, 75.0,
		Color(1.0, 0.82, 0.6), true, false)
	# warmes Licht über dem Schützenstand: die Stände, das Pult, die Ablage
	for z: float in [BAHNEN[0] + 1.15, BAHNEN[1] + 1.15]:
		_hallenlampe(Vector3(STAND_X - 0.2, _y + 3.0, z), false, false, 4.5, 75.0)
	_leuchtband(Vector3(STAND_X + 0.55, _y + 0.86, BAHNEN[0] - 1.1), Vector3(STAND_X + 0.55, _y + 0.86, BAHNEN[2] + 1.1),
		Stoffe.leucht(Color(1.0, 0.7, 0.35), 1.4), 0.025)
	# Bilderleuchte der Bestentafel
	_strahler(_wand("n", 1.7, 2.6) + Vector3(0, 0, 0.45), _wand("n", 1.7, 1.75), 2.5, 50.0, Color(1.0, 0.86, 0.62))
	licht.notlampe(_wand("o", 14.5, 2.8) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0))
	_kabelbahn(_ort(0, h - 0.35, 0.5), _ort(-0.001, h - 0.35, 0.5))
