class_name Bosse
extends RefCounted
## Die Bosse der drei Bunker-Etagen (im Wellen-Modus ab Welle 5 jede fünfte Welle, siehe Wellen.ist_bosswelle).
## Jeder hat eine eigene Silhouette, ein eigenes Licht und eigene Angriffe – man erkennt ihn nicht nur an der Größe:
##   untere Etage  Grubenvogt     Stahlhelm mit Scheinwerfer, Presslufthammer: Steinwurf, Bodenriss
##   mittlere      Betriebsführer Krämer von der Werksleitung, Riesenstempel und Aktenkoffer: Bescheide, Durchwahl
##                                (tritt aus einem Telefon), Kündigung (Stempelschlag im Umkreis)
## Der Schaltwärter (Trafo-Tornister mit zwei blauen Spulen: Lichtbogen, Entladung) war der Boss der alten mittleren
## Etage; er bleibt als Art erhalten, kommt aber nicht mehr als Etagen-Boss.
##   Chefetage     Gastgeber      Porzellanmaske, Zylinder, Gehstock: Maskenball mit Trugbildern, Stockstoß
## Dazu in der Kristallgrube der Schichtführer (kleiner Boss zwischen den Bosswellen, treibt die Zombies an) und der
## Obersteiger der Geheimquest (Kristallsaat, Schichtruf, fährt in den Fels; quest/).
## Reine Zahlen ohne Szene (headless getestet); das Verhalten steht in gegner/boss/<art>.gd (erbt Bossverhalten).

const ETAGEN := ["grubenvogt", "betriebsfuehrer", "gastgeber"]
const PUNKTE := 500                 ## Gutschrift für den Sieg
const SPLITTER := 5                 ## so viele Kernsplitter lässt er fallen
## Bossleben wandert mit der Waffenleiter (magie/waffenleiter.gd): Bei erwarteter Waffenstufe hält ein Boss etwa
## STANDZEIT Sekunden reinem Dauerfeuer eines Sturmgewehrs stand (im Spiel 25 bis 40 s Kampf); ohne Ausbau wird er zur Wand.
const STANDZEIT := 12.4             ## Sekunden Dauerfeuer bei erwarteter Stufe, bezogen auf BEZUG_LEBEN
const BEZUG_DPS := 400.0            ## Schaden je Sekunde eines Sturmgewehrs ohne Stufe
const BEZUG_LEBEN := 3000.0         ## Grundleben, auf das sich die Standzeit bezieht (Grubenvogt)
const NACH_LEITER := 3.0            ## ist die Leiter ausgereizt (Stufe X): so viel mehr Faktor je weitere Bosswelle
const KOOP_LEBEN := 0.75            ## Koop: so viel mehr Leben je weiterem Spieler
const ARTEN := {
	"grubenvogt": {
		"name": "Der Grubenvogt", "titel": "Herr der unteren Sohle",
		"text": "Schieß ihm den Scheinwerfer vom Helm",
		"farbe": Color(1.0, 0.72, 0.28),
		"leben": 3000.0, "schaden": 55.0, "tempo": 2.0, "gang": Wellen.Gang.TRABEN, "groesse": 1.7,
		"helfer": 4, "helfer_art": "wuehler", "helfer_bei": [0.66, 0.33], "stelle_faktor": 1.5,
	},
	"betriebsfuehrer": {
		"name": "Der Betriebsführer", "titel": "Krämer, Werksleitung",
		"text": "Schieß ihm den Stempel aus der Hand",
		"farbe": Color(0.62, 0.42, 1.0),
		"leben": 2800.0, "schaden": 45.0, "tempo": 2.2, "gang": Wellen.Gang.TRABEN, "groesse": 1.45,
		"helfer": 3, "helfer_art": "lohnbuchhalter", "helfer_bei": [0.66, 0.33], "stelle_faktor": 1.6,
	},
	"schaltwaerter": {
		"name": "Der Schaltwärter", "titel": "Wächter der Leitstände",
		"text": "Zerschieß die Spulen auf seinen Schultern",
		"farbe": Color(0.45, 0.8, 1.0),
		"leben": 2600.0, "schaden": 45.0, "tempo": 2.3, "gang": Wellen.Gang.TRABEN, "groesse": 1.5,
		"helfer": 3, "helfer_art": "schildtraeger", "helfer_bei": [0.66, 0.33], "stelle_faktor": 1.6,
	},
	"gastgeber": {
		"name": "Der Gastgeber", "titel": "Hausherr der Chefetage",
		"text": "Nur der echte trägt das rote Licht",
		"farbe": Color(1.0, 0.25, 0.2),
		"leben": 2400.0, "schaden": 45.0, "tempo": 2.6, "gang": Wellen.Gang.TRABEN, "groesse": 1.4,
		"helfer": 3, "helfer_art": "porzellangast", "helfer_bei": [0.66, 0.33], "stelle_faktor": 1.5,
	},
	# Kristallgrube: kleiner Boss zwischen den Bosswellen (Wellen.ist_zwischenwelle) und beim Lauf der Haspel (quest/)
	"schichtfuehrer": {
		"name": "Der Schichtführer", "titel": "Treiber der toten Schicht",
		"text": "Solange seine Lampe brennt, rennen sie",
		"ansage": "Der Schichtführer treibt sie an",
		"farbe": Color(1.0, 0.6, 0.25),
		"leben": 1100.0, "schaden": 40.0, "tempo": 2.5, "gang": Wellen.Gang.TRABEN, "groesse": 1.25,
		"helfer": 0, "helfer_art": "", "helfer_bei": [], "stelle_faktor": 1.0,
		"punkte": 250, "splitter": 2,
	},
	# Geheimquest „Die letzte Schicht“ (quest/): kommt mit dem Pfropfen aus der Mutterader herauf
	"obersteiger": {
		"name": "Der Obersteiger", "titel": "Vollrath, letzte Schicht",
		"text": "Zerschieß den Kristall in seinem Rücken",
		"ansage": "Der Obersteiger fährt aus",
		"farbe": Color(0.4, 0.9, 1.0),
		"leben": 3800.0, "schaden": 50.0, "tempo": 2.2, "gang": Wellen.Gang.TRABEN, "groesse": 1.55,
		"helfer": 0, "helfer_art": "", "helfer_bei": [0.66, 0.33], "stelle_faktor": 1.7,
	},
}


