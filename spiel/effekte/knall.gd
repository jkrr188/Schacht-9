class_name Knall
extends RefCounted
## Explosionen und ihre Bausteine (Effekte.explosion, Granaten, Sonderschüsse, Mutationen, Stampfer), gebaut aus dem Effektwerk:
## Zackenblitz, Feuerball, der in rußigen Qualm umschlägt, Staubring über dem Boden, der an Wänden hochgeht, Putz von der Decke,
## Brocken und Splitter mit Rauchfahnen, Risse im Boden. Alles ohne Schatten; knallt es oft kurz hintereinander, lassen die
## späteren das Beiwerk weg (knapp). Sichtkontrolle: tests/foto_effekte.gd was=granate.

const FEUERBALL := preload("res://effekte/feuerball.gdshader")
const STERN := preload("res://effekte/blitzstern.gdshader")
const FAHNE := preload("res://effekte/rauchfahne.gdshader")
const BROCKEN := preload("res://effekte/brocken.gdshader")

const STAUB := Color(0.40, 0.365, 0.32)
const RUSS := Color(0.085, 0.08, 0.075)
const BETON := Color(0.34, 0.325, 0.3)
const EISEN := Color(0.30, 0.29, 0.285)
const FEUER := Color(1.0, 0.5, 0.18)
const FAHNEN_ARTEN := 5

static var _stern_netz: QuadMesh
static var _fahnen := {}
static var _zeiten: Array[int] = []        ## Physikbilder der letzten Explosionen (knapp)


# --- Umgebung -------------------------------------------------------------------------------------------------------

static func _raum(welt: Node) -> PhysicsDirectSpaceState3D:
	if not Effektwerk.steht(welt):
		return null
	var w := welt.get_viewport().find_world_3d()
	return w.direct_space_state if w else null


## Boden unter ort (höchstens tief Meter); ohne Boden der Ort selbst, tief Meter tiefer.
static func boden(welt: Node, ort: Vector3, tief := 2.5) -> Vector3:
	var raum := _raum(welt)
	if raum == null:
		return ort - Vector3(0, tief, 0)
	var t := raum.intersect_ray(PhysicsRayQueryParameters3D.create(ort + Vector3(0, 0.15, 0), ort - Vector3(0, tief, 0), 1))
	return t.position if not t.is_empty() else ort - Vector3(0, tief, 0)


## Ist unter ort höchstens tief Meter weiter ein Boden? Sonst schwebten Staubring und Brandfleck in der Luft (Krater, Treppen).
static func hat_boden(welt: Node, ort: Vector3, tief := 2.5) -> bool:
	var raum := _raum(welt)
	return raum != null and not raum.intersect_ray(PhysicsRayQueryParameters3D.create(ort + Vector3(0, 0.15, 0), ort - Vector3(0, tief, 0), 1)).is_empty()


## Orte an den Wänden rund um ort (höchstens weit Meter), etwas davor.
static func waende(welt: Node, ort: Vector3, weit: float, strahlen := 7) -> PackedVector3Array:
	var orte := PackedVector3Array()
	var raum := _raum(welt)
	if raum == null:
		return orte
	var start := randf() * TAU
	for i in strahlen:
		var w := start + TAU * i / strahlen
		var hin := Vector3(cos(w), 0, sin(w))
		var t := raum.intersect_ray(PhysicsRayQueryParameters3D.create(ort, ort + hin * weit, 1))
		if not t.is_empty():
			orte.append((t.position as Vector3) - hin * 0.2 - ort)
	return orte


## Ruft nach Sekunden auf, solange die Welt steht (der Tween hängt an ihr). ruf darf nichts fangen, was früher verschwindet.
static func spaeter(welt: Node, sekunden: float, ruf: Callable) -> void:
	if not Effektwerk.steht(welt):
		return
	var t := welt.create_tween()
	t.tween_interval(sekunden)
	t.tween_callback(ruf)


# --- Bausteine ------------------------------------------------------------------------------------------------------

