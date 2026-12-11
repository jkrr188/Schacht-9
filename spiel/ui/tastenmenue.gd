class_name Tastenmenue
extends Control
## Tastenbelegung (aus den Einstellungen): jede belegbare Aktion (kern/belegung.gd) mit zwei Plätzen für Tastatur und
## Maus und einem fürs Gamepad. Klick, Enter oder A auf einen Platz wartet auf die neue Taste (Esc, am Gamepad Start,
## bricht ab); Entf, Rechtsklick oder Y leert ihn. Doppelt belegte Plätze leuchten rot, unten steht, wer sich streitet.
## „Standardbelegung“ setzt alles zurück. Wirkt sofort (Steuerung.belegung_anwenden); gespeichert wird beim Schließen.

signal geschlossen

const KNOCHEN := UiStil.KNOCHEN
const ROT := Color(1.0, 0.4, 0.3)
const WARTEN := 8.0              ## so lange wartet ein Platz auf eine Taste (Sekunden)
const NACHLAUF_MS := 400         ## so lange schluckt die Seite nach dem Belegen noch Stickbewegungen
## Links Bewegung und Umsehen, rechts Kampf, Waffen und Bunker (Nummern in Belegung.GRUPPEN).
const SPALTEN := [[0, 4], [1, 2, 3]]
const KOPF := ["Taste", "2. Taste", "Gamepad"]
const HINWEIS := "Klick, Enter oder A: neu belegen · Entf, Rechtsklick oder Y: leeren · Esc schließt und speichert"

var knoepfe := {}                ## Aktion → Array[Button] (Belegung.PLAETZE)
var zurueck: Button
var standard: Button
var meldung: Label               ## doppelte Belegung oder was gerade los ist
var hinweis: Label
var wartet := ""                 ## Aktion, deren Platz auf eine Taste wartet („“ = keine)
var wartet_platz := -1
var _bis := 0.0
var _nachlauf_bis := 0
var _geaendert := false
var _k := 1.0
var _zeit := 0.0
var _tick: AudioStreamPlayer
var _ruhig_bis := 0
var _hinweis_bis := 0            ## bis dahin bleibt eine Meldung (fest belegt …) stehen


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_k = UiStil.masstab(get_viewport())
	_ruhig_bis = Time.get_ticks_msec() + 400
	var rahmen := UiStil.tafel(self, _k, 30.0)
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", int(6 * _k))
	rahmen.add_child(spalte)
	var kopf := _text("SCHACHT 9  ·  TECHNIK", 14, Color(UiStil.AKZENT, 0.95))
	kopf.add_theme_font_override("font", UiStil.gesperrt(6, 0.3))
	spalte.add_child(kopf)
	var titel := _text("TASTENBELEGUNG", 40, KNOCHEN)
	titel.add_theme_font_override("font", UiStil.gesperrt(8, 0.4))
	spalte.add_child(titel)
	spalte.add_child(UiStil.verlauf(Vector2(520, 2) * _k, UiStil.AKZENT))
	spalte.add_child(UiStil.abstand(6 * _k))
	var seiten := HBoxContainer.new()
	seiten.add_theme_constant_override("separation", int(56 * _k))
	spalte.add_child(seiten)
	for gruppen: Array in SPALTEN:
		var s := VBoxContainer.new()
		s.add_theme_constant_override("separation", int(5 * _k))
		seiten.add_child(s)
		_kopfzeile(s)
		for nr: int in gruppen:
			var gruppe: Array = Belegung.GRUPPEN[nr]
			s.add_child(UiStil.abstand(4 * _k))
			UiStil.abschnitt(s, gruppe[0], int(16 * _k))
			for aktion: String in gruppe[1]:
				_zeile(s, aktion)
	spalte.add_child(UiStil.abstand(8 * _k))
	meldung = _text("", 18, ROT)
	meldung.custom_minimum_size.y = 26 * _k
	spalte.add_child(meldung)
	var unten := HBoxContainer.new()
	unten.add_theme_constant_override("separation", int(12 * _k))
	spalte.add_child(unten)
	zurueck = _knopf("Zurück", 22, Vector2(190, 50))
	zurueck.pressed.connect(schliessen)
	unten.add_child(zurueck)
	standard = _knopf("Standardbelegung", 20, Vector2(240, 50))
	standard.pressed.connect(zuruecksetzen)
	unten.add_child(standard)
	hinweis = _text(HINWEIS, 16, Color(1, 1, 1, 0.38))
	hinweis.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	unten.add_child(UiStil.abstand(0))
	unten.add_child(hinweis)
	_tick = UiStil.klicken(self, spalte, _klick)
	_zeigen()
	var erster: Array = knoepfe[Belegung.aktionen()[0]]
	(erster[Belegung.PAD if Steuerung.pad_aktiv else 0] as Button).grab_focus.call_deferred()
	modulate.a = 0.0
	create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(self, "modulate:a", 1.0, 0.22)


