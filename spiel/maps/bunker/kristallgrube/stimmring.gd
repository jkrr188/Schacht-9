class_name Stimmring
extends Node3D
## Der Stimmring im Stimmlabor zum Anfassen: An der Stimmgabel davor (E, kostet nichts) schlägt man den Kristall an.
## Er singt auf, eine Welle läuft durch den Raum, und alles Tote im Umkreis erstarrt für einen Atemzug. Der Ton trägt
## aber weit durch die Stollen: Wer ihn hört, kommt nachsehen. Danach muss der Kristall erst ausschwingen.

const PAUSE := 40.0          ## Sekunden, bis er wieder angeschlagen werden kann
const WEITE := 11.0          ## so weit erstarren Zombies
const STARRE := 2.6          ## Sekunden
const LAERM := 32.0          ## so weit hört man den Ton
const RUHE := 2.4            ## Leuchtkraft des Kristalls in Ruhe

var bunker: Node3D
var punkt: Kaufpunkt
var bereit_ab := 0.0
var angeschlagen := 0
var erstarrt := 0            ## beim letzten Anschlag
var pause_faktor := 1.0      ## Stellschrauben der Schicht (Stimmer, Nachhall)
var starre_faktor := 1.0

var _zeit := 0.0
var _stoff: StandardMaterial3D
var _schein: OmniLight3D
var _dreher: Dreher
var _mitte := Vector3.ZERO
var _achse := Vector3.RIGHT
var _schein_ruhe := 1.0
var _tempo_ruhe := 0.5


## mitte = Mitte des Rings (dort schwebt der Kristall), achse = Blick durch den Ring, griff = Ort des Bedienpunkts.
func bauen(b: Node3D, mitte: Vector3, achse: Vector3, griff: Vector3, stoff: StandardMaterial3D, schein: OmniLight3D, dreher: Dreher) -> Stimmring:
	bunker = b
	_mitte = mitte
	_achse = achse
	_stoff = stoff
	_schein = schein
	_dreher = dreher
	_schein_ruhe = schein.light_energy
	_tempo_ruhe = dreher.tempo
	b.add_child(self)
	global_position = mitte
	punkt = Kaufpunkt.new()
	punkt.einrichten("Kristall anschlagen", 0, null, 2.6)
	punkt.pruefung = _hindernis
	add_child(punkt)
	punkt.global_position = griff
	punkt.benutzt.connect(anschlagen)
	return self


func _hindernis(_sp: Spieler) -> String:
	return "Der Kristall schwingt noch aus" if _zeit < bereit_ab else ""


func _process(delta: float) -> void:
	_zeit += delta


## Der Anschlag: Klang, Aufleuchten, Welle, Starre. Gibt zurück, wie viele Zombies erstarrt sind.
func anschlagen(_sp: Spieler = null) -> int:
	bereit_ab = _zeit + PAUSE * pause_faktor
	angeschlagen += 1
	Effekte.klang_bei(bunker, load(Kammerklang.pfad("anschlag")), _mitte, -1.0, 1.26)
	Effekte.klang_bei(bunker, load(Kammerklang.pfad("einschwingen")), _mitte, -5.0, 1.5)
	var t := create_tween().set_parallel()
	_stoff.emission_energy_multiplier = RUHE * 5.0
	t.tween_property(_stoff, "emission_energy_multiplier", RUHE, 3.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_schein.light_energy = _schein_ruhe * 4.5
	t.tween_property(_schein, "light_energy", _schein_ruhe, 3.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_dreher.tempo = _tempo_ruhe * 14.0
	t.tween_property(_dreher, "tempo", _tempo_ruhe, 5.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	# Wellen: zwei Reife durch den Ring nach vorn und hinten, einer über den Boden
	for richtung: float in [-1.0, 1.0]:
		var reif := Schussspur.ring(bunker, _mitte, _achse, 1.5, Grubenbau.KRISTALL, 0.25, 1.0, 0.7, 0.95)
		if reif:
			reif.create_tween().tween_property(reif, "global_position", _mitte + _achse * richtung * 5.0, 0.7)
	Bossverhalten.ring(bunker, Vector3(_mitte.x, _mitte.y - 2.5, _mitte.z), Grubenbau.KRISTALL, WEITE, 0.8)
	erstarrt = 0
	for z in get_tree().get_nodes_in_group(Tarnung.GRUPPE_HOERER):
		var zombie := z as Zombie
		if zombie == null or zombie.boss or zombie.ist_tot():
			continue
		if zombie.global_position.distance_to(_mitte) <= WEITE:
			zombie.festnieten(STARRE * starre_faktor)
			erstarrt += 1
	Tarnung.laerm(get_tree(), _mitte, LAERM)
	return erstarrt
