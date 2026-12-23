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
var _drusen: Array[ShaderMaterial] = []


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
	var raus := punkt - ziel.global_position
	raus.y = 0.0
	if raus.length_squared() > 0.0001:
		k.look_at(punkt - raus)   # +z zeigt aus dem Körper heraus
	if ziel is Zombie:
		(ziel as Zombie).zeitfeld_setzen(k.get_instance_id(), float(werte.bremse))
		Resonanztreffer.aufleuchten(ziel, f, 1.0, 0.12 + 0.03 * Resonanz.pracht(k.stufe))   # der Wirt schimmert grün, bis es platzt
	return true


func _ready() -> void:
	add_to_group(Wirkung.GRUPPE_DAUER)
	add_to_group(GRUPPE)
	# Druse, die sich aus der Wunde bohrt: eine Spitze voran, darum ein Kranz kleinerer; Grad I sechs Spitzen, X dreizehn und länger
	var p := Resonanz.pracht(stufe)
	var lagen: Array[Transform3D] = []
	var verzug := PackedFloat32Array()
	for i in int(3 + 3 * p):
		var w := randf() * TAU
		var neig := randf_range(0.35, 1.25)
		var raus := Vector3(cos(w) * sin(neig), sin(w) * sin(neig), cos(neig))
		var laenge := lerpf(0.16, 0.56, pow(randf(), 1.4)) * (0.85 + 0.13 * p)   # viele kurze, wenige lange
		lagen.append(Kristallwuchs.lage(Vector3(0, 0, 0.03) + raus * 0.03, raus, laenge, randf_range(0.45, 0.8)))
		verzug.append(randf_range(0.15, 1.0))
	_drusen.append(Kristallwuchs.strauss(self, "kristall_%d" % randi_range(1, 3), lagen, verzug, farbe, {"dichte": 4.0}).material_override)
	var kern: Array[Transform3D] = [Kristallwuchs.lage(Vector3(0, 0, -0.03), Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.4), 1), 0.42 * (0.9 + 0.12 * p))]
	_drusen.append(Kristallwuchs.strauss(self, "druse_%d" % randi_range(1, 2), kern, PackedFloat32Array([0.0]), farbe, {"dichte": 4.0}).material_override)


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
	# bohrt sich heraus und wächst weiter; kurz vor dem Platzen flackert das Licht darin immer schneller
	var takt := 0.5 + 0.5 * sin(_zeit * (7.0 + 26.0 * t))
	scale = Vector3.ONE * lerpf(0.75, 1.15, t) * (1.0 + 0.05 * t * t * takt)
	for s in _drusen:
		s.set_shader_parameter("wuchs", minf(_zeit / 0.3, 1.0) * lerpf(0.75, 1.0, t))
		s.set_shader_parameter("stoss", t * t * takt * 0.55)
	if _zeit >= _dauer:
		platzen()


func platzen() -> void:
	if _geplatzt:
		return
	_geplatzt = true
	var welt := get_parent()
	var mitte := _ort
	var p := Resonanz.pracht(stufe)
	_bersten(welt, mitte, p)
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


## Die Druse schießt in einem Zehntel einer Sekunde aus dem Leib heraus, dann zerspringt sie (Bild; der Schaden ist schon geschehen).
func _bersten(welt: Node, mitte: Vector3, p: float) -> void:
	var z := traeger.get_ref() as Node3D if traeger else null
	var boden := z.global_position.y if is_instance_valid(z) else mitte.y - 1.1
	var halter := Node3D.new()
	welt.add_child(halter)
	halter.global_position = mitte
	var lagen: Array[Transform3D] = []
	var verzug := PackedFloat32Array()
	for i in int(5 + 3 * p):
		var raus := Vector3(randfn(0, 1), randfn(0.25, 0.8), randfn(0, 1)).normalized()
		var laenge := randf_range(0.30, 0.62) * (0.8 + 0.16 * p)
		lagen.append(Kristallwuchs.lage(-raus * laenge * 0.1, raus, laenge, randf_range(0.45, 0.8)))
		verzug.append(randf() * 0.6)
	var strauss := Kristallwuchs.strauss(halter, "kristall_%d" % randi_range(1, 3), lagen, verzug, farbe, {"ueber": 0.3, "glut": 1.3})
	var stoff := strauss.material_override as ShaderMaterial
	var t := halter.create_tween()
	t.tween_property(stoff, "shader_parameter/wuchs", 1.0, 0.10).from(0.1)
	t.parallel().tween_property(stoff, "shader_parameter/stoss", 0.9, 0.10).from(0.0).set_ease(Tween.EASE_IN)
	t.tween_callback(Kristallwuchs.platzen.bind(welt, Kristallwuchs.wolke(mitte, 0.28 + 0.05 * p, int(12 + 7 * p)), mitte, boden, farbe, p, float(w.radius)))
	t.tween_callback(halter.queue_free)
	Effektwerk.welle(welt, mitte, Vector3.UP, Vector2(0.15, float(w.radius) * (0.35 + 0.10 * p)), {"farbe": farbe, "dauer": 0.3, "dicke": 0.08, "kraft": 0.16,
		"schweif": 0.8})


## Ein Splitter fliegt sichtbar zum nächsten Wirt.
func _splitterflug(welt: Node, von: Vector3, nach: Vector3) -> void:
	Effektwerk.strahl(welt, [von, nach], {"farbe": farbe, "breite": 0.03, "kraft": 3.0, "hof": 0.3, "flug": 0.09, "stueck": 0.3, "dauer": 0.08})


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
