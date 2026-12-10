class_name Seelenlicht
extends Node3D
## Seelenfaden „Seelenwacht“ (Wirkung.ausloesen): Jeder Kill ruft ein Seelenlicht, das um den Spieler kreist
## (höchstens w.lichter zugleich). Kommt ein Zombie dem Spieler näher als w.weite, stürzt sich ein Licht auf ihn:
## Schaden (w.licht_schaden × Waffenschaden), ein Kill heilt den Spieler. Nach w.licht_dauer verglimmt es.
## Leuchtet ohne Lampe und ohne Schatten (Bildrate).

const GRUPPE := &"seelenlichter"
const KREIS := 1.1           ## Abstand vom Spieler beim Kreisen
const HOEHE := 1.0            ## auf Brusthöhe, so zieht es unten durchs Bild
const TAKT := 0.15           ## so oft sieht es sich nach Zombies um
const FLUG := 0.22           ## Sekunden für den Sturzflug
const BEUTE_META := &"seelenlicht_beute"   ## am Zombie: ein Licht ist schon zu ihm unterwegs

var spieler: Spieler
var w: Dictionary = {}       ## Werte aus Resonanz.seelenfaden
var grundschaden := 0.0
var farbe := Color.RED
var stufe := 1
var phase := 0.0
var rest := 30.0
var _winkel := 0.0
var _takt := 0.0
var _beute: WeakRef = null
var _start := Vector3.ZERO
var _flug := 0.0
var _weg := false            ## stürzt sich gerade oder verglimmt: zählt nicht mehr mit
var _stoff: StandardMaterial3D


## Ruft ein neues Licht am Ort des Kills, wenn der Spieler noch nicht genug hat. Sonst frischt es das älteste auf.
static func rufen(welt: Node, ort: Vector3, sp: Spieler, werte: Dictionary, waffen_schaden: float, f: Color) -> Seelenlicht:
	if not is_instance_valid(sp) or sp.tot:
		return null
	var eigene := von(sp)
	if eigene.size() >= int(werte.lichter):
		var aeltestes: Seelenlicht = eigene[0]
		for l: Seelenlicht in eigene:
			if l.rest < aeltestes.rest:
				aeltestes = l
		aeltestes.rest = float(werte.licht_dauer)
		return null
	var licht := Seelenlicht.new()
	licht.spieler = sp
	licht.w = werte
	licht.grundschaden = waffen_schaden
	licht.farbe = f
	licht.stufe = int(werte.get("stufe", 1))
	licht.rest = float(werte.licht_dauer)
	licht.phase = TAU * float(eigene.size()) / float(maxi(int(werte.lichter), 1))
	welt.add_child(licht)
	licht.global_position = ort
	return licht


## Die kreisenden Lichter eines Spielers.
static func von(sp: Spieler) -> Array:
	return sp.get_tree().get_nodes_in_group(GRUPPE).filter(func(l): return l.spieler == sp and not l._weg)


func _ready() -> void:
	add_to_group(Wirkung.GRUPPE_DAUER)
	add_to_group(GRUPPE)
	_stoff = Wirkung._leucht(farbe, 0.75)
	var hof := Wirkung._kugel(0.11, farbe, true)
	hof.mesh.material = _stoff
	add_child(hof)
	add_child(Wirkung._kugel(0.045, farbe.lightened(0.7), true))
	# feine Spur hinter dem Licht
	var spur := CPUParticles3D.new()
	spur.amount = 10
	spur.lifetime = 0.45
	spur.local_coords = false
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 0.025
	box.material = Wirkung._leucht(farbe, 0.8)
	spur.mesh = box
	spur.gravity = Vector3(0, 0.3, 0)
	spur.initial_velocity_max = 0.1
	spur.scale_amount_min = 0.5
	spur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spur)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(spieler) or spieler.tot:
		queue_free()
		return
	if _beute != null:
		_stuerzen(delta)
		return
	if _weg:
		return
	rest -= delta
	if rest <= 0.0:
		_verglimmen()
		return
	_winkel += delta * 2.4
	var a := _winkel + phase
	var soll := spieler.global_position + Vector3(cos(a) * KREIS, HOEHE + sin(a * 1.7) * 0.12, sin(a) * KREIS)
	global_position = global_position.lerp(soll, 1.0 - exp(-7.0 * delta))
	_takt -= delta
	if _takt <= 0.0:
		_takt = TAKT
		_suchen()


## Nächster lebender Zombie, der dem Spieler zu nahe kommt und frei zu sehen ist.
func _suchen() -> void:
	var weite := float(w.weite)
	var beste: Node3D = null
	var beste_d := weite * weite
	for z in Wirkung.ziele(get_tree()):
		var n := z as Node3D
		if n.has_meta(BEUTE_META):
			continue   # ein anderes Licht ist schon unterwegs
		var d := n.global_position.distance_squared_to(spieler.global_position)
		if d < beste_d and absf(n.global_position.y - spieler.global_position.y) < 2.0:
			beste = n
			beste_d = d
	if beste == null:
		return
	var raum := get_world_3d().direct_space_state
	if not raum.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, beste.global_position + Vector3(0, 1.1, 0), 1)).is_empty():
		return
	beste.set_meta(BEUTE_META, true)
	_beute = weakref(beste)
	_start = global_position
	_flug = 0.0
	_weg = true


func _stuerzen(delta: float) -> void:
	var z := _beute.get_ref() as Node3D
	if not is_instance_valid(z) or (z.has_method("ist_tot") and z.ist_tot()):
		if is_instance_valid(z) and z.has_meta(BEUTE_META):
			z.remove_meta(BEUTE_META)
		_beute = null
		_weg = false   # Ziel schon tot: zurück in den Kreis
		return
	_flug += delta
	var t := minf(_flug / FLUG, 1.0)
	var nach := z.global_position + Vector3(0, 1.1, 0)
	global_position = _start.lerp(nach, t * t)
	if t < 1.0:
		return
	z.remove_meta(BEUTE_META)
	var welt := get_parent()
	var richtung := (nach - _start).normalized()
	if Wirkung._schaden(z, grundschaden * float(w.licht_schaden), nach, richtung, welt, farbe, "seelenfaden", stufe):
		spieler.gesundheit.heilen(float(w.heilung) * 0.5)
	Wirkung._funken(welt, nach, farbe, 10 + stufe * 3)
	Effekte.klang_bei(welt, Klang.resonanz_klang("seele"), nach, -2.0, 0.8)
	queue_free()


func _exit_tree() -> void:
	if _beute == null:
		return
	var z := _beute.get_ref() as Node3D
	if is_instance_valid(z) and z.has_meta(BEUTE_META):
		z.remove_meta(BEUTE_META)


func _verglimmen() -> void:
	_weg = true
	var t := create_tween()
	t.tween_property(self, "scale", Vector3.ONE * 0.05, 0.4)
	t.tween_callback(queue_free)
