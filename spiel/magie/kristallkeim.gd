class_name Kristallkeim
extends Node3D
## Kristallsaat „Splitterbrut“ (Wirkung.kristall): ein Kristallbüschel wächst aus der Wunde und folgt dem Träger.
## Der Kristall macht ihn langsamer (wie ein Zeitfeld, Zombie.zeitfeld_setzen). Nach w.zeit platzt er: Splitter treffen
## alles im Umkreis und säen mit Chance w.saat neue Kristalle in die Getroffenen (höchstens w.tiefe Generationen).
## Stirbt der Träger vorher, platzt der Kristall sofort (ein Kill erntet die Saat). Stufe II: wo er platzt, wächst ein
## Dornenfeld aus dem Boden (magie/dornenfeld.gd).

const GRUPPE := &"kristallkeime"
const HOECHSTENS := 14       ## mehr Kristalle gleichzeitig gibt es nicht (Bildrate, keine endlose Kette)

var w: Dictionary = {}       ## Werte aus Resonanz.kristallsaat
var grundschaden := 0.0
var farbe := Color.WHITE
var stufe := 1
var tiefe := 0               ## 0 = vom Schuss gesät, 1 = von Splittern, …
var traeger: WeakRef
var _versatz := Vector3.ZERO   ## Wundpunkt im Raum des Trägers
var _zeit := 0.0
var _dauer := 1.2
var _geplatzt := false
var _ort := Vector3.ZERO


## Sät einen Kristall in ziel; false, wenn dort schon einer wächst oder zu viele unterwegs sind.
static func saeen(welt: Node, ziel: Node3D, punkt: Vector3, werte: Dictionary, waffen_schaden: float, f: Color, generation := 0) -> bool:
	if not is_instance_valid(ziel) or ziel.has_meta(Wirkung.KRISTALL_META):
		return false
	if welt.get_tree().get_nodes_in_group(GRUPPE).size() >= HOECHSTENS:
		return false
	var k := Kristallkeim.new()
	k.w = werte
	k.grundschaden = waffen_schaden
	k.farbe = f
	k.stufe = int(werte.get("grad", Resonanz.grad_von_form(int(werte.get("stufe", 1)))))   # Grad 1 bis 10
	k.tiefe = generation
	k.traeger = weakref(ziel)
	k._dauer = float(werte.zeit) * (0.75 if generation > 0 else 1.0)
	ziel.set_meta(Wirkung.KRISTALL_META, true)
	welt.add_child(k)
	k.global_position = punkt
	k._ort = punkt
	k._versatz = ziel.global_transform.affine_inverse() * punkt
	if ziel is Zombie:
		(ziel as Zombie).zeitfeld_setzen(k.get_instance_id(), float(werte.bremse))
		Resonanztreffer.aufleuchten(ziel, f, 1.0, 0.12 + 0.03 * Resonanz.pracht(k.stufe))   # der Wirt schimmert grün, bis es platzt
	return true


func _ready() -> void:
	add_to_group(Wirkung.GRUPPE_DAUER)
	add_to_group(GRUPPE)
	var stoff := Wirkung._leucht(farbe, 0.85)
	var p := Resonanz.pracht(stufe)
	for i in int(3 + 2 * p):   # Grad I fünf Spitzen, X zehn und länger
		var spitze := MeshInstance3D.new()
		var prisma := PrismMesh.new()
		prisma.size = Vector3(0.1, randf_range(0.35, 0.6) * (0.85 + 0.15 * p), 0.1)
		prisma.material = stoff
		spitze.mesh = prisma
		spitze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spitze.rotation = Vector3(randf_range(-1.1, 1.1), randf() * TAU, randf_range(-1.1, 1.1))
		add_child(spitze)
	# leuchtender Kern: man sieht schon von Weitem, dass in diesem Zombie etwas wächst
	var kern := MeshInstance3D.new()
	var kugel := SphereMesh.new()
	kugel.radius = 0.09 + 0.02 * p
	kugel.height = kugel.radius * 2.0
	kugel.radial_segments = 8
	kugel.rings = 4
	kugel.material = Wirkung._leucht(farbe.lightened(0.5), 0.95)
	kern.mesh = kugel
	kern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(kern)
	scale = Vector3.ONE * 0.4


