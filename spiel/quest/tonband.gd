class_name Tonband
extends Node3D
## Tonbandgerät der letzten Schicht (Geheimquest, quest/letzte_schicht.gd): steht auf einer Wandkonsole, Rücken an der
## Wand, Front nach +z. Wer es mit E anwirft, hört den Obersteiger: Die Spulen drehen, das rote Lämpchen glimmt, das
## Band rauscht, und Zeile für Zeile läuft der Text als Untertitel (ui/tonbandtext.gd über das Questwerk).
## Modelle tonbandgeraet und tonband_spule aus blender/bunker/quest.py.

signal angeworfen(nummer: int)
signal spricht(nummer: int, text: String, dauer: float)
signal zu_ende(nummer: int)

const SPULEN := [Vector3(-0.11, 1.152, 0.13), Vector3(0.11, 1.152, 0.13)]
const TASTE := Vector3(0.0, 1.16, 0.3)
const AUGE := Color(1.0, 0.25, 0.1)

## Die Systemstimme (Text-to-Speech) bleibt aus: Joni will echte, vorgebackene Stimmen. Bis dahin nur Untertitel.
const SYSTEMSTIMME := false

# Nur eine Stimme zur Zeit. Auf Geräten ohne englische Stimme bleiben die Untertitel.
static var sprecher := ""
static var gesucht := false
static var besitzer := 0


static func sprechen(quelle: Node, satz: String) -> void:
	if not SYSTEMSTIMME or DisplayServer.get_name() == "headless":
		return
	if not gesucht:
		var stimmen := DisplayServer.tts_get_voices_for_language("en")
		if not stimmen.is_empty():
			sprecher = stimmen[0]
			gesucht = true
	if sprecher != "":
		besitzer = quelle.get_instance_id()
		DisplayServer.tts_speak(satz, sprecher, 85, 0.94, 1.0, 0, true)


static func schweigen(quelle: Node) -> void:
	if besitzer == quelle.get_instance_id():
		DisplayServer.tts_stop()
		besitzer = 0


func _exit_tree() -> void:
	schweigen(self)


var englisch := PackedStringArray()
var nummer := 0
var laeuft := false
var punkt: Kaufpunkt

var _spulen: Array[Node3D] = []
var _auge: StandardMaterial3D
var _klang: AudioStreamPlayer3D
var _zeilen := PackedStringArray()
var _index := 0
var _rest := 0.0


func bauen(b: Bunker, ebene: int, band: int) -> Tonband:
	nummer = band
	_auge = Stoffe.leucht(AUGE, 0.15)
	add_child(Requisit.teil("tonbandgeraet", {"leucht-auge": _auge}, ebene))
	for ort: Vector3 in SPULEN:
		var achse := Node3D.new()
		achse.position = ort
		achse.rotation.y = ort.x * 9.0
		add_child(achse)
		achse.add_child(Requisit.teil("tonband_spule", {}, ebene))
		_spulen.append(achse)
	punkt = Kaufpunkt.new()
	punkt.einrichten("Tonband abspielen", 0, b.konto, 2.4)
	punkt.position = TASTE
	punkt.pruefung = func(_sp: Spieler) -> String: return "Das Band läuft" if laeuft else ""
	punkt.benutzt.connect(func(_sp: Spieler) -> void: angeworfen.emit(nummer))
	add_child(punkt)
	_klang = AudioStreamPlayer3D.new()
	_klang.position = Vector3(0, 1.15, 0.2)
	_klang.stream = Klang.quest("band_lauf")
	_klang.volume_db = -7.0
	_klang.unit_size = 3.0
	_klang.max_distance = 16.0
	_klang.bus = &"Raum"
	add_child(_klang)
	return self


func _ready() -> void:
	set_process(false)


## Spielt diese Zeilen ab (das Questwerk setzt die Zahlen der Partie ein).
func abspielen(zeilen: PackedStringArray) -> void:
	if zeilen.is_empty():
		return
	_zeilen = zeilen
	_index = -1
	_rest = 0.9   # Anlauf, bevor die Stimme einsetzt
	laeuft = true
	_auge.emission_energy_multiplier = 3.0
	Effekte.klang_bei(get_parent(), Klang.quest("band_start"), global_position + Vector3(0, 1.15, 0.2), -4.0)
	_klang.play()
	set_process(true)


func anhalten() -> void:
	if not laeuft:
		return
	schweigen(self)
	laeuft = false
	_auge.emission_energy_multiplier = 0.15
	_klang.stop()
	if is_inside_tree():
		Effekte.klang_bei(get_parent(), Klang.quest("band_ende"), global_position + Vector3(0, 1.15, 0.2), -4.0)
	set_process(false)
	zu_ende.emit(nummer)


func _process(delta: float) -> void:
	_spulen[0].rotate_y(-2.4 * delta)
	_spulen[1].rotate_y(-3.6 * delta)
	_rest -= delta
	if _rest > 0.0:
		return
	if besitzer == get_instance_id() and DisplayServer.tts_is_speaking():
		return
	_index += 1
	if _index >= _zeilen.size():
		anhalten()
		return
	_rest = LetzteSchicht.zeilen_dauer(_zeilen[_index])
	if _index < englisch.size():
		sprechen(self, englisch[_index])
	spricht.emit(nummer, _zeilen[_index], _rest)
