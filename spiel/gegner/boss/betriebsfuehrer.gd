class_name Betriebsfuehrer
extends Bossverhalten
## Boss der Zeche (mittlere Etage): Betriebsführer Krämer von der Werksleitung, der Mitwisser. Schwer, im dunklen
## Anzug mit Krawatte und Brille, in der Rechten ein riesiger Stempel mit violetter Stempelfarbe, in der Linken der
## Aktenkoffer mit dem Bericht. Er verwaltet einen ab:
##   Bescheid: aus der Ferne hebt er den Stempel, und wo man steht, glimmen Stempelrahmen auf (Bescheid); dann fällt
##   ein riesiger Stempel hinein. Wer ausweicht, bleibt heil – zurück bleibt „ABGELEHNT“.
##   Durchwahl: ist man weit weg oder wird es ihm zu bunt, verschwindet er rauschend in der Leitung. Ein Telefon in
##   der Nähe des Spielers klingelt (Zechengrusel.telefon_nahe), und aus ihm tritt er wieder heraus.
##   Kündigung: steht man zu nah, schlägt er den Stempel auf den Boden, ein Ring um ihn herum.
##   Stempel: Schwachstelle in seiner Hand. Ist sie zerschossen, wankt er und kann keine Bescheide mehr ausstellen.
##   Helfer: Lohnbuchhalter.

const BESCHEID_WEITE := Vector2(4.0, 26.0)
const BESCHEID_PAUSE := Vector2(5.0, 7.0)
const AUSHOLEN := 0.9
const BESCHEIDE := 3
const BESCHEID_VORLAUF := 1.3
const BESCHEID_ANTEIL := 0.6
const DURCHWAHL_PAUSE := Vector2(16.0, 22.0)
const DURCHWAHL_AB := 18.0          ## so weit weg wählt er sich sofort durch
const IN_DER_LEITUNG := 2.4
const AUSTRITT := Vector2(5.0, 13.0)   ## so weit vom Spieler tritt er wieder heraus
const KUENDIGUNG_NAH := 3.6
const KUENDIGUNG_WEITE := 4.8
const KUENDIGUNG_PAUSE := Vector2(6.0, 9.0)
const KUENDIGUNG_LADEN := 0.7
const KUENDIGUNG_ANTEIL := 0.8
const OHNE_STEMPEL := 4.0           ## so lange wankt er, wenn der Stempel zerschossen ist

enum Zug { NICHTS, BESCHEID, KUENDIGUNG, LEITUNG }

var zug_jetzt := Zug.NICHTS
var stempel_heil := true
var bescheide := 0
var durchwahlen := 0
var kuendigungen := 0
var austritt := Vector3.INF          ## dort tritt er aus der Leitung (gesetzt beim Einwählen)
var telefon: Telefon                 ## das Telefon, aus dem er kommt (oder null)

var _zeit := 0.0
var _bis_bescheid := 3.0
var _bis_durchwahl := 12.0
var _bis_kuendigung := 2.0
var _schicht := 0
var _mass := Vector3.ONE   ## Größe der Figur, zu der er nach der Leitung zurückkehrt
var _glut: OmniLight3D


func aufbauen() -> void:
	_mass = zombie._figur.scale
	_glut = Gegnerlicht.punkt(zombie, farbe(), 1.3, 4.0)
	_glut.top_level = true
	lichter.append(_glut)
	_glut_folgen()


func _process(_delta: float) -> void:
	_glut_folgen()


func _glut_folgen() -> void:
	if not is_instance_valid(_glut):
		return
	var s := stelle("stempel")
	if s != null and is_instance_valid(s.stueck) and s.stueck.visible:
		_glut.global_position = s.stueck.global_transform * Vector3(0, -0.2, 0)
	elif is_instance_valid(zombie):
		_glut.global_position = zombie.global_position + Vector3(0, 1.6 * zombie.groesse, 0)


func _spieler() -> Array:
	var welt := zombie.get_parent()
	if welt is Bunker and (welt as Bunker).grusel != null:
		return (welt as Bunker).grusel.alle_spieler()
	return [zombie.ziel] if is_instance_valid(zombie.ziel) else []


func zug(delta: float, ziel: Spieler) -> void:
	_zeit += delta
	_bis_bescheid -= delta
	_bis_durchwahl -= delta
	_bis_kuendigung -= delta
	var weg := ziel.global_position - zombie.global_position
	weg.y = 0.0
	match zug_jetzt:
		Zug.NICHTS:
			if zombie.zustand != Zombie.Zustand.JAGEN:
				return
			var d := weg.length()
			if _bis_kuendigung <= 0.0 and d < KUENDIGUNG_NAH:
				_beginnen(Zug.KUENDIGUNG)
			elif _bis_durchwahl <= 0.0 or d > DURCHWAHL_AB:
				einwaehlen(ziel)
			elif stempel_heil and _bis_bescheid <= 0.0 and d > BESCHEID_WEITE.x and d < BESCHEID_WEITE.y:
				_beginnen(Zug.BESCHEID)
		Zug.BESCHEID:
			zombie.festnieten(0.2)
			drehen(weg, delta)
			if _zeit >= AUSHOLEN:
				bescheid(ziel)
				_ende()
		Zug.KUENDIGUNG:
			zombie.festnieten(0.2)
			if _zeit >= KUENDIGUNG_LADEN:
				kuendigung(ziel)
				_ende()
		Zug.LEITUNG:
			zombie.festnieten(0.2)
			if _zeit >= IN_DER_LEITUNG:
				austreten(ziel)


