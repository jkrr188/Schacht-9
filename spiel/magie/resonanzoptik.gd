class_name ResonanzOptik
extends Node3D
## Aussehen einer Resonanzwaffe in der Hand und in der Vorschau des Waffeneditors. Jede Resonanz hat ihr eigenes Bauteil
## an der linken Seite (die man in der Hand sieht) oder um den Lauf: Singularität einen schwarzen Kern in Ringen,
## Überspannung zwei Spulen mit Funkenbögen, Echo nachziehende Geisterbilder der Waffe, Kristallsaat Kristalle aus dem Lauf,
## Seelenfaden pochende Adern und ein Herz, Zeitriss tickende Uhrringe. Stufe I voll ausgebaut, Stufe II dazu Lichtschein,
## Teilchen; dazu wächst der Befall über die ganze Waffe (magie/befall.gd). Beim Schuss: Mündungsring, Schussspur (Schussspur) und eine eigene Klangschicht.
## Waffe._resonanz_zeigen baut es (Kind von _resonanzbahn), Waffe._schuss_strahlen ruft schuss() mit dem Treffpunkt.

var art := ""
var stufe := 0                          ## Form 1 oder 2 (Bauteil aus Blender)
var grad := 1                           ## Waffenstufe I bis X: Glut, Licht, Spur und Mündungsring wachsen mit
var _a := 2                             ## Ausbau der Bauteile: 2 = Stufe I, 3 = Stufe II (voll mit Licht und Teilchen)
var farbe := Color.WHITE
var _waffe: Waffe
var _aufsatz: Node3D
var _zeit := 0.0
var _stoss := 0.0                       ## nach einem Schuss kurz 1: Bauteil und Licht flackern auf
var _schuesse := 0
var _klang: AudioStreamPlayer
var _licht: OmniLight3D
var _licht_kraft := 0.0
var _drehen: Array[Dictionary] = []     ## {knoten, achse, tempo}: drehen sich gleichmäßig
var _ticken: Array[Dictionary] = []     ## Zeitriss: {knoten, tempo, schritt} drehen sich ruckweise wie ein Zeiger
var _boegen: Array[Node3D] = []         ## Überspannung: Funkenbögen, die zufällig aufblitzen
var _geister: Array[Dictionary] = []    ## Echo: {knoten, nachzug, versatz}
var _wellen: Array[Dictionary] = []     ## Echo: Ringe, die von der Mündung weglaufen {knoten, stoff, phase}
var _puls: Array[BaseMaterial3D] = []   ## Kristall und Seelenfaden: Stoffe, deren Leuchten pulsiert
var _rohr: ShaderMaterial               ## Stoff des Resonators: Stahl wie die Waffe, in den Röhren Plasma (Uniform glut)
var _herz: Node3D
var _geister_bereit := false
var _glut: ShaderMaterial               ## der Befall auf der Waffe (Befall.an_waffe), flammt beim Schuss auf
var _wachstum := -1.0                   ## Aufstieg: 0…1, der Befall frisst sich von der alten Stufe weiter (-1 = steht)
var _wuchs_alt := 0.0
var _schuetze: Node3D                   ## Echo II: Geisterbild neben der Waffe, aus dem die Echos kommen
var _schuetze_stoss := 0.0

const BAUTEILE := "res://assets/resonanz/"   ## Bauteile aus Blender (blender/resonatoren.py), Einheitsgröße
const WACHSEN := 1.7                    ## Sekunden, die der Befall nach einem Aufstieg weiterwächst
const KRISTALLE := ["kristall_a", "kristall_b", "kristall_c"]

static var _netze := {}                 ## Name → Netz eines Bauteils (einmal geladen)
var _kristalle_gesetzt := 0


