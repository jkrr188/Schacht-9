class_name Schiessstand
extends Node3D
## Schießstand als Waffen-Testlabor: Halle aus Schalbeton mit Stahlpaneel-Sockel, Lichtfuge und Kugelfang, sieben
## stehende Blockmänner auf 10, 25 und 40 m. Über der Theke hängt eine Messtafel: Schaden je Sekunde, Schaden der
## letzten Salve, Trefferquote und Kopfschüsse. Hinter dem Spieler hängen alle Waffen an der Wand, rechts daneben die
## Nahkampfwaffen (V); Aufsätze und Resonanz kommen aus dem Waffeneditor (Spawn „Frei“). Gebaut mit Bau, Stoffe und
## Beleuchtung wie die Maps.

const BREITE := 20.0     ## x von -10 bis 10
const VORNE := 8.0       ## z-Ende hinter dem Spieler
const HINTEN := -46.0    ## z-Ende am Kugelfang
const HOEHE := 6.0
const START := Vector3(0, 0.05, 1.5)
const ENTFERNUNGEN := [10.0, 25.0, 40.0]
const FENSTER := 3.0     ## Sekunden, über die der Schaden je Sekunde gemittelt wird
const SALVE_PAUSE := 2.0 ## so lange ohne Treffer, dann beginnt eine neue Salve
const FUGE := Color(0.55, 0.9, 1.0)

var bau: Bau
var licht: Beleuchtung
var spieler: Spieler
var ziele: Array[ZielZombie] = []
var tafel: Label3D

var schuesse := 0
var treffer := 0           ## Schüsse mit mindestens einem Treffer
var kopfschuesse := 0
var salve := 0.0           ## Schaden der laufenden bzw. letzten Salve
var _treffer_zeiten: Array[Vector2] = []   ## (Zeitpunkt, Schaden) der letzten FENSTER Sekunden
var _zeit := 0.0
var _letzter_treffer := -INF
var _anzeige := 0.0
var _zufall := RandomNumberGenerator.new()


func _ready() -> void:
	_zufall.seed = 99
	bau = Bau.new(self)
	bau.ebene = Bunker.ebene_von(0)
	licht = Beleuchtung.new(bau)
	licht.generator = Vector3(0, 0, VORNE)
	add_child(licht)
	_umgebung()
	_halle()
	_huelle()
	_lichter()
	_entfernungen()
	_ziele()
	_messtafel()
	# Waffenwand hinter dem Spieler: alle Waffen zum Ausprobieren
	Wandkauf.waffenwand(self, Vector3(0, 0, VORNE), Vector3(0, 0, -1), bau.ebene, bau.ebene | Beleuchtung.ALLGEMEIN)
	# rechts daneben alle Nahkampfwaffen (V) zum Ausprobieren
	Nahkampftafel.reihe(self, Vector3(7.6, 0, VORNE), Vector3(0, 0, -1), bau.ebene, bau.ebene | Beleuchtung.ALLGEMEIN)
	Grafik.anwenden(get_tree(), Steuerung.grafik_stufe)
	Klang.raum_hall()
	Klang.vorbereiten()
	spieler = Spieler.new()
	spieler.start_waffe = Steuerung.startwaffe_daten()
	spieler.position = START
	add_child(spieler)
	Vorwaermer.starten(spieler)
	var hud := Hud.new()
	add_child(hud)
	hud.verbinden(spieler.waffe)
	licht.strom_an()


func _process(delta: float) -> void:
	_zeit += delta
	_anzeige -= delta
	if _anzeige <= 0.0:
		_anzeige = 0.1
		_tafel_auffrischen()


# --- Messung -------------------------------------------------------------------------------

## Mittlerer Schaden je Sekunde über die letzten FENSTER Sekunden.
func schaden_je_sekunde() -> float:
	while not _treffer_zeiten.is_empty() and _treffer_zeiten[0].x < _zeit - FENSTER:
		_treffer_zeiten.pop_front()
	var summe := 0.0
	for t in _treffer_zeiten:
		summe += t.y
	return summe / FENSTER


func zuruecksetzen() -> void:
	schuesse = 0
	treffer = 0
	kopfschuesse = 0
	salve = 0.0
	_treffer_zeiten.clear()


func _beschossen(menge: float, zone: StringName) -> void:
	if zone == &"kopf":
		kopfschuesse += 1
	if _zeit - _letzter_treffer > SALVE_PAUSE:
		salve = 0.0
	_letzter_treffer = _zeit
	salve += menge
	_treffer_zeiten.append(Vector2(_zeit, menge))


