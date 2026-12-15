class_name Schildkuppel
extends Node3D
## Schildkuppel des Anzugs (Mark IV, Zahlen in Marks): eine Wabenkuppel steht KUPPEL_DAUER Sekunden an der Stelle, an
## der sie gezündet wurde. Wer darin steht (auch Mitspieler), den trifft kein Schlag; Zombies, die hineinlaufen,
## prallen am Rand ab und fliegen zurück (Zombie.wegblasen, Bosse stehen fest, kommen aber auch nicht zum Schlag).
## Hinausschießen geht. Bild: der Waben-Shader des Prallschilds (Prallschild.stoff_neu) auf einer Halbkugel, ein Ring
## am Boden, ein Emitter in der Mitte; Klang: Anzugklang „kuppel“. Hängt an der Map und räumt sich selbst weg.

const FARBE := Color(0.35, 0.85, 1.0)

var besitzer: Spieler
var radius := Marks.KUPPEL_RADIUS
var rest := Marks.KUPPEL_DAUER
var abgeprallt := 0               ## so viele Zombies hat sie zurückgeworfen (Tests)
var _zeit := 0.0
var _stoff: ShaderMaterial
var _ring: StandardMaterial3D
var _zuletzt := {}                ## Zombie (Instanz-Id) → Zeit des letzten Abprallers
var _treffer := 9.0


static func aufbauen(welt: Node, ort: Vector3, sp: Spieler) -> Schildkuppel:
	var k := Schildkuppel.new()
	k.besitzer = sp
	welt.add_child(k)
	k.global_position = ort
	return k


func _ready() -> void:
	var kugel := SphereMesh.new()
	kugel.radius = radius
	kugel.height = radius
	kugel.is_hemisphere = true
	kugel.radial_segments = 48
	kugel.rings = 14
	var haube := MeshInstance3D.new()
	haube.mesh = kugel
	_stoff = Prallschild.stoff_neu(false)
	_stoff.set_shader_parameter("farbe", FARBE)
	_stoff.set_shader_parameter("staerke", 1.5)
	_stoff.set_shader_parameter("aufbau", 0.0)
	haube.material_override = _stoff
	haube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(haube)
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.07
	torus.outer_radius = radius + 0.05
	torus.rings = 64
	torus.ring_segments = 6
	_ring = Stoffe.leucht(FARBE, 3.0)
	var ring := MeshInstance3D.new()
	ring.mesh = torus
	ring.material_override = _ring
	ring.position.y = 0.03
	ring.scale.y = 0.35
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ring)
	# Emitter in der Mitte: ein flacher Geber, aus dem die Kuppel steht
	var geber := Requisit.teil("anzug_feldspule", {}, Zombie.EBENE_ZOMBIE)
	if geber:
		geber.scale = Vector3(0.6, 0.22, 0.6)
		geber.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(geber)
	for kind in [haube, ring]:
		(kind as VisualInstance3D).layers = Zombie.EBENE_ZOMBIE
	var welt := get_parent()
	Effekte.klang_bei(welt, Anzugklang.klang("kuppel"), global_position + Vector3(0, 1.0, 0), 0.0)
	Effekte.lichtblitz(welt, global_position + Vector3(0, 1.0, 0), FARBE, 3.5, radius * 2.2, 0.5)
	Tarnung.laerm(get_tree(), global_position, Marks.KUPPEL_LAERM)


## Steht ort (Füße) in der Kuppel?
func drin(ort: Vector3) -> bool:
	var weg := ort - global_position
	return Vector2(weg.x, weg.z).length() < radius and weg.y > -1.0 and weg.y < radius


func _physics_process(delta: float) -> void:
	_zeit += delta
	rest -= delta
	_treffer += delta
	# Aufbau in einer Drittelsekunde, am Ende flackert sie und fällt zusammen
	var steht := smoothstep(0.0, 0.35, _zeit) * smoothstep(0.0, 0.3, rest)
	var flackern := 1.0 if rest > 1.0 else 0.65 + 0.35 * sin(_zeit * 38.0)
	_stoff.set_shader_parameter("aufbau", steht)
	_stoff.set_shader_parameter("staerke", 1.5 * flackern)
	_stoff.set_shader_parameter("treffer_alter", _treffer)
	_ring.emission_energy_multiplier = 3.0 * steht * flackern
	if rest <= 0.0:
		queue_free()
		return
	# wer drin steht, den trifft nichts
	for sp in _spieler():
		if drin(sp.global_position):
			sp.unverwundbar_bis = maxf(sp.unverwundbar_bis, sp.tarnung.uhr + 0.12)
	# Zombies prallen am Rand ab
	for ziel in Wirkung.ziele(get_tree()):
		var z := ziel as Zombie
		if z == null or not drin(z.global_position):
			continue
		var id := z.get_instance_id()
		if _zeit - float(_zuletzt.get(id, -9.0)) < Marks.KUPPEL_TAKT:
			continue
		_zuletzt[id] = _zeit
		var weg := z.global_position - global_position
		var hinaus := Vector3(weg.x, 0, weg.z).normalized() if Vector2(weg.x, weg.z).length() > 0.05 else Vector3.FORWARD
		z.wegblasen(hinaus, Marks.KUPPEL_STOSS)
		z.stossen(hinaus, 1.2)
		abgeprallt += 1
		_treffer = 0.0
		_stoff.set_shader_parameter("treffer_richtung", (hinaus + Vector3(0, 0.3, 0)).normalized())
		var rand := global_position + hinaus * radius + Vector3(0, 1.1, 0)
		Effekte.funken(get_parent(), rand, hinaus, 8)
		Effekte.klang_bei(get_parent(), Klang.datei("forceField_000.ogg"), rand, -8.0, randf_range(1.1, 1.3))


func _spieler() -> Array[Spieler]:
	var alle: Array[Spieler] = []
	if is_instance_valid(besitzer):
		alle.append(besitzer)
	for k in get_tree().get_nodes_in_group(Zielwahl.GRUPPE):
		if k is Spieler and not alle.has(k):
			alle.append(k as Spieler)
	return alle
