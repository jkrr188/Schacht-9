class_name Zeitbild
extends Node3D
## Was man von einem Zeitfeld sieht (Kind des Zeitfelds, gebaut von Wirkung.zeitriss): ein vergoldetes Zifferblatt, das sich in den Boden
## ätzt, eine kaum sichtbare Kuppel und alles, was gerade in der Luft war und nun darin steht: Blattgold, Räder, Brocken. Der Zeiger
## ruckt gegen den Stillstand an, danach rast er. Endet das Feld, holt die Zeit alles auf einmal nach (loslassen). Nur Bild, keine Spielwirkung.

const BLATT := preload("res://magie/zeitboden.gdshader")
const KUPPEL := preload("res://magie/zeitkuppel.gdshader")
const STAUB := preload("res://magie/zeitstaub.gdshader")
const GOLD := Color(1.0, 0.66, 0.26)
const FALLHOEHE := 3.5            ## so tief sucht das Zifferblatt unter dem Riss nach Boden

static var _kugel: SphereMesh
static var _flaeche: PlaneMesh
static var _blaettchen: QuadMesh

var radius := 5.0
var dauer := 4.0
var stillstand := 0.0
var farbe := Color(1.0, 0.78, 0.25)
var pr := 1.0
var _alter := 0.0
var _gang := 0.0                  ## eigene Zeit des Felds
var _boden: ShaderMaterial        ## null: unter dem Riss ist kein Boden
var _haut: ShaderMaterial
var _staub: Array[ShaderMaterial] = []
var _boden_y := -1.1
var _frei := false
var _hauttween: Tween


static func bauen(feld: Zeitfeld) -> Zeitbild:
	var b := Zeitbild.new()
	b.radius = feld.radius
	b.dauer = feld.dauer
	b.stillstand = feld.stillstand
	b.farbe = feld.farbe
	b.pr = Resonanz.pracht(feld.stufe)
	feld.add_child(b)
	return b


