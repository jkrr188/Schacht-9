class_name Grubenmarken
extends RefCounted
## Die Marken der Kristallgrube: Wer einfährt, nimmt an der Markentafel im Füllort eine Messingmarke vom Haken und
## fährt damit als Steiger, Stimmer, Sanitäter, Sprengmeister, Elektriker oder Hauer an. Jede Marke bringt etwas
## für den Start, eine Gabe, die die ganze Schicht gilt, und ein Fach: An der Maschine dieses Fachs (Zweige) kostet
## jeder Ausbau weniger. Im Koop hängt jede Marke nur einmal an der Tafel, die Rollen ergänzen sich.
## Reine Zahlen und Texte ohne Szene; was die Gaben im Spiel tun, steht im Schichtwerk.
##
## Felder: name · fach (Kennung in Zweige.ZWEIGE) · start (Text) · gabe (Name) · text (was die Gabe tut) ·
## farbe (Emaille der Marke) · nummer (eingeschlagen)

const NACHLASS := 0.25           ## so viel billiger ist die Maschine des eigenen Fachs
const TAUSCH := 1500             ## eine andere Marke nehmen kostet (die erste ist frei, Startausrüstung gibt es nur einmal)
const REIHENFOLGE := ["steiger", "stimmer", "sanitaeter", "sprengmeister", "elektriker", "hauer"]

const LOHN := 0.1                ## Steiger: Anteil mehr Punkte je Kill
const START_PUNKTE := 500        ## Steiger
const GEHOER_RING := 0.7         ## Stimmer: Pause des Stimmrings mal diesem Faktor …
const GEHOER_KERN := 1.2         ## … und Umkreis der Resonanzkerne
const HILFE_LEBEN := 15.0        ## Sanitäter: mehr Leben …
const HILFE_FRUEHER := 1.0       ## … und die Heilung setzt so viele Sekunden früher ein
const NACHSCHUB := 2             ## Sprengmeister: Handgranaten je neuer Welle
const DRAHT := 0.25              ## Elektriker: Nachlass in der Lokwerkstatt
const SCHULE := 1.25             ## Hauer: Nahkampfschaden …
const SCHULE_HEILEN := 6.0       ## … und Leben je Nahkampf-Kill
const HAUER_WAFFE := "keilhaue"

const MARKEN := {
	"steiger": {"name": "Steiger", "fach": "eisen", "nummer": 17, "farbe": Color(0.85, 0.2, 0.12),
		"start": "500 Punkte", "gabe": "Schichtlohn", "text": "10 % mehr Punkte für jeden Kill"},
	"stimmer": {"name": "Stimmer", "fach": "klang", "nummer": 44, "farbe": Color(0.3, 0.85, 0.95),
		"start": "ein Resonanzkern", "gabe": "Absolutes Gehör",
		"text": "Der Stimmring ist schneller wieder bereit, Resonanzkerne treffen weiter"},
	"sanitaeter": {"name": "Sanitäter", "fach": "blut", "nummer": 63, "farbe": Color(0.35, 0.8, 0.4),
		"start": "eine Ladung Prallschild", "gabe": "Erste Hilfe", "text": "+15 Leben, die Heilung setzt früher ein"},
	"sprengmeister": {"name": "Sprengmeister", "fach": "glut", "nummer": 91, "farbe": Color(1.0, 0.6, 0.12),
		"start": "voller Granatgürtel", "gabe": "Sichere Hand",
		"text": "Eigene Granaten verletzen dich nicht, jede Welle bringt zwei"},
	"elektriker": {"name": "Elektriker", "fach": "strom", "nummer": 128, "farbe": Color(0.3, 0.45, 1.0),
		"start": "Scheinwerfer an der Grubenbahn", "gabe": "Kurzer Draht",
		"text": "Ausbauten der Grubenbahn kosten ein Viertel weniger"},
	"hauer": {"name": "Hauer", "fach": "schatten", "nummer": 212, "farbe": Color(0.92, 0.86, 0.7),
		"start": "die Keilhaue", "gabe": "Harte Schule", "text": "+25 % Schaden im Nahkampf, Nahkampf-Kills heilen"},
}


static func gibt_es(kennung: String) -> bool:
	return MARKEN.has(kennung)


static func name_von(kennung: String) -> String:
	return String(MARKEN[kennung].name) if MARKEN.has(kennung) else ""


## Fach der Marke: die Kennung des Zweigs, dessen Maschine für sie billiger ist ("" ohne Marke).
static func fach(kennung: String) -> String:
	return String(MARKEN[kennung].fach) if MARKEN.has(kennung) else ""


## Marke, die zu einem Zweig gehört ("" wenn keine).
static func marke_fuer(zweig: String) -> String:
	for k: String in REIHENFOLGE:
		if String(MARKEN[k].fach) == zweig:
			return k
	return ""


## Nachlass (0 … 1), den die Marke an der Maschine dieses Zweigs bekommt.
static func nachlass(kennung: String, zweig: String) -> float:
	return NACHLASS if kennung != "" and fach(kennung) == zweig else 0.0


## Was das Nehmen kostet: Die erste Marke ist frei, tauschen kostet.
static func preis(hat_schon: String) -> int:
	return 0 if hat_schon == "" else TAUSCH


## Warum man diese Marke gerade nicht nehmen kann ("" = geht). vergeben: Kennungen, die schon jemand trägt.
static func hindernis(kennung: String, eigene: String, vergeben: Array) -> String:
	if not MARKEN.has(kennung):
		return "-"
	if kennung == eigene:
		return "Das ist deine Marke"
	if kennung in vergeben:
		return "Diese Marke trägt schon jemand"
	return ""


## Zwei Zeilen für die Tafel und die Anzeige: was die Marke bringt.
static func zeilen(kennung: String) -> Array[String]:
	if not MARKEN.has(kennung):
		return []
	var m: Dictionary = MARKEN[kennung]
	return [
		Sprache.t("%s: %s") % [Sprache.t(m.gabe), Sprache.t(m.text)],
		Sprache.t("Zum Start: %s") % Sprache.t(m.start),
	]