## Lässt die Resonanz als Befall über das Modell wachsen (magie/befall.gd), vom Resonator an der linken Seite aus. grad: Waffenstufe I
## bis X, skala: Meter je Einheit des Modells. Auch für die Vorschau in Kammer und Rüstwerk.
static func glut_anlegen(modell: Node3D, resonanz: String, waffenstufe: int, skala: float, staerke := 1.0, f := Color(0, 0, 0, 0)) -> ShaderMaterial:
	var box := Bau.umriss(modell)
	# Modelle zeigen mit der Mündung nach +x, links ist −z: Der Resonator sitzt vor der Mitte an der linken Seite
	var quelle := box.position + box.size * Vector3(0.66, 0.62, 0.0)
	var stoff := Befall.an_waffe(modell, resonanz, waffenstufe, skala, quelle, f)
	stoff.set_shader_parameter("staerke", staerke)
	return stoff


static func glut_entfernen(modell: Node) -> void:
	Befall.ab_waffe(modell)


## Befall an die Waffe in der Hand (nach einrichten, damit die Geisterbilder des Echos ihn nicht mitnehmen).
func glut_an(modell: Node3D, skala: float) -> void:
	_glut = glut_anlegen(modell, art, grad, skala)


## Aufstieg: Der Befall steht noch wie auf der alten Stufe und frisst sich weiter, sobald man die Waffe wieder in der Hand hat.
func wachsen(alt: int) -> void:
	if _glut == null or alt >= grad:
		return
	_wuchs_alt = Befall.WUCHS_WAFFE[clampi(alt, 0, Resonanz.GRADE)]
	_wachstum = 0.0
	_glut.set_shader_parameter("wuchs", _wuchs_alt)


