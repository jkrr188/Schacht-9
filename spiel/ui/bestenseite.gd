class_name Bestenseite
extends Control
## Seite „Herausforderungen“ im Hauptmenü: links die Bestwerte je Map und Modus und die Lackierungen, rechts alle
## Herausforderungen mit Fortschritt und Belohnung (herausforderungen/herausforderungen.gd, Stand in
## Steuerung.herausforderungen). Klick auf eine freie Lackierung wählt sie (wird gespeichert). Esc oder „Zurück“ schließt.

signal geschlossen

const KNOCHEN := UiStil.KNOCHEN
const GOLD := Color(1.0, 0.82, 0.2)

var zeilen := {}                 ## Herausforderung → {balken: ProgressBar, stand: Label, titel: Label}
var bestwerte := {}              ## Schlüssel aus Herausforderungen.WERTE → Label mit der Zahl
var lacke := {}                  ## Lackierung → Button
var zurueck: Button
var _lack_text: Label
var _zaehler: Label
var _k := 1.0
var _tick: AudioStreamPlayer
var _ruhig_bis := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_k = UiStil.masstab(get_viewport())
	_ruhig_bis = Time.get_ticks_msec() + 400
	add_child(UiStil.schleier(0.0))
	var mitte := CenterContainer.new()
	mitte.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mitte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mitte)
	var rahmen := PanelContainer.new()
	var flaeche := StyleBoxFlat.new()
	flaeche.bg_color = Color(0.02, 0.022, 0.026, 0.86)
	flaeche.border_width_top = maxi(int(3 * _k), 2)
	flaeche.border_color = Color(UiStil.AKZENT, 0.9)
	flaeche.shadow_color = Color(0, 0, 0, 0.5)
	flaeche.shadow_size = int(30 * _k)
	for seite in ["left", "right"]:
		flaeche.set("content_margin_" + seite, 54.0 * _k)
	flaeche.content_margin_top = 32.0 * _k
	flaeche.content_margin_bottom = 32.0 * _k
	rahmen.add_theme_stylebox_override("panel", flaeche)
	mitte.add_child(rahmen)
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", int(8 * _k))
	rahmen.add_child(spalte)
	var kopf := _text("SCHACHT 9  ·  PERSONALAKTE", 14, Color(UiStil.AKZENT, 0.95))
	kopf.add_theme_font_override("font", UiStil.gesperrt(6, 0.3))
	spalte.add_child(kopf)
	var titelreihe := HBoxContainer.new()
	spalte.add_child(titelreihe)
	var titel := _text("HERAUSFORDERUNGEN", 46, KNOCHEN)
	titel.add_theme_font_override("font", UiStil.gesperrt(8, 0.4))
	titel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titelreihe.add_child(titel)
	_zaehler = _text("", 22, Color(GOLD, 0.9))
	_zaehler.size_flags_vertical = Control.SIZE_SHRINK_END
	titelreihe.add_child(_zaehler)
	spalte.add_child(UiStil.verlauf(Vector2(520, 2) * _k, UiStil.AKZENT))
	spalte.add_child(UiStil.abstand(8 * _k))
	var seiten := HBoxContainer.new()
	seiten.add_theme_constant_override("separation", int(56 * _k))
	spalte.add_child(seiten)
	var links := VBoxContainer.new()
	links.add_theme_constant_override("separation", int(5 * _k))
	links.custom_minimum_size.x = 470 * _k
	seiten.add_child(links)
	_bestwerte_bauen(links)
	links.add_child(UiStil.abstand(8 * _k))
	_lacke_bauen(links)
	var rollen := ScrollContainer.new()
	rollen.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rollen.custom_minimum_size = Vector2(1010, 640) * _k
	seiten.add_child(rollen)
	var rechts := VBoxContainer.new()
	rechts.add_theme_constant_override("separation", int(4 * _k))
	rechts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rollen.add_child(rechts)
	for id: String in Herausforderungen.LISTE:
		rechts.add_child(_zeile(id))
	spalte.add_child(UiStil.abstand(12 * _k))
	var unten := HBoxContainer.new()
	unten.add_theme_constant_override("separation", int(12 * _k))
	spalte.add_child(unten)
	zurueck = UiStil.knopf("Zurück", int(22 * _k), Vector2(190, 50) * _k)
	zurueck.pressed.connect(schliessen)
	unten.add_child(zurueck)
	var hinweis := _text("Belohnungen kommen sofort: Kernsplitter in den Skilltree, Lackierungen hier zur Wahl", 16, Color(1, 1, 1, 0.35))
	hinweis.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	unten.add_child(hinweis)
	_tick = AudioStreamPlayer.new()
	_tick.stream = Klang.klick()
	_tick.volume_db = -20.0
	add_child(_tick)
	for b: Button in spalte.find_children("*", "Button", true, false):
		b.focus_entered.connect(_klick)
	auffrischen()
	zurueck.grab_focus.call_deferred()
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.22)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		schliessen()


