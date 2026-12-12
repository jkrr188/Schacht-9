class_name LetzteSchicht
extends RefCounted
## Geheimquest der Kristallgrube: „Die letzte Schicht“. Zahlen und Rechenlogik ohne Szene (headless getestet), den
## Ablauf im Bunker macht das Questwerk (quest/questwerk.gd).
##
## Obersteiger Vollrath hat seine letzte Schicht auf sechs Tonbänder gesprochen, in jeder Station eines. Wer zuhört,
## erfährt, wie er die Mutterader verriegelt hat: drei Schieber (Brecherhalle, Turbinenhalle, Kristallreaktor) auf
## bestimmte Stellungen, dazu eine Tonfolge an den vier Klangstäben im Stimmlabor. Stehen die Schieber und ist die
## Folge geschlagen, läuft die Haspel auf der Förderinsel wieder: Sie zieht den Pfropfen aus der Ader (eine Minute
## halten, die Grube kommt). Dann steigt der Obersteiger selbst herauf, und nach ihm erwacht die Mutterader. Wer sie
## zerschlägt, hat die Grube zum Schweigen gebracht: Sieg.
## Stellungen und Folge werden je Partie gewürfelt und stehen nur auf den Bändern.

enum Schritt { VERBORGEN, SUCHEN, HASPEL, VERTEIDIGEN, OBERSTEIGER, MUTTERADER, SIEG }

const SCHIEBER := ["brecher", "turbine", "reaktor"]
const SCHIEBER_NAMEN := {"brecher": "Brecherhalle", "turbine": "Turbinenhalle", "reaktor": "Kristallreaktor"}
const STUFEN := 5                       ## Stellungen eines Schiebers (1 bis 5)
const STAEBE := 4
const STAB_FARBEN := [Color(0.35, 0.85, 1.0), Color(0.55, 1.0, 0.6), Color(1.0, 0.8, 0.35), Color(0.9, 0.5, 1.0)]
const STAB_TOENE := [0.75, 1.0, 1.26, 1.5]   ## Tonhöhe der vier Stäbe (Verhältnis zum Grundton)

const BAND_PUNKTE := 150                ## Gutschrift fürs erste Anhören
const SCHRITT_PUNKTE := 750             ## Schieber stehen bzw. Folge geschlagen
const MISSTON_LAERM := 30.0             ## falsche Folge: so weit hört man den Misston

const HASPEL_DAUER := 60.0              ## so lange muss sie laufen
const HASPEL_NAH := 13.0                ## jemand muss so nah bei ihr bleiben, sonst läuft das Seil zurück
const HASPEL_RUECKLAUF := 0.5           ## Sekunden Fortschritt, die je Sekunde ohne Aufsicht verloren gehen
const HASPEL_LAERM := 55.0
const BRUT_PAUSE := Vector2(2.2, 3.4)   ## Abstand, in dem die Grube beim Verteidigen nachschickt
const BRUT_MAX := 9                     ## so viele aus der Tiefe zugleich
const FUEHRER_BEI := 0.5                ## bei diesem Anteil kommt der Schichtführer dazu

const ADER_LEBEN := 5200.0
const ADER_PHASEN := [0.66, 0.33]       ## bei diesen Anteilen schließt sich das Herz und die nächste Phase beginnt
const KNOTEN := 3
const KNOTEN_LEBEN := [240.0, 320.0, 400.0]
const HERZ_OFFEN := 14.0                ## so lange liegt das Herz frei, wenn alle Knoten zerschlagen sind
const HERZ_PANZER := 0.0                ## Anteil des Schadens, der durch die geschlossene Schale geht
const SAAT_PAUSE := [5.0, 4.0, 3.2]
const SAAT_ANZAHL := [1, 3, 5]
const SAAT_WARNUNG := 1.1
const SAAT_WEITE := 1.3
const SAAT_SCHADEN := 30.0
const PULS_PAUSE := [12.0, 9.0, 6.5]
const PULS_TEMPO := 9.0
const PULS_WEITE := 30.0
const PULS_BREITE := 0.8
const PULS_SCHADEN := 25.0
const PULS_SPRUNG := 0.45               ## wer so hoch über dem Grund ist, den trifft die Welle nicht
const ADER_BRUT := [3, 5, 7]            ## so viele Zombies hält die Ader je Phase am Leben
const ADER_BRUT_PAUSE := [5.0, 4.0, 3.0]
const SIEG_SPLITTER := 30               ## Kernsplitter für den Sieg

