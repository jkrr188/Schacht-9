extends SceneTree
## Leistungsmessung im Bunker: misst an festen Blickpunkten, wie lange ein Bild auf Grafikkarte und Prozessor dauert.
## Strom ist an, vor dem Spieler laufen Zombies. Ausgabe je Grafikstufe und Blickpunkt, am Ende als Tabelle.
##   python3 messen.py                      (Fenster 2560 × 1440, alle Stufen; ruft dieses Skript auf)
##   godot --path spiel --script res://tests/messen.gd -- [stufen=0,1] [bilder=240] [zombies=12] [ansichten=halle,krater]
##         [lichtblick=aus]   (alle Lampen an lassen, zum Vergleich mit dem Lichtblick)
##         [raumschlaf=aus]   (alle Räume wach lassen, zum Vergleich mit dem Raumschlaf: sonst ruhen Räume, die mehr als
##                             einen Raum vom Spieler entfernt sind, und alles auf anderen Etagen)
##         [alt=1]            (Kantenglättung, Spiegelungen, Nebel wie vor Dezember 2026: Grafik.wie_frueher)
##         [fotos=/ordner]    (nach jeder Messung ein Bild <stufe>-<ansicht>.png, zum Vergleich zweier Läufe)
## Mit --gpu-profile (macht messen.py) druckt Godot jedes Bild die Zeit jedes Arbeitsschritts; die Zeilen
## „MESSUNG …“ grenzen ab, welche Bilder zu welcher Stufe und Ansicht gehören.
## Stufen: 0 Ultra, 1 Hoch, 2 Mittel, 3 Leistung (siehe Grafik).

## Blickpunkte im Rohmaß des Grundrisses (x, z, Blickrichtung: 0 = Norden, 90 = Westen, -90 = Osten, 180 = Süden)
const ANSICHTEN := {
	"halle": [0.0, 9.0, 0.0],
	"brecher": [-16.0, 5.0, 90.0],
	"kaue": [25.0, 24.0, -90.0],
	"stimmlabor": [-25.0, 24.0, 90.0],
	"turbine": [33.0, 37.5, 180.0],
	"reaktor": [0.0, 46.5, 180.0],
	"krater": [0.0, 15.2, 180.0],       # vom Balkon der Schachthalle: der ganze Krater im Bild
}


