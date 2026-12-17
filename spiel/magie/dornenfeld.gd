class_name Dornenfeld
extends Node3D
## Kristallsaat II „Dornenfeld“ (Kristallkeim.platzen): Wo ein Kristall platzt, schießen Kristalldornen aus dem Boden.
## Wer im Feld steht, läuft mit w.dornen_bremse seines Tempos (Zombie.zeitfeld_setzen) und nimmt alle TAKT Sekunden
## w.dornen_schaden × Waffenschaden. Nach w.dornen_dauer ziehen sich die Dornen zurück. Höchstens HOECHSTENS Felder
## zugleich. Alle Dornen sind ein Netz (ein Zeichenaufruf), ohne Schatten und ohne Lampe.
## Krone „Kristallwald“ (Grad X, w.berst_schaden > 0): am Ende bersten die Dornen und schießen Splitter in alle
## Richtungen (berst_schaden × Waffenschaden im Feld und einen Meter darum). stufe = Grad 1 bis 10.

const GRUPPE := &"dornenfelder"
const HOECHSTENS := 4
const TAKT := 0.5
const HOEHE := 1.5           ## so weit darüber oder darunter zählt ein Zombie noch als im Feld

var w: Dictionary = {}
var grundschaden := 0.0
var farbe := Color(0.3, 1.0, 0.45)
var stufe := 2
var radius := 2.2
var rest := 3.0
var _takt := 0.0
var _drin: Dictionary = {}   ## instance_id → WeakRef
var _dornen: MeshInstance3D
var _aus := false


## Lässt ein Feld am Boden unter ort wachsen; null, wenn schon genug Felder stehen.
static func wachsen(welt: Node, ort: Vector3, werte: Dictionary, waffen_schaden: float, f: Color) -> Dornenfeld:
	if welt == null or not welt.is_inside_tree() or welt.get_tree().get_nodes_in_group(GRUPPE).size() >= HOECHSTENS:
		return null
	var feld := Dornenfeld.new()
	feld.w = werte
	feld.grundschaden = waffen_schaden
	feld.farbe = f
	feld.stufe = int(werte.get("grad", Resonanz.grad_von_form(int(werte.get("stufe", 2)))))
	feld.radius = float(werte.get("dornen_radius", 2.2))
	feld.rest = float(werte.get("dornen_dauer", 3.0))
	welt.add_child(feld)
	var boden := ort
	var raum := (welt as Node3D).get_world_3d().direct_space_state if welt is Node3D else null
	if raum:
		var unten := raum.intersect_ray(PhysicsRayQueryParameters3D.create(ort + Vector3.UP * 0.3, ort + Vector3.DOWN * 3.0, 1))
		if not unten.is_empty():
			boden = unten.position
	feld.global_position = boden
	return feld


