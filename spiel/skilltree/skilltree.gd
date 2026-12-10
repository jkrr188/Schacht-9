class_name Skilltree
extends RefCounted
## Dauerhafter Skilltree: Knoten in drei Zweigen mit mehreren Stufen, bezahlt mit Kernsplittern. Am Ende jedes Zweigs
## wartet ein Kernstück, das erst aufgeht, wenn genug Splitter im Zweig stecken. Splitter gibt es am Ende
## jeder Partie im Bunker (partie_abrechnen) und jedem Run (run_abrechnen). Der Stand liegt in Steuerung.skilltree und
## wird mit den Einstellungen gespeichert (Abschnitt „skilltree“). Er wirkt im Bunker (Wellen-Modus und Run).
##
## Einen Knoten ergänzen: eine Zeile in KNOTEN. wirkung nennt je Stufe, was dazukommt (Schlüssel siehe WIRKUNGEN);
## braucht = Knoten, der vorher mindestens auf Stufe braucht_stufe gelernt sein muss. Ein neuer Schlüssel in WIRKUNGEN
## braucht eine Stelle im Spiel, die ihn liest: Bunker._skilltree_anwenden (Werte zum Start) oder Talente (während der Partie).

const ZWEIGE := ["schuetze", "ueberleben", "arkan"]
const ZWEIG_NAMEN := {"schuetze": "Schütze", "ueberleben": "Überleben", "arkan": "Arkan"}
const ZWEIG_FARBEN := {"schuetze": Color(1.0, 0.56, 0.2), "ueberleben": Color(0.3, 0.95, 0.62), "arkan": Color(0.72, 0.46, 1.0)}
const ZWEIG_UNTERTITEL := {"schuetze": "Kopfschüsse, Munition, Beute", "ueberleben": "Leben, Tempo, nicht totzukriegen",
	"arkan": "Kernsplitter, Glück, Entladungen"}
