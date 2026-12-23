class_name Befall
extends RefCounted
## „Der Befall“: Jede Resonanz überwuchert, was sie berührt. An der Waffe wächst sie vom Resonator aus über den Stahl (wenig auf
## Stufe I, fast alles auf X), am Zombie frisst sie sich von der Wunde aus über die Haut und zieht sich wieder zurück. Dasselbe Muster
## trägt der Tod der Resonanz (verwandlung.gdshader). Muster: blender/effekte.py, Shader: befall.gdshaderinc.

const WAFFE := preload("res://magie/befall.gdshader")
const HAUT := preload("res://magie/befall_haut.gdshader")
const REIHE := ["singularitaet", "ueberspannung", "echo", "kristallsaat", "seelenfaden", "zeitriss"]   ## Nummer im Shader

const WUCHS_WAFFE := [0.0, 0.24, 0.29, 0.34, 0.39, 0.48, 0.53, 0.58, 0.63, 0.68, 0.76]   ## je Waffenstufe (0 = keine)
const KACHEL_WAFFE := 0.30          ## Meter, die ein Bild des Musters auf der Waffe bedeckt
const KACHEL_HAUT := 1.15           ## … und auf dem Zombie
const ZOMBIE_DICHTE := ZombieKoerper.DICHTE

const HAUT_META := &"befall"        ## am Zombie: Überzug (ShaderMaterial)
const TWEEN_META := &"befall_tween"


## Bilder und Nummer des Musters einer Resonanz, als Werte für jeden Shader mit befall.gdshaderinc.
static func muster(art: String, farbe := Color(0, 0, 0, 0)) -> Dictionary:
	return {"form": Effektwerk.bild("befall_%s_form" % art), "glutbild": Effektwerk.bild("befall_%s_glut" % art),
		"rauschen": Effektwerk.bild("rauschen"), "art": maxi(REIHE.find(art), 0),
		"farbe": farbe if farbe.a > 0.0 else Resonanz.farbe_von(art)}


## Resonanz zu einer Farbe (die Wirkungen reichen nur ihre Farbe weiter), "" wenn es keine ist.
static func art_von(farbe: Color) -> String:
	for art: String in REIHE:
		var f := Resonanz.farbe_von(art)
		if absf(f.r - farbe.r) + absf(f.g - farbe.g) + absf(f.b - farbe.b) < 0.03:
			return art
	return ""


## Überzieht alle Netze eines Waffenmodells. quelle: Ort des Resonators im Raum des Modells, skala: Meter je Einheit des Modells.
## Gibt den gemeinsamen Stoff zurück (staerke blendet ihn, stoss lässt ihn beim Schuss aufflammen).
static func an_waffe(modell: Node3D, art: String, grad: int, skala: float, quelle: Vector3, farbe := Color(0, 0, 0, 0)) -> ShaderMaterial:
	var stoff := Effektwerk.eigener_stoff(WAFFE, muster(art, farbe))
	grad = clampi(grad, 1, Resonanz.GRADE)
	var box := Bau.umriss(modell)
	var weit := 0.0
	for i in 8:
		weit = maxf(weit, box.get_endpoint(i).distance_to(quelle))
	stoff.set_shader_parameter("weite", weit * skala)
	stoff.set_shader_parameter("wuchs", WUCHS_WAFFE[grad])
	stoff.set_shader_parameter("kachel", 1.0 / KACHEL_WAFFE)
	stoff.set_shader_parameter("leuchten", 0.55 + 0.055 * grad)
	stoff.set_shader_parameter("stoss", 0.0)
	for n in modell.find_children("*", "MeshInstance3D", true, false):
		var netz := n as MeshInstance3D
		var lage := _lage(netz, modell)
		netz.material_overlay = stoff
		netz.set_instance_shader_parameter("quelle", lage.affine_inverse() * quelle)
		netz.set_instance_shader_parameter("einheit", lage.basis.get_scale().x * skala)
	return stoff


