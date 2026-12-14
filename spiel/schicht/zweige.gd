class_name Zweige
extends RefCounted
## Die Zweige der Stationsmaschinen: Jede Station der Kristallgrube hat eine Maschine, und jede Maschine kann zweierlei.
##   Meisterstück: Für Punkte und Rohkristalle angeworfen, fertigt sie eines von zwei großen Meisterstücken ihres Zweigs.
##     Jedes gilt die ganze Schicht, ist nur einmal zu haben, sitzt als Zeichen am Ärmel und bündelt zwei bis drei
##     Wirkungen (wirkungen: Kennungen, die das Schichtwerk kennt). Das zweite kostet mehr als das erste.
##   Fertigen („Kristall rein, Ding raus“): Wer Rohkristalle in den Trichter am Pult wirft, bekommt ein Ding zum
##     Mitnehmen (DINGE): Kristallpatronen, Resonanzkern, Blutampulle, Sprengladung, Kondensator, Rußbeutel.
## Rohkristalle brechen aus den Drusen der Grube (Druse) und fallen von Zombies der Grube (Rohkristall).
## Die Marke (Grubenmarken) macht die Punkte an der Maschine des eigenen Fachs billiger.
##   Fallhammer (Brecherhalle) · Eisen: Waffen und Munition
##   Klangbad (Stimmlabor) · Klang: Resonanz
##   Blutwäsche (Lazarett) · Blut: Leben und Hilfe
##   Zündkammer (Kristallreaktor) · Glut: Sprengstoff und Energie
##   Umformer (Turbinenhalle) · Strom: Technik und Grubenbahn
##   Lampenstube (Kaue) · Schatten: Nahkampf, Tempo, Tarnung
## Reine Zahlen und Regeln ohne Szene; was eine Wirkung oder ein Ding im Spiel tut, steht im Schichtwerk.
##
## Ein Meisterstück ergänzen: eine Zeile in AUSBAUTEN (Zweig, Wirkungen); eine neue Wirkung braucht ihren Zweig in
## Schichtwerk._wirkung_anwenden (sofort) oder an _kill/_verletzt/_welle_beginnt.

const PREIS := 2000              ## erstes Meisterstück an einer Maschine …
const PREIS_SCHRITT := 1500      ## … das zweite kostet so viel mehr
const KRISTALLE := [3, 5]        ## Rohkristalle für das erste und das zweite Meisterstück
const WAHL := 2                  ## so viele Meisterstücke hat jede Maschine
const REIHENFOLGE := ["eisen", "klang", "blut", "glut", "strom", "schatten"]

## name: Zweig · maschine: wie die Maschine heißt · bereich: wo sie steht · farbe: Glut, Licht und Schrift ·
## thema: eine Zeile für das Schild
const ZWEIGE := {
	"eisen": {"name": "Eisen", "maschine": "Fallhammer", "bereich": BunkerPlan.BRECHER, "farbe": Color(1.0, 0.45, 0.15),
		"thema": "Waffen und Munition"},
	"klang": {"name": "Klang", "maschine": "Klangbad", "bereich": BunkerPlan.STIMMLABOR, "farbe": Color(0.35, 0.9, 1.0),
		"thema": "Resonanz"},
	"blut": {"name": "Blut", "maschine": "Blutwäsche", "bereich": BunkerPlan.LAZARETT, "farbe": Color(0.4, 1.0, 0.55),
		"thema": "Leben und Hilfe"},
	"glut": {"name": "Glut", "maschine": "Zündkammer", "bereich": BunkerPlan.REAKTOR, "farbe": Color(1.0, 0.72, 0.25),
		"thema": "Sprengstoff und Energie"},
	"strom": {"name": "Strom", "maschine": "Umformer", "bereich": BunkerPlan.TURBINE, "farbe": Color(0.4, 0.6, 1.0),
		"thema": "Technik und Grubenbahn"},
	"schatten": {"name": "Schatten", "maschine": "Lampenstube", "bereich": BunkerPlan.KAUE, "farbe": Color(1.0, 0.86, 0.55),
		"thema": "Nahkampf, Tempo, Tarnung"},
}

