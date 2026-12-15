class_name Implantate
extends RefCounted
## Bajos Implantate (Der Stuhl in der Tiefen Börse, Seite „stuhl“ im Klub 09): Arten, Zahlen und Regeln ohne Szene.
## Drei Steckplätze am Körper (Kopf, Herz, Hand), in jeden passt eins. Gekauft wird mit Punkten; Nachschärfen auf
## Stufe II kostet Rohkristalle und macht den Vorteil stärker (die Nebenwirkung bleibt), Ausbauen macht den Platz
## wieder frei. Was ein Implantat im Spiel tut, macht Langnacht (maps/bunker/langnacht.gd).
## Die Nummern 0–5 sind die ersten sechs (Lazarus … Quantenanker), auf sie verweisen Regie und Tests.

const LAZARUS := 0
const PHANTOM := 1
const BLUTREAKTOR := 2
const CHRONOS := 3
const SCHWARZES_HERZ := 4
const QUANTENANKER := 5
const GRUBENAUGE := 6
const AKKORDLOHN := 7
const ADRENALIN := 8
const STAHLSEHNE := 9
const SPLITTERHAUT := 10
const WUENSCHELRUTE := 11

const PLAETZE := ["kopf", "herz", "hand"]
const PLATZ_NAME := {"kopf": "Kopf", "herz": "Herz", "hand": "Hand"}

## name, platz, bild (Marktbilder), farbe, vorteil (Stufe I), vorteil2 (Stufe II), neben (Nebenwirkung, bleibt)
const ARTEN := [
	{"name": "Lazarus", "platz": "herz", "bild": "lazarus", "farbe": Color("9cebc1"),
		"vorteil": "Einmal +45 LP statt Tod", "vorteil2": "+70 LP statt Tod, nach 8 Wellen wieder bereit", "neben": "Danach flüstern Stimmen"},
	{"name": "Phantom", "platz": "kopf", "bild": "phantom", "farbe": Color("8baaff"),
		"vorteil": "Bei Treffer 4 s getarnt (alle 32 s)", "vorteil2": "Bei Treffer 6 s getarnt (alle 24 s)", "neben": "Funkstörung im Bild"},
	{"name": "Blutreaktor", "platz": "herz", "bild": "blutreaktor", "farbe": Color("ff6953"),
		"vorteil": "+4 LP pro Kill", "vorteil2": "+7 LP pro Kill", "neben": "Halbe Regeneration"},
	{"name": "Chronos", "platz": "kopf", "bild": "chronos", "farbe": Color("6ae9f5"),
		"vorteil": "Bei Treffer Gegner in 12 m 3 s langsam", "vorteil2": "Bei Treffer Gegner in 16 m 5 s langsam", "neben": "Lärm lockt Zombies"},
	{"name": "Schwarzes Herz", "platz": "herz", "bild": "schwarzes_herz", "farbe": Color("eba565"),
		"vorteil": "+45 LP", "vorteil2": "+75 LP", "neben": "Mehr Chorträger in der Welle"},
	{"name": "Quantenanker", "platz": "hand", "bild": "quantenanker", "farbe": Color("d5d9ff"),
		"vorteil": "Unter 25 LP zurück zum Wellenstart (alle 90 s)", "vorteil2": "Zurück zum Wellenstart und +30 LP (alle 60 s)", "neben": "Lärm am Anker"},
	{"name": "Grubenauge", "platz": "kopf", "bild": "grubenauge", "farbe": Color("ffb23d"),
		"vorteil": "Gegner in 20 m durch Wände sehen", "vorteil2": "Gegner in 30 m durch Wände sehen", "neben": "Du wirst 20 % leichter gesehen"},
	{"name": "Akkordlohn", "platz": "kopf", "bild": "akkordlohn", "farbe": Color("f2c46b"),
		"vorteil": "Jeder 15. Kill +1 Rohkristall", "vorteil2": "Jeder 10. Kill +1 Rohkristall", "neben": "25 s ohne Kill kostet 6 LP"},
	{"name": "Adrenalinpumpe", "platz": "herz", "bild": "adrenalin", "farbe": Color("ff5fa2"),
		"vorteil": "Unter 35 % LP 6 s Sprint +30 %, Nachladen doppelt so schnell", "vorteil2": "Unter 35 % LP 9 s Sprint +30 %, Nachladen doppelt so schnell",
		"neben": "Danach 3 s außer Atem"},
	{"name": "Stahlsehne", "platz": "hand", "bild": "stahlsehne", "farbe": Color("a9b8c8"),
		"vorteil": "Nachladen 30 % schneller, Schläge +50 %", "vorteil2": "Nachladen 40 % schneller, Schläge +80 %", "neben": "Waffe streut 15 % mehr"},
	{"name": "Splitterhaut", "platz": "hand", "bild": "splitterhaut", "farbe": Color("8be3f0"),
		"vorteil": "Wer dich schlägt, nimmt 25 Schaden", "vorteil2": "Wer dich schlägt, nimmt 40 Schaden", "neben": "Sprint −10 %"},
	{"name": "Wünschelrute", "platz": "hand", "bild": "wuenschelrute", "farbe": Color("7df0b4"),
		"vorteil": "Drusen in 30 m zeigen sich, +1 Rohkristall je Druse", "vorteil2": "Drusen in 45 m zeigen sich, +2 Rohkristalle je Druse",
		"neben": "Brechende Drusen sind doppelt so laut"},
]

