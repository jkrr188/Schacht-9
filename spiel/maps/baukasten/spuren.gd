class_name Spuren
extends RefCounted
## Spuren an Wänden, Decken und Böden der Räume: Risse, Schimmel, Wasserränder, Ruß und das, was die letzte Schicht
## hinterlassen hat (Blut). Abziehbilder (Decal) mit Bildern aus blender/werkstoffe.py, nur Bild. Jeder Raum würfelt aus
## seinem Namen und sieht darum in jeder Partie gleich aus. Bunker._ready ruft streuen() nach der Einrichtung auf.

const BLUT := ["spur_spritzer", "spur_hand", "spur_lache", "spur_schleif"]
const WEITE := 24.0        ## dahinter werden die Bilder weggelassen (blenden vorher aus)

## Wie viele Spuren je Art ein Raum bekommt: [Risse, Schimmel, Wasser, Ruß, Blut]
const GRUBE := [3, 1, 1, 1, 3]
const ZECHE := [2, 2, 2, 1, 3]
const GEPFLEGT := [0, 1, 1, 0, 2]      # Chefetage, Kino, Spielsaal: Hier blutete man auf Tapete
const STAHL := [0, 0, 2, 1, 2]         # Blechwände reißen und schimmeln nicht
const GANG := [1, 1, 0, 0, 1]
const FELS := [0, 0, 0, 1, 3]
const BESONDERS := {"grubenwehr": STAHL, "waffenkammer": STAHL, "ruestkammer": STAHL, "anzugraum": STAHL, "lichtspiele": GEPFLEGT,
	"spielsaal": GEPFLEGT, "tresorgang": [0, 0, 0, 0, 0], "markt": [2, 1, 1, 2, 3], "kneipe": [2, 2, 2, 2, 5]}


static func mengen(raum: Dictionary) -> Array:
	if raum.get("kaverne", false) or raum.get("rampe", false):
		return [0, 0, 0, 0, 0]
	if BESONDERS.has(raum.name):
		return BESONDERS[raum.name]
	if raum.get("gang", false):
		return GANG
	if raum.boden == "kopfstein" or raum.get("fels", false):
		return FELS
	if raum.etage >= BunkerPlan.CHEFETAGE:
		return GEPFLEGT
	return ZECHE if raum.etage == 1 else GRUBE


## Alle Räume bis auf die Bauplätze der Kolonie (deren Räume bestreut der Umbau einzeln). ebene_von: Render-Ebene eines
## Bereichs. Gibt die neuen Knoten zurück (sie schlafen mit ihrem Raum).
static func streuen(welt: Node3D, ebene_von: Callable) -> Array[Node]:
	var neu: Array[Node] = []
	for i in BunkerPlan.RAEUME.size():
		if not BunkerPlan.RAEUME[i].has("variante"):
			neu.append_array(im_raum(welt, i, ebene_von.call(BunkerPlan.RAEUME[i].bereich)))
	return neu


## Die Spuren von Raum i des Plans.
static func im_raum(welt: Node3D, i: int, ebene: int) -> Array[Node]:
	var neu: Array[Node] = []
	var raum: Dictionary = BunkerPlan.RAEUME[i]
	var z := RandomNumberGenerator.new()
	z.seed = hash(String(raum.name) + String(raum.get("variante", "")))
	var n := mengen(raum)
	var h: float = raum.hoehe
	for k in int(n[0]):
		_dazu(welt, neu, _an_wand(i, z, "spur_riss", z.randf_range(1.4, 2.4), z.randf_range(minf(1.6, h - 1.2), h - 0.9)), ebene)
	for k in int(n[1]):   # Schimmel sitzt unter der Decke und in den Ecken
		_dazu(welt, neu, _an_wand(i, z, "spur_schimmel", z.randf_range(1.2, 2.2), h - z.randf_range(0.5, 1.0), 0.12), ebene)
	for k in int(n[2]):
		_dazu(welt, neu, _an_wand(i, z, "spur_wasser", z.randf_range(1.2, 2.4), h - z.randf_range(0.4, 1.1)) if k % 2 == 0
			else _liegend(raum, z, "spur_wasser", z.randf_range(1.5, 3.0), true), ebene)
	for k in int(n[3]):
		_dazu(welt, neu, _an_wand(i, z, "spur_russ", z.randf_range(1.2, 2.0), z.randf_range(1.6, 2.6)), ebene)
	for k in int(n[4]):
		match k % 4:
			0:
				_dazu(welt, neu, _an_wand(i, z, "spur_spritzer", z.randf_range(1.1, 1.8), z.randf_range(1.0, 1.5)), ebene)
			1:
				_dazu(welt, neu, _liegend(raum, z, "spur_schleif", z.randf_range(1.6, 2.6)), ebene)
			2:
				_dazu(welt, neu, _an_wand(i, z, "spur_hand", z.randf_range(0.42, 0.5), z.randf_range(0.8, 1.45)), ebene)
			3:
				_dazu(welt, neu, _liegend(raum, z, "spur_lache", z.randf_range(1.0, 1.8)), ebene)
	return neu


