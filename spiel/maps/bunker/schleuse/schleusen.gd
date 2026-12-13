class_name Schleusen
extends RefCounted
## Sicher raus aus dem Raum: Zahlen und Regeln ohne Szene.
##   Faire Regie: Kein Zombie steigt in der Nähe eines Durchgangs ein, auf den der Spieler gerade zugeht (offene
##     Schotte nah am Spieler, Ausgänge des Schwarzmarkts, Tür der Kammer, in der er steht).
##   Wetterlampe: zählt die Zombies hinter einer Tür bzw. an einem Ankunftsort (grün, gelb, rot).
##   Wetterdüse: Wer durch ein offenes Schott geht, bläst alles vor sich weg; danach lädt die Düse nach.
##   Notschott: Ein Hebel am Schott fährt die Platte für ein paar Sekunden herunter.
## Was eine Wetterwache, Wetterlampe oder Kammer damit macht, steht in wetterwache.gd und wetterlampe.gd.

const SPERRE := 11.0          ## in diesem Umkreis um einen Sperrpunkt steigt kein Zombie ein …
const SPERRE_NAH := 9.0       ## … Sperrpunkt ist jedes offene Schott, das höchstens so weit vom Spieler steht
const LAMPE_WEITE := 9.0      ## so weit hinter der Tür zählt die Wetterlampe
const LAMPE_HOEHE := 3.0      ## nur Zombies auf ungefähr derselben Höhe
const LAMPE_TAKT := 0.25      ## so oft zählt sie neu, solange jemand in der Nähe ist
const LAMPE_WACH := 16.0      ## so nah muss ein Spieler sein, damit sie überhaupt zählt
const GELB := 1               ## ab so vielen Zombies gelb …
const ROT := 3                ## … ab so vielen rot
const DUESE_WEITE := 5.0      ## Reichweite der Wetterdüse vor dem Schott
const DUESE_TEMPO := 24.0     ## Anfangstempo des Luftstoßes (m/s): klingt schnell ab, etwa 3,5 m weit
const DUESE_STARRE := 1.1     ## danach stehen sie so lange benommen
const DUESE_PAUSE := 45.0     ## so lange lädt die Düse nach
const NOTSCHOTT_DAUER := 10.0 ## so lange bleibt das Notschott unten …
const NOTSCHOTT_PAUSE := 60.0 ## … und so lange lädt der Hebel danach
const ANKUNFT_WEITE := 5.0    ## Druckstoß beim Ankommen aus einer Schleuse (Schwarzmarkt, Resonanzsprung)
const ANKUNFT_PAUSE := 30.0   ## so lange lädt der Druckstoß an einem Ankunftsort nach
const KAMMER_PAUSE := 30.0    ## so lange lädt der Druckstoß einer Kammertür nach
const SPRUNG_NAH := 5.0       ## wer so nah an einer Station des Resonanzsprungs steht, sperrt ihr Ziel für Einstiege
const SCHIRM_WEITE := 12.0    ## so weit um den Ankunftsort zeigt der Spähschirm

const FARBEN := [Color(0.25, 1.0, 0.45), Color(1.0, 0.72, 0.15), Color(1.0, 0.16, 0.08)]


## Liegt der Ort im Sperrkreis eines der Sperrpunkte?
static func gesperrt(ort: Vector3, sperrpunkte: Array[Vector3], weite := SPERRE) -> bool:
	for p in sperrpunkte:
		if Vector2(ort.x - p.x, ort.z - p.z).length() < weite and absf(ort.y - p.y) < LAMPE_HOEHE * 2.0:
			return true
	return false


## Nimmt aus den Kandidaten (Einträge mit Ort unter "ort") alle im Sperrkreis heraus. Bleibt keiner übrig, gelten alle:
## lieber ein Zombie am falschen Ort als gar keine Welle.
static func auswahl(kandidaten: Array, sperrpunkte: Array[Vector3]) -> Array:
	if sperrpunkte.is_empty():
		return kandidaten
	var frei := kandidaten.filter(func(k: Dictionary) -> bool: return not gesperrt(k.ort, sperrpunkte))
	return frei if not frei.is_empty() else kandidaten


## Steht ort im Zählbereich: höchstens weite (waagrecht) von mitte, ungefähr gleiche Höhe und, wenn normale gesetzt ist,
## auf der Seite, in die sie zeigt (mindestens 0,2 m vor der Türebene).
static func im_bereich(ort: Vector3, mitte: Vector3, weite: float, normale := Vector3.ZERO) -> bool:
	var d := ort - mitte
	if absf(d.y) > LAMPE_HOEHE or Vector2(d.x, d.z).length() > weite:
		return false
	return normale == Vector3.ZERO or d.dot(normale) > 0.2


## Wie viele der Orte liegen im Zählbereich?
static func zaehlen(orte: Array, mitte: Vector3, weite: float, normale := Vector3.ZERO) -> int:
	var n := 0
	for o: Vector3 in orte:
		if im_bereich(o, mitte, weite, normale):
			n += 1
	return n


## 0 = grün (frei), 1 = gelb, 2 = rot
static func stufe(anzahl: int) -> int:
	if anzahl >= ROT:
		return 2
	return 1 if anzahl >= GELB else 0


static func farbe(anzahl: int) -> Color:
	return FARBEN[stufe(anzahl)]


## Auf welcher Seite einer Türebene steht ort (+1 vorne in Richtung normale, -1 hinten, 0 in der Tür)?
static func seite(ort: Vector3, mitte: Vector3, normale: Vector3, rand := 0.35) -> int:
	var d := (ort - mitte).dot(normale)
	if d > rand:
		return 1
	return -1 if d < -rand else 0


## Ort eines Zombies auf dem Spähschirm: -1..1 je Achse, Norden (-Z) oben. Außerhalb von weite: Vector2.INF.
static func schirm_punkt(ort: Vector3, mitte: Vector3, weite := SCHIRM_WEITE) -> Vector2:
	var d := Vector2(ort.x - mitte.x, ort.z - mitte.z) / weite
	if d.length() > 1.0 or absf(ort.y - mitte.y) > LAMPE_HOEHE:
		return Vector2.INF
	return d
