class_name Pausenmenue
extends CanvasLayer
## Pausenmenü über dem angehaltenen Spiel (Esc oder Fenster verliert den Fokus): Weiter, Einstellungen, Neu starten,
## Hauptmenü. Hängt am HUD jeder Map und zeigt sich von selbst, sobald der Baum pausiert ist. Das Bild dahinter wird
## weich und dunkel (UiStil.schleier). Esc oder „Weiter“ spielt weiter; „Neu starten“ und „Hauptmenü“ fragen einmal nach.

const SICHER_MS := 3000   ## so lange gilt der zweite Klick als Bestätigung

var weiter: Button
var einstellungen: Button
var neu: Button
var hauptmenue: Button
var seite: Einstellungsmenue        ## offene Einstellungen (sonst null)
var lage_von := Callable()          ## liefert die Zeile unter dem Titel (Map, Welle, Punkte); setzt das HUD
var _wurzel: Control
var _rand: MarginContainer
var _schleier: ColorRect
var _spalte: VBoxContainer
var _lage: Label
var _fuss: Label                    ## Tastenhinweis unten (Tastatur oder Gamepad)
var _tick: AudioStreamPlayer
var _sicher := {}                   ## Knopf → bis wann der nächste Klick gilt (ms)
var _texte := {}                    ## Knopf → Beschriftung in Ruhe
var _offen := false
var _k := 1.0
var _blende: Tween


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_k = UiStil.masstab(get_viewport())
	_wurzel = Control.new()
	_wurzel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_wurzel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wurzel)
	_schleier = UiStil.schleier()
	_wurzel.add_child(_schleier)
	var rand := MarginContainer.new()
	rand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rand.add_theme_constant_override("margin_left", int(110 * _k))
	rand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_wurzel.add_child(rand)
	_rand = rand
	_spalte = VBoxContainer.new()
	_spalte.alignment = BoxContainer.ALIGNMENT_CENTER
	_spalte.add_theme_constant_override("separation", int(10 * _k))
	_spalte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rand.add_child(_spalte)
	var kopf := UiStil.text("SCHACHT 9  ·  ANGEHALTEN", int(15 * _k), Color(UiStil.AKZENT, 0.95))
	kopf.add_theme_font_override("font", UiStil.gesperrt(6, 0.3))
	_spalte.add_child(kopf)
	var titel := UiStil.text("PAUSE", int(96 * _k), UiStil.KNOCHEN)
	titel.add_theme_font_override("font", UiStil.gesperrt(12, 0.5))
	titel.add_theme_constant_override("outline_size", 0)
	titel.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	titel.add_theme_constant_override("shadow_offset_y", 5)
	titel.add_theme_constant_override("shadow_outline_size", 6)
	_spalte.add_child(titel)
	_lage = UiStil.text("", int(20 * _k), Color(UiStil.KNOCHEN, 0.6))
	_lage.add_theme_font_override("font", UiStil.gesperrt(2))
	_spalte.add_child(_lage)
	_spalte.add_child(UiStil.verlauf(Vector2(520, 2) * _k, UiStil.AKZENT))
	_spalte.add_child(UiStil.abstand(18 * _k))
	weiter = _knopf("Weiter")
	weiter.pressed.connect(weiterspielen)
	einstellungen = _knopf("Einstellungen")
	einstellungen.pressed.connect(einstellungen_oeffnen)
	neu = _knopf("Neu starten")
	neu.pressed.connect(_nachfragen.bind(neu, neu_starten))
	hauptmenue = _knopf("Hauptmenü")
	hauptmenue.pressed.connect(_nachfragen.bind(hauptmenue, zum_menue))
	_spalte.add_child(UiStil.abstand(14 * _k))
	_fuss = UiStil.text("Esc weiter · F3 Hauptmenü · F11 Vollbild", int(16 * _k), Color(1, 1, 1, 0.35))
	_spalte.add_child(_fuss)
	_tick = AudioStreamPlayer.new()
	_tick.stream = Klang.klick()
	_tick.volume_db = -20.0
	add_child(_tick)


func _knopf(text: String) -> Button:
	var b := UiStil.knopf(text, int(26 * _k), Vector2(380, 62) * _k)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.mouse_entered.connect(b.grab_focus)
	b.focus_entered.connect(_klick)
	b.focus_exited.connect(_beruhigen.bind(b))
	_texte[b] = text
	_spalte.add_child(b)
	return b


func _process(_delta: float) -> void:
	var soll := get_tree().paused and not Steuerung.ist_gefangen() and not Steuerung.im_menue()
	if soll and not _offen:
		_oeffnen()
	elif _offen and not soll:
		_schliessen()


func _input(event: InputEvent) -> void:
	if not _offen or seite != null:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		weiterspielen()


func _oeffnen() -> void:
	_offen = true
	visible = true
	_lage.text = str(lage_von.call()) if lage_von.is_valid() else ""
	_lage.visible = _lage.text != ""
	_fuss.text = "Esc weiter · F3 Hauptmenü · F11 Vollbild"
	if Steuerung.pad_aktiv:
		_fuss.text = tr("%s oder %s weiter · %s wählen") % [Belegung.knopf(JOY_BUTTON_START), Belegung.knopf(JOY_BUTTON_B),
			Belegung.knopf(JOY_BUTTON_A)]
	for b: Button in _texte:
		_beruhigen(b)
	if _blende:
		_blende.kill()
	_blende = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_blende.tween_method(_deckung, 0.0, 1.0, 0.25)
	_blende.tween_property(_spalte, "modulate:a", 1.0, 0.3).from(0.0)
	_blende.tween_method(_einzug, 80.0 * _k, 110.0 * _k, 0.35)
	weiter.grab_focus.call_deferred()


func _schliessen() -> void:
	_offen = false
	visible = false
	if seite:
		seite.schliessen()
		seite = null


func _deckung(wert: float) -> void:
	(_schleier.material as ShaderMaterial).set_shader_parameter("deckung", wert)


func _einzug(links: float) -> void:
	_rand.add_theme_constant_override("margin_left", int(links))


func weiterspielen() -> void:
	Steuerung.weiter()


func einstellungen_oeffnen() -> void:
	if seite:
		return
	seite = Einstellungsmenue.new()
	_wurzel.add_child(seite)
	_spalte.visible = false
	seite.geschlossen.connect(_seite_zu)


func _seite_zu() -> void:
	seite = null
	_spalte.visible = true
	if _offen:
		einstellungen.grab_focus()


func neu_starten() -> void:
	get_tree().paused = false
	Steuerung.fangen()
	get_tree().reload_current_scene()


func zum_menue() -> void:
	Steuerung.zum_menue()


## Erster Klick fragt nach („Wirklich?“), der zweite innerhalb von drei Sekunden führt aus.
func _nachfragen(knopf: Button, danach: Callable) -> void:
	if Time.get_ticks_msec() < int(_sicher.get(knopf, 0)):
		_sicher.erase(knopf)
		danach.call()
		return
	_sicher[knopf] = Time.get_ticks_msec() + SICHER_MS
	knopf.text = "Wirklich? Noch mal klicken"


func _beruhigen(knopf: Button) -> void:
	_sicher.erase(knopf)
	knopf.text = _texte[knopf]


func _klick() -> void:
	if not _offen:
		return
	_tick.pitch_scale = randf_range(0.92, 1.08)
	_tick.play()
