class_name Bordgeschuetz
extends Node3D
## Bordgeschütz der Grubenbahn auf dem Drehkranz am Schützenplatz. Wer dort steht, hat es in der Hand: Es folgt dem
## Blick rundum, die eigene Waffe ruht so lange (Waffe.ruht). Keine Munition, dafür wird es heiß: Dauerfeuer bis zum
## Anschlag sperrt es, bis es abgekühlt ist (Bahnwerte.GESCHUETZ_*). Schüsse gehen vom Auge aus wie bei jeder Waffe,
## durchschlagen einen Gegner und treffen Schießdinge. Der Knoten sitzt in der Mitte des Drehkranzes.

const ARM := Vector3(0, 0.4, 0.6)       ## Schildzapfen relativ zur Kranzmitte (im gedrehten Schlitten)
const MUENDUNG := Vector3(0, 0.02, 0.92)
const GLUT := Color(1.0, 0.35, 0.1)

var bahn: Grubenbahn
var platz: Platz
var hitze := 0.0
var ueberhitzt := false
var hitze_faktor := 1.0         ## Stellschrauben der Schicht (Umformer: Kühlrippen)
var schaden_faktor := 1.0
var schuesse := 0

var _schlitten: Node3D
var _wiege: Node3D
var _blitz: OmniLight3D
var _flamme: MeshInstance3D
var _mantel: StandardMaterial3D
var _klang: AudioStreamPlayer
var _pause := 0.0
var _seit := 10.0
var _rueck := 0.0
var _blitz_zeit := 0.0
var _waffe: Waffe            ## die Waffe, die gerade ruht
var _zisch := 0.0


func einrichten(b: Grubenbahn, schuetzenplatz: Platz) -> void:
	bahn = b
	platz = schuetzenplatz
	_schlitten = Node3D.new()
	add_child(_schlitten)
	_wiege = Node3D.new()
	_wiege.position = ARM
	_schlitten.add_child(_wiege)
	_wiege.add_child(Requisit.teil("bahn_geschuetz", {}, Zombie.EBENE_ZOMBIE))
	# Glut am Lauf, wenn es heiß wird (dünne Hülle um den Kühlmantel)
	_mantel = StandardMaterial3D.new()
	_mantel.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mantel.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mantel.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mantel.albedo_color = Color(GLUT, 0.0)
	var huelle := MeshInstance3D.new()
	var zyl := CylinderMesh.new()
	zyl.top_radius = 0.06
	zyl.bottom_radius = 0.06
	zyl.height = 0.6
	zyl.radial_segments = 10
	zyl.rings = 1
	zyl.material = _mantel
	huelle.mesh = zyl
	huelle.rotation.x = PI / 2.0
	huelle.position = Vector3(0, 0.02, 0.46)
	huelle.layers = Zombie.EBENE_ZOMBIE
	huelle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wiege.add_child(huelle)
	_flamme = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.34, 0.34)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.albedo_color = Color(1.0, 0.8, 0.45, 0.9)
	fm.albedo_texture = _stern()
	quad.material = fm
	_flamme.mesh = quad
	_flamme.position = MUENDUNG
	_flamme.visible = false
	_flamme.layers = Zombie.EBENE_ZOMBIE
	_flamme.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_wiege.add_child(_flamme)
	_blitz = OmniLight3D.new()
	_blitz.light_color = Color(1.0, 0.78, 0.45)
	_blitz.omni_range = 9.0
	_blitz.light_energy = 0.0
	_blitz.shadow_enabled = false
	_blitz.position = MUENDUNG
	_wiege.add_child(_blitz)
	_klang = AudioStreamPlayer.new()
	_klang.stream = Klang.schuss("gewehr")
	_klang.max_polyphony = 6
	_klang.volume_db = -3.0
	_klang.pitch_scale = 0.82
	add_child(_klang)


func _exit_tree() -> void:
	_waffe_frei()


