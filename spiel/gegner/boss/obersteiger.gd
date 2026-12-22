class_name Obersteiger
extends Bossverhalten
## Der Obersteiger: Vollrath, der die letzte Schicht auf Band gesprochen hat. Boss der Geheimquest (quest/), er kommt
## mit dem Pfropfen aus der Mutterader herauf. Weißer Schachthut, durch den die Ader gewachsen ist, ein Kristallstock
## im Rücken, in der Hand der Häckel.
##   Kristallsaat: Er stößt den Häckel auf, und dort, wo der Spieler gleich steht, schießen Sporne aus dem Boden
##   (Ring am Boden warnt, Kristallsaat).
##   Schichtruf: Ein Hornstoß aus dem Berg, und rings um ihn stehen Tote aus dem Boden auf.
##   Einfahren: Bei zwei Dritteln und einem Drittel des Lebens fährt er in den Fels und bricht an anderer Stelle wieder
##   heraus, in einem Kranz aus Spornen.
##   Schulterkristall: Schwachstelle im Rücken. Zerschossen taumelt er, seine Saat kommt danach seltener.

const SAAT_WEITE := Vector2(4.0, 30.0)
const SAAT_PAUSE := Vector2(4.5, 6.5)
const SAAT_AUSHOLEN := 0.8
const SAAT_SPORNE := 3
const SAAT_ANTEIL := 0.6               ## Schaden eines Sporns, Anteil seines Schlags
const RUF_PAUSE := Vector2(15.0, 21.0)
const RUF_AUSHOLEN := 1.2
const RUF_ANZAHL := 3
const RUF_MAX := 6                     ## so viele Gerufene höchstens zugleich
const EINFAHREN_DAUER := 2.4
const EINFAHREN_WEITE := Vector2(6.0, 10.0)
const KRANZ := 6
const OHNE_KRISTALL := 1.6             ## Saat-Pause mal so viel, wenn der Schulterkristall zerschossen ist

enum Zug { NICHTS, SAAT, RUF, IM_FELS }

var zug_jetzt := Zug.NICHTS
var saaten := 0
var rufe := 0
var einfahrten := 0
var gerufene: Array[Zombie] = []
var kristall_ab := false

var _zeit := 0.0
var _bis_saat := 3.0
var _bis_ruf := 9.0
var _schicht := 0
var _glut: OmniLight3D


func aufbauen() -> void:
	_glut = Gegnerlicht.punkt(zombie, farbe(), 1.6, 5.0, Vector3(-0.2, 1.7 * zombie.groesse, -0.25))
	lichter.append(_glut)


func _spieler() -> Array:
	var welt := zombie.get_parent()
	if welt is Bunker and (welt as Bunker).grusel != null:
		return (welt as Bunker).grusel.alle_spieler()
	return [zombie.ziel] if is_instance_valid(zombie.ziel) else []


func zug(delta: float, ziel: Spieler) -> void:
	_zeit += delta
	_bis_saat -= delta
	_bis_ruf -= delta
	var weg := ziel.global_position - zombie.global_position
	weg.y = 0.0
	match zug_jetzt:
		Zug.NICHTS:
			if zombie.zustand != Zombie.Zustand.JAGEN:
				return
			var d := weg.length()
			gerufene = gerufene.filter(func(z): return is_instance_valid(z) and not z.ist_tot())
			if _bis_ruf <= 0.0 and gerufene.size() <= RUF_MAX - RUF_ANZAHL:
				_beginnen(Zug.RUF)
			elif _bis_saat <= 0.0 and d > SAAT_WEITE.x and d < SAAT_WEITE.y:
				_beginnen(Zug.SAAT)
		Zug.SAAT:
			zombie.festnieten(0.2)
			drehen(weg, delta)
			if _zeit >= SAAT_AUSHOLEN:
				kristallsaat(ziel)
				_ende()
		Zug.RUF:
			zombie.festnieten(0.2)
			if _zeit >= RUF_AUSHOLEN:
				schichtruf()
				_ende()
		Zug.IM_FELS:
			zombie.festnieten(0.2)
			if _zeit >= EINFAHREN_DAUER:
				_ausfahren(ziel)


