class_name Stromfalle
extends Node3D
## Stromfalle der Schaltwarte (Raumvorrat der Kolonie, Zahlen in Raumvorrat): ein Vorhang aus Lichtbögen zwischen zwei
## Blitzmasten. Solange er steht, verbrennt er, was durch den Streifen läuft, und hält es fest (Zombie.bremse); dem Spieler
## tut er nichts. Das Brummen lockt Zombies an (Tarnung.locken). Treffer zählen ohne Punkte. Geschaltet von der
## Schaltanlage. Schläft der Raum oder wird er weggeschaltet, geht der Strom aus.

const KUGELN: Array[float] = [0.75, 1.7, 2.65]   ## Höhe der Kupferkugeln am Modell blitzmast …
const VOR := 0.33                                 ## … und so weit stehen sie vor dem Mast
const ZUCKEN := 0.045
const BLAU := Color(0.14, 0.5, 1.0)

signal ausgegangen

var bunker: Bunker
var a := Vector3.ZERO          ## Fuß des einen Masts (Welt) …
var b := Vector3.ZERO          ## … und des anderen
var an := false
var rest := 0.0
var treffer := 0               ## Treffer seit dem Bau (Tests)

var _frei_ab := 0.0            ## Uhr der Tarnung: ab dann wieder schaltbar
var _bogen: Lichtbogen
var _schein: Array[OmniLight3D] = []
var _funken: Array[CPUParticles3D] = []
var _klang: AudioStreamPlayer3D
var _gebremst := {}            ## Instanz-Id → true
var _opfer: Array[Vector3] = []
var _takt := 0.0
var _zuck := 0.0
var _lockt := 0.0


## Zwei Masten auf dem Boden bei von und nach (Welt), die Kugeln zueinander.
func aufbauen(karte: Bunker, von: Vector3, nach: Vector3, ebene: int) -> Stromfalle:
	bunker = karte
	name = "Stromfalle"
	a = von
	b = nach
	position = (von + nach) / 2.0
	_bogen = Lichtbogen.new()
	_bogen.layers = ebene
	add_child(_bogen)
	var lang := von.distance_to(nach)
	var menge := clampi(roundi(lang / 5.0), 1, 3)
	for i in menge:
		var l := OmniLight3D.new()
		l.light_color = Color(0.55, 0.8, 1.0)
		l.omni_range = 9.0
		l.light_cull_mask = ebene | Beleuchtung.ALLGEMEIN
		l.visible = false
		add_child(l)
		l.position = von.lerp(nach, (i + 0.5) / menge) + Vector3(0, 1.8, 0) - position
		_schein.append(l)
	for ort: Vector3 in [von, nach]:
		_funken.append(_spruehen(ort + Vector3(0, 2.6, 0) - position, ebene))
	_klang = AudioStreamPlayer3D.new()
	_klang.stream = Klang.kolonie("strom")
	_klang.volume_db = -3.0
	_klang.unit_size = 5.0
	_klang.max_distance = 40.0
	_klang.position = Vector3(0, 1.6, 0)
	if AudioServer.get_bus_index(&"Raum") >= 0:
		_klang.bus = &"Raum"
	add_child(_klang)
	return self


func _ready() -> void:
	set_physics_process(an)
	set_process(an)


## Funken, die von den Kugeln regnen (ohne Schatten).
func _spruehen(ort: Vector3, ebene: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = 26
	p.lifetime = 0.8
	p.randomness = 0.6
	p.spread = 70.0
	p.direction = Vector3.DOWN
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.6
	p.gravity = Vector3(0, -8.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.03)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(1.6, 2.1, 2.6)
	q.material = m
	p.mesh = q
	p.layers = ebene
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = ort
	add_child(p)
	return p


func _uhr() -> float:
	return bunker.spieler.tarnung.uhr if bunker and is_instance_valid(bunker.spieler) else 0.0


## Sekunden, bis die Spulen abgekühlt sind (0 = schaltbar).
func kuehlt() -> float:
	return 0.0 if an else maxf(_frei_ab - _uhr(), 0.0)


func einschalten(dauer: float) -> void:
	rest = maxf(rest, dauer)
	if an or not is_inside_tree():
		return
	an = true
	_takt = 0.0
	_lockt = 0.0
	var w := bunker.schichtwechsel
	_bogen.farbe = Color(0.5, 0.16, 1.0) if w != null and w.akt >= 3 else BLAU
	for l in _schein:
		l.light_color = _bogen.farbe.lightened(0.45)
		l.visible = true
	for f in _funken:
		f.emitting = true
	_klang.play()
	Effekte.klang_bei(bunker, Klang.kolonie("strom_an"), global_position + Vector3(0, 1.6, 0), 2.0)
	set_physics_process(true)
	set_process(true)


func ausschalten() -> void:
	if not an:
		return
	an = false
	rest = 0.0
	_frei_ab = _uhr() + Raumvorrat.SCHALT_PAUSE
	for id: int in _gebremst:
		_loslassen(id)
	_gebremst.clear()
	_opfer.clear()
	_bogen.leeren()
	for l in _schein:
		l.visible = false
	for f in _funken:
		f.emitting = false
	_klang.stop()
	set_physics_process(false)
	set_process(false)
	ausgegangen.emit()


func _notification(was: int) -> void:
	if was == NOTIFICATION_DISABLED:   # Raumschlaf oder Raumtausch
		ausschalten()


## Liegt ort im Streifen zwischen den Masten?
func im_streifen(ort: Vector3) -> bool:
	if absf(ort.y - a.y) > 2.0:
		return false
	var p := Vector2(ort.x, ort.z)
	var von := Vector2(a.x, a.z)
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, von, Vector2(b.x, b.z))) < Raumvorrat.SCHALT_BREITE / 2.0


