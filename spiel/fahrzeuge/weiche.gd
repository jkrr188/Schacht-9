class_name Weiche
extends Node3D
## Handweiche der Grubenbahn: Stellhebel mit Gewicht am Weichenbock, darüber die Laterne mit dem Signalbild (Scheibe =
## Fahrt auf dem Ring, Pfeil = Abzweig), im Gleis die zwei Zungen. Umstellen mit E am Hebel oder mit einem Schuss auf
## die Laterne (vom Fahrerplatz aus, ohne abzusteigen). Solange die Bahn auf der Weiche steht, bleibt sie verriegelt.
## Der Knoten steht am Fuß des Weichenbocks (das feste Modell stellt die Station auf), +z zeigt zum Gleis hin.

signal gestellt(abzweig: bool)

const HEBEL_Y := 0.35
const SIGNAL_Y := 1.5
const UMWURF := 100.0           ## Grad, um die der Hebel umgelegt wird
const ZUNGE := 2.2              ## Länge der Zungen
const RING := Color(1.0, 0.75, 0.2)
const ABZWEIG := Color(0.35, 1.0, 0.7)

var bunker: Bunker
var netz: Bahnnetz
var gleis := 1
var punkt: Kaufpunkt
var umgestellt := 0

var _hebel: Node3D
var _signal: Node3D
var _linse: StandardMaterial3D
var _zungen: Array[Node3D] = []
var _lauf: Tween


## spitze = Weichenspitze im Raum, weg = Richtung, in die der Abzweig von dort läuft (waagrecht).
func einrichten(b: Bunker, n: Bahnnetz, abzweig_gleis: int, spitze: Vector3, weg: Vector3, ebene: int) -> void:
	bunker = b
	netz = n
	gleis = abzweig_gleis
	_hebel = Node3D.new()
	_hebel.position = Vector3(0, HEBEL_Y, 0)
	add_child(_hebel)
	_hebel.add_child(Requisit.teil("weichenhebel", {}, ebene))
	_signal = Node3D.new()
	_signal.position = Vector3(0, SIGNAL_Y, 0)
	add_child(_signal)
	_linse = Stoffe.leucht(RING, 2.2)
	_signal.add_child(Requisit.teil("weichensignal", {"leucht-signal": _linse}, ebene))
	# Laterne zum Beschießen: Trefferzone ohne „zone“, meldet sich über Schiessding.melden bei beschossen()
	var ziel := StaticBody3D.new()
	ziel.collision_layer = Schiessding.EBENE
	ziel.collision_mask = 0
	ziel.set_meta(&"ziel", self)
	var form := CollisionShape3D.new()
	var kasten := BoxShape3D.new()
	kasten.size = Vector3(0.34, 0.46, 0.34)
	form.shape = kasten
	ziel.add_child(form)
	ziel.position = Vector3(0, SIGNAL_Y + 0.2, 0)
	add_child(ziel)
	# Zungen im Gleis: drehen an der Wurzel (dort, wo die Gleise auseinanderlaufen), die Spitzen wandern
	var stahl := Stoffe.metall(Color(0.5, 0.48, 0.44), 0.3, 0.9, false)
	var vor := Vector3(weg.x, 0, weg.z).normalized()
	var quer := Vector3.UP.cross(vor)
	for seite: float in [-1.0, 1.0]:
		var wurzel := Node3D.new()
		add_child(wurzel)
		wurzel.global_transform = Transform3D(Basis(quer, Vector3.UP, vor), spitze + vor * ZUNGE + quer * seite * 0.41 + Vector3(0, 0.075, 0))
		var mi := MeshInstance3D.new()
		var netz_zunge := BoxMesh.new()
		netz_zunge.size = Vector3(0.035, 0.11, ZUNGE)
		netz_zunge.material = stahl
		mi.mesh = netz_zunge
		mi.position = Vector3(0, 0, -ZUNGE / 2.0)
		mi.layers = ebene
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wurzel.add_child(mi)
		_zungen.append(wurzel)
	punkt = Kaufpunkt.new()
	punkt.einrichten("Weiche stellen", 0, null, 2.6)
	punkt.position = Vector3(0, 1.0, 0)
	punkt.pruefung = _pruefen
	add_child(punkt)
	punkt.benutzt.connect(func(_sp: Spieler) -> void: umstellen())
	_zeigen(false)


func im_abzweig() -> bool:
	return netz.gestellt(gleis)


## Steht die Bahn gerade auf der Weiche? Dann lässt sie sich nicht stellen.
func belegt() -> bool:
	var bahn: Grubenbahn = bunker.bahn
	return bahn != null and is_instance_valid(bahn) and netz.weg_zur_weiche(bahn.gleis, bahn.s, gleis) < bahn.halb() + 0.9


func _pruefen(_sp: Spieler) -> String:
	return "Die Bahn steht auf der Weiche" if belegt() else ""


## Stellt die Weiche um. false, wenn die Bahn darauf steht.
func umstellen() -> bool:
	if belegt():
		return false
	stellen(not im_abzweig())
	return true


func stellen(abzweig: bool) -> void:
	if abzweig == im_abzweig():
		return
	netz.stellen(gleis, abzweig)
	umgestellt += 1
	_zeigen(true)
	if is_inside_tree():
		Effekte.klang_bei(bunker, Klang.bahn("weiche"), global_position + Vector3(0, 0.6, 0), -3.0, randf_range(0.95, 1.05))
		Tarnung.locken(get_tree(), global_position, 8.0)
	gestellt.emit(abzweig)


## Ein Schuss auf die Laterne wirft die Weiche um (Schiessding.melden).
func beschossen(punkt_: Vector3, richtung: Vector3, _wucht: float) -> void:
	Effekte.funken(bunker, punkt_, -richtung, 10)
	if not umstellen():
		Effekte.klang_bei(bunker, Klang.bahn("hebel"), global_position + Vector3(0, SIGNAL_Y, 0), -6.0, 1.5)


func _zeigen(weich: bool) -> void:
	var ab := im_abzweig()
	var hebel := deg_to_rad(UMWURF) if ab else 0.0
	var bild := PI / 2.0 if ab else 0.0
	var zunge := deg_to_rad(1.5 if ab else -1.5)
	_linse.emission = ABZWEIG if ab else RING
	_linse.albedo_color = ABZWEIG if ab else RING
	if _lauf and _lauf.is_valid():
		_lauf.kill()
	if not weich or not is_inside_tree():
		_hebel.rotation.x = hebel
		_signal.rotation.y = bild
		for z in _zungen:
			z.rotation.y = z.rotation.y - z.get_meta(&"stand", 0.0) + zunge
			z.set_meta(&"stand", zunge)
		return
	_lauf = create_tween().set_parallel(true)
	_lauf.tween_property(_hebel, "rotation:x", hebel, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_lauf.tween_property(_signal, "rotation:y", bild, 0.25).set_delay(0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for z in _zungen:
		var alt: float = z.get_meta(&"stand", 0.0)
		_lauf.tween_property(z, "rotation:y", z.rotation.y - alt + zunge, 0.18).set_delay(0.1)
		z.set_meta(&"stand", zunge)