func _beginnen(neu: Zug) -> void:
	zug_jetzt = neu
	_zeit = 0.0
	zombie.festnieten(0.2)
	var welt := zombie.get_parent()
	if neu == Zug.SAAT:
		zombie._spiele("Punch", 0.6)
		Effekte.klang_bei(welt, Klang.quest("rad"), zombie.global_position + Vector3(0, 0.3, 0), 2.0, 0.6)
	else:
		zombie._spiele("Idle_Attack", 0.7)
		Effekte.klang_bei(welt, Klang.quest("ruf"), zombie.global_position + Vector3(0, 2.0, 0), 8.0)
		bruellen(-80.0)   # nur die Lichter flackern auf, das Horn ist sein Ruf


func _ende() -> void:
	zug_jetzt = Zug.NICHTS
	_zeit = 0.0
	zombie._festgenietet = 0.0
	zombie._gehen()


## Sporne dort, wo der Spieler gleich steht.
func kristallsaat(ziel: Spieler) -> Array[Kristallsaat]:
	saaten += 1
	_bis_saat = randf_range(SAAT_PAUSE.x, SAAT_PAUSE.y) * (OHNE_KRISTALL if kristall_ab else 1.0)
	var gesetzt: Array[Kristallsaat] = []
	var welt := zombie.get_parent()
	var zufall := RandomNumberGenerator.new()
	zufall.randomize()
	var grund := Vector3(ziel.global_position.x, _boden_bei(ziel.global_position), ziel.global_position.z)
	for ort: Vector3 in LetzteSchicht.saat_orte(grund, ziel.velocity, SAAT_SPORNE, zufall):
		gesetzt.append(Kristallsaat.setzen(welt, Vector3(ort.x, grund.y, ort.z), _spieler, zombie.schaden * SAAT_ANTEIL, farbe()))
	Bossverhalten.ring(welt, zombie.global_position, farbe(), 2.5, 0.3)
	return gesetzt


func _boden_bei(ort: Vector3) -> float:
	var raum := zombie.get_world_3d().direct_space_state
	var unten := raum.intersect_ray(PhysicsRayQueryParameters3D.create(ort + Vector3(0, 0.6, 0), ort + Vector3(0, -3.0, 0), 1))
	return float(unten.position.y) if not unten.is_empty() else ort.y


## Tote stehen rings um ihn auf (über die Regie des Grusels, zählen als Lauernde und danach zur Welle).
func schichtruf() -> int:
	rufe += 1
	_bis_ruf = randf_range(RUF_PAUSE.x, RUF_PAUSE.y)
	var welt := zombie.get_parent() as Bunker
	if welt == null or welt.grusel == null:
		return 0
	var gesetzt := 0
	for i in RUF_ANZAHL:
		var ort: Vector3 = welt.grusel._boden_nahe(zombie.global_position, 2.5, 6.0)
		if ort == Vector3.INF or absf(ort.y - zombie.global_position.y) > 1.5:
			continue
		var hin := zombie.ziel.global_position - ort if is_instance_valid(zombie.ziel) else Vector3.FORWARD
		var z := welt.grusel.lauerer_stellen(ort, atan2(hin.x, hin.z), true)
		if z == null:
			continue
		Effekte.splitter(welt, ort + Vector3(0, 0.1, 0), Vector3.UP, farbe(), 8, 3.0)
		z.aufwachen.call_deferred(false)
		gerufene.append(z)
		gesetzt += 1
	Bossverhalten.ring(welt, zombie.global_position, farbe(), 7.0, 0.6)
	return gesetzt


## Statt Helfern: Bei zwei Dritteln und einem Drittel fährt er in den Fels.
func _helfer_pruefen() -> void:
	var bei: Array = daten().get("helfer_bei", [])
	if gerufen >= bei.size() or zug_jetzt == Zug.IM_FELS:
		return
	if zombie.leben / maxf(zombie.max_leben, 1.0) <= float(bei[gerufen]):
		gerufen += 1
		einfahren()


