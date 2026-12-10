class_name Lichtschalter
extends Node3D
## Lichtschalter an der Wand: E schaltet die Deckenlampen des Bereichs aus und wieder an. Im Dunkeln sehen Zombies
## den Spieler schlechter (Tarnung); Notlampen und Geräte leuchten weiter. Ohne Strom tut sich nichts.

var bunker: Node3D
var ebene_bereich := 0
var etage := 0
var an := true
var punkt: Kaufpunkt

var _wippe: MeshInstance3D
var _lampe: StandardMaterial3D


## Hängt mit dem Rücken an der Wand (z = 0), zeigt nach +z. bereich_ebene = Render-Ebene des Bereichs.
func bauen(b: Node3D, bereich_ebene: int, etage_: int, ebene: int) -> Lichtschalter:
	bunker = b
	ebene_bereich = bereich_ebene
	etage = etage_
	Geheimtuer._teil(self, Vector3(0, 0, 0.02), Vector3(0.16, 0.22, 0.04), Stoffe.metall(Color(0.3, 0.32, 0.31), 0.5, 0.7), ebene, false)
	_wippe = Geheimtuer._teil(self, Vector3(0, -0.01, 0.05), Vector3(0.06, 0.1, 0.03), Stoffe.farbe(Color(0.8, 0.78, 0.7), 0.5), ebene, false)
	_wippe.rotation_degrees.x = -14.0
	_lampe = Stoffe.leucht(Color(0.3, 1.0, 0.45), 1.6).duplicate()
	Geheimtuer._teil(self, Vector3(0, 0.08, 0.042), Vector3(0.03, 0.02, 0.008), _lampe, ebene, false)
	punkt = Kaufpunkt.new()
	punkt.einrichten("Licht ausschalten", 0, null, 2.2)
	punkt.position = Vector3(0, 0, 0.25)
	punkt.pruefung = _pruefen
	punkt.benutzt.connect(schalten)
	add_child(punkt)
	return self


func _pruefen(_sp: Spieler) -> String:
	var licht: Beleuchtung = bunker.get("licht") if is_instance_valid(bunker) else null
	return "" if licht and licht.strom else "Kein Strom"


func schalten(_sp: Spieler = null) -> void:
	var licht: Beleuchtung = bunker.get("licht")
	if licht == null:
		return
	an = not an
	var h := BunkerPlan.ETAGE_HOEHE
	licht.schalten(ebene_bereich, etage * h - 1.0, (etage + 1) * h - 1.0, an)
	punkt.text = "Licht ausschalten" if an else "Licht einschalten"
	_wippe.rotation_degrees.x = -14.0 if an else 14.0
	var farbe := Color(0.3, 1.0, 0.45) if an else Color(1.0, 0.3, 0.15)
	_lampe.albedo_color = farbe
	_lampe.emission = farbe
	if is_inside_tree():
		Effekte.klang_bei(bunker, Kleinklang.knack(), global_position, -4.0, 0.8)
