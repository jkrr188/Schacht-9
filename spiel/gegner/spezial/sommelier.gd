class_name Sommelier
extends Node
## Sommelier (Chefetage): ein Kellner im schwarzen Frack mit einer Weinflasche in der Hand. Sieht er den Spieler aus
## mittlerer Entfernung, bleibt er stehen, holt aus und wirft (Wurfflasche, fliegt im Bogen und zerspringt). Danach zieht
## er die nächste Flasche. Kommt man ihm zu nahe, schlägt er zu wie jeder andere.

const TAKT := 0.2
const WURF_WEITE := Vector2(4.5, 15.0)
const WURF_PAUSE := Vector2(2.4, 3.4)
const AUSHOLEN := 0.6
const NACHZIEHEN := 1.0             ## so lange ist die Hand nach dem Wurf leer
const WURF_ANTEIL := 0.4            ## Schaden einer Flasche als Anteil seines Schlags

var zombie: Zombie
var geworfen := 0

var _takt := 0.0
var _bis := 2.0
var _holt_aus := -1.0
var _leer := 0.0


func _ready() -> void:
	zombie = get_parent() as Zombie
	if zombie == null:
		return
	_bis = randf_range(1.0, 2.5)


func flasche() -> MeshInstance3D:
	if not is_instance_valid(zombie._figur):
		return null
	var liste := zombie._figur.stuecke_an("hand_r")
	for s in zombie._figur.ausruestung:
		if is_instance_valid(s) and s.name == "weinflasche" and s.get_parent() is BoneAttachment3D:
			return s
	return liste[0] if not liste.is_empty() else null


func _physics_process(delta: float) -> void:
	if zombie == null or zombie.ist_tot() or zombie.zustand == Zombie.Zustand.AUFTAUCHEN:
		return
	_bis -= delta
	if _leer > 0.0:
		_leer -= delta
		if _leer <= 0.0:
			var f := flasche()
			if f and not "arm_R" in zombie.glieder_ab:
				f.visible = true   # die nächste Flasche
	var ziel := zombie.ziel
	if ziel == null or ziel.tot:
		_holt_aus = -1.0
		return
	if _holt_aus >= 0.0:
		zombie.festnieten(0.2)
		var weg := ziel.global_position - zombie.global_position
		zombie.rotation.y = lerp_angle(zombie.rotation.y, atan2(weg.x, weg.z), 1.0 - exp(-10.0 * delta))
		_holt_aus += delta
		if _holt_aus >= AUSHOLEN:
			_holt_aus = -1.0
			werfen()
		return
	_takt -= delta
	if _takt > 0.0:
		return
	_takt = TAKT
	if _bis > 0.0 or _leer > 0.0 or zombie.zustand != Zombie.Zustand.JAGEN or zombie.kriecht or "arm_R" in zombie.glieder_ab:
		return
	var weg := ziel.global_position - zombie.global_position
	var d := Vector2(weg.x, weg.z).length()
	if d < WURF_WEITE.x or d > WURF_WEITE.y or absf(weg.y) > 2.5:
		return
	if not zombie.sieht_frei(zombie.global_position + Vector3(0, Zombie.AUGEN * zombie.groesse, 0)):
		return
	_holt_aus = 0.0
	zombie.festnieten(AUSHOLEN + 0.2)
	zombie._spiele("Punch", 0.75)


## Wirft eine Flasche auf den Spieler (mit etwas Vorhalt).
func werfen() -> void:
	var ziel := zombie.ziel
	if ziel == null:
		return
	geworfen += 1
	_bis = randf_range(WURF_PAUSE.x, WURF_PAUSE.y)
	_leer = NACHZIEHEN
	var f := flasche()
	var start := zombie.global_position + Vector3(0, 1.7 * zombie.groesse, 0) + zombie.global_basis.z * 0.3
	if f and f.visible:
		start = f.global_position
		f.visible = false
	var vorhalt := ziel.velocity * 0.35
	vorhalt.y = 0.0
	var treffpunkt := ziel.global_position + Vector3(0, 1.1, 0) + vorhalt
	Wurfflasche.werfen(zombie.get_parent(), start, treffpunkt, zombie.schaden * WURF_ANTEIL, ziel)
	Effekte.klang_bei(zombie.get_parent(), Klang.datei("woosh2.ogg"), start, -4.0, 1.2)
