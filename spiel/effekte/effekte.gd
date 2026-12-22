class_name Effekte
extends RefCounted
## Kurzlebige Effekte: Einschläge, Funken, Hülsen, Schadenszahlen, Blut.

const MAX_LOECHER := 60
const MAX_HUELSEN := 24
const MAX_LACHEN := 20           ## so viele Blutflecken liegen höchstens gleichzeitig am Boden
const LACHE_BLEIBT := 14.0
const MAX_LICHTER := 6           ## so viele kurze Lichtscheine zugleich, der älteste geht

static var _loecher: Array[Node] = []
static var _huelsen: Array[Node] = []
static var _lichter: Array[Node] = []
static var _loch_textur: Texture2D
static var _funken_material: StandardMaterial3D
static var _blut_material: StandardMaterial3D
static var _staub_material: StandardMaterial3D
static var _netze := {}            ## Stoff → Größe → Netz
static var _glut_textur: GradientTexture2D
static var _staub_verlauf: Gradient
static var _schwund: Curve
static var _wachsen: Curve
static var _lachen: Array[Node] = []
static var _pixelblut_material: StandardMaterial3D
static var _huelsen_material: StandardMaterial3D
static var _huelsen_netze := {}
static var _huelsen_form: CylinderShape3D


## Einschusslöcher und Rußflecken in einem Kasten der Welt weg (die Wand dahinter gibt es nicht mehr, kolonie/umbau.gd).
static func spuren_wischen(kasten: AABB) -> void:
	for i in range(_loecher.size() - 1, -1, -1):
		var l = _loecher[i]   # ohne Typ: Löcher einer verlassenen Map sind schon frei
		if not is_instance_valid(l):
			_loecher.remove_at(i)
		elif kasten.grow(0.3).has_point((l as Node3D).global_position):
			_loecher.remove_at(i)
			l.queue_free()


const VOLL_JE_BILD := 2          ## so viele Einschläge im selben Physikbild (Schrot) werfen auch Brocken, die übrigen nur Staub
const HOLZ := ["holz", "dielen", "parkett", "taefelung"]   ## Werkstoffe aus Stoffe.SCAN, die splittern

static var _befunde := {}          ## Stoff → {art, farbe}
static var _brocken_stoffe := {}
static var _staubfahnen := {}
static var _einschlag_bild := -1
static var _einschlaege := 0


## Einschussloch, Staub und Brocken an einer Wand oder am Boden, je nachdem, woraus sie ist: Stein bricht aus, Blech sprüht Funken,
## Holz splittert. von: woher die Kugel kam. Vor gewölbtem Fels (nur Bild, die Wand dahinter ist gerade) sitzt das Loch dort, wo sie
## den Fels trifft.
static func einschlag(welt: Node, punkt: Vector3, normale: Vector3, von: Vector3) -> void:
	if welt is Bunker and not (welt as Bunker).fels.is_empty():
		var neu := Felshaut.treffpunkt((welt as Bunker).fels, punkt, normale, von)
		punkt = neu[0]
		normale = neu[1]
	var grund := werkstoff_bei(welt, punkt, normale)
	var art: String = grund.art
	var farbe: Color = grund.farbe
	_loch_setzen(welt, punkt, normale, art, farbe)
	if Engine.get_physics_frames() != _einschlag_bild:
		_einschlag_bild = Engine.get_physics_frames()
		_einschlaege = 0
	_einschlaege += 1
	var voll := _einschlaege <= VOLL_JE_BILD
	# Die Garbe prallt ab: halb aus der Wand heraus, halb gespiegelt
	var einfall := (punkt - von).normalized()
	var raus := (normale * 1.2 + einfall.bounce(normale)).normalized()
	var ort := punkt + normale * 0.02
	var staub := farbe.lerp(Color(0.44, 0.42, 0.39), 0.5)
	match art:
		"metall":
			Effektwerk.funken(welt, ort, {"menge": 16 if voll else 7, "dauer": 0.42, "tempo": Vector2(2.0, 10.0), "richtung": raus, "streu": 38.0, "laenge": 0.13,
				"dicke": 0.006, "bremse": 2.0})
			_treffstaub(welt, ort, normale, "metall", {"menge": 2, "dauer": 0.7, "tempo": Vector2(0.2, 0.8), "streu": 20.0, "schwer": -0.4, "bremse": 1.5,
				"gross": Vector2(0.05, 0.1), "farbe": Color(0.3, 0.3, 0.31), "deckung": 0.35, "weich": 0.06})
		"holz":
			_treffstaub(welt, ort, normale, "holz", {"menge": 3 if voll else 2, "dauer": 0.8, "tempo": Vector2(0.5, 2.0), "streu": 18.0, "schwer": 0.2, "bremse": 3.0,
				"gross": Vector2(0.08, 0.15), "farbe": staub, "deckung": 0.45, "weich": 0.06})
			if voll:   # Splitter: lange, dünne Späne
				Effektwerk.scherben(welt, ort, {"menge": 9, "dauer": 0.85, "tempo": Vector2(1.5, 5.0), "richtung": raus, "streu": 34.0, "breit": 0.03,
					"formen": ["scherbe_%d" % randi_range(1, 4)], "stoff": _bruchstoff(farbe.lightened(0.12)), "bremse": 0.8})
		_:
			_treffstaub(welt, ort, normale, "stein", {"menge": 6 if voll else 3, "dauer": 1.2, "tempo": Vector2(0.4, 4.2), "streu": 17.0, "schwer": 0.3, "bremse": 4.4,
				"gross": Vector2(0.06, 0.22), "farbe": staub, "deckung": 0.42, "weich": 0.1, "fetzen": 1.25, "radius": 0.025})
			if voll:
				Effektwerk.scherben(welt, ort, {"menge": 11, "dauer": 0.95, "tempo": Vector2(0.8, 4.2), "richtung": raus, "streu": 46.0, "breit": 0.03,
					"formen": ["brocken_%d" % randi_range(1, 3)], "stoff": _bruchstoff(farbe.darkened(0.25)), "strecken": false, "drehen": true, "dreh": 500.0,
					"gross": Vector2(0.25, 1.5)})
	_klang(welt, Klang.einschlag(), punkt, -8.0)


