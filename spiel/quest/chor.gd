class_name Chor
extends RefCounted
## Die Geschichte „Der Chor“: Zahlen und Rechenlogik ohne Szene (headless getestet), den Ablauf im Bunker macht das
## Chorwerk (quest/chorwerk.gd).
##
## Der Direktor hat Schacht 9 zum Sender umgebaut. Um 06:00 singt die Mutterader über den Förderturm, und alles im
## Umkreis von 200 km wird zu dem, was unten herumläuft. Der Chor-Pegel ist die Uhr dazu: Jede Welle macht den Chor
## lauter (mehr und stärkere Zombies), jedes geschaffte Kapitel dreht ihn zurück. Ist er voll, singt der Chor: eine
## Chorwelle mit Sprintern und mehr Gegnern, danach fällt der Pegel ein Stück zurück (keine Niederlage, nur Druck).
##
## Kapitel 1 „Blackout“ (unten): Hauptschalter in der Turbinenhalle umlegen, die Turbine halten, bis die Lichter Station
## für Station zurückkommen, dann kommt der Obersteiger. Belohnung: das Bordgeschütz der Grubenbahn umsonst.
## Die Kapitel 2 bis 4 (Rollende Festung, Der Sender, Herz + Ausfahrt) folgen.

enum Schritt { SCHALTER, TURBINE, OBERSTEIGER, FERTIG }

const START := 0.2                      ## Pegel bei der Einfahrt
const PRO_WELLE := 0.05                 ## so viel lauter je geschaffter Welle
const KAPITEL_ZURUECK := 0.25           ## so viel dreht ein geschafftes Kapitel zurück
const NACH_CHORWELLE := 0.85            ## dorthin fällt der Pegel nach einer Chorwelle
const LEBEN_MEHR := 0.6                 ## Gegnerleben bei vollem Druck: +60 %
const ANZAHL_MEHR := 0.4                ## Gegner je Welle bei vollem Druck: +40 %
const CHORWELLE_MEHR := 0.5             ## eine Chorwelle bringt noch einmal die Hälfte dazu
const UHR_VON := 120                    ## Pegel 0 = 02:00 (Minuten seit Mitternacht)
const UHR_BIS := 360                    ## Pegel 1 = 06:00
const WARNUNGEN := [0.5, 0.75, 0.9]     ## bei diesen Pegeln funkt Lejla eine Warnung

const TURBINE_DAUER := 45.0             ## so lange muss die Turbine laufen, bis der Strom kommt
const TURBINE_RUECKLAUF := 0.3          ## Sekunden Fortschritt je Sekunde, in der niemand in der Halle ist
const TURBINE_LAERM := 40.0             ## so weit hört man die anlaufende Turbine
const TURBINE_NACHSCHUB := Vector2(2.2, 3.2)   ## Abstand, in dem die Grube beim Halten nachschickt
const TURBINE_PUNKTE := 1000            ## Gutschrift, wenn der Strom da ist
const BOSS_NACH := 4.0                  ## so lange nach dem Strom kommt der Obersteiger
const KAPITEL_PUNKTE := 2000

const KAPITEL := [
	{"name": "Blackout", "etage": 0, "kurz": "Unten"},
	{"name": "Rollende Festung", "etage": 1, "kurz": "Mitte"},
	{"name": "Der Sender", "etage": 2, "kurz": "Oben"},
	{"name": "Herz + Ausfahrt", "etage": 0, "kurz": "Finale"},
]
const GEBAUT := 1                       ## so viele Kapitel gibt es schon

var pegel := START
var kapitel := 1                        ## das laufende Kapitel (1 bis 4), GEBAUT + 1 = alle gebauten geschafft
var schritt := Schritt.SCHALTER
var turbine := 0.0                      ## Sekunden, die die Turbine schon gelaufen ist
var chorwelle := false                  ## die laufende Welle ist eine Chorwelle
var gewarnt := 0                        ## so viele WARNUNGEN sind schon gefunkt


