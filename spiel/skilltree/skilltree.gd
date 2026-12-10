class_name Skilltree
extends RefCounted
## Dauerhafter Skilltree: Knoten in Zweigen mit mehreren Stufen, bezahlt mit Kernsplittern, verteilt auf drei Seiten (SEITEN):
## Grundschicht, Tiefenschicht (öffnet sich je Zweig hinter dessen Kernstück) und Kuriositäten (Schalter).
## Am Ende jedes Zweigs wartet ein Kernstück, das erst aufgeht, wenn genug Splitter im Zweig stecken.
## Mittelweg für lange Spielzeit: hinten wachsen reine Werte kaum noch; dazu kommen Spielstil-Knoten, Abwägungen und
## Spielereien. Schalter (schalter = true) lernt man einmal und kann sie dann an- und ausschalten (an); im freien Modus
## (Steuerung.frei) sind alle Schalter ohne Lernen verfügbar. Die Perks der Tiefenschicht (ohne Kernstücke) bleiben gelernt,
## wirken aber nur ausgerüstet (an): Es gibt nur plaetze() Plätze, mehr mit höherem Rang. So entscheidet man, was zählt,
## und kann jederzeit kostenlos umstecken. Splitter gibt es am Ende
## jeder Partie im Bunker (partie_abrechnen) und jedem Run (run_abrechnen). Der Stand liegt in Steuerung.skilltree und
## wird mit den Einstellungen gespeichert (Abschnitt „skilltree“). Er wirkt im Bunker (Wellen-Modus und Run).
##
## Einen Knoten ergänzen: eine Zeile in KNOTEN. wirkung nennt je Stufe, was dazukommt (Schlüssel siehe WIRKUNGEN);
## braucht = Knoten, der vorher mindestens auf Stufe braucht_stufe gelernt sein muss. Ein neuer Schlüssel in WIRKUNGEN
## braucht eine Stelle im Spiel, die ihn liest: Bunker._skilltree_anwenden (Werte zum Start) oder Talente (während der Partie).

const ZWEIGE := ["schuetze", "ueberleben", "arkan", "unfug", "wagnis"]
const ZWEIG_NAMEN := {"schuetze": "Schütze", "ueberleben": "Überleben", "arkan": "Arkan", "unfug": "Unfug", "wagnis": "Wagnis"}
const ZWEIG_FARBEN := {"schuetze": Color(1.0, 0.56, 0.2), "ueberleben": Color(0.3, 0.95, 0.62), "arkan": Color(0.72, 0.46, 1.0),
	"unfug": Color(1.0, 0.86, 0.3), "wagnis": Color(1.0, 0.36, 0.34)}
