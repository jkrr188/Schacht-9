class_name Herausforderungen
extends RefCounted
## Bestwerte je Map und Modus und die Herausforderungen dazu (dauerhaft, wie der Skilltree). Am Ende einer Partie im
## Bunker (Wellen oder Run) und laufend in der Zombie-Grube werden die Bestwerte nachgeführt; wer dabei das Ziel einer
## Herausforderung erreicht, bekommt einmalig ihre Belohnung: Kernsplitter für den Skilltree und Lackierungen.
## Reine Rechenlogik ohne Szene; Steuerung.herausforderungen hält den Stand und speichert ihn im Abschnitt
## [herausforderungen] von user://einstellungen.cfg. Die Seite dazu: ui/bestenseite.gd.
## „frei“ schaltet Inhalte der Zechenkolonie frei („raum:…“, „karte:…“, „befehl:…“, siehe ist_frei): mehr Abwechslung, nie
## mehr Stärke. Was keine Herausforderung nennt, ist von Anfang an frei.
## Neue Herausforderung: Eintrag in LISTE (wert = Schlüssel aus WERTE, ziel, Belohnung) – die Seite zeigt sie von selbst.

const ABSCHNITT := "herausforderungen"
const QUOTE_AB := 40           ## erst ab so vielen Kills zählt die Kopfschussquote einer Partie
const WERK := "werk"           ## Lackierung ab Werk, immer verfügbar
## Alles, was gemerkt wird. „klein“: je kleiner, desto besser (Zeiten); „summe“: wächst über alle Partien.
const WERTE := {
	"wellen_welle": {"name": "Beste Welle", "gruppe": "wellen"},
	"wellen_welle_schwer": {"name": "Beste Welle auf Schwer", "gruppe": "wellen"},
	"wellen_kills": {"name": "Meiste Kills", "gruppe": "wellen"},
	"wellen_kopf": {"name": "Meiste Kopfschüsse", "gruppe": "wellen"},
	"wellen_quote": {"name": "Beste Kopfschussquote", "gruppe": "wellen", "einheit": "%"},
	"wellen_punkte": {"name": "Meiste Punkte", "gruppe": "wellen"},
	"kolonie_welle": {"name": "Beste Welle in der Kolonie", "gruppe": "kolonie"},
	"kolonie_traeume": {"name": "Aus falschen Räumen aufgewacht", "gruppe": "kolonie", "summe": true},
	"kolonie_schmelzen": {"name": "Waffen umgeschmolzen", "gruppe": "kolonie", "summe": true},
	"kolonie_partien": {"name": "Schichten in der Kolonie", "gruppe": "kolonie", "summe": true},
	"run_abschnitte": {"name": "Abschnitte geschafft", "gruppe": "run"},
	"run_siege": {"name": "Reaktorwesen besiegt", "gruppe": "run", "summe": true},
	"run_bestzeit": {"name": "Schnellster Run", "gruppe": "run", "klein": true, "einheit": "zeit"},
	"run_kills": {"name": "Meiste Kills", "gruppe": "run"},
	"grube_punkte": {"name": "Meiste Punkte", "gruppe": "grube"},
	"grube_serie": {"name": "Längste Kopfschuss-Serie", "gruppe": "grube"},
	"gesamt_kills": {"name": "Kills", "gruppe": "gesamt", "summe": true},
	"gesamt_kopf": {"name": "Kopfschüsse", "gruppe": "gesamt", "summe": true},
	"gesamt_partien": {"name": "Partien und Runs", "gruppe": "gesamt", "summe": true},
	"gesamt_bosse": {"name": "Etagen-Bosse besiegt", "gruppe": "gesamt", "summe": true},
	"saal_direktor": {"name": "Direktorentisch gesprengt", "gruppe": "gesamt", "summe": true},
}
const GRUPPEN := {"kolonie": "Zechenkolonie", "wellen": "Kolonie und Bunker · Wellen", "run": "Bunker · Run", "grube": "Zombie-Grube", "gesamt": "Insgesamt"}
## Tarnungen der Waffen. „farbe“ ist die Kennfarbe (Felder in den Menüs), „art“ das Muster aus waffen/tarnmuster.gd
## (ohne: einfarbig), „stil“ sagt, ob es realistisch oder als Pixel-Art gemalt ist.
const LACKIERUNGEN := {
	"werk": {"name": "Werklack", "farbe": Color(0.3, 0.32, 0.33)},
	"mitternacht": {"name": "Mitternacht", "farbe": Color("354862"), "art": "motiv", "stil": "material"},
	"splitter": {"name": "Forged Carbon", "farbe": Color("414142"), "art": "motiv", "stil": "material"},
	"spannung": {"name": "Bordeaux", "farbe": Color("8b141d"), "art": "motiv", "stil": "material"},
	"rost": {"name": "Feldgrau", "farbe": Color("696840"), "art": "motiv", "stil": "material"},
	"lagekarte": {"name": "Topographie", "farbe": Color("746961"), "art": "motiv", "stil": "material"},
	"platine": {"name": "Kupferader", "farbe": Color("a75b35"), "art": "motiv", "stil": "material"},
	"signal": {"name": "Letzte Einfahrt", "farbe": Color("db9528"), "art": "motiv", "stil": "illustration"},
	"schaedel": {"name": "Totenschicht", "farbe": Color("a63726"), "art": "motiv", "stil": "illustration"},
	"reaktor": {"name": "Kristallabgrund", "farbe": Color("13c4cc"), "art": "motiv", "stil": "illustration"},
	"kohlefaser": {"name": "Gefahrgut", "farbe": Color("d95712"), "art": "motiv", "stil": "illustration"},
	"bunkertarn": {"name": "Rudelführer", "farbe": Color("e3cd96"), "art": "motiv", "stil": "illustration"},
	"glut": {"name": "Herzstillstand", "farbe": Color("ff7405"), "art": "motiv", "stil": "illustration"},
	"rosttarn": {"name": "Damast", "farbe": Color("824228"), "art": "motiv", "stil": "illustration"},
	"altgold": {"name": "Direktor", "farbe": Color("e4ad55"), "art": "motiv", "stil": "illustration"},
	"stoersignal": {"name": "Knochenschlange", "farbe": Color("a43124"), "art": "motiv", "stil": "illustration"},
	"asche": {"name": "Dienstmarke", "farbe": Color("485061"), "art": "motiv", "stil": "illustration"},
	"knochen": {"name": "Totenvogel", "farbe": Color("427272"), "art": "motiv", "stil": "illustration"},
	"kern": {"name": "Das Erwachen", "farbe": Color("e26c14"), "art": "motiv", "stil": "illustration"},
	"direktorenlack": {"name": "Direktorenlack", "farbe": Color("c9a03c"), "art": "motiv", "stil": "material"},
}
const LISTE := {
	# Zechenkolonie: Freispielen
	"eingelebt": {"titel": "Eingelebt", "text": "In der Kolonie Welle 5 erreichen", "wert": "kolonie_welle", "ziel": 5, "frei": ["raum:kristallgarten"]},
	"aufgewacht": {"titel": "Hellwach", "text": "Dich aus einem falschen Raum freikämpfen", "wert": "kolonie_traeume", "ziel": 1, "frei": ["raum:riesenstube", "karte:schlafwandler"]},
	"stammgast": {"titel": "Stammgast", "text": "3 Schichten in der Kolonie beenden", "wert": "kolonie_partien", "ziel": 3, "frei": ["raum:schaltwarte", "befehl:stromsperre"]},
	"schmelzer": {"titel": "Schmelzer", "text": "Eine Waffe bei Bajo umschmelzen", "wert": "kolonie_schmelzen", "ziel": 1, "frei": ["befehl:schmelze"]},
	"zweite_schicht": {"titel": "Zweite Schicht", "text": "In der Kolonie Welle 10 erreichen", "wert": "kolonie_welle", "ziel": 10, "frei": ["karte:doppelschicht", "befehl:sonderschicht"]},
	"schlaflos": {"titel": "Schlaflos", "text": "Dich 5-mal aus falschen Räumen freikämpfen", "wert": "kolonie_traeume", "ziel": 5, "frei": ["befehl:albtraum"]},
	"dritte_schicht": {"titel": "Dritte Schicht", "text": "In der Kolonie Welle 15 erreichen", "wert": "kolonie_welle", "ziel": 15, "frei": ["karte:grossandrang", "befehl:kristallflut"]},
	"inventar": {"titel": "Teil des Inventars", "text": "10 Schichten in der Kolonie beenden", "wert": "kolonie_partien", "ziel": 10, "frei": ["karte:brotzeit"]},
	"ewige_schicht": {"titel": "Ewige Schicht", "text": "In der Kolonie Welle 20 erreichen", "wert": "kolonie_welle", "ziel": 20, "frei": ["befehl:wechselschicht"]},
	# Bunker, Grube, insgesamt
	"erste_schicht": {"titel": "Erste Schicht", "text": "In Kolonie oder Bunker Welle 5 erreichen", "wert": "wellen_welle", "ziel": 5, "splitter": 3, "lackierung": "kohlefaser"},
	"nachtschicht": {"titel": "Nachtschicht", "text": "In Kolonie oder Bunker Welle 10 erreichen", "wert": "wellen_welle", "ziel": 10, "splitter": 6, "lackierung": "rost"},
	"doppelschicht": {"titel": "Doppelschicht", "text": "In Kolonie oder Bunker Welle 15 erreichen", "wert": "wellen_welle", "ziel": 15, "splitter": 10, "lackierung": "signal"},
	"schwerstarbeit": {"titel": "Schwerstarbeit", "text": "Auf Schwer Welle 10 erreichen", "wert": "wellen_welle_schwer", "ziel": 10, "splitter": 8, "lackierung": "reaktor"},
	"kopfarbeit": {"titel": "Kopfarbeit", "text": "25 Kopfschüsse in einer Partie", "wert": "wellen_kopf", "ziel": 25, "splitter": 4, "lackierung": "splitter"},
	"praezision": {"titel": "Präzisionsarbeit", "text": "Jeder zweite Kill ein Kopfschuss (Partie ab %d Kills)" % QUOTE_AB,
		"wert": "wellen_quote", "ziel": 50, "splitter": 5, "lackierung": "knochen"},
	"akkord": {"titel": "Akkord", "text": "100 Kills in einer Partie", "wert": "wellen_kills", "ziel": 100, "splitter": 5, "lackierung": "bunkertarn"},
	"probenehmer": {"titel": "Probenehmer", "text": "Im Run das Stimmlabor schaffen", "wert": "run_abschnitte", "ziel": 2, "splitter": 4, "lackierung": "lagekarte"},
	"kern_gerettet": {"titel": "Kern gesichert", "text": "Das Reaktorwesen besiegen", "wert": "run_siege", "ziel": 1, "splitter": 10, "lackierung": "kern"},
	"eilauftrag": {"titel": "Eilauftrag", "text": "Einen Run in unter 15 Minuten schaffen", "wert": "run_bestzeit", "ziel": 900, "splitter": 8, "lackierung": "spannung"},
	"grubenkoenig": {"titel": "Grubenkönig", "text": "2000 Punkte in der Zombie-Grube", "wert": "grube_punkte", "ziel": 2000, "splitter": 3, "lackierung": "schaedel"},
	"serie": {"titel": "Wie am Fließband", "text": "10 Kopfschüsse in Folge in der Zombie-Grube", "wert": "grube_serie", "ziel": 10, "splitter": 3, "lackierung": "glut"},
	"stamm": {"titel": "Stammbelegschaft", "text": "Insgesamt 500 Kills unter Tage", "wert": "gesamt_kills", "ziel": 500, "splitter": 6, "lackierung": "rosttarn"},
	"dauerbrenner": {"titel": "Dauerbrenner", "text": "10 Partien oder Runs beenden", "wert": "gesamt_partien", "ziel": 10, "splitter": 4, "lackierung": "asche"},
	"altgedient": {"titel": "Altgedient", "text": "Insgesamt 2000 Kills unter Tage", "wert": "gesamt_kills", "ziel": 2000, "splitter": 12, "lackierung": "altgold"},
	"grossverdiener": {"titel": "Großverdiener", "text": "20000 Punkte in einer Partie", "wert": "wellen_punkte", "ziel": 20000, "splitter": 6, "lackierung": "platine"},
	"scharfrichter": {"titel": "Scharfrichter", "text": "Insgesamt 300 Kopfschüsse", "wert": "gesamt_kopf", "ziel": 300, "splitter": 6, "lackierung": "stoersignal"},
	"vorgesetzte": {"titel": "Vorgesetzte", "text": "Einen Etagen-Boss besiegen", "wert": "gesamt_bosse", "ziel": 1, "splitter": 5, "lackierung": "mitternacht"},
	"betriebsrat": {"titel": "Betriebsrat", "text": "Insgesamt 10 Etagen-Bosse besiegen", "wert": "gesamt_bosse", "ziel": 10, "splitter": 12},
	"direktorentisch": {"titel": "Direktorentisch", "text": "In Bajos Spielsaal den Direktorentisch sprengen", "wert": "saal_direktor", "ziel": 1, "splitter": 4, "lackierung": "direktorenlack"},
}