## w: die Waffe, quer: halbe Breite des Modells (Meter, im Halter).
func einrichten(w: Waffe, quer: float) -> void:
	_waffe = w
	art = w.resonanz
	stufe = clampi(w.resonanz_stufe, 1, Resonanz.STUFEN)
	grad = maxi(w.resonanz_grad(), 1)
	_a = stufe + 1
	farbe = Resonanz.farbe_von(art)
	var g: float = [0.75, 1.0, 1.25][_a - 1] * clampf(0.75 + w._vorn, 0.9, 1.2)
	var z := RandomNumberGenerator.new()
	z.seed = hash(w.daten.name + art)     # jede Waffe sieht mit derselben Resonanz immer gleich aus
	var mitte := Vector3(-(quer + 0.02 * g), w._muendung_y, -w._vorn * 0.55)
	# Nur die aktive Resonanz laden. Der Grundkörper bleibt einschließlich Lackierung erhalten.
	var pfad := Waffenoptik.BUNKERSTAHL + "%s_%s_%d.glb" % [Arsenal.kennung(w.daten), art, stufe]
	if not w.relikt.is_empty():
		# Die Reliktgeometrie enthält ihren eigenen Resonator.
		if art == "echo":
			mitte = _echo(w, g)
	elif ResourceLoader.exists(pfad):
		_aufsatz = (load(pfad) as PackedScene).instantiate() as Node3D
		_aufsatz.rotation.y = PI / 2
		_aufsatz.scale = Vector3.ONE * w.daten.skala
		add_child(_aufsatz)
		for netz: MeshInstance3D in _aufsatz.find_children("*", "MeshInstance3D", true, false):
			# Godot stellt den Dateinamen vor den Bauteilnamen aus Blender.
			netz.mesh.resource_name = netz.mesh.resource_name.trim_prefix(pfad.get_file().get_basename() + "_")
			if _rohr == null:
				_rohr = Waffenoptik.resonatorstoff(farbe)
			netz.material_override = _rohr
		if art == "echo":
			mitte = _echo(w, g)
	else:
		match art:
			"singularitaet":
				mitte = _kern(w, quer, g)
			"ueberspannung":
				mitte = _spulen(w, quer, g, z)
			"echo":
				mitte = _echo(w, g)
			"kristallsaat":
				mitte = _kristalle(w, quer, g, z)
			"seelenfaden":
				mitte = _adern(w, quer, g, z)
			"zeitriss":
				mitte = _uhrringe(w, quer, g)
	if _a >= 3:
		_licht = OmniLight3D.new()
		_licht.light_color = farbe
		_licht.omni_range = 0.5
		_licht.omni_attenuation = 0.8
		_licht.light_cull_mask = Waffe.EBENE_WAFFE
		_licht_kraft = 0.05 * (1.0 + (Resonanz.pracht(grad) - 2.0) * 0.5)   # streift nur Stahl und Handschuh, X etwa doppelt
		_licht.light_energy = _licht_kraft
		_licht.shadow_enabled = false
		_licht.position = mitte + Vector3(-0.07, 0.05, 0)
		add_child(_licht)
	_klang = AudioStreamPlayer.new()
	_klang.stream = Klang.resonanz_klang("schuss_" + art)
	add_child(_klang)
	for n in find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).layers = Waffe.EBENE_WAFFE
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	if _aufsatz:
		var t_visier := ease(_waffe.zielen, -2.0)
		_aufsatz.scale = Vector3.ONE.lerp(Vector3(0.73, 0.49, 0.69), t_visier) * _waffe.daten.skala
		_aufsatz.position = Vector3(0, 0.026 * _waffe.daten.skala, -0.27 * _waffe._vorn) * t_visier
	_zeit += delta
	_stoss = move_toward(_stoss, 0.0, delta * 5.0)
	var schub := 1.0 + _stoss * 2.5
	for d: Dictionary in _drehen:
		(d.knoten as Node3D).rotate_object_local(d.achse, float(d.tempo) * schub * delta)
	for d: Dictionary in _ticken:
		var t := _zeit * float(d.tempo)
		(d.knoten as Node3D).rotation.y = (floor(t) + ease(fposmod(t, 1.0), 0.15)) * float(d.schritt)
	if not _boegen.is_empty():
		var chance: float = [0.06, 0.12, 0.22][_a - 1] + _stoss * 0.6
		for b in _boegen:
			b.visible = randf() < chance
	if not _geister.is_empty():
		_geister_folgen(delta)
	for d: Dictionary in _wellen:
		var p := fposmod(_zeit * 0.9 + float(d.phase), 1.0)
		(d.knoten as Node3D).scale = Vector3.ONE * (0.6 + p * 1.6)
		(d.stoff as StandardMaterial3D).albedo_color.a = (1.0 - p) * 0.8
	if not _puls.is_empty():
		var p: float = _herzschlag(_zeit) if art == "seelenfaden" else 0.5 + 0.5 * sin(_zeit * 3.2)
		for s in _puls:
			if s.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and s.blend_mode == BaseMaterial3D.BLEND_MODE_ADD:
				s.albedo_color.a = clampf(0.35 + p * 0.65 + _stoss * 0.4, 0.0, 1.0)
			else:
				s.emission_energy_multiplier = 0.8 + p * 1.6 + _stoss * 2.0
		if _herz:
			_herz.scale = Vector3.ONE * (1.0 + p * 0.28)
	if _rohr:
		var p: float = _herzschlag(_zeit) if art == "seelenfaden" else 0.5 + 0.5 * sin(_zeit * 2.4)
		_rohr.set_shader_parameter("glut", 0.75 + 0.05 * grad + 0.45 * p + 2.2 * _stoss)
	if _glut:
		var drang := 0.0
		if _wachstum >= 0.0 and _waffe._zieh <= 0.3 and is_visible_in_tree():
			_wachstum += delta / WACHSEN
			drang = sin(clampf(_wachstum, 0.0, 1.0) * PI)
			var neu: float = Befall.WUCHS_WAFFE[grad]   # über das Ziel hinaus und zurück, wie etwas Lebendiges
			_glut.set_shader_parameter("wuchs", lerpf(_wuchs_alt, neu, ease(clampf(_wachstum, 0.0, 1.0), -2.2)) + 0.07 * drang)
			if _wachstum >= 1.0:
				_wachstum = -1.0
				_glut.set_shader_parameter("wuchs", neu)
		_glut.set_shader_parameter("stoss", maxf(_stoss, 0.8 * drang))
	if _licht:
		var flackern := randf_range(0.6, 1.3) if art == "ueberspannung" else 1.0
		if art == "seelenfaden":
			flackern = 0.5 + _herzschlag(_zeit)
		_licht.light_energy = _licht_kraft * flackern * (1.0 + _stoss * 3.0)


