class_name Elite
extends RefCounted
## Elite-Zombies der späten Wellen (ab Wellen.ELITE_AB): Die Ader ist ihnen als Kristallpanzer über Brust, Kopf und
## Arme gewachsen. Zahlen und Rechenlogik ohne Szene; den Panzer am Zombie führt Kristallpanzer (kristallpanzer.gd),
## die Teile kommen aus Blender (blender/gegner.py, Montur.SORTEN), die Klänge aus klang/eliteklang.gd.
## Der Panzer nimmt PANZER des Schadens weg, solange die Waffe unter Stufe BRICHT_AB ist. Frei bleibt der Rücken: Dort
## liegt die offene Ader (Schwachstelle „ader“). Treffer von hinten zählen voll, Treffer in die Ader stärker, und hat
## sie genug abbekommen, platzt der ganze Panzer ab.
## Wie viele kommen und wie viel Leben sie haben, steht bei den Wellen (Wellen.elite_anteil, Wellen.ELITE_LEBEN);
## die Faktoren je Art hier sind so gewichtet, dass im Schnitt genau ELITE_LEBEN herauskommt.
##
## Felder: name · ab (erste Welle) · gewicht · leben, tempo, schaden (Faktoren) · gang (fester Gang) · groesse · text

const PANZER := 0.7            ## so viel Schaden nimmt der Panzer weg …
const BRICHT_AB := 6           ## … solange die Waffe unter dieser Stufe ist (Waffenleiter, Waffe.stufe)
const RUECKEN := 0.5           ## Kosinus: Kugeln, die so weit von hinten kommen (60° um den Rücken), treffen frei
const ADER_LEBEN := 0.3        ## so viel Schaden (Anteil am Leben) hält die offene Ader aus, dann platzt der Panzer ab
const ADER_FAKTOR := 1.5       ## Treffer in die Ader zählen so viel stärker
const BETAEUBT := 1.4          ## so lange steht er nach dem Bruch benommen
const RELIKT := [6, 10]        ## Relikte: ihre Stufe 1 bzw. 2 zählt gegen den Panzer als diese Stufe der Leiter
const BAHN := 6                ## Rammstoß und Bordgeschütz der Grubenbahn zählen als diese Stufe
const FARBE := Color(0.45, 0.9, 1.0)
const FARBE_ADER := Color(1.0, 0.45, 0.1)

const ARTEN := {
	"panzerhauer": {"name": "Panzerhauer", "ab": 15, "gewicht": 3.0, "leben": 1.0, "tempo": 1.0,
		"text": "Kristallpanzer hält Kugeln – schieß in den Rücken"},
	"splitterlaeufer": {"name": "Splitterläufer", "ab": 15, "gewicht": 2.0, "leben": 0.7, "tempo": 1.15, "schaden": 0.85,
		"gang": Wellen.Gang.RENNEN, "text": "rennt mit Klingen an den Armen – weich aus und triff den Rücken"},
	"drusenkoloss": {"name": "Drusenkoloss", "ab": 18, "gewicht": 1.2, "leben": 1.5, "tempo": 0.75, "schaden": 1.5,
		"groesse": 1.12, "text": "dick gepanzert und langsam – umlauf ihn"},
}

## Stellschraube für Tests und Fotos: ≥ 0 = jede Waffe gilt als diese Stufe.
static var stufe_fest := -1
## Stellschraube für Treffer ohne Waffe: ≥ 0 = der laufende Treffer zählt als diese Stufe (Grubenbahn: BAHN).
static var stufe_quelle := -1


## Würfelt für einen neuen Zombie der Welle: "" = keiner, sonst die Art.
static func waehlen(welle: int, zufall: RandomNumberGenerator) -> String:
	if zufall.randf() >= Wellen.elite_anteil(welle):
		return ""
	var liste := verfuegbar(welle)
	var summe := 0.0
	for art in liste:
		summe += float(ARTEN[art].gewicht)
	var wurf := zufall.randf() * summe
	for art in liste:
		wurf -= float(ARTEN[art].gewicht)
		if wurf <= 0.0:
			return art
	return liste[-1] if not liste.is_empty() else ""


