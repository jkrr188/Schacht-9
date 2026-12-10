class_name Einstellungsmenue
extends Control
## Einstellungen, aus dem Hauptmenü und aus dem Pausenmenü erreichbar: Maus (Empfindlichkeit, beim Zielen),
## Sichtfeld, Lautstärke je Bus, Grafikstufe (die vorhandenen aus kern/grafik.gd), Vollbild, VSync, Bildratengrenze
## und Messwerte. Alles wirkt sofort; gespeichert wird beim Schließen (Steuerung._speichern, Abschnitte maus, grafik
## und einstellungen – Ausrüstung und Skilltree bleiben dabei, wie sie sind). Esc oder „Zurück“ schließt die Seite.

signal geschlossen

const KNOCHEN := UiStil.KNOCHEN

var regler := {}                 ## Name → HSlider (maus, visier, sichtfeld, ton_<Bus>)
var werte := {}                  ## Name → Label rechts neben dem Regler
var stufen: Array[Button] = []   ## Grafikstufen
var grenzen: Array[Button] = []  ## Bildratengrenze
var schalter := {}               ## Name → Button (vollbild, vsync, messwerte)
var sprachen: Array[Button] = [] ## Deutsch / English (Sprache.SPRACHEN)
var zurueck: Button
var standard: Button
var _k := 1.0
var _geaendert := false
var _tick: AudioStreamPlayer
var _ruhig_bis := 0
var _fenster: Control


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
	flaeche.content_margin_top = 36.0 * _k
	flaeche.content_margin_bottom = 36.0 * _k
	rahmen.add_theme_stylebox_override("panel", flaeche)
	mitte.add_child(rahmen)
	_fenster = rahmen
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", int(8 * _k))
	rahmen.add_child(spalte)
	var kopf := _text("SCHACHT 9  ·  TECHNIK", 14, Color(UiStil.AKZENT, 0.95))
	kopf.add_theme_font_override("font", UiStil.gesperrt(6, 0.3))
	spalte.add_child(kopf)
	var titel := _text("EINSTELLUNGEN", 46, KNOCHEN)
	titel.add_theme_font_override("font", UiStil.gesperrt(8, 0.4))
	spalte.add_child(titel)
	spalte.add_child(UiStil.verlauf(Vector2(520, 2) * _k, UiStil.AKZENT))
	spalte.add_child(UiStil.abstand(10 * _k))
	var seiten := HBoxContainer.new()
	seiten.add_theme_constant_override("separation", int(64 * _k))
	spalte.add_child(seiten)
	var links := _spalte(seiten)
	var rechts := _spalte(seiten)
	_abschnitt(links, "Steuerung")
	_regler(links, "maus", "Mausempfindlichkeit", 0.2, 5.0, 0.05, Steuerung.maus_stufe, _maus)
	_regler(links, "visier", "Maus beim Zielen", 0.3, 1.5, 0.05, Steuerung.visier_faktor, _visier)
	_regler(links, "sichtfeld", "Sichtfeld", Einstellungen.SICHTFELD_MIN, Einstellungen.SICHTFELD_MAX, 1.0,
		roundf(Einstellungen.sichtfeld), _sichtfeld)
	links.add_child(UiStil.abstand(14 * _k))
	_abschnitt(links, "Ton")
	for bus: String in Einstellungen.BUSSE:
		_regler(links, "ton_" + bus, Einstellungen.BUSSE[bus], 0.0, 100.0, 1.0,
			roundf(Einstellungen.lautstaerke_von(bus) * 100.0), _ton.bind(bus))
	_abschnitt(rechts, "Grafik")
	rechts.add_child(_text("Stufe", 18, Color(KNOCHEN, 0.6)))
	stufen = _wahl(rechts, Grafik.NAMEN, Steuerung.grafik_stufe, _grafik, 128)
	rechts.add_child(UiStil.abstand(6 * _k))
	rechts.add_child(_text("Bildratengrenze", 18, Color(KNOCHEN, 0.6)))
	var namen := []
	for g: int in Einstellungen.GRENZEN:
		namen.append("Aus" if g == 0 else str(g))
	grenzen = _wahl(rechts, namen, Einstellungen.GRENZEN.find(Einstellungen.bildrate), _grenze, 82)
	rechts.add_child(UiStil.abstand(6 * _k))
	_schalter(rechts, "vollbild", "Vollbild", Einstellungen.vollbild, _vollbild)
	_schalter(rechts, "vsync", "VSync (kein Zerreißen, etwas mehr Verzögerung)", Einstellungen.vsync, _vsync)
	_schalter(rechts, "messwerte", "Messwerte neben der Bildrate (F4)", Steuerung.messwerte, _messwerte)
	rechts.add_child(UiStil.abstand(14 * _k))
	_abschnitt(rechts, "Sprache")
	sprachen = _wahl(rechts, Sprache.SPRACHEN.values(), Sprache.SPRACHEN.keys().find(Sprache.aktuell), _sprache, 150)
	for b in sprachen:
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # jede Sprache heißt in ihrer eigenen Sprache
	spalte.add_child(UiStil.abstand(18 * _k))
	var unten := HBoxContainer.new()
	unten.add_theme_constant_override("separation", int(12 * _k))
	spalte.add_child(unten)
	zurueck = _knopf("Zurück", 22, Vector2(190, 50))
	zurueck.pressed.connect(schliessen)
	unten.add_child(zurueck)
	standard = _knopf("Standardwerte", 20, Vector2(210, 50))
	standard.pressed.connect(zuruecksetzen)
	unten.add_child(standard)
	var hinweis := _text("wirkt sofort · Esc schließt und speichert", 16, Color(1, 1, 1, 0.35))
	hinweis.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	unten.add_child(UiStil.abstand(0))
	unten.add_child(hinweis)
	_tick = AudioStreamPlayer.new()
	_tick.stream = Klang.klick()
	_tick.volume_db = -20.0
	add_child(_tick)
	for b: Button in spalte.find_children("*", "Button", true, false):
		b.focus_entered.connect(_klick)
	_zeigen()
	zurueck.grab_focus.call_deferred()
	modulate.a = 0.0
	var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "modulate:a", 1.0, 0.22)


