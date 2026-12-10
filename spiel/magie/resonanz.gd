class_name Resonanz
extends RefCounted
## Resonanzen: magische Aufladung einer Waffe aus der Resonanzkammer (oder frei im Waffeneditor des Hauptmenüs).
## Eine Waffe trägt höchstens eine Resonanz in Stufe 1 bis 3. Jede Stufe macht die Waffe stärker (Schaden, Magazin)
## und den Effekt kräftiger; Stufe 3 bekommt einen eigenen Schussklang. Die Effekte selbst baut Wirkung (magie/wirkung.gd).
## Hier steht nur Rechenlogik ohne Szene, damit sie headless getestet werden kann.

const GRUPPE_ZIELE := &"resonanz_ziele"   ## alles, was Resonanz-Effekte treffen können (Zombies, Übungsziele)
const STUFEN := 3
const PREISE := [5000, 15000, 30000]       ## Resonanzkammer: Preis für Stufe 1, 2, 3
const ROEMISCH := ["", "I", "II", "III"]

## Reihenfolge = Reihenfolge in der Kammer und im Waffeneditor.
const ARTEN := {
	"singularitaet": {"name": "Singularität", "farbe": Color(0.62, 0.3, 1.0), "info": "reißt Löcher auf, die Zombies einsaugen, festhalten und zerquetschen"},
	"ueberspannung": {"name": "Überspannung", "farbe": Color(0.25, 0.9, 1.0), "info": "lädt Zombies auf, Bögen lähmen, Tote entladen sich"},
	"echo": {"name": "Echo", "farbe": Color(0.75, 0.85, 1.0), "info": "jeder Treffer hallt als Geisterschuss nach und springt weiter"},
	"kristallsaat": {"name": "Kristallsaat", "farbe": Color(0.3, 1.0, 0.45), "info": "Kristalle bremsen, platzen und säen sich weiter"},
	"seelenfaden": {"name": "Seelenfaden", "farbe": Color(1.0, 0.18, 0.22), "info": "Kills heilen und rufen Seelenlichter, die dich schützen"},
	"zeitriss": {"name": "Zeitriss", "farbe": Color(1.0, 0.78, 0.25), "info": "Zeitlupen-Blase, Schaden darin schlägt beim Platzen nochmal zu"},
}


static func name_von(art: String) -> String:
	return Sprache.t(ARTEN[art].name) if ARTEN.has(art) else ""


static func farbe_von(art: String) -> Color:
	return ARTEN[art].farbe if ARTEN.has(art) else Color.WHITE


static func preis(stufe: int) -> int:
	return PREISE[clampi(stufe, 1, STUFEN) - 1]


## Name der aufgeladenen Waffe, z. B. „Sturmgewehr · Singularität II“.
static func waffen_name(waffe: String, art: String, stufe: int) -> String:
	if not ARTEN.has(art) or stufe <= 0:
		return Sprache.t(waffe)
	return "%s · %s %s" % [Sprache.t(waffe), name_von(art), ROEMISCH[clampi(stufe, 1, STUFEN)]]


## Was die Kammer anbietet: dieselbe Resonanz eine Stufe höher, eine andere wieder ab Stufe 1. 0 = nichts mehr (Stufe 3).
static func naechste_stufe(art_jetzt: String, stufe_jetzt: int, art_neu: String) -> int:
	if art_jetzt != art_neu or stufe_jetzt <= 0:
		return 1
	return stufe_jetzt + 1 if stufe_jetzt < STUFEN else 0


## Stärkt die Werte (Kopie aus Aufsaetze.werte) je nach Stufe: Schaden ×2 / ×2,5 / ×3, mehr Magazin und Reserve.
static func verstaerken(w: WaffenDaten, art: String, stufe: int) -> void:
	if not ARTEN.has(art) or stufe <= 0:
		return
	w.schaden *= [2.0, 2.5, 3.0][stufe - 1]
	if w.magazin > 2:
		w.magazin = ceili(w.magazin * (1.25 + 0.1 * stufe))
	w.reserve = ceili(w.reserve * (1.5 + 0.5 * stufe))
	if stufe >= STUFEN:
		w.klang = "resonanz"


# --- Werte der Effekte je Stufe (Schaden als Vielfaches des Waffenschadens) ----------------------------

## Singularität „Ereignishorizont“: jeder ladung-te Treffer reißt ein Loch auf. Es fängt alle Zombies im radius ein,
## zieht sie mit sog m/s zusammen und zerreibt sie im Kern (schaden je Takt); jeder Kill darin verlängert es um hunger
## Sekunden. Am Ende kollabiert es: kollaps × Schaden im kollaps_radius, Druckwelle nach außen.
static func singularitaet(stufe: int) -> Dictionary:
	return {"ladung": [7, 6, 5][stufe - 1], "radius": [4.5, 5.5, 6.5][stufe - 1], "dauer": [2.2, 2.7, 3.2][stufe - 1],
		"sog": [5.0, 6.5, 8.0][stufe - 1], "schaden": [0.3, 0.45, 0.6][stufe - 1], "kollaps": [2.5, 3.5, 5.0][stufe - 1],
		"kollaps_radius": [3.0, 3.5, 4.0][stufe - 1], "hunger": 0.4, "hunger_max": 2.0, "pause": 1.0}


