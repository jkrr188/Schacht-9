class_name Wasserwerfer
extends Node
## Der Wasserwerfer des alten Werkschutzes (Werk, Paket 9): Auf einem Stand zwischen den Brustwehren vor der
## Waffenkammer steht das Strahlrohr hinter einem Spritzschild. Wer hinaufsteigt (Kaufpunkt an der Treppe), steht auf einem
## Platz, das Rohr folgt seinem Blick, die eigene Waffe ruht. Schießen = Strahl: Er drückt jeden Zombie im Kegel zurück und
## lässt ihn straucheln (Zombie.wegblasen, Elite weniger, Bosse gar nicht), aus der Nähe tut er weh (ohne Punkte, wie die
## Selbstschussanlage). Der Tank hält Werk.WASSER_TANK Sekunden Strahl und wird am Tank für Punkte gefüllt; zu Beginn ist
## er zu einem Drittel voll. Die Pumpe braucht Strom. Im Koop bedient einer, die anderen schießen auf die Gestrauchelten.
## Ein Node ohne Ort: Stand, Rohr und Tank hängen im Werkschutz und schlafen mit ihm, die Logik nicht.

signal spritzt(an: bool)

const DREH_HOEHE := 1.35                 ## Oberkante des Drehkranzes über dem Boden (wasserwerfer_stand)
const ROHR_HOEHE := 0.45                 ## Kippachse der Rohrwiege über dem Drehkranz
const DUESE := Vector3(0, 0, 1.18)       ## Düsenmündung im Raum des Rohrs
const LAMPE := Vector3(0.24, 0.12, 0.34)  ## Glas des Suchscheinwerfers im Raum des Rohrs
const PLATZ := Vector3(0, 0.8, -0.8)     ## wo der Bediener steht (im Raum des Stands, hinter dem Schild)
const ABSTIEG := Vector3(0.6, 0.05, -2.3) ## Fuß der Treppe (im Raum des Stands)
const AUFSTIEG := Vector3(0.6, 1.45, -1.35)  ## Kaufpunkt oben an der Treppe (im Raum des Stands)
const SCHAUGLAS := Vector3(0, 0.66, 0.94)  ## Unterkante der Wassersäule im Schauglas (im Raum des Tanks)
const SCHAUGLAS_HOEHE := 2.02
const NICK_MIN := -32.0                  ## Grad: so weit kippt das Rohr nach unten …
const NICK_MAX := 18.0                   ## … und nach oben
const SPERRE := 0.35                     ## s nach dem Aufsteigen, bevor E wieder absteigen lässt
const TAKT := 0.25                       ## s zwischen zwei Schadensschüben aus der Nähe

var bunker: Bunker
var tank := Werk.WASSER_START            ## Anteil 0 … 1
var platz: Platz
var bedienung: Kaufpunkt
var fuellen: Kaufpunkt
var dreh: Node3D
var rohr: Node3D
var spritzen := false
var druecken := false                    ## Abzug von außen (Tests, foto.gd): spritzt, als hielte der Bediener die Taste
var ende := Werk.WASSER_WEITE            ## so weit reicht der Strahl gerade (bis zur Wand)
var getroffen: Array[int] = []           ## Instanz-Ids der Zombies, die der Strahl in diesem Bild trifft

var _stand := Transform3D.IDENTITY
var _strahl: MeshInstance3D
var _kern: MeshInstance3D
var _strahl_stoffe: Array[ShaderMaterial] = []
var _nebel: CPUParticles3D
var _gischt: CPUParticles3D
var _licht: SpotLight3D
var _rauschen: AudioStreamPlayer3D
var _anzeige: Label3D
var _saeule: MeshInstance3D
var _tank_ort := Transform3D.IDENTITY
var _waffe: Waffe
var _seit := 0.0
var _laerm := 0.0
var _takt := 0.0
var _klatsch := 0.0
var _ebene := 1