func _init() -> void:
	Grubengrusel.an = false   # nichts Gewürfeltes in der Messung (Lauernde, Schreckmomente, Ereignisse der Grube)
	var wahl := {}
	for a in OS.get_cmdline_user_args():
		var teile := a.split("=", true, 1)
		wahl[teile[0]] = teile[1] if teile.size() > 1 else "1"
	Engine.max_physics_steps_per_frame = 240
	var stufen: Array[int] = []
	for s in String(wahl.get("stufen", "0,1,2,3")).split(",", false):
		stufen.append(int(s))
	var bilder := int(wahl.get("bilder", "240"))
	var namen: PackedStringArray = String(wahl.get("ansichten", ",".join(ANSICHTEN.keys()))).split(",", false)
	var laden := Time.get_ticks_msec()
	change_scene_to_file.call_deferred("res://maps/bunker/bunker.tscn")
	while current_scene == null or not current_scene.is_node_ready():
		await process_frame
	await process_frame   # das erste Bild erzeugt die Rauschtexturen (Stoffe.fertigstellen)
	var ladezeit := (Time.get_ticks_msec() - laden) / 1000.0
	var bunker := current_scene as Bunker
	if wahl.get("raumschlaf", "an") == "aus":
		bunker.raumschlaf.abschalten(true)
	bunker.regie.set_physics_process(false)
	var spieler := bunker.spieler
	spieler.gesundheit.wert = 1.0e9
	bunker.licht.strom_an()
	for i in 30:
		await process_frame
	var bis := Time.get_ticks_msec() + 4000
	while Time.get_ticks_msec() < bis or bunker.lichtblick.erzwungen():   # Einschalt-Folge der Lampen abwarten
		await process_frame
	if wahl.get("lichtblick", "an") == "aus":
		bunker.lichtblick.set_process(false)
		for b: int in bunker.lichtblick.halter:
			(bunker.lichtblick.halter[b] as Node3D).visible = true
	var ansicht := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(ansicht, true)
	print("Auflösung %s, Renderer %s, Ladezeit Bunker %.1f s" % [root.get_visible_rect().size,
		RenderingServer.get_current_rendering_driver_name(), ladezeit])
	Grafik.wie_frueher = wahl.has("alt")
	var tabelle: Array[String] = []
	for stufe in stufen:
		Steuerung.grafik_stufe = stufe
		Grafik.anwenden(self, stufe)
		var summe := [0.0, 0.0, 0.0, 0.0]
		for name in namen:
			var o: Array = ANSICHTEN[name]
			var ort := BunkerPlan.strecken(Vector3(o[0], 0.05, o[1]))
			spieler.global_position = ort
			spieler.velocity = Vector3.ZERO
			spieler.reset_physics_interpolation()
			spieler._blick = Vector2(o[2], -4.0)
			var horde := _zombies(bunker, spieler, int(wahl.get("zombies", "12")))
			for i in 20:   # Schatten, Sonden und Nebel einschwingen lassen
				await process_frame
			var ruhe := Time.get_ticks_msec() + int((Raumschlaf.EINSCHLAFEN_NACH + 0.5) * 1000.0)
			while Time.get_ticks_msec() < ruhe:   # Bereiche der vorigen Ansicht schlafen lassen (Raumschlaf)
				await process_frame
			var gpu := 0.0
			var cpu := 0.0
			var aufrufe := 0.0
			var physik := 0.0
			print("MESSUNG %s %s" % [Grafik.NAMEN[stufe], name])
			var start := Time.get_ticks_usec()
			for i in bilder:
				await process_frame
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(ansicht)
				cpu += RenderingServer.viewport_get_measured_render_time_cpu(ansicht) + RenderingServer.get_frame_setup_time_cpu()
				aufrufe += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
				physik += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
			var bild := (Time.get_ticks_usec() - start) / 1000.0 / bilder
			print("MESSUNG ENDE")
			if wahl.has("fotos"):
				root.get_texture().get_image().save_png("%s/%s-%s.png" % [wahl.fotos, Grafik.NAMEN[stufe].to_lower(), name])
			var zeile := "%-8s %-10s  Bild %6.2f ms (%5.0f fps)  GPU %6.2f ms  CPU-Render %5.2f ms  Draw Calls %5.0f  Physik-Schritt %5.2f ms  Lampenbereiche an %s  wach %s" % [
				Grafik.NAMEN[stufe], name, bild, 1000.0 / bild, gpu / bilder, cpu / bilder, aufrufe / bilder, physik / bilder,
				_bereiche_an(bunker), _bereiche_wach(bunker)]
			print(zeile)
			tabelle.append(zeile)
			summe[0] += bild
			summe[1] += gpu / bilder
			for z in horde:
				z.queue_free()
		var n := float(namen.size())
		var schnitt := "%-8s %-10s  Bild %6.2f ms (%5.0f fps)  GPU %6.2f ms" % [Grafik.NAMEN[stufe], "SCHNITT", summe[0] / n, 1000.0 * n / summe[0], summe[1] / n]
		print(schnitt)
		tabelle.append(schnitt)
	print("\n--- Ergebnis ---")
	for z in tabelle:
		print(z)
	quit()


## Welche Bereiche gerade Lampen an haben (Lichtblick), als Anfangsbuchstaben.
func _bereiche_an(bunker: Bunker) -> String:
	var an := ""
	for b: int in bunker.lichtblick.halter:
		if bunker.lichtblick.an(b):
			an += BunkerPlan.NAMEN[b].left(2)
	return an


## Welche Bereiche gerade wach sind (Raumschlaf), als Anfangsbuchstaben.
func _bereiche_wach(bunker: Bunker) -> String:
	var wach := ""
	for b: int in bunker.raumschlaf.halter:
		if bunker.raumschlaf.ist_wach(b):
			wach += BunkerPlan.NAMEN[b].left(2)
	return wach


## Ein paar Zombies 6 bis 12 m vor dem Spieler, die auf ihn zulaufen (Haut, Schatten, Animation zählen mit).
func _zombies(bunker: Bunker, spieler: Spieler, anzahl: int) -> Array[Zombie]:
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 9
	var vorne := -Basis(Vector3.UP, deg_to_rad(spieler._blick.x)).z
	var seite := vorne.cross(Vector3.UP)
	var horde: Array[Zombie] = []
	for i in anzahl:
		var z := Zombie.new().einrichten({"sorte": ZombieKoerper.zufall(zufall), "leben": 1.0e6, "tempo": 0.6,
			"gang": 0, "schaden": 0.0, "ziel": spieler})
		bunker.add_child(z)
		z.global_position = spieler.global_position + vorne * zufall.randf_range(6.0, 12.0) + seite * zufall.randf_range(-3.0, 3.0)
		horde.append(z)
	return horde