## Überspannung „Kurzschluss“: so viele Treffer bis zur Entladung, Reichweite des Bogens, wie viele er trifft, Schaden.
## Wen der Bogen trifft, der zuckt laehmung Sekunden gelähmt. Stirbt ein aufgeladener Zombie, springt seine Ladung
## trotzdem über (kurzschluss = Anteil des Bogenschadens).
static func ueberspannung(stufe: int) -> Dictionary:
	return {"ladung": [6, 5, 4][stufe - 1], "radius": [5.0, 6.5, 8.0][stufe - 1], "ziele": [3, 5, 8][stufe - 1],
		"schaden": [3.0, 4.0, 5.5][stufe - 1], "laehmung": [0.5, 0.8, 1.1][stufe - 1], "kurzschluss": [0.5, 0.7, 1.0][stufe - 1]}


## Echo „Widerhall“: Anteil des Treffers, der als Geisterschuss zurückkommt, und nach wie vielen Sekunden. Ist das Ziel
## dann tot, springt das Echo zum nächsten Zombie im Umkreis sprung. nachhall: Anteil eines zweiten Echos (Stufe III).
static func echo(stufe: int) -> Dictionary:
	return {"anteil": [0.4, 0.6, 0.85][stufe - 1], "verzug": 0.35, "sprung": [6.0, 8.0, 10.0][stufe - 1],
		"nachhall": [0.0, 0.0, 0.5][stufe - 1]}


## Kristallsaat „Splitterbrut“: Chance pro Treffer, Zeit bis zum Platzen, Splitter-Radius, Schaden. Der Träger läuft
## mit bremse seines Tempos; stirbt er vorher, platzt der Kristall sofort. Splitter säen mit Chance saat neue Kristalle
## in die Getroffenen (höchstens tiefe Generationen).
static func kristallsaat(stufe: int) -> Dictionary:
	return {"chance": [0.25, 0.35, 0.5][stufe - 1], "zeit": 1.2, "radius": [3.0, 3.6, 4.2][stufe - 1],
		"schaden": [4.0, 5.5, 7.5][stufe - 1], "bremse": [0.7, 0.6, 0.5][stufe - 1], "saat": [0.0, 0.35, 0.6][stufe - 1], "tiefe": 2}


## Seelenfaden „Seelenwacht“: Heilung pro Kill, Anteil des Schadens, der bei Treffern zurückfließt. Jeder Kill ruft
## ein Seelenlicht (höchstens lichter), das um den Spieler kreist und sich auf den ersten Zombie stürzt, der ihm näher
## als weite kommt (licht_schaden × Waffenschaden).
static func seelenfaden(stufe: int) -> Dictionary:
	return {"heilung": [8.0, 14.0, 22.0][stufe - 1], "raub": [0.0, 0.03, 0.06][stufe - 1], "lichter": [1, 2, 3][stufe - 1],
		"licht_schaden": [3.0, 4.0, 5.5][stufe - 1], "weite": 4.5, "licht_dauer": 30.0}


## Zeitriss „Zeitschuld“: jeder ladung-te Treffer reißt eine Blase auf (Radius, Dauer, Tempo-Faktor darin). Was Zombies
## in der Blase an Schaden nehmen, wird gemerkt und beim Platzen noch einmal ausgezahlt (Anteil schuld).
static func zeitriss(stufe: int) -> Dictionary:
	return {"ladung": [9, 8, 7][stufe - 1], "radius": [4.0, 5.0, 6.0][stufe - 1], "dauer": [3.0, 4.0, 5.0][stufe - 1],
		"faktor": [0.4, 0.28, 0.15][stufe - 1], "schuld": [0.5, 0.75, 1.0][stufe - 1], "pause": 2.0}


## Zählt einen Treffer zu stand hinzu; [neuer Stand, true], wenn noetig erreicht ist (dann beginnt es wieder bei 0).
static func laden(stand: int, noetig: int) -> Array:
	var neu := stand + 1
	if neu >= noetig:
		return [0, true]
	return [neu, false]


## Überspannung: zählt die Ladung eines Ziels hoch; true, wenn sie sich jetzt entlädt (Ladung beginnt dann bei 0).
static func aufladen(ladung: int, stufe: int) -> Array:
	return laden(ladung, int(ueberspannung(stufe).ladung))
