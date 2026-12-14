class_name Mutationswahl
extends CanvasLayer
## Wahl der Mutation an der Resonanzkammer (Waffenleiter Stufe III, VI, IX): drei Karten nebeneinander, eine nimmt man
## mit Klick, 1/2/3 oder am Gamepad (Steuerkreuz, A). B bzw. Esc schließt ohne Kauf. Das Spiel läuft weiter;
## beim Schließen fängt der Spieler die Maus wieder. Vorläufig, bis das Mutationspult im Rüstwerk steht.

signal gewaehlt(mutation: String)

const KNOCHEN := Color(0.9, 0.86, 0.76)

static var offen: Mutationswahl     ## das Menü, das gerade offen ist (höchstens eins)

var platz := 0
var stufe := 3
var farbe := Color.WHITE
var wahl: Array[String] = []
var knoepfe: Array[Button] = []
var _fertig := false


func zeigen(p: int, s: int, f: Color) -> Mutationswahl:
	platz = p
	stufe = s
	farbe = f
	wahl = Waffenleiter.wahl(p)
	return self


func _ready() -> void:
	if offen != null and is_instance_valid(offen):
		offen.schliessen()
	offen = self
	layer = 5
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var grund := ColorRect.new()
	grund.color = Color(0.02, 0.02, 0.025, 0.72)
	grund.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grund.mouse_filter = Control.MOUSE_FILTER_STOP   # Klicks daneben fangen nicht die Maus
	add_child(grund)
	var mitte := CenterContainer.new()
	mitte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mitte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mitte)
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 14)
	spalte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mitte.add_child(spalte)
	spalte.add_child(_text(tr("Mutation · Stufe %s") % Waffenleiter.roemisch(stufe), 22, Color(farbe.lerp(Color.WHITE, 0.3), 0.9), HORIZONTAL_ALIGNMENT_CENTER))
	spalte.add_child(_text(tr(Waffenleiter.PLAETZE[platz]), 54, KNOCHEN, HORIZONTAL_ALIGNMENT_CENTER))
	spalte.add_child(_text(tr("eine von dreien · bleibt an dieser Waffe · Esc / B schließt ohne Kauf"), 20,
		Color(KNOCHEN, 0.55), HORIZONTAL_ALIGNMENT_CENTER))
	var abstand := Control.new()
	abstand.custom_minimum_size.y = 16
	spalte.add_child(abstand)
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", 28)
	reihe.alignment = BoxContainer.ALIGNMENT_CENTER
	reihe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spalte.add_child(reihe)
	for i in wahl.size():
		var knopf := _karte(i, wahl[i])
		reihe.add_child(knopf)
		knoepfe.append(knopf)
	if not knoepfe.is_empty():
		knoepfe[0].grab_focus.call_deferred()


func _exit_tree() -> void:
	if offen == self:
		offen = null


func _input(event: InputEvent) -> void:
	if _fertig:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		schliessen()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var taste: Key = (event as InputEventKey).physical_keycode
		if taste in [KEY_1, KEY_2, KEY_3]:
			get_viewport().set_input_as_handled()
			waehlen(wahl[taste - KEY_1] if taste - KEY_1 < wahl.size() else "")


## Nimmt die Mutation und schließt das Menü.
func waehlen(mutation: String) -> void:
	if _fertig or mutation not in wahl:
		return
	_zu()
	gewaehlt.emit(mutation)


## Schließt ohne Kauf.
func schliessen() -> void:
	if not _fertig:
		_zu()


func _zu() -> void:
	_fertig = true
	if offen == self:
		offen = null
	Steuerung.fangen()
	queue_free()


func _karte(i: int, id: String) -> Button:
	var knopf := Button.new()
	knopf.custom_minimum_size = Vector2(400, 260)
	knopf.focus_mode = Control.FOCUS_ALL
	knopf.set_meta("titel", id)
	for zustand: String in ["normal", "hover", "pressed", "focus"]:
		var kasten := StyleBoxFlat.new()
		var hell := zustand != "normal"
		kasten.bg_color = Color(0.07, 0.07, 0.08, 0.96) if not hell else Color(0.11, 0.105, 0.1, 0.98)
		kasten.border_color = farbe if hell else Color(farbe, 0.45)
		kasten.set_border_width_all(4 if hell else 2)
		kasten.border_width_top = 10
		kasten.set_corner_radius_all(4)
		knopf.add_theme_stylebox_override(zustand, kasten)
	knopf.pressed.connect(waehlen.bind(id))
	knopf.mouse_entered.connect(knopf.grab_focus)
	var rand := MarginContainer.new()
	rand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for seite in ["left", "right", "top", "bottom"]:
		rand.add_theme_constant_override("margin_" + seite, 26)
	rand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	knopf.add_child(rand)
	var inhalt := VBoxContainer.new()
	inhalt.add_theme_constant_override("separation", 10)
	inhalt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rand.add_child(inhalt)
	inhalt.add_child(_text(str(i + 1), 18, Color(farbe, 0.85), HORIZONTAL_ALIGNMENT_LEFT))
	inhalt.add_child(_text(Waffenleiter.mutation_name(id), 34, KNOCHEN, HORIZONTAL_ALIGNMENT_LEFT))
	var text := _text(Waffenleiter.mutation_info(id), 21, Color(1, 1, 1, 0.78), HORIZONTAL_ALIGNMENT_LEFT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 340
	inhalt.add_child(text)
	return knopf


func _text(inhalt: String, groesse: int, ton: Color, ausrichtung: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = inhalt
	l.horizontal_alignment = ausrichtung
	l.add_theme_font_size_override("font_size", groesse)
	l.add_theme_color_override("font_color", ton)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", maxi(4, groesse / 7))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
