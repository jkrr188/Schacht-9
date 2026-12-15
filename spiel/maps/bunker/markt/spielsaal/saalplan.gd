class_name Saalplan
extends RefCounted
## Bajos Spielsaal im alten Lohntresor hinter der Tiefen Börse: Zahlen und Regeln ohne Szene (Tests in
## tests/test_logik.gd, teste_saalplan). Gebaut von Saalbau (markt/spielsaal/saalbau.gd).
##
## Gesetzt wird nur in Rohkristallen, von EINSATZ_MIN bis EINSATZ_MAX je Spiel. Jedes Gerät zahlt im Schnitt weniger
## aus, als es kostet (Hausvorteil, gemeinsame Zahl des Umbaus „Langzeitspaß“): Die Börse soll das Einkommen an
## Kristallen im Schnitt um höchstens etwa 10 % heben, darum gewinnt auf Dauer immer Bajo.

const EINSATZ_MIN := 1
const EINSATZ_MAX := 20
## Ein Druck auf den Einsatz legt die nächste Stufe; nach der höchsten geht es wieder von vorn los.
const STUFEN := [1, 2, 3, 5, 10, 15, 20]


## Nächste Stufe nach diesem Einsatz (0 = noch nichts gesetzt); bis zu grenze (mehr hat der Spieler nicht).
static func naechster_einsatz(einsatz: int, grenze := EINSATZ_MAX, stufen: Array = STUFEN) -> int:
	var hoechst := mini(grenze, EINSATZ_MAX)
	for s: int in stufen:
		if s > einsatz and s <= hoechst:
			return s
	return int(stufen[0]) if int(stufen[0]) <= hoechst else 0


# --- Grubenrad ------------------------------------------------------------------------------------------------------
## Glücksrad aus dem Förderturm: 20 Felder, 9 rot, 9 schwarz, 2 grün (Bajo). Rot und Schwarz zahlen das Doppelte,
## Grün das Neunfache: In beiden Fällen kommen im Schnitt 90 % zurück. Gesetzt wird auf die Mulden des Münzbretts,
## jeder Spieler höchstens EINSATZ_MAX je Runde.
const RAD_FELDER := 20
const RAD_QUOTE := {"rot": 2, "schwarz": 2, "gruen": 9}
const RAD_FARBEN := ["rot", "gruen", "schwarz"]          ## Reihenfolge der Mulden von links
const RAD_DAUER := 5.5                                 ## Sekunden Spielzeit, bis es steht
const RAD_RUNDEN := 4                                  ## so oft dreht es mindestens ganz herum
const RAD_ZEIGER := 90.0                               ## der Zeiger steht oben (Grad, gegen den Uhrzeigersinn ab rechts)
const RAD_ACHSE_Y := 1.5                               ## Höhe der Achse über dem Boden (Modell saal_rad)


## Farbe eines Felds (wie in blender/bunker/spielsaal.py, saal_rad_scheibe).
static func rad_farbe(feld: int) -> String:
	var f := posmod(feld, RAD_FELDER)
	if f % 10 == 0:
		return "gruen"
	if f < 10:
		return "rot" if f % 2 == 1 else "schwarz"
	return "schwarz" if f % 2 == 1 else "rot"


## Feld für einen Wurf von 0 bis 1.
static func rad_feld(wurf: float) -> int:
	return clampi(int(wurf * RAD_FELDER), 0, RAD_FELDER - 1)


## Drehwinkel der Scheibe (Grad, um z), bei dem die Mitte des Felds unter dem Zeiger steht.
static func rad_winkel(feld: int) -> float:
	return fposmod(RAD_ZEIGER - (feld + 0.5) * 360.0 / RAD_FELDER, 360.0)


## Welches Feld steht unter dem Zeiger, wenn die Scheibe um winkel (Grad) gedreht ist?
static func feld_bei(winkel: float) -> int:
	return posmod(floori(fposmod(RAD_ZEIGER - winkel, 360.0) / (360.0 / RAD_FELDER)), RAD_FELDER)


## Auszahlung für Einsätze {farbe: kristalle}, wenn dieses Feld fällt (der Einsatz steckt darin).
static func rad_auszahlung(einsaetze: Dictionary, feld: int) -> int:
	var farbe := rad_farbe(feld)
	return int(einsaetze.get(farbe, 0)) * int(RAD_QUOTE[farbe])


## Was eine Mulde im Schnitt zurückgibt (für die Tests: immer unter 1).
static func rad_erwartung(farbe: String) -> float:
	var treffer := 0
	for f in RAD_FELDER:
		if rad_farbe(f) == farbe:
			treffer += 1
	return float(treffer) / RAD_FELDER * float(RAD_QUOTE[farbe])


