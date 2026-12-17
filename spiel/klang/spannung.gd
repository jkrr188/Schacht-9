class_name Spannung
extends RefCounted
## Wie gespannt die Lage ist (0 = Ruhe, 1 = es brennt) und wie laut daraus jede Schicht der Spielmusik klingt
## (Musikstueck.SCHICHTEN). Die Schichten stapeln sich nicht nur, sie lösen sich ab: In der Ruhe spielt nur das
## Dröhnen ohne Takt, kommt etwas näher, lauert der Herzschlag, wird gekämpft, übernimmt die Action-Schicht und die
## Ruhe verschwindet; ganz oben kommt die Hetze dazu. Wenig Leben lässt das Herz rasen (eigene Schicht, Musik dumpf).
## Rechnet nur; die Lage liest Musik aus der Map. Die Spannung steigt schnell, hält ihren Höchststand eine Weile und
## fällt dann langsam, damit die Musik nicht nach jedem Kill zusammenbricht. Stirbt der Spieler, fällt sie sofort.
##
## Lage (alle Werte dürfen fehlen):
##   kampf    eine Welle läuft bzw. es sind Zombies unterwegs      welle      Nummer der Welle
##   suchen   Zombies in der Nähe, die einen suchen                jagen      Zombies, die den Spieler jagen
##   nah      davon ganz nah dran                                  kills_neu  Kills der letzten Sekunden
##   spezial  Spezialgegner am Leben                               leben      Gesundheit des Spielers 0 … 1
##   boss     Reaktorwesen oder Bosswelle                          tot        Spieler ist tot
##   harmlos  Zombies können nichts tun (Zombie-Grube): höchstens Kampf, keine Hetze
##   grusel   Gruselmodus (Geisterschicht): immer ein Lauern, Hetze nur beim Boss   ausfall   der Strom ist weg
##   tisch    der Spieler sitzt an Bajos Spieltisch: nur die Ruhe, auch wenn draußen eine Bosswelle läuft

const STEIGEN := 0.9      ## Zeitkonstante beim Anstieg (s)
const FALLEN := 5.0       ## beim Abklingen (s)
const HALTEN := 6.0       ## so lange bleibt ein Höchststand, bevor er fällt (s)
const TOT_FALLEN := 1.0   ## nach dem Tod (s)
const BOSS_EIN := 1.5
const BOSS_AUS := 4.0
const KNAPP_EIN := 0.8
const KNAPP_AUS := 2.5
## Ein jagender Zombie bringt schon Kampf, jeder weitere etwas mehr, bis JAGT_MAX.
const JAGT := 0.3
const JAGT_JEDER := 0.06
const JAGT_MAX := 0.5
## Schicht → Spannung, ab der sie einblendet (x) und voll da ist (y).
const EIN := {"lauern": Vector2(0.06, 0.22), "kampf": Vector2(0.38, 0.56), "hetze": Vector2(0.68, 0.85)}
## Schicht → Spannung, ab der sie ausblendet (x) und weg ist (y); lauern bleibt leise im Kampf (REST).
const AUS := {"ruhe": Vector2(0.18, 0.45), "lauern": Vector2(0.42, 0.6)}
const REST := {"lauern": 0.25}
## Leben, ab dem es knapp wird (Herz setzt ein) und ab dem das Herz voll rast.
const KNAPP := Vector2(0.45, 0.15)
## Gruselmodus: so viel Spannung liegt immer an (das Lauern ist halb da), ein Stromausfall legt etwas drauf, mehr als
## GRUSEL_DECKEL gibt es nur beim Boss (also kein Hetzen, die Musik bleibt unheimlich statt laut).
const GRUSEL_GRUND := 0.16
const GRUSEL_AUSFALL := 0.14
const GRUSEL_DECKEL := 0.64
## Am Spieltisch (markt/spielsaal/): höchstens so viel Spannung, darunter setzt nicht einmal das Lauern ein.
const TISCH_DECKEL := 0.04
## Grundpegel je Schicht (dB), damit das Gemisch stimmt.
const PEGEL := {"ruhe": 0.0, "lauern": -1.0, "kampf": 0.0, "hetze": -1.0, "boss": 0.0, "herz": 1.0}
const STILL := -80.0

var wert := 0.0     ## geglättete Spannung
var boss := 0.0     ## geglätteter Anteil der Boss-Schicht
var knapp := 0.0    ## geglätteter Anteil der Herz-Schicht (wenig Leben)
var _halten := 0.0


