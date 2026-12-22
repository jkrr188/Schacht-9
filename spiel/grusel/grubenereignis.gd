class_name Grubenereignis
extends Node3D
## Ein Ereignis der lebendigen Grube (grusel/grubengrusel.gd schickt sie, Zahlen in Grusel):
##   steinschlag     es rieselt von der Firste, dann fallen Brocken: Schaden für alles darunter, weithin zu hören
##   grubengas       eine gelbgrüne Wolke kriecht aus einer Kluft: Sie zehrt, und ein Funke (Schuss hinein, Granate)
##                   lässt sie verpuffen – mit allem, was darin steht
##   kristallsingen  ein Kristall beginnt zu singen: Zombies in der Nähe taumeln benommen zu ihm hin und bleiben vor
##                   ihm stehen
##   wasser          am Kratergrund steigt das Wasser: Alle waten nur noch langsam
## Hängt direkt an der Map und schläft nicht mit einem Bereich; zeichnet wie die Zombies auf der Ebene aller Lampen.

signal vorbei(ereignis: Grubenereignis)

const GAS_FARBE := Color(0.72, 0.78, 0.22)
const KRISTALL_FARBE := Color(0.45, 0.92, 1.0)
const WASSER_FARBE := Color(0.05, 0.2, 0.24)
const GAS_SPIELER := 45.0          ## so viel bekommt ein Spieler in der Verpuffung ab
const BROCKEN := 6
const FALLHOEHE := 5.0             ## von so hoch fallen die Brocken höchstens (niedriger, wo die Firste tiefer hängt)
const LIEGEN := 26.0               ## so lange bleiben die Brocken liegen

static var wolken: Array[Grubenereignis] = []   ## Gaswolken, die gerade stehen (Granate.druckwelle zündet sie über funke)

var art := ""
var bunker: Bunker
var spieler := Callable()          ## liefert alle Spieler (Koop)
var ort := Vector3.ZERO
var zeit := 0.0
var gefallen := false              ## Steinschlag: Die Brocken sind unten
var gezuendet := false             ## Grubengas: verpufft
var pegel := 0.0                   ## Wasser: Höhe über dem Kratergrund
var kristall := {}                 ## Kristallsingen: {ort, schein, energie} aus bunker.anker.kristalle
var hoehe := FALLHOEHE             ## Steinschlag: Höhe der Firste über dem Boden
var _takt := 0.0
var _ende := false
var _klang: AudioStreamPlayer3D
var _licht: OmniLight3D
var _wolke: CPUParticles3D
var _wasser: MeshInstance3D
var _gebremst: Array[Zombie] = []
var _zufall := RandomNumberGenerator.new()


static func neu(b: Bunker, art_: String, wo: Vector3, wer: Callable, daten := {}) -> Grubenereignis:
	var e := Grubenereignis.new()
	e.art = art_
	e.bunker = b
	e.spieler = wer
	e.kristall = daten
	e.hoehe = minf(float(daten.get("hoehe", FALLHOEHE)) - 0.25, FALLHOEHE)
	b.add_child(e)
	e.global_position = wo
	e.ort = wo
	e._beginnen()
	return e


## Ein Funke am Ort (Explosion mit diesem Umkreis): zündet jede Gaswolke, die er erreicht.
static func funke(wo: Vector3, weite: float) -> void:
	for w in wolken.duplicate():
		if is_instance_valid(w) and not w.gezuendet and w.ort.distance_to(wo) < weite + Grusel.GAS_WEITE:
			w.zuenden()


func _ready() -> void:
	_zufall.randomize()


func _exit_tree() -> void:
	wolken.erase(self)
	_bremsen_loesen()
	if art == "wasser" and spieler.is_valid():
		for sp: Spieler in spieler.call():
			if is_instance_valid(sp):
				sp.tempo_faktor = 1.0


func _beginnen() -> void:
	match art:
		"steinschlag":
			_ton("rieseln", 2.0, false)
			_klang.position.y = 2.4
			_staub_rieselt()
			_ansage("Es rieselt von der Firste", Color(1.0, 0.85, 0.5))
		"grubengas":
			wolken.append(self)
			_ton("gas", -4.0, true)
			_klang.position.y = 0.4
			_gaswolke()
			_schein(GAS_FARBE, 0.7, Grusel.GAS_WEITE + 2.0, 0.9)
			_ansage("Grubengas · ein Funke genügt", Color(0.86, 0.92, 0.4))
			for sp: Spieler in spieler.call():
				if is_instance_valid(sp):
					_zuhoeren(sp.waffe, sp)
					if sp.arsenal:
						sp.arsenal.gewechselt.connect(_zuhoeren.bind(sp))   # auch die Waffe, zu der man mitten im Gas wechselt
		"kristallsingen":
			_ton("singen", 3.0, false)
			_schein(KRISTALL_FARBE, 0.0, 11.0, 0.0)
			_glitzern()
			_ansage("Die Kristalle singen", KRISTALL_FARBE)
		"wasser":
			_ton("wasser", -2.0, true)
			_klang.max_distance = 60.0
			_wasser_bauen()
			_ansage("Das Wasser steigt", Color(0.5, 0.8, 1.0))


