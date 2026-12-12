class_name Telefon
extends Node3D
## Wandtelefon der Zeche (Verwaltungs-Grusel, grusel/zechengrusel.gd): Bakelitkasten mit Wählscheibe und zwei
## Weckerglocken, der Hörer hängt links in der Gabel. Hängt mit dem Rücken an der Wand (z = 0), Front nach +z,
## Unterkante auf y = 0. Klingelt es, schlagen die Glocken, der Hörer zittert in der Gabel, und jede Runde lockt die
## Zombies; wer abhebt (E), nimmt den Hörer ans Ohr und hört den Anruf (die Regie zeigt ihn als Untertitel).
## Modelle wandtelefon und wandtelefon_hoerer aus blender/bunker/zeche.py.

signal abgehoben(telefon: Telefon, spieler: Spieler)
signal verpasst(telefon: Telefon)

const HOERER := Vector3(-0.15, 0.13, 0.05)   ## Lage des Hörers in der Gabel
const KLINGEL_PEGEL := 2.0

var raum := ""                     ## Name des Raums (BunkerPlan), für die Kamera und die Tests
var klingelt := false
var am_ohr := false
var punkt: Kaufpunkt
var bunker: Node3D

var _hoerer: Node3D
var _rest := 0.0
var _takt := 0.0
var _zeit := 0.0


func bauen(b: Node3D, ebene: int, raumname: String) -> Telefon:
	bunker = b
	raum = raumname
	add_child(Requisit.teil("wandtelefon", {}, ebene))
	_hoerer = Node3D.new()
	_hoerer.position = HOERER
	add_child(_hoerer)
	_hoerer.add_child(Requisit.teil("wandtelefon_hoerer", {}, ebene))
	punkt = Kaufpunkt.new()
	punkt.einrichten("Abheben", 0, null, 2.4)
	punkt.position = Vector3(0, 0.12, 0.18)
	punkt.aktiv = false
	punkt.benutzt.connect(abheben)
	add_child(punkt)
	return self


func _ready() -> void:
	set_process(false)


## Ort vor dem Telefon auf dem Boden (dort steht, wer abhebt; dort tritt der Betriebsführer aus der Leitung).
func vorne(abstand := 1.0) -> Vector3:
	var p := global_transform * Vector3(0, 0, abstand)
	return Vector3(p.x, global_position.y - Zechengrusel.TELEFON_HOEHE, p.z)


## Klingelt so viele Sekunden (oder bis jemand abhebt).
func klingeln(dauer := Verwaltung.KLINGEL_DAUER) -> void:
	if am_ohr:
		return
	klingelt = true
	punkt.aktiv = true
	_rest = dauer
	_takt = 0.0
	set_process(true)


## Hört auf zu klingeln. verpasst: niemand hat abgehoben.
func aufhoeren(ist_verpasst := false) -> void:
	if not klingelt:
		return
	klingelt = false
	punkt.aktiv = false
	_hoerer.position = HOERER
	_hoerer.rotation = Vector3.ZERO
	if not am_ohr:
		set_process(false)
	if ist_verpasst:
		verpasst.emit(self)


func abheben(sp: Spieler = null) -> void:
	if not klingelt:
		return
	aufhoeren()
	am_ohr = true
	set_process(false)
	_hoerer.position = HOERER
	var t := create_tween()
	t.tween_property(_hoerer, "position", HOERER + Vector3(0.05, 0.25, 0.45), 0.25).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(_hoerer, "rotation", Vector3(0.4, 0.0, -0.9), 0.25)
	if is_inside_tree():
		Effekte.klang_bei(bunker, Klang.grusel("gabel"), global_position + Vector3(0, 0.13, 0.05), -4.0, 1.25)
	abgehoben.emit(self, sp)


## Der Anruf ist vorbei: Hörer zurück in die Gabel.
func auflegen() -> void:
	if not am_ohr:
		return
	am_ohr = false
	var t := create_tween()
	t.tween_property(_hoerer, "position", HOERER, 0.3).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_hoerer, "rotation", Vector3.ZERO, 0.3)
	if is_inside_tree():
		Effekte.klang_bei(bunker, Klang.grusel("gabel"), global_position + Vector3(0, 0.13, 0.05), -4.0)


func _process(delta: float) -> void:
	if not klingelt:
		return
	_zeit += delta
	_rest -= delta
	_takt -= delta
	if _takt <= 0.0:
		_takt = Verwaltung.KLINGEL_TAKT
		if is_inside_tree():
			Effekte.klang_bei(bunker, Klang.grusel("klingeln"), global_position + Vector3(0, 0.3, 0.05), KLINGEL_PEGEL, randf_range(0.97, 1.03))
			Tarnung.locken(get_tree(), global_position, Verwaltung.KLINGEL_LOCKEN)
	# der Hörer zittert in der Gabel, solange die Glocken schlagen
	var schlaegt := fposmod(Verwaltung.KLINGEL_TAKT - _takt, Verwaltung.KLINGEL_TAKT) < 1.6
	_hoerer.position = HOERER + (Vector3(sin(_zeit * 90.0) * 0.003, absf(sin(_zeit * 70.0)) * 0.004, 0) if schlaegt else Vector3.ZERO)
	if _rest <= 0.0:
		aufhoeren(true)
