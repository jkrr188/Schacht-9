class_name Grubenvogt
extends Bossverhalten
## Boss der unteren Etage: der Grubenvogt, ein riesiger Hauer mit Stahlhelm, großem Scheinwerfer und Presslufthammer.
## Sein Lichtkegel ist schon von Weitem zu sehen und macht den Spieler sichtbar (zählt im Lichtmesser).
##   Steinwurf: aus der Ferne reißt er einen Brocken aus dem Boden und wirft ihn im Bogen (Gesteinsbrocken).
##   Bodenriss: aus mittlerer Entfernung rammt er den Hammer in den Boden, ein Riss läuft geradeaus auf den Spieler zu –
##   wer zur Seite geht, bleibt heil.
##   Scheinwerfer: Der Helm ist eine Schwachstelle. Zerschossen fällt er herunter, das Licht geht aus, der Vogt taumelt
##   und sieht danach nur noch halb so gut – ab dann muss er den Spieler wie jeder andere suchen.
##   Helfer: Wühler.

const WURF_WEITE := Vector2(9.0, 28.0)
const WURF_PAUSE := Vector2(6.0, 9.0)
const WURF_AUSHOLEN := 1.0
const WURF_ANTEIL := 0.75
const RISS_WEITE := Vector2(3.5, 14.0)
const RISS_PAUSE := Vector2(7.0, 10.0)
const RISS_AUSHOLEN := 1.1
const RISS_TEMPO := 12.0
const RISS_LAENGE := 17.0
const RISS_BREITE := 1.3
const RISS_TAKT := 0.08
const RISS_ANTEIL := 0.8
const BLIND_SICHT := 0.45
const STEIN := Color(0.3, 0.27, 0.23)

enum Zug { NICHTS, WURF, RISS_AUSHOLEN, RISS }

var zug_jetzt := Zug.NICHTS
var scheinwerfer: SpotLight3D
var geblendet := false              ## Scheinwerfer zerschossen
var risse := 0
var wuerfe := 0

var _zeit := 0.0
var _bis_wurf := 4.0
var _bis_riss := 2.5
var _riss_ort := Vector3.ZERO
var _riss_richtung := Vector3.FORWARD
var _riss_weg := 0.0
var _riss_takt := 0.0
var _riss_getroffen := false
var _helm: MeshInstance3D


func aufbauen() -> void:
	for s in zombie._figur.ausruestung:
		if s.name == "vogthelm":
			_helm = s
	scheinwerfer = Gegnerlicht.kegel(zombie, Color(1.0, 0.9, 0.65), 9.0, 22.0, 22.0)
	scheinwerfer.top_level = true
	lichter.append(scheinwerfer)
	var glut := Gegnerlicht.punkt(zombie, farbe(), 0.8, 3.0, Vector3(0, 1.5 * zombie.groesse, 0.6))
	lichter.append(glut)
	_scheinwerfer_folgen()


func _process(_delta: float) -> void:
	_scheinwerfer_folgen()


## Der Lichtkegel sitzt vorn am Helm und schaut, wohin der Kopf schaut (eigene Lage, weil der Helm skaliert ist).
func _scheinwerfer_folgen() -> void:
	if not is_instance_valid(scheinwerfer) or not is_instance_valid(_helm) or geblendet:
		return
	var lage := _helm.global_transform
	var b := lage.basis.orthonormalized()
	var vorne := lage * Vector3(0, 0.28, 0.42)
	# leicht nach unten geneigt, damit der Kegel den Boden vor ihm ausleuchtet
	var blick := (b.z - b.y * 0.25).normalized()
	scheinwerfer.global_transform = Transform3D(Basis.looking_at(blick, Vector3.UP), vorne)


func zug(delta: float, ziel: Spieler) -> void:
	_zeit += delta
	_bis_wurf -= delta
	_bis_riss -= delta
	var weg := ziel.global_position - zombie.global_position
	weg.y = 0.0
	match zug_jetzt:
		Zug.NICHTS:
			if zombie.zustand != Zombie.Zustand.JAGEN:
				return
			var d := weg.length()
			var auf_hoehe := absf(ziel.global_position.y - zombie.global_position.y) < 1.5
			if _bis_riss <= 0.0 and d > RISS_WEITE.x and d < RISS_WEITE.y and auf_hoehe:
				_beginnen(Zug.RISS_AUSHOLEN)
			elif _bis_wurf <= 0.0 and d > WURF_WEITE.x and d < WURF_WEITE.y \
					and zombie.sieht_frei(zombie.global_position + Vector3(0, 2.6, 0)):
				_beginnen(Zug.WURF)
		Zug.WURF:
			zombie.festnieten(0.2)
			drehen(weg, delta)
			if _zeit >= WURF_AUSHOLEN:
				steinwurf(ziel)
				_ende()
		Zug.RISS_AUSHOLEN:
			zombie.festnieten(0.2)
			drehen(weg, delta)
			if _zeit >= RISS_AUSHOLEN:
				bodenriss(weg)
		Zug.RISS:
			zombie.festnieten(0.2)
			_riss_laufen(delta, ziel)


