class_name Kristallfracht
extends Node3D
## Die Kristallbombe der Geschichte „Der Chor“ (Kapitel 2, quest/chorwerk.gd): das Modell aus Blender („kristallbombe“,
## blender/bunker/quest.py) mit glühenden Kristallen und einer Trefferzone auf der Ebene der Schiessdinge. Wer sie
## anschießt, meldet das über Schiessding.melden an beschossen(); was daraus wird, entscheidet das Chorwerk.

signal getroffen(wucht: float)

const ROT := Color(1.0, 0.12, 0.06)

var leuchten: StandardMaterial3D
var zuender: StandardMaterial3D
var _zone: Area3D
var _zeit := 0.0
var _unruhe := 0.0                     ## 0 = ruhig, 1 = gleich platzt sie (Kristalle flackern, Lampe blinkt)


## ebene = Render-Ebene (auf der Bahn die der Zombies, sonst die des Bereichs), mit_zone = anschießbar.
func bauen(ebene: int, groesse := 1.0, mit_zone := true) -> Kristallfracht:
	name = "Kristallfracht"
	leuchten = Stoffe.mit_adern(Stoffe.leucht(Chorwerk.FARBE, 2.6))
	zuender = Stoffe.leucht(ROT, 3.0)
	var modell := Requisit.teil("kristallbombe", {"leucht-bombe": leuchten, "leucht-zuender": zuender}, ebene)
	if modell != null:
		modell.scale = Vector3.ONE * groesse
		modell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(modell)
	if mit_zone:
		_zone = Area3D.new()
		_zone.collision_layer = Schiessding.EBENE
		_zone.collision_mask = 0
		_zone.monitoring = false
		_zone.set_meta(&"ziel", self)
		var form := CollisionShape3D.new()
		var kugel := SphereShape3D.new()
		kugel.radius = 0.5 * groesse
		form.shape = kugel
		form.position = Vector3(0, 0.65 * groesse, 0)
		_zone.add_child(form)
		add_child(_zone)
	return self


## Ein Treffer von einer Waffe (Schiessding.melden).
func beschossen(_punkt: Vector3, _richtung: Vector3, wucht: float) -> void:
	getroffen.emit(wucht)


## Wie nah sie am Platzen ist (0 = heil, 1 = gleich), für das Flackern.
func unruhe_setzen(anteil: float) -> void:
	_unruhe = clampf(anteil, 0.0, 1.0)


func _process(delta: float) -> void:
	_zeit += delta
	var takt := 2.0 + 10.0 * _unruhe
	var puls := 0.5 + 0.5 * sin(_zeit * takt)
	if leuchten:
		leuchten.emission_energy_multiplier = 2.0 + 1.2 * puls + 2.0 * _unruhe * puls
	if zuender:
		zuender.emission_energy_multiplier = 3.5 if fmod(_zeit * (1.0 + 5.0 * _unruhe), 1.0) < 0.5 else 0.2
