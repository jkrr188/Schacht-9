class_name Grubenfunk
extends Node3D
## Grubenfunk in der Schachthalle (Geschichte „Der Chor“, quest/chorwerk.gd): Über diesen Apparat ruft Lejla von der
## Hängebank. Die Geschichte beginnt erst, wenn jemand abhebt; bis dahin blinkt nur die Ruflampe und es knackt ab und
## zu leise in der Leitung. Nichts lockt, nichts drängt. Hängt mit dem Rücken an der Wand (z = 0), Front nach +z,
## Unterkante auf y = 0. Modelle wandtelefon und wandtelefon_hoerer aus blender/bunker/zeche.py.

signal abgehoben(spieler: Spieler)

const HOEHE := 1.25                 ## Unterkante über dem Boden
const HOERER := Vector3(-0.15, 0.13, 0.05)
const RUF := Color(0.35, 0.86, 0.75)          ## Lejlas Farbe (Chorwerk.LEJLA)
const KNACKEN := Vector2(22.0, 34.0)          ## Abstand des Knackens in der Leitung (Sekunden)
const AM_OHR := 9.0                 ## so lange bleibt der Hörer am Ohr

var punkt: Kaufpunkt
var ruft := true                    ## Lejla wartet in der Leitung

var _bunker: Node3D
var _hoerer: Node3D
var _lampe: StandardMaterial3D
var _zeit := 0.0
var _bis_knacken := 6.0


func bauen(b: Node3D, ebene: int) -> Grubenfunk:
	_bunker = b
	add_child(Requisit.teil("wandtelefon", {}, ebene))
	_hoerer = Node3D.new()
	_hoerer.position = HOERER
	add_child(_hoerer)
	_hoerer.add_child(Requisit.teil("wandtelefon_hoerer", {}, ebene))
	# Ruflampe über dem Kasten: pulst, solange Lejla ruft
	_lampe = Stoffe.leucht(RUF, 2.0)
	var birne := MeshInstance3D.new()
	var kugel := SphereMesh.new()
	kugel.radius = 0.028
	kugel.height = 0.056
	kugel.radial_segments = 10
	kugel.rings = 5
	birne.mesh = kugel
	birne.material_override = _lampe
	birne.layers = ebene
	birne.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	birne.position = Vector3(0.0, 0.47, 0.06)
	add_child(birne)
	_schild("GRUBENFUNK", Vector3(0.0, 0.66, 0.012), 0.001, "email", Color(0.1, 0.09, 0.07), ebene)
	punkt = Kaufpunkt.new().einrichten("Lejlas Funkruf annehmen · die Geschichte beginnt (freiwillig)", 0, null, 2.6)
	punkt.position = Vector3(0, 0.15, 0.2)
	punkt.benutzt.connect(func(sp: Spieler) -> void: abgehoben.emit(sp))
	add_child(punkt)
	return self


func _schild(text: String, ort: Vector3, groesse: float, art: String, farbe: Color, ebene: int) -> void:
	var s := Label3D.new()
	s.text = text
	s.font_size = 96
	s.pixel_size = groesse
	s.position = ort
	s.layers = ebene
	s.shaded = true
	s.double_sided = false
	Schilder.gestalten(s, art, farbe)
	add_child(s)


## Jemand hat abgehoben: Hörer ans Ohr, die Lampe leuchtet ruhig, der Apparat hat seine Arbeit getan.
func angenommen() -> void:
	if not ruft:
		return
	ruft = false
	punkt.aktiv = false
	_lampe.emission_energy_multiplier = 0.8
	if not is_inside_tree():
		return
	var t := create_tween()
	t.tween_property(_hoerer, "position", HOERER + Vector3(0.05, 0.25, 0.45), 0.25).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_hoerer, "rotation", Vector3(0.4, 0.0, -0.9), 0.25)
	t.tween_interval(AM_OHR)
	t.tween_property(_hoerer, "position", HOERER, 0.3).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_hoerer, "rotation", Vector3.ZERO, 0.3)
	Effekte.klang_bei(_bunker, Klang.grusel("gabel"), global_position + Vector3(0, 0.13, 0.05), -4.0, 1.25)


func _process(delta: float) -> void:
	if not ruft:
		return
	_zeit += delta
	_lampe.emission_energy_multiplier = 0.4 + 2.6 * pow(0.5 + 0.5 * sin(_zeit * 2.4), 3.0)
	_bis_knacken -= delta
	if _bis_knacken <= 0.0:
		_bis_knacken = randf_range(KNACKEN.x, KNACKEN.y)
		Effekte.klang_bei(_bunker, Kleinklang.radio(), global_position + Vector3(0, 0.3, 0.05), -14.0)