## Die sechs Bänder: Station (Name des Raums), Titel, Zeilen. {brecher}, {turbine}, {reaktor} und {f1} bis {f4} werden
## je Partie eingesetzt.
const BAENDER := [
	{"raum": "eingang", "titel": "Band 1 · Einfahrt", "zeilen": [
		"Schicht drei, Einfahrt 22 Uhr. Obersteiger Vollrath spricht.",
		"Die Ader im Krater ist über Nacht gewachsen. Zwei Meter. Kristall wächst nicht. Dieser schon.",
		"Die Direktion will Tonnen sehen. Also fahren wir ein.",
		"Ich spreche diese Schicht auf Band. Sechs Geräte, in jeder Station eins. Falls einer fragt, was hier war."]},
	{"raum": "brecherhalle", "titel": "Band 2 · Brecherhalle", "zeilen": [
		"Brecherhalle. Der Brecher frisst das Zeug nicht mehr. Die Backen singen mit.",
		"Kowalke hat die Hand am Kristall gehabt. Jetzt summt er. Den ganzen Tag denselben Ton.",
		"Ich habe den Schieber hier auf {brecher} gestellt. Weniger Druck auf der Ader. Vielleicht gibt sie Ruhe."]},
	{"raum": "stimmlabor", "titel": "Band 3 · Stimmlabor", "zeilen": [
		"Stimmlabor. Die Stimmerin sagt, die Ader antwortet. Man schlägt einen Ton an, und sie singt ihn zurück. Schöner.",
		"Vier Stäbe hängen hier an der Wand. In der richtigen Folge geschlagen, schweigt die Ader für eine Weile.",
		"Die Folge: {f1}, {f2}, {f3}, {f4}. Ich schreibe sie nirgends auf. Nur auf dieses Band."]},
	{"raum": "lazarett", "titel": "Band 4 · Lazarett", "zeilen": [
		"Lazarett. Elf Mann liegen hier. Keiner hat Fieber, keiner hat Schmerzen. Sie hören nur zu.",
		"Der Doktor hört sie ab und findet nichts. In jeder Brust derselbe Ton.",
		"Schieber Turbinenhalle steht auf {turbine}. Schieber am Reaktor auf {reaktor}. Merkt euch das, falls ich es nicht mehr kann."]},
	{"raum": "kaue", "titel": "Band 5 · Kaue", "zeilen": [
		"Kaue. Die halbe Schicht ist nicht ausgefahren. Ihre Kleider hängen noch an den Ketten.",
		"Ich habe die Haspel auf der Förderinsel verriegelt. Sie läuft erst, wenn alle drei Schieber stehen und die Ader schweigt.",
		"Wer sie anwirft, zieht den Pfropfen aus der Ader. Dann kommt alles hoch, was unten liegt. Auch wir."]},
	{"raum": "fundort", "titel": "Band 6 · Fundort", "zeilen": [
		"Fundort. Hier haben wir den ersten Kristall gebrochen. Ich höre ihn jetzt auch.",
		"Es ist kein Ton. Es ist ein Ruf. Schicht um Schicht, bis die ganze Grube mitsingt.",
		"Wenn du das hörst: Stell die Schieber. Schlag die Folge. Wirf die Haspel an. Bring zu Ende, was ich nicht konnte.",
		"Ich warte unten. Glück auf."]},
]

var schritt := Schritt.VERBORGEN
var schieber_soll := {"brecher": 3, "turbine": 2, "reaktor": 4}
var schieber_ist := {"brecher": 1, "turbine": 1, "reaktor": 1}
var folge_soll: Array[int] = [2, 4, 1, 3]
var folge_ist: Array[int] = []
var gehoert := {}                       ## Nummer des Bands (ab 0) → true
var schieber_fertig := false
var folge_fertig := false


## Stellungen und Folge für diese Partie. Kein Schieber steht am Anfang schon richtig.
func wuerfeln(zufall: RandomNumberGenerator) -> void:
	for name: String in SCHIEBER:
		schieber_soll[name] = zufall.randi_range(1, STUFEN)
		schieber_ist[name] = int(schieber_soll[name]) % STUFEN + 1 + (zufall.randi_range(0, STUFEN - 3))
		schieber_ist[name] = (int(schieber_ist[name]) - 1) % STUFEN + 1
		if schieber_ist[name] == schieber_soll[name]:
			schieber_ist[name] = int(schieber_soll[name]) % STUFEN + 1
	var staebe: Array[int] = []
	for i in STAEBE:
		staebe.append(i + 1)
	folge_soll.clear()
	while not staebe.is_empty():
		folge_soll.append(staebe.pop_at(zufall.randi_range(0, staebe.size() - 1)))
	# nie einfach 1, 2, 3, 4: Die Folge soll man hören müssen
	if folge_soll == [1, 2, 3, 4]:
		folge_soll = [3, 1, 4, 2]
	folge_ist.clear()


