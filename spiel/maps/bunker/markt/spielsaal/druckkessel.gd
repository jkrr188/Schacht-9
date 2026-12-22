class_name Druckkessel
extends Node3D
## Grubendruck im Spielsaal: Ein Kupferkessel mit großer Druckuhr (Modell saal_kessel). Wer einwirft und anheizt,
## sieht den Zeiger steigen; am roten Handrad lässt man ab und bekommt den Einsatz mal dem Faktor des Bogens
## (Saalplan.KESSEL_*). Irgendwo zwischen 55 und 100 % fliegt das Ventil, dann ist der Einsatz weg.
## Ursprung = Mitte des Kessels am Boden, Blick nach +z.

signal abgerechnet(druck: float, auszahlung: int, geplatzt: bool)

const ZEIGER := Vector3(0, 1.95, 0.47)
const RAD := Vector3(0.62, 1.1, 0.19)

var bunker: Bunker
var einsatz := 0                 ## gewählt, noch nicht gesetzt
var gesetzt := 0                 ## im Kessel (läuft)
var laeuft := false
var zeit := 0.0
var grenze := 1.0
var wurf_fest := -1.0            ## Tests: so weit hält das Ventil (0 bis 1, Saalplan.kessel_grenze)
var wahl: Kaufpunkt
var hahn: Kaufpunkt
var los := RandomNumberGenerator.new()
var _zeiger: MeshInstance3D
var _rad: MeshInstance3D
var _glas: StandardMaterial3D
var _licht: OmniLight3D
var _dampf: CPUParticles3D
var _brodeln: AudioStreamPlayer3D
var _koerper: Node3D


func bauen(b: Bunker, ebene: int) -> Druckkessel:
	bunker = b
	name = "Druckkessel"
	los.randomize()
	_glas = Stoffe.leucht(Color(0.5, 0.95, 0.85), 1.8).duplicate()
	_koerper = Node3D.new()
	add_child(_koerper)
	_koerper.add_child(Requisit.teil("saal_kessel", {"leucht-kessel": _glas}, ebene))
	_zeiger = Requisit.teil("saal_kessel_zeiger", {}, ebene)
	_koerper.add_child(_zeiger)
	_zeiger.position = ZEIGER + Vector3(0, 0, 0.005)
	_rad = Requisit.teil("saal_kessel_rad", {}, ebene)
	_koerper.add_child(_rad)
	_rad.position = RAD
	_licht = OmniLight3D.new()
	_licht.light_color = Color(0.5, 0.95, 0.85)
	_licht.light_energy = 0.6
	_licht.omni_range = 3.2
	_licht.omni_attenuation = 1.4
	_licht.light_cull_mask = ebene | Beleuchtung.ALLGEMEIN
	add_child(_licht)
	_licht.position = Vector3(-0.2, 1.0, 0.7)
	_dampf = _dampfwolke(ebene)
	add_child(_dampf)
	_dampf.position = Vector3(-0.38, 1.67, -0.05)
	_brodeln = AudioStreamPlayer3D.new()
	_brodeln.stream = Klang.saal("heizen")
	_brodeln.max_distance = 14.0
	_brodeln.volume_db = -14.0
	if AudioServer.get_bus_index(&"Raum") >= 0:
		_brodeln.bus = &"Raum"
	add_child(_brodeln)
	_brodeln.position = Vector3(0, 0.6, 0.3)
	wahl = Kaufpunkt.new().einrichten("", 0, null, 1.8)
	add_child(wahl)
	wahl.position = Vector3(0, 0.62, 0.55)
	wahl.pruefung = _wahl_pruefen
	wahl.benutzt.connect(func(_sp: Spieler): waehlen())
	hahn = Kaufpunkt.new().einrichten("", 0, null, 1.8)
	add_child(hahn)
	hahn.position = RAD + Vector3(0, 0, 0.12)
	hahn.pruefung = _hahn_pruefen
	hahn.benutzt.connect(func(_sp: Spieler): (ablassen() if laeuft else anheizen()))
	_zeiger_setzen(0.0)
	return self