var werte := {}                 ## Schlüssel aus WERTE → Zahl (fehlt = noch nichts)
var erledigt: Array[String] = []   ## Herausforderungen, deren Belohnung schon ausgezahlt ist
var gesehen: Array[String] = []    ## falsche Räume der Kolonie, in denen man schon war (Raumbuch)
var waffenlack := {}
var abschuesse := {}
var ohne_zaehler := {}
var siegel9 := false
var meisterlack := {}
var kopfserie := {}
var meisterwahl := {}
const FREIGABEN := [0,10,25,50]
const NAMEN_MODUL := ["Standard","Relais","Fokus","Drall"]
const NAMES_MODULE := ["Standard","Relay","Focus","Spin"]

func modul(id: String) -> int:
	var n := int(abschuesse.get(id,0))
	var index := int(meisterwahl.get(id,1 if n>=10 else 0))
	return index if index in range(4) and n >= FREIGABEN[index] else 0

func wechseln(id: String) -> void:
	var j := (modul(id)+1)%4
	meisterwahl[id] = j if int(abschuesse.get(id,0)) >= FREIGABEN[j] else 0

func staerke(id: String) -> int:
	return 5+rang(id)

func modultext(id: String) -> String:
	var m := modul(id)
	var titel: String = (NAMES_MODULE if Sprache.englisch() else NAMEN_MODUL)[m]
	if m == 0:
		return titel
	var beschreibung := ["","reload time","spread","recoil"] if Sprache.englisch() else ["","Ladezeit","Streuung","Rückstoß"]
	return "%s · −%d%% %s" % [titel,staerke(id),beschreibung[m]]

