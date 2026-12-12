class_name Fahranzeige
extends CanvasLayer
## Anzeige für alle, die mitfahren (Grubenbahn, Seilbahn): unten in der Mitte der Platz, der Fahrhebel mit seinen
## Rasten, das Tempo und die Tasten. Am Bordgeschütz dazu die Hitze. Unsichtbar, solange niemand mitfährt.
## Tasten stehen nie fest im Text (Steuerung.taste), der Text folgt Gerät und Belegung.

const FARBE := Color(0.95, 0.9, 0.78)
const FARBE_AN := Color(1.0, 0.78, 0.3)
const FARBE_HEISS := Color(1.0, 0.35, 0.2)

var bahn: Grubenbahn
var _kasten: Control
var _titel: Label
var _hebel: Control
var _tempo: Label
var _stufe: Label
var _tasten: Label
var _grund: Label
var _hitze := -1.0
var _raste := 0
var _text_stand := -1
var _platz_art := -1
var _fern := false


func verbinden_bahn(b: Grubenbahn) -> void:
	bahn = b


func _ready() -> void:
	layer = 3
	_kasten = Control.new()
	_kasten.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_kasten.offset_left = -420
	_kasten.offset_right = 420
	_kasten.offset_top = -262
	_kasten.offset_bottom = -150
	_kasten.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kasten.visible = false
	add_child(_kasten)
	_titel = _label(22, 0.0)
	_hebel = Control.new()
	_hebel.position = Vector2(420 - 175, 34)
	_hebel.size = Vector2(350, 30)
	_hebel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hebel.draw.connect(_zeichne_hebel)
	_kasten.add_child(_hebel)
	_tempo = _label(20, 30.0)
	_tempo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tempo.offset_right = -96
	_stufe = _label(20, 30.0)
	_stufe.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_stufe.offset_right = -(840 - 233)   # links neben dem Hebel
	_tasten = _label(18, 76.0)
	_tasten.modulate = Color(1, 1, 1, 0.8)
	_grund = _label(20, -32.0)
	_grund.add_theme_color_override("font_color", FARBE_HEISS)
	_grund.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED


func _label(groesse: int, oben: float) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", groesse)
	l.add_theme_color_override("font_color", FARBE)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = oben
	l.offset_bottom = oben + 30.0
	_kasten.add_child(l)
	return l


func _process(_delta: float) -> void:
	if bahn == null or not is_instance_valid(bahn) or bahn.bunker == null:
		return
	var sp := bahn.bunker.spieler
	var platz := bahn.platz_von(sp) if sp != null and is_instance_valid(sp) else null
	_kasten.visible = platz != null and not sp.tot
	if not _kasten.visible:
		_platz_art = -1
		return
	var art := 0 if platz == bahn.fahrer else 1
	var am_geschuetz := art == 1 and bahn.geschuetz != null
	var fern := art == 1 and bahn.fernhebel()
	if art != _platz_art or fern != _fern or _text_stand != Steuerung.tasten_stand:
		_platz_art = art
		_fern = fern
		_text_stand = Steuerung.tasten_stand
		_titel.text = "%s · %s" % [tr("GRUBENBAHN"), tr(platz.titel)]
		var teile: Array[String] = []
		if art == 0:
			teile.append("%s / %s  %s" % [Steuerung.taste("vor"), Steuerung.taste("zurueck"), tr("Fahrstufe")])
		elif fern:
			teile.append("%s / %s  %s" % [Steuerung.taste("vor"), Steuerung.taste("zurueck"), tr("Fernhebel")])
		teile.append("%s / %s  %s" % [Steuerung.taste("links"), Steuerung.taste("rechts"), tr("Platz wechseln")])
		teile.append("%s  %s" % [Steuerung.taste("springen"), tr("absteigen")])
		_tasten.text = "   ·   ".join(teile)
	_tempo.text = "%d km/h" % int(roundf(absf(bahn.tempo) * 3.6))
	var stufe := tr(Bahnwerte.stufe_name(bahn.hebel))
	if bahn.netz != null and bahn.netz.zahnstange(bahn.gleis, bahn.s):
		stufe += " · " + tr("Zahnrad")
	_stufe.text = stufe
	_grund.text = tr(bahn.halt_grund) if bahn.halt_grund != "" else ""
	var hitze := bahn.geschuetz.hitze if am_geschuetz else -1.0
	if bahn.hebel != _raste or not is_equal_approx(hitze, _hitze):
		_raste = bahn.hebel
		_hitze = hitze
		_hebel.queue_redraw()


## Fahrhebel als Leiste mit seinen Rasten (links zurück, Mitte Halt, rechts vor; je Fahrstufe ein Pfeil mehr); am
## Geschütz darunter die Hitze.
func _zeichne_hebel() -> void:
	var breite := 32.0
	var mitte := _hebel.size.x / 2.0
	for i in range(-Bahnwerte.RASTEN, Bahnwerte.RASTEN + 1):
		var x := mitte + i * (breite + 6.0) - breite / 2.0
		var an := i == _raste
		var farbe := FARBE_AN if an else Color(FARBE, 0.28)
		if an:
			_hebel.draw_rect(Rect2(x, 4, breite, 12), farbe, true)
		else:
			_hebel.draw_rect(Rect2(x, 4, breite, 12), farbe, false, 2.0)
		if i == 0:
			_hebel.draw_rect(Rect2(x + breite / 2.0 - 3, 7, 6, 6), farbe, true)
		else:
			# Pfeilspitzen: eine je Fahrstufe (eine = Schritt, vier = volle Fahrt)
			for k in absi(i):
				var px := x + breite / 2.0 + (k - (absi(i) - 1) / 2.0) * 7.0
				var r := 3.0 * signf(i)
				_hebel.draw_colored_polygon(PackedVector2Array([Vector2(px - r, 6), Vector2(px + r, 10), Vector2(px - r, 14)]),
					Color(0, 0, 0, 0.75) if an else farbe)
	if _hitze >= 0.0:
		var voll := _hebel.size.x - 40.0
		_hebel.draw_rect(Rect2(20, 22, voll, 5), Color(FARBE, 0.25), true)
		_hebel.draw_rect(Rect2(20, 22, voll * clampf(_hitze, 0.0, 1.0), 5), FARBE_AN.lerp(FARBE_HEISS, smoothstep(0.5, 1.0, _hitze)), true)