func _exit_tree() -> void:
	if _geaendert:
		_geaendert = false
		Steuerung._speichern()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		schliessen()


## Schließen speichert, was geändert wurde.
func schliessen() -> void:
	if is_queued_for_deletion():
		return
	if _geaendert:
		_geaendert = false
		Steuerung._speichern()
	geschlossen.emit()
	queue_free()


## Alles auf die Werte, mit denen das Spiel ausgeliefert wird (Grafikstufe „Hoch“).
func zuruecksetzen() -> void:
	Steuerung.setze_maus_stufe(1.0)
	Steuerung.setze_visier_faktor(0.7)
	Einstellungen.setze_sichtfeld(Einstellungen.waagerecht(Waffe.FOV_HUEFTE))
	for bus: String in Einstellungen.BUSSE:
		Einstellungen.setze_lautstaerke(bus, 1.0)
	Einstellungen.setze_bildrate(0)
	Einstellungen.setze_vsync(false)
	Steuerung.setze_grafik(Grafik.HOCH)
	_geaendert = true
	_zeigen()


# --- Wirkung -------------------------------------------------------------------------------------

func _maus(wert: float) -> void:
	Steuerung.setze_maus_stufe(wert)
	_geaendert = true
	_zeigen()


func _visier(wert: float) -> void:
	Steuerung.setze_visier_faktor(wert)
	_geaendert = true
	_zeigen()


func _sichtfeld(wert: float) -> void:
	Einstellungen.setze_sichtfeld(wert)
	_geaendert = true
	_zeigen()


func _ton(wert: float, bus: String) -> void:
	Einstellungen.setze_lautstaerke(bus, wert / 100.0)
	_geaendert = true
	_zeigen()
	if Time.get_ticks_msec() > _ruhig_bis and not _tick.playing:
		_tick.play()   # Hörprobe beim Schieben


func _grafik(stufe: int) -> void:
	Steuerung.setze_grafik(stufe)
	_zeigen()


func _grenze(i: int) -> void:
	Einstellungen.setze_bildrate(Einstellungen.GRENZEN[i])
	_geaendert = true
	_zeigen()


func _vollbild(an: bool) -> void:
	Einstellungen.setze_vollbild(an)
	_geaendert = true


func _vsync(an: bool) -> void:
	Einstellungen.setze_vsync(an)
	_geaendert = true


func _messwerte(an: bool) -> void:
	Steuerung.setze_messwerte(an)


## Sprache umstellen: Im Hauptmenü frischt das Menü dahinter seine Texte auf, im Spiel stellt Godot die festen um.
func _sprache(i: int) -> void:
	var code: String = Sprache.SPRACHEN.keys()[i]
	var menue := get_parent() as Hauptmenue
	if menue:
		menue.sprache_setzen(code)
	else:
		Sprache.setze(code)
	_geaendert = true
	_zeigen()


