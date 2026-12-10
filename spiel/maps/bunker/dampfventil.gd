class_name Dampfventil
extends Node3D
## Dampffalle im Gang: Am Handrad (E, kostet Punkte, braucht Strom) schießt ein paar Sekunden lang heißer Dampf aus
## den Düsen quer durch den Gang. Zombies, die durchlaufen, werden verbrüht – der Spieler auch, wenn er drin steht.
## Danach braucht der Kessel eine Weile, bis wieder Druck da ist.

const PREIS := 400
const DAUER := 7.0
const PAUSE := 35.0
const TAKT := 0.4
const SCHADEN := 45.0          ## je Takt für Zombies im Dampf
const SCHADEN_SPIELER := 5.0
const BREITE := 1.5            ## halbe Breite des Dampfvorhangs
const HOEHE := 2.4

var bunker: Node3D
var punkt: Kaufpunkt
var aktiv_bis := -1.0
var bereit_ab := 0.0
var verbrueht := 0

var _zeit := 0.0
var _seit := 0.0
var _a := Vector3.ZERO     ## Dampfstrecke in Weltkoordinaten (am Boden)
var _b := Vector3.ZERO
var _wolken: Array[CPUParticles3D] = []
var _zischen: AudioStreamPlayer3D
var _rad: Node3D


## Das Handrad hängt bei rad (Wand, normale in den Gang); der Dampf steht zwischen a und b (Bodenpunkte quer im Gang).
func bauen(b: Node3D, ebene: int, rad: Vector3, normale: Vector3, a: Vector3, b_: Vector3) -> Dampfventil:
	bunker = b
	_a = a
	_b = b_
	b.add_child(self)
	global_position = rad
	rotation.y = atan2(normale.x, normale.z)
	var rohr := Stoffe.metall(Color(0.3, 0.27, 0.22), 0.45)
	var rot := Stoffe.metall(Color(0.6, 0.1, 0.07), 0.45, 0.6)
	Geheimtuer._teil(self, Vector3(0, 0, 0.06), Vector3(0.14, 0.5, 0.12), rohr, ebene, false)
	_rad = Node3D.new()
	_rad.position = Vector3(0, 0, 0.16)
	add_child(_rad)
	for w in [0.0, 45.0, 90.0, 135.0]:   # Speichen als Kranz
		var sp := Geheimtuer._teil(_rad, Vector3.ZERO, Vector3(0.34, 0.035, 0.03), rot, ebene, false)
		sp.rotation_degrees.z = w
	Geheimtuer._teil(_rad, Vector3(0, 0, -0.04), Vector3(0.05, 0.05, 0.08), rohr, ebene, false)
	# Düsenrohr unter der Decke quer über den Gang, mit Düsen nach unten
	var mitte := (a + b_) / 2.0 + Vector3(0, HOEHE + 0.25, 0)
	var quer := b_ - a
	var halter := Node3D.new()
	add_child(halter)
	halter.global_position = mitte
	halter.global_rotation = Vector3(0, atan2(-quer.z, quer.x), 0)
	Geheimtuer._teil(halter, Vector3.ZERO, Vector3(quer.length(), 0.1, 0.1), rohr, ebene, false)
	var n := maxi(int(quer.length() / 0.8), 2)
	var weiss := Gradient.new()
	weiss.set_color(0, Color(1, 1, 1, 0.55))
	weiss.set_color(1, Color(1, 1, 1, 0.0))
	for i in n:
		var x := (i + 0.5) / n * quer.length() - quer.length() / 2.0
		Geheimtuer._teil(halter, Vector3(x, -0.09, 0), Vector3(0.06, 0.1, 0.06), rot, ebene, false)
		var p := CPUParticles3D.new()
		p.emitting = false
		p.amount = 14
		p.lifetime = 0.9
		var stoff := StandardMaterial3D.new()
		stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		stoff.vertex_color_use_as_albedo = true
		stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var netz := BoxMesh.new()
		netz.size = Vector3.ONE * 0.22
		netz.material = stoff
		p.mesh = netz
		p.direction = Vector3.DOWN
		p.spread = 16.0
		p.initial_velocity_min = 2.6
		p.initial_velocity_max = 3.6
		p.gravity = Vector3(0, 1.2, 0)
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.8
		p.color_ramp = weiss
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.layers = ebene
		p.position = Vector3(x, -0.15, 0)
		halter.add_child(p)
		_wolken.append(p)
	_zischen = AudioStreamPlayer3D.new()
	_zischen.stream = Kleinklang.dampf()
	_zischen.volume_db = 0.0
	_zischen.max_distance = 35.0
	_zischen.unit_size = 5.0
	if AudioServer.get_bus_index(&"Raum") >= 0:
		_zischen.bus = &"Raum"
	halter.add_child(_zischen)
	punkt = Kaufpunkt.new()
	punkt.einrichten("Dampf ablassen", PREIS, b.get("konto"), 2.2)
	punkt.position = Vector3(0, 0, 0.3)
	punkt.pruefung = _pruefen
	punkt.benutzt.connect(ausloesen)
	add_child(punkt)
	return self


func _ready() -> void:
	set_physics_process(false)   # erst hier: beim Eintritt in den Baum schaltet Godot es wieder ein


func _pruefen(_sp: Spieler) -> String:
	var licht: Beleuchtung = bunker.get("licht") if is_instance_valid(bunker) else null
	if licht == null or not licht.strom:
		return "Kein Druck: erst den Strom einschalten"
	if _zeit < bereit_ab:
		return "Kessel baut Druck auf"
	return ""


func laeuft() -> bool:
	return _zeit < aktiv_bis


func ausloesen(_sp: Spieler = null) -> void:
	aktiv_bis = _zeit + DAUER
	bereit_ab = _zeit + DAUER + PAUSE
	_seit = TAKT
	for p in _wolken:
		p.emitting = true
	_zischen.play()
	var t := create_tween()
	t.tween_property(_rad, "rotation:z", _rad.rotation.z - TAU, 0.6)
	Tarnung.laerm(get_tree(), global_position, 18.0)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_zeit += delta
	if not laeuft():
		if _zischen.playing:
			_zischen.stop()
			for p in _wolken:
				p.emitting = false
		if _zeit >= bereit_ab:
			set_physics_process(false)
		return
	_seit += delta
	if _seit < TAKT:
		return
	_seit = 0.0
	for ziel in Wirkung.ziele(get_tree()):
		var z := ziel as Node3D
		if z == null or not _im_dampf(z.global_position):
			continue
		var brust := z.global_position + Vector3(0, 1.0, 0)
		ziel.treffer(SCHADEN, &"koerper", brust, Vector3.UP)
		verbrueht += 1
		Effekte.schadenszahl(bunker, brust, SCHADEN, false)
	var sp: Spieler = bunker.get("spieler")
	if is_instance_valid(sp) and not sp.tot and _im_dampf(sp.global_position):
		sp.schaden_nehmen(SCHADEN_SPIELER, (_a + _b) / 2.0)


## Steht der Punkt im Dampfvorhang (Strecke a–b, BREITE nach beiden Seiten, gleiche Etage)?
func _im_dampf(ort: Vector3) -> bool:
	if absf(ort.y - _a.y) > HOEHE:
		return false
	var p := Vector2(ort.x, ort.z)
	var a := Vector2(_a.x, _a.z)
	var b := Vector2(_b.x, _b.z)
	var nah := Geometry2D.get_closest_point_to_segment(p, a, b)
	return nah.distance_to(p) <= BREITE