func fortschritt(id: String) -> String:
	var n := int(abschuesse.get(id,0))
	var naechstes := ""
	for i in range(1,4):
		if n < FREIGABEN[i]:
			naechstes = (NAMES_MODULE if Sprache.englisch() else NAMEN_MODUL)[i]+" @ "+str(FREIGABEN[i])
			break
	if naechstes == "":
		naechstes = "P%d @ %d" % [rang(id)+1,PRESTIGE[rang(id)]] if rang(id)<PRESTIGE.size() else "MAX"
		if n >= 1500:
			if n < 3000: naechstes = "TRIAL @ 3000"
			elif not pruefung(id): naechstes = "TRIAL · 300 HS"
			elif n < 5000: naechstes = "HORIZON @ 5000"
			elif n < 10000: naechstes = "X @ 10000"
	return "P%d   ·   %d KILLS   ·   %d HS   ›   %s" % [rang(id),n,int(kopfserie.get(id,0)),naechstes]

const PRESTIGE := [50,150,350,750,1500]
const METALL := ["9cbabe","cd8250","d9ecf4","ffcb62","52f5df","ff5044"]

func rang(id: String) -> int:
	var stufe := 0
	for grenze: int in PRESTIGE:
		if int(abschuesse.get(id,0)) < grenze:
			break
		stufe += 1
	return stufe

