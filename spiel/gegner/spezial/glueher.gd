class_name Glueher
extends Node
## Glüher (untere Etage): ein verstrahlter Arbeiter aus dem Reaktor mit grün glühender Brust und einem Kühlmitteltank auf
## dem Rücken. Wer ihm zu nahe kommt, nimmt Strahlung (Schaden in kleinen Stößen). Stirbt er, platzt er nach einem
## Moment in einer grünen Druckwelle, die auch andere Zombies (und weitere Glüher) erwischt. Ein Treffer in den Tank
## lässt ihn sofort platzen – aus der Ferne die beste Antwort, mitten im Rudel sogar eine Waffe.

const TAKT := 0.5
const GRUEN := Color(0.5, 1.0, 0.3)
const STRAHLUNG := 3.0                  ## so nah (waagrecht) wirkt die Strahlung
const STRAHL_ANTEIL := 0.09             ## Schaden je Takt als Anteil seines Schlags
const PLATZEN_NACH := 0.5
const PLATZEN_WEITE := 4.0
const PLATZEN_ANTEIL := 1.1             ## Schaden am Spieler (innen) als Anteil seines Schlags
const PLATZEN_ZOMBIES := 160.0          ## Schaden an Zombies in der Mitte

var zombie: Zombie
var licht: OmniLight3D
var geplatzt := false

var _takt := 0.0


func _ready() -> void:
	zombie = get_parent() as Zombie
	if zombie == null:
		return
	zombie.gestorben.connect(_gestorben)
	_aufbauen.call_deferred()   # der Zombie baut gerade selbst noch seine Kinder auf


func _aufbauen() -> void:
	if not is_instance_valid(zombie) or zombie.ist_tot():
		return
	licht = Gegnerlicht.punkt(zombie, GRUEN, 1.3, 4.0, Vector3(0, 1.15 * zombie.groesse, 0.25))
	Gegnerlicht.ausrichten(licht, zombie)
	var tank := tank_stelle()
	if tank:
		tank.zerstoert.connect(_tank_zerstoert)


func tank_stelle() -> Schwachstelle:
	return zombie._figur.schwachstellen.get("tank") if is_instance_valid(zombie._figur) else null


func _physics_process(delta: float) -> void:
	if zombie == null or zombie.ist_tot():
		return
	_takt -= delta
	if _takt > 0.0:
		return
	_takt = TAKT
	Gegnerlicht.ausrichten(licht, zombie)
	if licht:
		licht.light_energy = 1.1 + 0.4 * sin(zombie._uhr * 5.0)
	var ziel := zombie.ziel
	if ziel == null or ziel.tot or zombie.zustand == Zombie.Zustand.AUFTAUCHEN:
		return
	var weg := ziel.global_position - zombie.global_position
	if absf(weg.y) < 1.5 and Vector2(weg.x, weg.z).length() < STRAHLUNG:
		ziel.schaden_nehmen(zombie.schaden * STRAHL_ANTEIL, zombie.global_position)


func _tank_zerstoert(stelle: Schwachstelle) -> void:
	Effekte.klang_bei(zombie.get_parent(), Klang.datei("forceField_000.ogg"), stelle.global_position, 2.0, 1.6)
	if not zombie.ist_tot():
		zombie.treffer(zombie.leben + 1.0, &"koerper", stelle.global_position, Vector3.UP)


func _gestorben(_z: Zombie, _zone: StringName) -> void:
	if licht:
		var t := licht.create_tween()
		t.tween_property(licht, "light_energy", 6.0, PLATZEN_NACH)
		t.tween_property(licht, "light_energy", 0.0, 0.3)
	Effekte.klang_bei(zombie.get_parent(), Klang.datei("forceField_000.ogg"), zombie.global_position + Vector3(0, 1, 0), 0.0, 0.7)
	zombie.create_tween().tween_callback(platzen).set_delay(PLATZEN_NACH)


## Grüne Druckwelle: trifft den Spieler (innen voll, am Rand ein Drittel) und Zombies in der Nähe.
func platzen() -> void:
	if geplatzt or not is_instance_valid(zombie) or not zombie.is_inside_tree():
		return
	geplatzt = true
	var welt := zombie.get_parent()
	var mitte := zombie.global_position + Vector3(0, 1.0, 0)
	Effekte.lichtblitz(welt, mitte, GRUEN, 9.0, 9.0, 0.5)
	Effekte.splitter(welt, mitte, Vector3.UP, GRUEN, 34, 6.0)
	Effekte.pixelblut(welt, mitte, Vector3.UP, 16, 4.0)
	Effekte.klang_bei(welt, Klang.schuss("explosion"), mitte, 2.0, 1.35)
	Tarnung.laerm(zombie.get_tree(), mitte, 22.0)
	Bossverhalten.ring(welt, zombie.global_position, GRUEN, PLATZEN_WEITE, 0.4)
	var ziel := zombie.ziel
	if ziel and not ziel.tot:
		var d := (ziel.global_position + Vector3(0, 0.9, 0)).distance_to(mitte)
		if d < PLATZEN_WEITE and absf(ziel.global_position.y - zombie.global_position.y) < 2.0:
			ziel.schaden_nehmen(zombie.schaden * PLATZEN_ANTEIL * lerpf(1.0, 0.35, d / PLATZEN_WEITE), mitte)
			ziel.erschuettern(0.4)
	for anderer in Wirkung.ziele(zombie.get_tree()):
		var z := anderer as Zombie
		if z == null or z == zombie or z.ist_tot():
			continue
		var d := (z.global_position + Vector3(0, 1.0, 0)).distance_to(mitte)
		if d < PLATZEN_WEITE:
			var richtung := (z.global_position - zombie.global_position).normalized()
			z.treffer(PLATZEN_ZOMBIES * lerpf(1.0, 0.35, d / PLATZEN_WEITE), &"koerper", z.global_position + Vector3(0, 1, 0), richtung)