func schliessen() -> void:
	if is_queued_for_deletion():
		return
	geschlossen.emit()
	queue_free()


## Lackierung wählen (nur freie); wird gleich gespeichert.
func lack_waehlen(id: String) -> bool:
	_lack_zeigen(id)
	if not Steuerung.herausforderungen.setze_lackierung(id):
		auffrischen()
		return false
	Steuerung._speichern()
	auffrischen()
	return true


## Zahlen, Balken und Lackierungen auf den Stand bringen.
func auffrischen() -> void:
	var h := Steuerung.herausforderungen
	for schluessel: String in bestwerte:
		(bestwerte[schluessel] as Label).text = h.text(schluessel)
	var geschafft := 0
	for id: String in zeilen:
		var z: Dictionary = zeilen[id]
		var fertig := h.ist_erledigt(id)
		geschafft += int(fertig)
		(z.balken as ProgressBar).value = h.anteil(id)
		(z.balken as ProgressBar).add_theme_stylebox_override("fill", _fuellung(GOLD if fertig else UiStil.AKZENT.lightened(0.15)))
		(z.stand as Label).text = "geschafft" if fertig else h.stand_text(id)
		(z.stand as Label).add_theme_color_override("font_color", GOLD if fertig else Color(KNOCHEN, 0.7))
		(z.titel as Label).add_theme_color_override("font_color", GOLD if fertig else KNOCHEN)
	_zaehler.text = tr("%d von %d geschafft") % [geschafft, zeilen.size()]
	for id: String in lacke:
		var b := lacke[id] as Button
		var frei := h.lackierung_frei(id)
		b.modulate = Color.WHITE if frei else Color(0.35, 0.35, 0.35, 0.7)
		b.set_pressed_no_signal(id == h.lackierung)
	_lack_zeigen(h.lackierung)


# --- Bausteine -----------------------------------------------------------------------------------

func _bestwerte_bauen(eltern: Control) -> void:
	for gruppe: String in Herausforderungen.GRUPPEN:
		_abschnitt(eltern, Herausforderungen.GRUPPEN[gruppe])
		for schluessel: String in Herausforderungen.WERTE:
			if Herausforderungen.WERTE[schluessel].gruppe != gruppe:
				continue
			var reihe := HBoxContainer.new()
			eltern.add_child(reihe)
			var name := _text(Herausforderungen.WERTE[schluessel].name, 18, Color(KNOCHEN, 0.75))
			name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			reihe.add_child(name)
			var zahl := _text("–", 18, KNOCHEN)
			zahl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			reihe.add_child(zahl)
			bestwerte[schluessel] = zahl
		eltern.add_child(UiStil.abstand(4 * _k))


func _lacke_bauen(eltern: Control) -> void:
	_abschnitt(eltern, "Lackierungen")
	var reihe := GridContainer.new()
	reihe.columns = 9
	reihe.add_theme_constant_override("h_separation", int(8 * _k))
	reihe.add_theme_constant_override("v_separation", int(8 * _k))
	eltern.add_child(reihe)
	var gruppe := ButtonGroup.new()
	for id: String in Herausforderungen.LACKIERUNGEN:
		var farbe: Color = Herausforderungen.LACKIERUNGEN[id].farbe
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = gruppe
		b.custom_minimum_size = Vector2(44, 44) * _k
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.add_theme_stylebox_override("normal", _feld(farbe, Color(0, 0, 0, 0.6), 2))
		b.add_theme_stylebox_override("hover", _feld(farbe.lightened(0.15), Color(KNOCHEN, 0.8), 2))
		b.add_theme_stylebox_override("focus", _feld(Color(0, 0, 0, 0), KNOCHEN, 2))
		b.add_theme_stylebox_override("pressed", _feld(farbe, Color.WHITE, 4))
		b.add_theme_stylebox_override("hover_pressed", _feld(farbe.lightened(0.15), Color.WHITE, 4))
		var muster := TextureRect.new()   # das Muster der Tarnung im Feld
		muster.texture = Tarnmuster.textur(id)
		muster.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		muster.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		muster.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		muster.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var rand := 4.0 * _k
		muster.offset_left = rand
		muster.offset_top = rand
		muster.offset_right = -rand
		muster.offset_bottom = -rand
		muster.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(muster)
		b.pressed.connect(lack_waehlen.bind(id))
		b.mouse_entered.connect(_lack_zeigen.bind(id))
		b.focus_entered.connect(_lack_zeigen.bind(id))
		reihe.add_child(b)
		lacke[id] = b
	_lack_text = _text("", 16, Color(KNOCHEN, 0.65))
	_lack_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lack_text.custom_minimum_size = Vector2(460, 44) * _k
	eltern.add_child(_lack_text)