func schuetze() -> Spieler:
	return platz.spieler if platz != null and not platz.frei() else null


func _process(delta: float) -> void:
	_seit += delta
	_pause = maxf(_pause - delta, 0.0)
	hitze = Bahnwerte.hitze_neu(hitze, _seit, delta)
	if ueberhitzt and hitze < Bahnwerte.GESCHUETZ_FREI:
		ueberhitzt = false
	_rueck = move_toward(_rueck, 0.0, delta * 0.9)
	_blitz_zeit -= delta
	_blitz.light_energy = 5.0 if _blitz_zeit > 0.0 else 0.0
	_flamme.visible = _blitz_zeit > 0.0
	_mantel.albedo_color.a = smoothstep(0.45, 1.0, hitze) * 0.75
	var sp := schuetze()
	if sp == null or sp.tot or sp.kamera == null:
		_waffe_frei()
		# ohne Schützen sinkt der Lauf langsam nach vorn unten
		_wiege.rotation.x = lerp_angle(_wiege.rotation.x, deg_to_rad(14.0), 1.0 - exp(-delta * 2.0))
		return
	# die eigene Waffe ruht, solange man am Geschütz steht (auch nach einem Waffenwechsel)
	if sp.waffe != _waffe:
		_waffe_frei()
		_waffe = sp.waffe
	if _waffe != null and is_instance_valid(_waffe):
		_waffe.ruht = true
	# Schlitten und Wiege folgen dem Blick
	var blick := -sp.kamera.global_basis.z
	var lokal := global_basis.inverse() * blick
	var gier := atan2(lokal.x, lokal.z)
	var nick := -asin(clampf(lokal.y, -1.0, 1.0))
	_schlitten.rotation.y = lerp_angle(_schlitten.rotation.y, gier, 1.0 - exp(-delta * 22.0))
	_wiege.rotation.x = lerp_angle(_wiege.rotation.x, clampf(nick, deg_to_rad(-38.0), deg_to_rad(24.0)), 1.0 - exp(-delta * 22.0))
	_wiege.position = ARM - Vector3(0, 0, _rueck)
	if Steuerung.darf_schiessen() and Input.is_action_pressed("schiessen"):
		if ueberhitzt:
			_zisch -= delta
			if Input.is_action_just_pressed("schiessen") or _zisch <= 0.0:
				_zisch = 0.5
				Effekte.klang_bei(bahn.bunker, Klang.klick(), _wiege.global_position, -6.0, 0.7)
		elif _pause <= 0.0:
			_schuss(sp)


func _waffe_frei() -> void:
	if _waffe != null and is_instance_valid(_waffe):
		_waffe.ruht = false
		_waffe.ziehen()
	_waffe = null