const ZWEIG_UNTERTITEL := {"schuetze": "Kopfschüsse, Munition, Beute", "ueberleben": "Leben, Tempo, nicht totzukriegen",
	"arkan": "Kernsplitter, Glück, Entladungen", "unfug": "Spielereien zum An- und Ausschalten",
"wagnis": "Schwerer spielen, mehr Kernsplitter"}
## Seiten der Skilltree-Seite: welche Zweige nebeneinander stehen. Knoten ohne „seite“ liegen auf Seite 0.
const SEITEN := [
	{"name": "Grundschicht", "zweige": ["schuetze", "ueberleben", "arkan"]},
	{"name": "Tiefenschicht", "zweige": ["schuetze", "ueberleben", "arkan"]},
	{"name": "Kuriositäten", "zweige": ["unfug", "wagnis"]},
]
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
	# Tiefenschicht
	"kopfserie": "Kopfjäger-Serie",
	"patronengurt": "Patronengurt",
	"letzte_kugel": "Letzte Kugel",
	"querschlaeger": "Abpraller-Sprünge",
	"fieberwahn": "schnelleres Jagdfieber",
	"zielmarke": "Zielmarke",
	"kopfsalve": "Kopfsalve",
	"atempause": "Heilung am Wellenende",
	"notration": "Notration",
	"granaten_start": "Handgranaten zum Start",
	"gegenwehr": "Gegenwehr",
	"zweiter_atem": "Zweites Herz lädt schneller",
	"letztes_gefecht": "Letztes Gefecht",
	"splitterspur": "Splitterspur",
	"funkenflug": "Funkenschlag öfter",
	"kernlese": "Handgranaten aus Kills",
	"zeitdehnung": "größere Zeitblasen",
	"kernresonanz": "Kernbruch öfter",
	"splittersturm": "Splittersturm",
	# Kuriositäten
	"konfetti": "Konfetti",
	"quietschen": "Quietschköpfe",
	"ansager": "Ansager",
	"mond": "Mondschwerkraft",
	"finale": "Zeitlupen-Finale",
	"habenichts": "Habenichts",
	"glaskanone": "Glaskanone",
	"blutpreis": "Blutpreis",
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
	# --- Tiefenschicht (Seite 1): öffnet sich hinter dem Kernstück des Zweigs. Eher neue Spielweisen als größere Zahlen.
	# Schütze
	"kopfjaeger": {"zweig": "schuetze", "seite": 1, "name": "Kopfjäger", "stufen": 3, "kosten": [30, 45, 65],
		"wirkung": {"kopfserie": 0.04}, "text": "Kopfschuss-Kills in Folge machen jeden weiteren Kopfschuss stärker; ein Kill in den Körper bricht die Serie",
		"braucht": "abpraller", "braucht_stufe": 1, "platz": Vector2i(0, 0), "symbol": "visier",
		"stufen_text": ["+4 % Kopfschuss-Schaden je Kopfschuss-Kill in Folge (bis 5-mal)", "+8 % je Kopfschuss-Kill in Folge (bis 5-mal)",
			"+12 % je Kopfschuss-Kill in Folge (bis 5-mal)"]},
	"patronengurt": {"zweig": "schuetze", "seite": 1, "name": "Patronengurt", "stufen": 2, "kosten": [40, 60],
		"wirkung": {"patronengurt": 1}, "text": "Kills füllen nach und nach die Reserve auf", "braucht": "kopfjaeger", "braucht_stufe": 1,
		"platz": Vector2i(-1, 1), "symbol": "patrone", "stufen_text": ["Jeder 25. Kill: ein volles Magazin in die Reserve",
			"Jeder 15. Kill: ein volles Magazin in die Reserve"]},
	"letzte_kugel": {"zweig": "schuetze", "seite": 1, "name": "Letzte Kugel", "stufen": 3, "kosten": [35, 55, 80],
		"wirkung": {"letzte_kugel": 1}, "text": "Ein Kill mit der letzten Patrone im Magazin zahlt sich aus", "braucht": "kopfjaeger", "braucht_stufe": 1,
		"platz": Vector2i(1, 1), "symbol": "muenze", "stufen_text": ["Kill mit der letzten Patrone: +50 Punkte", "Kill mit der letzten Patrone: +100 Punkte",
			"Kill mit der letzten Patrone: +150 Punkte"]},
	"querschlaeger": {"zweig": "schuetze", "seite": 1, "name": "Querschläger", "stufen": 2, "kosten": [50, 75],
		"wirkung": {"querschlaeger": 2}, "text": "Abpraller springen öfter weiter", "braucht": "patronengurt", "braucht_stufe": 1,
		"platz": Vector2i(-1, 2), "symbol": "abpraller", "stufen_text": ["Abpraller springen bis zu 6-mal", "Abpraller springen bis zu 8-mal"]},
	"fieberwahn": {"zweig": "schuetze", "seite": 1, "name": "Fieberwahn", "stufen": 2, "kosten": [60, 90],
		"wirkung": {"fieberwahn": 1}, "text": "Jagdfieber packt dich schneller", "braucht": "letzte_kugel", "braucht_stufe": 1,
		"platz": Vector2i(1, 2), "symbol": "flamme", "stufen_text": ["Jagdfieber schon nach 4 schnellen Kills", "Jagdfieber schon nach 3 schnellen Kills"]},
	"zielmarke": {"zweig": "schuetze", "seite": 1, "name": "Zielmarke", "stufen": 2, "kosten": [90, 130],
		"wirkung": {"zielmarke": 1}, "text": "In jeder Welle trägt ein Zombie eine goldene Marke über dem Kopf. Erwisch ihn mit einem Kopfschuss",
		"braucht": "querschlaeger", "braucht_stufe": 1, "platz": Vector2i(0, 3), "symbol": "stern",
		"stufen_text": ["Markierter Zombie, Kopfschuss-Kill: +250 Punkte", "Markierter Zombie, Kopfschuss-Kill: +500 Punkte und 1 Kernsplitter"]},
	"kopfsalve": {"zweig": "schuetze", "seite": 1, "name": "Kopfsalve", "stufen": 1, "kosten": [250], "kern": true, "einsatz": 900,
		"wirkung": {"kopfsalve": 1}, "text": "Im Jagdfieber springt jeder Kopfschuss-Kill gleich zweimal weiter", "braucht": "zielmarke", "braucht_stufe": 1,
		"platz": Vector2i(0, 4), "symbol": "salve", "stufen_text": ["Im Jagdfieber: jeder Kopfschuss-Kill löst zwei Abpraller aus"]},
	# Überleben
	"atempause": {"zweig": "ueberleben", "seite": 1, "name": "Atempause", "stufen": 2, "kosten": [30, 50],
		"wirkung": {"atempause": 0.5}, "text": "Am Ende jeder Welle kommst du wieder zu Kräften", "braucht": "zweites_herz", "braucht_stufe": 1,
		"platz": Vector2i(0, 0), "symbol": "lunge", "stufen_text": ["Wellenende: die Hälfte des fehlenden Lebens heilt", "Wellenende: volles Leben"]},
	"zaeher_hund": {"zweig": "ueberleben", "seite": 1, "name": "Zäher Hund", "stufen": 3, "kosten": [35, 50, 70],
		"wirkung": {"leben": 10.0}, "text": "+10 Leben je Stufe", "braucht": "atempause", "braucht_stufe": 1,
		"platz": Vector2i(-1, 1), "symbol": "herz", "stufen_text": ["+10 Leben", "+20 Leben", "+30 Leben"]},
	"notration": {"zweig": "ueberleben", "seite": 1, "name": "Notration", "stufen": 2, "kosten": [40, 65],
		"wirkung": {"notration": 40.0}, "text": "Einmal je Welle: fällt dein Leben unter ein Viertel, spritzt der Anzug nach", "braucht": "atempause", "braucht_stufe": 1,
		"platz": Vector2i(1, 1), "symbol": "spritze", "stufen_text": ["Unter 25 % Leben: einmal je Welle +40 Leben", "Unter 25 % Leben: einmal je Welle +80 Leben"]},
	"sprengmeister": {"zweig": "ueberleben", "seite": 1, "name": "Sprengmeister", "stufen": 2, "kosten": [50, 75],
		"wirkung": {"granaten_start": 1}, "text": "Du startest mit mehr Handgranaten am Gürtel", "braucht": "zaeher_hund", "braucht_stufe": 1,
		"platz": Vector2i(-1, 2), "symbol": "granate", "stufen_text": ["+1 Handgranate zum Start", "+2 Handgranaten zum Start"]},
	"gegenwehr": {"zweig": "ueberleben", "seite": 1, "name": "Gegenwehr", "stufen": 2, "kosten": [60, 90],
		"wirkung": {"gegenwehr": 0.3}, "text": "Wer dich schlägt, bekommt einen Stromschlag zurück", "braucht": "notration", "braucht_stufe": 1,
		"platz": Vector2i(1, 2), "symbol": "blitz", "stufen_text": ["Getroffen: der Angreifer bekommt einen Schlag zurück (30 % Zombie-Leben)",
			"Getroffen: der Angreifer bekommt einen Schlag zurück (60 % Zombie-Leben)"]},
	"zweiter_atem": {"zweig": "ueberleben", "seite": 1, "name": "Zweiter Atem", "stufen": 2, "kosten": [90, 130],
		"wirkung": {"zweiter_atem": 25.0}, "text": "Das Zweite Herz lädt schneller nach", "braucht": "sprengmeister", "braucht_stufe": 1,
		"platz": Vector2i(0, 3), "symbol": "doppelherz", "stufen_text": ["Zweites Herz lädt in 65 s nach statt in 90 s", "Zweites Herz lädt in 40 s nach statt in 90 s"]},
	"letztes_gefecht": {"zweig": "ueberleben", "seite": 1, "name": "Letztes Gefecht", "stufen": 1, "kosten": [250], "kern": true, "einsatz": 900,
		"wirkung": {"letztes_gefecht": 1}, "text": "Schlägt das Zweite Herz, kämpfst du ein paar Sekunden lang wie entfesselt", "braucht": "zweiter_atem", "braucht_stufe": 1,
		"platz": Vector2i(0, 4), "symbol": "faust", "stufen_text": ["Nach dem Zweiten Herz: 6 s lang heilt jeder Schlag sofort, das Magazin leert sich nicht"]},
	# Arkan
	"splitterspur": {"zweig": "arkan", "seite": 1, "name": "Splitterspur", "stufen": 2, "kosten": [30, 50],
		"wirkung": {"splitterspur": 1}, "text": "Eingesammelte Kernsplitter bringen Punkte und heilen", "braucht": "kernbruch", "braucht_stufe": 1,
		"platz": Vector2i(0, 0), "symbol": "kristall", "stufen_text": ["Kernsplitter eingesammelt: +100 Punkte, +10 Leben", "Kernsplitter eingesammelt: +200 Punkte, +20 Leben"]},
	"funkenflug": {"zweig": "arkan", "seite": 1, "name": "Funkenflug", "stufen": 2, "kosten": [45, 70],
		"wirkung": {"funkenflug": 2}, "text": "Der Funkenschlag lädt schneller", "braucht": "splitterspur", "braucht_stufe": 1,
		"platz": Vector2i(-1, 1), "symbol": "bogen", "stufen_text": ["Funkenschlag schon jeden 10. Kill", "Funkenschlag schon jeden 8. Kill"]},
	"kernlese": {"zweig": "arkan", "seite": 1, "name": "Kernlese", "stufen": 2, "kosten": [45, 70],
		"wirkung": {"kernlese": 1}, "text": "Aus genug Kills formt sich eine Handgranate an deinem Gürtel", "braucht": "splitterspur", "braucht_stufe": 1,
		"platz": Vector2i(1, 1), "symbol": "granate", "stufen_text": ["Jeder 40. Kill: +1 Handgranate", "Jeder 25. Kill: +1 Handgranate"]},
	"zeitdehnung": {"zweig": "arkan", "seite": 1, "name": "Zeitdehnung", "stufen": 2, "kosten": [60, 90],
		"wirkung": {"zeitdehnung": 1}, "text": "Zeitblasen aus Zeitsplitter werden größer und halten länger", "braucht": "funkenflug", "braucht_stufe": 1,
		"platz": Vector2i(-1, 2), "symbol": "uhr", "stufen_text": ["Zeitblasen: 5 m, 4 s, langsamer", "Zeitblasen: 6 m, 5 s, fast Stillstand"]},
	"glueckspilz": {"zweig": "arkan", "seite": 1, "name": "Glückspilz", "stufen": 2, "kosten": [50, 80],
		"wirkung": {"glueck": 0.25}, "text": "Die Rohrpost meint es noch besser mit dir", "braucht": "kernlese", "braucht_stufe": 1,
		"platz": Vector2i(1, 2), "symbol": "kapsel", "stufen_text": ["Rohrpost: noch 25 % öfter Sonderwaffen", "Rohrpost: noch 50 % öfter Sonderwaffen"]},
	"kernresonanz": {"zweig": "arkan", "seite": 1, "name": "Kernresonanz", "stufen": 2, "kosten": [90, 130],
		"wirkung": {"kernresonanz": 5}, "text": "Dein Kern bricht öfter auf", "braucht": "zeitdehnung", "braucht_stufe": 1,
		"platz": Vector2i(0, 3), "symbol": "kern", "stufen_text": ["Kernbruch schon alle 25 Kills", "Kernbruch schon alle 20 Kills"]},
	"splittersturm": {"zweig": "arkan", "seite": 1, "name": "Splittersturm", "stufen": 1, "kosten": [250], "kern": true, "einsatz": 900,
		"wirkung": {"splittersturm": 1}, "text": "Jeder Kernbruch reißt eine Zeitblase auf; wen er tötet, der lässt manchmal einen Kernsplitter fallen",
		"braucht": "kernresonanz", "braucht_stufe": 1, "platz": Vector2i(0, 4), "symbol": "sturm",
		"stufen_text": ["Kernbruch: Zeitblase um dich, jeder Zombie, den er tötet, lässt mit 15 % einen Kernsplitter fallen"]},
	# --- Kuriositäten (Seite 2): Schalter. Einmal lernen, dann im Menü an- und ausschalten.
	# Unfug: nur Spaß, kaum Spielwirkung
	"konfetti": {"zweig": "unfug", "seite": 2, "name": "Konfetti", "stufen": 1, "kosten": [15], "schalter": true,
		"wirkung": {"konfetti": 1}, "text": "Jeder Kill sprüht buntes Konfetti", "platz": Vector2i(0, 0), "symbol": "konfetti",
		"stufen_text": ["Kills sprühen Konfetti"]},
	"quietschen": {"zweig": "unfug", "seite": 2, "name": "Quietschköpfe", "stufen": 1, "kosten": [20], "schalter": true,
		"wirkung": {"quietschen": 1}, "text": "Kopfschuss-Kills quietschen wie ein Gummitier", "braucht": "konfetti", "braucht_stufe": 1,
		"platz": Vector2i(-1, 1), "symbol": "ente", "stufen_text": ["Kopfschuss-Kills quietschen"]},
	"ansager": {"zweig": "unfug", "seite": 2, "name": "Ansager", "stufen": 1, "kosten": [30], "schalter": true,
		"wirkung": {"ansager": 1}, "text": "Schnelle Mehrfach-Kills werden lautstark ausgerufen", "braucht": "quietschen", "braucht_stufe": 1,
		"platz": Vector2i(1, 2), "symbol": "megafon", "stufen_text": ["Doppel! Dreifach! Vierfach! Massaker!"]},
	"mond": {"zweig": "unfug", "seite": 2, "name": "Mondschwerkraft", "stufen": 1, "kosten": [45], "schalter": true,
		"wirkung": {"mond": 1}, "text": "Du springst viel höher und schwebst langsam herunter", "braucht": "ansager", "braucht_stufe": 1,
		"platz": Vector2i(-1, 3), "symbol": "mond", "stufen_text": ["Schwerkraft für dich nur noch 45 %"]},
	"finale": {"zweig": "unfug", "seite": 2, "name": "Zeitlupen-Finale", "stufen": 1, "kosten": [60], "schalter": true,
		"wirkung": {"finale": 1}, "text": "Fällt der letzte Zombie einer Welle, läuft die Welt kurz in Zeitlupe", "braucht": "mond", "braucht_stufe": 1,
		"platz": Vector2i(0, 4), "symbol": "uhr", "stufen_text": ["Wellenende in Zeitlupe"]},
	# Wagnis: Abwägungen, die meisten bringen dafür mehr Kernsplitter
	"habenichts": {"zweig": "wagnis", "seite": 2, "name": "Habenichts", "stufen": 1, "kosten": [25], "schalter": true,
		"wirkung": {"habenichts": 1, "splitter": 0.1}, "text": "Du startest ohne einen einzigen Punkt, bekommst dafür mehr Kernsplitter",
		"platz": Vector2i(0, 0), "symbol": "leer", "stufen_text": ["Start mit 0 Punkten, +10 % Kernsplitter"]},
	"sprinter": {"zweig": "wagnis", "seite": 2, "name": "Sprinter", "stufen": 1, "kosten": [35], "schalter": true,
		"wirkung": {"sprint": 0.2, "nachladen": -0.2}, "text": "Schneller auf den Beinen, langsamer mit den Händen", "braucht": "habenichts", "braucht_stufe": 1,
		"platz": Vector2i(-1, 1), "symbol": "pfeile", "stufen_text": ["+20 % Sprint, aber 25 % langsamer nachladen"]},
	"dickhaeuter": {"zweig": "wagnis", "seite": 2, "name": "Dickhäuter", "stufen": 1, "kosten": [35], "schalter": true,
		"wirkung": {"leben": 50.0, "sprint": -0.15}, "text": "Viel mehr Leben, dafür schwerfällig", "braucht": "sprinter", "braucht_stufe": 1,
		"platz": Vector2i(1, 2), "symbol": "schild", "stufen_text": ["+50 Leben, aber 15 % langsamer sprinten"]},
	"glaskanone": {"zweig": "wagnis", "seite": 2, "name": "Glaskanone", "stufen": 1, "kosten": [50], "schalter": true,
		"wirkung": {"glaskanone": 1, "splitter": 0.15}, "text": "Deine Schüsse treffen härter, dich selbst haut fast alles um", "braucht": "dickhaeuter", "braucht_stufe": 1,
		"platz": Vector2i(-1, 3), "symbol": "glas", "stufen_text": ["+25 % Schaden, nur halbes Leben, +15 % Kernsplitter"]},
	"blutpreis": {"zweig": "wagnis", "seite": 2, "name": "Blutpreis", "stufen": 1, "kosten": [70], "schalter": true,
		"wirkung": {"blutpreis": 1, "splitter": 0.2}, "text": "Nichts aus dem Skilltree heilt dich mehr", "braucht": "glaskanone", "braucht_stufe": 1,
		"platz": Vector2i(0, 4), "symbol": "tropfen", "stufen_text": ["Keine Heilung durch Kills, Wellenende und Splitter, +20 % Kernsplitter"]},
}
## Rang nach allen eingesetzten Kernsplittern: ab so vielen gilt der Titel daneben.
const RAENGE := [[0, "Neuling"], [10, "Schachtgänger"], [30, "Tunnelratte"], [60, "Kernsucher"], [100, "Splitterjäger"],
	[160, "Bunkerveteran"], [240, "Resonanzträger"], [340, "Kernhüter"], [460, "Schachtlegende"], [600, "Tiefengänger"],
	[900, "Schachtmeister"], [1300, "Kernschmied"], [1800, "Resonanzfürst"], [2400, "Hüter der Tiefe"], [3200, "Splitterkönig"],
	[4100, "Herz von Schacht 9"]]
