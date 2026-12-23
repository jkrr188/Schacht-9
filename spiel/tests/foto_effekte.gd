extends SceneTree
## Effektbühne: kleiner dunkler Raum mit Kopflampe, fünf Zombies und der Waffe in der Hand, um Waffen und ihre Effekte mit
## echtem Forward+ anzusehen, ohne eine Map zu laden (unter Software-Vulkan etwa eine Minute; ein Bogen je Eintrag):
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a -s "-screen 0 1700x1000x24" godot --path spiel --rendering-driver vulkan \
##       --rendering-method forward_plus --fixed-fps 60 --resolution 960x540 --script res://tests/foto_effekte.gd -- <ordner> liste=singularitaet:10:wirkung [schlüssel=wert …]
## liste=art:stufe:was,…  was: wirkung (Effekt an der Gruppe) · treffer (ein Treffer) · tod (Kill, Tod der Resonanz) · schuss (Waffe feuert:
##            Mündung, Spur, Einschlag) · hand (Waffe in der Hand) · granate · kern (Resonanzkern) · siegel (Zeichen der Artefakte) · dauer (sechs Schüsse Dauerfeuer) ·
##            aufstieg (die Waffe steigt in der Hand auf diese Stufe) · ruestwerk, stimmwerk (Show der Maschine, Schuss des Rüstwerks bei Bild 402)
##            · vitrine, vitrinehieb (alle Waffen nebeneinander), vitrinesonder
##            art „keine“ = Waffe ohne Resonanz
## bilder=3,10,24,45 (Foto nach so vielen Bildern zu 1/60 s, nebeneinander auf dem Bogen; spalten=2) · waffe=sturmgewehr (Kennung)
## ort=0:1.6:2.4 schau=0:1:-2.4 (eigene Kamera statt der Augen des Spielers) · fov=60 · nah=1 (Kamera dicht an der Gruppe) · zielen=1 · lampe=0 (ohne Kopflampe)
## schnell=1 (Entwurf ohne Nebel) · ausschnitt=0.5:0.5:0.45:0.5 (Teil des Bilds, z. B. nur die Waffe) · leben=1 (Leben der Zombies: die Wirkung tötet) · zeile=1 (Zombies hintereinander) · name=vorsilbe · einzeln=1 (keine Bögen) · groesse=1120x630 · takt=2 (Zähler der Waffe) · geladen=1

const BREITE := 9.0
const TIEFE := 12.0
const HOEHE := 3.8

const OHNE_ZOMBIES := ["hand", "aufstieg", "ruestwerk", "stimmwerk", "vitrine", "vitrinehieb", "vitrinesonder"]
var welt: Node3D
var sp: Spieler
var maschine: Node3D
var wahl := {}


func _init() -> void:
	Engine.max_physics_steps_per_frame = 240
	var argumente := OS.get_cmdline_user_args()
	var ordner := argumente[0] if argumente.size() > 0 else "/tmp"
	for a in argumente.slice(1):
		var teile := a.split("=", true, 1)
		wahl[teile[0]] = teile[1] if teile.size() > 1 else "1"
	await process_frame
	DirAccess.make_dir_recursive_absolute(ordner)
	Steuerung.grafik_stufe = int(wahl.get("stufe", "0"))
	var g := String(wahl.get("groesse", "1120x630")).split("x")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(int(g[0]), int(g[1]))
	for eintrag in String(wahl.get("liste", "singularitaet:10:wirkung")).split(",", false):
		await _eintrag(ordner, eintrag)
	quit()


