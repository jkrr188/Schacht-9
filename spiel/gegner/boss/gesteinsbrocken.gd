class_name Gesteinsbrocken
extends Node3D
## Ein Felsbrocken, den der Grubenvogt aus dem Boden reißt und wirft: fliegt im Bogen und schlägt mit einer kleinen
## Druckwelle ein (Schaden im Umkreis, Staub, Steinsplitter, Wackeln). Hängt an der Map, nicht am Werfer.

const FLUG := 13.0
const SCHWERKRAFT := 9.8
const WEITE := 1.9                  ## Umkreis der Wucht beim Einschlag
const LEBEN := 4.0
const STEIN := Color(0.3, 0.27, 0.23)

var tempo := Vector3.ZERO
var schaden := 35.0
var ziel: Spieler
var _alter := 0.0
var _dreh := Vector3.ZERO
var _fertig := false


static func werfen(welt: Node, start: Vector3, treffpunkt: Vector3, schaden_: float, ziel_: Spieler) -> Gesteinsbrocken:
	var b := Gesteinsbrocken.new()
	b.name = "Gesteinsbrocken"
	b.schaden = schaden_
	b.ziel = ziel_
	var netz := MeshInstance3D.new()
	var kasten := BoxMesh.new()
	kasten.size = Vector3(0.55, 0.42, 0.5)
	netz.mesh = kasten
	netz.material_override = Stoffe.beton(STEIN, 0.95, 0.5)
	netz.layers = Zombie.EBENE_ZOMBIE
	b.add_child(netz)
	var kante := MeshInstance3D.new()
	var klein := BoxMesh.new()
	klein.size = Vector3(0.32, 0.3, 0.34)
	kante.mesh = klein
	kante.material_override = netz.material_override
	kante.position = Vector3(0.18, 0.16, -0.1)
	kante.rotation = Vector3(0.4, 0.7, 0.2)
	kante.layers = Zombie.EBENE_ZOMBIE
	b.add_child(kante)
	welt.add_child(b)
	b.global_position = start
	var weg := treffpunkt - start
	var zeit := clampf(weg.length() / FLUG, 0.3, 1.8)
	b.tempo = weg / zeit + Vector3(0, 0.5 * SCHWERKRAFT * zeit, 0)
	b._dreh = Vector3(randf_range(-5, 5), randf_range(-4, 4), randf_range(-5, 5))
	return b


func _physics_process(delta: float) -> void:
	if _fertig:
		return
	_alter += delta
	var alt := global_position
	tempo.y -= SCHWERKRAFT * delta
	var neu := alt + tempo * delta
	rotation += _dreh * delta
	if is_instance_valid(ziel) and not ziel.tot:
		var p := ziel.global_position + Vector3(0, 1.0, 0)
		if Geometry3D.get_closest_point_to_segment(p, alt, neu).distance_to(p) < 0.7:
			einschlagen(p)
			return
	var treffer := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(alt, neu, 1))
	if not treffer.is_empty():
		einschlagen(treffer.position)
		return
	global_position = neu
	if _alter > LEBEN:
		queue_free()


func einschlagen(ort: Vector3) -> void:
	_fertig = true
	var welt := get_parent()
	Effekte.splitter(welt, ort, Vector3.UP, STEIN, 26, 5.0)
	Effekte._partikel(welt, ort, Vector3.UP, Effekte._staub(), 16, 2.0, 1.0, Vector3(0.18, 0.18, 0.18))
	Effekte.klang_bei(welt, Klang.datei("impactSoft_heavy_001.ogg"), ort, 4.0, 0.7)
	Tarnung.laerm(get_tree(), ort, 14.0)
	if is_instance_valid(ziel) and not ziel.tot:
		var d := (ziel.global_position + Vector3(0, 0.9, 0)).distance_to(ort)
		if d < WEITE:
			ziel.schaden_nehmen(schaden * lerpf(1.0, 0.4, d / WEITE), ort)
			ziel.rueckstoss_geben(Vector2(randf_range(-1.0, 1.0), 1.6))
		if d < WEITE * 4.0:
			ziel.erschuettern(clampf(0.5 - d / (WEITE * 8.0), 0.05, 0.5))
	queue_free()