const PLAETZE_START := 3      ## Ausrüst-Plätze für Perks der Tiefenschicht …
const PLAETZE_AB_RANG := 900  ## … und je ein weiterer ab jedem Rang mit so vielen eingesetzten Kernsplittern oder mehr
const KERNSPLITTER_FUND := 1   ## so viel ist ein Kernsplitter wert, den ein Zombie fallen lässt (Kernmagnet)

## Kosten der Knoten aus dem ersten Skilltree (vor den Kernsplittern); gelernte gibt es beim Laden als Splitter zurück.
const ALTE_KNOTEN := {"ausdauer": 1, "montage": 2, "vorrat": 1}
const SPLITTER_JE_ALTEM_PUNKT := 3

var splitter := 0
var stufen := {}          ## Knoten → gelernte Stufen
var an := {}              ## Schalter → true, solange er eingeschaltet ist (wirkt nur, wenn verfuegbar)
var beste_welle := 0


static func knoten_im_zweig(zweig: String) -> Array[String]:
	var liste: Array[String] = []
	for id: String in KNOTEN:
		if KNOTEN[id].zweig == zweig:
			liste.append(id)
	return liste


## Knoten einer Seite (SEITEN), optional nur eines Zweigs.
static func knoten_auf_seite(seite: int, zweig := "") -> Array[String]:
	var liste: Array[String] = []
	for id: String in KNOTEN:
		if seite_von(id) == seite and (zweig == "" or KNOTEN[id].zweig == zweig):
			liste.append(id)
	return liste


