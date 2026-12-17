class_name Brand
extends Node3D
## Ein Brandherd der Kolonie (Wandel, doku/kolonie.md): Flammen aus Pixelwürfeln, Rauch, der unter die Decke steigt,
## Funken, ein flackernder Schein (brennt ohne Strom) und Knistern. Wer hineinläuft, verbrennt sich; Zombies, die
## hindurchlaufen, auch (ohne Punkte, wie die Selbstschussanlagen). glut = nur noch Glut und Qualm, ohne Schaden.
## Unsichtbar tut er nichts: Der Wandel schaltet ihn je Akt an und aus.

const SCHADEN := 18.0          ## Leben je Sekunde für den Spieler im Feuer
const ZOMBIE_ANTEIL := 0.3     ## Anteil am Leben eines normalen Zombies dieser Welle je Sekunde
const TAKT := 0.25             ## Sekunden zwischen zwei Schadensprüfungen

var bunker: Bunker
var radius := 1.2
var glut := false
var _schein: OmniLight3D
var _energie := 2.0
var _klang: AudioStreamPlayer3D
var _zeit := 0.0
var _takt := 0.0
var _rauschen := FastNoiseLite.new()


## Herd an ort (Boden) mit radius (Meter) bauen; ebene = Render-Ebene des Bereichs.
func bauen(b: Bunker, ort: Vector3, r: float, ebene: int, nur_glut := false) -> Brand:
	bunker = b
	radius = r
	glut = nur_glut
	name = "Glut" if glut else "Brand"
	position = ort
	_rauschen.seed = int(ort.x * 31.0 + ort.z * 17.0)
	_rauschen.frequency = 3.0
	var bett := MeshInstance3D.new()
	var platte := BoxMesh.new()
	platte.size = Vector3(r * 1.6, 0.03, r * 1.4)
	platte.material = Stoffe.leucht(Color(1.0, 0.28, 0.05) if glut else Color(1.0, 0.45, 0.1), 1.1 if glut else 2.4)
	bett.mesh = platte
	bett.position = Vector3(0, 0.02, 0)
	bett.rotation.y = fposmod(ort.x * 3.1, PI)
	bett.layers = ebene
	bett.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bett)
	if glut:
		add_child(_wuerfel(ebene, 16, 1.2, Vector3(r * 0.8, 0.05, r * 0.7), Vector3(0, 0.45, 0), 0.09, _verlauf([Color(1.0, 0.45, 0.1, 1.0), Color(0.5, 0.08, 0.02, 0.0)])))
		add_child(_wuerfel(ebene, 14, 6.0, Vector3(r * 0.8, 0.1, r * 0.8), Vector3(0.05, 0.35, 0), 0.22, _verlauf([Color(0.2, 0.19, 0.18, 0.0), Color(0.16, 0.15, 0.15, 0.35), Color(0.1, 0.1, 0.1, 0.0)]), 1.8))
	else:
		add_child(_wuerfel(ebene, 80, 0.9, Vector3(r * 0.7, 0.05, r * 0.6), Vector3(0, 2.6, 0), 0.26, _verlauf([Color(1.0, 0.74, 0.3, 1.0), Color(1.0, 0.4, 0.05, 0.95), Color(0.78, 0.11, 0.02, 0.65), Color(0.15, 0.04, 0.02, 0.0)]), 0.35))
		add_child(_wuerfel(ebene, 22, 5.0, Vector3(r * 0.6, 0.3, r * 0.6), Vector3(0.1, 0.55, 0), 0.38, _verlauf([Color(0.1, 0.09, 0.08, 0.0), Color(0.09, 0.08, 0.08, 0.55), Color(0.06, 0.06, 0.06, 0.0)]), 2.6, 1.4))
		add_child(_wuerfel(ebene, 16, 1.6, Vector3(r * 0.5, 0.2, r * 0.5), Vector3(0.2, 2.8, 0), 0.035, _verlauf([Color(1.0, 0.8, 0.3, 1.0), Color(1.0, 0.3, 0.05, 0.0)]), 0.0, 0.6))
	_schein = OmniLight3D.new()
	_schein.position = Vector3(0, 0.9 if glut else 1.3, 0)
	_energie = 1.4 if glut else 4.5
	_schein.light_color = Color(1.0, 0.42, 0.12) if glut else Color(1.0, 0.55, 0.2)
	_schein.light_energy = _energie
	_schein.omni_range = 5.5 if glut else 11.0
	_schein.omni_attenuation = 1.3
	_schein.shadow_enabled = false
	_schein.light_volumetric_fog_energy = 2.0
	_schein.light_cull_mask = ebene | Beleuchtung.ALLGEMEIN
	add_child(_schein)
	_klang = AudioStreamPlayer3D.new()
	_klang.stream = Klang.kolonie("glut" if glut else "brand")
	_klang.volume_db = -14.0 if glut else -5.0
	_klang.max_distance = 14.0 if glut else 22.0
	_klang.unit_size = 3.0
	_klang.position = Vector3(0, 0.8, 0)
	if AudioServer.get_bus_index(&"Raum") >= 0:
		_klang.bus = &"Raum"
	add_child(_klang)
	visibility_changed.connect(_sichtbar_geaendert)
	return self


