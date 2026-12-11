class_name Schwachstelle
extends Area3D
## Ein Stück Ausrüstung, das selbst getroffen werden kann (Montur: Einträge mit „ziel“): Kühltank, Funkgerät,
## Scheinwerfer, Spulen der Bosse und das Schild. Liegt auf der Ebene der Trefferzonen (4), aber ohne „zone“ und
## „besitzer“: Waffen behandeln es wie Kleinkram der Map (Schiessding.melden ruft beschossen auf, die Kugel bleibt
## stecken). So deckt das Schild den Zombie dahinter, und wer auf den Tank zielt, trifft den Tank.
## leben 0 hält ewig; haelt: nimmt keinen Schaden (Schild, Funken und Klirren). Was beim Treffer bzw. beim Zerbrechen
## passiert, entscheidet das Verhalten des Zombies über die Signale.

signal getroffen(stelle: Schwachstelle, menge: float, punkt: Vector3, richtung: Vector3)
signal zerstoert(stelle: Schwachstelle)

var art := ""
var leben := 0.0
var max_leben := 0.0
var haelt := false
var kaputt := false
var stueck: MeshInstance3D


static func neu(stueck_: MeshInstance3D, art_: String, leben_: float, haelt_: bool) -> Schwachstelle:
	var s := Schwachstelle.new()
	s.name = "Schwachstelle_" + art_
	s.art = art_
	s.leben = leben_
	s.max_leben = leben_
	s.haelt = haelt_
	s.stueck = stueck_
	s.collision_layer = 4
	s.collision_mask = 0
	s.monitoring = false
	var kiste := stueck_.mesh.get_aabb()
	var huelle := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = kiste.size
	huelle.shape = box
	huelle.position = kiste.get_center()
	s.add_child(huelle)
	stueck_.add_child(s)
	return s


## Von Schiessding.melden (Schüsse, Nahkampf) aufgerufen.
func beschossen(punkt: Vector3, richtung: Vector3, wucht: float) -> void:
	if kaputt:
		return
	var welt := get_tree().current_scene if is_inside_tree() else null
	if welt:
		Effekte.funken(welt, punkt, -richtung, 10 if haelt else 16)
		if haelt:
			Effekte.klang_bei(welt, Klang.datei("impactMetal_000.ogg"), punkt, -4.0, randf_range(0.9, 1.15))
	getroffen.emit(self, wucht, punkt, richtung)
	if haelt or max_leben <= 0.0:
		return
	leben -= wucht
	if leben <= 0.0:
		zerbrechen()


## Kaputt: keine Treffer mehr, das Verhalten entscheidet, was passiert (abwerfen, explodieren, betäuben …).
func zerbrechen() -> void:
	if kaputt:
		return
	kaputt = true
	leben = 0.0
	set_deferred("monitorable", false)
	set_deferred("collision_layer", 0)
	zerstoert.emit(self)


func abschalten() -> void:
	set_deferred("monitorable", false)
	set_deferred("collision_layer", 0)