func _beginnen(neu: Zug) -> void:
	zug_jetzt = neu
	_zeit = 0.0
	zombie.festnieten(0.2)
	var welt := zombie.get_parent()
	zombie._spiele("Punch" if neu == Zug.BESCHEID else "Idle_Attack", 0.6)
	Effekte.klang_bei(welt, Klang.grusel("gabel"), zombie.global_position + Vector3(0, 1.8, 0), 2.0, 0.55)
	if is_instance_valid(_glut):
		var t := _glut.create_tween()
		t.tween_property(_glut, "light_energy", 4.0, AUSHOLEN if neu == Zug.BESCHEID else KUENDIGUNG_LADEN)


func _ende() -> void:
	zug_jetzt = Zug.NICHTS
	_zeit = 0.0
	zombie._festgenietet = 0.0
	zombie._gehen()
	if is_instance_valid(_glut):
		_glut.light_energy = 1.3


## Stempelrahmen dort, wo der Spieler steht und gleich steht.
func bescheid(ziel: Spieler) -> Array[Bescheid]:
	bescheide += 1
	_bis_bescheid = randf_range(BESCHEID_PAUSE.x, BESCHEID_PAUSE.y)
	var welt := zombie.get_parent()
	var gesetzt: Array[Bescheid] = []
	var zufall := RandomNumberGenerator.new()
	zufall.randomize()
	var grund := Vector3(ziel.global_position.x, _boden_bei(ziel.global_position), ziel.global_position.z)
	var voraus := Vector3(ziel.velocity.x, 0.0, ziel.velocity.z) * 0.9
	var orte: Array[Vector3] = [grund, grund + voraus]
	while orte.size() < BESCHEIDE:
		var w := zufall.randf() * TAU
		orte.append(grund + Vector3(cos(w), 0.0, sin(w)) * zufall.randf_range(2.0, 3.2))
	for i in BESCHEIDE:
		var ort := orte[i]
		if i == 1 and voraus.length() < 0.6:
			ort = grund + Vector3(zufall.randf_range(-2.5, 2.5), 0.0, zufall.randf_range(-2.5, 2.5))
		gesetzt.append(Bescheid.setzen(welt, Vector3(ort.x, grund.y, ort.z), _spieler, zombie.schaden * BESCHEID_ANTEIL, farbe(),
			BESCHEID_VORLAUF + i * 0.25, zufall.randf_range(-0.5, 0.5)))
	Bossverhalten.ring(welt, zombie.global_position, farbe(), 2.5, 0.3)
	return gesetzt


func _boden_bei(ort: Vector3) -> float:
	var raum := zombie.get_world_3d().direct_space_state
	var unten := raum.intersect_ray(PhysicsRayQueryParameters3D.create(ort + Vector3(0, 0.6, 0), ort + Vector3(0, -3.0, 0), 1))
	return float(unten.position.y) if not unten.is_empty() else ort.y


## Stempelschlag auf den Boden: violetter Ring, Schaden im Umkreis.
func kuendigung(ziel: Spieler) -> void:
	kuendigungen += 1
	_bis_kuendigung = randf_range(KUENDIGUNG_PAUSE.x, KUENDIGUNG_PAUSE.y)
	var welt := zombie.get_parent()
	var ort := zombie.global_position
	Bossverhalten.ring(welt, ort, farbe(), KUENDIGUNG_WEITE, 0.35)
	Effekte.lichtblitz(welt, ort + Vector3(0, 0.6, 0), farbe(), 5.0, 7.0, 0.3)
	Effekte._partikel(welt, ort, Vector3.UP, Effekte._staub(), 18, 3.0, 1.0, Vector3(0.15, 0.15, 0.15))
	Effekte.klang_bei(welt, Klang.grusel("stempel"), ort + Vector3(0, 0.3, 0), 6.0, 0.7)
	Tarnung.laerm(zombie.get_tree(), ort, 18.0)
	var staerke := 1.0 if stempel_heil else 0.6
	if Bossverhalten.umkreis_treffer(ziel, ort, KUENDIGUNG_WEITE, zombie.schaden * KUENDIGUNG_ANTEIL * staerke):
		ziel.erschuettern(0.45)


