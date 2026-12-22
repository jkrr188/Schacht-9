extends SceneTree
## Leistungsmessung in Bunker und Zechenkolonie: misst an festen Blickpunkten, wie lange ein Bild auf Grafikkarte und
## Prozessor dauert.
## Strom ist an, vor dem Spieler laufen Zombies. Ausgabe je Grafikstufe und Blickpunkt, am Ende als Tabelle.
##   python3 messen.py                      (Fenster 2560 × 1440, alle Stufen; ruft dieses Skript auf)
##   godot --path spiel --script res://tests/messen.gd -- [stufen=0,1] [bilder=240] [zombies=12] [ansichten=halle,krater]
##         [karten=kolonie,bunker]   (ohne: beide, die Kolonie zuerst)
##         [lichtblick=aus]   (alle Lampen an lassen, zum Vergleich mit dem Lichtblick)
##         [raumschlaf=aus]   (alle Räume wach lassen, zum Vergleich mit dem Raumschlaf: sonst ruhen Räume, die mehr als
##                             einen Raum vom Spieler entfernt sind, und alles auf anderen Etagen)
##         [alt=1]            (Kantenglättung, Spiegelungen, Nebel wie vor Dezember 2026: Grafik.wie_frueher)
##         [kosten=1]         (auf Ultra: was jeder Effekt kostet; an jedem Blickpunkt wird ein Effekt nach dem anderen
##                             abgeschaltet bzw. ersetzt und gemessen, wie viel Bildzeit das spart, am Ende im Mittel)
##         [varianten=ohne SSR,mit SSIL]   (mit kosten=1: nur diese Effekte statt aller)
##         [aufloesung=0.9]   (3D-Auflösung wie in den Einstellungen: 1, 0.9, 0.8 oder 0.67)
##         [fotos=/ordner]    (nach jeder Messung ein Bild <stufe>-<ansicht>.png, zum Vergleich zweier Läufe)
## Mit --gpu-profile (macht messen.py) druckt Godot jedes Bild die Zeit jedes Arbeitsschritts; die Zeilen
## „MESSUNG …“ grenzen ab, welche Bilder zu welcher Stufe und Ansicht gehören.
## Stufen: 0 Ultra, 1 Hoch, 2 Mittel, 3 Leistung (siehe Grafik).

## Blickpunkte im Rohmaß des Grundrisses (x, z, Blickrichtung: 0 = Norden, 90 = Westen, -90 = Osten, 180 = Süden,
## Etage: ohne = Kristallgrube, 1 = Zeche, 2 = Chefetage)
const ANSICHTEN := {
	"halle": [0.0, 9.0, 0.0],
	"brecher": [-16.0, 5.0, 90.0],
	"kaue": [25.0, 24.0, -90.0],
	"stimmlabor": [-25.0, 24.0, 90.0],
	"turbine": [33.0, 37.5, 180.0],
	"reaktor": [0.0, 46.5, 180.0],
	"krater": [0.0, 15.2, 180.0],       # vom Balkon der Schachthalle: der ganze Krater im Bild
	"lohnhalle": [0.0, -8.0, 0.0, 1],
	"leitstand": [14.0, -3.0, -90.0, 1],
	"bibliothek": [-12.5, 24.0, 90.0, 2],   # die Chefetage zeichnet am meisten (Bücher, Regale)
	"direktion": [0.0, 29.0, 180.0, 2],
}
## Dasselbe für die Zechenkolonie (KoloniePlan), gemessen mit den alten Räumen auf den Bauplätzen und ohne Umbau
const ANSICHTEN_KOLONIE := {
	"bahnhof": [0.0, 9.0, 0.0, 1],
	"strasse": [0.0, -5.0, 0.0, 1],        # die ganze Barbarastraße hinunter
	"marktplatz": [8.0, -9.5, -90.0, 1],   # Kapelle, Häuserfronten, Felsgewölbe
	"verwaltung": [40.0, -1.0, 45.0, 1],
	"kneipe": [-8.5, -13.5, 90.0, 1],
	"gasse": [-21.5, -5.0, 0.0, 1],
	"lichtspiele": [20.0, 3.0, 180.0, 1],
	"armory": [5.0, -32.0, 20.0, 1],
}
const KARTEN := {"kolonie": "Kolonie", "bunker": "Bunker"}