static func _dazu(welt: Node3D, liste: Array[Node], d: Decal, ebene: int) -> void:
	if d == null:
		return
	d.cull_mask = ebene
	welt.add_child(d)
	liste.append(d)


## Ein Abziehbild auf einer Wand von Raum i in der Höhe hoch, neben Durchgängen. ecke: Anteil der Wandlänge ab der Ecke.
static func _an_wand(i: int, z: RandomNumberGenerator, bild: String, masz: float, hoch: float, ecke := 0.5) -> Decal:
	var raum: Dictionary = BunkerPlan.RAEUME[i]
	var seiten: Array = BunkerPlan.seiten(raum.rechteck)
	for versuch in 8:
		var seite: Dictionary = seiten[z.randi() % seiten.size()]
		var lang: float = seite.bis - seite.von
		if lang < masz + 0.3:
			continue
		var t := z.randf_range(masz * 0.5, maxf(lang * ecke, masz * 0.6))
		if z.randf() < 0.5:
			t = lang - t
		t += float(seite.von)
		var frei := true
		for d in BunkerPlan.durchgaenge(i, seite):
			frei = frei and (t + masz * 0.5 < d.von or t - masz * 0.5 > d.bis or hoch - masz * 0.5 > d.hoehe)
		if not frei:
			continue
		var innen: Vector3 = -(seite.normale as Vector3)
		var fleck := _decal(bild, Vector3(masz, 0.5, masz))
		fleck.transform = Transform3D(Basis(innen.cross(Vector3.DOWN), innen, Vector3.DOWN), BunkerPlan.punkt(seite, t, float(raum.y) + hoch))
		return fleck
	return null


## Ein Abziehbild auf dem Boden (oder an der Decke) von raum.
static func _liegend(raum: Dictionary, z: RandomNumberGenerator, bild: String, masz: float, decke := false) -> Decal:
	var r: Rect2 = (raum.rechteck as Rect2).grow(-masz * 0.5)
	if r.size.x <= 0.0 or r.size.y <= 0.0 or (decke and raum.has("deckenloch")):
		return null
	var ort := Vector3(z.randf_range(r.position.x, r.end.x), float(raum.y) + (float(raum.hoehe) if decke else 0.0), z.randf_range(r.position.y, r.end.y))
	if raum.has("bodenloch") and not decke and (raum.bodenloch as Rect2).grow(masz).has_point(Vector2(ort.x, ort.z)):
		return null
	var fleck := _decal(bild, Vector3(masz, 0.3, masz))
	fleck.transform = Transform3D(Basis(Vector3.UP, z.randf() * TAU), ort)
	if decke:
		fleck.rotation.x = PI
	return fleck


static func _decal(bild: String, groesse: Vector3) -> Decal:
	var d := Decal.new()
	d.texture_albedo = Stoffe.bild(bild)
	if bild in BLUT:
		d.texture_orm = load(Stoffe.ORDNER + "spur_nass_orm.png")
	d.size = groesse
	d.upper_fade = 0.1
	d.lower_fade = 0.1
	d.normal_fade = 0.6
	d.distance_fade_enabled = true
	d.distance_fade_begin = WEITE - 6.0
	d.distance_fade_length = 6.0
	return d
