class_name Traumloch
extends Einstieg
## Einstieg ohne Bauteil: Im falschen Raum (Umbau) wachsen die Zombies dort aus dem Boden, wo der Umbau es hinlegt.
## Steht nicht in Bunker.einstiege, die Regie wählt es also nie von selbst.


func anlegen(b: Bunker, ebene: int) -> Traumloch:
	art = "gitter"
	b.add_child(self)
	_staub = _staub_partikel(ebene)
	add_child(_staub)
	return self


func hinlegen(ort: Vector3) -> void:
	global_position = ort
	ausgang = ort
	frei_ab = 0.0


func dauer() -> float:
	return 1.1


func aufwirbeln() -> void:
	super()
	Effekte.lichtblitz(get_parent(), ausgang + Vector3(0, 0.4, 0), Color(1.0, 0.2, 0.12), 2.2, 4.0, 0.9)