## Was ein Knoten bewirken kann und wie es im Spiel heißt (für die Zusammenfassung auf der Skilltree-Seite).
## Die Schlüssel ab „kopfgeld“ wirken während der Partie über Talente (skilltree/talente.gd).
const WIRKUNGEN := {
	"startpunkte": "Punkte zum Start",
	"kopfschuss": "Kopfschuss-Schaden",
	"nachladen": "schneller nachladen",
	"leben": "Leben",
	"sprint": "schneller sprinten",
	"anzug_plaetze": "Anzugplatz",
	"glueck": "Sonderwaffen aus der Rohrpost",
	"splitter": "Kernsplitter",
	"kopfgeld": "Punkte je Kopfschuss-Kill",
	"nachschub": "Schuss zurück je Kopfschuss-Kill",
	"jagdfieber": "Jagdfieber",
	"abpraller": "Abpraller",
	"lebensfunke": "Leben je Kill",
	"adrenalin": "Adrenalin",
	"dickes_fell": "weniger Schaden",
	"zweites_herz": "Zweites Herz",
	"kernmagnet": "Kernsplitter von Zombies",
	"bunkerzins": "Zinsen je Welle",
	"funkenschlag": "Funkenschlag",
	"zeitsplitter": "Zeitsplitter",
	"kernbruch": "Kernbruch",
}
## platz = (Spalte -1…1, Reihe 0…4) im Baum des Zweigs, symbol = Bild im Knoten (ui/skillknoten.gd),
## stufen_text = was die Stufe bringt (Summe bis dahin). kern = Kernstück am Ende des Zweigs: braucht zusätzlich
## einsatz Kernsplitter, die schon in diesem Zweig stecken.
const KNOTEN := {
	# Schütze
	"ruhige_hand": {"zweig": "schuetze", "name": "Ruhige Hand", "stufen": 3, "kosten": [3, 5, 8],
		"wirkung": {"kopfschuss": 0.1}, "text": "+10 % Kopfschuss-Schaden je Stufe",
		"platz": Vector2i(0, 0), "symbol": "visier", "stufen_text": ["+10 % Kopfschuss-Schaden", "+20 % Kopfschuss-Schaden", "+30 % Kopfschuss-Schaden"]},
	"schnellgriff": {"zweig": "schuetze", "name": "Schnellgriff", "stufen": 3, "kosten": [4, 6, 9],
		"wirkung": {"nachladen": 0.08}, "text": "Nachladen 8 % schneller je Stufe", "braucht": "ruhige_hand", "braucht_stufe": 1,
		"platz": Vector2i(-1, 1), "symbol": "magazin", "stufen_text": ["8 % schneller nachladen", "16 % schneller nachladen", "24 % schneller nachladen"]},
	"kopfgeld": {"zweig": "schuetze", "name": "Kopfgeld", "stufen": 3, "kosten": [4, 7, 11],
		"wirkung": {"kopfgeld": 20}, "text": "Kopfschuss-Kills bringen 20 Punkte mehr je Stufe", "braucht": "ruhige_hand", "braucht_stufe": 1,
		"platz": Vector2i(1, 1), "symbol": "muenze", "stufen_text": ["+20 Punkte je Kopfschuss-Kill", "+40 Punkte je Kopfschuss-Kill", "+60 Punkte je Kopfschuss-Kill"]},
	"kaltes_blut": {"zweig": "schuetze", "name": "Kaltes Blut", "stufen": 2, "kosten": [8, 13],
		"wirkung": {"nachschub": 1}, "text": "Ein Kopfschuss-Kill schiebt Patronen aus der Reserve ins Magazin", "braucht": "schnellgriff", "braucht_stufe": 2,
		"platz": Vector2i(-1, 2), "symbol": "patrone", "stufen_text": ["Kopfschuss-Kill: 1 Patrone sofort ins Magazin", "Kopfschuss-Kill: 2 Patronen sofort ins Magazin"]},
	"kriegskasse": {"zweig": "schuetze", "name": "Kriegskasse", "stufen": 2, "kosten": [6, 10],
		"wirkung": {"startpunkte": 250}, "text": "+250 Punkte zum Start je Stufe", "braucht": "kopfgeld", "braucht_stufe": 1,
		"platz": Vector2i(1, 2), "symbol": "kiste", "stufen_text": ["+250 Punkte zum Start", "+500 Punkte zum Start"]},
	"jagdfieber": {"zweig": "schuetze", "name": "Jagdfieber", "stufen": 3, "kosten": [12, 18, 26],
		"wirkung": {"jagdfieber": 1}, "text": "Fünf Kills in vier Sekunden: eine Weile leert sich das Magazin nicht", "braucht": "kaltes_blut", "braucht_stufe": 1,
		"platz": Vector2i(0, 3), "symbol": "flamme", "stufen_text": ["5 Kills in 4 s: 4 s endloses Magazin", "5 Kills in 4 s: 5 s endloses Magazin", "5 Kills in 4 s: 6 s endloses Magazin"]},
	"abpraller": {"zweig": "schuetze", "name": "Abpraller", "stufen": 1, "kosten": [40], "kern": true, "einsatz": 90,
		"wirkung": {"abpraller": 1}, "text": "Jeder Kopfschuss-Kill springt weiter zum nächsten Kopf, immer wieder", "braucht": "jagdfieber", "braucht_stufe": 1,
		"platz": Vector2i(0, 4), "symbol": "abpraller", "stufen_text": ["Kopfschuss-Kills springen auf den nächsten Zombie über (bis zu 4-mal, jeder Sprung kann wieder töten)"]},
	# Überleben
	"zaeh": {"zweig": "ueberleben", "name": "Zäh", "stufen": 3, "kosten": [3, 5, 8],
		"wirkung": {"leben": 15.0}, "text": "+15 Leben je Stufe",
		"platz": Vector2i(0, 0), "symbol": "herz", "stufen_text": ["+15 Leben", "+30 Leben", "+45 Leben"]},
	"lange_beine": {"zweig": "ueberleben", "name": "Lange Beine", "stufen": 2, "kosten": [4, 7],
		"wirkung": {"sprint": 0.06}, "text": "Sprint 6 % schneller je Stufe", "braucht": "zaeh", "braucht_stufe": 1,
		"platz": Vector2i(-1, 1), "symbol": "pfeile", "stufen_text": ["Sprint 6 % schneller", "Sprint 12 % schneller"]},
	"lebensfunke": {"zweig": "ueberleben", "name": "Lebensfunke", "stufen": 3, "kosten": [4, 7, 11],
		"wirkung": {"lebensfunke": 3.0}, "text": "Jeder Kill heilt dich ein wenig", "braucht": "zaeh", "braucht_stufe": 1,
		"platz": Vector2i(1, 1), "symbol": "funke", "stufen_text": ["Jeder Kill heilt 3 Leben", "Jeder Kill heilt 6 Leben", "Jeder Kill heilt 9 Leben"]},
	"anzugtasche": {"zweig": "ueberleben", "name": "Anzugtasche", "stufen": 1, "kosten": [14],
		"wirkung": {"anzug_plaetze": 1}, "text": "ein fünfter Platz im Anzug", "braucht": "lange_beine", "braucht_stufe": 1,
		"platz": Vector2i(-1, 2), "symbol": "tasche", "stufen_text": ["Ein fünfter Platz im Anzug"]},
	"adrenalin": {"zweig": "ueberleben", "name": "Adrenalin", "stufen": 2, "kosten": [7, 12],
		"wirkung": {"adrenalin": 1}, "text": "Getroffen: Zombies dicht bei dir taumeln, du sprintest schneller", "braucht": "lebensfunke", "braucht_stufe": 1,
		"platz": Vector2i(1, 2), "symbol": "blitz", "stufen_text": ["Getroffen: Nahe Zombies taumeln 0,7 s, 3 s lang +15 % Sprint",
			"Getroffen: Nahe Zombies taumeln 1 s, 3 s lang +30 % Sprint"]},
	"dickes_fell": {"zweig": "ueberleben", "name": "Dickes Fell", "stufen": 3, "kosten": [10, 16, 24],
		"wirkung": {"dickes_fell": 0.08}, "text": "Schläge der Zombies treffen weniger hart", "braucht": "adrenalin", "braucht_stufe": 1,
		"platz": Vector2i(0, 3), "symbol": "schild", "stufen_text": ["8 % weniger Schaden", "16 % weniger Schaden", "24 % weniger Schaden"]},
	"zweites_herz": {"zweig": "ueberleben", "name": "Zweites Herz", "stufen": 1, "kosten": [40], "kern": true, "einsatz": 90,
		"wirkung": {"zweites_herz": 1}, "text": "Einmal je Welle: ein tödlicher Schlag lässt dich stehen und wirft alle Zombies um", "braucht": "dickes_fell", "braucht_stufe": 1,
		"platz": Vector2i(0, 4), "symbol": "doppelherz", "stufen_text": ["Einmal je Welle: Statt zu sterben stehst du mit halbem Leben wieder, eine Druckwelle wirft alle Zombies in 7 m zu Boden"]},
	# Arkan
	"kernsinn": {"zweig": "arkan", "name": "Kernsinn", "stufen": 3, "kosten": [3, 6, 9],
		"wirkung": {"splitter": 0.1}, "text": "+10 % Kernsplitter je Stufe",
		"platz": Vector2i(0, 0), "symbol": "kristall", "stufen_text": ["+10 % Kernsplitter", "+20 % Kernsplitter", "+30 % Kernsplitter"]},
	"glueckskapsel": {"zweig": "arkan", "name": "Glückskapsel", "stufen": 2, "kosten": [5, 9],
		"wirkung": {"glueck": 0.35}, "text": "Rohrpost: öfter Sonderwaffen", "braucht": "kernsinn", "braucht_stufe": 1,
		"platz": Vector2i(-1, 1), "symbol": "kapsel", "stufen_text": ["Rohrpost: 35 % öfter Sonderwaffen", "Rohrpost: 70 % öfter Sonderwaffen"]},
	"kernmagnet": {"zweig": "arkan", "name": "Kernmagnet", "stufen": 2, "kosten": [5, 9],
		"wirkung": {"kernmagnet": 1}, "text": "Spezialgegner lassen Kernsplitter fallen, die du einsammelst", "braucht": "kernsinn", "braucht_stufe": 1,
		"platz": Vector2i(1, 1), "symbol": "magnet", "stufen_text": ["Spezialgegner lassen 1 Kernsplitter fallen",
			"Spezialgegner lassen 2 fallen, jeder 30. Zombie einen"]},
	"bunkerzins": {"zweig": "arkan", "name": "Bunkerzins", "stufen": 3, "kosten": [6, 10, 15],
		"wirkung": {"bunkerzins": 0.04}, "text": "Am Ende jeder Welle Zinsen auf deine Punkte", "braucht": "glueckskapsel", "braucht_stufe": 1,
		"platz": Vector2i(-1, 2), "symbol": "zins", "stufen_text": ["Wellenende: 4 % Zinsen (höchstens 250)", "Wellenende: 8 % Zinsen (höchstens 500)",
			"Wellenende: 12 % Zinsen (höchstens 750)"]},
	"funkenschlag": {"zweig": "arkan", "name": "Funkenschlag", "stufen": 3, "kosten": [8, 13, 19],
		"wirkung": {"funkenschlag": 1}, "text": "Jeder 12. Kill entlädt einen Blitzbogen auf nahe Zombies", "braucht": "kernmagnet", "braucht_stufe": 1,
		"platz": Vector2i(1, 2), "symbol": "bogen", "stufen_text": ["Jeder 12. Kill: Blitzbogen auf 2 Zombies", "Jeder 12. Kill: Blitzbogen auf 3 Zombies",
			"Jeder 12. Kill: Blitzbogen auf 4 Zombies"]},
	"zeitsplitter": {"zweig": "arkan", "name": "Zeitsplitter", "stufen": 2, "kosten": [12, 20],
		"wirkung": {"zeitsplitter": 0.08}, "text": "Kopfschuss-Kills reißen manchmal eine Zeitblase auf", "braucht": "funkenschlag", "braucht_stufe": 1,
		"platz": Vector2i(0, 3), "symbol": "uhr", "stufen_text": ["8 % je Kopfschuss-Kill: Zeitblase, darin Zeitlupe", "16 % je Kopfschuss-Kill: Zeitblase, darin Zeitlupe"]},
	"kernbruch": {"zweig": "arkan", "name": "Kernbruch", "stufen": 1, "kosten": [45], "kern": true, "einsatz": 90,
		"wirkung": {"kernbruch": 1}, "text": "Alle 30 Kills bricht dein Kern auf: Blitze treffen jeden Zombie um dich", "braucht": "zeitsplitter", "braucht_stufe": 1,
		"platz": Vector2i(0, 4), "symbol": "kern", "stufen_text": ["Alle 30 Kills: Kernbruch trifft jeden Zombie in 10 m mit freier Sicht"]},
}
## Rang nach allen eingesetzten Kernsplittern: ab so vielen gilt der Titel daneben.
const RAENGE := [[0, "Neuling"], [10, "Schachtgänger"], [30, "Tunnelratte"], [60, "Kernsucher"], [100, "Splitterjäger"],
	[160, "Bunkerveteran"], [240, "Resonanzträger"], [340, "Kernhüter"], [460, "Schachtlegende"], [560, "Herz von Schacht 9"]]
