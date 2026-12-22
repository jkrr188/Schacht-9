class_name Effekte
extends RefCounted
## Kurzlebige Effekte: Einschläge, Funken, Hülsen, Schadenszahlen, Blut.

const MAX_LOECHER := 60
const MAX_HUELSEN := 24
const MAX_LACHEN := 20           ## so viele Blutflecken liegen höchstens gleichzeitig am Boden
const LACHE_BLEIBT := 14.0

static var _loecher: Array[Node] = []
static var _huelsen: Array[Node] = []
static var _loch_textur: Texture2D
static var _funken_material: StandardMaterial3D
static var _blut_material: StandardMaterial3D
static var _staub_material: StandardMaterial3D
static var _netze := {}            ## Stoff → Größe → Netz
static var _glut_textur: GradientTexture2D
static var _funken_verlauf: Gradient
static var _staub_verlauf: Gradient
static var _schwund: Curve
static var _wachsen: Curve
static var _lachen: Array[Node] = []
static var _lachen_texturen: Array[Texture2D] = []
static var _pixelblut_material: StandardMaterial3D
static var _huelsen_material: StandardMaterial3D
static var _huelsen_mesh: CylinderMesh


## Einschusslöcher und Rußflecken in einem Kasten der Welt weg (die Wand dahinter gibt es nicht mehr, kolonie/umbau.gd).
static func spuren_wischen(kasten: AABB) -> void:
	for i in range(_loecher.size() - 1, -1, -1):
		var l = _loecher[i]   # ohne Typ: Löcher einer verlassenen Map sind schon frei
		if not is_instance_valid(l):
			_loecher.remove_at(i)
		elif kasten.grow(0.3).has_point((l as Node3D).global_position):
			_loecher.remove_at(i)
			l.queue_free()