# --- Druckkessel ----------------------------------------------------------------------------------------------------
## Grubendruck: Wer einwirft, heizt den Kessel. Der Druck steigt in KESSEL_ZEIT von 0 auf 100 %, irgendwo zwischen
## KESSEL_PLATZT_AB und 100 % fliegt das Ventil (dann ist der Einsatz weg). Wer vorher am Handrad ablässt, bekommt den
## Einsatz mal dem Faktor des Bogens, in dem der Zeiger steht. Jede Strategie gibt im Schnitt höchstens 90 % zurück.
const KESSEL_ZEIT := 7.0
const KESSEL_PLATZT_AB := 0.55
const KESSEL_BOEGEN := [[0.0, 0.5], [0.5, 0.8], [0.75, 1.6], [0.9, 3.8]]   ## ab Druck → Faktor
const KESSEL_STUFEN := [2, 4, 6, 10, 14, 20]                             ## halbe Faktoren brauchen gerade Einsätze


## Druck (0 bis 1) nach t Sekunden.
static func kessel_druck(t: float) -> float:
	return clampf(t / KESSEL_ZEIT, 0.0, 1.0)


## Wo das Ventil fliegt, für einen Wurf von 0 bis 1.
static func kessel_grenze(wurf: float) -> float:
	return lerpf(KESSEL_PLATZT_AB, 1.0, clampf(wurf, 0.0, 1.0))


static func kessel_faktor(druck: float) -> float:
	var f := 0.0
	for b: Array in KESSEL_BOEGEN:
		if druck >= float(b[0]):
			f = float(b[1])
	return f


## Auszahlung beim Ablassen (abgerundet: der Rest bleibt bei Bajo).
static func kessel_auszahlung(einsatz: int, druck: float) -> int:
	return floori(einsatz * kessel_faktor(druck) + 0.0001)


## Was Ablassen bei diesem Druck im Schnitt bringt (Anteil am Einsatz), wenn das Ventil gleichverteilt fliegt.
static func kessel_erwartung(druck: float, einsatz := 10) -> float:
	var haelt := 1.0 if druck <= KESSEL_PLATZT_AB else clampf((1.0 - druck) / (1.0 - KESSEL_PLATZT_AB), 0.0, 1.0)
	return haelt * kessel_auszahlung(einsatz, druck) / float(einsatz)


## Winkel des Zeigers (Grad um z): 0 % steht unten links, 100 % unten rechts.
static func kessel_zeiger(druck: float) -> float:
	return 120.0 - 240.0 * clampf(druck, 0.0, 1.0)


# --- Schmuggelaufzug ------------------------------------------------------------------------------------------------
## Versiegelte Kiste: Der Einsatz fährt hinunter, herauf kommt eine Kiste mit der Hälfte, dem Einsatz oder dem
## Zweieinhalbfachen (60 / 32 / 8 von 100): im Schnitt 82 %.
const KISTE_STUFEN := [[60, 0.5], [92, 1.0], [100, 2.5]]
const KISTE_EINSAETZE := [2, 4, 6, 10, 14, 20]


## Inhalt für einen Wurf von 1 bis 100.
static func kiste_inhalt(einsatz: int, wurf: int) -> int:
	for s: Array in KISTE_STUFEN:
		if wurf <= int(s[0]):
			return maxi(1, roundi(einsatz * float(s[1])))
	return einsatz


static func kiste_erwartung(einsatz: int) -> float:
	var summe := 0
	for w in range(1, 101):
		summe += kiste_inhalt(einsatz, w)
	return summe / 100.0 / einsatz


# --- Raum -----------------------------------------------------------------------------------------------------------
## Orte im Saal: x Meter von der Westwand, z von der Nordwand (Saalbau._ort), Drehung in Grad.
const POKER := Vector3(6.0, 0, 6.4)
const POKER_DREH := 90.0
const BLACKJACK := Vector3(12.4, 0, 9.6)
const BLACKJACK_DREH := 180.0
const RAD_WAND := 9.6           ## Nordwand
const KESSEL := Vector3(4.2, 0, 1.0)
const AUFZUG_WAND := 9.4        ## Westwand
const PULT := Vector3(15.3, 0, 5.6)
## Sitze am Pokertisch im Maß des Tischs (Geber hinten bei z = −1,05): vier Plätze im Bogen vorn.
const SITZE := [Vector3(-1.75, 0, 0.75), Vector3(-0.42, 0, 1.32), Vector3(0.42, 0, 1.32), Vector3(1.75, 0, 0.75)]
const GEBER_POKER := Vector3(0, 0, -1.08)
const GEBER_BLACKJACK := Vector3(0, 0, -0.62)
## Plätze am Blackjack-Tisch (Maß des Tischs): Einsatzringe auf Radius 0,98, Spieler stehen auf 1,9.
const BJ_WINKEL := [-64.0, -22.0, 22.0, 64.0]


## Blickrichtung eines Sitzes zum Tisch (Grad um y im Maß des Tischs).
static func sitz_dreh(i: int) -> float:
	var s: Vector3 = SITZE[i]
	var mitte := Vector3(signf(s.x) * 0.5, 0, 0) if absf(s.x) > 1.0 else Vector3(s.x, 0, 0)
	var blick := mitte - s
	return rad_to_deg(atan2(blick.x, blick.z))
