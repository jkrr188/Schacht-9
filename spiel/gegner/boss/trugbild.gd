class_name Trugbild
extends Node
## Trugbild des Gastgebers: hängt an einem Zombie, der genauso aussieht wie er. Es zählt nicht zur Welle (keine Punkte,
## kein Kill), zerfällt nach dauer Sekunden oder wenn es stirbt zu rotem Rauch – ohne Leiche, Kopf oder Kästen.

const SORTE := "trugbild"

var zombie: Zombie
var dauer := 16.0
var _weg := false


func _ready() -> void:
	zombie = get_parent() as Zombie
	if zombie == null:
		return
	zombie.verletzt.connect(_verletzt)
	zombie.set_meta(Resonanztod.TOD_META, true)   # keine Resonanz-Tode: ein Trugbild zerfällt immer nur zu Rauch


func _physics_process(delta: float) -> void:
	if zombie == null or _weg:
		return
	dauer -= delta
	if dauer <= 0.0:
		vergehen()


func _verletzt(_z: Zombie, _zone: StringName, _menge: float, toedlich: bool) -> void:
	if toedlich:
		# vor dem Tod verbergen: Zombie._sterben wirft dann weder Kopf noch Kästen ab
		zombie._figur.visible = false
		_rauch()
		zombie.zerfallen.call_deferred()
	elif is_instance_valid(zombie._figur):
		Effekte._partikel(zombie.get_parent(), zombie.global_position + Vector3(0, 1.4 * zombie.groesse, 0), Vector3.UP,
			Effekte._staub(), 6, 1.2, 0.6, Vector3(0.1, 0.1, 0.1))


## Löst sich in Rauch auf (Zeit um, oder der Gastgeber ist tot).
func vergehen() -> void:
	if _weg or zombie == null or not zombie.is_inside_tree():
		return
	_weg = true
	_rauch()
	zombie.zurueckziehen()


func _rauch() -> void:
	_weg = true
	Gastgeber.rauch(zombie.get_parent(), zombie.global_position + Vector3(0, 1.0 * zombie.groesse, 0))
