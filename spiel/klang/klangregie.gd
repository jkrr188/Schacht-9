class_name Klangregie
extends Node
## Klang einer Map aus Räumen (Bunker): Der Hall des Busses „Raum“ folgt dem Raum, in dem der Spieler steht
## (enge Gänge flattern kurz, die Reaktorhalle hallt lange nach), die Schritte bekommen den Boden des Raums,
## und rund um den Spieler ächzt, klopft und rumpelt der Bunker aus der Ferne. Dazu der Grundton der Lüftung.
## Schüsse hallen über den Bus „Schuss“ im selben Raum, nur kräftiger. Was hinter einer Wand klingt (Zombies,
## Schritte, Einschläge), wird dumpf: ein Strahl vom Ohr zur Quelle entscheidet, ob sie über „Raum“ oder „Dumpf“ läuft.
## Kostet kaum etwas: ein Raumwechsel wird viermal pro Sekunde geprüft, Fernes kommt alle paar Sekunden, die
## Strahlen laufen zehnmal pro Sekunde und nur für Quellen in Hörweite.

const TAKT := 0.25            ## so oft wird geschaut, in welchem Raum der Spieler ist (s)
const WAND_TAKT := 0.1        ## so oft wird geprüft, was hinter einer Wand klingt (s)
const WAND_EBENE := 1         ## Kollisionsebene von Wänden, Schotten und festen Dingen
const WAND_HOECHSTENS := 40   ## so viele Strahlen je Prüfung, der Rest kommt beim nächsten Mal dran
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
var ziel_schuss: Dictionary = {}   ## Hall der Schüsse im Raum
var _takt := 0.0
var _wand_takt := 0.0
var _quellen: Array[AudioStreamPlayer3D] = []   ## alle 3D-Klänge der Map (Stimmen, Schritte, Effekte)
var _reihe := 0
var _fernes := 3.0
var _grundton: AudioStreamPlayer
var _zufall := RandomNumberGenerator.new()


func _init(liste: Array = []) -> void:
	raeume = liste
	name = "Klangregie"


func _ready() -> void:
	_zufall.randomize()
	Klang.raum_hall()
	Klang.dumpf_bus()
	for k in get_parent().find_children("*", "AudioStreamPlayer3D", true, false):
		_quellen.append(k as AudioStreamPlayer3D)
	get_tree().node_added.connect(_knoten_neu)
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
	_wand_takt -= delta
	if _wand_takt <= 0.0:
		_wand_takt = WAND_TAKT
		_waende_pruefen()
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
	ziel_schuss = schuss_hall_fuer(raum)
	Boden.im_raum = Boden.aus_plan(raum.get("boden", "nass"))


static func raum_bei(liste: Array, ort: Vector3) -> Dictionary:
	for r in liste:
		# Räume auf mehreren Etagen: y = Bodenhöhe des Raums (fehlt sie, liegt er auf 0)
		var boden: float = r.get("y", 0.0)
		if ort.y < boden - 1.0 or ort.y > boden + float(r.get("hoehe", 4.0)) + 1.0:
			continue
		if (r.rechteck as Rect2).grow(0.05).has_point(Vector2(ort.x, ort.z)):
			return r
	return {}


## Hall für einen Raum: Größe und Höhe bestimmen Raumgröße und Vorverzögerung, der Boden die Dämpfung
## (Fliesen und Pfützen werfen mehr zurück), Gänge flattern mit kurzem Echo. Ein schalltoter Raum (schalltot = true im
## Plan, das Stimmlabor) hat gar keinen Hall: Dort klingt alles trocken und nah.
static func hall_fuer(r: Dictionary) -> Dictionary:
	if r.get("schalltot", false):
		return {"room_size": 0.05, "damping": 1.0, "wet": 0.0, "predelay_msec": 1.0, "predelay_feedback": 0.0}
	var flaeche: Rect2 = r.rechteck
	var groesse := sqrt(flaeche.get_area())
	var hoehe: float = r.get("hoehe", 4.0)
	var gang: bool = r.get("gang", false)
	var raumgroesse := clampf(0.3 + (groesse - 5.0) / 45.0 + (hoehe - 3.6) / 25.0, 0.25, 0.95)
	var daempfung: float = {"fliesen": 0.15, "kachel": 0.15, "klinker": 0.15, "stahl": 0.2, "nass": 0.3, "fels": 0.35}.get(r.get("boden", ""), 0.5)
	return {
		"room_size": raumgroesse,
		"damping": daempfung,
		"wet": 0.38 if gang else 0.18 + 0.2 * raumgroesse,
		"predelay_msec": clampf(groesse * 1.4, 8.0, 60.0),
		"predelay_feedback": 0.35 if gang else 0.12,
	}


