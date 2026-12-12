class_name Schichtfuehrer
extends Bossverhalten
## Der Schichtführer: kleiner Boss der Kristallgrube zwischen den Bosswellen (Wellen.ist_zwischenwelle) und Anführer der
## Toten, die beim Lauf der Haspel aus der Tiefe kommen (quest/). Ein Hauer mit Wetterlampe, die er vor sich her trägt.
##   Antreiben: Er reißt die Lampe hoch und brüllt; alle Zombies im Umkreis laufen eine Weile schneller.
##   Fällt er, erlischt die Lampe, und wer von ihm getrieben war, stockt.
## Ohne Schwachstelle und ohne Helfer: Er ist der, den man aus der Menge zuerst herausschießt.

const TREIBEN_PAUSE := Vector2(7.0, 10.0)
const TREIBEN_WEITE := 12.0
const TREIBEN_DAUER := 5.0
const TREIBEN_TEMPO := 1.35            ## Zombie.bremse der Getriebenen
const STOCKEN := 0.6                   ## Zombie.bremse, wenn er fällt
const STOCKEN_DAUER := 3.0

var getrieben := 0                     ## so oft hat er schon angetrieben
var treibt: Array[Zombie] = []

var _bis_treiben := 3.0
var _treiben_rest := 0.0
var _lampe: OmniLight3D


func aufbauen() -> void:
	_lampe = Gegnerlicht.punkt(zombie, farbe(), 2.2, 7.0, Vector3(0.35, 1.0 * zombie.groesse, 0.45))
	lichter.append(_lampe)


func zug(delta: float, _ziel: Spieler) -> void:
	if _treiben_rest > 0.0:
		_treiben_rest -= delta
		if _treiben_rest <= 0.0:
			_loslassen(1.0)
	_bis_treiben -= delta
	if _bis_treiben <= 0.0 and zombie.zustand == Zombie.Zustand.JAGEN:
		antreiben()


## Alle Zombies im Umkreis laufen schneller. Gibt zurück, wie viele es trifft.
func antreiben() -> int:
	getrieben += 1
	_bis_treiben = randf_range(TREIBEN_PAUSE.x, TREIBEN_PAUSE.y)
	_treiben_rest = TREIBEN_DAUER
	zombie._spiele("Idle_Attack", 0.8)
	bruellen(3.0)
	Bossverhalten.ring(zombie.get_parent(), zombie.global_position, farbe(), TREIBEN_WEITE, 0.7)
	for z in zombie.get_tree().get_nodes_in_group(Tarnung.GRUPPE_HOERER):
		var anderer := z as Zombie
		if anderer == null or anderer == zombie or anderer.ist_tot() or anderer.boss or anderer.lauert:
			continue
		if anderer.global_position.distance_to(zombie.global_position) < TREIBEN_WEITE and not treibt.has(anderer):
			anderer.bremse = TREIBEN_TEMPO
			treibt.append(anderer)
	return treibt.size()


func _loslassen(auf: float) -> void:
	for z in treibt:
		if is_instance_valid(z) and not z.ist_tot() and is_equal_approx(z.bremse, TREIBEN_TEMPO):
			z.bremse = auf
	treibt.clear()


func _gestorben(z: Zombie, zone: StringName) -> void:
	super._gestorben(z, zone)
	var gestockt: Array[Zombie] = []
	for g in treibt:
		if is_instance_valid(g) and not g.ist_tot():
			gestockt.append(g)
	_loslassen(STOCKEN)
	# nach kurzer Zeit laufen sie wieder wie zuvor (Timer am Baum: Das Verhalten stirbt mit dem Boss)
	var baum := zombie.get_tree()
	if baum != null and not gestockt.is_empty():
		var kennungen: Array[int] = []
		for g in gestockt:
			kennungen.append(g.get_instance_id())
		baum.create_timer(STOCKEN_DAUER).timeout.connect(Schichtfuehrer._weiter.bind(kennungen))


static func _weiter(kennungen: Array[int]) -> void:
	for k in kennungen:
		var z := instance_from_id(k) as Zombie
		if z != null and is_instance_valid(z) and not z.ist_tot() and is_equal_approx(z.bremse, STOCKEN):
			z.bremse = 1.0
