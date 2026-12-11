class_name Resonanz
extends RefCounted
## Resonanzen: magische Aufladung einer Waffe aus der Resonanzkammer (oder frei im Waffeneditor des Hauptmenüs).
## Eine Waffe trägt höchstens eine Resonanz in Stufe I oder II. Stufe I („gestimmt“) ist fürs mittlere bis späte Spiel:
## doppelter Schaden und mehr, deutlich sichtbar, der Effekt in voller Form. Stufe II („entfesselt“) legt kräftig nach
## und schaltet je Resonanz einen eigenen Effekt frei (STUFE_ZWEI), dazu eigenen Schussklang und Glut an der Waffe.
## Alte Speicherstände mit Stufe III werden beim Laden auf II begrenzt (Ausruestung.bereinigen, Waffe.resonanz_setzen).
## Die Effekte selbst baut Wirkung (magie/wirkung.gd). Hier steht nur Rechenlogik ohne Szene, damit sie headless
## getestet werden kann.

const GRUPPE_ZIELE := &"resonanz_ziele"   ## alles, was Resonanz-Effekte treffen können (Zombies, Übungsziele)
const STUFEN := 2
const PREISE := [5000, 20000]             ## Resonanzkammer: Preis für Stufe I und II
const ROEMISCH := ["", "I", "II"]

## Was Stufe II je Resonanz freischaltet (Name und kurze Beschreibung, für Kammer und Waffeneditor).
const STUFE_ZWEI := {
	"singularitaet": ["Tochterlöcher", "der Kollaps reißt zwei kleine Löcher auf, die Entkommene wieder einfangen"],
	"ueberspannung": ["Kugelblitz", "jede Entladung lässt einen Kugelblitz zurück, der durch die Horde zieht"],
	"echo": ["Geisterschütze", "ein Geisterbild der Waffe schwebt neben dir, feuert die Echos und rächt jeden Kill"],
	"kristallsaat": ["Dornenfeld", "platzende Kristalle lassen Dornen aus dem Boden schießen, die bremsen und schneiden"],
	"seelenfaden": ["Seelennova", "in Not platzen deine Seelenlichter: rote Nova, Zombies fliegen, du heilst"],
	"zeitriss": ["Stillstand", "in der Blase steht die Zeit erst ganz still, danach zahlt sie die Schuld voll aus"],
}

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


## Stufe aus einem Speicherstand oder einer Eingabe: 0 bleibt 0, alles darüber höchstens STUFEN (altes III wird II).
static func stufe_begrenzen(stufe: int) -> int:
	return clampi(stufe, 0, STUFEN)


## Name und Beschreibung des Effekts, den Stufe II freischaltet.
static func zwei_name(art: String) -> String:
	return Sprache.t(STUFE_ZWEI[art][0]) if STUFE_ZWEI.has(art) else ""


static func zwei_info(art: String) -> String:
	return Sprache.t(STUFE_ZWEI[art][1]) if STUFE_ZWEI.has(art) else ""


## Name der aufgeladenen Waffe, z. B. „Sturmgewehr · Singularität II“.
static func waffen_name(waffe: String, art: String, stufe: int) -> String:
	if not ARTEN.has(art) or stufe <= 0:
		return Sprache.t(waffe)
	return "%s · %s %s" % [Sprache.t(waffe), name_von(art), ROEMISCH[clampi(stufe, 1, STUFEN)]]


## Was die Kammer anbietet: dieselbe Resonanz eine Stufe höher, eine andere wieder ab Stufe I. 0 = nichts mehr (Stufe II).
static func naechste_stufe(art_jetzt: String, stufe_jetzt: int, art_neu: String) -> int:
	if art_jetzt != art_neu or stufe_jetzt <= 0:
		return 1
	return stufe_jetzt + 1 if stufe_jetzt < STUFEN else 0


## Stärkt die Werte (Kopie aus Aufsaetze.werte) je nach Stufe: Schaden ×2,25 / ×3,25, mehr Magazin und Reserve.
## Stufe II bekommt den eigenen Schussklang „resonanz“.
static func verstaerken(w: WaffenDaten, art: String, stufe: int) -> void:
	if not ARTEN.has(art) or stufe <= 0:
		return
	stufe = clampi(stufe, 1, STUFEN)
	w.schaden *= [2.25, 3.25][stufe - 1]
	if w.magazin > 2:
		w.magazin = ceili(w.magazin * [1.4, 1.6][stufe - 1])
	w.reserve = ceili(w.reserve * [2.25, 3.0][stufe - 1])
	if stufe >= STUFEN:
		w.klang = "resonanz"


static func _s(stufe: int) -> int:
	return clampi(stufe, 1, STUFEN) - 1


# --- Werte der Effekte je Stufe (Schaden als Vielfaches des Waffenschadens) ----------------------------

## Singularität „Ereignishorizont“: jeder ladung-te Treffer reißt ein Loch auf. Es fängt alle Zombies im radius ein,
## zieht sie mit sog m/s zusammen und zerreibt sie im Kern (schaden je Takt); jeder Kill darin verlängert es um hunger
## Sekunden. Am Ende kollabiert es: kollaps × Schaden im kollaps_radius, Druckwelle nach außen.
## Stufe II „Tochterlöcher“: der Kollaps reißt toechter kleine Löcher (tochter_dauer s, halber Radius) auf.
static func singularitaet(stufe: int) -> Dictionary:
	var i := _s(stufe)
	return {"ladung": [6, 4][i], "radius": [5.0, 6.8][i], "dauer": [2.4, 3.4][i],
		"sog": [5.8, 8.5][i], "schaden": [0.38, 0.65][i], "kollaps": [3.0, 5.5][i],
		"kollaps_radius": [3.2, 4.2][i], "hunger": 0.4, "hunger_max": 2.0, "pause": 1.0,
		"toechter": [0, 2][i], "tochter_dauer": 1.4}