## Nach jedem Schuss mit dem Treffpunkt (oder dem Ende der Schusslinie). Schnelle Waffen zeichnen nicht jeden Schuss.
func schuss(ende: Vector3) -> void:
	_schuesse += 1
	_stoss = 1.0
	if (_schuesse - 1) % Schussspur.takt(_waffe.werte.feuerrate) != 0 or not is_inside_tree():
		return
	var welt := get_tree().current_scene
	var von := _waffe._muendung.global_position
	Schussspur.zeichnen(welt, art, grad, von, ende, farbe)
	Schussspur.muendungsring(welt, von, (ende - von).normalized(), farbe, grad)
	_klang.pitch_scale = randf_range(0.94, 1.06)
	_klang.volume_db = [-15.0, -12.0, -9.0][_a - 1] + (-4.0 if _waffe.gedaempft() else 0.0)
	_klang.play()


# --- Singularität: schwarzer Kern in Ringen, mit Scheibe, Stufe II mit Sog-Teilchen ---------------------

func _kern(w: Waffe, quer: float, g: float) -> Vector3:
	var halter := Node3D.new()
	halter.position = Vector3(-(quer + 0.026 * g), w._muendung_y + 0.006, -w._vorn * 0.55)
	add_child(halter)
	halter.add_child(Wirkung._kugel(0.0105 * g, Color(0.0, 0.0, 0.0), false))
	var hof := Wirkung._kugel(0.016 * g, farbe, true)
	var hof_stoff := ShaderMaterial.new()        # Hof nur am Rand, damit der Kern schwarz bleibt
	hof_stoff.shader = preload("res://magie/geist.gdshader")
	hof_stoff.set_shader_parameter("farbe", farbe)
	hof_stoff.set_shader_parameter("kern", 0.0)
	hof_stoff.set_shader_parameter("staerke", 0.9)
	(hof.mesh as SphereMesh).material = hof_stoff
	halter.add_child(hof)
	var ringe := _a + 1
	for i in ringe:
		var ring := _ring("kardan", 0.019 * g + i * 0.0032, {"metall": _messing(), "leucht": Wirkung._leucht(farbe.lightened(0.15 * i), 0.9)})
		ring.rotation = Vector3(0.9 * i + 0.4, 0.7 * i, 0.3)
		halter.add_child(ring)
		_drehen.append({"knoten": ring, "achse": Vector3(0.2 * i, 1.0, 0.1).normalized(), "tempo": 6.0 - i * 1.6})
	if _a >= 2:
		var scheibe := _torus(0.016 * g, 0.006 * g, Wirkung._leucht(farbe.darkened(0.2), 0.4))
		scheibe.scale = Vector3(1.0, 0.12, 1.0)
		scheibe.rotation.x = 0.35
		halter.add_child(scheibe)
	if _a >= 3:
		var sog := _teilchen(24, 0.45, 0.0016 * g, Wirkung._leucht(farbe.lightened(0.3), 1.0))
		sog.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE
		sog.emission_sphere_radius = 0.045 * g
		sog.radial_accel_min = -0.32
		sog.radial_accel_max = -0.22
		sog.tangential_accel_min = 0.12
		sog.tangential_accel_max = 0.2
		halter.add_child(sog)
	return halter.position


# --- Überspannung: zwei Spulen an den Seiten, Funkenbögen zur Mündung -----------------------------------------------