static func seite_von(id: String) -> int:
	var k: Dictionary = KNOTEN.get(id, {})
	return int(k.get("seite", 0))


## Perk der Tiefenschicht, der einen Ausrüst-Platz braucht (Kernstücke wirken immer).
static func ist_ausruestbar(id: String) -> bool:
	var k: Dictionary = KNOTEN.get(id, {})
	return seite_von(id) == 1 and not bool(k.get("kern", false))


static func ist_schalter(id: String) -> bool:
	var k: Dictionary = KNOTEN.get(id, {})
	return bool(k.get("schalter", false))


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
## Ein gelernter Schalter ist gleich eingeschaltet.
func lernen(id: String) -> bool:
	if hindernis(id) != "":
		return false
	splitter -= kosten(id, stufe(id))
	stufen[id] = stufe(id) + 1
	if ist_schalter(id) or (ist_ausruestbar(id) and stufe(id) == 1 and belegt() < plaetze()):
		an[id] = true
	return true


## Ausrüst-Plätze für Perks der Tiefenschicht: wachsen mit dem Rang.
func plaetze() -> int:
	var mehr := 0
	var summe := eingesetzt()
	for r: Array in RAENGE:
		if int(r[0]) >= PLAETZE_AB_RANG and summe >= int(r[0]):
			mehr += 1
	return PLAETZE_START + mehr