## Wie knapp das Leben ist: 0 (genug) … 1 (fast tot).
static func knapp_von(lage: Dictionary) -> float:
	if lage.get("tot", false):
		return 0.0
	return clampf((KNAPP.x - float(lage.get("leben", 1.0))) / (KNAPP.x - KNAPP.y), 0.0, 1.0)


## Zielwert der Spannung für eine Lage.
static func ziel(lage: Dictionary) -> float:
	if lage.get("tot", false):
		return 0.0
	var s := 0.0
	if lage.get("kampf", false):
		s = 0.1 + minf(float(lage.get("welle", 1)), 20.0) * 0.005
	s += minf(float(lage.get("suchen", 0)) * 0.08, 0.2)
	var jagen := int(lage.get("jagen", 0))
	if jagen > 0:
		s += minf(JAGT + float(jagen - 1) * JAGT_JEDER, JAGT_MAX)   # wer gejagt wird, kämpft schon
	s += minf(float(lage.get("nah", 0)) * 0.1, 0.3)
	s += minf(float(lage.get("kills_neu", 0)) * 0.07, 0.3)
	s += minf(float(lage.get("spezial", 0)) * 0.1, 0.2)
	s += knapp_von(lage) * 0.3
	if lage.get("grusel", false):
		s = minf(maxf(s, GRUSEL_GRUND) + (GRUSEL_AUSFALL if lage.get("ausfall", false) else 0.0), GRUSEL_DECKEL)
	if lage.get("boss", false):
		s = maxf(s, 0.85)
	s = clampf(s, 0.0, 1.0)
	if lage.get("harmlos", false):
		s = minf(s, 0.62)
	if lage.get("tisch", false):
		s = minf(s, TISCH_DECKEL)
	return s


## Einen Schritt weiter glätten (delta in Sekunden).
func schritt(lage: Dictionary, delta: float) -> void:
	var soll := ziel(lage)
	var tot: bool = lage.get("tot", false)
	if tot:
		wert += (soll - wert) * (1.0 - exp(-delta / TOT_FALLEN))
		_halten = 0.0
	elif soll >= wert:
		wert += (soll - wert) * (1.0 - exp(-delta / STEIGEN))
		_halten = HALTEN
	else:
		_halten -= delta
		if _halten <= 0.0:
			wert += (soll - wert) * (1.0 - exp(-delta / FALLEN))
	var boss_soll := 1.0 if lage.get("boss", false) and not tot and not lage.get("tisch", false) else 0.0
	boss += (boss_soll - boss) * (1.0 - exp(-delta / (BOSS_EIN if boss_soll > boss else BOSS_AUS)))
	var knapp_soll := knapp_von(lage)
	knapp += (knapp_soll - knapp) * (1.0 - exp(-delta / (KNAPP_EIN if knapp_soll > knapp else KNAPP_AUS)))


## Anteil (0 … 1) jeder Schicht bei Spannung s, Boss-Anteil b und knappem Leben k.
static func anteile(s: float, b: float, k := 0.0) -> Dictionary:
	var a := {"ruhe": 1.0, "lauern": 1.0, "kampf": 1.0, "hetze": 1.0, "boss": clampf(b, 0.0, 1.0), "herz": clampf(k, 0.0, 1.0)}
	for schicht: String in EIN:
		var v: Vector2 = EIN[schicht]
		a[schicht] = smoothstep(v.x, v.y, s)
	for schicht: String in AUS:
		var v: Vector2 = AUS[schicht]
		var rest: float = REST.get(schicht, 0.0)
		a[schicht] = float(a[schicht]) * lerpf(1.0, rest, smoothstep(v.x, v.y, s))
	# der Boss verdrängt die Hetze ein Stück, damit sich Blech und Blech nicht stapeln
	a["hetze"] = float(a["hetze"]) * (1.0 - 0.6 * a["boss"])
	return a


## Lautstärke (dB) jeder Schicht, mit Grundpegel; ganz leise Schichten schweigen (STILL).
static func lautstaerken(s: float, b: float, k := 0.0) -> Dictionary:
	var a := anteile(s, b, k)
	var db := {}
	for schicht: String in Musikstueck.SCHICHTEN:
		var v: float = a[schicht]
		db[schicht] = STILL if v < 0.001 else linear_to_db(v) + float(PEGEL[schicht])
	return db
