extends CanvasLayer
## Die erste Fahrt benutzt die echte Grube. Die Spielzeit steht bis zur Übergabe still.
const DAUER := 10.5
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
	_zeile(nummer, 0.024, 17, Color("efb967"))
	_zeile(text, 0.865, 23, Color("e6e2d7"))
	var sprung := Label.new()
	_zeile(sprung, 0.935, 14, Color("8ba3a2"))
	sprung.text = "LEERTASTE  /  A     ·     ÜBERSPRINGEN"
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
	var szene := 0 if zeit < 3.8 else (1 if zeit < 7.3 else 2)
	var von: float = [0.0, 3.8, 7.3][szene]
	var bis: float = [3.8, 7.3, DAUER][szene]
	var u := smoothstep(von, bis, zeit)
	schwarz.color.a = 1.0 - smoothstep(0.0, 0.36, minf(zeit - von, bis - zeit))
	if szene != schnitt:
		schnitt = szene
		nummer.text = ["SCHACHT   09     /     03:12     ·     LETZTE EINFAHRT", "FORSCHUNGSSTATION     /     QUARANTÄNE", "NOTRUF     /     42 VERMISSTE"][szene]
		text.text = ["„Wir haben die Ader angebohrt. Dann hat sie mit unseren Stimmen geantwortet.“", "„Sie stehen wieder auf. Lass die Schleuse zu!“", "„Hol dir eine Kiste. Finde heraus, was hier unten singt.“"][szene]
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


func _uebergabe() -> void:
	if ende:
		return
	ende = true
	b.process_mode = vorher
	b.spieler.show()
	b.spieler.kamera.make_current()
	kamera.queue_free()
	b.hud.show()
	b.nebenraeume.start()
	queue_free()
