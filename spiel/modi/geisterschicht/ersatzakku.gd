class_name Ersatzakku
extends Node3D
## Ersatzakku für die Kopflampe (Geisterschicht): Ein toter Zombie lässt manchmal einen fallen. Er liegt am Boden,
## glimmt grün, damit man ihn im Dunkeln findet, und wird im Vorbeigehen aufgenommen. Nach einer Weile verlischt er.

const NEHMEN := 1.4      ## so nah muss man heran (m)
const LIEGT := 60.0      ## so lange bleibt er liegen

var lampe: Kopflampe
var _zeit := 0.0
var _glut: StandardMaterial3D


static func fallen_lassen(welt: Node3D, ort: Vector3, lampe_: Kopflampe) -> Ersatzakku:
	var a := Ersatzakku.new()
	a.lampe = lampe_
	welt.add_child(a)
	a.global_position = ort + Vector3(0, 0.08, 0)
	a.rotation.y = randf() * TAU
	return a


func _ready() -> void:
	_glut = Stoffe.leucht(Color(0.45, 1.0, 0.4), 3.0)
	for teil: Array in [[Vector3.ZERO, Vector3(0.09, 0.15, 0.06), Stoffe.farbe(Color(0.1, 0.11, 0.1), 0.6)],
			[Vector3(0, 0.0, 0.031), Vector3(0.06, 0.1, 0.004), _glut],
			[Vector3(0, 0.085, 0), Vector3(0.035, 0.02, 0.03), Stoffe.metall(Color(0.7, 0.62, 0.35), 0.35, 1.0)]]:
		var m := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = teil[1]
		box.material = teil[2]
		m.mesh = box
		m.position = teil[0]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	rotation.z = deg_to_rad(80.0)   # liegt auf der Seite


func _process(delta: float) -> void:
	_zeit += delta
	_glut.emission_energy_multiplier = 2.0 + 1.6 * sin(_zeit * 4.0)
	if _zeit > LIEGT:
		queue_free()
		return
	if not is_instance_valid(lampe) or not is_instance_valid(lampe.spieler) or lampe.spieler.tot:
		return
	if lampe.spieler.global_position.distance_to(global_position) < NEHMEN:
		nehmen()


func nehmen() -> void:
	if is_instance_valid(lampe):
		lampe.laden(Geisterschicht.AKKU_FUND)
		Effekte.klang_bei(get_parent(), Klang.kaufen(), global_position, -6.0, 1.3)
		Steuerung.melden(tr("Ersatzakku · Kopflampe %d %%") % roundi(lampe.akku))
	queue_free()