func _spulen(w: Waffe, quer: float, g: float, z: RandomNumberGenerator) -> Vector3:
	var laenge := clampf(w._vorn * 0.34, 0.045, 0.11)
	var hinten := -w._vorn * 0.42
	var metall := StandardMaterial3D.new()
	metall.albedo_color = Color(0.12, 0.13, 0.15)
	metall.metallic = 0.9
	metall.roughness = 0.3
	var wicklung := Wirkung._leucht(farbe, 0.95)
	var spitzen: Array[Vector3] = []
	for seite in [-1.0, 1.0]:
		var spule := Node3D.new()
		spule.position = Vector3(seite * (quer + 0.0075 * g), w._muendung_y - 0.002, hinten - laenge * 0.5)
		add_child(spule)
		# Isolator mit Keramikscheiben, glimmender Kupferwendel und Polkugel vorn (Modell längs x, Pol auf +x → −z)
		var koerper := _bauteil("spule", {"metall": metall, "keramik": _keramik(), "leucht": wicklung})
		koerper.rotation.y = PI / 2
		koerper.scale = Vector3(laenge, 0.045 * g, 0.045 * g)
		spule.add_child(koerper)
		var spitze := Node3D.new()
		spitze.position.z = -laenge * 0.5 - 0.002
		spule.add_child(spitze)
		spitzen.append(spule.position + Vector3(0, 0, -laenge * 0.5 - 0.002))
		if _a >= 3:
			var funken := _teilchen(6, 0.3, 0.0012, Wirkung._leucht(farbe.lightened(0.4), 1.0))
			funken.position = spitze.position
			funken.local_coords = false
			funken.direction = Vector3.UP
			funken.spread = 70.0
			funken.initial_velocity_min = 0.15
			funken.initial_velocity_max = 0.4
			funken.gravity = Vector3(0, -1.2, 0)
			spule.add_child(funken)
	var muendung := w._muendung.position + Vector3(0, 0, 0.01)
	var paare := [[spitzen[0], muendung], [spitzen[1], muendung], [spitzen[0], spitzen[1]]]
	var stoff := Wirkung._leucht(farbe.lightened(0.35), 1.0)
	for i in 2 + _a * 2:
		var paar: Array = paare[i % paare.size()]
		var a: Vector3 = paar[0]
		var b: Vector3 = paar[1]
		if i % paare.size() == 2:
			b = (a + b) * 0.5 + Vector3(0, -0.012 * g, 0)   # unter dem Lauf durch
		var punkte := Schussspur.zickzack(a, b, 5, 0.0035 * g, z)
		var bogen := MeshInstance3D.new()
		bogen.mesh = Schussspur.rohr(punkte, 0.0006 * g, stoff)
		bogen.visible = false
		add_child(bogen)
		_boegen.append(bogen)
	return (spitzen[0] + spitzen[1]) * 0.5


# --- Echo: Geisterbilder der Waffe, die jeder Bewegung nachziehen, dazu Schallringe an der Mündung --------------------

func _echo(w: Waffe, g: float) -> Vector3:
	var anzahl := 1 if _a < 3 else 2
	for i in anzahl:
		var bild: Node3D = w._modell.duplicate()
		var stoff := ShaderMaterial.new()
		stoff.shader = preload("res://magie/geist.gdshader")
		stoff.set_shader_parameter("farbe", farbe)
		stoff.set_shader_parameter("staerke", 0.2 if i == 1 else [0.1, 0.14, 0.17][_a - 1])
		stoff.set_shader_parameter("kern", 0.12 if i == 1 else 0.0)
		stoff.set_shader_parameter("streifen", 1.0)
		for netz in bild.find_children("*", "MeshInstance3D", true, false):
			(netz as MeshInstance3D).material_override = stoff
		bild.top_level = true
		bild.visible = false     # erst sichtbar, wenn es an der Waffe sitzt (_geister_folgen)
		add_child(bild)
		if i == 1:
			# Stufe II: der Geisterschütze schwebt vor und über der Waffe (deckt sie nicht zu, beim Zielen weg), zieht träge
			# nach und feuert die Echos
			_schuetze = bild
			_geister.append({"knoten": bild, "nachzug": 5.0, "versatz": Vector3(-0.05, 0.08, -0.08), "schuetze": true})
		else:
			_geister.append({"knoten": bild, "nachzug": 9.0, "versatz": Vector3(-0.007, 0.005, 0.01)})
	if _a >= 2:
		for i in _a - 1:
			var stoff := Wirkung._leucht(farbe, 0.8)
			var ring := _torus(0.011 * g, 0.0007 * g, stoff)
			ring.rotation.x = PI / 2
			ring.position = w._muendung.position + Vector3(0, 0, 0.012)
			add_child(ring)
			_wellen.append({"knoten": ring, "stoff": stoff, "phase": float(i) / (_a - 1)})
	return Vector3(-0.03, w._muendung_y, -w._vorn * 0.5)


