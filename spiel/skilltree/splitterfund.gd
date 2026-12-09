class_name Splitterfund
extends Node3D
## Ein Kernsplitter, den ein Zombie fallen ließ (Skilltree-Knoten Kernmagnet): schwebt violett leuchtend über dem
## Boden, zieht zum Spieler, wenn er nahe kommt, und wird beim Berühren eingesammelt (Talente.einsammeln).
## Nach LEBENSDAUER Sekunden flackert er und vergeht. Leuchtet ohne Licht und Schatten, damit die Bildrate hält.

const LEBENSDAUER := 40.0
const ZUG_WEITE := 4.5      ## ab hier fliegt er zum Spieler
const NEHMEN := 0.9         ## so nah = eingesammelt
const FARBE := Color(0.72, 0.46, 1.0)

var talente: Talente
var wert := Skilltree.KERNSPLITTER_FUND
var alter := 0.0
var _kristall: Node3D
var _zieht := false


func _ready() -> void:
	_kristall = Node3D.new()
	add_child(_kristall)
	var stoff := StandardMaterial3D.new()
	stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stoff.albedo_color = FARBE.lightened(0.25)
	stoff.emission_enabled = true
	stoff.emission = FARBE
	stoff.emission_energy_multiplier = 3.0
	var kern := StandardMaterial3D.new()
	kern.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	kern.albedo_color = Color(1, 0.95, 1, 1)
	for i in 3:
		var spitze := MeshInstance3D.new()
		var prisma := PrismMesh.new()
		prisma.size = Vector3(0.09, 0.26 - i * 0.05, 0.09)
		prisma.material = stoff
		spitze.mesh = prisma
		spitze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spitze.rotation = Vector3(0.0, i * 2.1, (i - 1) * 0.5)
		spitze.position = Vector3((i - 1) * 0.04, 0.0, 0.0)
		_kristall.add_child(spitze)
	var glanz := MeshInstance3D.new()
	var kugel := SphereMesh.new()
	kugel.radius = 0.035
	kugel.height = 0.07
	kugel.material = kern
	glanz.mesh = kugel
	glanz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kristall.add_child(glanz)
	# Schein um den Kristall: großes, schwaches Billboard
	var schein := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.7, 0.7)
	var hof := StandardMaterial3D.new()
	hof.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hof.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hof.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hof.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hof.albedo_texture = _hof_textur()
	hof.albedo_color = Color(FARBE, 0.55)
	quad.material = hof
	schein.mesh = quad
	schein.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kristall.add_child(schein)
	# springt aus dem Zombie heraus
	_kristall.scale = Vector3.ONE * 0.1
	create_tween().tween_property(_kristall, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _physics_process(delta: float) -> void:
	alter += delta
	_kristall.rotation.y += delta * 2.4
	_kristall.position.y = 0.12 * sin(alter * 3.0)
	if alter > LEBENSDAUER - 4.0:
		_kristall.visible = fmod(alter * 8.0, 1.0) > 0.35
	if alter > LEBENSDAUER:
		queue_free()
		return
	if talente == null or not is_instance_valid(talente.spieler) or talente.spieler.tot:
		return
	var ziel := talente.spieler.global_position + Vector3(0, 1.0, 0)
	var abstand := global_position.distance_to(ziel)
	if abstand < ZUG_WEITE or _zieht:
		_zieht = true
		global_position = global_position.move_toward(ziel, delta * (5.0 + (ZUG_WEITE - minf(abstand, ZUG_WEITE)) * 3.0))
	if abstand < NEHMEN:
		nehmen()


func nehmen() -> void:
	if is_queued_for_deletion():
		return
	if talente:
		talente.einsammeln(wert)
		Wirkung._funken(get_parent(), global_position, FARBE, 10)
		Effekte.klang_bei(get_parent(), Klang.resonanz_klang("splitter"), global_position, -6.0, 1.5)
	queue_free()


static var _hof: Texture2D


static func _hof_textur() -> Texture2D:
	if _hof == null:
		var verlauf := Gradient.new()
		verlauf.set_color(0, Color(1, 1, 1, 1))
		verlauf.set_color(1, Color(1, 1, 1, 0))
		var t := GradientTexture2D.new()
		t.gradient = verlauf
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 64
		t.height = 64
		_hof = t
	return _hof