## Unter den Farbfeldern steht, welche Lackierung es ist und wie man sie bekommt.
func _lack_zeigen(id: String) -> void:
	if _lack_text == null:
		return
	var h := Steuerung.herausforderungen
	var name := tr(Herausforderungen.LACKIERUNGEN[id].name)
	if id == h.lackierung:
		_lack_text.text = tr("%s · gewählt") % name
	elif h.lackierung_frei(id):
		_lack_text.text = tr("%s · frei, Klick wählt sie") % name
	else:
		_lack_text.text = tr("%s · gesperrt: Herausforderung „%s“") % [name, tr(Herausforderungen.LISTE[Herausforderungen.quelle(id)].titel)]


func _feld(farbe: Color, kante: Color, breite: int) -> StyleBoxFlat:
	var k := StyleBoxFlat.new()
	k.bg_color = farbe
	k.border_color = kante
	k.set_border_width_all(maxi(int(breite * _k), 1))
	return k


## Eine Herausforderung: Name und Aufgabe links, Belohnung in der Mitte, Balken und Stand rechts.
func _zeile(id: String) -> Control:
	var h: Dictionary = Herausforderungen.LISTE[id]
	var kasten := PanelContainer.new()
	var grund := UiStil.kasten(Color(0.05, 0.055, 0.06, 0.6), Color(1, 1, 1, 0.12))
	grund.content_margin_top = 2.0 * _k
	grund.content_margin_bottom = 3.0 * _k
	kasten.add_theme_stylebox_override("panel", grund)
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", int(18 * _k))
	kasten.add_child(reihe)
	var links := VBoxContainer.new()
	links.add_theme_constant_override("separation", 0)
	links.custom_minimum_size.x = 390 * _k
	reihe.add_child(links)
	var titel := _text(h.titel, 17, KNOCHEN)
	links.add_child(titel)
	links.add_child(_text(h.text, 13, Color(1, 1, 1, 0.5)))
	var lohn := _text(Herausforderungen.belohnung_text(id), 15, Color(GOLD, 0.75))
	lohn.custom_minimum_size.x = 310 * _k
	lohn.clip_text = true
	lohn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reihe.add_child(lohn)
	var balken := ProgressBar.new()
	balken.min_value = 0.0
	balken.max_value = 1.0
	balken.show_percentage = false
	balken.custom_minimum_size = Vector2(130, 8) * _k
	balken.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var leer := StyleBoxFlat.new()
	leer.bg_color = Color(1, 1, 1, 0.1)
	balken.add_theme_stylebox_override("background", leer)
	reihe.add_child(balken)
	var stand := _text("", 16, Color(KNOCHEN, 0.7))
	stand.custom_minimum_size.x = 96 * _k
	stand.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	stand.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reihe.add_child(stand)
	zeilen[id] = {"balken": balken, "stand": stand, "titel": titel}
	return kasten


func _fuellung(farbe: Color) -> StyleBoxFlat:
	var voll := StyleBoxFlat.new()
	voll.bg_color = farbe
	return voll


func _abschnitt(eltern: Control, name: String) -> void:
	var l := _text(tr(name).to_upper(), 15, Color(UiStil.AKZENT.lightened(0.25), 0.95))
	l.add_theme_font_override("font", UiStil.gesperrt(4, 0.3))
	eltern.add_child(l)
	var linie := ColorRect.new()
	linie.color = Color(1, 1, 1, 0.08)
	linie.custom_minimum_size = Vector2(0, 1)
	linie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eltern.add_child(linie)


func _text(inhalt: String, groesse: int, farbe: Color) -> Label:
	return UiStil.text(inhalt, int(groesse * _k), farbe)


func _klick() -> void:
	if Time.get_ticks_msec() < _ruhig_bis:
		return
	_tick.pitch_scale = randf_range(0.92, 1.08)
	_tick.play()