## Hall der Schüsse im Raum: derselbe Raum, aber ein Schuss regt ihn viel stärker an als ein Schritt. In großen
## Hallen rollt der Knall lange aus, im Gang schlägt er kurz und hart zurück.
static func schuss_hall_fuer(r: Dictionary) -> Dictionary:
	var hall := hall_fuer(r)
	if r.get("schalltot", false):
		hall["wet"] = 0.02     # selbst ein Schuss verschwindet in den Keilen
		return hall
	var gang: bool = r.get("gang", false)
	hall["room_size"] = minf(float(hall.room_size) + 0.08, 0.97)
	hall["wet"] = 0.34 if gang else 0.24 + 0.3 * float(hall.room_size)
	hall["damping"] = float(hall.damping) * 0.8
	return hall


func _hall_angleichen(k: float) -> void:
	_angleichen(Klang.raum_effekt(), ziel_hall, k)
	_angleichen(Klang.schuss_effekt(), ziel_schuss, k)


func _angleichen(hall: AudioEffectReverb, ziel: Dictionary, k: float) -> void:
	if hall == null:
		return
	for wert in ziel:
		var ist: float = hall.get(wert)
		var soll: float = ziel[wert]
		if absf(ist - soll) > 0.001:
			hall.set(wert, lerpf(ist, soll, k))


func _knoten_neu(knoten: Node) -> void:
	if knoten is AudioStreamPlayer3D and get_parent().is_ancestor_of(knoten):
		_quellen.append(knoten as AudioStreamPlayer3D)


## Steht zwischen Ohr und Quelle etwas Festes? Dann läuft die Quelle über den Bus „Dumpf“, sonst über „Raum“.
## Angefasst wird nur, was auf einem der beiden Busse liegt und in Hörweite ist.
func _waende_pruefen() -> void:
	var ohr := Klang.hoerer()
	if ohr == Vector3.INF or _quellen.is_empty():
		return
	var raum_physik := (get_parent() as Node3D).get_world_3d().direct_space_state
	var strahlen := 0
	var n := _quellen.size()
	var i := 0
	while i < n and strahlen < WAND_HOECHSTENS:
		i += 1
		_reihe = (_reihe + 1) % _quellen.size()
		var q := _quellen[_reihe]
		if not is_instance_valid(q):
			_quellen.remove_at(_reihe)
			if _quellen.is_empty():
				return
			continue
		if not q.is_inside_tree() or (q.bus != &"Raum" and q.bus != Klang.BUS_DUMPF):
			continue
		var ort := q.global_position
		if q.max_distance > 0.0 and ort.distance_squared_to(ohr) > q.max_distance * q.max_distance:
			continue
		strahlen += 1
		q.bus = Klang.BUS_DUMPF if verdeckt(raum_physik, ohr, ort) else &"Raum"


## Liegt zwischen zwei Orten eine Wand (Kollisionsebene der Map)?
static func verdeckt(physik: PhysicsDirectSpaceState3D, von: Vector3, nach: Vector3) -> bool:
	if physik == null or von.distance_squared_to(nach) < 0.01:
		return false
	var frage := PhysicsRayQueryParameters3D.create(von, nach, WAND_EBENE)
	return not physik.intersect_ray(frage).is_empty()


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
