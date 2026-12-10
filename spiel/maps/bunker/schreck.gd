class_name Schreck
extends Node3D
## Dinge, die sich rühren, wenn man näher kommt: der Leichensack, der zuckt; die Zellentür, gegen die von innen
## jemand schlägt (und der verstummt, wenn man davor steht); der Spind, in dem es rappelt. Nur Stimmung, kein Schaden.
## Geprüft wird ein paar Mal je Sekunde der Abstand zum Spieler.

const TAKT := 0.25

var art := "sack"
var bunker: Node3D
var ausgeloest := 0

var _seit := 0.0
var _zeit := 0.0
var _naechstes := 0.0
var _teil: Node3D           ## was sich bewegt
var _zufall := RandomNumberGenerator.new()


## art: sack (liegt, Kopfende nach -z), tuer (Rücken an z = 0, zeigt nach +z), kiste (steht auf y = 0).
func bauen(b: Node3D, ebene: int, art_: String) -> Schreck:
	bunker = b
	art = art_
	_zufall.seed = hash(art_) + get_instance_id() % 1000
	_teil = Node3D.new()
	add_child(_teil)
	match art:
		"sack":
			var plane := Stoffe.farbe(Color(0.09, 0.1, 0.11), 0.45)
			Geheimtuer._teil(_teil, Vector3(0, 0.14, 0), Vector3(0.62, 0.26, 1.9), plane, ebene)
			Geheimtuer._teil(_teil, Vector3(0, 0.2, -0.75), Vector3(0.4, 0.22, 0.34), plane, ebene, false)       # Kopf
			Geheimtuer._teil(_teil, Vector3(0, 0.21, 0.82), Vector3(0.34, 0.2, 0.2), plane, ebene, false)        # Füße
			Geheimtuer._teil(_teil, Vector3(0, 0.275, 0), Vector3(0.02, 0.006, 1.8), Stoffe.metall(Color(0.6, 0.6, 0.6), 0.4), ebene, false)   # Reißverschluss
			Geheimtuer._teil(_teil, Vector3(0.2, 0.275, 0.5), Vector3(0.14, 0.004, 0.09), Stoffe.farbe(Color(0.85, 0.82, 0.7), 0.9), ebene, false)   # Anhänger
		"tuer":
			var stahl := Stoffe.metall(Color(0.24, 0.27, 0.26), 0.55, 0.7)
			Geheimtuer._teil(self, Vector3(0, 1.1, 0.02), Vector3(1.3, 2.3, 0.04), Stoffe.metall(Color(0.16, 0.17, 0.17), 0.6, 0.6), ebene, false)   # Zarge
			Geheimtuer._teil(_teil, Vector3(0, 1.05, 0.06), Vector3(1.1, 2.1, 0.06), stahl, ebene, false)
			Geheimtuer._teil(_teil, Vector3(0, 1.6, 0.092), Vector3(0.3, 0.2, 0.006), Stoffe.dunkel(), ebene, false)                                # Sichtfenster
			for y in [0.5, 1.05, 1.9]:
				Geheimtuer._teil(_teil, Vector3(0, y, 0.095), Vector3(1.14, 0.06, 0.02), stahl, ebene, false)                                      # Riegel
			Geheimtuer._teil(_teil, Vector3(0.42, 1.05, 0.11), Vector3(0.1, 0.16, 0.05), Stoffe.metall(Color(0.5, 0.45, 0.2), 0.4), ebene, false)   # Schloss
		"kiste":
			var holz := Stoffe.holz(Color(0.3, 0.22, 0.13), 0.8)
			Geheimtuer._teil(_teil, Vector3(0, 0.3, 0), Vector3(0.9, 0.6, 0.6), holz, ebene)
			Geheimtuer._teil(_teil, Vector3(0, 0.615, 0), Vector3(0.94, 0.03, 0.64), holz, ebene, false)
			for x in [-0.3, 0.3]:
				Geheimtuer._teil(_teil, Vector3(x, 0.3, 0.305), Vector3(0.06, 0.6, 0.012), Stoffe.metall(Color(0.2, 0.2, 0.2), 0.6), ebene, false)
	return self


func _process(delta: float) -> void:
	_zeit += delta
	_seit += delta
	if _seit < TAKT:
		return
	_seit = 0.0
	if _zeit < _naechstes or not is_instance_valid(bunker):
		return
	var sp: Spieler = bunker.get("spieler")
	if not is_instance_valid(sp) or sp.tot:
		return
	var weg := sp.global_position - global_position
	if absf(weg.y) > 3.0:
		return
	var d := Vector2(weg.x, weg.z).length()
	match art:
		"sack":
			if d < 3.2:
				ausloesen()
				_naechstes = _zeit + _zufall.randf_range(40.0, 90.0)
		"tuer":
			# von weitem schlägt es, aus der Nähe ist es still
			if d < 9.0 and d > 2.6:
				ausloesen()
				_naechstes = _zeit + _zufall.randf_range(9.0, 22.0)
		"kiste":
			if d < 2.6:
				ausloesen()
				_naechstes = _zeit + _zufall.randf_range(30.0, 70.0)


func ausloesen() -> void:
	ausgeloest += 1
	var t := create_tween()
	match art:
		"sack":
			for w in [0.1, -0.08, 0.05, 0.0]:
				t.tween_property(_teil, "rotation:z", w, 0.09)
			t.parallel().tween_property(_teil, "position:y", 0.0, 0.09)
			_klang(Kleinklang.schlag(), -9.0, 1.5)
		"tuer":
			for i in 3:
				t.tween_callback(_klang.bind(Kleinklang.schlag(), -1.0, _zufall.randf_range(0.8, 0.95)))
				t.tween_property(_teil, "position:z", 0.035, 0.04)
				t.tween_property(_teil, "position:z", 0.0, 0.1)
				t.tween_interval(_zufall.randf_range(0.25, 0.5))
		"kiste":
			for w in [0.06, -0.06, 0.04, -0.03, 0.0]:
				t.tween_property(_teil, "rotation:y", w, 0.06)
			_klang(Kleinklang.schlag(), -6.0, 1.9)


func _klang(strom: AudioStream, laut: float, hoehe: float) -> void:
	if is_inside_tree() and is_instance_valid(bunker):
		Effekte.klang_bei(bunker, strom, global_position + Vector3(0, 0.8, 0), laut, hoehe)
