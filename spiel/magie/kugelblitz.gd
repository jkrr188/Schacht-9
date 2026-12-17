class_name Kugelblitz
extends Node3D
## Überspannung II „Kugelblitz“ (Wirkung.ausloesen): Jede Entladung lässt eine knisternde Kugel aus Strom zurück. Sie
## treibt über den Köpfen zum nächsten Zombie und schlägt alle w.kugel_takt Sekunden in den Nächsten im Umkreis
## w.kugel_weite ein (w.kugel_schaden × Waffenschaden, kurze Lähmung). Nach w.kugel_dauer Sekunden platzt sie.
## Höchstens w.kugel_max (sonst HOECHSTENS) zugleich, auf Grad X bis zu fünf und größer. Leuchtet ohne Lampe und ohne
## Schatten (Bildrate). stufe = Grad 1 bis 10.

const GRUPPE := &"kugelblitze"
const HOECHSTENS := 3
const TEMPO := 2.6           ## m/s, mit dem sie treibt
const HOEHE := 2.2           ## über dem Boden: schwebt über den Köpfen und schlägt nach unten ein
const SUCHWEITE := 12.0      ## so weit sucht sie sich ein Ziel zum Hintreiben

var w: Dictionary = {}
var grundschaden := 0.0
var farbe := Color(0.25, 0.9, 1.0)
var stufe := 2
var rest := 4.0
var _takt := 0.2
var _flacker := 0.0
var _hof: MeshInstance3D
var _boegen: Array[MeshInstance3D] = []
var _aus := false


## Lässt eine Kugel am Ort entstehen; null, wenn schon genug unterwegs sind.
static func rufen(welt: Node, ort: Vector3, werte: Dictionary, waffen_schaden: float, f: Color) -> Kugelblitz:
	if welt == null or not welt.is_inside_tree() \
			or welt.get_tree().get_nodes_in_group(GRUPPE).size() >= int(werte.get("kugel_max", HOECHSTENS)):
		return null
	var k := Kugelblitz.new()
	k.w = werte
	k.grundschaden = waffen_schaden
	k.farbe = f
	k.stufe = int(werte.get("grad", Resonanz.grad_von_form(int(werte.get("stufe", 2)))))
	k.rest = float(werte.get("kugel_dauer", 4.0))
	welt.add_child(k)
	k.global_position = ort
	return k


func _ready() -> void:
	add_to_group(Wirkung.GRUPPE_DAUER)
	add_to_group(GRUPPE)
	add_child(Wirkung._kugel(0.1, farbe.lerp(Color.WHITE, 0.75), true))
	_hof = Wirkung._kugel(0.28, farbe, true)
	(_hof.mesh as SphereMesh).material = Wirkung._leucht(farbe, 0.45)
	add_child(_hof)
	# drei kleine Bögen um die Kugel, die jedes Mal anders liegen
	var z := RandomNumberGenerator.new()
	z.randomize()
	var stoff := Wirkung._leucht(farbe.lightened(0.4), 1.0)
	for i in 3:
		var a := Vector3(z.randf_range(-1, 1), z.randf_range(-1, 1), z.randf_range(-1, 1)).normalized() * 0.08
		var b := Vector3(z.randf_range(-1, 1), z.randf_range(-1, 1), z.randf_range(-1, 1)).normalized() * 0.45
		var bogen := MeshInstance3D.new()
		bogen.mesh = Schussspur.rohr(Schussspur.zickzack(a, b, 4, 0.04, z), 0.006, stoff)
		bogen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(bogen)
		_boegen.append(bogen)
	scale = Vector3.ONE * 0.1
	var gross := 0.7 + 0.15 * Resonanz.pracht(stufe)   # Grad V wie bisher, X deutlich größer
	create_tween().tween_property(self, "scale", Vector3.ONE * gross, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Effekte.klang_bei(get_parent(), Klang.resonanz_klang("blitz"), global_position, -4.0, 0.7)


func _process(delta: float) -> void:
	_flacker -= delta
	if _flacker <= 0.0:
		_flacker = 0.05
		_hof.scale = Vector3.ONE * randf_range(0.8, 1.25)
		for b in _boegen:
			b.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
			b.visible = randf() < 0.7


func _physics_process(delta: float) -> void:
	if _aus:
		return
	rest -= delta
	if rest <= 0.0:
		platzen()
		return
	var ziel := _naechstes(SUCHWEITE, false)
	if ziel:
		var soll := ziel.global_position + Vector3(0, HOEHE, 0)
		var weg := soll - global_position
		if weg.length() > 1.2:
			global_position += weg.normalized() * minf(TEMPO * delta, weg.length() - 1.2)
	_takt -= delta
	if _takt <= 0.0:
		_takt = float(w.get("kugel_takt", 0.35))
		_einschlagen()


## Schlägt in den nächsten Zombie im Umkreis ein (frei zu sehen).
func _einschlagen() -> void:
	var ziel := _naechstes(float(w.get("kugel_weite", 4.5)), true)
	if ziel == null:
		return
	var welt := get_parent()
	var nach := ziel.global_position + Vector3(0, 1.1, 0)
	Wirkung.blitz(welt, global_position, nach, farbe.lightened(0.3), 0.1, 0.012 + 0.004 * Resonanz.pracht(stufe))
	var richtung := (nach - global_position).normalized()
	if not Wirkung._schaden(ziel, grundschaden * float(w.get("kugel_schaden", 1.0)), nach, richtung, welt, farbe, "ueberspannung", stufe):
		Wirkung._laehmen(ziel, 0.3, farbe)
	Wirkung._funken(welt, nach, farbe, 4)
	Effekte.klang_bei(welt, Klang.resonanz_klang("blitz"), nach, -8.0, randf_range(1.1, 1.4))


func _naechstes(weite: float, sicht: bool) -> Node3D:
	var beste: Node3D = null
	var beste_d := weite * weite
	for z in Wirkung.ziele(get_tree()):
		var n := z as Node3D
		var d := n.global_position.distance_squared_to(global_position - Vector3(0, HOEHE, 0))
		if d < beste_d:
			if sicht:
				var raum := get_world_3d().direct_space_state
				if not raum.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, n.global_position + Vector3(0, 1.0, 0), 1)).is_empty():
					continue
			beste = n
			beste_d = d
	return beste


## Ende: kleiner Knall mit Funken, dann weg.
func platzen() -> void:
	if _aus:
		return
	_aus = true
	var welt := get_parent()
	Wirkung._funken(welt, global_position, farbe, 12)
	Schussspur.ring(welt, global_position, Vector3.UP, 0.15, farbe, 0.5, 4.0, 0.25)
	var t := create_tween()
	t.tween_property(self, "scale", Vector3.ONE * 0.05, 0.15)
	t.tween_callback(queue_free)