## Was kosten=1 an jedem Blickpunkt abschaltet oder ersetzt (Name → Art), siehe _variante. „mit …“ und „alles wie vor dem
## Sparen“ stellen zurück, was Ultra seit dem 22.12.2026 weglässt: Dort steht die Ersparnis mit Minus. Die billigeren
## Abrufe in den Shadern der Oberflächen lassen sich nicht umschalten, dafür zwei Stände von main vergleichen.
const VARIANTEN := ["ohne SDFGI", "ohne SSR", "ohne SSAO", "ohne Nebel", "ohne Glow", "ohne Schatten",
	"ohne MSAA (nur SMAA)", "TAA statt MSAA+SMAA", "3D 90 % (FSR 1)", "3D 80 % (FSR 1)",
	"ohne Helmkamera-Linse", "ohne Zusatzschatten", "ohne Bodennebel", "ohne Parallaxe",
	"ohne Risse und Blut", "Glühen linear", "mit SSIL",
	"mit Anisotropie 16x", "mit Schatten weich mittel", "alles wie vor dem Sparen"]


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
	var ansicht := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(ansicht, true)
	Umbau.regeln_an = false   # die Räume der Kolonie bleiben stehen, wie sie sind
	Schichtwechsel.befehl_fest = "-"
	for platz: String in Raumvorrat.PLAETZE:
		Raumvorrat.fest[platz] = (Raumvorrat.PLAETZE[platz] as Array)[0]
	var tabelle: Array[String] = []
	for karte in String(wahl.get("karten", ",".join(KARTEN.keys()))).split(",", false):
		var punkte: Dictionary = ANSICHTEN_KOLONIE if karte == "kolonie" else ANSICHTEN
		var namen: Array[String] = []
		for name in String(wahl.get("ansichten", ",".join(punkte.keys()))).split(",", false):
			if punkte.has(name):
				namen.append(name)
		if not namen.is_empty():
			await _karte_messen(karte, punkte, namen, stufen, bilder, wahl, tabelle)
	print("\n--- Ergebnis ---")
	for z in tabelle:
		print(z)
	quit()


## Eine Karte laden, den Strom anschalten und warten, bis das Licht steht.
func _laden(karte: String, wahl: Dictionary) -> Bunker:
	var laden := Time.get_ticks_msec()
	var alt := current_scene.get_instance_id() if current_scene != null else 0
	change_scene_to_file.call_deferred(Steuerung.KOLONIE if karte == "kolonie" else "res://maps/bunker/bunker.tscn")
	while current_scene == null or current_scene.get_instance_id() == alt or not current_scene.is_node_ready():
		await process_frame
	await process_frame   # das erste Bild übersetzt die Shader
	var ladezeit := (Time.get_ticks_msec() - laden) / 1000.0
	Grafik.wie_frueher = wahl.has("alt")
	Grafik.aufloesung = float(wahl.get("aufloesung", "1.0"))
	Einstellungen.helmkamera = Einstellungen.KAMERA_HELM   # Werkseinstellung, egal was gespeichert ist
	Einstellungen.wischen = true
	var bunker := current_scene as Bunker
	if wahl.get("raumschlaf", "an") == "aus":
		bunker.raumschlaf.abschalten(true)
	bunker.regie.set_physics_process(false)
	bunker.spieler.gesundheit.wert = 1.0e9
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
	print("Auflösung %s, Renderer %s, Ladezeit %s %.1f s" % [root.get_visible_rect().size,
		RenderingServer.get_current_rendering_driver_name(), KARTEN[karte], ladezeit])
	return bunker