func _physics_process(delta: float) -> void:
	if _ende:
		return
	zeit += delta
	_takt -= delta
	match art:
		"steinschlag":
			if not gefallen and zeit >= Grusel.STEINSCHLAG_WARNUNG:
				_brocken_fallen()
			elif gefallen and zeit >= Grusel.STEINSCHLAG_WARNUNG + LIEGEN:
				_beenden()
		"grubengas":
			if not gezuendet and _takt <= 0.0:
				_takt = 0.5
				for sp: Spieler in _spieler_im_umkreis(Grusel.GAS_WEITE, 2.5):
					sp.schaden_nehmen(Grusel.GAS_SCHADEN * 0.5, ort + Vector3(0, 1.0, 0))
			if not gezuendet and zeit >= Grusel.GAS_DAUER:
				_ausklingen(2.0)
		"kristallsingen":
			var puls := 0.5 + 0.5 * sin(zeit * 5.2)
			var an := smoothstep(0.0, 1.0, zeit) * (1.0 - smoothstep(Grusel.SINGEN_DAUER - 1.5, Grusel.SINGEN_DAUER, zeit))
			_licht.light_energy = (1.2 + 2.6 * puls) * an
			var schein: OmniLight3D = kristall.get("schein")
			if schein != null and is_instance_valid(schein):
				schein.light_energy = float(kristall.energie) * (1.0 + 2.0 * puls * an)
			if _takt <= 0.0:
				_takt = 0.6
				_singen_wirkt()
			if zeit >= 4.4 and _klang.get_playback_position() > 4.3 and zeit < Grusel.SINGEN_DAUER - 4.0:
				_klang.play()   # der Gesang hält an
			if zeit >= Grusel.SINGEN_DAUER:
				if schein != null and is_instance_valid(schein):
					schein.light_energy = float(kristall.energie)
				_beenden()
		"wasser":
			var steigt := smoothstep(0.0, 8.0, zeit) * (1.0 - smoothstep(Grusel.WASSER_DAUER - 8.0, Grusel.WASSER_DAUER, zeit))
			pegel = Grusel.WASSER_HOEHE * steigt
			_wasser.position.y = pegel - 0.02
			_wasser.visible = pegel > 0.01
			if _takt <= 0.0:
				_takt = 0.2
				_wasser_wirkt()
			if zeit >= Grusel.WASSER_DAUER:
				_beenden()


# --- Steinschlag -------------------------------------------------------------------------------------

func _staub_rieselt() -> void:
	var p := CPUParticles3D.new()
	p.amount = 46
	p.lifetime = 0.95
	p.mesh = _wuerfel(0.035, Color(0.5, 0.46, 0.4))
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = Grusel.STEINSCHLAG_WEITE * 0.55
	p.direction = Vector3.DOWN
	p.spread = 6.0
	p.initial_velocity_min = 0.5
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 2.2
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.layers = Zombie.EBENE_ZOMBIE
	p.position.y = hoehe
	add_child(p)
	_wolke = p


