class_name Notiz
extends Node3D
## Ein Zettel der letzten Schicht: liegt oder hängt in der Map, E liest ihn (ui/notizblatt.gd). Das erste Lesen zählt
## für den Satz „Notizen“ der Sammlung.

var titel := ""
var text := ""
var gelesen := false
var bunker: Node3D
var punkt: Kaufpunkt


## Das Blatt liegt flach auf y = 0, die Schrift nach oben; zum Aufhängen dreht der Aufrufer den Node.
func bauen(b: Node3D, ebene: int, titel_: String, text_: String) -> Notiz:
	bunker = b
	titel = titel_
	text = text_
	var papier := StandardMaterial3D.new()
	papier.albedo_color = Color(0.86, 0.82, 0.68)
	papier.roughness = 0.9
	papier.emission_enabled = true
	papier.emission = Color(0.86, 0.82, 0.68)
	papier.emission_energy_multiplier = 0.22   # im Dunkeln gerade noch zu finden
	Geheimtuer._teil(self, Vector3(0, 0.003, 0), Vector3(0.21, 0.006, 0.29), papier, ebene, false)
	var tinte := Stoffe.farbe(Color(0.12, 0.12, 0.2), 0.9)
	for i in 6:
		Geheimtuer._teil(self, Vector3(-0.012 * (i % 2), 0.007, -0.1 + i * 0.036), Vector3(0.15 - 0.03 * (i % 3), 0.001, 0.008), tinte, ebene, false)
	punkt = Kaufpunkt.new()
	punkt.einrichten("Notiz lesen", 0, null, 2.2)
	punkt.position = Vector3(0, 0.05, 0)
	punkt.benutzt.connect(lesen)
	add_child(punkt)
	return self


func lesen(_sp: Spieler = null) -> void:
	var sammlung: Sammlung = bunker.get("sammlung") if is_instance_valid(bunker) else null
	if not gelesen:
		gelesen = true
		if sammlung:
			sammlung.gefunden("notizen")
	var zaehler := ""
	if sammlung and sammlung.gesamt("notizen") > 0:
		zaehler = "%d / %d" % [sammlung.stand("notizen"), sammlung.gesamt("notizen")]
	if is_inside_tree():
		Notizblatt.zeigen(bunker, titel, text, zaehler)
		Effekte.klang_bei(bunker, Kleinklang.papier(), global_position, -8.0)