const STUFEN := 2
const PREIS_ANGEBOT := 2400        ## Angebot der Runde (eins je fünf Wellen)
const PREIS := 3600
const PREIS_JE_TEIL := 1600        ## jedes eingebaute Implantat macht das nächste teurer
const NACHSCHAERFEN := 6           ## Rohkristalle für Stufe II
const AUSBAU := 2                  ## Rohkristalle fürs Ausbauen

# Zahlen je Stufe [I, II]
const LAZARUS_LP := [45.0, 70.0]
const LAZARUS_WIEDER := 8          ## Stufe II: nach so vielen Wellen wieder bereit
const PHANTOM_ZEIT := [4.0, 6.0]
const PHANTOM_PAUSE := [32.0, 24.0]
const BLUT_LP := [4.0, 7.0]
const BLUT_REGEN := 0.5
const CHRONOS_ZEIT := [3.0, 5.0]
const CHRONOS_WEITE := [12.0, 16.0]
const CHRONOS_PAUSE := 40.0
const HERZ_LP := [45.0, 75.0]
const ANKER_PAUSE := [90.0, 60.0]
const ANKER_HEILT := [0.0, 30.0]
const ANKER_SCHWELLE := 25.0
const AUGE_WEITE := [20.0, 30.0]
const AUGE_SICHT := 1.2            ## mal der Sichtbarkeit (Tarnung)
const AUGE_MARKEN := 10
const AKKORD_KILLS := [15, 10]
const AKKORD_FRIST := 25.0
const AKKORD_STRAFE := 6.0         ## tötet nie: höchstens bis 1 LP
const ADRENALIN_SCHWELLE := 0.35
const ADRENALIN_ZEIT := [6.0, 9.0]
const ADRENALIN_PAUSE := 45.0
const ADRENALIN_SPRINT := 1.3
const ADRENALIN_LADEN := 0.5
const ATEMLOS_ZEIT := 3.0
const ATEMLOS_SPRINT := 0.75
const STAHL_LADEN := [0.7, 0.6]
const STAHL_SCHLAG := [1.5, 1.8]
const STAHL_STREU := 1.15
const SPLITTER_SCHADEN := [25.0, 40.0]
const SPLITTER_WEITE := 3.0
const SPLITTER_SPRINT := 0.9
const RUTE_WEITE := [30.0, 45.0]
const RUTE_EXTRA := [1, 2]
const RUTE_LAERM := 2.0
const RUTE_MARKEN := 6


static func anzahl() -> int:
	return ARTEN.size()


static func art(i: int) -> Dictionary:
	return ARTEN[i] as Dictionary


static func titel(i: int) -> String:
	return Sprache.t(String(art(i).name))


static func platz(i: int) -> String:
	return String(art(i).platz)


static func platz_name(p: String) -> String:
	return Sprache.t(String(PLATZ_NAME.get(p, p)))


static func farbe(i: int) -> Color:
	return art(i).farbe as Color


static func bild(i: int) -> String:
	return String(art(i).bild)


static func vorteil(i: int, stufe := 1) -> String:
	return Sprache.t(String(art(i).vorteil2 if stufe >= 2 else art(i).vorteil))


static func neben(i: int) -> String:
	return Sprache.t(String(art(i).neben))


## Vorteil und Nebenwirkung in einer Zeile (Armterminal).
static func info(i: int, stufe := 1) -> String:
	return vorteil(i, stufe) + " · " + neben(i)


## Zahl einer Tabelle [I, II] für eine Stufe (1 oder 2).
static func wert(tabelle: Array, stufe: int) -> Variant:
	return tabelle[clampi(stufe, 1, tabelle.size()) - 1]


## Das verbilligte Implantat dieser Runde (eine Runde = fünf Wellen).
static func angebot(runde: int) -> int:
	return runde % ARTEN.size()


static func preis(i: int, runde: int, eingebaut: int, guthaben := 0) -> int:
	return maxi(0, (PREIS_ANGEBOT if i == angebot(runde) else PREIS) + eingebaut * PREIS_JE_TEIL - guthaben)


## Welches Implantat steckt im Platz p (-1 = frei)?
static func im_platz(teile: Array, p: String) -> int:
	for i: int in teile:
		if platz(i) == p:
			return i
	return -1


## Warum i nicht eingebaut werden kann ("" = geht). Texte bleiben deutsch (Vergleich), übersetzt wird beim Zeigen.
static func hindernis(teile: Array, i: int) -> String:
	if i < 0 or i >= ARTEN.size():
		return "Unbekannt"
	if i in teile:
		return "Schon eingebaut"
	if im_platz(teile, platz(i)) >= 0:
		return "Steckplatz belegt"
	return ""