func verbuchen(id: String) -> bool:
	var vorher := rang(id)
	abschuesse[id] = int(abschuesse.get(id,0))+1
	return rang(id) > vorher

var lackierung := WERK          ## gewählte Lackierung der Waffen


func wert(schluessel: String) -> float:
	return float(werte.get(schluessel, 0))


## Ein Ergebnis eintragen; gibt true zurück, wenn es ein neuer Bestwert ist (Summen wachsen einfach).
func eintragen(schluessel: String, zahl: float) -> bool:
	var art: Dictionary = WERTE[schluessel]
	if zahl <= 0.0:
		return false
	if art.get("summe", false):
		werte[schluessel] = wert(schluessel) + zahl
		return false
	var alt := wert(schluessel)
	var besser := alt <= 0.0 or (zahl < alt if art.get("klein", false) else zahl > alt)
	if besser:
		werte[schluessel] = zahl
	return besser


func ist_erledigt(id: String) -> bool:
	return id in erledigt


## Ziel erreicht? Zeiten zählen erst, wenn es überhaupt eine gibt.
func erreicht(id: String) -> bool:
	var h: Dictionary = LISTE[id]
	var ist := wert(h.wert)
	if WERTE[h.wert].get("klein", false):
		return ist > 0.0 and ist <= float(h.ziel)
	return ist >= float(h.ziel)


