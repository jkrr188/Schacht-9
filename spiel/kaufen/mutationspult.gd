class_name Mutationspult
extends Node3D
## Das Mutationspult im Rüstwerk: drei Hebel, über jedem eine Glasröhre mit einer Kristallprobe. Trägt die Waffe in der
## Hand eine Stufe mit offener Mutation (III, VI oder IX, Waffenleiter.MUTATION_AUF), stehen an den drei Hebeln die drei
## Mutationen dieses Platzes; einen zieht man, die anderen beiden sind für diese Waffe weg. Die Mutation kostet nichts
## (sie gehört zur Stufe). Sind mehrere Plätze offen, kommt zuerst der niedrigste.
## Modell aus blender/bunker/ruestwerk.py (mutationspult, mutationshebel; dieselben Maße).

signal gezogen(mutation: String)

const HEBEL_X := 0.68
const HEBEL := Vector3(0, 0.98, 0.2)        ## Drehpunkt des mittleren Hebels (lokal)
const ZUG := 1.15                           ## Winkel des gezogenen Hebels (rad, zum Spieler)
const RUHE := -0.25
## Farbe der Probe je Mutation
const FARBEN := {"ueberschlag": Color(0.45, 0.7, 1.0), "splitterkopf": Color(1.0, 0.9, 0.75), "bohrer": Color(1.0, 0.55, 0.2),
	"blutzoll": Color(1.0, 0.15, 0.12), "kristallernte": Color(0.35, 1.0, 0.85), "rausch": Color(1.0, 0.35, 0.8),
	"chorschrei": Color(0.75, 0.55, 1.0), "zwilling": Color(0.8, 0.95, 1.0), "kernschmelze": Color(1.0, 0.7, 0.15)}
const LEER := Color(0.35, 0.3, 0.45)

var hebel: Array[Hebel] = []
var spieler_holen: Callable       ## gibt den Spieler zurück, dessen Waffe das Pult zeigt
var platz := -1                   ## Platz, den das Pult gerade anbietet (-1 = keiner)
var _griffe: Array[Node3D] = []
var _proben: Array[StandardMaterial3D] = []
var _schilder: Array[Label3D] = []
var _licht: OmniLight3D
var _takt := 0.0
var _stand := ""


## Ein Hebel des Pults: zeigt Name und Wirkung der Mutation, die er gerade trägt.
class Hebel extends Kaufpunkt:
	var pult: Mutationspult
	var nummer := 0

	func vorbereiten(sp: Spieler) -> void:
		var w := sp.waffe if sp else null
		var p := Mutationspult.offener_platz(w)
		text = tr("Mutationspult")
		if p >= 0:
			var id: String = Waffenleiter.wahl(p)[nummer]
			text = "%s · %s" % [Waffenleiter.mutation_name(id), Waffenleiter.mutation_info(id)]


## Der erste Platz, dessen Stufe die Waffe erreicht hat und der noch leer ist (-1 = keiner).
static func offener_platz(w: Waffe) -> int:
	if w == null or w.resonanz == "" or Waffe.SIEGEL.has(w.relikt):
		return -1
	for p in Waffenleiter.MUTATION_AUF.size():
		if w.stufe >= int(Waffenleiter.MUTATION_AUF[p]) and w.mutationen[p] == "":
			return p
	return -1


