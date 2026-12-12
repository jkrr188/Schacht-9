class_name Adernknoten
extends Node3D
## Knoten einer Ader der Mutterader (Finale der Geheimquest): bricht aus dem Kratergrund, speist über einen Lichtstrahl
## das Herz der Ader und hält dessen Schale geschlossen. Man zerschießt ihn (Ebene 4: Schiessding.melden) oder sprengt
## ihn; sind alle Knoten einer Phase zerschlagen, liegt das Herz frei. Modell adernknoten aus blender/bunker/quest.py.

signal zerstoert(knoten: Adernknoten)

const HOEHE := 1.5                    ## hier sitzt die Trefferfläche, hier setzt der Strahl an

var leben := 240.0
var max_leben := 240.0
var kaputt := false
var farbe := Color(0.4, 0.9, 1.0)

var _stoff: StandardMaterial3D
var _modell: MeshInstance3D
var _ziel: Area3D
var _schein: OmniLight3D
var _lauf: Tween


func bauen(menge: float, ton: Color) -> Adernknoten:
	leben = menge
	max_leben = menge
	farbe = ton
	_stoff = Stoffe.kristall(ton, 3.0).duplicate()
	_modell = Requisit.teil("adernknoten", {"leucht-knoten": _stoff}, Zombie.EBENE_ZOMBIE)
	if _modell != null:
		_modell.position.y = -2.4
		add_child(_modell)
	_ziel = Area3D.new()
	_ziel.collision_layer = Schiessding.EBENE
	_ziel.collision_mask = 0
	_ziel.monitoring = false
	_ziel.set_meta(&"ziel", self)
	var form := CollisionShape3D.new()
	var kugel := SphereShape3D.new()
	kugel.radius = 0.95
	form.shape = kugel
	_ziel.position.y = HOEHE - 0.3
	_ziel.add_child(form)
	add_child(_ziel)
	_schein = OmniLight3D.new()
	_schein.position.y = HOEHE
	_schein.light_color = ton
	_schein.light_energy = 0.0
	_schein.omni_range = 7.0
	_schein.omni_attenuation = 1.4
	add_child(_schein)
	return self


## Bricht aus dem Boden (nach add_child).
func wachsen() -> void:
	var welt := get_parent()
	Effekte.splitter(welt, global_position + Vector3(0, 0.2, 0), Vector3.UP, Color(0.3, 0.27, 0.23), 14, 4.0)
	Effekte.klang_bei(welt, Klang.quest("saat"), global_position + Vector3(0, 0.6, 0), 2.0, 0.7)
	if _modell != null:
		var t := create_tween().set_parallel()
		t.tween_property(_modell, "position:y", 0.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
		t.tween_property(_schein, "light_energy", 1.6, 0.6)


func spitze() -> Vector3:
	return global_position + Vector3(0, HOEHE + 0.5, 0)


func ist_tot() -> bool:
	return kaputt


func beschossen(punkt: Vector3, _richtung: Vector3, wucht: float) -> void:
	treffer(wucht, punkt)


## Schaden am Knoten. true, wenn er daran zerspringt.
func treffer(menge: float, punkt: Vector3) -> bool:
	if kaputt or menge <= 0.0:
		return false
	leben -= menge
	Effekte.schadenszahl(get_parent(), punkt, menge, false)
	Effekte.splitter(get_parent(), punkt, Vector3.UP, farbe, 5, 3.0)
	if leben <= 0.0:
		_zerspringen()
		return true
	if _lauf:
		_lauf.kill()
	_stoff.emission_energy_multiplier = 7.0
	_lauf = create_tween()
	_lauf.tween_property(_stoff, "emission_energy_multiplier", lerpf(1.2, 3.0, leben / max_leben), 0.25)
	return false


func _zerspringen() -> void:
	kaputt = true
	_ziel.set_deferred("collision_layer", 0)
	var welt := get_parent()
	var mitte := global_position + Vector3(0, HOEHE * 0.7, 0)
	Effekte.klang_bei(welt, Klang.quest("knoten"), mitte, 4.0, randf_range(0.9, 1.1))
	Effekte.splitter(welt, mitte, Vector3.UP, farbe, 30, 6.5)
	Effekte.lichtblitz(welt, mitte, farbe, 6.0, 11.0, 0.5)
	Bossverhalten.ring(welt, global_position, farbe, 4.5, 0.5)
	if _lauf:
		_lauf.kill()
	_lauf = create_tween().set_parallel()
	_lauf.tween_property(_schein, "light_energy", 0.0, 0.5)
	_lauf.tween_property(_stoff, "emission_energy_multiplier", 0.0, 0.4)
	if _modell != null:
		_lauf.tween_property(_modell, "position:y", -2.6, 1.3).set_ease(Tween.EASE_IN).set_delay(0.15)
	_lauf.chain().tween_callback(queue_free)
	zerstoert.emit(self)
