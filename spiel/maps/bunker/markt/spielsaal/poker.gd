class_name Poker
extends RefCounted
## Bajos Pokertisch: Zahlen, Bewertung der Hände und die Zombie-Stammgäste (KI) ohne Szene. Den Ablauf einer Hand führt
## Pokerrunde (pokerrunde.gd), den Tisch im Saal Pokertisch (pokertisch.gd). Tests: tests/test_logik.gd, teste_poker.
##
## Gesetzt wird mit Chips aus Kristall: Ein Chip ist ein Zehntel Rohkristall (CHIPS_JE_KRISTALL). Man kauft sich mit
## Rohkristallen ein (BUYINS) und nimmt beim Aufstehen seinen Stapel mit (abgerundet auf ganze Kristalle). Bajo nimmt
## von jedem Pot RAKE, höchstens RAKE_MAX Kristalle; eine Hand ohne Flop (bzw. ohne Tausch) kostet nichts. Die Stammgäste
## spielen etwas schwächer als solide: Wer gut spielt, kann sie schlagen, im Schnitt frisst der Rake mehr, als sie
## hergeben (gemeinsame Zahl des Umbaus „Langzeitspaß“: die Börse hebt das Kristalleinkommen höchstens um etwa 10 %).

const CHIPS_JE_KRISTALL := 10
const RAKE := 0.10                 ## Anteil vom Pot
const RAKE_MAX := 3                ## Kristalle je Hand
const BUYINS := [5, 10, 15, 20]    ## Kristalle (freier Tisch)
const BLINDS := [[1, 2], [2, 4]]   ## Chips: klein / groß
const BEDENKZEIT := [15.0, 30.0]   ## Sekunden für einen Zug (danach schieben bzw. passen)
const TEMPO := {"normal": 1.0, "schnell": 0.55}   ## Faktor auf die Zeiten des Gebers
const VARIANTEN := ["holdem", "grubenpoker"]
const VARIANTEN_NAME := {"holdem": "Hold'em", "grubenpoker": "Grubenpoker"}
const TAUSCH_MAX := 3              ## Grubenpoker: so viele Karten darf man einmal tauschen
const SITZE := 4

## Bajos Haustische: feste Regeln und ein Preis, wenn man alle drei Stammgäste pleite spielt (je Partie und Spieler
## einmal, danach geht es nur noch um Kristalle). geschick: wie gut die Gäste dort spielen (0 … 1).
const HAUSTISCHE := {
	"lohntuete": {"name": "Lohntüte", "zeile": "Eine Gabe nach Wahl, stärker als an der Maschine", "buyin": 10,
		"blinds": [1, 2], "ab_welle": 0, "preis": "gabe", "geschick": 0.5, "motiv": "beutel", "farbe": Color("e4ad55")},
	"steigerrunde": {"name": "Steigerrunde", "zeile": "Eine Stufe mehr für die Waffe in der Hand (bis IX)", "buyin": 15,
		"blinds": [2, 4], "ab_welle": 6, "preis": "stufe", "geschick": 0.58, "motiv": "resonanz", "farbe": Color("63abff")},
	"direktor": {"name": "Direktorentisch", "zeile": "Die goldene Wespe und der Direktorenlack", "buyin": 20,
		"blinds": [2, 4], "ab_welle": 10, "preis": "sonder", "geschick": 0.66, "motiv": "kern", "farbe": Color("ffcb62")},
}
const FREI_GESCHICK := 0.55        ## Gäste am freien Tisch
const GABE_FAKTOR := 1.5           ## Lohntüte: Gabe um so viel stärker als an der Maschine
## Die Gaben der Maschinen (Handgriffe.GABEN) mit GABE_FAKTOR, gleiche Reihenfolge
const LOHNTUETE := ["Impuls · +12 % Schaden", "Motor · +14 % Sprint", "Filter · −18 % Sichtbarkeit", "Gewebe · +3 Heilung/s",
	"Prisma · +23 % Kopftreffer", "Hülle · +23 Leben"]
const STUFE_BIS := 9               ## Steigerrunde: höchstens bis Stufe IX (X braucht weiter den Bosskern)
const SONDER := ["wespe", "schlagwetter"]   ## Direktorentisch: die erste, die man nicht schon trägt
const LACK := "direktorenlack"
const GAESTE := ["Hauer Kowalczyk", "Schlepper Ilse", "Steiger Brandt", "Wettermann Olek", "Lohnbote Fritz",
	"Kauenwärterin Mira"]

const KATEGORIEN := ["Höchste Karte", "Ein Paar", "Zwei Paare", "Drilling", "Straße", "Flush", "Full House", "Vierling",
	"Straßenflush"]
