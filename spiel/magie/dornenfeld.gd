class_name Dornenfeld
extends Node3D
## Kristallsaat II „Dornenfeld“ (Kristallkeim.platzen): Wo ein Kristall platzt, schießen Kristalldornen aus dem Boden.
## Wer im Feld steht, läuft mit w.dornen_bremse seines Tempos (Zombie.zeitfeld_setzen) und nimmt alle TAKT Sekunden
## w.dornen_schaden × Waffenschaden. Nach w.dornen_dauer ziehen sich die Dornen zurück. Höchstens HOECHSTENS Felder
## zugleich. Die Dornen sind Drusen und Kristalle in drei MultiMeshes (Kristallwuchs), ohne Schatten; ein schwacher Schein ohne Schatten.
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
var _dornen: Array[ShaderMaterial] = []
var _spitzen := PackedVector3Array()   ## Orte an den Dornen (Welt), aus denen die Splitter kommen
var _licht: OmniLight3D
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
	feld.position = ort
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
	var p := Resonanz.pracht(stufe)
	# Nester aus je einer Druse und einem Kranz schräger Spitzen, in der Mitte die höchsten; sie brechen als Welle von innen nach außen durch
	var formen := ["druse_%d" % randi_range(1, 2), "kristall_%d" % randi_range(1, 2), "kristall_3"]
	var lagen: Array[Array] = [[], [], []]
	var verzug: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
	var nester := int(3 + radius * 3.2)
	for i in nester:
		var winkel := i * 2.399 + randf_range(-0.4, 0.4)
		var abstand := sqrt((i + randf() * 0.8) / nester) * radius * 0.92
		var mitte := Vector3(cos(winkel), 0, sin(winkel)) * abstand
		var hoch := randf_range(0.55, 0.95) * (1.0 - abstand / radius * 0.5) * (0.80 + 0.12 * p)
		for k in 5:
			var form := 0 if k == 0 else 1 + k % 2
			var w := randf() * TAU
			var aus := Vector3(cos(w), 0, sin(w)) * (0.0 if k == 0 else 1.0)
			var laenge := hoch * (1.0 if k == 0 else randf_range(0.35, 1.05))
			var raus := (aus * randf_range(0.15, 0.75) + mitte.normalized() * 0.2 * abstand / radius + Vector3(randfn(0, 0.08), 1.0, randfn(0, 0.08))).normalized()
			lagen[form].append(Kristallwuchs.lage(mitte + aus * randf_range(0.10, 0.26) - raus * laenge * 0.08, raus, laenge, randf_range(0.7, 1.15)))
			verzug[form].append(clampf(abstand / radius * 0.75 + randf() * 0.25, 0.0, 1.0))
	for f in 3:
		var liste: Array[Transform3D] = []
		liste.assign(lagen[f])
		var m := Kristallwuchs.strauss(self, formen[f], liste, verzug[f], farbe, {"glut": 0.95, "ueber": 0.22})
		_dornen.append(m.material_override)
		for l in liste:
			_spitzen.append(l * Vector3(0, randf_range(0.2, 0.8), 0))
	_licht = OmniLight3D.new()
	_licht.light_color = farbe
	_licht.light_energy = 0.0
	_licht.omni_range = radius + 1.2
	_licht.shadow_enabled = false
	_licht.light_specular = 0.3
	_licht.light_volumetric_fog_energy = 0.4
	_licht.distance_fade_enabled = true
	_licht.distance_fade_begin = 14.0
	_licht.distance_fade_length = 4.0
	_licht.position.y = 0.45
	add_child(_licht)
	if get_parent() is Bunker:
		_im_bereich.call_deferred()
	var t := create_tween().set_parallel()
	for s in _dornen:
		t.tween_property(s, "shader_parameter/wuchs", 1.0, 0.42).from(0.0)
	var nachbarn := get_tree().get_nodes_in_group(GRUPPE).size()   # mehrere Felder teilen sich das Licht, sonst säuft der Raum in Grün ab
	t.tween_property(_licht, "light_energy", (0.35 + 0.08 * p) / nachbarn, 0.3)
	_durchbruch.call_deferred(p)   # der Ort steht erst nach wachsen() fest
	Effekte.klang_bei(get_parent(), Klang.resonanz_klang("splitter"), global_position, -2.0, 0.6)


## Der Schein beleuchtet nur den eigenen Bereich, sonst schiene er durch die Wände.
func _im_bereich() -> void:
	var ebene := Bunker.ebene_bei(global_position)
	if ebene != 0:
		_licht.light_cull_mask = ebene | Beleuchtung.ALLGEMEIN