## Der Boss der Etage (0 unten, 1 mitte, 2 Chefetage).
static func fuer_etage(etage: int) -> String:
	return ETAGEN[clampi(etage, 0, ETAGEN.size() - 1)]


## Stellschraube für Koop: so viele Spieler sind in der Partie (Leben × koop_faktor).
static var spieler := 1


## Waffenstufe, die man in dieser Welle erwarten darf (gemeinsame Zahl des Plans: Stufe n etwa in Welle 2n + 1).
static func erwartete_stufe(welle: int) -> int:
	return clampi(floori((welle - 1) / 2.0), 0, Waffenleiter.SCHADEN.size())


## Faktor auf das Grundleben einer Art für einen Boss, der in dieser Welle erscheint: aus dem Schaden der erwarteten
## Waffenstufe gerechnet, wandert also mit der Leiter mit. Ist die Leiter ausgereizt, wächst er je weiterer Bosswelle
## um NACH_LEITER. Ergibt für die Bosswellen 5 / 10 / 15 / 20 / 25 etwa 3,3 / 5 / 9,3 / 13,9 / 16,5.
static func leiter_faktor(welle: int) -> float:
	var stufe := erwartete_stufe(welle)
	var faktor := STANDZEIT * BEZUG_DPS * Waffenleiter.schaden_faktor(stufe) / BEZUG_LEBEN
	# erste Bosswelle, in der Stufe X erwartet ist (Welle 25); danach reizt nur noch Übertaktung
	var voll := ceili((2.0 * Waffenleiter.SCHADEN.size() + 1.0) / Wellen.BOSS_ALLE) * Wellen.BOSS_ALLE
	if welle > voll:
		faktor += NACH_LEITER * floorf(float(welle - voll) / Wellen.BOSS_ALLE)
	return faktor


static func koop_faktor(anzahl: int) -> float:
	return 1.0 + KOOP_LEBEN * (maxi(anzahl, 1) - 1)


## Leben auf dieser Schwierigkeit für einen Boss, der in dieser Welle erscheint (auch Zwischen- und Quest-Bosse).
static func leben(art: String, stufe: int, welle := Wellen.BOSS_AB) -> float:
	var basis := float(ARTEN[art].leben) * float(Wellen.LEBEN_FAKTOR[stufe])
	return roundf(basis * leiter_faktor(welle) * koop_faktor(spieler))


## Werte für Zombie.einrichten. welle: in welcher Welle er kommt (sein Leben folgt der Waffenleiter, leiter_faktor).
static func werte(art: String, stufe: int, welle: int, ziel: Spieler) -> Dictionary:
	var d: Dictionary = ARTEN[art]
	return {
		"sorte": art,
		"spezial": art,
		"boss": true,
		"leben": leben(art, stufe, welle),
		"schaden": float(d.schaden) * float(Wellen.SCHADEN_FAKTOR[stufe]),
		"tempo": float(d.tempo),
		"gang": int(d.gang),
		"groesse": float(d.groesse),
		"sicht": 2.0,
		"hoeren": 1.5,
		"ziel": ziel,
	}


## Hängt das Verhalten an den Zombie (vor add_child).
static func ausstatten(z: Zombie, art: String, stufe: int) -> Bossverhalten:
	var b: Bossverhalten
	match art:
		"grubenvogt":
			b = Grubenvogt.new()
		"betriebsfuehrer":
			b = Betriebsfuehrer.new()
		"schaltwaerter":
			b = Schaltwaerter.new()
		"gastgeber":
			b = Gastgeber.new()
		"obersteiger":
			b = Obersteiger.new()
		"schichtfuehrer":
			b = Schichtfuehrer.new()
		_:
			b = Bossverhalten.new()
	b.name = "Boss"
	b.art = art
	b.stufe = stufe
	z.add_child(b)
	return b


## Text der Ansage im HUD, wenn er erscheint (mit %s für den Namen, wenn die Art keinen eigenen Satz hat).
static func ansage(art: String) -> String:
	return String(ARTEN[art].get("ansage", "Bosswelle: %s")) if ARTEN.has(art) else "Bosswelle: %s"


## Gutschrift und Kernsplitter für den Sieg über diese Art.
static func punkte_fuer(art: String) -> int:
	return int(ARTEN[art].get("punkte", PUNKTE)) if ARTEN.has(art) else PUNKTE


static func splitter_fuer(art: String) -> int:
	return int(ARTEN[art].get("splitter", SPLITTER)) if ARTEN.has(art) else SPLITTER


static func ist_boss(art: String) -> bool:
	return ARTEN.has(art)


static func name_von(art: String) -> String:
	return String(ARTEN[art].name) if ARTEN.has(art) else art


static func farbe_von(art: String) -> Color:
	return ARTEN[art].farbe if ARTEN.has(art) else Color.WHITE


## Das Verhalten am Boss (oder null).
static func verhalten(z: Zombie) -> Bossverhalten:
	return z.get_node_or_null("Boss") as Bossverhalten if is_instance_valid(z) else null