func _eintrag(ordner: String, eintrag: String) -> void:
	var teile := eintrag.split(":")
	var art := teile[0]
	var stufe := int(teile[1]) if teile.size() > 1 else 10
	var was := teile[2] if teile.size() > 2 else "wirkung"
	RenderingServer.render_loop_enabled = false
	if is_instance_valid(welt):
		welt.queue_free()
		for i in 3:
			await process_frame
	seed(int(wahl.get("wuerfel", "7")))
	_raum()
	var kennung := String(wahl.get("waffe", "sturmgewehr"))
	sp = Spieler.new()
	sp.start_waffe = Arsenal.daten(kennung)
	sp.position = Vector3(0, 0.05, 2.6)
	welt.add_child(sp)
	for i in 3:
		await process_frame
	var w := sp.waffe
	if stufe > 0 and Resonanz.ARTEN.has(art):
		w.stufe_setzen(art, stufe - 1 if was in OHNE_ZOMBIES and was != "hand" else stufe)
	if wahl.has("takt"):
		w.takt = int(wahl.takt)
	w.sonder_geladen = wahl.has("geladen")
	var kopf: SpotLight3D = null
	var eigene := wahl.has("ort") or wahl.has("nah")
	if wahl.get("lampe", "1") != "0" and not eigene:   # wie im Spiel: Lampe am Helm, die Waffe bekommt nur Streulicht
		sp.grubenlampe_nehmen()
		sp.kopflampe.voll_machen()
	elif wahl.get("lampe", "1") != "0":
		kopf = SpotLight3D.new()
		kopf.light_color = Color(1.0, 0.94, 0.84)
		kopf.light_energy = 7.0
		kopf.spot_range = 15.0
		kopf.spot_angle = 40.0
		kopf.shadow_enabled = true
		kopf.position = Vector3(0.12, 0.14, 0)
		sp.kamera.add_child(kopf)
	var zombies: Array[Zombie] = []
	if was not in OHNE_ZOMBIES:
		for i in 5:
			var ort := Vector3((i - 2) * 1.05, 0, -2.2 + absf(i - 2) * 0.5)
			if wahl.has("zeile"):
				ort = Vector3(0.12 * (i % 2), 0, -1.6 - i * 0.8)
			var z := Zombie.new().einrichten({"sorte": ZombieKoerper.VARIANTEN[i % ZombieKoerper.VARIANTEN.size()], "leben": float(wahl.get("leben", "1.0e6")),
				"tempo": 1.0, "gang": Wellen.Gang.SCHLURFEN, "schaden": 0.0, "ziel": sp})
			welt.add_child(z)
			z.global_position = ort
			z.rotation.y = [0.2, -0.3, 0.1, 0.25, -0.2][i]
			z._aufgetaucht()
			z.set_physics_process(false)
			zombies.append(z)
	if wahl.has("zielen"):
		w.zielen = 1.0
		w.set_process(false)
		w.position = w.position_visier()
		w.rotation = Vector3.ZERO
		sp.kamera.fov = w.werte.fov_visier
	if was.begins_with("vitrine"):
		_vitrine(was)
	if was in ["ruestwerk", "stimmwerk"]:
		maschine = Ruestwerk.new() if was == "ruestwerk" else Resonanzkammer.new()
		welt.add_child(maschine)
		var bau := Bau.new(welt)
		bau.ebene = 0xFFFFF
		if maschine is Ruestwerk:
			(maschine as Ruestwerk).aufstellen(bau, Vector3(0, 0, -2.2), 0.0, null, 0xFFFFF)
		else:
			(maschine as Resonanzkammer).aufstellen(bau, Vector3(0, 0, -2.4), Vector3.BACK, null, 0xFFFFF)
		maschine.set("strom_da", func() -> bool: return true)
	var kamera := sp.kamera
	if wahl.has("ort") or wahl.has("nah"):
		kamera = Camera3D.new()
		welt.add_child(kamera)
		var o := String(wahl.get("ort", "0.9:1.5:0.6")).split_floats(":")
		var s := String(wahl.get("schau", "0:1.0:-2.2")).split_floats(":")
		kamera.position = Vector3(o[0], o[1], o[2])
		kamera.look_at(Vector3(s[0], s[1], s[2]))
		kamera.fov = float(wahl.get("fov", "62"))
		kamera.make_current()
		if kopf:
			kopf.reparent(kamera, false)
	# Aufwärmen: Waffe oben, Reflexe, Nebel und Schatten eingeschwungen
	for i in 70:
		await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 6:
		await process_frame
	RenderingServer.render_loop_enabled = false
	Wirkung.immer = true
	_ausloesen(art, stufe, was, zombies)
	Wirkung.immer = false
	var bilder: Array[Image] = []
	var bild := 0
	var feuern := 6 if was == "dauer" else 0
	for ziel in String(wahl.get("bilder", "3,10,24,45")).split_floats(","):
		while bild < int(ziel):
			if feuern > 0 and bild % 5 == 0:
				feuern -= 1
				w._abklingen = 0.0
				w.schiessen()
			RenderingServer.render_loop_enabled = int(ziel) - bild <= 2
			await process_frame
			bild += 1
		await RenderingServer.frame_post_draw
		var foto := root.get_texture().get_image()
		if wahl.has("ausschnitt"):   # x:y:breit:hoch als Anteile des Bilds
			var a := String(wahl.ausschnitt).split_floats(":")
			var gr := Vector2(foto.get_size())
			foto = foto.get_region(Rect2i(Vector2i(Vector2(a[0], a[1]) * gr), Vector2i(Vector2(a[2], a[3]) * gr)))
		bilder.append(foto)
		RenderingServer.render_loop_enabled = false
	var name := "%s%s_%s_%d_%s" % [wahl.get("name", ""), kennung, art, stufe, was]
	if wahl.has("einzeln"):
		for i in bilder.size():
			bilder[i].save_png(ordner.path_join("%s_%d.png" % [name, i]))
	else:
		_bogen(bilder, mini(int(wahl.get("spalten", "2")), bilder.size())).save_png(ordner.path_join(name + ".png"))
	print("Foto: ", name)


