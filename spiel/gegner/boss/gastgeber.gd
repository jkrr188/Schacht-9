class_name Gastgeber
extends Bossverhalten
## Boss der Chefetage: der Gastgeber, ein hagerer Herr im Sakko mit Porzellanmaske, Zylinder und Gehstock. Er gehört
## dem Haus und benimmt sich auch so: Er erscheint, wo er will.
##   Maskenball: Er verschwindet in rotem Rauch und taucht im Kreis um den Spieler wieder auf – zusammen mit zwei
##   Trugbildern, die genauso aussehen. Nur der echte trägt ein rotes Licht an der Brust; die Trugbilder zerfallen nach
##   wenigen Treffern zu Rauch (und nach einer Weile von selbst).
##   Verbeugung: Steht der Spieler weit weg oder außer Sicht, tritt er hinter ihm aus dem Rauch.
##   Stockstoß: aus kurzer Entfernung holt er aus und stößt mit dem Stock vor; wer getroffen wird, fliegt zurück.
##   Helfer: Porzellangäste.

const BALL_PAUSE := Vector2(16.0, 22.0)
const BALL_ERSTER := 6.0
const VERBEUGUNG_WEIT := 22.0       ## so weit weg (oder so lange außer Sicht) holt er den Spieler ein
const AUSSER_SICHT := 6.0
const VERBEUGUNG_PAUSE := 9.0
const KREIS := Vector2(6.5, 9.0)    ## Abstand zum Spieler beim Auftauchen
const TRUGBILDER := 2
const TRUG_LEBEN := 0.05            ## Anteil seines vollen Lebens
const TRUG_SCHADEN := 0.5
const TRUG_DAUER := 16.0
const STOSS_WEITE := Vector2(2.8, 8.0)
const STOSS_PAUSE := Vector2(4.5, 6.5)
const STOSS_AUSHOLEN := 0.45
const STOSS_TEMPO := 11.0
const STOSS_DAUER := 0.5
const STOSS_TREFFER := 1.5
const STOSS_ANTEIL := 0.7
const ROT := Color(1.0, 0.18, 0.15)

enum Zug { NICHTS, STOSS_AUSHOLEN, STOSS }

var zug_jetzt := Zug.NICHTS
var trugbilder: Array[Zombie] = []
var baelle := 0
var verbeugungen := 0
var stoesse := 0

var _zeit := 0.0
var _bis_ball := BALL_ERSTER
var _bis_verbeugung := 4.0
var _bis_stoss := 2.0
var _ausser_sicht := 0.0
var _richtung := Vector3.FORWARD
var _getroffen := false
var _zufall := RandomNumberGenerator.new()


func aufbauen() -> void:
	_zufall.randomize()
	# das rote Licht an der Brust: daran erkennt man den echten unter den Trugbildern
	lichter.append(Gegnerlicht.punkt(zombie, ROT, 1.6, 3.6, Vector3(0, 1.25 * zombie.groesse, 0.45)))
	lichter.append(Gegnerlicht.punkt(zombie, farbe(), 0.5, 2.2, Vector3(0, 2.0 * zombie.groesse, 0.3)))


func zug(delta: float, ziel: Spieler) -> void:
	_zeit += delta
	_bis_ball -= delta
	_bis_verbeugung -= delta
	_bis_stoss -= delta
	_trugbilder_aufraeumen()
	var weg := ziel.global_position - zombie.global_position
	weg.y = 0.0
	var d := weg.length()
	var sieht := zombie.sieht_frei(zombie.global_position + Vector3(0, Zombie.AUGEN * zombie.groesse, 0))
	_ausser_sicht = 0.0 if sieht else _ausser_sicht + delta
	match zug_jetzt:
		Zug.NICHTS:
			if zombie.zustand != Zombie.Zustand.JAGEN:
				return
			var auf_hoehe := absf(ziel.global_position.y - zombie.global_position.y) < 1.2
			if _bis_ball <= 0.0:
				maskenball(ziel)
			elif _bis_verbeugung <= 0.0 and (d > VERBEUGUNG_WEIT or _ausser_sicht > AUSSER_SICHT or not auf_hoehe):
				verbeugung(ziel)
			elif _bis_stoss <= 0.0 and d > STOSS_WEITE.x and d < STOSS_WEITE.y and auf_hoehe and sieht:
				zug_jetzt = Zug.STOSS_AUSHOLEN
				_zeit = 0.0
				zombie.festnieten(0.2)
				zombie._spiele("Idle_Attack", 1.4)
				Effekte.klang_bei(zombie.get_parent(), Klang.datei("woosh1.ogg"), zombie.global_position + Vector3(0, 1.6, 0), -2.0, 0.6)
		Zug.STOSS_AUSHOLEN:
			zombie.festnieten(0.2)
			drehen(weg, delta, 10.0)
			if _zeit >= STOSS_AUSHOLEN:
				_richtung = weg.normalized() if d > 0.1 else zombie.global_basis.z
				_getroffen = false
				zug_jetzt = Zug.STOSS
				_zeit = 0.0
				stoesse += 1
				zombie._spiele("Punch", 1.6)
				Effekte.klang_bei(zombie.get_parent(), Klang.datei("woosh1.ogg"), zombie.global_position + Vector3(0, 1.6, 0), 2.0, 0.9)
		Zug.STOSS:
			_stossen(ziel)


