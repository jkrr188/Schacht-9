class_name Haspel
extends Node3D
## Förderhaspel auf der Förderinsel (Geheimquest): Sie zieht den Pfropfen aus der Mutterader. Der Obersteiger hat sie
## verriegelt; sie läuft erst an, wenn die drei Schieber stehen und die Tonfolge geschlagen ist. Dann muss jemand bei
## ihr bleiben, bis das Seil oben ist (LetzteSchicht.HASPEL_DAUER) – und die Grube hört sie.
## Bedienseite nach +z. Modelle haspel und haspel_trommel aus blender/bunker/quest.py.

signal angeworfen

const TROMMEL := Vector3(0, 0.95, -0.1)
const HEBEL := Vector3(0.5, 1.12, 0.78)
const WARNLAMPE := Vector3(-0.86, 1.6, -0.1)
const DREHZAHL := 2.2                 ## Umdrehungen der Trommel je Sekunde bei vollem Lauf (im Bogenmaß: mal TAU)

var lauf := 0.0                       ## 0 steht, 1 läuft voll
var soll := 0.0
var punkt: Kaufpunkt

var _trommel: Node3D
var _klang: AudioStreamPlayer3D
var _warn: OmniLight3D
var _zeit := 0.0


## hindernis: Callable() -> String, warum sie nicht anläuft ("" = läuft an).
func bauen(b: Bunker, ebene: int, hindernis: Callable) -> Haspel:
	add_child(Requisit.teil("haspel", {}, ebene))
	_trommel = Node3D.new()
	_trommel.position = TROMMEL
	add_child(_trommel)
	_trommel.add_child(Requisit.teil("haspel_trommel", {}, ebene))
	punkt = Kaufpunkt.new()
	punkt.einrichten("Haspel anwerfen", 0, b.konto, 2.6)
	punkt.position = HEBEL
	punkt.pruefung = func(_sp: Spieler) -> String: return hindernis.call()
	punkt.benutzt.connect(func(_sp: Spieler) -> void: angeworfen.emit())
	add_child(punkt)
	_klang = AudioStreamPlayer3D.new()
	_klang.position = TROMMEL
	_klang.stream = Klang.quest("haspel_lauf")
	_klang.volume_db = -60.0
	_klang.unit_size = 9.0
	_klang.max_distance = 60.0
	_klang.bus = &"Raum"
	add_child(_klang)
	_warn = OmniLight3D.new()
	_warn.position = WARNLAMPE
	_warn.light_color = Color(1.0, 0.7, 0.2)
	_warn.light_energy = 0.0
	_warn.omni_range = 7.0
	_warn.light_cull_mask = ebene | Beleuchtung.ALLGEMEIN
	add_child(_warn)
	return self


## Feste Körper der Haspel für den Bau: [Versatz, Größe] im eigenen Raum.
static func kloetze() -> Array:
	return [[Vector3(0, 0.62, -0.05), Vector3(2.3, 1.24, 1.1)], [Vector3(0.55, 0.4, 0.62), Vector3(0.6, 0.8, 0.3)],
		[Vector3(-1.15, 0.4, 0.3), Vector3(0.7, 0.8, 0.7)]]


func _ready() -> void:
	set_process(false)


## Läuft an (soll = 1) oder stockt (soll = 0); die Trommel folgt träge.
func laufen(an: bool) -> void:
	soll = 1.0 if an else 0.0
	if not _klang.playing:
		_klang.play()
	set_process(true)


## Das Seil ist oben: Die Haspel steht, die Glocke schlägt.
func oben() -> void:
	soll = 0.0
	punkt.aktiv = false
	Effekte.klang_bei(get_parent(), Klang.quest("haspel_ende"), global_position + TROMMEL, 6.0)


func _process(delta: float) -> void:
	lauf = move_toward(lauf, soll, delta / 1.6)
	_zeit += delta
	_trommel.rotate_x(-DREHZAHL * TAU * lauf * delta * 0.25)
	_klang.volume_db = lerpf(-30.0, 2.0, lauf) if lauf > 0.01 else -60.0
	_klang.pitch_scale = lerpf(0.6, 1.0, lauf)
	_warn.light_energy = (2.2 if fposmod(_zeit, 0.9) < 0.45 else 0.2) * minf(lauf * 3.0, 1.0)
	if lauf <= 0.0 and soll <= 0.0:
		_klang.stop()
		set_process(false)