## ort = Mitte der Standfläche, grad: 0 = Front nach +z.
func aufstellen(bau: Bau, ort: Vector3, grad: float, ebene := 1, maske := 0xFFFFF) -> void:
	position = ort
	rotation.y = deg_to_rad(grad)
	var farben := {}
	for i in 3:
		var m := Ruestwerk._leucht(LEER, 0.4)
		_proben.append(m)
		farben["leucht-m%d" % (i + 1)] = m
	Requisit.stellen(bau, "mutationspult", ort, grad, farben, true, Vector3.ONE, AABB(Vector3(-1.15, 0, -0.4), Vector3(2.3, 1.9, 0.8)))
	for i in 3:
		var x := (i - 1) * HEBEL_X
		var griff := Node3D.new()
		griff.position = HEBEL + Vector3(x, 0, 0)
		griff.rotation.x = RUHE
		add_child(griff)
		griff.add_child(Requisit.teil("mutationshebel", {}, ebene))
		_griffe.append(griff)
		var schild := Label3D.new()
		schild.font = Schilder.schrift("druck")
		schild.font_size = 36
		schild.pixel_size = 0.0011
		schild.outline_size = 0
		schild.width = 400.0
		schild.position = Vector3(x, 0.874, 0.334)
		schild.rotation.x = deg_to_rad(-70.0)
		schild.double_sided = false
		schild.shaded = false
		schild.layers = ebene
		add_child(schild)
		_schilder.append(schild)
		var h := Hebel.new()
		h.pult = self
		h.nummer = i
		h.einrichten("Mutationspult", 0, null, 2.2)
		h.pruefung = _pruefen
		h.benutzt.connect(_gezogen.bind(i))
		h.position = HEBEL + Vector3(x, 0.3, 0.1)
		add_child(h)
		hebel.append(h)
	_licht = OmniLight3D.new()
	_licht.position = Vector3(0, 1.7, 0.5)
	_licht.light_color = LEER
	_licht.light_energy = 0.5
	_licht.omni_range = 4.0
	_licht.light_cull_mask = maske
	_licht.shadow_enabled = false
	Bau.ausblenden(_licht, 26.0)
	add_child(_licht)
	_zeigen(null)


func _pruefen(sp: Spieler) -> String:
	var w := sp.waffe if sp else null
	if w == null:
		return "Keine Waffe in der Hand"
	if w.in_kammer:
		return "Liegt schon im Rüstwerk"
	if offener_platz(w) < 0:
		return "Keine Mutation offen (Stufe III, VI, IX)"
	return ""


func _gezogen(sp: Spieler, nummer: int) -> void:
	var w := sp.waffe
	var p := offener_platz(w)
	if p < 0:
		return
	var id: String = Waffenleiter.wahl(p)[nummer]
	w.mutationen[p] = id
	w.stufe_setzen(w.resonanz, w.stufe)
	var t := create_tween()
	t.tween_property(_griffe[nummer], "rotation:x", ZUG, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.9)
	t.tween_property(_griffe[nummer], "rotation:x", RUHE, 0.5).set_trans(Tween.TRANS_SINE)
	var probe := _proben[nummer]
	probe.emission_energy_multiplier = 9.0
	create_tween().tween_property(probe, "emission_energy_multiplier", 0.4, 1.2)
	if is_inside_tree():
		var ort := global_transform * (HEBEL + Vector3((nummer - 1) * HEBEL_X, 0.4, 0))
		Effekte.klang_bei(get_parent(), Klang.ruest("hebel"), ort, 0.0)
		Wirkung._funken(get_parent(), ort + Vector3(0, 0.5, 0), FARBEN.get(id, LEER), 14)
	_stand = ""
	gezogen.emit(id)


## Röhren und Schilder nach der Waffe des Spielers.
func _zeigen(w: Waffe) -> void:
	platz = offener_platz(w)
	var wahl: Array[String] = []
	if platz >= 0:
		wahl = Waffenleiter.wahl(platz)
	for i in 3:
		var id := wahl[i] if i < wahl.size() else ""
		var f: Color = FARBEN.get(id, LEER)
		_proben[i].emission = f
		_proben[i].emission_energy_multiplier = 2.6 if id != "" else 0.4
		_schilder[i].text = Waffenleiter.mutation_name(id).to_upper() if id != "" else "—"
		_schilder[i].modulate = f.lerp(Color.WHITE, 0.4) if id != "" else Color(0.4, 0.38, 0.45)
	_licht.light_color = FARBEN.get(wahl[1], LEER) if wahl.size() > 1 else LEER
	_licht.light_energy = 1.4 if platz >= 0 else 0.5


func _process(delta: float) -> void:
	_takt -= delta
	if _takt > 0.0:
		return
	_takt = 0.3
	var sp: Spieler = null
	if spieler_holen.is_valid():
		sp = spieler_holen.call() as Spieler
	elif get_tree().current_scene is Bunker:
		sp = (get_tree().current_scene as Bunker).spieler
	var w := sp.waffe if sp and sp.global_position.distance_to(global_position) < 9.0 else null
	var stand := "%d|%d|%s" % [w.get_instance_id(), w.stufe, w.mutationen] if w else ""
	if stand != _stand:
		_stand = stand
		_zeigen(w)