func _geschossen() -> void:
	schuesse += 1


func _getroffen(_art: int) -> void:
	treffer += 1


## Hängt die Messung an die Waffe in der Hand (auch nach einem Wechsel an der Waffenwand).
func _waffe_verbinden() -> void:
	if not is_instance_valid(spieler) or spieler.waffe == null:
		return
	var w := spieler.waffe
	if not w.geschossen.is_connected(_geschossen):
		w.geschossen.connect(_geschossen)
		w.getroffen.connect(_getroffen)


func _tafel_auffrischen() -> void:
	_waffe_verbinden()
	var quote := 100.0 * treffer / schuesse if schuesse > 0 else 0.0
	var name: String = tr(spieler.waffe.daten.name) if is_instance_valid(spieler) and spieler.waffe else ""
	tafel.text = "%s\n%s\n%s\n%s" % [name,
		tr("Schaden je Sekunde  %d") % roundi(schaden_je_sekunde()),
		tr("Letzte Salve  %d") % roundi(salve),
		tr("Treffer %d %%  ·  Kopf %d") % [roundi(quote), kopfschuesse]]


# --- Umgebung -------------------------------------------------------------------------------

func _umgebung() -> void:
	var u := Environment.new()
	u.background_mode = Environment.BG_COLOR
	u.background_color = Color(0.01, 0.012, 0.015)
	u.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	u.ambient_light_color = Color(0.32, 0.38, 0.48)
	u.ambient_light_energy = 0.25
	u.tonemap_mode = Environment.TONE_MAPPER_AGX
	u.tonemap_exposure = 1.05
	u.sdfgi_enabled = true
	u.sdfgi_use_occlusion = true
	u.sdfgi_energy = 0.9
	u.ssr_enabled = true
	u.ssr_max_steps = 96
	u.ssr_fade_in = 0.1
	u.ssr_fade_out = 2.5
	u.ssr_depth_tolerance = 0.3
	u.ssao_enabled = true
	u.ssao_radius = 1.4
	u.ssao_intensity = 2.2
	u.ssil_enabled = true
	u.glow_enabled = true
	u.glow_intensity = 0.7
	u.glow_bloom = 0.06
	u.glow_hdr_threshold = 1.1
	u.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	u.volumetric_fog_enabled = true
	u.volumetric_fog_density = 0.022
	u.volumetric_fog_albedo = Color(0.75, 0.8, 0.85)
	u.volumetric_fog_anisotropy = 0.35
	u.volumetric_fog_length = 48.0
	u.adjustment_enabled = true
	u.adjustment_contrast = 1.08
	u.adjustment_saturation = 0.92
	Grafik.farbstimmung(u)
	var welt := WorldEnvironment.new()
	welt.environment = u
	welt.add_to_group(Grafik.GRUPPE_UMGEBUNG)
	add_child(welt)
	var sonde := ReflectionProbe.new()
	sonde.size = Vector3(BREITE, HOEHE, VORNE - HINTEN)
	sonde.position = Vector3(0, HOEHE / 2.0, (VORNE + HINTEN) / 2.0)
	sonde.box_projection = true
	sonde.interior = true
	sonde.update_mode = ReflectionProbe.UPDATE_ONCE
	add_child(sonde)


# --- Halle ----------------------------------------------------------------------------------