func _ready() -> void:
	add_to_group(Wirkung.GRUPPE_DAUER)
	add_to_group(GRUPPE)
	var glas := StandardMaterial3D.new()
	glas.albedo_color = Color(farbe.r * 0.3, farbe.g * 0.55, farbe.b * 0.38, 0.88)
	glas.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glas.roughness = 0.08
	glas.metallic = 0.3
	glas.emission_enabled = true
	glas.emission = farbe
	glas.emission_energy_multiplier = 1.8
	glas.rim_enabled = true
	var z := RandomNumberGenerator.new()
	z.randomize()
	var netz := SurfaceTool.new()
	netz.begin(Mesh.PRIMITIVE_TRIANGLES)
	netz.set_material(glas)
	var anzahl := int(10 + radius * 5.0)
	for i in anzahl:
		var winkel := z.randf() * TAU
		var abstand := sqrt(z.randf()) * radius
		var laenge := z.randf_range(0.35, 0.95) * (1.0 - abstand / radius * 0.4) * (0.7 + 0.15 * Resonanz.pracht(stufe))
		var dorn := Schussspur.kristall_mesh(laenge * 0.13, laenge, glas)
		var neig := Vector3(cos(winkel), 0, sin(winkel)) * z.randf_range(0.1, 0.45) + Vector3.UP
		var b := Schussspur.basis_zu(neig.normalized())
		var ort := Vector3(cos(winkel), 0, sin(winkel)) * abstand
		netz.append_from(dorn, 0, Transform3D(b, ort + b.y * laenge * 0.42))
	_dornen = MeshInstance3D.new()
	_dornen.mesh = netz.commit()
	_dornen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dornen.scale = Vector3(1.0, 0.02, 1.0)
	add_child(_dornen)
	create_tween().tween_property(_dornen, "scale", Vector3.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Schussspur.ring(get_parent(), global_position + Vector3(0, 0.05, 0), Vector3.UP, 0.3, farbe, 1.0, radius / 0.3, 0.3, 0.94)
	Effekte.klang_bei(get_parent(), Klang.resonanz_klang("splitter"), global_position, -2.0, 0.6)


func _physics_process(delta: float) -> void:
	if _aus:
		return
	rest -= delta
	if rest <= 0.0:
		vergehen()
		return
	_takt -= delta
	if _takt > 0.0:
		return
	_takt = TAKT
	var jetzt := {}
	var welt := get_parent()
	for z in Wirkung.ziele(get_tree()):
		var n := z as Node3D
		var weg := n.global_position - global_position
		if absf(weg.y) > HOEHE or Vector2(weg.x, weg.z).length() > radius:
			continue
		var id := n.get_instance_id()
		jetzt[id] = weakref(n)
		if n is Zombie and not _drin.has(id):
			(n as Zombie).zeitfeld_setzen(get_instance_id(), float(w.get("dornen_bremse", 0.4)))
		Wirkung._schaden(n, grundschaden * float(w.get("dornen_schaden", 0.7)), n.global_position + Vector3(0, 0.4, 0), Vector3.UP,
			welt, farbe, "kristallsaat", stufe)
	for id: int in _drin:
		if not jetzt.has(id):
			_loesen(_drin[id])
	_drin = jetzt


func _loesen(ref: WeakRef) -> void:
	var z := ref.get_ref() as Zombie
	if is_instance_valid(z):
		z.zeitfeld_setzen(get_instance_id(), 1.0)


func _exit_tree() -> void:
	for ref in _drin.values():
		_loesen(ref)
	_drin.clear()


## Die Dornen ziehen sich in den Boden zurück.
func vergehen() -> void:
	if _aus:
		return
	_aus = true
	for ref in _drin.values():
		_loesen(ref)
	_drin.clear()
	if float(w.get("berst_schaden", 0.0)) > 0.0:
		_bersten()
		_dornen.visible = false
		var weg := create_tween()
		weg.tween_interval(0.1)
		weg.tween_callback(queue_free)
		return
	var t := create_tween()
	t.tween_property(_dornen, "scale", Vector3(1.0, 0.02, 1.0), 0.3).set_ease(Tween.EASE_IN)
	t.tween_callback(queue_free)


## Kristallwald: die Dornen zerspringen, Splitter fliegen nach allen Seiten und treffen alles im Feld und knapp darum.
func _bersten() -> void:
	var welt := get_parent()
	var mitte := global_position + Vector3(0, 0.5, 0)
	var glas := Wirkung._leucht(farbe.lightened(0.2), 0.95)
	var splitter := Schussspur.teilchen(welt, mitte, Schussspur.kristall_mesh(0.04, 0.2, glas), 48, 0.9)
	splitter.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	splitter.emission_sphere_radius = radius * 0.6
	splitter.direction = Vector3.UP
	splitter.spread = 80.0
	splitter.initial_velocity_min = 4.0
	splitter.initial_velocity_max = 9.0
	splitter.angular_velocity_min = -720.0
	splitter.angular_velocity_max = 720.0
	splitter.gravity = Vector3(0, -12.0, 0)
	Schussspur.ring(welt, global_position + Vector3(0, 0.08, 0), Vector3.UP, 0.3, farbe, 1.0, (radius + 1.0) / 0.3, 0.3, 0.93)
	Effekte.lichtblitz(welt, mitte, farbe, 3.0, radius + 3.0)
	Effekte.klang_bei(welt, Klang.resonanz_klang("splitter"), mitte, 2.0, 0.8)
	var weite := radius + 1.0
	for z in Wirkung.ziele(get_tree()):
		var n := z as Node3D
		var weg := n.global_position - global_position
		if absf(weg.y) > HOEHE or Vector2(weg.x, weg.z).length() > weite:
			continue
		var raus := Vector3(weg.x, 0.4, weg.z).normalized()
		Wirkung._schaden(n, grundschaden * float(w.berst_schaden), n.global_position + Vector3(0, 0.8, 0), raus, welt, farbe,
			"kristallsaat", stufe)
