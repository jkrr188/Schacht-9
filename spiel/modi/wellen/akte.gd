class_name Akte
extends RefCounted
## Akte der Zechenkolonie (doku/kolonie.md), Zahlen und Regeln ohne Szene: Eine Partie hat vier Akte (Schichten) zu je
## fünf Wellen, danach geht es endlos weiter. Jeder Akt endet mit der Bosswelle (Wellen.ist_bosswelle) und einem
## Schichtwechsel in Bajos Börse (maps/bunker/kolonie/schichtwechsel.gd): Bajo läutet, alle müssen hinein, er macht dicht.
## Drinnen: Umschmelzen (Stufen auf eine andere Waffe), eine Umbaukarte für den nächsten Akt, dann geht das Tor auf und
## die Kolonie steht in neuer Gestalt da (Armory eine Mk höher, Kristall bricht durch, die Kneipe brennt …).

const WELLEN_JE_AKT := 5
const NAMEN := ["Frühschicht", "Mittagsschicht", "Nachtschicht", "Ewige Schicht"]
const ROEMISCH := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
const EINLASS := 30.0          ## so lange läutet Bajo, dann holt er alle mit dem Lastenaufzug herein
const RUHE_MAX := 120.0        ## höchstens so lange bleibt das Tor zu (ohne „bereit“)
const PAUSE_DANACH := 12.0     ## nach dem Öffnen bis zur ersten Welle des neuen Akts
const SCHMELZ_REST := 0.8      ## so viel der Rohkristalle einer Waffe geht beim Umschmelzen auf die neue über
const ANGEBOTE := 3            ## so viele Waffen liegen neben der Schmelze
## Höchste Stufe, die das Rüstwerk im Akt (1 …) verkauft: im ersten nur das Stimmwerk der Armory (I–III).
const RUESTWERK_BIS := [3, 7, 10]

## Umbaukarten: jede bringt einen Segen und einen Fluch für den ganzen nächsten Akt (Faktoren, 1 = unverändert).
## punkte: Punkte je Treffer/Kill · funde: Chance auf Rohkristalle · anzahl: Zombies je Welle · leben, tempo: der Zombies ·
## traum: wie oft falsche Räume kommen (Umbau) · traumlohn: Rohkristalle fürs Aufwachen · pause: Wellenpause · boss: Leben des Akt-Bosses · bosskern: Bosskerne obendrauf, wenn er fällt
const KARTEN := {
	"lohntag": {"titel": "Lohntag", "segen": "Punkte × 1,5", "fluch": "20 % mehr Zombies", "punkte": 1.5, "anzahl": 1.2},
	"akkord": {"titel": "Akkord", "segen": "Rohkristalle × 1,3", "fluch": "halbe Pausen, flinkere Zombies",
		"funde": 1.3, "pause": 0.5, "tempo": 1.1},
	"kristallfieber": {"titel": "Kristallfieber", "segen": "Rohkristalle × 1,6", "fluch": "Zombies 25 % zäher",
		"funde": 1.6, "leben": 1.25},
	"doppelschicht": {"titel": "Doppelschicht", "segen": "Akt-Boss: ein Bosskern mehr",
		"fluch": "Akt-Boss doppelt so zäh", "boss": 2.0, "bosskern": 1},
	"kurzarbeit": {"titel": "Kurzarbeit", "segen": "20 % weniger Zombies", "fluch": "Punkte × 0,75", "anzahl": 0.8, "punkte": 0.75},
	"hetze": {"titel": "Hetze", "segen": "Punkte × 1,3 · Rohkristalle × 1,2", "fluch": "Zombies 20 % schneller",
		"punkte": 1.3, "funde": 1.2, "tempo": 1.2},
	"schlafwandler": {"titel": "Schlafwandler", "segen": "Aufwachen bringt doppelten Lohn", "fluch": "falsche Räume doppelt so oft",
		"traumlohn": 2.0, "traum": 2.0},
	"grossandrang": {"titel": "Großandrang", "segen": "Zombies 30 % schwächer", "fluch": "40 % mehr Zombies", "leben": 0.7, "anzahl": 1.4},
	"brotzeit": {"titel": "Brotzeit", "segen": "doppelt so lange Pausen", "fluch": "Rohkristalle × 0,8", "pause": 2.0, "funde": 0.8},
}

