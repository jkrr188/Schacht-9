class_name Stampfring
extends MeshInstance3D
## Druckring des Stampfers (Schubdüsen, Mark II): ein flacher blauer Ring läuft am Boden vom Spieler bis an den Rand
## des Umkreises und verblasst. Ohne Schatten, ohne Licht (den Blitz macht Effekte.lichtblitz).

const DAUER := 0.42

var _radius := 3.0
var _zeit := 0.0
var _stoff: StandardMaterial3D
var _schein: StandardMaterial3D


static func zeigen(welt: Node, ort: Vector3, radius: float) -> Stampfring:
	var r := Stampfring.new()
	r._radius = radius
	var netz := TorusMesh.new()
	netz.inner_radius = 0.93
	netz.outer_radius = 1.0
	netz.rings = 40
	netz.ring_segments = 6
	r.mesh = netz
	r._stoff = StandardMaterial3D.new()
	r._stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	r._stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	r._stoff.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	r._stoff.cull_mode = BaseMaterial3D.CULL_DISABLED
	r._stoff.albedo_color = Color(Marks.FARBE, 0.8)
	r.material_override = r._stoff
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.scale = Vector3(0.3, 0.05, 0.3)
	welt.add_child(r)
	r.global_position = ort + Vector3(0, 0.06, 0)
	# dahinter ein breiter, schwacher Schein, der dem Ring nachläuft
	var schein := MeshInstance3D.new()
	var breit := TorusMesh.new()
	breit.inner_radius = 0.55
	breit.outer_radius = 0.93
	breit.rings = 40
	breit.ring_segments = 4
	schein.mesh = breit
	r._schein = r._stoff.duplicate() as StandardMaterial3D
	r._schein.albedo_color = Color(Marks.FARBE, 0.12)
	schein.material_override = r._schein
	schein.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	schein.scale.y = 0.2
	r.add_child(schein)
	return r


func _process(delta: float) -> void:
	_zeit += delta
	var t := clampf(_zeit / DAUER, 0.0, 1.0)
	var weit := lerpf(0.3, _radius, 1.0 - (1.0 - t) * (1.0 - t))
	scale = Vector3(weit, lerpf(0.12, 0.02, t), weit)
	_stoff.albedo_color.a = 0.8 * (1.0 - t)
	_schein.albedo_color.a = 0.12 * (1.0 - t) * (1.0 - t)
	if t >= 1.0:
		queue_free()
