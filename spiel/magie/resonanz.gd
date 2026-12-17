class_name Resonanz
extends RefCounted
## Resonanzen: magische Aufladung einer Waffe aus der Resonanzkammer (oder frei im Waffeneditor des Hauptmenüs).
## Eine Waffe trägt höchstens eine Resonanz in Stufe I oder II. Stufe I („gestimmt“) ist fürs mittlere bis späte Spiel:
## doppelter Schaden und mehr, deutlich sichtbar, der Effekt in voller Form. Stufe II („entfesselt“) legt kräftig nach
## und schaltet je Resonanz einen eigenen Effekt frei (STUFE_ZWEI), dazu eigenen Schussklang und Glut an der Waffe.
## Alte Speicherstände mit Stufe III werden beim Laden auf II begrenzt (Ausruestung.bereinigen, Waffe.resonanz_setzen).
## Mit der Waffenleiter (I bis X) wachsen die Effekte stetig mit (Grade, werte(), pracht(), KRONE auf X).
## Die Effekte selbst baut Wirkung (magie/wirkung.gd). Hier steht nur Rechenlogik ohne Szene, damit sie headless
## getestet werden kann.

const GRUPPE_ZIELE := &"resonanz_ziele"   ## alles, was Resonanz-Effekte treffen können (Zombies, Übungsziele)
const STUFEN := 2
const PREISE := [5000, 20000]             ## Resonanzkammer: Preis für Stufe I und II
const ROEMISCH := ["", "I", "II"]