## Fortschritt 0 … 1 für den Balken auf der Seite.
func anteil(id: String) -> float:
	if ist_erledigt(id) or erreicht(id):
		return 1.0
	var h: Dictionary = LISTE[id]
	if WERTE[h.wert].get("klein", false):
		return 0.0
	return clampf(wert(h.wert) / float(h.ziel), 0.0, 1.0)


## Ende einer Partie im Bunker (Statistik der Regie): Bestwerte nachführen. Gibt die Zeilen fürs Endbild zurück
## (neue Bestwerte); die frisch geschafften Herausforderungen holt danach abholen().
func partie_melden(statistik: Dictionary, schwierigkeit: int) -> PackedStringArray:
	var zeilen := PackedStringArray()
	var kills := int(statistik.get("kills", 0))
	var kopf := int(statistik.get("kopfschuesse", 0))
	eintragen("gesamt_kills", kills)
	eintragen("gesamt_kopf", kopf)
	eintragen("gesamt_partien", 1)
	eintragen("gesamt_bosse", int(statistik.get("bosse", 0)))
	if statistik.get("run", false):
		var abschnitte := int(statistik.get("abschnitte", 0))
		eintragen("run_abschnitte", abschnitte)
		eintragen("run_kills", kills)
		if abschnitte >= 3 or statistik.get("geschafft", false):   # Etappe 3 ist der Kristallreaktor mit dem Reaktorwesen
			eintragen("run_siege", 1)
		if statistik.get("geschafft", false):
			if eintragen("run_bestzeit", float(statistik.get("zeit", 0.0))):
				zeilen.append(Sprache.t("Neue Bestzeit: %s") % text("run_bestzeit"))
		return zeilen
	var welle := int(statistik.get("welle", 0))
	if statistik.get("kolonie", false):
		eintragen("kolonie_welle", welle)
		eintragen("kolonie_partien", 1)
	if eintragen("wellen_welle", welle):
		zeilen.append(Sprache.t("Neuer Bestwert: Welle %d") % welle)
	if schwierigkeit >= Wellen.Stufe.SCHWER:
		eintragen("wellen_welle_schwer", welle)
	if eintragen("wellen_kills", kills) and kills >= 10:
		zeilen.append(Sprache.t("Neuer Bestwert: %d Kills") % kills)
	eintragen("wellen_kopf", kopf)
	eintragen("wellen_punkte", int(statistik.get("punkte", 0)))
	if kills >= QUOTE_AB:
		eintragen("wellen_quote", floorf(100.0 * kopf / kills))
	return zeilen


## Zombie-Grube: Punkte und beste Serie laufend nachführen.
func grube_melden(punkte: int, beste_serie: int) -> void:
	eintragen("grube_punkte", punkte)
	eintragen("grube_serie", beste_serie)


## Herausforderungen, die jetzt geschafft und noch nicht belohnt sind: als erledigt merken, Lackierungen sind damit
## frei, die Kernsplitter landen im Skilltree. Gibt die Kennungen zurück (leer, wenn nichts Neues).
func abholen(skilltree: Skilltree) -> Array[String]:
	var neu: Array[String] = []
	for id: String in LISTE:
		if not ist_erledigt(id) and erreicht(id):
			erledigt.append(id)
			neu.append(id)
			if skilltree:
				skilltree.splitter += int(LISTE[id].get("splitter", 0))
	return neu


## Eine Zeile je geschaffter Herausforderung: „Herausforderung geschafft: Nachtschicht (+6 Kernsplitter, Lackierung Rostschutz)“.
static func zeile(id: String) -> String:
	return Sprache.t("Herausforderung geschafft: %s (%s)") % [Sprache.t(LISTE[id].titel), belohnung_text(id)]


static func belohnung_text(id: String) -> String:
	var h: Dictionary = LISTE[id]
	var teile := PackedStringArray()
	if int(h.get("splitter", 0)) > 0:
		teile.append(Sprache.t("+%d Kernsplitter") % int(h.splitter))
	if h.has("lackierung"):
		teile.append(Sprache.t("Lackierung %s") % Sprache.t(LACKIERUNGEN[h.lackierung].name))
	for was: String in h.get("frei", []):
		teile.append(frei_text(was))
	return ", ".join(teile)