## Staubfahne eines Einschlags. Netz, Kurven und Farben je Art, Menge und Grundton nur einmal: Bei Dauerfeuer zählt jeder Treffer.
static func _treffstaub(welt: Node, ort: Vector3, normale: Vector3, art: String, w: Dictionary) -> void:
	var k := [art, w.menge, w.farbe]
	if not _staubfahnen.has(k):
		_staubfahnen[k] = Effektwerk.dunstwerte(w)
	var d: Dictionary = _staubfahnen[k]
	d["richtung"] = normale
	Effektwerk.teilchen(welt, ort, d.netz, d)


## Das Loch in der Wand: Krater, aufgeworfenes Blech oder aufgerissene Faser (blender/effekte_einschuss.py), in der Farbe der Wand.
static func _loch_setzen(welt: Node, punkt: Vector3, normale: Vector3, art: String, farbe: Color) -> void:
	var loch := Decal.new()
	var bild := "einschuss_" + (art if art != "stein" else "stein_%d" % randi_range(1, 2))
	loch.texture_albedo = Effektwerk.bild(bild + "_farbe")
	loch.texture_normal = Effektwerk.bild(bild + "_normal")
	var breit: float = {"metall": 0.09, "holz": 0.2}.get(art, 0.22) * randf_range(0.8, 1.25)
	loch.size = Vector3(breit, 0.12, breit)
	loch.upper_fade = 0.0
	loch.lower_fade = 0.0
	loch.cull_mask = 0xFFFFF & ~Zombie.EBENE_ZOMBIE & ~Waffe.EBENE_WAFFE
	loch.distance_fade_enabled = true
	loch.distance_fade_begin = 16.0
	loch.distance_fade_length = 6.0
	loch.modulate = Color(0.8, 0.8, 0.8) if art == "metall" else farbe.lerp(Color(0.66, 0.64, 0.6), 0.3)
	if art == "metall":   # frisch glüht der Rand und kühlt ab
		loch.texture_emission = _glut()
		loch.emission_energy = 3.0
	welt.add_child(loch)
	loch.global_position = punkt
	_ausrichten(loch, normale)
	loch.rotate_object_local(Vector3.UP, randf_range(-0.08, 0.08) if art == "holz" else randf() * TAU)   # Holz reißt längs der Maserung
	if art == "metall":
		loch.create_tween().tween_property(loch, "emission_energy", 0.0, randf_range(0.5, 1.0)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_loecher.append(loch)
	if _loecher.size() > MAX_LOECHER:
		var alt = _loecher.pop_front()   # ohne Typ: Löcher einer verlassenen Map sind schon frei
		if is_instance_valid(alt):
			alt.queue_free()


## Woraus ist, was an diesem Punkt zu sehen ist? {art: stein | metall | holz, farbe}. Sucht das kleinste sichtbare Netz, dessen Umriss
## den Punkt enthält; ohne Fund (auch ohne Bildschirm) Stein.
static func werkstoff_bei(welt: Node, punkt: Vector3, normale: Vector3) -> Dictionary:
	var best: Material = null
	var kleinste := INF
	if welt is Node3D:
		for id in RenderingServer.instances_cull_ray(punkt + normale * 0.06, punkt - normale * 0.06, (welt as Node3D).get_world_3d().scenario):
			var mi := instance_from_id(id) as MeshInstance3D
			if mi == null or mi.mesh == null or mi.mesh.get_surface_count() == 0 or not mi.is_visible_in_tree():
				continue
			var kiste := mi.global_transform * mi.get_aabb()
			var raum := kiste.get_volume()
			if raum < kleinste and kiste.grow(0.05).has_point(punkt):
				var stoff := mi.material_override if mi.material_override else mi.get_active_material(0)
				if stoff != null:
					best = stoff
					kleinste = raum
	if best == null:
		return {"art": "stein", "farbe": Color(0.5, 0.48, 0.45)}
	if not _befunde.has(best):
		_befunde[best] = _befund(best)
	return _befunde[best]


static func _befund(stoff: Material) -> Dictionary:
	var art := "metall" if Stoffe.ist_metall(stoff) else "stein"
	var farbe := Color(0.5, 0.48, 0.45)
	if stoff is ShaderMaterial:
		var s := stoff as ShaderMaterial
		var bild := s.get_shader_parameter("farbe_bild") as Texture2D
		var name := bild.resource_path.get_file().trim_suffix("_farbe.webp") if bild else ""
		if art != "metall" and name in HOLZ:
			art = "holz"
		if s.get_shader_parameter("toenung") is Vector3 and Stoffe.SCAN.has(name):
			var f: Vector3 = (s.get_shader_parameter("toenung") as Vector3) * (Stoffe.SCAN[name][0] as Vector3)
			farbe = Color(f.x, f.y, f.z).linear_to_srgb()
		elif s.get_shader_parameter("grund") is Color:
			farbe = s.get_shader_parameter("grund")
	elif stoff is BaseMaterial3D:
		farbe = (stoff as BaseMaterial3D).albedo_color
	return {"art": art, "farbe": Color(clampf(farbe.r, 0.05, 0.85), clampf(farbe.g, 0.05, 0.85), clampf(farbe.b, 0.05, 0.85))}


## Stoff der herausgeschlagenen Stücke (je Farbe einer, grob gerundet).
static func _bruchstoff(farbe: Color) -> StandardMaterial3D:
	var k := Vector3i(int(farbe.r * 12.0), int(farbe.g * 12.0), int(farbe.b * 12.0))
	if not _brocken_stoffe.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = farbe
		m.roughness = 0.95
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_brocken_stoffe[k] = m
	return _brocken_stoffe[k]


## Explosion einer Handgranate: Lichtblitz, Feuerball aus groben glühenden Würfeln, Splitter, dunkler Qualm,
## ein Brandfleck am Boden und der Knall. Alles ohne Schatten (kurzlebig).
static func explosion(welt: Node, ort: Vector3) -> void:
	if welt == null or not welt.is_inside_tree():
		return
	lichtblitz(welt, ort + Vector3(0, 0.4, 0), Color(1.0, 0.62, 0.3), 12.0, 11.0)
	var glut := Gradient.new()
	glut.set_color(0, Color(4.0, 2.4, 0.8, 1.0))
	glut.add_point(0.22, Color(3.0, 0.95, 0.14, 1.0))
	glut.add_point(0.6, Color(0.9, 0.12, 0.02, 0.9))
	glut.set_color(glut.get_point_count() - 1, Color(0.1, 0.05, 0.04, 0.0))
	_wolke(welt, ort, 54, 7.0, 0.6, 0.13, glut, -1.0, 4.0, Vector2(1.0, 0.15))
	var qualm := Gradient.new()
	qualm.set_color(0, Color(0.9, 0.3, 0.06, 0.0))
	qualm.add_point(0.1, Color(0.32, 0.12, 0.05, 0.75))   # unten noch vom Feuer angeleuchtet
	qualm.add_point(0.3, Color(0.045, 0.04, 0.037, 0.62))
	qualm.set_color(qualm.get_point_count() - 1, Color(0.03, 0.03, 0.03, 0.0))
	_wolke(welt, ort + Vector3(0, 0.3, 0), 22, 2.4, 2.4, 0.75, qualm, 1.3, 1.8, Vector2(0.6, 2.2), true)
	_partikel(welt, ort, Vector3.UP, _funken(), 46, 13.0, 0.9, Vector3(0.02, 0.02, 0.02))
	_staubring(welt, ort)
	var fleck := Decal.new()
	fleck.texture_albedo = _loch()
	fleck.size = Vector3(2.6, 1.0, 2.6)
	fleck.modulate = Color(1, 1, 1, 0.85)
	welt.add_child(fleck)
	fleck.global_position = ort
	_ausrichten(fleck, Vector3.UP)
	fleck.rotate_object_local(Vector3.UP, randf() * TAU)
	_loecher.append(fleck)
	if _loecher.size() > MAX_LOECHER:
		var alt = _loecher.pop_front()   # ohne Typ: Löcher einer verlassenen Map sind schon frei
		if is_instance_valid(alt):
			alt.queue_free()
	klang_bei(welt, Klang.schuss("explosion"), ort, 6.0, randf_range(0.92, 1.05))


## Kurzer Lichtschein ohne Schatten; im Bunker nur im eigenen Bereich (sonst schiene er durch die Wände).
static func lichtblitz(welt: Node, ort: Vector3, farbe: Color, staerke: float, weite: float, dauer := 0.4) -> void:
	var licht := OmniLight3D.new()
	licht.light_color = farbe
	licht.light_energy = staerke
	licht.omni_range = weite
	licht.shadow_enabled = false
	if welt is Bunker:
		var ebene := Bunker.ebene_bei(ort)
		if ebene != 0:
			licht.light_cull_mask = ebene | Beleuchtung.ALLGEMEIN
	welt.add_child(licht)
	licht.global_position = ort
	_lichter = lebende(_lichter)
	_lichter.append(licht)
	if _lichter.size() > MAX_LICHTER:
		_lichter.pop_front().queue_free()
	var t := licht.create_tween()
	t.tween_property(licht, "light_energy", 0.0, dauer).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(licht.queue_free)


## Wolke nach allen Seiten, von den Lampen beleuchtet: Farbe über das Leben aus farben, weite = Größe einer Flocke in Metern, die von
## groesse.x auf groesse.y (Faktor) wächst. dicht: gegen das Licht undurchsichtiger Qualm.
static func _wolke(welt: Node, ort: Vector3, menge: int, tempo: float, leben: float, weite: float, farben: Gradient,
		auftrieb: float, bremse: float, groesse: Vector2, dicht := false) -> void:
	Effektwerk.rauch(welt, ort, {"menge": clampi(ceili(menge / 3.0), 3, 9), "dauer": leben * 1.2, "tempo": Vector2(tempo * 0.35, tempo), "richtung": Vector3.UP,
		"streu": 180.0, "flach": 0.35, "schwer": -auftrieb, "bremse": bremse, "gross": Vector2(0.7, 1.2) * weite, "dichte": 1.2 if dicht else 1.0,
		"farben": farben, "groesse": Effektwerk.kurve([Vector2(0, groesse.x), Vector2(1, groesse.y)])})


## Die Druckwelle fegt Staub flach über den Boden nach außen.
static func _staubring(welt: Node, ort: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 26
	p.lifetime = 1.2
	p.mesh = _netz(_staub(), Vector3(0.3, 0.3, 0.3))
	p.direction = Vector3(1, 0, 0)
	p.spread = 180.0
	p.flatness = 1.0
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 8.0
	p.gravity = Vector3(0, 0.35, 0)
	p.damping_min = 6.0
	p.damping_max = 9.0
	p.color_ramp = _staub_farben()
	p.scale_amount_curve = _groesser()
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false   # sonst entstehen alle Teilchen schon beim Einhängen im Ursprung der Map, bevor p am Ort steht
	welt.add_child(p)
	p.global_position = ort + Vector3(0, 0.15, 0)
	p.emitting = true
	welt.get_tree().create_timer(1.5).timeout.connect(p.queue_free)


## Nur Funken, ohne Loch und Klang (z. B. wenn die Anzugstation ein Modul anschweißt).
static func funken(welt: Node, punkt: Vector3, normale: Vector3, menge := 18) -> void:
	_partikel(welt, punkt, normale, _funken(), menge, 3.0, 0.35, Vector3(0.012, 0.012, 0.012))


## Scherben und Splitter in einer Farbe: scharfkantige Stücke fliegen trudelnd vom Treffpunkt weg (in Richtung normale) und blinken im Licht.
static func splitter(welt: Node, punkt: Vector3, normale: Vector3, farbe: Color, menge := 14, tempo := 3.5) -> void:
	if welt == null or not welt.is_inside_tree():
		return
	Effektwerk.scherben(welt, punkt + normale * 0.02, {"menge": menge, "dauer": 0.8, "tempo": Vector2(tempo * 0.35, tempo), "richtung": normale, "streu": 50.0,
		"breit": 0.03, "stoff": _splitter(farbe)})


static var _splitter_stoffe := {}

static func _splitter(farbe: Color) -> StandardMaterial3D:
	var k := farbe.to_html(false)
	if not _splitter_stoffe.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = farbe
		m.roughness = 0.12
		m.metallic_specular = 0.8
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.emission_enabled = true
		m.emission = farbe
		m.emission_energy_multiplier = 0.12
		_splitter_stoffe[k] = m
	return _splitter_stoffe[k]


## Blutspritzer bei Treffern auf Gegner.
static func blut(welt: Node, punkt: Vector3, richtung: Vector3, kopf: bool) -> void:
	var menge := 22 if kopf else 10
	_partikel(welt, punkt, richtung, _blut(), menge, 3.5 if kopf else 2.2, 0.5, Vector3(0.03, 0.03, 0.03))
	if kopf:   # ein Hauch Blutnebel steht kurz im Licht der Lampe
		Effektwerk.dunst(welt, punkt, {"menge": 2, "dauer": 0.45, "tempo": Vector2(0.4, 1.4), "richtung": richtung, "streu": 25.0, "schwer": 0.8, "bremse": 3.0,
			"gross": Vector2(0.09, 0.16), "farbe": Color(0.26, 0.02, 0.018), "deckung": 0.5, "weich": 0.05})
	klang_bei(welt, Klang.fleisch(), punkt, -12.0, randf_range(0.9, 1.2))


## Kantiges Blut: ein Schwall grober roter Würfel (abgetrennte Glieder, zerlegte Blockmänner). Ohne Schatten.
static func pixelblut(welt: Node, punkt: Vector3, richtung: Vector3, menge := 16, tempo := 3.5) -> void:
	if welt == null or not welt.is_inside_tree():
		return
	_partikel(welt, punkt, richtung, _pixelblut(), menge, tempo, 0.7, Vector3(0.055, 0.055, 0.055))


## Blut spritzt eine Weile aus einem Stumpf: hängt an „halter“ (dem Knochen) und räumt sich selbst weg. Ohne Schatten.
static func blutstrahl(halter: Node3D, dauer := 1.3) -> void:
	var p := CPUParticles3D.new()
	p.amount = 12
	p.lifetime = 0.55
	p.local_coords = false
	p.mesh = _wuerfel(_pixelblut(), Vector3(0.045, 0.045, 0.045))
	p.direction = Vector3(0, 1, 0)
	p.spread = 40.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halter.add_child(p)
	p.emitting = true
	var t := p.create_tween()
	t.tween_interval(dauer)
	t.tween_callback(p.set_emitting.bind(false))
	t.tween_interval(p.lifetime + 0.1)
	t.tween_callback(p.queue_free)


## Blutfleck am Boden. Die ältesten verschwinden, wenn es zu viele werden.
static func blutlache(welt: Node, ort: Vector3, groesse := 0.9) -> void:
	if welt == null or not welt.is_inside_tree():
		return
	var fleck := Decal.new()
	var bilder := _lachen_bilder()
	fleck.texture_albedo = bilder[randi() % bilder.size()]
	fleck.size = Vector3(groesse, 0.5, groesse)
	fleck.upper_fade = 0.0
	fleck.lower_fade = 0.0
	fleck.cull_mask = 0xFFFFF & ~Zombie.EBENE_ZOMBIE   # nicht auf Zombies und ihren Brocken
	welt.add_child(fleck)
	fleck.global_position = ort
	fleck.texture_orm = load(Stoffe.ORDNER + "spur_nass_orm.png")   # frisch und nass: glänzt im Lampenschein
	fleck.rotation.y = randf() * TAU
	fleck.scale = Vector3(0.3, 1.0, 0.3)
	var t := fleck.create_tween()
	t.tween_property(fleck, "scale", Vector3.ONE, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_interval(LACHE_BLEIBT)
	t.tween_property(fleck, "modulate:a", 0.0, 1.5)
	t.tween_callback(fleck.queue_free)
	_lachen = lebende(_lachen)
	_lachen.append(fleck)
	while _lachen.size() > MAX_LACHEN:
		var alt: Node = _lachen.pop_front()
		if is_instance_valid(alt):
			alt.queue_free()


## Die Knoten der Liste, die es noch gibt (freigegebene fliegen raus).
static func lebende(liste: Array) -> Array[Node]:
	var da: Array[Node] = []
	for i in liste.size():
		var k: Variant = liste[i]
		if is_instance_valid(k) and not (k as Node).is_queued_for_deletion():
			da.append(k)
	return da


static func lachen() -> int:
	_lachen = lebende(_lachen)
	return _lachen.size()


## Ausgeworfene Hülse mit Physik. art: pistole (kurz), gewehr (Flaschenhals) oder schrot (rote Hülle mit Messingboden).
static func huelse(welt: Node, ort: Transform3D, seitwaerts: Vector3, art := "pistole") -> void:
	var koerper := RigidBody3D.new()
	koerper.collision_layer = 0
	koerper.collision_mask = 1
	koerper.mass = 0.01
	var form := CollisionShape3D.new()
	if _huelsen_form == null:
		_huelsen_form = CylinderShape3D.new()
		_huelsen_form.radius = 0.006
		_huelsen_form.height = 0.02
	form.shape = _huelsen_form
	koerper.add_child(form)
	var netz := MeshInstance3D.new()
	netz.mesh = _huelsen_netz(art)
	netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	koerper.add_child(netz)
	welt.add_child(koerper)
	koerper.global_transform = ort
	koerper.linear_velocity = seitwaerts * randf_range(1.6, 2.4) + Vector3.UP * randf_range(1.6, 2.2)
	koerper.angular_velocity = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20))
	_huelsen.append(koerper)
	if _huelsen.size() > MAX_HUELSEN:
		var alt = _huelsen.pop_front()   # ohne Typ: Hülsen einer verlassenen Map sind schon frei
		if is_instance_valid(alt):
			alt.queue_free()
	# kein Lambda auf die Hülse: Der Timer überlebt die Map, eine freigegebene Hülse im Lambda meldet einen Fehler
	welt.get_tree().create_timer(4.0).timeout.connect(Effekte._huelse_weg.bind(koerper.get_instance_id()))


## Profil der Hülsen von unten nach oben: [Radius, Höhe] in Millimetern (Boden, Rand, Rille, Körper, Hals, Mündung).
const HUELSEN := {
	"pistole": [[0, 0], [3.0, 0], [4.9, 0.3], [4.9, 1.3], [4.1, 1.7], [4.1, 2.5], [4.85, 3.0], [4.75, 19.0], [4.2, 19.0], [4.2, 9.0], [0, 9.0]],
	"gewehr": [[0, 0], [3.0, 0], [4.8, 0.3], [4.8, 1.3], [4.0, 1.7], [4.0, 2.6], [4.75, 3.2], [4.4, 31.0], [3.1, 34.5], [3.1, 40.0], [2.7, 40.0], [2.7, 28.0], [0, 28.0]],
	"schrot": [[0, 0], [4.0, 0], [11.0, 0.4], [11.0, 2.0], [10.2, 2.4], [10.2, 15.0]],
}

## Gedrehtes Netz einer Hülse, Mitte im Ursprung.
static func _huelsen_netz(art: String) -> ArrayMesh:
	if not _huelsen_netze.has(art):
		var netz := ArrayMesh.new()
		var ganz := 58.0 if art == "schrot" else float((HUELSEN[art] as Array).map(func(p: Array) -> float: return p[1]).max())
		_drehteil(netz, HUELSEN[art], ganz, _messing())
		if art == "schrot":   # Kunststoffhülle, vorn aufgefaltet
			var rot := StandardMaterial3D.new()
			rot.albedo_color = Color(0.42, 0.03, 0.025)
			rot.roughness = 0.35
			rot.cull_mode = BaseMaterial3D.CULL_DISABLED
			rot.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
			rot.distance_fade_min_distance = 0.22
			rot.distance_fade_max_distance = 0.42
			_drehteil(netz, [[10.0, 14.5], [10.0, 54.0], [10.6, 58.0], [9.2, 58.0], [9.0, 40.0], [0, 40.0]], ganz, rot)
		_huelsen_netze[art] = netz
	return _huelsen_netze[art]


static func _drehteil(netz: ArrayMesh, profil: Array, ganz: float, stoff: Material) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	s.set_material(stoff)
	const SEITEN := 12
	for i in profil.size() - 1:
		var a := Vector2(profil[i][0], profil[i][1] - ganz / 2.0) * 0.001
		var b := Vector2(profil[i + 1][0], profil[i + 1][1] - ganz / 2.0) * 0.001
		var n := Vector2(b.y - a.y, a.x - b.x).normalized()
		for k in SEITEN:
			var w := [TAU * k / SEITEN, TAU * (k + 1) / SEITEN]
			for e: Array in [[a, 0], [b, 1], [b, 0], [a, 0], [a, 1], [b, 1]]:
				var c := cos(w[e[1]])
				var d := sin(w[e[1]])
				s.set_normal(Vector3(n.x * c, n.y, n.x * d))
				s.add_vertex(Vector3(e[0].x * c, e[0].y, e[0].x * d))
	s.commit(netz)


static func _huelse_weg(kennung: int) -> void:
	var koerper := instance_from_id(kennung) as Node
	if koerper != null:
		_huelsen.erase(koerper)
		koerper.queue_free()


## Aufsteigende Schadenszahl über dem Treffer.
static func schadenszahl(welt: Node, punkt: Vector3, wert: float, kopf: bool) -> void:
	var text := Label3D.new()
	text.text = str(roundi(wert))
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.no_depth_test = true
	text.fixed_size = true
	text.pixel_size = 0.0009
	text.font_size = 44 if kopf else 32
	text.outline_size = 10
	text.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	text.modulate = Color(1.0, 0.85, 0.25) if kopf else Color(0.95, 0.95, 0.92)
	welt.add_child(text)
	text.global_position = punkt + Vector3(randf_range(-0.1, 0.1), 0.1, 0)
	var t := text.create_tween().set_parallel()
	t.tween_property(text, "global_position", text.global_position + Vector3(0, 0.6, 0), 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(text, "modulate:a", 0.0, 0.7).set_delay(0.25)
	t.chain().tween_callback(text.queue_free)


static func _klang(welt: Node, strom: AudioStream, ort: Vector3, lautstaerke: float) -> void:
	klang_bei(welt, strom, ort, lautstaerke, randf_range(0.9, 1.15))


## Einmaliges Geräusch an einem Ort im Raum (mit Hall, wenn es den Bus „Raum“ gibt).
static func klang_bei(welt: Node, strom: AudioStream, ort: Vector3, lautstaerke := 0.0, tonhoehe := 1.0) -> void:
	if strom == null or welt == null or not welt.is_inside_tree():
		return
	var spieler := AudioStreamPlayer3D.new()
	spieler.stream = strom
	spieler.volume_db = lautstaerke
	spieler.pitch_scale = tonhoehe
	spieler.max_distance = 40.0
	if AudioServer.get_bus_index(&"Raum") >= 0:
		spieler.bus = &"Raum"
	welt.add_child(spieler)
	spieler.global_position = ort
	spieler.play()
	spieler.finished.connect(spieler.queue_free)


static func _partikel(welt: Node, punkt: Vector3, normale: Vector3, material: Material, menge: int,
		tempo: float, leben: float, groesse: Vector3) -> void:
	if material == _staub_material:   # Staub quillt aus dem Treffer, bremst und verweht; die Lampen leuchten hinein
		Effektwerk.dunst(welt, punkt + normale * 0.02, {"menge": clampi(ceili(menge / 3.0), 2, 7), "dauer": leben * 1.3, "tempo": Vector2(0.3, 1.0) * tempo,
			"richtung": normale, "streu": 38.0, "schwer": 0.25, "bremse": tempo, "gross": Vector2(0.75, 1.25) * groesse.x * 2.3, "deckung": 0.7,
			"farbe": Color(0.44, 0.42, 0.39), "weich": 0.15})
		return
	if material == _funken_material:   # Funken sind Striche in Flugrichtung und kühlen aus
		Effektwerk.funken(welt, punkt + normale * 0.02, {"menge": mini(menge, 40), "dauer": leben * 1.2, "tempo": Vector2(0.4, 1.1) * tempo, "richtung": normale,
			"streu": 48.0, "laenge": clampf(tempo * 0.018, 0.05, 0.2), "dicke": groesse.x * 0.4})
		return
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = menge
	p.lifetime = leben
	p.mesh = _netz(material, groesse)
	p.direction = Vector3(0, 0, -1)
	p.spread = 35.0
	p.initial_velocity_min = tempo * 0.5
	p.initial_velocity_max = tempo
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.scale_amount_curve = schwund()   # wird am Ende kleiner, statt auf einmal weg zu sein
	p.particle_flag_align_y = material == _blut_material
	# kleine, kurze Teilchen: kein Schatten (sonst zeichnet jede Schattenlampe in Reichweite ihre Schattenkarte neu)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false   # sonst entstehen alle Teilchen schon beim Einhängen im Ursprung der Map, bevor p am Ort steht
	welt.add_child(p)
	p.global_position = punkt + normale * 0.02
	_ausrichten(p, normale)
	p.emitting = true
	welt.get_tree().create_timer(leben + 0.3).timeout.connect(p.queue_free)


## Ein Netz je Größe und Stoff, statt bei jedem Treffer ein neues hochzuladen.
static func _wuerfel(material: Material, groesse: Vector3) -> BoxMesh:
	return _netz(material, groesse) as BoxMesh


## Das Netz zum Stoff: Staub ist eine weiche Flocke, Tropfen sind gestreckt, alles andere ist ein Würfel.
static func _netz(material: Material, groesse: Vector3) -> PrimitiveMesh:
	if not _netze.has(material):
		_netze[material] = {}
	var je: Dictionary = _netze[material]
	if je.has(groesse):
		return je[groesse]
	var netz: PrimitiveMesh
	if material == _staub_material:
		var flocke := QuadMesh.new()
		flocke.size = Vector2(groesse.x, groesse.y) * 1.8
		netz = flocke
	else:
		var kasten := BoxMesh.new()
		if material == _blut_material:
			kasten.size = Vector3(groesse.x * 0.6, groesse.y * 1.9, groesse.z * 0.6)
		else:
			kasten.size = groesse
		netz = kasten
	netz.material = material
	je[groesse] = netz
	return netz


## Größe über das Leben: bleibt, dann schrumpft das Teilchen weg.
static func schwund() -> Curve:
	if _schwund == null:
		_schwund = Curve.new()
		_schwund.add_point(Vector2(0.0, 1.0))
		_schwund.add_point(Vector2(0.55, 0.9))
		_schwund.add_point(Vector2(1.0, 0.0))
	return _schwund


static func _groesser() -> Curve:
	if _wachsen == null:
		_wachsen = Curve.new()
		_wachsen.max_value = 2.6
		_wachsen.add_point(Vector2(0.0, 0.7))
		_wachsen.add_point(Vector2(0.35, 1.8))
		_wachsen.add_point(Vector2(1.0, 2.6))
	return _wachsen


static func _staub_farben() -> Gradient:
	if _staub_verlauf == null:
		_staub_verlauf = Gradient.new()
		_staub_verlauf.offsets = PackedFloat32Array([0.0, 0.12, 0.5, 1.0])
		_staub_verlauf.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0.0)])
	return _staub_verlauf


