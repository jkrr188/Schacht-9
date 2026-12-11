class_name Schaltwaerter
extends Bossverhalten
## Boss der mittleren Etage: der Schaltwärter, hoch gewachsen, mit Trafo-Tornister und zwei glühenden Spulen auf den
## Schultern; zwischen ihnen knistert es blau.
##   Lichtbogen: aus der Ferne lädt er die Spulen auf (Knistern, Funken), merkt sich kurz vor dem Schuss, wo der Spieler
##   steht (ein dünner Leitstrahl zeigt es) und schlägt dann einen Blitz dorthin. Wer rechtzeitig ausweicht oder hinter
##   einer Wand steht, bleibt heil.
##   Entladung: steht man zu nah, entlädt er sich in einem Ring um sich herum.
##   Spulen: zwei Schwachstellen (treffen ihn stärker). Ist eine zerschossen, sind seine Blitze schwächer; sind beide
##   kaputt, bricht er für ein paar Sekunden zusammen und kann keine Blitze mehr schleudern.
##   Helfer: Schildträger.

const BOGEN_WEITE := Vector2(5.0, 24.0)
const BOGEN_PAUSE := Vector2(5.0, 7.0)
const LADEN := 1.15                 ## so lange lädt er …
const MERKEN := 0.35                ## … und so lange vor dem Schuss steht das Ziel fest
const BOGEN_TREFFER := 1.15         ## so nah am gemerkten Punkt trifft der Blitz
const BOGEN_ANTEIL := 0.75
const ENTLADUNG_NAH := 4.2
const ENTLADUNG_WEITE := 5.5
const ENTLADUNG_PAUSE := Vector2(6.0, 9.0)
const ENTLADUNG_LADEN := 0.75
const ENTLADUNG_ANTEIL := 0.8
const UEBERLAST := 4.5              ## so lange liegt er, wenn beide Spulen kaputt sind
const SPULEN := ["spule_r", "spule_l"]
const KNISTERN := Vector2(0.2, 0.6)  ## Pause zwischen zwei kleinen Bögen zwischen den Spulen (sein Erkennungszeichen)

enum Zug { NICHTS, BOGEN, ENTLADUNG }

var zug_jetzt := Zug.NICHTS
var spulen_heil := 2
var boegen := 0
var entladungen := 0

var _zeit := 0.0
var _bis_bogen := 3.0
var _bis_entladung := 2.0
var _ziel_punkt := Vector3.ZERO
var _gemerkt := false
var _funken := 0.0
var _leitstrahl: MeshInstance3D
var _folgen: Array[Dictionary] = []     ## {licht, stueck}: Lichter an den Spulen
var _bis_knistern := 0.5

static var _stoffe := {}        ## Farbe|Leuchten → Material der Strahlen (geteilt, die Bögen knistern oft)


func aufbauen() -> void:
	for name_stelle: String in SPULEN:
		var s := stelle(name_stelle)
		if s == null:
			continue
		var l := Gegnerlicht.punkt(zombie, farbe(), 1.2, 3.2)
		l.top_level = true
		lichter.append(l)
		_folgen.append({"licht": l, "stueck": s.stueck})
	_lichter_folgen()


func _process(delta: float) -> void:
	_lichter_folgen()
	_bis_knistern -= delta
	if _bis_knistern <= 0.0:
		_bis_knistern = randf_range(KNISTERN.x, KNISTERN.y)
		_spulen_bogen()


## Zwischen den beiden heilen Spulen springt immer wieder ein kleiner blauer Bogen über – so erkennt man ihn von Weitem.
func _spulen_bogen() -> void:
	if zombie == null or zombie.ist_tot() or zombie.schlaeft or spulen_heil < 2:
		return
	var a := stelle(SPULEN[0])
	var b := stelle(SPULEN[1])
	if a == null or b == null or a.kaputt or b.kaputt or not is_instance_valid(a.stueck) or not is_instance_valid(b.stueck):
		return
	var oben := Vector3(0, 0.24, 0)
	Schaltwaerter.blitz(zombie.get_parent(), a.stueck.global_transform * oben, b.stueck.global_transform * oben, farbe(), 0.08)


func _lichter_folgen() -> void:
	for f: Dictionary in _folgen:
		var l: Light3D = f.licht
		var s: MeshInstance3D = f.stueck
		if is_instance_valid(l) and is_instance_valid(s):
			l.global_position = s.global_transform * Vector3(0, 0.14, 0)