## Der Boden reißt auf: Erdbrocken fliegen hoch und bleiben liegen, Staub wälzt sich nach außen.
func _durchbruch(p: float) -> void:
	var welt := get_parent()
	if not Effektwerk.steht(welt) or not is_inside_tree():
		return
	var ort := global_position
	var orte := PackedVector3Array()
	for i in int(12 + 4 * p):
		var w := randf() * TAU
		orte.append(ort + Vector3(cos(w), 0.02, sin(w)) * sqrt(randf()) * radius * 0.85)
	Kristallwuchs.bruch(welt, orte, ort - Vector3(0, 0.8, 0), ort.y, farbe, {"form": "brocken_%d" % randi_range(1, 3), "gross": Vector2(0.05, 0.20), "tempo": Vector2(0.6, 2.4),
		"hoch": 1.8, "dauer": 2.4, "stein": true})
	Effektwerk.rauch(welt, ort + Vector3(0, 0.12, 0), {"menge": 4 + int(p), "farbe": Color(0.24, 0.21, 0.18), "deckung": 0.42, "dichte": 0.7, "von": 0.15, "gross": Vector2(0.7, 1.2), "dauer": 1.5,
		"ring": Vector2(radius * 0.2, radius * 0.7), "tempo": Vector2(0.3, 1.0), "schwer": -0.05, "flach": 0.6})
	Effektwerk.brandfleck(welt, ort, Vector3.UP, "brand_russ", {"breit": radius * 2.3, "deckung": 0.75, "kraft": 0.0, "bleibt": rest + 1.0})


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


## Die Dornen werden trüb, reißen und zerbröseln (auf Grad X bersten sie).
func vergehen() -> void:
	if _aus:
		return
	_aus = true
	for ref in _drin.values():
		_loesen(ref)
	_drin.clear()
	if float(w.get("berst_schaden", 0.0)) > 0.0:
		_bersten()
		hide()
		var weg := create_tween()
		weg.tween_interval(0.1)
		weg.tween_callback(queue_free)
		return
	var t := create_tween().set_parallel()
	t.tween_callback(remove_from_group.bind(GRUPPE)).set_delay(0.3)   # danach nur noch Bild: zählt nicht mehr als Feld
	for s in _dornen:
		t.tween_property(s, "shader_parameter/truebe", 1.0, 0.35).from(0.0)
		t.tween_property(s, "shader_parameter/vergehen", 1.0, 0.9).from(0.0).set_delay(0.2)
	t.tween_property(_licht, "light_energy", 0.0, 0.4)
	Kristallwuchs.staub(get_parent(), global_position + Vector3(0, 0.3, 0), radius * 0.6, 22, 0.5, {"stoss": 0.3, "dauer": 1.6})
	Kristallwuchs.bruch(get_parent(), _welt(_spitzen.slice(0, 20)), global_position, global_position.y, farbe, {"gross": Vector2(0.03, 0.10), "tempo": Vector2(0.1, 0.6),
		"hoch": 0.2, "dauer": 1.6, "glut": 0.25})
	t.chain().tween_callback(queue_free)


func _welt(orte: PackedVector3Array) -> PackedVector3Array:
	return global_transform * orte


## Kristallwald: die Dornen zerspringen, Splitter fliegen nach allen Seiten und treffen alles im Feld und knapp darum.
func _bersten() -> void:
	var welt := get_parent()
	var mitte := global_position + Vector3(0, 0.5, 0)
	var p := Resonanz.pracht(stufe)
	var orte := _welt(_spitzen)
	Kristallwuchs.bruch(welt, orte, global_position - Vector3(0, 0.2, 0), global_position.y, farbe, {"form": "brocken_%d" % randi_range(1, 3), "gross": Vector2(0.08, 0.24),
		"tempo": Vector2(0.8, 3.0), "hoch": 1.5, "dauer": 2.8, "glut": 0.8})
	Kristallwuchs.platzen(welt, orte, mitte - Vector3(0, 0.3, 0), global_position.y, farbe, p, radius + 1.0)
	Kristallwuchs.staub(welt, mitte, radius * 0.6, 26, 2.2)
	Effektwerk.welle(welt, global_position + Vector3(0, 0.25, 0), Vector3.UP, Vector2(0.4, radius + 1.0), {"farbe": farbe, "dauer": 0.35, "dicke": 0.09, "kraft": 0.5,
		"schweif": 1.0, "brechung": 0.016})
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
