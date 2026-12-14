class_name Kristallpanzer
extends Node
## Der Kristallpanzer eines Elite-Zombies (Zahlen und Arten in Elite): hängt am Zombie und mindert jeden Treffer, bevor
## er zählt (Zombie.panzer). Von vorn prallen Kugeln mit einem gläsernen Klirren ab, solange die Waffe unter Stufe
## Elite.BRICHT_AB ist; ab dann schlagen sie durch und Splitter fliegen. Im Rücken liegt die offene Ader
## (Schwachstelle „ader“ aus der Montur): Treffer dorthin zählen stärker, und hat sie genug abbekommen, platzt der
## ganze Panzer ab und der Zombie steht kurz benommen. Kugeln von hinten treffen auch neben der Ader voll.
## Dazu seine Stimme: Er klirrt beim Laufen und ruft mit einem gläsernen Ton im Knurren.

signal gebrochen_ist(panzer: Kristallpanzer)

const TAKT := 0.25
const FUNKEN_PAUSE := 0.07     ## so dicht folgen Klirren und Funken höchstens aufeinander (Schrot, Dauerfeuer)
const RUF_PAUSE := Vector2(5.0, 9.0)
const SCHRITT := 2.1           ## Meter je Klirren beim Laufen

var art := ""
var zombie: Zombie
var gebrochen := false
var abgeprallt := 0            ## so viele Treffer hat der Panzer schon gemindert
var durchschlagen := 0         ## so viele Treffer von vorn kamen ungemindert durch (Waffe ab Stufe VI)
var licht: OmniLight3D         ## Glut der offenen Ader im Rücken

var _takt := 0.0
var _offen := false            ## der laufende Treffer geht in die Ader: nichts mindern
var _funken_ab := 0.0
var _uhr := 0.0
var _ruf_in := 2.0
var _weg := 0.0
var _zuletzt := Vector3.INF
var _jagte := false


func _ready() -> void:
	zombie = get_parent() as Zombie
	if zombie == null:
		return
	zombie.panzer = self
	zombie.gestorben.connect(_gestorben)
	_ruf_in = randf_range(1.0, 4.0)
	_aufbauen.call_deferred()   # Zombie._ready baut die Figur erst nach uns


func _aufbauen() -> void:
	var s := ader()
	if s == null:
		return
	s.leben = maxf(zombie.max_leben * Elite.ADER_LEBEN, 1.0)
	s.max_leben = s.leben
	s.getroffen.connect(_ader_getroffen)
	s.zerstoert.connect(_ader_zerstoert)
	licht = Gegnerlicht.punkt(s.stueck, Elite.FARBE_ADER, 1.6, 3.2, Vector3(0, 0, -0.25))
	Gegnerlicht.ausrichten(licht, zombie)


## Die offene Ader im Rücken (null, solange die Figur noch nicht steht).
func ader() -> Schwachstelle:
	if zombie == null or not is_instance_valid(zombie._figur):
		return null
	return zombie._figur.schwachstellen.get("ader")


## Von Zombie.treffer gefragt: Was bleibt vom Treffer übrig?
func mindern(menge: float, _zone: StringName, punkt: Vector3, richtung: Vector3) -> float:
	if gebrochen or _offen or zombie == null:
		return menge
	var hand: Waffe = zombie.ziel.waffe if is_instance_valid(zombie.ziel) else null
	var stufe := Elite.waffenstufe(Waffe.schiesst, hand)
	var hinten := Elite.von_hinten(zombie.global_basis.z, richtung)
	var rest := Elite.durch(menge, stufe, hinten)
	if rest < menge:
		abgeprallt += 1
		_zeigen(punkt, richtung, false)
	elif not hinten:
		durchschlagen += 1
		_zeigen(punkt, richtung, true)
	return rest


## Klirren und Funken am Panzer: abgeprallt (kalt, hell) oder durchgeschlagen (Splitter fliegen).
func _zeigen(punkt: Vector3, richtung: Vector3, durch: bool) -> void:
	if _uhr < _funken_ab or not zombie.is_inside_tree():
		return
	_funken_ab = _uhr + FUNKEN_PAUSE
	var welt := zombie.get_parent()
	if durch:
		Effekte.splitter(welt, punkt, -richtung, Elite.FARBE, 10, 4.0)
		Effekte.klang_bei(welt, Klang.elite("durchschlag"), punkt, -2.0, randf_range(0.9, 1.15))
	else:
		Effekte.funken(welt, punkt, -richtung, 8)
		Effekte.splitter(welt, punkt, -richtung, Elite.FARBE, 4, 2.5)
		Effekte.klang_bei(welt, Klang.elite("abprall"), punkt, -1.0, randf_range(0.85, 1.25))


