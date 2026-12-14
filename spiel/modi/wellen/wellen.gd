class_name Wellen
extends RefCounted
## Zahlen des Wellen-Modus: wie viele Zombies kommen, wie zäh und wie schnell sie sind, wie dicht sie nachrücken.
## Drei Phasen (Plan Langzeitspaß): Anfahren (Welle 1–7: viele, flott, wenig Leben), Horde (8–14: die Gänge sind voll,
## Renner knapp über dem Gehtempo des Spielers), Elite (ab 15). Druck kommt aus der Menge, nicht aus zähen Zombies.
## Reine Rechenlogik ohne Szene, headless getestet.

enum Stufe { LEICHT, NORMAL, SCHWER }
enum Gang { SCHLURFEN, TRABEN, RENNEN }
enum Phase { ANFAHREN, HORDE, ELITE }

const STUFEN_NAMEN := ["Leicht", "Normal", "Schwer"]
const LEBEN_FAKTOR := [0.7, 1.0, 1.3]          ## laut Bauplan: Gegnerleben je Stufe
const SCHADEN_FAKTOR := [0.5, 1.0, 1.5]        ## laut Bauplan: Gegnerschaden je Stufe
const TEMPO_VERSATZ := [-3, 0, 2]              ## Leicht beschleunigt drei Wellen später, Schwer zwei früher
const PHASEN_NAMEN := ["Anfahren", "Horde", "Elite"]
const HORDE_AB := 8
const ELITE_AB := 15
const MAX_GLEICHZEITIG := [16, 20, 24]         ## ohne Welle gefragt (Run, Geschichte): wie bisher
## Gleichzeitig lebende Zombies auf Normal je Phase; Leicht und Schwer MAX_VERSATZ dazu.
const MAX_PHASE := [28, 40, 40]
const MAX_VERSATZ := [-6, 0, 6]
const ANZAHL := [8, 11, 14, 18, 22, 26, 30]   ## Anfahren
const ANZAHL_HORDE := 6                        ## Horde: je Welle so viele mehr (Welle 14: 72) …
const ANZAHL_ELITE := 4                        ## … ab der Elite nur noch so viele (dafür kommen Elite-Zombies dazu)
const LEBEN_ERSTE := 60.0                      ## Welle 1 auf Normal …
const LEBEN_JE_WELLE := 18.0                   ## … bis Welle 10 je Welle so viel mehr (Welle 10: 222, früher 285) …
const LEBEN_WACHSTUM := 1.06                   ## … danach je Welle mal so viel (Welle 20: 398, früher 615)
## Elite (gegner/, Paket 6 des Plans): Anteil der Welle ab ELITE_AB, wächst je Welle bis ELITE_HOECHSTENS.
const ELITE_ANTEIL := 0.04
const ELITE_JE_WELLE := 0.01
const ELITE_HOECHSTENS := 0.12
const ELITE_LEBEN := 3.0
const SCHADEN_GRUND := 40.0                    ## ein Schlag auf Normal; 100 Leben = drei Schläge
const PAUSE_ERSTE := 6.0
const PAUSE := 12.0                             ## Zeit zum Kaufen
## Bandbreite der Geschwindigkeit je Gangart in m/s (Spieler: gehen 4,5, sprinten 7)
const TEMPO := [Vector2(1.3, 1.9), Vector2(2.6, 3.3), Vector2(4.0, 4.6)]
const TEMPO_HORDE := Vector2(4.7, 5.3)         ## Renner ab der Horde: über dem Gehtempo, nur Sprinten rettet noch
## Bosswellen (gegner/boss/bosse.gd): ab BOSS_AB jede BOSS_ALLE-te Welle kommt der Boss der Etage, dazu nur dieser
## Anteil der üblichen Zombies.
const BOSS_AB := 5
const BOSS_ALLE := 5
const BOSS_ANTEIL := 0.5
const ZWISCHEN_VOR := 2       ## so viele Wellen vor der Bosswelle kommt der kleine Boss der Kristallgrube


static func anzahl(welle: int) -> int:
	if welle < 1:
		return 0
	if welle <= ANZAHL.size():
		return ANZAHL[welle - 1]
	var horde := mini(welle, ELITE_AB - 1) - ANZAHL.size()
	return ANZAHL[-1] + ANZAHL_HORDE * horde + ANZAHL_ELITE * maxi(welle - (ELITE_AB - 1), 0)


