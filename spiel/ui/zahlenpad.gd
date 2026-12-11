class_name Zahlenpad
extends CanvasLayer
## Eingabe für ein Zahlenschloss (maps/bunker/zahlenschloss.gd): oben die Stellen, darunter die Tasten wie am
## Nummernblock. Bedienung mit der Maus oder den Zifferntasten; ← löscht, Esc oder E schließt. Am Gamepad wandert der
## Fokus über die Tasten (A tippt, Y löscht, B oder X schließt). Das Spiel läuft dabei weiter: Wer tippt, kann sich
## nicht wehren.

const TASTEN := ["7", "8", "9", "4", "5", "6", "1", "2", "3", "←", "0", "✕"]
const BERNSTEIN := Color(1.0, 0.72, 0.28)

var schloss: Zahlenschloss
var _stellen: Array[Label] = []
var _titel: Label
var _zu := false


func oeffnen(s: Zahlenschloss) -> void:
	schloss = s
	layer = 20
	var m := UiStil.masstab(get_viewport())
	var dunkel := ColorRect.new()
	dunkel.color = Color(0, 0, 0, 0.5)
	dunkel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dunkel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dunkel)
	var mitte := CenterContainer.new()
	mitte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mitte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mitte)
	var platte := PanelContainer.new()
	var rahmen := StyleBoxFlat.new()
	rahmen.bg_color = Color(0.07, 0.075, 0.08, 0.96)
	rahmen.border_color = Color(0.32, 0.34, 0.34)
	rahmen.set_border_width_all(int(3 * m))
	rahmen.set_content_margin_all(26 * m)
	platte.add_theme_stylebox_override("panel", rahmen)
	mitte.add_child(platte)
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", int(16 * m))
	platte.add_child(spalte)
	_titel = UiStil.text("ZUGANGSCODE", int(26 * m), UiStil.KNOCHEN)
	_titel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spalte.add_child(_titel)
	var anzeige := HBoxContainer.new()
	anzeige.alignment = BoxContainer.ALIGNMENT_CENTER
	anzeige.add_theme_constant_override("separation", int(12 * m))
	spalte.add_child(anzeige)
	for i in Zahlenschloss.STELLEN:
		var feld := PanelContainer.new()
		var kasten := StyleBoxFlat.new()
		kasten.bg_color = Color(0.02, 0.025, 0.02)
		kasten.border_color = Color(0.25, 0.2, 0.1)
		kasten.set_border_width_all(int(2 * m))
		feld.add_theme_stylebox_override("panel", kasten)
		feld.custom_minimum_size = Vector2(84, 104) * m
		var z := UiStil.text("_", int(72 * m), BERNSTEIN)
		z.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		z.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		z.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		feld.add_child(z)
		anzeige.add_child(feld)
		_stellen.append(z)
	var raster := GridContainer.new()
	raster.columns = 3
	raster.add_theme_constant_override("h_separation", int(10 * m))
	raster.add_theme_constant_override("v_separation", int(10 * m))
	raster.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	spalte.add_child(raster)
	var mitte_taste: Button
	for t: String in TASTEN:
		var k := UiStil.knopf(t, int(34 * m), Vector2(92, 72) * m)
		k.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		k.focus_mode = Control.FOCUS_ALL   # Gamepad und Pfeiltasten wandern über die Tasten
		k.pressed.connect(taste.bind(t))
		raster.add_child(k)
		if t == "5":
			mitte_taste = k
	var hinweis := UiStil.text("Ziffern tippen oder klicken · ← löscht · Esc schließt", int(15 * m), Color(1, 1, 1, 0.5))
	if Steuerung.pad_aktiv:
		hinweis.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		hinweis.text = tr("%s tippt · %s löscht · %s schließt") % [Belegung.knopf(JOY_BUTTON_A), Belegung.knopf(JOY_BUTTON_Y),
			Belegung.knopf(JOY_BUTTON_B)]
		mitte_taste.grab_focus.call_deferred()
	hinweis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spalte.add_child(hinweis)
	schloss.geaendert.connect(_zeigen)
	_zeigen(schloss.eingabe, schloss.zustand)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## Eine Taste des Pads (auch von der Tastatur): Ziffer, „←“ oder „✕“.
func taste(t: String) -> void:
	if _zu:
		return
	if t == "←":
		schloss.loeschen()
	elif t == "✕":
		schliessen()
	elif t.is_valid_int():
		schloss.eingeben(int(t))


func schliessen(fangen := true) -> void:
	if _zu:
		return
	_zu = true
	if fangen:
		Steuerung.fangen()
	queue_free()


func _zeigen(eingabe: String, zustand: int) -> void:
	var farbe: Color = [BERNSTEIN, Zahlenschloss.ROT, Zahlenschloss.GRUEN][zustand]
	for i in _stellen.size():
		_stellen[i].text = eingabe[i] if i < eingabe.length() else "_"
		_stellen[i].add_theme_color_override("font_color", farbe)
	_titel.text = ["ZUGANGSCODE", "FALSCHER CODE", "ZUGANG FREI"][zustand]
	_titel.add_theme_color_override("font_color", UiStil.KNOCHEN if zustand == Zahlenschloss.TIPPT else farbe)
	if zustand == Zahlenschloss.RICHTIG and not _zu:
		var t := create_tween()
		t.tween_interval(0.7)
		t.tween_callback(schliessen)


func _process(_delta: float) -> void:
	# Die Maus ist wieder gefangen (Klick nach der Pause) oder der Spieler lebt nicht mehr: Das Pad geht zu.
	if _zu or not is_instance_valid(schloss):
		return
	var sp: Spieler = schloss.bunker.get("spieler") if is_instance_valid(schloss.bunker) else null
	if Steuerung.ist_gefangen() or (sp and sp.tot):
		schliessen(false)


func _input(event: InputEvent) -> void:
	if _zu or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventJoypadButton:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("benutzen"):
			schliessen()
		elif (event as InputEventJoypadButton).button_index == JOY_BUTTON_Y:
			taste("←")
		else:
			return
		get_viewport().set_input_as_handled()
		return
	if not (event is InputEventKey):
		return
	var k := event as InputEventKey
	var code := k.keycode
	if code >= KEY_0 and code <= KEY_9:
		taste(str(code - KEY_0))
	elif code >= KEY_KP_0 and code <= KEY_KP_9:
		taste(str(code - KEY_KP_0))
	elif code == KEY_BACKSPACE or code == KEY_DELETE:
		taste("←")
	elif code == KEY_ESCAPE or event.is_action_pressed("benutzen"):
		schliessen()
	else:
		return
	get_viewport().set_input_as_handled()