## Die Zeilen eines Bands mit den Zahlen dieser Partie. uebersetzen: Callable(String) -> String (im Spiel Sprache.t).
func band_zeilen(nummer: int, uebersetzen := Callable()) -> PackedStringArray:
	var werte := {"brecher": schieber_soll.brecher, "turbine": schieber_soll.turbine, "reaktor": schieber_soll.reaktor}
	for i in folge_soll.size():
		werte["f%d" % (i + 1)] = folge_soll[i]
	var zeilen := PackedStringArray()
	for zeile: String in BAENDER[nummer].zeilen:
		var text: String = uebersetzen.call(zeile) if uebersetzen.is_valid() else zeile
		zeilen.append(text.format(werte))
	return zeilen


## So lange steht eine Zeile des Bands (Sekunden): Lesezeit nach ihrer Länge.
static func zeilen_dauer(zeile: String) -> float:
	return clampf(1.6 + zeile.length() * 0.055, 2.6, 8.5)


## Ein Band läuft an. true, wenn man es zum ersten Mal hört. Das erste Band deckt die Quest auf.
func band_hoeren(nummer: int) -> bool:
	if gehoert.has(nummer):
		return false
	gehoert[nummer] = true
	if schritt == Schritt.VERBORGEN:
		schritt = Schritt.SUCHEN
	return true


## Ein Schieber wird eine Stellung weitergedreht (nach 5 kommt 1). Gibt die neue Stellung zurück; stehen danach alle
## drei richtig, rasten sie ein (schieber_fertig) und lassen sich nicht mehr drehen.
func rad_drehen(name: String) -> int:
	if schieber_fertig or not schieber_ist.has(name):
		return int(schieber_ist.get(name, 0))
	schieber_ist[name] = int(schieber_ist[name]) % STUFEN + 1
	if schritt == Schritt.VERBORGEN:
		schritt = Schritt.SUCHEN
	if schieber_stehen():
		schieber_fertig = true
		_weiter()
	return schieber_ist[name]


func schieber_stehen() -> bool:
	for name: String in SCHIEBER:
		if schieber_ist[name] != schieber_soll[name]:
			return false
	return true


## Ein Klangstab wird angeschlagen. "weiter": passt bisher, "richtig": die Folge ist vollständig, "falsch": Misston,
## die Folge beginnt von vorn, "stumm": die Folge ist schon geschlagen.
func stab_schlagen(nummer: int) -> String:
	if folge_fertig:
		return "stumm"
	if schritt == Schritt.VERBORGEN:
		schritt = Schritt.SUCHEN
	if folge_soll[folge_ist.size()] != nummer:
		folge_ist.clear()
		return "falsch"
	folge_ist.append(nummer)
	if folge_ist.size() < folge_soll.size():
		return "weiter"
	folge_fertig = true
	_weiter()
	return "richtig"


func haspel_frei() -> bool:
	return schieber_fertig and folge_fertig


func _weiter() -> void:
	if haspel_frei() and schritt <= Schritt.SUCHEN:
		schritt = Schritt.HASPEL


## Warum die Haspel gerade nicht anläuft ("" = sie läuft an).
func haspel_hindernis() -> String:
	if schritt >= Schritt.VERTEIDIGEN:
		return "-"
	if not schieber_fertig and not folge_fertig:
		return "Verriegelt"
	if not schieber_fertig:
		return "Kein Druck: Die Schieber stehen falsch"
	if not folge_fertig:
		return "Die Ader hält das Seil fest"
	return ""


func haspel_anwerfen() -> bool:
	if haspel_hindernis() != "":
		return false
	schritt = Schritt.VERTEIDIGEN
	return true


func haspel_oben() -> void:
	if schritt == Schritt.VERTEIDIGEN:
		schritt = Schritt.OBERSTEIGER


func obersteiger_gefallen() -> void:
	if schritt == Schritt.OBERSTEIGER:
		schritt = Schritt.MUTTERADER


func ader_zerschlagen() -> void:
	if schritt == Schritt.MUTTERADER:
		schritt = Schritt.SIEG


