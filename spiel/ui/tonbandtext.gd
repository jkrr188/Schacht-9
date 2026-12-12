class_name Tonbandtext
extends Control
## Untertitel der Tonbänder (Geheimquest, quest/tonband.gd): unten in der Mitte der Titel des Bands und die Zeile, die
## gerade läuft. Jede Zeile blendet ein, steht so lange, wie man zum Lesen braucht, und blendet aus.

var _titel: Label
var _zeile: Label
var _lauf: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titel = _label(15, Color(1.0, 0.78, 0.4, 0.9), -206.0)
	_zeile = _label(21, Color(0.93, 0.9, 0.82), -180.0)
	_zeile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_zeile.offset_bottom = -110.0
	modulate.a = 0.0
	visible = false


func _label(groesse: int, farbe: Color, oben: float) -> Label:
	var l := Label.new()
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # schon übersetzt (das Questwerk setzt die Zahlen ein)
	l.add_theme_font_size_override("font_size", groesse)
	l.add_theme_color_override("font_color", farbe)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 5)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	l.offset_left = -430
	l.offset_right = 430
	l.offset_top = oben
	l.offset_bottom = oben + 26
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


## Zeigt eine Zeile für dauer Sekunden.
func zeigen(titel: String, text: String, dauer: float) -> void:
	_titel.text = titel
	_zeile.text = "„%s“" % text
	visible = true
	if _lauf:
		_lauf.kill()
	_lauf = create_tween()
	_lauf.tween_property(self, "modulate:a", 1.0, 0.25)
	_lauf.tween_interval(maxf(dauer - 0.5, 0.2))
	_lauf.tween_property(self, "modulate:a", 0.0, 0.5)
	_lauf.tween_callback(hide)


func text() -> String:
	return _zeile.text if visible else ""


func aus() -> void:
	if _lauf:
		_lauf.kill()
	modulate.a = 0.0
	visible = false