## Verschwindet rauschend in der Leitung; nach IN_DER_LEITUNG tritt er beim Spieler wieder heraus.
func einwaehlen(ziel: Spieler) -> void:
	if zombie.ist_tot() or zug_jetzt == Zug.LEITUNG:
		return
	durchwahlen += 1
	_bis_durchwahl = randf_range(DURCHWAHL_PAUSE.x, DURCHWAHL_PAUSE.y)
	_betaeubt = 0.0
	zug_jetzt = Zug.LEITUNG
	_zeit = 0.0
	_schicht = zombie.collision_layer
	zombie.collision_layer = 0
	zombie.festnieten(IN_DER_LEITUNG + 0.3)
	var welt := zombie.get_parent()
	Effekte.klang_bei(welt, Klang.grusel("rauschen"), zombie.global_position + Vector3(0, 1.5, 0), 4.0, 0.6)
	Effekte.lichtblitz(welt, zombie.global_position + Vector3(0, 1.5, 0), farbe(), 4.0, 6.0, 0.3)
	Bossverhalten.ring(welt, zombie.global_position, farbe(), 3.0, 0.4)
	if is_instance_valid(zombie._figur):
		var f := zombie._figur
		var t := f.create_tween()
		for i in 3:   # flackert wie ein schlechtes Bild
			t.tween_callback(f.hide)
			t.tween_interval(0.06)
			t.tween_callback(f.show)
			t.tween_interval(0.08)
		t.tween_property(f, "scale", _mass * Vector3(0.05, 1.3, 0.05), 0.15)
		t.tween_callback(f.hide)
	verborgen = true
	for l in lichter:
		if is_instance_valid(l):
			l.visible = false
	# wo er herauskommt: am liebsten aus einem Telefon in der Nähe des Spielers, das dafür klingelt
	telefon = null
	austritt = Vector3.INF
	var verwaltung: Zechengrusel = welt.get("verwaltung") as Zechengrusel if welt != null else null
	if verwaltung != null:
		telefon = verwaltung.telefon_nahe(ziel.global_position, AUSTRITT.x, AUSTRITT.y)
	if telefon != null:
		austritt = telefon.vorne(1.1)
		telefon.klingeln(IN_DER_LEITUNG + 1.0)
	else:
		austritt = _boden_nahe(ziel.global_position)


## Punkt auf dem Navigationsnetz in AUSTRITT-Entfernung um den Ort (INF: keiner).
func _boden_nahe(um: Vector3) -> Vector3:
	var karte := zombie.get_world_3d().navigation_map
	for versuch in 12:
		var w := randf() * TAU
		var p := um + Vector3(cos(w), 0.0, sin(w)) * randf_range(AUSTRITT.x, AUSTRITT.x + 4.0)
		var nah := NavigationServer3D.map_get_closest_point(karte, p) if karte.is_valid() else p
		if Vector2(nah.x - p.x, nah.z - p.z).length() < 0.8 and absf(nah.y - um.y) < 1.5:
			return nah
	return Vector3.INF


func austreten(ziel: Spieler) -> void:
	var welt := zombie.get_parent()
	var ort := zombie.global_position
	if austritt != Vector3.INF:
		ort = austritt
	zombie.global_position = ort
	zombie.reset_physics_interpolation()
	zombie.collision_layer = _schicht
	if is_instance_valid(telefon):
		telefon.aufhoeren()
		Effekte.klang_bei(welt, Klang.grusel("gabel"), telefon.global_position, 4.0, 0.7)
	if is_instance_valid(zombie._figur):
		zombie._figur.show()
		zombie._figur.scale = _mass * Vector3(0.05, 1.3, 0.05)
		var t := zombie._figur.create_tween()
		t.tween_property(zombie._figur, "scale", _mass, 0.18).set_ease(Tween.EASE_OUT)
	verborgen = false
	for l in lichter:
		if is_instance_valid(l):
			l.visible = true
	Effekte.klang_bei(welt, Klang.grusel("rauschen"), ort + Vector3(0, 1.5, 0), 5.0, 0.8)
	Effekte.lichtblitz(welt, ort + Vector3(0, 1.4, 0), farbe(), 6.0, 10.0, 0.5)
	Bossverhalten.ring(welt, ort, farbe(), 4.0, 0.5)
	bruellen(3.0)
	_bis_bescheid = 1.2
	_bis_kuendigung = minf(_bis_kuendigung, 1.0)
	_ende()
	zombie.entdecken(false)
	if is_instance_valid(ziel):
		var weg := ziel.global_position - ort
		zombie.rotation.y = atan2(weg.x, weg.z)


func _stelle_zerstoert(s: Schwachstelle) -> void:
	if s.art != "stempel":
		return
	stempel_heil = false
	var welt := zombie.get_parent()
	Effekte.splitter(welt, s.global_position, Vector3.UP, farbe(), 30, 4.0)
	Effekte.klang_bei(welt, Klang.grusel("stempel"), s.global_position, 4.0, 1.4)
	Montur.abwerfen(s.stueck, welt, -zombie.global_basis.z * 2.0)
	if zug_jetzt != Zug.LEITUNG:
		zug_jetzt = Zug.NICHTS
		betaeuben(OHNE_STEMPEL)


func _gestorben(z: Zombie, zone: StringName) -> void:
	super._gestorben(z, zone)
	if is_instance_valid(zombie._figur):
		zombie._figur.show()
		zombie._figur.scale = _mass
	if is_instance_valid(telefon):
		telefon.aufhoeren()