## Zackenblitz: ein, zwei Bilder hart und hell. gross = Halbmesser der längsten Zacke in Metern.
static func stern(welt: Node, ort: Vector3, gross: float, farbe := FEUER, dauer := 0.055, kraft := 10.0) -> void:
	if not Effektwerk.steht(welt):
		return
	if _stern_netz == null:
		_stern_netz = QuadMesh.new()
		_stern_netz.size = Vector2.ONE * 2.0
	var s := Effektwerk.eigener_stoff(STERN, {"farbe": farbe, "rauschen": Effektwerk.bild("rauschen"), "leben": 1.0, "kraft": kraft, "zufall": randf()})
	var m := Effektwerk._netzknoten(_stern_netz)
	m.material_override = s
	welt.add_child(m)
	m.global_position = ort
	m.scale = Vector3.ONE * gross * 0.75
	var t := m.create_tween()
	t.tween_property(m, "scale", Vector3.ONE * gross, dauer * 0.5)
	t.parallel().tween_property(s, "shader_parameter/leben", 0.0, dauer).from(1.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(m.queue_free)


## Glühende Splitter mit Rauchfahnen, die im Bogen vom Ort wegfliegen. w: weit (Faktor), farbe (Rauch), glut (Farbe), kraft, breite, deckung,
## dauer (Sekunden bis verweht), flug.
static func fahnen(welt: Node, ort: Vector3, w := {}) -> void:
	if not Effektwerk.steht(welt):
		return
	var nr := randi() % FAHNEN_ARTEN
	var s := _fahnenstoff(w)
	var m := Effektwerk._netzknoten(fahnennetz(nr))
	m.material_override = s
	welt.add_child(m)
	m.global_position = ort
	m.rotation.y = randf() * TAU
	m.scale = Vector3.ONE * float(w.get("weit", 1.0))
	_fahne_laeuft(m, s, float(w.get("dauer", 2.0)))


## Rauch, der entlang einer Bahn stehen bleibt (hinter einem Bohrschuss). w wie fahnen.
static func rauchspur(welt: Node, punkte: Array, w := {}) -> void:
	if not Effektwerk.steht(welt):
		return
	var d := {"flug": 0.02, "kraft": 0.0, "breite": 0.03, "dauer": 1.4}
	d.merge(w, true)
	var s := _fahnenstoff(d)
	var m := Effektwerk._netzknoten(Effektwerk.band([punkte]))
	m.material_override = s
	m.top_level = true
	welt.add_child(m)
	m.global_transform = Transform3D.IDENTITY
	_fahne_laeuft(m, s, float(d.dauer))


static func _fahnenstoff(w: Dictionary) -> ShaderMaterial:
	return Effektwerk.eigener_stoff(FAHNE, {"rauschen": Effektwerk.bild("rauschen"), "farbe": w.get("farbe", Color(0.26, 0.25, 0.235)),
		"glut_farbe": w.get("glut", Color(1.0, 0.4, 0.1)), "glut": float(w.get("kraft", 7.0)), "zeit": 0.0, "flug": float(w.get("flug", 0.8)),
		"breite": float(w.get("breite", 0.09)), "deckung": float(w.get("deckung", 0.55)), "schwund": float(w.get("schwund", 1.7)), "zufall": randf()})


static func _fahne_laeuft(m: MeshInstance3D, s: ShaderMaterial, dauer: float) -> void:
	var t := m.create_tween()
	t.tween_property(s, "shader_parameter/zeit", dauer, dauer).from(0.0)
	t.tween_callback(m.queue_free)


## Fünf bis sechs Wurfbahnen in einem Netz, 0,8 s Flug.
static func fahnennetz(nr: int) -> ArrayMesh:
	if not _fahnen.has(nr):
		_fahnen[nr] = _fahnennetz(nr)
	return _fahnen[nr]


static func _fahnennetz(nr: int) -> ArrayMesh:
	var z := RandomNumberGenerator.new()
	z.seed = 40 + nr
	var bahnen := []
	var breiten := []
	var zahl := 5 + nr % 2
	for i in zahl:
		var a := TAU * (i + z.randf_range(-0.35, 0.35)) / zahl
		var v := Vector3(cos(a), z.randf_range(0.35, 1.7), sin(a)).normalized() * z.randf_range(3.2, 6.8)
		var punkte: Array[Vector3] = []
		for k in 15:
			var t := 0.8 * k / 14.0
			punkte.append(v * (t - 0.32 * t * t) + Vector3(0, -4.4 * t * t, 0))
		bahnen.append(punkte)
		breiten.append(Vector2(1.0, 0.45) * z.randf_range(0.7, 1.3))
	var netz := Effektwerk.band(bahnen, breiten)
	netz.custom_aabb = netz.get_aabb().grow(1.0)
	return netz


## Bruchstücke, die fliegen und trudeln. art: beton, eisen, span, gold oder schwarz; hitze 0…1 lässt sie glühend starten. w wie Effektwerk.teilchen,
## dazu breit (Meter), formen, farbe.
static func brocken(welt: Node, ort: Vector3, art: String, hitze: float, w := {}) -> void:
	var stoffwerte := {"rauschen": Effektwerk.bild("rauschen"), "hitze": snappedf(hitze, 0.05), "trudeln": float(w.get("trudeln", 4.0)), "farbe": w.get("farbe", BETON)}
	var formen := ["brocken_%d" % (1 + randi() % 3)]
	match art:
		"eisen":
			stoffwerte.merge({"farbe": EISEN, "metall": 1.0, "rauheit": 0.42}, true)
			formen = ["scherbe_%d" % (1 + randi() % 4)]
		"span":   # Drehspäne: lang, dünn, angelaufen
			stoffwerte.merge({"farbe": Color(0.42, 0.36, 0.34), "metall": 1.0, "rauheit": 0.25}, true)
			formen = ["scherbe_4"]
		"gold":
			stoffwerte.merge({"farbe": Color(0.85, 0.55, 0.2), "metall": 1.0, "rauheit": 0.3}, true)
			formen = ["zahnrad_%d" % (1 + randi() % 2)]
		"schwarz":
			stoffwerte.merge({"farbe": Color(0.012, 0.01, 0.018), "metall": 0.0, "rauheit": 0.06}, true)
			formen = ["scherbe_%d" % (1 + randi() % 4)]
	var d := {"menge": 9, "breit": 0.09, "dauer": 1.2, "tempo": Vector2(2.0, 6.5), "richtung": Vector3.UP, "streu": 75.0, "strecken": false, "gross": Vector2(0.3, 1.2)}
	d.merge(w, true)
	if not w.has("formen"):
		d["formen"] = formen
	d["stoff"] = Effektwerk.stoff(BROCKEN, stoffwerte)
	d.erase("farbe")
	Effektwerk.scherben(welt, ort, d)


## Staub, den eine Druckwelle vom Boden reißt: flach, schnell, bremst und verweht. weit = Meter, die er läuft.
static func staubring(welt: Node, ort: Vector3, weit: float, w := {}) -> void:
	var tempo := sqrt(2.0 * 9.0 * weit)
	var d := {"menge": 10, "dauer": 1.25, "richtung": Vector3.RIGHT, "streu": 180.0, "flach": 1.0, "tempo": Vector2(0.65, 1.0) * tempo, "schwer": -0.25, "bremse": 8.0,
		"gross": Vector2(0.14, 0.26) * weit, "farbe": STAUB, "deckung": 0.6, "von": 0.1, "weich": 0.5, "gegenlicht": 1.2, "radius": 0.2,
		"groesse": Effektwerk.kurve([Vector2(0, 0.25), Vector2(0.18, 0.65), Vector2(1, 1.0)])}
	d.merge(w, true)
	Effektwerk.rauch(welt, ort + Vector3(0, 0.12, 0), d)


static func _wandstaub(welt: Node, ort: Vector3, orte: PackedVector3Array) -> void:
	Effektwerk.rauch(welt, ort, {"menge": mini(orte.size(), 6), "punkte": orte, "dauer": 1.5, "richtung": Vector3.UP, "streu": 28.0, "tempo": Vector2(1.6, 3.4), "bremse": 2.6,
		"schwer": 0.0, "gross": Vector2(0.4, 0.8), "farbe": STAUB, "deckung": 0.38, "von": 0.1})


## Putz: Staub quillt aus der Decke und fällt, Krümel prasseln nach.
static func putz(welt: Node, ort: Vector3, weit: float) -> void:
	var raum := _raum(welt)
	if raum == null:
		return
	var decke := raum.intersect_ray(PhysicsRayQueryParameters3D.create(ort, ort + Vector3(0, 4.2, 0), 1))
	if decke.is_empty():
		return
	var oben: Vector3 = decke.position - Vector3(0, 0.05, 0)
	Effektwerk.rauch(welt, oben, {"menge": 5, "kasten": Vector3(weit, 0.02, weit), "dauer": 1.9, "richtung": Vector3.DOWN, "streu": 30.0, "tempo": Vector2(0.2, 1.0), "schwer": 0.9,
		"bremse": 0.4, "gross": Vector2(0.6, 1.1), "farbe": Color(0.42, 0.39, 0.35), "deckung": 0.16, "weich": 0.7, "dichte": 0.6, "stoss": 0.7})
	brocken(welt, oben, "beton", 0.0, {"menge": 16, "breit": 0.05, "kasten": Vector3(weit, 0.02, weit), "tempo": Vector2(0.1, 0.8), "richtung": Vector3.DOWN, "stoss": 0.55,
		"gross": Vector2(0.2, 1.1), "farbe": Color(0.5, 0.48, 0.44)})


## Gab es gerade schon mehrere Explosionen? Dann genügen Blitz, Feuer und Rauch.
static func _knapp() -> bool:
	var jetzt := Engine.get_physics_frames()
	var frisch: Array[int] = []
	for z in _zeiten:
		if jetzt - z >= 0 and jetzt - z < Engine.physics_ticks_per_second * 0.6:
			frisch.append(z)
	frisch.append(jetzt)
	_zeiten = frisch
	return frisch.size() > 2


## Brennende Gase, die in Ruß umschlagen (feuerball.gdshader). w wie Effektwerk.feuer, dazu abkuehlen (größer = kürzer hell).
static func feuerball(welt: Node, ort: Vector3, w := {}) -> CPUParticles3D:
	var s := Effektwerk.stoff(FEUERBALL, {
		"licht_a": Effektwerk.bild("feuer_a"), "licht_b": Effektwerk.bild("feuer_b"), "rauschen": Effektwerk.bild("rauschen"),
		"glut_farben": Effektwerk.glutverlauf(w.get("glutfarbe", Color(0, 0, 0, 0))), "glut": snappedf(float(w.get("kraft", 1.6)), 0.05),
		"dichte": snappedf(float(w.get("dichte", 1.1)), 0.05), "abkuehlen": float(w.get("abkuehlen", 1.75)), "weich": float(w.get("weich", 0.3)),
		"nah": w.get("nah", Vector2(0.12, 0.55)), "von": 0.03, "bis": float(w.get("bis", 0.6))})
	var grund: Color = w.get("farbe", RUSS)
	var d := {"menge": 5, "dauer": 0.8, "tempo": Vector2(0.4, 1.6), "schwer": -1.2, "bremse": 1.5, "gross": Vector2(0.4, 0.7), "dreh": 20.0,
		"groesse": Effektwerk.kurve([Vector2(0, 0.35), Vector2(0.1, 0.8), Vector2(1, 1.1)]),
		"farben": Effektwerk.verlauf("feuerball" + grund.to_html(), [0.0, Color(grund, 1.0), 0.45, Color(grund, 0.85), 1.0, Color(grund, 0.0)])}
	d.merge(w, true)
	d.erase("farbe")
	return Effektwerk.teilchen(welt, ort, Effektwerk._wolken_netz(s), d)


# --- Die Explosion --------------------------------------------------------------------------------------------------

## Explosion am Ort. w: gross (1 = Handgranate), licht (Farbe des Lichts), glut (Farbe des Feuers; ohne = echtes Feuer), feuer (0…1 Menge), riss (Farbe:
## statt Ruß glühende Risse im Boden), fahnen (false: keine).
static func explosion(welt: Node, ort: Vector3, w := {}) -> void:
	if not Effektwerk.steht(welt):
		return
	var k := float(w.get("gross", 1.0))
	var knapp := _knapp()
	var licht: Color = w.get("licht", Color(1.0, 0.6, 0.28))
	var grund := boden(welt, ort, 2.2)
	var steht := hat_boden(welt, ort, 2.2)
	Effekte.lichtblitz(welt, ort + Vector3(0, 0.5, 0), licht, 14.0, 5.0, 0.26)
	stern(welt, ort, 2.3 * k, licht)
	# Feuerball: schnell da, schlägt nach einer Viertelsekunde in Ruß um, in dem es noch glimmt
	var feuer := {"menge": maxi(roundi(5 * float(w.get("feuer", 1.0))), 2), "dauer": 0.85, "radius": 0.3 * k, "tempo": Vector2(2.0, 6.5) * k, "bremse": 7.0, "schwer": -1.6, "gross": Vector2(1.15, 1.9) * k,
		"richtung": Vector3.UP, "streu": 85.0, "kraft": 1.25, "weich": 0.8, "dichte": 1.2, "ungleich": 0.25,
		"groesse": Effektwerk.kurve([Vector2(0, 0.42), Vector2(0.07, 0.85), Vector2(0.3, 1.0), Vector2(1, 1.25)])}
	if w.has("glut"):
		feuer["glutfarbe"] = w.glut
	feuerball(welt, Vector3(ort.x, maxf(ort.y, grund.y + 0.55 * k), ort.z), feuer)
	Effektwerk.rauch(welt, ort + Vector3(0, 0.35, 0), {"menge": 5, "dauer": 3.2, "radius": 0.5 * k, "tempo": Vector2(0.5, 1.7), "bremse": 1.3, "schwer": -0.55, "richtung": Vector3.UP, "streu": 70.0,
		"gross": Vector2(0.9, 1.6) * k, "farbe": Color(0.05, 0.047, 0.045), "deckung": 0.8, "von": 0.12, "weich": 1.0, "gegenlicht": 0.9})
	Effektwerk.funken(welt, ort, {"menge": 22 if knapp else 38, "tempo": Vector2(5.0, 15.0) * sqrt(k), "dauer": 0.75, "laenge": 0.42, "dicke": 0.024, "schwer": 11.0, "bremse": 3.0})
	if steht:
		staubring(welt, grund, 3.4 * k, {"menge": 6 if knapp else 10})
	if steht and w.has("riss"):
		var f: Color = w.riss
		var riss := Effektwerk.brandfleck(welt, grund, Vector3.UP, "brand_riss", {"breit": 4.4 * k, "kraft": 7.0, "kuehlen": 2.4})
		riss.modulate = Color(f.r, f.g, f.b, 1.0)
	elif steht:
		Effektwerk.brandfleck(welt, grund, Vector3.UP, "brand_russ", {"breit": 3.2 * k, "deckung": 0.9})
	if knapp:
		return
	Effektwerk.druckkugel(welt, ort, Vector2(0.4, 3.6 * k), {"brechung": 0.09, "kraft": 0.12, "dauer": 0.24, "farbe": Color(1.0, 0.9, 0.8)})
	brocken(welt, ort, "beton", 0.0, {"menge": 12, "breit": 0.13, "tempo": Vector2(3.0, 8.0) * sqrt(k)})
	if w.get("fahnen", true):
		fahnen(welt, ort, {"weit": k})
	var orte := waende(welt, grund + Vector3(0, 0.5, 0), 4.2 * k)
	if not orte.is_empty():
		spaeter(welt, 0.2, Knall._wandstaub.bind(welt, grund + Vector3(0, 0.3, 0), orte))
	spaeter(welt, 0.09, Knall.putz.bind(welt, ort, 1.5 * k))
