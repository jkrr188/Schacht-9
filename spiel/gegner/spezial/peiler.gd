class_name Peiler
extends Node
## Peiler (mittlere Etage): ein Funker mit Tornister-Funkgerät und hoher Antenne. Alle paar Sekunden peilt er den Spieler
## an – auch hinter Wänden und im Dunkeln: Es knistert und piept, die rote Lampe blitzt, und alle Zombies im Umkreis
## laufen genau dorthin, wo der Spieler steht. Ein paar Treffer ins Funkgerät (Schwachstelle „funk“) beenden das.

const TAKT := 0.25
const PEIL_PAUSE := Vector2(8.0, 11.0)
const ERSTE := Vector2(3.0, 5.0)
const PEIL_WEITE := 34.0            ## so weit reicht er (zum Spieler und zu den Zombies, die er ruft)
const ROT := Color(1.0, 0.2, 0.1)

var zombie: Zombie
var funkt := true
var gepeilt := 0                    ## so oft hat er den Spieler schon angepeilt

var _bis := 4.0
var _takt := 0.0


func _ready() -> void:
	zombie = get_parent() as Zombie
	if zombie == null:
		return
	_bis = randf_range(ERSTE.x, ERSTE.y)
	_aufbauen.call_deferred()


func _aufbauen() -> void:
	var f := funk()
	if f:
		f.zerstoert.connect(_funk_kaputt)


func funk() -> Schwachstelle:
	return zombie._figur.schwachstellen.get("funk") if is_instance_valid(zombie._figur) else null


func _physics_process(delta: float) -> void:
	if zombie == null or zombie.ist_tot() or not funkt:
		return
	if zombie.zustand == Zombie.Zustand.AUFTAUCHEN:
		return
	_bis -= delta
	if _bis > 0.0:
		return
	_bis = randf_range(PEIL_PAUSE.x, PEIL_PAUSE.y)
	peilen()


## Peilt den Spieler an: Zombies im Umkreis (auf seiner Etage) laufen zu seinem Standort, er selbst jagt.
func peilen() -> void:
	var ziel := zombie.ziel
	if ziel == null or ziel.tot:
		return
	if ziel.global_position.distance_to(zombie.global_position) > PEIL_WEITE:
		return
	gepeilt += 1
	var welt := zombie.get_parent()
	var antenne := zombie.global_position + Vector3(0, 2.3 * zombie.groesse, 0)
	Effekte.lichtblitz(welt, antenne, ROT, 3.0, 4.0, 0.3)
	Effekte.klang_bei(welt, Klang.datei("computerNoise_001.ogg"), antenne, 2.0, 1.25)
	Effekte.klang_bei(welt, Klang.resonanz_klang("echo"), antenne, -4.0, 1.6)
	var ort := ziel.global_position
	var etage := BunkerPlan.etage_von(ort.y)
	for k in zombie.get_tree().get_nodes_in_group(Tarnung.GRUPPE_HOERER):
		var z := k as Zombie
		if z == null or z == zombie or z.ist_tot() or BunkerPlan.etage_von(z.global_position.y) != etage:
			continue
		if z.global_position.distance_to(zombie.global_position) < PEIL_WEITE:
			z.alarm(ort)
	zombie.entdecken(false)
	ziel.tarnung.melden_spur(true, ziel.tarnung.uhr)


func _funk_kaputt(stelle: Schwachstelle) -> void:
	funkt = false
	var welt := zombie.get_parent()
	Effekte.funken(welt, stelle.global_position, Vector3.UP, 30)
	Effekte.klang_bei(welt, Klang.datei("computerNoise_000.ogg"), stelle.global_position, 0.0, 0.6)
	Montur.abwerfen(stelle.stueck, welt, -zombie.global_basis.z * 1.5)