static func verfuegbar(welle: int) -> Array[String]:
	var liste: Array[String] = []
	for art: String in ARTEN:
		if welle >= int(ARTEN[art].ab):
			liste.append(art)
	return liste


static func name_von(art: String) -> String:
	return (ARTEN.get(art, {}) as Dictionary).get("name", art)


## Zeile für die Ansage, wenn eine Art zum ersten Mal kommt.
static func ansage(art: String) -> String:
	var a: Dictionary = ARTEN.get(art, {})
	return "%s – %s" % [Sprache.t(String(a.get("name", art))), Sprache.t(String(a.get("text", "")))]


## Passt die Werte eines normalen Zombies der Welle (Zombie.einrichten) an die Art an.
static func werte(art: String, basis: Dictionary, welle := 0) -> Dictionary:
	var a: Dictionary = ARTEN.get(art, {})
	var w := basis.duplicate()
	if a.is_empty():
		return w
	w.sorte = art
	w.verwest = false   # der Kristall hat sie haltbar gemacht
	w.leben = float(basis.get("leben", 100.0)) * Wellen.ELITE_LEBEN * float(a.get("leben", 1.0))
	if a.has("gang"):
		w.gang = int(a.gang)
		if int(basis.get("gang", -1)) != int(a.gang):
			w.tempo = Wellen.tempo(int(a.gang), 0.5, welle)
	w.tempo = float(w.get("tempo", 1.2)) * float(a.get("tempo", 1.0))
	w.schaden = float(basis.get("schaden", 40.0)) * float(a.get("schaden", 1.0))
	if a.has("groesse"):
		w.groesse = a.groesse
	return w


## Hängt den Kristallpanzer an (vor add_child). art "" = kein Elite, nichts passiert.
static func ausstatten(z: Zombie, art: String) -> Kristallpanzer:
	if not ARTEN.has(art):
		return null
	z.set_meta("elite", art)   # Schichtwerk.fund_fuer: ein Elite lässt sicher einen Rohkristall fallen
	var p := Kristallpanzer.new()
	p.name = "Kristallpanzer"
	p.art = art
	z.add_child(p)
	return p


## Stufe gegen den Panzer (0–10). waffe = die Waffe, die gerade trifft (Waffe.schiesst); trifft etwas ohne Schützen
## (Handgranate, Resonanzkern, Echo einer Resonanz, Nahkampf), zählt die Waffe in der Hand des Spielers (hand).
## Die Grubenbahn setzt für ihre Treffer stufe_quelle. Relikte stehen nicht auf der Leiter: Stufe 1 zählt als
## RELIKT[0], Stufe 2 als RELIKT[1].
static func waffenstufe(waffe: Object, hand: Object = null) -> int:
	if stufe_fest >= 0:
		return stufe_fest
	if stufe_quelle >= 0:
		return stufe_quelle
	if waffe == null or not is_instance_valid(waffe):
		waffe = hand
	if waffe == null or not is_instance_valid(waffe):
		return 0
	var stufe := 0
	if "stufe" in waffe:
		stufe = int(waffe.get("stufe"))
	elif "resonanz_stufe" in waffe:
		stufe = int(waffe.get("resonanz_stufe"))
	if "relikt" in waffe and String(waffe.get("relikt")) != "":
		return RELIKT[clampi(stufe, 1, RELIKT.size()) - 1]
	return stufe


## Kommt die Kugel (Flugrichtung) von hinten? blick = wohin der Zombie schaut.
static func von_hinten(blick: Vector3, richtung: Vector3) -> bool:
	var b := Vector2(blick.x, blick.z)
	var r := Vector2(richtung.x, richtung.z)
	if b.length() < 0.01 or r.length() < 0.01:
		return false
	return b.normalized().dot(r.normalized()) > RUECKEN


## Was vom Schaden durchkommt. ganz: der Panzer sitzt noch.
static func durch(menge: float, stufe: int, hinten: bool, ganz := true) -> float:
	if not ganz or hinten or stufe >= BRICHT_AB:
		return menge
	return menge * (1.0 - PANZER)
