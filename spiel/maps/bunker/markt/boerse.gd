class_name Boerse
extends RefCounted
## Tiefe Börse: Zahlen und Regeln ohne Szene (Tests in tests/test_logik.gd, teste_boerse). Der Schwarzmarkt liegt im
## alten Wetterschacht über der Hängebank (maps/bunker/markt/boersenbau.gd).
##
## Tor-Uhr: Das Tor hält TOR_ZEIT Sekunden Spielzeit je Welle. Die Uhr läuft nur, solange jemand in der Halle steht;
## unten sammelt sich in der Zeit die Horde am Ankunftsort. Ist sie abgelaufen, wirft Bajo alle hinaus und das Tor
## bleibt bis zur nächsten Welle zu. Wer an einem Spieltisch im Saal sitzt, hat Ruhe: Solange steht die Uhr (draußen
## wartet die Horde trotzdem), und wer aufsteht, hat danach noch mindestens TOR_NACH_TISCH Sekunden.

const TOR_ZEIT := 240.0
const TOR_WARNUNGEN := [60, 30, 10]    ## bei so vielen Sekunden Rest meldet sich die Uhr
const TOR_NACH_TISCH := 45.0           ## so viel Zeit bleibt nach dem Aufstehen vom Spieltisch mindestens


## Rest der Tor-Uhr nach einem Schritt: Am Spieltisch steht sie, wer gerade aufgestanden ist, hat mindestens
## TOR_NACH_TISCH Sekunden (aber nie mehr als vorher, wenn die Uhr ohnehin noch weiter ist).
static func tor_rest(rest: float, delta: float, am_tisch: bool, aufgestanden: bool) -> float:
	if am_tisch:
		return rest
	if aufgestanden:
		rest = maxf(rest, TOR_NACH_TISCH)
	return maxf(0.0, rest - delta)


## „3:07“ für die Anzeige unter der Uhr.
static func uhrtext(rest: float) -> String:
	var s := maxi(0, ceili(rest))
	return "%d:%02d" % [s / 60, s % 60]


## Winkel des Zeigers (Bogenmaß um z, von vorn gesehen im Uhrzeigersinn): voll = oben, leer = einmal herum.
static func zeiger(rest: float) -> float:
	return -TAU * (1.0 - clampf(rest / TOR_ZEIT, 0.0, 1.0))


## Welche Warnung fällt an, wenn die Uhr von vorher auf rest gelaufen ist? 0 = keine.
static func warnung(vorher: float, rest: float) -> int:
	for w: int in TOR_WARNUNGEN:
		if vorher > w and rest <= w:
			return w
	return 0


## Wechselstube: Punkte gegen Rohkristalle. Der erste kostet WECHSEL_ERSTER, jeder weitere der Partie WECHSEL_MEHR mehr
## (gemeinsame Zahl des Umbaus „Langzeitspaß“). Bajos Rohrpost-Bestellung rechnet mit demselben Kurs.
const WECHSEL_ERSTER := 2000
const WECHSEL_MEHR := 250


## Preis des nächsten Kristalls, wenn in dieser Partie schon so viele gewechselt wurden.
static func wechselpreis(gewechselt: int) -> int:
	return WECHSEL_ERSTER + WECHSEL_MEHR * maxi(0, gewechselt)


## Preis für mehrere Kristalle am Stück (Rohrpost).
static func wechselpreis_fuer(gewechselt: int, anzahl: int) -> int:
	var summe := 0
	for i in anzahl:
		summe += wechselpreis(gewechselt + i)
	return summe


## Übertaktung: Eine Waffe auf Stufe X geht in der Presse noch drei Stufen höher (XI, XII, XIII). Jeder Versuch kostet
## Kristalle und kann sie platzen lassen: Dann fällt sie auf UEBERTAKT_FALL zurück, die Kristalle sind weg.
const UEBERTAKT_KRISTALLE := [40, 55, 70]
const UEBERTAKT_RISIKO := [0.15, 0.25, 0.35]
const UEBERTAKT_SCHADEN := [1.2, 1.45, 1.75]    ## × Schaden gegenüber Stufe X
const UEBERTAKT_FALL := 8
const UEBERTAKT_ROEMISCH := ["X", "XI", "XII", "XIII"]