func _ready() -> void:
	var strahl := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.2, 0), global_position - Vector3(0, FALLHOEHE, 0), 1)
	var treffer := get_world_3d().direct_space_state.intersect_ray(strahl)
	if not treffer.is_empty():
		_boden_y = (treffer.position as Vector3).y - global_position.y
		_blatt()
	_kuppel()
	# Blattgold überall, Räder und Brocken nur wenige: Man soll jedes einzeln in der Luft stehen sehen
	if _blaettchen == null:
		_blaettchen = QuadMesh.new()
	_schwebend(_blaettchen, int(26 + 22 * pr), Vector2(0.05, 0.15), {"blatt": true, "formen": Effektwerk.bild("flocken"), "stoff": GOLD, "glimmen": 0.22})
	_schwebend(Effektwerk.netz("zahnrad_1"), int(1 + 3 * pr), Vector2(0.06, 0.20), {"stoff": GOLD, "rauheit": 0.35, "glimmen": 0.025})
	_schwebend(Effektwerk.netz("brocken_2"), int(3 + 4 * pr), Vector2(0.03, 0.11), {"stoff": Color(0.30, 0.27, 0.23), "metall": 0.0, "rauheit": 0.9})
	var t := create_tween().set_parallel()
	for s in _staub:
		t.tween_property(s, "shader_parameter/da", 1.0, 0.35)
	t.tween_property(_haut, "shader_parameter/kraft", 0.8, 0.5).from(4.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	if _boden:
		t.tween_property(_boden, "shader_parameter/wuchs", 1.25, 0.6).from(0.05).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_zeiger()


func _blatt() -> void:
	var m := zifferblatt(farbe, radius)
	_boden = m.material_override
	_boden.set_shader_parameter("glut", 0.8 + 0.12 * pr)
	m.position.y = _boden_y + 0.012
	add_child(m)
	_boden.set_shader_parameter("grenze", _grenzen(m.global_position))


## Wie weit das Blatt in 32 Richtungen reicht: bis zur nächsten Wand und nur, solange der Boden auf derselben Höhe weitergeht.
func _grenzen(mitte: Vector3) -> PackedFloat32Array:
	var raum := get_world_3d().direct_space_state
	var liste := PackedFloat32Array()
	for i in 32:
		var w := TAU * i / 32.0
		var hin := Vector3(cos(w), 0, sin(w))
		var auge := mitte + Vector3(0, 1.9, 0)     # über Tische und Fässer hinweg
		var wand := raum.intersect_ray(PhysicsRayQueryParameters3D.create(auge, auge + hin * radius, 1))
		var weit := radius if wand.is_empty() else auge.distance_to(wand.position)
		for t: float in [0.35, 0.65, 0.98]:
			var ort := mitte + hin * weit * t
			var grund := raum.intersect_ray(PhysicsRayQueryParameters3D.create(ort + Vector3(0, 0.25, 0), ort - Vector3(0, 0.25, 0), 1))
			if grund.is_empty() or absf((grund.position as Vector3).y - mitte.y) > 0.06:
				weit *= t - 0.15
				break
		liste.append(0.0 if weit >= radius else radius / maxf(weit, 0.1))
	return liste


## Zifferblatt mit eigenem Stoff (zeitboden.gdshader), noch nicht im Baum: für das Feld und unter Toten des Zeitrisses.
static func zifferblatt(f: Color, r: float) -> MeshInstance3D:
	if _flaeche == null:
		_flaeche = PlaneMesh.new()
		_flaeche.size = Vector2.ONE * 2.0
	var m := Effektwerk._netzknoten(_flaeche)
	m.material_override = Effektwerk.eigener_stoff(BLATT, {"blatt": Effektwerk.bild("zeitblatt"), "rauschen": Effektwerk.bild("rauschen"), "farbe": f,
		"wuchs": 0.05, "leben": 1.0, "schlag": -1.0, "minute": 0.52, "stunde": -1.15, "sekunde": 2.6})
	m.scale = Vector3.ONE * r
	return m


func _kuppel() -> void:
	if _kugel == null:
		_kugel = SphereMesh.new()
		_kugel.radius = 1.0
		_kugel.height = 2.0
		_kugel.radial_segments = 48
		_kugel.rings = 24
	_haut = Effektwerk.eigener_stoff(KUPPEL, {"rauschen": Effektwerk.bild("rauschen"), "farbe": farbe, "kraft": 1.0, "gang": 0.0})
	var m := Effektwerk._netzknoten(_kugel)
	m.material_override = _haut
	m.scale = Vector3.ONE * radius
	add_child(m)


## Stücke, die in der Kuppel stehen: ein MultiMesh, alles Weitere macht der Shader.
func _schwebend(netz: Mesh, zahl: int, gross: Vector2, werte: Dictionary) -> void:
	var s := Effektwerk.eigener_stoff(STAUB, werte)
	s.set_shader_parameter("da", 0.0)
	s.set_shader_parameter("gang", 0.0)
	s.set_shader_parameter("frei", 0.0)
	_staub.append(s)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = netz
	mm.instance_count = zahl
	var oben := minf(radius, 3.0 + _boden_y)
	var kamera := get_viewport().get_camera_3d()
	var auge := to_local(kamera.global_position) if kamera else Vector3.INF
	for i in zahl:
		var winkel := randf() * TAU
		var weit := minf(radius * 0.92, 5.5) * pow(randf(), 0.8)
		var hoch := lerpf(_boden_y + 0.15, oben, randf())
		weit = minf(weit, sqrt(maxf(radius * radius * 0.88 - hoch * hoch, 0.0)))
		var g := lerpf(gross.x, gross.y, pow(randf(), 2.0))
		var ort := Vector3(cos(winkel) * weit, hoch, sin(winkel) * weit)
		if ort.distance_to(auge) < 1.6:   # nichts vor der Nase des Spielers
			ort = auge.lerp(ort, 1.6 / maxf(ort.distance_to(auge), 0.1))
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * g), ort))
		mm.set_instance_custom_data(i, Color(randf(), randf(), randf(), randf()))
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = s
	m.layers = Effektwerk.EBENE
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	m.custom_aabb = AABB(-Vector3.ONE * (radius + 4.0), Vector3.ONE * (radius + 4.0) * 2.0)
	add_child(m)