func _physics_process(delta: float) -> void:
	rest -= delta
	if rest <= 0.0:
		ausschalten()
		return
	_lockt -= delta
	if _lockt <= 0.0:
		_lockt = 3.0
		Tarnung.locken(get_tree(), global_position, Raumvorrat.SCHALT_LOCKEN)
	_takt -= delta
	if _takt > 0.0 or bunker.regie == null:
		return
	_takt = Raumvorrat.SCHALT_TAKT
	_opfer.clear()
	var normal := Wellen.leben(maxi(bunker.regie.welle, 1), bunker.regie.stufe)
	var drin := {}
	for z: Zombie in bunker.regie.lebend.duplicate():
		if not is_instance_valid(z) or z.ist_tot() or not im_streifen(z.global_position):
			continue
		var brust := z.global_position + Vector3(0, 1.1, 0)
		var id := z.get_instance_id()
		drin[id] = true
		if not z.boss:
			z.bremse = Raumvorrat.SCHALT_BREMSE
			_gebremst[id] = true
		_opfer.append(brust)
		treffer += 1
		bunker.konto.ohne_punkte = true
		var tot := z.treffer(normal * Raumvorrat.SCHALT_SCHADEN * Raumvorrat.SCHALT_TAKT, &"koerper", brust, (b - a).normalized())
		bunker.konto.ohne_punkte = false
		if tot:
			Effekte.funken(bunker, brust, Vector3.UP, 14)
			Effekte.klang_bei(bunker, Klang.resonanz_klang("blitz"), brust, -4.0, randf_range(0.8, 1.1))
	for id: int in _gebremst.keys():
		if not drin.has(id):
			_loslassen(id)
			_gebremst.erase(id)


static func _loslassen(id: int) -> void:
	var z := instance_from_id(id) as Zombie
	if is_instance_valid(z):
		z.bremse = 1.0


func _process(delta: float) -> void:
	_zuck -= delta
	if _zuck > 0.0:
		return
	_zuck = ZUCKEN
	var quer := (b - a).normalized()
	var strecken := []
	for h in KUGELN:
		var von := a + quer * VOR + Vector3(0, h, 0)
		var nach := b - quer * VOR + Vector3(0, h, 0)
		strecken.append([von, nach, 0.15 * sqrt(von.distance_to(nach)), 0.032])
		if randf() < 0.35:   # Nebenast in den Boden
			var u := randf_range(0.1, 0.9)
			var fuss := a.lerp(b, u) + Vector3(randf_range(-0.6, 0.6), 0.03, randf_range(-0.6, 0.6))
			strecken.append([von.lerp(nach, u), fuss, 0.16, 0.016])
	for i in KUGELN.size() - 1:   # Überschläge von Draht zu Draht: So wird es ein Vorhang
		for k in ceili(a.distance_to(b) / 6.0):
			if randf() < 0.55:
				var u := randf_range(0.06, 0.94)
				var fuss := a.lerp(b, u)
				strecken.append([fuss + Vector3(0, KUGELN[i], 0), a.lerp(b, clampf(u + randf_range(-0.05, 0.05), 0.04, 0.96)) + Vector3(0, KUGELN[i + 1], 0), 0.2, 0.018])
	for o in _opfer.slice(0, 6):
		var u := clampf((o - a).dot(quer) / a.distance_to(b), 0.05, 0.95)
		strecken.append([a.lerp(b, u) + Vector3(0, 2.6, 0), o + Vector3(randf_range(-0.2, 0.2), randf_range(-0.7, 0.5), randf_range(-0.2, 0.2)), 0.2, 0.026])
	_bogen.strecken = strecken
	_bogen.zucken()
	for l in _schein:
		l.light_energy = randf_range(1.6, 4.2)
