class_name Porzellangast
extends Node
## Porzellangast (Chefetage): ein Gast im dunkelroten Abendanzug mit starrer Porzellanmaske. Solange der Spieler ihn
## ansieht (im Blickfeld der Kamera, nichts dazwischen), steht er still wie eine Puppe – mitten in der Bewegung, ohne
## anzugreifen. Sieht man weg, huscht er doppelt so schnell heran; nur ein leises Klirren verrät ihn. Fast stumm.

const TAKT := 0.1
const BLICK := 0.62                 ## Kosinus: so weit am Rand des Bildes zählt er noch als gesehen
const SICHT := 48.0                 ## weiter weg sieht man ihn nicht mehr genau genug
const SCHNELL := 2.3                ## Tempo, solange niemand hinsieht (Faktor)
const KLIRREN := Vector2(0.5, 0.9)

var zombie: Zombie
var gesehen := false
var erstarrt := 0.0                 ## Sekunden, die er insgesamt still stand

var _takt := 0.0
var _tempo := 1.0
var _klirren := 0.0
var _erst := true


func _ready() -> void:
	zombie = get_parent() as Zombie
	if zombie == null:
		return
	_tempo = zombie.tempo
	zombie.gestorben.connect(func(_z, _zone): _bewegen(true))


func _physics_process(delta: float) -> void:
	if zombie == null or zombie.ist_tot() or zombie.zustand == Zombie.Zustand.AUFTAUCHEN:
		return
	_takt -= delta
	if _takt <= 0.0:
		_takt = TAKT
		var neu := wird_gesehen()
		if neu != gesehen or _erst:
			_erst = false
			gesehen = neu
			_bewegen(not gesehen)
	if gesehen:
		erstarrt += delta
		zombie.steckt_seit = zombie._jetzt()   # steht mit Absicht, steckt nicht fest (Regie)
		zombie.festnieten(TAKT + 0.05)
		return
	if zombie.zustand == Zombie.Zustand.JAGEN and zombie.get_real_velocity().length() > 0.5:
		_klirren -= delta
		if _klirren <= 0.0:
			_klirren = randf_range(KLIRREN.x, KLIRREN.y)
			Effekte.klang_bei(zombie.get_parent(), Klang.datei("platesHit1.wav"), zombie.global_position + Vector3(0, 1.2, 0),
				-16.0, randf_range(1.9, 2.4))


## Sieht der Spieler ihn gerade? Im Blickfeld seiner Kamera, nicht zu weit weg und keine Wand dazwischen.
func wird_gesehen() -> bool:
	var sp := zombie.ziel
	if sp == null or sp.tot or sp.kamera == null or zombie.schlaeft or not sp.kamera.is_inside_tree():
		return false
	var auge := sp.kamera.global_position
	var brust := zombie.global_position + Vector3(0, 1.2 * zombie.groesse, 0)
	var weg := brust - auge
	var d := weg.length()
	if d > SICHT or d < 0.01:
		return false
	if (-sp.kamera.global_basis.z).dot(weg / d) < BLICK:
		return false
	var frei := PhysicsRayQueryParameters3D.create(auge, brust, 1, [sp.get_rid()])
	return zombie.get_world_3d().direct_space_state.intersect_ray(frei).is_empty()


## Erstarren bzw. weiterlaufen: Animation anhalten, Tempo umschalten.
func _bewegen(los: bool) -> void:
	if zombie._anim:
		zombie._anim.speed_scale = 1.0 if los else 0.0
	if not zombie.kriecht:   # wer kriecht, bleibt langsam
		zombie.tempo = _tempo * (1.0 if not los or zombie.ist_tot() else SCHNELL)
		zombie.agent.max_speed = zombie.tempo * 1.3
	if los and not zombie.ist_tot():
		zombie._festgenietet = 0.0
		if not zombie.kriecht:
			zombie.gang = Wellen.Gang.RENNEN
		zombie._gehen()
