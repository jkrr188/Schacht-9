class_name Notizblatt
extends CanvasLayer
## Ein gefundener Zettel auf dem Schirm: Papier am unteren Bildrand mit Überschrift und Text. Das Spiel läuft weiter,
## die Maus bleibt gefangen; das Blatt blendet nach einer Lesezeit von selbst aus oder weicht dem nächsten Zettel.

static var _offen: Notizblatt

var _platte: PanelContainer


## Zeigt den Zettel (Texte deutsch, werden hier übersetzt). zaehler z. B. „3 von 9“, leer = ohne.
static func zeigen(welt: Node, titel: String, text: String, zaehler := "") -> Notizblatt:
	if is_instance_valid(_offen):
		_offen.queue_free()
	var blatt := Notizblatt.new()
	welt.add_child(blatt)
	blatt._bauen(titel, text, zaehler)
	_offen = blatt
	return blatt


func _bauen(titel: String, text: String, zaehler: String) -> void:
	layer = 6
	var m := UiStil.masstab(get_viewport())
	var unten := MarginContainer.new()
	unten.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	unten.mouse_filter = Control.MOUSE_FILTER_IGNORE
	unten.add_theme_constant_override("margin_bottom", int(150 * m))
	add_child(unten)
	_platte = PanelContainer.new()
	_platte.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_platte.size_flags_vertical = Control.SIZE_SHRINK_END
	_platte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var papier := StyleBoxFlat.new()
	papier.bg_color = Color(0.8, 0.76, 0.64, 0.95)
	papier.border_color = Color(0.45, 0.4, 0.3)
	papier.set_border_width_all(int(2 * m))
	papier.set_content_margin_all(18 * m)
	papier.shadow_color = Color(0, 0, 0, 0.5)
	papier.shadow_size = int(10 * m)
	_platte.add_theme_stylebox_override("panel", papier)
	unten.add_child(_platte)
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", int(8 * m))
	spalte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_platte.add_child(spalte)
	var kopf := HBoxContainer.new()
	kopf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spalte.add_child(kopf)
	var ueber := UiStil.text(titel, int(20 * m), Color(0.25, 0.08, 0.05))
	ueber.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kopf.add_child(ueber)
	if zaehler != "":
		var z := UiStil.text(zaehler, int(15 * m), Color(0.3, 0.26, 0.2, 0.8))
		z.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		kopf.add_child(z)
	var inhalt := UiStil.text(text, int(17 * m), Color(0.12, 0.1, 0.09))
	inhalt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	inhalt.custom_minimum_size = Vector2(620 * m, 0)
	spalte.add_child(inhalt)
	_platte.modulate.a = 0.0
	var dauer := clampf(3.5 + tr(text).length() / 16.0, 5.0, 16.0)
	var t := create_tween()
	t.tween_property(_platte, "modulate:a", 1.0, 0.25)
	t.tween_interval(dauer)
	t.tween_property(_platte, "modulate:a", 0.0, 0.8)
	t.tween_callback(queue_free)
