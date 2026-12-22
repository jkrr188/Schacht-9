extends SceneTree
## Lichtprobe: ein kleiner Raum mit den Stoffen, Lampen und Gegnern des Bunkers, um Licht, Schatten, Nebel und Helmkamera
## mit echtem Forward+ anzusehen, ohne die ganze Map zu laden (unter Software-Vulkan etwa eine Minute statt zwanzig):
##   VK_ICD_FILENAMES=/usr/share/vulkan/icd.d/lvp_icd.json xvfb-run -a godot --path spiel --rendering-driver vulkan
##       --resolution 960x540 --script res://tests/lichtprobe.gd -- /tmp/fotos [schlüssel=wert …]
## strom=0|1 · lampe=0|1 (Kopflampe) · stufe=0…3 (Grafikstufe) · linse=0|1|2 (Einstellung Helmkamera) · bilder=40 (Bilder
## bis zum Foto) · schwenk=6:3 (Grad je Bild quer:hoch, Bewegungsunschärfe) · schritt=0.07 (Meter je Bild zur Seite) · stoerung=0.7 · blicke=flur,wand,zombie,lampe · name=vorsilbe
## werte="u.tonemap_exposure:1.3|k.energie:9,u.glow_intensity:1" (je Blick ein Foto je Variante, siehe _stellen)

const BREITE := 9.0
const TIEFE := 15.0
const HOEHE := 4.0

var bau: Bau
var licht: Beleuchtung
var welt: Node3D


func _init() -> void:
	Engine.max_physics_steps_per_frame = 240
	var argumente := OS.get_cmdline_user_args()
	var ordner := argumente[0] if argumente.size() > 0 else "/tmp"
	var wahl := {}
	for a in argumente.slice(1):
		var teile := a.split("=", true, 1)
		wahl[teile[0]] = teile[1] if teile.size() > 1 else "1"
	await process_frame
	welt = Node3D.new()
	root.add_child(welt)
	current_scene = welt
	Steuerung.grafik_stufe = int(wahl.get("stufe", "0"))
	_raum()
	var u := Grafik.umwelt()
	var we := WorldEnvironment.new()
	we.environment = u
	we.add_to_group(Grafik.GRUPPE_UMGEBUNG)
	welt.add_child(we)
	Grafik.anwenden(self, Steuerung.grafik_stufe)
	var sp := Spieler.new()
	sp.start_waffe = Steuerung.startwaffe_daten()
	sp.position = Vector3(0, 0.05, TIEFE / 2.0 - 1.2)
	welt.add_child(sp)
	if sp.optik != null:
		sp.kamera.attributes = Lichtstimmung.automatik()
	var hud := Hud.new()
	welt.add_child(hud)
	hud.verbinden(sp.waffe)
	hud.linse.spieler = sp
	if wahl.has("linse"):
		Einstellungen.helmkamera = int(wahl.linse)
	if wahl.get("lampe", "1") != "0":
		sp.grubenlampe_nehmen()
		if wahl.get("lampe", "1") == "2":
			sp.kopflampe.aufruesten()
	if wahl.get("strom", "1") != "0":
		licht.strom_an()
	var regie := Lichtregie.new().einrichten(licht, sp)
	welt.add_child(regie)
	var nebel := Bodennebel.new().einrichten(sp)
	sp.add_child(nebel)
	var blicke := {
		"flur": [Vector3(0.6, 0, TIEFE / 2.0 - 1.0), 0.0, -4.0],
		"wand": [Vector3(-1.6, 0, 1.0), 62.0, -3.0],
		"zombie": [Vector3(1.0, 0, 1.2), 8.0, -3.0],
		"lampe": [Vector3(0.2, 0, 3.6), 4.0, 14.0]}
	var varianten := String(wahl.get("werte", "")).split("|")
	for name: String in String(wahl.get("blicke", "flur,wand")).split(","):
		var blick: Array = blicke[name]
		sp.global_position = blick[0] + Vector3(0, 0.05, 0)
		sp.velocity = Vector3.ZERO
		sp.reset_physics_interpolation()
		sp._blick = Vector2(blick[1], blick[2])
		for i in int(wahl.get("bilder", "40")):
			await process_frame
		if wahl.has("stoerung"):
			hud.linse.stoeren(float(wahl.stoerung), 1.0)
		if wahl.has("schwenk") or wahl.has("schritt"):
			var dreh := String(wahl.get("schwenk", "0")).split_floats(":")
			for i in 3:
				sp._blick += Vector2(dreh[0], dreh[1] if dreh.size() > 1 else 0.0)
				sp.global_position += sp.global_basis.x * float(wahl.get("schritt", "0"))
				sp.reset_physics_interpolation()
				await process_frame
		if wahl.get("hud", "1") == "0":   # nur Bild und Waffe
			for k in hud.get_children():
				if k is CanvasItem and not (k is Linse):
					(k as CanvasItem).visible = false
		for i in varianten.size():
			_stellen(varianten[i], {"u": u, "l": sp.kopflampe.licht if sp.kopflampe else null, "k": sp.kopflampe, "b": sp.kamera.attributes, "n": nebel})
			for j in int(wahl.get("nach", "3" if varianten.size() < 2 else "8")):
				await process_frame
			print("Schatten: %d · Licht am Spieler: %.2f" % [regie.schatten(), sp.tarnung.licht])
			if sp.optik:
				print("Linse: Wölbung %.3f, %d Bilder gerechnet, Sichtfeld %.1f" % [Optik.woelbung, sp.optik.gerechnet, sp.kamera.fov])
			var ziel := "%s/%s%s%s.png" % [ordner, wahl.get("name", ""), name, "_%d" % i if varianten.size() > 1 else ""]
			root.get_texture().get_image().save_png(ziel)
			print("Foto: %s  Bildzeit %.0f ms" % [ziel, 1000.0 / maxf(Engine.get_frames_per_second(), 0.01)])
	quit()