## Regler, Knöpfe und Zahlen auf den Stand der Einstellungen bringen (ohne dass sie dabei selbst etwas auslösen).
func _zeigen() -> void:
	var soll := {"maus": Steuerung.maus_stufe, "visier": Steuerung.visier_faktor, "sichtfeld": roundf(Einstellungen.sichtfeld)}
	for bus: String in Einstellungen.BUSSE:
		soll["ton_" + bus] = roundf(Einstellungen.lautstaerke_von(bus) * 100.0)
	for name: String in soll:
		(regler[name] as HSlider).set_value_no_signal(float(soll[name]))
	(werte.maus as Label).text = "%.2f" % Steuerung.maus_stufe
	(werte.visier as Label).text = "%d %%" % roundi(Steuerung.visier_faktor * 100.0)
	(werte.sichtfeld as Label).text = "%d°" % roundi(Einstellungen.sichtfeld)
	for bus: String in Einstellungen.BUSSE:
		var laut := roundi(Einstellungen.lautstaerke_von(bus) * 100.0)
		(werte["ton_" + bus] as Label).text = "stumm" if laut == 0 else "%d %%" % laut
	for i in stufen.size():
		stufen[i].set_pressed_no_signal(i == Steuerung.grafik_stufe)
	for i in grenzen.size():
		grenzen[i].set_pressed_no_signal(Einstellungen.GRENZEN[i] == Einstellungen.bildrate)
	(schalter.vollbild as Button).set_pressed_no_signal(Einstellungen.vollbild)
	(schalter.vsync as Button).set_pressed_no_signal(Einstellungen.vsync)
	(schalter.messwerte as Button).set_pressed_no_signal(Steuerung.messwerte)
	for i in sprachen.size():
		sprachen[i].set_pressed_no_signal(Sprache.SPRACHEN.keys()[i] == Sprache.aktuell)
	for name: String in schalter:
		var b := schalter[name] as Button
		b.text = "An" if b.button_pressed else "Aus"


# --- Bausteine -----------------------------------------------------------------------------------

func _spalte(eltern: Control) -> VBoxContainer:
	var s := VBoxContainer.new()
	s.add_theme_constant_override("separation", int(8 * _k))
	eltern.add_child(s)
	return s


func _abschnitt(eltern: Control, name: String) -> void:
	var l := _text(tr(name).to_upper(), 17, Color(UiStil.AKZENT.lightened(0.25), 0.95))
	l.add_theme_font_override("font", UiStil.gesperrt(4, 0.3))
	eltern.add_child(l)
	var linie := ColorRect.new()
	linie.color = Color(1, 1, 1, 0.08)
	linie.custom_minimum_size = Vector2(0, 1)
	linie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eltern.add_child(linie)
	eltern.add_child(UiStil.abstand(2 * _k))


func _regler(eltern: Control, name: String, titel: String, von: float, bis: float, schritt: float, wert: float, wirkung: Callable) -> void:
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", int(16 * _k))
	eltern.add_child(reihe)
	var l := _text(titel, 20, Color(KNOCHEN, 0.85))
	l.custom_minimum_size.x = 230 * _k
	reihe.add_child(l)
	var s := UiStil.regler(von, bis, schritt, 300 * _k, _k)
	s.value = wert
	s.value_changed.connect(wirkung)
	s.focus_entered.connect(_klick)
	reihe.add_child(s)
	var zahl := _text("", 20, KNOCHEN)
	zahl.custom_minimum_size.x = 76 * _k
	zahl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	reihe.add_child(zahl)
	regler[name] = s
	werte[name] = zahl


## Reihe von Knöpfen, von denen genau einer gedrückt ist.
func _wahl(eltern: Control, namen: Array, gewaehlt: int, wirkung: Callable, breite: float) -> Array[Button]:
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", int(8 * _k))
	eltern.add_child(reihe)
	var gruppe := ButtonGroup.new()
	var liste: Array[Button] = []
	for i in namen.size():
		var b := _knopf(str(namen[i]), 19, Vector2(breite, 44))
		b.toggle_mode = true
		b.button_group = gruppe
		b.button_pressed = i == gewaehlt
		b.pressed.connect(wirkung.bind(i))
		reihe.add_child(b)
		liste.append(b)
	return liste


func _schalter(eltern: Control, name: String, titel: String, an: bool, wirkung: Callable) -> void:
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", int(16 * _k))
	eltern.add_child(reihe)
	var b := _knopf("An" if an else "Aus", 19, Vector2(96, 42))
	b.toggle_mode = true
	b.button_pressed = an
	b.toggled.connect(_umgeschaltet.bind(name, wirkung))
	reihe.add_child(b)
	var l := _text(titel, 19, Color(KNOCHEN, 0.8))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reihe.add_child(l)
	schalter[name] = b


func _umgeschaltet(an: bool, name: String, wirkung: Callable) -> void:
	wirkung.call(an)
	(schalter[name] as Button).text = "An" if an else "Aus"


func _text(inhalt: String, groesse: int, farbe: Color) -> Label:
	return UiStil.text(inhalt, int(groesse * _k), farbe)


func _knopf(inhalt: String, groesse: int, mindest: Vector2) -> Button:
	return UiStil.knopf(inhalt, int(groesse * _k), mindest * _k)


func _klick() -> void:
	if Time.get_ticks_msec() < _ruhig_bis:
		return
	_tick.pitch_scale = randf_range(0.92, 1.08)
	_tick.play()
