class_name Dreher
extends Node3D
## Etwas, das sich dreht: Schwungräder, Trommeln, Kupplungen (laufen an, sobald starten() kommt), schwebende Kristalle
## (drehen sich immer). Das Modell hängt als Kind darunter. Steht still, solange der Bereich schläft (Raumschlaf).

var achse := Vector3.UP      ## im eigenen Raum
var tempo := 1.0             ## Radiant je Sekunde
var anlauf := 0.0            ## Sekunden bis zum vollen Tempo
var schweben := 0.0          ## Hub in Metern (auf und ab)
var laeuft := false
var _schwung := 0.0
var _zeit := 0.0
var _hoehe := 0.0


func _ready() -> void:
	_hoehe = position.y
	set_process(laeuft)


func starten() -> void:
	laeuft = true
	set_process(true)


func _process(delta: float) -> void:
	_schwung = minf(1.0, _schwung + delta / anlauf) if anlauf > 0.0 else 1.0
	rotate_object_local(achse, tempo * _schwung * delta)
	if schweben > 0.0:
		_zeit += delta
		position.y = _hoehe + sin(_zeit * 0.9) * schweben


## Bringt das Teil in dauer Sekunden auf ein neues Tempo (z. B. wenn der Strom kommt).
func beschleunigen(ziel: float, dauer: float) -> void:
	create_tween().tween_property(self, "tempo", ziel, dauer).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
