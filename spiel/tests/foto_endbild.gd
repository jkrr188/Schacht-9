extends SceneTree
## Werkstattfotos der Waffen-Endbilder (waffen/endbild.gd) vor neutralem Grund, ohne Map (braucht ein Fenster, z. B. Xvfb):
##   godot --path spiel --rendering-method gl_compatibility --script res://tests/foto_endbild.gd -- /tmp/fotos waffe=pumpgun [stufen=0,4,7,10]
## Schlüssel: waffe=pumpgun,sturmgewehr (Kennungen aus Arsenal) · stufen=0,4,7,10 (Waffenstufen, je ein Bild)
##            resonanz=singularitaet (Art der Waffe; „keine“ = ohne Resonanz, nur das Modell) · blick=seite|schraeg|hinten|vorn
##            schuss=0.05 (Sekunden nach einem Schuss: Bewegung der Teile) · takt=2 (Schrotorgel: Register, sonst Zähler)
##            zeit=1.5 (Sekunden laufen lassen, bevor das Foto entsteht) · breit=1 (alle Stufen nebeneinander in ein Bild)

const BLICKE := {
	"seite": [Vector3(-0.02, 0.0, 0.0), Vector3(-90, 0, 0)],
	"schraeg": [Vector3(-0.02, 0.0, 0.0), Vector3(-128, 14, 0)],
	"hinten": [Vector3(-0.02, 0.0, 0.0), Vector3(-158, 12, 0)],
	"vorn": [Vector3(-0.02, 0.0, 0.0), Vector3(-42, 10, 0)],
	"rechts": [Vector3(-0.02, 0.0, 0.0), Vector3(90, 0, 0)],
}


func _init() -> void:
	var argumente := OS.get_cmdline_user_args()
	var ordner := argumente[0] if argumente.size() > 0 else "/tmp"
	var wahl := {}
	for a in argumente.slice(1):
		var teile := a.split("=", true, 1)
		wahl[teile[0]] = teile[1] if teile.size() > 1 else "1"
	_fotos.call_deferred(ordner, wahl)


func _fotos(ordner: String, wahl: Dictionary) -> void:
	await process_frame
	var welt := Node3D.new()
	get_root().add_child(welt)
	current_scene = welt
	var umwelt := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.055, 0.06, 0.065)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.5, 0.55, 0.62)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.5
	umwelt.environment = e
	welt.add_child(umwelt)
	for l: Array in [[Vector3(-50, -150, 0), 1.5, Color(1.0, 0.95, 0.88)], [Vector3(-20, 40, 0), 0.7, Color(0.7, 0.8, 1.0)],
			[Vector3(35, -100, 0), 0.5, Color(1.0, 0.8, 0.6)]]:
		var licht := DirectionalLight3D.new()
		licht.rotation_degrees = l[0]
		licht.light_energy = l[1]
		licht.light_color = l[2]
		licht.light_cull_mask = 0xFFFFF
		welt.add_child(licht)
	var kamera := Camera3D.new()
	kamera.projection = Camera3D.PROJECTION_ORTHOGONAL
	welt.add_child(kamera)
	kamera.make_current()
	var blicke := String(wahl.get("blick", "seite")).split(",")
	var stufen := String(wahl.get("stufen", "0,4,7,10")).split(",")
	var art := String(wahl.get("resonanz", "singularitaet"))
	for kennung in String(wahl.get("waffe", "pumpgun")).split(","):
		for blick in blicke:
			var waffen: Array[Waffe] = []
			var gruppen: Array = [stufen] if wahl.has("breit") else Array(stufen).map(func(s): return [s])
			for gruppe: Array in gruppen:
				for w in waffen:
					w.queue_free()
				waffen.clear()
				var hoehe := 0.0
				var abstand := float(wahl.get("abstand", "0.2"))
				for i in gruppe.size():
					var w := Waffe.new()
					welt.add_child(w)
					w.einrichten(Arsenal.daten(kennung), null, null)
					w.set_process(false)
					w.position = Vector3(0, abstand * ((gruppe.size() - 1) / 2.0 - i), 0)
					for licht in w._lichter:
						licht.visible = false
					var stufe := int(gruppe[i])
					if stufe > 0 and art != "keine":
						w.stufe_setzen(art, stufe)
					elif stufe > 0:
						w.stufe = stufe
						w._anbau_zeigen()
					if wahl.has("takt") and is_instance_valid(w._endbild):
						w._endbild.takt_setzen(int(wahl.takt))
					waffen.append(w)
					hoehe = abstand * gruppe.size()
				var b: Array = BLICKE.get(blick, BLICKE.seite)
				var kasten: AABB = Bau.umriss(waffen[0]._modell)
				kasten = kasten.expand(Vector3(kasten.end.x + 0.75, kasten.get_center().y, 0.0))   # Ausbauteile ragen vorn über den Lauf hinaus
				var skala: float = waffen[0].daten.skala
				var laenge: float = kasten.size.x * skala + 0.08
				kamera.size = maxf(hoehe + 0.06, laenge * 9.0 / 16.0 * 1.12) if wahl.has("breit") else laenge * 9.0 / 16.0 * 1.15
				var dreh := Basis.from_euler(Vector3(deg_to_rad(-b[1].y), deg_to_rad(b[1].x), 0))
				var ziel := Vector3(0.0, (kasten.get_center().y + 0.05) * skala, -kasten.get_center().x * skala)
				kamera.global_position = ziel + dreh * Vector3(0, 0, 2.0)
				kamera.look_at(ziel)
				var zeit := float(wahl.get("zeit", "0.4"))
				if wahl.has("schuss"):
					for w in waffen:
						if is_instance_valid(w._endbild):
							w._endbild.schuss()
					zeit = float(wahl.schuss)
				for w in waffen:
					w.set_process(false)
					if is_instance_valid(w._endbild):
						w._endbild.set_process(true)
				var ende := Time.get_ticks_msec() + int(zeit * 1000.0)
				while Time.get_ticks_msec() < ende:
					await process_frame
				for w in waffen:
					if is_instance_valid(w._endbild):
						w._endbild.set_process(false)
				for n in 3:
					await process_frame
				await RenderingServer.frame_post_draw
				var name := "%s_%s_%s.png" % [kennung, "reihe" if wahl.has("breit") else str(gruppe[0]), blick]
				get_root().get_texture().get_image().save_png(ordner.path_join(name))
				print("Foto: ", name)
			for w in waffen:
				w.queue_free()
	quit()
