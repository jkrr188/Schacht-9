extends SceneTree
## Musterraum für die Werkstoffe: je Stoff ein Foto (Wand mit Eckpfeiler, Boden, Decke, zwei Blöcke, eine Requisite) im
## Schein einer Kopflampe. Braucht eine Grafikausgabe (Xvfb mit Software-Vulkan reicht):
##   xvfb-run godot --rendering-method forward_plus --path spiel --script res://tests/foto_stoffe.gd -- <ordner> [stoffe=ziegel,beton] [requisit=schrank]
## Stoffe heißen wie in _muster(). kamera=x:y:z:zx:zy:zz stellt die Kamera, nackt=1 lässt Wände und Decke weg (Häuser).


func _init() -> void:
	_lauf()


func _muster() -> Dictionary:
	return {
		"ziegel": Stoffe.ziegel(), "klinker": Stoffe.ziegel(Color(0.17, 0.1, 0.09)), "kalkziegel": Stoffe.ziegel(Color(0.6, 0.58, 0.52), true),
		"beton": Stoffe.beton(Color(0.36, 0.36, 0.35)), "schalbeton": Stoffe.schalbeton(Color(0.34, 0.34, 0.33)),
		"putz": Stoffe.putz(Color(0.5, 0.46, 0.38)), "putz_glatt": Stoffe.putz(Color(0.45, 0.4, 0.32), 3.0, true),
		"anstrich": Stoffe.anstrich(Color(0.28, 0.36, 0.3)), "fels": Stoffe.fels(), "kopfstein": Stoffe.pflaster(Color(0.24, 0.22, 0.21), 0.95),
		"pflaster": Stoffe.pflaster(), "hallenboden": Stoffe.hallenboden(Color(0.3, 0.31, 0.3)), "nass": Stoffe.nasser_boden(),
		"fliesen": Stoffe.fliesen(Color(0.6, 0.62, 0.58), 0.25), "schach": Stoffe.schachbrett(Color(0.6, 0.58, 0.52), Color(0.12, 0.12, 0.12), 0.6),
		"terrazzo": Stoffe.terrazzo(Color(0.45, 0.42, 0.38)), "linoleum": Stoffe.linoleum(Color(0.3, 0.36, 0.3)), "lochplatte": Stoffe.lochplatte(Color(0.6, 0.57, 0.5)),
		"dielen": Stoffe.dielen(Color(0.3, 0.22, 0.15)), "parkett": Stoffe.holz(Color(0.3, 0.19, 0.11), 0.5, 1.4), "holz": Stoffe.holz(Color(0.28, 0.17, 0.1)),
		"taefelung": Stoffe.taefelung(Color(0.27, 0.16, 0.1)), "paneel": Stoffe.paneel(Color(0.3, 0.33, 0.34)), "riffelblech": Stoffe.riffelblech(Color(0.3, 0.3, 0.3)),
		"tapete": Stoffe.tapete(Color(0.3, 0.1, 0.1)), "teppich": Stoffe.teppich(Color(0.3, 0.05, 0.06)),
		"wellblech": Stoffe.wellblech(), "farbe": Stoffe.farbe(Color(0.3, 0.36, 0.3)), "lack": Stoffe.farbe(Color(0.45, 0.12, 0.09), 0.4),
		"metall": Stoffe.metall(Color(0.3, 0.3, 0.31)), "stahl": Stoffe.metall(Color(0.35, 0.33, 0.3), 0.55),
	}


func _lauf() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args[0].contains("="):
		print("Aufruf: … -- <ordner> [stoffe=ziegel,beton] [requisit=schrank]")
		quit(1)
		return
	var ordner := args[0]
	var wahl := PackedStringArray()
	var requisiten := PackedStringArray(["werkbank"])
	for a in args:
		if a.begins_with("stoffe="):
			wahl = a.get_slice("=", 1).split(",")
		elif a.begins_with("requisit="):
			requisiten = a.get_slice("=", 1).split(",")
	DirAccess.make_dir_recursive_absolute(ordner)
	var muster := _muster()
	for name in wahl:
		if not muster.has(name):
			print("Unbekannter Stoff „%s“. Es gibt: %s" % [name, ", ".join(muster.keys())])
			quit(1)
			return
	var raum := Node3D.new()
	root.add_child(raum)
	var teile: Array[MeshInstance3D] = []
	for t: Array in [[Vector3(0, 1.75, 0), Vector3(7, 3.5, 0.3)], [Vector3(-2.2, 1.75, 0.4), Vector3(0.6, 3.5, 0.5)], [Vector3(0, -0.1, 3), Vector3(7, 0.2, 6)],
			[Vector3(0, 3.6, 3), Vector3(7, 0.2, 6)], [Vector3(-3.5, 1.75, 3), Vector3(0.2, 3.5, 6)], [Vector3(1.6, 0.4, 0.9), Vector3(0.8, 0.8, 0.8)]]:
		var m := MeshInstance3D.new()
		m.mesh = BoxMesh.new()
		(m.mesh as BoxMesh).size = t[1]
		m.position = t[0]
		raum.add_child(m)
		teile.append(m)
	var x := -0.6
	for r in requisiten:
		var netz := Requisit.netz_von(r)
		if netz:
			var mi := MeshInstance3D.new()
			mi.mesh = netz
			mi.position = Vector3(x + netz.get_aabb().size.x * 0.5, 0, 1.0)
			raum.add_child(mi)
			x += netz.get_aabb().size.x + 0.3
	var kamera := Camera3D.new()
	kamera.position = Vector3(1.4, 1.65, 4.6)
	raum.add_child(kamera)
	kamera.look_at(Vector3(-0.7, 1.0, 0))
	kamera.fov = 75
	for a in args:
		if a.begins_with("kamera="):
			var k := a.get_slice("=", 1).split_floats(":")
			kamera.position = Vector3(k[0], k[1], k[2])
			kamera.look_at(Vector3(k[3], k[4], k[5]))
		elif a == "nackt=1":
			for m in teile:
				m.visible = m.position.y < 0.0
	var kopf := SpotLight3D.new()
	kopf.light_color = Color(1.0, 0.94, 0.84)
	kopf.light_energy = 9.0
	kopf.spot_range = 16.0
	kopf.spot_angle = 38.0
	kopf.shadow_enabled = true
	kopf.position = Vector3(0.12, 0.12, 0)
	kamera.add_child(kopf)
	var birne := OmniLight3D.new()
	birne.light_color = Color(1.0, 0.62, 0.3)
	birne.light_energy = 1.6
	birne.omni_range = 7.0
	birne.position = Vector3(-2.6, 3.0, 2.2)
	raum.add_child(birne)
	var welt := WorldEnvironment.new()
	welt.environment = Environment.new()
	welt.environment.background_mode = Environment.BG_COLOR
	welt.environment.background_color = Color(0.01, 0.012, 0.015)
	welt.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	welt.environment.ambient_light_color = Color(0.5, 0.6, 0.7)
	welt.environment.ambient_light_energy = 0.12
	welt.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	welt.environment.ssr_enabled = true
	raum.add_child(welt)
	for name: String in (wahl if not wahl.is_empty() else PackedStringArray(muster.keys())):
		for m in teile:
			m.material_override = muster[name]
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(ordner.path_join(name + ".png"))
	quit()