func _brocken_fallen() -> void:
	gefallen = true
	_wolke.emitting = false
	_ton("steinschlag", 6.0, false)
	Tarnung.laerm(get_tree(), ort, Grusel.STEINSCHLAG_LAERM)
	for i in BROCKEN:
		var netz := Requisit.netz_von("geroell_1" if i % 2 == 0 else "geroell_2")
		var mi := MeshInstance3D.new()
		mi.mesh = netz
		mi.layers = Zombie.EBENE_ZOMBIE
		var w := _zufall.randf() * TAU
		var weit := _zufall.randf_range(0.0, Grusel.STEINSCHLAG_WEITE * 0.7)
		var ziel := Vector3(cos(w) * weit, 0.0, sin(w) * weit)
		mi.position = ziel + Vector3(0, hoehe + i * 0.5, 0)
		mi.scale = Vector3.ONE * _zufall.randf_range(0.45, 0.95)
		mi.rotation = Vector3(_zufall.randf() * TAU, _zufall.randf() * TAU, _zufall.randf() * TAU)
		add_child(mi)
		var t := mi.create_tween()
		t.tween_interval(i * 0.07)
		t.tween_property(mi, "position", ziel, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(mi, "rotation:x", mi.rotation.x + 2.6, 0.42)
		t.tween_callback(_aufschlag.bind(mi, i == 0))
		t.tween_interval(LIEGEN - 3.0)
		t.tween_property(mi, "position:y", -0.9, 2.2)   # versinkt wie die Toten: Der Boden bleibt aufgeräumt
		t.tween_callback(mi.queue_free)


func _aufschlag(mi: MeshInstance3D, erster: bool) -> void:
	Effekte.splitter(bunker, mi.global_position + Vector3(0, 0.1, 0), Vector3.UP, Color(0.36, 0.34, 0.31), 10, 4.2)
	if not erster:
		return
	# der erste Brocken entscheidet: Was jetzt noch darunter steht, bekommt es ab
	for sp: Spieler in spieler.call():
		if not is_instance_valid(sp) or sp.tot:
			continue
		var weit := _flach(sp.global_position, ort)
		if weit < Grusel.STEINSCHLAG_WEITE and absf(sp.global_position.y - ort.y) < 3.0:
			sp.schaden_nehmen(Grusel.STEINSCHLAG_SCHADEN, ort + Vector3(0, 2.5, 0))
		sp.erschuettern(clampf(1.0 - weit / 14.0, 0.0, 1.0) * 0.6)
	for z in get_tree().get_nodes_in_group(Tarnung.GRUPPE_HOERER):
		var zombie := z as Zombie
		if zombie != null and not zombie.ist_tot() and _flach(zombie.global_position, ort) < Grusel.STEINSCHLAG_WEITE \
				and absf(zombie.global_position.y - ort.y) < 3.0:
			zombie.treffer(Grusel.STEINSCHLAG_ZOMBIE, &"kopf", zombie.global_position + Vector3(0, 1.6, 0), Vector3.DOWN)


# --- Grubengas ---------------------------------------------------------------------------------------

func _gaswolke() -> void:
	var p := CPUParticles3D.new()
	p.amount = 64
	p.lifetime = 3.6
	p.preprocess = 1.5
	var stoff := StandardMaterial3D.new()
	stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stoff.vertex_color_use_as_albedo = true
	stoff.cull_mode = BaseMaterial3D.CULL_DISABLED
	var netz := BoxMesh.new()
	netz.size = Vector3(0.8, 0.42, 0.8)
	netz.material = stoff
	p.mesh = netz
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = Grusel.GAS_WEITE * 0.8
	p.flatness = 1.0
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 0.08
	p.initial_velocity_max = 0.35
	p.gravity = Vector3(0, 0.05, 0)
	p.angular_velocity_min = -14.0
	p.angular_velocity_max = 14.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.9
	var farben := Gradient.new()
	farben.set_color(0, Color(GAS_FARBE.r, GAS_FARBE.g, GAS_FARBE.b, 0.0))
	farben.add_point(0.3, Color(GAS_FARBE.r, GAS_FARBE.g, GAS_FARBE.b, 0.13))
	farben.add_point(0.7, Color(GAS_FARBE.r * 0.8, GAS_FARBE.g * 0.9, GAS_FARBE.b, 0.1))
	farben.set_color(farben.get_point_count() - 1, Color(GAS_FARBE.r, GAS_FARBE.g, GAS_FARBE.b, 0.0))
	p.color_ramp = farben
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.layers = Zombie.EBENE_ZOMBIE
	p.position.y = 0.5
	p.scale.y = 0.3   # die Kugel der Quelle flach drücken: Das Gas ist schwer und kriecht am Boden
	add_child(p)
	_wolke = p


## Ein Spieler hat geschossen: Steht er in der Wolke oder geht der Schuss durch sie, zündet sie.
func _zuhoeren(w: Waffe, sp: Spieler) -> void:
	if is_instance_valid(w) and not w.geschossen.is_connected(_schuss):
		w.geschossen.connect(_schuss.bind(sp))


func _schuss(sp: Spieler) -> void:
	if gezuendet or _ende or not is_instance_valid(sp):
		return
	var mitte := ort + Vector3(0, 0.9, 0)
	var von := sp.kamera.global_position
	if von.distance_to(mitte) < Grusel.GAS_WEITE:
		zuenden()
		return
	var richtung := -sp.kamera.global_basis.z
	var entlang := (mitte - von).dot(richtung)
	if entlang < 0.0 or entlang > 45.0:
		return
	var naechster := von + richtung * entlang
	if naechster.distance_to(mitte) > Grusel.GAS_WEITE * 0.8:
		return
	var rand := von + richtung * maxf(entlang - Grusel.GAS_WEITE * 0.8, 0.0)
	if get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(von, rand, 1)).is_empty():
		zuenden()