func _schuss(sp: Spieler) -> void:
	_pause = 1.0 / Bahnwerte.GESCHUETZ_RATE
	_seit = 0.0
	schuesse += 1
	hitze = minf(hitze + Bahnwerte.GESCHUETZ_HITZE * hitze_faktor, 1.0)
	if hitze >= 1.0:
		ueberhitzt = true
		Effekte.klang_bei(bahn.bunker, Klang.bahn("bremse"), _wiege.global_position, -14.0, 1.6)
	_rueck = 0.05
	_blitz_zeit = 0.045
	_flamme.rotation.z = randf() * TAU
	_klang.pitch_scale = randf_range(0.78, 0.86)
	_klang.play()
	sp.erschuettern(0.06)
	sp.kamera_stoss(Vector3(randf_range(0.25, 0.5), randf_range(-0.3, 0.3), 0.0))
	Tarnung.laerm(get_tree(), global_position, 30.0)
	var welt: Node = bahn.bunker
	var raum := get_world_3d().direct_space_state
	var start := sp.kamera.global_position
	var b := sp.kamera.global_basis
	var richtung := Waffe.streuen(-b.z, Bahnwerte.GESCHUETZ_STREUUNG, b.x, b.y)
	var ausnahmen: Array[RID] = [sp.get_rid(), bahn._koerper.get_rid()]
	var von := start
	var getroffen := {}
	var ende := start + richtung * 90.0
	for schritt in 16:
		var abfrage := PhysicsRayQueryParameters3D.create(von, start + richtung * 200.0, Waffe.MASKE_SCHUSS, ausnahmen)
		abfrage.collide_with_areas = true
		var ergebnis := raum.intersect_ray(abfrage)
		if ergebnis.is_empty():
			break
		var ziel: Object = ergebnis.collider
		var punkt: Vector3 = ergebnis.position
		ende = punkt
		if not (ziel is Area3D and ziel.has_meta("zone")):
			var antwort := Schiessding.melden(ziel, punkt, richtung, Bahnwerte.GESCHUETZ_SCHADEN)
			if antwort == 2:
				ausnahmen.append(ergebnis.rid)
				von = punkt
				continue
			if antwort == 0:
				Effekte.einschlag(welt, punkt, ergebnis.normal, start)
			break
		ausnahmen.append(ergebnis.rid)
		von = punkt
		var gegner = ziel.get_meta("besitzer")
		var id: int = gegner.get_instance_id()
		if getroffen.has(id):
			continue
		var zone: StringName = ziel.get_meta("zone")
		var menge := Bahnwerte.GESCHUETZ_SCHADEN * schaden_faktor * (2.0 if zone == &"kopf" else 1.0) * (0.6 if getroffen.size() > 0 else 1.0) * sp.schaden_faktor
		getroffen[id] = true
		if is_instance_valid(gegner) and not gegner.ist_tot():
			Elite.stufe_quelle = Elite.BAHN   # das Bordgeschütz bricht Kristallpanzer (gegner/elite/)
			gegner.treffer(menge, zone, punkt, richtung)
			Elite.stufe_quelle = -1
			Effekte.blut(welt, punkt, richtung, zone == &"kopf")
			Effekte.schadenszahl(welt, punkt, menge, zone == &"kopf")
		if getroffen.size() >= 2:
			break
	_spur(welt, _wiege.global_transform * MUENDUNG, ende)


## Leuchtspur von der Mündung zum Treffpunkt: ein dünner heller Strich, der sofort verblasst.
func _spur(welt: Node, von: Vector3, nach: Vector3) -> void:
	var lang := von.distance_to(nach)
	if lang < 1.5:
		return
	var mi := MeshInstance3D.new()
	var kasten := BoxMesh.new()
	kasten.size = Vector3(0.018, minf(lang, 14.0), 0.018)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.85, 0.5, 0.8)
	kasten.material = m
	mi.mesh = kasten
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.layers = 1
	welt.add_child(mi)
	var richtung := (nach - von) / lang
	var mitte := von + richtung * (lang * randf_range(0.35, 0.65))
	mi.global_transform = Transform3D(Schussspur.basis_zu(richtung), mitte)
	var t := mi.create_tween()
	t.tween_property(m, "albedo_color:a", 0.0, 0.09)
	t.tween_callback(mi.queue_free)


static var _stern_bild: Texture2D


## Mündungsfeuer: weicher Stern, einmal gezeichnet.
static func _stern() -> Texture2D:
	if _stern_bild == null:
		var g := 48
		var bild := Image.create(g, g, false, Image.FORMAT_RGBA8)
		for y in g:
			for x in g:
				var p := (Vector2(x, y) + Vector2(0.5, 0.5)) / g * 2.0 - Vector2.ONE
				var r := p.length()
				var w := atan2(p.y, p.x)
				var zacken := 0.55 + 0.45 * pow(absf(cos(w * 2.5)), 3.0)
				var a := clampf(1.0 - r / zacken, 0.0, 1.0)
				bild.set_pixel(x, y, Color(1, 1, 1, a * a))
		_stern_bild = ImageTexture.create_from_image(bild)
	return _stern_bild