func _exit_tree() -> void:
	if _geaendert:
		_geaendert = false
		Steuerung._speichern()


func _process(delta: float) -> void:
	_zeit += delta
	if wartet == "":
		return
	if _zeit > _bis:
		abbrechen()
		return
	var b := knoepfe[wartet][wartet_platz] as Button
	b.modulate.a = 0.55 + 0.45 * absf(sin(_zeit * 5.0))


func _input(event: InputEvent) -> void:
	if wartet != "":
		_warten_auf(event)
		return
	if Time.get_ticks_msec() < _nachlauf_bis and event is InputEventJoypadMotion:
		get_viewport().set_input_as_handled()   # der Stick, mit dem man gerade belegt hat, soll nicht den Fokus wandern lassen
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		schliessen()
		return
	var taste: bool = event is InputEventKey and event.pressed and not event.echo \
		and (event as InputEventKey).physical_keycode in [KEY_DELETE, KEY_BACKSPACE]
	var knopf: bool = event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_Y
	if taste or knopf:
		var fokus := get_viewport().gui_get_focus_owner()
		if fokus and fokus.has_meta("aktion"):
			get_viewport().set_input_as_handled()
			leeren(String(fokus.get_meta("aktion")), int(fokus.get_meta("platz")))


## Wartet ein Platz, gehört jede Eingabe der Seite: die passende belegt ihn, Esc oder Start brechen ab.
func _warten_auf(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	var esc: bool = event is InputEventKey and event.pressed and (event as InputEventKey).physical_keycode == KEY_ESCAPE
	var start: bool = event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_START
	if esc or start:
		abbrechen()
		return
	var code := Belegung.code_von(event)
	if code == "" or not Belegung.passt(code, wartet_platz):
		return
	if Belegung.fest(code):
		_melden(tr("%s ist fest belegt") % Belegung.text(code))
		return
	belegen(wartet, wartet_platz, code)


## Platz wartet auf eine neue Taste (Klick auf den Platz).
func warten(aktion: String, platz: int) -> void:
	if wartet != "":
		return
	wartet = aktion
	wartet_platz = platz
	_bis = _zeit + WARTEN
	hinweis.text = "Knopf drücken oder Stick bewegen · Start bricht ab" if platz == Belegung.PAD else "Taste oder Maustaste drücken · Esc bricht ab"
	_zeigen()


func abbrechen() -> void:
	if wartet == "":
		return
	var b := knoepfe[wartet][wartet_platz] as Button
	b.modulate.a = 1.0
	wartet = ""
	wartet_platz = -1
	hinweis.text = HINWEIS
	_zeigen()


## Belegt einen Platz (auch für Tests); gibt false zurück, wenn die Eingabe dort nicht hingehört.
func belegen(aktion: String, platz: int, code: String) -> bool:
	if not Belegung.setze(aktion, platz, code):
		return false
	if code.begins_with("a"):
		_nachlauf_bis = Time.get_ticks_msec() + NACHLAUF_MS
	abbrechen()
	Steuerung.belegung_anwenden()
	_geaendert = true
	_hinweis_bis = 0
	_zeigen()
	return true


func leeren(aktion: String, platz: int) -> void:
	Belegung.setze(aktion, platz, "")
	Steuerung.belegung_anwenden()
	_geaendert = true
	_hinweis_bis = 0
	_zeigen()


func zuruecksetzen() -> void:
	abbrechen()
	Belegung.zuruecksetzen()
	Steuerung.belegung_anwenden()
	_geaendert = true
	_hinweis_bis = 0
	_zeigen()


func schliessen() -> void:
	if is_queued_for_deletion():
		return
	if _geaendert:
		_geaendert = false
		Steuerung._speichern()
	geschlossen.emit()
	queue_free()


## Beschriftung der Plätze, Rot für doppelt Belegtes und unten die Liste der Streitfälle.
func _zeigen() -> void:
	for aktion: String in knoepfe:
		for platz in Belegung.PLAETZE:
			var b := knoepfe[aktion][platz] as Button
			var name := Belegung.text(Belegung.code_bei(aktion, platz))
			b.text = "…" if aktion == wartet and platz == wartet_platz else (name if name != "" else "–")
			var doppelt := not Belegung.doppelt(aktion, platz).is_empty()
			b.add_theme_color_override("font_color", ROT if doppelt else Color(KNOCHEN, 0.8 if name != "" else 0.3))
			b.add_theme_color_override("font_focus_color", ROT if doppelt else KNOCHEN)
			b.add_theme_color_override("font_hover_color", ROT if doppelt else KNOCHEN)
			if aktion != wartet:
				b.modulate.a = 1.0
	if Time.get_ticks_msec() < _hinweis_bis:
		return
	meldung.text = konflikt_text()


## „Doppelt belegt: R (Nachladen, Handgranate)“ – leer, wenn alles eindeutig ist.
func konflikt_text() -> String:
	var faelle := PackedStringArray()
	var gesehen := {}
	for aktion in Belegung.aktionen():
		for platz in Belegung.PLAETZE:
			var andere := Belegung.doppelt(aktion, platz)
			var code := Belegung.code_bei(aktion, platz)
			if andere.is_empty() or gesehen.has(code):
				continue
			gesehen[code] = true
			var namen := PackedStringArray([tr(Belegung.NAMEN[aktion])])
			for a: String in andere:
				namen.append(tr(Belegung.NAMEN[a]))
			faelle.append("%s (%s)" % [Belegung.text(code), ", ".join(namen)])
	return "" if faelle.is_empty() else tr("Doppelt belegt: %s") % " · ".join(faelle)


func _melden(text: String) -> void:
	meldung.text = text
	_hinweis_bis = Time.get_ticks_msec() + 1800
	var t := create_tween()
	t.tween_interval(1.9)
	t.tween_callback(_zeigen)


# --- Bausteine -----------------------------------------------------------------------------------

func _kopfzeile(eltern: Control) -> void:
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", int(8 * _k))
	eltern.add_child(reihe)
	var leer := _text("", 15, KNOCHEN)
	leer.custom_minimum_size.x = 250 * _k
	reihe.add_child(leer)
	for t: String in KOPF:
		var l := _text(t, 15, Color(KNOCHEN, 0.5))
		l.custom_minimum_size.x = 172 * _k
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		reihe.add_child(l)


func _zeile(eltern: Control, aktion: String) -> void:
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation", int(8 * _k))
	eltern.add_child(reihe)
	var l := _text(Belegung.NAMEN[aktion], 19, Color(KNOCHEN, 0.85))
	l.custom_minimum_size.x = 250 * _k
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	reihe.add_child(l)
	var liste: Array[Button] = []
	for platz in Belegung.PLAETZE:
		var b := _knopf("", 17, Vector2(172, 36))
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED   # Tastennamen übersetzt Belegung.text selbst
		b.clip_text = true
		b.set_meta("aktion", aktion)
		b.set_meta("platz", platz)
		b.pressed.connect(warten.bind(aktion, platz))
		b.gui_input.connect(_rechtsklick.bind(aktion, platz))
		reihe.add_child(b)
		liste.append(b)
	knoepfe[aktion] = liste


func _rechtsklick(event: InputEvent, aktion: String, platz: int) -> void:
	if wartet == "" and event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		leeren(aktion, platz)


func _text(inhalt: String, groesse: int, farbe: Color) -> Label:
	return UiStil.text(inhalt, int(groesse * _k), farbe)


func _knopf(inhalt: String, groesse: int, mindest: Vector2) -> Button:
	return UiStil.knopf(inhalt, int(groesse * _k), mindest * _k)


func _klick() -> void:
	if Time.get_ticks_msec() < _ruhig_bis:
		return
	_tick.pitch_scale = randf_range(0.92, 1.08)
	_tick.play()
