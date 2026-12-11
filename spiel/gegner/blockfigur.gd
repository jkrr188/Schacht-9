class_name Blockfigur
extends Node3D
## Ein Blockmann in der Szene: Skelett und Animationen des Vorlagenmodells, darüber die Kästen als zwei gehäutete Netze
## (Körper und Kopf). Gebaut von ZombieKoerper.laden. Trefferzonen sind genau die Kästen; bei einem tödlichen Kopfschuss
## fliegt der Kopf als eigener Klotz davon.
## Zerlegen: Arme und Beine lassen sich abtrennen (glied_ab) – der Kasten verschwindet aus dem gehäuteten Netz (seine
## Bindung in einer eigenen Kopie der Haut schrumpft auf einen Punkt) und fliegt als loser Brocken mit Physik davon.
## zerlegen() löst die ganze Figur in ihre Kästen auf. Alle Brocken (auch Köpfe) teilen sich eine Obergrenze.

const MAX_BROCKEN := 56         ## so viele lose Kästen (Köpfe, Glieder, Rumpfteile) liegen höchstens gleichzeitig herum
const BROCKEN_LIEGT := 7.0
const WEG := Transform3D(Basis(Vector3(0.0001, 0, 0), Vector3(0, 0.0001, 0), Vector3(0, 0, 0.0001)), Vector3.ZERO)

static var _brocken: Array[Node] = []

var sorte := ""
var skelett: Skeleton3D
var anim: AnimationPlayer
var koerper: MeshInstance3D
var kopf: MeshInstance3D
var ab := {}                    ## Nummern der abgetrennten Kästen (Index in den Teilen des Baus)
var ausruestung: Array[MeshInstance3D] = []   ## Stücke aus Blender an den Knochen (Montur), Meta „anker“
var schwachstellen := {}        ## Name → Schwachstelle (Ausrüstung, die selbst getroffen werden kann)
var _bau: Dictionary
var _zonen: Array[Area3D] = []


func einrichten(name_sorte: String, bau: Dictionary, s: Skeleton3D, a: AnimationPlayer) -> void:
	sorte = name_sorte
	_bau = bau
	skelett = s
	anim = a
	scale = Vector3.ONE * float(bau.skala)
	koerper = _gehaeutet(bau.koerper, "Koerper")
	kopf = _gehaeutet(bau.kopf, "Kopf")


## Trefferzonen (Area3D auf Ebene 4) mit den Metadaten „zone“ (kopf/koerper/glied), „besitzer“, „teil“ (Art), „seite“ (L/R)
## und „nummer“ (Index des Kastens), eine pro Kasten.
func zonen(besitzer: Object) -> Array[Area3D]:
	var liste: Array[Area3D] = []
	var halter := {}
	var teile: Array[Dictionary] = _bau.teile
	for nummer in teile.size():
		var t: Dictionary = teile[nummer]
		if t.zone == &"":
			continue
		var knochen: String = t.knochen
		if not halter.has(knochen):
			var h := BoneAttachment3D.new()
			h.name = "Zone_" + knochen
			h.bone_name = knochen
			skelett.add_child(h)
			halter[knochen] = h
		var flaeche := Area3D.new()
		flaeche.collision_layer = 4
		flaeche.collision_mask = 0
		flaeche.monitoring = false
		flaeche.set_meta("zone", t.zone)
		flaeche.set_meta("besitzer", besitzer)
		flaeche.set_meta("teil", t.art)
		flaeche.set_meta("seite", t.seite_lr)
		flaeche.set_meta("nummer", nummer)
		var huelle := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = t.groesse
		huelle.shape = box
		huelle.transform = t.lage
		flaeche.add_child(huelle)
		(halter[knochen] as Node).add_child(flaeche)
		liste.append(flaeche)
	_zonen = liste
	return liste


func hat_kopf() -> bool:
	return kopf.visible


