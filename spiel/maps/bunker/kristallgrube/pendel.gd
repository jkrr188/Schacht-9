class_name Pendel
extends Node3D
## Etwas, das an einer Kette hängt und ganz leicht schwingt (Kleiderhaken der Kaue). Das Modell hängt als Kind darunter,
## der Ursprung ist der Aufhängepunkt. Steht still, solange der Bereich schläft.

var weite := 0.05            ## Ausschlag in Radiant
var dauer := 4.0             ## Sekunden je Schwingung
var _zeit := 0.0


func _ready() -> void:
	_zeit = randf() * dauer


func _process(delta: float) -> void:
	_zeit += delta
	var w := _zeit * TAU / dauer
	rotation.z = sin(w) * weite
	rotation.x = sin(w * 0.63 + 1.0) * weite * 0.5