## Lage eines Netzes im Raum des Modells (auch bevor es im Baum hängt).
static func _lage(netz: Node3D, modell: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var k: Node = netz
	while k != null and k != modell:
		if k is Node3D:
			t = (k as Node3D).transform * t
		k = k.get_parent()
	return t


static func ab_waffe(modell: Node) -> void:
	if modell == null:
		return
	for n in modell.find_children("*", "MeshInstance3D", true, false):
		var s := (n as MeshInstance3D).material_overlay as ShaderMaterial
		if s != null and s.shader == WAFFE:
			(n as MeshInstance3D).material_overlay = null


## Befällt einen Zombie: wächst in 0,09 s bis wuchs, flammt mit staerke auf und zieht sich in dauer Sekunden auf rest zurück (0 = weg).
## wunde: Ort des Treffers in der Welt (INF = Brust bzw. die letzte Wunde).
static func an_zombie(ziel: Node3D, art: String, wuchs: float, staerke := 1.0, rest := 0.0, dauer := 0.55, wunde := Vector3.INF) -> void:
	var netze := Resonanztreffer.huellen_netze(ziel)
	if netze.is_empty() or not REIHE.has(art):
		return
	var s: ShaderMaterial = ziel.get_meta(HAUT_META) if ziel.has_meta(HAUT_META) else null
	var neu := s == null
	if neu:
		s = ShaderMaterial.new()
		s.shader = HAUT
		var figur: Blockfigur = (ziel as Zombie)._figur
		var skala := maxf(netze[0].global_basis.get_scale().x, 0.01) if netze[0].is_inside_tree() else 1.0
		s.set_shader_parameter("abwicklung", abwicklung(netze[0]) * skala)
		s.set_shader_parameter("kachel", 1.0 / KACHEL_HAUT)
		s.set_shader_parameter("weite", 1.35 / skala)
		s.set_shader_parameter("stoss", 0.0)       # setzen, sonst findet der Tween sie nicht
		s.set_shader_parameter("leuchten", 1.0)
		s.set_meta(&"figur", figur.get_instance_id())
		ziel.set_meta(HAUT_META, s)
	if s.get_meta(&"art", "") != art:
		s.set_meta(&"art", art)
		var werte := muster(art)
		for name: String in werte:
			s.set_shader_parameter(name, werte[name])
		s.set_shader_parameter("wuchs", 0.0)
		neu = true
	if netze[0].is_inside_tree() and (wunde.is_finite() or neu):
		var ort := wunde if wunde.is_finite() else ziel.global_position + Vector3(0, 1.15, 0)
		s.set_shader_parameter("quelle", netze[0].global_transform.affine_inverse() * ort)
	for n in netze:
		n.material_overlay = s
	if ziel.has_meta(TWEEN_META):
		var alt: Tween = ziel.get_meta(TWEEN_META)
		if alt and alt.is_valid():
			alt.kill()
	var jetzt := float(s.get_shader_parameter("wuchs"))
	var bis := maxf(wuchs, jetzt)
	var t := ziel.create_tween()
	t.tween_property(s, "shader_parameter/wuchs", bis, 0.09).from(maxf(jetzt, 0.12)).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(s, "shader_parameter/stoss", clampf(staerke, 0.0, 1.6) * 0.5, 0.03)
	t.parallel().tween_property(s, "shader_parameter/leuchten", 0.9 + staerke * 0.35, 0.05)
	t.tween_property(s, "shader_parameter/stoss", 0.0, 0.3).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(s, "shader_parameter/wuchs", rest, dauer).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(s, "shader_parameter/leuchten", 0.8, dauer)
	if rest <= 0.001:
		t.tween_callback(_ab.bind(ziel.get_instance_id()))
	ziel.set_meta(TWEEN_META, t)


## Nimmt den Überzug wieder ab (Kennung statt Knoten: der Zombie kann schon weg sein).
static func _ab(kennung: int) -> void:
	var ziel := instance_from_id(kennung) as Node3D
	if ziel == null:
		return
	for n in Resonanztreffer.huellen_netze(ziel):
		if n.material_overlay is ShaderMaterial and (n.material_overlay as ShaderMaterial).shader == HAUT:
			n.material_overlay = null


## Größe der Zombie-Textur in Metern (vor der Skalierung): so liegt das Muster auf jedem Zombie gleich groß.
static func abwicklung(netz: MeshInstance3D) -> Vector2:
	var s := netz.material_override as ShaderMaterial
	if s == null:
		s = netz.get_active_material(0) as ShaderMaterial
	var bild := s.get_shader_parameter("atlas") as Texture2D if s else null
	return bild.get_size() / ZOMBIE_DICHTE if bild else Vector2(2.9, 2.9)
