class_name Dosenautomat
extends Node3D
## Bedienung für den Getränkeautomaten der Kantine: E wirft für ein paar Punkte eine Dose ins Ausgabefach. Die Dose
## rollt heraus und ist danach Kleinkram wie jede andere (Schiessding). Nach ein paar Dosen ist der Automat leer.

const DAUER := 12.0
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
	_anzeige()
	punkt.pruefung = _pruefen
	punkt.benutzt.connect(ziehen)
	add_child(punkt)
	return self


func _anzeige() -> void:
	var text := "Sprint +%d%% · %d s · %d left" if Sprache.englisch() else "Sprint +%d%% · %d s · noch %d"
	punkt.text = text % [roundi((Anzug.SCHUB-1.0)*100), int(DAUER), rest]


func _pruefen(sp: Spieler) -> String:
	if rest > 0 and sp != null and sp.schub_bis > sp.tarnung.uhr:
		return "Sprint boost active" if Sprache.englisch() else "Sprintschub aktiv"
	return "" if rest > 0 else "Automat ist leer"


func ziehen(sp: Spieler = null) -> Schiessding:
	if _pruefen(sp) != "":
		return null
	rest -= 1
	_anzeige()
	if sp != null:
		sp.schub_bis = sp.tarnung.uhr + DAUER
		if bunker.hud:
			var text := "Sprint boost · %d s" if Sprache.englisch() else "Sprintschub · %d s"
			bunker.hud.ansage(text % int(DAUER),Color("ffbb65"))
	var dose := Schiessding.neu(bunker, "dose", global_position + global_basis.z * 0.12, ebene, VORRAT - rest)
	dose.aufwecken()
	dose.linear_velocity = global_basis.z * 1.6 + Vector3(0, 0.6, 0)
	dose.angular_velocity = Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))
	Effekte.klang_bei(bunker, Kleinklang.blech(), global_position, -8.0, 0.8)
	return dose