## Anteil der Elite-Zombies an einer Welle (0 vor ELITE_AB).
static func elite_anteil(welle: int) -> float:
	if welle < ELITE_AB:
		return 0.0
	return minf(ELITE_ANTEIL + ELITE_JE_WELLE * (welle - ELITE_AB), ELITE_HOECHSTENS)


static func phase(welle: int) -> int:
	if welle >= ELITE_AB:
		return Phase.ELITE
	return Phase.HORDE if welle >= HORDE_AB else Phase.ANFAHREN


static func ist_bosswelle(welle: int) -> bool:
	return welle >= BOSS_AB and (welle - BOSS_AB) % BOSS_ALLE == 0


## Zwischenwelle: zwei Wellen vor jeder Bosswelle (3, 8, 13 …) führt in der Kristallgrube ein Schichtführer die Welle an.
static func ist_zwischenwelle(welle: int) -> bool:
	return welle >= BOSS_AB - ZWISCHEN_VOR and (welle - (BOSS_AB - ZWISCHEN_VOR)) % BOSS_ALLE == 0


## Die wievielte Bosswelle das ist (1, 2, …); 0 vor der ersten.
static func bossnummer(welle: int) -> int:
	if welle < BOSS_AB:
		return 0
	return floori(float(welle - BOSS_AB) / BOSS_ALLE) + 1


## Zombies einer Welle ohne den Boss: in Bosswellen weniger, damit der Boss Platz hat.
static func anzahl_mit_boss(welle: int) -> int:
	var n := anzahl(welle)
	return ceili(n * BOSS_ANTEIL) if ist_bosswelle(welle) else n


## Leben eines normalen Zombies. Welle 1 und 2 fallen auf Normal mit einem Kopfschuss der Dienstpistole (85).
static func leben(welle: int, stufe: int) -> float:
	var w := maxi(welle, 1)
	var basis := LEBEN_ERSTE + LEBEN_JE_WELLE * (mini(w, 10) - 1)
	if w > 10:
		basis *= pow(LEBEN_WACHSTUM, w - 10)
	return roundf(basis * LEBEN_FAKTOR[stufe])


static func schaden(stufe: int) -> float:
	return SCHADEN_GRUND * SCHADEN_FAKTOR[stufe]


## Anteile der Gangarten (x schlurfen, y traben, z rennen), Summe 1.
static func anteile(welle: int, stufe: int = Stufe.NORMAL) -> Vector3:
	var w: int = welle + TEMPO_VERSATZ[stufe]
	if w <= 0:
		return Vector3(1, 0, 0)       # nur noch auf Leicht: reines Schlurfen
	if w <= 3:
		return Vector3(0.6, 0.4, 0)
	if w <= 5:
		return Vector3(0.4, 0.45, 0.15)
	if w < HORDE_AB:
		return Vector3(0.25, 0.5, 0.25)
	if w < ELITE_AB:
		return Vector3(0.1, 0.4, 0.5)
	return Vector3(0.05, 0.35, 0.6)


## Gangart für einen Wurf zwischen 0 und 1.
static func gang(welle: int, stufe: int, wurf: float) -> int:
	var a := anteile(welle, stufe)
	if wurf < a.x:
		return Gang.SCHLURFEN
	if wurf < a.x + a.y:
		return Gang.TRABEN
	return Gang.RENNEN


## welle: ab der Horde rennen die Renner schneller (ohne Welle gefragt: die Grundwerte).
static func tempo(gangart: int, wurf: float, welle := 0) -> float:
	var bereich: Vector2 = TEMPO[gangart]
	if gangart == Gang.RENNEN and welle >= HORDE_AB:
		bereich = TEMPO_HORDE
	return lerpf(bereich.x, bereich.y, clampf(wurf, 0.0, 1.0))


## Sekunden zwischen zwei Zombies einer Welle.
static func abstand(welle: int) -> float:
	return maxf(0.35, 1.6 - 0.13 * (maxi(welle, 1) - 1))


## Wie viele Zombies gleichzeitig leben dürfen: mit Welle nach der Phase, ohne Welle der alte feste Wert.
static func max_gleichzeitig(stufe: int, welle := 0) -> int:
	if welle <= 0:
		return MAX_GLEICHZEITIG[stufe]
	return MAX_PHASE[phase(welle)] + MAX_VERSATZ[stufe]