static func uebertakt_max() -> int:
	return UEBERTAKT_KRISTALLE.size()


## Kristalle für den Schritt von takt auf takt + 1 (0 = geht nicht höher).
static func uebertakt_kristalle(takt: int) -> int:
	return int(UEBERTAKT_KRISTALLE[takt]) if takt >= 0 and takt < uebertakt_max() else 0


static func uebertakt_risiko(takt: int) -> float:
	return float(UEBERTAKT_RISIKO[takt]) if takt >= 0 and takt < uebertakt_max() else 1.0


static func uebertakt_schaden(takt: int) -> float:
	return float(UEBERTAKT_SCHADEN[clampi(takt, 1, uebertakt_max()) - 1]) if takt > 0 else 1.0


## Platzt die Waffe bei diesem Wurf (0 bis 1)?
static func platzt(takt: int, wurf: float) -> bool:
	return wurf < uebertakt_risiko(takt)


## Bar: Ein Drink wirkt bis zum Ende der nächsten Welle, immer nur einer. „hausbrand“ ist blind: einer der drei
## anderen in doppelter Stärke oder der Kater.
const DRINKS := {
	"wetterschnaps": {"name": "Wetterschnaps", "zeile": "+12 % Sprint", "kristalle": 2, "tempo": 1.12, "farbe": Color(0.55, 0.85, 1.0)},
	"steiger": {"name": "Schwarzer Steiger", "zeile": "+20 % Schaden", "kristalle": 3, "schaden": 1.2, "farbe": Color(1.0, 0.45, 0.2)},
	"flinke_finger": {"name": "Flinke Finger", "zeile": "20 % schneller nachladen", "kristalle": 2, "nachladen": 0.8, "farbe": Color(0.6, 1.0, 0.5)},
	"hausbrand": {"name": "Bajos Hausbrand", "zeile": "Blind: doppelt stark oder Kater", "kristalle": 1, "farbe": Color(0.9, 0.75, 0.3)},
}
const KATER := {"name": "Kater", "zeile": "−10 % Sprint", "tempo": 0.9, "farbe": Color(0.6, 0.6, 0.55)}
const HAUSBRAND_KATER := 0.3    ## Anteil der Würfe, die im Kater enden


## Was im Glas ist: die Wirkung (tempo, schaden, nachladen als Faktoren, name, zeile). Der Hausbrand würfelt.
static func drink(id: String, wurf := 0.0) -> Dictionary:
	if id != "hausbrand":
		return DRINKS.get(id, {})
	if wurf < HAUSBRAND_KATER:
		return KATER
	var andere := ["wetterschnaps", "steiger", "flinke_finger"]
	var d: Dictionary = DRINKS[andere[mini(2, int((wurf - HAUSBRAND_KATER) / (1.0 - HAUSBRAND_KATER) * 3.0))]]
	var stark := {"name": d.name, "zeile": "doppelt", "farbe": d.farbe}
	for was: String in ["tempo", "schaden", "nachladen"]:
		if d.has(was):
			stark[was] = 1.0 + (float(d[was]) - 1.0) * 2.0
	return stark


## Kopfgeld für die nächste Welle: Wer annimmt, hinterlegt KOPFGELD_PFAND. Geschafft in der Welle = Lohn sofort,
## sonst ist das Pfand weg. Die Tafel zeigt je Welle einen anderen Steckbrief.
const KOPFGELD_PFAND := 1
const KOPFGELD := [
	{"id": "kopf", "name": "Kopfjäger", "zeile": "%d Kopfschüsse", "ziel": 12},
	{"id": "spezial", "name": "Sonderfall", "zeile": "%d Spezialgegner", "ziel": 2},
	{"id": "nah", "name": "Handarbeit", "zeile": "%d im Nahkampf", "ziel": 6},
]
const KOPFGELD_LOHN := 3          ## Rohkristalle bis Welle KOPFGELD_SPAET …
const KOPFGELD_LOHN_SPAET := 4    ## … und danach
const KOPFGELD_SPAET := 10


