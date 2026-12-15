class_name Klappscheibe
extends StaticBody3D
## Eine Klappscheibe der Schießbahn (Waffenkammer): Fuß mit Klappwerk, darauf eine Stahlscheibe in Form eines Zombies
## oder eines Kumpels, die hochschlägt und nach einem Treffer (oder wenn ihre Zeit um ist) nach hinten umkippt. Die
## Scheibe liegt auf der Ebene der Schießdinge (4): Waffen melden Treffer über Schiessding.melden → beschossen. Getroffen
## wird nur, solange sie oben steht; Kopf ist alles ab KOPF_AB über der Achse. Die Wertung macht die Schiessbahn.
## Modelle: klappscheibe_fuss, klappscheibe_zombie, klappscheibe_kumpel (blender/bunker/zeche_raeume.py).

signal getroffen(scheibe: Klappscheibe, kopf: bool)

const ACHSE := 0.3            ## Klappachse über dem Boden
const KOPF_AB := 0.99         ## ab dieser Höhe über der Achse zählt ein Treffer als Kopf
const HOCH := 0.14            ## Sekunden zum Hochschlagen …
const UMKIPPEN := 0.26        ## … und zum Umkippen
const LIEGT := -88.0          ## Grad um x, wenn sie unten liegt (nach hinten)

var nummer := 0
var art := ""                 ## "zombie" oder "kumpel", solange sie oben steht
var oben := false
var alter := 0.0              ## Sekunden, seit sie oben steht
var offen := 0.0              ## so lange bleibt sie oben

var _klappe: Node3D
var _zombie: Node3D
var _kumpel: Node3D
var _rumpf: CollisionShape3D
var _kopf: CollisionShape3D
var _tween: Tween


## ort = Fuß auf dem Boden, grad: 0 = Scheibe zeigt nach +z (zum Schützen).
func aufstellen(bau: Bau, ort: Vector3, grad: float, nr: int, ebene := 1) -> Klappscheibe:
	nummer = nr
	name = "Klappscheibe%d" % nr
	position = ort
	rotation.y = deg_to_rad(grad)
	collision_layer = Schiessding.EBENE
	collision_mask = 0
	bau.wurzel.add_child(self)
	add_child(Requisit.teil("klappscheibe_fuss", {}, ebene))
	_klappe = Node3D.new()
	_klappe.position = Vector3(0, ACHSE, 0)
	_klappe.rotation_degrees.x = LIEGT
	add_child(_klappe)
	_zombie = Requisit.teil("klappscheibe_zombie", {}, ebene)
	_kumpel = Requisit.teil("klappscheibe_kumpel", {"leucht-ampelgelb": Stoffe.leucht(Color(1.0, 0.8, 0.4), 1.2)}, ebene)
	_klappe.add_child(_zombie)
	_klappe.add_child(_kumpel)
	_kumpel.visible = false
	_rumpf = _form(Vector3(0.7, 0.94, 0.08), Vector3(0, ACHSE + 0.53, 0))
	_kopf = _form(Vector3(0.32, 0.32, 0.08), Vector3(0, ACHSE + 1.15, 0))
	var b := Basis(Vector3.UP, rotation.y)
	bau.kollision(Transform3D(b, ort + Vector3(0, 0.22, -0.02)), Vector3(0.72, 0.44, 0.5))
	return self


func _form(groesse: Vector3, ort: Vector3) -> CollisionShape3D:
	var f := CollisionShape3D.new()
	var k := BoxShape3D.new()
	k.size = groesse
	f.shape = k
	f.position = ort
	f.disabled = true
	add_child(f)
	return f


## Schlägt hoch: als Zombie oder Kumpel, bleibt dauer Sekunden oben.
func hoch(neu: String, dauer: float) -> void:
	art = neu
	oben = true
	alter = 0.0
	offen = dauer
	_zombie.visible = neu != "kumpel"
	_kumpel.visible = neu == "kumpel"
	var kumpel := neu == "kumpel"
	(_rumpf.shape as BoxShape3D).size = Vector3(0.94, 1.36, 0.08) if kumpel else Vector3(0.7, 0.94, 0.08)
	_rumpf.position = Vector3(0, ACHSE + (0.72 if kumpel else 0.53), 0)
	_rumpf.set_deferred("disabled", false)
	_kopf.set_deferred("disabled", kumpel)
	_drehen(0.0, HOCH, Tween.TRANS_BACK)
	if is_inside_tree():
		Effekte.klang_bei(self, Klang.zeche("klapp"), global_position + Vector3(0, 0.3, 0), -8.0, randf_range(0.92, 1.08))


## Kippt nach hinten um (getroffen oder Zeit um).
func runter(sofort := false) -> void:
	if not oben and not sofort:
		return
	oben = false
	_rumpf.set_deferred("disabled", true)
	_kopf.set_deferred("disabled", true)
	if sofort:
		if _tween:
			_tween.kill()
		_klappe.rotation_degrees.x = LIEGT
		return
	_drehen(LIEGT, UMKIPPEN, Tween.TRANS_QUAD)
	if is_inside_tree():
		Effekte.klang_bei(self, Klang.zeche("fall"), global_position + Vector3(0, 0.4, 0), -7.0, randf_range(0.9, 1.1))


func _drehen(ziel: float, dauer: float, art_: Tween.TransitionType) -> void:
	if _tween:
		_tween.kill()
	if not is_inside_tree() or not can_process():
		_klappe.rotation_degrees.x = ziel
		return
	_tween = create_tween()
	_tween.tween_property(_klappe, "rotation_degrees:x", ziel, dauer).set_trans(art_).set_ease(Tween.EASE_OUT)


## Haken der Waffen (Schiessding.melden).
func beschossen(punkt: Vector3, _richtung: Vector3, _wucht: float) -> void:
	if not oben:
		return
	var hoehe := to_local(punkt).y - ACHSE
	var kopf := art != "kumpel" and hoehe >= KOPF_AB
	Effekte.klang_bei(self, Klang.zeche("ping"), punkt, -4.0 if kopf else -7.0, randf_range(1.15, 1.3) if kopf else randf_range(0.9, 1.05))
	getroffen.emit(self, kopf)
	runter()