func _ready() -> void:
	_sichtbar_geaendert()


func _sichtbar_geaendert() -> void:
	if not is_inside_tree():
		return
	var an := is_visible_in_tree()
	set_physics_process(an)
	set_process(an)
	for k in get_children():
		if k is CPUParticles3D:
			(k as CPUParticles3D).emitting = an
	if an and not _klang.playing:
		_klang.play()
	elif not an:
		_klang.stop()


func _process(delta: float) -> void:
	_zeit += delta
	var f := 0.72 + 0.28 * _rauschen.get_noise_1d(_zeit * 9.0) + 0.12 * _rauschen.get_noise_1d(_zeit * 31.0 + 50.0)
	_schein.light_energy = _energie * f
	_schein.position.y = (0.9 if glut else 1.3) + 0.15 * _rauschen.get_noise_1d(_zeit * 4.0 + 9.0)


func _physics_process(delta: float) -> void:
	if glut or bunker == null:
		return
	_takt += delta
	if _takt < TAKT:
		return
	_takt = 0.0
	var mitte := global_position
	var sp := bunker.spieler
	if sp and not sp.tot and _nah(sp.global_position, mitte):
		sp.schaden_nehmen(SCHADEN * TAKT, mitte)
	if bunker.regie == null:
		return
	var normal := Wellen.leben(maxi(bunker.regie.welle, 1), bunker.regie.stufe)
	for z: Zombie in bunker.regie.lebend:
		if is_instance_valid(z) and not z.ist_tot() and _nah(z.global_position, mitte):
			bunker.konto.ohne_punkte = true
			z.treffer(normal * ZOMBIE_ANTEIL * TAKT, &"koerper", z.global_position + Vector3(0, 1.0, 0), Vector3.UP)
			bunker.konto.ohne_punkte = false


func _nah(ort: Vector3, mitte: Vector3) -> bool:
	return absf(ort.y - mitte.y) < 1.6 and Vector2(ort.x - mitte.x, ort.z - mitte.z).length() < radius


func _verlauf(farben: Array) -> Gradient:
	var g := Gradient.new()
	var stellen := PackedFloat32Array()
	var bunt := PackedColorArray()
	for i in farben.size():
		stellen.append(float(i) / (farben.size() - 1))
		bunt.append(farben[i])
	g.offsets = stellen
	g.colors = bunt
	return g


## Würfelteilchen: menge, Lebensdauer, Feld, in dem sie entstehen, Tempo nach oben (y) bzw. zur Seite (x), Größe.
func _wuerfel(ebene: int, menge: int, leben: float, feld: Vector3, tempo: Vector3, groesse: float, farben: Gradient,
		wachsen := 0.0, auftrieb := 0.0) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = menge
	p.lifetime = leben
	p.randomness = 0.5
	p.preprocess = leben
	p.layers = ebene
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = feld
	p.direction = Vector3.UP
	p.spread = 12.0 + tempo.x * 60.0
	p.initial_velocity_min = tempo.y * 0.5
	p.initial_velocity_max = tempo.y
	p.gravity = Vector3(0, auftrieb, 0)
	p.angular_velocity_min = -90.0
	p.angular_velocity_max = 90.0
	p.color_ramp = farben
	var stoff := StandardMaterial3D.new()
	stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stoff.vertex_color_use_as_albedo = true
	stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var netz := BoxMesh.new()
	netz.size = Vector3.ONE * groesse
	netz.material = stoff
	p.mesh = netz
	if wachsen > 0.0:
		var kurve := Curve.new()
		kurve.max_value = maxf(wachsen, 1.0)
		kurve.add_point(Vector2(0, 0.6))
		kurve.add_point(Vector2(1, wachsen))
		p.scale_amount_curve = kurve
	else:
		var kurve := Curve.new()
		kurve.add_point(Vector2(0, 1.0))
		kurve.add_point(Vector2(1, 0.25))
		p.scale_amount_curve = kurve
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.3
	p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 7, 6))
	return p
