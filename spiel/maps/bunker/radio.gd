class_name Radio
extends Node3D
## Kofferradio: E schaltet es ein. Solange es dudelt, horchen Zombies in der Nähe auf und gehen nachsehen – wer
## schleicht, lockt sie damit weg. Nach einer Weile geht es von selbst aus; ein Schuss macht es kaputt.

const DAUER := 24.0       ## so lange läuft es nach dem Einschalten
const WEITE := 20.0       ## so weit hören es Zombies
const TAKT := 1.3         ## Abstand der Lärmmeldungen

var an := false
var kaputt := false
var bunker: Node3D
var punkt: Kaufpunkt

var _rest := 0.0
var _seit := 0.0
var _ton: AudioStreamPlayer3D
var _skala: StandardMaterial3D


## Steht auf seinem Boden (y = 0 ist die Unterkante), Front nach +z.
func bauen(b: Node3D, ebene: int) -> Radio:
	bunker = b
	var gehaeuse := Stoffe.farbe(Color(0.36, 0.24, 0.14), 0.6)
	Geheimtuer._teil(self, Vector3(0, 0.11, 0), Vector3(0.36, 0.22, 0.12), gehaeuse, ebene, false)
	Geheimtuer._teil(self, Vector3(-0.07, 0.1, 0.062), Vector3(0.17, 0.15, 0.006), Stoffe.farbe(Color(0.12, 0.1, 0.08), 0.9), ebene, false)   # Lautsprecher
	_skala = Stoffe.leucht(Color(1.0, 0.75, 0.35), 0.05).duplicate()
	Geheimtuer._teil(self, Vector3(0.1, 0.14, 0.062), Vector3(0.11, 0.05, 0.006), _skala, ebene, false)                                       # Skala
	for x in [0.07, 0.13]:
		Geheimtuer._teil(self, Vector3(x, 0.06, 0.066), Vector3(0.03, 0.03, 0.014), Stoffe.metall(Color(0.7, 0.68, 0.6), 0.4), ebene, false)  # Knöpfe
	var antenne := Geheimtuer._teil(self, Vector3(0.15, 0.4, -0.04), Vector3(0.008, 0.4, 0.008), Stoffe.metall(Color(0.75, 0.75, 0.75), 0.3), ebene, false)
	antenne.rotation_degrees.z = -14.0
	Geheimtuer._teil(self, Vector3(0, 0.245, 0), Vector3(0.2, 0.02, 0.02), Stoffe.dunkel(), ebene, false)                                     # Griff
	var koerper := StaticBody3D.new()
	koerper.collision_layer = Schiessding.EBENE
	koerper.collision_mask = 0
	koerper.set_meta(&"ziel", self)
	var form := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.36, 0.22, 0.12)
	form.shape = box
	koerper.add_child(form)
	koerper.position = Vector3(0, 0.11, 0)
	add_child(koerper)
	_ton = AudioStreamPlayer3D.new()
	_ton.stream = Kleinklang.radio()
	_ton.volume_db = -6.0
	_ton.max_distance = 30.0
	_ton.unit_size = 4.0
	if AudioServer.get_bus_index(&"Raum") >= 0:
		_ton.bus = &"Raum"
	_ton.position = Vector3(0, 0.12, 0)
	add_child(_ton)
	punkt = Kaufpunkt.new()
	punkt.einrichten("Radio einschalten", 0, null, 2.2)
	punkt.position = Vector3(0, 0.12, 0.1)
	punkt.benutzt.connect(schalten)
	add_child(punkt)
	return self


## Erst hier abschalten: Beim Eintritt in den Baum schaltet Godot _process wieder ein, ein set_process(false) aus
## bauen() ginge verloren (dann spielte jedes Radio von selbst los und lockte 24 Sekunden lang Zombies an).
func _ready() -> void:
	set_process(an)


func schalten(_sp: Spieler = null) -> void:
	if kaputt:
		return
	an = not an
	_rest = DAUER
	_seit = TAKT   # sofort die erste Meldung
	punkt.text = "Radio ausschalten" if an else "Radio einschalten"
	_skala.emission_energy_multiplier = 2.2 if an else 0.05
	if is_inside_tree() and is_instance_valid(bunker):
		Effekte.klang_bei(bunker, Kleinklang.knack(), global_position, -6.0)
	if an:
		_ton.play()
	else:
		_ton.stop()
	set_process(an)


func _process(delta: float) -> void:
	_rest -= delta
	_seit += delta
	if _seit >= TAKT:
		_seit = 0.0
		Tarnung.locken(get_tree(), global_position, WEITE)
	if _rest <= 0.0:
		schalten()


## Ein Schuss: Das Radio verstummt für immer.
func beschossen(punkt_: Vector3, richtung: Vector3, _wucht := 30.0) -> void:
	if kaputt:
		return
	if an:
		schalten()
	kaputt = true
	punkt.aktiv = false
	if is_inside_tree() and is_instance_valid(bunker):
		Effekte.funken(bunker, punkt_, -richtung, 10)
		Effekte.klang_bei(bunker, Kleinklang.blech(), punkt_, -6.0, 0.7)