## stand = Fuß des Stands (gedreht: +z = Blick des Rohrs in Ruhe), tank = Fuß des Wassertanks, ebene = Render-Ebene des
## Werkschutzes. Den Stand und den Tank selbst stellt der Raum auf (Kollision), hier kommen die beweglichen Teile dazu.
func aufbauen(b: Bunker, wurzel: Node3D, stand: Transform3D, tank_fuss: Transform3D, ebene: int) -> Wasserwerfer:
	bunker = b
	name = "Wasserwerfer"
	b.add_child(self)
	b.anker["wasserwerfer"] = self
	_stand = stand
	_tank_ort = tank_fuss
	_ebene = ebene
	dreh = Node3D.new()
	dreh.name = "WasserwerferDreh"
	dreh.transform = stand * Transform3D(Basis.IDENTITY, Vector3(0, DREH_HOEHE, 0))
	wurzel.add_child(dreh)
	var d := Requisit.teil("wasserwerfer_dreh", {}, ebene)
	if d:
		dreh.add_child(d)
	rohr = Node3D.new()
	rohr.position = Vector3(0, ROHR_HOEHE, 0)
	dreh.add_child(rohr)
	var glas := Stoffe.leucht(Color(0.92, 0.95, 1.0), 0.4)
	var r := Requisit.teil("wasserwerfer_rohr", {"leucht-werfer": glas}, ebene)
	if r:
		rohr.add_child(r)
	_licht_bauen(glas)
	_strahl_bauen()
	_anzeige_bauen()
	platz = Platz.new()
	platz.titel = "Wasserwerfer"
	platz.transform = stand * Transform3D(Basis.IDENTITY, PLATZ)
	wurzel.add_child(platz)
	platz.besetzt.connect(_besetzt)
	platz.geraeumt.connect(_geraeumt)
	platz.ohne_kaufpunkte = true   # oben steigt E wieder ab (_physics_process), kein Kaufpunkt dazwischen
	bedienung = Kaufpunkt.new()
	bedienung.einrichten("Wasserwerfer bedienen", 0, b.konto, 2.6)
	bedienung.position = stand * AUFSTIEG
	bedienung.pruefung = func(sp: Spieler) -> String: return _bedien_hindernis(sp)
	bedienung.benutzt.connect(aufsteigen)
	wurzel.add_child(bedienung)
	fuellen = Kaufpunkt.new()
	fuellen.einrichten("Wassertank füllen", Werk.WASSER_PREIS, b.konto, 2.4)
	fuellen.position = tank_fuss * Vector3(0, 1.3, 1.15)
	fuellen.pruefung = func(_sp: Spieler) -> String: return "Der Tank ist voll" if tank >= 0.99 else ""
	fuellen.benutzt.connect(func(_sp: Spieler) -> void: tank_fuellen())
	wurzel.add_child(fuellen)
	_saeule_bauen(wurzel)
	_rauschen = AudioStreamPlayer3D.new()
	_rauschen.stream = Klang.zeche("strahl")
	_rauschen.volume_db = -3.0
	_rauschen.max_distance = 40.0
	_rauschen.unit_size = 6.0
	if AudioServer.get_bus_index(&"Raum") >= 0:
		_rauschen.bus = &"Raum"
	_rauschen.position = DUESE
	rohr.add_child(_rauschen)
	return self


func _strom() -> bool:
	return bunker.licht == null or bunker.licht.strom


func bediener() -> Spieler:
	return platz.spieler if platz != null and not platz.frei() else null


func hindernis() -> String:
	return Werk.hindernis_wasser(_strom(), tank)


func _bedien_hindernis(sp: Spieler) -> String:
	if sp.platz != null:
		return "-"
	if not platz.frei():
		return "Am Wasserwerfer steht schon einer"
	return ""


func aufsteigen(sp: Spieler) -> bool:
	return platz.besetzen(sp)


func absteigen() -> void:
	if platz.frei():
		return
	platz.raeumen(_stand * ABSTIEG)
	bedienung.aktiv = false   # dieselbe Taste steigt ab und auf: kurz sperren, sonst sitzt man sofort wieder drauf
	var t := bedienung.create_tween()
	t.tween_interval(SPERRE)
	t.tween_callback(bedienung.set.bind(&"aktiv", true))


func _besetzt(sp: Spieler) -> void:
	_seit = 0.0
	_licht.visible = true
	if _strom():
		Effekte.klang_bei(bunker, Klang.zeche("pumpe"), dreh.global_position, -6.0)
	if bunker.hud and sp == bunker.spieler:
		bunker.hud.ansage(tr("Wasserwerfer: %s spritzt, %s steigt ab") % [Steuerung.taste("schiessen"), Steuerung.taste("benutzen")],
			Color(0.6, 0.82, 1.0))


func _geraeumt(_sp: Spieler) -> void:
	_waffe_frei()
	_licht.visible = false
	_spritzen_setzen(false)


func _waffe_frei() -> void:
	if _waffe != null and is_instance_valid(_waffe):
		_waffe.ruht = false
	_waffe = null


