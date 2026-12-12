class_name Rohkristall
extends Node3D
## Ein Rohkristall zum Aufsammeln: bricht aus einer Druse oder fällt von einem Zombie der Grube. Springt heraus, schwebt
## blau glimmend über dem Boden, zieht zum Spieler, wenn er nahe kommt, und landet beim Berühren in der Tasche
## (Schichtwerk.kristall_nehmen). Nach LEBENSDAUER Sekunden flackert er und vergeht. Leuchtet ohne Licht und Schatten.
## Aus Rohkristallen fertigen die Stationsmaschinen Meisterstücke und Dinge (Zweige).

const LEBENSDAUER := 60.0
const ZUG_WEITE := 4.0      ## ab hier fliegt er zum Spieler
const NEHMEN := 0.9         ## so nah = eingesammelt
const FARBE := Grubenbau.KRISTALL

var schicht: Schichtwerk
var alter := 0.0
var _kristall: Node3D
var _zieht := false
var _fall := Vector3.ZERO    ## Sprung aus der Druse: fällt danach auf Schwebehöhe


func _ready() -> void:
	_kristall = Node3D.new()
	add_child(_kristall)
	var stoff := Stoffe.kristall(FARBE, 3.2)
	# ein kleiner Brocken aus drei schiefen Spitzen
	for i in 3:
		var spitze := MeshInstance3D.new()
		var prisma := PrismMesh.new()
		prisma.size = Vector3(0.08, 0.22 - i * 0.04, 0.08)
		prisma.material = stoff
		spitze.mesh = prisma
		spitze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spitze.rotation = Vector3(0.0, i * 2.1, (i - 1) * 0.55)
		spitze.position = Vector3((i - 1) * 0.035, 0.0, 0.0)
		_kristall.add_child(spitze)
	var schein := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.6, 0.6)
	var hof := StandardMaterial3D.new()
	hof.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hof.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hof.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hof.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	hof.albedo_texture = Splitterfund._hof_textur()
	hof.albedo_color = Color(FARBE, 0.5)
	quad.material = hof
	schein.mesh = quad
	schein.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kristall.add_child(schein)
	_kristall.scale = Vector3.ONE * 0.1
	create_tween().tween_property(_kristall, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Lässt ihn aus einer Wand springen: erst ein Stück in richtung, dann sinkt er auf Schwebehöhe.
func springen(richtung: Vector3) -> void:
	_fall = richtung


func _physics_process(delta: float) -> void:
	alter += delta
	_kristall.rotation.y += delta * 2.0
	_kristall.position.y = 0.1 * sin(alter * 3.0)
	if _fall != Vector3.ZERO:
		global_position += _fall * delta
		_fall = _fall.move_toward(Vector3.ZERO, delta * 6.0)
	if alter > LEBENSDAUER - 4.0:
		_kristall.visible = fmod(alter * 8.0, 1.0) > 0.35
	if alter > LEBENSDAUER:
		queue_free()
		return
	if schicht == null or not is_instance_valid(schicht) or not is_instance_valid(schicht.spieler) or schicht.spieler.tot:
		return
	var ziel := schicht.spieler.global_position + Vector3(0, 1.0, 0)
	var abstand := global_position.distance_to(ziel)
	if (abstand < ZUG_WEITE and alter > 0.4) or _zieht:
		_zieht = true
		global_position = global_position.move_toward(ziel, delta * (5.0 + (ZUG_WEITE - minf(abstand, ZUG_WEITE)) * 3.0))
	if abstand < NEHMEN:
		nehmen()


func nehmen() -> void:
	if is_queued_for_deletion():
		return
	if schicht and is_instance_valid(schicht):
		schicht.kristall_nehmen(1)
		Wirkung._funken(get_parent(), global_position, FARBE, 8)
		Effekte.klang_bei(get_parent(), Klang.maschine("kristall"), global_position, -6.0)
	queue_free()
