class_name Bahnwerte
extends RefCounted
## Zahlen und Rechenlogik der Grubenbahn, ohne Szene (Tests in test_logik.gd). Die Bahn beginnt als laute
## Handdraisine und wird am Kran im Lokschuppen ausgebaut; jeder Ausbau ist einzeln zu haben.
## Alle Werte sind geschätzt und warten aufs Probespielen.

## Fahrstufen: Der Fahrhebel hat je Richtung RASTEN Rasten (0 = Halt) und bleibt stehen, wo man ihn hinstellt.
## STUFEN[n] ist der Anteil der Höchstfahrt auf Raste ±n (Schrittfahrt, halbe, Dreiviertel-, volle Fahrt).
const RASTEN := 4
const STUFEN := [0.0, 0.25, 0.5, 0.75, 1.0]
const STUFEN_NAMEN := ["Halt", "Schritt", "Halbe Fahrt", "Dreiviertel", "Volle Fahrt"]

const TEMPO_HAND := 4.6           ## m/s, Handdraisine (etwa Gehtempo, aber man kann dabei schießen)
const TEMPO_AKKU := 8.6           ## m/s, mit Akkuantrieb (schneller als der Sprint)
const ANZUG_HAND := 1.5           ## m/s² beim Beschleunigen
const ANZUG_AKKU := 3.0
const BREMSE := 5.5               ## m/s² auf Halt oder gegen die Fahrtrichtung
const ROLLEN := 0.55              ## m/s², so rollt die Draisine aus, wenn niemand pumpt
const LAERM_HAND := 17.0          ## Hörweite in m bei voller Fahrt (Quietschen und Klappern)
const LAERM_AKKU := 10.0          ## der Akkuantrieb summt nur
const LAERM_TAKT := 0.6           ## s zwischen zwei Lärmmeldungen

const RAMM_AB := 1.2              ## m/s: Darunter rammt die Bahn nicht, sie bleibt vor jedem Hindernis stehen
const RAMM_PAUSE := 0.8           ## s, bis derselbe Gegner wieder gerammt werden kann
const SPIELER_SCHADEN_MAX := 30.0

## Zahnradrampe: Auf der Zahnstange greift ein Zahnrad, die Bahn fährt dort langsamer und rollt nie von selbst.
const ZAHN_TEMPO := 3.4           ## m/s, Höchstfahrt mit Akku auf der Zahnstange
const ZAHN_HAND := 0.6            ## Anteil von ZAHN_TEMPO, wenn man die Handdraisine die Rampe hinaufpumpt

## Ausbau am Kran: Kennung → Name, Preis und was er bringt (Reihenfolge der Anzeige).
const AUSBAU := {
	"akku": {"name": "Akkuantrieb", "preis": 2500, "text": "Fährt von selbst, fast doppelt so schnell und viel leiser"},
	"pflug": {"name": "Schienenräumer", "preis": 2000, "text": "Räumt Zombies vom Gleis, ohne Fahrt zu verlieren"},
	"licht": {"name": "Scheinwerfer", "preis": 1000, "text": "Leuchtet weit voraus in Fahrtrichtung"},
	"geschuetz": {"name": "Bordgeschütz", "preis": 4500, "text": "Schweres Geschütz am Schützenplatz, ohne Munition, wird heiß"},
}
const REIHENFOLGE := ["akku", "pflug", "licht", "geschuetz"]

## Bordgeschütz
const GESCHUETZ_SCHADEN := 70.0
const GESCHUETZ_RATE := 9.0       ## Schuss je Sekunde
const GESCHUETZ_HITZE := 0.034    ## je Schuss (voll bei 1)
const GESCHUETZ_KUEHLEN := 0.3    ## je Sekunde, sobald man kurz nicht schießt
const GESCHUETZ_PAUSE := 0.35     ## s ohne Schuss, bis es abkühlt
const GESCHUETZ_FREI := 0.4       ## überhitzt: erst unter dieser Hitze schießt es wieder
const GESCHUETZ_STREUUNG := 1.1   ## Grad


## Höchstfahrt je nach Ausbau.
static func hoechstfahrt(akku: bool) -> float:
	return TEMPO_AKKU if akku else TEMPO_HAND


## Zieltempo für eine Raste des Fahrhebels (mit Vorzeichen).
static func zieltempo(raste: int, akku: bool) -> float:
	raste = clampi(raste, -RASTEN, RASTEN)
	if raste == 0:
		return 0.0
	return signf(raste) * hoechstfahrt(akku) * float(STUFEN[absi(raste)])