## Alle Waffen (oder alle Nahkampfwaffen) an einer Tafel, zum Vergleichen der Werkstoffe. Am besten mit ort=0:1.55:0.2 schau=0:1.5:-3 fov=50.
func _vitrine(was: String) -> void:
	var hieb := was == "vitrinehieb"
	var liste: Array = Nahkampf.ALLE if hieb else (Arsenal.SONDER if was == "vitrinesonder" else Arsenal.ALLE)
	var spalten := 3
	for i in liste.size():
		var modell: Node3D = Nahkampfmodell.bauen(liste[i], true) if hieb else Waffe.modell_bauen(Arsenal.daten(liste[i]))
		if hieb:
			modell.basis = Basis(Vector3.BACK, -PI / 2) * Basis(Vector3.UP, PI / 2)   # liegt quer, flache Seite zum Betrachter
			modell.scale = Vector3.ONE * 0.62
			for k: ShaderMaterial in modell.get_meta("klingen", []):
				k.set_shader_parameter("blut", 0.7 if i % 2 else 0.0)
		else:
			modell.scale = Vector3.ONE * Arsenal.daten(liste[i]).skala * 1.5
		var halter := Node3D.new()
		welt.add_child(halter)
		halter.add_child(modell)
		halter.position = Vector3((i % spalten - 1) * 0.78 - 0.2, 2.05 - (i / spalten) * 0.26, -1.3)
	var licht := SpotLight3D.new()
	licht.light_energy = 2.6
	licht.spot_angle = 60.0
	licht.spot_range = 6.0
	licht.position = Vector3(-1.2, 3.0, 0.4)
	welt.add_child(licht)
	licht.look_at(Vector3(0, 1.5, -1.3))


func _bogen(bilder: Array[Image], spalten: int) -> Image:
	var g := bilder[0].get_size()
	var zeilen := ceili(float(bilder.size()) / spalten)
	var bogen := Image.create(g.x * spalten + 4 * (spalten - 1), g.y * zeilen + 4 * (zeilen - 1), false, Image.FORMAT_RGB8)
	for i in bilder.size():
		bilder[i].convert(Image.FORMAT_RGB8)
		bogen.blit_rect(bilder[i], Rect2i(Vector2i.ZERO, g), Vector2i((i % spalten) * (g.x + 4), (i / spalten) * (g.y + 4)))
	return bogen


func _ausloesen(art: String, stufe: int, was: String, zombies: Array[Zombie]) -> void:
	var w := sp.waffe
	var vorne := Vector3(0, 0, -1)
	match was:
		"aufstieg":
			w.stufe_setzen(art, stufe)
		"ruestwerk":
			(maschine as Ruestwerk).aufladen(sp, stufe)
		"stimmwerk":
			(maschine as Resonanzkammer).aufladen(sp, art, stufe)
	if was in OHNE_ZOMBIES or was == "dauer":
		return
	if was == "schuss":
		w._abklingen = 0.0
		w.schiessen()
		return
	var mitte := zombies[2]
	var punkt := mitte.global_position + Vector3(0.05, 1.15, 0.2)
	match was:
		"granate":
			for z in zombies:
				z.leben = 150.0
			Granate.druckwelle(welt, mitte.global_position + Vector3(0, 0, 0.9), sp)
		"siegel":   # die Zeichen der sechs Artefakte nebeneinander, das siebte ist der Eispanzer
			var alle := [["Vesper IX", "ff4057"], ["Null Kelvin", "7be0ff"], ["Entgleisung", "ff9a3c"], ["Sender 03:12", "8effc8"], ["Titanenherz", "ffb070"], ["Erbsünde", "ffd070"]]
			for i in alle.size():
				Waffe.Glanz.zeigen(welt, alle[i][0], Vector3(i * 0.75 - 1.9, 1.35, -0.9), Color(alle[i][1]), 0.6, 0.6, vorne)
			Waffe.Glanz.zeigen(welt, "Eispanzer", mitte.global_position, Color("7be0ff"), 0.6, 1.0, vorne)
		"kern":
			Granate.kern_zuenden(welt, mitte.global_position + Vector3(0, 0, 0.9), art, stufe, 80.0, sp)
		"treffer":
			Resonanztreffer.treffer(welt, mitte, art, stufe, punkt, vorne, false, sp)
		"tod":
			for z: Zombie in [mitte, zombies[0], zombies[4]]:
				z.leben = 1.0
				z.treffer(10.0, &"koerper", z.global_position + Vector3(0, 1.1, 0.2), vorne)
				Resonanztod.ausloesen(welt, z, art, stufe, vorne, sp)
		_:
			match art:
				"ueberspannung":
					for i in int(Resonanz.werte(art, stufe).ladung):
						Wirkung.ausloesen(w, mitte, 10.0, &"koerper", punkt, vorne, false)
				"echo", "seelenfaden":
					for z: Zombie in [mitte, zombies[0]]:
						z.leben = 1.0
						var tot: bool = z.treffer(10.0, &"koerper", z.global_position + Vector3(0, 1.1, 0.2), vorne)
						Wirkung.ausloesen(w, z, 10.0, &"koerper", z.global_position + Vector3(0, 1.1, 0.2), vorne, tot)
				_:
					Wirkung.ausloesen(w, mitte, 10.0, &"koerper", punkt, vorne, false)