## Zum Abstimmen: „u.tonemap_exposure:1.3,k.energie:9“ setzt Eigenschaften der Umgebung (u), des Lampenkegels (l), der
## Kopflampe (k), der Belichtungsautomatik (b) und des Bodennebels (n).
func _stellen(text: String, ziele: Dictionary) -> void:
	for satz in text.split(",", false):
		var teile := satz.split(":")
		var weg := teile[0].split(".")
		if ziele.get(weg[0]) != null:
			(ziele[weg[0]] as Object).set(weg[1], float(teile[1]))


func _raum() -> void:
	bau = Bau.new(welt)
	bau.ebene = 0xFFFFF
	licht = Beleuchtung.new(bau)
	licht.stimmung = true
	licht.generator = Vector3(0, 0, TIEFE / 2.0)
	welt.add_child(licht)
	var b := BREITE
	var t := TIEFE
	var h := HOEHE
	bau.block(Vector3(0, -0.25, 0), Vector3(b + 1, 0.5, t + 1), Stoffe.hallenboden(Color(0.26, 0.28, 0.28)))
	bau.block(Vector3(0, h + 0.25, 0), Vector3(b + 1, 0.5, t + 1), Stoffe.schalbeton(Color(0.24, 0.24, 0.23)))
	bau.block(Vector3(-b / 2.0 - 0.25, h / 2.0, 0), Vector3(0.5, h, t + 1), Stoffe.ziegel(Color(0.44, 0.2, 0.13)))
	bau.block(Vector3(b / 2.0 + 0.25, h / 2.0, 0), Vector3(0.5, h, t + 1), Stoffe.schalbeton(Color(0.42, 0.41, 0.38)))
	bau.block(Vector3(b / 2.0 - 0.02, 0.7, 0), Vector3(0.04, 1.4, t), Stoffe.fliesen(Color(0.3, 0.48, 0.42), 0.25), false, 0.0, false)
	bau.block(Vector3(0, h / 2.0, t / 2.0 + 0.25), Vector3(b, h, 0.5), Stoffe.schalbeton(Color(0.4, 0.4, 0.38)))
	bau.block(Vector3(0, h / 2.0, -t / 2.0 - 0.25), Vector3(b, h, 0.5), Stoffe.fliesen(Color(0.7, 0.69, 0.62), 0.3))
	for z in [-4.5, 0.0, 4.5]:
		bau.block(Vector3(-b / 2.0 + 0.2, h / 2.0, z), Vector3(0.4, h, 0.5), Stoffe.schalbeton(Color(0.36, 0.36, 0.34)))
		bau.block(Vector3(b / 2.0 - 0.2, h / 2.0, z), Vector3(0.4, h, 0.5), Stoffe.schalbeton(Color(0.36, 0.36, 0.34)))
		bau.block(Vector3(0, h - 0.2, z), Vector3(b, 0.4, 0.35), Stoffe.metall(Color(0.2, 0.2, 0.2), 0.6, 0.6))
	for r in [["aktenschrank", Vector3(-3.7, 0, -2.4), 90.0], ["aktenregal_a", Vector3(-3.9, 0, 2.4), 90.0], ["aggregat", Vector3(3.4, 0, -5.6), -90.0],
			["schreibtisch", Vector3(3.3, 0, 2.2), -90.0], ["fass", Vector3(-1.9, 0, -4.4), 10.0], ["fass", Vector3(-2.6, 0, -4.8), 60.0],
			["stuhl", Vector3(1.3, 0, -0.8), 140.0], ["tisch_kantine", Vector3(-1.4, 0, -1.2), 12.0]]:
		if ResourceLoader.exists("res://assets/bunker/%s.glb" % r[0]):
			Requisit.stellen(bau, r[0], r[1], r[2])
	licht.neonroehre(Vector3(0.2, h - 0.25, -2.2))
	licht.neonroehre(Vector3(-0.4, h - 0.25, 2.6), false, false, false, true)
	licht.haengelampe(Vector3(1.8, h - 1.0, -5.6), true)
	licht.notlampe(Vector3(0, 2.8, -t / 2.0 + 0.1), Vector3(0, 0, 1))
	var stellen := [Vector3(-0.4, 0, -4.2), Vector3(1.6, 0, -1.9)]
	for i in stellen.size():
		var z := ZombieKoerper.laden(welt, ZombieKoerper.VARIANTEN[i * 2], i == 1)
		z.position = stellen[i]
		z.rotation_degrees.y = 25.0 * i
