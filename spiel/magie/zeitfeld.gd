class_name Zeitfeld
extends Node3D
## Felder sammeln ihre eigenen Ziele. Überlappungen wirken mit der stärksten Verlangsamung.
## Zeitschuld: Was ein Zombie im Feld an Schaden nimmt, wird gemerkt; beim Platzen zahlt das Feld den Anteil schuld davon
## noch einmal aus (0 = keine Zeitschuld).

var dauer: float
var radius: float
var faktor: float
var schuld := 0.0
var stufe := 1
var farbe := Color(1.0, 0.78, 0.25)
var _takt := 0.0
var _betroffene: Dictionary = {}
var _offen: Dictionary = {}       ## instance_id -> [WeakRef, gemerkter Schaden]
var _zahlt := false


func _physics_process(delta: float) -> void:
	dauer -= delta
	if dauer <= 0.0:
		auszahlen()
		queue_free()
		set_physics_process(false)
		return
	_takt -= delta
	if _takt > 0.0:
		return
	_takt = 0.15
	var aktuelle := {}
	var r2 := radius * radius
	for ziel in get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		var z := ziel as Zombie
		if z and not z.ist_tot() and z.global_position.distance_squared_to(global_position) <= r2:
			var id := z.get_instance_id()
			aktuelle[id] = weakref(z)
			if not _betroffene.has(id):
				z.zeitfeld_setzen(get_instance_id(), faktor)
				if schuld > 0.0 and not z.verletzt.is_connected(_verletzt):
					z.verletzt.connect(_verletzt)
	for id: int in _betroffene:
		if not aktuelle.has(id):
			_entfernen(_betroffene[id])
	_betroffene = aktuelle


func _exit_tree() -> void:
	for referenz in _betroffene.values():
		_entfernen(referenz)


func _entfernen(referenz: WeakRef) -> void:
	var z := referenz.get_ref() as Zombie
	if is_instance_valid(z):
		z.zeitfeld_setzen(get_instance_id(), 1.0)
		if z.verletzt.is_connected(_verletzt):
			z.verletzt.disconnect(_verletzt)


func _verletzt(z: Zombie, _zone: StringName, menge: float, toedlich: bool) -> void:
	if _zahlt or toedlich or not is_instance_valid(z):
		return
	var id := z.get_instance_id()
	var eintrag: Array = _offen.get(id, [weakref(z), 0.0])
	eintrag[1] = float(eintrag[1]) + menge
	_offen[id] = eintrag


## Wie viel Zeitschuld für z offen ist (vor dem Anteil schuld).
func offen(z: Zombie) -> float:
	var eintrag: Array = _offen.get(z.get_instance_id(), [])
	return float(eintrag[1]) if eintrag.size() > 1 else 0.0


## Das Feld platzt: jeder Zombie mit Zeitschuld bekommt den Anteil schuld seines Schadens noch einmal.
func auszahlen() -> void:
	if _zahlt:
		return
	_zahlt = true
	for referenz in _betroffene.values():
		_entfernen(referenz)
	_betroffene.clear()
	var welt := get_parent()
	if schuld <= 0.0 or welt == null:
		return
	var gezahlt := false
	for eintrag: Array in _offen.values():
		var z := (eintrag[0] as WeakRef).get_ref() as Zombie
		var menge := float(eintrag[1]) * schuld
		if not is_instance_valid(z) or z.ist_tot() or menge < 1.0:
			continue
		var brust := z.global_position + Vector3(0, 1.0, 0)
		Schussspur.ring(welt, brust, Vector3.UP, 0.25, farbe, 1.0, 3.2, 0.3)
		Wirkung._schaden(z, menge, brust, Vector3.UP, welt, farbe, "zeitriss", stufe)
		gezahlt = true
	_offen.clear()
	if gezahlt:
		Effekte.klang_bei(welt, Klang.resonanz_klang("zeit"), global_position, 0.0, 1.6)