## Bestwert als Text („12“, „48 %“, „13:05 min“, „–“ ohne Wert).
func text(schluessel: String) -> String:
	var zahl := wert(schluessel)
	if zahl <= 0.0:
		return "–"
	match String(WERTE[schluessel].get("einheit", "")):
		"zeit": return "%d:%02d min" % [int(zahl) / 60, int(zahl) % 60]
		"%": return "%d %%" % int(zahl)
	return str(int(zahl))


## Stand einer Herausforderung als Text („7 / 10“, bei Zeiten der Bestwert).
func stand_text(id: String) -> String:
	var h: Dictionary = LISTE[id]
	if WERTE[h.wert].get("klein", false) or String(WERTE[h.wert].get("einheit", "")) == "%":
		return text(h.wert)
	return "%d / %d" % [mini(int(wert(h.wert)), int(h.ziel)), int(h.ziel)]


# --- Freispielen in der Zechenkolonie -----------------------------------------------------------

## Herausforderung, die einen Inhalt der Kolonie freischaltet ("" = von Anfang an frei). was = „raum:kristallgarten“ …
static func sperre(was: String) -> String:
	for id: String in LISTE:
		if was in LISTE[id].get("frei", []):
			return id
	return ""


## Ist der Inhalt erspielt (oder von Anfang an frei)? So zeigt es das Raumbuch, auch im freien Modus.
func ist_erspielt(was: String) -> bool:
	var id := sperre(was)
	return id == "" or ist_erledigt(id)


## Liegt der Inhalt im Topf? Im freien Modus (Steuerung.frei) ist alles frei, wie bei den Lackierungen.
func ist_frei(was: String) -> bool:
	return Steuerung.frei or ist_erspielt(was)


## Die freien aus einer Liste (art = „raum“, „karte“, „befehl“).
func freie(art: String, namen: Array) -> Array:
	return namen.filter(func(n: String) -> bool: return ist_frei("%s:%s" % [art, n]))


## „Raum Kristallgarten“, „Umbaukarte Großandrang“ …
static func frei_text(was: String) -> String:
	var name := was.get_slice(":", 1)
	match was.get_slice(":", 0):
		"karte": return Sprache.t("Umbaukarte %s") % Sprache.t(String(Akte.KARTEN[name].titel))
		"befehl": return Sprache.t("Schichtbefehl %s") % Sprache.t(String(Akte.BEFEHLE[name].titel))
	return Sprache.t("falscher Raum %s" if Raumvorrat.ist_traum(name) else "Raum %s") % Sprache.t(Raumvorrat.titel(name))


# --- Lackierungen -----------------------------------------------------------------------------

## Frei ist der Werklack und jede Lackierung, deren Herausforderung erledigt ist.
## Im freien Modus (Steuerung.frei, der Entwickler-Modus) sind alle Lackierungen frei.
func lackierung_frei(id: String) -> bool:
	if id == WERK or (Steuerung.frei and LACKIERUNGEN.has(id)):
		return true
	for h: String in erledigt:
		if LISTE.has(h) and LISTE[h].get("lackierung", "") == id:
			return true
	return false


## Ein eigener Werklack ist ebenfalls eine bewusste Abweichung vom Standard.
func lack_fuer(kennung: String) -> String:
	var id := str(waffenlack.get(kennung, lackierung))
	if lackierung_frei(id):
		return id
	return lackierung if lackierung_frei(lackierung) else WERK


func setze_lackierung(id: String, kennung := "") -> bool:
	if not LACKIERUNGEN.has(id) or not lackierung_frei(id):
		return false
	if kennung.is_empty():
		lackierung = id
	elif kennung in Arsenal.ALLE or kennung in Arsenal.SONDER:
		waffenlack[kennung] = id
	else:
		return false
	return true


func lackierung_farbe() -> Color:
	return LACKIERUNGEN[lackierung if LACKIERUNGEN.has(lackierung) else WERK].farbe


## Herausforderung, die eine Lackierung freischaltet ("" beim Werklack).
static func quelle(lack: String) -> String:
	for id: String in LISTE:
		if LISTE[id].get("lackierung", "") == lack:
			return id
	return ""


# --- Speichern ----------------------------------------------------------------------------------

