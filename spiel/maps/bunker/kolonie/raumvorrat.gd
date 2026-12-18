class_name Raumvorrat
extends RefCounted
## Raumvorrat der Zechenkolonie (doku/kolonie.md, Abschnitt „Raumvorrat“): Auf jedem Bauplatz steht je Partie einer von
## mehreren Räumen. Grundriss, Bereich und Türgänge des Bauplatzes bleiben, Raum, Stil, Boden, Schilder und die Sache
## zum Tun wechseln. Gewürfelt wird in Bunker._ready vor BunkerPlan.plan_setzen (der Plan trägt die Variante in die
## Räume ein: Feld „variante“), gebaut wird in Kolonie.alles(). Zahlen ohne Szene.

## Bauplätze: Name des Raums im KoloniePlan → mögliche Räume (der erste ist der alte Raum)
const PLAETZE := {
	"lohnbuero": ["lohnbuero", "sprengmeisterei"],
	"lichtspiele": ["lichtspiele", "kristallgarten"],
}
## Räume des Bauplatzes, die die Variante mittragen (Türgänge bekommen den Stil des Raums)
const GAENGE := {
	"lohnbuero": ["gang_lohn"],
	"lichtspiele": ["gang_kino", "gang_kino_bahnhof"],
}
## Je Raum: Titel (Schilder, Tafel), Boden und das Schild über der Einfahrt von der Straße bzw. dem Platz
const RAEUME := {
	"lohnbuero": {"titel": "Lohnbüro", "schild": "LOHNBÜRO", "boden": "terrazzo"},
	"sprengmeisterei": {"titel": "Sprengmeisterei", "schild": "SPRENGMEISTEREI", "boden": "werk"},
	"lichtspiele": {"titel": "Lichtspiele", "schild": "LICHTSPIELE", "boden": "teppich"},
	"kristallgarten": {"titel": "Kristallgarten", "schild": "KRISTALLGARTEN", "boden": "ziegel"},
}

## Sprengmeisterei: Sprenglager (Kisten, die in Kette hochgehen), Zündmaschine an der Tür, Sprenggürtel
const SPRENG_KISTEN := 7                ## so viele Kisten stehen im Lager (Sprengmeisterei.KISTEN), jede Welle neu geliefert
const SPRENG_ZUENDEN := 500             ## Punkte: die Zündmaschine jagt das Lager hoch
const SPRENG_GUERTEL := 2500            ## Punkte: Sprenggürtel, zwei Handgranaten mehr (einmal je Partie)
const SPRENG_GUERTEL_PLUS := 2
## Kristallgarten: Drusen in Beeten, das Treiblicht lässt sie sofort nachwachsen (einmal je Welle) und lockt Zombies
const GARTEN_DRUSEN := 3
const GARTEN_TREIBLICHT := 2000         ## Punkte
const GARTEN_LOCKEN := 30.0             ## m: so weit hören Zombies das Summen des Treiblichts
const GARTEN_TREIB_DAUER := 6.0         ## s leuchtet das Treiblicht nach dem Einschalten grell

## Tests und Fotos: Bauplatz → Raum statt gewürfelt (leer = würfeln; ein fehlender Bauplatz würfelt)
static var fest := {}
## In dieser Partie gewürfelt: Bauplatz → Raum
static var gewaehlt := {}


## Würfelt alle Bauplätze neu (fest gewinnt). Gibt die Wahl zurück.
static func wuerfeln(zufall: RandomNumberGenerator = null) -> Dictionary:
	var z := zufall
	if z == null:
		z = RandomNumberGenerator.new()
		z.randomize()
	gewaehlt = {}
	for platz: String in PLAETZE:
		var liste: Array = PLAETZE[platz]
		gewaehlt[platz] = fest[platz] if fest.has(platz) and fest[platz] in liste else liste[z.randi() % liste.size()]
	return gewaehlt


## Welcher Raum auf dem Bauplatz steht (ohne Wurf: der alte).
static func raum(platz: String) -> String:
	return gewaehlt.get(platz, platz)


## Steht dieser Raum in dieser Partie auf seinem Bauplatz?
static func steht(name: String) -> bool:
	for platz: String in PLAETZE:
		if raum(platz) == name:
			return true
	return false


## Titel eines Raums für Schilder und Tafeln (deutsch, übersetzt wird beim Zeigen)
static func titel(name: String) -> String:
	return RAEUME.get(name, {}).get("titel", name)


## Räume des Kolonieplans mit eingetragener Variante: Der Bauplatz und seine Gänge tragen „variante“, der Raum seinen Boden.
static func raeume(roh: Array) -> Array:
	var aus: Array = []
	for r: Dictionary in roh:
		var platz := _platz_von(r.name)
		if platz == "":
			aus.append(r)
			continue
		var neu := r.duplicate()
		var v := raum(platz)
		neu["variante"] = v
		if r.name == platz:
			neu["boden"] = RAEUME[v].boden
		aus.append(neu)
	return aus


static func _platz_von(name: String) -> String:
	for platz: String in PLAETZE:
		if name == platz or name in GAENGE.get(platz, []):
			return platz
	return ""
