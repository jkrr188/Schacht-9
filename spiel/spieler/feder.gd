class_name Feder
extends RefCounted
## Gedämpfte Feder für drei Achsen: Stöße geben Tempo oder Versatz, die Feder zieht zur Ruhelage zurück und
## schwingt dabei leicht über. Für Kamera-Rückstoß und Waffenhaltung (Schwanken, Landen, Treffer).
## Rechnet in festen Teilschritten (höchstens 1/120 s), damit sie bei jeder Bildrate gleich wirkt und stabil bleibt.

const SCHRITT := 1.0 / 120.0

var wert := Vector3.ZERO
var tempo := Vector3.ZERO
var haerte := 160.0      ## Federkonstante (1/s²): höher = schneller zurück
var daempfung := 18.0    ## (1/s): 2·√haerte wäre ohne Überschwingen


func _init(h := 160.0, d := 18.0) -> void:
	haerte = h
	daempfung = d


## Stoß: setzt die Feder sofort in Bewegung (Tempo in Einheiten pro Sekunde).
func stoss(v: Vector3) -> void:
	tempo += v


## Versatz: springt sofort um v und federt von dort zurück (knackiger als ein Stoß).
func versetzen(v: Vector3) -> void:
	wert += v


func tick(delta: float, ziel := Vector3.ZERO) -> Vector3:
	var rest := minf(delta, 0.1)
	while rest > 0.0:
		var dt := minf(rest, SCHRITT)
		tempo += ((ziel - wert) * haerte - tempo * daempfung) * dt
		wert += tempo * dt
		rest -= dt
	return wert


func ruhig() -> bool:
	return wert.length() < 0.001 and tempo.length() < 0.01
