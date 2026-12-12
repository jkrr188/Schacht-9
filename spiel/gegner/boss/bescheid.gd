class_name Bescheid
extends Node3D
## Bescheid des Betriebsführers (gegner/boss/betriebsfuehrer.gd): Am Boden glimmt der Rahmen eines Stempels auf und
## füllt sich mit Stempelfarbe, dann schlägt von oben ein riesiger Stempel hinein. Wer noch im Rahmen steht, wird
## getroffen; zurück bleibt der Abdruck „ABGELEHNT“, der langsam verblasst. Ohne Kollision (verstellt keinen Weg).
## Der Stempel ist das Modell stempel der Montur (blender/gegner.py), stark vergrößert.

signal geschlagen(getroffen: int)

const GROESSE := Vector2(2.4, 1.6)    ## Rahmen (x quer, z längs), Meter
const FALL := 3.2                     ## aus dieser Höhe fällt der Stempel
const STEMPEL_MASS := 6.0
const LIEGT := 3.0                    ## so lange bleibt der Abdruck

var schaden := 30.0
var warnung := 1.3
var farbe := Color(0.62, 0.42, 1.0)
var spieler: Callable                 ## () -> Array der Spieler
var getroffen := 0
var gefallen := false

var _rahmen: Array[MeshInstance3D] = []
var _fuellung: MeshInstance3D
var _stoff: StandardMaterial3D
var _zeit := 0.0


## Setzt einen Bescheid an den Ort (Bodenhöhe), um drehung (Bogenmaß) gedreht. wer: Callable() -> Array[Spieler].
static func setzen(welt: Node, ort: Vector3, wer: Callable, menge: float, ton: Color, vorlauf := 1.3, drehung := 0.0) -> Bescheid:
	var b := Bescheid.new()
	b.schaden = menge
	b.farbe = ton
	b.warnung = vorlauf
	b.spieler = wer
	welt.add_child(b)
	b.global_position = ort
	b.rotation.y = drehung
	return b


func _ready() -> void:
	_stoff = StandardMaterial3D.new()
	_stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_stoff.albedo_color = Color(farbe, 0.7)
	var dick := 0.07
	for seite in 4:
		var m := MeshInstance3D.new()
		var kasten := BoxMesh.new()
		var quer := seite < 2
		kasten.size = Vector3(GROESSE.x if quer else dick, 0.02, dick if quer else GROESSE.y)
		m.mesh = kasten
		m.material_override = _stoff
		m.position = Vector3(0 if quer else (GROESSE.x / 2.0) * (1 if seite == 2 else -1), 0.06, (GROESSE.y / 2.0) * (1 if seite == 0 else -1) if quer else 0.0)
		_rahmen.append(m)
	_fuellung = MeshInstance3D.new()
	var platte := BoxMesh.new()
	platte.size = Vector3(GROESSE.x, 0.01, GROESSE.y)
	_fuellung.mesh = platte
	var fuell := _stoff.duplicate() as StandardMaterial3D
	fuell.albedo_color = Color(farbe, 0.25)
	_fuellung.material_override = fuell
	_fuellung.position.y = 0.05
	_fuellung.scale = Vector3(0.05, 1.0, 0.05)
	for teil: MeshInstance3D in _rahmen + [_fuellung]:
		teil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		teil.layers = Zombie.EBENE_ZOMBIE
		add_child(teil)


func _process(delta: float) -> void:
	_zeit += delta
	if gefallen:
		return
	var u := clampf(_zeit / warnung, 0.0, 1.0)
	_fuellung.scale = Vector3(u, 1.0, u)
	_stoff.albedo_color.a = 0.45 + 0.45 * absf(sin(_zeit * (7.0 + 14.0 * u)))
	if _zeit >= warnung:
		schlagen()


## Der Stempel fällt (sofort, auch aus Tests).
func schlagen() -> void:
	if gefallen:
		return
	gefallen = true
	for teil in _rahmen:
		teil.visible = false
	_fuellung.visible = false
	var welt := get_parent()
	var netz := Montur.netz_von("stempel")
	if netz != null:
		var stempel := MeshInstance3D.new()
		stempel.mesh = netz
		stempel.layers = Zombie.EBENE_ZOMBIE
		stempel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		stempel.scale = Vector3.ONE * STEMPEL_MASS
		var boden := -netz.get_aabb().position.y * STEMPEL_MASS
		stempel.position.y = boden + FALL
		add_child(stempel)
		var t := create_tween()
		t.tween_property(stempel, "position:y", boden, 0.12).set_ease(Tween.EASE_IN)
		t.tween_interval(0.35)
		t.tween_property(stempel, "position:y", boden + FALL + 1.0, 0.3).set_ease(Tween.EASE_IN)
		t.tween_callback(stempel.queue_free)
	_abdruck()
	Effekte.klang_bei(welt, Klang.grusel("stempel"), global_position + Vector3(0, 0.3, 0), 4.0, randf_range(0.92, 1.05))
	Effekte._partikel(welt, global_position, Vector3.UP, Effekte._staub(), 12, 2.0, 0.8, Vector3(0.12, 0.12, 0.12))
	Tarnung.laerm(get_tree(), global_position, 14.0)
	if spieler.is_valid():
		for sp: Spieler in spieler.call():
			if not is_instance_valid(sp) or sp.tot:
				continue
			if trifft(sp.global_position):
				getroffen += 1
				sp.schaden_nehmen(schaden, global_position)
				sp.erschuettern(0.5)
	geschlagen.emit(getroffen)


## Steht dieser Punkt im Rahmen (etwas Spielraum am Rand)?
func trifft(punkt: Vector3) -> bool:
	if absf(punkt.y - global_position.y) > 1.7:
		return false
	var lokal := global_transform.affine_inverse() * punkt
	return absf(lokal.x) < GROESSE.x / 2.0 + 0.25 and absf(lokal.z) < GROESSE.y / 2.0 + 0.25


## Der Abdruck am Boden: Rahmen und „ABGELEHNT“ in Stempelfarbe, verblasst.
func _abdruck() -> void:
	var schrift := Label3D.new()
	schrift.text = "ABGELEHNT"
	schrift.pixel_size = 0.0075
	schrift.font_size = 64
	Schilder.gestalten(schrift, "schablone", Color(farbe.darkened(0.1), 0.9))
	schrift.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
	schrift.position.y = 0.03
	schrift.layers = Zombie.EBENE_ZOMBIE
	schrift.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(schrift)
	var t := create_tween()
	t.tween_interval(LIEGT)
	t.tween_property(schrift, "modulate:a", 0.0, 1.2)
	t.tween_callback(queue_free)