## Die Meisterstücke: zwei je Zweig, jedes mit seinen Wirkungen (Kennungen im Schichtwerk).
const AUSBAUTEN := {
	# Eisen
	"kristallmantel": {"zweig": "eisen", "name": "Kristallmantel", "text": "Kugeln durchschlagen einen Zombie mehr, +30 % Kopfschuss",
		"wirkungen": ["stahlmantel", "spitzgeschoss"]},
	"ladestreifen": {"zweig": "eisen", "name": "Ladestreifen", "text": "Jede Welle ein Magazin je Waffe, 20 % schneller nachladen",
		"wirkungen": ["volle_taschen", "schmiedegriff"]},
	# Klang
	"kammerton": {"zweig": "klang", "name": "Kammerton", "text": "Ein Kern mehr, Kerne treffen weiter, Stimmring doppelt so schnell",
		"wirkungen": ["kerntasche", "obertoene", "nachhall"]},
	"resonanzpanzer": {"zweig": "klang", "name": "Resonanzpanzer", "text": "Treffer lassen Zombies erstarren, jeder achte Kill stößt zurück",
		"wirkungen": ["widerhall", "klangstoss"]},
	# Blut
	"blutpumpe": {"zweig": "blut", "name": "Blutpumpe", "text": "+40 Leben, die Heilung setzt früher ein und läuft schneller",
		"wirkungen": ["dickes_blut", "schnelle_naht"]},
	"lebensader": {"zweig": "blut", "name": "Lebensader", "text": "Einmal je Welle vom Tod zurück, jeder Kill heilt 4 Leben",
		"wirkungen": ["stehauf", "aderlass"]},
	# Glut
	"sprenggurt": {"zweig": "glut", "name": "Sprenggurt", "text": "Zwei Handgranaten mehr, größer und 25 % stärker",
		"wirkungen": ["grosser_guertel", "brisanz"]},
	"glutherz": {"zweig": "glut", "name": "Glutherz", "text": "Jeder zehnte Kill eine Stichflamme, leeres Nachladen stößt weg",
		"wirkungen": ["glutnest", "ueberdruck"]},
	# Strom
	"fahrdraht": {"zweig": "strom", "name": "Fahrdraht", "text": "Bahnen schneller, die Grubenbahn rammt doppelt, Geschütz kühler",
		"wirkungen": ["schnellgang", "rammsporn", "kuehlrippen"]},
	"hochspannung": {"zweig": "strom", "name": "Hochspannung", "text": "Wer dich schlägt, bekommt Strom; die besetzte Bahn lähmt am Gleis",
		"wirkungen": ["funkenmantel", "stromschiene"]},
	# Schatten
	"russmantel": {"zweig": "schatten", "name": "Rußmantel", "text": "25 % schwerer zu sehen, schneller sprinten, Rutschen reißt um",
		"wirkungen": ["russgesicht", "schichtwechsel", "rutschpartie"]},
	"meisterklinge": {"zweig": "schatten", "name": "Meisterklinge", "text": "+40 % Nahkampf, lautlose Kills von hinten heilen 20",
		"wirkungen": ["scharfer_schliff", "meuchler"]},
}

## Was der Trichter am Pult fertigt: je Zweig ein Ding zum Mitnehmen. kristalle: was es kostet.
const DINGE := {
	"eisen": {"name": "Kristallpatronen", "text": "Munition voll, 40 Sekunden +50 % Schaden", "kristalle": 2, "modell": "ding_patronen"},
	"klang": {"name": "Resonanzkern", "text": "Ein Resonanzkern für den Gürtel", "kristalle": 2, "modell": "ding_kern"},
	"blut": {"name": "Blutampulle", "text": "Volles Leben, fängt einmal einen tödlichen Treffer ab", "kristalle": 3, "modell": "ding_ampulle"},
	"glut": {"name": "Sprengladung", "text": "Der Gürtel voller Handgranaten", "kristalle": 2, "modell": "ding_ladung"},
	"strom": {"name": "Kondensator", "text": "Eine Ladung für den Prallschild", "kristalle": 2, "modell": "ding_kondensator"},
	"schatten": {"name": "Rußbeutel", "text": "60 Sekunden halb so gut zu sehen", "kristalle": 1, "modell": "ding_russbeutel"},
}

