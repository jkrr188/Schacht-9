class_name Geisterschicht
extends RefCounted
## Gruselmodus „Geisterschicht“ (Hauptmenü): Wellen im Bunker, aber das Licht ist tot. Man hat nur die Kopflampe, und
## deren Licht sehen die Zombies von weitem. Hier steht die Rechenlogik ohne Szene: Akku und Kurbel der Lampe, wie
## sie flackert, wann der Strom ausfällt und es spukt, was an den Zombies anders ist und der Zuschlag an Kernsplittern.
## Die Regie dazu ist Geisterregie (geisterregie.gd), die Lampe Kopflampe (kopflampe.gd).

# --- Kopflampe ---------------------------------------------------------------------------------
const AKKU_VOLL := 100.0
const VERBRAUCH := 0.75         ## Prozent je Sekunde, solange sie brennt (voll: gut zwei Minuten)
const KURBELN := 10.0           ## Prozent je Sekunde am Dynamo
const KURBEL_LAERM := 9.0       ## so weit hören Zombies das Surren der Kurbel (m)
const SCHWACH := 22.0           ## darunter wird das Licht trüb und flackert
const TRUEB := 0.3              ## so hell ist die Lampe kurz vor leer
const AKKU_FUND := 45.0         ## so viel bringt ein Ersatzakku
const AKKU_CHANCE := 0.16       ## so oft lässt ein toter Zombie einen fallen
const EIGENLICHT := 0.9         ## so viel Licht macht eine volle Lampe für die Zombies aus (Tarnung, wie gemessenes Licht)
const NAH_FLACKERN := 7.5       ## ist ein Zombie näher, flackert die Lampe: eine Warnung, wenn man ihn nicht sieht

# --- Strom und Spuk ----------------------------------------------------------------------------
const SPANNUNG := 0.6           ## nach dem Einschalten läuft das Netz nur mit so viel Spannung
const AUSFALL_ERSTER := Vector2(35.0, 60.0)    ## Sekunden nach dem Einschalten bis zum ersten Stromausfall
const AUSFALL_ABSTAND := Vector2(60.0, 110.0)  ## danach zwischen zwei Ausfällen
const AUSFALL_DAUER := Vector2(11.0, 17.0)     ## so lange ist es dunkel
const BLITZ := 0.55             ## nach diesem Anteil des Ausfalls zuckt das Netz einmal auf (zeigt, wer schon da ist)
const NOTLICHT := 0.45          ## Notlicht brennt nur noch so hell
const GRUNDLICHT := 0.15        ## Anteil des Umgebungslichts
const NEBEL := 0.034            ## dichterer Staub in der Luft: Lichtkegel stehen darin
const SPUK_ABSTAND := Vector2(26.0, 52.0)      ## Sekunden zwischen zwei Spukereignissen der Regie
const SCHEMEN_ABSTAND := Vector2(65.0, 120.0)  ## … und zwischen zwei Erscheinungen
const SCHEMEN_ERSTER := 40.0    ## frühestens dann erscheint sie zum ersten Mal
const SPUK_PAUSEN := 0.4        ## die Schreckmomente der Map (Spuk) kommen so viel öfter
const SPUK_ARTEN := ["schritte", "klopfen", "fluestern", "heulen", "radio", "lampe"]

# --- Zombies -----------------------------------------------------------------------------------
const SCHADEN := 1.3            ## sie schlagen härter zu …
const TEMPO := 1.12             ## … sind etwas schneller …
const STIMME := 0.3             ## … und rufen seltener und leiser (Zombie.stimme)
const SPLITTER_BONUS := 0.5     ## Zuschlag auf die Kernsplitter einer Partie


## Ladestand nach sekunden: die Lampe zehrt, die Kurbel lädt. verbrauch < 1: sparsamer (Anzugmodul Kopflampe).
static func akku_nach(stand: float, sekunden: float, an: bool, kurbelt: bool, verbrauch := 1.0) -> float:
	var s := stand
	if kurbelt:
		s += KURBELN * sekunden
	if an:
		s -= VERBRAUCH * verbrauch * sekunden
	return clampf(s, 0.0, AKKU_VOLL)


## Helligkeit 0 … 1 nach Ladestand: voll bis SCHWACH, darunter immer trüber, leer aus.
static func helligkeit(stand: float) -> float:
	if stand <= 0.0:
		return 0.0
	if stand >= SCHWACH:
		return 1.0
	return lerpf(TRUEB, 1.0, stand / SCHWACH)


## Wie oft je Sekunde die Lampe zuckt: bei schwachem Akku und wenn ein Zombie nah ist (naechster in Metern).
static func flacker_rate(stand: float, naechster: float) -> float:
	var r := 0.0
	if stand > 0.0 and stand < SCHWACH:
		r += 1.6 * (1.0 - stand / SCHWACH)
	if naechster < NAH_FLACKERN:
		r += 2.6 * (1.0 - naechster / NAH_FLACKERN)
	return r


## Licht, das die Lampe für die Zombies ausmacht (kommt zum gemessenen Licht am Spieler, Spieler.eigenlicht).
static func eigenlicht(an: bool, stand: float) -> float:
	return EIGENLICHT * helligkeit(stand) if an else 0.0


## Werte eines Zombies der Geisterschicht (nach Welle und Spezialgegner): härter, schneller, leiser.
static func zombie_werte(werte: Dictionary) -> Dictionary:
	var w := werte.duplicate()
	w["schaden"] = float(w.get("schaden", Wellen.SCHADEN_GRUND)) * SCHADEN
	w["tempo"] = float(w.get("tempo", 1.2)) * TEMPO
	w["stimme"] = STIMME
	return w


static func splitter_bonus(menge: int) -> int:
	return roundi(maxi(menge, 0) * SPLITTER_BONUS)


## Render-Ebenen, die die Kopflampe im Bereich ausleuchtet: der Bereich selbst und seine Nachbarn auf derselben Etage
## (sonst schiene das Licht ohne Schatten durch die Wände, siehe Bunker.ebene_von).
static func lampen_ebenen(bereich: int) -> int:
	if bereich < 0:
		return 0
	var maske := Bunker.ebene_von(bereich)
	var etage := BunkerPlan.etage_des_bereichs(bereich)
	for n: int in BunkerPlan.NACHBARN.get(bereich, []):
		if BunkerPlan.etage_des_bereichs(n) == etage:
			maske |= Bunker.ebene_von(n)
	return maske
