extends CanvasLayer
## Die erste Fahrt benutzt die echte Grube. Die Spielzeit steht bis zur Übergabe still.
const TAKT := 4.5
const DAUER := 3 * TAKT
const FUNK := [
	"Lejla to Shaft Nine. Forty-two miners went down. Nobody came back.",
	"At 06:00 the mine broadcasts the infection. Restore power so we can stop it.",
	"Wait. I count forty-three signals. The last one is wearing your watch."
]
const TEXTE := [
	"Lejla an Schacht 9. 42 Bergleute sind eingefahren. Keiner kam zurück.",
	"Um 06:00 sendet die Grube die Infektion. Wir brauchen Strom, um sie aufzuhalten.",
	"Warte. Ich zähle 43 Signale. Das letzte trägt deine Uhr."
]
var b: Bunker
var kamera := Camera3D.new()
var zeit := 0.0
var schnitt := -1
var text := Label.new()
var nummer := Label.new()
var schwarz := ColorRect.new()
var vorher: Node.ProcessMode
var ende := false


func abfahrt(bunker: Bunker) -> void:
	b = bunker
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 90
	b.add_child(self)
	vorher = b.process_mode
	b.process_mode = Node.PROCESS_MODE_DISABLED
	b.hud.hide()
	b.spieler.hide()
	b.raumschlaf._setzen(BunkerPlan.KRATER, true)
	b.add_child(kamera)
	kamera.fov = 77
	kamera.near = 0.04
	kamera.make_current()
	for unten in [false, true]:
		var rand := ColorRect.new()
		add_child(rand)
		rand.color = Color("050708")
		rand.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		if unten:
			rand.anchor_top = 0.84
		else:
			rand.anchor_bottom = 0.085
	_zeile(nummer, 0.024, 22, Color("efb967"))
	_zeile(text, 0.865, 26, Color("e6e2d7"))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.anchor_top = 0.84
	text.anchor_bottom = 0.934
	var sprung := Label.new()
	_zeile(sprung, 0.935, 18, Color("8ba3a2"))
	sprung.text = "SPACE  /  A     ·     SKIP" if Sprache.englisch() else "LEERTASTE  /  A     ·     ÜBERSPRINGEN"
	add_child(schwarz)
	schwarz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	schwarz.color = Color.BLACK
	_process(0)


func _zeile(l: Label, y: float, groesse: int, farbe: Color) -> void:
	add_child(l)
	l.anchor_top = y
	l.anchor_right = 1
	l.anchor_bottom = y + 0.054
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", groesse)
	l.modulate = farbe


func _input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_accept") or e.is_action_pressed("pause") or (e is InputEventKey and e.pressed and e.keycode == KEY_SPACE):
		get_viewport().set_input_as_handled()
		_uebergabe()


func _ton(datei: String, pegel: float, tempo: float) -> void:
	var a := AudioStreamPlayer.new()
	a.stream = load("res://assets/klang/" + datei + ".ogg")
	add_child(a)
	a.volume_db = pegel
	a.pitch_scale = tempo
	a.play()


func _process(delta: float) -> void:
	if ende:
		return
	zeit += minf(delta, 0.1)
	if zeit >= DAUER:
		_uebergabe()
		return
	var m := BunkerPlan.krater_mitte()
	var abschnitt := int(zeit / TAKT)
	var szene := abschnitt
	var von := abschnitt * TAKT
	var bis := von + TAKT
	var u := 0.4 + 0.18*smoothstep(von,bis,zeit)
	schwarz.color.a = 1.0 - smoothstep(0.0, 0.36, minf(zeit - von, bis - zeit))
	if szene != schnitt:
		schnitt = szene
		nummer.text = ["S–09     /     02:00     ·     042", "06:00     /     200 KM", "043     /     "+("YOUR ID" if Sprache.englisch() else "DEINE KENNUNG")][szene]
		text.text = FUNK[abschnitt] if Sprache.englisch() else TEXTE[abschnitt]
		_ton(["spaceEngineLow_000", "impactMetal_heavy_001", "forceField_000"][szene], -10, 0.76)
	match szene:
		0:
			kamera.position = m + Vector3(-6 + 4*u, 8.5 - 5*u, -10.5)
			kamera.look_at(m + Vector3(1, -3.2, 4))
		1:
			kamera.position = m + Vector3(-7.8 - 1.4*u, 2.4 - 0.6*u, -6.5 + 2.0*u)
			kamera.look_at(m + Vector3(-12.2, 1.95, -4.7))
		2:
			kamera.position = m + Vector3(8.7, -7.0 - 3.0*u, 0.1 - u)
			kamera.look_at(m + Vector3(7, -9.8, -7.4))


func _exit_tree() -> void:
	Tonband.schweigen(self)


func _uebergabe() -> void:
	if ende:
		return
	ende = true
	b.process_mode = vorher
	b.spieler.show()
	b.spieler.kamera.make_current()
	kamera.queue_free()
	b.hud.show()
	if Steuerung.guide:
		b.regie._pause = maxf(b.regie._pause, 22.0)
	b.nebenraeume.start()
	queue_free()