## Rohkristalle: Drusen der Grube und Zombies auf allen Etagen (Plan Langzeitspaß: Kristall ist der Motor)
const DRUSE_TREFFER := 3         ## so viele Schüsse oder Schläge, bis eine Druse bricht …
const DRUSE_KRISTALLE := 1       ## … dann fällt so viel heraus; zur nächsten Welle wächst sie nach
const FUND_CHANCE := 0.06        ## so oft lässt ein Zombie einen Rohkristall fallen …
const FUND_KOPF := 0.14          ## … nach einem Kopfschuss so oft …
const FUND_PECH := 30            ## … und spätestens der so vielte Kill ohne Fund bringt einen (keine Durststrecken)
const FUND_SPEZIAL := 0.5        ## ein Spezialgegner so oft …
const FUND_ELITE := 1            ## … ein Elite-Zombie (Meta „elite“, gegner/) immer so viele …
const FUND_BOSS := 8             ## … der Boss einer Etage so viele …
const FUND_ZWISCHENBOSS := 4     ## … und die Bosse dazwischen (Schichtführer, Obersteiger)
## Serie: Kills am Stück, ohne selbst getroffen zu werden. Bei so vielen Kills gibt es so viele Rohkristalle obendrauf;
## nach dem letzten Eintrag beginnt sie von vorn. Ein Treffer am Spieler setzt sie auf null.
const SERIE := [[5, 1], [10, 1], [20, 2]]
const KRISTALLPATRONEN := 1.5    ## Schaden mal diesem …
const KRISTALLPATRONEN_DAUER := 40.0
const RUSSBEUTEL := 0.5          ## Sichtbarkeit mal diesem …
const RUSSBEUTEL_DAUER := 60.0

# Zahlen der Wirkungen (das Schichtwerk rechnet damit)
const SCHMIEDEGRIFF := 1.2
const SPITZGESCHOSS := 0.3
const NACHHALL_PAUSE := 0.5       ## Pause des Stimmrings mal diesem Faktor …
const NACHHALL_STARRE := 1.5      ## … und Starre mal diesem
const WIDERHALL_WEITE := 4.5
const WIDERHALL_STARRE := 1.6
const WIDERHALL_PAUSE := 20.0
const KLANGSTOSS_JEDER := 8
const KLANGSTOSS_WEITE := 5.5
const KLANGSTOSS_SCHADEN := 0.5   ## mal Leben eines normalen Zombies dieser Welle
const OBERTOENE := 1.4
const DICKES_BLUT := 40.0
const NAHT_VERZOEGERUNG := 2.0
const NAHT_RATE := 1.4
const STEHAUF_LEBEN := 30.0
const STEHAUF_WEITE := 4.0
const ADERLASS := 4.0
const GUERTEL := 2
const BRISANZ_RADIUS := 1.3
const BRISANZ_SCHADEN := 1.25
const GLUTNEST_JEDER := 10
const GLUTNEST_WEITE := 3.5
const GLUTNEST_SCHADEN := 1.2     ## mal Leben eines normalen Zombies dieser Welle
const FUNKENMANTEL_SCHADEN := 0.6
const FUNKENMANTEL_STARRE := 0.8
const FUNKENMANTEL_PAUSE := 3.0
const FUNKENMANTEL_WEITE := 3.0
const UEBERDRUCK_WEITE := 3.2
const UEBERDRUCK_WUCHT := 2.4
const SCHNELLGANG_BAHN := 1.25
const SCHNELLGANG_SEIL := 1.4
const RAMMSPORN := 2.0
const KUEHLRIPPEN_HITZE := 0.5
const KUEHLRIPPEN_SCHADEN := 1.25
const STROMSCHIENE_TAKT := 1.5
const STROMSCHIENE_WEITE := 3.0
const STROMSCHIENE_STARRE := 1.0
const RUSS := 0.75
const RUSS_GEDUCKT := 0.5
const SCHLIFF := 1.4
const SCHICHTWECHSEL := 0.12
const MEUCHLER_HEILEN := 20.0
const RUTSCH_WEITE := 1.5
const RUTSCH_SCHADEN := 0.8       ## mal Leben eines normalen Zombies dieser Welle
const RUTSCH_WUCHT := 2.6


static func gibt_es(zweig: String) -> bool:
	return ZWEIGE.has(zweig)