func zug(delta: float, ziel: Spieler) -> void:
	_zeit += delta
	_bis_bogen -= delta
	_bis_entladung -= delta
	var weg := ziel.global_position - zombie.global_position
	weg.y = 0.0
	match zug_jetzt:
		Zug.NICHTS:
			if zombie.zustand != Zombie.Zustand.JAGEN:
				return
			var d := weg.length()
			if _bis_entladung <= 0.0 and d < ENTLADUNG_NAH:
				_beginnen(Zug.ENTLADUNG)
			elif spulen_heil > 0 and _bis_bogen <= 0.0 and d > BOGEN_WEITE.x and d < BOGEN_WEITE.y and _frei_zu(ziel):
				_beginnen(Zug.BOGEN)
		Zug.BOGEN:
			zombie.festnieten(0.2)
			drehen(weg, delta, 8.0)
			_knistern(delta)
			if not _gemerkt and _zeit >= LADEN - MERKEN:
				_gemerkt = true
				_ziel_punkt = ziel.global_position + Vector3(0, 1.0, 0)
				_leitstrahl_zeigen()
			if _zeit >= LADEN:
				lichtbogen(ziel)
				_ende()
		Zug.ENTLADUNG:
			zombie.festnieten(0.2)
			_knistern(delta)
			if _zeit >= ENTLADUNG_LADEN:
				entladung(ziel)
				_ende()


func _frei_zu(ziel: Spieler) -> bool:
	var raum := zombie.get_world_3d().direct_space_state
	var von := _brust()
	return raum.intersect_ray(PhysicsRayQueryParameters3D.create(von, ziel.global_position + Vector3(0, 1.0, 0), 1)).is_empty()


func _brust() -> Vector3:
	return zombie.global_position + Vector3(0, 1.25 * zombie.groesse, 0) + zombie.global_basis.z * 0.3


func _beginnen(neu: Zug) -> void:
	zug_jetzt = neu
	_zeit = 0.0
	_gemerkt = false
	zombie.festnieten(0.2)
	zombie._spiele("Idle_Attack", 0.8 if neu == Zug.BOGEN else 1.3)
	Effekte.klang_bei(zombie.get_parent(), Klang.datei("forceField_000.ogg"), _brust(), 2.0, 1.4 if neu == Zug.BOGEN else 1.8)
	for l in lichter:
		if is_instance_valid(l):
			var t := l.create_tween()
			t.tween_property(l, "light_energy", 4.5, LADEN if neu == Zug.BOGEN else ENTLADUNG_LADEN)


func _ende() -> void:
	zug_jetzt = Zug.NICHTS
	_zeit = 0.0
	zombie._festgenietet = 0.0
	zombie._gehen()
	for l in lichter:
		if is_instance_valid(l):
			l.light_energy = 1.2
	if is_instance_valid(_leitstrahl):
		_leitstrahl.queue_free()


func _knistern(delta: float) -> void:
	_funken -= delta
	if _funken > 0.0:
		return
	_funken = 0.12
	var welt := zombie.get_parent()
	for f: Dictionary in _folgen:
		var s: MeshInstance3D = f.stueck
		if is_instance_valid(s) and s.visible:
			var ort := s.global_transform * Vector3(0, 0.14, 0)
			Effekte.funken(welt, ort, Vector3.UP, 5)
	Effekte.klang_bei(welt, Klang.resonanz_klang("blitz"), _brust(), -8.0, randf_range(0.8, 1.3))


## Dünner, flackernder Strahl zum gemerkten Punkt: Zeit zum Ausweichen.
func _leitstrahl_zeigen() -> void:
	if is_instance_valid(_leitstrahl):
		_leitstrahl.queue_free()
	_leitstrahl = Schaltwaerter.strahl(zombie.get_parent(), _brust(), _ziel_punkt, Color(farbe(), 0.35), 0.012, 0)
	var t := _leitstrahl.create_tween().set_loops(4)
	t.tween_property(_leitstrahl, "transparency", 0.8, 0.04)
	t.tween_property(_leitstrahl, "transparency", 0.2, 0.04)


## Der Blitz schlägt am gemerkten Punkt ein; der Spieler wird getroffen, wenn er noch dort steht und nichts dazwischen ist.
func lichtbogen(ziel: Spieler) -> void:
	boegen += 1
	var welt := zombie.get_parent()
	var von := _brust()
	var nach := _ziel_punkt
	var wand := zombie.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(von, nach, 1))
	if not wand.is_empty():
		nach = wand.position
	Schaltwaerter.blitz(welt, von, nach, farbe())
	Effekte.lichtblitz(welt, nach, farbe(), 6.0, 6.0, 0.25)
	Effekte.funken(welt, nach, Vector3.UP, 24)
	Effekte.klang_bei(welt, Klang.resonanz_klang("blitz"), nach, 4.0, 0.7)
	Effekte.klang_bei(welt, Klang.resonanz_klang("blitz"), von, 2.0, 0.9)
	Tarnung.laerm(zombie.get_tree(), nach, 18.0)
	var brust := ziel.global_position + Vector3(0, 1.0, 0)
	if wand.is_empty() and brust.distance_to(_ziel_punkt) < BOGEN_TREFFER and not ziel.tot:
		var staerke := 1.0 if spulen_heil >= 2 else 0.6
		ziel.schaden_nehmen(zombie.schaden * BOGEN_ANTEIL * staerke, von)
		ziel.erschuettern(0.45)