const KERNSPLITTER_FUND := 1   ## so viel ist ein Kernsplitter wert, den ein Zombie fallen lässt (Kernmagnet)

## Kosten der Knoten aus dem ersten Skilltree (vor den Kernsplittern); gelernte gibt es beim Laden als Splitter zurück.
const ALTE_KNOTEN := {"ausdauer": 1, "montage": 2, "vorrat": 1}
const SPLITTER_JE_ALTEM_PUNKT := 3

var splitter := 0
var stufen := {}          ## Knoten → gelernte Stufen
var beste_welle := 0


static func knoten_im_zweig(zweig: String) -> Array[String]:
	var liste: Array[String] = []
	for id: String in KNOTEN:
		if KNOTEN[id].zweig == zweig:
			liste.append(id)
	return liste


static func max_stufe(id: String) -> int:
	var k: Dictionary = KNOTEN.get(id, {})
	return k.get("stufen", 0)


## Kosten der nächsten Stufe (stufe_jetzt = schon gelernte Stufen); -1 = ausgereizt.
static func kosten(id: String, stufe_jetzt: int) -> int:
	var k: Dictionary = KNOTEN.get(id, {})
	var liste: Array = k.get("kosten", [])
	return int(liste[stufe_jetzt]) if stufe_jetzt >= 0 and stufe_jetzt < liste.size() else -1