## Funke in der Wolke: Nach einem Wimpernschlag verpufft sie.
func zuenden() -> void:
	if gezuendet or _ende or art != "grubengas":
		return
	gezuendet = true
	wolken.erase(self)
	var t := create_tween()
	t.tween_interval(Grusel.GAS_ZOEGERN)
	t.tween_callback(_verpuffen)


func _verpuffen() -> void:
	_wolke.emitting = false
	_klang.stop()
	var mitte := ort + Vector3(0, 0.7, 0)
	Effekte.explosion(bunker, mitte)
	for i in 4:
		var w := i * TAU / 4.0 + 0.6
		Effekte.lichtblitz(bunker, mitte + Vector3(cos(w), 0.3, sin(w)) * Grusel.GAS_WEITE * 0.55, Color(1.0, 0.7, 0.25), 9.0, 9.0, 0.55)
		Effekte.funken(bunker, mitte + Vector3(cos(w), 0.2, sin(w)) * Grusel.GAS_WEITE * 0.5, Vector3.UP, 26)
	Tarnung.laerm(get_tree(), ort, Grusel.GAS_LAERM)
	for sp: Spieler in spieler.call():
		if not is_instance_valid(sp) or sp.tot:
			continue
		var weit := _flach(sp.global_position, ort)
		if weit < Grusel.GAS_WEITE and absf(sp.global_position.y - ort.y) < 2.5:
			sp.schaden_nehmen(GAS_SPIELER, mitte)
		sp.erschuettern(clampf(1.0 - weit / 16.0, 0.0, 1.0) * 0.8)
	for z in get_tree().get_nodes_in_group(Tarnung.GRUPPE_HOERER):
		var zombie := z as Zombie
		if zombie == null or zombie.ist_tot() or absf(zombie.global_position.y - ort.y) > 2.5:
			continue
		if _flach(zombie.global_position, ort) < Grusel.GAS_WEITE + 0.6:
			var weg := (zombie.global_position - ort).normalized()
			zombie.treffer(Grusel.GAS_KNALL + zombie.max_leben * 0.6, &"koerper", zombie.global_position + Vector3(0, 1.0, 0), weg)
	_ausklingen(1.2)


# --- Kristallsingen ----------------------------------------------------------------------------------