func _beginnen(neu: Zug) -> void:
	zug_jetzt = neu
	_zeit = 0.0
	zombie.festnieten(0.2)
	if neu == Zug.WURF:
		zombie._spiele("Idle_Attack", 0.9)
		var ort := zombie.global_position + zombie.global_basis.z * 0.8
		Effekte._partikel(zombie.get_parent(), ort, Vector3.UP, Effekte._staub(), 14, 1.5, 1.0, Vector3(0.15, 0.15, 0.15))
		Effekte.klang_bei(zombie.get_parent(), Klang.datei("stoneDrag2.ogg"), ort, 2.0, 0.6)
	else:
		zombie._spiele("Punch", 0.55)
		bruellen(0.0)
		Effekte.klang_bei(zombie.get_parent(), Klang.datei("spaceEngineLow_000.ogg"), zombie.global_position + Vector3(0, 1.5, 0), 2.0, 1.6)


func _ende() -> void:
	zug_jetzt = Zug.NICHTS
	_zeit = 0.0
	_bis_wurf = randf_range(WURF_PAUSE.x, WURF_PAUSE.y)
	_bis_riss = maxf(_bis_riss, randf_range(2.0, 3.5))
	zombie._festgenietet = 0.0
	zombie._gehen()


## Wirft einen Brocken auf den Spieler (mit etwas Vorhalt).
func steinwurf(ziel: Spieler) -> void:
	wuerfe += 1
	var start := zombie.global_position + Vector3(0, 2.6 * zombie.groesse * 0.6, 0) + zombie.global_basis.z * 0.6
	var vorhalt := ziel.velocity * 0.4
	vorhalt.y = 0.0
	Gesteinsbrocken.werfen(zombie.get_parent(), start, ziel.global_position + Vector3(0, 0.8, 0) + vorhalt,
		zombie.schaden * WURF_ANTEIL, ziel)
	Effekte.klang_bei(zombie.get_parent(), Klang.datei("woosh1.ogg"), start, 2.0, 0.6)


## Hammer in den Boden: Der Riss läuft von seinen Füßen geradeaus in Richtung des Spielers.
func bodenriss(weg: Vector3) -> void:
	risse += 1
	zug_jetzt = Zug.RISS
	_zeit = 0.0
	_riss_richtung = weg.normalized() if weg.length() > 0.1 else zombie.global_basis.z
	_riss_ort = zombie.global_position + _riss_richtung * 1.2
	_riss_weg = 0.0
	_riss_takt = 0.0
	_riss_getroffen = false
	var welt := zombie.get_parent()
	Effekte.klang_bei(welt, Klang.schott_ende(), _riss_ort, 6.0, 0.5)
	Tarnung.laerm(zombie.get_tree(), _riss_ort, 25.0)
	Bossverhalten.ring(welt, zombie.global_position, farbe(), 3.0, 0.3)
	if is_instance_valid(zombie.ziel):
		zombie.ziel.erschuettern(0.3)


func _riss_laufen(delta: float, ziel: Spieler) -> void:
	var schritt := RISS_TEMPO * delta
	var neu := _riss_ort + _riss_richtung * schritt
	var raum := zombie.get_world_3d().direct_space_state
	var knie := PhysicsRayQueryParameters3D.create(_riss_ort + Vector3(0, 0.4, 0), neu + Vector3(0, 0.4, 0), 1)
	var wand := not raum.intersect_ray(knie).is_empty()
	_riss_ort = neu
	_riss_weg += schritt
	_riss_takt -= delta
	if _riss_takt <= 0.0:
		_riss_takt = RISS_TAKT
		var welt := zombie.get_parent()
		Effekte.splitter(welt, _riss_ort + Vector3(0, 0.05, 0), Vector3.UP, STEIN, 8, 4.0)
		Effekte._partikel(welt, _riss_ort, Vector3.UP, Effekte._staub(), 5, 1.6, 0.8, Vector3(0.14, 0.14, 0.14))
	if not _riss_getroffen and not ziel.tot:
		var d := Vector2(ziel.global_position.x - _riss_ort.x, ziel.global_position.z - _riss_ort.z).length()
		if d < RISS_BREITE and absf(ziel.global_position.y - _riss_ort.y) < 1.4:
			_riss_getroffen = true
			ziel.schaden_nehmen(zombie.schaden * RISS_ANTEIL, _riss_ort)
			ziel.rueckstoss_geben(Vector2(randf_range(-2.0, 2.0), 3.0))
			ziel.erschuettern(0.6)
	if wand or _riss_weg >= RISS_LAENGE:
		if wand:
			Effekte.klang_bei(zombie.get_parent(), Klang.datei("impactSoft_heavy_000.ogg"), _riss_ort, 2.0, 0.6)
		_bis_riss = randf_range(RISS_PAUSE.x, RISS_PAUSE.y)
		_ende()


func _stelle_zerstoert(s: Schwachstelle) -> void:
	if s.art != "scheinwerfer":
		return
	geblendet = true
	spuert = false
	zombie.sicht_faktor = BLIND_SICHT
	var welt := zombie.get_parent()
	if is_instance_valid(scheinwerfer):
		Effekte.splitter(welt, scheinwerfer.global_position, Vector3.UP, Color(1.0, 0.9, 0.6), 16, 3.0)
		Effekte.klang_bei(welt, Klang.resonanz_klang("splitter"), scheinwerfer.global_position, 2.0, 0.7)
		lichter.erase(scheinwerfer)
		scheinwerfer.queue_free()
	Montur.abwerfen(s.stueck, welt, -zombie.global_basis.z * 2.0)
	zug_jetzt = Zug.NICHTS
	betaeuben(3.0)