## Rund auslaufender Fleck (Staubflocken).
static func flocke(farbe := Color.WHITE) -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([farbe, Color(farbe, 0.5), Color(farbe, 0.0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5, 0.0)
	t.width = 32
	t.height = 32
	return t


## Glut im frischen Einschussloch (Leuchtbild des Decals).
static func _glut() -> Texture2D:
	if _glut_textur == null:
		_glut_textur = flocke()
		_glut_textur.gradient.offsets = PackedFloat32Array([0.0, 0.16, 0.42])
		_glut_textur.gradient.colors = PackedColorArray([Color(1.0, 0.62, 0.25), Color(0.75, 0.2, 0.03), Color.BLACK])   # Leuchtbild: Schwarz = kein Licht, das Alpha zählt nicht
		_glut_textur.width = 64
		_glut_textur.height = 64
	return _glut_textur


## Decal: +Y zeigt aus der Fläche (projiziert nach -Y). Partikel: -Z zeigt in Richtung `normale`.
static func _ausrichten(knoten: Node3D, normale: Vector3) -> void:
	var oben := Vector3.UP if absf(normale.dot(Vector3.UP)) < 0.98 else Vector3.FORWARD
	if knoten is Decal:
		var x := normale.cross(oben).normalized()
		knoten.global_basis = Basis(x, normale, x.cross(normale))
	else:
		knoten.global_basis = Basis.looking_at(normale, oben)


static func _loch() -> Texture2D:
	if _loch_textur == null:
		var bild := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
				var kern := 1.0 - smoothstep(0.12, 0.22, d)
				var rand := (1.0 - smoothstep(0.2, 0.75, d)) * 0.55
				var a := clampf(kern + rand * (0.6 + 0.4 * sin(atan2(y - 31.5, x - 31.5) * 7.0)), 0.0, 1.0)
				bild.set_pixel(x, y, Color(0.03, 0.025, 0.02, a))
		_loch_textur = ImageTexture.create_from_image(bild)
	return _loch_textur


## Kennzeichen für _partikel: Funken (das Bild macht Effektwerk.funken).
static func _funken() -> StandardMaterial3D:
	if _funken_material == null:
		_funken_material = StandardMaterial3D.new()
	return _funken_material


static func _staub() -> StandardMaterial3D:
	if _staub_material == null:
		_staub_material = StandardMaterial3D.new()
		_staub_material.albedo_color = Color(0.6, 0.57, 0.53, 0.42)
		_staub_material.albedo_texture = flocke()
		_staub_material.vertex_color_use_as_albedo = true
		_staub_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_staub_material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_staub_material.billboard_keep_scale = true
		# beleuchtet: Im Dunkeln leuchtet er nicht mehr von selbst, in der Kopflampe und im Gegenlicht sieht man ihn
		_staub_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_staub_material.backlight_enabled = true
		_staub_material.backlight = Color(0.7, 0.7, 0.7)
	return _staub_material


static func _blut() -> StandardMaterial3D:
	if _blut_material == null:
		_blut_material = StandardMaterial3D.new()
		_blut_material.albedo_color = Color(0.30, 0.012, 0.010)
		_blut_material.roughness = 0.12   # nass: Jeder Tropfen blinkt im Lampenlicht
		_blut_material.metallic_specular = 0.75
	return _blut_material


static func _pixelblut() -> StandardMaterial3D:
	if _pixelblut_material == null:
		_pixelblut_material = StandardMaterial3D.new()
		_pixelblut_material.albedo_color = Color(0.46, 0.02, 0.018)
		_pixelblut_material.roughness = 0.2
		_pixelblut_material.metallic_specular = 0.7
	return _pixelblut_material


## Bilder der Blutflecken (blender/werkstoffe.py, wie die alten Spuren an den Wänden: Spuren).
static func _lachen_bilder() -> Array[Texture2D]:
	return [Stoffe.bild("spur_lache"), Stoffe.bild("spur_lache_klein")]


static func _messing() -> StandardMaterial3D:
	if _huelsen_material == null:
		_huelsen_material = StandardMaterial3D.new()
		_huelsen_material.albedo_color = Color(0.93, 0.68, 0.30)
		_huelsen_material.metallic = 0.85   # etwas Streulicht bleibt, sonst wäre sie im Dunkeln schwarz
		_huelsen_material.roughness = 0.2
		_huelsen_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		# Beim Zielen fliegt sie dicht am Auge vorbei: dort löst sie sich auf, statt groß und schwarz im Bild zu stehen
		_huelsen_material.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		_huelsen_material.distance_fade_min_distance = 0.22
		_huelsen_material.distance_fade_max_distance = 0.42
	return _huelsen_material