## Entladung um ihn herum: blauer Ring, Schaden im Umkreis.
func entladung(ziel: Spieler) -> void:
	entladungen += 1
	_bis_entladung = randf_range(ENTLADUNG_PAUSE.x, ENTLADUNG_PAUSE.y)
	var welt := zombie.get_parent()
	var ort := zombie.global_position
	Bossverhalten.ring(welt, ort, farbe(), ENTLADUNG_WEITE, 0.35)
	Effekte.lichtblitz(welt, ort + Vector3(0, 1.0, 0), farbe(), 8.0, 8.0, 0.3)
	for i in 6:
		var w := TAU * i / 6.0 + randf() * 0.5
		var aussen := ort + Vector3(cos(w), 0.0, sin(w)) * randf_range(2.5, ENTLADUNG_WEITE)
		Schaltwaerter.blitz(welt, _brust(), aussen + Vector3(0, 0.1, 0), farbe())
	Effekte.klang_bei(welt, Klang.resonanz_klang("blitz"), ort + Vector3(0, 1, 0), 6.0, 0.55)
	Tarnung.laerm(zombie.get_tree(), ort, 20.0)
	var staerke := 1.0 if spulen_heil > 0 else 0.6
	if Bossverhalten.umkreis_treffer(ziel, ort, ENTLADUNG_WEITE, zombie.schaden * ENTLADUNG_ANTEIL * staerke):
		ziel.erschuettern(0.4)


func _stelle_zerstoert(s: Schwachstelle) -> void:
	if not s.art in SPULEN:
		return
	spulen_heil -= 1
	var welt := zombie.get_parent()
	Effekte.funken(welt, s.global_position, Vector3.UP, 40)
	Effekte.lichtblitz(welt, s.global_position, farbe(), 7.0, 6.0, 0.3)
	Effekte.klang_bei(welt, Klang.resonanz_klang("blitz"), s.global_position, 6.0, 0.5)
	for f: Dictionary in _folgen.duplicate():
		if f.stueck == s.stueck:
			lichter.erase(f.licht)
			(f.licht as Node).queue_free()
			_folgen.erase(f)
	Montur.abwerfen(s.stueck, welt, Vector3.UP * 2.0)
	if spulen_heil <= 0:
		zug_jetzt = Zug.NICHTS
		if is_instance_valid(_leitstrahl):
			_leitstrahl.queue_free()
		betaeuben(UEBERLAST)


## Gezackter Blitz aus kurzen leuchtenden Stäben, verschwindet nach einem Augenblick.
static func blitz(welt: Node, von: Vector3, nach: Vector3, farbe_blitz: Color, zacken := 0.35) -> void:
	if welt == null or not welt.is_inside_tree():
		return
	var halter := Node3D.new()
	halter.name = "Blitz"
	welt.add_child(halter)
	var stuecke := clampi(int(von.distance_to(nach) / maxf(zacken * 2.3, 0.05)), 3, 18)
	var vorher := von
	var quer := (nach - von).cross(Vector3.UP).normalized()
	if quer.length() < 0.1:
		quer = Vector3.RIGHT
	for i in range(1, stuecke + 1):
		var t := float(i) / stuecke
		var p := von.lerp(nach, t)
		if i < stuecke:
			p += quer * randf_range(-zacken, zacken) + Vector3.UP * randf_range(-zacken, zacken) * 0.85
		halter.add_child(strahl(null, vorher, p, Color(farbe_blitz.lightened(0.4), 1.0), clampf(zacken * 0.09, 0.012, 0.03), 8))
		vorher = p
	var tw := halter.create_tween()
	tw.tween_interval(0.12)
	tw.tween_callback(halter.queue_free)


## Ein leuchtender Stab von a nach b (dicke in Metern), ohne Schatten. welt null: nur bauen (Kind setzt der Aufrufer).
static func strahl(welt: Node, a: Vector3, b: Vector3, farbe_strahl: Color, dicke: float, leuchten: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var kasten := BoxMesh.new()
	kasten.size = Vector3(dicke, dicke, maxf(a.distance_to(b), 0.01))
	m.mesh = kasten
	var schluessel := "%s|%.1f" % [farbe_strahl, leuchten]
	if not _stoffe.has(schluessel):
		var stoff := StandardMaterial3D.new()
		stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		stoff.albedo_color = farbe_strahl
		if farbe_strahl.a < 1.0:
			stoff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if leuchten > 0.0:
			stoff.emission_enabled = true
			stoff.emission = farbe_strahl
			stoff.emission_energy_multiplier = leuchten
		_stoffe[schluessel] = stoff
	m.material_override = _stoffe[schluessel]
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.layers = Zombie.EBENE_ZOMBIE
	var mitte := (a + b) * 0.5
	var lage := Transform3D(Basis.IDENTITY, mitte)
	if a.distance_to(b) > 0.001:
		lage = lage.looking_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.99 else Vector3.RIGHT)
	if welt:
		welt.add_child(m)
		m.global_transform = lage
	else:
		m.transform = lage
	return m