## Alle Ausbauten eines Zweigs in fester Reihenfolge.
static func vorrat(zweig: String) -> Array[String]:
	var liste: Array[String] = []
	for k: String in AUSBAUTEN:
		if String(AUSBAUTEN[k].zweig) == zweig:
			liste.append(k)
	return liste


static func zweig_von(ausbau: String) -> String:
	return String(AUSBAUTEN[ausbau].zweig) if AUSBAUTEN.has(ausbau) else ""


## Was von einem Zweig noch zu haben ist. gekauft: Kennungen, die der Spieler schon hat.
static func offen(zweig: String, gekauft: Array) -> Array[String]:
	var liste: Array[String] = []
	for k in vorrat(zweig):
		if k not in gekauft:
			liste.append(k)
	return liste


## So viele Ausbauten dieses Zweigs hat der Spieler schon.
static func stufe(zweig: String, gekauft: Array) -> int:
	return vorrat(zweig).size() - offen(zweig, gekauft).size()


## Punkte für das nächste Meisterstück der Maschine. nachlass: 0 … 1 (Grubenmarken.nachlass).
static func preis(zweig: String, gekauft: Array, nachlass := 0.0) -> int:
	var roh := PREIS + PREIS_SCHRITT * mini(stufe(zweig, gekauft), WAHL - 1)
	return int(round(roh * (1.0 - clampf(nachlass, 0.0, 0.9)) / 50.0)) * 50


## Chance auf einen Rohkristall von einem normalen Zombie; ohne_fund = Kills seit dem letzten Fund.
static func fund_chance(zone: StringName, ohne_fund := 0) -> float:
	if ohne_fund >= FUND_PECH - 1:
		return 1.0
	return FUND_KOPF if zone == &"kopf" else FUND_CHANCE


## Rohkristalle obendrauf, wenn die Serie gerade diese Länge erreicht (sonst 0).
static func serie_bonus(laenge: int) -> int:
	for s in SERIE:
		if laenge == s[0]:
			return s[1]
	return 0


## Länge, bei der die Serie von vorn beginnt.
static func serie_voll() -> int:
	return SERIE[-1][0]


## Rohkristalle für das nächste Meisterstück der Maschine.
static func kristalle(zweig: String, gekauft: Array) -> int:
	return int(KRISTALLE[mini(stufe(zweig, gekauft), KRISTALLE.size() - 1)])


## Was die Ausgabe nach dem Anwerfen zeigt: je Meisterstück ein festes Fach (links das erste, rechts das zweite),
## schon Gefertigtes bleibt leer ("").
static func angebot(zweig: String, gekauft: Array) -> Array[String]:
	var liste: Array[String] = []
	for k in vorrat(zweig):
		liste.append("" if k in gekauft else k)
	return liste


## Alle Wirkungen der gefertigten Meisterstücke (Kennung → true).
static func wirkungen_von(gekauft: Array) -> Dictionary:
	var w := {}
	for k in gekauft:
		if AUSBAUTEN.has(k):
			for e: String in AUSBAUTEN[k].wirkungen:
				w[e] = true
	return w


## Warum die Maschine gerade kein Meisterstück fertigt ("" = geht). kristalle: was der Spieler bei sich hat.
static func hindernis(zweig: String, gekauft: Array, laeuft: bool, wartet: bool, kristalle_da := 999) -> String:
	if not ZWEIGE.has(zweig):
		return "-"
	if laeuft:
		return "Die Maschine läuft"
	if wartet:
		return "Nimm erst, was in der Ausgabe liegt"
	if offen(zweig, gekauft).is_empty():
		return "Beide Meisterstücke sind gefertigt"
	if kristalle_da < kristalle(zweig, gekauft):
		return "Zu wenig Rohkristalle"
	return ""


## Warum der Trichter gerade nichts fertigt ("" = geht).
static func ding_hindernis(zweig: String, laeuft: bool, wartet: bool, kristalle_da: int) -> String:
	if not DINGE.has(zweig):
		return "-"
	if laeuft:
		return "Die Maschine läuft"
	if wartet:
		return "Nimm erst, was in der Ausgabe liegt"
	if kristalle_da < int(DINGE[zweig].kristalle):
		return "Zu wenig Rohkristalle"
	return ""