## Schichtbefehle: Zu Beginn jeder Partie würfelt die Kolonie einen Befehl, der für die ganze Partie gilt (Faktoren wie bei
## den Karten, dazu Besonderes): vorziehen = Gruppen des Wandels kommen einen Akt früher (brand: die Kneipe brennt schon in
## Akt I; kristall: Kristall bricht einen Akt früher durch) · netz: Spannung im Netz · schmelze_voll: Umschmelzen ohne Verlust.
const BEFEHLE := {
	"grubenbrand": {"titel": "Grubenbrand", "segen": "Rohkristalle × 1,25", "fluch": "die Kneipe brennt schon in Akt I",
		"funde": 1.25, "vorziehen": ["brand"]},
	"kristallflut": {"titel": "Kristallflut", "segen": "Rohkristalle × 1,4", "fluch": "Kristall einen Akt früher · Zombies 15 % zäher",
		"funde": 1.4, "leben": 1.15, "vorziehen": ["kristall"]},
	"stromsperre": {"titel": "Stromsperre", "segen": "Punkte × 1,25 · im Dunkeln sieht man dich schlechter",
		"fluch": "das Netz gibt nur 30 %", "punkte": 1.25, "netz": 0.3},
	"akkord": {"titel": "Akkordschicht", "segen": "Punkte × 1,2 · Rohkristalle × 1,2", "fluch": "25 % mehr Zombies",
		"punkte": 1.2, "funde": 1.2, "anzahl": 1.25},
	"schmelze": {"titel": "Heiße Schmelze", "segen": "Umschmelzen ohne Verlust", "fluch": "Zombies 10 % schneller",
		"tempo": 1.1, "schmelze_voll": true},
	"sonderschicht": {"titel": "Sonderschicht", "segen": "jeder Akt-Boss: ein Bosskern mehr", "fluch": "Akt-Bosse 50 % zäher",
		"boss": 1.5, "bosskern": 1},
	"wechselschicht": {"titel": "Wechselschicht", "segen": "Rohkristalle × 1,2", "fluch": "Räume tauschen jede Welle",
		"funde": 1.2, "tausch": true},
	"albtraum": {"titel": "Albtraumschicht", "segen": "Aufwachen bringt 50 % mehr Lohn", "fluch": "falsche Räume dreimal so oft",
		"traumlohn": 1.5, "traum": 3.0},
}


## Akt (1 …) zu einer Welle; Welle 0 (vor dem Start) gehört zum ersten.
static func akt_von(welle: int) -> int:
	return maxi(0, welle - 1) / WELLEN_JE_AKT + 1


## Endet mit dieser Welle ein Akt (die Bosswelle)?
static func ist_aktende(welle: int) -> bool:
	return welle > 0 and welle % WELLEN_JE_AKT == 0


static func name_von(akt: int) -> String:
	return NAMEN[clampi(akt, 1, NAMEN.size()) - 1]


static func roemisch(akt: int) -> String:
	return ROEMISCH[clampi(akt, 1, ROEMISCH.size()) - 1]


## Mk der Armory im Akt: I, II, ab dem dritten Akt III.
static func mk(akt: int) -> int:
	return clampi(akt, 1, 3)


## Höchste Stufe, die das Rüstwerk in diesem Akt verkauft.
static func ruestwerk_bis(akt: int) -> int:
	return int(RUESTWERK_BIS[clampi(akt, 1, RUESTWERK_BIS.size()) - 1])


## Stufe nach dem Umschmelzen: die höchste, deren Rohkristalle in SCHMELZ_REST der bisherigen passen (Stufe X → IX).
static func umschmelzen(stufe: int) -> int:
	var budget := Waffenleiter.kristalle_bis(stufe) * SCHMELZ_REST
	var neu := 0
	while neu < stufe and Waffenleiter.kristalle_bis(neu + 1) <= budget + 0.001:
		neu += 1
	return neu


## Drei verschiedene Umbaukarten für den nächsten Akt, nur aus den freigespielten (Herausforderungen.freie).
static func karten_ziehen(zufall: RandomNumberGenerator, frei := KARTEN.keys()) -> Array[String]:
	var alle: Array = frei.duplicate()
	var gezogen: Array[String] = []
	while gezogen.size() < 3 and not alle.is_empty():
		gezogen.append(String(alle.pop_at(zufall.randi_range(0, alle.size() - 1))))
	return gezogen


## Faktor einer Wirkung der Karte (1 = unverändert, ohne Karte auch 1).
static func faktor(karte: String, wirkung: String) -> float:
	return float(KARTEN.get(karte, {}).get(wirkung, 1.0))


## Faktor aus Umbaukarte und Schichtbefehl zusammen.
static func faktor_mit(karte: String, befehl: String, wirkung: String) -> float:
	return faktor(karte, wirkung) * float(BEFEHLE.get(befehl, {}).get(wirkung, 1.0))


## Bosskerne obendrauf, wenn der Akt-Boss fällt (Karte und Befehl).
static func bosskerne(karte: String, befehl: String) -> int:
	return int(KARTEN.get(karte, {}).get("bosskern", 0)) + int(BEFEHLE.get(befehl, {}).get("bosskern", 0))


## Schichtbefehl der Partie würfeln, nur aus den freigespielten.
static func befehl_ziehen(zufall: RandomNumberGenerator, frei := BEFEHLE.keys()) -> String:
	return String(frei[zufall.randi_range(0, frei.size() - 1)])


## Waffen für die Schmelze: ANGEBOTE verschiedene, nicht die in der Hand.
static func angebote(zufall: RandomNumberGenerator, ohne: Array) -> Array[String]:
	var alle: Array = (Arsenal.ALLE + Arsenal.ROHRPOST).filter(func(k: String): return not k in ohne)
	var liste: Array[String] = []
	while liste.size() < ANGEBOTE and not alle.is_empty():
		liste.append(String(alle.pop_at(zufall.randi_range(0, alle.size() - 1))))
	return liste
