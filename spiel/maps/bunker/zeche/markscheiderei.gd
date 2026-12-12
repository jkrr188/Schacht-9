class_name Markscheiderei
extends Zechenbau
## Markscheiderei und Archiv (Bereich ARCHIV): Hier wurde die Grube vermessen und gezeichnet. Putz über Täfelung,
## Linoleum, grüne Bankierslampen. Im Nordwesten die Rollregale mit dem Risswerk, in der Mitte Planschränke, Leuchttisch
## und Theodolit, an der Ostwand der Grubenriss der dritten Sohle. Im Glasbüro des Markscheiders im Südosten hat jemand
## in Eile Akten vernichtet; der Aktenvernichter ist voll, der Rest liegt daneben.
## 19,6 × 22,4 m, 4,6 m hoch. Türen: Norden (Gang zur Lohnhalle), Osten (Hängebank), Süden (Wetterwarte).

const LAMPE := Color(0.4, 1.0, 0.55)


func alles() -> void:
	_in("archiv")
	_rollregale()
	_zeichensaal()
	_riss()
	_buero()
	_licht_und_schrift()


## Rollregale im Nordwesten: zwei Blöcke zu je drei Reihen, dazwischen ein Gang (die Kurbeln zeigen nach außen).
func _rollregale() -> void:
	var lagen_ost := []
	var lagen_west := []
	for z: float in [-4.6, -3.65, -2.7, -0.4, 0.55, 1.5]:
		lagen_west.append(_lage(Vector3(-33.3, _y, z), 180.0))
		lagen_ost.append(_lage(Vector3(-29.7, _y, z), 0.0))
	_viele_req("rollregal", lagen_west, {}, true)
	_viele_req("rollregal", lagen_ost, {}, true)
	for z: float in [-3.65, 0.55]:
		_klotz(Vector3(-31.5, _y, z), Vector3(7.2, 2.3, 2.85))
	for i in 3:
		var z: float = [-4.6, -3.65, -2.7][i]
		_schild(["RISSWERK 1955", "RISSWERK 1958", "RISSWERK 1961"][i], Vector3(-27.86, _y + 1.95, z), Vector3(1, 0, 0), 0.0012, DUNKEL, "druck")
	for i in 3:
		var z: float = [-0.4, 0.55, 1.5][i]
		_schild(["GRUBENBILDER", "SPRENGPLÄNE", "VERSCHLUSS"][i], Vector3(-27.86, _y + 1.95, z), Vector3(1, 0, 0), 0.0012, DUNKEL if i < 2 else ROT, "druck")
	_schreck("kiste", Vector3(-30.2, _y, -1.55), 8.0)


## Zeichensaal in der Mitte: Leuchttisch mit halbem Riss, Planschränke, Theodolit, Aktenschränke an der Westwand.
func _zeichensaal() -> void:
	var tisch := Vector3(-24.2, _y, 3.4)
	_req("leuchttisch", tisch, 0.0, {"leucht-tisch": Stoffe.leucht(Color(0.95, 0.95, 0.88), 1.4)}, true, Vector3.ONE, AABB(Vector3(-1.05, 0, -0.65), Vector3(2.1, 1.1, 1.3)))
	_glimmen(tisch + Vector3(0, 1.6, 0), Color(0.92, 0.95, 1.0), 1.0, 5.0)
	_req("stuhl", tisch + Vector3(0.3, 0, 1.0), 170.0, {}, false)
	for x: float in [-30.0, -28.4]:
		_req("planschrank", Vector3(x, _y, 6.0), 0.0, {}, true, Vector3.ONE, AABB(Vector3(-0.76, 0, -0.51), Vector3(1.52, 1.0, 1.02)))
	_wichtel(Vector3(-28.0, _y + 0.97, 5.85), 200.0)
	_req("theodolit", Vector3(-26.4, _y, 7.0), 30.0, {}, true, Vector3.ONE, AABB(Vector3(-0.5, 0, -0.5), Vector3(1.0, 1.55, 1.0)))
	for z: float in [11.5, 12.25, 13.0, 13.75]:
		_req("aktenschrank", _wand("w", z - _r.position.y) + Vector3(0.33, 0, 0), 90.0)
	_ding("glas", -24.9, 1.0, 3.0)


