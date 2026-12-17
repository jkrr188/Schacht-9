class_name Kartenbild
extends Node
## Die Bildseiten der 52 Spielkarten als ein Bild (13 × 4 Felder), einmal gezeichnet mit denselben Bildern wie die Menüs
## (marktbilder.gd, spielkarte: Augen, Bildkarten, Index in beiden Ecken). Jede Karte am Tisch bekommt ein Material mit
## ihrem Ausschnitt (zwischengespeichert). Hängt als Kind am Bunker (SubViewport braucht den Baum) und wird nur einmal
## gerendert; danach (mit Bildschirm) wird daraus ein Bild mit Mipmaps, damit die Karten auf dem Filz auch von weitem und
## schräg ruhig und lesbar bleiben, und der SubViewport geht wieder.

const Bilder := preload("res://maps/bunker/markt/marktbilder.gd")
const FELD := Vector2i(160, 224)
const NAME := "Kartenbild"
const KARTE := Vector2(0.0606, 0.0852)   ## Bildseite einer Karte (m), Modell saal_karte
## Farben in Poker (♠ ♥ ♦ ♣) → Zeichen in marktbilder (0 Herz, 1 Karo, 2 Pik, 3 Kreuz)
const FARBE_BILD := [2, 0, 1, 3]

var _blick: SubViewport
var _bild: Texture2D                     ## erst die Textur des SubViewports, nach dem ersten Bild die mit Mipmaps
var _materialien := {}
var _bilder := 0


static func von(baum_knoten: Node) -> Kartenbild:
	var wurzel := baum_knoten
	var b := wurzel.get_node_or_null(NAME) as Kartenbild
	if b == null:
		b = Kartenbild.new()
		b.name = NAME
		wurzel.add_child(b)
		b._zeichnen()
	return b


## Eine Spielkarte (Modell saal_karte), die Bildseite (+y, Kopf der Karte nach −z) aus dem Kartenbild.
static func karte(bunker: Node, k: int, ebene: int, hell := false) -> Node3D:
	var n := Node3D.new()
	n.add_child(Requisit.teil("saal_karte", {}, ebene))
	var bild := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = KARTE
	q.orientation = PlaneMesh.FACE_Y
	bild.mesh = q
	bild.material_override = von(bunker).material(k, hell)
	bild.layers = ebene
	bild.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bild.position.y = 0.00105
	n.add_child(bild)
	n.set_meta("karte", k)
	return n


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
	_bild = _blick.get_texture()
	if DisplayServer.get_name() != "headless":
		RenderingServer.frame_post_draw.connect(_nach_bild)


## Nach dem zweiten fertigen Bild ist der SubViewport sicher gerendert: Bild mit Mipmaps an alle Materialien.
func _nach_bild() -> void:
	_bilder += 1
	if _bilder < 2:
		return
	RenderingServer.frame_post_draw.disconnect(_nach_bild)
	var img := _blick.get_texture().get_image() if is_instance_valid(_blick) else null
	if img == null or img.is_empty():
		return
	img.generate_mipmaps()
	_bild = ImageTexture.create_from_image(img)
	for m: StandardMaterial3D in _materialien.values():
		m.albedo_texture = _bild
	_blick.queue_free()
	_blick = null


func _exit_tree() -> void:
	if RenderingServer.frame_post_draw.is_connected(_nach_bild):
		RenderingServer.frame_post_draw.disconnect(_nach_bild)


## Material der Bildseite einer Karte (Poker: 0 … 51). hell: für Karten in der Hand an der Kamera, wo kein Tischlicht
## hinfällt (ohne Schattierung, fast weiß).
func material(karte_: int, hell := false) -> StandardMaterial3D:
	var schluessel := karte_ + (100 if hell else 0)
	if _materialien.has(schluessel):
		return _materialien[schluessel]
	var m := StandardMaterial3D.new()
	m.albedo_texture = _bild
	m.roughness = 0.85
	m.metallic_specular = 0.25
	m.albedo_color = Color(0.55, 0.54, 0.52)   # liegt immer unter einem starken Tischstrahler, sonst ausgebrannt
	if hell:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.95, 0.93, 0.89)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.uv1_scale = Vector3(1.0 / 13.0, 1.0 / 4.0, 1.0)
	m.uv1_offset = Vector3(float(Poker.rang(karte_)) / 13.0, float(Poker.farbe(karte_)) / 4.0, 0.0)
	_materialien[schluessel] = m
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
