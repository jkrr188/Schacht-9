class_name Anzug
extends RefCounted
## Module des Schutzanzugs (Anzugstation). Was eingebaut ist, sieht man auch am Körper: Haende baut die Teile an Ärmel
## und Handschuhe (Panzerschienen, Ladeclips, Dämpfpolster, Linse, Injektor-Kartusche, Halfterriemen, Armbandrechner).

const PLAETZE := 4
const MODULE := {
	"panzerplatte": ["Panzerplatte", 1200, "+30 maximales Leben, fängt nach Ruhe den ersten Schlag ab"],
	"handschuh": ["Schnelllade-Handschuh", 1000, "25 % schneller nachladen"],
	"leisesohlen": ["Leisesohlen", 900, "75 % weniger Bewegungslärm"],
	"restlicht": ["Restlichtlinse", 1100, "Schwaches persönliches Restlicht"],
	"injektor": ["Notfallinjektor", 1800, "Fängt einmal einen tödlichen Treffer ab, danach kurz schneller"],
	"rueckenhalfter": ["Rückenhalfter", 1500, "Dritter Waffenplatz"],
}
## Leuchtfarbe je Modul (Armbandrechner, Leuchtteile an den Händen)
const FARBEN := {
	"panzerplatte": Color(0.95, 0.72, 0.25),
	"handschuh": Color(1.0, 0.5, 0.15),
	"leisesohlen": Color(0.45, 0.75, 1.0),
	"restlicht": Color(0.55, 1.0, 0.7),
	"injektor": Color(0.35, 1.0, 0.45),
	"rueckenhalfter": Color(0.85, 0.6, 0.4),
}
const PLATTE_RUHE := 6.0       ## Panzerplatte: so lange ohne Treffer, dann fängt sie den nächsten Schlag ab …
const PLATTE_ANTEIL := 0.4     ## … zu diesem Anteil
const SCHUB_DAUER := 4.0       ## Notfallinjektor: so lange danach schneller …
const SCHUB := 1.3             ## … um diesen Faktor

## die Panzerplatte hat einen Schlag abgefangen (die Hände blitzen auf)
signal platte_faengt
## der Notfallinjektor hat gespritzt (die Kartusche am Arm leert sich)
signal injiziert

## ein Modul steckt jetzt im Anzug (Anzugstation und HUD zeigen es)
signal eingesetzt(id: String)

var plaetze := PLAETZE            ## der Skilltree (Anzugtasche) kann einen dazugeben
var belegt: Array[String] = []
var injektor_bereit := false


func hat(id: String) -> bool:
	return id in belegt


func hindernis(id: String) -> String:
	if not MODULE.has(id):
		return "Unbekanntes Modul"
	if hat(id):
		return "Bereits eingebaut"
	if belegt.size() >= plaetze:
		return Sprache.t("Alle %d Plätze belegt") % plaetze
	return ""


func einsetzen(id: String) -> bool:
	if hindernis(id) != "":
		return false
	belegt.append(id)
	if id == "injektor":
		injektor_bereit = true
	eingesetzt.emit(id)
	return true