func _geister_folgen(delta: float) -> void:
	var vorlage := _waffe._modell
	if not is_instance_valid(vorlage) or not vorlage.is_inside_tree():
		return
	_schuetze_stoss = move_toward(_schuetze_stoss, 0.0, delta * 6.0)
	for d: Dictionary in _geister:
		var bild: Node3D = d.knoten
		var ziel := vorlage.global_transform
		ziel.origin += _waffe._halter.global_basis * (d.versatz as Vector3)
		if d.get("schuetze", false):
			if _waffe.zielen > 0.5:
				bild.visible = false   # beim Zielen nicht im Bild
				continue
			ziel.origin += _waffe._halter.global_basis * Vector3(0, 0.01, 0.05) * _schuetze_stoss
		if not _geister_bereit or bild.global_position.distance_to(ziel.origin) > 0.25:
			bild.global_transform = ziel
			bild.visible = true
		else:
			bild.global_transform = bild.global_transform.interpolate_with(ziel, 1.0 - exp(-delta * float(d.nachzug)))
		if randf() < 0.04 + _stoss * 0.3:
			bild.global_position += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.003
	_geister_bereit = true


# --- Kristallsaat: Kristalle wachsen aus Lauf und Seite, Stufe II mit kreisenden Splittern ---------------------------

func _kristalle(w: Waffe, quer: float, g: float, z: RandomNumberGenerator) -> Vector3:
	var stoff := StandardMaterial3D.new()
	stoff.albedo_color = Color(farbe.r * 0.3, farbe.g * 0.5, farbe.b * 0.35, 0.82)
	stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stoff.metallic = 0.3
	stoff.roughness = 0.06
	stoff.emission_enabled = true
	stoff.emission = farbe
	stoff.emission_energy_multiplier = 1.4
	stoff.rim_enabled = true
	stoff.rim = 0.8
	_puls.append(stoff)
	var anzahl: int = [4, 7, 11][_a - 1]
	for i in anzahl:
		var t := float(i) / anzahl
		var unten := i % 4 == 3
		var basis := Vector3(-quer * 0.7, w._muendung_y + (-0.008 if unten else z.randf_range(-0.004, 0.01)), lerpf(-w._vorn * 0.3, -w._vorn * 0.9, t))
		var raus := Vector3(-1.0, -0.7 if unten else z.randf_range(0.2, 1.1), z.randf_range(-0.5, 0.4)).normalized()
		var spitze := _spitze(z.randf_range(0.0028, 0.0055) * g, z.randf_range(0.013, 0.03) * g, stoff, raus)
		spitze.position = basis
		add_child(spitze)
	if _a >= 3:
		var kreis := Node3D.new()
		kreis.position = Vector3(0, w._muendung_y, -w._vorn * 0.82)
		add_child(kreis)
		for i in 3:
			var winkel := TAU * i / 3.0
			var splitter := _spitze(0.0022 * g, 0.011 * g, stoff, Vector3(cos(winkel), sin(winkel), 0.3).normalized())
			splitter.position = Vector3(cos(winkel), sin(winkel), 0) * (quer + 0.016 * g)
			kreis.add_child(splitter)
		_drehen.append({"knoten": kreis, "achse": Vector3.BACK, "tempo": 2.4})
		var glitzer := _teilchen(10, 0.6, 0.0014, Wirkung._leucht(farbe.lightened(0.5), 1.0))
		glitzer.position = Vector3(-quer, w._muendung_y + 0.006, -w._vorn * 0.6)
		glitzer.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		glitzer.emission_box_extents = Vector3(0.006, 0.01, w._vorn * 0.3)
		add_child(glitzer)
	return Vector3(-quer - 0.02, w._muendung_y, -w._vorn * 0.6)


# --- Seelenfaden: rote Adern an der Seite, pochend im Herzschlag; Stufe II mit Herz und Tropfen ---------------------