## Alle Blickpunkte einer Karte auf allen Stufen messen; die Zeilen kommen in tabelle.
func _karte_messen(karte: String, punkte: Dictionary, namen: Array[String], stufen: Array[int], bilder: int, wahl: Dictionary,
		tabelle: Array[String]) -> void:
	var bunker := await _laden(karte, wahl)
	var spieler := bunker.spieler
	var ansicht := root.get_viewport_rid()
	var ersparnis := {}   ## Variante → [Summe GPU, Summe Bild, Anzahl] (kosten=1)
	tabelle.append("%s%s" % ["" if tabelle.is_empty() else "\n", KARTEN[karte]])
	for stufe in stufen:
		Steuerung.grafik_stufe = stufe
		Grafik.anwenden(self, stufe)
		var summe := [0.0, 0.0, 0.0, 0.0]
		for name in namen:
			var o: Array = punkte[name]
			var etage: int = o[3] if o.size() > 3 else 0
			var ort := BunkerPlan.strecken(Vector3(o[0], etage * BunkerPlan.ETAGE_HOEHE + 0.05, o[1]), etage)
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
			print("MESSUNG %s-%s %s" % [Grafik.NAMEN[stufe], KARTEN[karte], name])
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
				root.get_texture().get_image().save_png("%s/%s-%s-%s.png" % [wahl.fotos, karte, Grafik.NAMEN[stufe].to_lower(), name])
			var zeile := "%-8s %-11s  Bild %6.2f ms (%5.0f fps)  GPU %6.2f ms  CPU-Render %5.2f ms  Draw Calls %5.0f  Physik-Schritt %5.2f ms  Lampenbereiche an %s  wach %s" % [
				Grafik.NAMEN[stufe], name, bild, 1000.0 / bild, gpu / bilder, cpu / bilder, aufrufe / bilder, physik / bilder,
				_bereiche_an(bunker), _bereiche_wach(bunker)]
			print(zeile)
			tabelle.append(zeile)
			summe[0] += bild
			summe[1] += gpu / bilder
			if wahl.has("kosten") and stufe == Grafik.ULTRA:
				for z in horde:
					z.process_mode = Node.PROCESS_MODE_DISABLED   # stehen bleiben, sonst stehen sie bald vor der Kamera
				# Der Takt der Karte wandert: Jede Variante wird mit dem vollen Bild davor und danach verglichen
				var davor := await _miss(bilder / 3)
				for v: String in String(wahl.get("varianten", ",".join(VARIANTEN))).split(",", false):
					_variante(v, true)
					await _warten(v)
					var m := await _miss(bilder / 3)
					_variante(v, false)
					await _warten(v)
					var danach := await _miss(bilder / 3)
					var spar := [(davor[1] + danach[1]) / 2.0 - m[1], (davor[0] + danach[0]) / 2.0 - m[0]]
					davor = danach
					var e: Array = ersparnis.get(v, [0.0, 0.0, 0])
					ersparnis[v] = [e[0] + spar[0], e[1] + spar[1], e[2] + 1]
					var k := "  %-24s spart GPU %5.2f ms, Bild %5.2f ms   (%s)" % [v, spar[0], spar[1], name]
					print(k)
					tabelle.append(k)
			for z in horde:
				z.queue_free()
		var n := float(namen.size())
		var schnitt := "%-8s %-11s  Bild %6.2f ms (%5.0f fps)  GPU %6.2f ms" % [Grafik.NAMEN[stufe], "SCHNITT", summe[0] / n, 1000.0 * n / summe[0], summe[1] / n]
		print(schnitt)
		tabelle.append(schnitt)
	if not ersparnis.is_empty():
		tabelle.append("\nUltra, %s: was jeder Effekt im Mittel aller Blickpunkte kostet (spart = so viel schneller ohne ihn)" % KARTEN[karte])
		var reihen := ersparnis.keys()
		reihen.sort_custom(func(a: String, b: String) -> bool: return ersparnis[a][0] > ersparnis[b][0])
		for v: String in reihen:
			var e: Array = ersparnis[v]
			tabelle.append("  %-24s spart GPU %5.2f ms, Bild %5.2f ms" % [v, e[0] / e[2], e[1] / e[2]])


