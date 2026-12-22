class_name Arsenal
extends Node3D
## Die Waffen, die der Spieler trägt: höchstens zwei, eine davon in der Hand. Hängt an der Kamera.
## Wechseln mit Mausrad oder 1/2. Eine neue Waffe (Wandkauf, Waffenwand) kommt in einen freien Platz,
## sonst ersetzt sie die Waffe in der Hand; eine Waffe, die man schon hat, bekommt volle Munition.
## Dazu die Liste aller Waffen fürs Menü (Startwaffe) und die Waffenwand.
## Stufen der Waffenleiter gehören in einer Partie zur Waffenart des Spielers: Wer eine Waffe mit Stufen abgibt (Wand,
## Rohrpost), bekommt Stufe, Resonanz und Mutationen zurück, sobald er dieselbe Art wieder nimmt (gemerkt, je Spieler).

signal gewechselt(waffe: Waffe)

const PLAETZE := 2
const ORDNER := "res://waffen/daten/"
## Alle Waffen in der Reihenfolge fürs Menü: erst Pistolen, dann Schrot, dann Dauerfeuer.
const ALLE := ["dienstpistole", "wachpistole", "schnellfeuerpistole", "revolver", "pumpgun", "doppelflinte",
	"maschinenpistole", "sturmgewehr"]
const SONDER := ["zerleger", "nietkanone", "bohrkopf", "wespe", "schlagwetter"]
## Sonderwaffen, die die Rohrpost liefert (die goldene Wespe hängt nur in der Direktion an der Wand)
const ROHRPOST := ["zerleger", "nietkanone", "bohrkopf"]
const START := "dienstpistole"

var waffen: Array[Waffe] = []
var aktiv := -1
var spieler: Spieler
var kamera: Camera3D
var gemerkt := {}   ## Kennung der Waffe → {art, stufe, mutationen}: Stufen abgegebener Waffen dieser Partie


static func startwahl(frei: bool) -> Array:
	return ALLE + SONDER if frei else ALLE


static func daten(name: String) -> WaffenDaten:
	var pfad := ORDNER + name + ".tres"
	if not ResourceLoader.exists(pfad):
		pfad = ORDNER + START + ".tres"
	return load(pfad) as WaffenDaten


## Kennung einer Waffe (Dateiname ohne Endung), z. B. „pumpgun“.
static func kennung(d: WaffenDaten) -> String:
	return d.resource_path.get_file().get_basename() if d else ""


## In welchen Platz eine neue Waffe kommt: dieselbe Waffe → ihr Platz, sonst ein freier, sonst der aktive.
static func platz_fuer(belegt: Array, aktiver: int, neu: String, kapazitaet := PLAETZE) -> int:
	var schon := belegt.find(neu)
	if schon >= 0:
		return schon
	if belegt.size() < kapazitaet:
		return belegt.size()
	return clampi(aktiver, 0, kapazitaet - 1)


func einrichten(besitzer: Spieler, cam: Camera3D) -> void:
	spieler = besitzer
	kamera = cam


func namen() -> Array:
	return waffen.map(func(w: Waffe): return kennung(w.daten))


func hat(d: WaffenDaten) -> bool:
	return namen().has(kennung(d))


func waffe_mit(d: WaffenDaten) -> Waffe:
	var i := namen().find(kennung(d))
	return waffen[i] if i >= 0 else null


## Die Waffe, die einer neuen weichen müsste (alle Plätze voll, er trägt sie noch nicht); sonst null.
func weicht(d: WaffenDaten) -> Waffe:
	var platz := platz_fuer(namen(), aktiv, kennung(d), PLAETZE + int(spieler.anzug.hat("rueckenhalfter")))
	if platz >= waffen.size() or kennung(waffen[platz].daten) == kennung(d):
		return null
	return waffen[platz]


## Stufe der Waffenleiter, die für diese Waffenart gemerkt ist (0 = keine).
func gemerkte_stufe(d: WaffenDaten) -> int:
	return int(gemerkt.get(kennung(d), {}).get("stufe", 0))


## Hinweis für Kaufpunkte, die eine Waffe geben: was beim Tausch mit den Stufen passiert ("" = nichts zu sagen).
func tausch_hinweis(d: WaffenDaten) -> String:
	var teile: PackedStringArray = []
	var stufe := gemerkte_stufe(d)
	if stufe > 0 and not hat(d):
		teile.append(Sprache.t("kommt mit Stufe %s zurück") % Waffenleiter.roemisch(stufe))
	var alt := weicht(d)
	if alt and alt.relikt == "" and alt.stufe > 0:
		teile.append(Sprache.t("Stufe %s bleibt gemerkt") % Waffenleiter.roemisch(alt.stufe))
	return " · ".join(teile)


