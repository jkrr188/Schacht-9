class_name Waffenkammer
extends Zechenbau
## Die Waffenkammer (Bereich WAFFENKAMMER): früher der Tresor der Zeche, in dem das Lohngeld lag, dann das Arsenal des
## Bunkers. Die runde Tresortür steht offen an ihrem Bock, sobald der Werkschutz drei Sicherungen bekommen hat. Innen
## die Waffenwand unter Bernsteinlicht, Gestelle, die Munitionskiste, der Koffer mit den Resonanzkernen, das Sturmgewehr
## an der Wand. In einem Gitter liegen noch die Lohntüten der dritten Sohle.
## 16,8 × 16,8 m, 4,4 m hoch. Tür: Westen (Werkschutz).

const TRESOR_Z := -37.0      ## Scharnierbock der Tresortür an der Westwand (südlich der Tür)


func alles() -> void:
	_in("waffenkammer")
	_tresortuer()
	_waffenwand()
	_ausgabe()
	_lohngeld()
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
	for z: float in [-45.4, -42.4]:
		_gestell(Vector3(_r.end.x - 0.17, _y, z), -90.0)
	_gestell(Vector3(58.2, _y, _r.end.y - 0.17), 180.0)


## Ausgabe: Sturmgewehr an der Ostwand, Munitionskiste an der Südwand, Koffer mit Resonanzkernen an der Nordwand,
## Tisch in der Mitte mit einer Stahlkiste.
func _ausgabe() -> void:
	bunker.wandkauf("sturmgewehr", _wand("o", 12.8), Vector3(-1, 0, 0))
	_munitionskiste(_wand("s", 5.6), Vector3(0, 0, -1))
	_granatkiste(_wand("n", 14.6), Vector3(0, 0, 1), "kern")
	var tisch := Vector3(53.2, _y, -39.4)
	bau.block(tisch + Vector3(0, 0.45, 0), Vector3(3.4, 0.9, 1.6), Stoffe.metall(Color(0.22, 0.24, 0.22), 0.6, 0.6))
	_req("kiste_stahl", tisch + Vector3(-0.6, 0.9, -0.2), 5.0, {}, false)
	_req("munitionsdose", tisch + Vector3(0.9, 0.9, 0.3), -12.0, {}, false)
	_strahler(tisch + Vector3(0, _raum.hoehe - 0.3, 0), tisch + Vector3(0, 0.9, 0), 7.0, 40.0, Color(1.0, 0.9, 0.75))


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


func _licht() -> void:
	var h: float = _raum.hoehe
	for p: Vector2 in [Vector2(49.0, -43.0), Vector2(57.4, -43.0), Vector2(49.0, -35.0), Vector2(57.4, -35.0)]:
		licht.neonroehre(Vector3(p.x, _y + h - 0.3, p.y), true, p == Vector2(49.0, -43.0), false, true, Color(1.0, 0.9, 0.75), 3.4, 12.0)
	licht.notlampe(_wand("o", 3.0, 2.8) + Vector3(-0.07, 0, 0), Vector3(-1, 0, 0))
	_kabelbahn(_ort(0, h - 0.35, 0.5), _ort(-0.001, h - 0.35, 0.5))