## Lässt den Kopf als Klotz in Schussrichtung davonfliegen (in „welt“, damit er liegen bleibt, wenn der Zombie verschwindet).
func kopf_ab(welt: Node, richtung: Vector3, wucht := 1.0) -> RigidBody3D:
	if not kopf.visible or welt == null:
		return null
	kopf.visible = false
	var knochen := skelett.find_bone(_bau.kopf_knochen)
	var lage: Transform3D = skelett.global_transform * skelett.get_bone_global_pose(knochen) * (_bau.kopf_lage as Transform3D)
	var flach := Vector3(richtung.x, 0.0, richtung.z)
	if flach.length() < 0.01:
		flach = Vector3.FORWARD
	var tempo := (flach.normalized() * randf_range(2.0, 3.2) + Vector3.UP * randf_range(2.6, 3.6)) * wucht
	var klotz := _klotz(welt, _bau.kopf_frei, _bau.kopf_groesse, Vector3.ONE, lage, tempo, true)
	klotz.name = "Kopf"
	klotz.mass = 4.0
	for stueck in stuecke_an("kopf"):
		# Helm, Maske und Hut fliegen mit dem Kopf davon (als Abbild; das Stück selbst bleibt verborgen am Knochen)
		var bild := MeshInstance3D.new()
		bild.mesh = stueck.mesh
		bild.layers = stueck.layers
		bild.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		klotz.add_child(bild)
		bild.global_transform = stueck.global_transform
		stueck.visible = false
		for k in stueck.get_children():
			if k is Schwachstelle:
				(k as Schwachstelle).abschalten()
	return klotz


## Die Zone eines Arms oder Beins, die dem Treffpunkt am nächsten liegt (null: alle schon ab).
func glied_bei(punkt: Vector3) -> Area3D:
	var beste: Area3D = null
	var nah := INF
	for z in _zonen:
		if z.get_meta("zone") != &"glied" or ab.has(z.get_meta("nummer")):
			continue
		var huelle := z.get_child(0) as CollisionShape3D
		var lage := huelle.global_transform
		var lokal := lage.affine_inverse() * punkt
		var halb := (huelle.shape as BoxShape3D).size * 0.5
		var aussen := (lokal.abs() - halb).max(Vector3.ZERO) * lage.basis.get_scale()
		if aussen.length() < nah:
			nah = aussen.length()
			beste = z
	return beste


## Trennt den Kasten mit dieser Nummer ab und alles, was daran hängt (ZombieKoerper.GLIED_KETTE): Die Kästen fliegen als
## Brocken in Schussrichtung davon, aus dem Stumpf spritzt kantiges Blut. Gibt die Arten der abgetrennten Kästen zurück.
func glied_ab(welt: Node, nummer: int, richtung: Vector3, wucht := 1.0) -> Array[String]:
	var entfernt: Array[String] = []
	var teile: Array[Dictionary] = _bau.teile
	if nummer < 0 or nummer >= teile.size() or ab.has(nummer):
		return entfernt
	var teil: Dictionary = teile[nummer]
	var kette: Array = ZombieKoerper.GLIED_KETTE.get(teil.art, [])
	var flach := Vector3(richtung.x, 0.0, richtung.z)
	flach = flach.normalized() if flach.length() > 0.01 else Vector3.FORWARD
	var gelenk := ""
	for i in teile.size():
		var t: Dictionary = teile[i]
		if t.seite_lr != teil.seite_lr or not t.art in kette or ab.has(i):
			continue
		if gelenk == "":
			gelenk = t.knochen   # die Kästen stehen von der Wurzel zur Spitze in der Liste: der erste ist der oberste
		if welt != null and visible:
			var tempo := (flach * randf_range(1.6, 3.0) + Vector3.UP * randf_range(1.8, 3.0)
				+ Vector3(randf_range(-0.8, 0.8), 0.0, randf_range(-0.8, 0.8))) * wucht
			_brocken_aus(welt, i, tempo, true)
		ab[i] = true
		_knochen_weg(t.knochen)
		entfernt.append(t.art)
	for z in _zonen:
		if ab.has(z.get_meta("nummer")):
			z.set_deferred("monitorable", false)
			z.set_deferred("collision_layer", 0)
	if "arm_u" in entfernt:
		for stueck in stuecke_an("hand_" + String(teil.seite_lr).to_lower()):
			Montur.abwerfen(stueck, welt, flach * 1.5)
	if gelenk != "" and visible and is_inside_tree():
		var halter := BoneAttachment3D.new()
		halter.name = "Stumpf_" + gelenk
		halter.bone_name = gelenk
		skelett.add_child(halter)
		Effekte.blutstrahl(halter)
		var ort := skelett.global_transform * skelett.get_bone_global_pose(skelett.find_bone(gelenk)).origin
		Effekte.pixelblut(welt, ort, flach, 14, 3.0)
	return entfernt


