class_name Pruefstand
extends StaticBody3D
## Der Prüfstand im Rüstwerk: eine Panzerplatte in Form von Rumpf und Kopf, auf die man schießt. Die Anzeige an der Wand
## zeigt den Schaden des letzten Treffers und den Schaden je Sekunde der letzten FENSTER Sekunden (Spielzeit). So sieht
## man sofort, was eine Stufe gebracht hat. Die Platte liegt auf der Ebene der Schießdinge (4): Schüsse treffen sie,
## Spieler und Zombies laufen am festen Fuß vorbei. Modelle: pruefziel, pruefanzeige (blender/bunker/ruestwerk.py).

const FENSTER := 3.0

var letzter := 0.0             ## Schaden des letzten Treffers
var treffer := 0
var _zahl: Label3D
var _rate: Label3D
var _platte: Node3D
var _liste: Array[Vector2] = []   ## (Physikbild, Schaden)


## ort = Standfläche des Ziels, grad: 0 = Blick nach +z; anzeige = Mitte der Anzeige an der Wand, normale der Wand.
func aufstellen(bau: Bau, ort: Vector3, grad: float, anzeige: Vector3, normale: Vector3, ebene := 1) -> void:
	position = ort
	rotation.y = deg_to_rad(grad)
	collision_layer = Schiessding.EBENE
	collision_mask = 0
	var form := CollisionShape3D.new()
	var kasten := BoxShape3D.new()
	kasten.size = Vector3(0.74, 1.1, 0.1)
	form.shape = kasten
	form.position = Vector3(0, 1.5, -0.04)
	add_child(form)
	_platte = Requisit.teil("pruefziel", {}, ebene)
	add_child(_platte)
	var b := Basis(Vector3.UP, rotation.y)
	bau.kollision(Transform3D(b, ort + Vector3(0, 0.45, 0)), Vector3(0.86, 0.9, 1.2))
	var dreh := Einrichtung._dreh(normale)
	Requisit.stellen(bau, "pruefanzeige", anzeige, dreh, {}, false)
	_zahl = _schrift(bau, anzeige + normale * 0.142 + Vector3(0, 0.08, 0), dreh, 150, ebene)
	_zahl.text = "0"
	_rate = _schrift(bau, anzeige + normale * 0.138 + Basis(Vector3.UP, deg_to_rad(dreh)) * Vector3(-0.3, -0.27, 0), dreh, 34, ebene)
	_rate.text = tr("SCHADEN JE TREFFER")
	set_physics_process(false)


func _schrift(bau: Bau, ort: Vector3, dreh: float, groesse: int, ebene: int) -> Label3D:
	var l := Label3D.new()
	l.font = Schilder.schrift("druck")
	l.font_size = groesse
	l.pixel_size = 0.0022 if groesse > 100 else 0.0013
	l.outline_size = 0
	l.modulate = Color(1.0, 0.55, 0.15)
	l.shaded = false
	l.double_sided = false
	l.layers = ebene
	bau.wurzel.add_child(l)
	l.position = ort
	l.rotation.y = deg_to_rad(dreh)
	return l


## Schaden je Sekunde über die letzten FENSTER Sekunden.
func je_sekunde() -> float:
	var ab := Engine.get_physics_frames() - int(FENSTER * Engine.physics_ticks_per_second)
	var summe := 0.0
	for e in _liste:
		if e.x >= ab:
			summe += e.y
	return summe / FENSTER


## Haken der Waffen (Schiessding.melden): wucht = Schaden des Schusses.
func beschossen(punkt: Vector3, _richtung: Vector3, wucht: float) -> void:
	letzter = wucht
	treffer += 1
	_liste.append(Vector2(Engine.get_physics_frames(), wucht))
	if _liste.size() > 240:
		_liste = _liste.slice(120)
	_zahl.text = str(roundi(wucht))
	_zahl.modulate = Color(1.0, 0.9, 0.7)
	create_tween().tween_property(_zahl, "modulate", Color(1.0, 0.55, 0.15), 0.35)
	_platte.rotation.x = -0.1
	create_tween().tween_property(_platte, "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	set_physics_process(true)
	if is_inside_tree():
		Effekte.klang_bei(get_parent(), Klang.ruest("treffer"), punkt, -4.0, randf_range(0.92, 1.08))
		Effekte.funken(get_parent(), punkt, global_basis.z, 6)


func _physics_process(_delta: float) -> void:
	var rate := je_sekunde()
	_rate.text = tr("%d JE SEKUNDE") % roundi(rate)
	if rate <= 0.0:
		_rate.text = tr("SCHADEN JE TREFFER")
		set_physics_process(false)
