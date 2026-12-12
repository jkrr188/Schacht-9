class_name Kristallsaat
extends Node3D
## Kristallsaat (Obersteiger und Mutterader): Am Boden glimmt ein Ring auf und füllt sich, der Fels knistert, und nach
## einer guten Sekunde schießt dort ein Sporn aus Kristall aus dem Boden. Wer dann noch im Ring steht, wird getroffen;
## wer ausweicht, nicht. Der Sporn bleibt kurz stehen und versinkt wieder. Ohne Kollision (verstellt keinen Weg).
## Modell kristallsporn aus blender/bunker/quest.py.

signal aufgegangen(getroffen: int)

const STEHT := 2.4                    ## so lange bleibt der Sporn stehen
const FARBE := Color(0.4, 0.9, 1.0)

var schaden := LetzteSchicht.SAAT_SCHADEN
var warnung := LetzteSchicht.SAAT_WARNUNG
var farbe := FARBE
var spieler: Callable                 ## () -> Array der Spieler
var getroffen := 0
var auf := false

var _ring: MeshInstance3D
var _scheibe: MeshInstance3D
var _stoff: StandardMaterial3D
var _zeit := 0.0


## Setzt eine Saat an den Ort (Bodenhöhe). wer: Callable() -> Array[Spieler].
static func setzen(welt: Node, ort: Vector3, wer: Callable, menge := LetzteSchicht.SAAT_SCHADEN, ton := FARBE,
		vorlauf := LetzteSchicht.SAAT_WARNUNG) -> Kristallsaat:
	var s := Kristallsaat.new()
	s.schaden = menge
	s.farbe = ton
	s.warnung = vorlauf
	s.spieler = wer
	welt.add_child(s)
	s.global_position = ort
	return s


func _ready() -> void:
	_stoff = StandardMaterial3D.new()
	_stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_stoff.albedo_color = Color(farbe, 0.55)
	_stoff.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = LetzteSchicht.SAAT_WEITE - 0.07
	torus.outer_radius = LetzteSchicht.SAAT_WEITE
	torus.rings = 20
	torus.ring_segments = 4
	_ring.mesh = torus
	_ring.material_override = _stoff
	_ring.position.y = 0.06
	_ring.scale.y = 0.25
	_scheibe = MeshInstance3D.new()
	var rund := CylinderMesh.new()
	rund.top_radius = LetzteSchicht.SAAT_WEITE
	rund.bottom_radius = LetzteSchicht.SAAT_WEITE
	rund.height = 0.02
	rund.radial_segments = 20
	rund.rings = 0
	_scheibe.mesh = rund
	var fuellung := _stoff.duplicate() as StandardMaterial3D
	fuellung.albedo_color = Color(farbe, 0.22)
	_scheibe.material_override = fuellung
	_scheibe.position.y = 0.05
	_scheibe.scale = Vector3(0.05, 1.0, 0.05)
	for teil: MeshInstance3D in [_ring, _scheibe]:
		teil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		teil.layers = Zombie.EBENE_ZOMBIE
		add_child(teil)
	Effekte.klang_bei(get_parent(), Klang.quest("saat_warnung"), global_position + Vector3(0, 0.3, 0), -2.0, 1.1 / maxf(warnung, 0.3))


func _process(delta: float) -> void:
	_zeit += delta
	if auf:
		return
	var u := clampf(_zeit / warnung, 0.0, 1.0)
	_scheibe.scale = Vector3(u, 1.0, u)
	_stoff.albedo_color.a = 0.45 + 0.4 * absf(sin(_zeit * (8.0 + 16.0 * u)))
	if _zeit >= warnung:
		aufgehen()


## Der Sporn schießt hoch (sofort, auch aus Tests).
func aufgehen() -> void:
	if auf:
		return
	auf = true
	_ring.visible = false
	_scheibe.visible = false
	var welt := get_parent()
	var sporn := Requisit.teil("kristallsporn", {"leucht-knoten": Stoffe.kristall(farbe, 3.4)}, Zombie.EBENE_ZOMBIE)
	if sporn != null:
		sporn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sporn.rotation.y = randf() * TAU
		sporn.position.y = -1.9
		add_child(sporn)
		var t := create_tween()
		t.tween_property(sporn, "position:y", 0.0, 0.1).set_ease(Tween.EASE_OUT)
		t.tween_interval(STEHT)
		t.tween_property(sporn, "position:y", -2.0, 0.7).set_ease(Tween.EASE_IN)
		t.tween_callback(queue_free)
	else:
		get_tree().create_timer(STEHT).timeout.connect(queue_free)
	Effekte.klang_bei(welt, Klang.quest("saat"), global_position + Vector3(0, 0.5, 0), 1.0, randf_range(0.92, 1.08))
	Effekte.splitter(welt, global_position + Vector3(0, 0.2, 0), Vector3.UP, farbe, 12, 5.0)
	Effekte.lichtblitz(welt, global_position + Vector3(0, 1.0, 0), farbe, 3.0, 6.0, 0.35)
	if spieler.is_valid():
		for sp: Spieler in spieler.call():
			if not is_instance_valid(sp) or sp.tot:
				continue
			var d := Vector2(sp.global_position.x - global_position.x, sp.global_position.z - global_position.z).length()
			if d < LetzteSchicht.SAAT_WEITE and absf(sp.global_position.y - global_position.y) < 1.7:
				getroffen += 1
				sp.schaden_nehmen(schaden, global_position)
				sp.erschuettern(0.5)
	aufgegangen.emit(getroffen)
