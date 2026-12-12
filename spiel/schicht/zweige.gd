class_name Zweige
extends RefCounted
## Die Zweige der Stationsmaschinen: Jede Station der Kristallgrube hat eine Maschine, die für Punkte anläuft und danach
## drei Ausbauten aus ihrem Zweig anbietet. Einen davon nimmt man, die anderen gehen zurück in den Vorrat. Jeder Ausbau
## gilt die ganze Schicht und ist nur einmal zu haben; mit jedem Kauf an derselben Maschine steigt ihr Preis. Die Marke
## (Grubenmarken) macht die Maschine des eigenen Fachs billiger.
##   Fallhammer (Brecherhalle) · Eisen: Waffen und Munition
##   Klangbad (Stimmlabor) · Klang: Resonanz
##   Blutwäsche (Lazarett) · Blut: Leben und Hilfe
##   Zündkammer (Kristallreaktor) · Glut: Sprengstoff und Energie
##   Umformer (Turbinenhalle) · Strom: Technik und Grubenbahn
##   Lampenstube (Kaue) · Schatten: Nahkampf, Tempo, Tarnung
## Reine Zahlen und Regeln ohne Szene; was ein Ausbau im Spiel tut, steht im Schichtwerk.
##
## Einen Ausbau ergänzen: eine Zeile in AUSBAUTEN (mit seinem Zweig) und ein Zweig in Schichtwerk.ausbau_anwenden.

const PREIS := 1500              ## erster Ausbau an einer Maschine …
const PREIS_SCHRITT := 750       ## … jeder weitere kostet so viel mehr
const WAHL := 3                  ## so viele bietet die Maschine an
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

const AUSBAUTEN := {
	# Eisen
	"hartkern": {"zweig": "eisen", "name": "Hartkern", "text": "+15 % Schaden"},
	"schmiedegriff": {"zweig": "eisen", "name": "Schmiedegriff", "text": "20 % schneller nachladen"},
	"volle_taschen": {"zweig": "eisen", "name": "Volle Taschen", "text": "Munition voll, jede neue Welle bringt ein Magazin je Waffe"},
	"spitzgeschoss": {"zweig": "eisen", "name": "Spitzgeschoss", "text": "+30 % Kopfschussschaden"},
	"stahlmantel": {"zweig": "eisen", "name": "Stahlmantel", "text": "Kugeln durchschlagen einen Zombie mehr"},
	# Klang
	"kerntasche": {"zweig": "klang", "name": "Kerntasche", "text": "Ein Resonanzkern sofort, Platz für einen mehr"},
	"nachhall": {"zweig": "klang", "name": "Nachhall", "text": "Der Stimmring ist doppelt so schnell bereit, die Starre hält länger"},
	"widerhall": {"zweig": "klang", "name": "Widerhall", "text": "Trifft dich ein Schlag, erstarren die Zombies ringsum"},
	"klangstoss": {"zweig": "klang", "name": "Klangstoß", "text": "Jeder achte Kill wirft die Zombies um dich zurück"},
	"obertoene": {"zweig": "klang", "name": "Obertöne", "text": "Resonanzkerne treffen 40 % weiter"},
	# Blut
	"dickes_blut": {"zweig": "blut", "name": "Dickes Blut", "text": "+40 maximales Leben"},
	"schnelle_naht": {"zweig": "blut", "name": "Schnelle Naht", "text": "Die Heilung setzt nach 2 Sekunden ein und läuft schneller"},
	"stehauf": {"zweig": "blut", "name": "Stehauf", "text": "Einmal je Welle überlebst du einen tödlichen Schlag"},
	"aderlass": {"zweig": "blut", "name": "Aderlass", "text": "Jeder Kill heilt 4 Leben"},
	"schildwache": {"zweig": "blut", "name": "Schildwache", "text": "Jede neue Welle lädt eine Ladung des Prallschilds"},
	# Glut
	"grosser_guertel": {"zweig": "glut", "name": "Großer Gürtel", "text": "Platz für zwei Handgranaten mehr, Gürtel sofort voll"},
	"brisanz": {"zweig": "glut", "name": "Brisanz", "text": "Handgranaten: 30 % größerer Umkreis, 25 % mehr Schaden"},
	"glutnest": {"zweig": "glut", "name": "Glutnest", "text": "Jeder zehnte Kill geht in einer Stichflamme auf"},
	"funkenmantel": {"zweig": "glut", "name": "Funkenmantel", "text": "Wer dich schlägt, bekommt einen Stromschlag"},
	"ueberdruck": {"zweig": "glut", "name": "Überdruck", "text": "Nachladen mit leerem Magazin stößt Zombies weg"},
	# Strom
	"schnellgang": {"zweig": "strom", "name": "Schnellgang", "text": "Grubenbahn 25 % schneller, Seilbahn 40 % schneller"},
	"rammsporn": {"zweig": "strom", "name": "Rammsporn", "text": "Die Grubenbahn rammt doppelt so hart"},
	"kuehlrippen": {"zweig": "strom", "name": "Kühlrippen", "text": "Bordgeschütz: halb so schnell heiß, 25 % mehr Schaden"},
	"stromschiene": {"zweig": "strom", "name": "Stromschiene", "text": "Die besetzte Grubenbahn lähmt Zombies am Gleis"},
	"ueberbrueckt": {"zweig": "strom", "name": "Überbrückt", "text": "Schotte kosten ein Viertel weniger"},
	# Schatten
	"russgesicht": {"zweig": "schatten", "name": "Rußgesicht", "text": "25 % schwerer zu sehen, geduckt 50 %"},
	"scharfer_schliff": {"zweig": "schatten", "name": "Scharfer Schliff", "text": "+40 % Schaden im Nahkampf"},
	"schichtwechsel": {"zweig": "schatten", "name": "Schichtwechsel", "text": "12 % schneller sprinten"},
	"meuchler": {"zweig": "schatten", "name": "Meuchler", "text": "Lautlose Kills von hinten heilen 20 Leben und zählen doppelt"},
	"rutschpartie": {"zweig": "schatten", "name": "Rutschpartie", "text": "Rutschen reißt Zombies von den Beinen"},
}

# Zahlen der Ausbauten (das Schichtwerk rechnet damit)
const HARTKERN := 1.15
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
const UEBERBRUECKT := 0.75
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


## Preis des nächsten Laufs der Maschine. nachlass: 0 … 1 (Grubenmarken.nachlass).
static func preis(zweig: String, gekauft: Array, nachlass := 0.0) -> int:
	var roh := PREIS + PREIS_SCHRITT * stufe(zweig, gekauft)
	return int(round(roh * (1.0 - clampf(nachlass, 0.0, 0.9)) / 50.0)) * 50


## Zieht bis zu WAHL verschiedene Ausbauten, die es noch gibt.
static func ziehen(zufall: RandomNumberGenerator, zweig: String, gekauft: Array, anzahl := WAHL) -> Array[String]:
	var rest := offen(zweig, gekauft)
	var wahl: Array[String] = []
	while wahl.size() < anzahl and not rest.is_empty():
		var i := zufall.randi() % rest.size()
		wahl.append(rest[i])
		rest.remove_at(i)
	return wahl


## Warum die Maschine gerade nicht anläuft ("" = geht).
static func hindernis(zweig: String, gekauft: Array, laeuft: bool, wartet: bool) -> String:
	if not ZWEIGE.has(zweig):
		return "-"
	if laeuft:
		return "Die Maschine läuft"
	if wartet:
		return "Nimm erst einen der drei Ausbauten"
	if offen(zweig, gekauft).is_empty():
		return "Dieser Zweig ist ausgeschöpft"
	return ""
