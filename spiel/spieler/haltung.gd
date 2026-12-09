class_name Haltung
extends RefCounted
## Wie der Spieler die Waffe hält, wenn er sich bewegt: Die Waffe hängt dem Blick nach und kippt beim Drehen,
## lehnt sich beim Seitwärtsgehen in die Richtung, wippt im Schritt (beim Sprinten als liegende Acht), atmet im
## Stehen, sackt beim Landen ein, hebt sich beim Absprung und kippt beim Rutschen zur Seite.
## Liefert einen Versatz (Meter) und eine Drehung (Bogenmaß) für den Halter der Waffe (Waffe._bewegung).
## Beim Zielen bleibt nur ein Rest übrig, damit das Visier ruhig liegt.

const SCHWANKEN := 0.010        ## Grad Waffendrehung je Grad/s Blickdrehung
const SCHWANKEN_MAX := 5.5      ## Grad
const KIPPEN := 0.6             ## Rollen beim Drehen im Verhältnis zum Seitwärts-Schwanken
const LEHNEN := 2.2             ## Grad Rollen beim Seitwärtsgehen (bei Gehtempo)
const ATMEN := 0.0035           ## Meter Heben und Senken im Stehen
const RUTSCH_KIPPEN := 14.0     ## Grad, so weit kippt die Waffe beim Rutschen

var position := Vector3.ZERO     ## Versatz des Halters (Meter)
var drehung := Vector3.ZERO      ## Drehung des Halters (Bogenmaß: Nick, Gier, Rollen)

## Drehung (Grad) folgt weich mit leichtem Überschwingen; Versatz (Meter) für Landen, Absprung und Treffer
var _dreh := Feder.new(140.0, 15.0)
var _ort := Feder.new(190.0, 17.0)
var _blick_tempo := Vector2.ZERO  ## geglättete Blickdrehung (Grad/s)
var _lehnen := 0.0
var _zeit := 0.0
var _rutschen := 0.0


## blick_dreh: Blickdrehung seit dem letzten Aufruf (Grad, x = Gier nach rechts, y = Nick nach oben).
## lokal: Tempo im eigenen Blickraum (x = rechts, z = zurück), schritt: Schrittphase des Spielers.
func tick(delta: float, blick_dreh: Vector2, lokal: Vector3, am_boden: bool, zielen: float, sprint: float,
		rutschen: float, schritt: float) -> void:
	if delta <= 0.0:
		return
	_zeit += delta
	var ruhe := lerpf(1.0, 0.15, zielen)        # beim Zielen fast ruhig
	# Blick: Waffe hängt hinterher (Gier/Nick) und kippt in die Drehung
	_blick_tempo = _blick_tempo.lerp(blick_dreh / delta, 1.0 - exp(-delta * 20.0))
	var hinterher := (_blick_tempo * SCHWANKEN).clampf(-SCHWANKEN_MAX, SCHWANKEN_MAX) * ruhe
	# Seitwärts: in die Richtung lehnen
	var seit := clampf(lokal.x / 4.5, -1.5, 1.5)
	_lehnen = lerpf(_lehnen, seit, 1.0 - exp(-delta * 7.0))
	_rutschen = lerpf(_rutschen, rutschen, 1.0 - exp(-delta * 10.0))
	var ziel_dreh := Vector3(
		-hinterher.y,
		hinterher.x,
		-hinterher.x * KIPPEN - _lehnen * LEHNEN * ruhe + _rutschen * RUTSCH_KIPPEN)
	# Luft: Waffe hängt etwas tiefer, solange man fällt oder springt
	if not am_boden:
		ziel_dreh.x -= 1.2 * ruhe
	var dreh := _dreh.tick(delta, ziel_dreh)
	var ort := _ort.tick(delta)
	# Schritt: Gehen wippt, Sprinten schwingt als liegende Acht mit Drehung
	var gang := clampf(Vector2(lokal.x, lokal.z).length() / 4.5, 0.0, 1.6) * lerpf(1.0, 0.12, zielen) if am_boden else 0.0
	gang *= 1.0 - _rutschen
	var wipp := Vector3(sin(schritt) * 0.006, -absf(cos(schritt)) * 0.007, 0.0) * gang
	var acht := Vector3(sin(schritt) * 0.018, -absf(sin(schritt)) * 0.014, 0.0) * sprint
	var acht_dreh := Vector3(absf(cos(schritt)) * 2.0, sin(schritt) * 3.0, sin(schritt) * 4.0) * sprint
	# Atmen im Stehen: langsam heben und senken, beim Zielen kaum
	var still := 1.0 - clampf(gang, 0.0, 1.0)
	var atem := sin(_zeit * 1.7) * ATMEN * still * lerpf(1.0, 0.25, zielen)
	var atem_dreh := sin(_zeit * 1.7 + 0.6) * 0.35 * still * lerpf(1.0, 0.25, zielen)
	# Rückwärts und seitwärts bleibt die Waffe etwas zurück
	var zurueck := Vector3(-_lehnen * 0.008, 0.0, clampf(lokal.z / 4.5, -1.0, 1.0) * 0.008) * ruhe
	position = wipp + acht * (1.0 - zielen) + ort + zurueck + Vector3(0, atem - 0.03 * _rutschen, 0)
	var grad := dreh + acht_dreh * (1.0 - zielen) + Vector3(atem_dreh, 0, 0)
	drehung = Vector3(deg_to_rad(grad.x), deg_to_rad(grad.y), deg_to_rad(grad.z))


## Absprung: Waffe bleibt kurz unten zurück.
func springen() -> void:
	_ort.stoss(Vector3(0, -0.35, 0))
	_dreh.stoss(Vector3(-25.0, 0, 0))


## Landung (staerke 0..1): Waffe sackt ein und federt zurück.
func landen(staerke: float) -> void:
	var s := clampf(staerke, 0.0, 1.0)
	_ort.stoss(Vector3(0, -0.9 * s - 0.15, 0.2 * s))
	_dreh.stoss(Vector3(-60.0 * s - 10.0, 0, 0))


## Treffer am Spieler: Waffe ruckt zur Seite (richtung = lokal, x rechts).
func stoss(seite: float, staerke := 1.0) -> void:
	_ort.stoss(Vector3(seite * 0.3, -0.2, 0.25) * staerke)
	_dreh.stoss(Vector3(-40.0, seite * 50.0, seite * 70.0) * staerke)
