class_name Herzschlag
extends Node3D
## Das schlagende Herz der Herzkammer (herzkammer.gd): dehnt das Modell im Doppelschlag, lässt sein Licht mitgehen und
## schickt den Puls als Welle durch die Adern der Wände (fleisch.gdshader: puls, welle). Der Takt ist von außen stellbar
## (bunker.anker["herzschlag"]): takt = Schläge je Sekunde, fuellung = Anteil der erledigten Zombies (heller und schneller).
## Rechnet nur, solange der Raum zu sehen ist.

const TAKT_MAX := 2.0          ## Schläge je Sekunde, schneller wird es nie (kein Blitzen)
const FUELL_TAKT := 0.7        ## so viel schneller schlägt es mit voller fuellung
const LAUF := 13.0             ## m/s: so schnell läuft der Schlag durch die Adern
const DEHNUNG := 0.055         ## Anteil, um den sich das Herz im Schlag dehnt

var takt := 1.0                ## Schläge je Sekunde
var fuellung := 0.0            ## 0 bis 1

var herz: Node3D                         ## das Modell (skaliert um seine Mitte)
var lichter: Array[Light3D] = []         ## gehen mit dem Schlag mit
var stoffe: Array[ShaderMaterial] = []   ## Fleisch von Herz, Wänden, Boden
var adern: StandardMaterial3D            ## Kranzadern, Spalte im Wurzelstock

var _phase := 0.0              ## 0 bis 1 im Schlag
var _seit := 0.0               ## s seit dem letzten Schlag
var _hell := 0.0               ## fuellung, weich nachgezogen
var _grund: Array[float] = []
var _ader_grund := 2.4
var _masz := Vector3.ONE


## herz_modell hängt schon als Kind hier; lichter_neu und stoffe_neu gehen ab jetzt mit dem Schlag mit.
func einrichten(herz_modell: Node3D, lichter_neu: Array[Light3D], stoffe_neu: Array[ShaderMaterial], adern_neu: StandardMaterial3D) -> Herzschlag:
	herz = herz_modell
	lichter = lichter_neu
	stoffe = stoffe_neu
	adern = adern_neu
	_masz = herz.scale if herz else Vector3.ONE
	_grund.clear()
	for l in lichter:
		_grund.append(l.light_energy)
	if adern:
		_ader_grund = adern.emission_energy_multiplier
	_zeigen()
	return self


## So stark ist der Schlag gerade (0 bis 1): ein kräftiger Schlag, kurz danach ein schwächerer (Bu-bumm).
static func kurve(phase: float) -> float:
	return clampf(_stoss(phase, 0.02, 0.075, 0.16) + 0.55 * _stoss(phase, 0.27, 0.07, 0.2), 0.0, 1.0)


static func _stoss(phase: float, ab: float, steigt: float, faellt: float) -> float:
	var t := phase - ab
	if t < 0.0:
		return 0.0
	if t < steigt:
		return smoothstep(0.0, steigt, t)
	return exp(-(t - steigt) / faellt * 1.6)


## Schläge je Sekunde, wie sie gerade gelten (takt und fuellung, gedeckelt).
func tempo() -> float:
	return clampf(takt * (1.0 + FUELL_TAKT * _hell), 0.05, TAKT_MAX)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_hell = move_toward(_hell, clampf(fuellung, 0.0, 1.0), delta * 0.6)
	_phase += delta * tempo()
	_seit += delta
	if _phase >= 1.0:
		_phase = fposmod(_phase, 1.0)
		_seit = 0.0
	_zeigen()


func _zeigen() -> void:
	var p := kurve(_phase)
	var kraft := 0.72 + 0.55 * _hell
	if herz:
		var d := DEHNUNG * p * kraft
		herz.scale = _masz * Vector3(1.0 + d, 1.0 - d * 0.45, 1.0 + d)
		herz.rotation.z = sin(_phase * TAU) * 0.012
	for i in lichter.size():
		if is_instance_valid(lichter[i]):
			lichter[i].light_energy = _grund[i] * (0.62 + 0.55 * p) * kraft
	var mitte := global_position if is_inside_tree() else position
	for s in stoffe:
		s.set_shader_parameter("puls", p * kraft)
		s.set_shader_parameter("welle", _seit * LAUF)
		s.set_shader_parameter("herz", mitte)
		s.set_shader_parameter("ruhe", 0.2 + 0.25 * _hell)
	if adern:
		adern.emission_energy_multiplier = _ader_grund * (0.55 + 0.75 * p) * kraft
