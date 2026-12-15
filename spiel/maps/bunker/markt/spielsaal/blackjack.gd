class_name Blackjack
extends RefCounted
## Regeln und Zahlen des Blackjack-Tischs in Bajos Spielsaal, ohne Szene (Tisch: blackjacktisch.gd).
## Karten wie beim Poker: 0–51, Rang = k % 13 (0 = Zwei … 12 = Ass), Farbe = k / 13.
## Hausvorteil: Die Bank zieht auf weiche 17, kein Teilen, Blackjack zahlt 3 : 2 abgerundet (ganze Kristalle).
## Mit bester Strategie bleibt der Spieler damit im Mittel unter 1 (teste_blackjack in test_logik.gd).

const DECKS := 4                ## Karten im Schlitten
const MISCHEN_AB := 0.25        ## neu mischen, wenn weniger als dieser Anteil übrig ist
const EINSAETZE := [1, 2, 3, 5, 8, 10, 15, 20]   ## Kristalle je Hand
const BLACKJACK_FAKTOR := 1.5   ## Gewinn auf einen Blackjack (abgerundet)
const BEDENKZEIT := 20.0        ## Sekunden je Zug, dann hält der Spieler
const PLAETZE := 4


static func rang(k: int) -> int:
	return k % 13


## Zählwert einer Karte: Zwei bis Neun ihr Wert, Bilder 10, Ass 11 (wert() macht daraus bei Bedarf 1).
static func punkte(k: int) -> int:
	var r := rang(k)
	if r == 12:
		return 11
	return mini(r + 2, 10)


## Bester Wert einer Hand (Asse zählen 11, solange es nicht über 21 geht).
static func wert(karten: Array) -> int:
	var summe := 0
	var asse := 0
	for k: int in karten:
		summe += punkte(k)
		if rang(k) == 12:
			asse += 1
	while summe > 21 and asse > 0:
		summe -= 10
		asse -= 1
	return summe


## Weich: ein Ass zählt noch 11.
static func weich(karten: Array) -> bool:
	var summe := 0
	var asse := 0
	for k: int in karten:
		summe += punkte(k)
		if rang(k) == 12:
			asse += 1
	while summe > 21 and asse > 0:
		summe -= 10
		asse -= 1
	return asse > 0 and summe <= 21


static func ist_blackjack(karten: Array) -> bool:
	return karten.size() == 2 and wert(karten) == 21


static func ueber(karten: Array) -> bool:
	return wert(karten) > 21


## Die Bank zieht bis 16 und auf weiche 17.
static func bank_zieht(karten: Array) -> bool:
	var w := wert(karten)
	return w < 17 or (w == 17 and weich(karten))


## Was zurückkommt (Einsatz eingerechnet), wenn die Hand gegen die Bank fertig ist. einsatz ist schon verdoppelt.
static func auszahlung(hand: Array, bank: Array, einsatz: int) -> int:
	var bj := ist_blackjack(hand)
	var bank_bj := ist_blackjack(bank)
	if bj and bank_bj:
		return einsatz
	if bj:
		return einsatz + int(floorf(einsatz * BLACKJACK_FAKTOR))
	if bank_bj or ueber(hand):
		return 0
	if ueber(bank) or wert(hand) > wert(bank):
		return einsatz * 2
	if wert(hand) == wert(bank):
		return einsatz
	return 0


## Nächster Einsatz in den Stufen von EINSAETZE (nach 20 wieder von vorn, nie mehr als da ist).
static func naechster_einsatz(jetzt: int, hat: int) -> int:
	for e: int in EINSAETZE:
		if e > jetzt and e <= hat:
			return e
	return mini(EINSAETZE[0], hat)


static func schuh(los: RandomNumberGenerator) -> Array:
	var s: Array = []
	for d in DECKS:
		for k in 52:
			s.append(k)
	for i in range(s.size() - 1, 0, -1):
		var j := los.randi_range(0, i)
		var t: int = s[i]
		s[i] = s[j]
		s[j] = t
	return s


## Beste Strategie ohne Teilen: „ziehen“, „halten“ oder „doppeln“ (doppeln nur mit zwei Karten).
static func bester_zug(hand: Array, bank_offen: int) -> String:
	var w := wert(hand)
	var b := punkte(bank_offen)
	var zwei := hand.size() == 2
	if weich(hand):
		if w >= 19:
			return "halten"
		if w == 18:
			if b >= 9:
				return "ziehen"
			return "doppeln" if zwei and b >= 3 and b <= 6 else "halten"
		if zwei and ((w >= 17 and b >= 3 and b <= 6) or (w >= 15 and b >= 4 and b <= 6) or (w >= 13 and b >= 5 and b <= 6)):
			return "doppeln"
		return "ziehen"
	if w >= 17:
		return "halten"
	if w >= 13:
		return "halten" if b <= 6 else "ziehen"
	if w == 12:
		return "halten" if b >= 4 and b <= 6 else "ziehen"
	if w == 11:
		return "doppeln" if zwei else "ziehen"
	if w == 10:
		return "doppeln" if zwei and b <= 9 else "ziehen"
	if w == 9:
		return "doppeln" if zwei and b >= 3 and b <= 6 else "ziehen"
	return "ziehen"


## Mittlere Rückzahlung je eingesetztem Kristall (Verdoppeln zählt doppelt) bei bester Strategie (Monte Carlo, für den Test).
static func erwartung(haende: int, einsatz: int, los: RandomNumberGenerator) -> float:
	var s := schuh(los)
	var zurueck := 0
	var gesetzt := 0
	for h in haende:
		if s.size() < DECKS * 52 * MISCHEN_AB:
			s = schuh(los)
		var hand: Array = [s.pop_back()]
		var bank: Array = [s.pop_back()]
		hand.append(s.pop_back())
		bank.append(s.pop_back())
		var e := einsatz
		if not ist_blackjack(bank) and not ist_blackjack(hand):
			while wert(hand) < 21:
				var z := bester_zug(hand, bank[0])
				if z == "halten":
					break
				hand.append(s.pop_back())
				if z == "doppeln":
					e *= 2
					break
			if not ueber(hand):
				while bank_zieht(bank):
					bank.append(s.pop_back())
		zurueck += auszahlung(hand, bank, e)
		gesetzt += e
	return float(zurueck) / float(gesetzt)