func _raum() -> void:
	welt = Node3D.new()
	root.add_child(welt)
	current_scene = welt
	var bau := Bau.new(welt)
	bau.ebene = 0xFFFFF
	var b := BREITE
	var t := TIEFE
	var h := HOEHE
	bau.block(Vector3(0, -0.25, 0), Vector3(b + 1, 0.5, t + 1), Stoffe.hallenboden(Color(0.26, 0.28, 0.28)))
	bau.block(Vector3(0, h + 0.25, 0), Vector3(b + 1, 0.5, t + 1), Stoffe.schalbeton(Color(0.24, 0.24, 0.23)))
	bau.block(Vector3(-b / 2.0 - 0.25, h / 2.0, 0), Vector3(0.5, h, t + 1), Stoffe.ziegel(Color(0.44, 0.2, 0.13)))
	bau.block(Vector3(b / 2.0 + 0.25, h / 2.0, 0), Vector3(0.5, h, t + 1), Stoffe.schalbeton(Color(0.42, 0.41, 0.38)))
	bau.block(Vector3(0, h / 2.0, t / 2.0 + 0.25), Vector3(b, h, 0.5), Stoffe.schalbeton(Color(0.4, 0.4, 0.38)))
	bau.block(Vector3(0, h / 2.0, -t / 2.0 - 0.25), Vector3(b, h, 0.5), Stoffe.ziegel())
	for x in [-3.2, 3.2]:
		bau.block(Vector3(x, h / 2.0, -t / 2.0 + 0.2), Vector3(0.5, h, 0.4), Stoffe.schalbeton(Color(0.36, 0.36, 0.34)))
	Requisit.stellen(bau, "fass", Vector3(-3.6, 0, -4.6), 10.0)
	Requisit.stellen(bau, "fass", Vector3(-3.0, 0, -5.2), 60.0)
	var birne := OmniLight3D.new()
	birne.light_color = Color(1.0, 0.62, 0.3)
	birne.light_energy = 1.3
	birne.omni_range = 7.0
	birne.position = Vector3(3.2, 3.1, -4.2)
	birne.shadow_enabled = true
	welt.add_child(birne)
	var u := Environment.new()
	u.background_mode = Environment.BG_COLOR
	u.background_color = Color(0.01, 0.012, 0.015)
	u.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	u.ambient_light_color = Color(0.32, 0.38, 0.48)
	u.ambient_light_energy = 0.2
	u.tonemap_mode = Environment.TONE_MAPPER_AGX
	u.tonemap_exposure = 1.1
	u.ssao_enabled = true
	u.ssao_radius = 1.4
	u.ssao_intensity = 2.2
	u.glow_enabled = true
	u.glow_intensity = 0.7
	u.glow_bloom = 0.06
	u.glow_hdr_threshold = 1.1
	u.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	u.volumetric_fog_enabled = true
	u.volumetric_fog_density = 0.024
	u.volumetric_fog_albedo = Color(0.75, 0.8, 0.85)
	u.volumetric_fog_anisotropy = 0.35
	u.volumetric_fog_length = 24.0
	u.adjustment_enabled = true
	u.adjustment_contrast = 1.08
	u.adjustment_saturation = 0.92
	if wahl.has("schnell"):   # Entwurf: ohne Nebel und Umgebungsschatten, etwa halbe Zeit
		u.volumetric_fog_enabled = false
		u.ssao_enabled = false
		birne.shadow_enabled = false
	Grafik.farbstimmung(u)
	var we := WorldEnvironment.new()
	we.environment = u
	welt.add_child(we)