## Lohn für ein Kopfgeld, das in dieser Welle zählt (das Pfand kommt obendrauf zurück).
static func kopfgeld_lohn(welle: int) -> int:
	return KOPFGELD_LOHN if welle <= KOPFGELD_SPAET else KOPFGELD_LOHN_SPAET


## Schlüssel, Chips und Ruf gehen in Rohkristallen auf: Eine Siegelkammer kostet KAMMER_KRISTALLE; was früher einen
## Universalschlüssel gab (Start, Notstrom, Echo-Auftrag, SOS-Netz, VIP), gibt SCHLUESSEL_WERT Kristalle, höchstens
## SCHLUESSEL_FUNDE-mal je Partie. Ruf ist nur noch ein stiller Zähler der Geschäfte: Das Hinterzimmer kostet einmalig
## HINTERZIMMER Kristalle, Bajos Aufschlag aus Ruf bleibt unter 15 %.
const KAMMER_KRISTALLE := 6
const SCHLUESSEL_WERT := 2
const SCHLUESSEL_FUNDE := 5
const HINTERZIMMER := 8

## Casino: gesetzt wird nur in Rohkristallen, jedes Spiel zahlt im Schnitt weniger aus, als es kostet. Grubenrad,
## Druckkessel und Kiste stehen als Geräte im Spielsaal (Saalplan).
const BLACKJACK_EINSATZ := 2      ## Gewinn das Doppelte, Gleichstand zurück (die Bank zieht nach dem Spieler)


## Steckbrief, der für diese Welle aushängt.
static func kopfgeld(welle: int) -> Dictionary:
	return KOPFGELD[posmod(welle, KOPFGELD.size())]


## Die Grube: Je Welle treten zwei Zombies im Käfig an (Rot gegen Blau). Die Kraft gibt die Chance, die Quote ist der
## faire Wert abzüglich Bajos Anteil. Gesetzt wird in Rohkristallen, in Schritten bis GRUBE_MAX auf eine Ecke.
const GRUBE_KAEMPFER := {"laborant": 2.0, "arbeiter": 3.0, "techniker": 3.0, "kumpel": 3.5, "wachmann": 4.0, "werkschuetzer": 4.5,
	"soldat": 5.0, "tuersteher": 6.0, "koloss": 8.0}
const GRUBE_SCHRITT := 2
const GRUBE_MAX := 20
const GRUBE_ANTEIL := 0.1       ## Bajos Anteil an jeder Quote
const GRUBE_DAUER := 9.0        ## Sekunden Spielzeit je Kampf
const GRUBE_HIEBE := 7          ## so viele Schläge fallen, der letzte entscheidet


## Zwei verschiedene Kämpfer für diese Welle (derselbe Wurf gibt dieselbe Paarung).
static func paarung(welle: int, saat := 0) -> Array[String]:
	var z := RandomNumberGenerator.new()
	z.seed = hash([welle, saat, "grube"])
	var namen: Array = GRUBE_KAEMPFER.keys()
	var rot: String = namen[z.randi() % namen.size()]
	namen.erase(rot)
	return [rot, namen[z.randi() % namen.size()]]


## Chance, dass der Erste gewinnt.
static func grube_chance(rot: String, blau: String) -> float:
	var a := float(GRUBE_KAEMPFER.get(rot, 1.0))
	var b := float(GRUBE_KAEMPFER.get(blau, 1.0))
	return a / (a + b)


## Quote für einen Kämpfer mit dieser Chance, auf eine Stelle gerundet, mindestens 1,1.
static func quote(chance: float) -> float:
	return maxf(1.1, snappedf((1.0 - GRUBE_ANTEIL) / clampf(chance, 0.05, 0.95), 0.1))


## Auszahlung für einen gewonnenen Einsatz (der Einsatz ist darin enthalten).
static func gewinn(einsatz: int, chance: float) -> int:
	return maxi(einsatz + 1, roundi(einsatz * quote(chance))) if einsatz > 0 else 0


## „1,8“ für die Tafel.
static func quotentext(chance: float) -> String:
	return ("%.1f" % quote(chance)).replace(".", ",")