## Eine Variante für kosten=1 setzen (an) oder Ultra wiederherstellen (aus).
func _variante(v: String, an: bool) -> void:
	var welt := get_first_node_in_group(Grafik.GRUPPE_UMGEBUNG) as WorldEnvironment
	var u := welt.environment
	if not an:
		root.use_taa = false
		Einstellungen.helmkamera = Einstellungen.KAMERA_HELM
		Einstellungen.wischen = true
		Lichtregie.schatten_an = true
		(current_scene as Bunker).spieler.get_node("Bodennebel").process_mode = Node.PROCESS_MODE_INHERIT
		u.glow_enabled = true
		_parallaxe(true)
		_spuren(true)
		RenderingServer.environment_glow_set_use_bicubic_upscale(true)
		Grafik.anwenden(self, Grafik.ULTRA)
		return
	match v:
		"ohne SDFGI": u.sdfgi_enabled = false
		"ohne SSR": u.ssr_enabled = false
		"ohne SSAO": u.ssao_enabled = false
		"ohne Nebel": u.volumetric_fog_enabled = false
		"ohne Glow": u.glow_enabled = false
		"ohne Helmkamera-Linse":
			Einstellungen.helmkamera = Einstellungen.KAMERA_AUS
			Einstellungen.wischen = false
		"ohne Zusatzschatten": Lichtregie.schatten_an = false
		"ohne Bodennebel":
			var nebel := (current_scene as Bunker).spieler.get_node("Bodennebel") as Bodennebel
			nebel.process_mode = Node.PROCESS_MODE_DISABLED
			nebel.visible = false
		"ohne Schatten":
			Lichtregie.schatten_an = false
			for l in get_nodes_in_group(Grafik.GRUPPE_SCHATTEN):
				(l as Light3D).shadow_enabled = false
		"ohne Parallaxe": _parallaxe(false)
		"ohne Risse und Blut": _spuren(false)
		"Glühen linear": RenderingServer.environment_glow_set_use_bicubic_upscale(false)
		"mit SSIL": u.ssil_enabled = true
		"mit Anisotropie 16x": root.anisotropic_filtering_level = Viewport.ANISOTROPY_16X
		"mit Schatten weich mittel":
			RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
		"alles wie vor dem Sparen":
			u.ssil_enabled = true
			u.ssr_max_steps = 64
			root.anisotropic_filtering_level = Viewport.ANISOTROPY_16X
			RenderingServer.positional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM)
		"ohne MSAA (nur SMAA)": root.msaa_3d = Viewport.MSAA_DISABLED
		"TAA statt MSAA+SMAA":
			root.msaa_3d = Viewport.MSAA_DISABLED
			root.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			root.use_taa = true
		"3D 90 % (FSR 1)", "3D 80 % (FSR 1)":
			root.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
			root.scaling_3d_scale = 0.9 if v.begins_with("3D 90") else 0.8


var _tiefen := {}   ## Stoff → Tiefe seiner Parallaxe, solange sie abgeschaltet ist


## Tiefe im Relief der Werkstoffe (werkstoff.gdshader) für alle Stoffe aus- und wieder anschalten.
func _parallaxe(an: bool) -> void:
	for m: ShaderMaterial in _tiefen:
		m.set_shader_parameter("tiefe", _tiefen[m])
	_tiefen.clear()
	if an:
		return
	for m: Material in Stoffe._cache.values():
		if m is ShaderMaterial and (m as ShaderMaterial).shader == Stoffe.WERKSTOFF:
			var t: Variant = (m as ShaderMaterial).get_shader_parameter("tiefe")
			if t != null and float(t) > 0.0:
				_tiefen[m] = t
				(m as ShaderMaterial).set_shader_parameter("tiefe", 0.0)


var _versteckt: Array[int] = []   ## Decals (Spuren), die _spuren gerade versteckt


## Risse, Schimmel und Blut an Wänden und Böden (Decals der Spuren) verstecken und wieder zeigen.
func _spuren(an: bool) -> void:
	for id in _versteckt:
		var d := instance_from_id(id) as Decal
		if d != null:
			d.visible = true
	_versteckt.clear()
	if an:
		return
	for d: Decal in current_scene.find_children("*", "Decal", true, false):
		if d.visible:
			_versteckt.append(d.get_instance_id())
			d.visible = false


## Nach einer Variante einschwingen: Wer die globale Beleuchtung oder die Auflösung umstellt, baut SDFGI neu auf.
func _warten(v: String) -> void:
	var bilder := 90 if v == "ohne SDFGI" or v.begins_with("3D") or v in ["ohne Helmkamera-Linse", "ohne Zusatzschatten", "ohne Schatten"] else 20
	for i in bilder:
		await process_frame


## Mittlere Bildzeit und GPU-Zeit über so viele Bilder: [Bild, GPU] in ms.
func _miss(bilder: int) -> Array:
	var ansicht := root.get_viewport_rid()
	var gpu := 0.0
	var start := Time.get_ticks_usec()
	for i in bilder:
		await process_frame
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(ansicht)
	return [(Time.get_ticks_usec() - start) / 1000.0 / bilder, gpu / bilder]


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