## Tank voll (bezahlt ist schon): Die Säule im Schauglas steigt, es rauscht.
func tank_fuellen() -> void:
	var vorher := tank
	tank = 1.0
	if _saeule:
		var t := _saeule.create_tween()
		t.tween_method(_saeule_setzen, vorher, 1.0, 2.2).set_trans(Tween.TRANS_SINE)
	Effekte.klang_bei(bunker, Klang.zeche("fuellen"), _tank_ort * Vector3(0, 1.5, 0.9), -4.0)


func _exit_tree() -> void:
	_waffe_frei()


func _physics_process(delta: float) -> void:
	var sp := bediener()
	getroffen.clear()
	if sp != null and sp.tot:
		platz.freigeben()
		sp = null
	if sp == null or sp.kamera == null:
		_waffe_frei()
		_spritzen_setzen(druecken and hindernis() == "")
		if spritzen:
			_spritzen(delta)
		_anzeigen()
		return
	_seit += delta
	if sp.waffe != _waffe:
		_waffe_frei()
		_waffe = sp.waffe
	if _waffe != null and is_instance_valid(_waffe):
		_waffe.ruht = true
	# Drehteil und Rohr folgen dem Blick
	var blick := -sp.kamera.global_basis.z
	# Das Drehteil hängt ohne Drehung an der Wurzel: Gier in Weltkoordinaten (+z des Rohrs = Blick)
	var gier := atan2(blick.x, blick.z)
	var nick := -asin(clampf(blick.normalized().y, -1.0, 1.0))
	dreh.rotation.y = lerp_angle(dreh.rotation.y, gier, 1.0 - exp(-delta * 18.0))
	rohr.rotation.x = lerp_angle(rohr.rotation.x, clampf(nick, deg_to_rad(-NICK_MAX), deg_to_rad(-NICK_MIN)), 1.0 - exp(-delta * 18.0))
	if sp == bunker.spieler and _seit > SPERRE and Steuerung.ist_gefangen() \
			and (Input.is_action_just_pressed("springen") or Input.is_action_just_pressed("benutzen")):
		absteigen()
		return
	var abzug := druecken or (sp == bunker.spieler and Steuerung.darf_schiessen() and Input.is_action_pressed("schiessen"))
	_spritzen_setzen(abzug and hindernis() == "")
	if spritzen:
		_spritzen(delta)
	_anzeigen()


func _spritzen_setzen(an: bool) -> void:
	if an == spritzen:
		return
	spritzen = an
	_nebel.emitting = an
	_gischt.emitting = an
	_strahl.visible = an
	_kern.visible = an
	if an:
		_rauschen.play()
	else:
		_rauschen.stop()
		if is_inside_tree() and rohr.is_inside_tree():
			Effekte.klang_bei(bunker, Klang.zeche("aus"), rohr.global_transform * DUESE, -8.0)
	spritzt.emit(an)


## Ein Bild Strahl: Tank leert sich, Wand begrenzt die Weite, jeder Zombie im Kegel wird weggedrückt.
func _spritzen(delta: float) -> void:
	tank = maxf(tank - delta / Werk.WASSER_TANK, 0.0)
	if _saeule:
		_saeule_setzen(tank)
	var duese := rohr.global_transform * DUESE
	var richtung := rohr.global_basis.z.normalized()
	ende = Werk.WASSER_WEITE
	if rohr.is_inside_tree():
		var abfrage := PhysicsRayQueryParameters3D.create(duese, duese + richtung * Werk.WASSER_WEITE, 1)
		var wand := rohr.get_world_3d().direct_space_state.intersect_ray(abfrage)
		if not wand.is_empty():
			ende = duese.distance_to(wand.position)
	_strahl_zeigen(ende)
	_gischt.global_position = duese + richtung * maxf(ende - 0.3, 0.5)
	_takt -= delta
	var schub := _takt <= 0.0
	if schub:
		_takt = TAKT
	_klatsch -= delta
	if bunker.regie == null:
		return
	var normal := Wellen.leben(maxi(bunker.regie.welle, 1), bunker.regie.stufe)
	for z: Zombie in bunker.regie.lebend:
		if not is_instance_valid(z) or z.ist_tot():
			continue
		var d := Werk.im_strahl(duese, richtung, ende + 0.4, z.global_position + Vector3(0, 1.1, 0))
		if d < 0.0:
			continue
		getroffen.append(z.get_instance_id())
		z.wegblasen(richtung, Werk.wasser_stoss(d, z.has_meta("elite")))
		if schub and d <= Werk.WASSER_NAH:
			bunker.konto.ohne_punkte = true
			z.treffer(normal * Werk.WASSER_SCHADEN * TAKT, &"koerper", z.global_position + Vector3(0, 1.1, 0), richtung)
			bunker.konto.ohne_punkte = false
		if _klatsch <= 0.0:
			_klatsch = 0.22
			Effekte.klang_bei(bunker, Klang.zeche("klatschen"), z.global_position + Vector3(0, 1.2, 0), -6.0, randf_range(0.9, 1.15))
	_laerm -= delta
	if _laerm <= 0.0:
		_laerm = 0.6
		Tarnung.laerm(get_tree(), duese, 18.0)


