class_name Dosenautomat
extends Node3D
## Bedienung für den Getränkeautomaten der Kantine: E wirft für ein paar Punkte eine Dose ins Ausgabefach. Die Dose
## rollt heraus und ist danach Kleinkram wie jede andere (Schiessding). Nach ein paar Dosen ist der Automat leer.

const PREIS := 25
const VORRAT := 8

var bunker: Node3D
var ebene := 1
var rest := VORRAT
var punkt: Kaufpunkt


## Sitzt am Ausgabefach, +z zeigt aus dem Automaten heraus.
func bauen(b: Node3D, ebene_: int) -> Dosenautomat:
	bunker = b
	ebene = ebene_
	punkt = Kaufpunkt.new()
	punkt.einrichten("Dose ziehen", PREIS, b.get("konto"), 2.2)
	punkt.position = Vector3(0, 0.7, 0.15)
	punkt.pruefung = _pruefen
	punkt.benutzt.connect(ziehen)
	add_child(punkt)
	return self


func _pruefen(_sp: Spieler) -> String:
	return "" if rest > 0 else "Automat ist leer"


func ziehen(_sp: Spieler = null) -> Schiessding:
	rest -= 1
	var dose := Schiessding.neu(bunker, "dose", global_position + global_basis.z * 0.12, ebene, VORRAT - rest)
	dose.aufwecken()
	dose.linear_velocity = global_basis.z * 1.6 + Vector3(0, 0.6, 0)
	dose.angular_velocity = Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
	Effekte.klang_bei(bunker, Kleinklang.blech(), global_position, -8.0, 0.8)
	return dose
