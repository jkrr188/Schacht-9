class_name Befehlstafel
extends Node3D
## Tafel des Schichtbefehls im Bahnhof (Akte.BEFEHLE, bunker.anker.befehlstafel): Kopf mit Lichtleiste in der Farbe des
## Befehls, darunter Titel, Segen und Fluch. Der Schichtwechsel ruft zeigen(befehl) beim Start der Partie.

const FARBEN := {"grubenbrand": Color(1.0, 0.36, 0.1), "kristallflut": Color(0.66, 0.4, 1.0), "stromsperre": Color(0.4, 0.75, 1.0),
	"akkord": Color(1.0, 0.72, 0.28), "schmelze": Color(1.0, 0.5, 0.16), "sonderschicht": Color(0.27, 0.92, 0.85),
	"wechselschicht": Color(0.5, 0.95, 0.55), "albtraum": Color(0.95, 0.16, 0.2)}

var kopf: Label3D
var titel: Label3D
var segen: Label3D
var fluch: Label3D
var licht_stoff: StandardMaterial3D
var schein: Light3D


func zeigen(befehl: String) -> void:
	var b: Dictionary = Akte.BEFEHLE.get(befehl, {})
	var farbe: Color = FARBEN.get(befehl, Color(1.0, 0.62, 0.22))
	kopf.text = Sprache.t("SCHICHTBEFEHL")
	titel.text = Sprache.t(String(b.get("titel", "Regelschicht"))).to_upper()
	titel.modulate = farbe.lightened(0.25)
	segen.text = "+  " + Sprache.t(String(b.get("segen", "")))
	fluch.text = "−  " + Sprache.t(String(b.get("fluch", "")))
	if licht_stoff:
		licht_stoff.emission = farbe
		licht_stoff.albedo_color = farbe
	if schein:
		schein.light_color = farbe