## Fortschritt der Haspel nach delta Sekunden: läuft nur, solange jemand bei ihr steht, sonst läuft das Seil zurück.
static func haspel_schritt(stand: float, delta: float, jemand_da: bool) -> float:
	if jemand_da:
		return minf(stand + delta, HASPEL_DAUER)
	return maxf(stand - delta * HASPEL_RUECKLAUF, 0.0)


## Die Zeilen für den Schichtzettel im HUD ([] solange die Quest verborgen ist). uebersetzen: Callable(String) -> String.
func zettel(uebersetzen := Callable()) -> PackedStringArray:
	var t := func(text: String) -> String: return uebersetzen.call(text) if uebersetzen.is_valid() else text
	var z := PackedStringArray()
	match schritt:
		Schritt.VERBORGEN:
			return z
		Schritt.SUCHEN:
			z.append(t.call("Die letzte Schicht"))
			z.append(t.call("· Tonbänder %d/%d") % [gehoert.size(), BAENDER.size()])
			z.append(t.call("· Schieber: stehen") if schieber_fertig else t.call("· Schieber: %d von %d richtig") % [_schieber_richtig(), SCHIEBER.size()])
			z.append(t.call("· Tonfolge: geschlagen") if folge_fertig else t.call("· Tonfolge: offen"))
		Schritt.HASPEL:
			z.append(t.call("Die letzte Schicht"))
			z.append(t.call("· Die Haspel auf der Förderinsel ist frei"))
		Schritt.VERTEIDIGEN:
			z.append(t.call("Die letzte Schicht"))
			z.append(t.call("· Bleib bei der Haspel"))
		Schritt.OBERSTEIGER:
			z.append(t.call("Die letzte Schicht"))
			z.append(t.call("· Der Obersteiger"))
		Schritt.MUTTERADER:
			z.append(t.call("Die letzte Schicht"))
			z.append(t.call("· Die Mutterader"))
		Schritt.SIEG:
			z.append(t.call("Die Grube schweigt"))
	return z


func _schieber_richtig() -> int:
	var n := 0
	for name: String in SCHIEBER:
		if schieber_ist[name] == schieber_soll[name]:
			n += 1
	return n


# --- Mutterader ------------------------------------------------------------------------------------

## Phase (0 bis 2) nach dem Anteil des Lebens.
static func ader_phase(anteil: float) -> int:
	var phase := 0
	for schwelle: float in ADER_PHASEN:
		if anteil <= schwelle + 0.0001:
			phase += 1
	return phase


## Leben der Ader nach einem Treffer aufs offene Herz: nie unter die Schwelle der laufenden Phase (dort schließt sich
## das Herz erst und die nächste Phase beginnt), in der letzten Phase bis null.
static func ader_treffer(leben: float, maximum: float, menge: float, phase: int) -> float:
	var boden := 0.0
	if phase < ADER_PHASEN.size():
		boden = maximum * float(ADER_PHASEN[phase])
	return maxf(leben - menge, boden)


## Trifft die Pulswelle (Ring mit diesem Radius um die Ader) jemanden in diesem Abstand und dieser Höhe über dem Grund?
static func puls_trifft(abstand: float, radius: float, hoehe: float) -> bool:
	return absf(abstand - radius) <= PULS_BREITE and hoehe < PULS_SPRUNG


## Wo die Kristallsaat aufgeht: der erste Sporn dort, wo das Ziel in einer guten Sekunde steht, die weiteren in einer
## Reihe quer davor und dahinter (wer stehen bleibt oder geradeaus rennt, wird getroffen; wer ausweicht, nicht).
static func saat_orte(ziel: Vector3, tempo: Vector3, anzahl: int, zufall: RandomNumberGenerator) -> Array[Vector3]:
	var flach := Vector3(tempo.x, 0, tempo.z)
	var mitte := ziel + flach * (SAAT_WARNUNG * 0.8)
	var richtung := flach.normalized() if flach.length() > 0.5 else Vector3(cos(zufall.randf() * TAU), 0, sin(zufall.randf() * TAU))
	var orte: Array[Vector3] = [mitte]
	for i in range(1, anzahl):
		var seite := 1.0 if i % 2 == 1 else -1.0
		var weit := ceilf(i / 2.0) * 2.1
		orte.append(mitte + richtung * seite * weit + Vector3(zufall.randf_range(-0.4, 0.4), 0, zufall.randf_range(-0.4, 0.4)))
	return orte
