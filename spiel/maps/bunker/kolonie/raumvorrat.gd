class_name Raumvorrat
extends RefCounted
## Raumvorrat der Zechenkolonie (doku/kolonie.md, Abschnitt „Raumvorrat“): Auf jedem Bauplatz stehen mehrere Räume
## übereinander, von denen immer genau einer da ist. Der Umbau (kolonie/umbau.gd) baut beim Laden alle und schaltet in
## der Partie um: selbe Tür, anderer Raum. Grundriss, Bereich und Türgänge bleiben. TRAEUME sind die falschen Räume,
## in die man unter Druck gerät. Zahlen und Regeln ohne Szene; welcher Raum am Anfang steht, würfelt Bunker._ready.

## Bauplätze: Name des Raums im KoloniePlan → mögliche Räume (der erste ist der alte Raum)
const PLAETZE := {
	"lohnbuero": ["lohnbuero", "sprengmeisterei", "schaltwarte"],
	"lichtspiele": ["lichtspiele", "kristallgarten"],
}
## Falsche Räume je Bauplatz (Albträume): stehen nie von selbst da, kommen nur über den Umbau
const TRAEUME := {
	"lohnbuero": ["herzkammer", "kopfstand"],
	"lichtspiele": ["riesenstube", "kopfstand"],
}
## Türgänge des Bauplatzes: bleiben immer gleich (sonst verriete der Gang, was hinter der Tür steht)
const GAENGE := {
	"lohnbuero": ["gang_lohn"],
	"lichtspiele": ["gang_kino", "gang_kino_bahnhof"],
}
## Je Raum: Titel (Schilder, Tafel), Boden und das Schild über der Einfahrt von der Straße bzw. dem Platz.
## Träume haben kein Schild: Draußen steht weiter, was hinter der Tür sein sollte.
const RAEUME := {
	"lohnbuero": {"titel": "Lohnbüro", "schild": "LOHNBÜRO", "boden": "terrazzo"},
	"sprengmeisterei": {"titel": "Sprengmeisterei", "schild": "SPRENGMEISTEREI", "boden": "werk"},
	"schaltwarte": {"titel": "Schaltwarte", "schild": "SCHALTWARTE", "boden": "riffel"},
	"lichtspiele": {"titel": "Lichtspiele", "schild": "LICHTSPIELE", "boden": "teppich"},
	"kristallgarten": {"titel": "Kristallgarten", "schild": "KRISTALLGARTEN", "boden": "ziegel"},
	"herzkammer": {"titel": "Herzkammer", "boden": "fels"},
	"kopfstand": {"titel": "Kopfstand", "boden": "schwarz"},
	"riesenstube": {"titel": "Riesenstube", "boden": "dielen"},
}

## Regeln des Umbaus
const AB_WELLE := 2                     ## ab dieser Welle kann eine Tür in einen falschen Raum führen
const DRUCK_AB := 0.3                   ## erst wenn es eng wird (druck), lauert der falsche Raum hinter der Tür
const DRUCK_WEITE := 16.0               ## m: so nah zählen Zombies als Druck
const TUER_WEITE := 9.0                 ## m: so nah an der Tür entscheidet sich, was dahinter steht
const TRAUM_PAUSE := 70.0               ## s zwischen zwei falschen Räumen
const TRAUM_CHANCE := 0.4               ## je Annäherung unter Druck …
const TRAUM_GEDULD := 0.2               ## … und so viel mehr je Mal, dass es nicht kam
const KIPP_CHANCE := 0.3                ## je Welle: Der Raum kippt, während man drinsteht
const KIPP_NACH := 8.0                  ## s muss man dafür schon drin sein
const KIPP_WARNUNG := 2.6               ## s flackert vorher das Licht
const TAUSCH_CHANCE := 0.4              ## je Welle: Ein Bauplatz, den gerade niemand sieht, wird ein anderer Raum
const TRAUM_DAUER := 40.0               ## s: dann wacht man auf, auch ohne genug Zombies erledigt zu haben
const TRAUM_TAKT := 1.5                 ## s zwischen zwei Zombies, die im falschen Raum aufwachen
const TRAUM_GLEICHZEITIG := 6           ## so viele sind dort höchstens zugleich