func _merken(w: Waffe) -> void:
	if w.relikt != "" or w.stufe <= 0:
		return
	gemerkt[kennung(w.daten)] = {"art": w.resonanz, "stufe": w.stufe, "mutationen": w.mutationen.duplicate(), "uebertakt": w.uebertakt}
	Steuerung.melden(Sprache.t("%s · Stufe %s bleibt gemerkt") % [Sprache.t(w.daten.name), Waffenleiter.roemisch(w.stufe)])


func _erinnern(w: Waffe) -> void:
	var id := kennung(w.daten)
	if w.relikt != "" or not gemerkt.has(id):
		return
	var e: Dictionary = gemerkt[id]
	gemerkt.erase(id)
	w.mutationen = Waffenleiter.mutationen_bereinigen(e.mutationen, int(e.stufe))
	w.stufe_setzen(String(e.art), int(e.stufe))
	w.uebertakt_setzen(int(e.get("uebertakt", 0)))


func in_der_hand() -> Waffe:
	return waffen[aktiv] if aktiv >= 0 and aktiv < waffen.size() else null


## Gibt dem Spieler eine Waffe (oder füllt ihre Munition auf, wenn er sie schon hat) und nimmt sie in die Hand.
## ziehen = false: ohne Ziehen-Bewegung (Startwaffe).
func geben(d: WaffenDaten, ziehen := true, relikt := "") -> Waffe:
	var platz := platz_fuer(namen(), aktiv, kennung(d), PLAETZE + int(spieler.anzug.hat("rueckenhalfter")))
	var gleich := platz < waffen.size() and kennung(waffen[platz].daten) == kennung(d)
	if gleich and relikt.is_empty():
		var da := waffen[platz]
		da.nachladen_abbrechen()
		da.magazin.inhalt = da.magazin.groesse
		da.munition_auffuellen()
		if platz != aktiv:
			wechseln(platz)
		return da
	var w := Waffe.new()
	w.relikt = relikt
	if gleich:
		w.aufsaetze = waffen[platz].aufsaetze.duplicate()
	add_child(w)
	w.einrichten(d, spieler, kamera)
	if platz < waffen.size():
		var alt := waffen[platz]
		_merken(alt)
		waffen[platz] = w
		alt.nachladen_abbrechen()
		alt.queue_free()
		aktiv = -1
	else:
		waffen.append(w)
	_erinnern(w)
	_zeigen(platz, ziehen)
	return w


## Nimmt eine Waffe, die nicht in der Hand ist, ganz aus dem Arsenal (Umschmelze der Kolonie). Die in der Hand bleibt.
func ablegen(w: Waffe) -> void:
	var hand := in_der_hand()
	if not w in waffen or w == hand:
		return
	waffen.erase(w)
	aktiv = waffen.find(hand)
	w.nachladen_abbrechen()
	w.queue_free()


## Nimmt die Waffe in Platz i in die Hand. Gibt false zurück, wenn es nichts zu wechseln gibt.
func wechseln(i: int) -> bool:
	if i < 0 or i >= waffen.size() or i == aktiv:
		return false
	var alt := in_der_hand()
	if alt:
		alt.nachladen_abbrechen()
	_zeigen(i, true)
	return true


func naechste(schritt := 1) -> bool:
	if waffen.size() < 2:
		return false
	return wechseln(posmod(aktiv + schritt, waffen.size()))


func _zeigen(i: int, ziehen: bool) -> void:
	aktiv = i
	for j in waffen.size():
		var an := j == i
		waffen[j].visible = an and not spieler.tot
		waffen[j].set_process(an)
		waffen[j].set_process_unhandled_input(an)
	if ziehen:
		waffen[i].ziehen()
	gewechselt.emit(waffen[i])


func _unhandled_input(event: InputEvent) -> void:
	if spieler == null or spieler.tot or not Steuerung.ist_gefangen():
		return
	if event.is_action_pressed("waffe_1"):
		wechseln(0)
	elif event.is_action_pressed("waffe_2"):
		wechseln(1)
	elif event.is_action_pressed("waffe_3"):
		wechseln(2)
	elif event.is_action_pressed("waffe_weiter"):
		naechste(1)
	elif event.is_action_pressed("waffe_zurueck"):
		naechste(-1)