## Was Stufe II je Resonanz freischaltet (Name und kurze Beschreibung, für Kammer und Waffeneditor).
const STUFE_ZWEI := {
	"singularitaet": ["Tochterlöcher", "der Kollaps reißt kleine Löcher auf, die Entkommene wieder einfangen"],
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


# --- Grade: die Effekte wachsen mit der Waffenstufe I bis X ------------------------------------------------
# Jede Stufe der Waffenleiter macht den Effekt ihrer Resonanz größer, schneller und prächtiger (Grad 1 bis 10).
# Grad 1 entspricht der alten Form I, Grad 5 (AB_ZWEI) der alten Form II mit ihrem zweiten Effekt (STUFE_ZWEI),
# Grad 10 krönt jede Resonanz mit einem dritten Effekt (KRONE). Dazwischen steigen die Zahlen stetig (_k), das Bild
# wächst mit pracht(). Relikte haben keine Leiter: Form I zählt als Grad RELIKT[1], Form II als RELIKT[2].

const GRADE := 10
const AB_ZWEI := 5            ## ab diesem Grad wirkt die zweite Form (Waffenleiter.AB_ENTFESSELT)
const KRONE_AB := 10          ## auf diesem Grad die Krone
const RELIKT := [0, 4, 8]     ## Grad eines Relikts in Form I bzw. II
## Wie prächtig das Bild ist (Funken, Ringe, Größe, Glut); 1 und 2 sind die alten Formen I und II.
const PRACHT := [1.0, 1.15, 1.3, 1.45, 2.0, 2.25, 2.5, 2.75, 3.0, 3.5]

## Was Grad X je Resonanz zusätzlich tut (Name und kurze Beschreibung, für Kammer, Rüstwerk und Waffeneditor).
const KRONE := {
	"singularitaet": ["Schwarzer Stern", "jedes Tochterloch reißt beim Kollaps noch ein Loch auf: eine Kaskade aus Implosionen"],
	"ueberspannung": ["Gewitter", "jede Entladung ruft Blitzschläge von der Decke auf die Zombies in der Nähe"],
	"echo": ["Geisterchor", "tötet ein Echo, hallt es weiter zum nächsten Zombie, bis zu dreimal"],
	"kristallsaat": ["Kristallwald", "Dornenfelder bersten am Ende und schießen Splitter in alle Richtungen"],
	"seelenfaden": ["Seelensturm", "Seelenlichter stürzen sich bis zu dreimal auf Zombies, bevor sie verglühen"],
	"zeitriss": ["Zeitbruch", "die Blase zerspringt wie Glas und zahlt die Zeitschuld ein zweites Mal aus"],
}


## Was auf genau diesem Grad dazukommt (Name des zweiten Effekts auf AB_ZWEI, der Krone auf X), sonst "".
static func neu_auf(art: String, grad: int) -> String:
	if grad == AB_ZWEI:
		return zwei_name(art)
	if grad == KRONE_AB:
		return krone_name(art)
	return ""


static func grad_von_form(form: int) -> int:
	return [0, 1, AB_ZWEI][clampi(form, 0, STUFEN)]


## Form auf diesem Grad: 0 keine, 1 (Grad 1 bis 4), 2 (ab AB_ZWEI).
static func form(grad: int) -> int:
	if grad <= 0:
		return 0
	return 2 if grad >= AB_ZWEI else 1


static func krone(grad: int) -> bool:
	return grad >= KRONE_AB


static func pracht(grad: int) -> float:
	return float(PRACHT[clampi(grad, 1, GRADE) - 1])


static func krone_name(art: String) -> String:
	return Sprache.t(KRONE[art][0]) if KRONE.has(art) else ""


static func krone_info(art: String) -> String:
	return Sprache.t(KRONE[art][1]) if KRONE.has(art) else ""


## Stetig steigender Wert: a auf Grad 1, b auf AB_ZWEI, c auf Grad 10 (dazwischen gerade Linien).
static func _k(grad: int, a: float, b: float, c: float) -> float:
	var g := clampi(grad, 1, GRADE)
	if g <= AB_ZWEI:
		return lerpf(a, b, float(g - 1) / float(AB_ZWEI - 1))
	return lerpf(b, c, float(g - AB_ZWEI) / float(GRADE - AB_ZWEI))


## Wie _k, aber erst ab AB_ZWEI (darunter 0): der zweite Effekt wächst von b bis c.
static func _k2(grad: int, b: float, c: float) -> float:
	return _k(grad, 0.0, b, c) if grad >= AB_ZWEI else 0.0


## Alle Werte einer Resonanz auf diesem Grad (1 bis 10), mit "stufe" (Form) und "grad".
static func werte(art: String, grad: int) -> Dictionary:
	var g := clampi(grad, 1, GRADE)
	var w: Dictionary = {}
	match art:
		"singularitaet":
			w = _singularitaet(g)
		"ueberspannung":
			w = _ueberspannung(g)
		"echo":
			w = _echo(g)
		"kristallsaat":
			w = _kristallsaat(g)
		"seelenfaden":
			w = _seelenfaden(g)
		"zeitriss":
			w = _zeitriss(g)
	w.stufe = form(g)
	w.grad = g
	w.krone = krone(g)
	return w


# --- Werte der Effekte (Schaden als Vielfaches des Waffenschadens; der wächst mit der Leiter selbst) ---------
# Die Funktionen mit Namen der Resonanz nehmen die alte Form 1 oder 2 (Grad 1 bzw. AB_ZWEI); neue Aufrufe nehmen werte().

## Singularität „Ereignishorizont“: jeder ladung-te Treffer reißt ein Loch auf. Es fängt alle Zombies im radius ein,
## zieht sie mit sog m/s zusammen und zerreibt sie im Kern (schaden je Takt); jeder Kill darin verlängert es um hunger
## Sekunden. Am Ende kollabiert es: kollaps × Schaden im kollaps_radius, Druckwelle nach außen.
## Ab V „Tochterlöcher“: der Kollaps reißt toechter kleine Löcher (tochter_dauer s, halber Radius) auf.
## Krone „Schwarzer Stern“: jedes Tochterloch reißt beim Kollaps noch enkel Löcher auf.
static func singularitaet(stufe: int) -> Dictionary:
	return werte("singularitaet", grad_von_form(stufe))


static func _singularitaet(g: int) -> Dictionary:
	return {"ladung": roundi(_k(g, 6, 4, 3)), "radius": _k(g, 5.0, 6.8, 9.0), "dauer": _k(g, 2.4, 3.4, 4.6),
		"sog": _k(g, 5.8, 8.5, 11.0), "schaden": _k(g, 0.38, 0.65, 0.9), "kollaps": _k(g, 3.0, 5.5, 8.0),
		"kollaps_radius": _k(g, 3.2, 4.2, 5.6), "hunger": _k(g, 0.4, 0.4, 0.6), "hunger_max": _k(g, 2.0, 2.0, 3.0),
		"pause": _k(g, 1.0, 1.0, 0.7), "toechter": 0 if g < AB_ZWEI else (2 if g < 8 else (3 if g < KRONE_AB else 4)),
		"tochter_dauer": _k(g, 1.4, 1.4, 1.8), "enkel": 1 if krone(g) else 0}


## Überspannung „Kurzschluss“: so viele Treffer bis zur Entladung, Reichweite des Bogens, wie viele er trifft, Schaden.
## Wen der Bogen trifft, der zuckt laehmung Sekunden gelähmt. Stirbt ein aufgeladener Zombie, springt seine Ladung
## trotzdem über (kurzschluss = Anteil des Bogenschadens). Ab V „Kugelblitz“: jede Entladung lässt einen Kugelblitz
## zurück (höchstens kugel_max), der kugel_dauer s lang alle kugel_takt s den Nächsten im Umkreis
## kugel_weite trifft (kugel_schaden × Waffenschaden, kurze Lähmung). Krone „Gewitter“: jede Entladung ruft
## schlaege Blitzschläge von oben auf Zombies im radius (schlag_schaden × Waffenschaden, Lähmung).
static func ueberspannung(stufe: int) -> Dictionary:
	return werte("ueberspannung", grad_von_form(stufe))


static func _ueberspannung(g: int) -> Dictionary:
	return {"ladung": roundi(_k(g, 5, 4, 3)), "radius": _k(g, 6.0, 8.5, 11.0), "ziele": roundi(_k(g, 4, 8, 12)),
		"schaden": _k(g, 3.5, 5.5, 7.5), "laehmung": _k(g, 0.65, 1.2, 1.8), "kurzschluss": _k(g, 0.6, 1.0, 1.3),
		"kugelblitz": 1 if g >= AB_ZWEI else 0, "kugel_max": roundi(_k(g, 3, 3, 5)), "kugel_dauer": _k(g, 4.0, 4.0, 6.0),
		"kugel_takt": _k(g, 0.35, 0.35, 0.22), "kugel_weite": _k(g, 4.5, 4.5, 6.0), "kugel_schaden": _k(g, 1.2, 1.2, 1.6),
		"schlaege": 3 if krone(g) else 0, "schlag_schaden": 2.5}


## Echo „Widerhall“: Anteil des Treffers, der als Geisterschuss zurückkommt, und nach wie vielen Sekunden. Ist das Ziel
## dann tot, springt das Echo zum nächsten Zombie im Umkreis sprung. Ab V „Geisterschütze“: ein zweites Echo mit
## dem Anteil nachhall, und jeder Kill lässt das Geisterbild auf den nächsten Zombie feuern (rache × Waffenschaden).
## Krone „Geisterchor“: tötet ein Echo, hallt es weiter zum Nächsten (höchstens kette Mal).
static func echo(stufe: int) -> Dictionary:
	return werte("echo", grad_von_form(stufe))


static func _echo(g: int) -> Dictionary:
	return {"anteil": _k(g, 0.5, 0.85, 1.1), "verzug": _k(g, 0.35, 0.35, 0.25), "sprung": _k(g, 7.0, 10.0, 14.0),
		"nachhall": _k2(g, 0.5, 0.8), "rache": _k2(g, 1.6, 2.6), "kette": 3 if krone(g) else 0}


## Kristallsaat „Splitterbrut“: Chance pro Treffer, Zeit bis zum Platzen, Splitter-Radius, Schaden. Der Träger läuft
## mit bremse seines Tempos; stirbt er vorher, platzt der Kristall sofort. Ab V: Splitter säen mit Chance saat neue
## Kristalle in die Getroffenen (höchstens tiefe Generationen), und jedes Platzen hinterlässt ein „Dornenfeld“
## (dornen_radius, dornen_dauer s; darin bremse dornen_bremse und je Takt dornen_schaden × Waffenschaden).
## Krone „Kristallwald“: am Ende bersten die Dornen (berst_schaden × Waffenschaden im Feld und knapp darum).
static func kristallsaat(stufe: int) -> Dictionary:
	return werte("kristallsaat", grad_von_form(stufe))


static func _kristallsaat(g: int) -> Dictionary:
	return {"chance": _k(g, 0.3, 0.5, 0.7), "zeit": _k(g, 1.2, 1.2, 0.9), "radius": _k(g, 3.3, 4.4, 5.5),
		"schaden": _k(g, 4.8, 7.5, 10.0), "bremse": _k(g, 0.65, 0.5, 0.35), "saat": _k2(g, 0.6, 0.8),
		"tiefe": 3 if krone(g) else 2, "dornen_radius": _k2(g, 2.2, 3.2), "dornen_dauer": _k(g, 3.0, 3.0, 4.5),
		"dornen_bremse": _k(g, 0.4, 0.4, 0.25), "dornen_schaden": _k(g, 0.7, 0.7, 1.0), "berst_schaden": 4.0 if krone(g) else 0.0}


## Seelenfaden „Seelenwacht“: Heilung pro Kill, Anteil des Schadens, der bei Treffern zurückfließt. Jeder Kill ruft
## ein Seelenlicht (höchstens lichter), das um den Spieler kreist und sich auf den ersten Zombie stürzt, der ihm näher
## als weite kommt (licht_schaden × Waffenschaden). Ab V „Seelennova“: fällt das Leben unter nova_schwelle, platzen
## alle Lichter in einer Nova (nova_schaden × Waffenschaden je Licht im nova_radius, Stoß, nova_heilung je Licht),
## danach nova_pause Sekunden Ruhe. Krone „Seelensturm“: ein Licht stürzt sich sturz Mal, bevor es verglüht.
static func seelenfaden(stufe: int) -> Dictionary:
	return werte("seelenfaden", grad_von_form(stufe))


static func _seelenfaden(g: int) -> Dictionary:
	return {"heilung": _k(g, 11.0, 22.0, 30.0), "raub": _k(g, 0.02, 0.06, 0.09), "lichter": roundi(_k(g, 2, 3, 5)),
		"licht_schaden": _k(g, 3.5, 5.5, 7.5), "weite": _k(g, 4.5, 4.5, 6.0), "licht_dauer": 30.0,
		"nova_schwelle": _k2(g, 0.35, 0.5), "nova_radius": _k(g, 6.0, 6.0, 8.0), "nova_schaden": _k(g, 3.0, 3.0, 4.0),
		"nova_heilung": _k(g, 15.0, 15.0, 20.0), "nova_pause": _k(g, 20.0, 20.0, 12.0), "sturz": 3 if krone(g) else 1}


## Zeitriss „Zeitschuld“: jeder ladung-te Treffer reißt eine Blase auf (Radius, Dauer, Tempo-Faktor darin). Was Zombies
## in der Blase an Schaden nehmen, wird gemerkt und beim Platzen noch einmal ausgezahlt (Anteil schuld).
## Ab V „Stillstand“: die ersten stillstand Sekunden steht die Zeit für alle darin ganz still.
## Krone „Zeitbruch“: die Blase zerspringt, nach bruch Sekunden zahlt sie die Schuld noch einmal (Anteil bruch_anteil).
static func zeitriss(stufe: int) -> Dictionary:
	return werte("zeitriss", grad_von_form(stufe))


static func _zeitriss(g: int) -> Dictionary:
	return {"ladung": roundi(_k(g, 8, 6, 4)), "radius": _k(g, 4.5, 6.0, 8.0), "dauer": _k(g, 3.5, 5.0, 6.5),
		"faktor": _k(g, 0.33, 0.15, 0.08), "schuld": _k(g, 0.6, 1.0, 1.5), "pause": _k(g, 2.0, 2.0, 1.5),
		"stillstand": _k2(g, 1.4, 2.4), "bruch": 0.45 if krone(g) else 0.0, "bruch_anteil": 0.6 if krone(g) else 0.0}


## Zählt einen Treffer zu stand hinzu; [neuer Stand, true], wenn noetig erreicht ist (dann beginnt es wieder bei 0).
static func laden(stand: int, noetig: int) -> Array:
	var neu := stand + 1
	if neu >= noetig:
		return [0, true]
	return [neu, false]


## Überspannung: zählt die Ladung eines Ziels hoch; true, wenn sie sich jetzt entlädt (Ladung beginnt dann bei 0).
static func aufladen(ladung: int, stufe: int) -> Array:
	return laden(ladung, int(ueberspannung(stufe).ladung))