func _adern(w: Waffe, quer: float, g: float, z: RandomNumberGenerator) -> Vector3:
	var stoff := Wirkung._leucht(farbe, 0.9)
	_puls.append(stoff)
	var adern := _a
	for a in adern:
		var punkte: Array[Vector3] = []
		var hoehe := w._muendung_y - 0.006 + a * 0.007
		var schritte := 14
		for i in schritte + 1:
			var t := float(i) / schritte
			var welle := sin(t * TAU * 2.2 + a * 1.7) * 0.0035 * g
			punkte.append(Vector3(-(quer + 0.0012 + a * 0.0006), hoehe + welle, lerpf(-w._vorn * 0.06, -w._vorn * (0.86 - a * 0.1), t)))
		var rohr := MeshInstance3D.new()
		rohr.mesh = Schussspur.rohr(punkte, (0.0012 + 0.0004 * _a) * g, stoff)
		add_child(rohr)
		# kleine Abzweige
		for i in _a:
			var von: Vector3 = punkte[z.randi_range(3, schritte - 3)]
			var nach := von + Vector3(-0.001, z.randf_range(-0.012, 0.012), z.randf_range(-0.012, 0.012)) * g
			var ast := MeshInstance3D.new()
			ast.mesh = Schussspur.rohr([von, (von + nach) * 0.5 + Vector3(0, 0.002, 0), nach], 0.0008 * g, stoff)
			add_child(ast)
	if _a >= 3:
		_herz = Node3D.new()
		_herz.position = Vector3(-(quer + 0.011 * g), w._muendung_y - 0.012, -w._vorn * 0.2)
		add_child(_herz)
		_herz.add_child(Wirkung._kugel(0.0062 * g, Color(0.25, 0.0, 0.02), false))
		var huelle := Wirkung._kugel(0.0085 * g, farbe, true)
		var huell_stoff := Wirkung._leucht(farbe, 0.5)
		(huelle.mesh as SphereMesh).material = huell_stoff
		_puls.append(huell_stoff)
		_herz.add_child(huelle)
		var tropfen := _teilchen(5, 0.9, 0.0022, Wirkung._leucht(farbe, 1.0))
		tropfen.local_coords = false
		tropfen.gravity = Vector3(0, -5.0, 0)
		tropfen.explosiveness = 0.0
		tropfen.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		tropfen.emission_box_extents = Vector3(0.002, 0.002, w._vorn * 0.3)
		tropfen.position = Vector3(-(quer + 0.002), w._muendung_y - 0.01, -w._vorn * 0.5)
		add_child(tropfen)
		return _herz.position
	return Vector3(-quer - 0.02, w._muendung_y, -w._vorn * 0.5)


## Echo: Ort, von dem ein Echo startet. Stufe II aus der Mündung des Geisterschützen (feuern: er ruckt und blitzt).
func echo_ursprung(feuern := false) -> Vector3:
	var muendung := _waffe._muendung.global_position
	if _schuetze == null or not _schuetze.visible or not is_instance_valid(_waffe._modell):
		return muendung
	var ort := muendung + (_schuetze.global_position - _waffe._modell.global_position)
	if feuern:
		_schuetze_stoss = 1.0
		if is_inside_tree():
			Schussspur.muendungsring(get_tree().current_scene, ort, -_waffe._halter.global_basis.z, farbe, grad)
	return ort


static func _herzschlag(t: float) -> float:
	var p := fmod(t, 1.05)
	return exp(-pow(p / 0.07, 2.0)) + 0.7 * exp(-pow((p - 0.24) / 0.07, 2.0))


# --- Zeitriss: goldene Uhrringe um den Lauf, die ruckweise ticken; Stufe II mit Goldstaub -----------------------------

