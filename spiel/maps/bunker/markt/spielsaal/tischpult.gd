class_name Tischpult
extends CanvasLayer
## Gemeinsamer Grund der Pulte an Bajos Spieltischen (Pokerpult, Blackjackpult): Wer am Tisch sitzt oder steht, hat die
## Maus frei für das Pult und soll in Ruhe spielen können.
##   · Die Maus bleibt frei: Ein Klick neben das Pult fängt sie nicht wieder ein (sonst gingen nur noch Tab und Pfeile),
##     und wird sie doch gefangen (Pause, anderes Fenster), gibt das Pult sie im nächsten Bild wieder frei.
##   · Umsehen geht trotzdem: Zieltaste halten und die Maus ziehen (so lange ist sie gefangen, danach steht der Zeiger
##     wieder, wo er war), am Gamepad der rechte Stick.
##   · Das HUD ruht (Hud.ruhig): kein Fadenkreuz, keine Munition, keine Ziele. Die Waffe ruht über Spieler.arme_weg,
##     das setzen die Tische selbst (je Spieler, auch im Koop).
## Die Pulte rufen oeffnen() beim Zeigen und schliessen() beim Verbergen; ein eigenes _process ruft super(delta).

const Auslage := preload("res://maps/bunker/markt/auslage.gd")
const UMSEHEN := 0.55    ## Maus beim Umsehen am Tisch im Verhältnis zur Empfindlichkeit im Spiel

var b: Bunker
var a := Auslage.new(1.0)   ## Maße der Klub-Menüs, setzt das Pult in _masse nach der Fenstergröße
var umsehen := false     ## Zieltaste gehalten: die Maus dreht den Blick
var _zeiger := Vector2.ZERO   ## wo der Mauszeiger vor dem Umsehen stand


func oeffnen() -> void:
	visible = true
	umsehen = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if b.hud:
		b.hud.ruhig = true


func schliessen() -> void:
	visible = false
	umsehen = false
	if b.hud:
		b.hud.ruhig = false
	if not b.regie.vorbei and not b.spieler.tot:
		Steuerung.fangen()


func _process(delta: float) -> void:
	if not visible:
		return
	if umsehen and not Input.is_action_pressed("zielen"):
		_umsehen(false)   # losgelassen, während das Fenster etwas anderes hatte
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not umsehen and not get_tree().paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE   # nach der Pause oder einem Fensterwechsel: das Pult braucht die Maus
	var sp := b.spieler
	if not is_instance_valid(sp) or sp.tot or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return   # gefangen dreht der Spieler den Stick selbst
	var stick := Input.get_vector("blick_links", "blick_rechts", "blick_hoch", "blick_runter")
	if stick != Vector2.ZERO:
		sp.blick_drehen(Gamepad.blick(stick, 0.0, Steuerung.blick_umkehren) * Steuerung.pad_stufe * delta)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if (event is InputEventMouseButton or event is InputEventKey) and event.is_action("zielen") and not event.is_echo():
		_umsehen(event.is_pressed())
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and umsehen:
		var sp := b.spieler
		if is_instance_valid(sp) and not sp.tot:
			var m := event as InputEventMouseMotion
			var hoch := m.relative.y if Steuerung.blick_umkehren else -m.relative.y
			sp.blick_drehen(Vector2(m.relative.x, hoch) * Steuerung.empfindlichkeit * UMSEHEN * 57.2958)
		get_viewport().set_input_as_handled()   # nicht noch einmal über Spieler._unhandled_input


## Umsehen an: Maus fangen (sonst endet der Blick am Bildrand), aus: Zeiger zurück, wo er war.
func _umsehen(an: bool) -> void:
	if an == umsehen:
		return
	umsehen = an
	if an:
		_zeiger = get_viewport().get_mouse_position()
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		Input.warp_mouse(_zeiger)


## Zwei leise Zeilen rechts unten im Pult: die Regel des Tischs und wie man sich umsieht (Taste nach Belegung).
func _hinweise(regel: String) -> Control:
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation", 0)
	var farbe := Color(Auslage.KNOCHEN, 0.5)
	var umsehen_ := Sprache.t("%s: umsehen") % Belegung.richtungen_text(Belegung.BLICK, true) if Steuerung.pad_aktiv \
		else Sprache.t("%s halten: umsehen") % Steuerung.taste("zielen")
	spalte.add_child(a.text(umsehen_ + "  ·  " + Sprache.t("Bajo hält das Tor, solange du am Tisch bist"), 15, farbe))
	spalte.add_child(a.text(regel, 15, farbe))
	for l in spalte.get_children():
		(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return spalte


## Klicks, die kein Knopf des Pults nimmt, enden hier: sonst finge Steuerung die Maus wieder ein (Klick ins Fenster).
func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventMouseButton:
		get_viewport().set_input_as_handled()
