class_name Stellrad
extends Node3D
## Stellwerk eines Schiebers (Geheimquest): Gusssäule an der Wand mit rotem Handrad und einer Skala von 1 bis 5. E dreht
## den Schieber eine Stellung weiter (nach 5 kommt 1), der Zeiger wandert mit. Stehen alle drei Schieber der Grube so,
## wie es der Obersteiger auf Band gesprochen hat, rasten sie ein. Rücken an der Wand, Front nach +z.
## Modelle stellrad_sockel, stellrad, stellzeiger aus blender/bunker/quest.py.

signal gedreht(kennung: String)

const ACHSE := Vector3(0, 1.2, 0.37)
const ZEIGER := Vector3(0, 1.47, 0.292)
const SKALA := 0.105                    ## Abstand der Ziffern vom Drehpunkt des Zeigers
const SCHRITT := 72.0                   ## Grad, die das Rad je Stellung dreht

var kennung := ""
var wert := 1
var eingerastet := false
var punkt: Kaufpunkt

var _rad: Node3D
var _zeiger: Node3D
var _schild: Label3D
var _lauf: Tween


func bauen(b: Bunker, ebene: int, name_schieber: String, start: int) -> Stellrad:
	kennung = name_schieber
	wert = start
	add_child(Requisit.teil("stellrad_sockel", {}, ebene))
	_rad = Node3D.new()
	_rad.position = ACHSE
	add_child(_rad)
	_rad.add_child(Requisit.teil("stellrad", {}, ebene))
	_zeiger = Node3D.new()
	_zeiger.position = ZEIGER
	_zeiger.rotation.z = deg_to_rad(_winkel(wert))
	add_child(_zeiger)
	_zeiger.add_child(Requisit.teil("stellzeiger", {}, ebene))
	for i in LetzteSchicht.STUFEN:
		var w := deg_to_rad(150.0 - i * 30.0)
		_schrift(str(i + 1), ZEIGER + Vector3(cos(w), sin(w), 0) * SKALA + Vector3(0, 0, -0.006), 0.00052, Color(0.1, 0.08, 0.06), ebene)
	_schild = _schrift("SCHIEBER", Vector3(0, 1.72, 0.29), 0.0005, Color(0.85, 0.78, 0.55), ebene)
	punkt = Kaufpunkt.new()
	punkt.einrichten("", 0, b.konto, 2.4)
	punkt.position = ACHSE + Vector3(0, 0, 0.12)
	punkt.benutzt.connect(func(_sp: Spieler) -> void: gedreht.emit(kennung))
	add_child(punkt)
	_text()
	return self


func _winkel(stellung: int) -> float:
	return 60.0 - (stellung - 1) * 30.0


func _text() -> void:
	punkt.text = Sprache.t("Schieber stellen (steht auf %d)") % wert


func _schrift(text: String, ort: Vector3, pixel: float, farbe: Color, ebene: int) -> Label3D:
	var s := Label3D.new()
	s.font = Schilder.schrift("druck")
	s.text = text
	s.font_size = 96
	s.pixel_size = pixel
	s.modulate = farbe
	s.outline_size = 0
	s.shaded = true
	s.double_sided = false
	s.layers = ebene
	s.position = ort
	add_child(s)
	return s


## Stellung ohne Bewegung und Klang (Start der Partie: Das Questwerk würfelt die Stellungen).
func stellen_sofort(neu: int) -> void:
	wert = neu
	_zeiger.rotation.z = deg_to_rad(_winkel(neu))
	_rad.rotation.z = -deg_to_rad(SCHRITT) * neu
	_text()


## Stellt den Schieber auf diese Stellung: Das Rad dreht ein Stück weiter, der Zeiger wandert, die Klinke rastet.
func stellen(neu: int) -> void:
	wert = neu
	_text()
	if _lauf:
		_lauf.kill()
	_lauf = create_tween().set_parallel()
	_lauf.tween_property(_rad, "rotation:z", _rad.rotation.z - deg_to_rad(SCHRITT), 0.34).set_trans(Tween.TRANS_SINE)
	_lauf.tween_property(_zeiger, "rotation:z", deg_to_rad(_winkel(neu)), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Effekte.klang_bei(get_parent(), Klang.quest("rad"), global_position + ACHSE, -3.0, randf_range(0.94, 1.06))


## Alle drei stehen: Dieser Schieber lässt sich nicht mehr drehen.
func einrasten() -> void:
	eingerastet = true
	punkt.aktiv = false
	_schild.text = "STEHT"
	_schild.modulate = Color(0.5, 0.95, 0.6)