func _process(delta: float) -> void:
	if _geplatzt:
		return
	var z := traeger.get_ref() as Node3D
	if not is_instance_valid(z) or (z.has_method("ist_tot") and z.ist_tot()):
		platzen()   # Träger tot: die Saat geht sofort auf
		return
	_ort = z.global_transform * _versatz
	global_position = _ort
	_zeit += delta
	var t := clampf(_zeit / _dauer, 0.0, 1.0)
	# wächst, und kurz vor dem Platzen pocht er immer schneller
	var puls := 1.0 + 0.12 * t * t * sin(_zeit * (8.0 + 30.0 * t))
	scale = Vector3.ONE * lerpf(0.4, 1.0, t * t) * puls
	if _zeit >= _dauer:
		platzen()


func platzen() -> void:
	if _geplatzt:
		return
	_geplatzt = true
	var welt := get_parent()
	var mitte := _ort
	var p := Resonanz.pracht(stufe)
	Wirkung._funken(welt, mitte, farbe, int(16 + 8 * p))
	Schussspur.ring(welt, mitte, Vector3.UP, 0.2, farbe.lightened(0.3), 0.5 + 0.15 * p, float(w.radius) * (0.5 + 0.15 * p) / 0.2, 0.25, 0.9)
	Effekte.klang_bei(welt, Klang.resonanz_klang("splitter"), mitte, -1.0)
	var alt := traeger.get_ref() as Node3D
	var weiter := tiefe < int(w.tiefe) and float(w.saat) > 0.0
	_loesen()
	for z in Wirkung.ziele(get_tree()):
		var n := z as Node3D
		var d := n.global_position.distance_to(mitte)
		if d > float(w.radius):
			continue
		var richtung := (n.global_position - mitte).normalized()
		var tot := Wirkung._schaden(n, grundschaden * float(w.schaden) * (1.0 if d < 1.5 else 0.6), n.global_position + Vector3(0, 1.0, 0),
			richtung, welt, farbe, "kristallsaat", stufe)
		if not tot and weiter and n != alt and Wirkung._glueck(float(w.saat)):
			var wunde := n.global_position + Vector3(randf_range(-0.15, 0.15), randf_range(0.8, 1.4), randf_range(-0.15, 0.15))
			if saeen(welt, n, wunde, w, grundschaden, farbe, tiefe + 1):
				_splitterflug(welt, mitte, wunde)
	if float(w.get("dornen_radius", 0.0)) > 0.0:
		Dornenfeld.wachsen(welt, mitte, w, grundschaden, farbe)
	queue_free()


## Ein Splitter fliegt sichtbar zum nächsten Wirt.
func _splitterflug(welt: Node, von: Vector3, nach: Vector3) -> void:
	var stoff := Wirkung._leucht(farbe.lightened(0.3), 0.9)
	var spur := Wirkung._faden(von, nach, 0.012, stoff)
	welt.add_child(spur)
	var t := spur.create_tween()
	t.tween_property(stoff, "albedo_color:a", 0.0, 0.25)
	t.tween_callback(spur.queue_free)


## Gibt den Träger frei: wieder volles Tempo, und ein neuer Kristall darf in ihm wachsen.
func _loesen() -> void:
	if traeger == null:
		return
	var z := traeger.get_ref() as Node3D
	if not is_instance_valid(z):
		return
	if z is Zombie:
		(z as Zombie).zeitfeld_setzen(get_instance_id(), 1.0)
		if not (z as Zombie).ist_tot() and z.is_inside_tree():
			Resonanztreffer.aufleuchten(z, farbe, 0.6)   # Schimmer ab
	if z.has_meta(Wirkung.KRISTALL_META):
		z.remove_meta(Wirkung.KRISTALL_META)


func _exit_tree() -> void:
	_loesen()