const RANG_ZEICHEN := ["2", "3", "4", "5", "6", "7", "8", "9", "10", "B", "D", "K", "A"]
const RANG_ZEICHEN_EN := ["2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K", "A"]
const FARB_ZEICHEN := ["♠", "♥", "♦", "♣"]


static func rang(karte: int) -> int:
	return karte % 13


static func farbe(karte: int) -> int:
	return karte / 13


static func rot(karte: int) -> bool:
	return farbe(karte) in [1, 2]


static func zeichen(karte: int) -> String:
	return (RANG_ZEICHEN_EN if Sprache.englisch() else RANG_ZEICHEN)[rang(karte)] + FARB_ZEICHEN[farbe(karte)]


## Chips → Kristalle beim Aufstehen (abgerundet: Bruchteile bleiben bei Bajo).
static func auszahlung(chips: int) -> int:
	return maxi(0, chips) / CHIPS_JE_KRISTALL


## Rake einer Hand: RAKE vom Pot, höchstens RAKE_MAX Kristalle; ohne Flop (bzw. Tausch) nichts.
static func rake(topf: int, gesehen: bool) -> int:
	if not gesehen:
		return 0
	return mini(floori(topf * RAKE), RAKE_MAX * CHIPS_JE_KRISTALL)


# --- Bewertung -------------------------------------------------------------------------------------------------------

## Wert der besten Fünf aus 5 bis 7 Karten; größer = besser. Kategorie = wert / 13^5 (KATEGORIEN).
static func wert(karten: Array) -> int:
	var anzahl := PackedInt32Array()
	anzahl.resize(13)
	var je_farbe: Array = [[], [], [], []]
	var maske := 0
	for k: int in karten:
		var r := rang(k)
		anzahl[r] += 1
		(je_farbe[farbe(k)] as Array).append(r)
		maske |= 1 << r
	var flush := -1
	for f in 4:
		if (je_farbe[f] as Array).size() >= 5:
			flush = f
	if flush >= 0:
		var fm := 0
		for r: int in je_farbe[flush]:
			fm |= 1 << r
		var s := _strasse(fm)
		if s >= 0:
			return _code(8, [s])
	var vier := -1
	var drei: Array[int] = []
	var paare: Array[int] = []
	var einzeln: Array[int] = []
	for r in range(12, -1, -1):
		match anzahl[r]:
			4:
				if vier < 0:
					vier = r
			3:
				drei.append(r)
			2:
				paare.append(r)
			1:
				einzeln.append(r)
	if vier >= 0:
		return _code(7, [vier, _hoechste(anzahl, [vier], 1)[0]])
	if not drei.is_empty() and (drei.size() >= 2 or not paare.is_empty()):
		var zwei: int = paare[0] if not paare.is_empty() else -1
		if drei.size() >= 2:
			zwei = maxi(zwei, drei[1])
		return _code(6, [drei[0], zwei])
	if flush >= 0:
		var f: Array = (je_farbe[flush] as Array).duplicate()
		f.sort()
		f.reverse()
		return _code(5, f.slice(0, 5))
	var s := _strasse(maske)
	if s >= 0:
		return _code(4, [s])
	if not drei.is_empty():
		return _code(3, [drei[0]] + _hoechste(anzahl, [drei[0]], 2))
	if paare.size() >= 2:
		return _code(2, [paare[0], paare[1]] + _hoechste(anzahl, [paare[0], paare[1]], 1))
	if paare.size() == 1:
		return _code(1, [paare[0]] + _hoechste(anzahl, [paare[0]], 3))
	return _code(0, einzeln.slice(0, 5))


static func kategorie(w: int) -> int:
	return w / int(pow(13, 5))


static func kategorie_name(w: int) -> String:
	return Sprache.t(KATEGORIEN[kategorie(w)])


## Höchste Karte der Straße in der Rangmaske (-1 = keine); A-2-3-4-5 zählt mit der 5.
static func _strasse(m: int) -> int:
	for hoch in range(12, 3, -1):
		var bits := 0b11111 << (hoch - 4)
		if m & bits == bits:
			return hoch
	var rad := 0b1000000001111
	return 3 if m & rad == rad else -1


static func _hoechste(anzahl: PackedInt32Array, ohne: Array, n: int) -> Array:
	var aus := []
	for r in range(12, -1, -1):
		if anzahl[r] > 0 and r not in ohne:
			aus.append(r)
			if aus.size() >= n:
				break
	return aus


static func _code(kat: int, liste: Array) -> int:
	var c := kat
	for i in 5:
		c = c * 13 + (int(liste[i]) if i < liste.size() else 0)
	return c


# --- KI der Stammgäste -----------------------------------------------------------------------------------------------