## Versinkt im Boden (nicht zu treffen), bricht nach EINFAHREN_DAUER woanders wieder heraus.
func einfahren() -> void:
	if zombie.ist_tot() or zug_jetzt == Zug.IM_FELS:
		return
	einfahrten += 1
	_betaeubt = 0.0   # wer taumelt, fängt sich: Im Fels läuft seine Zeit weiter
	zug_jetzt = Zug.IM_FELS
	_zeit = 0.0
	_schicht = zombie.collision_layer
	zombie.collision_layer = 0
	zombie.festnieten(EINFAHREN_DAUER + 0.3)
	var welt := zombie.get_parent()
	Effekte.klang_bei(welt, Klang.quest("puls"), zombie.global_position, 4.0, 1.3)
	Effekte.splitter(welt, zombie.global_position + Vector3(0, 0.2, 0), Vector3.UP, farbe(), 20, 5.0)
	Bossverhalten.ring(welt, zombie.global_position, farbe(), 4.0, 0.5)
	if is_instance_valid(zombie._figur):
		var t := zombie._figur.create_tween()
		t.tween_property(zombie._figur, "position:y", -2.6 * zombie.groesse, 0.5).set_ease(Tween.EASE_IN)
		t.tween_callback(zombie._figur.hide)
	verborgen = true
	for l in lichter:
		if is_instance_valid(l):
			l.visible = false


func _ausfahren(ziel: Spieler) -> void:
	var welt := zombie.get_parent()
	var ort := zombie.global_position
	if welt is Bunker and (welt as Bunker).grusel != null:
		var neu: Vector3 = (welt as Bunker).grusel._boden_nahe(ziel.global_position, EINFAHREN_WEITE.x, EINFAHREN_WEITE.y)
		if neu != Vector3.INF and absf(neu.y - ziel.global_position.y) < 2.5:
			ort = neu
	zombie.global_position = ort
	zombie.reset_physics_interpolation()
	zombie.collision_layer = _schicht
	if is_instance_valid(zombie._figur):
		zombie._figur.show()
		var t := zombie._figur.create_tween()
		t.tween_property(zombie._figur, "position:y", 0.0, 0.25).set_ease(Tween.EASE_OUT)
	verborgen = false
	for l in lichter:
		if is_instance_valid(l):
			l.visible = true
	Effekte.klang_bei(welt, Klang.quest("knoten"), ort, 5.0, 0.7)
	Effekte.splitter(welt, ort + Vector3(0, 0.2, 0), Vector3.UP, farbe(), 26, 6.0)
	Effekte.lichtblitz(welt, ort + Vector3(0, 1.2, 0), farbe(), 6.0, 12.0, 0.5)
	# Kranz aus Spornen um ihn herum
	var grund := _boden_bei(ort + Vector3(0, 0.3, 0))
	for i in KRANZ:
		var w := i * TAU / KRANZ
		Kristallsaat.setzen(welt, Vector3(ort.x + cos(w) * 3.0, grund, ort.z + sin(w) * 3.0), _spieler, zombie.schaden * SAAT_ANTEIL, farbe(), 0.8)
	bruellen(3.0)
	_bis_saat = 1.6
	_ende()
	zombie.entdecken(false)


func _stelle_zerstoert(s: Schwachstelle) -> void:
	if s.art != "schulterkristall":
		return
	kristall_ab = true
	var welt := zombie.get_parent()
	Effekte.klang_bei(welt, Klang.quest("knoten"), zombie.global_position + Vector3(0, 2.0, 0), 4.0, 1.2)
	Effekte.splitter(welt, zombie.global_position + Vector3(0, 2.0 * zombie.groesse * 0.6, 0), Vector3.UP, farbe(), 24, 5.0)
	Montur.abwerfen(s.stueck, welt, -zombie.global_basis.z * 2.0)
	if zug_jetzt != Zug.IM_FELS:
		zug_jetzt = Zug.NICHTS
		betaeuben(3.5)


func _gestorben(z: Zombie, zone: StringName) -> void:
	super._gestorben(z, zone)
	if is_instance_valid(zombie._figur):
		zombie._figur.show()
		zombie._figur.position.y = 0.0
	# seine Schicht fällt mit ihm
	for g in gerufene:
		if is_instance_valid(g) and not g.ist_tot():
			g.treffer(1.0e6, &"koerper", g.global_position + Vector3(0, 1.0, 0), Vector3.UP)
