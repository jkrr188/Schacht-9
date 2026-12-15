class_name Meisterwand
extends Node3D
## Die Wand der Meisterstücke im Rüstwerk: Jede Waffe hat ihre Vitrine. Sie bleibt dunkel, bis der Trupp diese Waffe
## im Rüstwerk gebaut hat (Ruestwerk.fertig → eintragen): Dann geht das Licht an, heller mit jeder Stufe, und auf dem
## Schild steht die Stufe. Dieselbe Meldung trägt die Waffe des Trupps auf der Einsatztafel ein.

const WARM := Color(1.0, 0.8, 0.5)
const RUHE := 0.3        ## Leuchtkraft einer Vitrine, deren Waffe noch nicht gebaut ist
const GOLD := Color(1.0, 0.72, 0.25)

var lichter := {}       ## Kennung → StandardMaterial3D der Lichtleiste
var schilder := {}      ## Kennung → Label3D mit dem Namen
var stufen := {}        ## Kennung → höchste gebaute Stufe
var tafel: Label3D      ## Zeile „Trupp 4“ der Einsatztafel


func feld(kennung: String, licht: StandardMaterial3D, schild: Label3D) -> void:
	lichter[kennung] = licht
	schilder[kennung] = schild


func eintragen(w: Waffe) -> void:
	if w == null or w.daten == null:
		return
	var kennung := Arsenal.kennung(w.daten)
	var stufe := maxi(w.stufe, int(stufen.get(kennung, 0)))
	stufen[kennung] = stufe
	if tafel:
		tafel.text = "%s\n%s %s" % [Sprache.t(w.daten.name).to_upper(), Resonanz.name_von(w.resonanz).to_upper(), Waffenleiter.roemisch(w.stufe)]
	if not lichter.has(kennung):
		return
	var licht: StandardMaterial3D = lichter[kennung]
	var voll := stufe >= Waffenleiter.STUFEN
	licht.emission = GOLD if voll else WARM
	licht.emission_energy_multiplier = 5.0
	create_tween().tween_property(licht, "emission_energy_multiplier", 1.2 + 0.25 * stufe, 1.0)
	var schild: Label3D = schilder[kennung]
	schild.text = "%s · %s" % [Sprache.t(w.daten.name).to_upper(), Waffenleiter.roemisch(stufe)]
	schild.modulate = GOLD if voll else Color(0.95, 0.85, 0.6)
	if is_inside_tree():
		Effekte.klang_bei(get_parent(), Klang.ruest("vitrine"), schild.global_position, -4.0)