## Grubenriss der dritten Sohle an der Ostwand: der Lageplan der Kristallgrube auf Papier, jemand hat „vernichten“ quer
## darüber geschrieben.
func _riss() -> void:
	var wand := _wand("o", 5.6, 2.2)
	var tex := ImageTexture.create_from_image(Leitsystem.karte_malen(0))
	var papier := StandardMaterial3D.new()
	papier.albedo_texture = tex
	papier.albedo_color = Color(0.95, 0.92, 0.8)
	papier.roughness = 0.9
	bau.block(wand + Vector3(-0.03, 0, 0), Vector3(0.04, 2.1, 3.2), _eiche, false, 0.0, false)
	var bild := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(3.0, 1.9)
	bild.mesh = q
	bild.material_override = papier
	bild.position = wand + Vector3(-0.055, 0, 0)
	bild.rotation.y = -PI / 2.0
	bild.layers = bau.ebene
	bild.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bau.wurzel.add_child(bild)
	_schild("GRUBENRISS · 3. SOHLE", wand + Vector3(-0.07, 1.25, 0), Vector3(-1, 0, 0), 0.0026, DUNKEL, "druck")
	_schild("VERNICHTEN", wand + Vector3(-0.07, -0.1, 0.3), Vector3(-1, 0, 0), 0.006, ROT, "hand").rotation.z = deg_to_rad(12.0)
	_strahler(wand + Vector3(-1.4, 2.1, 0), wand, 3.0, 30.0, Color(1.0, 0.9, 0.75))


## Glasbüro des Markscheiders im Südosten: Schreibtisch, Bankierslampe, voller Aktenvernichter, die Aktennotiz.
func _buero() -> void:
	var x0 := -21.6
	var z0 := 11.4
	_glaswand(Vector3(x0, _y, _r.end.y), Vector3(x0, _y, z0))
	_glaswand(Vector3(x0, _y, z0), Vector3(_r.end.x, _y, z0), [1])
	var tisch := Vector3(_r.end.x - 0.5, _y, 14.4)
	_req("schreibtisch", tisch, -90.0)
	_req("stuhl", tisch + Vector3(-0.95, 0, 0.1), 80.0, {}, false)
	_req("leselampe", tisch + Vector3(0.05, 0.76, 0.45), -90.0, {}, false)
	_glimmen(tisch + Vector3(-0.3, 1.1, 0.45), LAMPE, 1.3, 4.5)
	_req("aktenvernichter", Vector3(x0 + 0.8, _y, _r.end.y - 0.6), 160.0, {}, true, Vector3.ONE, AABB(Vector3(-0.3, 0, -0.25), Vector3(0.6, 1.0, 0.5)))
	_req("aktenschrank", Vector3(x0 + 2.2, _y, _r.end.y - 0.35), 180.0)
	_notiz("akte", _wand("o", 18.0, 1.5), Vector3(-1, 0, 0))
	_schild("MARKSCHEIDER", Vector3(x0 - 0.07, _y + 2.62, 14.1), Vector3(-1, 0, 0), 0.0032, MESSING, "messing")


func _licht_und_schrift() -> void:
	var h: float = _raum.hoehe
	for p: Array in [[-31.5, -1.5, false, true], [-26.0, 4.5, true, false], [-30.0, 11.0, false, false], [-19.5, 1.0, false, false]]:
		_hallenlampe(Vector3(p[0], _y + h - 1.0, p[1]), p[2], p[3], 7.0, 66.0)
	licht.notlampe(_wand("w", 3.0, 2.6) + Vector3(0.07, 0, 0), Vector3(1, 0, 0))
	licht.notlampe(_wand("s", 3.0, 2.6) + Vector3(0, 0, -0.07), Vector3(0, 0, -1), true)
	_schild("MARKSCHEIDEREI", _wand("s", 6.0, 3.5) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.0052, DUNKEL)
	_schild("ARCHIV", _wand("s", 6.0, 2.85) + Vector3(0, 0, -0.03), Vector3(0, 0, -1), 0.0045, DUNKEL, "schablone")
	_schild("RISSE NUR GEGEN UNTERSCHRIFT", _wand("n", 11.0, 2.6) + Vector3(0, 0, 0.03), Vector3(0, 0, 1), 0.0026, DUNKEL, "email")
	_rohr(_ort(0, h - 0.4, 0.5), _ort(-0.001, h - 0.4, 0.5), 0.08)
	_kabelbahn(_ort(-0.6, h - 0.3, 0), _ort(-0.6, h - 0.3, -0.001))