## Einschussloch, Funken und Staub an einer Wand oder am Boden.
static func einschlag(welt: Node, punkt: Vector3, normale: Vector3) -> void:
	var loch := Decal.new()
	loch.texture_albedo = _loch()
	loch.texture_emission = _glut()   # frisch glüht der Rand und kühlt ab
	loch.emission_energy = 5.0
	loch.size = Vector3(0.09, 0.12, 0.09)
	loch.upper_fade = 0.0
	loch.lower_fade = 0.0
	welt.add_child(loch)
	loch.global_position = punkt
	_ausrichten(loch, normale)
	loch.rotate_object_local(Vector3.UP, randf() * TAU)
	loch.create_tween().tween_property(loch, "emission_energy", 0.0, randf_range(0.9, 1.6)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_loecher.append(loch)
	if _loecher.size() > MAX_LOECHER:
		var alt = _loecher.pop_front()   # ohne Typ: Löcher einer verlassenen Map sind schon frei
		if is_instance_valid(alt):
			alt.queue_free()
	_partikel(welt, punkt, normale, _funken(), 14, 7.0, 0.32, Vector3(0.015, 0.015, 0.015))
	_partikel(welt, punkt, normale, _staub(), 7, 1.6, 1.0, Vector3(0.08, 0.08, 0.08))
	_klang(welt, Klang.einschlag(), punkt, -8.0)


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
	var t := licht.create_tween()
	t.tween_property(licht, "light_energy", 0.0, dauer).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(licht.queue_free)


## weich: Qualm aus runden Flocken statt Würfeln.
## Würfelwolke nach allen Seiten: Farbe über das Leben aus farben, Größe von groesse.x bis groesse.y (Faktor).
static func _wolke(welt: Node, ort: Vector3, menge: int, tempo: float, leben: float, wuerfel: float, farben: Gradient,
		auftrieb: float, bremse: float, groesse: Vector2, weich := false) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = menge
	p.lifetime = leben
	var stoff := StandardMaterial3D.new()
	stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stoff.vertex_color_use_as_albedo = true
	stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if weich:
		stoff.albedo_texture = _qualm()
		stoff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		stoff.billboard_keep_scale = true
		var bild := QuadMesh.new()
		bild.size = Vector2.ONE * wuerfel
		bild.material = stoff
		p.mesh = bild
		p.angle_min = -180.0
		p.angle_max = 180.0
	else:
		var netz := BoxMesh.new()
		netz.size = Vector3.ONE * wuerfel
		netz.material = stoff
		p.mesh = netz
	p.direction = Vector3.UP
	p.spread = 180.0
	p.flatness = 0.35
	p.initial_velocity_min = tempo * 0.35
	p.initial_velocity_max = tempo
	p.gravity = Vector3(0, auftrieb, 0)
	p.damping_min = bremse
	p.damping_max = bremse * 1.4
	p.angular_velocity_min = -25.0 if weich else -180.0
	p.angular_velocity_max = 25.0 if weich else 180.0
	p.color_ramp = farben
	var kurve := Curve.new()
	kurve.max_value = maxf(groesse.x, groesse.y)
	kurve.add_point(Vector2(0, groesse.x))
	kurve.add_point(Vector2(1, groesse.y))
	p.scale_amount_curve = kurve
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false   # sonst entstehen alle Teilchen schon beim Einhängen im Ursprung der Map, bevor p am Ort steht
	welt.add_child(p)
	p.global_position = ort
	p.emitting = true
	welt.get_tree().create_timer(leben + 0.3).timeout.connect(p.queue_free)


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


## Scherben, Spritzer, Konfetti: kleine Würfel in einer Farbe fliegen vom Treffpunkt weg (in Richtung normale).
static func splitter(welt: Node, punkt: Vector3, normale: Vector3, farbe: Color, menge := 14, tempo := 3.5) -> void:
	if welt == null or not welt.is_inside_tree():
		return
	_partikel(welt, punkt, normale, _splitter(farbe), menge, tempo, 0.6, Vector3(0.022, 0.022, 0.022))


static var _splitter_stoffe := {}

static func _splitter(farbe: Color) -> StandardMaterial3D:
	var k := farbe.to_html(false)
	if not _splitter_stoffe.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = farbe
		m.roughness = 0.3
		m.emission_enabled = true
		m.emission = farbe
		m.emission_energy_multiplier = 0.25
		_splitter_stoffe[k] = m
	return _splitter_stoffe[k]


## Blutspritzer bei Treffern auf Gegner.
static func blut(welt: Node, punkt: Vector3, richtung: Vector3, kopf: bool) -> void:
	var menge := 22 if kopf else 10
	_partikel(welt, punkt, richtung, _blut(), menge, 3.5 if kopf else 2.2, 0.5, Vector3(0.03, 0.03, 0.03))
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


## Blutfleck aus groben Pixeln am Boden. Die ältesten verschwinden, wenn es zu viele werden.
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
	# in Vierteldrehungen, damit die Pixel am Raster bleiben
	fleck.rotation.y = (randi() % 4) * PI * 0.5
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


## Ausgeworfene Messinghülse mit Physik.
static func huelse(welt: Node, ort: Transform3D, seitwaerts: Vector3) -> void:
	var koerper := RigidBody3D.new()
	koerper.collision_layer = 0
	koerper.collision_mask = 1
	koerper.mass = 0.01
	var form := CollisionShape3D.new()
	var kapsel := CylinderShape3D.new()
	kapsel.radius = 0.006
	kapsel.height = 0.02
	form.shape = kapsel
	koerper.add_child(form)
	var netz := MeshInstance3D.new()
	if _huelsen_mesh == null:
		_huelsen_mesh = CylinderMesh.new()
		_huelsen_mesh.top_radius = 0.0045
		_huelsen_mesh.bottom_radius = 0.0045
		_huelsen_mesh.height = 0.019
		_huelsen_mesh.radial_segments = 8
		_huelsen_mesh.rings = 1
		_huelsen_mesh.material = _messing()
	netz.mesh = _huelsen_mesh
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
	if material == _staub_material:   # Staub quillt aus dem Treffer, bremst, wächst und verweht
		p.gravity = Vector3(0, -0.25, 0)
		p.damping_min = tempo * 0.8
		p.damping_max = tempo * 1.3
		p.color_ramp = _staub_farben()
		p.scale_amount_curve = _groesser()
	else:
		p.scale_amount_curve = schwund()   # wird am Ende kleiner, statt auf einmal weg zu sein
		if material == _funken_material:   # Funken sind Striche in Flugrichtung und kühlen aus: weiß, orange, rot
			p.particle_flag_align_y = true
			p.color_ramp = _funken_farben()
			p.spread = 48.0
		elif material == _blut_material:
			p.particle_flag_align_y = true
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


## Das Netz zum Stoff: Staub ist eine weiche Flocke, Funken und Tropfen sind gestreckt, alles andere ist ein Würfel.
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
		if material == _funken_material:
			kasten.size = Vector3(groesse.x * 0.4, groesse.y * 6.0, groesse.z * 0.4)
		elif material == _blut_material:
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


## Funken kühlen aus: weißglühend, orange, dunkelrot (über 1 = leuchtet im Bild nach).
static func _funken_farben() -> Gradient:
	if _funken_verlauf == null:
		_funken_verlauf = Gradient.new()
		_funken_verlauf.offsets = PackedFloat32Array([0.0, 0.25, 0.65, 1.0])
		_funken_verlauf.colors = PackedColorArray([Color(5.0, 4.2, 2.8), Color(4.2, 1.9, 0.5), Color(1.6, 0.35, 0.06), Color(0.25, 0.04, 0.01)])
	return _funken_verlauf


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


static var _qualm_textur: ImageTexture

## Eine Qualmflocke: rund auslaufend, innen vom Rauschen zerfranst.
static func _qualm() -> Texture2D:
	if _qualm_textur == null:
		var rauschen := FastNoiseLite.new()
		rauschen.seed = 9
		rauschen.frequency = 0.055
		var bild := Image.create(64, 64, true, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var d := Vector2(x - 31.5, y - 31.5).length() / 32.0
				var a := (1.0 - smoothstep(0.15, 1.0, d)) * clampf(0.62 + rauschen.get_noise_2d(x, y) * 1.3, 0.0, 1.0)
				bild.set_pixel(x, y, Color(1, 1, 1, a))
		bild.generate_mipmaps()
		_qualm_textur = ImageTexture.create_from_image(bild)
	return _qualm_textur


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


static func _funken() -> StandardMaterial3D:
	if _funken_material == null:
		_funken_material = StandardMaterial3D.new()
		_funken_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_funken_material.vertex_color_use_as_albedo = true   # Farbe und Glut kommen aus _funken_farben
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
		_blut_material.albedo_color = Color(0.35, 0.02, 0.02)
		_blut_material.roughness = 0.3
	return _blut_material


static func _pixelblut() -> StandardMaterial3D:
	if _pixelblut_material == null:
		_pixelblut_material = StandardMaterial3D.new()
		_pixelblut_material.albedo_color = Color(0.62, 0.03, 0.03)
		_pixelblut_material.roughness = 0.45
	return _pixelblut_material


## Vier Blutflecken aus 16×16 groben Pixeln (auf 64×64 vergrößert, damit sie auch gefiltert kantig bleiben).
static func _lachen_bilder() -> Array[Texture2D]:
	if _lachen_texturen.is_empty():
		var z := RandomNumberGenerator.new()
		for nummer in 4:
			z.seed = 7919 + nummer
			var klein := Image.create(16, 16, false, Image.FORMAT_RGBA8)
			klein.fill(Color(0, 0, 0, 0))
			# ein paar überlappende Kleckse: eine große Lache und Spritzer drumherum
			var kleckse: Array[Vector3] = [Vector3(7.5 + z.randf_range(-1, 1), 7.5 + z.randf_range(-1, 1), z.randf_range(3.2, 4.4))]
			for i in 6:
				var w := z.randf() * TAU
				var d := z.randf_range(3.0, 6.5)
				kleckse.append(Vector3(7.5 + cos(w) * d, 7.5 + sin(w) * d, z.randf_range(0.6, 1.7)))
			for y in 16:
				for x in 16:
					for k in kleckse:
						if Vector2(x - k.x, y - k.y).length() <= k.z:
							var dunkel := z.randf_range(0.0, 0.12)
							klein.set_pixel(x, y, Color(0.42 - dunkel, 0.02, 0.02, 0.95))
							break
			klein.resize(64, 64, Image.INTERPOLATE_NEAREST)
			_lachen_texturen.append(ImageTexture.create_from_image(klein))
	return _lachen_texturen


static func _messing() -> StandardMaterial3D:
	if _huelsen_material == null:
		_huelsen_material = StandardMaterial3D.new()
		_huelsen_material.albedo_color = Color(0.85, 0.62, 0.28)
		_huelsen_material.metallic = 1.0
		_huelsen_material.roughness = 0.3
	return _huelsen_material