## Vorstoßen mit dem Stock: geradeaus, bis er trifft, an eine Wand stößt oder die Zeit um ist.
func _stossen(ziel: Spieler) -> void:
	zombie.festnieten(0.2)
	var zeit: float = zombie.get_meta(Wirkung.ZEITLUPE_META) if zombie.has_meta(Wirkung.ZEITLUPE_META) else 1.0
	zombie.velocity = _richtung * STOSS_TEMPO * zeit + Vector3(0, -0.5, 0)
	zombie.rotation.y = atan2(_richtung.x, _richtung.z)
	zombie.move_and_slide()
	var zum_spieler := ziel.global_position - zombie.global_position
	zum_spieler.y = 0.0
	if not _getroffen and zum_spieler.length() < STOSS_TREFFER and absf(ziel.global_position.y - zombie.global_position.y) < 1.2:
		_getroffen = true
		ziel.schaden_nehmen(zombie.schaden * STOSS_ANTEIL, zombie.global_position)
		ziel.rueckstoss_geben(Vector2(randf_range(-1.5, 1.5), 3.5))
		ziel.erschuettern(0.4)
		Effekte.klang_bei(zombie.get_parent(), Klang.datei("impactSoft_heavy_000.ogg"), ziel.global_position + Vector3(0, 1.0, 0), 0.0, 0.8)
	var gegen_wand := false
	for i in zombie.get_slide_collision_count():
		var n := zombie.get_slide_collision(i).get_normal()
		if absf(n.y) < 0.5 and n.dot(_richtung) < -0.6:
			gegen_wand = true
	if gegen_wand or _getroffen or _zeit >= STOSS_DAUER:
		_ende()


func _ende() -> void:
	zug_jetzt = Zug.NICHTS
	_zeit = 0.0
	_bis_stoss = _zufall.randf_range(STOSS_PAUSE.x, STOSS_PAUSE.y)
	zombie._festgenietet = 0.0
	zombie._gehen()


## Maskenball: verschwinden und im Kreis um den Spieler wieder auftauchen, mit zwei Trugbildern.
func maskenball(ziel: Spieler) -> void:
	baelle += 1
	_bis_ball = _zufall.randf_range(BALL_PAUSE.x, BALL_PAUSE.y)
	_bis_verbeugung = VERBEUGUNG_PAUSE
	var orte := kreis_um(ziel, 1 + TRUGBILDER)
	if orte.is_empty():
		return
	bruellen(0.0)
	var echt := _zufall.randi() % orte.size()
	_springen(orte[echt])
	var welt := zombie.get_parent()
	for i in orte.size():
		if i == echt or trugbilder.size() >= TRUGBILDER:
			continue
		var t := trugbild(welt, orte[i])
		if t:
			trugbilder.append(t)
	Effekte.klang_bei(welt, Klang.resonanz_klang("echo"), ziel.global_position + Vector3(0, 1.6, 0), 2.0, 0.55)


## Verbeugung: tritt hinter dem Spieler aus dem Rauch (er war zu weit weg oder außer Sicht).
func verbeugung(ziel: Spieler) -> void:
	verbeugungen += 1
	_bis_verbeugung = VERBEUGUNG_PAUSE
	_ausser_sicht = 0.0
	var orte := kreis_um(ziel, 1, true)
	if orte.is_empty():
		return
	_springen(orte[0])


func _springen(ort: Vector3) -> void:
	var welt := zombie.get_parent()
	Gastgeber.rauch(welt, zombie.global_position + Vector3(0, 1.0 * zombie.groesse, 0))
	zombie.global_position = ort
	zombie.reset_physics_interpolation()
	zombie.velocity = Vector3.ZERO
	if zombie.ziel:
		var weg := zombie.ziel.global_position - ort
		zombie.rotation.y = atan2(weg.x, weg.z)
	Gastgeber.rauch(welt, ort + Vector3(0, 1.0 * zombie.groesse, 0))
	Effekte.klang_bei(welt, Klang.datei("woosh1.ogg"), ort + Vector3(0, 1.4, 0), 2.0, 0.45)
	zombie.entdecken(false)
	zombie.steckt_seit = zombie._jetzt()