## Kernsplitter für eine Partie: je überstandene Welle drei, dazu einer je acht Kills, mit Bonus aus dem Skilltree.
static func splitter_fuer(welle: int, kills: int, bonus := 0.0) -> int:
	var roh := maxi(welle - 1, 0) * 3 + maxi(kills, 0) / 8
	return int(round(roh * (1.0 + bonus)))


func stufe(id: String) -> int:
	return stufen.get(id, 0)


## Grund, warum die nächste Stufe nicht geht ("" = geht).
func hindernis(id: String) -> String:
	if not KNOTEN.has(id):
		return "Unbekannt"
	var k: Dictionary = KNOTEN[id]
	if stufe(id) >= int(k.stufen):
		return "Ausgereizt"
	var vorher: String = k.get("braucht", "")
	var noetig: int = k.get("braucht_stufe", 1)
	if vorher != "" and stufe(vorher) < noetig:
		return "Erst %s Stufe %d" % [KNOTEN[vorher].name, noetig]
	var schwelle: int = k.get("einsatz", 0)
	if einsatz(k.zweig) < schwelle:
		return "Erst %d Kernsplitter in %s" % [schwelle, ZWEIG_NAMEN[k.zweig]]
	if splitter < kosten(id, stufe(id)):
		return "Zu wenig Kernsplitter"
	return ""


