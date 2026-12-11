class_name Wurfflasche
extends Node3D
## Eine geworfene Flasche des Sommeliers: fliegt im Bogen (Schwerkraft) und dreht sich. Trifft sie den Spieler, kostet
## das Leben; an Wänden und am Boden zerspringt sie in grüne Scherben, das Klirren lockt Zombies an. Hängt an der Map,
## nicht am Werfer, damit sie auch weiterfliegt, wenn er fällt.

const FLUG := 11.0                  ## m/s im Mittel (bestimmt die Flugzeit)
const TREFFER := 0.55               ## so nah an Kopf oder Brust trifft sie
const SCHWERKRAFT := 9.8
const LEBEN := 4.0
const GLAS := Color(0.12, 0.3, 0.14)

var tempo := Vector3.ZERO
var schaden := 15.0
var ziel: Spieler
var zerbrochen := false

var _alter := 0.0
var _dreh := Vector3.ZERO


static func werfen(welt: Node, start: Vector3, treffpunkt: Vector3, schaden_: float, ziel_: Spieler) -> Wurfflasche:
	var f := Wurfflasche.new()
	f.name = "Wurfflasche"
	f.schaden = schaden_
	f.ziel = ziel_
	var netz := MeshInstance3D.new()
	netz.mesh = Montur.netz_von("weinflasche")
	netz.scale = Vector3.ONE * Montur.MASS * 1.5
	netz.layers = Zombie.EBENE_ZOMBIE
	netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.add_child(netz)
	welt.add_child(f)
	f.global_position = start
	var weg := treffpunkt - start
	var zeit := clampf(weg.length() / FLUG, 0.25, 1.6)
	f.tempo = weg / zeit + Vector3(0, 0.5 * SCHWERKRAFT * zeit, 0)
	f._dreh = Vector3(randf_range(8, 14), randf_range(-3, 3), randf_range(-3, 3))
	return f


func _physics_process(delta: float) -> void:
	if zerbrochen:
		return
	_alter += delta
	var alt := global_position
	tempo.y -= SCHWERKRAFT * delta
	var neu := alt + tempo * delta
	rotation += _dreh * delta
	# Spieler: nächster Punkt der Flugbahn dieses Schritts an Brust bzw. Kopf
	if is_instance_valid(ziel) and not ziel.tot:
		for hoehe: float in [0.9, 1.5]:
			var p := ziel.global_position + Vector3(0, hoehe, 0)
			if Geometry3D.get_closest_point_to_segment(p, alt, neu).distance_to(p) < TREFFER:
				ziel.schaden_nehmen(schaden, alt)
				zerspringen(p, -tempo.normalized())
				return
	var strahl := PhysicsRayQueryParameters3D.create(alt, neu, 1)
	var treffer := get_world_3d().direct_space_state.intersect_ray(strahl)
	if not treffer.is_empty():
		zerspringen(treffer.position, treffer.normal)
		return
	global_position = neu
	if _alter > LEBEN:
		queue_free()


func zerspringen(ort: Vector3, normale: Vector3) -> void:
	zerbrochen = true
	var welt := get_parent()
	Effekte.splitter(welt, ort, normale, GLAS, 18, 3.0)
	Effekte.splitter(welt, ort, normale, Color(0.32, 0.03, 0.06), 10, 2.0)   # Rotwein
	Effekte.klang_bei(welt, Klang.resonanz_klang("splitter"), ort, 0.0, randf_range(0.8, 1.0))
	Tarnung.laerm(get_tree(), ort, 9.0)
	queue_free()