## Name der Fahrstufe (für die Anzeige), ohne Richtung.
static func stufe_name(raste: int) -> String:
	return STUFEN_NAMEN[clampi(absi(raste), 0, RASTEN)]


## Höchstfahrt auf der Zahnstange (der Betrag, auf den die Fahrt dort begrenzt wird).
static func zahn_tempo(akku: bool) -> float:
	return ZAHN_TEMPO * (1.0 if akku else ZAHN_HAND)


## Tempo nach dt Sekunden. angetrieben: Der Antrieb arbeitet (Akku, oder jemand steht am Fahrerplatz und pumpt);
## sonst rollt die Bahn aus, wohin auch immer der Hebel zeigt.
## faktor: mal der Höchstfahrt (Schicht: Schnellgang).
## zahn: Die Bahn steht auf der Zahnstange (Zahnradrampe): Fahrt höchstens zahn_tempo, ohne Antrieb hält das Zahnrad
## sie fest, statt sie ausrollen zu lassen.
static func tempo_neu(tempo: float, raste: int, akku: bool, angetrieben: bool, dt: float, faktor := 1.0, zahn := false) -> float:
	if not angetrieben:
		return move_toward(tempo, 0.0, (BREMSE if raste == 0 or zahn else ROLLEN) * dt)
	var ziel := zieltempo(raste, akku) * faktor
	if zahn:
		ziel = clampf(ziel, -zahn_tempo(akku), zahn_tempo(akku))
	var bremst := ziel == 0.0 or (tempo != 0.0 and signf(ziel) != signf(tempo)) or absf(ziel) < absf(tempo)
	var rate := BREMSE if bremst else (ANZUG_AKKU if akku else ANZUG_HAND)
	return move_toward(tempo, ziel, rate * dt)


## Hörweite des Fahrgeräuschs beim Tempo (Betrag).
static func laerm(tempo: float, akku: bool) -> float:
	var anteil := clampf(absf(tempo) / hoechstfahrt(akku), 0.0, 1.0)
	if anteil < 0.08:
		return 0.0
	return lerpf(0.45, 1.0, anteil) * (LAERM_AKKU if akku else LAERM_HAND)


## Die Bahn trifft einen Gegner. tempo = Betrag der Fahrt, schwer = Boss oder großer Gegner.
## Rückgabe: schaden; faktor (damit wird die Fahrt malgenommen); halt (die Bahn bleibt stehen, der Gegner versperrt den Weg).
static func rammen(tempo: float, pflug: bool, schwer: bool) -> Dictionary:
	tempo = absf(tempo)
	if tempo < RAMM_AB:
		# Schrittfahrt: Der Räumer schiebt beiseite, ohne ihn bleibt man stehen
		return {"schaden": 0.0, "faktor": 1.0 if pflug and not schwer else 0.0, "halt": not pflug or schwer}
	if pflug:
		var schaden := 150.0 + 110.0 * tempo
		return {"schaden": schaden, "faktor": 0.0 if schwer else 0.92, "halt": schwer}
	return {"schaden": 30.0 + 25.0 * tempo, "faktor": 0.0 if schwer else 0.45, "halt": schwer}


## Schaden für einen Spieler, den die Bahn erfasst (er wird beiseite gestoßen).
static func spieler_schaden(tempo: float) -> float:
	tempo = absf(tempo)
	if tempo < RAMM_AB:
		return 0.0
	return minf(6.0 + 3.0 * tempo, SPIELER_SCHADEN_MAX)


## Hitze des Bordgeschützes nach dt Sekunden. seit_schuss = Zeit seit dem letzten Schuss.
static func hitze_neu(hitze: float, seit_schuss: float, dt: float) -> float:
	if seit_schuss < GESCHUETZ_PAUSE:
		return hitze
	return maxf(hitze - GESCHUETZ_KUEHLEN * dt, 0.0)


## Preis eines Ausbaus (0, wenn es ihn nicht gibt). nachlass: Anteil, den eine Marke erlässt (0–1).
static func preis(kennung: String, nachlass := 0.0) -> int:
	if not AUSBAU.has(kennung):
		return 0
	return int(roundf(float(AUSBAU[kennung].preis) * (1.0 - clampf(nachlass, 0.0, 0.9)) / 50.0)) * 50