func _glitzern() -> void:
	var p := CPUParticles3D.new()
	p.amount = 22
	p.lifetime = 1.6
	p.mesh = _wuerfel(0.03, KRISTALL_FARBE * 2.2)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.7
	p.direction = Vector3.UP
	p.spread = 30.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.1
	p.gravity = Vector3(0, 0.4, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.6
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.layers = Zombie.EBENE_ZOMBIE
	add_child(p)
	_wolke = p


## Der Gesang: Wer sucht, kommt nachsehen; wer jagt, taumelt benommen; wer am Kristall steht, bleibt gebannt.
func _singen_wirkt() -> void:
	Tarnung.locken(get_tree(), ort, Grusel.SINGEN_WEITE)
	_bremsen_loesen()
	for z in get_tree().get_nodes_in_group(Tarnung.GRUPPE_HOERER):
		var zombie := z as Zombie
		if zombie == null or zombie.ist_tot() or zombie.boss or zombie.lauert:
			continue
		var weit := zombie.global_position.distance_to(ort)
		if weit < Grusel.SINGEN_BANN:
			zombie.festnieten(0.9)
		elif weit < Grusel.SINGEN_WEITE:
			zombie.bremse = 0.5
			_gebremst.append(zombie)


func _bremsen_loesen() -> void:
	for zombie in _gebremst:
		if is_instance_valid(zombie):
			zombie.bremse = 1.0
	_gebremst.clear()


# --- Wasser ------------------------------------------------------------------------------------------

func _wasser_bauen() -> void:
	var scheibe := CylinderMesh.new()
	scheibe.top_radius = BunkerPlan.krater_radius()
	scheibe.bottom_radius = scheibe.top_radius
	scheibe.height = 0.04
	scheibe.radial_segments = 40
	scheibe.rings = 1
	var stoff := StandardMaterial3D.new()
	stoff.albedo_color = Color(WASSER_FARBE.r, WASSER_FARBE.g, WASSER_FARBE.b, 0.78)
	stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stoff.roughness = 0.06
	stoff.metallic = 0.35
	stoff.emission_enabled = true
	stoff.emission = Color(0.1, 0.42, 0.5)
	stoff.emission_energy_multiplier = 0.22
	scheibe.material = stoff
	_wasser = MeshInstance3D.new()
	_wasser.mesh = scheibe
	_wasser.layers = Zombie.EBENE_ZOMBIE
	_wasser.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wasser.visible = false
	add_child(_wasser)


func _wasser_wirkt() -> void:
	var grund := ort.y
	for sp: Spieler in spieler.call():
		if not is_instance_valid(sp):
			continue
		var drin := pegel > 0.12 and sp.global_position.y < grund + pegel and _flach(sp.global_position, ort) < BunkerPlan.krater_radius()
		sp.tempo_faktor = Grusel.WASSER_TEMPO if drin else 1.0
	_bremsen_loesen()
	if pegel <= 0.12:
		return
	for z in get_tree().get_nodes_in_group(Tarnung.GRUPPE_HOERER):
		var zombie := z as Zombie
		if zombie != null and not zombie.ist_tot() and zombie.global_position.y < grund + pegel \
				and _flach(zombie.global_position, ort) < BunkerPlan.krater_radius():
			zombie.bremse = Grusel.WASSER_TEMPO
			_gebremst.append(zombie)


# --- Gemeinsames -------------------------------------------------------------------------------------

func _ton(name: String, laut: float, schleife: bool) -> void:
	if _klang == null:
		_klang = AudioStreamPlayer3D.new()
		_klang.max_distance = 42.0
		_klang.unit_size = 6.0
		if AudioServer.get_bus_index(&"Raum") >= 0:
			_klang.bus = &"Raum"
		add_child(_klang)
	var strom := Klang.grusel(name)
	if schleife and strom is AudioStreamWAV:
		var wav := (strom as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
		strom = wav
	_klang.stream = strom
	_klang.volume_db = laut
	_klang.play()


func _schein(farbe: Color, energie: float, weite: float, hoehe: float) -> void:
	_licht = OmniLight3D.new()
	_licht.light_color = farbe
	_licht.light_energy = energie
	_licht.omni_range = weite
	_licht.omni_attenuation = 1.3
	_licht.shadow_enabled = false
	_licht.position.y = hoehe
	var ebene := Bunker.ebene_bei(ort)
	if ebene != 0:
		_licht.light_cull_mask = ebene | Beleuchtung.ALLGEMEIN
	add_child(_licht)


func _wuerfel(kante: float, farbe: Color) -> BoxMesh:
	var stoff := StandardMaterial3D.new()
	stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stoff.albedo_color = farbe
	var netz := BoxMesh.new()
	netz.size = Vector3.ONE * kante
	netz.material = stoff
	return netz


## Ansage im HUD, wenn ein Spieler nah genug ist, um es zu merken.
func _ansage(text: String, farbe: Color) -> void:
	if bunker.hud == null:
		return
	for sp: Spieler in spieler.call():
		if is_instance_valid(sp) and sp.global_position.distance_to(ort) < 24.0:
			bunker.hud.ansage(text, farbe)
			return


func _spieler_im_umkreis(weite: float, hoehe: float) -> Array[Spieler]:
	var liste: Array[Spieler] = []
	for sp: Spieler in spieler.call():
		if is_instance_valid(sp) and not sp.tot and _flach(sp.global_position, ort) < weite \
				and absf(sp.global_position.y - ort.y) < hoehe:
			liste.append(sp)
	return liste


static func _flach(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Klingt aus (Wolke verweht, Ton wird leiser) und endet dann.
func _ausklingen(dauer: float) -> void:
	if _ende:
		return
	_ende = true
	wolken.erase(self)
	if _wolke:
		_wolke.emitting = false
	var t := create_tween().set_parallel()
	if _klang and _klang.playing:
		t.tween_property(_klang, "volume_db", -40.0, dauer)
	if _licht:
		t.tween_property(_licht, "light_energy", 0.0, dauer)
	t.chain().tween_interval(maxf(3.6 - dauer, 0.1))   # letzte Schwaden
	t.chain().tween_callback(_fertig)


func _beenden() -> void:
	_ausklingen(0.8)


func _fertig() -> void:
	vorbei.emit(self)
	queue_free()