func belegt() -> int:
	var n := 0
	for id: String in an:
		if ist_ausruestbar(id) and stufe(id) > 0:
			n += 1
	return n


func ausgeruestet(id: String) -> bool:
	return ist_ausruestbar(id) and stufe(id) > 0 and an.has(id)


## Perk der Tiefenschicht an- oder ablegen. "" = geklappt, sonst der Grund (deutsch, wie hindernis).
func ausruesten(id: String) -> String:
	if not ist_ausruestbar(id):
		return "Unbekannt"
	if stufe(id) <= 0:
		return "Noch nicht gelernt"
	if an.has(id):
		an.erase(id)
		return ""
	if belegt() >= plaetze():
		return "Alle Plätze belegt"
	an[id] = true
	return ""


## Ein Schalter lässt sich umlegen, wenn er gelernt ist; im freien Modus jeder.
func verfuegbar(id: String) -> bool:
	return ist_schalter(id) and (stufe(id) > 0 or Steuerung.frei)


func ist_an(id: String) -> bool:
	return an.has(id) and verfuegbar(id)


## Schalter an/aus. false, wenn er (noch) nicht verfügbar ist. Speichern macht der Aufrufer.
func umschalten(id: String) -> bool:
	if not verfuegbar(id):
		return false
	if an.has(id):
		an.erase(id)
	else:
		an[id] = true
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
	an = {}