## Ein Trugbild: sieht aus wie er, hält aber kaum etwas aus und schlägt schwächer zu. Zählt nicht zur Welle.
func trugbild(welt: Node, ort: Vector3) -> Zombie:
	if welt == null or not welt.is_inside_tree():
		return null
	var t := Zombie.new().einrichten({
		"sorte": zombie.sorte,
		"spezial": Trugbild.SORTE,
		"leben": maxf(zombie.max_leben * TRUG_LEBEN, 60.0),
		"tempo": zombie.tempo,
		"gang": zombie.gang,
		"schaden": zombie.schaden * TRUG_SCHADEN,
		"groesse": zombie.groesse,
		"sicht": 2.0,
		"stimme": 0.0,
		"ziel": zombie.ziel,
	})
	var b := Trugbild.new()
	b.name = "Trugbild"
	b.dauer = TRUG_DAUER
	t.add_child(b)
	welt.add_child(t)
	t.sofort_da(ort)
	Gastgeber.rauch(welt, ort + Vector3(0, 1.0 * zombie.groesse, 0))
	return t


func _trugbilder_aufraeumen() -> void:
	for t in trugbilder.duplicate():
		if not is_instance_valid(t) or t.ist_tot():
			trugbilder.erase(t)


## Punkte im Kreis um den Spieler (gleichmäßig verteilt, auf dem Navigationsnetz, in Sichtweite des Spielers).
## hinten: der erste Punkt liegt hinter seinem Blick.
func kreis_um(sp: Spieler, anzahl: int, hinten := false) -> Array[Vector3]:
	var orte: Array[Vector3] = []
	var karte := zombie.agent.get_navigation_map() if zombie.agent else RID()
	var blick := -sp.kamera.global_basis.z if sp.kamera else Vector3.FORWARD
	blick.y = 0.0
	blick = blick.normalized() if blick.length() > 0.01 else Vector3.FORWARD
	var start := PI if hinten else _zufall.randf_range(0.0, TAU)
	var raum := zombie.get_world_3d().direct_space_state
	var auge := sp.global_position + Vector3(0, 1.0, 0)
	for i in anzahl:
		var bester := Vector3.INF
		for versuch in 10:
			var winkel := start + TAU * float(i) / float(anzahl) + _zufall.randf_range(-0.5, 0.5) * (1.0 + versuch * 0.25)
			var punkt := sp.global_position + blick.rotated(Vector3.UP, winkel) * _zufall.randf_range(KREIS.x, KREIS.y)
			var netz := NavigationServer3D.map_get_closest_point(karte, punkt) if karte.is_valid() else punkt
			if absf(netz.y - sp.global_position.y) > 0.8 or netz.distance_to(punkt) > 1.5:
				continue
			var sicht := PhysicsRayQueryParameters3D.create(auge, netz + Vector3(0, 1.0, 0), 1)
			if not raum.intersect_ray(sicht).is_empty():
				continue
			bester = netz
			break
		if bester != Vector3.INF:
			orte.append(bester)
	return orte


func _gestorben(z: Zombie, zone: StringName) -> void:
	super(z, zone)
	for t in trugbilder:
		if is_instance_valid(t) and not t.ist_tot():
			var b := t.get_node_or_null("Trugbild") as Trugbild
			if b:
				b.vergehen()
	trugbilder.clear()


## Roter Rauch (Erscheinen, Verschwinden, zerfallene Trugbilder).
static func rauch(welt: Node, ort: Vector3) -> void:
	if welt == null or not welt.is_inside_tree():
		return
	var farben := Gradient.new()
	farben.set_color(0, Color(0.7, 0.06, 0.05, 0.0))
	farben.add_point(0.12, Color(0.55, 0.05, 0.05, 0.8))
	farben.add_point(0.6, Color(0.22, 0.03, 0.04, 0.55))
	farben.set_color(farben.get_point_count() - 1, Color(0.06, 0.02, 0.02, 0.0))
	Effekte._wolke(welt, ort, 22, 2.4, 1.3, 0.32, farben, 0.8, 2.4, Vector2(0.7, 1.8))
	Effekte.lichtblitz(welt, ort, ROT, 3.0, 5.0, 0.5)