# --- Bild ----------------------------------------------------------------------------------------------------------

func _licht_bauen(glas: StandardMaterial3D) -> void:
	_licht = SpotLight3D.new()
	_licht.position = LAMPE
	_licht.rotation.y = PI   # strahlt nach −z: umdrehen, das Rohr zeigt nach +z
	_licht.light_color = Color(0.9, 0.95, 1.0)
	_licht.light_energy = 6.0
	_licht.spot_range = 24.0
	_licht.spot_angle = 17.0
	_licht.spot_attenuation = 0.7
	_licht.light_volumetric_fog_energy = 3.0
	_licht.shadow_enabled = true
	_licht.light_cull_mask = _ebene | Beleuchtung.ALLGEMEIN | Zombie.EBENE_ZOMBIE
	_licht.visible = false
	rohr.add_child(_licht)
	glas.emission_energy_multiplier = 0.4


const STRAHL_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float laenge = 10.0;
uniform float dichte = 1.0;   // Kern dicht, Sprühkegel drumherum dünn
float rauschen(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float v = 1.0 - UV.y;   // 0 an der Düse, 1 am Ende
	float zug = fract(v * laenge * 0.6 - TIME * 7.0);
	float faser = sin(UV.x * 70.0 + v * 9.0 + TIME * 4.0) * 0.5 + 0.5;
	float rand = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6);
	float korn = rauschen(floor(vec2(UV.x * 40.0, v * laenge * 5.0 - TIME * 30.0)));
	ALBEDO = mix(vec3(0.62, 0.76, 0.86), vec3(0.95, 0.98, 1.0), zug * 0.5 + korn * 0.3);
	float a = mix(0.14 + 0.55 * rand, 0.5 + 0.3 * rand, dichte * (1.0 - v * 0.6));
	ALPHA = a * (0.55 + 0.45 * faser) * (0.7 + 0.3 * korn) * (dichte * 0.6 + 0.4)
		* smoothstep(0.0, 0.03, v) * (1.0 - smoothstep(0.8, 1.0, v));
}
"""


func _strahl_bauen() -> void:
	_strahl = _kegel(0.0)
	_kern = _kegel(1.0)
	var tropfen := _tropfen_stoff()
	# Nebel entlang des ganzen Strahls (Kasten wächst mit der Weite), Gischt dort, wo er aufschlägt
	_nebel = _teilchen(tropfen, 110, 0.55, Vector3(0, 0, 1), 2.0, 5.0, 0.12, 0.45)
	_nebel.spread = 28.0
	_nebel.gravity = Vector3(0, -3.0, 0)
	_nebel.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rohr.add_child(_nebel)
	_gischt = _teilchen(tropfen, 50, 0.7, Vector3(0, 1, 0), 2.0, 4.5, 0.1, 0.5)
	_gischt.spread = 75.0
	_gischt.top_level = true
	rohr.add_child(_gischt)


func _kegel(dichte: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var zyl := CylinderMesh.new()
	zyl.top_radius = 1.0
	zyl.bottom_radius = 0.08 if dichte < 0.5 else 0.3
	zyl.height = 1.0
	zyl.radial_segments = 12
	zyl.rings = 6
	zyl.cap_top = false
	zyl.cap_bottom = false
	var stoff := ShaderMaterial.new()
	stoff.shader = _shader()
	stoff.set_shader_parameter("dichte", dichte)
	_strahl_stoffe.append(stoff)
	zyl.material = stoff
	m.mesh = zyl
	m.layers = _ebene | Zombie.EBENE_ZOMBIE
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	m.rotation = Vector3(PI / 2.0, 0, 0)
	rohr.add_child(m)
	return m


static var _strahl_shader: Shader


static func _shader() -> Shader:
	if _strahl_shader == null:
		_strahl_shader = Shader.new()
		_strahl_shader.code = STRAHL_SHADER
	return _strahl_shader


func _strahl_zeigen(lang: float) -> void:
	var weit := Werk.strahl_radius(lang) * 0.45
	_strahl.scale = Vector3(weit, lang, weit)
	_strahl.position = DUESE + Vector3(0, 0, lang / 2.0)
	var kern := 0.07 + lang * 0.012
	_kern.scale = Vector3(kern, lang, kern)
	_kern.position = _strahl.position
	for stoff in _strahl_stoffe:
		stoff.set_shader_parameter("laenge", lang)
	_nebel.position = DUESE + Vector3(0, 0, lang * 0.45)
	_nebel.emission_box_extents = Vector3(weit * 0.4, weit * 0.4, lang * 0.45)


func _tropfen_stoff() -> StandardMaterial3D:
	var verlauf := Gradient.new()
	verlauf.set_color(0, Color(1, 1, 1, 0.85))
	verlauf.set_color(1, Color(1, 1, 1, 0.0))
	var bild := GradientTexture2D.new()
	bild.gradient = verlauf
	bild.fill = GradientTexture2D.FILL_RADIAL
	bild.fill_from = Vector2(0.5, 0.5)
	bild.fill_to = Vector2(0.5, 0.0)
	bild.width = 32
	bild.height = 32
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = bild
	return m


func _teilchen(stoff: StandardMaterial3D, menge: int, leben: float, richtung: Vector3, v_min: float, v_max: float,
		groesse_von: float, groesse_bis: float) -> CPUParticles3D:
	var t := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = stoff
	t.mesh = quad
	t.amount = menge
	t.lifetime = leben
	t.emitting = false
	t.local_coords = false
	t.direction = richtung
	t.spread = 9.0
	t.initial_velocity_min = v_min
	t.initial_velocity_max = v_max
	t.gravity = Vector3(0, -9.8, 0)
	t.scale_amount_min = groesse_von
	t.scale_amount_max = groesse_von * 1.6
	var kurve := Curve.new()
	kurve.add_point(Vector2(0, 0.3))
	kurve.add_point(Vector2(1, groesse_bis / groesse_von))
	t.scale_amount_curve = kurve
	t.scale_amount_curve.max_value = maxf(groesse_bis / groesse_von, 1.0)
	var farben := Gradient.new()
	farben.set_color(0, Color(0.86, 0.93, 1.0, 0.4))
	farben.set_color(1, Color(0.8, 0.88, 0.95, 0.0))
	t.color_ramp = farben
	t.layers = _ebene | Zombie.EBENE_ZOMBIE
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return t


## Druckanzeige hinten am Schild für den Bediener: Tankstand in Prozent, ohne Strom rot.
func _anzeige_bauen() -> void:
	_anzeige = Label3D.new()
	Schilder.gestalten(_anzeige, "druck", Color(0.75, 0.9, 1.0))
	_anzeige.pixel_size = 0.0007
	_anzeige.font_size = 64
	_anzeige.outline_size = 0
	_anzeige.shaded = false
	_anzeige.double_sided = false
	_anzeige.position = Vector3(0.24, 0.7, 0.3)
	_anzeige.rotation = Vector3(deg_to_rad(-20.0), PI, 0)
	_anzeige.layers = _ebene
	dreh.add_child(_anzeige)


func _anzeigen() -> void:
	if _anzeige == null:
		return
	if not _strom():
		_anzeige.text = tr("KEIN STROM")
		_anzeige.modulate = Color(1.0, 0.3, 0.2)
	else:
		_anzeige.text = tr("TANK %d %%") % int(round(tank * 100.0))
		_anzeige.modulate = Color(0.75, 0.9, 1.0) if tank > 0.15 else Color(1.0, 0.5, 0.25)


func _saeule_bauen(wurzel: Node3D) -> void:
	_saeule = MeshInstance3D.new()
	var zyl := CylinderMesh.new()
	zyl.top_radius = 0.034
	zyl.bottom_radius = 0.034
	zyl.height = 1.0
	zyl.radial_segments = 10
	zyl.rings = 1
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.55, 0.75)
	m.emission_enabled = true
	m.emission = Color(0.35, 0.65, 0.95)
	m.emission_energy_multiplier = 0.8
	m.roughness = 0.1
	zyl.material = m
	_saeule.mesh = zyl
	_saeule.layers = _ebene
	_saeule.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wurzel.add_child(_saeule)
	_saeule_setzen(tank)


func _saeule_setzen(anteil: float) -> void:
	if _saeule == null:
		return
	var h := maxf(anteil, 0.002) * SCHAUGLAS_HOEHE
	_saeule.transform = _tank_ort * Transform3D(Basis.IDENTITY.scaled(Vector3(1, h, 1)), SCHAUGLAS + Vector3(0, h / 2.0, 0))