func _uhrringe(w: Waffe, quer: float, g: float) -> Vector3:
	var stoff := Wirkung._leucht(farbe, 0.95)
	var strich := Wirkung._leucht(farbe.lightened(0.3), 1.0)
	var orte := [0.58, 0.74, 0.42]
	for i in _a:
		var r := maxf(quer, 0.013) + 0.009 * g + i * 0.004
		var halter := Node3D.new()
		halter.position = Vector3(0, w._muendung_y, -w._vorn * float(orte[i]))
		halter.rotation.x = PI / 2      # Ringebene quer zum Lauf
		add_child(halter)
		var dreh := Node3D.new()
		halter.add_child(dreh)
		# Zahnkranz mit Zifferblatt-Strichen (Achse x im Modell → y im Halter, um die dreh tickt)
		var kranz := _bauteil("zahnrad", {"metall": _messing(), "leucht": stoff if i % 2 == 0 else strich})
		kranz.rotation.z = PI / 2
		kranz.scale = Vector3.ONE * r
		dreh.add_child(kranz)
		_ticken.append({"knoten": dreh, "tempo": 1.6 + i * 0.7, "schritt": (TAU / 12.0) * (1.0 if i % 2 == 0 else -1.0)})
	if _a >= 3:
		var staub := _teilchen(14, 1.4, 0.0013, Wirkung._leucht(farbe.lightened(0.2), 1.0))
		staub.local_coords = false
		staub.explosiveness = 0.0
		staub.gravity = Vector3(0, 0.05, 0)
		staub.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		staub.emission_box_extents = Vector3(0.02, 0.012, w._vorn * 0.3)
		staub.position = Vector3(0, w._muendung_y, -w._vorn * 0.6)
		add_child(staub)
	return Vector3(-quer - 0.02, w._muendung_y, -w._vorn * 0.6)


# --- Bausteine ----------------------------------------------------------------------------------------------------

## Bauteil aus Blender: eigene Kopie des Netzes, jede Fläche bekommt den Stoff ihres Namens (stoffe: Name → Stoff).
## Die Stoffe hängen am Netz, nicht an der Instanz (wie bei den Formen aus Code).
func _bauteil(name: String, stoffe: Dictionary) -> MeshInstance3D:
	if not _netze.has(name):
		var szene := (load(BAUTEILE + name + ".glb") as PackedScene).instantiate()
		_netze[name] = (szene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		szene.free()
	var vorlage: Mesh = _netze[name]
	var netz := vorlage.duplicate() as Mesh
	for i in netz.get_surface_count():
		var alt := vorlage.surface_get_material(i)
		var stoff: Material = stoffe.get(alt.resource_name if alt else "", stoffe.values()[0])
		netz.surface_set_material(i, stoff)
	var m := MeshInstance3D.new()
	m.mesh = netz
	return m


## Ring (Kardan) mit Achse y wie ein TorusMesh, Radius in Metern.
func _ring(name: String, radius: float, stoffe: Dictionary) -> Node3D:
	var halter := Node3D.new()
	var m := _bauteil(name, stoffe)
	m.rotation.z = PI / 2
	m.scale = Vector3.ONE * radius
	halter.add_child(m)
	return halter


func _messing() -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(0.3, 0.23, 0.12)
	s.metallic = 0.9
	s.roughness = 0.38
	s.rim_enabled = true
	s.rim = 0.3
	return s


func _keramik() -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(0.5, 0.47, 0.42)
	s.roughness = 0.3
	s.metallic_specular = 0.7
	return s


func _bruch() -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(farbe.r * 0.12, farbe.g * 0.14, farbe.b * 0.13)
	s.roughness = 0.8
	return s


func _torus(radius: float, dicke: float, stoff: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = radius - dicke
	t.outer_radius = radius + dicke
	t.rings = 28
	t.ring_segments = 6
	t.material = stoff
	m.mesh = t
	return m


## Kristallgruppe (Blender), die von ihrem Fuß aus in Richtung raus wächst.
func _spitze(breite: float, laenge: float, stoff: Material, raus: Vector3) -> Node3D:
	var fuss := Node3D.new()
	var m := _bauteil(KRISTALLE[_kristalle_gesetzt % KRISTALLE.size()], {"kristall": stoff, "metall": _bruch()})
	_kristalle_gesetzt += 1
	m.scale = Vector3(breite * 2.5, laenge, breite * 2.5)
	m.rotation.y = _kristalle_gesetzt * 1.3
	fuss.add_child(m)
	fuss.basis = Schussspur.basis_zu(raus)
	return fuss


func _teilchen(menge: int, dauer: float, groesse: float, stoff: Material) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = menge
	p.lifetime = dauer
	p.local_coords = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE * groesse
	box.material = stoff
	p.mesh = box
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.0
	p.initial_velocity_max = 0.01
	p.emitting = true
	return p
