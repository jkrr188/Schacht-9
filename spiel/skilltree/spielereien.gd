class_name Spielereien
extends Node
## Die Kuriositäten aus dem Zweig „Unfug“ (Schalter im Skilltree): Konfetti, Quietschköpfe, Ansager, Mondschwerkraft,
## Zeitlupen-Finale. Reiner Spaß ohne nennenswerte Spielwirkung. Talente legt den Knoten an und ruft einrichten() auf.
## Kurzlebige Effekte ohne Schatten und ohne Lampen (Leistung).

const KONFETTI_FARBEN := [Color(1.0, 0.3, 0.45), Color(0.3, 0.85, 1.0), Color(1.0, 0.85, 0.25), Color(0.45, 1.0, 0.45)]
const ANSAGER_FENSTER := 1.2              ## Sekunden Spielzeit zwischen zwei Kills einer Serie
const ANSAGEN := ["Doppel!", "Dreifach!", "Vierfach!", "Massaker!"]
const MOND := 0.45                        ## Anteil der Schwerkraft mit Mondschwerkraft
const ZEITLUPE := 0.3
const ZEITLUPE_DAUER := 1.4               ## Sekunden echte Zeit

static var _gesetzt := -1.0               ## time_scale, den die laufende Zeitlupe gesetzt hat (-1 = keine)
static var _vorher := 1.0

var bunker: Bunker
var spieler: Spieler
var w := {}
var serie := 0                            ## Ansager: Kills der laufenden Serie
var _letzter_kill := -100.0
var _mond_an := false


func einrichten(b: Bunker, wirkung: Dictionary) -> void:
	bunker = b
	spieler = b.spieler
	w = wirkung
	if not b.regie.kill.is_connected(_kill):
		b.regie.kill.connect(_kill)
		b.regie.welle_endet.connect(_welle_endet)
	if an("mond") and not _mond_an:
		_mond_an = true
		spieler._schwerkraft *= MOND


func an(schluessel: String) -> bool:
	return float(w.get(schluessel, 0.0)) > 0.0


func _uhr() -> float:
	return spieler.tarnung.uhr if is_instance_valid(spieler) else Time.get_ticks_msec() / 1000.0


func _kill(z: Zombie, zone: StringName) -> void:
	var ort := z.global_position + Vector3(0, 1.1 * z.groesse, 0)
	if an("konfetti"):
		for farbe: Color in KONFETTI_FARBEN:
			Wirkung._funken(bunker, ort, farbe, 5)
	if an("quietschen") and zone == &"kopf":
		Effekte.klang_bei(bunker, Klang.kopfschuss(), ort + Vector3(0, 0.5, 0), -3.0, randf_range(2.1, 2.5))
	if an("ansager"):
		ansagen()


## Ansager: zählt die Serie und ruft ab dem zweiten Kill aus. Gibt den Ruf zurück ("" = keiner).
func ansagen() -> String:
	var jetzt := _uhr()
	serie = serie + 1 if jetzt - _letzter_kill <= ANSAGER_FENSTER else 1
	_letzter_kill = jetzt
	if serie < 2:
		return ""
	var ruf: String = ANSAGEN[mini(serie - 2, ANSAGEN.size() - 1)]
	Steuerung.melden(ruf)
	return ruf


func _welle_endet(_n: int) -> void:
	if an("finale") and is_inside_tree():
		zeitlupe(get_tree())


## Zeitlupe für einen Augenblick (echte Zeit). Gibt danach den vorigen Wert zurück, wie die Trefferpause.
static func zeitlupe(baum: SceneTree) -> bool:
	if baum == null or _gesetzt >= 0.0:
		return false
	Trefferpause.ende()   # der letzte Kill löst meist gerade eine aus: die Zeitlupe geht vor
	_vorher = Engine.time_scale
	_gesetzt = _vorher * ZEITLUPE
	Engine.time_scale = _gesetzt
	baum.create_timer(ZEITLUPE_DAUER, true, false, true).timeout.connect(Spielereien.zeitlupe_ende)
	return true


static func zeitlupe_ende() -> void:
	if _gesetzt < 0.0:
		return
	if is_equal_approx(Engine.time_scale, _gesetzt):
		Engine.time_scale = _vorher
	_gesetzt = -1.0