func _process(delta: float) -> void:
	_alter += delta
	_gang += delta * (3.0 if _frei else (0.0 if _alter < stillstand else 0.45))
	for s in _staub:
		s.set_shader_parameter("gang", _gang)
	_haut.set_shader_parameter("gang", _gang)
	if not _frei:
		_zeiger()


func _zeiger() -> void:
	if _boden == null:
		return
	var minute := 0.0
	var sekunde := 0.0
	var spur := 0.0
	if _alter < stillstand:
		# Er kommt nicht vom Fleck: ein Anlauf, ein Zittern, zurück
		var t := fmod(_alter, 0.62)
		minute = 0.035 * exp(-t * 7.0) * sin(t * 55.0)
		sekunde = 0.09 * exp(-t * 6.0) * sin(t * 48.0)
	elif stillstand > 0.0:
		# … und holt nach, was er versäumt hat
		var p := clampf((_alter - stillstand) / maxf(dauer - stillstand, 0.1), 0.0, 1.0)
		minute = TAU * 3.0 * (1.0 - (1.0 - p) * (1.0 - p))
		sekunde = minute * 5.0
		spur = 1.0 - p * 0.7
	else:
		# Zeitlupe: jede halbe Sekunde ein Schlag mit Rückfederung
		var t := _alter * 2.0
		var rest := t - floorf(t)
		sekunde = (floorf(t) + 1.0 - exp(-rest * 14.0) * cos(rest * 30.0)) * TAU / 60.0 * 5.0
		minute = sekunde / 6.0
		spur = 0.25
	_boden.set_shader_parameter("minute", minute + 0.52)
	_boden.set_shader_parameter("stunde", minute / 12.0 - 1.15)
	_boden.set_shader_parameter("sekunde", sekunde + 2.6)
	_boden.set_shader_parameter("dreh", minute * 0.5)
	_boden.set_shader_parameter("spur", spur)


## Ende des Stillstands: Ein Glockenschlag aus Licht läuft über das Blatt, die Zeiger reißen sich los.
func weiter() -> void:
	_schlagen(0.45)
	_hauttween = create_tween()
	_hauttween.tween_property(_haut, "shader_parameter/kraft", 0.8, 0.4).from(2.2)


func _schlagen(lang: float) -> void:
	if _boden:
		create_tween().tween_property(_boden, "shader_parameter/schlag", 1.0, lang).from(0.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


## Das Feld ist vorbei: Die Zeit holt alles auf einmal auf. Löst sich vom Feld und räumt sich selbst weg. nach: so lange (Sekunden)
## bleibt das Blatt noch liegen, weil ein zweiter Schlag kommt (Zeitbruch).
func loslassen(nach := 0.0) -> void:
	var welt := get_parent().get_parent()
	if _frei or welt == null or not is_inside_tree():
		return
	_frei = true
	if _hauttween:
		_hauttween.kill()
	reparent(welt)
	_schlagen(0.5)
	var mitte := global_position
	Effekte.lichtblitz(welt, mitte, farbe, 1.5 + pr, 5.0, 0.35)
	if pr >= 2.0:
		Effektwerk.druckkugel(welt, mitte, Vector2(radius * 0.35, radius * 1.1), {"farbe": farbe, "brechung": 0.035, "kraft": 0.25, "dauer": 0.35})
	var t := create_tween().set_parallel()
	for s in _staub:
		t.tween_property(s, "shader_parameter/frei", 1.0, 0.75)
	t.tween_property(_haut, "shader_parameter/kraft", 0.0, 0.22).from(2.4)
	if _boden:
		t.tween_property(_boden, "shader_parameter/spur", 0.0, 0.4)
		t.tween_property(_boden, "shader_parameter/leben", 0.0, 1.1).set_delay(0.35 + nach)
	t.chain().tween_interval(0.05)
	t.chain().tween_callback(queue_free)


## Stoff für Zahnräder und Zeiger, die als Teilchen davonfliegen (geteilt).
static func raederstoff() -> ShaderMaterial:
	return Effektwerk.stoff(STAUB, {"stoff": GOLD, "rauheit": 0.32, "glimmen": 0.05, "trudeln": 2.0})
