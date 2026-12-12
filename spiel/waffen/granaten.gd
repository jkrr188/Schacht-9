class_name Granaten
extends RefCounted
## Granaten am Gürtel: Handgranaten (G) und Resonanzkerne (Q). Hier stehen nur Vorrat und Rechenwerte;
## das Werfen und die Explosion macht Granate (waffen/granate.gd).
##
## Handgranate: prallt ab und zündet nach Granate.ZUENDER Sekunden. Schaden fällt von der Mitte zum Rand,
## ganz nah reißt sie Glieder ab und zerlegt Tote. Wer zu nah steht, bekommt selbst etwas ab.
## Resonanzkern: zündet beim Aufprall die Resonanz der Waffe in der Hand (Stufe der Waffe, mindestens I);
## ohne Resonanz ist es ein Schockkern, der lähmt.

signal geaendert

const HAND_MAX := 4
const HAND_START := 2
const KERN_MAX := 2
const HAND_PREIS := 200        ## Granatkiste: je fehlende Handgranate
const KERN_PREIS := 2500       ## ein Resonanzkern
const RADIUS := 6.5            ## Handgranate: Wirkungsradius (m)
const SCHADEN_MITTE := 340.0
const SCHADEN_RAND := 0.2      ## Anteil des Schadens am Rand
const ZERREISSEN := 2.4        ## so nah reißt sie Glieder ab und zerlegt Tote
const SELBST_RADIUS := 4.0     ## so nah trifft die eigene Granate den Werfer
const SELBST_MAX := 35.0
const KERN_RADIUS := 5.5       ## Resonanzkern: Umkreis des Grundschlags
const KERN_SCHADEN := 2.0      ## Grundschlag als Vielfaches des Waffenschadens
const SCHOCK_LAEHMUNG := 2.5   ## Schockkern: Sekunden Lähmung

var hand := HAND_START
var kerne := 0
## Stellschrauben der Schicht (Marken, Maschinen-Zweige): Platz am Gürtel, Wirkung, Nachschub
var hand_max := HAND_MAX
var kern_max := KERN_MAX
var radius_faktor := 1.0         ## Handgranate: Umkreis …
var schaden_faktor := 1.0        ## … und Schaden
var kern_faktor := 1.0           ## Resonanzkern: Umkreis
var selbst := true               ## die eigene Handgranate verletzt den Werfer
var nachschub_menge := 1         ## Handgranaten je neuer Welle


## Vorrat beim Start: im freien Modus alles voll zum Ausprobieren.
static func fuer_start(frei: bool) -> Granaten:
	var g := Granaten.new()
	g.hand = HAND_MAX if frei else HAND_START
	g.kerne = KERN_MAX if frei else 0
	return g


## Schaden der Handgranate im Abstand (m) von der Explosion.
static func schaden(abstand: float) -> float:
	if abstand >= RADIUS:
		return 0.0
	var t := clampf(abstand / RADIUS, 0.0, 1.0)
	return roundf(SCHADEN_MITTE * lerpf(1.0, SCHADEN_RAND, t * t))


## Was die eigene Granate dem Werfer antut.
static func selbst_schaden(abstand: float) -> float:
	if abstand >= SELBST_RADIUS:
		return 0.0
	return roundf(SELBST_MAX * (1.0 - abstand / SELBST_RADIUS))


## Eine Granate der Art "hand" oder "kern" vom Gürtel nehmen; false, wenn keine mehr da ist.
func nehmen(art: String) -> bool:
	if art == "kern":
		if kerne <= 0:
			return false
		kerne -= 1
	else:
		if hand <= 0:
			return false
		hand -= 1
	geaendert.emit()
	return true


func anzahl(art: String) -> int:
	return kerne if art == "kern" else hand


func voll(art: String) -> bool:
	return kerne >= kern_max if art == "kern" else hand >= hand_max


## Jede neue Welle legt eine Handgranate nach.
func nachschub() -> void:
	if hand < hand_max:
		hand = mini(hand + nachschub_menge, hand_max)
		geaendert.emit()


## Preis an der Kiste: Handgranaten werden ganz aufgefüllt, Resonanzkerne gibt es einzeln.
func preis(art: String) -> int:
	if art == "kern":
		return KERN_PREIS
	return maxi(hand_max - hand, 0) * HAND_PREIS


func auffuellen(art: String) -> void:
	if art == "kern":
		kerne = mini(kerne + 1, kern_max)
	else:
		hand = hand_max
	geaendert.emit()
