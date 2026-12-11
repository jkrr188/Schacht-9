class_name Akkuanzeige
extends Control
## Anzeige der Kopflampe im HUD (Geisterschicht), rechts unten über den Granaten: zehn Zellen Akku, Ladestand und die
## Taste. Rot, wenn der Akku schwach ist; beim Kurbeln laufen die Zellen auf.

const ZELLEN := 10
const ZELLE := Vector2(16, 22)
const LUECKE := 4.0
const WARM := Color(1.0, 0.9, 0.7)
const ROT := Color(1.0, 0.3, 0.2)
const AUS := Color(0.6, 0.6, 0.6)

var lampe: Kopflampe
var _text: Label
var _zeit := 0.0


func verbinden(l: Kopflampe) -> void:
	lampe = l


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	offset_left = -560
	offset_right = -44
	offset_top = -262
	offset_bottom = -222
	_text = Label.new()
	_text.add_theme_font_size_override("font_size", 17)
	_text.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_text.add_theme_constant_override("outline_size", 4)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_text.offset_right = -(ZELLEN * (ZELLE.x + LUECKE) + 14.0)
	_text.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_text.offset_top = 8
	add_child(_text)


func _process(delta: float) -> void:
	_zeit += delta
	if not is_instance_valid(lampe):
		return
	var teile := PackedStringArray([tr("Kopflampe")])
	if lampe.kurbelt:
		teile.append(tr("kurbeln"))
	elif lampe.akku <= 0.0:
		teile.append(Steuerung.tasten_einsetzen(tr("leer · {lampe} halten")))
	else:
		teile.append(Steuerung.taste("lampe"))
	teile.append("%d %%" % roundi(lampe.akku))
	_text.text = "  ·  ".join(teile)
	_text.modulate = _farbe()
	queue_redraw()


func _farbe() -> Color:
	if lampe.akku < Geisterschicht.SCHWACH:
		return ROT.lerp(WARM, 0.5 + 0.5 * sin(_zeit * 6.0)) if lampe.an else ROT
	return WARM if lampe.an else AUS


func _draw() -> void:
	if not is_instance_valid(lampe):
		return
	var voll := lampe.akku / Geisterschicht.AKKU_VOLL * ZELLEN
	var farbe := _farbe()
	var x0 := size.x - ZELLEN * (ZELLE.x + LUECKE)
	for i in ZELLEN:
		var r := Rect2(Vector2(x0 + i * (ZELLE.x + LUECKE), 8), ZELLE)
		draw_rect(r.grow(2.0), Color(0, 0, 0, 0.55))
		var anteil := clampf(voll - i, 0.0, 1.0)
		if lampe.kurbelt and fposmod(_zeit * 8.0, ZELLEN) >= i and fposmod(_zeit * 8.0, ZELLEN) < i + 1:
			anteil = maxf(anteil, 0.6)   # beim Kurbeln läuft ein Licht über die Zellen
		draw_rect(r, Color(farbe, 0.12))
		if anteil > 0.0:
			draw_rect(Rect2(r.position + Vector2(0, r.size.y * (1.0 - anteil)), Vector2(r.size.x, r.size.y * anteil)), Color(farbe, 0.85))
