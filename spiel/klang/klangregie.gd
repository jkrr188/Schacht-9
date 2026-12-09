class_name Klangregie
extends Node
## Klang einer Map aus Räumen (Bunker): Der Hall des Busses „Raum“ folgt dem Raum, in dem der Spieler steht
## (enge Gänge flattern kurz, die Reaktorhalle hallt lange nach), die Schritte bekommen den Boden des Raums,
## und rund um den Spieler ächzt, klopft und rumpelt der Bunker aus der Ferne. Dazu der Grundton der Lüftung.
## Kostet kaum etwas: ein Raumwechsel wird viermal pro Sekunde geprüft, Fernes kommt alle paar Sekunden.

const TAKT := 0.25            ## so oft wird geschaut, in welchem Raum der Spieler ist (s)
const ABSTAND := Vector2(4.0, 9.0)  ## Pause zwischen zwei fernen Geräuschen (s)
## Geräusche aus der Ferne: Klang, Lautstärke (dB), Abstand zum Spieler (m), Gewicht.
const FERNES := [
	{"art": "aechzen", "laut": -12.0, "weite": Vector2(8, 20), "gewicht": 3.0},
	{"art": "klopfen", "laut": -14.0, "weite": Vector2(6, 18), "gewicht": 2.5},
	{"art": "luftzug", "laut": -16.0, "weite": Vector2(5, 12), "gewicht": 2.0},
	{"art": "rumpeln", "laut": -8.0, "weite": Vector2(15, 26), "gewicht": 1.5},
	{"art": "heulen", "laut": -18.0, "weite": Vector2(18, 28), "gewicht": 1.0},
	{"art": "schleifen", "laut": -20.0, "weite": Vector2(12, 24), "gewicht": 0.8},
]

var raeume: Array = []        ## [{rechteck: Rect2, hoehe, boden, gang}] wie BunkerPlan.RAEUME
var raum: Dictionary = {}     ## Raum, in dem der Spieler gerade steht
var ziel_hall: Dictionary = {}
var _takt := 0.0
var _fernes := 3.0
var _grundton: AudioStreamPlayer
var _zufall := RandomNumberGenerator.new()


func _init(liste: Array = []) -> void:
	raeume = liste
	name = "Klangregie"


func _ready() -> void:
	_zufall.randomize()
	Klang.raum_hall()
	_grundton = AudioStreamPlayer.new()
	var strom := Klang.atmo("grundton")
	if strom:
		_grundton.stream = strom
		_grundton.volume_db = -34.0
		add_child(_grundton)
		_grundton.play()
	# mit Strom läuft die Lüftung: Grundton lauter
	var licht = get_parent().get("licht")
	if licht and licht.has_signal("strom_ist_an"):
		licht.strom_ist_an.connect(func(): create_tween().tween_property(_grundton, "volume_db", -26.0, 3.0))


func _process(delta: float) -> void:
	_takt -= delta
	if _takt <= 0.0:
		_takt = TAKT
		_raum_pruefen()
	if not ziel_hall.is_empty():
		_hall_angleichen(1.0 - exp(-3.0 * delta))
	_fernes -= delta
	if _fernes <= 0.0:
		_fernes = _zufall.randf_range(ABSTAND.x, ABSTAND.y)
		_fernes_geraeusch()


func _raum_pruefen() -> void:
	var ohr := Klang.hoerer()
	if ohr == Vector3.INF:
		return
	var neu := raum_bei(raeume, ohr)
	if neu.is_empty() or neu == raum:
		return
	raum = neu
	ziel_hall = hall_fuer(raum)
	Boden.im_raum = Boden.aus_plan(raum.get("boden", "nass"))


static func raum_bei(liste: Array, ort: Vector3) -> Dictionary:
	for r in liste:
		if (r.rechteck as Rect2).grow(0.05).has_point(Vector2(ort.x, ort.z)):
			return r
	return {}


## Hall für einen Raum: Größe und Höhe bestimmen Raumgröße und Vorverzögerung, der Boden die Dämpfung
## (Fliesen und Pfützen werfen mehr zurück), Gänge flattern mit kurzem Echo.
static func hall_fuer(r: Dictionary) -> Dictionary:
	var flaeche: Rect2 = r.rechteck
	var groesse := sqrt(flaeche.get_area())
	var hoehe: float = r.get("hoehe", 4.0)
	var gang: bool = r.get("gang", false)
	var raumgroesse := clampf(0.3 + (groesse - 5.0) / 45.0 + (hoehe - 3.6) / 25.0, 0.25, 0.95)
	var daempfung: float = {"fliesen": 0.15, "nass": 0.3}.get(r.get("boden", ""), 0.5)
	return {
		"room_size": raumgroesse,
		"damping": daempfung,
		"wet": 0.38 if gang else 0.18 + 0.2 * raumgroesse,
		"predelay_msec": clampf(groesse * 1.4, 8.0, 60.0),
		"predelay_feedback": 0.35 if gang else 0.12,
	}


func _hall_angleichen(k: float) -> void:
	var hall := Klang.raum_effekt()
	if hall == null:
		return
	for wert in ziel_hall:
		var ist: float = hall.get(wert)
		var soll: float = ziel_hall[wert]
		if absf(ist - soll) > 0.001:
			hall.set(wert, lerpf(ist, soll, k))


func _fernes_geraeusch() -> void:
	var ohr := Klang.hoerer()
	if ohr == Vector3.INF or not is_inside_tree():
		return
	var summe := 0.0
	for f in FERNES:
		summe += f.gewicht
	var wahl: Dictionary = FERNES[0]
	var w := _zufall.randf() * summe
	for f in FERNES:
		w -= f.gewicht
		if w <= 0.0:
			wahl = f
			break
	var strom: AudioStream
	match wahl.art:
		"heulen":
			strom = Klang.zombie_laut("heulen")
		"schleifen":
			strom = Klang.datei("stoneDrag2.ogg")
		_:
			strom = Klang.atmo(wahl.art)
	var winkel := _zufall.randf() * TAU
	var weite: Vector2 = wahl.weite
	var ort := ohr + Vector3(cos(winkel), 0.0, sin(winkel)) * _zufall.randf_range(weite.x, weite.y)
	ort.y = ohr.y + _zufall.randf_range(0.5, 2.5)
	Effekte.klang_bei(get_parent(), strom, ort, wahl.laut, _zufall.randf_range(0.85, 1.08))
