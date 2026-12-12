class_name Funkenstrecke
extends Node3D
## Lichtbögen, die ab und zu zwischen festen Punkten überspringen (Zündlanzen des Kristallreaktors, Schalttafel).
## Läuft erst nach starten() (mit dem Strom) und ruht, solange der Bereich schläft.

var strecken: Array = []             ## [[von, nach], …] in Weltkoordinaten
var farbe := Color(0.6, 0.92, 1.0)
var pause := Vector2(1.6, 5.5)       ## Sekunden zwischen zwei Bögen
var pegel := -16.0
var laeuft := false
var gezuendet := 0
var _bis := 1.5


func _ready() -> void:
	set_process(laeuft)


func starten() -> void:
	laeuft = true
	set_process(true)


func _process(delta: float) -> void:
	_bis -= delta
	if _bis > 0.0 or strecken.is_empty():
		return
	_bis = randf_range(pause.x, pause.y)
	zuenden(randi() % strecken.size())


func zuenden(i: int) -> void:
	var s: Array = strecken[i]
	var welt := get_parent()
	gezuendet += 1
	Wirkung.blitz(welt, s[0], s[1], farbe, 0.1)
	var t := create_tween()
	t.tween_interval(0.07)
	t.tween_callback(Wirkung.blitz.bind(welt, s[0], s[1], farbe.lerp(Color.WHITE, 0.4), 0.12))
	Effekte.klang_bei(welt, Klang.resonanz_klang("blitz"), s[0], pegel, randf_range(0.9, 1.4))
