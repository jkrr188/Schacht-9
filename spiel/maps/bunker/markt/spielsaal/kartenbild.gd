class_name Kartenbild
extends Node
## Die Bildseiten der 52 Spielkarten als ein Bild (13 × 4 Felder), einmal gezeichnet mit denselben Bildern wie die Menüs
## (marktbilder.gd, spielkarte). Jede Karte am Tisch bekommt ein Material mit ihrem Ausschnitt (zwischengespeichert).
## Hängt als Kind am Bunker (SubViewport braucht den Baum) und wird nur einmal gerendert.

const Bilder := preload("res://maps/bunker/markt/marktbilder.gd")
const FELD := Vector2i(128, 180)
const NAME := "Kartenbild"
## Farben in Poker (♠ ♥ ♦ ♣) → Zeichen in marktbilder (0 Herz, 1 Karo, 2 Pik, 3 Kreuz)
const FARBE_BILD := [2, 0, 1, 3]

var _blick: SubViewport
var _materialien := {}


static func von(baum_knoten: Node) -> Kartenbild:
	var wurzel := baum_knoten
	var b := wurzel.get_node_or_null(NAME) as Kartenbild
	if b == null:
		b = Kartenbild.new()
		b.name = NAME
		wurzel.add_child(b)
		b._zeichnen()
	return b


func _zeichnen() -> void:
	_blick = SubViewport.new()
	_blick.size = Vector2i(FELD.x * 13, FELD.y * 4)
	_blick.transparent_bg = true
	_blick.disable_3d = true
	_blick.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_blick)
	var flaeche := Blatt.new()
	flaeche.size = Vector2(_blick.size)
	_blick.add_child(flaeche)


## Material der Bildseite einer Karte (Poker: 0 … 51).
func material(karte: int) -> StandardMaterial3D:
	if _materialien.has(karte):
		return _materialien[karte]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _blick.get_texture()
	m.roughness = 0.55
	m.albedo_color = Color(0.86, 0.85, 0.82)   # unter dem Tischstrahler sonst ausgebrannt
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	m.uv1_scale = Vector3(1.0 / 13.0, 1.0 / 4.0, 1.0)
	m.uv1_offset = Vector3(float(Poker.rang(karte)) / 13.0, float(Poker.farbe(karte)) / 4.0, 0.0)
	_materialien[karte] = m
	return m


## Zeichnet alle Karten nebeneinander: Spalte = Rang (Zwei … Ass), Zeile = Farbe (♠ ♥ ♦ ♣).
class Blatt extends Control:
	func _draw() -> void:
		var schrift := Schilder.schrift("druck")
		for f in 4:
			for r in 13:
				var feld := Rect2(Vector2(r * FELD.x, f * FELD.y), Vector2(FELD)).grow(-3)
				var rang := 1 if r == 12 else r + 2
				Bilder.spielkarte(self, feld, rang, FARBE_BILD[f], schrift)