## Überspannung „Kurzschluss“: so viele Treffer bis zur Entladung, Reichweite des Bogens, wie viele er trifft, Schaden.
## Wen der Bogen trifft, der zuckt laehmung Sekunden gelähmt. Stirbt ein aufgeladener Zombie, springt seine Ladung
## trotzdem über (kurzschluss = Anteil des Bogenschadens). Stufe II „Kugelblitz“: jede Entladung lässt einen Kugelblitz
## zurück (höchstens Kugelblitz.HOECHSTENS), der kugel_dauer s lang alle kugel_takt s den Nächsten im Umkreis
## kugel_weite trifft (kugel_schaden × Waffenschaden, kurze Lähmung).
static func ueberspannung(stufe: int) -> Dictionary:
	var i := _s(stufe)
	return {"ladung": [5, 4][i], "radius": [6.0, 8.5][i], "ziele": [4, 8][i],
		"schaden": [3.5, 5.5][i], "laehmung": [0.65, 1.2][i], "kurzschluss": [0.6, 1.0][i],
		"kugelblitz": [0, 1][i], "kugel_dauer": 4.0, "kugel_takt": 0.35, "kugel_weite": 4.5, "kugel_schaden": 1.2}


## Echo „Widerhall“: Anteil des Treffers, der als Geisterschuss zurückkommt, und nach wie vielen Sekunden. Ist das Ziel
## dann tot, springt das Echo zum nächsten Zombie im Umkreis sprung. Stufe II „Geisterschütze“: ein zweites Echo mit
## dem Anteil nachhall, und jeder Kill lässt das Geisterbild auf den nächsten Zombie feuern (rache × Waffenschaden).
static func echo(stufe: int) -> Dictionary:
	var i := _s(stufe)
	return {"anteil": [0.5, 0.85][i], "verzug": 0.35, "sprung": [7.0, 10.0][i],
		"nachhall": [0.0, 0.5][i], "rache": [0.0, 1.6][i]}


## Kristallsaat „Splitterbrut“: Chance pro Treffer, Zeit bis zum Platzen, Splitter-Radius, Schaden. Der Träger läuft
## mit bremse seines Tempos; stirbt er vorher, platzt der Kristall sofort. Stufe II: Splitter säen mit Chance saat neue
## Kristalle in die Getroffenen (höchstens tiefe Generationen), und jedes Platzen hinterlässt ein „Dornenfeld“
## (dornen_radius, dornen_dauer s; darin bremse dornen_bremse und je Takt dornen_schaden × Waffenschaden).
static func kristallsaat(stufe: int) -> Dictionary:
	var i := _s(stufe)
	return {"chance": [0.3, 0.5][i], "zeit": 1.2, "radius": [3.3, 4.4][i],
		"schaden": [4.8, 7.5][i], "bremse": [0.65, 0.5][i], "saat": [0.0, 0.6][i], "tiefe": 2,
		"dornen_radius": [0.0, 2.2][i], "dornen_dauer": 3.0, "dornen_bremse": 0.4, "dornen_schaden": 0.7}


## Seelenfaden „Seelenwacht“: Heilung pro Kill, Anteil des Schadens, der bei Treffern zurückfließt. Jeder Kill ruft
## ein Seelenlicht (höchstens lichter), das um den Spieler kreist und sich auf den ersten Zombie stürzt, der ihm näher
## als weite kommt (licht_schaden × Waffenschaden). Stufe II „Seelennova“: fällt das Leben unter nova_schwelle, platzen
## alle Lichter in einer Nova (nova_schaden × Waffenschaden je Licht im nova_radius, Stoß, nova_heilung je Licht),
## danach nova_pause Sekunden Ruhe.
static func seelenfaden(stufe: int) -> Dictionary:
	var i := _s(stufe)
	return {"heilung": [11.0, 22.0][i], "raub": [0.02, 0.06][i], "lichter": [2, 3][i],
		"licht_schaden": [3.5, 5.5][i], "weite": 4.5, "licht_dauer": 30.0,
		"nova_schwelle": [0.0, 0.35][i], "nova_radius": 6.0, "nova_schaden": 3.0, "nova_heilung": 15.0, "nova_pause": 20.0}


## Zeitriss „Zeitschuld“: jeder ladung-te Treffer reißt eine Blase auf (Radius, Dauer, Tempo-Faktor darin). Was Zombies
## in der Blase an Schaden nehmen, wird gemerkt und beim Platzen noch einmal ausgezahlt (Anteil schuld).
## Stufe II „Stillstand“: die ersten stillstand Sekunden steht die Zeit für alle darin ganz still.
static func zeitriss(stufe: int) -> Dictionary:
	var i := _s(stufe)
	return {"ladung": [8, 6][i], "radius": [4.5, 6.0][i], "dauer": [3.5, 5.0][i],
		"faktor": [0.33, 0.15][i], "schuld": [0.6, 1.0][i], "pause": 2.0, "stillstand": [0.0, 1.4][i]}


## Zählt einen Treffer zu stand hinzu; [neuer Stand, true], wenn noetig erreicht ist (dann beginnt es wieder bei 0).
static func laden(stand: int, noetig: int) -> Array:
	var neu := stand + 1
	if neu >= noetig:
		return [0, true]
	return [neu, false]


## Überspannung: zählt die Ladung eines Ziels hoch; true, wenn sie sich jetzt entlädt (Ladung beginnt dann bei 0).
static func aufladen(ladung: int, stufe: int) -> Array:
	return laden(ladung, int(ueberspannung(stufe).ladung))
