extends Control
## Trophy wall. Only six models exist at a time, in a separate world.
var welt := SubViewport.new()
var wand: Node3D
var seite := 0
var eintraege: Array = []
var titel := Label.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var h := Steuerung.herausforderungen
	for id in Arsenal.ALLE+Arsenal.SONDER:
		if int(h.abschuesse.get(id,0))>0: eintraege.append(id)
	for id: String in h.abschuesse:
		if id.begins_with("relikt/") and int(h.abschuesse[id])>0: eintraege.append(id)
	eintraege.sort_custom(func(x,y): return h.abschuesse[x] > h.abschuesse[y])
	var rahmen := SubViewportContainer.new()
	rahmen.stretch = true
	rahmen.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(rahmen)
	welt.own_world_3d = true
	rahmen.add_child(welt)
	var kamera := Camera3D.new()
	welt.add_child(kamera)
	kamera.position = Vector3(0,0,6)
	kamera.projection = Camera3D.PROJECTION_ORTHOGONAL
	kamera.size = 4.65
	var licht := DirectionalLight3D.new()
	welt.add_child(licht)
	licht.rotation_degrees = Vector3(-24,-28,0)
	licht.light_energy = 1.65
	var rand := OmniLight3D.new()
	rand.position = Vector3(-2,1.8,1.2)
	rand.light_color = Color("ffc085")
	rand.light_energy = 4.0
	welt.add_child(rand)
	titel.set_anchors_and_offsets_preset(PRESET_CENTER_TOP)
	titel.grow_horizontal = GROW_DIRECTION_BOTH
	titel.position.y = 25
	titel.add_theme_font_size_override("font_size",24)
	add_child(titel)
	var tasten := HBoxContainer.new()
	tasten.set_anchors_and_offsets_preset(PRESET_CENTER_BOTTOM)
	tasten.grow_horizontal = GROW_DIRECTION_BOTH
	tasten.position.y = -75
	add_child(tasten)
	for i in [-1,0,1]:
		var k := Button.new()
		k.text = ["‹", "EXIT", "›"][i+1]
		k.custom_minimum_size = Vector2(100,44)
		tasten.add_child(k)
		k.pressed.connect(_wechsel.bind(i))
		if i == 0: k.grab_focus()
		else: k.disabled = eintraege.size() <= 6
	_wechsel(1)

func _wechsel(i: int) -> void:
	if i == 0:
		queue_free()
		return
	var anzahl := maxi(1,ceili(eintraege.size()/6.0))
	seite = posmod(seite+i,anzahl) if wand else 0
	if wand: wand.queue_free()
	wand = Node3D.new()
	welt.add_child(wand)
	var h := Steuerung.herausforderungen
	titel.text = "SCHACHT 9   /   %02d — %02d   /   %s" % [seite+1,anzahl,"◆ OBSIDIAN" if h.siegel9 else "ARCHIVE"]
	var bau := Bau.new(wand)
	var eisen := Stoffe.metall(Color("242b2d"),0.54,0.65)
	var gold := Stoffe.leucht(Color("ffa858"),1.1)
	bau.block(Vector3(0,0,-0.5),Vector3(14,7,0.2),eisen,false)
	for j in 6:
		var ort := Vector3((j%2-0.5)*2.95,1.18-(j/2)*1.18,0)
		bau.block(ort+Vector3(0,0,-0.3),Vector3(2.85,1.11,0.12),eisen,false)
		bau.block(ort+Vector3(0,0.52,-0.2),Vector3(2.5,0.012,0.04),gold,false)
		var schrift := Label3D.new()
		wand.add_child(schrift)
		schrift.position = ort + Vector3(0,-0.418,0.35)
		schrift.pixel_size = 0.002
		schrift.font_size = 30
		schrift.text = "—   /   0 KILLS"
		if seite*6+j >= eintraege.size(): continue
		var id: String = eintraege[seite*6+j]
		var relikt := id.trim_prefix("relikt/") if id.begins_with("relikt/") else ""
		var d := Arsenal.daten(id)
		var modell := Waffe.modell_bauen(d,relikt)
		wand.add_child(modell)
		var box := Bau.umriss(modell)
		var faktor := minf(2.4/maxf(box.size.x,0.01),0.72/maxf(box.size.y,0.01))
		modell.scale = Vector3.ONE*faktor
		modell.position = ort + Vector3.UP*0.08 - box.get_center()*faktor
		schrift.text = "%s   /   %06d   /   P%d" % [relikt if relikt!="" else d.name,h.abschuesse[id],h.rang(id)]
		schrift.modulate = Color(h.METALL[h.rang(id)])