static func _dampfwolke(ebene: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = 40
	p.lifetime = 1.6
	p.explosiveness = 0.85
	p.direction = Vector3(-0.4, 1, 0)
	p.spread = 30.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(0, 0.6, 0)
	p.damping_min = 1.5
	p.damping_max = 2.5
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.scale_amount_curve = Curve.new()
	p.scale_amount_curve.add_point(Vector2(0, 0.3))
	p.scale_amount_curve.add_point(Vector2(1, 1.0))
	var q := QuadMesh.new()
	q.size = Vector2(0.35, 0.35)
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(0.85, 0.88, 0.9, 0.35)
	q.material = m
	p.mesh = q
	p.color_ramp = Gradient.new()
	p.color_ramp.set_color(0, Color(1, 1, 1, 0.8))
	p.color_ramp.set_color(1, Color(1, 1, 1, 0.0))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.layers = ebene
	return p


func druck() -> float:
	return Saalplan.kessel_druck(zeit) if laeuft else 0.0


## Einsatz eine Stufe weiter (nach der höchsten wieder die kleinste), nur so hoch, wie Kristalle da sind.
func waehlen() -> void:
	if laeuft:
		return
	einsatz = Saalplan.naechster_einsatz(einsatz, bunker.schicht.kristalle, Saalplan.KESSEL_STUFEN)
	Effekte.klang_bei(bunker, Klang.saal("chip"), global_position + Vector3(0, 0.7, 0), -8.0)


func _wahl_pruefen(_sp: Spieler) -> String:
	wahl.text = Sprache.t("Einsatz wählen · jetzt %d ◆") % einsatz
	if laeuft:
		return Sprache.t("Der Kessel heizt")
	return Sprache.t("Zu wenig Rohkristalle") if bunker.schicht.kristalle < int(Saalplan.KESSEL_STUFEN[0]) else ""


func _hahn_pruefen(_sp: Spieler) -> String:
	if laeuft:
		var d := druck()
		hahn.text = Sprache.t("Ablassen · %d %% · ×%s · %d ◆") % [roundi(d * 100.0), _zahl(Saalplan.kessel_faktor(d)),
				Saalplan.kessel_auszahlung(gesetzt, d)]
		return ""
	hahn.text = Sprache.t("Anheizen · %d ◆ einwerfen") % einsatz
	if einsatz <= 0:
		return Sprache.t("Erst einen Einsatz wählen")
	return Sprache.t("Zu wenig Rohkristalle") if bunker.schicht.kristalle < einsatz else ""


static func _zahl(f: float) -> String:
	return "%.1f" % f if Sprache.englisch() else ("%.1f" % f).replace(".", ",")


func anheizen() -> void:
	if laeuft or einsatz <= 0 or not bunker.schicht.kristall_ausgeben(einsatz):
		return
	gesetzt = einsatz
	laeuft = true
	zeit = 0.0
	grenze = Saalplan.kessel_grenze(wurf_fest if wurf_fest >= 0.0 else los.randf())
	_brodeln.play()
	Effekte.klang_bei(bunker, Klang.saal("chip"), global_position + Vector3(0, 0.7, 0.4), -4.0)


func ablassen() -> void:
	if not laeuft:
		return
	var d := druck()
	var lohn := Saalplan.kessel_auszahlung(gesetzt, d)
	if lohn > 0:
		bunker.schicht.kristall_nehmen(lohn)
	_ende(d, lohn, false)
	var t := _rad.create_tween()
	t.tween_property(_rad, "rotation:z", _rad.rotation.z - TAU * 1.5, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_dampf.restart()
	Effekte.klang_bei(bunker, Klang.saal("ablassen"), global_position + Vector3(0, 1.5, 0), -2.0)
	if lohn > 0:
		Effekte.klang_bei(bunker, Klang.saal("gewinn"), global_position + Vector3(0, 1.2, 0.4), -6.0)
	if bunker.hud:
		bunker.hud.ansage(Sprache.t("Abgelassen bei %d %% · %d ◆") % [roundi(d * 100.0), lohn], Color(0.55, 1.0, 0.85))


func _platzen() -> void:
	var d := druck()
	_ende(d, 0, true)
	_dampf.restart()
	_licht.light_color = Color(1.0, 0.55, 0.2)
	_licht.light_energy = 6.0
	var t := _licht.create_tween()
	t.tween_property(_licht, "light_energy", 0.6, 0.8)
	t.parallel().tween_property(_licht, "light_color", Color(0.5, 0.95, 0.85), 0.8)
	Effekte.klang_bei(bunker, Klang.saal("platzen"), global_position + Vector3(0, 1.6, 0), 2.0)
	Tarnung.locken(get_tree(), global_position, 10.0)
	if bunker.hud:
		bunker.hud.ansage(Sprache.t("Das Ventil fliegt · %d ◆ verloren") % gesetzt, Color(1.0, 0.45, 0.25))


func _ende(d: float, lohn: int, geplatzt: bool) -> void:
	laeuft = false
	var weg := gesetzt
	gesetzt = 0
	zeit = 0.0
	_brodeln.stop()
	_koerper.position = Vector3.ZERO
	var t := _zeiger.create_tween()
	t.tween_property(_zeiger, "rotation:z", deg_to_rad(Saalplan.kessel_zeiger(0.0)), 0.9 if not geplatzt else 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_glas.emission_energy_multiplier = 1.8   # abgekühlt: Uhr und Lampe wieder wie in Ruhe
	if not geplatzt:
		var l := _licht.create_tween().set_parallel()
		l.tween_property(_licht, "light_energy", 0.6, 0.6)
		l.tween_property(_licht, "light_color", Color(0.5, 0.95, 0.85), 0.6)
	abgerechnet.emit(d, lohn, geplatzt)
	einsatz = mini(weg, bunker.schicht.kristalle)


func _zeiger_setzen(d: float) -> void:
	_zeiger.rotation.z = deg_to_rad(Saalplan.kessel_zeiger(d))


func _physics_process(delta: float) -> void:
	if not laeuft:
		return
	zeit += delta
	var d := druck()
	if d >= grenze:
		_platzen()
		return
	var zittern := pow(d, 3.0)
	_zeiger_setzen(d + los.randf_range(-1.0, 1.0) * 0.015 * zittern)
	_koerper.position = Vector3(los.randf_range(-1.0, 1.0), 0, los.randf_range(-1.0, 1.0)) * 0.006 * zittern
	_licht.light_energy = 0.6 + 2.4 * d
	_licht.light_color = Color(0.5, 0.95, 0.85).lerp(Color(1.0, 0.45, 0.2), smoothstep(0.6, 1.0, d))
	_glas.emission_energy_multiplier = 1.8 + 3.0 * d
	_brodeln.pitch_scale = 0.85 + 0.6 * d
	_brodeln.volume_db = -14.0 + 10.0 * d