func laden(cfg: ConfigFile) -> void:
	siegel9 = cfg.get_value(ABSCHNITT,"siegel9",false) == true
	meisterlack.clear()
	var ausbau: Variant = cfg.get_value(ABSCHNITT,"meisterlack",{})
	if ausbau is Dictionary:
		for id in ausbau:
			if id is String and ausbau[id] is int:
				meisterlack[id] = clampi(ausbau[id],0,4)
	werte = {}
	erledigt = []
	var gespeichert: Variant = cfg.get_value(ABSCHNITT, "werte", {})
	if gespeichert is Dictionary:
		for schluessel: Variant in gespeichert:
			var zahl: Variant = gespeichert[schluessel]
			if schluessel is String and WERTE.has(schluessel) and (zahl is float or zahl is int) and float(zahl) > 0.0:
				werte[schluessel] = float(zahl)
	var ids: Variant = cfg.get_value(ABSCHNITT, "erledigt", [])
	if ids is Array:
		for id: Variant in ids:
			if id is String and LISTE.has(id) and id not in erledigt:
				erledigt.append(id)
	gesehen = []
	var raeume: Variant = cfg.get_value(ABSCHNITT, "gesehen", [])
	if raeume is Array:
		for r: Variant in raeume:
			if r is String and Raumvorrat.RAEUME.has(r) and r not in gesehen:
				gesehen.append(r)
	abschuesse.clear()
	ohne_zaehler.clear()
	kopfserie.clear()
	meisterwahl.clear()
	for key in ["kopfserie","meisterwahl"]:
		var liste: Variant = cfg.get_value(ABSCHNITT,key,{})
		if liste is Dictionary:
			for id in liste:
				if id is String and liste[id] is int:
					if key == "kopfserie":
						kopfserie[id] = maxi(0,liste[id])
					elif liste[id] in range(4):
						meisterwahl[id] = liste[id]
	var stand: Variant = cfg.get_value(ABSCHNITT,"abschuesse",{})
	if stand is Dictionary:
		for id in stand:
			if id is String and stand[id] is int:
				abschuesse[id] = maxi(0,stand[id])
	var aus: Variant = cfg.get_value(ABSCHNITT,"ohne_zaehler",[])
	if aus is Array:
		for id in aus:
			if id is String:
				ohne_zaehler[id] = true
	waffenlack.clear()
	var auswahl: Variant = cfg.get_value(ABSCHNITT, "waffenlack", {})
	if auswahl is Dictionary:
		for k in Arsenal.ALLE + Arsenal.SONDER:
			if auswahl.has(k) and LACKIERUNGEN.has(auswahl[k]):
				waffenlack[k] = auswahl[k]
	lackierung = WERK
	setze_lackierung(str(cfg.get_value(ABSCHNITT, "lackierung", WERK)))


func speichern(cfg: ConfigFile) -> void:
	cfg.set_value(ABSCHNITT,"siegel9",siegel9)
	cfg.set_value(ABSCHNITT,"meisterlack",meisterlack.duplicate())
	cfg.set_value(ABSCHNITT, "werte", werte.duplicate())
	cfg.set_value(ABSCHNITT, "erledigt", Array(erledigt))
	cfg.set_value(ABSCHNITT, "gesehen", Array(gesehen))
	cfg.set_value(ABSCHNITT, "lackierung", lackierung)
	cfg.set_value(ABSCHNITT,"kopfserie",kopfserie.duplicate())
	cfg.set_value(ABSCHNITT,"meisterwahl",meisterwahl.duplicate())
	cfg.set_value(ABSCHNITT,"abschuesse",abschuesse.duplicate())
	cfg.set_value(ABSCHNITT,"ohne_zaehler",ohne_zaehler.keys())
	cfg.set_value(ABSCHNITT, "waffenlack", waffenlack.duplicate())


const FINISH := ["Original","Foundry","Black Site","Event Horizon","Obsidian"]
func lack_offen(id: String, stufe: int) -> bool:
	if stufe == 4:
		return siegel9
	return stufe in range(4) and int(abschuesse.get(id,0)) >= [0,150,1500,5000][stufe]


func finish(id: String) -> int:
	var stufe := int(meisterlack.get(id,0))
	return stufe if lack_offen(id,stufe) else 0


func lack_weiter(id: String) -> void:
	for i in range(1,6):
		var j := (finish(id)+i)%5
		if lack_offen(id,j):
			meisterlack[id] = j
			return


func pruefung(id: String) -> bool:
	return int(abschuesse.get(id,0)) >= 3000 and int(kopfserie.get(id,0)) >= 300