## hindernis() zum Anzeigen, in der eingestellten Sprache (hindernis selbst bleibt deutsch: Vergleiche hängen daran).
func hindernis_text(id: String) -> String:
	var grund := hindernis(id)
	if not grund.begins_with("Erst "):
		return Sprache.t(grund)
	var k: Dictionary = KNOTEN[id]
	var vorher: String = k.get("braucht", "")
	if vorher != "" and grund.ends_with("Stufe %d" % int(k.get("braucht_stufe", 1))):
		return Sprache.t("Erst %s Stufe %d") % [Sprache.t(KNOTEN[vorher].name), int(k.get("braucht_stufe", 1))]
	return Sprache.t("Erst %d Kernsplitter in %s") % [int(k.get("einsatz", 0)), Sprache.t(ZWEIG_NAMEN[k.zweig])]


## Lernt die nächste Stufe. Gibt false zurück, wenn es nicht geht. Speichern macht der Aufrufer (Steuerung._speichern).
func lernen(id: String) -> bool:
	if hindernis(id) != "":
		return false
	splitter -= kosten(id, stufe(id))
	stufen[id] = stufe(id) + 1
	return true


## Kernsplitter, die schon in den Knoten eines Zweigs stecken (für die Kernstücke).
func einsatz(zweig: String) -> int:
	var summe := 0
	for id: String in stufen:
		if KNOTEN.has(id) and KNOTEN[id].zweig == zweig:
			for s in mini(int(stufen[id]), max_stufe(id)):
				summe += kosten(id, s)
	return summe


## Alle eingesetzten Kernsplitter (für den Rang).
func eingesetzt() -> int:
	var summe := 0
	for zweig: String in ZWEIGE:
		summe += einsatz(zweig)
	return summe


## Rang zu eingesetzten Kernsplittern: {"nummer": 1…, "titel", "von", "bis"} (bis = -1 beim höchsten Rang).
static func rang(splitter_eingesetzt: int) -> Dictionary:
	var i := 0
	while i + 1 < RAENGE.size() and splitter_eingesetzt >= int(RAENGE[i + 1][0]):
		i += 1
	return {"nummer": i + 1, "titel": RAENGE[i][1], "von": RAENGE[i][0], "bis": RAENGE[i + 1][0] if i + 1 < RAENGE.size() else -1}


## Was die Stufe n eines Knotens bringt (n = 1 …); "" für Stufe 0.
static func stufen_text(id: String, n: int) -> String:
	var liste: Array = KNOTEN.get(id, {}).get("stufen_text", [])
	return String(liste[n - 1]) if n >= 1 and n <= liste.size() else ""


## Das nächste lohnende Ziel: die günstigste Stufe, die nur noch an Kernsplittern hängt.
## {"id", "kosten", "fehlt"} (fehlt 0 = geht schon jetzt), leer, wenn alles gelernt ist.
func naechstes_ziel() -> Dictionary:
	var bestes := {}
	for id: String in KNOTEN:
		var grund := hindernis(id)
		if grund != "" and grund != "Zu wenig Kernsplitter":
			continue
		var preis := kosten(id, stufe(id))
		if bestes.is_empty() or preis < int(bestes.kosten):
			bestes = {"id": id, "kosten": preis, "fehlt": maxi(preis - splitter, 0)}
	return bestes


