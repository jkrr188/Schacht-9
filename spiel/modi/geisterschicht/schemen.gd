class_name Schemen
extends Node3D
## Erscheinung der Geisterschicht: Weit vorn im Dunkeln steht eine lange, schwarze Gestalt mit zwei fahlen Augen und
## sieht herüber. Fängt der Kegel der Kopflampe sie ein, hält man den Blick auf ihr oder kommt man näher, ist sie mit
## einem Flüstern weg, und die Lampe zuckt. Sonst geht sie nach ein paar Sekunden von selbst. Tut nichts, nur Stimmung.
## Ihr Körper ist fast schwarz und schluckt das Licht: im Kegel ein dunkler Umriss, im Dunkeln nur die Augen.

const WEITE := Vector2(8.0, 13.0)  ## so weit vor dem Spieler erscheint sie (m): am Rand dessen, was die Lampe zeigt
const NAH := 5.5                   ## näher als das: weg
const DAUER := 7.0                 ## höchstens so lange steht sie da
const IM_KEGEL := 0.95             ## Kosinus: so genau zeigt der Lampenkegel (oder der Blick) auf sie
const KEGEL_ZEIT := 0.3            ## so lange im Kegel, dann verschwindet sie
const BLICK_ZEIT := 0.9            ## so lange angestarrt (ohne Lampe), dann auch
const RICHTUNGEN := [0.0, 18.0, -18.0, 32.0, -32.0]   ## Grad neben der Blickrichtung, in denen ein Platz gesucht wird

var spieler: Spieler
var lampe: Kopflampe
var weg := false
var _zeit := 0.0
var _im_kegel := 0.0
var _augen: StandardMaterial3D
var _koerper: StandardMaterial3D


## Sucht vor dem Spieler einen Platz im Dunkeln (freie Sicht dorthin, Boden darunter) und stellt die Gestalt hin.
## null, wenn nirgends Platz ist.
static func erscheinen(welt: Node3D, sp: Spieler, lampe_: Kopflampe, zufall: RandomNumberGenerator) -> Schemen:
	var ort := platz(welt, sp, zufall)
	if ort == Vector3.INF:
		return null
	var s := Schemen.new()
	s.spieler = sp
	s.lampe = lampe_
	welt.add_child(s)
	s.global_position = ort
	var hin := sp.global_position - ort
	s.rotation.y = atan2(hin.x, hin.z)
	return s


static func platz(welt: Node3D, sp: Spieler, zufall: RandomNumberGenerator) -> Vector3:
	var raum := welt.get_world_3d().direct_space_state
	var auge := sp.kopf.global_position if sp.kopf else sp.global_position + Vector3(0, 1.6, 0)
	var vorne := -sp.kamera.global_basis.z if sp.kamera else Vector3.FORWARD
	vorne.y = 0.0
	if vorne.length() < 0.1:
		return Vector3.INF
	vorne = vorne.normalized()
	for grad: float in RICHTUNGEN:
		var r := vorne.rotated(Vector3.UP, deg_to_rad(grad))
		var frei := WEITE.y + 1.5
		var treffer := raum.intersect_ray(PhysicsRayQueryParameters3D.create(auge, auge + r * frei, 1))
		if not treffer.is_empty():
			frei = auge.distance_to(treffer.position)
		var weit := minf(zufall.randf_range(WEITE.x, WEITE.y), frei - 1.2)
		if weit < WEITE.x:
			continue
		var oben := auge + r * weit
		var boden := raum.intersect_ray(PhysicsRayQueryParameters3D.create(oben, oben + Vector3.DOWN * 3.5, 1))
		if boden.is_empty() or absf((boden.position as Vector3).y - sp.global_position.y) > 1.0:
			continue
		return boden.position
	return Vector3.INF


func _ready() -> void:
	_koerper = StandardMaterial3D.new()
	_koerper.albedo_color = Color(0.02, 0.02, 0.024)
	_koerper.roughness = 1.0
	_koerper.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_augen = Stoffe.leucht(Color(0.82, 0.92, 1.0), 8.0)
	_augen.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# lang und dürr, die Arme hängen bis zu den Knien, der Kopf etwas vorgeneigt
	for teil: Array in [[Vector3(0, 1.5, 0), Vector3(0.42, 0.8, 0.2)], [Vector3(-0.11, 0.55, 0), Vector3(0.15, 1.1, 0.15)],
			[Vector3(0.11, 0.55, 0), Vector3(0.15, 1.1, 0.15)], [Vector3(-0.29, 1.32, 0.02), Vector3(0.11, 1.05, 0.11)],
			[Vector3(0.29, 1.32, 0.02), Vector3(0.11, 1.05, 0.11)], [Vector3(0, 2.08, 0.05), Vector3(0.28, 0.32, 0.28)]]:
		_kasten(teil[0], teil[1], _koerper)
	for x in [-0.07, 0.07]:
		_kasten(Vector3(x * 1.1, 2.11, 0.195), Vector3(0.06, 0.035, 0.01), _augen)
	modulate_setzen(0.0)
	var t := create_tween()
	t.tween_method(modulate_setzen, 0.0, 1.0, 0.6)


func _kasten(ort: Vector3, groesse: Vector3, stoff: Material) -> void:
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = groesse
	box.material = stoff
	m.mesh = box
	m.position = ort
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func modulate_setzen(a: float) -> void:
	_koerper.albedo_color.a = a * 0.97
	_augen.albedo_color.a = a
	_augen.emission_energy_multiplier = 8.0 * a


func _process(delta: float) -> void:
	if weg or not is_instance_valid(spieler):
		return
	_zeit += delta
	var brust := global_position + Vector3(0, 1.5, 0)
	var d := Vector2(spieler.global_position.x - global_position.x, spieler.global_position.z - global_position.z).length()
	if d < NAH or spieler.tot:
		verschwinden(true)
		return
	if _zeit > DAUER:
		verschwinden(false)
		return
	# im Lampenkegel (oder lange angestarrt): weg
	var hell := is_instance_valid(lampe) and lampe.helligkeit() > 0.05
	var von := lampe.global_position if hell else spieler.kamera.global_position
	var achse := -(lampe.global_basis.z if hell else spieler.kamera.global_basis.z)
	var trifft := achse.normalized().dot((brust - von).normalized()) > IM_KEGEL
	_im_kegel = _im_kegel + delta if trifft else maxf(_im_kegel - delta, 0.0)
	if _im_kegel >= (KEGEL_ZEIT if hell else BLICK_ZEIT):
		verschwinden(true)


## Weg ist sie: mit Flüstern und Zucken der Lampe (erschrocken) oder lautlos (ist von selbst gegangen).
func verschwinden(erschrocken: bool) -> void:
	if weg:
		return
	weg = true
	if erschrocken:
		Effekte.klang_bei(get_parent(), Kleinklang.fluestern(), global_position + Vector3(0, 1.8, 0), -3.0, randf_range(0.85, 1.05))
		if is_instance_valid(lampe):
			lampe.stoeren(0.18)
	var t := create_tween()
	t.tween_method(modulate_setzen, 1.0, 0.0, 0.12 if erschrocken else 1.2)
	t.tween_callback(queue_free)