## Summe aller Wirkungen der gelernten Stufen, z. B. {"leben": 30.0, "startpunkte": 250}. Fehlende Schlüssel = 0.
func wirkung() -> Dictionary:
	var summe := {}
	for id: String in KNOTEN:
		var n := mini(stufe(id), max_stufe(id))
		if ist_schalter(id):
			n = 1 if ist_an(id) else 0
		elif ist_ausruestbar(id) and not an.has(id):
			n = 0
		if n <= 0:
			continue
		var w: Dictionary = KNOTEN[id].wirkung
		for schluessel: String in w:
			summe[schluessel] = summe.get(schluessel, 0) + w[schluessel] * n
	return summe


func laden(cfg: ConfigFile) -> void:
	stufen = {}
	an = {}
	splitter = maxi(0, int(cfg.get_value("skilltree", "splitter", 0)))
	beste_welle = maxi(0, int(cfg.get_value("skilltree", "beste_welle", 0)))
	var gespeichert: Variant = cfg.get_value("skilltree", "stufen", {})
	if gespeichert is Dictionary:
		for id: Variant in gespeichert:
			if id is String and KNOTEN.has(id):
				stufen[id] = clampi(int(gespeichert[id]), 0, max_stufe(id))
	var schalter: Variant = cfg.get_value("skilltree", "an", [])
	if schalter is Array:
		for id: Variant in schalter:
			if id is String and (ist_schalter(id) or ist_ausruestbar(id)):
				an[id] = true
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
	cfg.set_value("skilltree", "an", an.keys())
	for alt in ["punkte", "freigeschaltet"]:
		if cfg.has_section_key("skilltree", alt):
			cfg.erase_section_key("skilltree", alt)