## Ein Treffer in die offene Ader: trifft den Zombie ungemindert und stärker.
func _ader_getroffen(_stelle: Schwachstelle, menge: float, punkt: Vector3, richtung: Vector3) -> void:
	if zombie == null or zombie.ist_tot():
		return
	var echt := menge * Elite.ADER_FAKTOR
	_offen = true
	zombie.treffer(echt, &"koerper", punkt, richtung)
	_offen = false
	var welt := zombie.get_parent()
	Effekte.schadenszahl(welt, punkt, echt, true)
	Effekte.splitter(welt, punkt, -richtung, Elite.FARBE_ADER, 8, 3.5)


func _ader_zerstoert(_stelle: Schwachstelle) -> void:
	brechen()


## Der Panzer platzt ab: Alle Stücke fliegen weg, der Zombie steht kurz benommen und ist ab jetzt ohne Schutz.
func brechen() -> void:
	if gebrochen or zombie == null:
		return
	gebrochen = true
	var welt := zombie.get_parent()
	if welt == null:
		return
	var mitte := zombie.global_position + Vector3(0, 1.2 * zombie.groesse, 0)
	if is_instance_valid(zombie._figur):
		for stueck in zombie._figur.ausruestung:
			if is_instance_valid(stueck) and stueck.get_parent() is BoneAttachment3D and stueck.is_inside_tree():
				var hinaus := (stueck.global_position - mitte).normalized() * 2.6
				Montur.abwerfen(stueck, welt, hinaus)
	Gegnerlicht.aus(licht, 0.5)
	Effekte.splitter(welt, mitte, Vector3.UP, Elite.FARBE, 26, 5.5)
	Effekte.lichtblitz(welt, mitte, Elite.FARBE, 3.0, 6.0, 0.35)
	Effekte.klang_bei(welt, Klang.elite("bruch"), mitte, 4.0, randf_range(0.92, 1.08))
	if not zombie.ist_tot():
		zombie.festnieten(Elite.BETAEUBT)
		zombie._spiele("HitReact", 0.8)
	gebrochen_ist.emit(self)


func _physics_process(delta: float) -> void:
	if zombie == null or zombie.ist_tot():
		return
	_uhr += delta
	_takt -= delta
	if _takt > 0.0:
		return
	_takt = TAKT
	if licht:
		Gegnerlicht.ausrichten(licht, zombie)
	if zombie.schlaeft or zombie.zustand == Zombie.Zustand.AUFTAUCHEN:
		return
	var jagt := zombie.zustand == Zombie.Zustand.JAGEN or zombie.zustand == Zombie.Zustand.ANGRIFF
	# Ruf: sofort, wenn er den Spieler entdeckt, danach in Abständen (nie im Chor: Klang.stimme_frei)
	_ruf_in -= TAKT
	if jagt and (not _jagte or _ruf_in <= 0.0):
		_ruf_in = randf_range(RUF_PAUSE.x, RUF_PAUSE.y)
		var abstand := zombie.global_position.distance_to(zombie.ziel.global_position) if is_instance_valid(zombie.ziel) else 99.0
		if not _jagte or Klang.stimme_frei(abstand, Time.get_ticks_msec() / 1000.0):
			zombie._rufen(Klang.elite("ruf"), 3.0 if not _jagte else 0.0)
	_jagte = jagt
	# Klirren beim Laufen, solange der Panzer sitzt
	if gebrochen:
		return
	var ort := zombie.global_position
	if _zuletzt != Vector3.INF:
		_weg += Vector2(ort.x - _zuletzt.x, ort.z - _zuletzt.z).length()
	_zuletzt = ort
	if _weg >= SCHRITT:
		_weg = 0.0
		Effekte.klang_bei(zombie.get_parent(), Klang.elite("schritt"), ort + Vector3(0, 1.0, 0), -9.0, randf_range(0.8, 1.3))


func _gestorben(_z: Zombie, _zone: StringName) -> void:
	Gegnerlicht.aus(licht, 0.8)