## Eine Zeile für das Endbild: was als Nächstes im Skilltree wartet.
func ziel_text() -> String:
	var ziel := naechstes_ziel()
	if ziel.is_empty():
		return Sprache.t("Skilltree komplett: %s") % Sprache.t(rang(eingesetzt()).titel)
	var k: Dictionary = KNOTEN[ziel.id]
	var name: String = (Sprache.t("Kernstück ") if k.get("kern", false) else "") + Sprache.t(k.name)
	if int(ziel.fehlt) == 0:
		return Sprache.t("Im Skilltree wartet %s: jetzt lernbar") % name
	return Sprache.t("Nächstes Ziel: %s, noch %d Kernsplitter") % [name, ziel.fehlt]


## Ein Kernsplitter, den ein Zombie fallen ließ, wird gleich gutgeschrieben (Kernmagnet). Speichern macht der Aufrufer.
func fund_gutschreiben(menge: int) -> void:
	splitter += maxi(menge, 0)


## Splitter einer Partie gutschreiben und die beste Welle merken; gibt die Menge zurück.
func partie_abrechnen(welle: int, kills: int) -> int:
	var menge := splitter_fuer(welle, kills, float(wirkung().get("splitter", 0.0)))
	splitter += menge
	beste_welle = maxi(beste_welle, welle)
	return menge


## Splitter eines Runs gutschreiben (die Menge rechnet Run.splitter_roh), mit Bonus aus Kernsinn; gibt die Menge zurück.
func run_abrechnen(roh: int) -> int:
	var menge := roundi(maxi(roh, 0) * (1.0 + float(wirkung().get("splitter", 0.0))))
	splitter += menge
	return menge


## Alles verlernen, die Kernsplitter kommen vollständig zurück.
func zuruecksetzen() -> void:
	for id: String in stufen:
		for s in int(stufen[id]):
			splitter += kosten(id, s)
	stufen = {}


## Summe aller Wirkungen der gelernten Stufen, z. B. {"leben": 30.0, "startpunkte": 250}. Fehlende Schlüssel = 0.
func wirkung() -> Dictionary:
	var summe := {}
	for id: String in stufen:
		if not KNOTEN.has(id):
			continue
		var n := mini(int(stufen[id]), max_stufe(id))
		var w: Dictionary = KNOTEN[id].wirkung
		for schluessel: String in w:
			summe[schluessel] = summe.get(schluessel, 0) + w[schluessel] * n
	return summe


func laden(cfg: ConfigFile) -> void:
	stufen = {}
	splitter = maxi(0, int(cfg.get_value("skilltree", "splitter", 0)))
	beste_welle = maxi(0, int(cfg.get_value("skilltree", "beste_welle", 0)))
	var gespeichert: Variant = cfg.get_value("skilltree", "stufen", {})
	if gespeichert is Dictionary:
		for id: Variant in gespeichert:
			if id is String and KNOTEN.has(id):
				stufen[id] = clampi(int(gespeichert[id]), 0, max_stufe(id))
	# erster Skilltree: übrige Punkte und gelernte Knoten werden zu Kernsplittern
	var alt := maxi(0, int(cfg.get_value("skilltree", "punkte", 0)))
	var ids: Variant = cfg.get_value("skilltree", "freigeschaltet", [])
	if ids is Array:
		for id: Variant in ids:
			if id is String and ALTE_KNOTEN.has(id):
				alt += int(ALTE_KNOTEN[id])
	splitter += alt * SPLITTER_JE_ALTEM_PUNKT


func speichern(cfg: ConfigFile) -> void:
	cfg.set_value("skilltree", "splitter", splitter)
	cfg.set_value("skilltree", "stufen", stufen)
	cfg.set_value("skilltree", "beste_welle", beste_welle)
	for alt in ["punkte", "freigeschaltet"]:
		if cfg.has_section_key("skilltree", alt):
			cfg.erase_section_key("skilltree", alt)
