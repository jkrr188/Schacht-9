class_name Spaehschirm
extends Node3D
## Kleiner Schirm neben einem Ausgang, der nicht direkt nach draußen führt (Schwarzmarkt): zeigt von oben, was am
## Ankunftsort wartet. Mitte = wo man ankommt, Punkte = Zombies, Norden oben. Zeichnet in eine kleine 2D-Ansicht,
## die nur neu gerendert wird, wenn sie gezählt hat. Lokal +Z zeigt zum Betrachter.

const PIXEL := Vector2i(128, 96)

var bunker: Node3D
var mitte := Vector3.ZERO
var titel := ""
var punkte: Array[Vector2] = []    ## zuletzt gezeigte Zombies (-1..1)

var _ansicht: SubViewport
var _bild: Control
var _takt := 0.0
var _puls := 0


func bauen(b: Node3D, ziel: Vector3, name_ziel: String, ebene: int, breite := 0.56) -> Spaehschirm:
	bunker = b
	mitte = ziel
	titel = name_ziel
	var hoehe := breite * PIXEL.y / PIXEL.x
	var rahmen := Stoffe.metall(Color(0.1, 0.11, 0.11), 0.55, 0.8)
	Geheimtuer._teil(self, Vector3(0, 0, -0.04), Vector3(breite + 0.08, hoehe + 0.08, 0.07), rahmen, ebene, false)
	_ansicht = SubViewport.new()
	_ansicht.size = PIXEL
	_ansicht.disable_3d = true
	_ansicht.transparent_bg = false
	_ansicht.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_ansicht)
	_bild = Control.new()
	_bild.size = Vector2(PIXEL)
	_bild.draw.connect(_zeichnen)
	_ansicht.add_child(_bild)
	var schirm := Sprite3D.new()
	schirm.texture = _ansicht.get_texture()
	schirm.pixel_size = breite / PIXEL.x
	schirm.position = Vector3(0, 0, 0.002)
	schirm.shaded = false
	schirm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	schirm.layers = ebene
	schirm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(schirm)
	var schrift := Label3D.new()
	schrift.text = "%s · %s" % [tr("SPÄHER"), tr(name_ziel).to_upper()]
	schrift.font_size = 40
	schrift.pixel_size = 0.0028
	schrift.position = Vector3(0, -hoehe / 2.0 - 0.06, 0.01)
	schrift.layers = ebene
	Schilder.gestalten(schrift, "druck", Color(0.6, 0.95, 0.88))
	add_child(schrift)
	return self


func _process(delta: float) -> void:
	_takt -= delta
	if _takt > 0.0:
		return
	_takt = Schleusen.LAMPE_TAKT * 2.0
	for sp in Wetterlampe.spieler_von(bunker):
		if sp.global_position.distance_to(global_position) < Schleusen.LAMPE_WACH:
			neu_zeigen()
			return


func neu_zeigen() -> void:
	punkte.clear()
	var regie: Node = bunker.get("regie") if is_instance_valid(bunker) else null
	if regie:
		for z: Zombie in regie.lebend:
			if is_instance_valid(z) and not z.ist_tot():
				var p := Schleusen.schirm_punkt(z.global_position, mitte)
				if p != Vector2.INF:
					punkte.append(p)
	_puls += 1
	_bild.queue_redraw()
	_ansicht.render_target_update_mode = SubViewport.UPDATE_ONCE


func _zeichnen() -> void:
	var g := Vector2(PIXEL)
	var m := g / 2.0
	var r := g.y * 0.46
	var gruen := Color(0.3, 1.0, 0.75)
	_bild.draw_rect(Rect2(Vector2.ZERO, g), Color(0.02, 0.06, 0.05))
	for k in [1.0, 0.66, 0.33]:
		_bild.draw_arc(m, r * k, 0.0, TAU, 32, gruen * Color(1, 1, 1, 0.28), 1.0)
	_bild.draw_line(m - Vector2(r, 0), m + Vector2(r, 0), gruen * Color(1, 1, 1, 0.18))
	_bild.draw_line(m - Vector2(0, r), m + Vector2(0, r), gruen * Color(1, 1, 1, 0.18))
	# Ankunftsort: kleines Kreuz; Sperrkreis des Druckstoßes als Ring
	_bild.draw_arc(m, r * Schleusen.ANKUNFT_WEITE / Schleusen.SCHIRM_WEITE, 0.0, TAU, 24, gruen * Color(1, 1, 1, 0.6), 1.0)
	_bild.draw_rect(Rect2(m - Vector2(2, 2), Vector2(4, 4)), gruen)
	var farbe := Schleusen.farbe(punkte.size())
	for p in punkte:
		var gross := 3.0 if _puls % 2 == 0 else 2.5
		_bild.draw_rect(Rect2(m + p * r - Vector2(gross, gross) / 2.0, Vector2(gross, gross)), farbe)