## Löst die Figur in ihre Kästen auf: Jeder noch vorhandene Kasten wird ein Brocken, die Figur selbst verschwindet.
## wucht 1: von einer Schrotladung zerrissen (fliegt in Schussrichtung auseinander); klein: fällt nur auseinander.
## Gibt die Zahl der Brocken zurück.
func zerlegen(welt: Node, richtung: Vector3, wucht := 1.0) -> int:
	if welt == null or not visible or not is_inside_tree():
		return 0
	var flach := Vector3(richtung.x, 0.0, richtung.z)
	flach = flach.normalized() if flach.length() > 0.01 else Vector3.FORWARD
	var teile: Array[Dictionary] = _bau.teile
	var mitte := global_position + Vector3.UP * 0.6 * scale.y
	var menge := 0
	if kopf.visible and kopf_ab(welt, richtung, clampf(wucht, 0.3, 1.0)) != null:
		menge += 1
	alles_abwerfen(welt, flach * 2.0 * wucht)
	for i in teile.size():
		var t: Dictionary = teile[i]
		if t.zone == &"" or t.art in ZombieKoerper.KOPF_TEILE or ab.has(i):
			continue
		var lage := _lage(i)
		var aussen := lage.origin - mitte
		aussen = aussen.normalized() if aussen.length() > 0.01 else Vector3.UP
		var tempo := (flach * randf_range(1.5, 4.5) + aussen * randf_range(1.0, 3.0) + Vector3.UP * randf_range(0.8, 3.2)) * wucht
		# viele Teile auf einmal: ohne Schatten, sonst zeichnet jede Schattenlampe in Reichweite neu
		_klotz(welt, ZombieKoerper.teil_netz(_bau, i), _kasten(i, lage), lage.basis.get_scale(), lage, tempo, false)
		menge += 1
	visible = false
	return menge


## Stücke der Ausrüstung an einem Platz (Montur: kopf, ruecken, brust, hand_r, hand_l), die noch dran sind.
func stuecke_an(anker: String) -> Array[MeshInstance3D]:
	var liste: Array[MeshInstance3D] = []
	for stueck in ausruestung:
		if is_instance_valid(stueck) and stueck.visible and stueck.get_meta("anker", "") == anker \
				and stueck.get_parent() is BoneAttachment3D:
			liste.append(stueck)
	return liste


## Alles, was noch an der Figur hängt, fällt herunter (Tod, Zerlegen).
func alles_abwerfen(welt: Node, tempo := Vector3.ZERO) -> void:
	for stueck in ausruestung:
		if is_instance_valid(stueck) and stueck.get_parent() is BoneAttachment3D:
			Montur.abwerfen(stueck, welt, tempo)


static func brocken() -> int:
	_brocken = Effekte.lebende(_brocken)
	return _brocken.size()


func kopf_wieder() -> void:
	kopf.visible = true
	for stueck in ausruestung:
		if is_instance_valid(stueck) and stueck.get_meta("anker", "") == "kopf" and not stueck.has_meta("abgeworfen"):
			stueck.visible = true