func _halle() -> void:
	var laenge := VORNE - HINTEN
	var mitte_z := (VORNE + HINTEN) / 2.0
	var wand := Stoffe.schalbeton(Color(0.4, 0.39, 0.37))
	bau.block(Vector3(0, -0.25, mitte_z), Vector3(BREITE + 1, 0.5, laenge + 1), Stoffe.hallenboden(Color(0.26, 0.29, 0.3)))
	bau.block(Vector3(0, HOEHE + 0.25, mitte_z), Vector3(BREITE + 1, 0.5, laenge + 1), Stoffe.beton(Color(0.2, 0.2, 0.2), 0.9, 0.4))
	var sockel := Stoffe.paneel(Color(0.17, 0.22, 0.22), 1.4)
	for seite in [-1.0, 1.0]:
		bau.block(Vector3(seite * (BREITE / 2.0 + 0.25), HOEHE / 2.0, mitte_z), Vector3(0.5, HOEHE, laenge + 1), wand)
		bau.block(Vector3(seite * (BREITE / 2.0 - 0.02), 0.7, mitte_z), Vector3(0.04, 1.4, laenge), sockel, false, 0.0, false)
	bau.block(Vector3(0, HOEHE / 2.0, VORNE + 0.25), Vector3(BREITE, HOEHE, 0.5), wand)
	# Kugelfang hinten: schräg gestellte Stahllamellen vor dunklen Gummimatten
	bau.block(Vector3(0, HOEHE / 2.0, HINTEN - 0.25), Vector3(BREITE, HOEHE, 0.5), wand)
	bau.block(Vector3(0, 2.2, HINTEN + 0.12), Vector3(BREITE - 2, 4.4, 0.24), Stoffe.beton(Color(0.06, 0.06, 0.065), 0.95, 0.6))
	var lamelle := Stoffe.metall(Color(0.16, 0.17, 0.18), 0.6, 0.8)
	for i in 9:
		var l := bau.block(Vector3(0, 0.5 + i * 0.45, HINTEN + 0.5), Vector3(BREITE - 2.4, 0.06, 0.5), lamelle, false, 0.0, false)
		l.rotation_degrees.x = 35.0
	# Pfeiler mit Warnstreifen, Bahnen am Boden
	var streifen := Stoffe.warnstreifen()
	for z in [-4.0, -16.0, -28.0, -40.0]:
		for x in [-6.5, 6.5]:
			bau.block(Vector3(x, HOEHE / 2.0, z), Vector3(0.8, HOEHE, 0.8), wand)
			bau.block(Vector3(x, 0.5, z), Vector3(0.84, 1.0, 0.84), streifen, false, 0.0, false)
	for x in [-3.0, 3.0]:
		bau.block(Vector3(x, 0.006, HINTEN / 2.0), Vector3(0.08, 0.012, -HINTEN), Stoffe.leucht(Color(0.95, 0.72, 0.18), 0.6), false, 0.0, false)
	# Theke aus Stahlpaneel mit Riffelblech obenauf
	bau.block(Vector3(0, 0.47, 0.2), Vector3(12, 0.94, 0.6), Stoffe.paneel(Color(0.22, 0.24, 0.24), 1.0))
	bau.block(Vector3(0, 0.965, 0.2), Vector3(12.1, 0.05, 0.7), Stoffe.riffelblech(Color(0.4, 0.41, 0.42)), false, 0.0, false)
	var titel := Label3D.new()
	titel.text = "SCHACHT 9 · WAFFEN-TESTLABOR"
	titel.font_size = 200
	titel.pixel_size = 0.0042
	titel.modulate = Color(0.8, 0.78, 0.7, 0.75)
	titel.position = Vector3(0, 4.85, HINTEN + 0.9)
	add_child(titel)
	var rohr := Stoffe.metall(Color(0.3, 0.27, 0.22), 0.45)
	for x in [-8.8, -8.2, 8.5]:
		var r := bau.zylinder(Vector3(x, HOEHE - 0.5, mitte_z), 0.12 if x != -8.2 else 0.07, laenge, rohr, Vector3.BACK)
		r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Raumhülle wie im Bunker: Pfetten unter der Decke und eine Lichtfuge an beiden Längswänden (am Netz).
func _huelle() -> void:
	var laenge := VORNE - HINTEN
	var mitte_z := (VORNE + HINTEN) / 2.0
	var stahl := Stoffe.metall(Color(0.2, 0.21, 0.21), 0.55, 0.8)
	var z := VORNE - 3.25
	while z > HINTEN + 1.0:
		bau.block(Vector3(0, HOEHE - 0.07, z), Vector3(BREITE, 0.14, 0.12), stahl, false, 0.0, false)
		z -= 6.5
	var fuge := Stoffe.leucht(FUGE, 2.0)
	for seite in [-1.0, 1.0]:
		bau.block(Vector3(seite * (BREITE / 2.0 - 0.04), HOEHE - 0.62, mitte_z), Vector3(0.06, 0.07, laenge), fuge, false, 0.0, false)
		bau.block(Vector3(seite * (BREITE / 2.0 - 0.06), HOEHE - 0.545, mitte_z), Vector3(0.12, 0.08, laenge), Stoffe.dunkel(), false, 0.0, false)
	var fuell := OmniLight3D.new()
	fuell.position = Vector3(0, HOEHE * 0.5, -18.0)
	fuell.light_color = FUGE
	fuell.light_energy = 0.8
	fuell.omni_range = 34.0
	fuell.omni_attenuation = 0.7
	fuell.light_specular = 0.2
	fuell.light_cull_mask = bau.ebene | Beleuchtung.ALLGEMEIN
	fuell.set_meta("fuell", true)
	add_child(fuell)
	licht.am_netz(fuell, fuge)