## Eine Welle beginnt: true, wenn der Chor voll ist und diese Welle eine Chorwelle wird.
func welle() -> bool:
	chorwelle = pegel >= 1.0
	return chorwelle


## Eine Welle ist geschafft: Die Zeit läuft, der Chor wird lauter. Nach einer Chorwelle fällt er dagegen zurück.
func welle_vorbei() -> void:
	if chorwelle:
		chorwelle = false
		pegel = minf(pegel, NACH_CHORWELLE)
	else:
		pegel = minf(1.0, pegel + PRO_WELLE)


## Nächste fällige Warnung (Index in WARNUNGEN) oder -1.
func warnung() -> int:
	if gewarnt < WARNUNGEN.size() and pegel >= float(WARNUNGEN[gewarnt]):
		gewarnt += 1
		return gewarnt - 1
	return -1


## Ein Kapitel ist geschafft: Der Pegel fällt, das nächste beginnt.
func kapitel_geschafft() -> void:
	pegel = maxf(0.0, pegel - KAPITEL_ZURUECK)
	gewarnt = 0
	for i in WARNUNGEN.size():
		if pegel >= float(WARNUNGEN[i]):
			gewarnt = i + 1
	kapitel += 1


func kapitel_name(nummer := -1) -> String:
	var i := clampi((kapitel if nummer < 0 else nummer) - 1, 0, KAPITEL.size() - 1)
	return String(KAPITEL[i].name)


## Uhrzeit bis zum Chor: 02:00 bei leerem, 06:00 bei vollem Pegel.
func uhr() -> String:
	var minuten := roundi(lerpf(UHR_VON, UHR_BIS, clampf(pegel, 0.0, 1.0)))
	return "%02d:%02d" % [minuten / 60, minuten % 60]


## Wie sehr der Chor über den Anfang hinaus drückt (0 = Einfahrt oder leiser, 1 = voll).
func druck() -> float:
	return clampf((pegel - START) / (1.0 - START), 0.0, 1.0)


func leben_faktor() -> float:
	return 1.0 + LEBEN_MEHR * druck()


## Gegner einer Welle mit dem Chor (n = wie viele die Welle ohne ihn hätte).
func anzahl(n: int) -> int:
	if n <= 0:
		return n
	return ceili(n * (1.0 + ANZAHL_MEHR * druck() + (CHORWELLE_MEHR if chorwelle else 0.0)) - 0.001)


# --- Kapitel 1: Blackout ---------------------------------------------------------------------------------------------

## Der Hauptschalter liegt um: Die Turbine läuft an. false, wenn das gerade nicht dran ist.
func schalter_umlegen() -> bool:
	if kapitel != 1 or schritt != Schritt.SCHALTER:
		return false
	schritt = Schritt.TURBINE
	turbine = 0.0
	return true


## Turbine weiterlaufen lassen: da = jemand ist in der Turbinenhalle. true, sobald sie voll läuft (der Strom kommt).
func turbine_laufen(delta: float, da: bool) -> bool:
	if schritt != Schritt.TURBINE:
		return false
	turbine = clampf(turbine + (delta if da else -delta * TURBINE_RUECKLAUF), 0.0, TURBINE_DAUER)
	if turbine >= TURBINE_DAUER:
		schritt = Schritt.OBERSTEIGER
		return true
	return false


func turbine_anteil() -> float:
	return turbine / TURBINE_DAUER


## Der Obersteiger ist gefallen: Kapitel 1 ist geschafft.
func obersteiger_gefallen() -> bool:
	if kapitel != 1 or schritt != Schritt.OBERSTEIGER:
		return false
	schritt = Schritt.FERTIG
	kapitel_geschafft()
	return true


## Ist das gebaute Stück der Geschichte durch (danach führt wieder die letzte Schicht)?
func gebaut_fertig() -> bool:
	return kapitel > GEBAUT