## Sprengmeisterei: Sprenglager (Kisten, die in Kette hochgehen), Zündmaschine an der Tür, Sprenggürtel
const SPRENG_KISTEN := 7                ## so viele Kisten stehen im Lager (Sprengmeisterei.KISTEN), jede Welle neu geliefert
const SPRENG_ZUENDEN := 500             ## Punkte: die Zündmaschine jagt das Lager hoch
const SPRENG_GUERTEL := 2500            ## Punkte: Sprenggürtel, zwei Handgranaten mehr (einmal je Partie)
const SPRENG_GUERTEL_PLUS := 2
## Schaltwarte: drei Stromfallen (Vorhang aus Lichtbögen zwischen zwei Masten), je ein Hebel, dazu Volllast
const SCHALT_FALLEN := 3
const SCHALT_PREIS := 750               ## Punkte je Falle
const SCHALT_VOLLLAST := 1750           ## Punkte: alle drei zugleich, auch wenn sie noch kühlen, einmal je Welle
const SCHALT_DAUER := 18.0              ## s steht der Vorhang
const SCHALT_PAUSE := 35.0              ## s kühlt die Falle danach ab
const SCHALT_BREITE := 1.8              ## m breit ist der Streifen
const SCHALT_TAKT := 0.2                ## s zwischen zwei Stromschlägen
const SCHALT_SCHADEN := 1.0             ## Leben eines normalen Zombies dieser Welle je Sekunde im Streifen
const SCHALT_BREMSE := 0.35             ## so langsam kommt man hindurch (Zombie.bremse)
const SCHALT_LOCKEN := 26.0             ## m: so weit hören Zombies das Brummen
const SCHALT_DUNKEL := 0.3              ## so viel Licht bleibt der Kolonie bei Volllast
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
		var liste: Array = _freie(PLAETZE[platz])
		gewaehlt[platz] = fest[platz] if fest.has(platz) and fest[platz] in PLAETZE[platz] else liste[z.randi() % liste.size()]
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


## Wie eng es für den Spieler ist (0 bis 1): Zombies in der Nähe und verlorenes Leben.
static func druck(zombies: int, leben_anteil: float) -> float:
	return clampf(zombies / 8.0 * 0.65 + (1.0 - clampf(leben_anteil, 0.0, 1.0)) * 0.6, 0.0, 1.0)


## Chance, dass hinter der Tür ein falscher Raum steht. vergeblich = wie oft es unter Druck schon nicht dazu kam.
static func traum_chance(welle: int, eng: float, vergeblich: int) -> float:
	if welle < AB_WELLE or eng < DRUCK_AB:
		return 0.0
	return clampf(TRAUM_CHANCE + (eng - DRUCK_AB) * 0.4 + vergeblich * TRAUM_GEDULD, 0.0, 1.0)


## So viele Zombies muss man im falschen Raum erledigen, um aufzuwachen.
static func traum_ziel(welle: int) -> int:
	return clampi(5 + welle / 2, 5, 14)


## Rohkristalle fürs Aufwachen (wer nur die Zeit absitzt, bekommt keine).
static func traum_lohn(welle: int) -> int:
	return clampi(2 + welle / 4, 2, 7)


## Freigespielte Räume einer Liste (Herausforderungen „frei“).
static func _freie(liste: Array) -> Array:
	return Steuerung.herausforderungen.freie("raum", liste)


## Ein anderer Raum für den Bauplatz als der jetzige, gewürfelt aus den freigespielten. traum = aus den falschen Räumen.
static func naechster(platz: String, jetzt: String, zufall: RandomNumberGenerator, traum := false) -> String:
	var liste: Array = _freie((TRAEUME if traum else PLAETZE).get(platz, [])).filter(func(r: String) -> bool: return r != jetzt)
	return jetzt if liste.is_empty() else liste[zufall.randi() % liste.size()]


static func ist_traum(name: String) -> bool:
	return not RAEUME.get(name, {}).has("schild")


## Räume des Kolonieplans mit eingetragener Variante: Der Bauplatz trägt „variante“ und den Boden seines Raums.
static func raeume(roh: Array) -> Array:
	var aus: Array = []
	for r: Dictionary in roh:
		if not PLAETZE.has(r.name):
			aus.append(r)
			continue
		var neu := r.duplicate()
		var v := raum(r.name)
		neu["variante"] = v
		neu["boden"] = RAEUME[v].boden
		aus.append(neu)
	return aus