func _lichter() -> void:
	var nr := 0
	var z := 5.0
	while z > HINTEN + 2.0:
		for x in [-4.0, 4.0]:
			licht.neonroehre(Vector3(x, HOEHE - 0.25, z), false, nr % 3 == 0, nr == 9)
			nr += 1
		z -= 6.5
	licht.rundumlicht(Vector3(0, 5.3, HINTEN + 0.8), 14.0)
	licht.notlampe(Vector3(-BREITE / 2.0 + 0.06, 3.2, -22.0), Vector3.RIGHT)
	licht.notlampe(Vector3(BREITE / 2.0 - 0.06, 3.2, -34.0), Vector3.LEFT, true)


## Entfernungen: Zahl am Boden neben der Bahn und eine Leuchttafel an jeder Längswand.
func _entfernungen() -> void:
	var rahmen := Stoffe.metall(Color(0.14, 0.15, 0.15), 0.6, 0.6)
	for d: float in ENTFERNUNGEN:
		var z := 4.0 - d
		var boden := Label3D.new()
		boden.text = "%d m" % d
		boden.font_size = 160
		boden.pixel_size = 0.004
		boden.modulate = Color(0.85, 0.82, 0.7, 0.8)
		boden.rotation_degrees = Vector3(-90, 0, 0)
		boden.position = Vector3(-5.0, 0.02, z + 1.5)
		add_child(boden)
		for seite in [-1.0, 1.0]:
			var x: float = seite * (BREITE / 2.0 - 0.05)
			bau.block(Vector3(x, 2.6, z), Vector3(0.06, 0.8, 1.4), rahmen, false, 0.0, false)
			bau.block(Vector3(x - seite * 0.035, 2.6, z), Vector3(0.01, 0.66, 1.26), Stoffe.leucht(Color(0.95, 0.72, 0.18), 1.4), false, 0.0, false)
			var zahl := Label3D.new()
			zahl.text = "%d" % d
			zahl.font_size = 180
			zahl.pixel_size = 0.004
			zahl.modulate = Color(0.08, 0.06, 0.04)
			zahl.outline_size = 0
			zahl.position = Vector3(x - seite * 0.045, 2.6, z)
			zahl.rotation_degrees.y = -90.0 * seite
			add_child(zahl)


# --- Ziele und Messtafel ------------------------------------------------------------------

func _ziele() -> void:
	var gegner := ZombieKoerper.VARIANTEN
	var i := 0
	for d: float in ENTFERNUNGEN:
		for x in [-2.0, 1.5] if d < 40.0 else [-3.5, 0.0, 3.5]:
			var z := ZielZombie.new()
			z.sorte = gegner[i % gegner.size()]
			z.position = Vector3(x + _zufall.randf_range(-0.4, 0.4), 0, 4.0 - d)
			z.rotation_degrees.y = _zufall.randf_range(-20, 20)
			add_child(z)
			z.beschossen.connect(_beschossen)
			ziele.append(z)
			i += 1


## Messtafel über der Theke, zum Spieler hin: Waffe, Schaden je Sekunde, letzte Salve, Quote und Kopfschüsse.
func _messtafel() -> void:
	var ort := Vector3(0, 3.4, -5.0)
	bau.block(ort + Vector3(0, 0, -0.06), Vector3(4.6, 1.7, 0.1), Stoffe.metall(Color(0.1, 0.11, 0.11), 0.6, 0.6), false, 0.0, false)
	bau.block(ort + Vector3(0, 0, -0.005), Vector3(4.4, 1.5, 0.01), Stoffe.leucht(Color(0.03, 0.08, 0.07), 0.6), false, 0.0, false)
	for x in [-1.6, 1.6]:
		var h := HOEHE - (ort.y + 0.85)
		bau.block(Vector3(x, ort.y + 0.85 + h / 2.0, ort.z - 0.06), Vector3(0.04, h, 0.04), Stoffe.dunkel(), false, 0.0, false)
	tafel = Label3D.new()
	tafel.font_size = 64
	tafel.pixel_size = 0.0045
	tafel.double_sided = false
	tafel.modulate = Color(0.55, 1.0, 0.85)
	tafel.outline_size = 0
	tafel.line_spacing = 6.0
	tafel.position = ort + Vector3(0, 0, 0.01)
	add_child(tafel)