## Gewinnchance (0 … 1) der eigenen Karten gegen gegner zufällige Hände, durch Ausspielen geschätzt. Hold'em: tisch
## sind die offenen Karten (wird auf fünf ergänzt); Grubenpoker: tisch leer, jeder Gegner bekommt fünf Karten.
static func staerke(eigene: Array, tisch: Array, gegner: int, holdem: bool, los: RandomNumberGenerator, n := 60) -> float:
	if gegner <= 0:
		return 1.0
	var bekannt := eigene + tisch
	var rest: Array = []
	for k in 52:
		if k not in bekannt:
			rest.append(k)
	var summe := 0.0
	var je_hand := 2 if holdem else 5
	for _i in n:
		# nur so weit mischen, wie Karten gebraucht werden
		var braucht := gegner * je_hand + (5 - tisch.size() if holdem else 0)
		for j in braucht:
			var z := los.randi_range(j, rest.size() - 1)
			var t: int = rest[j]
			rest[j] = rest[z]
			rest[z] = t
		var brett: Array = tisch + rest.slice(gegner * je_hand, braucht) if holdem else []
		var mein := wert(eigene + brett)
		var beste := 0
		var gleich := 0
		for g in gegner:
			var w := wert(rest.slice(g * je_hand, g * je_hand + je_hand) + brett)
			if w > beste:
				beste = w
				gleich = 0
			if w == beste:
				gleich += 1
		if mein > beste:
			summe += 1.0
		elif mein == beste:
			summe += 1.0 / float(gleich + 1)
	return summe / float(n)


## Zug eines Stammgasts: [art, ziel] mit art passen | schieben | mitgehen | erhoehen (ziel = neuer eigener Einsatz in
## dieser Setzrunde). gewinn = Gewinnchance (staerke), gegner = wie viele noch drin sind, geschick 0 … 1.
static func ki_zug(gewinn: float, gegner: int, zu_zahlen: int, topf: int, moeglich: Dictionary, geschick: float,
		los: RandomNumberGenerator) -> Array:
	var ungenau := (1.0 - geschick) * 0.3
	var schaetz := clampf(gewinn + los.randf_range(-ungenau, ungenau), 0.0, 1.0)
	var relativ := schaetz * float(gegner + 1)      # 1 = so gut wie eine Durchschnittshand
	var kann_erhoehen: bool = moeglich.max > moeglich.hoechst
	if kann_erhoehen and relativ > 1.55 + 0.4 * los.randf():
		var groesse := int(float(topf + zu_zahlen) * lerpf(0.45, 1.0, los.randf()))
		return ["erhoehen", clampi(int(moeglich.hoechst) + maxi(groesse, int(moeglich.min_plus)), int(moeglich.min_ziel), int(moeglich.max))]
	if zu_zahlen <= 0:
		if kann_erhoehen and los.randf() < 0.05 + 0.08 * (1.0 - geschick):   # Bluff
			return ["erhoehen", clampi(int(moeglich.hoechst) + maxi(topf / 2, int(moeglich.min_plus)), int(moeglich.min_ziel), int(moeglich.max))]
		return ["schieben", 0]
	var quote := float(zu_zahlen) / float(topf + zu_zahlen)
	# schwächer als solide: geht zu oft mit (Mitgeher), passt aber nicht bei jedem Druck
	if schaetz + (1.0 - geschick) * 0.14 >= quote * (0.95 + 0.1 * los.randf()):
		return ["mitgehen", 0]
	return ["passen", 0]


## Grubenpoker: welche Karten (Indizes) ein Stammgast tauscht. Behält Paare, Drillinge und fast fertige Flushs.
static func ki_tausch(karten: Array) -> Array:
	var w := wert(karten)
	var kat := kategorie(w)
	if kat >= 4:
		return []
	var anzahl := {}
	var farben := {}
	for k: int in karten:
		anzahl[rang(k)] = int(anzahl.get(rang(k), 0)) + 1
		farben[farbe(k)] = int(farben.get(farbe(k), 0)) + 1
	for f: int in farben:
		if int(farben[f]) == 4 and kat < 2:
			var weg := []
			for i in karten.size():
				if farbe(karten[i]) != f:
					weg.append(i)
			return weg
	var behalten := []
	for i in karten.size():
		if int(anzahl[rang(karten[i])]) >= 2:
			behalten.append(i)
	if behalten.is_empty():   # nichts: die höchste Karte behalten
		var hoch := 0
		for i in karten.size():
			if rang(karten[i]) > rang(karten[hoch]):
				hoch = i
		behalten.append(hoch)
	var weg := []
	for i in karten.size():
		if i not in behalten and weg.size() < TAUSCH_MAX:
			weg.append(i)
	return weg