func _gehaeutet(netz: ArrayMesh, name_netz: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.name = name_netz
	m.mesh = netz
	m.skin = _bau.haut
	skelett.add_child(m)
	m.skeleton = NodePath("..")
	return m


## Wo der Kasten gerade in der Welt steht (mit der Größe der Figur in der Basis).
func _lage(nummer: int) -> Transform3D:
	var t: Dictionary = (_bau.teile as Array[Dictionary])[nummer]
	return skelett.global_transform * skelett.get_bone_global_pose(skelett.find_bone(t.knochen)) * (t.lage as Transform3D)


func _kasten(nummer: int, lage: Transform3D) -> Vector3:
	var t: Dictionary = (_bau.teile as Array[Dictionary])[nummer]
	return (t.groesse as Vector3) * lage.basis.get_scale()


func _brocken_aus(welt: Node, nummer: int, tempo: Vector3, schatten: bool) -> RigidBody3D:
	var lage := _lage(nummer)
	return _klotz(welt, ZombieKoerper.teil_netz(_bau, nummer), _kasten(nummer, lage), lage.basis.get_scale(), lage, tempo, schatten)


## Der Kasten am Knochen verschwindet aus dem gehäuteten Netz: Seine Bindung schrumpft auf einen Punkt. Die Haut ist
## sonst für alle Zombies der Sorte dieselbe, darum bekommt diese Figur beim ersten Mal eine eigene Kopie.
func _knochen_weg(knochen: String) -> void:
	if koerper.skin == _bau.haut:
		koerper.skin = (_bau.haut as Skin).duplicate()
	var haut := koerper.skin
	for b in haut.get_bind_count():
		if haut.get_bind_name(b) == StringName(knochen):
			haut.set_bind_pose(b, WEG)


## Loser Kasten mit Physik in „welt“: bleibt BROCKEN_LIEGT Sekunden liegen und schrumpft dann weg. Werden es mehr als
## MAX_BROCKEN, schrumpfen die ältesten sofort.
func _klotz(welt: Node, netz_form: Mesh, kasten: Vector3, mass: Vector3, lage: Transform3D, tempo: Vector3,
		schatten: bool) -> RigidBody3D:
	var klotz := RigidBody3D.new()
	klotz.name = "Brocken"
	klotz.collision_layer = 0
	klotz.collision_mask = 1
	klotz.mass = clampf(kasten.x * kasten.y * kasten.z * 400.0, 0.4, 6.0)
	klotz.angular_damp = 0.6
	klotz.continuous_cd = true
	var form := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = kasten
	form.shape = box
	klotz.add_child(form)
	var netz := MeshInstance3D.new()
	netz.mesh = netz_form
	netz.scale = mass
	netz.layers = kopf.layers
	if not schatten:
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	klotz.add_child(netz)
	welt.add_child(klotz)
	klotz.global_transform = Transform3D(lage.basis.orthonormalized(), lage.origin)
	klotz.reset_physics_interpolation()
	klotz.linear_velocity = tempo
	klotz.angular_velocity = Vector3(randf_range(-9, 9), randf_range(-6, 6), randf_range(-9, 9)) * clampf(tempo.length() / 3.0, 0.25, 1.0)
	var t := klotz.create_tween()
	t.tween_interval(BROCKEN_LIEGT + randf_range(0.0, 1.0))
	t.tween_property(netz, "scale", mass * 0.05, 0.5)
	t.tween_callback(klotz.queue_free)
	brocken()   # tote Einträge raus
	_brocken.append(klotz)
	while _brocken.size() > MAX_BROCKEN:
		var alt: Node = _brocken.pop_front()
		if is_instance_valid(alt):
			var bild := alt.get_child(1) as Node3D
			var weg := alt.create_tween()
			weg.tween_property(bild, "scale", bild.scale * 0.05, 0.2)
			weg.tween_callback(alt.queue_free)
	return klotz
