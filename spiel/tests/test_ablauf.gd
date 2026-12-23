extends SceneTree
## Ablauf im Bunker (headless): Grundriss, Kaufpunkte, Schotte und Wegfindung, eine Welle mit echtem Zombie,
## Munitionsschrank, Wandkauf und Waffenwechsel, Strom, Verstecken im Dunkeln (Licht, Sehen, Hören, Suchen) und das Ende
## der Partie. Ein ganzer Run (Lager, Karten, Labor mit Proben, Reaktorwesen). Danach Hauptmenü (Startwaffe) und Zombie-Grube (harmlose Zombies, Sperren, Wertung, Waffenwand).
##   godot --headless --path spiel --script res://tests/test_ablauf.gd

var fehler := 0
var anzahl := 0


func pruefe(bedingung: bool, text: String) -> void:
	anzahl += 1
	if not bedingung:
		fehler += 1
		printerr("FEHLER: ", text)


func _init() -> void:
	_alle.call_deferred()


func _alle() -> void:
	# Gespeicherte Ausrüstung aus dem Waffeneditor darf die Tests nicht stören (nicht speichern: Jonis Wahl bleibt)
	var ausruestung_vorher := Steuerung.ausruestung.duplicate(true)
	var frei_vorher := Steuerung.frei
	var skilltree_vorher := Steuerung.skilltree
	Steuerung.skilltree = Skilltree.new()
	var herausforderungen_vorher := Steuerung.herausforderungen
	var sprache_vorher := Sprache.aktuell
	Sprache.setze("de")   # die Tests prüfen deutsche Texte, egal was Joni eingestellt hat
	Steuerung.herausforderungen = Herausforderungen.new()
	Steuerung.ausruestung = {}
	Lichtregie.unruhe_an = false   # zuckende Lampen würfeln: nur in teste_lichtregie an
	Grubengrusel.an = false   # Lauernde, Schreckmomente und Ereignisse würfeln: Hier löst sie nur teste_grusel gezielt aus
	Schichtwerk.funde_an = false   # Rohkristalle von Zombies würfeln: teste_schicht legt sie gezielt
	# Nur einen Teil laufen lassen (nach einem roten Lauf): … --script res://tests/test_ablauf.gd -- nur=run_ostweg,geisterschicht
	# Geht für Teile, die ihre Szene selbst laden (teste_<name> ohne Argument).
	var nur: PackedStringArray = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("nur="):
			nur = arg.trim_prefix("nur=").split(",", false)
	for teil in nur:
		await call("teste_" + teil)
		Engine.time_scale = 1.0
	if nur.is_empty():
		await _alle_teile()
	Sprache.setze(sprache_vorher)
	Steuerung.ausruestung = ausruestung_vorher
	Steuerung.frei = frei_vorher
	Steuerung.skilltree = skilltree_vorher
	Steuerung.herausforderungen = herausforderungen_vorher
	Steuerung._speichern()
	# Szene abräumen und laufende Klänge ausklingen lassen, sonst meldet Godot beim Beenden belegte Ressourcen
	if current_scene:
		current_scene.queue_free()
	for i in 30:
		await process_frame
	# Der Audiothread läuft nach der Uhr: mit --fixed-fps vergehen 30 Bilder in Millisekunden, darum echte Zeit
	var bis := Time.get_ticks_msec() + 300
	while Time.get_ticks_msec() < bis:
		await process_frame
	if fehler == 0:
		print("Ablauf: alle Tests bestanden (%d Prüfungen)" % anzahl)
	else:
		printerr("Ablauf: %d von %d Prüfungen fehlgeschlagen" % [fehler, anzahl])
	quit(1 if fehler else 0)


func _alle_teile() -> void:
	await teste_langnacht()
	teste_grundriss()
	teste_etagen()
	teste_kaufpunkt()
	await teste_bunker()
	Engine.time_scale = 1.0
	await teste_run()
	Engine.time_scale = 1.0
	await teste_run_ostweg()
	Engine.time_scale = 1.0
	await teste_geisterschicht()
	Engine.time_scale = 1.0
	await teste_quest_allein()
	Engine.time_scale = 1.0
	await teste_finale_allein()
	Engine.time_scale = 1.0
	await teste_kolonie_allein()
	Engine.time_scale = 1.0
	await teste_raumvorrat_allein()
	Engine.time_scale = 1.0
	await teste_umbau_allein()
	Engine.time_scale = 1.0
	await teste_riss_allein()
	Engine.time_scale = 1.0
	await teste_nebenraeume_allein()
	Engine.time_scale = 1.0
	await teste_tarnung_im_testraum()
	Engine.time_scale = 1.0
	await teste_spezialgegner_im_testraum()
	Engine.time_scale = 1.0
	await teste_etagen_gegner_im_testraum()
	Engine.time_scale = 1.0
	await teste_elite_im_testraum()
	Engine.time_scale = 1.0
	await teste_rudel_im_testraum()
	Engine.time_scale = 1.0
	await teste_zerlegen_im_testraum()
	Engine.time_scale = 1.0
	await teste_granaten_im_testraum()
	Engine.time_scale = 1.0
	await teste_nahkampf_im_testraum()
	Engine.time_scale = 1.0
	await teste_resonanzen_im_testraum()
	await teste_resonanz_stufe_zwei()
	Engine.time_scale = 1.0
	await teste_resonanz_krone()
	Engine.time_scale = 1.0
	await teste_zielwahl_im_testraum()
	Engine.time_scale = 1.0
	await teste_menue()
	Engine.time_scale = 1.0
	await teste_pause_und_einstellungen()
	Engine.time_scale = 1.0
	await teste_tastenbelegung_und_gamepad()
	Engine.time_scale = 1.0
	await teste_herausforderungen()
	Engine.time_scale = 1.0
	await teste_englisch()
	Engine.time_scale = 1.0


## Gewartet wird in Spielzeit, nicht nach der Uhr: pruefen.py startet Godot mit --fixed-fps 60, dann rechnet jedes
## Bild genau 1/60 s Spielzeit und das Spiel läuft so schnell, wie der Rechner kann (ohne die Option wie bisher in
## Echtzeit). Engine.time_scale zählt mit, wie im Spiel.
func warte(sekunden: float) -> void:
	var vergangen := 0.0
	while vergangen < sekunden:
		await physics_frame
		vergangen += _bild_zeit()


## Wartet, bis die Bedingung gilt. Aufgegeben wird erst, wenn die Spielzeit UND dieselbe Zeit auf der Uhr um sind:
## Manches läuft nach der Uhr weiter (Navigationsnetz im Hintergrund, Klänge, Pausen nach Time.get_ticks_msec).
func warte_bis(bedingung: Callable, sekunden: float) -> bool:
	var uhr_ende := Time.get_ticks_msec() + int(sekunden * 1000.0 / maxf(Engine.time_scale, 0.05))
	var vergangen := 0.0
	while vergangen < sekunden or Time.get_ticks_msec() < uhr_ende:
		if bedingung.call():
			return true
		await physics_frame
		vergangen += _bild_zeit()
	return bedingung.call()


## Spielzeit eines Physikbilds; eine Trefferpause (time_scale fast 0) zählt mit einem Mindestwert, damit nichts hängt.
func _bild_zeit() -> float:
	return maxf(Engine.time_scale, 0.05) / float(Engine.physics_ticks_per_second)


# --- Grundriss -----------------------------------------------------------------------------------

func teste_grundriss() -> void:
	var raeume := BunkerPlan.RAEUME
	pruefe(BunkerPlan.bereich_von(BunkerPlan.START) == BunkerPlan.EINGANG, "Start liegt in der Schachthalle")
	var bereiche := {}
	for r in raeume:
		bereiche[r.bereich] = true
	pruefe(bereiche.size() == BunkerPlan.NAMEN.size() and bereiche.size() == 28, "achtundzwanzig Bereiche (%d)" % bereiche.size())
	# jede Render-Ebene gehört genau einem Bereich und keine der Zombies, Waffe oder Effekte; nur Bereiche der oberen
	# Etagen teilen sich ihre Ebenen mit einem Bereich ganz unten (mindestens eine Etage dazwischen), und je Partner
	# höchstens einer pro Etage
	var ebenen := 0
	var belegt := {}
	for i in BunkerPlan.NAMEN.size():
		var e := Bunker.ebene_von(i)
		if BunkerPlan.TEILT.has(i):
			var partner: int = BunkerPlan.TEILT[i]
			var etage := BunkerPlan.etage_des_bereichs(i)
			pruefe(e == Bunker.ebene_von(partner) and etage > 0 and BunkerPlan.etage_des_bereichs(partner) == 0
				and not belegt.has([partner, etage]), "%s teilt die Ebene mit einem Bereich ganz unten" % BunkerPlan.NAMEN[i])
			belegt[[partner, etage]] = true
			continue
		pruefe(e & ebenen == 0 and e & Beleuchtung.ALLGEMEIN == 0, "eigene Render-Ebene für %s" % BunkerPlan.NAMEN[i])
		ebenen |= e
	pruefe(BunkerPlan.TEILT.values().size() == 12 and not BunkerPlan.TEILT.values().has(BunkerPlan.EINGANG)
		and not BunkerPlan.TEILT.values().has(BunkerPlan.KRATER), "geteilte Ebenen: nicht Schachthalle (Schachtlicht) und Krater (reicht bis unter die obere Etage)")
	# die Rampe der Grubenbahn bleibt frei: kein Raum der Grube und keiner der Zeche liegt im Streifen
	var rampe := Rect2(BunkerPlan.RAMPE_X_ROH - 2.5, -28.0, 5.0, 22.0)
	var im_streifen := []
	for roh: Dictionary in BunkerPlan.RAEUME_ROH:
		if (roh.rechteck as Rect2).intersection(rampe).get_area() > 0.01 and int(roh.get("etage", 0)) < 2 and not roh.get("rampe", false):
			im_streifen.append(roh.name)
	pruefe(im_streifen.is_empty(), "Streifen der Zahnradrampe ist frei %s" % [im_streifen])
	# freie Plätze für Upgrade-Maschine und Werkbank liegen in der Werkstatt
	for name in BunkerPlan.PLAETZE:
		var platz: Dictionary = BunkerPlan.PLAETZE[name]
		pruefe(BunkerPlan.bereich_von(platz.ort) == BunkerPlan.WERKSTATT, "Platz %s liegt in der Werkstatt" % name)
	for i in raeume.size():
		for j in range(i + 1, raeume.size()):
			var a: Rect2 = raeume[i].rechteck
			var b: Rect2 = raeume[j].rechteck
			if raeume[i].etage == raeume[j].etage:   # die obere Etage liegt über der unteren
				pruefe(a.intersection(b).get_area() < 0.01, "Räume überlappen nicht (%s, %s)" % [raeume[i].name, raeume[j].name])
	# jeder Raum ist über Durchgänge von der Schachthalle aus erreichbar; zur Hängebank führt der Förderkorb
	var oben := raeume.find(BunkerPlan.raum("haengebank"))
	var chef := raeume.find(BunkerPlan.raum("empfang"))
	var markt := raeume.find(BunkerPlan.raum("markt"))   # Tiefe Börse: nur mit dem Lastenaufzug
	var erreicht := {0: true, oben: true, chef: true, markt: true}
	var offen := [0, oben, chef, markt]
	while not offen.is_empty():
		var i: int = offen.pop_back()
		for seite in BunkerPlan.seiten(raeume[i].rechteck):
			for d in BunkerPlan.durchgaenge(i, seite):
				if not erreicht.has(d.nachbar):
					erreicht[d.nachbar] = true
					offen.append(d.nachbar)
	pruefe(erreicht.size() == raeume.size(), "alle Räume hängen zusammen (%d von %d)" % [erreicht.size(), raeume.size()])
	for s in BunkerPlan.SCHOTTE:
		var lage := BunkerPlan.schott_lage(s.von, s.nach)
		pruefe(not lage.is_empty(), "Schott %s → %s hat einen Durchgang" % [BunkerPlan.NAMEN[s.von], BunkerPlan.NAMEN[s.nach]])
		if not lage.is_empty():
			pruefe(lage.breite >= 2.5 and lage.hoehe >= 2.5, "Schott-Öffnung groß genug (%.1f × %.1f)" % [lage.breite, lage.hoehe])
	for e in BunkerPlan.EINSTIEGE:
		var ausgang: Vector3 = e.ort if e.art == "gitter" else e.ort + e.blick * 1.4
		pruefe(BunkerPlan.bereich_von(ausgang) == e.bereich, "Einstieg bei %s führt in seinen Bereich" % [e.ort])
	pruefe(BunkerPlan.bereich_von(Vector3(100, 0, 100)) == -1, "außerhalb liegt kein Bereich")


## Obere Etage im Grundriss: liegt über der unteren, Orte werden nach ihrer Höhe zugeordnet.
func teste_etagen() -> void:
	var h := BunkerPlan.ETAGE_HOEHE
	var halle := BunkerPlan.raum("eingang")
	var bank := BunkerPlan.raum("haengebank")
	pruefe(not bank.is_empty() and bank.etage == 1 and is_equal_approx(bank.y, h), "Hängebank liegt auf der oberen Etage")
	pruefe(halle.etage == 0 and is_equal_approx(halle.y, 0.0), "Schachthalle liegt unten")
	pruefe(h > float(halle.hoehe) + 1.0, "obere Etage liegt über der Decke der Schachthalle")
	var schacht := BunkerPlan.SCHACHT
	pruefe(BunkerPlan.bereich_von(schacht + Vector3(2.5, 0.1, 0)) == BunkerPlan.EINGANG, "unten am Schacht: Schachthalle")
	pruefe(BunkerPlan.bereich_von(schacht + Vector3(2.5, h + 0.1, 0)) == BunkerPlan.HAENGEBANK, "oben am Schacht: Hängebank")
	pruefe(BunkerPlan.etage_von(1.7) == 0 and BunkerPlan.etage_von(h + 1.7) == 1, "Etage folgt der Höhe")
	# Chefetage: dritte Etage, Empfangshalle um den Schacht
	var empfang := BunkerPlan.raum("empfang")
	pruefe(empfang.etage == BunkerPlan.CHEFETAGE and is_equal_approx(empfang.y, BunkerPlan.CHEF_Y), "Empfangshalle liegt auf der Chefetage")
	pruefe(BunkerPlan.CHEF_Y > h + float(bank.hoehe) + 1.0, "Chefetage liegt über der Decke der Hängebank")
	pruefe(BunkerPlan.bereich_von(schacht + Vector3(2.5, 2 * h + 0.1, 0)) == BunkerPlan.EMPFANG, "ganz oben am Schacht: Empfangshalle")
	pruefe(BunkerPlan.etage_von(2 * h + 1.7) == 2 and BunkerPlan.etage_von(2 * h - 1.0) == 2 and BunkerPlan.etage_von(h + 6.0) == 1
		and BunkerPlan.etage_von(40.0) == 2 and BunkerPlan.etage_von(-5.0) == 0, "drei Etagen nach der Höhe")
	pruefe((empfang.bodenloch as Rect2).get_center().distance_to(Vector2(schacht.x, schacht.z)) < 0.01, "Loch der Empfangshalle sitzt über dem Schacht")
	pruefe(BunkerPlan.raum("pokerraum").bereich == BunkerPlan.SALON and BunkerPlan.raum("gang_poker").bereich == BunkerPlan.SALON,
		"Pokerraum gehört zum Salon (kein Schott, nur die Geheimtür)")
	# Löcher für den Schacht liegen genau um die Schachtmitte, der Korb passt durch das Bodenloch
	for loch: Rect2 in [halle.deckenloch, bank.bodenloch, bank.deckenloch]:
		pruefe(loch.get_center().distance_to(Vector2(schacht.x, schacht.z)) < 0.01, "Loch sitzt über dem Schacht")
	pruefe((bank.bodenloch as Rect2).size.x > 2.0 * Foerderkorb.KORB_HALB, "Korb passt durch den Boden der Hängebank")
	# Durchgänge verbinden nur Räume derselben Etage
	for i in BunkerPlan.RAEUME.size():
		for seite in BunkerPlan.seiten(BunkerPlan.RAEUME[i].rechteck):
			for d in BunkerPlan.durchgaenge(i, seite):
				pruefe(BunkerPlan.RAEUME[d.nachbar].etage == BunkerPlan.RAEUME[i].etage, "Durchgang bleibt auf der Etage")
	for s in BunkerPlan.SCHOTTE:
		var etage := BunkerPlan.etage_des_bereichs(s.von)
		if etage > 0:
			var lage := BunkerPlan.schott_lage(s.von, s.nach)
			pruefe(not lage.is_empty() and is_equal_approx(lage.mitte.y, etage * h), "Schott der oberen Etagen steht auf seiner Etage")
	# Klang: der Raum am Ohr hängt von der Höhe ab
	pruefe(Klangregie.raum_bei(BunkerPlan.RAEUME, schacht + Vector3(2.5, 1.6, 0)).name == "eingang", "Hall unten: Schachthalle")
	pruefe(Klangregie.raum_bei(BunkerPlan.RAEUME, schacht + Vector3(2.5, h + 1.6, 0)).name == "haengebank", "Hall oben: Hängebank")


func teste_kaufpunkt() -> void:
	var konto := Konto.new()
	var k := Kaufpunkt.new().einrichten("Schott öffnen", 750, konto)
	var zaehler := [0]
	k.benutzt.connect(func(_s): zaehler[0] += 1)
	pruefe(k.hindernis(null) == "Zu wenig Punkte", "500 Punkte reichen nicht für 750")
	pruefe(not k.benutzen(null) and konto.stand == 500 and zaehler[0] == 0, "Abgelehnter Kauf bucht nichts ab")
	konto.gutschrift(300)
	pruefe(k.benutzen(null) and konto.stand == 50 and zaehler[0] == 1, "Kauf bucht ab und löst einmal aus")
	k.aktiv = false
	pruefe(k.hindernis(null) == "-" and not k.benutzen(null), "Abgeschaltete Kaufpunkte gehen nicht")
	var gratis := Kaufpunkt.new().einrichten("Strom einschalten", 0, Konto.new())
	gratis.pruefung = func(_s): return "Schon an"
	pruefe(gratis.hindernis(null) == "Schon an", "Prüfung kann den Kauf verhindern")
	k.free()
	gratis.free()


# --- Bunker als Ganzes ---------------------------------------------------------------------------

func teste_bunker() -> void:
	Steuerung.startwaffe = Arsenal.START   # nicht speichern: die Wahl im Menü bleibt
	Steuerung.frei = false                 # normaler Modus: 500 Startpunkte, nackte Waffe (_alle stellt es zurück)
	change_scene_to_file("res://maps/bunker/bunker.tscn")
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	var b := current_scene as Bunker
	pruefe(b != null, "Hauptszene ist der Bunker")
	if b == null:
		return
	var radios := b.find_children("*", "Radio", true, false)
	pruefe(radios.size() == 7 and radios.all(func(r: Radio) -> bool: return not r.an and not r.is_processing()), "die Radios schweigen, bis jemand sie einschaltet")
	pruefe(await warte_bis(b.navigation_bereit, 60.0), "Navigationsnetz wird gebacken")
	pruefe(b.schotte.size() == BunkerPlan.SCHOTTE.size(), "alle Schotte stehen (%d)" % b.schotte.size())
	pruefe(b.einstiege.size() == BunkerPlan.EINSTIEGE.size(), "alle Einstiege stehen (%d)" % b.einstiege.size())
	pruefe(b.konto.stand == Konto.START, "Partie beginnt mit 500 Punkten")
	pruefe(b.offen.keys() == [BunkerPlan.EINGANG], "am Anfang ist nur die Schachthalle offen")
	var sp := b.spieler
	pruefe(sp.global_position.distance_to(BunkerPlan.START) < 0.5, "Spieler startet in der Schleuse")
	# Zombies kommen am Anfang nur aus der Schleuse und nie direkt neben dem Spieler
	for i in 40:
		var e := b.regie.waehle_einstieg(sp.global_position, 0.0)
		pruefe(e != null and e.bereich == BunkerPlan.EINGANG, "Einstieg nur in offenen Bereichen")
		if e:
			pruefe(e.ausgang.distance_to(sp.global_position) >= Regie.MIN_ABSTAND, "Einstieg nicht zu nah am Spieler")
	await teste_klangregie(b)
	await teste_schott(b)
	await teste_schleuse(b)
	await teste_schachthalle(b)
	await teste_welle(b)
	await teste_bosswelle(b)
	await teste_munition(b)
	await teste_wandkauf(b)
	await teste_werkbank(b)
	await teste_resonanzkammer(b)
	await teste_endbilder(b)
	await teste_resonanz_aussehen(b)
	await teste_strom(b)
	await teste_chor(b)
	await teste_lichtblick(b)
	await teste_lichtregie(b)
	await teste_raumschlaf(b)
	await teste_lampenschlaeger(b)
	await teste_verstecken(b)
	teste_skilltree_im_bunker(b)
	await teste_talente(b)
	await teste_tiefenschicht(b)
	await teste_rohrpost_und_anzug(b)
	await teste_kopflampe_und_schild(b)
	await teste_anzugraum(b)
	await teste_mark2(b)
	await teste_spielgefuehl(b)
	await teste_foerderkorb(b)
	await teste_chefetage(b)
	await teste_geheimkammer(b)
	await teste_leben(b)
	await teste_leitsystem(b)
	await teste_fundstuecke(b)
	await teste_zeche(b)
	await teste_werk(b)
	await teste_verwaltung(b)
	await teste_spuk(b)
	await teste_fluegel(b)
	await teste_kristallgrube(b)
	await teste_fahrzeuge(b)
	await teste_schicht(b)
	await teste_grusel(b)
	await teste_tod(b)


## Klang im Bunker: der Hall folgt dem Raum, Schritte kennen den Boden, Fernes spielt ohne Fehler.
func teste_klangregie(b: Bunker) -> void:
	var regie := b.get_node_or_null("Klangregie") as Klangregie
	pruefe(regie != null, "Bunker hat eine Klangregie")
	if regie == null:
		return
	await warte(0.4)
	pruefe(regie.raum.get("bereich", -1) == BunkerPlan.EINGANG, "Spieler steht in der Schachthalle")
	pruefe(Boden.im_raum == "beton", "Schachthalle: Ziegelpflaster klingt wie Beton (%s)" % Boden.im_raum)
	var sp := b.spieler
	var start := sp.global_position
	var reaktor: Dictionary = BunkerPlan.RAEUME.filter(func(r): return r.name == "reaktor")[0]
	var m: Vector2 = (reaktor.rechteck as Rect2).get_center()
	sp.global_position = Vector3(m.x, 0.05, m.y)
	await warte(1.5)
	pruefe(regie.raum.get("name", "") == "reaktor", "Klangregie merkt den Raumwechsel")
	pruefe(absf(Klang.raum_effekt().room_size - Klangregie.hall_fuer(reaktor).room_size) < 0.05, "Hall gleitet zur Reaktorhalle")
	sp.global_position = start
	await warte(0.4)
	# Metall unter dem Fuß: ein Blech auf dem Boden
	var ort := start + Vector3(4, 0, -2)
	var blech := b.bau.block(ort + Vector3(0, 0.02, 0), Vector3(2, 0.04, 2), Stoffe.metall(Color(0.4, 0.4, 0.4), 0.5, 0.75))
	var koerper := blech.get_parent().get_child(blech.get_index() + 1)
	await physics_frame
	await physics_frame
	var welt := b.get_world_3d()
	var strahl := func(o: Vector3) -> Dictionary:
		return welt.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o + Vector3.UP * 1.6, o + Vector3.DOWN, 1))
	var auf_blech: Dictionary = strahl.call(ort)
	pruefe(not auf_blech.is_empty() and Boden.art_bei(welt, auf_blech.position, auf_blech.collider) == "metall", "auf dem Blech klingen Schritte nach Metall")
	var daneben: Dictionary = strahl.call(ort + Vector3(3, 0, 0))
	pruefe(not daneben.is_empty() and Boden.art_bei(welt, daneben.position, daneben.collider) == "beton", "daneben das Ziegelpflaster der Schachthalle (klingt wie Beton)")
	blech.queue_free()
	koerper.queue_free()
	b.bau.hindernisse.pop_back()
	for i in 8:
		regie._fernes_geraeusch()
	pruefe(Klang.schritt() != null, "Schritt im Bunker")
	await teste_schuss_und_waende(b, regie)


func _weg_erreicht(b: Bunker, von: Vector3, nach: Vector3) -> bool:
	var karte := b.get_world_3d().navigation_map
	var weg := NavigationServer3D.map_get_path(karte, von, nach, true)
	return weg.size() > 1 and weg[-1].distance_to(nach) < 1.0


func teste_schott(b: Bunker) -> void:
	var lager := BunkerPlan.strecken(Vector3(-24, 0, 3))
	await warte(0.3)
	pruefe(not _weg_erreicht(b, BunkerPlan.START, lager), "geschlossenes Schott versperrt den Weg in die Brecherhalle")
	var schott: Schott = null
	for s in b.schotte:
		if s.von == BunkerPlan.EINGANG and s.nach == BunkerPlan.BRECHER:
			schott = s
	pruefe(schott != null, "Schott zur Brecherhalle gefunden")
	if schott == null:
		return
	pruefe(not schott.kaufpunkt.benutzen(b.spieler), "mit 500 Punkten geht das Schott (750) nicht auf")
	b.konto.gutschrift(500)
	pruefe(schott.kaufpunkt.benutzen(b.spieler), "Schott wird gekauft")
	pruefe(b.konto.stand == 250, "750 Punkte abgebucht (%d)" % b.konto.stand)
	pruefe(not schott.kaufpunkt.benutzen(b.spieler), "offenes Schott kann man nicht nochmal kaufen")
	Engine.time_scale = 4.0
	pruefe(await warte_bis(func(): return b.offen.get(BunkerPlan.BRECHER, false), Schott.DAUER + 2.0), "Brecherhalle ist danach offen")
	Engine.time_scale = 1.0
	pruefe(await warte_bis(func(): return _weg_erreicht(b, BunkerPlan.START, lager), 30.0), "Zombies finden jetzt den Weg in die Brecherhalle")


## Einzeln: … -- nur=schleuse_allein (lädt den Bunker und öffnet das Schott zur Brecherhalle selbst).
func teste_schleuse_allein() -> void:
	Steuerung.frei = false
	change_scene_to_file("res://maps/bunker/bunker.tscn")
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	var b := current_scene as Bunker
	await warte_bis(b.navigation_bereit, 60.0)
	for s in b.schotte:
		if s.von == BunkerPlan.EINGANG and s.nach == BunkerPlan.BRECHER:
			b.konto.gutschrift(1000)
			s.kaufpunkt.benutzen(b.spieler)
	Engine.time_scale = 4.0
	await warte_bis(func(): return b.offen.get(BunkerPlan.BRECHER, false), Schott.DAUER + 2.0)
	Engine.time_scale = 1.0
	await teste_schleuse(b)


## Sicher raus (maps/bunker/schleuse/): Wetterwache am offenen Schott (Lampe zählt die andere Seite, Düse bläst beim
## Durchgehen, Notschott), faire Regie, Wetterschleusen an Kammern und Schwarzmarkt mit Druckstoß beim Ankommen.
func teste_schleuse(b: Bunker) -> void:
	var sp := b.spieler
	var zurueck := sp.global_position
	var schott: Schott = null
	for s in b.schotte:
		if s.von == BunkerPlan.EINGANG and s.nach == BunkerPlan.BRECHER:
			schott = s
	var ww := schott.get_node_or_null("Wetterwache") as Wetterwache
	pruefe(ww != null and ww.lampen.size() == 2 and ww.hebel.size() == 2, "offenes Schott hat eine Wetterwache mit zwei Lampen und zwei Hebeln")
	if ww == null:
		return
	b.regie.set_physics_process(false)
	var vorne := ww.global_transform.basis.z.normalized()
	var mitte := ww.global_position
	ww._lampen_setzen()
	pruefe(ww.lampen[0].aktiv and ww.lampen[1].aktiv, "Lampen leuchten, sobald das Schott offen ist")
	# ein Zombie 2 m vor dem Schott (Seite +1): die Lampe auf Seite -1 zählt ihn, die auf Seite +1 nicht
	var z := _gleis_zombie(b, mitte + vorne * 2.0, 500.0)
	ww.lampen[0].neu_zaehlen()
	ww.lampen[1].neu_zaehlen()
	pruefe(ww.lampen[0].anzahl == 1 and ww.lampen[1].anzahl == 0, "Wetterlampe zählt nur die andere Seite (%d/%d)" % [ww.lampen[0].anzahl, ww.lampen[1].anzahl])
	# faire Regie: neben dem offenen Schott steigt keiner ein
	_spieler_hin(sp, mitte - vorne * 2.0, 1.0, false)
	pruefe(b.sperrpunkte(sp.global_position).has(schott.global_position), "offenes Schott in der Nähe sperrt Einstiege")
	for i in 30:
		var e := b.regie.waehle_einstieg(sp.global_position, 0.0)
		if e and b.einstiege.any(func(x: Einstieg) -> bool: return x.bereich in b.offen and not Schleusen.gesperrt(x.ausgang, b.sperrpunkte(sp.global_position))):
			pruefe(not Schleusen.gesperrt(e.ausgang, b.sperrpunkte(sp.global_position)), "kein Einstieg direkt hinter dem Schott")
	# Düse: wer nach +1 durchgeht, bläst den Zombie weg; danach lädt sie
	z.set_physics_process(true)
	pruefe(ww.bereit() and ww.durchgang(1.0) and ww.stoesse == 1, "Wetterdüse bläst beim Durchgehen")
	pruefe(await warte_bis(func(): return z.global_position.distance_to(mitte) > 3.5, 1.5), "Zombie fliegt aus der Tür (%.1f m)" % z.global_position.distance_to(mitte))
	pruefe(not ww.bereit(), "danach lädt die Düse nach")
	_testzombie_weg(b, z)
	# Notschott: Platte fällt, Durchfahrt zu, geht nach der Zeit wieder auf und lädt dann
	ww.notschott_dauer = 0.4
	_spieler_hin(sp, mitte - vorne * 2.5, 1.0, false)
	await warte(0.1)
	pruefe(ww._hebel_pruefen(sp) == "", "Notschott-Hebel ist bereit")
	ww.notschliessen(sp)
	pruefe(schott.not_zu and not schott.durchfahrt_frei(), "Notschott ist unten")
	pruefe(await warte_bis(func(): return not schott.not_zu, 4.0), "Notschott geht von selbst wieder auf")
	pruefe(ww._hebel_pruefen(sp).begins_with(tr("Notschott lädt (%d s)").get_slice("(", 0)), "Notschott lädt danach (%s)" % ww._hebel_pruefen(sp))
	# Kammern und Schwarzmarkt
	var nr := b.nebenraeume
	pruefe(nr.kammer_lampen.size() == Nebenraeume.KAMMERN.size() and nr.kammer_tore.size() == Nebenraeume.KAMMERN.size(), "jede Kammer hat eine Wetterlampe innen")
	var tor: Vector3 = nr.kammer_tore["gold"][0]
	var n: Vector3 = nr.kammer_tore["gold"][1]
	pruefe(nr.sperrpunkte(tor - n * 1.5).has(tor), "in der Kammer ist die Tür für Einstiege gesperrt")
	pruefe(not nr.sperrpunkte(tor + n * 15.0).has(tor), "draußen weit weg nicht mehr")
	var lampe: Wetterlampe = nr.kammer_lampen["gold"]
	var drau := _gleis_zombie(b, tor + n * 2.5, 500.0)
	var drin := _gleis_zombie(b, tor - n * 2.0, 500.0)
	lampe.neu_zaehlen()
	pruefe(lampe.anzahl == 1, "Kammerlampe zählt nur draußen (%d)" % lampe.anzahl)
	_testzombie_weg(b, drin)
	_testzombie_weg(b, drau)
	var markt := BunkerPlan.raum("markt")
	var mm: Vector2 = (markt.rechteck as Rect2).get_center()
	var im_markt := Vector3(mm.x, markt.y + 0.1, mm.y)
	pruefe(nr.ausgangsziele.size() == 2 and nr.spaeher.size() == 2 and nr.ausgangslampen.size() == 2, "Schwarzmarkt: Lampe und Spähschirm je Ausgang")
	var sperre := nr.sperrpunkte(im_markt)
	pruefe(nr.ausgangsziele.all(func(p: Vector3) -> bool: return sperre.has(p)), "im Markt sind die Ankunftsorte für Einstiege gesperrt")
	var ziel: Vector3 = nr.ausgangsziele[0]
	var wartet := _gleis_zombie(b, ziel + Vector3(2.0, 0, 0), 500.0)
	nr.spaeher[0].neu_zeigen()
	pruefe(nr.spaeher[0].punkte.size() >= 1, "Spähschirm zeigt den wartenden Zombie")
	wartet.set_physics_process(true)
	_spieler_hin(sp, im_markt, 1.0, false)
	nr._fahrt(sp, ziel)
	pruefe(sp.global_position.distance_to(ziel) < 0.5, "Ausgang bringt zum Ankunftsort")
	pruefe(await warte_bis(func(): return wartet.global_position.distance_to(ziel) > 3.5, 1.5), "Ankunft bläst den Wartenden weg (%.1f m)" % wartet.global_position.distance_to(ziel))
	_testzombie_weg(b, wartet)
	_spieler_hin(sp, zurueck, 1.0, false)
	b.regie.set_physics_process(true)
	await warte(0.2)


## Förderkorb in der Mitte der Schachthalle und die Werkstatt hinter dem Nordschott.
func teste_schachthalle(b: Bunker) -> void:
	var raum := b.get_world_3d().direct_space_state
	var mitte := BunkerPlan.SCHACHT
	var quer := func(maske: int) -> Dictionary:
		return raum.intersect_ray(PhysicsRayQueryParameters3D.create(mitte + Vector3(-3, 1.4, 0), mitte + Vector3(3, 1.4, 0), maske))
	pruefe(quer.call(Waffe.MASKE_SCHUSS).is_empty(), "durch das Gitter des Förderkorbs kann man schießen")
	pruefe(not quer.call(Spieler.EBENE_SPERRE).is_empty(), "in den Förderkorb kommt der Spieler nicht hinein")
	var karte := b.get_world_3d().navigation_map
	pruefe(_weg_erreicht(b, mitte + Vector3(-3, 0, 0), mitte + Vector3(3, 0, 0)), "Ring um den Korb ist frei")
	var weg := NavigationServer3D.map_get_path(karte, mitte + Vector3(-3, 0, 0), mitte + Vector3(3, 0, 0), true)
	var laenge := 0.0
	for i in range(1, weg.size()):
		laenge += weg[i].distance_to(weg[i - 1])
	pruefe(laenge > 7.0, "Zombies laufen um den Korb herum statt hindurch (%.1f m)" % laenge)
	# Werkstatt: zu, bis das Schott gekauft ist; dann erreichbar, die freien Plätze stehen nicht zu
	var werkstatt := BunkerPlan.strecken(Vector3(-4, 0, -9))
	pruefe(not _weg_erreicht(b, BunkerPlan.START, werkstatt), "Werkstatt ist am Anfang zu")
	var schott: Schott = null
	for s in b.schotte:
		if s.von == BunkerPlan.EINGANG and s.nach == BunkerPlan.WERKSTATT:
			schott = s
	pruefe(schott != null and schott.kosten == 1000, "Schott zur Werkstatt kostet 1000")
	if schott == null:
		return
	b.konto.gutschrift(1000)
	pruefe(schott.kaufpunkt.benutzen(b.spieler), "Schott zur Werkstatt wird gekauft")
	Engine.time_scale = 4.0
	pruefe(await warte_bis(func(): return b.offen.get(BunkerPlan.WERKSTATT, false), Schott.DAUER + 2.0), "Werkstatt ist danach offen")
	Engine.time_scale = 1.0
	pruefe(await warte_bis(func(): return _weg_erreicht(b, BunkerPlan.START, werkstatt), 30.0), "Weg in die Werkstatt ist frei")
	for name in BunkerPlan.PLAETZE:
		var platz: Dictionary = BunkerPlan.PLAETZE[name]
		var vorn: Vector3 = platz.ort + platz.blick * 1.6
		pruefe(_weg_erreicht(b, BunkerPlan.START, vorn), "vor dem Platz %s ist Boden frei (%s)" % [name, vorn])


## Erweiterung: Sicherungen in drei Flügeln öffnen die Waffenkammer; Aufbauspritze und Munitionskiste.
func teste_fluegel(b: Bunker) -> void:
	var sp := b.spieler
	var kammer: Schott = null
	for s in b.schotte:
		if s.nach == BunkerPlan.WAFFENKAMMER:
			kammer = s
	pruefe(kammer != null and kammer.kosten == 5000, "Schott zur Waffenkammer kostet 5000")
	if kammer == null:
		return
	b.konto.gutschrift(20000)
	pruefe(b.sicherungen == 0 and kammer.kaufpunkt.hindernis(sp) == "Sicherungen fehlen", "ohne Sicherungen bleibt die Waffenkammer zu")
	var sicherungen: Array[Kaufpunkt] = []
	var spritze: Kaufpunkt = null
	var kiste: Kaufpunkt = null
	for k in b.get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE):
		match k.text:
			"Sicherung nehmen": sicherungen.append(k)
			"Aufbauspritze (+50 Leben)": spritze = k
			"Munitionskiste":
				if BunkerPlan.bereich_von(k.global_position) == BunkerPlan.WAFFENKAMMER:
					kiste = k
	# Kisten in Rüstkammer, Leitstand und Waffenkammer, keine vor einem Schott
	var kisten := b.get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE).filter(func(k): return k is Munitionskiste)
	var kisten_orte := kisten.map(func(k): return BunkerPlan.bereich_von(k.global_position))
	pruefe(kisten.size() == 6 and BunkerPlan.WERKSTATT in kisten_orte and BunkerPlan.LEITSTAND in kisten_orte
		and BunkerPlan.WAFFENKAMMER in kisten_orte and BunkerPlan.EMPFANG in kisten_orte and BunkerPlan.DIREKTION in kisten_orte
		and BunkerPlan.REAKTOR in kisten_orte,
		"Munitionskisten in Rüstkammer, Leitstand, Waffenkammer, Empfangshalle, Direktion und Kammer K (%s)" % [kisten_orte])
	# Granatkisten: Handgranaten in Brecherhalle und Hängebank, Resonanzkerne an der Resonanzkammer und in der Waffenkammer
	var granatkisten := b.get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE).filter(func(k): return k is Granatkiste)
	var hand_orte := granatkisten.filter(func(k): return k.art == "hand").map(func(k): return BunkerPlan.bereich_von(k.global_position))
	var kern_orte := granatkisten.filter(func(k): return k.art == "kern").map(func(k): return BunkerPlan.bereich_von(k.global_position))
	pruefe(BunkerPlan.BRECHER in hand_orte and BunkerPlan.HAENGEBANK in hand_orte and hand_orte.size() == 2, "Handgranaten in Brecherhalle und Hängebank (%s)" % [hand_orte])
	pruefe(BunkerPlan.WERKSTATT in kern_orte and BunkerPlan.WAFFENKAMMER in kern_orte and BunkerPlan.PRIVATLABOR in kern_orte and kern_orte.size() == 3,
		"Resonanzkerne an der Resonanzkammer, in der Waffenkammer und im Privatlabor (%s)" % [kern_orte])
	var koffer_netz := Requisit.netz_von("resonanzkern_koffer")
	var koffer := b.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.mesh == koffer_netz)
	pruefe(koffer_netz != null and koffer.size() == 3, "jede Kernkiste ist ein Koffer aus Blender (%d)" % koffer.size())
	for k: Granatkiste in granatkisten:
		if k.art == "hand":
			sp.granaten.hand = 1
			var preis := (Granaten.HAND_MAX - 1) * Granaten.HAND_PREIS
			var vorher := b.konto.stand
			pruefe(k.benutzen(sp) and b.konto.stand == vorher - preis and sp.granaten.hand == Granaten.HAND_MAX, "Granatkiste füllt auf (%d Punkte)" % preis)
			pruefe(k.hindernis(sp) == "Granaten sind voll", "volle Granaten: Kiste bietet nichts an")
		elif BunkerPlan.bereich_von(k.global_position) == BunkerPlan.WERKSTATT:
			sp.granaten.kerne = 0
			var vorher := b.konto.stand
			pruefe(k.benutzen(sp) and b.konto.stand == vorher - Granaten.KERN_PREIS and sp.granaten.kerne == 1, "Resonanzkern gekauft")
	sp.granaten.hand = 1
	b._granaten_nachschub(5)
	pruefe(sp.granaten.hand == 2, "neue Welle: eine Handgranate dazu")
	kisten.append_array(granatkisten)
	for k in kisten:
		var naechstes := INF
		for s in b.schotte:
			if BunkerPlan.etage_von(s.global_position.y + 1.0) != BunkerPlan.etage_von(k.global_position.y):
				continue
			naechstes = minf(naechstes, Vector2(s.global_position.x - k.global_position.x, s.global_position.z - k.global_position.z).length())
		pruefe(naechstes > 3.0, "%s steht nicht vor einem Schott (%.1f m)" % [k.text, naechstes])
	var orte := {}
	for k in sicherungen:
		orte[BunkerPlan.bereich_von(k.global_position)] = true
	pruefe(sicherungen.size() == BunkerPlan.SICHERUNGEN and orte.has(BunkerPlan.STOLLEN) and orte.has(BunkerPlan.KRATER)
		and orte.has(BunkerPlan.FUNK), "je eine Sicherung im Alten Stollen, im Krater und in der Funkzentrale (%s)" % [orte.keys()])
	for k in sicherungen:
		pruefe(k.benutzen(sp), "Sicherung aufgehoben")
		pruefe(not k.benutzen(sp), "dieselbe Sicherung gibt es nur einmal")
	pruefe(b.sicherungen == BunkerPlan.SICHERUNGEN, "alle Sicherungen gezählt (%d)" % b.sicherungen)
	pruefe(kammer.kaufpunkt.hindernis(sp) == "", "mit allen Sicherungen lässt sich die Waffenkammer kaufen")
	var stand := b.konto.stand
	pruefe(kammer.kaufpunkt.benutzen(sp) and b.konto.stand == stand - 5000, "Waffenkammer gekauft (5000 Punkte)")
	Engine.time_scale = 4.0
	pruefe(await warte_bis(func(): return b.offen.get(BunkerPlan.WAFFENKAMMER, false), Schott.DAUER + 2.0), "Waffenkammer ist offen")
	Engine.time_scale = 1.0
	var ak := _wandkauf(b, "sturmgewehr")
	pruefe(ak != null and BunkerPlan.bereich_von(ak.global_position) == BunkerPlan.WAFFENKAMMER, "das Sturmgewehr hängt in der Waffenkammer")
	# Munitionskiste füllt jede Waffe, auch eine, die nicht an der Wand hängt
	pruefe(kiste != null and BunkerPlan.bereich_von(kiste.global_position) == BunkerPlan.WAFFENKAMMER, "Munitionskiste steht in der Waffenkammer")
	if kiste:
		pruefe(kiste.hindernis(sp) == "Munition ist voll", "volle Waffe: Kiste bietet nichts an")
		sp.waffe.magazin.reserve = 0
		stand = b.konto.stand
		var preis := Munitionskiste.preis_fuer(sp.waffe.daten)
		pruefe(kiste.benutzen(sp) and b.konto.stand == stand - preis, "Munitionskiste kostet %d" % preis)
		pruefe(sp.waffe.munition_voll(), "Waffe ist danach voll")
	# Aufbauspritze: einmal mehr Leben
	pruefe(spritze != null and BunkerPlan.bereich_von(spritze.global_position) == BunkerPlan.LAZARETT, "Aufbauspritze im Lazarett")
	if spritze:
		var vorher := sp.gesundheit.maximum
		var guide := Grubenplan.new(b)
		guide.bereich = BunkerPlan.LAZARETT
		guide.ort = spritze.global_position
		guide._ortsaufgabe()
		pruefe(guide.ziel == spritze.global_position and b.anker.bett02.text.contains("000 BPM"), "Injektor markiert, Bett 02 still")
		pruefe(spritze.benutzen(sp) and is_equal_approx(sp.gesundheit.maximum, vorher + Lazarett.SPRITZE_LEBEN), "Aufbauspritze gibt %d Leben dazu" % int(Lazarett.SPRITZE_LEBEN))
		pruefe(not spritze.benutzen(sp), "Aufbauspritze gibt es nur einmal")
		guide._leeren()
		guide._ortsaufgabe()
		pruefe(not guide.ziel.is_finite() and b.anker.bett02.text.contains("187 BPM"), "Verbrauchter Injektor ohne Ziel, Bett 02 wach")
		guide.free()
		sp.gesundheit.maximum = vorher
		sp.gesundheit.wert = minf(sp.gesundheit.wert, vorher)
	# Preise steigen mit dem Weg: Je weiter ein Bereich von der Schachthalle weg liegt, desto teurer sein Schott
	for s in b.schotte:
		if BunkerPlan.etage_des_bereichs(s.nach) == 0 and BunkerPlan.abstand(BunkerPlan.EINGANG, s.von) >= 2:
			pruefe(s.kosten >= 1500, "%s kostet mindestens 1500 (%d)" % [BunkerPlan.NAMEN[s.nach], s.kosten])
		if s.nach in [BunkerPlan.STOLLEN, BunkerPlan.KRATER]:
			pruefe(s.kosten >= 2000, "%s kostet mindestens 2000 (%d)" % [BunkerPlan.NAMEN[s.nach], s.kosten])


## Die Kristallgrube (maps/bunker/kristallgrube/): Stationen im Ring, Krater mit Steg und Förderinsel, und was man dort
## anfassen kann: Stimmring anschlagen (Zombies erstarren, der Ton lockt), Maschinen laufen mit dem Strom an.
func teste_kristallgrube(b: Bunker) -> void:
	var sp := b.spieler
	var zurueck := sp.global_position
	b.regie.set_physics_process(false)
	for k: Zombie in b.regie.lebend.duplicate():
		k.zurueckziehen()
	# jede Station hat ihre Wandwaffe und ihren Lichtschalter
	for paar: Array in [["wachpistole", BunkerPlan.EINGANG], ["pumpgun", BunkerPlan.BRECHER], ["doppelflinte", BunkerPlan.STIMMLABOR],
			["revolver", BunkerPlan.TURBINE], ["maschinenpistole", BunkerPlan.KAUE]]:
		var w := _wandkauf(b, paar[0])
		pruefe(w != null and BunkerPlan.bereich_von(w.global_position + w.global_basis.z * 0.6) == int(paar[1]),
			"%s hängt in: %s" % [paar[0], BunkerPlan.NAMEN[paar[1]]])
	var mit_schalter := {}
	for k in b.find_children("*", "Lichtschalter", true, false):
		mit_schalter[BunkerPlan.bereich_von((k as Node3D).global_position + (k as Node3D).global_basis.z * 0.5)] = true
	for bereich: int in [BunkerPlan.BRECHER, BunkerPlan.STIMMLABOR, BunkerPlan.LAZARETT, BunkerPlan.REAKTOR, BunkerPlan.TURBINE, BunkerPlan.KAUE]:
		pruefe(mit_schalter.has(bereich), "Lichtschalter in: %s" % BunkerPlan.NAMEN[bereich])
	for name: String in ["draisine", "markentafel", "lampenstube", "theke", "erste_ader", "mutterader", "seilbahn_nord", "seilbahn_sued", "seilbahn_insel",
			"bruecke_insel", "bruecke_steg", "stimmring", "reaktorkristall", "reaktorfunken", "turbokupplung"]:
		pruefe(b.anker.has(name), "Anker für spätere Schritte (Bahn, Seilbahn, Maschinen): %s" % name)
	# Krater: Steg von oben bis zum Grund begehbar (auch für Zombies), die Brücke führt auf die Förderinsel
	var oben := BunkerPlan.steg_punkt(4.0)
	var unten := BunkerPlan.steg_punkt(BunkerPlan.STEG_UNTEN - 6.0)
	var raum := b.get_world_3d().direct_space_state
	for w: float in [4.0, 60.0, 135.0, 200.0, 270.0, 330.0]:
		var p := BunkerPlan.steg_punkt(w)
		var t := raum.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.5, 0), p + Vector3(0, -1.5, 0), 1))
		pruefe(not t.is_empty() and absf((t.position as Vector3).y - p.y) < 0.45, "der Steg trägt bei %d° (%s)" % [int(w), t.get("position", "nichts")])
	# kein Geländer am Steg: Wer sich traut, springt als Abkürzung in den Krater (darunter steht Fels bis zum Grund)
	var kante := BunkerPlan.steg_punkt(135.0, 0.5)
	var sprung := raum.intersect_ray(PhysicsRayQueryParameters3D.create(kante + Vector3(0, 1.0, 0), BunkerPlan.krater_punkt(135.0, 6.5, kante.y + 1.0), Spieler.EBENE_SPERRE | 1))
	pruefe(sprung.is_empty(), "vom Steg kann man in den Krater springen")
	var landung := raum.intersect_ray(PhysicsRayQueryParameters3D.create(BunkerPlan.krater_punkt(135.0, 6.5, 0.0), BunkerPlan.krater_punkt(135.0, 6.5, -30.0), 1))
	pruefe(not landung.is_empty() and absf((landung.position as Vector3).y + BunkerPlan.KRATER_TIEFE) < 0.3, "… und landet auf dem Grund, nicht im Nichts")
	pruefe(_weg_erreicht(b, oben, unten), "Zombies finden den Weg den Steg hinab zum Grund")
	var insel: Vector3 = b.anker.bruecke_insel
	pruefe(_weg_erreicht(b, oben, insel), "über die Hängebrücke kommt man auf die Förderinsel")
	var grund := BunkerPlan.krater_punkt(180.0, BunkerPlan.krater_radius() - BunkerPlan.STEG_BREITE - 3.0, -BunkerPlan.KRATER_TIEFE)
	pruefe(_weg_erreicht(b, unten, grund), "am Grund läuft man um die Felsnadel der Insel herum")
	pruefe(BunkerPlan.bereich_von(grund + Vector3(0, 0.5, 0)) == BunkerPlan.KRATER, "der Grund gehört zum Krater")
	for e in b.einstiege:
		if e.bereich == BunkerPlan.KRATER:
			pruefe(_weg_erreicht(b, e.ausgang, oben), "aus dem Felsspalt bei %s kommt man zum Zugang" % e.ausgang)
	# Gleis: liegt im Boden, niemand stolpert, Zombies laufen darüber
	var gleis := BunkerPlan.gleis_punkte()
	var quer := gleis[2] + Vector3(0, 0, 3.0)
	pruefe(_weg_erreicht(b, gleis[2] + Vector3(0, 0, -1.6), quer), "über das Gleis hinweg führt ein Weg")
	var schiene := raum.intersect_ray(PhysicsRayQueryParameters3D.create(gleis[2] + Vector3(-1.5, 0.3, 0), gleis[2] + Vector3(1.5, 0.3, 0), 1))
	pruefe(schiene.is_empty(), "die Schienen stehen nicht im Weg (keine Kollision in Kniehöhe)")
	# Maschinen: laufen mit dem Strom (der ist seit teste_strom an)
	var kupplung: Dreher = b.anker.turbokupplung
	var kristall: Dreher = b.anker.reaktorkristall
	var funken: Funkenstrecke = b.anker.reaktorfunken
	pruefe(b.licht.strom and kupplung.laeuft, "mit dem Strom läuft der Turbosatz an")
	pruefe(kristall.laeuft and kristall.schweben > 0.0, "der Reaktorkristall schwebt und dreht sich immer")
	pruefe(funken.laeuft and funken.strecken.size() == 3, "mit dem Strom springen Funken an den drei Zündlanzen")
	var halle: Rect2 = BunkerPlan.raum("reaktor").rechteck
	_spieler_hin(sp, Vector3(halle.position.x + 3.0, 0.05, halle.position.y + 3.0), 1.0, false)
	await warte(0.3)
	var winkel := kristall.rotation.y
	var vorher := funken.gezuendet
	funken.zuenden(0)
	await warte(0.4)
	pruefe(funken.gezuendet > vorher and not is_equal_approx(kristall.rotation.y, winkel), "im wachen Reaktor dreht sich der Kristall, ein Lichtbogen zündet")
	pruefe(kristall.tempo > 0.12, "mit Strom dreht der Kristall schneller als in Ruhe (%.2f)" % kristall.tempo)
	# Stimmlabor: schalltot, Stimmring
	var labor: Rect2 = BunkerPlan.raum("stimmlabor").rechteck
	var ring: Stimmring = b.anker.stimmring
	_spieler_hin(sp, ring.punkt.global_position + Vector3(0, -ring.punkt.global_position.y + 0.05, 1.2), 1.0, false)
	await warte(1.6)
	pruefe(b.get_node_or_null("Klangregie") == null or Klang.raum_effekt().wet < 0.12, "im Stimmlabor verschluckt der Raum jeden Hall (%.2f)" % Klang.raum_effekt().wet)
	pruefe(ring.punkt.text == "Kristall anschlagen" and ring.punkt.kosten == 0 and ring.punkt.hindernis(sp) == "", "die Stimmgabel ist frei und kostet nichts")
	var nah := _sucher(b, sp, ring.global_position + Vector3(-4.0, -ring.global_position.y + 0.05, 2.0))
	var weit := _sucher(b, sp, Vector3(labor.position.x + 2.0, 0.05, labor.end.y - 2.0))
	weit.set_physics_process(false)
	weit.suchen_bei(weit.global_position)
	pruefe(weit.global_position.distance_to(ring.global_position) > Stimmring.WEITE, "der zweite Zombie steht außerhalb der Welle (%.1f m)" % weit.global_position.distance_to(ring.global_position))
	await warte(0.2)
	pruefe(ring.punkt.benutzen(sp), "E schlägt den Kristall an")
	pruefe(ring.angeschlagen == 1 and ring.erstarrt == 1 and nah._festgenietet > Stimmring.STARRE - 0.2, "die Welle lässt den Zombie daneben erstarren (%d)" % ring.erstarrt)
	pruefe(weit._festgenietet <= 0.0 and weit.such_grund == Zombie.Grund.GERAEUSCH and weit.spur.distance_to(ring.global_position) < 3.0,
		"wer weiter weg steht, erstarrt nicht, hört aber den Ton und kommt nachsehen")
	var stand := nah.global_position
	await warte(1.0)
	pruefe(nah.global_position.distance_to(stand) < 0.1, "solange der Ton trägt, rührt er sich nicht (%.2f m)" % nah.global_position.distance_to(stand))
	pruefe(not ring.punkt.benutzen(sp) and ring.punkt.hindernis(sp) == "Der Kristall schwingt noch aus" and ring.angeschlagen == 1, "danach muss der Kristall erst ausschwingen")
	ring._zeit = ring.bereit_ab + 0.1
	pruefe(ring.punkt.hindernis(sp) == "", "nach %d Sekunden ist er wieder bereit" % int(Stimmring.PAUSE))
	pruefe(await warte_bis(func(): return nah.global_position.distance_to(stand) > 0.3, Stimmring.STARRE + 2.0), "danach läuft der Zombie weiter")
	nah.queue_free()
	weit.queue_free()
	_spieler_hin(sp, zurueck, 1.0, false)
	await warte(0.2)
	b.regie.set_physics_process(true)


## Ein Zombie, der still auf dem Gleis steht (ort = Boden).
## Räumt einen Zombie aus `_gleis_zombie` weg, ohne dass die Regie ihn als Rückkehrer für die laufende Welle zählt.
func _testzombie_weg(b: Bunker, z: Zombie) -> void:
	b.regie.lebend.erase(z)
	b.regie._weit_weg.erase(z)
	z.queue_free()


func _gleis_zombie(b: Bunker, ort: Vector3, leben: float) -> Zombie:
	var werte := {"sorte": ZombieKoerper.VARIANTEN[0], "leben": leben, "tempo": 1.0, "gang": Wellen.Gang.SCHLURFEN, "schaden": 0.0, "ziel": b.spieler}
	var z := Zombie.new().einrichten(werte)
	b.add_child(z)
	z.global_position = ort
	z.reset_physics_interpolation()
	z._aufgetaucht()
	z.set_physics_process(false)
	b.regie.anmelden(z)
	return z


func _hebel_auf(bahn: Grubenbahn, raste: int) -> void:
	for i in 2 * Bahnwerte.RASTEN + 1:
		if bahn.hebel != raste:
			bahn.hebel_stellen(raste - bahn.hebel)


## Die Grubenbahn fährt die Zahnradrampe hinauf zur Zeche (aus teste_fahrzeuge, mit Akku, der Spieler am Fahrerplatz).
func _teste_rampe(b: Bunker, bahn: Grubenbahn, netz: Bahnnetz, schlaege: Array) -> void:
	var sp := b.spieler
	var zeche := netz.abzweig("zeche")
	var weiche: Weiche = b.anker.get("weiche_zeche")
	var rampe: Rampe = b.anker.get("rampe")
	pruefe(zeche > 0 and weiche != null and rampe != null and rampe.signale.size() == 2, "Gleis, Weiche und Signale der Zahnradrampe stehen")
	if zeche < 0 or weiche == null or rampe == null:
		return
	var schott: Schott = null
	for e: Dictionary in bahn.sperren:
		if int(e.gleis) == zeche:
			schott = e.schott
	pruefe(schott != null and schott.von == BunkerPlan.BRECHER and schott.nach == BunkerPlan.WAGENHALLE and not schott.offen,
		"die Bahn kennt das Schott oben an der Rampe")
	pruefe((rampe.signale[0].rot as StandardMaterial3D).emission_energy_multiplier > 1.0, "solange es zu ist, zeigen die Rampensignale rot")
	# Zombies kommen die Rampe hinauf: das Navigationsnetz reicht vom Fuß bis zum Kopf
	var karte := b.get_world_3d().navigation_map
	var fuss := Vector3(BunkerPlan.RAMPE_X_ROH * BunkerPlan.SKALA - 1.8, 0.0, BunkerPlan.RAMPE_UNTEN_ROH * BunkerPlan.SKALA - 1.0)
	var kopf := Vector3(fuss.x, BunkerPlan.ETAGE_HOEHE - 0.2, BunkerPlan.RAMPE_OBEN_ROH * BunkerPlan.SKALA + 1.0)
	var weg := NavigationServer3D.map_get_path(karte, fuss, kopf, true)
	pruefe(weg.size() > 1 and weg[-1].distance_to(kopf) < 1.0, "Zombies finden den Weg die Rampe hinauf (bis %s)" % [weg[-1] if weg.size() > 0 else Vector3.ZERO])
	# hinauf
	weiche.stellen(true)
	var a: Dictionary = netz.abzweige[zeche - 1]
	bahn.versetzen(Bahnnetz.RING, fposmod(float(a.s) - 6.0, netz.laenge))
	_spieler_hin(sp, bahn.global_position + Vector3(0, 0.7, 0), 1.0, false)
	pruefe(bahn.aufsteigen(sp) and sp.platz == bahn.fahrer, "aufsteigen in der Brecherhalle")
	await warte(0.3)
	schlaege[0] = 0
	_hebel_auf(bahn, Bahnwerte.RASTEN)
	pruefe(await warte_bis(func(): return bahn.gleis == zeche and netz.zahnstange(bahn.gleis, bahn.s), 8.0), "über die Weiche auf das Gleis zur Zeche und auf die Zahnstange")
	await warte(1.5)
	pruefe(absf(bahn.tempo) <= Bahnwerte.ZAHN_TEMPO + 0.05 and bahn.global_basis.z.y > 0.3, "auf der Zahnstange fährt sie langsam und neigt sich (%.1f m/s)" % bahn.tempo)
	await warte_bis(func(): return schlaege[0] > 0 or bahn.halt_grund == "Schott geschlossen", 20.0)
	await warte(0.3)
	pruefe(bahn.halt_grund == "Schott geschlossen" and bahn.steht(),
		"oben hält sie vor dem geschlossenen Schott („%s“, Gleis %d bei %.1f m, %.1f m/s, Hebel %d, %d Anschläge, %s)" % [bahn.halt_grund, bahn.gleis, bahn.s, bahn.tempo, bahn.hebel, schlaege[0], bahn.global_position])
	pruefe(bahn.global_position.y > BunkerPlan.ETAGE_HOEHE - 1.5 and sp.global_position.y > BunkerPlan.ETAGE_HOEHE - 1.0, "… und hat den Spieler mit hinaufgenommen (%.1f m)" % sp.global_position.y)
	# Steht sie, hält das Zahnrad sie fest
	_hebel_auf(bahn, 0)
	await warte(1.0)
	var halt_s := bahn.s
	await warte(1.0)
	pruefe(absf(bahn.s - halt_s) < 0.01, "auf der Rampe rollt sie nicht zurück")
	for e: Dictionary in bahn.sperren:
		if int(e.gleis) == zeche:
			(e.schott as Schott).oeffnen()   # dazu die Schotte der Zeche auf dem Weg zur Hängebank
	pruefe(await warte_bis(func(): return (rampe.signale[0].gruen as StandardMaterial3D).emission_energy_multiplier > 1.0, 4.0), "ist das Schott offen, zeigen die Signale grün")
	_hebel_auf(bahn, Bahnwerte.RASTEN)
	pruefe(await warte_bis(func(): return bahn.halt_grund == "Gleisende", 35.0), "durch die Zeche bis an den Prellbock (%s)" % bahn.halt_grund)
	pruefe(BunkerPlan.bereich_von(bahn.global_position + Vector3(0, 0.5, 0)) == BunkerPlan.HAENGEBANK and absf(bahn.global_position.y - BunkerPlan.ETAGE_HOEHE) < 0.3,
		"die Bahn steht oben in der Hängebank neben dem Förderkorb (%s)" % bahn.global_position)
	_hebel_auf(bahn, 0)
	await warte_bis(bahn.steht, 3.0)
	bahn.absteigen(sp)
	weiche.stellen(false)
	await warte(0.3)


## Schicht (schicht/): Marke vom Brett nehmen und tauschen, Rohkristalle sammeln (Fund, Druse), Stationsmaschine für ein
## Meisterstück anwerfen und eines der zwei nehmen, im Trichter ein Ding fertigen, Nachlass der Marke, Schichtzettel.
func teste_schicht(b: Bunker) -> void:
	var sp := b.spieler
	var zurueck := sp.global_position
	var s := b.schicht
	b.regie.set_physics_process(false)
	for k: Zombie in b.regie.lebend.duplicate():
		k.zurueckziehen()
	pruefe(s != null and s.marke == "" and s.ausbauten.is_empty(), "die Schicht beginnt ohne Marke und ohne Ausbau")
	# Markenbrett in der Schachthalle
	var brett: Markenbrett = b.anker.get("markenbrett")
	pruefe(brett != null and BunkerPlan.bereich_von(brett.global_position + brett.global_basis.z * 0.8) == BunkerPlan.EINGANG, "das Markenbrett hängt in der Schachthalle")
	if brett == null:
		return
	sp.global_position = brett.global_position + brett.global_basis.z * 1.6 + Vector3(0, 0.05, 0)
	sp.reset_physics_interpolation()
	await warte(0.2)
	pruefe(brett.punkte.size() == Grubenmarken.REIHENFOLGE.size() and brett.marken.size() == brett.punkte.size(), "sechs Marken am Brett")
	var zettel: Schichtzettel = b.hud.find_children("*", "Schichtzettel", true, false)[0]
	pruefe(not zettel.visible, "ohne Marke kein Schichtzettel")
	var steiger: Kaufpunkt = brett.punkte.steiger
	var stand := b.konto.stand
	pruefe(steiger.hindernis(sp) == "" and steiger.kosten == 0, "die erste Marke ist frei")
	pruefe(steiger.benutzen(sp) and s.marke == "steiger" and sp.marke == "steiger", "Marke Steiger genommen")
	pruefe(b.konto.stand == stand + Grubenmarken.START_PUNKTE, "der Steiger bringt Startpunkte mit")
	pruefe(not (brett.marken.steiger as Node3D).visible, "die Marke hängt nicht mehr am Haken")
	pruefe(steiger.hindernis(sp) == "Das ist deine Marke", "die eigene Marke kann man nicht noch einmal nehmen")
	pruefe(zettel.visible and zettel.zeilen().size() == 1 and String(zettel.zeilen()[0][0]) == "Marke 17 · Steiger", "Schichtzettel zeigt die Marke (%s)" % [zettel.zeilen()])
	# tauschen kostet, die alte Marke hängt wieder am Brett, ihre Startausrüstung gibt es nicht noch einmal
	var elektriker: Kaufpunkt = brett.punkte.elektriker
	b.konto.gutschrift(20000)
	elektriker.hindernis(sp)
	pruefe(elektriker.kosten == Grubenmarken.TAUSCH, "eine andere Marke kostet %d" % Grubenmarken.TAUSCH)
	pruefe(elektriker.benutzen(sp) and s.marke == "elektriker", "Marke getauscht: Elektriker")
	pruefe((brett.marken.steiger as Node3D).visible and not (brett.marken.elektriker as Node3D).visible, "die alte Marke hängt wieder am Haken")
	stand = b.konto.stand
	steiger.benutzen(sp)
	pruefe(s.marke == "steiger" and b.konto.stand == stand - Grubenmarken.TAUSCH, "zurücktauschen kostet, die Startpunkte gibt es nur einmal")
	elektriker.benutzen(sp)
	# Maschinen: je Station eine, im Bereich ihres Zweigs
	for zweig: String in Zweige.REIHENFOLGE:
		var m: Stationsmaschine = b.anker.get("maschine_" + zweig)
		pruefe(m != null and BunkerPlan.bereich_von(m.konsole.global_position + m.konsole.global_basis.z * 1.0) == int(Zweige.ZWEIGE[zweig].bereich),
			"Maschine %s steht in: %s" % [Zweige.ZWEIGE[zweig].maschine, BunkerPlan.NAMEN[Zweige.ZWEIGE[zweig].bereich]])
	var umformer: Stationsmaschine = b.anker.get("maschine_strom")
	var hammer: Stationsmaschine = b.anker.get("maschine_eisen")
	if umformer == null or hammer == null:
		return
	pruefe(hammer.preis() == Zweige.PREIS and umformer.preis() == Zweige.preis("strom", [], Grubenmarken.NACHLASS) and umformer.preis() < hammer.preis(),
		"der Elektriker bekommt den Umformer billiger (%d statt %d)" % [umformer.preis(), hammer.preis()])
	# Fallhammer: ohne Rohkristalle kein Meisterstück
	sp.global_position = hammer.konsole.global_position + hammer.konsole.global_basis.z * 1.3 + Vector3(0, 0.05, 0)
	sp.reset_physics_interpolation()
	await warte(0.3)
	hammer.eile = 30.0
	pruefe(s.kristalle == 0 and hammer.punkt.hindernis(sp) == "Zu wenig Rohkristalle", "ohne Rohkristalle läuft der Fallhammer nicht (%s)" % hammer.punkt.hindernis(sp))
	pruefe(hammer.punkt.text.contains("%d Rohkristalle" % Zweige.KRISTALLE[0]) and hammer.griff.text.contains("Handgriff"), "Meisterstück und Handgriff (%s | %s)" % [hammer.punkt.text, hammer.griff.text])
	# Rohkristall: fällt, zieht zum Spieler, landet in der Tasche
	var gefallen := s.kristall_fallen(sp.global_position + sp.global_basis.z * -2.5 + Vector3(0, 0.8, 0), 1)
	pruefe(gefallen.size() == 1 and is_instance_valid(gefallen[0]), "ein Rohkristall liegt vor dem Spieler")
	pruefe(await warte_bis(func(): return s.kristalle == 1, 4.0), "er fliegt zum Spieler und landet in der Tasche")
	pruefe(zettel.zeilen().any(func(z: Array) -> bool: return String(z[0]) == "Rohkristalle ×1"), "Schichtzettel zählt die Rohkristalle (%s)" % [zettel.zeilen()])
	# Druse: drei Treffer, sie bricht, ein Kristall springt heraus; zur nächsten Welle wächst sie nach
	var drusen := get_nodes_in_group(Druse.GRUPPE)
	pruefe(drusen.size() >= 8, "in der Grube stehen Drusen (%d)" % drusen.size())
	var druse: Druse = null
	for d: Druse in drusen:
		if BunkerPlan.bereich_nahe(d.global_position) == BunkerPlan.KRATER:
			druse = d
	if druse == null and not drusen.is_empty():
		druse = drusen[0]
	if druse != null:
		sp.global_position = druse.mitte() + druse.global_basis.z * 1.0 - Vector3(0, 0.4, 0)
		sp.reset_physics_interpolation()
		await warte(0.5)
		pruefe(BunkerPlan.etage_von(druse.global_position.y) == 0 and druse.collision_layer == Schiessding.EBENE, "Drusen liegen auf der Ebene der Schüsse")
		var vorne := druse.mitte() + druse.global_basis.z * 0.4
		pruefe(Schiessding.melden(druse, vorne, -druse.global_basis.z, 30.0) > 0 and druse.treffer == 1 and not druse.kaputt, "ein Schuss trifft die Druse, sie hält noch")
		for k in Zweige.DRUSE_TREFFER - 1:
			druse.beschossen(vorne, -druse.global_basis.z, 30.0)
		pruefe(druse.kaputt and druse.brueche == 1, "nach %d Treffern bricht sie" % Zweige.DRUSE_TREFFER)
		pruefe(await warte_bis(func(): return s.kristalle == 1 + Zweige.DRUSE_KRISTALLE, 5.0), "der Rohkristall aus der Druse landet in der Tasche (%d)" % s.kristalle)
		druse.beschossen(vorne, -druse.global_basis.z, 30.0)
		pruefe(druse.brueche == 1 and s.kristalle == 1 + Zweige.DRUSE_KRISTALLE, "ein Stumpf gibt nichts mehr")
		s._welle_beginnt(1)
		pruefe(not druse.kaputt and druse.treffer == 0, "zur nächsten Welle ist sie nachgewachsen")
	# Funde von Zombies: nur in der Grube, Bosse immer
	pruefe(Zweige.FUND_BOSS >= 1 and Zweige.FUND_CHANCE > 0.0 and Zweige.FUND_SPEZIAL > Zweige.FUND_CHANCE, "Spezialgegner lassen öfter Rohkristalle fallen")
	# Funde auf jeder Etage, Pechschutz und Serie ohne eigenen Treffer
	var tasche := s.kristalle
	Schichtwerk.funde_an = true
	var oben := Zombie.new()
	b.add_child(oben)
	oben.global_position = Vector3(0, BunkerPlan.ETAGE_HOEHE + 0.2, 0)
	s.ohne_fund = Zweige.FUND_PECH - 1
	pruefe(BunkerPlan.etage_von(oben.global_position.y) == 1 and s.fund_fuer(oben, &"koerper") == 1 and s.ohne_fund == 0,
		"auch auf der Zeche fällt ein Rohkristall, spätestens nach %d Kills ohne Fund" % Zweige.FUND_PECH)
	oben.set_meta("elite", true)
	pruefe(s.fund_fuer(oben) == Zweige.FUND_ELITE, "Elite-Zombies lassen immer einen fallen")
	oben.boss = true
	oben.spezial = Bosse.ETAGEN[1]
	pruefe(s.fund_fuer(oben) == Zweige.FUND_BOSS, "der Boss der Etage lässt %d fallen" % Zweige.FUND_BOSS)
	oben.spezial = "schichtfuehrer"
	pruefe(s.fund_fuer(oben) == Zweige.FUND_ZWISCHENBOSS, "ein Schichtführer weniger")
	oben.free()
	s.serie = 0
	var bonus := 0
	for i in Zweige.serie_voll():
		bonus += s._serie_weiter()
	pruefe(s.serie == Zweige.serie_voll() and bonus == 4, "%d Kills ohne eigenen Treffer bringen 1 + 1 + 2 Rohkristalle (%d)" % [Zweige.serie_voll(), bonus])
	s._serie_reisst()
	pruefe(s.serie == 0 and s._serie_weiter() == 0, "ein Treffer am Spieler reißt die Serie")
	Schichtwerk.funde_an = false
	s.serie = 0
	pruefe(s.kristalle == tasche, "die Probe hat nichts in die Tasche gelegt")
	# Meisterstück: Punkte und Rohkristalle, die Show läuft, die äußeren Klappen gehen auf
	sp.global_position = hammer.konsole.global_position + hammer.konsole.global_basis.z * 1.3 + Vector3(0, 0.05, 0)
	sp.reset_physics_interpolation()
	await warte(0.3)
	s.kristalle = 10
	stand = b.konto.stand
	pruefe(hammer.punkt.hindernis(sp) == "" and hammer.punkt.benutzen(sp), "Fallhammer lässt sich anwerfen")
	pruefe(b.konto.stand == stand - Zweige.PREIS and s.kristalle == 10 - Zweige.KRISTALLE[0] and hammer.laeuft and not hammer.wartet(), "bezahlt (Punkte und Rohkristalle), die Maschine läuft")
	pruefe(hammer.punkt.hindernis(sp) != "" and not hammer.griff.aktiv, "während der Show geht nichts")
	var eisen := Zweige.vorrat("eisen")
	pruefe(await warte_bis(func(): return hammer.wartet() and not hammer.laeuft, 8.0), "nach der Show liegt etwas in der Ausgabe")
	pruefe(hammer.angebot == [eisen[0], "", eisen[1]], "links und rechts je ein Meisterstück, die Mitte bleibt zu (%s)" % [hammer.angebot])
	pruefe((hammer.faecher[0] as Kaufpunkt).aktiv and not (hammer.faecher[1] as Kaufpunkt).aktiv and (hammer.faecher[2] as Kaufpunkt).aktiv, "nur die beiden äußeren Fächer sind offen")
	pruefe(hammer.hindernis() == "Nimm erst, was in der Ausgabe liegt", "erst nehmen, dann wieder anwerfen")
	pruefe((hammer.faecher[2] as Kaufpunkt).text.contains(Zweige.AUSBAUTEN[eisen[1]].name), "das Fach nennt das Meisterstück (%s)" % (hammer.faecher[2] as Kaufpunkt).text)
	var nachladen := sp.nachlade_faktor
	pruefe((hammer.faecher[2] as Kaufpunkt).benutzen(sp) and s.ausbauten == [eisen[1]], "Meisterstück genommen: %s" % eisen[1])
	pruefe(s.hat("volle_taschen") and s.hat("schmiedegriff") and not s.hat("stahlmantel") and sp.nachlade_faktor < nachladen, "es bringt seine Wirkungen mit (nachladen ×%.2f)" % sp.nachlade_faktor)
	pruefe(sp.anzug.zeichen.size() == 1 and sp.anzug.zeichen[0] == Zweige.ZWEIGE.eisen.farbe, "das Meisterstück sitzt als Zeichen am Ärmel")
	pruefe(not hammer.wartet() and not (hammer.faecher[0] as Kaufpunkt).aktiv, "das andere Fach ist wieder zu")
	pruefe(hammer.preis() == Zweige.PREIS + Zweige.PREIS_SCHRITT and hammer.kristalle() == Zweige.KRISTALLE[1], "das zweite kostet mehr (%d und %d Rohkristalle)" % [hammer.preis(), hammer.kristalle()])
	pruefe(zettel.zeilen().any(func(z: Array) -> bool: return String(z[0]).contains(Zweige.AUSBAUTEN[eisen[1]].name)), "Schichtzettel zeigt das Meisterstück")
	pruefe(await warte_bis(func(): return hammer.punkt.aktiv, 6.0), "danach ist die Maschine wieder bereit")
	s.kristalle = 10
	var durchschlag := sp.durchschlag_bonus
	pruefe(hammer.punkt.benutzen(sp), "das zweite Meisterstück")
	pruefe(await warte_bis(func(): return hammer.wartet() and not hammer.laeuft, 8.0) and hammer.angebot == [eisen[0], "", ""], "jetzt liegt nur noch das erste in seinem Fach")
	pruefe((hammer.faecher[0] as Kaufpunkt).benutzen(sp) and sp.durchschlag_bonus == durchschlag + 1 and s.ausbauten.size() == 2, "Kristallmantel: Kugeln durchschlagen mehr")
	pruefe(await warte_bis(func(): return hammer.punkt.aktiv, 6.0) and hammer.hindernis() == "Beide Meisterstücke sind gefertigt", "danach hat der Fallhammer nichts mehr")
	# Die Verbrauchsware gibt es jetzt bei Bajo.
	s.kristalle = 2
	var w: Waffe = sp.waffe
	w.magazin.inhalt = 1
	w.magazin.reserve = 0
	var schaden := sp.schaden_faktor
	b.klub.falsch = ""  # sonst trifft ihn ab und zu das gewürfelte Paket mit falschem Siegel
	b.klub.betreten(sp,"bajo")
	b.klub._kaufen("eisen")
	pruefe(s.kristalle == 0 and b.klub.ruf == 1, "Bajo liefert Patronen gegen zwei Kristalle")
	b.klub.zu()
	pruefe(w.magazin.reserve > 0 and is_equal_approx(sp.schaden_faktor, schaden * Zweige.KRISTALLPATRONEN) and s.rest("patronen") > 30.0, "Munition voll, eine Weile mehr Schaden")
	s._patronen_bis = s.uhr()
	await warte(0.1)
	pruefe(is_equal_approx(sp.schaden_faktor, schaden) and s.rest("patronen") == 0.0, "dann sind sie verschossen")
	b.klub.betreten(sp,"bajo")
	b.klub._kaufen("eisen")
	pruefe(b.klub.ruf == 1 and s.kristalle == 0,"kein Kredit")
	b.klub.zu()
	# die anderen Dinge
	var gr := sp.granaten
	gr.hand = gr.hand_max
	pruefe(s.ding_unnoetig("glut") == "Der Gürtel ist voll", "volle Granaten fertigt die Zündkammer nicht")
	gr.hand = 0
	pruefe(s.ding_unnoetig("glut") == "" and s.ding_nehmen("glut") and gr.hand == gr.hand_max, "Sprengladung: der Gürtel ist voll")
	var schild := sp.anzug.schild
	sp.anzug.schild = 0
	pruefe(s.ding_nehmen("strom") and sp.anzug.schild == 1, "Kondensator: eine Ladung für den Prallschild")
	sp.anzug.schild = schild
	var injektor := sp.anzug.injektor_bereit
	sp.anzug.injektor_bereit = false
	pruefe(s.ding_nehmen("blut") and sp.anzug.injektor_bereit and sp.gesundheit.wert == sp.gesundheit.maximum, "Blutampulle: heil, und ein tödlicher Treffer ist abgefangen")
	sp.anzug.injektor_bereit = injektor
	var sicht := sp.sicht_faktor
	pruefe(s.ding_nehmen("schatten") and is_equal_approx(sp.sicht_faktor, sicht * Zweige.RUSSBEUTEL), "Rußbeutel: halb so gut zu sehen")
	s._russ_bis = s.uhr()
	await warte(0.1)
	pruefe(is_equal_approx(sp.sicht_faktor, sicht), "bis der Ruß abgewaschen ist")
	pruefe(not s.ausbau_nehmen(eisen[0]), "dasselbe Meisterstück gibt es nur einmal")
	b.regie.set_physics_process(true)
	sp.global_position = zurueck
	sp.reset_physics_interpolation()
	await warte(0.2)


## Grusel der Kristallgrube (grusel/): Lauernde (liegen wie tot, stehen reglos, wachen durch Nähe, Helmlampe, Lärm und
## Treffer auf), Schreckmomente, die vier Ereignisse der Grube, Grubenlampe, Strom-Show.
func teste_grusel(b: Bunker) -> void:
	var sp := b.spieler
	var zurueck := sp.global_position
	var g := b.grusel
	b.regie.set_physics_process(false)
	for k: Zombie in b.regie.lebend.duplicate():
		k.zurueckziehen()
	var kills_vorher: int = b.regie.statistik.kills   # hier sterben Zombies; die Statistik am Ende zählt nur den Kill aus teste_welle
	var schild_vorher := sp.anzug.schild
	sp.anzug.schild = 0                               # hier soll Schaden ankommen
	sp.gesundheit.wert = sp.gesundheit.maximum
	pruefe(g != null and not Grubengrusel.an, "die Regie des Grusels steht; in den Tests würfelt sie nicht")
	if g == null:
		return
	sp.global_position = BunkerPlan.START
	sp.reset_physics_interpolation()
	await warte(0.3)
	# --- ein Platz im Lokschuppen, weit weg und nicht im Blick ---
	var schuppen := BunkerPlan.raum("lokschuppen")
	var platz := _grusel_platz(g, schuppen, true)
	pruefe(not platz.is_empty(), "die Regie findet einen Platz für einen Liegenden")
	if platz.is_empty():
		return
	var q: Vector3 = platz.ort
	pruefe(q.distance_to(sp.global_position) >= Grusel.ABSTAND_SPIELER and not g._im_blick(q), "der Platz liegt weit weg und außer Sicht")
	# --- der Liegende: wie tot, bis jemand vorbeigeht ---
	var liegt := g.lauerer_stellen(q, 0.4, true)
	await warte(0.3)
	pruefe(liegt.lauert and liegt.liegt and liegt.verwest and liegt.zustand == Zombie.Zustand.AUFTAUCHEN, "ein Zombie liegt wie tot")
	pruefe(not b.regie.lebend.has(liegt) and g.lauernde().has(liegt), "er zählt nicht zur Welle, solange er lauert")
	pruefe(liegt._form.disabled and liegt.get_node_or_null("Lauern") == null and liegt.find_children("*", "Lauern", false, false).size() == 1, "über ihn steigt man hinweg, sein Wächter hängt an ihm")
	# die Standorte des Spielers jetzt festlegen, solange dort noch nichts steht (später würfe ein Zombie im Weg sie um)
	var zwei := _grusel_daneben(g, q, 2.0, true)
	var sieben := _grusel_daneben(g, q, 7.0, true)
	sp.global_position = q + (sieben - q) * (6.0 / 7.0)
	sp.reset_physics_interpolation()
	await warte(0.8)
	pruefe(liegt.lauert, "aus sechs Metern rührt er sich nicht")
	sp.global_position = zwei
	sp.reset_physics_interpolation()
	pruefe(await warte_bis(func(): return not liegt.lauert, 2.0), "geht man vorbei, wacht er auf")
	pruefe(b.regie.lebend.has(liegt), "aufgewacht gehört er zur Welle")
	pruefe(await warte_bis(func(): return liegt.zustand == Zombie.Zustand.JAGEN or liegt.zustand == Zombie.Zustand.ANGRIFF, 3.0), "er rappelt sich auf und jagt")
	pruefe(not liegt._form.disabled and not liegt.liegt, "jetzt steht er im Weg")
	var kills: int = b.regie.statistik.kills
	liegt.treffer(1.0e6, &"kopf", liegt.global_position + Vector3(0, 1.6, 0), Vector3.FORWARD)
	pruefe(liegt.ist_tot() and b.regie.statistik.kills == kills + 1 and not b.regie.lebend.has(liegt), "sein Tod zählt als Kill")
	# --- der Stehende: reglos im Dunkeln, die Helmlampe lässt ihn losstürmen ---
	pruefe(sp.kopflampe != null and is_instance_valid(sp.kopflampe), "der Spieler trägt eine Lampe am Helm")
	sp.kopflampe.an = false
	sp.global_position = BunkerPlan.START
	sp.reset_physics_interpolation()
	await warte(0.2)
	var steht := g.lauerer_stellen(q, 0.0, false)
	sp.global_position = sieben
	sp.reset_physics_interpolation()
	var hin := q - sieben
	sp._blick = Vector2(rad_to_deg(atan2(-hin.x, -hin.z)), 0.0)
	await warte(1.0)
	pruefe(steht.lauert and not steht.liegt and not steht._form.disabled, "ein Zombie steht reglos da, die Lampe ist aus")
	sp.kopflampe.an = true
	pruefe(await warte_bis(func(): return not steht.lauert, 3.0), "das Licht der Helmlampe weckt ihn")
	pruefe(steht.tempo >= Zombie.STURM_TEMPO and steht.gang == Wellen.Gang.RENNEN, "und er stürmt los (Tempo %.1f)" % steht.tempo)
	steht.treffer(1.0e6, &"kopf", steht.global_position + Vector3(0, 1.6, 0), Vector3.FORWARD)
	# --- Treffer und Lärm wecken auch ---
	sp.global_position = BunkerPlan.START
	sp.reset_physics_interpolation()
	await warte(0.2)
	var dritter := g.lauerer_stellen(q, 1.0, true)
	await warte(0.2)
	var leben := dritter.leben
	dritter.treffer(5.0, &"koerper", dritter.global_position, Vector3.FORWARD)
	pruefe(not dritter.lauert and dritter.leben < leben, "ein Treffer weckt den Liegenden und tut ihm weh")
	kills = b.regie.statistik.kills
	dritter.treffer(1.0e6, &"kopf", dritter.global_position, Vector3.FORWARD)
	pruefe(dritter.ist_tot() and b.regie.statistik.kills == kills + 1, "wer ihn im Aufstehen erledigt, bekommt den Kill")
	var vierter := g.lauerer_stellen(q, 2.0, true)
	await warte(0.2)
	Tarnung.laerm(b.get_tree(), q + Vector3(30, 0, 0), 20.0)
	pruefe(vierter.lauert, "ferner Lärm weckt ihn nicht")
	Tarnung.laerm(b.get_tree(), q + Vector3(3, 0, 0), 20.0)
	pruefe(not vierter.lauert, "Lärm gleich nebenan weckt ihn")
	var wartet: int = b.regie.zu_spawnen
	pruefe(b.regie.lebend.has(vierter), "er gehört jetzt zur Welle")
	var lebende := b.regie.lebend.size()
	vierter.zurueckziehen()
	await warte(0.2)
	pruefe(b.regie.lebend.size() == lebende - 1 and b.regie.zu_spawnen == wartet, "ein zurückgezogener Lauernder kommt nicht als neuer Zombie wieder")
	# --- die Regie setzt selbst: nur in offenen Räumen, nie im Blick ---
	var gesetzt := 0
	for versuch in 4:
		gesetzt += g.lauerer_setzen(2 - gesetzt)
	pruefe(gesetzt >= 1 and g.lauernde().size() == gesetzt, "zu Beginn einer Welle legt die Regie Lauernde aus (%d)" % gesetzt)
	for z in g.lauernde():
		pruefe(b.offen.get(BunkerPlan.bereich_nahe(z.global_position), false) and BunkerPlan.etage_von(z.global_position.y) == 0, "Lauernde nur in offenen Räumen der Grube")
		pruefe(z.global_position.distance_to(sp.global_position) >= Grusel.ABSTAND_SPIELER, "und nie nah am Spieler")
		z.zurueckziehen()
	await warte(0.2)
	pruefe(g.lauernde().is_empty(), "danach lauert niemand mehr")
	# --- Schreckmomente: nur Klang ---
	pruefe(g.schreck_waehlen(sp) in ["", "stille", "atem", "fluestern", "klopfen"], "die Regie wählt einen Schreck nach der Lage")
	var gesund := sp.gesundheit.wert
	g.schreck("atem")
	pruefe(sp.kamera.find_children("*", "AudioStreamPlayer3D", false, false).size() >= 1 and g.letzter_schreck == "atem", "Atem im Nacken: dicht hinter dem Ohr")
	g.schreck("fluestern")
	g.schreck("klopfen")
	var raum_bus := AudioServer.get_bus_index(&"Raum")
	var laut := AudioServer.get_bus_volume_db(raum_bus)
	g.schreck("stille")
	Engine.time_scale = 4.0
	pruefe(await warte_bis(func(): return AudioServer.get_bus_volume_db(raum_bus) < laut - 20.0, 3.0), "Stille vor dem Angriff: Die Welt sinkt weg")
	pruefe(await warte_bis(func(): return is_equal_approx(AudioServer.get_bus_volume_db(raum_bus), laut), 12.0), "nach dem Sog ist alles wieder da")
	Engine.time_scale = 1.0
	pruefe(sp.gesundheit.wert == gesund, "ein Schreckmoment kostet kein Leben")
	# --- Steinschlag: kündigt sich an, dann trifft er, was darunter steht ---
	sp.global_position = BunkerPlan.START
	sp.reset_physics_interpolation()
	await warte(0.2)
	var opfer := g.lauerer_stellen(q, 0.0, false)
	var stein := g.ereignis_schicken("steinschlag", sp, q)
	pruefe(stein != null and stein.art == "steinschlag" and not stein.gefallen, "Steinschlag: erst rieselt es")
	pruefe(g.ereignis_schicken("grubengas", sp, q) == null, "nur ein Ereignis zur selben Zeit")
	Engine.time_scale = 4.0
	kills = b.regie.statistik.kills
	pruefe(await warte_bis(func(): return stein.gefallen, Grusel.STEINSCHLAG_WARNUNG + 2.0), "dann fallen die Brocken")
	pruefe(await warte_bis(func(): return opfer.ist_tot(), 3.0) and b.regie.statistik.kills == kills + 1, "wer darunter steht, wird erschlagen")
	Engine.time_scale = 1.0
	pruefe(sp.gesundheit.wert == gesund, "der Spieler stand weit genug weg")
	stein.queue_free()
	await warte(0.2)
	# --- Grubengas: zehrt, ein Funke lässt es verpuffen ---
	var gas := g.ereignis_schicken("grubengas", sp, q)
	pruefe(gas != null and Grubenereignis.wolken.has(gas), "Grubengas: Eine Wolke steht")
	sp.global_position = q + Vector3(0, 0.05, 0)
	sp.reset_physics_interpolation()
	pruefe(await warte_bis(func(): return sp.gesundheit.wert < gesund, 2.0), "in der Wolke verliert man Leben")
	sp.global_position = BunkerPlan.START
	sp.reset_physics_interpolation()
	sp.gesundheit.wert = sp.gesundheit.maximum
	var drin := g.lauerer_stellen(q, 0.0, false)
	await warte(0.2)
	Grubenereignis.funke(q + Vector3(40, 0, 0), 3.0)
	pruefe(not gas.gezuendet, "eine ferne Explosion zündet nichts")
	kills = b.regie.statistik.kills
	Grubenereignis.funke(q + Vector3(2, 0, 0), 3.0)
	pruefe(gas.gezuendet and not Grubenereignis.wolken.has(gas), "eine Granate in der Wolke zündet sie")
	pruefe(await warte_bis(func(): return drin.ist_tot(), 2.0) and b.regie.statistik.kills == kills + 1, "die Verpuffung reißt mit, was darin steht")
	var gas_id := gas.get_instance_id()   # keine freigegebenen Knoten in Lambdas fangen
	pruefe(await warte_bis(func(): return not is_instance_id_valid(gas_id), 8.0), "danach ist die Wolke weg")
	# ein Schuss durch die Wolke zündet sie auch
	gas = g.ereignis_schicken("grubengas", sp, q)
	sp.global_position = sieben
	sp.reset_physics_interpolation()
	hin = q - sieben
	sp._blick = Vector2(rad_to_deg(atan2(-hin.x, -hin.z)) + 150.0, 0.0)
	await warte(0.3)
	gas._schuss(sp)
	pruefe(not gas.gezuendet, "ein Schuss in die andere Richtung zündet nichts")
	sp._blick = Vector2(rad_to_deg(atan2(-hin.x, -hin.z)), -6.0)
	await warte(0.3)
	gas._schuss(sp)
	pruefe(gas.gezuendet, "ein Schuss durch die Wolke zündet sie")
	gas_id = gas.get_instance_id()
	await warte_bis(func(): return not is_instance_id_valid(gas_id), 8.0)
	sp.gesundheit.wert = sp.gesundheit.maximum
	# --- Kristallsingen: Zombies taumeln benommen zum Kristall ---
	var fundort: Rect2 = BunkerPlan.raum("fundort").rechteck
	sp.global_position = Vector3(fundort.get_center().x, 0.05, fundort.get_center().y)
	sp.reset_physics_interpolation()
	await warte(0.4)
	pruefe((b.anker.get("kristalle", []) as Array).size() >= 10, "die leuchtenden Kristalle der Grube sind bekannt")
	pruefe(g.ereignis_waehlen(sp) in Grusel.EREIGNISSE, "die Regie wählt ein Ereignis nach dem Ort")
	var singen := g.ereignis_schicken("kristallsingen", sp)
	pruefe(singen != null and not singen.kristall.is_empty() and singen.ort.distance_to(sp.global_position) < 24.0, "ein Kristall in der Nähe beginnt zu singen")
	if singen != null:
		var hoerer := g.lauerer_stellen(sp.global_position + Vector3(1.5, 0, 0), 0.0, false)
		hoerer.schaden = 0.0   # er steht die ganze Zeit neben dem Spieler: Hier geht es ums Taumeln, nicht ums Zuschlagen
		hoerer.aufwachen()
		var schein: OmniLight3D = singen.kristall.schein
		pruefe(await warte_bis(func(): return hoerer.bremse < 1.0 or hoerer._festgenietet > 0.0, 3.0), "wer es hört, taumelt benommen oder bleibt gebannt stehen")
		pruefe(await warte_bis(func(): return schein.light_energy > float(singen.kristall.energie) * 1.3, 2.0), "der Kristall pulsiert")
		Engine.time_scale = 4.0
		var singen_id := singen.get_instance_id()
		var ruhe := float(singen.kristall.energie)
		pruefe(await warte_bis(func(): return not is_instance_id_valid(singen_id), Grusel.SINGEN_DAUER + 8.0), "nach ein paar Sekunden verstummt er")
		pruefe(is_equal_approx(schein.light_energy, ruhe), "der Kristall leuchtet wieder wie zuvor")
		Engine.time_scale = 1.0
		pruefe(hoerer.ist_tot() or hoerer.bremse == 1.0, "danach laufen die Zombies wieder wie zuvor")
		if not hoerer.ist_tot():
			hoerer.zurueckziehen()
	# --- Wasser: steigt am Kratergrund, alle waten langsam ---
	sp.global_position = BunkerPlan.krater_punkt(200.0, 9.0, -BunkerPlan.KRATER_TIEFE + 0.05)
	sp.reset_physics_interpolation()
	await warte(0.4)
	var wasser := g.ereignis_schicken("wasser", sp)
	pruefe(wasser != null and wasser.pegel == 0.0 and sp.tempo_faktor == 1.0, "Wasser: Am Kratergrund beginnt es zu steigen")
	Engine.time_scale = 4.0
	pruefe(await warte_bis(func(): return wasser.pegel > Grusel.WASSER_HOEHE * 0.8, 12.0), "es steigt auf gut einen halben Meter")
	pruefe(sp.global_position.y < -BunkerPlan.KRATER_TIEFE + 1.0 and is_equal_approx(sp.tempo_faktor, Grusel.WASSER_TEMPO), "im Wasser watet man langsam (y %.1f, Faktor %.2f)" % [sp.global_position.y, sp.tempo_faktor])
	var wasser_id := wasser.get_instance_id()
	pruefe(await warte_bis(func(): return not is_instance_id_valid(wasser_id), Grusel.WASSER_DAUER + 10.0), "nach einer Weile läuft es wieder ab")
	Engine.time_scale = 1.0
	pruefe(sp.tempo_faktor == 1.0, "danach läuft man wieder normal")
	# --- Grubenlampe: die einfache Lampe vom Start, zur Marke brennt sie voll, das Anzugmodul macht sie stärker ---
	sp.kopflampe.queue_free()
	sp.kopflampe = null
	await warte(0.1)
	pruefe(sp.grubenlampe_nehmen() and sp.kopflampe.einfach and not sp.kopflampe.mit_akku, "die Grubenlampe hat keinen Akku")
	pruefe(is_equal_approx(sp.kopflampe.licht.spot_range, Kopflampe.REICHWEITE * float(Kopflampe.GRUBENLAMPE.reichweite)), "sie leuchtet nicht so weit wie die Kopflampe")
	pruefe(not sp.grubenlampe_nehmen(), "eine zweite gibt es nicht")
	pruefe(sp.kopflampe.voll_machen() and is_equal_approx(sp.kopflampe.licht.spot_range, Kopflampe.REICHWEITE) and not sp.kopflampe.voll_machen(), "zur ersten Marke brennt sie voll")
	sp.kopflampe_anlegen()
	pruefe(sp.kopflampe.stufe == 1 and sp.kopflampe.licht.spot_range > Kopflampe.REICHWEITE, "das Anzugmodul rüstet sie auf")
	sp.kopflampe.einfach = true
	sp.kopflampe.aufruesten()
	pruefe(not sp.kopflampe.voll_machen(), "mit Anzugmodul bringt die Marke keine neue Lampe")
	# --- Strom-Show: Station für Station ---
	var unten := {}
	for raum: Dictionary in BunkerPlan.RAEUME:
		if raum.etage == 0:
			unten[raum.bereich] = true
	pruefe(b.licht.verzug_fuer.is_valid() and g._rang.size() == unten.size() and int(g._rang.get(BunkerPlan.TURBINE, -1)) == 0, "die Stationen schalten der Reihe nach, die Turbinenhalle zuerst")
	pruefe(is_equal_approx(g._strom_verzug(b.licht.generator), Grusel.strom_verzug(0)) and g._strom_verzug(Vector3(0, BunkerPlan.ETAGE_HOEHE + 1.0, 0)) < 0.0, "oben schaltet das Licht wie bisher")
	pruefe(g._strom_verzug(Vector3(0, 0.5, 5.0)) > Grusel.strom_verzug(0), "die Schachthalle kommt später als die Turbinenhalle")
	g._schuetz(BunkerPlan.TURBINE)
	# aufräumen
	pruefe(not sp.tot and not b.regie.vorbei, "der Spieler hat den Grusel überlebt")
	b.regie.statistik.kills = kills_vorher
	sp.anzug.schild = schild_vorher
	sp.gesundheit.wert = sp.gesundheit.maximum
	b.regie.set_physics_process(true)
	sp.global_position = zurueck
	sp.reset_physics_interpolation()
	await warte(0.2)


## Die Geheimquest der Kristallgrube von den Tonbändern bis zum Sieg, mit eigenem Bunker (… -- nur=quest_allein).
func teste_quest_allein() -> void:
	Steuerung.frei = false
	Steuerung.modus = Steuerung.WELLEN
	change_scene_to_file("res://maps/bunker/bunker.tscn")
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	var b := current_scene as Bunker
	await warte_bis(b.navigation_bereit, 60.0)
	await warte(0.5)   # das Netz ist gebacken, der Server gleicht es erst im nächsten Schritt ab
	await teste_quest(b)
	Engine.time_scale = 1.0
	# der lange Todesklang der Ader läuft noch: anhalten, sonst meldet Godot beim Beenden eine belegte Ressource
	for k in b.find_children("*", "AudioStreamPlayer3D", true, false):
		(k as AudioStreamPlayer3D).stop()
	await warte(0.2)


## Zechenkolonie (maps/bunker/kolonie/): eigener Plan auf einer Etage, Einstiege und Rohrpost auf dem Netz, Bajos Börse
## mit Spielsaal; danach gilt wieder der alte Bunker (… -- nur=kolonie_allein).
func teste_kolonie_allein() -> void:
	Umbau.regeln_an = false
	Schichtwechsel.befehl_fest = "-"   # ohne Schichtbefehl: Karten wirken allein; vorziehen prüft _teste_kolonie_kippt
	Raumvorrat.fest = {"lohnbuero": "lohnbuero", "lichtspiele": "lichtspiele"}   # die alten Räume; die neuen prüft teste_raumvorrat_allein
	Steuerung.frei = false
	Steuerung.modus = Steuerung.WELLEN
	change_scene_to_file(Steuerung.KOLONIE)
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	var b := current_scene as Bunker
	pruefe(b != null and b.kolonie and BunkerPlan.kolonie, "Zechenkolonie lädt mit eigenem Plan")
	if b == null:
		return
	await warte_bis(b.navigation_bereit, 60.0)
	await warte(0.5)
	pruefe(not BunkerPlan.raum("strasse").is_empty() and BunkerPlan.raum("ruestkammer").is_empty() and BunkerPlan.raum("kaue").is_empty(),
		"die Kolonie hat ihre Räume, nicht die des alten Bunkers")
	pruefe(BunkerPlan.RAEUME.all(func(r: Dictionary): return int(r.etage) == 1), "alles auf einer Etage")
	pruefe(BunkerPlan.NAMEN[BunkerPlan.LOHNHALLE] == "Barbarastraße" and BunkerPlan.NAMEN[BunkerPlan.HAENGEBANK] == "Bahnhof", "Bereiche heißen nach der Kolonie")
	pruefe(b.licht.strom, "die Kolonie hat von Anfang an Strom")
	var haeute := {"strasse": BunkerPlan.LOHNHALLE, "platz": BunkerPlan.raum("platz").bereich}
	pruefe(haeute.keys().all(func(n: String) -> bool:
		var haut := b.find_child("Felshaut_" + n, true, false)
		return haut != null and haut.get_parent() == b.raumschlaf.halter[haeute[n]]), "der Fels schläft mit seinem Raum, nicht mit dem Bereich der geteilten Ebene")
	pruefe(b.chor != null and b.chor.schlaeft(), "die Geschichte schläft")
	pruefe(b.resonanzkammer != null and b.anker.get("ruestwerk") != null and BunkerPlan.NAMEN[BunkerPlan.GRUBENWEHR] == "Armory 09",
		"Armory 09: Stimmwerk (I–III) und Rüstwerk")
	var karte := b.get_world_3d().navigation_map
	await warte_bis(func(): return NavigationServer3D.map_get_closest_point_owner(karte, BunkerPlan.START) != RID(), 30.0)
	var fern := []
	for e: Dictionary in BunkerPlan.EINSTIEGE:
		var vor: Vector3 = e.ort + e.get("blick", Vector3.ZERO) * 1.2
		if NavigationServer3D.map_get_closest_point(karte, vor).distance_to(vor) > 1.0:
			fern.append(str(e.ort))
	pruefe(fern.is_empty(), "jeder Einstieg mündet aufs Netz (%s)" % ", ".join(fern))
	var stationen := b.rohrpost.stationen if b.rohrpost else []
	pruefe(stationen.size() == 4 and stationen.all(func(st: Node3D):
		return NavigationServer3D.map_get_closest_point(karte, st.global_position).distance_to(st.global_position) < 1.5),
		"vier Rohrpost-Stationen, alle erreichbar")
	var n := b.nebenraeume
	pruefe(n != null and n.boerse != null and n.boerse.saal != null and n.boerse.saal.poker != null, "Bajos Börse mit Spielsaal und Pokertisch")
	# Ausgänge der Börse setzen frei ab (nicht in der Kapelle), auf dem Netz
	var raum := b.get_world_3d().direct_space_state
	var huelle := PhysicsShapeQueryParameters3D.new()
	var kapsel := CapsuleShape3D.new()
	kapsel.radius = 0.4
	kapsel.height = 1.8
	huelle.shape = kapsel
	huelle.collision_mask = 1
	var eingeklemmt := []
	for ziel: Vector3 in n.ausgangsziele:
		huelle.transform = Transform3D(Basis.IDENTITY, ziel + Vector3.UP * 1.0)
		if not raum.intersect_shape(huelle, 1).is_empty() or NavigationServer3D.map_get_closest_point(karte, ziel).distance_to(ziel) > 1.0:
			eingeklemmt.append(str(ziel))
	pruefe(n.ausgangsziele.size() == 2 and eingeklemmt.is_empty(), "Ausgänge der Börse setzen frei ab (%s)" % ", ".join(eingeklemmt))
	var tor_platz: Schott = null
	for s: Schott in b.schotte:
		if s.von == BunkerPlan.HAENGEBANK and s.nach == BunkerPlan.LEITSTAND:
			tor_platz = s
	# Durchgänge ohne Schott (Hauseingänge, Durchfahrten) sind frei: keine Hauswand steht in der Toreinfahrt
	huelle.exclude = b.find_children("*", "Raumtuer", true, false).map(func(t: Raumtuer): return t._koerper.get_rid())   # gehen von selbst auf
	var zu := []
	for i in BunkerPlan.RAEUME.size():
		var r: Dictionary = BunkerPlan.RAEUME[i]
		if r.get("kammer", "") == "markt" or r.name == "markt":
			continue   # Börse und Spielsaal: hinter der Tresortür, eigene Tests
		for seite in BunkerPlan.seiten(r.rechteck):
			for d in BunkerPlan.durchgaenge(i, seite):
				var mitte: Vector3 = BunkerPlan.punkt(seite, (d.von + d.bis) / 2.0, r.y)
				if b.schotte.any(func(st: Schott): return st.global_position.distance_to(mitte) < 1.5):
					continue
				for t in [-0.6, 0.0, 0.6]:
					huelle.transform = Transform3D(Basis.IDENTITY, mitte + seite.normale * t + Vector3.UP * 1.0)
					if not raum.intersect_shape(huelle, 1).is_empty():
						zu.append("%s %s" % [r.name, str(mitte)])
						break
	pruefe(zu.is_empty(), "alle offenen Durchgänge begehbar (%s)" % ", ".join(zu))
	pruefe(tor_platz != null and is_equal_approx(tor_platz.hoehe, 6.0), "Tor zum Marktplatz in Torhöhe, darüber ein Sturz")
	if tor_platz:
		huelle.transform = Transform3D(Basis.IDENTITY, tor_platz.global_position + Vector3.UP * 8.0)
		pruefe(not raum.intersect_shape(huelle, 1).is_empty(), "über dem Tor kein Spalt zum Drüberfliegen")
	var plan := _grubenplan(b)
	if plan:
		plan.rest = 0.0
		plan._process(0.0)
		pruefe(plan.kapitel.begins_with("ZECHENKOLONIE · SCHICHT I"), "Zielleiste zeigt die Kolonie (%s)" % plan.kapitel)
	await _teste_schichtwechsel(b)
	b.queue_free()
	await process_frame
	BunkerPlan.plan_setzen(false)
	pruefe(not BunkerPlan.raum("kaue").is_empty() and BunkerPlan.raum("strasse").is_empty() and BunkerPlan.NAMEN[BunkerPlan.HAENGEBANK] == "Hängebank",
		"danach gilt wieder der alte Bunker")
	Raumvorrat.fest = {}
	Umbau.regeln_an = true


## Umbau der Kolonie (kolonie/umbau.gd): selbe Tür, anderer Raum. Türen, der falsche Raum unter Druck, Aufwachen mit Lohn,
## Kippen im Raum, stiller Tausch; jeder Raum jedes Bauplatzes ist begehbar (… -- nur=umbau_allein).
func teste_umbau_allein() -> void:
	Schichtwechsel.befehl_fest = "-"
	Raumvorrat.fest = {"lohnbuero": "lohnbuero", "lichtspiele": "lichtspiele"}
	Umbau.regeln_an = false
	Steuerung.frei = false
	Steuerung.modus = Steuerung.WELLEN
	change_scene_to_file(Steuerung.KOLONIE)
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	var b := current_scene as Bunker
	var u: Umbau = b.anker.get("umbau") if b else null
	pruefe(u != null and u.plaetze.size() == 2 and u.riss != null, "Umbau: beide Bauplätze stehen bereit")
	if u == null:
		return
	await warte_bis(b.navigation_bereit, 60.0)
	var sp := b.spieler
	var karte := b.get_world_3d().navigation_map
	sp.gesundheit.maximum = 1.0e9
	sp.gesundheit.wert = 1.0e9
	b.regie.halt = true
	for bereich in [BunkerPlan.LOHNHALLE, BunkerPlan.FUNK]:
		b.offen[bereich] = true
	pruefe(u.plaetze.lohnbuero.tueren.size() == 1 and u.plaetze.lichtspiele.tueren.size() == 2, "eine Raumtür je Eingang")
	# Jeder Raum: nur er ist da, Türen und Einstiege hängen an einem Netz
	for p: String in u.plaetze:
		var d: Dictionary = u.plaetze[p]
		for name_raum: String in d.saetze:
			u.schalten(p, name_raum)
			await warte(0.1)
			await warte_bis(func(): return not b._backt, 20.0)
			await warte(0.1)
			var da: Array = d.saetze.keys().filter(func(n: String): return (d.saetze[n] as Raumsatz).huelle.visible)
			pruefe(da == [name_raum] and BunkerPlan.raum(p).variante == name_raum, "%s: nur %s steht da" % [p, name_raum])
			var tuer: Raumtuer = d.tueren[0]
			var vor := tuer.to_global(Vector3(0, 0.1, 1.0))
			var ziele: Array = d.tueren.slice(1).map(func(t: Raumtuer): return t.to_global(Vector3(0, 0.1, -1.6)))
			for e: Einstieg in b.einstiege:
				if u.drin(p, e.ausgang):
					ziele.append(e.ausgang)
			ziele.append(tuer.to_global(Vector3(0, 0.1, -3.0)))
			var fern := ziele.filter(func(z: Vector3):
				var weg := NavigationServer3D.map_get_path(karte, z, vor, true)
				return weg.is_empty() or Vector2(weg[-1].x - vor.x, weg[-1].z - vor.z).length() > 0.8 or Vector2(weg[0].x - z.x, weg[0].z - z.z).length() > 1.2)
			pruefe(fern.is_empty(), "%s: alle Wege führen zur Tür (%s)" % [name_raum, str(fern)])
			pruefe(u.frei(tuer.to_global(Vector3(0, 0, -1.6))), "%s: hinter der Tür ist Platz" % name_raum)
	u.schalten("lohnbuero", "lohnbuero")
	u.schalten("lichtspiele", "lichtspiele")
	pruefe(BunkerPlan.NAMEN[BunkerPlan.FUNK] == "Lichtspiele" and Raumvorrat.raum("lichtspiele") == "lichtspiele", "der Bereich heißt wieder nach dem Kino")
	# Kaufpunkte weggeschalteter Räume findet niemand
	var kaufbar := b.get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE)
	pruefe(kaufbar.all(func(k: Kaufpunkt): return not k.text.begins_with("Sprenggürtel")), "der Sprenggürtel ist mit der Sprengmeisterei weg")
	u.schalten("lohnbuero", "sprengmeisterei")
	pruefe(b.get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE).any(func(k: Kaufpunkt): return k.text.begins_with("Sprenggürtel")), "und mit ihr wieder da")
	u.schalten("lohnbuero", "lohnbuero")
	# Die Tür: geht vor dem Spieler auf, hinter ihm zu
	var t1: Raumtuer = u.plaetze.lohnbuero.tueren[0]
	sp.global_position = t1.to_global(Vector3(0, 0.1, 8.0))
	await warte(1.0)
	pruefe(t1.ist_zu() and t1._koerper.collision_layer == 1, "Raumtür zu, solange niemand davorsteht")
	sp.global_position = t1.to_global(Vector3(0, 0.1, 1.6))
	await warte(1.0)
	pruefe(t1.offen == 1.0 and t1._koerper.collision_layer == 0, "sie fährt vor dem Spieler auf")
	sp.global_position = t1.to_global(Vector3(0, 0.1, 8.0))
	await warte(1.0)
	pruefe(t1.ist_zu(), "und hinter ihm zu")
	# Der falsche Raum lauert: Wer umkehrt, hat ihn nie gesehen
	b.regie.halt = false
	b.regie.welle = 3
	b.regie._pause = 0.0
	await warte_bis(func(): return b.regie.laeuft, 5.0)
	b.regie.zu_spawnen = 9
	b.regie.umgeleitet = true   # hier führt der Test die Zombies, die Welle läuft weiter
	u.lauern_lassen("lohnbuero", "herzkammer")
	await warte(0.9)
	pruefe(u.phase == Umbau.Phase.LAUERT and u.plaetze.lohnbuero.jetzt == "herzkammer" and Raumvorrat.raum("lohnbuero") == "lohnbuero", "hinter der Tür steht die Herzkammer, draußen steht weiter Lohnbüro")
	pruefe(t1.falsch and absf(absf(t1._schild.rotation.z) - PI) < 0.1, "am Schild ist die 9 zur 6 gerutscht")
	sp.global_position = t1.to_global(Vector3(0, 0.1, 20.0))
	await warte(0.6)
	pruefe(u.phase == Umbau.Phase.RUHE and u.plaetze.lohnbuero.jetzt == "lohnbuero" and not t1.falsch, "wer umkehrt, findet beim nächsten Mal das Lohnbüro")
	# Unter Druck auf die Tür zu: gewürfelt wird erst, wenn es eng ist
	Umbau.regeln_an = true
	u.wurf_fest = 0.0
	u._traum_ab = 0.0
	sp.global_position = t1.to_global(Vector3(0, 0.1, 6.0))
	await warte(0.6)
	pruefe(u.phase == Umbau.Phase.RUHE, "ohne Druck bleibt die Tür ehrlich")
	sp.gesundheit.wert = 1.0e8
	await warte(0.6)
	pruefe(u.phase == Umbau.Phase.LAUERT and Raumvorrat.ist_traum(u.plaetze.lohnbuero.jetzt), "unter Druck lauert dahinter ein falscher Raum")
	Umbau.regeln_an = false
	sp.global_position = t1.to_global(Vector3(0, 0.1, -2.0))
	await warte(0.8)
	pruefe(u.phase == Umbau.Phase.TRAUM and t1.gesperrt and t1.ist_zu() and t1._sperre.collision_layer == Spieler.EBENE_SPERRE and b.regie.umgeleitet, "drin fällt die Tür zu und bleibt es")
	pruefe(u.riss.visible and u._klang.playing, "das Bild schwimmt, der Traum ist zu hören")
	await warte_bis(func(): return u.traumzombies().size() >= 2, 15.0)
	pruefe(u.traumzombies().size() >= 2, "Zombies wachsen aus dem Boden")
	pruefe(b.regie.zu_spawnen < 9, "sie gehören zur Welle")
	var kristalle := b.schicht.kristalle
	u.wurf_fest = 1.0   # aufwachen, wo man eingeschlafen ist
	u.ziel = 2
	await warte(1.2)
	for z: Zombie in u.traumzombies().slice(0, 2):
		z.treffer(1.0e6, &"kopf", z.global_position, Vector3.FORWARD)
	await warte(0.1)
	pruefe(u.kills >= 2 and u.phase == Umbau.Phase.KIPPT, "genug erledigt: Das Bild kippt")
	await warte_bis(func(): return u.phase == Umbau.Phase.RUHE, 5.0)
	pruefe(u.plaetze.lohnbuero.jetzt == "lohnbuero" and not t1.gesperrt and not t1.falsch and not b.regie.umgeleitet, "aufgewacht im Lohnbüro, die Tür ist wieder frei")
	await warte(1.5)
	pruefe(b.schicht.kristalle > kristalle, "Lohn: Rohkristalle")
	pruefe(u.frei(sp.global_position), "der Spieler steckt in keinem Möbel")
	pruefe(not u.riss.laeuft, "das Auge ist wieder offen")
	for z: Zombie in b.regie.lebend.duplicate():
		z.zurueckziehen()
	# Der Raum kippt, während man drinsteht
	var kino: Dictionary = u.plaetze.lichtspiele
	b.regie.zu_spawnen = 0
	b.regie.umgeleitet = true
	sp.global_position = (kino.tueren[0] as Raumtuer).to_global(Vector3(0, 0.1, -3.0))
	await warte(0.3)
	u.kippen_lassen("lichtspiele")
	pruefe(u.phase == Umbau.Phase.WARNUNG, "erst zuckt das Licht")
	await warte_bis(func(): return u.phase == Umbau.Phase.TRAUM, 6.0)
	pruefe(u.phase == Umbau.Phase.TRAUM and Raumvorrat.ist_traum(kino.jetzt) and u.drin("lichtspiele", sp.global_position), "dann steht man im falschen Raum")
	await warte(0.3)
	pruefe(u.frei(sp.global_position), "auch dort steckt man nirgends fest")
	u.rest = 0.05
	var vorher := b.schicht.kristalle
	await warte_bis(func(): return u.phase == Umbau.Phase.RUHE, 5.0)
	await warte(0.8)
	pruefe(kino.jetzt == "lichtspiele" and b.schicht.kristalle == vorher, "nur die Zeit abgesessen: aufgewacht ohne Lohn")
	# Freispielen: Der Kristallgarten kommt erst in den Topf, wenn er freigespielt ist, dann aber sofort
	b.regie.halt = true   # keine neue Welle, deren Zombies eine Tür aufhalten
	var gemerkt := Steuerung.herausforderungen
	Steuerung.herausforderungen = Herausforderungen.new()
	pruefe(Raumvorrat.naechster("lichtspiele", "lichtspiele", u._zufall) == "lichtspiele", "Kristallgarten ist noch gesperrt")
	b.schichtwechsel._welle_beginnt(5)
	pruefe(Raumvorrat.naechster("lichtspiele", "lichtspiele", u._zufall) == "kristallgarten", "Welle 5: ab jetzt ist er im Topf")
	await warte_bis(func(): return b.hud._ansage.text.contains("Kristallgarten"), 8.0)
	pruefe(b.hud._ansage.text.contains("Eingelebt") and b.hud._ansage.text.contains("Kristallgarten"), "das wird angesagt (%s)" % b.hud._ansage.text)
	u.traum_endet.emit(true)
	pruefe(Steuerung.herausforderungen.ist_frei("raum:riesenstube") and Steuerung.herausforderungen.ist_frei("karte:schlafwandler"), "einmal freigekämpft: Riesenstube und Schlafwandler")
	b.schichtwechsel.karte = "schlafwandler"
	pruefe(is_equal_approx(u._faktor("traum"), 2.0) and is_equal_approx(u._faktor("traumlohn"), 2.0), "Schlafwandler wirkt auf den Umbau")
	b.schichtwechsel.karte = ""
	# Stiller Tausch nach dem Schichtwechsel, nie vor den Augen des Spielers
	Umbau.regeln_an = true
	u.wurf_fest = 1.0
	b.regie.umgeleitet = true
	sp.global_position = (kino.tueren[1] as Raumtuer).to_global(Vector3(0, 0.1, 5.0))
	for z: Zombie in b.regie.lebend.duplicate():
		z.zurueckziehen()
	b.regie.zu_spawnen = 0   # Zurückgezogene kämen sonst wieder
	await warte(0.8)
	await warte_bis(func(): return u.tueren_zu("lohnbuero"), 5.0)
	u._akt_beginnt(2)
	pruefe(kino.jetzt == "lichtspiele" and u.plaetze.lohnbuero.jetzt == "sprengmeisterei", "neuer Akt: getauscht wird nur, was niemand sieht (%s, %s, Phase %d, Türen zu %s)" % [kino.jetzt, u.plaetze.lohnbuero.jetzt, u.phase, u.tueren_zu("lohnbuero")])
	sp.global_position = BunkerPlan.START
	await warte(0.8)
	u._akt_beginnt(3)
	pruefe(kino.jetzt == "kristallgarten" and BunkerPlan.NAMEN[BunkerPlan.FUNK] == "Kristallgarten", "aus dem Kino wird der Kristallgarten")
	pruefe(b.schotte.any(func(s: Schott): return s._schilder.any(func(l: Label3D): return l.text.begins_with("KRISTALLGARTEN"))), "auch auf dem Schott steht der neue Name")
	pruefe(u.plaetze.lichtspiele.aussen.kristallgarten.inhalt.is_visible_in_tree() or not b.raumschlaf.ist_wach(BunkerPlan.FUNK), "über der Durchfahrt leuchtet das neue Schild")
	b.schichtwechsel.befehl = "wechselschicht"
	b.regie.welle = 7
	await warte_bis(func(): return u.tueren_zu("lohnbuero") and u.tueren_zu("lichtspiele"), 5.0)
	u._welle_beginnt(7)
	pruefe(kino.jetzt == "lichtspiele" and u.plaetze.lohnbuero.jetzt == "sprengmeisterei", "Wechselschicht: Jede Welle tauschen alle")
	b.schichtwechsel.befehl = ""
	Steuerung.herausforderungen = gemerkt
	b.regie.welle = 5
	pruefe(not u.erlaubt(), "in der Bosswelle bleibt jede Tür ehrlich")
	b.queue_free()
	await process_frame
	BunkerPlan.plan_setzen(false)
	Raumvorrat.fest = {}
	Umbau.regeln_an = true
	Raumvorrat.gewaehlt = {}
	Schichtwechsel.befehl_fest = ""


## Schaltwarte (kolonie/schaltwarte.gd): Hebel, Stromfallen mit Schaden, Bremse und Abkühlen, Volllast mit Dunkelheit;
## nach dem Raumtausch sind die Masten auf der Straße weg und kein Strom fließt mehr.
func _teste_schaltwarte(b: Bunker) -> void:
	var u: Umbau = b.anker.umbau
	var sp := b.spieler
	var anlage: Schaltanlage = b.anker.get("schaltanlage")
	pruefe(anlage != null and anlage.fallen.size() == Raumvorrat.SCHALT_FALLEN and anlage.schalter.size() == Raumvorrat.SCHALT_FALLEN + 1, "Schaltwarte: drei Fallen, vier Hebel")
	if anlage == null:
		return
	pruefe(not anlage.fallen[0].can_process(), "solange sie nicht da ist, schlafen ihre Fallen auf der Straße")
	b.regie.halt = true
	for z: Zombie in b.regie.lebend.duplicate():
		z.zurueckziehen()
	b.regie.zu_spawnen = 0
	u.schalten("lohnbuero", "schaltwarte")
	b.konto.stand = 100000
	var nord := anlage.fallen[0]
	sp.global_position = anlage.schalter[0].global_position + Vector3(0, -1.2, -0.5)
	await warte(0.5)
	pruefe(nord.can_process() and b.get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE).has(anlage.schalter[0]), "mit ihr stehen auch die Masten auf der Straße")
	var karte := b.get_world_3d().navigation_map
	await warte_bis(func(): return not b._backt, 20.0)
	await warte(0.2)
	for f in anlage.fallen:   # durch den Vorhang führt ein gerader Weg: Die Masten stehen am Rand
		var quer := (f.b - f.a).cross(Vector3.UP).normalized()
		var mitte := (f.a + f.b) / 2.0
		var weg := NavigationServer3D.map_get_path(karte, mitte + quer * 1.2, mitte - quer * 1.2, true)
		pruefe(not weg.is_empty() and weg[-1].distance_to(mitte - quer * 1.2) < 0.6, "der Weg durch die Falle ist frei")
	var normal := Wellen.leben(maxi(b.regie.welle, 1), b.regie.stufe)
	var stand := b.konto.stand
	pruefe(anlage.schalter[0].benutzen(sp) and b.konto.stand == stand - Raumvorrat.SCHALT_PREIS and nord.an and not anlage.fallen[1].an, "Hebel eins: Strom auf die Straße, nur dort")
	pruefe(anlage.hindernis(0) == "Der Strom fließt schon", "zweimal zahlen geht nicht")
	var ort := (nord.a + nord.b) / 2.0
	var z := _gleis_zombie(b, ort, normal * 1.5)
	stand = b.konto.stand
	await warte(0.5)
	pruefe(z.leben < normal * 1.5 and is_equal_approx(z.bremse, Raumvorrat.SCHALT_BREMSE), "wer im Vorhang steht, verbrennt und kommt kaum voran (%.0f)" % z.leben)
	z.global_position = ort + Vector3(0, 0, 4.0)
	await warte(0.5)
	var danach := z.leben
	pruefe(is_equal_approx(z.bremse, 1.0), "draußen läuft er wieder normal")
	await warte(0.5)
	pruefe(z.leben == danach, "und nimmt keinen Schaden mehr")
	z.global_position = ort
	var id := z.get_instance_id()
	await warte_bis(func():
		var y := instance_from_id(id) as Zombie
		return y == null or y.ist_tot(), 4.0)
	var y := instance_from_id(id) as Zombie
	pruefe((y == null or y.ist_tot()) and b.konto.stand == stand, "der Strom tötet, ohne Punkte zu geben")
	var leben := sp.gesundheit.wert
	sp.global_position = ort
	await warte(0.5)
	pruefe(sp.gesundheit.wert == leben, "dem Spieler tut die Falle nichts")
	nord.rest = 0.05
	await warte(0.2)
	pruefe(not nord.an and nord.kuehlt() > Raumvorrat.SCHALT_PAUSE - 1.0 and anlage.hindernis(0) == "Die Spulen kühlen noch ab", "danach kühlt sie ab")
	# Volllast: alle drei, auch die kühlende, einmal je Welle, das Licht geht in die Knie
	var netz := b.licht.netz_faktor
	pruefe(anlage.schalter[Schaltanlage.VOLL].benutzen(sp) and anlage.fallen.all(func(f: Stromfalle): return f.an), "Volllast: alle drei Fallen stehen")
	pruefe(is_equal_approx(b.licht.netz_faktor, netz * Raumvorrat.SCHALT_DUNKEL) and anlage.hindernis(Schaltanlage.VOLL) == "Volllast geht einmal je Welle", "dafür wird es dunkel, und nur einmal je Welle")
	for f in anlage.fallen:
		f.rest = 0.05
	await warte(0.3)
	pruefe(is_equal_approx(b.licht.netz_faktor, netz), "mit der letzten Falle kommt das Licht zurück")
	# Raumtausch mitten im Betrieb: alles aus, nichts bleibt gebremst oder dunkel
	anlage.welle_voll = -1
	anlage.ziehen(Schaltanlage.VOLL)
	sp.global_position = ort + Vector3(0, 0.1, 6.0)
	await warte(0.2)   # erst weg sein, sonst schiebt ihn der Zombie weg, der an seine Stelle kommt
	z = _gleis_zombie(b, ort, normal * 50.0)
	await warte(0.5)
	pruefe(z.bremse < 1.0, "Zombie hängt im Vorhang")
	u.schalten("lohnbuero", "sprengmeisterei")
	await warte(0.2)
	pruefe(anlage.fallen.all(func(f: Stromfalle): return not f.an) and is_equal_approx(b.licht.netz_faktor, netz) and is_equal_approx(z.bremse, 1.0),
		"wird der Raum ein anderer, ist der Strom weg")
	pruefe(not nord.is_visible_in_tree() and not b.get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE).has(anlage.schalter[0]), "und mit ihm Masten und Hebel")
	_testzombie_weg(b, z)


## Raumvorrat der Kolonie (kolonie/raumvorrat.gd): Auf den Bauplätzen stehen heute Sprengmeisterei und Kristallgarten;
## Sprenglager in Kette, Zündmaschine, Nachschub, Sprenggürtel, Drusen und Treiblicht (… -- nur=raumvorrat_allein).
func teste_raumvorrat_allein() -> void:
	Umbau.regeln_an = false
	Schichtwechsel.befehl_fest = "-"
	Raumvorrat.fest = {"lohnbuero": "sprengmeisterei", "lichtspiele": "kristallgarten"}
	Steuerung.frei = false
	Steuerung.modus = Steuerung.WELLEN
	change_scene_to_file(Steuerung.KOLONIE)
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	var b := current_scene as Bunker
	pruefe(b != null and Raumvorrat.raum("lohnbuero") == "sprengmeisterei" and Raumvorrat.raum("lichtspiele") == "kristallgarten",
		"Raumvorrat: Sprengmeisterei und Kristallgarten stehen auf ihren Bauplätzen")
	if b == null:
		return
	await warte_bis(b.navigation_bereit, 60.0)
	await warte(0.5)
	pruefe(BunkerPlan.raum("lichtspiele").get("variante", "") == "kristallgarten"
		and BunkerPlan.NAMEN[BunkerPlan.FUNK] == "Kristallgarten", "der Plan trägt die Räume des Tages (Stil, Boden, Name des Bereichs)")
	pruefe(b.find_children("*", "Kinoleinwand", true, false).all(func(k: Node3D): return not k.is_visible_in_tree()), "keine Lichtspiele, wo heute der Garten steht")
	var karte := b.get_world_3d().navigation_map
	var stationen := b.rohrpost.stationen if b.rohrpost else []
	pruefe(stationen.size() == 4 and stationen.all(func(st: Node3D):
		return NavigationServer3D.map_get_closest_point(karte, st.global_position).distance_to(st.global_position) < 1.5),
		"Rohrpost auch im Garten erreichbar")
	var fern := []
	for e: Dictionary in BunkerPlan.EINSTIEGE:
		var vor: Vector3 = e.ort + e.get("blick", Vector3.ZERO) * 1.2
		if NavigationServer3D.map_get_closest_point(karte, vor).distance_to(vor) > 1.0:
			fern.append(str(e.ort))
	pruefe(fern.is_empty(), "jeder Einstieg mündet aufs Netz (%s)" % ", ".join(fern))
	var sp := b.spieler
	sp.gesundheit.wert = 1.0e9
	b.konto.stand = 100000
	# Sprengmeisterei: Lager, Zündmaschine, Nachschub, Gürtel
	var lager: Sprenglager = b.anker.get("sprenglager")
	pruefe(lager != null and lager.bereit() == Raumvorrat.SPRENG_KISTEN, "Sprenglager mit %d Kisten" % Raumvorrat.SPRENG_KISTEN)
	if lager:
		sp.global_position = lager.zuender.global_position + Vector3(1.0, -1.2, 0)
		await warte(0.3)
		var stand := b.konto.stand
		pruefe(lager.zuender.benutzen(sp) and b.konto.stand == stand - Raumvorrat.SPRENG_ZUENDEN, "Zündmaschine gedrückt (%d Punkte)" % Raumvorrat.SPRENG_ZUENDEN)
		await warte_bis(func(): return lager.bereit() == 0, 4.0)
		pruefe(lager.bereit() == 0, "das ganze Lager geht in Kette hoch")
		pruefe(lager.zuender.hindernis(sp) == "Das Lager ist leer", "leeres Lager zündet nicht")
		b.regie.welle_beginnt.emit(b.regie.welle + 1)
		pruefe(lager.bereit() == Raumvorrat.SPRENG_KISTEN and lager.lieferungen == 2, "zur nächsten Welle liefert die Zeche nach")
		var kiste := lager.kisten[0]
		kiste.beschossen(kiste.global_position + Vector3(0, 0.3, 0), Vector3.FORWARD, 30.0)
		await warte_bis(func(): return lager.bereit() == 0, 4.0)
		pruefe(lager.bereit() == 0, "ein Schuss auf eine Kiste reicht")
		b.regie.welle_beginnt.emit(b.regie.welle + 1)
	var gurt := b.find_children("*", "Kaufpunkt", true, false).filter(func(k: Kaufpunkt): return k.text.begins_with("Sprenggürtel"))
	pruefe(gurt.size() == 1, "der Sprenggürtel hängt am Regal")
	if gurt.size() == 1:
		var k := gurt[0] as Kaufpunkt
		var vorher := sp.granaten.hand_max
		pruefe(k.benutzen(sp) and sp.granaten.hand_max == vorher + Raumvorrat.SPRENG_GUERTEL_PLUS and sp.granaten.hand == sp.granaten.hand_max,
			"Sprenggürtel: %d Handgranaten mehr" % Raumvorrat.SPRENG_GUERTEL_PLUS)
		pruefe(not k.benutzen(sp), "der Gürtel nur einmal")
	# Kristallgarten: Drusen, Treiblicht einmal je Welle
	var tl: Treiblicht = b.anker.get("treiblicht")
	pruefe(tl != null and tl.drusen.size() == Raumvorrat.GARTEN_DRUSEN, "Kristallgarten mit %d Drusen" % Raumvorrat.GARTEN_DRUSEN)
	if tl:
		sp.global_position = tl.schalter.global_position + Vector3(1.0, -1.2, 0)
		await warte(0.3)
		pruefe(tl.schalter.hindernis(sp) == "Alle Drusen sind reif", "solange alles reif ist, bringt das Treiblicht nichts")
		for d in tl.drusen:
			d.brechen()
		var stand := b.konto.stand
		pruefe(tl.schalter.benutzen(sp) and b.konto.stand == stand - Raumvorrat.GARTEN_TREIBLICHT and tl.drusen.all(func(d: Druse): return not d.kaputt),
			"Treiblicht: alle Drusen wachsen sofort nach")
		tl.drusen[0].brechen()
		pruefe(not tl.schalter.benutzen(sp) and tl.schalter.hindernis(sp).begins_with("Das Treiblicht kühlt ab"), "nur einmal je Welle")
		await warte(1.0)
	await _teste_schaltwarte(b)
	var wandel: Wandel = b.anker.get("wandel")
	var reklame := b.find_children("*", "Label3D", true, false).filter(func(l: Label3D): return l.text == "KRISTALLGARTEN")
	pruefe(not reklame.is_empty(), "über der Durchfahrt am Platz leuchtet der Kristallgarten")
	if wandel and not reklame.is_empty():
		wandel.akt_setzen(2)
		pruefe(reklame.any(func(l: Label3D): return l.text == "TREIBHAUS"), "in Akt II wird der Garten zum Treibhaus")
	b.queue_free()
	await process_frame
	BunkerPlan.plan_setzen(false)
	Raumvorrat.fest = {}
	Raumvorrat.gewaehlt = {}
	Schichtwechsel.befehl_fest = ""


## Schichtwechsel der Kolonie (kolonie/schichtwechsel.gd): Bajo läutet nach dem Akt, holt herein, macht dicht; Karte,
## Umschmelzen, Glocke, dann der nächste Akt mit seinen Stellschrauben.
func _teste_schichtwechsel(b: Bunker) -> void:
	var w := b.schichtwechsel
	pruefe(w != null and w.stand != null and w.akt == 1 and w.phase == Schichtwechsel.Phase.AKT, "Schichtwechsel steht, erster Akt")
	if w == null:
		return
	var sp := b.spieler
	sp.gesundheit.wert = 1.0e9
	w.wurf_fest = 2
	var wandel: Wandel = b.anker.get("wandel")
	var rw: Ruestwerk = b.anker.get("ruestwerk")
	pruefe(wandel != null and wandel.akt == 1 and rw != null and rw.bis_stufe == 3, "erster Akt: Armory Mk I, das Rüstwerk ist versiegelt")
	pruefe(_mk_teile(wandel, 2, false) and _mk_teile(wandel, 3, false), "Mk II und Mk III noch nicht zu sehen")
	b.regie.welle_endet.emit(Akte.WELLEN_JE_AKT)
	pruefe(w.phase == Schichtwechsel.Phase.EINLASS and b.regie.halt and w.angebot.size() == 3 and w.schmelz_angebot.size() == 3,
		"nach der fünften Welle läutet Bajo: Einlass, Regie hält, drei Karten und drei Waffen")
	pruefe(w.stand.kartenpunkte.all(func(k: Kaufpunkt): return k.aktiv) and not w.stand.glocke.aktiv, "Karten wählbar, Glocke erst, wenn dicht")
	w.rest = 0.0
	await warte_bis(func(): return w.phase == Schichtwechsel.Phase.DICHT, 2.0)
	pruefe(w.dicht and b.nebenraeume._im_markt(sp.global_position), "wer draußen bleibt, den holt Bajo herein: dicht")
	pruefe(b.nebenraeume._ausgang_frei(sp, BunkerPlan.HAENGEBANK) != "" and w.stand.glocke.aktiv, "solange dicht, kein Weg hinaus; die Glocke läutet")
	var plan := _grubenplan(b)
	if plan:
		plan.rest = 0.0
		plan._process(0.0)
		pruefe(plan.kapitel == "SCHICHTWECHSEL" and plan.schritte.size() == 3 and plan.schritte[0][1] == Grubenplan.JETZT,
			"Zielleiste: Schichtwechsel, erst die Umbaukarte (%s)" % plan.titel)
	w.karte_waehlen(1)
	var gewaehlt := w.angebot[1]
	pruefe(w.stand.koepfe[1].text == String(Akte.KARTEN[gewaehlt].titel).to_upper(), "die Tafel zeigt die Karten")
	var alt := Arsenal.kennung(sp.waffe.daten)
	pruefe(w._schmelz_frei(sp) != "", "ohne Stufe nichts umzuschmelzen")
	sp.waffe.stufe_setzen("echo", 10)
	pruefe(w.umschmelzen(sp, 0) and Arsenal.kennung(sp.waffe.daten) == w.schmelz_angebot[0] and sp.waffe.stufe == 9
		and sp.waffe.resonanz == "echo" and Arsenal.kennung(sp.waffe.daten) != alt, "Umschmelzen: andere Waffe, Stufe X wird IX, Resonanz bleibt")
	pruefe(not alt in sp.arsenal.namen(), "die eingeschmolzene Waffe ist weg, auch wenn noch ein Platz frei war")
	pruefe(not w.umschmelzen(sp, 1) and w._schmelz_frei(sp) == "Einmal je Schichtwechsel", "nur einmal je Schichtwechsel")
	w.stand.glocke.benutzt.emit(sp)
	pruefe(w.phase == Schichtwechsel.Phase.AKT and w.akt == 2 and not w.dicht and not b.regie.halt and w.karte == gewaehlt,
		"die Glocke öffnet: zweiter Akt mit der gewählten Karte")
	pruefe(is_equal_approx(b.konto.faktor, Akte.faktor(gewaehlt, "punkte")) and is_equal_approx(b.regie.pause_faktor, Akte.faktor(gewaehlt, "pause")),
		"Segen und Fluch wirken (Punkte %.2f, Pause %.2f)" % [b.konto.faktor, b.regie.pause_faktor])
	pruefe(rw != null and rw.bis_stufe == 7, "im zweiten Akt baut das Rüstwerk bis VII")
	pruefe(wandel != null and wandel.akt == 2 and _mk_teile(wandel, 2, true) and _mk_teile(wandel, 3, false), "die Armory steht als Mk II da")
	pruefe(b.nebenraeume._ausgang_frei(sp, BunkerPlan.HAENGEBANK) == "", "das Tor ist wieder offen")
	await _teste_kolonie_kippt(b, wandel)


## Die ganze Kolonie wandelt sich mit (Akt II: die Kneipe brennt, Rotlicht, Kristall keimt; Akt III: Glut, Kristall).
func _teste_kolonie_kippt(b: Bunker, wandel: Wandel) -> void:
	var sp := b.spieler
	var herde := b.find_children("*", "Brand", true, false)
	var braende := herde.filter(func(k: Brand): return not k.glut)
	var gluten := herde.filter(func(k: Brand): return k.glut)
	pruefe(braende.size() == 3 and gluten.size() == 3, "drei Brandherde in der Kneipe (%d, %d)" % [braende.size(), gluten.size()])
	if braende.is_empty() or gluten.is_empty():
		return
	pruefe(braende.all(func(k: Brand): return k.visible) and gluten.all(func(k: Brand): return not k.visible), "im zweiten Akt brennt die Kneipe")
	var herd := braende[0] as Brand
	sp.global_position = herd.global_position + Vector3(0.4, 0.1, 0)
	sp.gesundheit.rate = 0.0
	sp.gesundheit.wert = 100.0
	await warte(1.2)
	pruefe(sp.gesundheit.wert < 90.0 and herd.is_visible_in_tree(), "wer ins Feuer läuft, verbrennt sich (%.0f)" % sp.gesundheit.wert)
	sp.global_position = herd.global_position + Vector3(0, 0.1, 4.5)
	sp.gesundheit.wert = 1.0e9
	var kino := b.find_children("*", "Kinoleinwand", true, false)
	pruefe(not kino.is_empty() and (kino[0] as Kinoleinwand).titel[0] == "SPÄTVORSTELLUNG", "die Lichtspiele zeigen die Spätvorstellung")
	wandel.akt_setzen(3)
	pruefe(braende.all(func(k: Brand): return not k.visible) and gluten.all(func(k: Brand): return k.visible) and _mk_teile(wandel, 3, true),
		"im dritten Akt ist die Kneipe ausgebrannt, Kristall bricht durch")
	var violett := wandel._teile.filter(func(t: Dictionary): return t.art == "licht" and t.farben[2] == Koloniebau.VIOLETT)
	pruefe(violett.size() > 10, "Licht der Kolonie kippt ins Violett (%d Lampen)" % violett.size())
	# Schichtbefehl Grubenbrand: die Kneipe brennt schon im ersten Akt
	wandel.akt_setzen(1)
	pruefe(braende.all(func(k: Brand): return not k.visible), "im ersten Akt brennt nichts")
	wandel.vorziehen("brand")
	pruefe(braende.all(func(k: Brand): return k.visible) and gluten.all(func(k: Brand): return not k.visible), "Grubenbrand: die Kneipe brennt schon in Akt I")
	wandel.akt_setzen(2)
	pruefe(gluten.all(func(k: Brand): return k.visible) and braende.all(func(k: Brand): return not k.visible), "… und ist in Akt II schon ausgebrannt")
	var tafel: Befehlstafel = b.anker.get("befehlstafel")
	pruefe(tafel != null, "Tafel des Schichtbefehls im Bahnhof")
	if tafel:
		tafel.zeigen("stromsperre")
		pruefe(tafel.titel.text == "STROMSPERRE", "die Tafel zeigt den Befehl (%s)" % tafel.titel.text)
	Schichtwechsel.befehl_fest = ""


## Sind alle Teile des Wandels, die ab diesem Akt erscheinen, sichtbar (an) bzw. alle unsichtbar?
func _mk_teile(wandel: Wandel, ab: int, an: bool) -> bool:
	if wandel == null:
		return false
	var teile := wandel._teile.filter(func(t: Dictionary): return t.art == "sichtbar" and int(t.ab) == ab)
	return not teile.is_empty() and teile.all(func(t: Dictionary): return (t.knoten as Node3D).visible == an)


## Finale der Geschichte „Der Chor“ (Kapitel 4): Ader im Krater, Wahl an der Haspel, Ausfahrt, Ende „Die Grube
## schweigt“. Eigener Bunker, weil die Partie am Ende vorbei ist (… -- nur=finale_allein).
func teste_finale_allein() -> void:
	Steuerung.frei = false
	Steuerung.modus = Steuerung.WELLEN
	change_scene_to_file("res://maps/bunker/bunker.tscn")
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	var b := current_scene as Bunker
	pruefe(b != null and b.chor != null and b.chor.bereit, "Bunker fürs Finale lädt")
	if b == null or b.chor == null:
		return
	await warte_bis(b.navigation_bereit, 60.0)
	await warte(0.5)
	var c := b.chor
	var q := b.quest
	var sp := b.spieler
	sp.gesundheit.wert = 1.0e9
	sp.gesundheit.rate = 0.0
	# Freie Schicht: Der Hauptschalter gibt gleich Strom; wer danach abhebt, bekommt Kapitel 1 ohne Turbine
	for k in b.get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE):
		if k.text == "Strom einschalten":
			pruefe(c.schlaeft() and k.benutzen(sp) and b.licht.strom and c.logik.schritt == Chor.Schritt.SCHALTER, "freie Schicht: der Hauptschalter schaltet den Strom direkt")
	pruefe(c.annehmen() and c.logik.schritt == Chor.Schritt.OBERSTEIGER and c._boss_in > 0.0 and not b.strom_abfangen, "mit Strom abgehoben: gleich der Obersteiger")
	c.vorspulen_finale(Chor.Finale.HERZ)
	var plan: Grubenplan = _grubenplan(b)
	if plan != null:
		plan.rest = 0.0
		plan._process(0.0)
		pruefe(plan.kapitel.contains("FINALE") and plan.schritte[0][1] == Grubenplan.JETZT, "Zielleiste: Finale, hinab zum Herzen (%s)" % plan.titel)
	pruefe(c.scharfpunkt != null and not c.scharfpunkt.aktiv, "an der Haspel wartet die Wahl, noch verdeckt")
	# an den Krater: die Ader erwacht
	var haspel := c._haspel_ort()
	_spieler_hin(sp, haspel + Vector3(2.0, 0.1, 0.0), 1.0, false)
	pruefe(await warte_bis(func(): return c.logik.finale == Chor.Finale.ADER, 3.0), "am Krater erwacht die Mutterader")
	var ader := q.ader
	pruefe(ader != null and ader.wach and b.regie.endkampf, "die Ader kämpft, die Wellen ruhen")
	if ader == null:
		return
	ader._bis_saat = 1.0e9
	ader._bis_puls = 1.0e9
	ader._bis_brut = 1.0e9
	for runde in 6:
		if ader.tot:
			break
		for k: Adernknoten in ader.knoten.duplicate():
			k.treffer(1.0e5, k.spitze())
		ader.treffer(1.0e6, &"koerper", ader.herz_ort(), Vector3.UP)
		ader._bis_saat = 1.0e9
		ader._bis_puls = 1.0e9
		ader._bis_brut = 1.0e9
		await warte(0.2)
	pruefe(ader.tot, "der letzte Treffer zerschlägt das Herz")
	pruefe(await warte_bis(func(): return c.logik.finale == Chor.Finale.WAHL, 10.0) and c.scharfpunkt.aktiv and c.praemienpunkt.aktiv and c.dauerpunkt.aktiv,
		"nach ihrem Ende: Bombe oder Prämie")
	pruefe(c.zuendung != null, "die Bombe hängt an der Haspel")
	Engine.time_scale = 4.0
	await warte(7.0)
	Engine.time_scale = 1.0
	pruefe(not b.regie.vorbei, "die letzte Schicht ruft keinen eigenen Sieg aus, die Wahl entscheidet")
	pruefe(c.scharfpunkt.benutzen(sp) and c.logik.finale == Chor.Finale.AUSFAHRT and not c.praemienpunkt.aktiv, "scharf: die Zündung läuft")
	await warte(1.0)
	pruefe(c.logik.ausfahrt < Chor.AUSFAHRT_DAUER, "die Zeit läuft (%.1f s)" % c.logik.ausfahrt)
	# hinauf zur Zeche (hier ohne Korb)
	var ende := [{}]
	b.regie.partie_vorbei.connect(func(st): ende[0] = st)
	var bank: Rect2 = BunkerPlan.raum("haengebank").rechteck
	_spieler_hin(sp, Vector3(bank.get_center().x, BunkerPlan.raum("haengebank").y + 0.1, bank.get_center().y), 1.0, false)
	pruefe(await warte_bis(func(): return c.logik.ende == Chor.Ende.SCHWEIGT, 3.0), "alle oben: Die Grube schweigt")
	pruefe(await warte_bis(func(): return b.regie.vorbei, 10.0), "kurz darauf endet die Partie")
	pruefe(ende[0].get("sieg", false) and ende[0].get("sieg_text", "") == Chorwerk.ende_text(Chor.Ende.SCHWEIGT), "mit dem Ende der Geschichte (%s)" % [ende[0].get("sieg_text", "")])
	pruefe(b.hud._ende_titel.text == "Die Grube schweigt", "das Endbild zeigt den Titel des Endes (%s)" % b.hud._ende_titel.text)
	# die langen Klänge (Tod der Ader, Zündung) laufen noch: anhalten, sonst meldet Godot beim Beenden belegte Ressourcen
	Engine.time_scale = 4.0
	await warte(3.0)
	Engine.time_scale = 1.0
	for k in b.find_children("*", "AudioStreamPlayer3D", true, false):
		(k as AudioStreamPlayer3D).stop()
	await warte(0.2)


## Geheimräume, Schleuse, Schwarzmarkt, Relikte und Extraction (maps/bunker/nebenraeume.gd, reliquien.gd), mit
## eigenem Bunker, weil am Ende die Partie per Extraction endet (… -- nur=nebenraeume_allein).
func teste_nebenraeume_allein() -> void:
	Steuerung.frei = false
	Steuerung.modus = Steuerung.WELLEN
	change_scene_to_file("res://maps/bunker/bunker.tscn")
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	var b := current_scene as Bunker
	pruefe(b != null, "Bunker für die Geheimräume lädt")
	if b == null:
		return
	b.regie.set_physics_process(false)
	var n := b.nebenraeume
	var sp := b.spieler
	await warte_bis(func(): return not b._backt and b.navigation_bereit(), 120.0)
	await physics_frame
	await physics_frame
	pruefe(not b._backt, "Erstes Netz fertig")
	teste_wegweiser(b)
	await teste_bunkerlebt(b)
	var karte := b.get_world_3d().navigation_map
	await warte_bis(func(): return NavigationServer3D.map_get_closest_point_owner(karte, BunkerPlan.START) != RID(), 30.0)
	for ort in [Vector3(-11,0,-3),Vector3(-10,-2.6,-10),Vector3(0,-5.3,-10.8)]:
		var ziel: Vector3 = BunkerPlan.krater_mitte() + ort
		var pfad := NavigationServer3D.map_get_path(karte,BunkerPlan.steg_punkt(4),ziel,true)
		pruefe(not pfad.is_empty() and pfad[-1].distance_to(ziel)<1, "Terrasse erreichbar")
	var stegweg := NavigationServer3D.map_get_path(karte,Vector3(4.8,12,-34),b.anker.maschinensteg,true)
	pruefe(not stegweg.is_empty() and stegweg[-1].distance_to(b.anker.maschinensteg)<1, "Maschinensteg erreichbar")
	pruefe(n.tueren.size() == 6 and n.schluesselfunde == (1 if Schichtwerk.funde_an else 0), "Start: der alte Startschlüssel gibt zwei Kristalle (nur mit Funden)")
	var funde_vorher := n.schluesselfunde
	b.konto.gutschrift(100000)
	pruefe(n.startwahl[0].benutzen(sp) and not n.startwahl[1].benutzen(sp), "Genau eine Startkiste")
	pruefe(n.generator.benutzen(sp), "Notstrom starten")
	n._laden(null, &"")
	pruefe(n.restladung == 6, "Nur in der Lohnhalle")
	var standby := n.echo_zellen[0].material_override
	pruefe(n.echo_zellen.size() == 6 and standby != null,"sechs Röhren in Bereitschaft")
	sp.global_position = n._ziel("lohnhalle")
	for i in 6:
		n._laden(null, &"")
		pruefe(n.echo_zellen[i].material_override != standby,"Echo schaltet Zelle %d" % i)
	pruefe(n.schluesselfunde == funde_vorher + 1, "Notstrom gibt Kristalle statt eines Schlüssels")
	var lotse := Grubenplan.new(b)
	for t in n.tueren:
		var id := String(t.name).trim_prefix("Siegel_")
		var ziel := n._ziel(id)
		var gang: Rect2 = BunkerPlan.raum("zugang_" + id).rechteck
		var innen := t.position - t.basis.z * BunkerPlan.SKALA
		pruefe(Vector2(innen.x,innen.z).distance_to(gang.get_center()) < 0.01 and maxf(absf(t.basis.z.x),absf(t.basis.z.z)) > 0.999, id + " bündig")
		var a := t.global_position + t.global_basis.z * 1.6
		var weg := NavigationServer3D.map_get_path(karte, a, ziel, true)
		pruefe(weg.is_empty() or weg[-1].distance_to(ziel) > 1, id + " verschlossen")
		b.schicht.kristalle = Boerse.KAMMER_KRISTALLE - 1
		pruefe(not t.griff.benutzen(sp), id + " bleibt ohne sechs Kristalle zu")
		b.schicht.kristalle = Boerse.KAMMER_KRISTALLE
		pruefe(t.griff.benutzen(sp) and not t.griff.benutzen(sp) and b.schicht.kristalle == 0, id + " einmal öffnen für sechs Kristalle")
		lotse.ort = ziel
		lotse._ortsaufgabe()
		pruefe(lotse.ziel == n.beute[id].global_position,id+" führt zum kostenlosen Implantat")
		pruefe(n.reliquien.sigille[id].visible,id+" Siegel aktiv")
		var angebot: Kaufpunkt = n.reliquien.angebote[id]
		var konto_alt := b.konto.stand
		pruefe(not angebot.benutzen(sp) and b.konto.stand == konto_alt, id+" ohne Kern gesperrt")
		var boss := Zombie.new()
		boss.spezial = "schichtfuehrer"
		n.reliquien.bosskern(boss)
		pruefe(n.reliquien.kerne == 0, "Kein Kern vom Zwischenboss")
		boss.spezial = Bosse.ETAGEN[0]
		if b.regie.welle == 0:
			n.reliquien.bosskern(boss)
			pruefe(n.reliquien.kerne == 0, "Kein vorzeitiger Kern")
		b.regie.welle += 5
		b.regie.boss_besiegt.emit(boss)
		boss.free()
		pruefe(n.reliquien.kerne == 1, "Bosskern gutgeschrieben")
		pruefe(angebot.benutzen(sp) and not angebot.benutzen(sp), id + " einmal bergen")
		pruefe(not n.reliquien.sigille[id].visible,id+" Siegel erlischt")
		pruefe(b.konto.stand == konto_alt - 3500, id + " Preis")
		var wahl := b.resonanzkammer.wahlen[0]
		wahl.vorbereiten(sp)
		pruefe(wahl.kosten == 25000 and wahl.stufe == 2, id + " Exklusivpreis")
		pruefe(sp.waffe.relikt == n.reliquien.FUNDE[id][0] and sp.waffe.resonanz_stufe == 1, id + " Relikt aktiv")
		pruefe(n.reliquien.kerne == 0, id+" Kern verbraucht")
		# Freie Teststrecke oberhalb der Karte. Den echten Schussweg inklusive Trefferzonen nehmen.
		var probe := _gleis_zombie(b, Vector3(0,100,0), 100000.0)
		await physics_frame
		await physics_frame
		var vorher := b.get_child_count()
		var kamera_alt := sp.kamera.global_transform
		sp.kamera.global_transform = Transform3D(Basis.IDENTITY,probe.global_position+Vector3(0,1.1,1.25))
		sp.waffe._schuss_strahlen()
		sp.kamera.global_transform = kamera_alt
		var sichtbar := false
		var panzer := false
		for i in range(vorher,b.get_child_count()):
			var effekt: String = b.get_child(i).get_meta(&"siegel","")
			sichtbar = sichtbar or effekt == sp.waffe.relikt
			panzer = panzer or effekt == "Eispanzer"
		pruefe(probe.leben < 100000.0 and sichtbar,id+" eigener Treffereffekt beim Schuss")
		if id == "eis":
			pruefe(probe._festgenietet >= 0.79 and panzer,"Eis ab Treffer eins")
		vorher = b.get_child_count()
		var hit := {"punkt":ziel+Vector3.UP,"richtung":Vector3.FORWARD,"zone":&"kopf","menge":5.0}
		sp.waffe._siegel_treffer(b,probe,hit,true)
		pruefe(b.get_child_count() > vorher and b.get_child(vorher).get_meta(&"siegel","") == sp.waffe.relikt,id+" Effekt bei Kill")
		_testzombie_weg(b,probe)
		var modell := sp.waffe._netz_ganz
		pruefe(modell == Waffe.Reliquiar.netz(sp.waffe.relikt,1), id + " eigenes Modell")
		if b.regie.welle == 5:
			pruefe(wahl.hindernis(sp).contains("1 / 2"),"Stufe II gesperrt")
		else:
			pruefe(not wahl.hindernis(sp).contains("Etagenbosse"),"Stufe II freigegeben")
		if b.regie.welle == 10:
			var strom := b.resonanzkammer.strom_da
			b.resonanzkammer.strom_da = func(): return true
			var punkte := b.konto.stand
			pruefe(wahl.benutzen(sp) and b.konto.stand == punkte-25000, "Relikt II bezahlen")
			await warte(Resonanzkammer.DAUER[2] + 0.8)
			b.resonanzkammer.strom_da = strom
			pruefe(sp.waffe.resonanz_stufe == 2 and not sp.waffe.in_kammer, "Relikt II ausgegeben")
		else:
			sp.waffe.resonanz_setzen(sp.waffe.resonanz,2)
		pruefe(sp.waffe._netz_ganz != modell and sp.waffe._netz_ganz == Waffe.Reliquiar.netz(sp.waffe.relikt,2),id+" neue Geometrie II")
		pruefe(n.beute[id].benutzen(sp) and not n.beute[id].benutzen(sp), id + " einmal looten")
	pruefe(not n.schluessel_noetig() and n.generator.text.contains("1250"),"sind alle Kammern offen, zahlt der Notstrom Punkte")
	await teste_kammern_begehbar(b)
	n.osttor.oeffnen()
	await warte_bis(func(): return not b._backt and b.navigation_bereit(), 120.0)
	await physics_frame
	await physics_frame
	# Der Server übernimmt das neue Netz erst nach dem Backen.
	var insel := BunkerPlan.krater_mitte() + Vector3(3.2, BunkerPlan.INSEL_Y, 0)
	var ost: Vector3 = b.anker.oststeg + Vector3.RIGHT
	await warte_bis(func():
		var w := NavigationServer3D.map_get_path(karte, insel, ost, true)
		return not w.is_empty() and w[-1].distance_to(ost) <= 1, 30.0)
	var zielweg := NavigationServer3D.map_get_path(karte, insel, ost, true)
	pruefe(not zielweg.is_empty() and zielweg[-1].distance_to(ost) < 1, "Oststeg passierbar " + str(zielweg))
	pruefe(not b._backt, "Netz fertig")
	for t in n.tueren:
		var id := String(t.name).trim_prefix("Siegel_")
		var ziel := n._ziel(id) + t.global_basis.z * 1.1
		var a := t.global_position + t.global_basis.z * 2.2
		var weg := NavigationServer3D.map_get_path(karte, a, ziel, true)
		pruefe(weg.size() > 1 and weg[-1].distance_to(ziel) < 1 and weg[0].distance_to(a) < 1, id + " passierbar " + str(weg))
	var markt := n._ziel("markt")
	var weg := NavigationServer3D.map_get_path(karte, n.rueckweg, markt, true)
	pruefe(weg.is_empty() or weg[-1].distance_to(markt) > 1, "Markt isoliert")
	sp.global_position = n.rueckweg
	pruefe(n.einlass.benutzen(sp) and sp.platz == n.korb and not n.einlass.aktiv,"Lastenaufzug belegt")
	pruefe(await warte_bis(func(): return sp.platz == null,9.0) and sp.position.distance_to(markt+Boersenbau.ANKUNFT)<2,"Fahrt in den Markt")
	await teste_klub(b)
	await teste_boerse(b)
	await teste_spielsaal(b)
	await teste_poker(b)
	await teste_blackjack(b)
	teste_notnetz(b)
	var laden := n.reliquien
	var alt := laden.zuletzt
	laden._wechsel()
	pruefe(laden.zuletzt != alt, "Sortiment wechselt")
	if sp.arsenal.hat(Arsenal.daten(laden.zuletzt)):
		laden._wechsel()
	var vorher := b.konto.stand
	pruefe(laden.handel.benutzen(sp) and not laden.handel.benutzen(sp), "Eine Lieferung")
	pruefe(b.konto.stand == vorher - laden.handel.kosten and sp.arsenal.hat(Arsenal.daten(laden.zuletzt)), "Kauf und Preis")
	var tuer := n.tueren[0]
	if tuer.fahrt.is_running():
		await tuer.fahrt.finished
	sp.global_position = tuer.to_global(Vector3(0,0,-1.7))
	var h: Kaufpunkt = n.hebel.eis
	sp.global_position = tuer.to_global(Vector3(0,0,-0.81))
	pruefe(not h.benutzen(sp) and tuer.offen,"kein Schließen im Durchgang")
	sp.global_position = tuer.to_global(Vector3(0,0,-1.7))
	pruefe(h.benutzen(sp) and not tuer.offen, "von innen schließen")
	if tuer.fahrt.is_running():
		await tuer.fahrt.finished
	await physics_frame
	pruefe(not tuer._form.disabled and is_zero_approx(tuer._blatt.position.y), "geschlossenes Blatt blockiert")
	lotse.ort = sp.global_position
	lotse._ortsaufgabe()
	pruefe(lotse.ziel == h.global_position, "leere Kammer führt zum Innenhebel")
	lotse.free()
	pruefe(h.benutzen(sp) and tuer.offen, "gratis wieder öffnen")
	await tuer.fahrt.finished
	pruefe(h.benutzen(sp), "erneut schließen")
	await tuer.fahrt.finished
	sp.global_position = tuer.to_global(Vector3(0,0,1.5))
	pruefe(n.rueckruf.eis.benutzen(sp) and not n.rueckruf.eis.aktiv and tuer.offen, "Außenkontakt ohne erneuten Kauf")
	pruefe(not n.ausgang.benutzen(sp) and not n.labor.aktiv, "noch gesperrt")
	b.regie.statistik.zeit = Regie.ABHOLUNG - 0.1
	b.regie._physics_process(0.2)
	pruefe(b.regie.ausfahrt and n.labor.aktiv, "Abholung und Forschung")
	var chor := b.chor
	chor.annehmen()
	chor._finale_aufbauen()
	chor.logik.kapitel = 4
	chor.logik.finale = Chor.Finale.WAHL
	chor.dauerpunkt.aktiv = true
	pruefe(chor.weiterarbeiten() and not chor.weiterarbeiten() and n.dauerschicht and chor.uebernimmt_sieg() and not b.regie.endkampf, "Dauerschicht genau einmal wählen")
	b.regie.laeuft = true
	pruefe(n.verschluss.benutzen(sp) and not n.verschluss.benutzen(sp) and b.regie._bis_naechster >= 9, "Sperre nur einmal je Welle")
	sp.global_position = BunkerPlan.START
	n.schicht_tick(20)
	pruefe(n.phase == 1, "Außerhalb pausiert die Verteidigung")
	sp.global_position = n.verschluss.global_position
	n.schicht_tick(16)
	for i in 8:
		n._echo(null, &"")
	pruefe(n.relais.aktiv and n.relais.benutzen(sp) and not n.relais.aktiv and n.durchgang == 1, "Echos einmalig abliefern")
	for runde in [2,3]:
		b.regie.welle += 1
		pruefe(n.verschluss.benutzen(sp), "Echo-Auftrag wiederholbar")
		n.schicht_tick(31)
		for j in n.echos:
			n._echo(null, &"")
		pruefe(n.relais.benutzen(sp) and n.durchgang == runde, "Steigendes Echo-Ziel")
	var bonus := sp.schaden_faktor
	pruefe(n.labor.benutzen(sp) and sp.schaden_faktor > bonus, "Forschung")
	sp.global_position = BunkerPlan.START
	pruefe(n.ausgang.benutzen(sp) and not b.regie.vorbei, "erst bestätigen")
	b.regie.partie_vorbei.disconnect(b._splitter_abrechnen)
	pruefe(n.ausgang.benutzen(sp) and b.regie.statistik.get("extraction",false), "Ende")
	# laufende Klänge (Kauf, Schott, Kammer) anhalten, sonst meldet Godot beim Beenden eine belegte Ressource
	for k in b.find_children("*", "AudioStreamPlayer3D", true, false):
		(k as AudioStreamPlayer3D).stop()
	await warte(0.2)


func teste_quest(b: Bunker) -> void:
	var sp := b.spieler
	var q := b.quest
	pruefe(q != null and q.aktiv and q.logik.schritt == LetzteSchicht.Schritt.VERBORGEN, "die Geheimquest ist da und verborgen")
	if q == null:
		return
	b.regie.set_physics_process(false)
	for k: Zombie in b.regie.lebend.duplicate():
		k.zurueckziehen()
	sp.gesundheit.maximum = 1.0e9   # hier wird viel ausgeteilt; gemessen wird nur, ob etwas ankommt
	sp.gesundheit.wert = 1.0e9
	sp.gesundheit.rate = 0.0        # ohne Heilung, sonst verfälscht sie die Messung
	sp.anzug.schild = 0
	var karte := b.get_world_3d().navigation_map
	var gleis := BunkerPlan.gleis_punkte()
	# --- die Geräte stehen in ihren Stationen, frei zugänglich ---
	pruefe(q.baender.size() == LetzteSchicht.BAENDER.size() and q.raeder.size() == LetzteSchicht.SCHIEBER.size() and q.staebe.size() == LetzteSchicht.STAEBE
		and q.haspel != null and q.ader != null, "sechs Tonbänder, drei Schieber, vier Klangstäbe, Haspel und Mutterader")
	if q.baender.size() != LetzteSchicht.BAENDER.size() or q.haspel == null or q.ader == null:
		return
	pruefe(q._zettel != null and not q._zettel.visible, "der Schichtzettel zeigt noch nichts von der Quest")
	var geraete: Array[Node3D] = [q.haspel]
	for i in q.baender.size():
		var band := q.baender[i]
		geraete.append(band)
		var raum := BunkerPlan.raum(String(LetzteSchicht.BAENDER[i].raum))
		pruefe((raum.rechteck as Rect2).grow(0.1).has_point(Vector2(band.global_position.x, band.global_position.z)) and BunkerPlan.etage_von(band.global_position.y) == 0,
			"Band %d hängt in: %s" % [i + 1, raum.name])
	for eintrag: Array in Questbau.RAEDER:
		var rad: Stellrad = q.raeder.get(eintrag[0])
		pruefe(rad != null and (BunkerPlan.raum(String(eintrag[1])).rechteck as Rect2).grow(0.1).has_point(Vector2(rad.global_position.x, rad.global_position.z)),
			"Schieber %s steht in: %s" % [eintrag[0], eintrag[1]])
		geraete.append(rad)
	for stab in q.staebe:
		geraete.append(stab)
	for g in geraete:
		var vor := g.global_position + g.global_basis.z * 1.3
		var nah := NavigationServer3D.map_get_closest_point(karte, vor)
		var einstieg := INF
		for e in b.einstiege:
			einstieg = minf(einstieg, (e.ausgang as Vector3).distance_to(g.global_position))
		var schiene := INF
		for p in gleis:
			schiene = minf(schiene, Vector2(p.x - g.global_position.x, p.z - g.global_position.z).length())
		pruefe(Vector2(nah.x - vor.x, nah.z - vor.z).length() < 0.6 and einstieg > 2.5 and schiene > 1.6,
			"%s bei %s: davor ist Platz, kein Einstieg (%.1f m) und kein Gleis (%.1f m) daneben" % [g.get_script().get_global_name(), g.global_position.snapped(Vector3.ONE * 0.1), einstieg, schiene])
	pruefe(BunkerPlan.bereich_von(q.haspel.global_position + Vector3(0, 0.5, 0)) == BunkerPlan.KRATER
		and Vector2(q.haspel.global_position.x - BunkerPlan.krater_mitte().x, q.haspel.global_position.z - BunkerPlan.krater_mitte().z).length() < BunkerPlan.INSEL_RADIUS - 0.8,
		"die Haspel steht auf der Förderinsel")
	pruefe(q._pfropfen.global_position.distance_to(q._unten) < 0.6 and q._unten.distance_to(b.anker.mutterader) < 6.0, "der Pfropfen steckt in der Mutterader")
	pruefe(q.haspel.punkt.hindernis(sp) == "Verriegelt" and not q.ader.wach and Mutterader.aktive == null, "die Haspel ist verriegelt, die Ader schläft")
	# --- Tonbänder ---
	var band0 := q.baender[0]
	_spieler_hin(sp, band0.global_position + band0.global_basis.z * 1.5 + Vector3(0, 0.05, 0), 1.0, false)
	await warte(0.6)
	var stand: int = b.konto.stand
	pruefe(band0.punkt.kosten == 0 and band0.punkt.hindernis(sp) == "", "das Tonband kostet nichts")
	pruefe(band0.punkt.benutzen(sp) and band0.laeuft, "E wirft das Band an")
	pruefe(q.logik.schritt == LetzteSchicht.Schritt.SUCHEN and b.konto.stand == stand + LetzteSchicht.BAND_PUNKTE, "das erste Band deckt die Quest auf und bringt Punkte")
	pruefe(band0.punkt.hindernis(sp) == "Das Band läuft", "solange es läuft, startet es nicht neu")
	pruefe(await warte_bis(func(): return q.untertitel.text() != "", 3.0), "nach dem Anlauf steht die erste Zeile als Untertitel da")
	pruefe(q.untertitel.text().contains(q.logik.band_zeilen(0)[0]), "… mit dem Text des Bands (%s)" % q.untertitel.text().left(40))
	pruefe(q._zettel.visible and q._zettel.zeilen().size() == 4 and String(q._zettel.zeilen()[1][0]).contains("1/6"), "der Schichtzettel führt jetzt die Quest (%s)" % [q._zettel.zeilen()])
	q.band_anwerfen(1)
	pruefe(not band0.laeuft and q.baender[1].laeuft and q.logik.gehoert.size() == 2, "ein zweites Band hält das erste an")
	q.baender[1].anhalten()
	stand = b.konto.stand
	pruefe(band0.punkt.benutzen(sp) and band0.laeuft and b.konto.stand == stand, "noch einmal hören geht, bringt aber keine Punkte mehr")
	Engine.time_scale = 8.0
	pruefe(await warte_bis(func(): return not band0.laeuft, 120.0), "das Band läuft bis zum Ende und hält dann an")
	Engine.time_scale = 1.0
	# --- Schieber ---
	stand = b.konto.stand
	for kennung: String in LetzteSchicht.SCHIEBER:
		var rad: Stellrad = q.raeder[kennung]
		_spieler_hin(sp, rad.global_position + rad.global_basis.z * 1.4 + Vector3(0, 0.05, 0), 1.0, false)
		await warte(0.3)
		var vorher := rad.wert
		pruefe(vorher == int(q.logik.schieber_ist[kennung]) and vorher != int(q.logik.schieber_soll[kennung]) and rad.punkt.kosten == 0, "Schieber %s steht am Anfang falsch (auf %d)" % [kennung, vorher])
		pruefe(rad.punkt.benutzen(sp) and rad.wert == vorher % LetzteSchicht.STUFEN + 1 and rad.punkt.text.contains(str(rad.wert)), "E dreht ihn eine Stellung weiter (%s)" % rad.punkt.text)
		for i in LetzteSchicht.STUFEN:
			if rad.wert == int(q.logik.schieber_soll[kennung]):
				break
			rad.punkt.benutzen(sp)
		pruefe(rad.wert == int(q.logik.schieber_soll[kennung]), "… bis zur Stellung vom Tonband (%d)" % rad.wert)
		if kennung != LetzteSchicht.SCHIEBER[-1]:
			pruefe(not q.logik.schieber_fertig and not rad.eingerastet and q.haspel_hindernis() == "Verriegelt", "solange einer fehlt, rastet nichts ein")
	pruefe(q.logik.schieber_fertig and b.konto.stand == stand + LetzteSchicht.SCHRITT_PUNKTE, "alle drei stehen: Druck auf der Leitung, Punkte")
	for rad: Stellrad in q.raeder.values():
		pruefe(rad.eingerastet and not rad.punkt.aktiv, "Schieber %s ist eingerastet" % rad.kennung)
	pruefe(q.haspel.punkt.hindernis(sp) == "Die Ader hält das Seil fest" and q.logik.schritt == LetzteSchicht.Schritt.SUCHEN, "ohne die Tonfolge hält die Ader das Seil")
	# --- Tonfolge an den Klangstäben ---
	var folge: Array[int] = q.logik.folge_soll.duplicate()
	var stab_a := q.staebe[folge[0] - 1]
	_spieler_hin(sp, stab_a.global_position + stab_a.global_basis.z * 2.0 + Vector3(0, 0.05, 0), 1.0, false)
	await warte(0.5)
	var treffbar := 0
	for stab in q.staebe:
		for fl in stab.find_children("*", "Area3D", true, false):
			if (fl as Area3D).collision_layer == Schiessding.EBENE and (fl as Area3D).has_meta(&"ziel"):
				treffbar += 1
	pruefe(treffbar == LetzteSchicht.STAEBE, "jeden Stab kann man auch anschießen (%d)" % treffbar)
	var hoerer := _sucher(b, sp, stab_a.global_position + stab_a.global_basis.z * 6.0 + Vector3(0, 0.05, 0))
	hoerer.set_physics_process(false)
	hoerer.suchen_bei(hoerer.global_position)
	pruefe(hoerer.zustand == Zombie.Zustand.SUCHEN and hoerer.such_grund == Zombie.Grund.WITTERUNG, "ein Zombie im Labor sucht noch ahnungslos")
	stand = b.konto.stand
	pruefe(q.staebe[folge[1] - 1].punkt.benutzen(sp) and q.logik.folge_ist.is_empty() and not q.logik.folge_fertig, "falscher Stab zuerst: Misston, die Folge beginnt von vorn")
	pruefe(hoerer.zustand == Zombie.Zustand.JAGEN or hoerer.such_grund == Zombie.Grund.GERAEUSCH, "den Misston hört die Grube: Wer nah steht, weiß jetzt, wo man ist")
	hoerer.queue_free()
	await warte(0.5)
	stab_a.beschossen(stab_a.global_position, Vector3.FORWARD, 30.0)
	pruefe(q.logik.folge_ist == [folge[0]], "ein Schuss schlägt den ersten Stab an")
	for i in range(1, folge.size()):
		pruefe(q.staebe[folge[i] - 1].punkt.benutzen(sp), "Stab %d angeschlagen" % folge[i])
	pruefe(q.logik.folge_fertig and b.konto.stand == stand + LetzteSchicht.SCHRITT_PUNKTE, "die Folge vom Tonband stimmt: Die Ader schweigt, Punkte")
	pruefe(q.staebe.all(func(st: Klangstab) -> bool: return not st.punkt.aktiv), "danach bleiben die Stäbe stumm")
	pruefe(q.logik.schritt == LetzteSchicht.Schritt.HASPEL and String(q._zettel.zeilen()[-1][0]).contains("Haspel"), "die Haspel ist frei (%s)" % [q._zettel.zeilen()])
	# --- Haspel: läuft nur unter Aufsicht, die Grube schickt ihre Toten ---
	var haspel := q.haspel
	var bei := haspel.global_position + haspel.global_basis.z * 2.0 + Vector3(0, 0.05, 0)
	_spieler_hin(sp, bei, 1.0, false)
	await warte(0.6)
	pruefe(haspel.punkt.hindernis(sp) == "" and haspel.punkt.benutzen(sp), "E wirft die Haspel an")
	pruefe(q.logik.schritt == LetzteSchicht.Schritt.VERTEIDIGEN and not haspel.punkt.aktiv and q.is_processing(), "jetzt heißt es: bei ihr bleiben")
	q._bis_brut = 1.0e9   # die Brut hier von Hand, damit der Test nicht würfelt
	await warte(1.0)
	pruefe(q.haspel_stand > 0.5 and haspel.soll > 0.5, "mit jemandem daneben läuft das Seil (%.1f s)" % q.haspel_stand)
	pruefe(q._pfropfen.global_position.y > q._unten.y - 0.01 and String(q._zettel.zeilen()[-1][0]).contains("%"), "der Schichtzettel zählt mit (%s)" % q._zettel.zeilen()[-1][0])
	var einer := q.brut_schicken()
	pruefe(einer != null and einer.verwest and einer.global_position.distance_to(haspel.global_position) < 40.0 and q.brut.has(einer), "ein Toter steht auf dem Steg auf")
	if einer != null:
		var kennung := einer.get_instance_id()
		pruefe(await warte_bis(func(): return instance_from_id(kennung) != null and not (instance_from_id(kennung) as Zombie).lauert, 2.0), "… und stürmt los")
		einer.treffer(1.0e6, &"kopf", einer.global_position + Vector3(0, 1.6, 0), Vector3.FORWARD)
	q.haspel_stand = 20.0
	_spieler_hin(sp, BunkerPlan.START, 1.0, false)
	await warte(1.2)
	pruefe(q.haspel_stand < 20.0 and q.haspel_stand > 18.5 and haspel.soll < 0.5, "geht man weg, steht sie und das Seil läuft langsam zurück (%.1f s)" % q.haspel_stand)
	_spieler_hin(sp, bei, 1.0, false)
	q.haspel_stand = LetzteSchicht.HASPEL_DAUER * LetzteSchicht.FUEHRER_BEI - 0.5
	pruefe(await warte_bis(func(): return q.fuehrer_gerufen and is_instance_valid(b.regie.boss), 4.0), "bei der Hälfte kommt der Schichtführer dazu")
	var fuehrer := b.regie.boss
	if is_instance_valid(fuehrer):
		fuehrer.set_physics_process(false)
		for i in 4:
			await physics_frame
		var sf := Bosse.verhalten(fuehrer) as Schichtfuehrer
		pruefe(fuehrer.spezial == "schichtfuehrer" and fuehrer.boss and sf != null and b.hud.bossbalken.boss == fuehrer, "er hat seinen Balken im HUD")
		pruefe(fuehrer._figur.ausruestung.size() == Montur.SORTEN.schichtfuehrer.size(), "er trägt Helm und Lampe")
		var laeufer := _sucher(b, sp, fuehrer.global_position + Vector3(1.5, 0, 0))
		laeufer.set_physics_process(false)
		var fern := _sucher(b, sp, bei + Vector3(0.5, 0, 0.5))
		fern.set_physics_process(false)
		if sf != null:
			pruefe(fern.global_position.distance_to(fuehrer.global_position) > Schichtfuehrer.TREIBEN_WEITE, "der zweite Zombie steht weit vom Schichtführer (%.1f m)" % fern.global_position.distance_to(fuehrer.global_position))
			pruefe(sf.antreiben() >= 1 and is_equal_approx(laeufer.bremse, Schichtfuehrer.TREIBEN_TEMPO) and is_equal_approx(fern.bremse, 1.0), "er treibt an: Wer bei ihm steht, rennt schneller")
			fuehrer.treffer(1.0e6, &"kopf", fuehrer.global_position + Vector3(0, 1.8, 0), Vector3.FORWARD)
			pruefe(is_equal_approx(laeufer.bremse, Schichtfuehrer.STOCKEN), "fällt er, stockt seine Schicht")
			Engine.time_scale = 4.0
			await warte(Schichtfuehrer.STOCKEN_DAUER + 0.6)
			Engine.time_scale = 1.0
			pruefe(is_equal_approx(laeufer.bremse, 1.0), "… und läuft nach ein paar Sekunden wie zuvor")
		laeufer.queue_free()
		fern.queue_free()
	stand = b.konto.stand
	q.haspel_stand = LetzteSchicht.HASPEL_DAUER - 0.8
	pruefe(await warte_bis(func(): return q.logik.schritt == LetzteSchicht.Schritt.OBERSTEIGER, 4.0), "nach einer Minute ist das Seil oben")
	pruefe(q._pfropfen.global_position.distance_to(q._oben) < 0.6 and haspel.soll < 0.5 and b.konto.stand == stand + LetzteSchicht.SCHRITT_PUNKTE, "der Pfropfen hängt unter dem Ausleger, die Haspel steht")
	# --- der Obersteiger ---
	pruefe(await warte_bis(func(): return is_instance_valid(q.obersteiger), 6.0), "kurz darauf steigt der Obersteiger aus")
	var ober := q.obersteiger
	if not is_instance_valid(ober):
		return
	ober.set_physics_process(false)
	for i in 4:
		await physics_frame
	var ov := Bosse.verhalten(ober) as Obersteiger
	pruefe(ober.spezial == "obersteiger" and ober.boss and ov != null and b.hud.bossbalken.boss == ober, "er ist ein Boss mit Balken")
	pruefe(ober.global_position.distance_to(haspel.global_position) < 9.0 and absf(ober.global_position.y - haspel.global_position.y) < 1.0, "er steht auf der Förderinsel (%s)" % ober.global_position)
	pruefe(ober._figur.ausruestung.size() == Montur.SORTEN.obersteiger.size(), "Emaillehelm, Schulterkristall und Häckel")
	if ov == null:
		return
	var wert: float = sp.gesundheit.wert
	var saat := ov.kristallsaat(sp)
	pruefe(saat.size() == Obersteiger.SAAT_SPORNE and ov.saaten == 1, "Kristallsaat: drei Sporne kündigen sich an")
	pruefe(saat[0].global_position.distance_to(sp.global_position) < 0.8 and not saat[0].auf, "der erste unter den Füßen dessen, der stehen bleibt")
	await warte(LetzteSchicht.SAAT_WARNUNG + 0.5)
	pruefe(sp.gesundheit.wert < wert, "wer stehen bleibt, den trifft der Sporn (%.0f)" % (wert - sp.gesundheit.wert))
	var gerufen := ov.schichtruf()
	pruefe(gerufen >= 1 and ov.gerufene.size() == gerufen and ov.rufe == 1, "Schichtruf: Tote stehen um ihn auf (%d)" % gerufen)
	var gerufene: Array[Zombie] = ov.gerufene.duplicate()
	var kristall: Schwachstelle = null
	for st in ober.find_children("*", "Schwachstelle", true, false):
		if (st as Schwachstelle).art == "schulterkristall":
			kristall = st
	pruefe(kristall != null and not ov.kristall_ab, "der Kristall in seinem Rücken ist eine Schwachstelle")
	if kristall != null:
		var vorher_leben := ober.leben
		kristall.beschossen(kristall.global_position, Vector3.FORWARD, kristall.leben + 10.0)
		pruefe(ov.kristall_ab and kristall.kaputt and ov.ist_betaeubt(), "zerschossen bricht er ab, der Obersteiger taumelt")
		pruefe(ober.leben < vorher_leben and not ober.ist_tot(), "Treffer auf den Kristall tun ihm besonders weh (%.0f)" % (vorher_leben - ober.leben))
	ober.set_physics_process(true)
	ober.treffer(ober.leben - ober.max_leben * 0.62, &"koerper", ober.global_position + Vector3(0, 1.2, 0), Vector3.FORWARD)
	pruefe(await warte_bis(func(): return ov.einfahrten == 1, 3.0), "bei zwei Dritteln fährt er in den Fels")
	pruefe(ov.zug_jetzt == Obersteiger.Zug.IM_FELS and ober.collision_layer == 0, "im Fels ist er nicht zu treffen")
	pruefe(await warte_bis(func(): return ov.zug_jetzt != Obersteiger.Zug.IM_FELS, Obersteiger.EINFAHREN_DAUER + 3.0), "… und bricht woanders wieder heraus")
	pruefe(ober.collision_layer != 0 and ober._figur.visible, "dann steht er wieder da")
	ober.treffer(1.0e6, &"kopf", ober.global_position + Vector3(0, 2.0, 0), Vector3.FORWARD)
	pruefe(q.logik.schritt == LetzteSchicht.Schritt.MUTTERADER and gerufene.all(func(z: Zombie) -> bool: return not is_instance_valid(z) or z.ist_tot()), "er fällt, seine Schicht fällt mit ihm")
	for z: Zombie in b.regie.lebend.duplicate():
		if is_instance_valid(z) and not z.ist_tot():
			z.treffer(1.0e6, &"koerper", z.global_position + Vector3(0, 1.0, 0), Vector3.UP)
	# --- die Mutterader ---
	var ader := q.ader
	var hin := ((BunkerPlan.krater_mitte() - ader.global_position) * Vector3(1, 0, 1)).normalized()
	var grund := -BunkerPlan.KRATER_TIEFE
	var platz := ader.global_position + hin.rotated(Vector3.UP, deg_to_rad(-75.0)) * 10.0
	platz.y = grund + 0.05
	_spieler_hin(sp, platz, 1.0, false)
	pruefe(await warte_bis(func(): return ader.wach, 7.0), "wenige Sekunden später erwacht die Mutterader")
	pruefe(b.regie.endkampf and b.hud.bossbalken.boss == ader and Mutterader.aktive == ader, "das Finale gehört ihr: keine Wellen, ihr Balken im HUD")
	pruefe(ader.knoten.size() == LetzteSchicht.KNOTEN and not ader.offen and ader.phase == 0, "drei Knoten brechen aus dem Grund, das Herz ist zu")
	ader._bis_saat = 1.0e9   # Angriffe hier von Hand, damit der Test nicht würfelt
	ader._bis_puls = 1.0e9
	ader._bis_brut = 1.0e9
	await warte(2.6)
	var leben := ader.leben
	pruefe(not ader.treffer(500.0, &"koerper", ader.herz_ort(), Vector3.UP) and is_equal_approx(ader.leben, leben), "die Schale hält jeden Schuss ab")
	wert = sp.gesundheit.wert
	var sporne := ader.saat(sp)
	pruefe(sporne.size() == int(LetzteSchicht.SAAT_ANZAHL[0]), "Kristallsaat der Ader: in Phase 1 ein Sporn")
	await warte(LetzteSchicht.SAAT_WARNUNG + 0.5)
	pruefe(absf(wert - sp.gesundheit.wert - LetzteSchicht.SAAT_SCHADEN) < 0.5, "wer stehen bleibt, verliert %d Leben (%.0f)" % [int(LetzteSchicht.SAAT_SCHADEN), wert - sp.gesundheit.wert])
	wert = sp.gesundheit.wert
	ader.saat(sp)
	_spieler_hin(sp, platz + hin * 4.0, 1.0, false)
	await warte(LetzteSchicht.SAAT_WARNUNG + 0.5)
	pruefe(absf(sp.gesundheit.wert - wert) < 0.5, "wer ausweicht, den trifft sie nicht")
	_spieler_hin(sp, platz, 1.0, false)
	await warte(0.3)
	wert = sp.gesundheit.wert
	ader.puls()
	pruefe(ader.pulse == 1 and ader._wellen.size() == 1, "Pulswelle: ein Ring läuft über den Grund")
	await warte(Vector2(platz.x - ader.global_position.x, platz.z - ader.global_position.z).length() / LetzteSchicht.PULS_TEMPO + 0.6)
	pruefe(absf(wert - sp.gesundheit.wert - LetzteSchicht.PULS_SCHADEN) < 0.5, "wer am Boden steht, den trifft sie einmal (%.0f)" % (wert - sp.gesundheit.wert))
	wert = sp.gesundheit.wert
	_spieler_hin(sp, platz + Vector3(0, 6.0, 0), 1.0, false)   # so hoch wie auf dem Steg: dort erreicht ihn die Welle nicht
	sp.set_physics_process(false)
	ader.puls()
	await warte(Vector2(platz.x - ader.global_position.x, platz.z - ader.global_position.z).length() / LetzteSchicht.PULS_TEMPO + 0.6)
	sp.set_physics_process(true)
	_spieler_hin(sp, platz, 1.0, false)
	pruefe(absf(sp.gesundheit.wert - wert) < 0.5, "wer über ihr ist, den trifft sie nicht")
	var brut := ader.brueten()
	pruefe(brut >= 1 and ader.brut.size() == brut and brut <= int(LetzteSchicht.ADER_BRUT[0]), "die Ader hebt Tote aus dem Grund (%d)" % brut)
	for z: Zombie in ader.brut:
		z.schaden = 0.0
	# Knoten: Schüsse und Granaten zählen, alle zerschlagen legt das Herz frei
	var k0: Adernknoten = ader.knoten[0]
	var k_leben := k0.leben
	k0.beschossen(k0.spitze(), Vector3.FORWARD, 60.0)
	pruefe(is_equal_approx(k0.leben, k_leben - 60.0), "ein Schuss zählt am Knoten")
	Mutterader.druck(k0.global_position + Vector3(0, 1.0, 0), 4.0, func(_abstand: float) -> float: return 50.0)
	pruefe(is_equal_approx(k0.leben, k_leben - 110.0), "die Druckwelle einer Granate auch")
	stand = b.konto.stand
	for k: Adernknoten in ader.knoten.duplicate():
		k.treffer(1.0e5, k.spitze())
	pruefe(ader.knoten.is_empty() and ader.offen and b.konto.stand == stand + 50 * LetzteSchicht.KNOTEN, "alle Knoten zerschlagen: Das Herz liegt frei")
	pruefe(not ader.treffer(300.0, &"koerper", ader.herz_ort(), Vector3.UP) and is_equal_approx(ader.leben, leben - 300.0), "jetzt zählt jeder Treffer")
	ader._offen_rest = 0.05
	await warte(0.4)
	pruefe(not ader.offen and ader.knoten.size() == LetzteSchicht.KNOTEN and ader.phase == 0, "wer trödelt, dem schließt es sich wieder, die Knoten wachsen nach")
	for phase in [1, 2]:
		for k: Adernknoten in ader.knoten.duplicate():
			k.treffer(1.0e5, k.spitze())
		pruefe(ader.offen, "Phase %d: Herz wieder frei" % phase)
		ader.treffer(1.0e6, &"koerper", ader.herz_ort(), Vector3.UP)
		pruefe(not ader.tot and is_equal_approx(ader.leben, ader.max_leben * float(LetzteSchicht.ADER_PHASEN[phase - 1])) and ader.phase == phase and not ader.offen,
			"an der Schwelle schließt sich das Herz, Phase %d beginnt (%.0f Leben)" % [phase + 1, ader.leben])
		pruefe(ader.farbe() == Mutterader.FARBEN[phase] and ader.knoten.size() == LetzteSchicht.KNOTEN and is_equal_approx(ader.knoten[0].max_leben, float(LetzteSchicht.KNOTEN_LEBEN[phase])),
			"neue Farbe, härtere Knoten")
		ader._bis_saat = 1.0e9
		ader._bis_puls = 1.0e9
		ader._bis_brut = 1.0e9
		await warte(0.2)
	pruefe(ader._wasser_geschickt, "in der letzten Phase steigt das Wasser")
	pruefe(ader.saat(sp).size() == int(LetzteSchicht.SAAT_ANZAHL[2]), "jetzt fünf Sporne auf einmal")
	_spieler_hin(sp, platz + hin * 6.0 + Vector3(0, 8.0, 0), 1.0, false)
	sp.set_physics_process(false)
	await warte(0.1)
	# --- Sieg ---
	var ende := [{}]
	b.regie.partie_vorbei.connect(func(s): ende[0] = s)
	for k: Adernknoten in ader.knoten.duplicate():
		k.treffer(1.0e5, k.spitze())
	pruefe(ader.treffer(1.0e6, &"koerper", ader.herz_ort(), Vector3.UP) and ader.tot and Mutterader.aktive == null, "der letzte Treffer zerschlägt das Herz")
	pruefe(ader.brut.all(func(z: Zombie) -> bool: return not is_instance_valid(z) or z.ist_tot()), "ihre Brut fällt mit ihr")
	Engine.time_scale = 4.0
	pruefe(await warte_bis(func(): return q.logik.schritt == LetzteSchicht.Schritt.SIEG, 12.0), "nach ihrem Ende: Die Grube schweigt")
	pruefe(not b.regie.endkampf, "die Regie der Wellen ist wieder frei")
	pruefe(await warte_bis(func(): return b.regie.vorbei, 10.0), "ein paar Sekunden später endet die Partie")
	Engine.time_scale = 1.0
	sp.set_physics_process(true)
	pruefe(not sp.tot and ende[0].get("sieg", false) and ende[0].get("sieg_text", "") == Questwerk.SIEG_TEXT, "… mit dem Sieg, nicht mit dem Tod (%s)" % [ende[0]])
	pruefe(int(ende[0].get("splitter", 0)) >= LetzteSchicht.SIEG_SPLITTER, "der Sieg bringt Kernsplitter (%d)" % int(ende[0].get("splitter", 0)))
	pruefe(b.hud._ende.visible and b.hud._ende_titel.text == "Die Grube schweigt" and b.hud._ende_text.text.contains(Questwerk.SIEG_TEXT), "das Endbild zeigt den Sieg")
	var stoff: StandardMaterial3D = b.anker.get("mutterader_stoff")
	pruefe(stoff != null and stoff.emission_energy_multiplier < 1.0, "die Mutterader ist erloschen (%.2f)" % (stoff.emission_energy_multiplier if stoff else -1.0))


## Nur Lichtregie, Kopflampe und Strom, mit eigenem Bunker (… -- nur=lichtregie_allein).
func teste_lichtregie_allein() -> void:
	Steuerung.frei = false
	change_scene_to_file("res://maps/bunker/bunker.tscn")
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	var b := current_scene as Bunker
	b.regie.set_physics_process(false)
	b.licht.strom_an()
	await warte(6.0)
	await teste_lichtregie(b)
	await teste_kopflampe_und_schild(b)


## Nur der Grusel, mit eigenem Bunker (… -- nur=grusel_allein).
func teste_grusel_allein() -> void:
	Steuerung.frei = false
	change_scene_to_file("res://maps/bunker/bunker.tscn")
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	var b := current_scene as Bunker
	await warte_bis(b.navigation_bereit, 60.0)
	b.spieler.kopflampe_anlegen()
	await teste_grusel(b)


func _grusel_platz(g: Grubengrusel, raum: Dictionary, liegend: bool) -> Dictionary:
	for versuch in 400:
		var platz := g._platz_in(raum, liegend)
		# ebenerdig (kein Podest, keine Rampe), und von zwei und von sieben Metern aus frei zu sehen
		if not platz.is_empty() and _grusel_ebenerdig(g, platz.ort, float(raum.get("y", 0.0))) \
				and _grusel_daneben(g, platz.ort, 2.0, true) != Vector3.INF and _grusel_daneben(g, platz.ort, 7.0, true) != Vector3.INF:
			return platz
	return {}


## Liegt unter dem Punkt der Boden des Raums (und kein Podest, keine Rampe, kein Fahrzeug)?
func _grusel_ebenerdig(g: Grubengrusel, q: Vector3, y: float) -> bool:
	var raum := g.bunker.get_world_3d().direct_space_state
	var unten := raum.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(q.x, y + 1.2, q.z), Vector3(q.x, y - 1.0, q.z), 1))
	return not unten.is_empty() and absf(float(unten.position.y) - y) < 0.06


## Freier Punkt in diesem Abstand neben q, von dem aus man q sieht (für den Spieler). streng: INF, wenn keiner passt.
func _grusel_daneben(g: Grubengrusel, q: Vector3, abstand: float, streng := false) -> Vector3:
	var raum := g.bunker.get_world_3d().direct_space_state
	var karte := g.bunker.get_world_3d().navigation_map
	for i in 16:
		var w := i * TAU / 16.0
		var p := q + Vector3(cos(w), 0.0, sin(w)) * abstand
		var nah := NavigationServer3D.map_get_closest_point(karte, p)
		if Vector2(nah.x - p.x, nah.z - p.z).length() > 0.3 or absf(nah.y - q.y) > 0.4 or not g._frei(p, false, 0.0):
			continue
		if raum.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.6, 0), q + Vector3(0, 1.1, 0), 1)).is_empty():
			return p + Vector3(0, 0.05, 0)
	return Vector3.INF if streng else q + Vector3(abstand, 0.05, 0)


## Grubenbahn und Seilbahn (fahrzeuge/): aufsteigen, fahren, rammen, Weiche, Ausbau am Kran, Schott, Deck, Bordgeschütz,
## Fahrt mit der Gondel über den Krater.
func teste_fahrzeuge(b: Bunker) -> void:
	var sp := b.spieler
	var zurueck := sp.global_position
	b.regie.set_physics_process(false)
	for k: Zombie in b.regie.lebend.duplicate():
		k.zurueckziehen()
	var kills_vorher: int = b.regie.statistik.kills   # die Bahn überfährt hier Zombies; die Statistik am Ende zählt nur den Kill aus teste_welle
	var bahn := b.bahn
	var netz: Bahnnetz = b.anker.bahnnetz
	var ring := Bahnnetz.RING
	pruefe(bahn != null and b.seilbahn != null, "Grubenbahn und Seilbahn stehen")
	if bahn == null or b.seilbahn == null:
		return
	var start: Vector3 = b.anker.draisine
	pruefe(bahn.gleis == ring and bahn.global_position.distance_to(start) < 0.3 and bahn.ausbau.is_empty(), "die Handdraisine steht am Bahnsteig der Schachthalle")
	pruefe(bahn.sperren.size() >= 6, "die Bahn kennt die Schotte auf ihrem Ring (%d)" % bahn.sperren.size())
	var s0 := bahn.s
	# Aufsteigen
	_spieler_hin(sp, bahn.global_position + bahn.global_basis.x * 1.6 + Vector3(0, 0.05, 0), 1.0, false)
	await warte(0.3)
	pruefe(bahn.einstieg.aktiv and bahn.einstieg.hindernis(sp) == "" and bahn.einstieg.kosten == 0, "Aufsteigen ist frei")
	pruefe(bahn.einstieg.benutzen(sp) and sp.platz == bahn.fahrer, "E: Der Spieler steht am Fahrerplatz")
	await warte(0.5)
	pruefe(sp.global_position.distance_to(bahn.fahrer.global_position) < 0.05 and sp.am_boden(), "… und steht fest auf dem Deck")
	pruefe(not bahn.einstieg.aktiv and bahn.anzeige._kasten.visible, "die Fahranzeige ist da, der Hinweis zum Aufsteigen ist weg")
	pruefe(not bahn.aufsteigen(sp), "zweimal aufsteigen geht nicht")
	# Fahren: Hebel ganz zurück (nach Westen durch die Schachthalle), wieder auf Halt
	for i in Bahnwerte.RASTEN + 1:
		bahn.hebel_stellen(-1)
	pruefe(bahn.hebel == -Bahnwerte.RASTEN, "der Fahrhebel hat vier Fahrstufen je Richtung")
	await warte(0.1)
	pruefe(bahn.anzeige._stufe.text == tr("Volle Fahrt"), "die Fahranzeige nennt die Fahrstufe („%s“)" % bahn.anzeige._stufe.text)
	await warte(1.5)
	pruefe(bahn.tempo < -1.5 and bahn.gefahren > 1.0 and bahn.global_position.x < start.x - 1.0, "die Draisine fährt an (%.1f m/s)" % bahn.tempo)
	pruefe(sp.global_position.distance_to(bahn.fahrer.global_position) < 0.12 and sp.platz == bahn.fahrer, "der Spieler fährt mit")
	_hebel_auf(bahn, 0)
	pruefe(await warte_bis(bahn.steht, 2.0), "Hebel auf Halt: Die Bahn bremst und steht")
	# Absteigen in der Fahrt; ohne Fahrer rollt die Handdraisine nur aus
	_hebel_auf(bahn, -Bahnwerte.RASTEN)
	bahn.tempo = -4.0
	await warte(0.1)
	pruefe(bahn.absteigen(sp) and sp.platz == null and bahn.fahrer.frei(), "Abspringen geht auch in der Fahrt")
	await warte(0.4)
	var neben := bahn.global_transform.affine_inverse() * sp.global_position
	pruefe(float(netz.ring_naechster(sp.global_position).abstand) > 0.9 and sp.global_position.y < 0.4, "man landet neben dem Gleis (%s)" % neben)
	var v := bahn.tempo
	await warte(1.0)
	pruefe(bahn.tempo < 0.0 and bahn.tempo > v + 0.3, "ohne Fahrer rollt die Handdraisine aus (%.1f → %.1f)" % [v, bahn.tempo])
	# Rammen ohne Räumer: Der Zombie stirbt, die Bahn verliert mehr als die halbe Fahrt
	bahn.versetzen(ring, s0)
	_spieler_hin(sp, bahn.global_position + Vector3(0, 0.7, 0), 1.0, false)
	pruefe(bahn.aufsteigen(sp), "wieder aufsteigen")
	await warte(0.3)
	var opfer := _gleis_zombie(b, netz.punkt(ring, s0 - 5.0) + Vector3(0, 0.05, 0), 100.0)
	await warte(0.1)
	_hebel_auf(bahn, -Bahnwerte.RASTEN)
	bahn.tempo = -Bahnwerte.TEMPO_HAND
	pruefe(await warte_bis(func(): return bahn.rammstoesse >= 1, 3.0), "die Bahn erfasst den Zombie auf dem Gleis")
	pruefe(not is_instance_valid(opfer) or opfer.ist_tot(), "… und überfährt ihn")
	pruefe(absf(bahn.tempo) < Bahnwerte.TEMPO_HAND * 0.6, "ohne Räumer kostet das die halbe Fahrt (%.1f m/s)" % bahn.tempo)
	# Ein Boss hält sie auf
	_hebel_auf(bahn, 0)
	await warte_bis(bahn.steht, 2.0)
	bahn.versetzen(ring, s0)
	var brocken := _gleis_zombie(b, netz.punkt(ring, s0 - 5.0) + Vector3(0, 0.05, 0), 100000.0)
	brocken.boss = true
	await warte(0.1)
	var stoesse := bahn.rammstoesse
	_hebel_auf(bahn, -Bahnwerte.RASTEN)
	bahn.tempo = -Bahnwerte.TEMPO_HAND
	pruefe(await warte_bis(func(): return bahn.rammstoesse > stoesse, 3.0) and bahn.steht(), "ein Boss auf dem Gleis hält die Bahn auf")
	await warte(1.2)
	pruefe(brocken.leben < 100000.0 and netz.ringweg(bahn.s, s0, 1.0) < 4.5, "er nimmt Schaden, aber sie kommt nicht vorbei (%.1f m)" % netz.ringweg(bahn.s, s0, 1.0))
	brocken.queue_free()
	_hebel_auf(bahn, 0)
	# Weiche: verriegelt, solange die Bahn darauf steht; E am Hebel oder ein Schuss auf die Laterne stellt sie
	var weiche: Weiche = b.anker.weiche_werkstatt
	var werkstatt: Lokwerkstatt = b.anker.lokwerkstatt
	var gleis := netz.abzweig("werkstatt")
	var spitze: float = netz.abzweige[gleis - 1].s
	var lang: float = netz.abzweige[gleis - 1].laenge
	bahn.versetzen(ring, spitze + 1.0)
	await warte(0.5)   # der Spieler fährt mit: Der Lokschuppen wacht auf
	pruefe(not weiche.im_abzweig() and weiche.belegt() and weiche.punkt.hindernis(sp) == "Die Bahn steht auf der Weiche" and not weiche.umstellen(),
		"steht die Bahn auf der Weiche, ist sie verriegelt")
	bahn.versetzen(ring, spitze + 8.0)
	await warte(0.1)
	pruefe(weiche.punkt.benutzen(sp) and weiche.im_abzweig() and netz.gestellt(gleis) and weiche.umgestellt == 1, "E am Hebel stellt die Weiche in den Abzweig")
	var laterne: Node3D = weiche.find_children("*", "StaticBody3D", false, false)[0]
	pruefe(Schiessding.melden(laterne, laterne.global_position, Vector3(0, 0, -1), 30.0) == 1 and not weiche.im_abzweig(), "ein Schuss auf die Laterne wirft sie um")
	weiche.stellen(true)
	_hebel_auf(bahn, -Bahnwerte.RASTEN)
	bahn.tempo = -4.0
	pruefe(await warte_bis(func(): return bahn.gleis == gleis, 5.0), "rückwärts über die Weiche rollt die Bahn ins Werkstattgleis")
	var schlaege := [0]
	bahn.angeschlagen.connect(func(_w: float) -> void: schlaege[0] += 1)
	pruefe(await warte_bis(func(): return schlaege[0] > 0, 6.0) and absf(bahn.s - (lang - 0.45 - bahn.halb())) < 0.1, "der Prellbock hält sie auf (bei %.2f m)" % bahn.s)
	pruefe(bahn.halt_grund == "Gleisende", "die Anzeige nennt den Grund („%s“)" % bahn.halt_grund)
	_hebel_auf(bahn, 0)
	await warte(0.1)
	pruefe(bahn.halt_grund == "", "mit dem Fahrhebel auf Halt ist der Grund wieder weg")
	# Lokwerkstatt: Ausbau am Kran
	bahn.versetzen(gleis, 3.0)
	pruefe(werkstatt.hindernis("pflug") == "Die Bahn muss unter dem Kran stehen", "bestellen geht nur, wenn die Bahn unter dem Kran steht")
	bahn.versetzen(gleis, werkstatt.halt + 1.5)
	pruefe(werkstatt.hindernis("pflug") == "" and bahn.halb() == Grubenbahn.HALB, "ungefähr unter dem Kran genügt")
	b.konto.gutschrift(20000)
	var stand := b.konto.stand
	werkstatt.eile = 8.0
	var p: Kaufpunkt = werkstatt.punkte.pflug
	pruefe(p.kosten == Bahnwerte.preis("pflug") and p.benutzen(sp) and b.konto.stand == stand - p.kosten, "E am Schienenräumer kostet %d Punkte" % p.kosten)
	pruefe(werkstatt.arbeitet == "pflug" and bahn.gesperrt, "der Kran beginnt, die Werkstatt hält die Bahn fest")
	pruefe((werkstatt.punkte.akku as Kaufpunkt).hindernis(sp) == "Der Kran arbeitet", "ein zweites Teil muss warten")
	bahn.hebel_stellen(1)
	pruefe(bahn.hebel == 0, "solange stellt niemand den Fahrhebel")
	pruefe(await warte_bis(func(): return bahn.hat("pflug"), 10.0), "der Kran setzt den Schienenräumer auf")
	pruefe(absf(bahn.s - werkstatt.halt) < 0.05, "die Werkstatt hat die Bahn genau unter den Kran gezogen (%.2f m daneben)" % absf(bahn.s - werkstatt.halt))
	pruefe(not p.aktiv and not werkstatt._halter.has("pflug") and bahn.halb() == Grubenbahn.HALB_PFLUG, "das Teil ist von der Palette an die Bahn gewandert")
	pruefe(await warte_bis(func(): return werkstatt.arbeitet == "" and not bahn.gesperrt, 6.0), "danach gibt die Werkstatt die Bahn frei")
	pruefe((werkstatt.punkte.akku as Kaufpunkt).benutzen(sp), "der Akkutrog von Lok 9 ist als Nächstes dran")
	pruefe(await warte_bis(func(): return bahn.hat("akku"), 10.0) and not bahn._wippe.visible, "mit dem Akkutrog verschwindet die Wippe")
	await warte_bis(func(): return werkstatt.arbeitet == "", 6.0)
	bahn.absteigen(sp)
	await warte(0.3)
	pruefe(bahn.fahrer.frei() and bahn.angetrieben(), "mit Akku fährt die Bahn auch ohne Fahrer")
	pruefe(bahn.ausbauen("licht") and bahn.ausbauen("geschuetz") and not bahn.ausbauen("licht"), "Scheinwerfer und Bordgeschütz, keiner zweimal")
	pruefe(not werkstatt._halter.has("licht") and not (werkstatt.punkte.geschuetz as Kaufpunkt).aktiv and bahn.geschuetz != null and bahn._strahler.size() == 2,
		"was an der Bahn sitzt, liegt nicht mehr in der Werkstatt")
	# hinaus auf den Ring, Weiche zurück
	_hebel_auf(bahn, Bahnwerte.RASTEN)
	pruefe(await warte_bis(func(): return bahn.gleis == ring and not weiche.belegt(), 8.0), "vorwärts fährt sie aus der Werkstatt zurück auf den Ring")
	_hebel_auf(bahn, 0)
	await warte_bis(bahn.steht, 3.0)
	weiche.stellen(false)
	# Rammen mit Räumer: drei Zombies, kaum Fahrtverlust
	bahn.versetzen(ring, s0)
	_spieler_hin(sp, bahn.global_position + bahn.global_basis.x * 2.5 + Vector3(0, 0.05, 0), 1.0, false)
	await warte(0.4)
	var reihe: Array[Zombie] = []
	for i in 3:
		reihe.append(_gleis_zombie(b, netz.punkt(ring, s0 - 5.5 - i * 1.8) + Vector3(0, 0.05, 0), 600.0))
	await warte(0.1)
	stoesse = bahn.rammstoesse
	_hebel_auf(bahn, -Bahnwerte.RASTEN)
	bahn.tempo = -Bahnwerte.TEMPO_AKKU
	pruefe(await warte_bis(func(): return bahn.rammstoesse >= stoesse + 3, 3.0), "der Schienenräumer räumt drei Zombies vom Gleis")
	pruefe(reihe.all(func(z: Zombie) -> bool: return not is_instance_valid(z) or z.ist_tot()) and absf(bahn.tempo) > Bahnwerte.TEMPO_AKKU * 0.7,
		"… alle tot, die Fahrt bleibt (%.1f m/s)" % bahn.tempo)
	_hebel_auf(bahn, 0)
	await warte_bis(bahn.steht, 3.0)
	# Wer auf dem Gleis steht, wird erfasst und beiseite gestoßen
	bahn.versetzen(ring, s0)
	_spieler_hin(sp, netz.punkt(ring, s0 - 6.0) + Vector3(0, 0.05, 0), 1.0, false)
	await warte(0.3)
	var leben := sp.gesundheit.wert
	_hebel_auf(bahn, -Bahnwerte.RASTEN)
	bahn.tempo = -5.0
	pruefe(await warte_bis(func(): return float(netz.ring_naechster(sp.global_position).abstand) > 0.9, 3.0), "wer auf dem Gleis steht, wird beiseite gestoßen")
	pruefe(leben - sp.gesundheit.wert <= Bahnwerte.SPIELER_SCHADEN_MAX + 0.01 and not sp.tot, "… und kommt mit Blessuren davon (%.0f)" % (leben - sp.gesundheit.wert))
	_hebel_auf(bahn, 0)
	await warte_bis(bahn.steht, 3.0)
	# Frei auf dem Deck stehen: Die Bahn nimmt einen mit
	bahn.versetzen(ring, s0)
	_spieler_hin(sp, bahn.global_position + bahn.global_basis.z * 1.1 + Vector3(0, Grubenbahn.SCHIENE + Grubenbahn.DECK + 0.05, 0), 1.0, false)
	await warte(0.5)
	pruefe(sp.is_on_floor() and sp.platz == null and sp.global_position.y > 0.5, "man kann auch frei auf dem Deck stehen (%.2f)" % sp.global_position.y)
	var weit := bahn.gefahren
	_hebel_auf(bahn, -1)
	await warte(2.5)
	var lokal := bahn.global_transform.affine_inverse() * sp.global_position
	pruefe(bahn.gefahren > weit + 3.0 and absf(lokal.x) < 0.7 and absf(lokal.z) < 1.7 and lokal.y > 0.4, "… und wird mitgenommen (%.1f m, steht bei %s)" % [bahn.gefahren - weit, lokal])
	_hebel_auf(bahn, 0)
	await warte_bis(bahn.steht, 3.0)
	# Geschlossenes Schott
	var zu := {}
	for e: Dictionary in bahn.sperren:
		if not (e.schott as Schott).offen:
			zu = e
			break
	pruefe(not zu.is_empty(), "auf dem Ring ist noch ein Schott geschlossen")
	if not zu.is_empty():
		var schott: Schott = zu.schott
		bahn.versetzen(ring, fposmod(float(zu.s) - 9.0, netz.laenge))
		_spieler_hin(sp, bahn.global_position + Vector3(0, 0.7, 0), 1.0, false)
		bahn.aufsteigen(sp)
		await warte(0.5)
		schlaege[0] = 0
		_hebel_auf(bahn, Bahnwerte.RASTEN)
		bahn.tempo = 6.0
		pruefe(await warte_bis(func(): return schlaege[0] > 0, 4.0), "ein geschlossenes Schott hält die Bahn auf")
		var davor := netz.ringweg(bahn.s, zu.s, 1.0) - bahn.halb()
		pruefe(davor > 0.1 and davor < 0.5, "sie steht mit der Spitze knapp davor (%.2f m)" % davor)
		await warte(0.2)
		pruefe(bahn.halt_grund == "Schott geschlossen" and bahn.anzeige._grund.text == bahn.halt_grund, "die Fahranzeige sagt, warum sie steht („%s“)" % bahn.halt_grund)
		schott.oeffnen()
		pruefe(await warte_bis(func(): return netz.ringweg(zu.s, bahn.s, 1.0) > 3.0 and netz.ringweg(zu.s, bahn.s, 1.0) < 40.0, 8.0), "ist es offen, fährt sie hindurch")
		pruefe(bahn.halt_grund == "", "und der Grund ist weg")
		_hebel_auf(bahn, 0)
		await warte_bis(bahn.steht, 3.0)
		bahn.absteigen(sp)
	# Zahnradrampe: Weiche in der Brecherhalle, hinauf bis vor das Schott in der Wagenhalle, dann bis in die Hängebank
	await _teste_rampe(b, bahn, netz, schlaege)
	# Platz wechseln, Bordgeschütz
	bahn.versetzen(ring, s0)
	_spieler_hin(sp, bahn.global_position + Vector3(0, 0.7, 0), 1.0, false)
	await warte(0.3)
	pruefe(bahn.aufsteigen(sp) and bahn.platz_wechseln(sp) and sp.platz == bahn.schuetze and bahn.fahrer.frei(), "Platzwechsel vom Fahrer zum Schützen")
	await warte(0.1)
	pruefe(bahn.fernhebel() and bahn.anzeige._tasten.text.contains(tr("Fernhebel")), "allein am Geschütz stellt man die Fahrstufe über den Fernhebel")
	sp._blick = Vector2(180.0, -9.5)
	await warte(0.5)
	pruefe(sp.waffe.ruht and not sp.waffe.kann_schiessen(), "am Bordgeschütz ruht die eigene Waffe")
	var ziel := _gleis_zombie(b, Vector3(sp.global_position.x, 0.05, sp.global_position.z + 6.0), 5000.0)
	await warte(0.2)
	var kanone := bahn.geschuetz
	kanone._schuss(sp)
	pruefe(kanone.schuesse == 1 and ziel.leben < 5000.0, "das Bordgeschütz trifft, wohin man schaut (%.0f Schaden)" % (5000.0 - ziel.leben))
	for i in 40:
		kanone._schuss(sp)
	pruefe(kanone.ueberhitzt and kanone.hitze >= 1.0, "Dauerfeuer überhitzt es")
	kanone.hitze = Bahnwerte.GESCHUETZ_FREI + 0.05
	kanone._seit = 1.0
	pruefe(await warte_bis(func(): return not kanone.ueberhitzt, 1.5), "abgekühlt schießt es wieder")
	pruefe(bahn.platz_wechseln(sp) and sp.platz == bahn.fahrer, "zurück an den Fahrhebel")
	await warte(0.2)
	pruefe(not sp.waffe.ruht, "dort hat man die eigene Waffe wieder")
	ziel.queue_free()
	bahn.absteigen(sp)
	# Seilbahn: Nord → Insel → Süd, dann die leere Gondel zurückrufen
	var sb := b.seilbahn
	var nord := sb.masten[Seilbahn.NORD]
	var mitte := BunkerPlan.krater_mitte()
	_spieler_hin(sp, nord + Vector3(1.4, 0.05, 0.0), 1.0, false)
	await warte(0.6)
	var hebel_nord: Kaufpunkt = sb.punkte[0]
	pruefe(sb.stand == Seilbahn.NORD and not sb.faehrt() and hebel_nord.text == "Seilbahn: zur Förderinsel" and hebel_nord.hindernis(sp) == "",
		"die Gondel wartet am Nordbalkon")
	pruefe(sb.punkte[1].text == "Gondel rufen" and sb.punkte[3].text == "Gondel rufen", "an den anderen Stationen ruft der Hebel sie")
	pruefe(sp.is_on_floor() and absf(sp.global_position.y) < 0.3, "der Balkon trägt (%.2f)" % sp.global_position.y)
	pruefe(hebel_nord.benutzen(sp) and sp.platz == sb.plaetze[0] and sb.ziel == Seilbahn.INSEL, "E am Hebel: einsteigen, Ziel Förderinsel")
	pruefe(hebel_nord.hindernis(sp) == "Du fährst schon mit", "wer drin steht, zieht den Hebel nicht noch einmal")
	pruefe(await warte_bis(sb.faehrt, 2.0), "nach der Glocke fährt die Gondel ab")
	await warte(1.5)
	pruefe(sp.platz != null and sp.global_position.distance_to(sb.plaetze[0].global_position) < 0.15 and sp.global_position.z > nord.z + 3.0,
		"der Spieler schwebt mit über den Krater")
	pruefe(await warte_bis(func(): return sb.stand == Seilbahn.INSEL, 10.0), "sie hält an der Förderinsel")
	pruefe(await warte_bis(func(): return sp.platz == null, 1.5), "dort steigen alle aus")
	await warte(0.6)
	pruefe(absf(sp.global_position.y - BunkerPlan.INSEL_Y) < 0.3 and sp.is_on_floor()
		and Vector2(sp.global_position.x - mitte.x, sp.global_position.z - mitte.z).length() < BunkerPlan.INSEL_RADIUS, "… auf die Plattform der Insel (%s)" % sp.global_position)
	var nach_sued: Kaufpunkt = sb.punkte[2]
	pruefe(nach_sued.text == "Seilbahn: zum Südbalkon" and sb.punkte[1].text == "Seilbahn: zum Nordbalkon" and nach_sued.benutzen(sp), "von der Insel geht es in beide Richtungen")
	pruefe(await warte_bis(func(): return sb.stand == Seilbahn.SUED and sp.platz == null, 12.0), "Fahrt zum Südbalkon")
	await warte(0.6)
	pruefe(absf(sp.global_position.y) < 0.3 and sp.is_on_floor() and BunkerPlan.bereich_von(sp.global_position + Vector3(0, 0.5, 0)) == BunkerPlan.KRATER,
		"am Südbalkon steht man wieder auf festem Boden (%s)" % sp.global_position)
	pruefe(hebel_nord.text == "Gondel rufen" and hebel_nord.benutzen(sp) and sp.platz == null, "der Hebel im Norden ruft die leere Gondel")
	pruefe(await warte_bis(func(): return sb.stand == Seilbahn.NORD, 16.0) and not sb.besetzt() and sb.fahrten == 3, "sie kommt leer zurück (%d Fahrten)" % sb.fahrten)
	bahn.versetzen(ring, s0)
	_spieler_hin(sp, zurueck, 1.0, false)
	await warte(0.2)
	b.regie.statistik.kills = kills_vorher
	b.regie.set_physics_process(true)


## Förderkorb: instand setzen (Punkte, Strom), nach oben fahren, obere Etage mit Zombies und Schotten, zurück.
func teste_foerderkorb(b: Bunker) -> void:
	var korb := b.foerderkorb
	var sp := b.spieler
	var h := BunkerPlan.ETAGE_HOEHE
	pruefe(korb != null and korb.zustand == Foerderkorb.Zustand.GESPERRT, "Förderkorb steht am Anfang verriegelt unten")
	if korb == null:
		return
	pruefe(not b.offen.get(BunkerPlan.HAENGEBANK, false), "obere Etage ist am Anfang zu")
	pruefe(not korb.fahrt.aktiv and not korb.fahren(), "verriegelter Korb fährt nicht")
	var strom := b.licht.strom
	b.licht.strom = false
	b.konto.gutschrift(BunkerPlan.FOERDERKORB_KOSTEN)
	pruefe(korb.kauf.hindernis(sp) == "Kein Strom", "ohne Strom lässt sich der Korb nicht instand setzen")
	b.licht.strom = true
	b.konto.ausgeben(b.konto.stand)
	pruefe(not korb.kauf.benutzen(sp), "ohne Punkte keine Instandsetzung")
	b.konto.gutschrift(BunkerPlan.FOERDERKORB_KOSTEN + 3000)
	pruefe(korb.kauf.benutzen(sp), "Förderkorb wird instand gesetzt")
	pruefe(b.konto.stand == 3000, "Instandsetzung kostet %d (%d übrig)" % [BunkerPlan.FOERDERKORB_KOSTEN, b.konto.stand])
	pruefe(korb.zustand == Foerderkorb.Zustand.STEHT and korb.offen_bei(0) and not korb.kauf.aktiv, "danach steht der Korb offen unten")
	pruefe(b.offen.get(BunkerPlan.HAENGEBANK, false), "Hängebank gilt als geöffnet")
	sp.global_position = BunkerPlan.START
	await warte(0.1)
	pruefe(not korb.fahrt.benutzen(sp), "von draußen fährt der Korb nicht los")
	pruefe(await warte_bis(func(): return _weg_erreicht(b, BunkerPlan.START, BunkerPlan.SCHACHT), 30.0), "Zombies finden in den offenen Korb")
	sp.global_position = BunkerPlan.SCHACHT + Vector3(0, 0.1, 0)
	sp.velocity = Vector3.ZERO
	await warte(0.3)
	pruefe(korb.im_korb(sp.global_position), "Spieler steht im Korb")
	pruefe(korb.fahrt.benutzen(sp) and korb.zustand == Foerderkorb.Zustand.FAEHRT, "Fahrt nach oben beginnt")
	pruefe(not korb.fahren(), "während der Fahrt nimmt der Korb keinen Auftrag an")
	Engine.time_scale = 4.0
	pruefe(await warte_bis(func(): return korb.offen_bei(1), 30.0), "Korb kommt oben an")
	Engine.time_scale = 1.0
	await warte(0.3)
	pruefe(absf(sp.global_position.y - h) < 0.4 and korb.im_korb(sp.global_position), "Spieler ist mitgefahren (y = %.2f)" % sp.global_position.y)
	pruefe(BunkerPlan.bereich_von(sp.global_position) == BunkerPlan.HAENGEBANK, "oben: Spieler steht in der Hängebank")
	# Zombies kommen jetzt nur auf der oberen Etage
	for i in 30:
		var e := b.regie.waehle_einstieg(sp.global_position, 0.0)
		pruefe(e != null and e.bereich == BunkerPlan.HAENGEBANK, "Einstieg auf der Etage des Spielers")
	# aus dem Korb führt ein Weg in die Hängebank, der Leitstand ist noch zu
	var bank := (BunkerPlan.raum("haengebank").rechteck as Rect2)
	var ecke := Vector3(bank.position.x + 3.0, h, bank.end.y - 6.0)
	var oben := BunkerPlan.SCHACHT + Vector3(0, h, 0)
	pruefe(await warte_bis(func(): return _weg_erreicht(b, oben, ecke), 30.0), "Weg aus dem Korb in die Hängebank")
	var leit := (BunkerPlan.raum("leitstand").rechteck as Rect2)
	var im_leitstand := Vector3(leit.get_center().x + 6.0, h, leit.get_center().y + 4.5)
	pruefe(not _weg_erreicht(b, oben, im_leitstand), "Leitstand ist zu")
	pruefe(not _weg_erreicht(b, BunkerPlan.START, ecke), "von unten führt kein Weg nach oben")
	for s in b.schotte:
		if s.von == BunkerPlan.HAENGEBANK and s.nach == BunkerPlan.LEITSTAND:
			pruefe(absf(s.global_position.y - h) < 0.01, "Schott zum Leitstand steht auf der oberen Etage")
			pruefe(s.kaufpunkt.benutzen(sp), "Schott zum Leitstand wird gekauft")
	Engine.time_scale = 4.0
	pruefe(await warte_bis(func(): return b.offen.get(BunkerPlan.LEITSTAND, false), Schott.DAUER + 2.0), "Leitstand ist danach offen")
	Engine.time_scale = 1.0
	pruefe(await warte_bis(func(): return _weg_erreicht(b, oben, im_leitstand), 30.0), "Weg in den Leitstand ist frei")
	# jeder Einstieg (auch die der Flügel) mündet auf freien Boden
	for e in b.einstiege:
		var nah := NavigationServer3D.map_get_closest_point(b.get_world_3d().navigation_map, e.ausgang)
		pruefe(nah.distance_to(e.ausgang) < 0.8, "Einstieg liegt am Navigationsnetz (%s, %s, %.2f m)" % [BunkerPlan.NAMEN[e.bereich], e.ausgang, nah.distance_to(e.ausgang)])
	# Schachttor unten ist zu, solange der Korb oben steht; ein Zombie unten wird nachgeholt
	var raum := b.get_world_3d().direct_space_state
	var unten := BunkerPlan.SCHACHT
	pruefe(not raum.intersect_ray(PhysicsRayQueryParameters3D.create(unten + Vector3(0, 1.4, 4), unten + Vector3(0, 1.4, 0), Spieler.EBENE_SPERRE)).is_empty(),
		"Schachttor unten ist zu, wenn der Korb oben ist")
	# zurück nach unten
	pruefe(korb.fahrt.text == "Nach unten fahren" and korb.fahrt.benutzen(sp), "Fahrt nach unten beginnt")
	Engine.time_scale = 4.0
	pruefe(await warte_bis(func(): return korb.offen_bei(0), 30.0), "Korb kommt unten an")
	Engine.time_scale = 1.0
	await warte(0.3)
	pruefe(sp.global_position.y < 0.5 and korb.im_korb(sp.global_position), "Spieler ist wieder unten (y = %.2f)" % sp.global_position.y)
	pruefe(raum.intersect_ray(PhysicsRayQueryParameters3D.create(unten + Vector3(0, 1.4, 4), unten + Vector3(0, 1.4, 0), Spieler.EBENE_SPERRE)).is_empty(),
		"unten sind Tor und Korbtür wieder offen")
	# Ruftaster: holt den Korb, wenn er auf der anderen Etage steht
	pruefe(not korb.rufe[0].aktiv and korb.rufe[1].aktiv, "Ruftaster nur dort, wo der Korb fehlt")
	sp.global_position = BunkerPlan.START
	sp.velocity = Vector3.ZERO
	await warte(0.1)


## Chefetage: Der Korb fährt erst mit dem Ausweis ganz nach oben (E hoch, F runter), oben gibt es die Geheimtür zum
## Pokerraum mit dem Pot, die goldene Wespe und die Wächterdrohne aus dem Privatlabor.
func teste_chefetage(b: Bunker) -> void:
	var korb := b.foerderkorb
	var sp := b.spieler
	var h := BunkerPlan.ETAGE_HOEHE
	var karte := b.get_world_3d().navigation_map
	var kills_vorher: int = b.regie.statistik.kills
	pruefe(not korb.ausweis and korb.hoechste() == 1, "ohne Ausweis fährt der Korb nur bis zur Hängebank")
	pruefe(not korb.fahren(2) and not korb.rufe[2].aktiv, "Chefetage ist ohne Ausweis nicht anzufahren")
	var ausweis: Kaufpunkt = null
	for k in b.get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE):
		if k.text == "Ausweis der Bunkerleitung nehmen":
			ausweis = k
	pruefe(ausweis != null and BunkerPlan.bereich_von(ausweis.global_position) == BunkerPlan.LEITSTAND, "der Ausweis liegt im Leitstand")
	if ausweis == null:
		return
	pruefe(ausweis.benutzen(sp) and korb.ausweis and not ausweis.aktiv, "Ausweis genommen")
	pruefe(korb.hoechste() == BunkerPlan.CHEFETAGE and korb.rufe[2].aktiv, "mit Ausweis ist die Chefetage ein Ziel")
	# E fährt Etage für Etage nach oben, F eine Etage runter. Geprüft wird der Korb, nicht das Überleben: Zombies, die mit
	# einsteigen, fahren mit und erschlagen den reglosen Spieler in der Zeitraffer-Fahrt. Darum pausiert hier die Regie
	# (der Drohnentest weiter unten schaltet sie wieder ein).
	b.regie.set_physics_process(false)
	for k: Zombie in b.regie.lebend.duplicate():
		k.zurueckziehen()
	sp.global_position = BunkerPlan.SCHACHT + Vector3(0, 0.1, 0)
	sp.velocity = Vector3.ZERO
	await warte(0.3)
	Engine.time_scale = 4.0
	pruefe(korb.fahrt.text == "Nach oben fahren" and korb.fahrt.benutzen(sp), "unten: E fährt nach oben")
	pruefe(await warte_bis(func(): return korb.offen_bei(1), 30.0), "erster Halt: Hängebank")
	pruefe(Steuerung.tasten_einsetzen(korb.fahrt.text) == "Nach oben fahren  ·  F nach unten" and korb.fahrt.benutzen(sp), "Hängebank: E fährt weiter nach oben")
	pruefe(await warte_bis(func(): return korb.offen_bei(2), 30.0), "zweiter Halt: Chefetage")
	Engine.time_scale = 1.0
	await warte(0.3)
	pruefe(absf(sp.global_position.y - 2 * h) < 0.4 and korb.im_korb(sp.global_position), "Spieler ist bis ganz oben mitgefahren (y = %.2f)" % sp.global_position.y)
	pruefe(BunkerPlan.bereich_von(sp.global_position) == BunkerPlan.EMPFANG and b.offen.get(BunkerPlan.EMPFANG, false), "oben: Empfangshalle, gilt als geöffnet")
	pruefe(korb.fahrt.text == "Nach unten fahren", "ganz oben fährt E nach unten")
	for i in 20:
		var e := b.regie.waehle_einstieg(sp.global_position, 0.0)
		pruefe(e != null and e.bereich == BunkerPlan.EMPFANG, "Zombies kommen auf der Chefetage aus der Empfangshalle")
	await warte_bis(func(): return not b._backt, 20.0)
	await warte(0.3)
	var halle := BunkerPlan.raum("empfang")
	var mitte := Vector3((halle.rechteck as Rect2).get_center().x, 2 * h, (halle.rechteck as Rect2).get_center().y)
	# das Navigationsnetz gleicht sich in einem eigenen Faden ab, auf einem vollen Rechner dauert das ein paar Bilder länger
	pruefe(await warte_bis(func(): return _weg_erreicht(b, mitte, BunkerPlan.SCHACHT + Vector3(0, 2 * h, 0)), 5.0), "Zombies finden oben in den offenen Korb")
	for e in b.einstiege:
		if BunkerPlan.etage_von(e.ausgang.y) == 2:
			var nah := NavigationServer3D.map_get_closest_point(karte, e.ausgang)
			pruefe(nah.distance_to(e.ausgang) < 0.8, "Einstieg der Chefetage liegt am Navigationsnetz (%s, %.2f m)" % [BunkerPlan.NAMEN[e.bereich], nah.distance_to(e.ausgang)])
	# Schotte der Chefetage: vor und hinter jedem ist freier Boden
	for s in b.schotte:
		if BunkerPlan.etage_des_bereichs(s.von) != BunkerPlan.CHEFETAGE:
			continue
		for seite in [-1.0, 1.0]:
			var ort: Vector3 = s.global_position + s.global_basis.z * seite * 1.6
			var nah := NavigationServer3D.map_get_closest_point(karte, ort)
			pruefe(Vector2(nah.x - ort.x, nah.z - ort.z).length() < 0.6 and absf(nah.y - ort.y) < 1.0, "am Schott %s → %s ist Platz (%.2f m)" % [
				BunkerPlan.NAMEN[s.von], BunkerPlan.NAMEN[s.nach], Vector2(nah.x - ort.x, nah.z - ort.z).length()])
	# Geheimtür: das Regal im Salon versperrt den Pokerraum, bis jemand am Leuchter zieht
	pruefe(b.geheimtueren.size() == 2, "zwei Geheimtüren: Bücherregal im Salon, Wandstück im Labor")
	var tuer: Geheimtuer = b.geheimtueren[0]
	var salon := BunkerPlan.raum("salon")
	var poker := BunkerPlan.raum("pokerraum")
	var im_salon := Vector3((salon.rechteck as Rect2).get_center().x, 2 * h, (salon.rechteck as Rect2).get_center().y + 4.0)
	var im_poker := Vector3((poker.rechteck as Rect2).get_center().x + 3.0, 2 * h, (poker.rechteck as Rect2).get_center().y + 3.5)
	pruefe(BunkerPlan.bereich_von(tuer.global_position) == BunkerPlan.SALON or BunkerPlan.bereich_von(tuer.global_position + tuer.global_basis.z) == BunkerPlan.SALON,
		"die Geheimtür steht in der Wand des Salons")
	pruefe(not _weg_erreicht(b, im_salon, im_poker), "zu: kein Weg in den Pokerraum")
	var raum := b.get_world_3d().direct_space_state
	var durch := PhysicsRayQueryParameters3D.create(tuer.global_position + tuer.global_basis.z * 2.0 + Vector3(0, 1.2, 0),
		tuer.global_position - tuer.global_basis.z * 2.0 + Vector3(0, 1.2, 0), 1)
	pruefe(not raum.intersect_ray(durch).is_empty(), "zu: das Regal ist fest")
	pruefe(tuer.griff.hindernis(sp) == "" and tuer.griff.benutzen(sp) and tuer.offen and not tuer.griff.aktiv, "am Wandleuchter ziehen öffnet sie")
	await warte(0.2)
	pruefe(raum.intersect_ray(durch).is_empty(), "offen: man kann hindurch")
	pruefe(await warte_bis(func(): return _weg_erreicht(b, im_salon, im_poker), 30.0), "offen: der Weg in den Pokerraum ist frei")
	var pot: Kaufpunkt = null
	var dock: Kaufpunkt = null
	for k in b.get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE):
		if k.text == "Pot einstreichen":
			pot = k
		elif k.text == "Wächterdrohne W-9 starten":
			dock = k
	pruefe(pot != null and BunkerPlan.raum("pokerraum").rechteck.has_point(Vector2(pot.global_position.x, pot.global_position.z)), "der Pot liegt im Pokerraum")
	if pot:
		var vorher := b.konto.stand
		pruefe(pot.benutzen(sp) and b.konto.stand == vorher + Chefetage.POT and not pot.aktiv and not pot.benutzen(sp), "Pot bringt einmal %d Punkte" % Chefetage.POT)
	# Wespe: Sonderwaffe, schneller als jede andere, nicht in der Rohrpost
	var wespe := Arsenal.daten("wespe")
	var schnellste := 0.0
	for id: String in Arsenal.ALLE:
		schnellste = maxf(schnellste, Arsenal.daten(id).feuerrate)
	pruefe(wespe.feuerrate >= schnellste * 1.5 and not wespe.halbautomatisch and wespe.magazin == 75, "Wespe: Dauerfeuer, viel schneller als alles andere, 75 Schuss")
	var mp := Arsenal.daten("maschinenpistole")
	pruefe(wespe.schaden >= mp.schaden and wespe.rueckstoss_hoch * wespe.feuerrate < mp.rueckstoss_hoch * mp.feuerrate and wespe.reichweite_voll > mp.reichweite_voll,
		"Wespe: trifft mindestens so hart wie die MP, steigt weniger, reicht weiter")
	# Kimme und Korn enden auf derselben Höhe, und das ist die Oberkante des Modells (dorthin zielt die Bildmitte)
	var gold := Sondermodell.bauen("wespe")
	var umriss := Bau.umriss(gold)
	var visier := _visier(gold, umriss.end.y)
	pruefe(absf(umriss.end.y - Sondermodell.VISIER_OBEN) < 0.002 and visier.spitzen.size() == 2 and absf(visier.seite) < 0.002,
		"Wespe: Kimme und Korn liegen auf einer Höhe und mittig (%s)" % [visier.spitzen])
	gold.free()
	pruefe("wespe" in Arsenal.SONDER and "wespe" not in Arsenal.ROHRPOST, "Wespe kommt nicht aus der Rohrpost")
	var tafel := _wandkauf(b, "wespe")
	pruefe(tafel != null and not tafel.find_children("*", "MeshInstance3D", true, false).filter(
		func(m: MeshInstance3D) -> bool: return _stoffe_am(m).any(func(s: Material) -> bool: return Stoffe.ist_metall(s))).is_empty(),
		"an der Tafel hängt das goldene Modell")
	# Wächterdrohne: kostet, folgt dem Spieler, sticht Zombies in Sicht
	pruefe(dock != null and BunkerPlan.bereich_von(dock.global_position) == BunkerPlan.PRIVATLABOR and dock.kosten == Chefetage.DROHNE_PREIS, "Dock der Wächterdrohne steht im Privatlabor")
	if dock:
		b.konto.ausgeben(b.konto.stand)
		pruefe(not dock.benutzen(sp) and b.drohne == null, "ohne Punkte keine Drohne")
		b.konto.gutschrift(Chefetage.DROHNE_PREIS)
		pruefe(dock.benutzen(sp) and b.drohne != null and not dock.aktiv, "Drohne gestartet")
		var d := b.drohne
		sp.global_position = mitte + Vector3(0, 0.1, 6.0)
		sp.velocity = Vector3.ZERO
		pruefe(await warte_bis(func(): return d.global_position.distance_to(sp.global_position) < 3.5, 4.0), "Drohne folgt dem Spieler (%.1f m)" % d.global_position.distance_to(sp.global_position))
		b.regie.set_physics_process(false)
		var z := Zombie.new().einrichten({"leben": 1000.0, "tempo": 0.0, "schaden": 0.0, "ziel": sp})
		b.add_child(z)
		z.global_position = sp.global_position + Vector3(4.0, 0, 0)
		z._aufgetaucht()
		var leben := z.leben
		pruefe(await warte_bis(func(): return d.treffer > 0, 4.0) and z.leben <= leben - Waechterdrohne.SCHADEN, "Drohne sticht den Zombie in Sicht (%.0f Schaden)" % (leben - z.leben))
		pruefe(Waechterdrohne.schaden_fuer(10) > Waechterdrohne.schaden_fuer(1), "Drohne wird mit den Wellen stärker")
		z.queue_free()
		b.regie.set_physics_process(true)
		d.queue_free()   # die übrigen Tests zählen ihre Kills selbst
		b.drohne = null
	b.regie.set_physics_process(true)
	# zurück nach unten: F fährt eine Etage runter
	sp.global_position = BunkerPlan.SCHACHT + Vector3(0, 2 * h + 0.1, 0)
	sp.velocity = Vector3.ZERO
	await warte(0.3)
	Engine.time_scale = 4.0
	Input.action_press("korb_runter")
	pruefe(await warte_bis(func(): return korb.zustand == Foerderkorb.Zustand.FAEHRT and korb.etage == 1, 2.0), "F im Korb: eine Etage runter")
	Input.action_release("korb_runter")
	pruefe(await warte_bis(func(): return korb.offen_bei(1), 30.0), "Korb hält an der Hängebank")
	pruefe(korb.fahren(0) and await warte_bis(func(): return korb.offen_bei(0), 30.0), "und fährt bis ganz nach unten")
	Engine.time_scale = 1.0
	await warte(0.3)
	sp.global_position = BunkerPlan.START
	sp.velocity = Vector3.ZERO
	await warte(0.1)
	b.regie.statistik.kills = kills_vorher   # die Drohne hat mitgeschossen; die Statistik am Ende zählt nur den Kill aus teste_welle


## Kammer K hinter dem Stollen zwischen Lazarett und Reaktor: Zahlenpad mit dem Code 187, Wandstück als Tür, Schlagwetter, Ausguck in die Reaktorhalle.
func teste_geheimkammer(b: Bunker) -> void:
	var sp := b.spieler
	var schloss := b.zahlenschloss
	pruefe(schloss != null and b.geheimtueren.size() == 2, "Zahlenschloss und Wandtür sind gebaut")
	if schloss == null or b.geheimtueren.size() < 2:
		return
	var tuer: Geheimtuer = b.geheimtueren[1]
	var kr: Rect2 = BunkerPlan.raum("geheimkammer").rechteck
	var vor := Vector3(tuer.global_position.x, 0, tuer.global_position.z - 2.0)
	var drin := Vector3(kr.position.x + 3.0, 0, kr.get_center().y + 1.0)
	var oben := Vector3(kr.end.x - 2.0, Geheimkammer.PODEST, kr.get_center().y)
	var stollen: Rect2 = BunkerPlan.raum("stollen_sw").rechteck
	pruefe(stollen.has_point(Vector2(vor.x, vor.z)) and stollen.grow(0.6).has_point(Vector2(schloss.global_position.x, schloss.global_position.z)),
		"Tür und Zahlenpad sitzen in der Südwand des Stollens zwischen Lazarett und Reaktor")
	var schott := BunkerPlan.schott_lage(BunkerPlan.LAZARETT, BunkerPlan.REAKTOR)
	pruefe(not schott.is_empty() and absf((schott.mitte as Vector3).x - (BunkerPlan.raum("lazarett").rechteck as Rect2).end.x) < 3.0, "das Schott Lazarett → Reaktor sitzt in der Ostwand des Lazaretts, vor dem Stollen")
	pruefe(not _weg_erreicht(b, vor, drin), "zu: kein Weg in die Kammer")
	var raum := b.get_world_3d().direct_space_state
	var durch := PhysicsRayQueryParameters3D.create(vor + Vector3(0, 1.2, 0), vor + Vector3(0, 1.2, 5.0), 1)
	pruefe(not raum.intersect_ray(durch).is_empty(), "zu: das Wandstück ist fest")
	# E öffnet das Pad auf dem Schirm; Tasten wie am Nummernblock, ← nimmt eine Stelle zurück
	sp.global_position = schloss.global_position + schloss.global_basis.z * 1.0 - Vector3(0, 1.3, 0)
	pruefe(schloss.punkt.benutzen(sp) and is_instance_valid(schloss._pad) and schloss._pad._stellen.size() == Zahlenschloss.STELLEN,
		"E öffnet das Zahlenpad mit drei Stellen")
	var pad := schloss._pad
	pad.taste("1")
	pad.taste("2")
	pruefe(schloss.eingabe == "12" and pad._stellen[1].text == "2" and pad._stellen[2].text == "_", "getippte Ziffern stehen oben")
	pad.taste("←")
	pruefe(schloss.eingabe == "1", "← nimmt die letzte Ziffer zurück")
	pad.taste("1")
	pad.taste("1")
	pruefe(schloss.zustand == Zahlenschloss.FALSCH and not tuer.offen and not schloss.offen and pad._titel.text == "FALSCHER CODE", "falscher Code: Tür bleibt zu")
	for z in Geheimkammer.CODE:
		pad.taste(z)
	pruefe(Geheimkammer.CODE == "187" and schloss.offen and tuer.offen and not schloss.punkt.aktiv, "187 öffnet die Kammer")
	pad.schliessen()
	await warte(0.3)
	pruefe(raum.intersect_ray(durch).is_empty() or (raum.intersect_ray(durch).position as Vector3).z > tuer.global_position.z + 1.0, "offen: man kann durch die Wand")
	pruefe(await warte_bis(func(): return _weg_erreicht(b, vor, drin), 30.0), "offen: der Weg in die Kammer ist frei")
	pruefe(_weg_erreicht(b, drin, oben), "die Rampe führt aufs Podest des Ausgucks")
	# vom Podest: freies Schussfeld in die Reaktorhalle, aber kein Sprung hinunter
	var halle: Rect2 = BunkerPlan.raum("reaktor").rechteck
	var auge := oben + Vector3(0, 1.6, 0)
	var ziel := Vector3(halle.get_center().x - 6.0, 1.0, kr.get_center().y + 6.0)
	var schuss := PhysicsRayQueryParameters3D.create(auge, ziel, Waffe.MASKE_SCHUSS)
	var t := raum.intersect_ray(schuss)
	pruefe(t.is_empty() or (t.position as Vector3).x > kr.end.x + 1.0, "vom Podest schießt man in die Reaktorhalle")
	var sprung := PhysicsRayQueryParameters3D.create(auge, auge + Vector3(4.0, 0, 0), Spieler.EBENE_SPERRE)
	pruefe(not raum.intersect_ray(sprung).is_empty(), "eine Sperre hält den Spieler auf dem Podest")
	pruefe(not _weg_erreicht(b, Vector3(halle.get_center().x - 8.0, 0, kr.get_center().y + 6.0), oben) or _weg_erreicht(b, vor, oben),
		"Zombies aus der Halle müssen außen herum")
	# Schlagwetter: Schrot im Einzelschuss, schneller und enger als die Pumpgun, hängt nur hier
	var sw := Arsenal.daten("schlagwetter")
	var pump := Arsenal.daten("pumpgun")
	pruefe(sw.schrot > 1 and sw.halbautomatisch and sw.feuerrate > pump.feuerrate * 1.5 and sw.schrot_streuung < pump.schrot_streuung and sw.magazin > pump.magazin,
		"Schlagwetter: Einzelschuss-Schrot, schneller und enger als die Pumpgun")
	pruefe("schlagwetter" in Arsenal.SONDER and "schlagwetter" not in Arsenal.ROHRPOST, "Schlagwetter kommt nicht aus der Rohrpost")
	var tafel := _wandkauf(b, "schlagwetter")
	pruefe(tafel != null and kr.has_point(Vector2(tafel.global_position.x, tafel.global_position.z)), "Schlagwetter hängt in der Kammer")
	var glut := Sondermodell.bauen("schlagwetter")
	pruefe(not glut.find_children("*", "MeshInstance3D", true, false).filter(
		func(m: MeshInstance3D) -> bool: return _stoffe_am(m).any(func(s: Material) -> bool: return s is ShaderMaterial)).is_empty(),
		"Schlagwetter trägt die Glut-Tarnung")
	var umriss := Bau.umriss(glut)
	var visier := _visier(glut, umriss.end.y)
	pruefe(absf(umriss.end.y - Sondermodell.VISIER_OBEN) < 0.002 and visier.spitzen.size() == 2 and absf(visier.seite) < 0.002,
		"Schlagwetter: Kimme und Korn enden an der Oberkante und sitzen mittig (%s)" % [visier.spitzen])
	glut.free()
	# drei Hinweise in den Gängen: so viele Punkte wie die Stelle
	var funde := 0
	for l in b.find_children("*", "Label3D", true, false):
		for i in 3:
			if (l as Label3D).text == "%s %s" % ["·".repeat(i + 1), Geheimkammer.CODE[i]]:
				funde += 1
	pruefe(funde == 3, "die drei Ziffern stehen in den Gängen (%d)" % funde)
	sp.global_position = BunkerPlan.START
	sp.velocity = Vector3.ZERO
	await warte(0.1)


## Stoffe aller Flächen eines Netzes (eigene vor denen der Form).
func _stoffe_am(m: MeshInstance3D) -> Array[Material]:
	var liste: Array[Material] = []
	if m.material_override:
		liste.append(m.material_override)
	for i in m.mesh.get_surface_count():
		var s := m.get_surface_override_material(i)
		liste.append(s if s else m.mesh.surface_get_material(i))
	return liste


## Kimme und Korn eines Modells: alle Ecken auf der Höhe oben, längs der Waffe in Gruppen (Lage x je Gruppe), und wie
## weit sie im Mittel neben der Mittelachse liegen (seite).
func _visier(modell: Node3D, oben: float) -> Dictionary:
	var lagen: Array[float] = []
	var seite := 0.0
	for netz in modell.find_children("*", "MeshInstance3D", true, false):
		var mi := netz as MeshInstance3D
		var t := Transform3D.IDENTITY
		var k: Node = mi
		while k != modell and k is Node3D:
			t = (k as Node3D).transform * t
			k = k.get_parent()
		for i in mi.mesh.get_surface_count():
			for p: Vector3 in mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				var q := t * p
				if absf(q.y - oben) < 0.002:
					lagen.append(q.x)
					seite += q.z
	lagen.sort()
	var spitzen: Array[float] = []
	for x in lagen:
		if spitzen.is_empty() or x - spitzen[-1] > 0.15:
			spitzen.append(snappedf(x, 0.01))
	return {"spitzen": spitzen, "seite": seite / maxf(lagen.size(), 1.0)}


## Leben in den unteren Etagen: Kleinkram zum Zerschießen, Schießbude, Wichtel, Gasflaschen, Glocke, Radio, Lichtschalter,
## Brennende Netzlampen eines Bereichs der unteren Etage (hier) oder alle übrigen.
func _lampen_an(b: Bunker, ebene: int, hier: bool) -> int:
	var n := 0
	for e: Dictionary in b.licht._netz:
		var l := e.licht as Light3D
		if not l.visible:
			continue
		var im_bereich := l.light_cull_mask & ebene & ~Beleuchtung.ALLGEMEIN != 0 and l.global_position.y < 11.0
		if im_bereich == hier:
			n += 1
	return n


## Spinde, Notizen, Dampffalle, Bildschirme, Dosenautomat und die Dinge, die sich von selbst rühren.
func teste_leben(b: Bunker) -> void:
	var sp := b.spieler
	var s := b.sammlung
	pruefe(s != null and s.gesamt("wichtel") == 6 and s.gesamt("notizen") == Leben.NOTIZEN.size() and s.gesamt("bude") == 10,
		"Sammlung kennt 6 Wichtel, alle Notizen und 10 Büchsen der Schießbude")
	if s == null:
		return
	b.regie.set_physics_process(false)
	for k: Zombie in b.regie.lebend.duplicate():
		k.zurueckziehen()
	var raum := b.get_world_3d().direct_space_state
	var dinge := b.get_tree().get_nodes_in_group(Schiessding.GRUPPE)
	var nach_art := func(art: String, bereich := -1) -> Array:
		var gefunden := []
		for d in dinge:   # zersprungene Flaschen sind schon weg
			if not is_instance_valid(d):
				continue
			var ding := d as Schiessding
			if ding.art == art and not ding.kaputt and (bereich < 0 or BunkerPlan.bereich_von(ding.global_position) == bereich):
				gefunden.append(ding)
		return gefunden
	for d: Schiessding in dinge:
		pruefe(BunkerPlan.bereich_von(d.global_position) >= 0, "%s liegt in einem Raum (%s)" % [d.art, d.global_position])
	# Dose: Schüsse treffen sie (Ebene der Trefferzonen), Spieler und Zombies laufen hindurch; ein Treffer wirft sie weg
	var dose: Schiessding = nach_art.call("dose", BunkerPlan.EINGANG)[0]
	await warte(0.2)
	var strahl := PhysicsRayQueryParameters3D.create(dose.global_position + Vector3(1.5, 0.06, 0), dose.global_position + Vector3(-1.5, 0.06, 0), Waffe.MASKE_SCHUSS)
	var t := raum.intersect_ray(strahl)
	pruefe(not t.is_empty() and t.collider == dose and dose.freeze and dose.collision_layer & 1 == 0, "Dose steht still, ist für Schüsse da und für Füße nicht")
	pruefe(Schiessding.melden(dose, dose.global_position, Vector3(-1, 0, 0), 30.0) == 2 and not dose.freeze and dose.linear_velocity.length() > 2.0,
		"getroffene Dose fliegt weg, die Kugel fliegt weiter")
	pruefe(Schiessding.melden(b, Vector3.ZERO, Vector3.UP, 30.0) == 0, "eine Wand ist kein Schießding")
	# Flasche zerspringt
	var flasche: Schiessding = nach_art.call("flasche", BunkerPlan.KAUE)[0]
	flasche.beschossen(flasche.global_position, Vector3(0, 0, -1), 30.0)
	await warte(0.1)
	pruefe(not is_instance_valid(flasche), "getroffene Flasche zerspringt")
	# Schießbude: alle zehn Büchsen bringen einmal den Lohn
	var vorher := b.konto.stand
	var bude: Array = nach_art.call("buechse")
	pruefe(bude.size() == 10, "zehn Büchsen stehen in der Schießbude")
	var lotse := Grubenplan.new(b)
	lotse.bereich = BunkerPlan.KAUE
	lotse.ort = b.anker.dosenstand + Vector3.LEFT*2
	lotse._ortsaufgabe()
	pruefe(lotse.ziel == b.anker.dosenstand, "Schießbude in der Kantine markiert")
	for i in bude.size():
		(bude[i] as Schiessding).beschossen(bude[i].global_position, Vector3(1, 0, 0), 30.0)
		pruefe(b.anker.dosentafel.text.begins_with("%02d / 10" % (i+1)), "Treffer %d auf der Tafel" % (i+1))
		if i == 0:
			pruefe(not (bude[9] as Schiessding).freeze, "ein Treffer lässt die Pyramide einstürzen")
	lotse._leeren()
	lotse._ortsaufgabe()
	pruefe(not lotse.ziel.is_finite(),"Erledigte Schießbude verschwindet aus dem Guide")
	lotse.free()
	pruefe(s.saetze.bude.fertig and b.konto.stand == vorher + Leben.BUDE_LOHN, "Schießbude geräumt: +%d Punkte" % Leben.BUDE_LOHN)
	(bude[0] as Schiessding).beschossen(bude[0].global_position, Vector3(1, 0, 0), 30.0)
	pruefe(b.konto.stand == vorher + Leben.BUDE_LOHN, "der Lohn kommt nur einmal")
	# Wichtel
	var wichtel: Array = nach_art.call("wichtel")
	pruefe(wichtel.size() == 6, "sechs Grubenwichtel sind versteckt")
	(wichtel[0] as Schiessding).beschossen(wichtel[0].global_position, Vector3(1, 0, 0), 30.0)
	pruefe(s.stand("wichtel") == 1 and (wichtel[0] as Schiessding).kaputt, "getroffener Wichtel zählt")
	# Gasflasche: geht hoch und trifft den Zombie daneben
	var gas: Schiessding = nach_art.call("gas", BunkerPlan.BRECHER)[0]
	pruefe(gas.collision_layer & 1 == 1, "Gasflaschen stehen im Weg")
	var stimmlabor: Rect2 = BunkerPlan.raum("stimmlabor").rechteck
	sp.global_position = Vector3(stimmlabor.get_center().x, 0.05, stimmlabor.get_center().y)   # Nachbar der Brecherhalle: wach, weit genug weg
	await warte(0.1)
	var opfer := _sucher(b, sp, gas.global_position + Vector3(-2.2, 0.05, 0.0))
	opfer.set_physics_process(false)
	var leben := opfer.leben
	pruefe(Schiessding.melden(gas, gas.global_position, Vector3(1, 0, 0), 30.0) == 1, "Gasflasche hält die Kugel auf")
	await warte(0.8)
	pruefe(not is_instance_valid(gas) and (not is_instance_valid(opfer) or opfer.leben < leben), "Gasflasche explodiert und trifft den Zombie daneben")
	pruefe(nach_art.call("gas", BunkerPlan.BRECHER).is_empty(), "die Nachbarflasche geht mit hoch")
	if is_instance_valid(opfer):
		opfer.queue_free()
	# Glocke und Radio locken Zombies an, ohne den Spieler zu verraten
	var glocke: Schiessding = nach_art.call("glocke")[0]
	var horcher := _sucher(b, sp, glocke.global_position + Vector3(-6.0, -2.3, 8.0))
	horcher.set_physics_process(false)
	horcher.suchen_bei(horcher.global_position)
	glocke.beschossen(glocke.global_position, Vector3(0, 0, -1), 30.0)
	pruefe(not glocke.kaputt and horcher.zustand == Zombie.Zustand.SUCHEN and horcher.such_grund == Zombie.Grund.GERAEUSCH
		and horcher.spur.distance_to(glocke.global_position) < 5.0, "die Glocke ruft Zombies zu sich, nicht zum Spieler")
	horcher.queue_free()
	var radios := b.find_children("*", "Radio", true, false)
	pruefe(radios.size() >= 4, "Radios stehen in der Map (%d)" % radios.size())
	var radio := radios[0] as Radio
	horcher = _sucher(b, sp, radio.global_position + Vector3(3.0, -radio.global_position.y + BunkerPlan.etage_von(radio.global_position.y) * BunkerPlan.ETAGE_HOEHE, -3.0))
	horcher.set_physics_process(false)
	horcher.suchen_bei(horcher.global_position)
	pruefe(radio.punkt.benutzen(sp) and radio.an and radio.punkt.text == "Radio ausschalten", "E schaltet das Radio ein")
	radio._process(0.1)
	pruefe(horcher.such_grund == Zombie.Grund.GERAEUSCH and horcher.spur.distance_to(radio.global_position) < 4.0 and horcher.zustand == Zombie.Zustand.SUCHEN,
		"das Radio lockt den Zombie an")
	radio._process(Radio.DAUER + 0.1)
	pruefe(not radio.an and radio.punkt.text == "Radio einschalten", "nach einer Weile geht das Radio aus")
	radio.schalten()
	pruefe(Schiessding.melden(radio.find_children("*", "StaticBody3D", true, false)[0], radio.global_position, Vector3(0, 0, -1), 30.0) == 1
		and radio.kaputt and not radio.an and not radio.punkt.aktiv, "ein Schuss macht das Radio kaputt")
	horcher.queue_free()
	# Lichtschalter: nur die Deckenlampen des Bereichs, nur auf dieser Etage
	var schalter: Lichtschalter = null
	for k in b.find_children("*", "Lichtschalter", true, false):
		if BunkerPlan.bereich_von((k as Node3D).global_position + (k as Node3D).global_basis.z * 0.5) == BunkerPlan.KAUE:
			schalter = k
	pruefe(schalter != null and b.licht.strom, "Lichtschalter in der Kaue, Strom ist an")
	if schalter:
		var ebene := Bunker.ebene_von(BunkerPlan.KAUE)
		var hier := _lampen_an.bind(b, ebene, true)
		var sonst := _lampen_an.bind(b, ebene, false)
		var an_hier: int = hier.call()
		var an_sonst: int = sonst.call()
		pruefe(an_hier > 4 and schalter.punkt.benutzen(sp) and hier.call() == 0 and sonst.call() == an_sonst and schalter.punkt.text == "Licht einschalten",
			"Licht aus: die %d Lampen der Kaue sind dunkel, alle anderen brennen" % an_hier)
		pruefe(schalter.punkt.benutzen(sp) and hier.call() == an_hier, "Licht wieder an")
	# Spinde: Punkte, und der Wichtel im Spind ist erst nach dem Öffnen zu treffen
	var spinde := b.find_children("*", "Spind", true, false)
	var mit_punkten: Spind = null
	var mit_wichtel: Spind = null
	var mit_notiz: Spind = null
	for k: Spind in spinde:
		match k.inhalt:
			"punkte": mit_punkten = k
			"wichtel": mit_wichtel = k
			"notiz": mit_notiz = k
	pruefe(spinde.size() == 7 and mit_punkten != null and mit_wichtel != null and mit_notiz != null, "sieben Spinde zum Öffnen")
	if mit_punkten:
		vorher = b.konto.stand
		pruefe(mit_punkten.punkt.benutzen(sp) and mit_punkten.offen and b.konto.stand == vorher + mit_punkten.wert and not mit_punkten.punkt.benutzen(sp),
			"Spind mit Erspartem: einmal +%d Punkte" % mit_punkten.wert)
	if mit_wichtel:
		var w := mit_wichtel.wichtel
		var auf := PhysicsRayQueryParameters3D.create(w.global_position + mit_wichtel.global_basis.z * 1.5 + Vector3(0, 0.15, 0), w.global_position + Vector3(0, 0.15, 0), Waffe.MASKE_SCHUSS)
		await warte(0.1)
		t = raum.intersect_ray(auf)
		pruefe(not t.is_empty() and t.collider != w, "zu: der Spind schützt den Wichtel")
		mit_wichtel.oeffnen(sp)
		await warte(0.2)
		t = raum.intersect_ray(auf)
		pruefe(not t.is_empty() and t.collider == w, "offen: der Wichtel sitzt im Schussfeld")
		w.beschossen(w.global_position, Vector3(0, 0, -1), 30.0)
		pruefe(s.stand("wichtel") == 2, "auch der Wichtel im Spind zählt")
	if mit_notiz:
		pruefe(not mit_notiz.notiz.punkt.aktiv, "der Brief im Spind ist erst nach dem Öffnen zu lesen")
		mit_notiz.oeffnen(sp)
		pruefe(mit_notiz.notiz.punkt.benutzen(sp) and s.stand("notizen") == 1 and mit_notiz.notiz.gelesen, "Brief gelesen: zählt als Notiz")
		await process_frame
		pruefe(is_instance_valid(Notizblatt._offen), "das Blatt liegt auf dem Schirm")
		mit_notiz.notiz.lesen(sp)
		pruefe(s.stand("notizen") == 1, "zweimal lesen zählt einmal")
	# alle Notizen: Lohn
	vorher = b.konto.stand
	for n: Notiz in b.find_children("*", "Notiz", true, false):
		n.lesen(sp)
	pruefe(s.saetze.notizen.fertig and b.konto.stand == vorher + Leben.NOTIZEN_LOHN, "alle Notizen gelesen: +%d Punkte" % Leben.NOTIZEN_LOHN)
	if is_instance_valid(Notizblatt._offen):
		Notizblatt._offen.queue_free()
	# Dampffalle im Gang zum Labor
	var ventile := b.find_children("*", "Dampfventil", true, false)
	pruefe(ventile.size() == 2, "zwei Dampfventile")
	if ventile.size() > 0:
		var v := ventile[0] as Dampfventil
		b.konto.gutschrift(Dampfventil.PREIS)
		vorher = b.konto.stand
		var mitte := (v._a + v._b) / 2.0
		var im_dampf := _sucher(b, sp, mitte + Vector3(0, 0.05, 0))
		im_dampf.set_physics_process(false)
		var daneben := _sucher(b, sp, mitte + Vector3(0, 0.05, 4.0))
		daneben.set_physics_process(false)
		leben = im_dampf.leben
		pruefe(v.punkt.benutzen(sp) and v.laeuft() and b.konto.stand == vorher - Dampfventil.PREIS, "Handrad kostet %d Punkte, der Dampf strömt" % Dampfventil.PREIS)
		await warte(Dampfventil.TAKT * 2.5)
		pruefe(im_dampf.leben <= leben - Dampfventil.SCHADEN and daneben.leben == leben and v.verbrueht > 0, "Dampf verbrüht den Zombie im Gang, den daneben nicht")
		pruefe(v.punkt.hindernis(sp) == "Kessel baut Druck auf", "danach braucht der Kessel eine Pause")
		v.aktiv_bis = -1.0
		im_dampf.queue_free()
		daneben.queue_free()
	# Bildschirme: jedes Programm malt, Umschalten wechselt, ein Schuss zerschlägt
	var schirme := b.find_children("*", "Bildschirm", true, false)
	pruefe(schirme.size() >= 12 and schirme.filter(func(x: Bildschirm) -> bool: return BunkerPlan.bereich_von(x.global_position + x.global_basis.z) == BunkerPlan.FUNK).size() == 8,
		"Bildschirmwand in der Funkzentrale mit acht Schirmen (%d insgesamt)" % schirme.size())
	var schirm := schirme[0] as Bildschirm
	for programm: String in Bildschirm.PROGRAMME + ["ekg"]:
		schirm.programm = programm
		schirm.malen(1.3)
		schirm.malen(7.9)
	schirm.programm = Bildschirm.PROGRAMME[0]
	schirm.umschalten()
	pruefe(schirm.programm == Bildschirm.PROGRAMME[1], "Umschalten wechselt das Programm")
	var wechsel: Kaufpunkt = null
	for k in b.get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE):
		if k.text == "Sender wechseln":
			wechsel = k
	var funk: Array = schirme.filter(func(x: Bildschirm) -> bool: return BunkerPlan.bereich_von(x.global_position + x.global_basis.z) == BunkerPlan.FUNK)
	var davor: Array = funk.map(func(x: Bildschirm) -> String: return x.programm)
	pruefe("zahlen" in davor, "ein Schirm zeigt den Zahlensender")
	pruefe(wechsel != null and wechsel.benutzen(sp) and funk.all(func(x: Bildschirm) -> bool: return x.programm != davor[funk.find(x)]),
		"das Regiepult schaltet alle acht Schirme weiter")
	pruefe(Schiessding.melden(schirm.find_children("*", "StaticBody3D", true, false)[0], schirm.global_position, Vector3(0, 0, -1), 30.0) == 1 and schirm.kaputt,
		"ein Schuss zerschlägt den Bildschirm")
	schirm.malen(2.0)
	schirm.umschalten()
	pruefe(schirm.programm == Bildschirm.PROGRAMME[1], "ein kaputter Schirm schaltet nicht mehr")
	# Dosenautomat
	var automat := b.find_children("*", "Dosenautomat", true, false)[0] as Dosenautomat
	vorher = b.konto.stand
	var menge := b.get_tree().get_nodes_in_group(Schiessding.GRUPPE).size()
	pruefe(automat.punkt.benutzen(sp) and b.konto.stand == vorher - Dosenautomat.PREIS and automat.rest == Dosenautomat.VORRAT - 1
		and b.get_tree().get_nodes_in_group(Schiessding.GRUPPE).size() == menge + 1, "der Automat wirft für %d Punkte eine Dose aus" % Dosenautomat.PREIS)
	pruefe(sp.schub_bis > sp.tarnung.uhr and not automat.punkt.benutzen(sp) and b.konto.stand == vorher-Dosenautomat.PREIS, "kein Doppelkauf beim Sprintschub")
	sp.schub_bis = -1.0
	automat.rest = 0
	pruefe(automat.punkt.hindernis(sp) == "Automat ist leer", "irgendwann ist der Automat leer")
	# Zelle 4: aus der Ferne schlägt es gegen die Tür, aus der Nähe ist es still
	var tuer: Spuk = null
	for k: Spuk in b.get_tree().get_nodes_in_group(Spuk.GRUPPE):
		if k.art == "tuer":
			tuer = k
	pruefe(tuer != null, "Zellentür in der Isolierstation")
	if tuer:
		sp.global_position = tuer.global_position + tuer.global_basis.z * 1.2 + Vector3(0, 0.1, 0)
		sp.velocity = Vector3.ZERO
		tuer._naechstes = 0.0
		await warte(0.6)
		pruefe(tuer.ausgeloest == 0, "direkt vor der Zellentür ist es still")
		sp.global_position = tuer.global_position + tuer.global_basis.z * 6.0 + Vector3(0, 0.1, 0)
		await warte(0.6)
		pruefe(tuer.ausgeloest == 1, "aus ein paar Metern schlägt jemand von innen dagegen")
	# Hupe der Grubenlok im Lokschuppen
	var hupe: Kaufpunkt = null
	for k in b.get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE):
		if k.text == "Hupen":
			hupe = k
	pruefe(hupe != null and BunkerPlan.bereich_von(hupe.global_position) == BunkerPlan.EINGANG and hupe.benutzen(sp), "die Grubenlok im Lokschuppen hupt")
	sp.global_position = BunkerPlan.START
	sp.velocity = Vector3.ZERO
	await warte(0.1)
	b.regie.set_physics_process(true)


## Leitsystem: Linien laufen über freien Boden bis in ihren Bereich, Lagepläne hängen, die Geheimkammer steht nicht drauf.
## Dazu die Sackgassen der Kristallgrube: Alter Stollen und Krater haben je nur einen Zugang.
func teste_leitsystem(b: Bunker) -> void:
	var zeichen := b.get_tree().get_nodes_in_group(&"zechenweg")
	pruefe(zeichen.size() == 28, "14 doppelseitige Gangtafeln")
	for g: Array in Zeche.WEGE:
		var r := BunkerPlan.raum(g[0])
		var achse := Vector3.BACK if g[1] else Vector3.RIGHT
		for i in 2:
			var blick := achse if i == 0 else -achse
			var gefunden := false
			for schild: Label3D in zeichen:
				var p := schild.global_position
				if (r.rechteck as Rect2).has_point(Vector2(p.x,p.z)) and schild.global_basis.z.dot(blick)>0.99 and schild.text.begins_with(Leitsystem.name_von(g[2+i])) and p.y-r.y>2.3:
					gefunden = true
			pruefe(gefunden,"%s Richtung %d beschriftet" % [g[0],i])
	var karte := b.get_world_3d().navigation_map
	for bereich in BunkerPlan.NAMEN.size():
		if BunkerPlan.etage_des_bereichs(bereich) < BunkerPlan.CHEFETAGE:
			pruefe(Leitsystem.FARBEN.has(bereich), "%s hat eine Leitfarbe" % BunkerPlan.NAMEN[bereich])
	for l: Dictionary in Leitsystem.LINIEN:
		var y: float = int(l.etage) * BunkerPlan.ETAGE_HOEHE
		var weg: Array = l.weg
		var name: String = BunkerPlan.NAMEN[l.bereich]
		var ende := Vector3(weg[-2], y + 0.5, weg[-1])
		pruefe(BunkerPlan.bereich_von(ende) == l.bereich, "Leitlinie %s endet in ihrem Bereich" % name)
		var weit := 0.0
		for i in range(0, weg.size() - 2, 2):
			var von := Vector3(weg[i], y, weg[i + 1])
			var bis := Vector3(weg[i + 2], y, weg[i + 3])
			pruefe(is_equal_approx(von.x, bis.x) or is_equal_approx(von.z, bis.z), "Leitlinie %s läuft rechtwinklig" % name)
			for k in int(von.distance_to(bis) / 0.5) + 1:
				var p := von.move_toward(bis, k * 0.5)
				var nah := NavigationServer3D.map_get_closest_point(karte, p)
				weit = maxf(weit, Vector2(nah.x - p.x, nah.z - p.z).length())
		# an geschlossenen Schotten fehlt dem Netz ein knapper Meter, ein Regal oder Tisch wäre weiter weg
		pruefe(weit < 0.95, "Leitlinie %s läuft über freien Boden (%.2f m neben dem Netz)" % [name, weit])
	var plaene := b.get_tree().get_nodes_in_group(Leitsystem.GRUPPE_PLAENE)
	pruefe(plaene.size() == Leitsystem.PLAENE.size(), "%d Lagepläne hängen" % Leitsystem.PLAENE.size())
	for p: Node3D in plaene:
		pruefe(BunkerPlan.bereich_von(p.global_position + p.global_basis.z * 0.6 - Vector3(0, 1.0, 0)) >= 0, "Lageplan hängt in einem Raum")
	var bild := Leitsystem.karte_malen(0)
	var g := Leitsystem.grenze_der_etage(0)
	var leer := bild.get_pixel(1, 1)
	var kammer: Vector2 = ((BunkerPlan.raum("geheimkammer").rechteck as Rect2).get_center() + Vector2(-3.0, -3.0) - g.position) * Leitsystem.PLAN_PIXEL
	var lager: Vector2 = ((BunkerPlan.raum("brecherhalle").rechteck as Rect2).get_center() - g.position) * Leitsystem.PLAN_PIXEL
	pruefe(bild.get_pixelv(Vector2i(kammer)) == leer and bild.get_pixelv(Vector2i(lager)) != leer, "Lageplan zeigt die Brecherhalle, aber nicht die Geheimkammer")
	# Sackgassen: In den Alten Stollen kommt man nur durch das Lazarett, in den Krater zu Fuß nur vom Stimmlabor
	var zugaenge := BunkerPlan.SCHOTTE.filter(func(s: Dictionary) -> bool: return s.von == BunkerPlan.STOLLEN or s.nach == BunkerPlan.STOLLEN)
	pruefe(zugaenge.size() == 1 and zugaenge[0].von == BunkerPlan.LAZARETT, "in den Alten Stollen führt nur das Schott vom Lazarett")
	zugaenge = BunkerPlan.SCHOTTE.filter(func(s: Dictionary) -> bool: return s.von == BunkerPlan.KRATER or s.nach == BunkerPlan.KRATER)
	pruefe(zugaenge.size() == 1 and zugaenge[0].von == BunkerPlan.STIMMLABOR, "in den Krater führt zu Fuß nur das Schott vom Stimmlabor")


## Fundstücke: liegen erreichbar in den Räumen, kosten nichts, geben Aufsatz, Modul oder Kern genau einmal.
## Schreckmomente: vier Stellen unten, jede lässt sich auslösen, ohne dass etwas hängen bleibt.
func teste_spuk(b: Bunker) -> void:
	var stellen := b.get_tree().get_nodes_in_group(Spuk.GRUPPE)
	pruefe(stellen.size() >= 4, "es gibt Schreckmomente in der unteren Etage (%d)" % stellen.size())
	for s: Spuk in stellen:
		var vorher := s.ausgeloest
		s.ausloesen()
		pruefe(s.ausgeloest == vorher + 1, "Schreckmoment „%s“ löst aus" % s.art)
	await warte(3.5)   # bis Lichtausfall und Nachklang vorbei sind


## Die Zeche (mittlere Etage) und der Anzugraum: Glas springt, Panzerglas hält eine Weile, Granaten sprengen Scheiben,
## jeder Raum der Zeche ist begehbar und jeder Kaufpunkt dort erreichbar.
func teste_zeche(b: Bunker) -> void:
	var karte := b.get_world_3d().navigation_map
	var scheiben := b.get_tree().get_nodes_in_group(Scheibe.GRUPPE)
	var je_etage := [0, 0, 0]
	var draussen := ""
	for s: Scheibe in scheiben:
		je_etage[BunkerPlan.etage_von(s.global_position.y)] += 1
		if BunkerPlan.bereich_von(s.global_position) < 0:
			draussen += " (%.1f, %.1f, %.1f)" % [s.global_position.x, s.global_position.y, s.global_position.z]
	pruefe(je_etage[1] >= 30 and je_etage[0] >= 1 and je_etage[2] >= 3, "Scheiben zum Zerschießen: Zeche, Stimmlabor, Privatlabor (%s)" % [je_etage])
	pruefe(draussen.is_empty(), "alle Scheiben stehen in Räumen (%s)" % draussen)
	var klar: Scheibe = null
	var panzer: Scheibe = null
	for s: Scheibe in scheiben:
		if BunkerPlan.etage_von(s.global_position.y) == 1:
			if s.art == "klar" and klar == null:
				klar = s
			elif s.art == "panzer" and panzer == null:
				panzer = s
	pruefe(klar != null and panzer != null, "in der Zeche gibt es Glas und Panzerglas")
	if klar == null or panzer == null:
		return
	var n := klar.global_basis.z
	pruefe(Schiessding.melden(klar, klar.global_position, -n, 30.0) == 2 and klar.kaputt, "ein Schuss zerschlägt die Scheibe, die Kugel fliegt weiter")
	await physics_frame
	await physics_frame
	pruefe(klar._form.disabled and klar._sperre.disabled, "durch die leere Scheibe kann man steigen")
	pruefe(Schiessding.melden(klar, klar.global_position, -n, 30.0) == 2, "eine kaputte Scheibe hält nichts mehr auf")
	pruefe(Schiessding.melden(panzer, panzer.global_position, -panzer.global_basis.z, 30.0) == 1 and not panzer.kaputt and panzer.treffer == 1,
		"Panzerglas hält den ersten Schuss und bekommt einen Sprung")
	for i in Scheibe.TREFFER_PANZER - 1:
		Schiessding.melden(panzer, panzer.global_position, -panzer.global_basis.z, 30.0)
	pruefe(panzer.kaputt, "nach %d Treffern bricht auch Panzerglas" % Scheibe.TREFFER_PANZER)
	var heil: Scheibe = null
	for s: Scheibe in scheiben:
		if not s.kaputt and BunkerPlan.etage_von(s.global_position.y) == 1:
			heil = s
	if heil:
		Scheibe.druck(b.get_tree(), heil.global_position + heil.global_basis.z * 1.5, 2.0)
		pruefe(heil.kaputt, "eine Granate sprengt die Scheiben im Umkreis")
	# Begehbar: in jedem Raum der Zeche liegt der größte Teil eines 2-m-Rasters auf dem Netz
	for raum: Dictionary in BunkerPlan.RAEUME:
		if int(raum.etage) != 1 or raum.get("gang", false):
			continue
		var r: Rect2 = (raum.rechteck as Rect2).grow(-1.2)
		var gesamt := 0
		var frei := 0
		var x := r.position.x
		while x <= r.end.x:
			var z := r.position.y
			while z <= r.end.y:
				var p := Vector3(x, raum.y, z)
				var nah := NavigationServer3D.map_get_closest_point(karte, p)
				gesamt += 1
				if Vector2(nah.x - p.x, nah.z - p.z).length() < 0.4 and absf(nah.y - p.y) < 1.0:
					frei += 1
				z += 2.0
			x += 2.0
		pruefe(frei >= gesamt * 0.55, "%s ist begehbar (%d von %d Rasterpunkten frei)" % [raum.name, frei, gesamt])
	for k: Kaufpunkt in b.get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE):
		var ort := k.global_position
		if BunkerPlan.etage_von(ort.y) != 1 or ort.y > Werk.KANAL_Y - 1.0:
			continue   # im Wetterkanal: dorthin kommt man über die Leiter
		var markt := BunkerPlan.raum("markt")
		var im_markt: bool = b.nebenraeume._im_markt(ort)   # Halle, Tresorgang und Spielsaal liegen gleich hoch
		var boden := Vector3(ort.x, markt.y if im_markt else BunkerPlan.ETAGE_HOEHE, ort.z)
		var nah := NavigationServer3D.map_get_closest_point(karte, boden)
		pruefe(Vector2(nah.x - boden.x, nah.z - boden.z).length() < 1.4 and absf(nah.y - boden.y) < 1.0, "Kaufpunkt „%s“ in der Zeche ist erreichbar (%s, %.2f m)" % [k.text, ort, Vector2(nah.x - boden.x, nah.z - boden.z).length()])
	# Anzugraum: eigener Raum hinter der Rüstkammer, durch die Dekon-Schleuse erreichbar
	var kammer: Rect2 = BunkerPlan.raum("anzugraum").rechteck
	var gang: Rect2 = BunkerPlan.raum("gang_anzugraum").rechteck
	pruefe(BunkerPlan.bereich_von(Vector3(kammer.get_center().x, 0.5, kammer.get_center().y)) == BunkerPlan.WERKSTATT, "der Anzugraum gehört zur Rüstkammer")
	var vor_station := Vector2(kammer.get_center().x, kammer.position.y + 2.0)
	for p: Vector2 in [gang.get_center(), kammer.get_center() + Vector2(0, 1.5), vor_station]:
		var nah := NavigationServer3D.map_get_closest_point(karte, Vector3(p.x, 0, p.y))
		pruefe(Vector2(nah.x - p.x, nah.z - p.y).length() < 0.6 and absf(nah.y) < 1.0, "im Anzugraum kann man laufen (%s)" % p)
	var start := NavigationServer3D.map_get_closest_point(karte, BunkerPlan.strecken(Vector3(-4, 0, -9)))
	var ziel := NavigationServer3D.map_get_closest_point(karte, Vector3(vor_station.x, 0, vor_station.y))
	var weg := NavigationServer3D.map_get_path(karte, start, ziel, true)
	pruefe(weg.size() >= 2 and weg[weg.size() - 1].distance_to(ziel) < 0.6, "von der Rüstkammer führt ein Weg vor die Anzugstation")
	await warte(0.05)


## Mechaniken der Zeche (werk/): Grubenwarte steuert die Grube, Wachanlage im Werkschutz, Wetterkanal.
func teste_werk(b: Bunker) -> void:
	var sp := b.spieler
	var strom := b.licht.strom
	b.licht.strom = true
	var kills_vorher: int = b.regie.statistik.kills   # Schlagwetter und Selbstschuss töten hier; die Statistik am Ende zählt nur den Kill aus teste_welle
	var gs: Grubensteuerung = b.anker.get("grubensteuerung")
	var wa: Wachanlage = b.anker.get("wachanlage")
	var wk: Wetterkanal = b.anker.get("wetterkanal")
	pruefe(gs != null and wa != null and wk != null, "Grubensteuerung, Wachanlage und Wetterkanal stehen")
	if gs == null or wa == null or wk == null:
		return
	# Grubenwarte: Wahlschalter, Lampen zählen Zombies, Wettertüren bremsen, Schlagwetter sprengt
	sp.global_position = Vector3(28.6, BunkerPlan.ETAGE_HOEHE + 0.05, -12.2)
	sp.reset_physics_interpolation()
	await warte(0.2)
	pruefe(gs.wahlschalter.hindernis(sp) == "" and gs.wettertueren.kosten == Werk.WETTERTUER_PREIS, "an der Warte kann man schalten")
	gs.waehlen(6)
	gs._waehlen()
	pruefe(gs.wahl == 7 and gs.wahlschalter.text.contains("Kaue"), "der Wahlschalter rastet auf die Kaue")
	var unten := gs._station_ort(7)
	var z := _gleis_zombie(b, unten + Vector3(0, 0.05, 0), 60.0)
	await warte(0.7)
	pruefe(gs.zombies_in(7).has(z) and gs._anzahl[7] >= 1, "das Grubenbild zählt den Zombie in der Kaue")
	pruefe(gs.tueren(7) >= 1 and is_equal_approx(z.bremse, Werk.WETTERTUER_BREMSE), "Wettertüren zu: der Zombie wird langsam")
	sp.tarnung.uhr += Werk.WETTERTUER_DAUER + 1.0
	await warte(0.1)
	pruefe(is_equal_approx(z.bremse, 1.0) and gs.gebremst.is_empty(), "nach %d s gehen die Wettertüren wieder auf" % Werk.WETTERTUER_DAUER)
	var welle := b.regie.welle
	gs.zuenden(7)
	pruefe(gs.zuendet and gs.hindernis(true) == "Die Zündung läuft", "nach der Warnung läuft die Zündung")
	pruefe(await warte_bis(func() -> bool: return not gs.zuendet, Werk.SCHLAG_ZUENDEN + 2.0), "das Schlagwetter zündet")
	pruefe(z.ist_tot() or not is_instance_valid(z), "das Schlagwetter tötet den Zombie in der Station")
	pruefe(gs.hindernis(true) == "Erst in der nächsten Welle wieder" or b.regie.welle != welle, "Schlagwetter einmal je Welle")
	gs.letzte_welle = -1
	b.licht.strom = false
	pruefe(gs.hindernis(false) == "Die Warte hat keinen Strom" and wa.hindernis() == "Die Anlage hat keinen Strom", "ohne Strom schweigen Warte und Wachanlage")
	b.licht.strom = true
	# Wachanlage: Alarm, die Köpfe klappen herunter und schießen den Zombie im Werkschutz, ohne Punkte
	sp.global_position = Vector3(19.0, BunkerPlan.ETAGE_HOEHE + 0.05, -24.0)
	sp.reset_physics_interpolation()
	await warte(0.3)
	pruefe(wa.hindernis() == "" and wa.koepfe.size() == 2 and wa.alarm.kosten == Werk.ALARM_PREIS, "der Alarmkasten in der Wache ist bereit")
	var ziel := _gleis_zombie(b, Vector3(26.0, BunkerPlan.ETAGE_HOEHE + 0.05, -36.0), 60.0)
	var verdient := b.konto.verdient
	wa.ausloesen()
	pruefe(wa.scharf and wa.alarm.hindernis(sp) == "Die Anlage schießt schon", "Alarm: die Anlage ist scharf")
	pruefe(await warte_bis(func() -> bool: return not is_instance_valid(ziel) or ziel.ist_tot(), 8.0), "die Selbstschussanlage erschießt den Zombie im Werkschutz")
	pruefe(b.konto.verdient == verdient, "Treffer der Anlage bringen keine Punkte (%d)" % (b.konto.verdient - verdient))
	sp.tarnung.uhr += Werk.ALARM_DAUER + 1.0
	await warte(0.1)
	pruefe(not wa.scharf and wa.alarm.hindernis(sp) == "Erst in der nächsten Welle wieder", "nach %d s ist Schluss bis zur nächsten Welle" % Werk.ALARM_DAUER)
	wa.letzte_welle = -1
	await _teste_wasserwerfer(b)
	await _teste_schiessbahn(b)
	# Wetterkanal: Leiter in der Fernmeldezentrale hoch, unsichtbar kriechen, über der Grubenwarte hinab
	var a: Dictionary = Werk.KANAL_AUSSTIEGE[1]
	sp.global_position = Wetterkanal.leiter_ort(1, 0.0) + Vector3(a.wand.x, 0.05, a.wand.y) * 0.5
	sp.reset_physics_interpolation()
	await warte(0.2)
	pruefe(wk.einstiege[1].hindernis(sp) == "", "an der Leiter kann man einsteigen")
	wk.einsteigen(sp, 1)
	pruefe(await warte_bis(func() -> bool: return sp.platz == wk.platz and not wk.wechselt, 8.0), "die Leiter hinauf in den Kanal")
	pruefe(absf(sp.global_position.y - Werk.KANAL_Y) < 0.1 and wk.platz.verbirgt, "der Spieler liegt im Kanal")
	sp.tarnung_messen()
	pruefe(sp.tarnung.sichtbarkeit == 0.0, "im Kanal sehen ihn die Zombies nicht")
	pruefe(wk.einstiege[0].hindernis(sp) == "Im Wetterkanal ist schon einer" and wk.luken[2].hindernis(sp) == "", "Kanal besetzt, Ausstieg möglich")
	pruefe(BunkerPlan.etage_von(sp.global_position.y) == 1, "im Kanal bleibt man auf der Etage der Zeche")
	wk.s = wk.ausstieg_s[2]
	wk.aussteigen(sp, 2)
	pruefe(await warte_bis(func() -> bool: return sp.platz == null and not wk.wechselt, 8.0), "über der Grubenwarte wieder hinab")
	pruefe(absf(sp.global_position.y - BunkerPlan.ETAGE_HOEHE) < 0.3 and BunkerPlan.bereich_nahe(sp.global_position) == BunkerPlan.LEITSTAND,
		"der Spieler steht in der Grubenwarte (%s)" % sp.global_position)
	pruefe(wk.platz.frei() and not wk.platz.verbirgt and wk.luken[2].hindernis(sp) == "-", "der Kanal ist wieder frei")
	await warte(0.3)
	sp.tarnung_messen()
	pruefe(sp.tarnung.sichtbarkeit > 0.0, "draußen sieht man ihn wieder")
	b.licht.strom = strom
	b.regie.statistik.kills = kills_vorher


## Einzeln: … -- nur=wasserwerfer_allein (lädt den Bunker, stellt den Spieler in den Werkschutz).
func teste_wasserwerfer_allein() -> void:
	Steuerung.frei = false
	change_scene_to_file("res://maps/bunker/bunker.tscn")
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	var b := current_scene as Bunker
	await warte_bis(b.navigation_bereit, 60.0)
	b.regie.set_physics_process(false)
	b.licht.strom_an()
	b.spieler.global_position = Vector3(30.0, BunkerPlan.ETAGE_HOEHE + 0.05, -36.0)
	b.spieler.reset_physics_interpolation()
	await warte(3.0)
	await _teste_wasserwerfer(b)


## Einzeln: … -- nur=schiessbahn_allein (lädt den Bunker im Wellenmodus, stellt den Spieler an den Schützenstand).
func teste_schiessbahn_allein() -> void:
	Steuerung.frei = false
	Steuerung.modus = Steuerung.WELLEN
	change_scene_to_file("res://maps/bunker/bunker.tscn")
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	var b := current_scene as Bunker
	await warte_bis(b.navigation_bereit, 60.0)
	b.regie.set_physics_process(false)
	b.licht.strom_an()
	b.spieler.global_position = Vector3(48.0, BunkerPlan.ETAGE_HOEHE + 0.05, -36.0)
	b.spieler.reset_physics_interpolation()
	await warte(3.0)
	await _teste_schiessbahn(b)


## Die erste Scheibe der Schießbahn, die gerade als art oben steht (oder null).
func _bahn_oben(sb: Schiessbahn, art: String) -> Klappscheibe:
	for s in sb.scheiben:
		if s.oben and s.art == art:
			return s
	return null


## Schießbahn in der Waffenkammer (werk/schiessbahn.gd, aus teste_werk): Strom, Start für Punkte, Countdown, Scheiben
## klappen hoch, vom Stand frei zu treffen, Kopf zählt mehr, Kumpel kostet, Ende mit Lohn (je Welle höchstens zwei
## Rohkristalle) und Bestenliste.
func _teste_schiessbahn(b: Bunker) -> void:
	var sp := b.spieler
	var sb: Schiessbahn = b.anker.get("schiessbahn")
	pruefe(sb != null and sb.scheiben.size() == Werk.BAHN_SCHEIBEN and BunkerPlan.bereich_von(sb.start.global_position) == BunkerPlan.WAFFENKAMMER,
		"die Schießbahn steht in der Waffenkammer (%d Scheiben)" % (sb.scheiben.size() if sb else 0))
	if sb == null:
		return
	var regie_lief := b.regie.is_physics_processing()
	b.regie.set_physics_process(false)
	var ort_vorher := sp.global_position
	var vor_pult := Vector3(sb.start.global_position.x - 0.5, BunkerPlan.ETAGE_HOEHE + 0.05, sb.start.global_position.z)
	_spieler_hin(sp, vor_pult, 1.0, false)
	await warte(0.3)
	pruefe(sb.scheiben.all(func(s: Klappscheibe) -> bool: return not s.oben) and not sb.laeuft(), "alle Scheiben liegen, die Bahn steht")
	b.licht.strom = false
	pruefe(sb.start.hindernis(sp) == "Die Schießbahn hat keinen Strom", "ohne Strom startet die Schießbahn nicht")
	b.licht.strom = true
	b.konto.gutschrift(Werk.BAHN_PREIS)
	var konto := b.konto.stand
	sb.wurf_fest = 11
	pruefe(sb.start.hindernis(sp) == "" and sb.start.benutzen(sp) and b.konto.stand == konto - Werk.BAHN_PREIS and sb.laeuft(),
		"für %d Punkte startet die Bahn" % Werk.BAHN_PREIS)
	pruefe(sb.start.hindernis(sp) == "Die Bahn läuft", "solange sie läuft, startet keiner eine zweite")
	pruefe(await warte_bis(func() -> bool: return sb.zustand == Schiessbahn.LAEUFT, Werk.BAHN_VORLAUF + 1.0), "nach dem Countdown geht es los")
	pruefe(await warte_bis(func() -> bool: return _bahn_oben(sb, "zombie") != null, 4.0), "eine Zombie-Scheibe klappt hoch")
	await warte(0.15)
	var s := _bahn_oben(sb, "zombie")
	if s != null:
		var auge := Vector3(sb.start.global_position.x - 0.3, BunkerPlan.ETAGE_HOEHE + 1.6, s.global_position.z)
		var kopf := s.to_global(Vector3(0, Klappscheibe.ACHSE + 1.15, 0))
		var abfrage := PhysicsRayQueryParameters3D.create(auge, auge + (kopf - auge) * 1.5, Waffe.MASKE_SCHUSS, [sp.get_rid()])
		abfrage.collide_with_areas = true
		var treffer := b.get_world_3d().direct_space_state.intersect_ray(abfrage)
		pruefe(not treffer.is_empty() and treffer.collider == s, "vom Stand trifft man den Kopf der Scheibe %d frei (%s)" % [s.nummer, treffer.get("collider")])
		var vorher := sb.punkte
		Schiessding.melden(s, treffer.get("position", kopf), (kopf - auge).normalized(), 30.0)
		pruefe(sb.punkte >= vorher + Werk.BAHN_KOPF and sb.kopftreffer == 1 and not s.oben, "Kopftreffer: %d Punkte, die Scheibe kippt" % (sb.punkte - vorher))
		Schiessding.melden(s, kopf, Vector3.RIGHT, 30.0)
		pruefe(sb.treffer == 1, "eine liegende Scheibe zählt nicht")
	var frei: Klappscheibe = null
	for x in sb.scheiben:
		if not x.oben:
			frei = x
	frei.hoch("kumpel", 3.0)
	var vorher_k := sb.punkte
	Schiessding.melden(frei, frei.to_global(Vector3(0, Klappscheibe.ACHSE + 0.5, 0)), Vector3.RIGHT, 30.0)
	pruefe(sb.punkte == maxi(vorher_k + Werk.BAHN_KUMPEL, 0) and sb.treffer == 1, "ein getroffener Kumpel kostet %d" % -Werk.BAHN_KUMPEL)
	# Ende: Gold bringt zwei Rohkristalle, ein zweites Gold in derselben Welle nichts mehr
	var lohn := [-1]
	sb.beendet.connect(func(_p: int, l: int) -> void: lohn[0] = l)
	sb.punkte = Werk.BAHN_GOLD + 5
	sb.zeit = Werk.BAHN_DAUER - 0.05
	pruefe(await warte_bis(func() -> bool: return not sb.laeuft(), 1.0), "nach %d s läutet die Glocke" % int(Werk.BAHN_DAUER))
	var mit_schicht := b.schicht != null
	pruefe(lohn[0] == (2 if mit_schicht else 0) and sb.scheiben.all(func(x: Klappscheibe) -> bool: return not x.oben),
		"Gold: %d Rohkristalle, alle Scheiben liegen" % lohn[0])
	pruefe(sb.liste.size() == 1 and int(sb.liste[0].punkte) == Werk.BAHN_GOLD + 5 and str(Werk.BAHN_GOLD + 5) in sb._zeilen[0].text,
		"das Ergebnis steht auf der Bestenliste")
	sb.starten()
	sb.zeit = 0.0
	await warte(0.1)
	sb.zeit = Werk.BAHN_DAUER - 0.05
	sb.punkte = Werk.BAHN_GOLD + 50
	await warte_bis(func() -> bool: return not sb.laeuft(), 1.0)
	pruefe(lohn[0] == 0 and int(sb.liste[0].punkte) == Werk.BAHN_GOLD + 50, "in derselben Welle gibt es keinen Lohn mehr, der Bestwert steigt")
	for k in b.get_children():
		if k is Rohkristall:
			k.queue_free()
	sb.abbrechen()
	_spieler_hin(sp, ort_vorher, 1.0, false)
	await warte(0.1)
	b.regie.set_physics_process(regie_lief)


## Wasserwerfer im Werkschutz (werk/wasserwerfer.gd, aus teste_werk): aufsteigen, spritzen, Zombie zurückdrücken,
## aus der Nähe ohne Punkte verletzen, Tank leer, für Punkte füllen, ohne Strom still, absteigen.
func _teste_wasserwerfer(b: Bunker) -> void:
	var sp := b.spieler
	var ww: Wasserwerfer = b.anker.get("wasserwerfer")
	pruefe(ww != null and is_equal_approx(ww.tank, Werk.WASSER_START), "der Wasserwerfer steht, der Tank ist zum Teil voll")
	if ww == null:
		return
	var regie_lief := b.regie.is_physics_processing()
	b.regie.set_physics_process(false)   # keine neue Welle, solange der Test läuft (Statistik am Ende zählt Welle 1)
	var stand := ww.platz.global_position - ww.platz.global_basis * Wasserwerfer.PLATZ
	_spieler_hin(sp, ww.platz.global_transform * Vector3(0.6, -0.75, -1.5), 1.0, false)
	await warte(0.2)
	pruefe(ww.bedienung.hindernis(sp) == "", "an der Treppe kann man aufsteigen")
	ww.bedienung.benutzen(sp)
	pruefe(sp.platz == ww.platz and ww.bediener() == sp, "der Spieler steht am Wasserwerfer")
	sp._blick = Vector2(90.0, -8.0)   # nach Westen auf die Tür zur Lohnhalle
	await warte(0.4)
	pruefe(sp.waffe.ruht and ww.bedienung.hindernis(sp) == "-", "die eigene Waffe ruht, oben gibt es keinen zweiten Aufstieg")
	pruefe(absf(wrapf(ww.dreh.global_rotation.y - deg_to_rad(-90.0), -PI, PI)) < 0.15, "das Rohr folgt dem Blick nach Westen")
	var duese := ww.rohr.global_transform * Wasserwerfer.DUESE
	var fern := _gleis_zombie(b, Vector3(duese.x - 6.5, BunkerPlan.ETAGE_HOEHE + 0.05, duese.z), 500.0)
	var nah := _gleis_zombie(b, Vector3(duese.x - 2.5, BunkerPlan.ETAGE_HOEHE + 0.05, duese.z + 0.3), 500.0)
	fern.set_physics_process(true)
	nah.set_physics_process(true)
	var x_vorher := fern.global_position.x
	var verdient := b.konto.verdient
	var tank := ww.tank
	ww.druecken = true
	await warte(0.3)
	pruefe(ww.spritzen and ww.hindernis() == "", "Abzug: der Wasserwerfer spritzt")
	pruefe(await warte_bis(func() -> bool: return is_instance_valid(fern) and fern.global_position.x < x_vorher - 1.5, 2.0),
		"der Strahl drückt den Zombie zurück (%.1f m)" % (x_vorher - fern.global_position.x if is_instance_valid(fern) else 0.0))
	pruefe(ww.tank < tank, "der Tank leert sich (%.0f %%)" % (ww.tank * 100.0))
	pruefe(not is_instance_valid(nah) or nah.ist_tot() or nah.leben < 500.0, "aus der Nähe tut der Strahl weh")
	pruefe(b.konto.verdient == verdient, "Treffer des Wasserwerfers bringen keine Punkte")
	ww.tank = 0.01
	pruefe(await warte_bis(func() -> bool: return not ww.spritzen, 1.0) and ww.hindernis() == "Der Tank ist leer", "leer: der Strahl hört auf")
	ww.druecken = false
	b.konto.gutschrift(Werk.WASSER_PREIS)
	var stand_konto := b.konto.stand
	pruefe(ww.fuellen.hindernis(sp) == "" and ww.fuellen.benutzen(sp), "am Tank kann man füllen")
	pruefe(is_equal_approx(ww.tank, 1.0) and b.konto.stand == stand_konto - Werk.WASSER_PREIS, "voll für %d Punkte" % Werk.WASSER_PREIS)
	pruefe(ww.fuellen.hindernis(sp) == "Der Tank ist voll", "ein voller Tank lässt sich nicht füllen")
	b.licht.strom = false
	pruefe(ww.hindernis() == "Die Pumpe hat keinen Strom", "ohne Strom spritzt er nicht")
	b.licht.strom = true
	ww.absteigen()
	pruefe(sp.platz == null and ww.platz.frei() and not sp.waffe.ruht, "abgestiegen: die Waffe ist wieder frei")
	pruefe(sp.global_position.distance_to(stand) < 3.5 and sp.global_position.y < BunkerPlan.ETAGE_HOEHE + 0.5,
		"der Spieler steht am Fuß der Treppe (%s)" % sp.global_position)
	for z in [fern, nah]:
		if is_instance_valid(z):
			z.queue_free()
	ww.tank = Werk.WASSER_START
	await warte(0.1)
	b.regie.set_physics_process(regie_lief)


## Verwaltungs-Grusel der Zeche (grusel/zechengrusel.gd): Telefone, Durchsage, Fernschreiber, Kamera.
func teste_verwaltung(b: Bunker) -> void:
	var sp := b.spieler
	var v := b.verwaltung
	pruefe(v != null and v.telefone.size() == Zeche.VERWALTUNG.size() and v.fernschreiber != null and v.kameras.size() >= 3,
		"die Zeche hat Telefone (%d), den Fernschreiber und Kameraschirme (%d)" % [v.telefone.size() if v else 0, v.kameras.size() if v else 0])
	pruefe(b.anker.get("lautsprecher", []).size() >= 8, "Lautsprecher der Werksdurchsage hängen")
	if v == null or v.telefone.is_empty() or v.fernschreiber == null or v.kameras.is_empty():
		return
	# das Klingeln lockt: Zombies der laufenden Welle dürfen den Spieler hier nicht erwischen, und es kommen keine neuen
	var schaden_vorher := {}
	for z in b.regie.lebend:
		if is_instance_valid(z):
			schaden_vorher[z.get_instance_id()] = z.schaden
			z.schaden = 0.0
	var spawnen_vorher := b.regie.zu_spawnen
	b.regie.zu_spawnen = 0
	b.regie.set_physics_process(false)   # auch keine neue Welle, solange der Test läuft
	Engine.time_scale = 4.0
	# Telefon in der Lohnhalle: klingelt, man hebt ab, hört die Werksleitung und bekommt Punkte
	var tel: Telefon = v.telefone.filter(func(t: Telefon) -> bool: return t.raum == "lohnhalle")[0]
	_spieler_hin(sp, tel.vorne(1.6), 1.0, false)
	await warte(0.3)
	pruefe(tel.punkt.hindernis(sp) == "-", "ein stilles Telefon kann man nicht abheben")
	tel.klingeln()
	pruefe(tel.klingelt and tel.punkt.hindernis(sp) == "", "es klingelt: Abheben geht")
	var verdient := b.konto.verdient
	tel.punkt.benutzen(sp)
	pruefe(tel.am_ohr and not tel.klingelt and v.spricht, "abgehoben: der Hörer ist am Ohr, der Anrufer spricht")
	var erste := Sprache.t(String(Verwaltung.ANRUFE[0].zeilen[0]))
	pruefe(await warte_bis(func() -> bool: return v.untertitel_text().contains(erste), 3.0), "unten läuft der Anruf als Untertitel (%s)" % v.untertitel_text())
	pruefe(await warte_bis(func() -> bool: return not v.spricht, 40.0), "der Anruf ist zu Ende")
	pruefe(v.gehoert == 1 and not tel.am_ohr and b.konto.verdient >= verdient + Verwaltung.ANRUF_PUNKTE,
		"aufgelegt: erster Anruf gehört, %d Punkte" % Verwaltung.ANRUF_PUNKTE)
	tel.klingeln(0.6)
	pruefe(await warte_bis(func() -> bool: return not tel.klingelt, 3.0) and v.verpasst == 1, "wer nicht abhebt, verpasst den Anruf")
	var fern: Telefon = v.telefon_nahe(sp.global_position, 0.0, 6.0)
	pruefe(fern == tel, "der Betriebsführer findet das Telefon in der Nähe")
	# Durchsage: Gong und Text
	var text := v.durchsage("ruhe")
	pruefe(Verwaltung.DURCHSAGEN.ruhe.has(text) and await warte_bis(func() -> bool: return v.untertitel_text().contains(Sprache.t(text)), 2.0),
		"Durchsage aus den Lautsprechern (%s)" % text)
	await warte_bis(func() -> bool: return not v.spricht, 12.0)
	# Fernschreiber: druckt, man liest, das nächste kommt erst danach
	var fs := v.fernschreiber
	_spieler_hin(sp, fs.global_position + Vector3(0, 0.05, 1.3), 1.0, false)
	await warte(0.3)
	fs.drucken(v.fs_gelesen)
	pruefe(fs.druckt and fs.punkt.hindernis(sp) == "-", "der Fernschreiber rattert")
	pruefe(await warte_bis(func() -> bool: return fs.punkt.hindernis(sp) == "", Verwaltung.DRUCKEN + 2.0), "… dann kann man das Fernschreiben lesen")
	fs.punkt.benutzen(sp)
	pruefe(v.fs_gelesen == 1 and not fs.ungelesen, "gelesen: das erste Fernschreiben")
	for blatt in b.find_children("*", "Notizblatt", false, false):
		blatt.queue_free()
	# Kamera: wer hinsieht, sieht sich – und die Gestalt dahinter; wer wegsieht, sieht kein Signal
	var schirm: Bildschirm = v.kameras[0]
	var vor := schirm.global_position + schirm.global_basis.z * 2.4
	_spieler_hin(sp, Vector3(vor.x, BunkerPlan.ETAGE_HOEHE + 0.05, vor.z), 1.0, false)
	var zu := schirm.global_position - sp.global_position
	sp._blick = Vector2(rad_to_deg(atan2(-zu.x, -zu.z)), 0.0)
	await warte(0.3)
	pruefe(v.schirm_im_blick(sp) == schirm, "der Spieler sieht auf den Kameraschirm")
	v.kamera_starten(schirm)
	pruefe(schirm.programm == "wache" and schirm.wache_gestalt == 0.0, "die Kamera zeigt den Raum, in dem er steht")
	pruefe(await warte_bis(func() -> bool: return schirm.wache_gestalt >= 1.0, Verwaltung.KAMERA_NAHT + 2.0), "die Gestalt kommt näher, bis sie hinter ihm steht")
	pruefe(await warte_bis(func() -> bool: return v.kamera.is_empty(), 5.0) and schirm.programm == "kamera", "danach zeigt der Schirm wieder das Lager")
	v.kamera_starten(schirm)
	sp._blick = Vector2(rad_to_deg(atan2(zu.x, zu.z)), 0.0)
	pruefe(await warte_bis(func() -> bool: return schirm.wache_aus, 1.0), "dreht er sich um: kein Signal")
	await warte_bis(func() -> bool: return v.kamera.is_empty(), 4.0)
	sp._blick = Vector2.ZERO
	Engine.time_scale = 1.0
	# Lohnbuchhalter: zieht Lohn ab und flieht; wer ihn erwischt, bekommt ihn mit Zuschlag zurück
	var kills_vorher: int = b.regie.statistik.kills
	b.konto.gutschrift(1000)
	var stand := b.konto.stand
	var lb := _lohnbuchhalter(b, sp.global_position + Vector3(2.0, 0, 0))
	await warte(0.2)
	var l: Lohnbuchhalter = lb.get_node("Spezial")
	pruefe(l.kassette() != null and lb._figur.ausruestung.size() == Montur.SORTEN.lohnbuchhalter.size(), "der Lohnbuchhalter trägt Kassette und Ärmelschoner")
	var abzug := Verwaltung.lohnabzug(stand)
	sp.verletzt.emit(5.0, lb.global_position)   # sein Schlag trifft
	pruefe(b.konto.stand == stand - abzug and l.kasse == abzug and l.flieht and lb.sicht_faktor == 0.0,
		"Lohnabzug −%d, er läuft damit weg und sieht nichts" % abzug)
	sp.verletzt.emit(5.0, lb.global_position + Vector3(3, 0, 0))
	pruefe(l.abgezogen == 1, "fremde Schläge ziehen nichts ab")
	lb.treffer(lb.leben + 1.0, &"koerper", lb.global_position + Vector3(0, 1, 0), Vector3.FORWARD)
	pruefe(b.konto.stand >= stand - abzug + Verwaltung.lohn_zurueck(abzug), "erwischt: der Lohn kommt mit Zuschlag zurück")
	var lb2 := _lohnbuchhalter(b, sp.global_position + Vector3(-2.0, 0, 0))
	await warte(0.2)
	var l2: Lohnbuchhalter = lb2.get_node("Spezial")
	stand = b.konto.stand
	var abzug2 := l2.abziehen()
	pruefe(abzug2 > 0 and b.konto.stand == stand - abzug2, "der zweite zieht auch ab")
	if l2.kassette():
		Schiessding.melden(l2.kassette(), l2.kassette().global_position, Vector3.FORWARD, 100.0)
	pruefe(not l2.hat_kasse and l2.kasse == 0 and b.konto.stand == stand, "Kassette zerschossen: das Geld ist zurück, er zieht nichts mehr ab")
	lb2.zurueckziehen()
	b.regie.statistik.kills = kills_vorher
	for id: int in schaden_vorher:
		var z := instance_from_id(id) as Zombie
		if z != null and is_instance_valid(z):
			z.schaden = float(schaden_vorher[id])
	b.regie.zu_spawnen = spawnen_vorher
	sp.gesundheit.heilen(1000.0)
	pruefe(not sp.tot, "der Spieler übersteht den Verwaltungs-Grusel")
	# Die Welle hat sich derweil um den Spieler gesammelt: weg damit, sonst erwischt sie ihn in den nächsten Teilen
	for z: Zombie in b.regie.lebend.duplicate():
		z.zurueckziehen()
	b.regie.set_physics_process(true)


## Nur der Verwaltungs-Grusel, mit eigenem Bunker (… -- nur=verwaltung_allein).
func teste_verwaltung_allein() -> void:
	Steuerung.frei = false
	change_scene_to_file("res://maps/bunker/bunker.tscn")
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	var b := current_scene as Bunker
	await warte_bis(b.navigation_bereit, 60.0)
	await teste_verwaltung(b)


func _lohnbuchhalter(b: Bunker, ort: Vector3) -> Zombie:
	var werte := Spezialgegner.werte("lohnbuchhalter", {"sorte": "lohnbuchhalter", "leben": 200.0, "tempo": 1.0, "gang": Wellen.Gang.SCHLURFEN,
		"schaden": 0.0, "ziel": b.spieler})
	var z := Zombie.new().einrichten(werte)
	Spezialgegner.ausstatten(z)
	b.add_child(z)
	z.global_position = ort
	z.reset_physics_interpolation()
	z._aufgetaucht()
	z.set_physics_process(false)
	b.regie.anmelden(z)
	return z


func teste_fundstuecke(b: Bunker) -> void:
	var sp := b.spieler
	var karte := b.get_world_3d().navigation_map
	var alle := b.find_children("*", "Fundstueck", true, false)
	pruefe(alle.size() == Fundstuecke.ORTE.size() and b.sammlung.gesamt("fundstuecke") == alle.size(), "%d Fundstücke liegen aus" % Fundstuecke.ORTE.size())
	var griff: Fundstueck = null
	var laser: Fundstueck = null
	var modul: Fundstueck = null
	var kern: Fundstueck = null
	for f: Fundstueck in alle:
		var boden := Vector3(f.global_position.x, BunkerPlan.etage_von(f.global_position.y) * BunkerPlan.ETAGE_HOEHE, f.global_position.z)
		var nah := NavigationServer3D.map_get_closest_point(karte, boden)
		pruefe(BunkerPlan.bereich_von(f.global_position) >= 0 and Vector2(nah.x - boden.x, nah.z - boden.z).length() < 1.3 and absf(nah.y - boden.y) < 1.0,
			"Fundstück %s liegt erreichbar in einem Raum (%s)" % [f.name_von(), f.global_position])
		pruefe(f.kosten == 0 and f.aktiv, "Fundstück %s kostet nichts" % f.name_von())
		match [f.art, f.kennung]:
			["aufsatz", "griff"]: griff = f
			["aufsatz", "laser"]: laser = f
			["modul", "kopflampe"]: modul = f
			["kern", _]: kern = kern if kern else f
	pruefe(griff != null and laser != null and modul != null and kern != null, "Griff, Laser, Kopflampe und Resonanzkern sind dabei")
	if griff == null or laser == null or modul == null or kern == null:
		return
	# Aufsatz: kommt an die Waffe in der Hand, genau einmal
	var waffe := sp.waffe
	var vorher: Array[String] = waffe.aufsaetze.duplicate()
	waffe.aufsaetze.clear()
	var passt := Aufsaetze.passt("griff", waffe.daten) == ""
	var punkte := b.konto.stand
	var stand: int = b.sammlung.stand("fundstuecke")
	if passt:
		pruefe(griff.benutzen(sp) and waffe.hat_aufsatz("griff") and b.konto.stand == punkte, "Fundstück Griff sitzt an der Waffe, ohne Punkte zu kosten")
		pruefe(not griff.aktiv and not griff.benutzen(sp) and b.sammlung.stand("fundstuecke") == stand + 1, "genommen ist genommen, die Sammlung zählt mit")
	else:
		pruefe(griff.hindernis(sp) != "" and not griff.benutzen(sp) and griff.aktiv, "Griff passt nicht an %s und bleibt liegen" % waffe.daten.name)
	if Aufsaetze.passt("laser", waffe.daten) == "":
		waffe.aufsatz_anbringen("laser")
		pruefe(laser.hindernis(sp) == "Schon angebaut" and laser.aktiv, "was schon an der Waffe sitzt, bleibt liegen")
	waffe.aufsaetze.clear()
	for id in vorher:
		waffe.aufsatz_anbringen(id)
	# Anzugmodul: dieselbe Prüfung wie an der Anzugstation
	var grund := sp.anzug.hindernis("kopflampe")
	pruefe(modul.hindernis(sp) == grund, "Fundstück Kopflampe prüft wie die Anzugstation (%s)" % grund)
	if grund == "":
		pruefe(modul.benutzen(sp) and sp.anzug.hat("kopflampe") and not modul.aktiv, "Kopflampe steckt im Anzug")
		pruefe(sp.kopflampe != null and sp.kopflampe.stufe == 1 and not sp.kopflampe.mit_akku, "Kopflampe sitzt am Helm, ohne Akku")
		sp.kopflampe.an = false   # die folgenden Tests schleichen im Dunkeln
	# Resonanzkern
	var kerne := sp.granaten.kerne
	sp.granaten.kerne = Granaten.KERN_MAX
	pruefe(kern.hindernis(sp) == "Resonanzkerne sind voll", "voller Gürtel: der Kern bleibt liegen")
	sp.granaten.kerne = 0
	pruefe(kern.benutzen(sp) and sp.granaten.kerne == 1 and not kern.aktiv, "Fundstück Resonanzkern wandert an den Gürtel")
	sp.granaten.kerne = kerne


func teste_welle(b: Bunker) -> void:
	var r := b.regie
	var sp := b.spieler
	Engine.time_scale = 4.0
	r._pause = 0.0
	pruefe(await warte_bis(func(): return r.welle == 1, 3.0), "Welle 1 beginnt")
	pruefe(r.zu_spawnen + r.lebend.size() == Wellen.anzahl(1), "Welle 1 hat %d Zombies" % Wellen.anzahl(1))
	pruefe(await warte_bis(func(): return not r.lebend.is_empty(), 12.0), "ein Zombie taucht auf")
	if r.lebend.is_empty():
		return
	var z: Zombie = r.lebend[0]
	pruefe(await warte_bis(func(): return z.zustand in [Zombie.Zustand.JAGEN, Zombie.Zustand.SUCHEN], 8.0), "Zombie kriecht heraus und sucht oder jagt")
	var start := z.global_position
	await warte(1.5)
	pruefe(z.global_position.distance_to(start) > 0.3 or z.global_position.distance_to(sp.global_position) < 2.0, "Zombie bewegt sich")
	# direkt vor den Spieler stellen: er muss zuschlagen
	var vorher := sp.gesundheit.wert
	var verletzt := [0]
	sp.verletzt.connect(func(_m, _v): verletzt[0] += 1)
	z.global_position = sp.global_position + Vector3(0, 0, -1.1)
	z.reset_physics_interpolation()
	pruefe(await warte_bis(func(): return sp.gesundheit.wert < vorher, 4.0), "Zombie schlägt zu (%.0f → %.0f, Zustand %s, %.1f m, %s)"
		% [vorher, sp.gesundheit.wert, Zombie.Zustand.keys()[z.zustand], z.global_position.distance_to(sp.global_position), z.spezial])
	pruefe(verletzt[0] >= 1, "Spieler meldet den Schlag")
	pruefe(not sp.tot, "ein Schlag tötet nicht")
	teste_musik_im_bunker(b)
	# erschießen: Punkte und Statistik
	var stand := b.konto.stand
	pruefe(z.treffer(10.0, &"koerper", z.global_position, Vector3.FORWARD) == false, "leichter Treffer tötet nicht")
	pruefe(b.konto.stand == stand + Konto.TREFFER, "Treffer bringt %d Punkte" % Konto.TREFFER)
	pruefe(z.treffer(1000.0, &"kopf", z.global_position, Vector3.FORWARD), "Kopfschuss tötet")
	pruefe(b.find_children("Kopf*", "RigidBody3D", false, false).size() == 1, "Kopfschuss schlägt den Blockkopf ab")
	pruefe(b.konto.stand == stand + Konto.TREFFER + Konto.KILL_KOPF, "Kopfschuss-Kill bringt %d Punkte" % Konto.KILL_KOPF)
	pruefe(not z.treffer(1000.0, &"kopf", z.global_position, Vector3.FORWARD), "Tote zählen nicht doppelt")
	pruefe(r.statistik.kills == 1 and r.statistik.kopfschuesse == 1, "Statistik zählt Kill und Kopfschuss")
	pruefe(not r.lebend.has(z), "Toter Zombie zählt nicht mehr als lebend")
	# festgesteckte Zombies werden zurückgezogen und später neu geschickt
	if not r.lebend.is_empty():
		var weg: Zombie = r.lebend[0]
		# Summe aus Wartenden und Lebenden bleibt gleich (dazwischen kann schon der nächste auftauchen)
		var summe := r.zu_spawnen + r.lebend.size()
		var kennung := weg.get_instance_id()
		weg.zurueckziehen()
		await process_frame
		await process_frame
		var raus := r.lebend.all(func(k: Zombie): return k.get_instance_id() != kennung)
		pruefe(raus and r.zu_spawnen + r.lebend.size() == summe, "zurückgezogener Zombie kommt später wieder")
	Engine.time_scale = 1.0


## Bosswelle (Wellen.ist_bosswelle): Der Boss der Etage des Spielers bricht herein, die Musik spielt die Boss-Schicht,
## bei zwei Dritteln kommen seine Helfer, sein Sieg bringt Punkte, Kernsplitter und zählt in der Statistik.
func teste_bosswelle(b: Bunker) -> void:
	var r := b.regie
	var sp := b.spieler
	Engine.time_scale = 4.0
	# Stand der laufenden Welle 1 merken: die übrigen Tests und die Statistik am Ende (teste_tod) rechnen damit
	var vorher := {"welle": r.welle, "kills": r.statistik.kills, "kopf": r.statistik.kopfschuesse, "offen": r.zu_spawnen + r.lebend.size()}
	for z in r.lebend.duplicate():
		z.zurueckziehen()
	await process_frame
	r.zu_spawnen = 0
	r.laeuft = false
	r.welle = Wellen.BOSS_AB - 1
	r._pause = 0.0
	# Anzahl beim Start der Welle: Nachzügler der vorigen (Splitter eines Zerfallers) kämen sonst noch dazu
	var zu_beginn := [-1]
	r.welle_beginnt.connect(func(_w: int): zu_beginn[0] = r.zu_spawnen, CONNECT_ONE_SHOT)
	pruefe(await warte_bis(func(): return r.welle == Wellen.BOSS_AB, 3.0), "Welle %d beginnt" % Wellen.BOSS_AB)
	pruefe(zu_beginn[0] == Wellen.anzahl_mit_boss(Wellen.BOSS_AB) and Wellen.anzahl_mit_boss(Wellen.BOSS_AB) < Wellen.anzahl(Wellen.BOSS_AB),
		"in der Bosswelle kommen weniger Zombies (%d statt %d)" % [zu_beginn[0], Wellen.anzahl(Wellen.BOSS_AB)])
	var art := Bosse.fuer_etage(BunkerPlan.etage_von(sp.global_position.y))
	pruefe(await warte_bis(func(): return is_instance_valid(r.boss) and r.boss.spezial == art, 6.0), "der %s bricht herein" % art)
	var boss := r.boss
	if not is_instance_valid(boss):
		Engine.time_scale = 1.0
		return
	boss.schaden = 0.0   # der Spieler soll die übrigen Tests überleben
	pruefe(boss.boss and r.lebend.has(boss) and Bosse.verhalten(boss) != null, "der Boss zählt zur Welle und hat sein Verhalten")
	pruefe(BunkerPlan.etage_von(boss.global_position.y) == BunkerPlan.etage_von(sp.global_position.y), "er kommt auf der Etage des Spielers")
	pruefe(Musik.lage_von(b).get("boss", false), "die Musik spielt die Boss-Schicht")
	var balken := b.hud.find_children("*", "Bossbalken", false, false)
	pruefe(balken.size() == 1 and (balken[0] as Bossbalken).visible and (balken[0] as Bossbalken).boss == boss,
		"oben steht der Bossbalken mit seinem Namen")
	boss.treffer(boss.max_leben * 0.4, &"koerper", boss.global_position, Vector3.FORWARD)
	var helfer_art := String(Bosse.ARTEN[art].helfer_art)
	pruefe(await warte_bis(func(): return r.lebend.any(func(z: Zombie): return is_instance_valid(z) and z.spezial == helfer_art), 6.0),
		"bei zwei Dritteln kommen seine Helfer (%s)" % helfer_art)
	var stand := b.konto.stand
	var funde := b.find_children("*", "Splitterfund", false, false).size()
	boss.treffer(boss.leben + 1.0, &"koerper", boss.global_position, Vector3.FORWARD)
	pruefe(int(r.statistik.bosse) == 1, "die Statistik zählt den Boss")
	pruefe(b.konto.stand >= stand + Bosse.PUNKTE, "der Sieg bringt %d Punkte" % Bosse.PUNKTE)
	pruefe(b.find_children("*", "Splitterfund", false, false).size() >= funde + Bosse.SPLITTER, "er lässt %d Kernsplitter fallen" % Bosse.SPLITTER)
	# aufräumen: Kernsplitter (teste_talente zählt sie), übrige Zombies weg, Welle 1 läuft weiter wie vorher
	for f in b.find_children("*", "Splitterfund", false, false):
		f.queue_free()
	r._helferliste.clear()
	r._boss_in = -1.0
	for z in r.lebend.duplicate():
		z.zurueckziehen()
	await process_frame
	r.welle = vorher.welle
	r.statistik.welle = vorher.welle
	r.statistik.kills = vorher.kills
	r.statistik.kopfschuesse = vorher.kopf
	r.statistik.bosse = 0
	r.zu_spawnen = vorher.offen
	r.laeuft = true
	sp.gesundheit.heilen(1000.0)
	Engine.time_scale = 1.0


## Soundtrack im Bunker: Spielmusik läuft, die Welle kommt mit einem Einwurf, die Lage (Zombie nah, Spieler
## verletzt) treibt die Spannung hoch.
func teste_musik_im_bunker(b: Bunker) -> void:
	var tonspur := root.get_node_or_null("Tonspur") as Musik
	pruefe(tonspur != null, "Tonspur ist da")
	if tonspur == null:
		return
	var lage := Musik.lage_von(b)
	pruefe(lage.get("kampf", false) and lage.get("welle", 0) == 1, "Musik sieht die laufende Welle (%s)" % [lage])
	pruefe(lage.get("jagen", 0) >= 1 and lage.get("nah", 0) >= 1, "Musik sieht den Zombie direkt vor dem Spieler")
	pruefe(float(lage.get("leben", 1.0)) < 1.0 and not lage.get("tot", true), "Musik kennt die Gesundheit des Spielers")
	pruefe(tonspur.stueck == "spiel" and tonspur.spiel_spieler.playing and not tonspur.menue_spieler.playing, "im Bunker läuft die Spielmusik")
	pruefe(tonspur.letzter_einwurf == "welle", "die Welle beginnt mit einem Einwurf")
	pruefe(Spannung.ziel(lage) > Spannung.ziel({"kampf": true, "welle": 1}), "Zombie nah und Spieler verletzt: mehr Spannung")


func teste_munition(b: Bunker) -> void:
	var schrank: Kaufpunkt = null
	for k in b.get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE):
		if k.text == "Pistolenmunition" and schrank == null:   # der erste steht unten, ein zweiter in der Hängebank
			schrank = k
	pruefe(schrank != null, "Munitionsschrank in der Schleuse")
	if schrank == null:
		return
	var w := b.spieler.waffe
	pruefe(schrank.hindernis(b.spieler) == "Munition ist voll", "volle Munition: Schrank bietet nichts an")
	w.magazin.inhalt = 4
	w.magazin.reserve = 10
	b.konto.gutschrift(1000)
	var stand := b.konto.stand
	pruefe(schrank.benutzen(b.spieler), "Munition gekauft")
	pruefe(b.konto.stand == stand - Bunker.MUNITION_PREIS, "Munition kostet %d" % Bunker.MUNITION_PREIS)
	pruefe(w.munition_voll() and w.magazin.inhalt == 4, "Reserve aufgefüllt, Magazin unverändert (%d/%d)" % [w.magazin.inhalt, w.magazin.reserve])
	# der Spieler sieht den Kaufhinweis, wenn er davor steht und hinschaut
	var sp := b.spieler
	var ziel := schrank.global_position
	sp.global_position = Vector3(ziel.x - 1.4, 0.05, ziel.z)
	sp.reset_physics_interpolation()
	var r := (ziel - (sp.global_position + Vector3(0, Spieler.KOPF_STEHEN, 0))).normalized()
	sp._blick = Vector2(rad_to_deg(atan2(-r.x, -r.z)), rad_to_deg(asin(r.y)))
	pruefe(await warte_bis(func(): return sp.kaufpunkt == schrank, 2.0), "Kaufpunkt im Blick wird erkannt")
	sp._blick.x += 180.0
	pruefe(await warte_bis(func(): return sp.kaufpunkt == null, 2.0), "weggedreht: kein Kaufpunkt")


func _wandkauf(b: Bunker, waffe: String) -> Wandkauf:
	for w in b.wandkaeufe:
		if Arsenal.kennung(w.waffe) == waffe:
			return w
	return null


func teste_wandkauf(b: Bunker) -> void:
	pruefe(b.wandkaeufe.size() == Arsenal.ALLE.size() + 1, "jede Waffe außer der Dienstpistole hängt an einer Wand, dazu Wespe und Schlagwetter (%d)" % b.wandkaeufe.size())
	var wespe := _wandkauf(b, "wespe")
	pruefe(wespe != null and BunkerPlan.bereich_von(wespe.global_position) == BunkerPlan.DIREKTION and wespe.waffe.preis >= 4000,
		"die goldene Wespe hängt in der Direktion und ist teuer")
	var karte := b.get_world_3d().navigation_map
	var im_eingang := 0
	for w in b.wandkaeufe:
		var bereich := BunkerPlan.bereich_von(w.global_position)
		pruefe(bereich >= 0, "%s hängt in einem Bereich" % w.waffe.name)
		if bereich == BunkerPlan.EINGANG:
			im_eingang += 1
		# vor der Tafel ist freier Boden (nichts verstellt sie)
		var vorn := w.global_position + w.global_basis.z * 1.0
		vorn.y = BunkerPlan.etage_von(w.global_position.y) * BunkerPlan.ETAGE_HOEHE
		var nah := NavigationServer3D.map_get_closest_point(karte, vorn)
		pruefe(Vector2(nah.x - vorn.x, nah.z - vorn.z).length() < 0.3, "vor %s ist Platz (%s → %s)" % [w.waffe.name, vorn, nah])
		for andere in b.wandkaeufe:
			if andere != w:
				pruefe(andere.global_position.distance_to(w.global_position) > Wandkauf.BREITE, "Tafeln hängen nicht übereinander")
	pruefe(im_eingang == 1, "erste Wandwaffe in der Schachthalle")
	var sp := b.spieler
	var pump := _wandkauf(b, "pumpgun")
	var ak := _wandkauf(b, "sturmgewehr")
	if pump == null or ak == null:
		pruefe(false, "Pumpgun und Sturmgewehr hängen an der Wand")
		return
	b.konto.ausgeben(b.konto.stand)
	pruefe(pump.hindernis(sp) == "Zu wenig Punkte" and pump.text == "Pumpgun kaufen" and pump.kosten == 1200,
		"Pumpgun kostet 1200 (%s, %d)" % [pump.text, pump.kosten])
	pruefe(not pump.benutzen(sp) and sp.arsenal.waffen.size() == 1, "ohne Punkte keine Pumpgun")
	b.konto.gutschrift(6000)
	var stand := b.konto.stand
	pruefe(pump.benutzen(sp), "Pumpgun gekauft")
	pruefe(b.konto.stand == stand - 1200, "1200 Punkte abgebucht")
	pruefe(sp.arsenal.namen() == ["dienstpistole", "pumpgun"] and sp.waffe.daten.name == "Pumpgun", "Pumpgun in der Hand, Pistole im zweiten Platz")
	pruefe(b.hud.waffe == sp.waffe and b.hud._waffen_name.text == "Pumpgun", "HUD zeigt die gekaufte Waffe")
	# Munition an derselben Wand: halber Preis, nur wenn etwas fehlt
	pruefe(pump.hindernis(sp) == "Munition ist voll" and pump.text == "Munition: Pumpgun", "volle Pumpgun: Wand bietet nichts an")
	sp.waffe.magazin.inhalt = 1
	sp.waffe.magazin.reserve = 0
	stand = b.konto.stand
	pruefe(pump.benutzen(sp) and b.konto.stand == stand - 600, "Munition für die Pumpgun kostet 600")
	pruefe(sp.waffe.magazin.inhalt == 6 and sp.waffe.magazin.reserve == 36, "Pumpgun ist wieder voll (%d/%d)" % [sp.waffe.magazin.inhalt, sp.waffe.magazin.reserve])
	# Munitionsschrank in der Schleuse: nur Pistolen
	for k in b.get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE):
		if k.text == "Pistolenmunition":
			pruefe(k.hindernis(sp) == "Nur für Pistolen", "Munitionsschrank füllt keine Pumpgun")
	# wechseln: frisch gezogen schießt die Waffe erst nach dem Ziehen
	pruefe(sp.arsenal.wechseln(0) and sp.waffe.daten.name == "Dienstpistole", "Wechsel zur Pistole")
	pruefe(not sp.waffe.kann_schiessen(), "frisch gezogen schießt sie noch nicht")
	pruefe(await warte_bis(func(): return sp.waffe.ist_bereit(), 2.0), "nach dem Ziehen ist sie bereit")
	pruefe(sp.arsenal.naechste() and sp.waffe.daten.name == "Pumpgun", "nächste Waffe (Mausrad)")
	sp.arsenal.wechseln(0)
	# dritte Waffe ersetzt die in der Hand
	pruefe(ak.benutzen(sp), "Sturmgewehr gekauft")
	pruefe(sp.arsenal.namen() == ["sturmgewehr", "pumpgun"], "Sturmgewehr ersetzt die Pistole in der Hand (%s)" % [sp.arsenal.namen()])
	await process_frame
	pruefe(sp.arsenal.get_child_count() == 2, "abgegebene Pistole ist weg (%d)" % sp.arsenal.get_child_count())
	pruefe(b.hud._zweitwaffe.text.contains("Pumpgun"), "HUD zeigt die zweite Waffe")
	# eine Waffe, die man trägt, nochmal kaufen: Munition und in die Hand
	var w := sp.arsenal.waffe_mit(pump.waffe)
	w.magazin.reserve = 3
	pruefe(pump.benutzen(sp) and sp.waffe == w and w.magazin.reserve == 36, "Munition für die zweite Waffe nimmt sie in die Hand")
	pruefe(await warte_bis(func(): return sp.waffe.ist_bereit(), 2.0), "Pumpgun bereit")
	# Dauerfeuer: das Sturmgewehr schießt, solange man drückt, die Pistole nur einmal pro Klick
	pruefe(not Arsenal.daten("sturmgewehr").halbautomatisch, "Sturmgewehr hat Dauerfeuer")


func _aufsatzkauf(b: Bunker, id: String) -> Aufsatzkauf:
	for k in b.werkbank.kaeufe:
		if k.aufsatz == id:
			return k
	return null


func teste_werkbank(b: Bunker) -> void:
	pruefe(b.werkbank != null and b.werkbank.kaeufe.size() == Aufsaetze.ALLE.size(), "Werkbank bietet alle Aufsätze an")
	if b.werkbank == null:
		return
	var platz: Dictionary = BunkerPlan.PLAETZE.werkbank
	pruefe(BunkerPlan.bereich_von(b.werkbank.global_position + platz.blick * 1.0) == BunkerPlan.WERKSTATT, "Werkbank steht in der Werkstatt")
	var karte := b.get_world_3d().navigation_map
	var vorn: Vector3 = b.werkbank.global_position + platz.blick * 1.2
	var nah := NavigationServer3D.map_get_closest_point(karte, vorn)
	pruefe(Vector2(nah.x - vorn.x, nah.z - vorn.z).length() < 0.3, "vor der Werkbank ist Platz")
	var sp := b.spieler
	# Spieler vor die Bank, Blick auf den Schalldämpfer: Kaufpunkt wird gefunden
	var daempfer := _aufsatzkauf(b, "schalldaempfer")
	sp.global_position = vorn + Vector3(0, 0.05, 0)
	sp.velocity = Vector3.ZERO
	sp.reset_physics_interpolation()
	await warte(0.2)
	var weg := daempfer.global_position - sp.kamera.global_position
	sp._blick = Vector2(rad_to_deg(atan2(-weg.x, -weg.z)), rad_to_deg(asin(weg.normalized().y)))
	await warte(0.1)
	sp._kaufpunkt_suchen()
	pruefe(sp.kaufpunkt == daempfer, "Blick auf den Schalldämpfer wählt ihn aus (%s)" % [sp.kaufpunkt.text if sp.kaufpunkt else "nichts"])
	sp.arsenal.wechseln(0)
	var w := sp.waffe
	pruefe(w.daten.name == "Sturmgewehr", "Sturmgewehr in der Hand")
	b.konto.ausgeben(b.konto.stand)
	pruefe(daempfer.hindernis(sp) == "Zu wenig Punkte" and daempfer.text == "Schalldämpfer für Sturmgewehr", "Text nennt die Waffe (%s)" % daempfer.text)
	b.konto.gutschrift(5000)
	pruefe(daempfer.benutzen(sp) and b.konto.stand == 5000 - 750, "Schalldämpfer gekauft (750)")
	pruefe(w.gedaempft() and w.werte.klang == "gedaempft", "Sturmgewehr ist gedämpft")
	pruefe(daempfer.hindernis(sp) == "Schon angebaut", "zweimal geht nicht")
	# ein gedämpfter Schuss weckt einen Zombie in 15 m nicht, ein lauter schon
	var z := _sucher(b, sp, sp.global_position + Vector3(15, 0, 0))
	if z:
		w._abklingen = 0.0
		w._zieh = 0.0
		var vorher := z.zustand
		pruefe(w.schiessen(), "gedämpft geschossen")
		pruefe(z.zustand == vorher and z.aufmerksamkeit < 0.3, "Zombie in 15 m hört den gedämpften Schuss nicht")
		Tarnung.laerm(b.get_tree(), sp.global_position, Tarnung.LAERM_SCHUSS)
		pruefe(z.zustand != vorher or z.aufmerksamkeit >= 0.3, "einen lauten Schuss hört er")
		z.queue_free()
	# Magazin wächst, Laser und Zielfernrohr
	var magazin := _aufsatzkauf(b, "magazin_gross")
	pruefe(magazin.benutzen(sp) and w.magazin.groesse == 45, "großes Magazin: 45 Schuss (%d)" % w.magazin.groesse)
	pruefe(_aufsatzkauf(b, "zielfernrohr").benutzen(sp) and w.werte.fov_visier < 20.0, "Zielfernrohr am Sturmgewehr")
	w.set_process(false)   # sonst nimmt die Waffe das Zielen ohne gedrückte Taste gleich zurück
	w.zielen = 1.0
	pruefe(w.durchs_zielfernrohr(), "beim Zielen sieht man durchs Fernrohr")
	await process_frame
	await process_frame
	pruefe(b.hud._fernrohr.visible, "HUD zeigt den Blick durchs Fernrohr")
	w.zielen = 0.0
	w.set_process(true)
	pruefe(_aufsatzkauf(b, "rotpunkt").benutzen(sp) and not w.hat_aufsatz("zielfernrohr"), "Rotpunkt ersetzt das Fernrohr")
	pruefe(w._anbau.get_child_count() + w._magazin_halter.get_child_count() >= 3, "Aufsätze sitzen sichtbar an der Waffe")
	pruefe(w._magazin_halter.get_child_count() == 1, "das große Magazin hängt im Magazinhalter (wandert beim Nachladen mit der Hand)")
	pruefe(w._netz.mesh != w._netz_ganz, "großes Magazin ersetzt das Magazin des Modells")
	# Pistole: kein Griff, kein Fernrohr
	sp.arsenal.wechseln(1)
	pruefe(not sp.waffe.hat_aufsatz("rotpunkt"), "jede Waffe hat ihre eigenen Aufsätze")
	pruefe(_aufsatzkauf(b, "zielfernrohr").hindernis(sp) == "Nur für Revolver und Sturmgewehr", "kein Zielfernrohr an der Pumpgun")
	# Aufsätze bleiben beim Munitionskauf an der Wand
	sp.arsenal.wechseln(0)
	sp.arsenal.geben(Arsenal.daten("sturmgewehr"))
	pruefe(sp.waffe.hat_aufsatz("schalldaempfer") and sp.waffe.magazin.groesse == 45, "Munition kaufen behält die Aufsätze")
	# Salvenabzug: ein Druck, drei Schuss, dann Pause
	w = sp.waffe
	b.konto.gutschrift(5000)
	pruefe(_aufsatzkauf(b, "salvenabzug").benutzen(sp) and w.werte.salve == Aufsaetze.SALVE and w.werte.halbautomatisch, "Salvenabzug am Sturmgewehr")
	await warte_bis(func(): return w.ist_bereit(), 2.0)
	w._abklingen = 0.0
	var vor_salve := w.magazin.inhalt
	w.salve_rest = w.werte.salve
	for i in 90:
		w.salve_weiter()
		if w.salve_rest <= 0:
			break
		await process_frame
	pruefe(vor_salve - w.magazin.inhalt == Aufsaetze.SALVE and w._abklingen >= Aufsaetze.SALVE_PAUSE * 0.5,
		"Dreierstoß: drei Schuss, danach kurze Pause (%d Schuss)" % (vor_salve - w.magazin.inhalt))
	# Doppelmagazin: abwechselnd schnell (zweites Magazin umdrehen) und langsam (beide wechseln)
	pruefe(_aufsatzkauf(b, "doppelmagazin").benutzen(sp) and w._magazin_halter.get_child_count() == 1, "Doppelmagazin hängt im Magazinhalter")
	var dauer: Array[float] = []
	for i in 2:
		w.magazin.inhalt = 0
		w._abklingen = 0.0
		w.nachladen()
		dauer.append(w._lade_dauer)
		await warte_bis(func(): return not w.laedt_nach, 6.0)
	pruefe(dauer.size() == 2 and dauer[0] < dauer[1] * 0.75 and w.magazin.inhalt == w.magazin.groesse,
		"Doppelmagazin: erstes Nachladen schnell, zweites normal (%s)" % [dauer])


## Einzeln: … -- nur=endbilder_allein (lädt den Bunker selbst).
func teste_endbilder_allein() -> void:
	Steuerung.frei = false
	change_scene_to_file("res://maps/bunker/bunker.tscn")
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	var b := current_scene as Bunker
	await warte_bis(b.navigation_bereit, 60.0)
	await teste_endbilder(b)


## Endbilder der Waffen (waffen/endbild.gd, sonderschuss.gd): Ausbauteile ab IV, VII, X, Name, Klang und Sonderschuss.
func teste_endbilder(b: Bunker) -> void:
	var sp := b.spieler
	var vorn := -sp.kamera.global_basis.z
	vorn.y = 0.0
	vorn = vorn.normalized()
	var auge := sp.kamera.global_position
	# Freie Richtung suchen: Der Testzombie braucht Platz und freie Sicht, egal wo der Teil davor den Spieler stehen ließ
	var raum := b.get_world_3d().direct_space_state
	for i in 16:
		var dreh := vorn.rotated(Vector3.UP, TAU * i / 16.0)
		if raum.intersect_ray(PhysicsRayQueryParameters3D.create(auge, auge + dreh * 4.5, 1)).is_empty() \
				and raum.intersect_ray(PhysicsRayQueryParameters3D.create(auge + Vector3(0, -1.0, 0), auge + Vector3(0, -1.0, 0) + dreh * 4.5, 1)).is_empty():
			vorn = dreh
			break
	for kennung: String in Endbilder.WAFFEN:
		var w := Waffe.new()
		sp.kamera.add_child(w)
		w.einrichten(Arsenal.daten(kennung), sp, sp.kamera)
		w.set_process(false)
		w.visible = false
		var name: String = Endbilder.WAFFEN[kennung].name
		w.stufe_setzen("echo", 3)
		pruefe(w._endbild == null and w._optik._aufsatz.visible, "%s: bis Stufe III ohne Ausbau, mit Resonator" % name)
		for stufe in [4, 7, 10]:
			w.stufe_setzen("echo", stufe)
			pruefe(is_instance_valid(w._endbild) and w._endbild.ausbau == Endbilder.ausbau(stufe)
				and not w._endbild.find_children("*", "MeshInstance3D", true, false).is_empty(), "%s: Ausbau %d hängt an der Waffe" % [name, Endbilder.ausbau(stufe)])
			pruefe(w._optik._aufsatz.visible and w._optik._glut != null, "%s Stufe %d: eigene Teile, Resonator und Glut bleiben" % [name, stufe])
			var schau := w._endbild.schau
			pruefe(w._aufstieg_offen and is_instance_valid(schau) and (schau._licht != null) == (stufe >= 7)
				and not schau._ventile.is_empty(), "%s Stufe %d: Aufstiegs-Show wartet, Ventile dampfen, Licht erst ab VII" % [name, stufe])
		var eb := w._endbild
		eb.aufbauen()
		eb._process(0.3)
		var klein := eb._teile.any(func(k: MeshInstance3D) -> bool: return k.scale.x < 0.5)
		for i in int(Endbild.AUFBAU_DAUER / 0.1) + 1:
			eb._process(0.1)
		pruefe(klein and eb._aufbau < 0.0 and eb._teile.all(func(k: MeshInstance3D) -> bool: return k.scale.x > 0.99)
			and eb._zuendung > 0.0, "%s: Teile setzen sich nacheinander, der Kristall zündet" % name)
		var welt := b.get_tree().current_scene
		var vorher := welt.get_child_count() if welt else 0
		eb.schuss_bild(auge + vorn * 0.5, auge + vorn * 8.0, vorn)
		pruefe((welt == null or welt.get_child_count() > vorher) and eb.schau._blitz > 0.0, "%s: eigener Schuss mit Mündungsbild und Licht an der Waffe" % name)
		pruefe(w.anzeige_name().begins_with(Sprache.t(name)) and w.werte.klang == Endbilder.WAFFEN[kennung].klang, "%s: Name und eigener Klang (%s)" % [name, w.anzeige_name()])
		var schaden := w.werte.schaden
		var z := _sucher(b, sp, sp.global_position + vorn * 3.0)
		z.leben = 1.0e7
		z.set_physics_process(false)
		match Sonderschuss.art(w):
			"register":
				pruefe(w.anzeige_name().ends_with("Fächer") and Sonderschuss.werte_fuer(w).schrot > w.werte.schrot, "Schrotorgel beginnt mit dem Fächer")
				Sonderschuss.durchgeladen(w)
				pruefe(w.takt == 1 and w.anzeige_name().ends_with("Schlag") and Sonderschuss.tonhoehe(w) < 1.1, "Durchladen zieht das Register Schlag")
				Sonderschuss.durchgeladen(w)
				var leben := z.leben
				Sonderschuss.nach(w, false, auge, vorn)
				pruefe(z.leben < leben and z._stoss.length() > 1.0, "Druckwelle wirft den Zombie vor der Mündung zurück (%.0f Schaden)" % (leben - z.leben))
				Sonderschuss.durchgeladen(w)
				pruefe(w.takt == 0, "nach der Druckwelle wieder der Fächer")
			"schwarm":
				var faktor := 1.0
				for i in Endbilder.SCHWARM_SCHUESSE + 2:
					faktor = Sonderschuss.feuerrate(w)
				pruefe(is_equal_approx(faktor, 1.0 + Endbilder.SCHWARM_TEMPO) and Sonderschuss.tonhoehe(w) > 1.1, "Hornisse: Dauerfeuer auf vollem Tempo (× %.1f)" % faktor)
				var kopf := z.global_position + Vector3(0, 1.55, 0)
				var knapp := (kopf + vorn.cross(Vector3.UP) * 0.12 - auge).normalized()
				pruefe(Sonderschuss.richtung(w, auge, knapp).is_equal_approx((kopf - auge).normalized()), "Hornisse: knapp daneben gezielt, die Kugel sucht den Kopf")
				await warte(Endbilder.SCHWARM_PAUSE + 0.2)
				pruefe(is_equal_approx(Sonderschuss.feuerrate(w), 1.0), "nach einer Pause beginnt sie von vorn")
			"stempel":
				for i in Endbilder.STEMPEL_TREFFER - 1:
					Sonderschuss.nach(w, true, auge, vorn)
				pruefe(w.takt == Endbilder.STEMPEL_TREFFER - 1 and not w.sonder_geladen and Sonderschuss.werte_fuer(w) == w.werte, "Stempeluhr zählt die Treffer")
				Sonderschuss.nach(w, true, auge, vorn)
				pruefe(w.sonder_geladen and is_equal_approx(Sonderschuss.werte_fuer(w).schaden, schaden * Endbilder.BOHRSCHUSS_SCHADEN), "zwölf Treffer: der Bohrschuss ist geladen")
				Sonderschuss.nach(w, true, auge, vorn)
				pruefe(not w.sonder_geladen and w.takt == 0 and is_equal_approx(w.werte.schaden, schaden), "nach dem Bohrschuss beginnt die Uhr von vorn")
				Sonderschuss.nach(w, true, auge, vorn)
				Sonderschuss.nach(w, false, auge, vorn)
				pruefe(w.takt == 0, "ein Fehlschuss stellt die Uhr auf null")
			"instanz":
				for i in Endbilder.INSTANZ_SCHUSS - 1:
					Sonderschuss.nach(w, false, auge, vorn)
				pruefe(w.sonder_geladen and is_equal_approx(Sonderschuss.werte_fuer(w).schaden, schaden * Endbilder.INSTANZ_SCHADEN)
					and Sonderschuss.werte_fuer(w).durchschlag >= Endbilder.INSTANZ_DURCHSCHLAG, "Letzte Instanz: nach 14 Schuss ist der Doppelschuss geladen")
				Sonderschuss.nach(w, false, auge, vorn)
				pruefe(not w.sonder_geladen and w.takt == 0 and Sonderschuss.werte_fuer(w) == w.werte, "der fünfzehnte Schuss ist raus, die Marke zählt von vorn")
			"laterne":
				var e := {"menge": 10.0, "zone": &"koerper", "punkt": z.global_position, "richtung": vorn}
				Sonderschuss.treffer(w, z, e, false)
				pruefe(is_equal_approx(Sonderschuss.vor_treffer(w, z, 10.0), 10.0), "Nachtwächter: ein Körpertreffer blendet nicht")
				e.zone = &"kopf"
				Sonderschuss.treffer(w, z, e, false)
				pruefe(z.has_meta(Sonderschuss.GEBLENDET) and is_equal_approx(Sonderschuss.vor_treffer(w, z, 10.0), 20.0),
					"Nachtwächter: ein Kopftreffer blendet, der Geblendete nimmt doppelten Schaden")
				z.set_meta(Sonderschuss.GEBLENDET, Engine.get_physics_frames())   # Blendung abgelaufen (ohne zu warten: die Welle läuft weiter)
				pruefe(is_equal_approx(Sonderschuss.vor_treffer(w, z, 10.0), 10.0), "die Blendung vergeht")
			"naht":
				var z2 := _sucher(b, sp, sp.global_position + vorn * 3.0 + vorn.cross(Vector3.UP) * 1.5)
				z2.leben = 1.0e7
				z2.set_physics_process(false)
				var e := {"menge": 100.0, "zone": &"koerper", "punkt": z.global_position, "richtung": vorn}
				var leben2 := z2.leben
				Sonderschuss.treffer(w, z2, e, false)
				Sonderschuss.treffer(w, z, e, false)
				pruefe(is_equal_approx(z2.leben, leben2), "Näherin: der erste Stich näht nur an")
				Sonderschuss.treffer(w, z, e, false)
				pruefe(is_equal_approx(leben2 - z2.leben, 100.0 * Endbilder.NAHT_ANTEIL), "Näherin: der zweite Stich lässt den Schaden auf den Angenähten springen (%.0f)" % (leben2 - z2.leben))
				_testzombie_weg(b, z2)
			"urteil":
				w._einschlag = z.global_position + Vector3(0, 1.0, 0)
				var leben := z.leben
				for i in Endbilder.URTEIL_SCHUSS - 1:
					Sonderschuss.nach(w, true, auge, vorn)
				pruefe(w.sonder_geladen and is_equal_approx(z.leben, leben), "Richter: fünf Schuss, die sechste Kammer leuchtet")
				Sonderschuss.nach(w, true, auge, vorn)
				pruefe(z.leben < leben and not w.sonder_geladen and w.takt == 0, "Richter: der sechste Schuss ist ein Urteil und explodiert (%.0f Schaden)" % (leben - z.leben))
			"schlund":
				var leben := z.leben
				Sonderschuss.nach(w, true, auge, vorn)
				pruefe(w.takt > 0 and is_equal_approx(z.leben, leben), "Zwillingsschlund: der erste Lauf ist ein normaler Schuss")
				var tempo := sp.velocity
				Sonderschuss.nach(w, true, auge, vorn)
				pruefe(w.takt == 0 and z.leben < leben and (sp.velocity - tempo).dot(vorn) < -1.0,
					"Zwillingsschlund: der zweite gleich danach ist ein Feuerstoß (%.0f Schaden), der Schütze fliegt zurück" % (leben - z.leben))
				sp.velocity = Vector3.ZERO
			"vermessen":
				var quer := vorn.cross(Vector3.UP)
				var andere: Array[Zombie] = []
				for s in [-1.5, 1.5]:
					var k := _sucher(b, sp, sp.global_position + vorn * 3.0 + quer * s)
					k.leben = 1.0e7
					k.set_physics_process(false)
					andere.append(k)
				var e := {"menge": 100.0, "zone": &"koerper", "punkt": z.global_position, "richtung": vorn}
				var leben := z.leben
				Sonderschuss.treffer(w, z, e, false)
				Sonderschuss.treffer(w, andere[0], e, false)
				pruefe(z.has_meta(Sonderschuss.VERMESSEN) and is_equal_approx(z.leben, leben), "Markscheider: zwei vermessen, noch kein Schnitt")
				Sonderschuss.treffer(w, andere[1], e, false)
				pruefe(is_equal_approx(leben - z.leben, 100.0 * Endbilder.MARK_SCHADEN) and andere[0].leben < 1.0e7 and andere[1].leben < 1.0e7
					and not z.has_meta(Sonderschuss.VERMESSEN), "Markscheider: der dritte vermessen, das Netz teilt alle drei")
				for k in andere:
					_testzombie_weg(b, k)
			"heften":
				var e := {"menge": 50.0, "zone": &"koerper", "punkt": z.global_position, "richtung": vorn}
				var leben := z.leben
				Sonderschuss.treffer(w, z, e, false)
				Sonderschuss.treffer(w, z, e, false)
				pruefe(int(z.get_meta(Sonderschuss.NIETEN)) == 2 and z._festgenietet > 0.0, "Vernieter: zwei Nieten, festgeheftet")
				await warte(Endbilder.NIET_PLATZEN + 0.2)
				pruefe(is_equal_approx(leben - z.leben, Endbilder.niet_schaden(w.werte.schaden, 2, 0.0)) and not z.has_meta(Sonderschuss.NIETEN),
					"Vernieter: die Nieten platzen (%.0f Schaden)" % (leben - z.leben))
			"splitter":
				for k: Zombie in b.regie.lebend.duplicate():   # steht ein zweiter Zombie im Kegel, teilen sich die Splitter auf
					if is_instance_valid(k) and k != z:
						k.zurueckziehen()
				await warte(0.1)
				for k: Zombie in b.regie.lebend.duplicate():   # inzwischen kann die Welle einen neuen geschickt haben
					if is_instance_valid(k) and k != z:
						k.zurueckziehen()
				w.takt = Endbilder.SPLITTER_TREFFER * 2 - 1
				var leben := z.leben
				Sonderschuss.nach(w, true, auge, vorn)
				pruefe(Endbilder.splitter(w.takt) == 2 and is_equal_approx(leben - z.leben, 2.0 * w.werte.schaden * Endbilder.SPLITTER_SCHADEN),
					"Schwarm: zwei Splitter schießen mit (%.0f Schaden)" % (leben - z.leben))
				Sonderschuss.nach(w, false, auge, vorn)
				pruefe(w.takt == 0, "Schwarm: ein Fehlschuss schickt die Splitter schlafen")
			"gaswolke":
				var leben := z.leben
				Sonderschuss.nach(w, true, auge, vorn)
				pruefe(w.has_meta(Sonderschuss.GASWOLKE) and is_equal_approx(z.leben, leben), "Grubenbrand: der erste Stoß lässt eine Wolke stehen")
				Sonderschuss.nach(w, true, auge, vorn)
				pruefe(z.leben < leben, "Grubenbrand: der nächste Stoß zündet sie (%.0f Schaden)" % (leben - z.leben))
				var rest: Array = w.get_meta(Sonderschuss.GASWOLKE)
				var bild := instance_from_id(int(rest[2])) as Node
				if is_instance_valid(bild):
					bild.queue_free()
				w.remove_meta(Sonderschuss.GASWOLKE)
			"teufe":
				var bohrer := Bohrgeschoss.new()
				b.add_child(bohrer)
				bohrer.starten(w, z.global_position + Vector3(0, 1.0, 0), vorn)
				var leben := z.leben
				bohrer._ende()
				await warte(1.0)
				pruefe(bohrer._steht > 0.0 and leben - z.leben >= 3.0 * w.werte.schaden * Endbilder.TEUFE_ANTEIL - 0.1,
					"Teufe: der Bohrer bleibt stehen und frisst (%.0f Schaden)" % (leben - z.leben))
				var bohrer_id := bohrer.get_instance_id()
				pruefe(await warte_bis(func() -> bool: return not is_instance_valid(instance_from_id(bohrer_id)), Endbilder.TEUFE_DAUER + 1.0),
					"Teufe: nach drei Sekunden ist er weg")
		w._endbild._process(0.1)
		w._endbild.schuss()
		w._endbild._process(0.05)
		w.stufe_setzen("", 0)
		pruefe(w._endbild == null and w.anzeige_name() == Sprache.t(w.daten.name), "%s: ohne Stufe wieder die blanke Waffe" % name)
		_testzombie_weg(b, z)
		w.queue_free()
		await process_frame   # der Testzombie ist wirklich weg, bevor die nächste Waffe Ziele sucht


## Nur das Rüstwerk, mit eigenem Bunker (… -- nur=ruestwerk_allein).
func teste_ruestwerk_allein() -> void:
	Steuerung.frei = false
	change_scene_to_file("res://maps/bunker/bunker.tscn")
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	var b := current_scene as Bunker
	await warte_bis(b.navigation_bereit, 60.0)
	b.regie.set_physics_process(false)
	b.licht.strom_an()
	await warte(4.0)
	b.spieler.waffe.stufe_setzen("singularitaet", 3)
	await teste_ruestwerk(b, b.spieler.waffe)


## Rüstwerk in der Grubenwehr: Stufe IV bis X an der Ablage, Mutationen am Pult, Prüfstand, Wand der Meisterstücke.
## w steht auf Singularität III (ohne Mutation). Der Spieler steht danach wieder, wo er war.
func teste_ruestwerk(b: Bunker, w: Waffe) -> void:
	var sp := b.spieler
	var rw: Ruestwerk = b.anker.get("ruestwerk")
	var pult: Mutationspult = b.anker.get("mutationspult")
	var stand: Pruefstand = b.anker.get("pruefstand")
	var wand: Meisterwand = b.anker.get("meisterwand")
	pruefe(rw != null and pult != null and stand != null and wand != null, "Rüstwerk, Mutationspult, Prüfstand und Meisterwand stehen")
	if rw == null or pult == null or stand == null or wand == null:
		return
	pruefe(BunkerPlan.bereich_von(rw.global_position) == BunkerPlan.GRUBENWEHR and rw.arme.size() == 6 and rw._ringe.size() == 3
		and wand.lichter.size() == 13, "es steht in der Grubenwehr: sechs Arme, drei Ringe, 13 Vitrinen (%d)" % wand.lichter.size())
	for e: Node3D in b.einstiege:
		if int(e.bereich) == BunkerPlan.GRUBENWEHR:
			var raus: Vector3 = ((e.ausgang - e.global_position) * Vector3(1, 0, 1)).normalized()
			var von: Vector3 = Vector3(e.ausgang.x, rw.global_position.y + 0.9, e.ausgang.z)
			var abfrage := PhysicsRayQueryParameters3D.create(von, von + raus * 1.2, 1)
			pruefe(b.get_world_3d().direct_space_state.intersect_ray(abfrage).is_empty(), "vor dem Einstieg bei %s ist frei" % e.ausgang)
	var ort_vorher := sp.global_position
	sp.global_position = rw.global_transform * (Ruestwerk.ABLAGE + Vector3(0, 0.05, 1.2))   # der Bereich muss wach sein
	sp.velocity = Vector3.ZERO
	sp.reset_physics_interpolation()
	await warte(0.3)
	# Der Grubenplan führt ins Rüstwerk, sobald die Waffe am Stimmwerk ausgereizt ist oder eine Mutation offen hat
	var lotse := Grubenplan.new(b)
	lotse.ort = sp.global_position
	pruefe(lotse._ruestziel() and lotse.kapitel == "RÜSTWERK" and lotse.ziel.distance_to(rw.global_position) < 8.0,
		"Grubenplan: Ziel im Rüstwerk bei Stufe %d (%s)" % [sp.waffe.stufe if sp.waffe else -1, lotse.titel])
	lotse.free()
	var kauf := rw.kauf
	var strom := rw.strom_da
	rw.strom_da = func() -> bool: return false
	pruefe(kauf.hindernis(sp) == "Kein Strom", "ohne Strom läuft das Rüstwerk nicht")
	rw.strom_da = func() -> bool: return true
	# Armgeometrie: Die Spitze erreicht den Punkt, den die Winkel anfahren sollen
	var p := Ruestwerk.winkel(1.0, 0.9)
	var spitze := Vector2(Ruestwerk.OBERARM * sin(p.x) + (Ruestwerk.UNTERARM + Ruestwerk.KOPF) * sin(p.x + p.y),
		Ruestwerk.OBERARM * cos(p.x) + (Ruestwerk.UNTERARM + Ruestwerk.KOPF) * cos(p.x + p.y))
	pruefe(spitze.distance_to(Vector2(1.0, 0.9)) < 0.01 and p.y > 0.0, "die Arme rechnen ihre Gelenke richtig (%s)" % spitze)
	# unter Stufe III schickt es zum Stimmwerk
	w.stufe_setzen("singularitaet", 2)
	pruefe(kauf.hindernis(sp) == "Erst am Stimmwerk bis Stufe III stimmen" and kauf.stufe == 0, "unter Stufe III erst zum Stimmwerk")
	w.stufe_setzen("singularitaet", 3)
	# Mutationspult: Stufe III ist erreicht, der Platz ist offen; ein Hebel setzt die Mutation, kostenlos
	pruefe(Mutationspult.offener_platz(w) == 0 and pult.hebel.size() == 3, "das Pult bietet die Mutation von Stufe III an")
	var hebel := pult.hebel[0]
	pruefe(hebel.hindernis(sp) == "" and hebel.text.begins_with("Überschlag"), "der erste Hebel trägt Überschlag (%s)" % hebel.text)
	await warte(0.5)
	pruefe(pult.platz == 0 and pult._schilder[2].text == "BOHRER", "die Schilder am Pult zeigen die drei Mutationen (%s)" % pult._schilder[2].text)
	b.schicht.kristalle = 60
	pruefe(hebel.benutzen(sp) and w.hat_mutation("ueberschlag") and b.schicht.kristalle == 60 and w.stufe == 3, "Hebel gezogen: Überschlag, kostet nichts")
	pruefe(Mutationspult.offener_platz(w) == -1 and hebel.hindernis(sp).begins_with("Keine Mutation offen"), "danach ist nichts mehr offen")
	# Ablage: Stufe IV für 7 Rohkristalle, Show mit Guss, Armen und Schuss
	pruefe(kauf.hindernis(sp) == "" and kauf.stufe == 4 and kauf.kristalle == Waffenleiter.kristalle(4) and kauf.text.begins_with("Singularität IV für"),
		"die Ablage bietet Stufe IV an (%s)" % kauf.text)
	b.schicht.kristalle = 3
	pruefe(kauf.hindernis(sp) == "Zu wenig Rohkristalle" and not kauf.benutzen(sp), "ohne Rohkristalle keine Stufe")
	b.schicht.kristalle = 60
	var schaden := w.werte.schaden
	pruefe(kauf.benutzen(sp) and b.schicht.kristalle == 53 and rw.beschaeftigt and rw.stufe_laeuft == 4 and w.in_kammer and not w.kann_schiessen(),
		"Stufe IV gekauft: die Waffe liegt im Kreisel")
	pruefe(kauf.hindernis(sp) == "Das Rüstwerk arbeitet" and rw._schwebe != null, "währenddessen kein zweiter Auftrag")
	pruefe(await warte_bis(func(): return rw.arme[0].arbeitet and rw.arme[3].arbeitet, Ruestwerk.ARBEIT[0] + 1.0), "Schweißbrenner und Niethammer arbeiten zusammen")
	var nah := rw.spitze(0).distance_to(rw.global_position + Vector3(0, Ruestwerk.WAFFE_Y, 0))
	pruefe(await warte_bis(func(): return rw.spitze(0).distance_to(rw.global_position + Vector3(0, Ruestwerk.WAFFE_Y, 0)) < 0.45, 1.0),
		"die Spitze fährt an die Waffe (%.2f m)" % nah)
	pruefe(float(rw.fluss.get_shader_parameter("kopf")) > 1.0, "der flüssige Kristall läuft durch die Rinne")
	pruefe(await warte_bis(func(): return rw.schuesse > 0, Ruestwerk.SCHUSS), "der Kristall schießt aus dem Brunnen in die Waffe")
	pruefe(await warte_bis(func(): return not w.in_kammer, Ruestwerk.DAUER), "die Waffe kommt zurück")
	pruefe(w.stufe == 4 and w.hat_mutation("ueberschlag") and is_equal_approx(w.werte.schaden, schaden / 2.4 * 3.0) and rw.dunkel == 0,
		"Stufe IV: Schaden × 3, Mutation bleibt, das Licht bleibt an")
	pruefe(int(rw.gebaut.get(Arsenal.kennung(w.daten), 0)) == 4 and int(wand.stufen.get(Arsenal.kennung(w.daten), 0)) == 4
		and wand.tafel.text.contains("IV") and wand.lichter[Arsenal.kennung(w.daten)].emission_energy_multiplier > Meisterwand.RUHE,
		"die Vitrine der Waffe leuchtet, die Einsatztafel nennt sie (%s)" % wand.tafel.text.replace("\n", " "))
	await warte(1.8)
	pruefe(not rw.is_processing() and (rw.arme[0].ist as Vector2).is_equal_approx(Ruestwerk.RUHE), "danach ruht das Rüstwerk")
	# Stufe VII: das Netz bricht kurz ein und kommt wieder; Stufe VI öffnet den zweiten Platz am Pult
	w.stufe_setzen("singularitaet", 6)
	pruefe(Mutationspult.offener_platz(w) == 1 and pult.hebel[2].hindernis(sp) == "" and pult.hebel[2].text.begins_with("Rausch"), "Stufe VI: zweiter Platz offen")
	if b.licht.strom:
		pruefe(kauf.benutzen(sp), "Stufe VII gekauft")
		pruefe(await warte_bis(func(): return rw.dunkel == 1 and b.licht.netz_faktor < 0.1, Ruestwerk.SCHUSS + 1.0), "Stufe VII: beim Schuss bricht das Netz ein")
		pruefe(await warte_bis(func(): return b.licht.netz_faktor > 0.9, Ruestwerk.DUNKEL_DAUER + 1.0), "danach kommt der Strom zurück")
		pruefe(await warte_bis(func(): return not w.in_kammer, Ruestwerk.DAUER), "die Waffe kommt mit Stufe VII zurück")
		pruefe(w.stufe == 7, "Stufe VII (%d)" % w.stufe)
		await warte(4.0)   # bis alle Lampen wieder brennen
	# Stufe X braucht einen Bosskern, danach ist Schluss
	w.stufe_setzen("singularitaet", 9)
	b.schicht.kristalle = 60
	var kerne: int = b.nebenraeume.reliquien.kerne
	b.nebenraeume.reliquien.kerne = 0
	pruefe(kauf.hindernis(sp) == "Bosskern fehlt" and kauf.stufe == 10 and kauf.kristalle == 30 and kauf.bosskerne == 1, "Stufe X: 30 Rohkristalle und ein Bosskern (%s)" % kauf.text)
	b.nebenraeume.reliquien.kerne = 1
	pruefe(kauf.hindernis(sp) == "" and Ruestwerk.kasse(b, kauf.kristalle, kauf.bosskerne) == "" and b.nebenraeume.reliquien.kerne == 0 and b.schicht.kristalle == 30,
		"mit Bosskern geht es, er wird eingezogen")
	b.nebenraeume.reliquien.kerne = kerne
	w.stufe_setzen("singularitaet", 10)
	pruefe(kauf.hindernis(sp) == "Schon höchste Stufe", "über Stufe X geht es nicht")
	# Prüfstand: ein Schuss auf die Platte zeigt den Schaden
	sp.global_position = stand.global_position + stand.global_basis.z * 4.0 + Vector3(0, 0.05, 0)
	sp.reset_physics_interpolation()
	await warte(0.3)
	var ziel := stand.global_position + Vector3(0, 1.45, 0) - sp.kamera.global_position
	sp._blick = Vector2(rad_to_deg(atan2(-ziel.x, -ziel.z)), rad_to_deg(asin(ziel.normalized().y)))
	await warte(0.2)
	sp.waffe._schuss_strahlen()
	pruefe(stand.treffer == 1 and is_equal_approx(stand.letzter, w.werte.schaden * maxi(w.werte.schrot, 1)) and stand._zahl.text == str(roundi(stand.letzter))
		and stand.je_sekunde() > 0.0, "der Prüfstand zeigt den Schaden des Schusses (%s)" % stand._zahl.text)
	rw.strom_da = strom
	w.stufe_setzen("singularitaet", 3)
	w.mutationen = ["", "", ""]
	sp.global_position = ort_vorher
	sp.velocity = Vector3.ZERO
	sp.reset_physics_interpolation()
	await warte(0.3)


func teste_resonanzkammer(b: Bunker) -> void:
	var k := b.resonanzkammer
	pruefe(k != null and k.wahlen.size() == Resonanz.ARTEN.size(), "Resonanzkammer bietet alle Resonanzen an")
	if k == null:
		return
	pruefe(BunkerPlan.bereich_von(k.global_position) == BunkerPlan.WERKSTATT, "Kammer steht in der Werkstatt")
	var sp := b.spieler
	sp.arsenal.wechseln(0)
	await warte_bis(func(): return sp.waffe.ist_bereit(), 2.0)
	var w := sp.waffe
	var wahl: Resonanzwahl = k.wahlen[0]
	b.konto.gutschrift(60000)
	pruefe(b.licht.strom or wahl.hindernis(sp) == "Kein Strom", "ohne Strom läuft die Kammer nicht (%s)" % wahl.hindernis(sp))
	var strom := k.strom_da
	# Stimmpult: sechs Kristalle aus Blender; ohne Strom sinken sie in die Fassungen
	var pult := k.pult
	pruefe(pult != null and pult.kristalle.size() == Resonanz.ARTEN.size(), "das Stimmpult trägt alle Kristalle")
	var modelle := pult.kristalle.filter(func(kr: Node3D): return kr.get_child_count() > 0 and kr.get_child(0) is MeshInstance3D)
	pruefe(modelle.size() == Resonanz.ARTEN.size(), "jeder Kristall ist ein eigenes Modell (%d)" % modelle.size())
	var oben := Stimmpult.OBEN + Stimmpult.SCHWEBE
	k.strom_da = func() -> bool: return false
	pruefe(await warte_bis(func(): return pult.kristalle[5].position.y < oben - 0.05, 3.0), "ohne Strom sinken die Kristalle")
	k.strom_da = func() -> bool: return true   # Strom erst später in teste_strom
	pruefe(await warte_bis(func(): return pult.kristalle[5].position.y > oben - 0.02, 5.0), "mit Strom steigen sie wieder auf")
	# Blick auf den ersten Kristall: er hebt sich, glüht, und das Stimmwerk färbt sich in seiner Farbe
	var ort_vorher := sp.global_position
	var raus := Stimmpult.ort(0) * Vector3(1, 0, 1)
	sp.global_position = k.global_transform * (raus.normalized() * (Stimmpult.R + 1.2) + Vector3(0, 0.05, 0))
	sp.velocity = Vector3.ZERO
	sp.reset_physics_interpolation()
	await warte(0.2)
	var weg := k.wahlen[0].global_position - sp.kamera.global_position
	sp._blick = Vector2(rad_to_deg(atan2(-weg.x, -weg.z)), rad_to_deg(asin(weg.normalized().y)))
	await warte(0.1)
	sp._kaufpunkt_suchen()
	pruefe(sp.kaufpunkt == k.wahlen[0], "Blick auf den Kristall wählt ihn aus (%s)" % [sp.kaufpunkt.text if sp.kaufpunkt else "nichts"])
	pruefe(await warte_bis(func(): return pult.fokus == 0 and pult.helligkeit(0) > 0.95, 1.5), "der Kristall im Blick hebt sich und glüht")
	var farbe0 := Resonanz.farbe_von(pult.arten[0])
	pruefe(await warte_bis(func(): return pult.kristalle[0].position.y > oben + 0.02 and k._licht.light_color.is_equal_approx(farbe0), 1.5),
		"das Stimmwerk leuchtet in seiner Farbe (%s, %.2f)" % [k._licht.light_color, pult.kristalle[0].position.y - oben])
	sp.global_position = ort_vorher
	sp.reset_physics_interpolation()
	# die Shows dauern: solange keine Angriffe der Welle (wie in teste_strom)
	b.regie.set_physics_process(false)
	for lebend: Zombie in b.regie.lebend.duplicate():
		lebend.zurueckziehen()
	sp.gesundheit.wert = sp.gesundheit.maximum
	# Waffenleiter: bezahlt wird mit Rohkristallen, Stufe I kostet 2
	var kasse := b.schicht.kristalle
	b.schicht.kristalle = 0
	pruefe(wahl.hindernis(sp) == "Zu wenig Rohkristalle", "ohne Rohkristalle keine Stufe (%s)" % wahl.hindernis(sp))
	b.schicht.kristalle = 100
	pruefe(wahl.hindernis(sp) == "" and wahl.kosten == 0 and wahl.kristalle == Waffenleiter.kristalle(1) and wahl.text.begins_with("Singularität I für")
		and wahl.text.contains("Rohkristalle"), "Singularität I kostet 2 Rohkristalle und keine Punkte (%s)" % wahl.text)
	var stand := b.konto.stand
	var schaden := w.werte.schaden
	pruefe(wahl.benutzen(sp) and b.konto.stand == stand and b.schicht.kristalle == 98, "Singularität gekauft (%d Rohkristalle übrig)" % b.schicht.kristalle)
	pruefe(pult.entladung(0) > 0.9, "der Kristall entlädt sich in die Waffe")
	pruefe(w.in_kammer and not w.kann_schiessen(), "Waffe liegt in der Kammer und schießt nicht")
	pruefe(wahl.hindernis(sp) == "Die Kammer arbeitet", "währenddessen kein zweiter Auftrag")
	pruefe(k.stufe_laeuft == 1 and k._schwebe != null and k._glut != null, "Stimmwerk: die Waffe schwebt mit Glut zwischen den Zinken")
	pruefe(await warte_bis(func(): return not w.in_kammer, Resonanzkammer.dauer(1) + 2.0), "Waffe kommt zurück")
	pruefe(k.schlaege == Resonanzkammer.SCHLAEGE[1].size(), "Stufe I: ein Hammerschlag (%d)" % k.schlaege)
	pruefe(w.resonanz == "singularitaet" and w.stufe == 1 and w.resonanz_stufe == 1 and is_equal_approx(w.werte.schaden, schaden * 1.5),
		"aufgeladen: Singularität I, Schaden × 1,5")
	pruefe(w._optik != null and w._optik._glut != null, "die aufgeladene Waffe glüht")
	await process_frame
	await process_frame
	pruefe(w.anzeige_name().ends_with("Singularität I") and b.hud._waffen_name.text == w.anzeige_name(), "HUD zeigt den neuen Namen")
	pruefe(w.hat_aufsatz("schalldaempfer"), "Aufsätze bleiben bei der Resonanz")
	wahl.hindernis(sp)
	pruefe(wahl.stufe == 2 and wahl.kristalle == Waffenleiter.kristalle(2) and wahl.text.begins_with("Singularität II"),
		"danach wird Stufe II angeboten (%s)" % wahl.text)
	k.wahlen[1].hindernis(sp)
	pruefe(k.wahlen[1].umstimmen and k.wahlen[1].stufe == 1 and k.wahlen[1].kristalle == Waffenleiter.UMSTIMMEN,
		"ein anderer Kristall stimmt die Waffe nur um (%s)" % k.wahlen[1].text)
	# Stufe III: die letzte am Stimmwerk, große Show mit drei Schlägen, Strahl und Überschwingen; die Mutation gibt es im Rüstwerk
	w.stufe_setzen("singularitaet", 2)
	var nah := _sucher(b, sp, k.global_position + k.global_basis * Vector3(2.5, 0, 0.5))
	nah.leben = 1.0e7
	nah.set_physics_process(false)
	pruefe(k.ueberschwingen() >= 1 and nah._stoss.length() > 1.0, "das Überschwingen wirft Zombies in der Nähe weg")
	nah._stoss = Vector3.ZERO
	wahl.hindernis(sp)
	pruefe(wahl.stufe == 3 and wahl.text.ends_with("Rohkristalle") and wahl.text.contains("Mutation"), "Stufe III nennt die Mutation im Rüstwerk (%s)" % wahl.text)
	b.schicht.kristalle = 50
	pruefe(wahl.benutzen(sp) and b.schicht.kristalle == 50 - Waffenleiter.kristalle(3) and k.stufe_laeuft == 3, "Stufe III: 5 Rohkristalle, die Kammer läuft ohne Menü")
	pruefe(await warte_bis(func(): return k._strahl.visible, Resonanzkammer.dauer(3)), "Stufe III: Strahl auf die Waffe")
	pruefe(await warte_bis(func(): return nah._stoss.length() > 1.0, Resonanzkammer.dauer(3)), "das Finale wirft den Zombie neben der Kammer weg")
	pruefe(await warte_bis(func(): return not w.in_kammer, Resonanzkammer.dauer(3) + 2.0), "Waffe kommt nach Stufe III zurück")
	pruefe(k.schlaege == Resonanzkammer.SCHLAEGE[2].size() and w.stufe == 3 and w.mutationen[0] == "" and w.anzeige_name().ends_with("Singularität III"),
		"Stufe III: drei Hammerschläge, die Mutation ist noch offen (%s)" % w.anzeige_name())
	nah.queue_free()
	# ab Stufe IV verweist das Stimmwerk auf das Rüstwerk; Umstimmen geht weiter
	pruefe(wahl.hindernis(sp) == "Ab Stufe IV im Rüstwerk der Zeche" and wahl.im_ruestwerk and not wahl.benutzen(sp) and w.stufe == 3,
		"Stufe IV gibt es am Stimmwerk nicht (%s)" % wahl.text)
	k.wahlen[1].hindernis(sp)
	pruefe(k.wahlen[1].umstimmen and k.wahlen[1].hindernis(sp) == "", "Umstimmen geht am Stimmwerk auf jeder Stufe")
	await teste_ruestwerk(b, w)
	w.stufe_setzen("singularitaet", 9)
	w.mutationen[0] = "ueberschlag"
	w.stufe_setzen("singularitaet", 10)
	pruefe(w.hat_mutation("ueberschlag") and w.resonanz_stufe == 2, "höhere Stufen behalten die Mutation, ab V ist die Resonanz entfesselt")
	wahl.hindernis(sp)
	pruefe(wahl.stufe == 0 and wahl.hindernis(sp) == "Schon höchste Stufe", "über Stufe X geht es nicht")
	b.schicht.kristalle = kasse
	# Mutationen im Spiel: Überschlag trifft den Nachbarn, Rausch und Chorschrei zählen Kills
	var opfer := _sucher(b, sp, sp.global_position + Vector3(3, 0, 0))
	var nachbar := _sucher(b, sp, sp.global_position + Vector3(3, 0, 1.5))
	opfer.leben = 1.0e7
	nachbar.leben = 1.0e7
	opfer.set_physics_process(false)
	nachbar.set_physics_process(false)
	var leben_vorher := nachbar.leben
	Mutation.treffer(w, opfer, 100.0, &"koerper", opfer.global_position + Vector3(0, 1, 0), Vector3.RIGHT, false)
	pruefe(is_equal_approx(leben_vorher - nachbar.leben, 100.0 * Waffenleiter.UEBERSCHLAG_ANTEIL), "Überschlag: 40 %% springen auf den Nachbarn (%.0f)" % (leben_vorher - nachbar.leben))
	w.mutationen = ["bohrer", "rausch", "chorschrei"]
	w._werte_neu()
	pruefe(w.werte.durchschlag >= Waffenleiter.BOHRER_DURCHSCHLAG, "Bohrer: mehr Durchschlag (%d)" % w.werte.durchschlag)
	w.ausraster = Waffenleiter.AUSRASTER_KILLS - 1
	leben_vorher = nachbar.leben
	Mutation.treffer(w, opfer, 100.0, &"koerper", opfer.global_position + Vector3(0, 1, 0), Vector3.RIGHT, true)
	pruefe(w.rausch == 1 and w.rausch_faktor() > 1.0, "Rausch: ein Kill lässt sie schneller feuern (× %.2f)" % w.rausch_faktor())
	pruefe(w.ausraster == 0 and nachbar.leben < leben_vorher, "Chorschrei: der 20. Kill schreit, der Nachbar nimmt Schaden (%.0f)" % (leben_vorher - nachbar.leben))
	await warte(Waffenleiter.RAUSCH_DAUER + 0.3)
	pruefe(is_equal_approx(w.rausch_faktor(), 1.0), "der Rausch verfliegt ohne Kill")
	w.mutationen = ["", "", "zwilling"]
	w.ausraster = Waffenleiter.AUSRASTER_KILLS - 1
	Mutation.treffer(w, opfer, 50.0, &"koerper", opfer.global_position + Vector3(0, 1, 0), Vector3.RIGHT, true)
	pruefe(w.ausraster_laeuft(), "Zwilling: der 20. Kill ruft ihn")
	leben_vorher = opfer.leben
	Mutation.treffer(w, opfer, 50.0, &"koerper", opfer.global_position + Vector3(0, 1, 0), Vector3.RIGHT, false)
	pruefe(await warte_bis(func(): return opfer.leben < leben_vorher, 1.5), "… und er schießt den Treffer nach")
	opfer.queue_free()
	nachbar.queue_free()
	_resonanzen_abraeumen()
	w.resonanz_setzen("singularitaet", 3)
	pruefe(w.resonanz_stufe == 2, "alte Stufe III wird zu II")
	# Effekte im Spiel: jede Resonanz an einem Zombie auslösen, ohne Fehler
	var z := _sucher(b, sp, sp.global_position + Vector3(3, 0, 0))
	z.leben = 1.0e7
	var kills_vorher: int = b.regie.statistik.kills   # Blitze und Kristalle können auch einen Zombie der Welle erwischen
	var treffer := {}
	z.verletzt.connect(func(_z, _zone, _m, _t): treffer[w.resonanz] = treffer.get(w.resonanz, 0) + 1)
	Wirkung.immer = true
	for art: String in ["singularitaet", "ueberspannung", "echo", "kristallsaat"]:
		w.resonanz_setzen(art, Resonanz.STUFEN)
		for i in 8:
			w.set_meta(Wirkung.PAUSE_META, 0)
			Wirkung.ausloesen(w, z, 10.0, &"koerper", z.global_position + Vector3(0, 1, 0), Vector3.RIGHT, false)
		await warte(1.6)
		pruefe(treffer.get(art, 0) > 0, "%s macht Schaden (%d Treffer)" % [art, treffer.get(art, 0)])
	Wirkung.immer = false
	_resonanzen_abraeumen()   # Tochterlöcher, Kugelblitze und Dornen der Stufe II
	w.resonanz_setzen("zeitriss", Resonanz.STUFEN)
	Wirkung.zeitriss(current_scene, z.global_position, Resonanz.zeitriss(Resonanz.STUFEN), Color.GOLD)
	await warte(0.5)
	pruefe(float(z.get_meta(Wirkung.ZEITLUPE_META, 1.0)) < 0.5, "im Zeitriss läuft der Zombie langsam")
	z.zeitfeld_setzen(-1, 0.7)
	pruefe(float(z.get_meta(Wirkung.ZEITLUPE_META, 1.0)) < 0.5, "überlappende Felder behalten die stärkere Wirkung")
	z.zeitfeld_setzen(-1, 1.0)
	pruefe(float(z.get_meta(Wirkung.ZEITLUPE_META, 1.0)) < 0.5, "das Ende eines Feldes löscht kein anderes")
	sp.gesundheit.schaden(40.0)
	var vorher := sp.gesundheit.wert
	Wirkung.seelenfaden(current_scene, z.global_position, sp, 14.0, Color.RED)
	pruefe(sp.gesundheit.wert > vorher, "Seelenfaden heilt (%.0f → %.0f, tot: %s)" % [vorher, sp.gesundheit.wert, sp.gesundheit.tot])
	await warte(Resonanz.zeitriss(Resonanz.STUFEN).dauer + 0.5)
	pruefe(not is_instance_valid(z) or not z.has_meta(Wirkung.ZEITLUPE_META), "nach dem Zeitriss wieder normal")
	if is_instance_valid(z):
		z.queue_free()
	_resonanzen_abraeumen()
	w.resonanz_setzen("", 0)
	pruefe(w.anzeige_name() == w.daten.name, "Resonanz lässt sich entfernen")
	b.regie.statistik.kills = kills_vorher   # die Statistik am Ende zählt nur den Kill aus teste_welle
	k.strom_da = strom
	b.regie.set_physics_process(true)
	# Waffentausch: Stufe, Resonanz und Mutationen bleiben für die Waffenart gemerkt und kommen mit ihr zurück
	var ars := sp.arsenal
	var eigene := Arsenal.kennung(sp.waffe.daten)
	var fremde: Array = Arsenal.ALLE.filter(func(id: String): return id not in ars.namen())
	while ars.weicht(Arsenal.daten(fremde[0])) == null:
		ars.geben(Arsenal.daten(fremde.pop_front()), false)   # freie Plätze füllen
	ars.wechseln(ars.namen().find(eigene))
	sp.waffe.stufe_setzen("echo", 5)
	sp.waffe.stufe_setzen("echo", 6, "rausch")
	var tafel := Wandkauf.new().fuer_waffe(Arsenal.daten(fremde[0]), null)
	b.add_child(tafel)
	tafel.vorbereiten(sp)
	pruefe(tafel.text.ends_with("Stufe VI bleibt gemerkt"), "die Tafel sagt, dass die Stufe gemerkt bleibt (%s)" % tafel.text)
	pruefe(tafel.benutzen(sp) and ars.gemerkte_stufe(Arsenal.daten(eigene)) == 6 and sp.waffe.stufe == 0 and not ars.hat(Arsenal.daten(eigene)),
		"Tausch an der Wand: Stufe VI ist für die Waffenart gemerkt")
	var zurueck := Wandkauf.new().fuer_waffe(Arsenal.daten(eigene), null)
	b.add_child(zurueck)
	zurueck.vorbereiten(sp)
	pruefe(zurueck.text.contains("kommt mit Stufe VI zurück"), "ihre Tafel kündigt die Stufe an (%s)" % zurueck.text)
	pruefe(zurueck.benutzen(sp) and sp.waffe.stufe == 6 and sp.waffe.resonanz == "echo" and sp.waffe.hat_mutation("rausch") and sp.waffe.resonanz_stufe == 2
		and ars.gemerkte_stufe(Arsenal.daten(eigene)) == 0, "dieselbe Art wieder genommen: Echo VI mit Rausch ist zurück (%s)" % sp.waffe.anzeige_name())
	sp.waffe.resonanz_setzen("", 0)
	tafel.queue_free()
	zurueck.queue_free()


func teste_strom(b: Bunker) -> void:
	var hebel: Kaufpunkt = null
	for k in b.get_tree().get_nodes_in_group(Kaufpunkt.GRUPPE):
		if k.text == "Strom einschalten":
			hebel = k
	pruefe(hebel != null and hebel.kosten == 0, "Stromhebel im Generatorraum, kostenlos")
	if hebel == null:
		return
	pruefe(not b.licht.strom, "am Anfang kein Strom")
	var an := [false]
	b.licht.strom_ist_an.connect(func(): an[0] = true)
	var c := b.chor
	# Die Geschichte ist freiwillig: Sie schläft, bis jemand am Grubenfunk Lejlas Ruf annimmt
	pruefe(c != null and c.bereit and c.schlaeft() and not b.strom_abfangen, "Geschichte „Der Chor“ wartet im Wellenmodus am Grubenfunk")
	if c != null and c.schlaeft():
		var bild: Chorpegel = null
		for kind in b.hud.get_children():
			if kind is Chorpegel:
				bild = kind
		pruefe(bild != null and not bild.zeigt() and not c.funk_laeuft() and not c.dringend(), "freie Schicht: kein Pegel, kein Funk")
		var pegel := c.logik.pegel
		var soll := b.regie.zu_spawnen
		c._welle_endet(97)
		c._welle_beginnt(98)
		pruefe(is_equal_approx(c.logik.pegel, pegel) and b.regie.zu_spawnen == soll and b.regie.sonderwelle != "HETZJAGD"
			and is_equal_approx(float(c.zombie_werte({"leben": 100.0}).leben), 100.0), "freie Schicht: Wellen drehen nicht am Chor")
		var frei: Grubenplan = _grubenplan(b)
		if frei != null:
			frei.rest = 0.0
			frei._process(0.0)
			pruefe(not frei.kapitel.contains("BLACKOUT") and not frei.titel.contains("Tonband"), "freie Schicht: die Leiste nennt kein Kapitel (%s · %s)" % [frei.kapitel, frei.titel])
		var funk := c.funkgeraet
		pruefe(funk != null and funk.ruft and funk.punkt.aktiv and BunkerPlan.bereich_von(funk.global_position) == BunkerPlan.EINGANG, "der Grubenfunk hängt in der Schachthalle und ruft")
		pruefe(funk != null and funk.punkt.benutzen(b.spieler) and c.aktiv and b.strom_abfangen and not funk.ruft and not funk.punkt.aktiv,
			"abheben: die Geschichte beginnt, der Hauptschalter gehört jetzt zu Kapitel 1")
		pruefe(c.funk_laeuft() and not c.annehmen(), "Lejla meldet sich, ein zweites Mal geht nicht")
	pruefe(hebel.benutzen(b.spieler), "Hebel lässt sich ziehen")
	if c != null and c.aktiv:
		# Kapitel 1 „Blackout“: Der Hauptschalter fährt erst die Turbine an
		pruefe(c.logik.schritt == Chor.Schritt.TURBINE and not b.licht.strom and not hebel.aktiv, "Hauptschalter: die Turbine läuft an, noch kein Strom")
		var plan: Grubenplan = _grubenplan(b)
		if plan != null:
			plan.rest = 0.0
			plan._process(0.0)
			pruefe(plan.kapitel.contains("BLACKOUT") and plan.schritte.size() == 4 and plan.schritte[2][1] == Grubenplan.JETZT,
				"Zielleiste: Kapitel 1, „Turbine halten“ ist dran (%s)" % plan.titel)
		var stand := c.logik.turbine
		pruefe(not c.logik.turbine_laufen(2.0, false) and c.logik.turbine <= stand, "ohne jemanden in der Halle läuft sie nicht hoch")
		c.turbine_fertig()
		pruefe(c.logik.schritt == Chor.Schritt.OBERSTEIGER, "die Turbine läuft voll: der Obersteiger ist dran")
	pruefe(b.licht.strom and not hebel.aktiv, "Strom an, Hebel danach aus")
	# im Zeitraffer keine Angriffe (die Welle ist inzwischen mit Spezialgegnern gemischt)
	b.regie.set_physics_process(false)
	for k: Zombie in b.regie.lebend.duplicate():
		k.zurueckziehen()
	Engine.time_scale = 4.0
	pruefe(await warte_bis(func(): return an[0], 14.0), "alle Lampen sind angesprungen")
	Engine.time_scale = 1.0
	# Lichtstimmung: Lichtinseln statt Flutlicht, ein paar Röhren sind tot, das Fülllicht nur ein Hauch
	var tote := 0
	var brennen := 0
	var fuell_ok := true
	for e: Dictionary in b.licht._netz:
		var l: Light3D = e.licht
		if e.get("tot", false):
			tote += 1
			if tote == 1:
				pruefe(not l.visible and e.get("kaputt", false), "tote Röhre bleibt dunkel")
		elif l.visible:
			brennen += 1
		if l.has_meta("fuell") and l.light_volumetric_fog_energy > 0.0:
			fuell_ok = false
	pruefe(tote > 3 and brennen > tote * 3, "ein paar Lampen bleiben tot (%d), die meisten brennen (%d)" % [tote, brennen])
	pruefe(fuell_ok, "Fülllicht macht keinen Dunst")
	var u := b.umgebung
	pruefe(await warte_bis(func(): return u.has_meta("belichtung") and u.tonemap_exposure < float(u.get_meta("belichtung")) * 1.01, 6.0),
		"die Belichtung hat sich nach dem Blenden gefangen (%.2f)" % u.tonemap_exposure)
	b.regie.set_physics_process(true)


func _grubenplan(b: Bunker) -> Grubenplan:
	for kind in b.hud.get_children():
		if kind is Grubenplan:
			return kind
	return null


## Geschichte „Der Chor“ (quest/chorwerk.gd): Pegel mit den Wellen, Chorwelle, Kapitel 1 endet mit dem Obersteiger.
func teste_chor(b: Bunker) -> void:
	var c := b.chor
	if c == null or not c.aktiv:
		return
	var sp := b.spieler
	var gesund: float = sp.gesundheit.wert
	sp.gesundheit.wert = 1.0e9   # der Obersteiger soll hier nur fallen, nicht treffen
	# Stand der Partie merken: die Statistik am Ende (teste_tod) rechnet mit Welle 1 und dem Kill aus teste_welle
	var r := b.regie
	var stand := {"statistik": r.statistik.duplicate(true), "welle": r.welle, "laeuft": r.laeuft, "pause": r._pause, "zu_spawnen": r.zu_spawnen}
	var funde: int = b.talente.funde if b.talente != null else 0   # Splitter der Bosse, die zum Spieler fliegen
	# Pegel: Stellschrauben an der Regie
	var pegel := c.logik.pegel
	c.logik.pegel = 0.6
	var w := c.zombie_werte({"leben": 100.0})
	pruefe(float(w.leben) > 100.0, "bei lautem Chor sind neue Gegner zäher (%.0f)" % float(w.leben))
	c.logik.pegel = pegel
	var pegelbild: Chorpegel = null
	for kind in b.hud.get_children():
		if kind is Chorpegel:
			pegelbild = kind
	pruefe(pegelbild != null and pegelbild.zeigt(), "der Chor-Pegel steht oben im HUD")
	# Der Obersteiger kommt, sobald die Regie wieder läuft
	pruefe(await warte_bis(func(): return is_instance_valid(c.obersteiger), 12.0), "nach dem Strom kommt der Obersteiger")
	var ober := c.obersteiger
	if ober != null:
		pruefe(ober.spezial == "obersteiger" and ober.boss, "er ist ein Boss")
		pruefe(c.funk_laeuft() and c.funk_text != "", "Lejla funkt dazu")
		var id := ober.get_instance_id()
		for i in 40:
			var o := instance_from_id(id) as Zombie
			if o == null or o.ist_tot():
				break
			if o.collision_layer != 0:
				o.treffer(1.0e6, &"kopf", o.global_position + Vector3(0, 2.0, 0), Vector3.FORWARD)
			await warte(0.5)
	pruefe(c.logik.kapitel == 2 and c.logik.festung == Chor.Festung.LADEN, "Kapitel 1 ist geschafft, Kapitel 2 beginnt")
	pruefe(c.logik.pegel < pegel, "der Chor wird leiser (%.2f → %.2f)" % [pegel, c.logik.pegel])
	var werkstatt: Lokwerkstatt = b.anker.get("lokwerkstatt")
	pruefe(werkstatt != null and (werkstatt.punkte["geschuetz"] as Kaufpunkt).kosten == 0, "Belohnung: das Bordgeschütz baut die Werkstatt umsonst ein")
	pruefe(c.obersteiger_besiegt(), "die letzte Schicht ruft Vollrath nicht noch einmal")
	await _teste_festung(b, c)
	await _teste_sender(b, c)
	# Chorwelle: Ist der Pegel voll, singt der Chor (mehr Gegner, alle sprinten), danach fällt er zurück
	var vorher := c.logik.pegel
	c.logik.pegel = 0.97
	c._welle_endet(98)
	pruefe(is_equal_approx(c.logik.pegel, 1.0), "jede geschaffte Welle macht den Chor lauter")
	b.regie.zu_spawnen = 10
	c._welle_beginnt(99)
	pruefe(c.logik.chorwelle and b.regie.sonderwelle == "HETZJAGD" and b.regie.zu_spawnen > 10, "06:00: Chorwelle mit Sprintern (%d)" % b.regie.zu_spawnen)
	c._welle_endet(99)
	pruefe(not c.logik.chorwelle and is_equal_approx(c.logik.pegel, Chor.NACH_CHORWELLE), "danach fällt der Pegel zurück")
	b.regie.sonderwelle = ""
	b.regie.zu_spawnen = 0
	c.logik.pegel = vorher
	b.regie._helferliste.clear()   # gerufene Helfer der Bosse kämen sonst erst in einem späteren Teil
	for z: Zombie in b.regie.lebend.duplicate():
		if is_instance_valid(z) and not z.ist_tot():
			_testzombie_weg(b, z)
	for fund in b.find_children("*", "Splitterfund", false, false):
		fund.queue_free()   # die Splitter des Obersteigers zählt teste_talente sonst mit
	r.statistik = stand.statistik
	r.welle = stand.welle
	r.laeuft = stand.laeuft
	r._pause = stand.pause
	r.zu_spawnen = stand.zu_spawnen
	if b.talente != null:
		b.talente.funde = funde
	sp.gesundheit.wert = gesund


## Kapitel 2 „Rollende Festung“: Bombe laden, platzen lassen, neu laden, oben ankommen, Warte, Betriebsführer.
func _teste_festung(b: Bunker, c: Chorwerk) -> void:
	pruefe(c.ladepunkt != null and c.wartepunkt != null and c._lager != null, "Ladepunkt am Reaktor und Übernahme in der Grubenwarte stehen")
	if c.ladepunkt == null:
		return
	var sp := b.spieler
	pruefe(c.ladepunkt.hindernis(sp) == "Die Bahn muss am Reaktor halten", "die Bombe will auf die Bahn")
	var plan: Grubenplan = _grubenplan(b)
	if plan != null:
		plan.rest = 0.0
		plan._process(0.0)
		pruefe(plan.kapitel.contains("FESTUNG") and plan.schritte[0][1] == Grubenplan.JETZT, "Zielleiste: Kapitel 2, Bombe laden (%s)" % plan.titel)
	var warte_: Grubensteuerung = b.anker.get("grubensteuerung")
	var tueren_preis: int = warte_.wettertueren.kosten if warte_ != null else 0
	pruefe(c.bombe_laden() and c.fracht != null and c.fracht.get_parent() == b.bahn and not c._lager.visible, "die Bombe liegt auf der Bahn")
	# ein eigener Treffer auf die Fracht zählt
	var heil := c.logik.fracht
	Schiessding.melden(c.fracht._zone, c.fracht.global_position, Vector3.FORWARD, 20.0)
	pruefe(c.logik.fracht < heil, "Schüsse auf die Fracht setzen ihr zu (%.0f)" % c.logik.fracht)
	c._fracht_schaden(1000.0)
	pruefe(c.fracht == null and c.logik.festung == Chor.Festung.LADEN and c._lager.visible and c.ladepunkt.aktiv, "geplatzt: am Reaktor wartet die nächste Bombe")
	await warte(0.3)
	c.bombe_laden()
	c.fracht_oben()
	pruefe(c.logik.festung == Chor.Festung.WARTE and c.wartepunkt.aktiv, "oben: die Grubenwarte ist dran")
	pruefe(c.wartepunkt.benutzen(sp) and c.logik.festung == Chor.Festung.UEBERNAHME, "Grubenwarte übernehmen")
	c.uebernahme_fertig()
	pruefe(c.logik.festung == Chor.Festung.BOSS, "übernommen: der Betriebsführer ist dran")
	pruefe(await warte_bis(func(): return is_instance_valid(c.betriebsfuehrer), 12.0), "der Betriebsführer kommt")
	if is_instance_valid(c.betriebsfuehrer):
		var id := c.betriebsfuehrer.get_instance_id()
		for i in 40:
			var o := instance_from_id(id) as Zombie
			if o == null or o.ist_tot():
				break
			if o.collision_layer != 0:
				o.treffer(1.0e6, &"kopf", o.global_position + Vector3(0, 1.6, 0), Vector3.FORWARD)
			await warte(0.5)
	pruefe(c.logik.kapitel == 3 and not c.logik.gebaut_fertig(), "Kapitel 2 ist geschafft")
	var wache: Wachanlage = b.anker.get("wachanlage")
	pruefe(wache != null and wache.eigen and wache.alarm.kosten == 0, "Belohnung: der Selbstschuss gehört euch, umsonst")
	pruefe(warte_ != null and warte_.wettertueren.kosten == 0, "… und die Wettertüren auch")
	# für teste_werk wieder wie ab Werk
	if wache != null:
		wache.eigen = false
		wache.alarm.kosten = Werk.ALARM_PREIS
	if warte_ != null:
		warte_.wettertueren.kosten = tueren_preis
	if c.fracht != null:
		c.fracht.queue_free()
		c.fracht = null


## Kapitel 3 „Der Sender“: hinauf in die Direktion, der Mast wacht auf, Puls mit und ohne Deckung, Verstärker
## zerschießen, Direktor, Belohnung an der Waffe.
func _teste_sender(b: Bunker, c: Chorwerk) -> void:
	var mast := c.mast
	pruefe(mast != null and mast.verstaerker.size() == Chor.VERSTAERKER, "der Sendemast mit drei Verstärkern steht")
	if mast == null:
		return
	pruefe(BunkerPlan.bereich_von(mast.global_position) == BunkerPlan.DIREKTION, "der Mast steht in der Direktion")
	pruefe(not mast.wach, "bis zum Kapitel glimmt er nur")
	var sp := b.spieler
	var vorher := sp.global_position
	var plan: Grubenplan = _grubenplan(b)
	if plan != null:
		plan.rest = 0.0
		plan._process(0.0)
		pruefe(plan.kapitel.contains("SENDER") and plan.schritte[0][1] == Grubenplan.JETZT, "Zielleiste: Kapitel 3, hinauf (%s)" % plan.titel)
	# vor dem Mast, freie Sicht auf die Kristallsäule
	var raum: Rect2 = BunkerPlan.raum("direktion").rechteck
	var mitte := Vector3(raum.get_center().x, mast.global_position.y, raum.get_center().y)
	var vorne := mast.global_position + (mitte - mast.global_position).normalized() * 3.0
	sp.global_position = vorne + Vector3(0, 0.05, 0)
	sp.reset_physics_interpolation()
	pruefe(await warte_bis(func(): return c.logik.sender == Chor.Sender.VERSTAERKER, 3.0), "in der Direktion wacht der Mast auf")
	pruefe(mast.wach and c.dringend(), "der Mast ist wach, die Geschichte geht in der Leiste vor")
	await warte(0.1)
	var treffer := c.logik.puls_treffer
	pruefe(not c.in_deckung(sp),"Pulswarnung bei Sichtkontakt")
	c.puls()
	pruefe(c.logik.puls_treffer == treffer + 1, "der Puls trifft, wer den Mast sieht")
	# hinter Wänden (Bibliothek nebenan) ist man in Deckung
	var bib: Rect2 = BunkerPlan.raum("bibliothek").rechteck
	sp.global_position = Vector3(bib.get_center().x, mast.global_position.y + 0.05, bib.get_center().y)
	sp.reset_physics_interpolation()
	await warte(0.1)
	pruefe(c.in_deckung(sp),"Deckungsanzeige hinter Wand")
	c.puls()
	pruefe(c.logik.puls_treffer == treffer + 1, "hinter Wänden trifft er nicht")
	sp.global_position = vorne + Vector3(0, 0.05, 0)
	sp.reset_physics_interpolation()
	# Verstärker zerschießen
	var v0 := mast.verstaerker[0]
	Schiessding.melden(v0._zone, v0.global_position, Vector3.FORWARD, 50.0)
	pruefe(v0.leben < Chor.VERSTAERKER_LEBEN and not v0.kaputt, "Schüsse setzen einem Verstärker zu")
	for v in mast.verstaerker:
		if not v.kaputt:
			Schiessding.melden(v._zone, v.global_position, Vector3.FORWARD, Chor.VERSTAERKER_LEBEN)
	pruefe(mast.rest() == 0 and mast.stumm and c.logik.sender == Chor.Sender.DIREKTOR, "alle drei zerschossen: der Mast schweigt")
	var w := sp.waffe
	var alt_art := w.resonanz if w != null else ""
	var alt_stufe := w.stufe if w != null else 0
	pruefe(await warte_bis(func(): return is_instance_valid(c.direktor), 12.0), "der Direktor steigt aus dem Mast")
	if is_instance_valid(c.direktor):
		pruefe(c.direktor.spezial == "gastgeber" and c.direktor.boss, "er ist der Gastgeber, ein Boss")
		var id := c.direktor.get_instance_id()
		for i in 40:
			var o := instance_from_id(id) as Zombie
			if o == null or o.ist_tot():
				break
			if o.collision_layer != 0:
				o.treffer(1.0e6, &"kopf", o.global_position + Vector3(0, 2.0, 0), Vector3.FORWARD)
			await warte(0.5)
	pruefe(c.logik.kapitel == 4 and not c.logik.gebaut_fertig() and c.scharfpunkt != null and not c.scharfpunkt.aktiv, "Kapitel 3 ist geschafft, die Wahl fürs Finale wartet")
	c.logik.finale = Chor.Finale.ENDE   # das Finale prüft teste_finale_allein mit eigenem Bunker
	if w != null:
		pruefe(w.stufe == alt_stufe + 1 or alt_stufe >= Waffenleiter.STUFEN, "Belohnung: der Sender hebt die Waffe um eine Stufe (%s)" % w.anzeige_name())
		w.stufe_setzen(alt_art, alt_stufe)
	sp.global_position = vorher
	sp.reset_physics_interpolation()


## Lichtblick (maps/bunker/lichtblick.gd): Lampen von Bereichen, die man nicht sieht, sind aus. Headless meldet kein
## Raum-Melder „zu sehen“, also zählen nur eigener Bereich, Lampenreichweite und die Zeit nach dem Strom.
func teste_lichtblick(b: Bunker) -> void:
	var lb := b.lichtblick
	pruefe(lb.halter.size() == BunkerPlan.NAMEN.size(), "ein Lampenhalter je Bereich")
	var gesamt := 0
	for bereich: int in lb.halter:
		var n := (lb.halter[bereich] as Node).find_children("*", "Light3D", true, false).size()
		pruefe(n > 0, "Lampen im Bereich %s eingesammelt (%d)" % [BunkerPlan.NAMEN[bereich], n])
		gesamt += n
	pruefe(gesamt >= 80, "fast alle Lampen des Bunkers hängen am Lichtblick (%d)" % gesamt)
	var sp := b.spieler
	var vorher := sp.global_position
	var punkte: Array[Vector3] = [BunkerPlan.strecken(Vector3(0, 1.0, 6.0)), BunkerPlan.strecken(Vector3(0, 1.6, 6.0))]
	sp.global_position = BunkerPlan.strecken(Vector3(0, 0.05, 6.0))   # Mitte der Schachthalle
	lb.alle_an(0.0, 0)
	await warte(0.1)   # der Lichtblick braucht ein Bild, um den neuen Standort zu sehen
	pruefe(await warte_bis(func(): return not lb.an(BunkerPlan.REAKTOR), 2.0), "Reaktorhalle hinter Wänden: Lampen aus")
	pruefe(lb.an(BunkerPlan.EINGANG), "eigener Bereich bleibt an (%s, Bereich %d)" % [sp.global_position, BunkerPlan.bereich_von(sp.global_position)])
	# im selben Bild messen, damit flackernde Lampen nicht dazwischenfunken
	var hell := sp.lichtmesser.messen(punkte)
	var aus: Array[Node3D] = []
	for h: Node3D in lb.halter.values():
		if not h.visible:
			aus.append(h)
			h.visible = true
	nahe_genug(hell, sp.lichtmesser.messen(punkte), "Licht am Spieler (Verstecken) ändert sich nicht")
	for h in aus:
		h.visible = false
	# eine Lampe im abgeschalteten Bereich findet der Lampenschläger trotzdem
	var fern: Light3D = null
	for l in (lb.halter[BunkerPlan.REAKTOR] as Node).find_children("*", "Light3D", true, false):
		if (l as Light3D).visible and b.licht.lampe_bei((l as Node3D).global_position, 0.3) == l:
			fern = l
	pruefe(fern != null, "Lampenschläger sieht Lampen in abgeschalteten Bereichen")
	# in Reichweite einer Lampe des Nachbarbereichs geht er an (Waffe und Zombies nehmen dessen Licht an): eine Stelle
	# in der Schachthalle suchen, an die Lampen eines Nachbarn hereinreichen (Lichtinseln: das sind nicht viele)
	var halle: Rect2 = BunkerPlan.raum("eingang").rechteck
	var nachbar := -1
	for nb in BunkerPlan.NAMEN.size():
		if nb == BunkerPlan.EINGANG or BunkerPlan.abstand(BunkerPlan.EINGANG, nb) != 1:
			continue
		for gx in int(halle.size.x) + 1:
			for gz in int(halle.size.y) + 1:
				var p := Vector3(halle.position.x + gx, 0.05, halle.position.y + gz)
				if nachbar < 0 and BunkerPlan.bereich_von(p) == BunkerPlan.EINGANG and lb._in_reichweite(nb, p):
					nachbar = nb
					sp.global_position = p
	pruefe(nachbar >= 0, "in der Schachthalle reichen Lampen eines Nachbarbereichs herein")
	if nachbar >= 0:
		sp.set_physics_process(false)   # nah an der Wand: nicht wegschieben lassen, nicht fallen
		sp.velocity = Vector3.ZERO
		sp.reset_physics_interpolation()
		pruefe(await warte_bis(func(): return lb.an(nachbar), 1.0), "Bereich in Lampenreichweite ist an (%s, %s, wach %s)" % [
			BunkerPlan.NAMEN[nachbar], sp.global_position, b.raumschlaf.ist_wach(nachbar)])
		sp.set_physics_process(true)
	lb.alle_an()
	pruefe(await warte_bis(func(): return lb.an(BunkerPlan.KAUE), 0.5) and lb.erzwungen(), "alle_an schaltet für die Spiegelungssonden alle wachen Bereiche ein")
	pruefe(not b.raumschlaf.ist_wach(BunkerPlan.REAKTOR) and not lb.an(BunkerPlan.REAKTOR), "schlafende Bereiche (Raumschlaf) bleiben auch dann dunkel")
	sp.global_position = vorher
	sp.reset_physics_interpolation()


## Lichtregie: jeder trägt vom Start weg eine Grubenlampe, die nächsten Lampen werfen Schatten (je Grafikstufe verschieden
## viele), bei einem Boss bricht das Licht ringsum ein und kommt wieder, dabei reißt das Bild der Helmkamera.
func teste_lichtregie(b: Bunker) -> void:
	var sp := b.spieler
	var r := b.lichtregie
	var stufe := Steuerung.grafik_stufe
	pruefe(sp.kopflampe != null and sp.kopflampe.einfach and not sp.kopflampe.mit_akku, "jeder hat vom Start weg eine Grubenlampe am Helm")
	pruefe(sp.get_node_or_null("Bodennebel") is Bodennebel, "am Boden steht Dunst")
	sp.global_position = Vector3(0, 0.05, 10.0)
	sp.reset_physics_interpolation()
	Steuerung.grafik_stufe = Grafik.ULTRA
	await warte(1.2)
	var werfer := r._werfer.keys()
	var plaetze: int = Lichtstimmung.SCHATTEN_PLAETZE[Grafik.ULTRA]
	pruefe(r.schatten() > 0 and r.schatten() <= plaetze, "Lampen in der Nähe werfen Schatten (%d von höchstens %d)" % [r.schatten(), plaetze])
	pruefe(werfer.all(func(id: int) -> bool:
		var l := instance_from_id(id) as Light3D
		return l.shadow_enabled and l.shadow_opacity > 0.5 and not l.is_in_group(Grafik.GRUPPE_SCHATTEN)), "ihr Schatten ist eingeblendet")
	Steuerung.grafik_stufe = Grafik.LEISTUNG
	await warte(1.0)
	pruefe(r.schatten() == 0 and werfer.all(func(id: int) -> bool: return not (instance_from_id(id) as Light3D).shadow_enabled), "auf „Leistung“ wirft keine mehr")
	Steuerung.grafik_stufe = stufe
	# Boss: das Licht bricht ein, das Bild reißt, danach ist alles wie vorher
	if b.licht.strom:
		Lichtregie.unruhe_an = true
		var leben := sp.gesundheit.wert
		sp.gesundheit.wert = 1.0e6
		pruefe(b.regie.boss_rufen("grubenvogt", sp.global_position + Vector3(0, 0, -7.0)), "ein Boss kommt")
		var boss := b.regie.boss
		await warte(0.4)
		var dunkel := 0
		var lampen: Dictionary = r._unruhig.duplicate()
		for id: int in lampen:
			if (instance_from_id(id) as Light3D).light_energy < float(lampen[id].energie) * 0.5:
				dunkel += 1
		pruefe(dunkel > 0, "erscheint ein Boss, bricht das Licht ringsum ein (%d Lampen)" % dunkel)
		pruefe(b.hud.linse.stoerung > 0.2, "das Bild der Helmkamera reißt")
		await warte(Lichtstimmung.EINBRUCH_DAUER + 0.4)
		pruefe(not r._unruhig.is_empty() and r._unruhig.values().all(func(e: Dictionary) -> bool:
			return (e.ort as Vector3).distance_to(boss.global_position) < Lichtstimmung.UNRUHE_BOSS + 3.0), "danach zucken nur noch die Lampen um den Boss (%d)" % r._unruhig.size())
		for z: Variant in b.regie.lebend.duplicate():
			if is_instance_valid(z):
				(z as Zombie).zurueckziehen()
		b.regie.boss = null
		await warte(1.5)
		pruefe(r._unruhig.is_empty() and b.hud.linse.stoerung < 0.05, "ohne ihn ist wieder Ruhe")
		Lichtregie.unruhe_an = false
		sp.gesundheit.wert = leben
		var fest := lampen.keys().filter(func(id: int) -> bool: return lampen[id].has("rest") and not lampen[id].get("flackert", false) and not lampen[id].get("kaputt", false))
		pruefe(fest.all(func(id: int) -> bool: return is_equal_approx((instance_from_id(id) as Light3D).light_energy, float(lampen[id].energie) * b.licht.netz_faktor)),
			"alle Lampen brennen wieder wie vorher")
	# Stufe „Bodycam“: Die Kamera federt beim Laufen, der Blick bleibt, wo er war
	var kamera := Einstellungen.helmkamera
	Einstellungen.helmkamera = Einstellungen.KAMERA_BODYCAM
	Input.action_press("vor")
	await warte(0.8)
	pruefe(sp._atem > 0.0 and absf(sp.kamera.rotation_degrees.z) < 8.0, "als Bodycam federt die Kamera mit (%.2f°)" % sp.kamera.rotation_degrees.z)
	Input.action_release("vor")
	Einstellungen.helmkamera = kamera


## Raumschlaf (maps/bunker/raumschlaf.gd): Bereiche, die mehr als einen Schritt vom Spieler weg sind, schlafen. Ihre
## Einrichtung ist unsichtbar und angehalten, ihre Lampen bleiben aus, die Raumhülle steht. Zombies dort laufen weiter.
## Headless meldet kein Raum-Melder „zu sehen“, also zählt nur der Abstand.
func teste_raumschlaf(b: Bunker) -> void:
	var rs := b.raumschlaf
	var sp := b.spieler
	var lb := b.lichtblick
	var vorher := sp.global_position
	pruefe(rs != null and rs.halter.size() == BunkerPlan.NAMEN.size(), "Raumschlaf hat einen Halter je Bereich")
	if rs == null:
		return
	var im_halter := 0
	var fremd := 0
	for bereich: int in rs.halter:
		for v in (rs.halter[bereich] as Node).find_children("*", "GeometryInstance3D", true, false):
			im_halter += 1
			var e := Bunker.bereich_der_ebene((v as VisualInstance3D).layers, (v as Node3D).global_position.y)
			if e >= 0 and e != bereich:
				fremd += 1
	var alle := b.find_children("*", "GeometryInstance3D", true, false).size()
	pruefe(im_halter > alle * 0.6, "der Großteil der Modelle schläft mit seinem Bereich (%d von %d)" % [im_halter, alle])
	pruefe(fremd <= im_halter / 100, "Modelle hängen im Halter ihres eigenen Bereichs (%d fremd)" % fremd)
	var sonden := 0
	for h: Node in rs.halter.values():
		sonden += h.find_children("*", "ReflectionProbe", false, false).size()
	pruefe(sonden == b._sonden.size(), "Spiegelungssonden schlafen mit ihrem Bereich (%d)" % sonden)
	# Schachthalle: sie und ihre Nachbarn (auch die Hängebank über dem Schacht) sind wach, alles andere schläft
	var halle := BunkerPlan.strecken(Vector3(0, 0.05, 9.0))
	_spieler_hin(sp, halle, 1.0, false)
	await warte(Raumschlaf.EINSCHLAFEN_NACH + 0.5)
	var soll := [BunkerPlan.EINGANG, BunkerPlan.BRECHER, BunkerPlan.KAUE, BunkerPlan.WERKSTATT, BunkerPlan.HAENGEBANK, BunkerPlan.KRATER]
	var anders: Array[String] = []
	for bereich in BunkerPlan.NAMEN.size():
		if rs.ist_wach(bereich) != (bereich in soll):
			anders.append(BunkerPlan.NAMEN[bereich])
	pruefe(anders.is_empty(), "in der Schachthalle sind nur sie und ihre Nachbarn wach (falsch: %s)" % [anders])
	var reaktor: Node3D = rs.halter[BunkerPlan.REAKTOR]
	pruefe(not reaktor.visible and not reaktor.can_process(), "die Reaktorhalle schläft: unsichtbar und angehalten")
	pruefe(not lb.an(BunkerPlan.REAKTOR) and not lb.an(BunkerPlan.LEITSTAND), "Lampen schlafender Bereiche sind aus")
	pruefe((rs.halter[BunkerPlan.BRECHER] as Node3D).is_visible_in_tree() and (rs.halter[BunkerPlan.BRECHER] as Node).can_process(), "die Brecherhalle nebenan ist wach")
	pruefe((rs.halter[BunkerPlan.KRATER] as Node3D).is_visible_in_tree(), "der Krater vor dem Balkon ist wach (man sieht hinein)")
	# feste Körper schlafender Einrichtung bleiben in der Physik (Zombies laufen dort weiter)
	var koerper: StaticBody3D = null
	for k in reaktor.find_children("*", "StaticBody3D", true, false):
		koerper = k
		break
	if koerper:
		var form := koerper.find_children("*", "CollisionShape3D", false, false)
		var mitte := (form[0] as Node3D).global_position if not form.is_empty() else koerper.global_position
		var strahl := PhysicsRayQueryParameters3D.create(mitte + Vector3(0, 3.0, 0), mitte, koerper.collision_layer)
		var t := b.get_world_3d().direct_space_state.intersect_ray(strahl)
		pruefe(not t.is_empty() and koerper.disable_mode == CollisionObject3D.DISABLE_MODE_KEEP_ACTIVE, "fester Körper im schlafenden Bereich bleibt fest")
	# Zombie im schlafenden Bereich: unsichtbar, ohne Animation, läuft aber weiter
	var kantine: Rect2 = BunkerPlan.raum("kantine").rechteck
	var labor: Rect2 = BunkerPlan.raum("lazarett").rechteck
	_spieler_hin(sp, Vector3(labor.get_center().x, 0.05, labor.get_center().y), 1.0, false)
	await warte(0.1)
	pruefe(rs.ist_wach(BunkerPlan.LAZARETT) and rs.ist_wach(BunkerPlan.REAKTOR) and rs.ist_wach(BunkerPlan.STIMMLABOR) and rs.ist_wach(BunkerPlan.STOLLEN),
		"im Lazarett wachen es selbst und seine Nachbarn sofort auf")
	pruefe(rs.ist_wach(BunkerPlan.EINGANG), "die Schachthalle schläft nicht sofort ein (kein Hin und Her an der Tür)")
	pruefe(await warte_bis(func(): return not rs.ist_wach(BunkerPlan.EINGANG) and not rs.ist_wach(BunkerPlan.KAUE), Raumschlaf.EINSCHLAFEN_NACH + 1.0),
		"… nach einer Weile schläft sie ein")
	var z := _sucher(b, sp, Vector3(kantine.get_center().x - 3.0, 0.05, kantine.get_center().y))
	z.suchen_bei(Vector3(kantine.get_center().x + 4.0, 0.0, kantine.get_center().y + 2.0), 0, true)
	await warte(Raumschlaf.ZOMBIE_TAKT * 2.0 + 0.1)
	var start := z.global_position
	pruefe(z.schlaeft and not z._figur.visible and not z._anim.active, "Zombie im schlafenden Bereich ist unsichtbar und ohne Animation")
	await warte(1.2)
	pruefe(z.global_position.distance_to(start) > 0.4, "… läuft aber weiter (%.2f m)" % z.global_position.distance_to(start))
	_spieler_hin(sp, Vector3(kantine.get_center().x, 0.05, kantine.get_center().y - 5.0), 1.0, false)
	pruefe(await warte_bis(func(): return not z.schlaeft, 1.0) and z._figur.visible and z._anim.active, "kommt man näher, ist er wieder ganz da")
	z.queue_free()
	# Etagen: In der Hängebank wachen Schachthalle und Empfangshalle über den Schacht, auf der Chefetage schläft die
	# ganze untere Etage
	var bank: Rect2 = BunkerPlan.raum("haengebank").rechteck
	_spieler_hin(sp, Vector3(bank.get_center().x + 3.0, BunkerPlan.ETAGE_HOEHE + 0.05, bank.end.y - 1.5), 1.0, false)
	await warte(0.1)
	pruefe(rs.ist_wach(BunkerPlan.EINGANG) and rs.ist_wach(BunkerPlan.EMPFANG) and rs.ist_wach(BunkerPlan.LEITSTAND), "in der Hängebank: Schacht nach unten und oben ist wach")
	var empfang: Rect2 = BunkerPlan.raum("empfang").rechteck
	_spieler_hin(sp, Vector3(empfang.get_center().x, BunkerPlan.CHEF_Y + 0.05, empfang.end.y - 2.0), 1.0, false)
	var unten_schlaeft := func() -> bool:
		for bereich in BunkerPlan.NAMEN.size():
			if BunkerPlan.etage_des_bereichs(bereich) == 0 and rs.ist_wach(bereich):
				return false
		return true
	pruefe(await warte_bis(unten_schlaeft, Raumschlaf.EINSCHLAFEN_NACH + 2.0), "auf der Chefetage schläft die ganze untere Etage")
	# Die Melder in den Öffnungen sieht nur die Kamera (nicht die Spiegelungssonden, sonst weckt jede Aufnahme mehr)
	var melder := rs.find_children("*", "VisibleOnScreenNotifier3D", false, false)
	pruefe(melder.size() == BunkerPlan.durchblicke().size(), "ein Melder je Öffnung (%d)" % melder.size())
	pruefe(melder.all(func(m): return m.layers == Raumschlaf.EBENE_MELDER) and b._sonden.all(func(s): return s.cull_mask & Raumschlaf.EBENE_MELDER == 0),
		"Spiegelungssonden sehen die Melder nicht")
	rs.abschalten(true)
	await process_frame
	var alle_wach := true
	for bereich in BunkerPlan.NAMEN.size():
		alle_wach = alle_wach and rs.ist_wach(bereich) and (rs.halter[bereich] as Node3D).visible
	pruefe(alle_wach, "abgeschaltet ist alles wach")
	rs.abschalten(false)
	sp.global_position = vorher
	sp.velocity = Vector3.ZERO
	sp.reset_physics_interpolation()
	await warte(0.1)


## Zombie für die Tarnung: ohne Schaden, schon aus dem Einstieg heraus. Er sucht nach der Witterung.
## Bauteil, Schussspur, Treffer und Tod jeder Resonanz (magie/resonanzoptik.gd, schussspur.gd, resonanztreffer.gd, resonanztod.gd).
func teste_resonanz_aussehen(b: Bunker) -> void:
	var sp := b.spieler
	var w := sp.waffe
	for art: String in Resonanz.ARTEN:
		for stufe in [1, 2]:
			w.resonanz_setzen(art, stufe)
			pruefe(w._optik != null and w._optik.art == art and w._optik.stufe == stufe and w._optik.get_child_count() > 1,
				"%s %d: eigenes Bauteil an der Waffe" % [art, stufe])
			pruefe((w._optik._licht != null) == (stufe == 2), "%s %d: Lichtschein nur auf Stufe II" % [art, stufe])
			pruefe(w._optik._glut != null and _hat_glut(w._modell), "%s %d: Glut im Metall der Waffe" % [art, stufe])
			var teil: String = {"singularitaet": "kardan", "ueberspannung": "spule", "kristallsaat": "kristall", "zeitriss": "zahnrad"}.get(art, "")
			if teil != "":
				pruefe(w._optik.find_children("*", "MeshInstance3D", true, false).any(
					func(m: MeshInstance3D) -> bool: return m.mesh != null and m.mesh.resource_name.begins_with(teil)),
					"%s %d: Bauteil aus Blender (%s)" % [art, stufe, teil])
	pruefe(float(w._optik._glut.get_shader_parameter("weite")) > 0.1, "der Befall kennt die Größe der Waffe (%s)" % Arsenal.kennung(w.daten))
	w.stufe_setzen("ueberspannung", 6)
	w.stufe_setzen("ueberspannung", 7)
	pruefe(float(w._optik._glut.get_shader_parameter("wuchs")) < Befall.WUCHS_WAFFE[7], "Aufstieg: der Befall steht erst wie vorher …")
	pruefe(await warte_bis(func(): return w._optik._wachstum < 0.0, 4.0) and is_equal_approx(float(w._optik._glut.get_shader_parameter("wuchs")), Befall.WUCHS_WAFFE[7]),
		"… und frisst sich dann in der Hand weiter")
	await process_frame
	await process_frame
	# Schussspur: jede Resonanz legt Knoten in die Welt, die nach kurzer Zeit wieder weg sind
	var welt := current_scene
	for art: String in Resonanz.ARTEN:
		var vorher := welt.get_child_count()
		Schussspur.zeichnen(welt, art, 2, sp.global_position + Vector3(0, 1.5, 0), sp.global_position + Vector3(0, 1.5, -12), Color.WHITE)
		pruefe(welt.get_child_count() > vorher, "%s zeichnet eine Schussspur" % art)
	# Treffer leuchtet den Zombie auf, tödliche Treffer starten den eigenen Tod
	Wirkung.immer = true
	var kills_vorher: int = b.regie.statistik.kills
	var liegen: Array[Zombie] = []
	for art: String in Resonanz.ARTEN:
		w.resonanz_setzen(art, 2)
		var z := _sucher(b, sp, sp.global_position + Vector3(2.5, 0, 2.5))
		z.leben = 1.0e7   # Kristalle, Soglöcher und Seelenlichter der vorigen Resonanzen töten ihn nicht vorzeitig
		liegen.append(z)
		z.set_physics_process(false)
		await process_frame
		var punkt := z.global_position + Vector3(0, 1, 0)
		Wirkung.ausloesen(w, z, 1.0, &"koerper", punkt, Vector3.RIGHT, false)
		pruefe(z._figur.koerper.material_overlay != null, "%s: Treffer lässt den Zombie aufleuchten" % art)
		z.leben = 1.0
		var tot := z.treffer(10.0, &"koerper", punkt, Vector3.RIGHT)
		Wirkung.ausloesen(w, z, 10.0, &"koerper", punkt, Vector3.RIGHT, tot)
		pruefe(z.has_meta(Resonanztod.TOD_META) and Resonanztod.laufende() > 0, "%s: eigener Tod läuft" % art)
		if art in ["singularitaet", "kristallsaat", "zeitriss"]:
			pruefe(z.is_queued_for_deletion(), "%s: der Zombie wird zur Statue und verschwindet" % art)
		elif art in ["ueberspannung", "seelenfaden"]:
			pruefe(z._figur.koerper.material_override != null, "%s: der Körper verwandelt sich" % art)
	await warte(2.2)
	# unter Last laufen die Tweens etwas nach: kurz Luft lassen, statt auf die Wanduhr zu vertrauen
	pruefe(await warte_bis(func(): return Resonanztod.laufende() == 0, 3.0), "alle Resonanz-Tode sind nach zwei Sekunden vorbei")
	_resonanzen_abraeumen()
	for z in liegen:
		if is_instance_valid(z):
			z.queue_free()
	Wirkung.immer = false
	w.resonanz_setzen("", 0)
	pruefe(w._optik == null, "ohne Resonanz kein Bauteil")
	pruefe(not _hat_glut(w._modell), "ohne Resonanz keine Glut")
	b.regie.statistik.kills = kills_vorher


## true, wenn ein Netz des Modells den Befall der Resonanz trägt (Befall.an_waffe).
func _hat_glut(modell: Node) -> bool:
	for m: MeshInstance3D in modell.find_children("*", "MeshInstance3D", true, false):
		if m.material_overlay is ShaderMaterial and (m.material_overlay as ShaderMaterial).shader == Befall.WAFFE:
			return true
	return false


func _sucher(welt: Node3D, sp: Spieler, ort: Vector3) -> Zombie:
	var z := Zombie.new().einrichten({"sorte": ZombieKoerper.VARIANTEN[0], "leben": 500.0, "tempo": 1.6,
		"gang": Wellen.Gang.SCHLURFEN, "schaden": 0.0, "ziel": sp})
	welt.add_child(z)
	z.global_position = ort
	z.reset_physics_interpolation()
	z._aufgetaucht()
	return z


func _spieler_hin(sp: Spieler, ort: Vector3, sichtbarkeit: float, geduckt: bool) -> void:
	sp.global_position = ort
	sp.velocity = Vector3.ZERO
	sp.reset_physics_interpolation()
	sp.kopf.global_position = ort + Vector3(0, Spieler.KOPF_DUCKEN if geduckt else Spieler.KOPF_STEHEN, 0)
	sp.tarnung.sichtbarkeit = sichtbarkeit
	sp.tarnung.duckt = geduckt


func teste_verstecken(b: Bunker) -> void:
	var r := b.regie
	var sp := b.spieler
	r.vorbei = true   # die Regie ruht, damit keine anderen Zombies dazwischenkommen
	for k: Zombie in r.lebend.duplicate():
		k.zurueckziehen()
	await process_frame
	pruefe(b.hud.versteck != null and b.hud.versteck.visible, "HUD zeigt die Tarnung")
	if b.hud.versteck:
		pruefe(b.hud.versteck.size == b.hud.versteck.get_viewport_rect().size, "Tarnungsanzeige füllt das Bild (%s)" % b.hud.versteck.size)
	# Licht im Bunker: im Schein des Schachts hell, hinten in der Brecherhalle dunkel
	sp.global_position = BunkerPlan.strecken(Vector3(5.0, 0.05, 6.0))
	sp.reset_physics_interpolation()
	await warte(0.4)
	var hell := sp.tarnung.umgebungslicht   # ohne die Lampe am eigenen Helm
	var s_hell := sp.tarnung.sichtbarkeit
	sp.global_position = BunkerPlan.strecken(Vector3(-30.9, 0.05, 10.9))
	sp.reset_physics_interpolation()
	await warte(0.4)
	pruefe(hell > 0.5 and sp.tarnung.umgebungslicht < hell * 0.2, "Schachthalle hell, Ecke in der Brecherhalle dunkel (%.2f / %.2f)" % [hell, sp.tarnung.umgebungslicht])
	pruefe(sp.tarnung.sichtbarkeit < s_hell, "im Dunkeln ist der Spieler schlechter zu sehen")
	# Lichtmesser: eigene Lampe weit außerhalb des Bunkers, eine Wand wirft Schatten
	var lampe := OmniLight3D.new()
	lampe.omni_range = 9.0
	lampe.light_energy = 2.4
	lampe.omni_attenuation = 1.2
	b.add_child(lampe)
	lampe.global_position = Vector3(100, 3, 100)
	var wand := StaticBody3D.new()
	var form := CollisionShape3D.new()
	var kasten := BoxShape3D.new()
	kasten.size = Vector3(6, 4, 0.3)
	form.shape = kasten
	wand.add_child(form)
	b.add_child(wand)
	wand.global_position = Vector3(100, 2, 103)
	await physics_frame
	await physics_frame
	var lm := sp.lichtmesser
	lm.neu_suchen()
	var hoehen := func(x: float, z: float) -> Array[Vector3]:
		return [Vector3(x, 0.5, z), Vector3(x, 1.6, z)]
	var unter := lm.messen(hoehen.call(100.0, 100.0))
	var frei := lm.messen(hoehen.call(100.0, 95.5))
	var schatten := lm.messen(hoehen.call(100.0, 104.5))
	pruefe(unter > frei and frei > 0.05, "unter der Lampe am hellsten (%.2f / %.2f)" % [unter, frei])
	pruefe(schatten < frei * 0.3, "hinter der Wand ist es dunkel (%.2f / %.2f)" % [schatten, frei])
	pruefe(lm.messen(hoehen.call(100.0, 120.0)) == 0.0, "außer Reichweite kein Licht")
	# Neue und entfernte Lampen merkt der Lichtmesser ohne neue Suche durch die ganze Map (die ruckelte)
	var neu := OmniLight3D.new()
	b.add_child(neu)
	pruefe(lm.lampen.has(neu), "eine neue Lampe zählt sofort mit")
	b.remove_child(neu)
	pruefe(not lm.lampen.has(neu), "eine entfernte Lampe zählt nicht mehr")
	neu.free()
	var eigen := OmniLight3D.new()
	sp.add_child(eigen)
	pruefe(not lm.lampen.has(eigen), "eigene Lichter des Spielers zählen nicht")
	eigen.free()
	lampe.queue_free()
	wand.queue_free()
	r.vorbei = false
	await process_frame


## Testraum für die Tarnung: ebener Boden (30 × 30 m), eine Mauer (4 m breit, 3 m hoch, bei z = 0), Wegfindung und
## ein Spieler. Unabhängig vom Bunker, damit Umbauten der Map diese Tests nicht berühren.
func _testraum() -> Node3D:
	var raum := Node3D.new()
	raum.name = "Testraum"
	var quelle := NavigationMeshSourceGeometryData3D.new()
	for teil: Array in [[Vector3(0, -0.25, 0), Vector3(30, 0.5, 30)], [Vector3(0, 1.5, 0), Vector3(4, 3, 0.4)]]:
		var ort: Vector3 = teil[0]
		var groesse: Vector3 = teil[1]
		var koerper := StaticBody3D.new()
		var form := CollisionShape3D.new()
		var kasten := BoxShape3D.new()
		kasten.size = groesse
		form.shape = kasten
		koerper.add_child(form)
		koerper.position = ort
		raum.add_child(koerper)
		quelle.add_faces(Bau.quader_flaechen(groesse), Transform3D(Basis.IDENTITY, ort))
	var netz := NavigationMesh.new()
	netz.agent_radius = 0.5
	netz.agent_height = 1.75
	netz.agent_max_climb = 0.25
	netz.cell_size = 0.25
	netz.cell_height = 0.25
	NavigationServer3D.bake_from_source_geometry_data(netz, quelle)
	var region := NavigationRegion3D.new()
	region.navigation_mesh = netz
	raum.add_child(region)
	var sp := Spieler.new()
	sp.name = "Spieler"
	sp.position = Vector3(0, 0.05, 8)
	raum.add_child(sp)
	return raum


func _jagt(z: Zombie) -> bool:
	return z.zustand == Zombie.Zustand.JAGEN or z.zustand == Zombie.Zustand.ANGRIFF


func teste_tarnung_im_testraum() -> void:
	if current_scene:
		current_scene.queue_free()
	for i in 3:
		await process_frame
	var raum := _testraum()
	root.add_child(raum)
	current_scene = raum
	for i in 6:
		await physics_frame
	var sp: Spieler = raum.get_node("Spieler")
	var t := sp.tarnung
	var karte := raum.get_world_3d().navigation_map
	pruefe(NavigationServer3D.map_get_path(karte, Vector3(-8, 0, 3), Vector3(8, 0, -3), true).size() > 1, "Testraum hat Wegfindung")
	# der Test steuert die Sichtbarkeit selbst (headless lässt sich Strg nicht drücken)
	sp.set_process(false)
	Engine.time_scale = 3.0
	var versteckt := Tarnung.berechne(0.0, true, 0.0)
	var sichtbar := Tarnung.berechne(2.0, false, Spieler.TEMPO_GEHEN)
	# 1) Witterung: ein neuer Zombie ohne Spur streift im weiten Umkreis, nicht direkt zum Spieler
	_spieler_hin(sp, Vector3(3.0, 0.05, 8.0), versteckt, true)
	t.neu_wittern()
	var w := _sucher(raum, sp, Vector3(-10.0, 0.05, -10.0))
	pruefe(w.zustand == Zombie.Zustand.SUCHEN and w.such_grund == Zombie.Grund.WITTERUNG, "ohne Sicht auf den Spieler streift der Zombie herum")
	pruefe(w.spur.distance_to(sp.global_position) >= Tarnung.WITTERUNG_WEIT * Tarnung.WITTERUNG_INNEN - 0.1,
		"die Witterung führt nicht direkt zum Spieler (%.1f m)" % w.spur.distance_to(sp.global_position))
	pruefe(t.anzeige(t.uhr) == "Versteckt", "herumstreifende Zombies verraten nichts: Anzeige „Versteckt“")
	w.zurueckziehen()
	# 2) versteckt: ein suchender Zombie läuft in 2,5 m Abstand vorbei
	_spieler_hin(sp, Vector3(3.0, 0.05, 6.0), versteckt, true)
	var z := _sucher(raum, sp, Vector3(-8.0, 0.05, 3.5))
	z.suchen_bei(Vector3(8.0, 0, 3.5), 0)
	pruefe(await warte_bis(func(): return z.global_position.x > 6.5, 30.0), "Zombie läuft an der Stelle vorbei (x = %.1f)" % z.global_position.x)
	pruefe(z.zustand == Zombie.Zustand.SUCHEN and z.aufmerksamkeit < 1.0, "versteckt im Dunkeln: Zombie läuft weiter")
	pruefe(not t.gejagt(t.uhr), "Anzeige zeigt nicht „Entdeckt“")
	# 3) im Licht und in Bewegung: derselbe Zombie entdeckt ihn, sobald er in die Richtung sieht
	t.sichtbarkeit = sichtbar
	z.suchen_bei(z.global_position, 0)   # stehen bleiben …
	await warte(0.3)
	z.rotation.y = atan2(sp.global_position.x - z.global_position.x, sp.global_position.z - z.global_position.z)   # … und hinsehen
	pruefe(await warte_bis(func(): return _jagt(z), 4.0), "sichtbar: Zombie entdeckt den Spieler")
	pruefe(t.anzeige(t.uhr) == Tarnung.ENTDECKT, "Anzeige „Entdeckt“")
	# 4) wieder versteckt und weiter weg: er verliert die Spur, sucht an der letzten Stelle, Anzeige „Gesucht“
	var letzte := sp.global_position
	_spieler_hin(sp, Vector3(-9.0, 0.05, 10.0), versteckt, true)
	pruefe(await warte_bis(func(): return z.zustand == Zombie.Zustand.SUCHEN, Tarnung.VERLIEREN + 3.0), "versteckt: Zombie verliert den Spieler")
	pruefe(z.such_grund == Zombie.Grund.VERLOREN and z.spur.distance_to(letzte) < 6.0, "er sucht dort, wo er ihn zuletzt gesehen hat")
	pruefe(await warte_bis(func(): return t.anzeige(t.uhr) == Tarnung.GESUCHT, 1.0), "Anzeige „Gesucht“ (%s)" % t.anzeige(t.uhr))
	z.zurueckziehen()
	# 5) hinter einer Mauer verliert ein jagender Zombie den Spieler, auch aus der Nähe und wenn der gut zu sehen wäre
	_spieler_hin(sp, Vector3(0.0, 0.05, -1.5), sichtbar, false)
	var m := _sucher(raum, sp, Vector3(0.0, 0.05, 2.0))
	m.entdecken(false)
	m.spur = m.global_position
	pruefe(_jagt(m), "Zombie vor der Mauer jagt")
	pruefe(not m.sieht_frei(m.global_position + Vector3(0, Zombie.AUGEN, 0)), "die Mauer verdeckt den Spieler")
	pruefe(await warte_bis(func(): return m.zustand == Zombie.Zustand.SUCHEN, Tarnung.VERLIEREN + 2.0), "ohne freie Sicht verliert er die Spur (3,5 m durch die Mauer)")
	m.zurueckziehen()
	# 6) direkt daneben hilft kein Schatten, durch die Mauer aber schon
	_spieler_hin(sp, Vector3(-6.0, 0.05, 6.0), versteckt, true)
	var nah := _sucher(raum, sp, Vector3(-6.0, 0.05, 7.4))
	nah.suchen_bei(Vector3(-6.0, 0, 3.0), 0)   # läuft direkt auf das Versteck zu
	pruefe(await warte_bis(func(): return _jagt(nah), 2.0), "direkt neben dem Zombie wird man entdeckt, auch im Dunkeln")
	nah.zurueckziehen()
	_spieler_hin(sp, Vector3(0.0, 0.05, -0.55), versteckt, false)
	var wand := _sucher(raum, sp, Vector3(0.0, 0.05, 0.55))
	wand.suchen_bei(wand.global_position, 0)
	await warte(1.5)
	pruefe(not _jagt(wand), "durch die Mauer bemerkt er niemanden, auch nicht aus 1 m")
	wand.zurueckziehen()
	# 7) wer entdeckt, knurrt: Zombies in der Nähe kommen nachsehen, jagen aber nicht blind mit
	_spieler_hin(sp, Vector3(6.0, 0.05, 9.0), versteckt, true)
	var a := _sucher(raum, sp, Vector3(6.0, 0.05, 5.0))
	var b := _sucher(raum, sp, Vector3(2.0, 0.05, 3.0))
	b.suchen_bei(Vector3(-2.0, 0, 1.0), 0)
	a.entdecken()
	pruefe(_jagt(a), "der erste Zombie jagt")
	pruefe(b.zustand == Zombie.Zustand.SUCHEN and b.alarmiert and b.such_grund == Zombie.Grund.GERAEUSCH, "der zweite hört das Knurren und kommt nachsehen")
	pruefe(b.spur.distance_to(sp.global_position) < 1.0, "er läuft dorthin, wo der erste den Spieler sieht")
	a.zurueckziehen()
	b.zurueckziehen()
	# 8) Lärm: ein Schuss lockt Zombies in Hörweite an, nahe wissen genau Bescheid
	_spieler_hin(sp, Vector3(5.0, 0.05, 9.0), versteckt, true)
	var fern := _sucher(raum, sp, Vector3(-5.5, 0.05, 1.5))
	fern.suchen_bei(Vector3(-6.0, 0, 1.0), 0)
	var dicht := _sucher(raum, sp, Vector3(3.0, 0.05, 6.5))
	dicht.suchen_bei(Vector3(3.0, 0, 4.0), 0)
	await warte(0.3)
	pruefe(fern.zustand == Zombie.Zustand.SUCHEN and dicht.zustand == Zombie.Zustand.SUCHEN, "vor dem Schuss suchen beide")
	Tarnung.laerm(raum.get_tree(), sp.global_position, Tarnung.LAERM_SCHUSS)
	pruefe(_jagt(dicht), "naher Zombie hört genau, wo der Schuss fiel")
	pruefe(fern.zustand == Zombie.Zustand.SUCHEN and fern.alarmiert and fern.spur.distance_to(sp.global_position) < 2.0,
		"fernerer Zombie läuft zum Lärm (%s)" % fern.spur)
	dicht.zurueckziehen()
	pruefe(await warte_bis(func(): return t.anzeige(t.uhr) == Tarnung.GEHOERT, 1.0), "Anzeige „Gehört“ (%s)" % t.anzeige(t.uhr))
	# 9) ein Treffer verrät den Schützen
	fern.suchen_bei(Vector3(-6.0, 0, 1.0), 0)
	fern.treffer(5.0, &"koerper", fern.global_position, Vector3.FORWARD)
	pruefe(_jagt(fern), "getroffen: Zombie weiß, wo der Spieler ist")
	fern.zurueckziehen()
	Engine.time_scale = 1.0
	# Testraum ganz abräumen (samt Wegfindung), bevor das Hauptmenü kommt
	raum.queue_free()
	current_scene = null
	for i in 6:
		await physics_frame


## Skilltree im Bunker: gelernte Stufen kommen bei Leben, Nachladen, Kopfschuss, Sprint, Anzug, Startpunkten und Rohrpost an.
func teste_skilltree_im_bunker(b: Bunker) -> void:
	var sp := b.spieler
	var maximum := sp.gesundheit.maximum
	var laden := sp.nachlade_faktor
	var stand := b.konto.stand
	pruefe(sp.kopfschuss_faktor == 1.0 and sp.sprint_faktor == 1.0 and sp.anzug.plaetze == Anzug.PLAETZE
		and b.rohrpost.sonder_chance == Rohrpost.SONDER_CHANCE, "ohne Skilltree alles wie vorher")
	var baum := Steuerung.skilltree
	baum.stufen = {"zaeh": 2, "ruhige_hand": 3, "schnellgriff": 1, "kriegskasse": 1, "lange_beine": 1, "anzugtasche": 1, "glueckskapsel": 2}
	b._skilltree_anwenden()
	pruefe(is_equal_approx(sp.gesundheit.maximum, maximum + 30.0) and sp.gesundheit.wert == sp.gesundheit.maximum, "Zäh: mehr Leben")
	pruefe(is_equal_approx(sp.nachlade_faktor, laden / 1.08), "Schnellgriff: schneller nachladen")
	pruefe(is_equal_approx(sp.kopfschuss_faktor, 1.3) and is_equal_approx(sp.sprint_faktor, 1.06), "Ruhige Hand und Lange Beine wirken")
	pruefe(sp.anzug.plaetze == Anzug.PLAETZE + 1 and b.konto.stand == stand + 250, "Anzugtasche und Kriegskasse wirken")
	pruefe(is_equal_approx(b.rohrpost.sonder_chance, Rohrpost.SONDER_CHANCE * 1.7), "Glückskapsel: öfter Sonderwaffen")
	baum.stufen = {}
	sp.gesundheit.maximum = maximum
	sp.gesundheit.wert = minf(sp.gesundheit.wert, maximum)
	sp.nachlade_faktor = laden
	sp.kopfschuss_faktor = 1.0
	sp.sprint_faktor = 1.0
	sp.anzug.plaetze = Anzug.PLAETZE
	b.konto.stand = stand
	b.rohrpost.sonder_chance = Rohrpost.SONDER_CHANCE


## Zombie für die Talente-Tests: steht still, zählt zur Partie (Kills laufen über Regie.kill).
func _talent_zombie(b: Bunker, roh: Vector3, leben: float, art := "") -> Zombie:
	var werte := {"sorte": ZombieKoerper.VARIANTEN[0], "leben": leben, "tempo": 1.0, "gang": Wellen.Gang.SCHLURFEN,
		"schaden": 0.0, "ziel": b.spieler}
	if art != "":
		werte = Spezialgegner.werte(art, werte)
		werte.leben = leben
	var z := Zombie.new().einrichten(werte)
	Spezialgegner.ausstatten(z)
	b.add_child(z)
	z.global_position = BunkerPlan.strecken(roh)
	z.reset_physics_interpolation()
	z._aufgetaucht()
	z.set_physics_process(false)
	b.regie.anmelden(z)
	return z


## Skilltree-Knoten, die während der Partie wirken (skilltree/talente.gd), mit allem gelernt.
func teste_talente(b: Bunker) -> void:
	var sp := b.spieler
	var r := b.regie
	var t := b.talente
	pruefe(t != null and r.has_signal("kill"), "Talente laufen im Bunker")
	if t == null:
		return
	r.set_physics_process(false)
	for k: Zombie in r.lebend.duplicate():
		k.zurueckziehen()
	await process_frame
	var baum := Steuerung.skilltree
	var splitter_vorher := baum.splitter
	var statistik_vorher := r.statistik.duplicate()
	baum.stufen = {}
	for id: String in Skilltree.KNOTEN:
		baum.stufen[id] = Skilltree.max_stufe(id)
	t.einrichten(b)
	Talente.immer = true
	var zurueck := sp.global_position
	sp.global_position = BunkerPlan.strecken(Vector3(4.5, 0.05, 11.0))
	sp.reset_physics_interpolation()
	var normal := Wellen.leben(maxi(r.welle, 1), r.stufe)
	# Kopfschuss-Kill: Kopfgeld, Kaltes Blut, Lebensfunke
	var z := _talent_zombie(b, Vector3(4.5, 0.05, 8.0), normal)
	var waffe := sp.waffe
	waffe.magazin.inhalt = 1
	waffe.magazin.reserve = maxi(waffe.magazin.reserve, 20)
	sp.gesundheit.wert = 50.0
	var stand := b.konto.stand
	z.treffer(normal * 3.0, &"kopf", z.global_position, Vector3.FORWARD)
	pruefe(b.konto.stand >= stand + Konto.KILL_KOPF + 60, "Kopfgeld: Kopfschuss-Kill bringt 60 Punkte mehr (%d)" % (b.konto.stand - stand))
	pruefe(waffe.magazin.inhalt == mini(3, waffe.magazin.groesse), "Kaltes Blut: zwei Patronen gleich ins Magazin (%d)" % waffe.magazin.inhalt)
	pruefe(is_equal_approx(sp.gesundheit.wert, 59.0), "Lebensfunke: Kill heilt 9 Leben (%.1f)" % sp.gesundheit.wert)
	# Abpraller: ein Kopfschuss springt von Kopf zu Kopf und tötet alle drei
	var kette: Array[Zombie] = []
	for x in [1.0, 3.0, 5.0]:
		kette.append(_talent_zombie(b, Vector3(x, 0.05, 9.5), normal))
	var raum := b.get_world_3d().direct_space_state
	var frei := true
	for i in 2:
		frei = frei and raum.intersect_ray(PhysicsRayQueryParameters3D.create(Talente._kopf_von(kette[i]), Talente._kopf_von(kette[i + 1]), 1)).is_empty()
	pruefe(frei, "Testaufbau: die Köpfe sehen sich")
	kette[0].treffer(normal * 3.0, &"kopf", Talente._kopf_von(kette[0]), Vector3.FORWARD)
	pruefe(await warte_bis(func(): return kette.all(func(k): return not is_instance_valid(k) or (k as Zombie).ist_tot()), 2.0),
		"Abpraller: Kopfschuss springt weiter und tötet die Kette")
	# Jagdfieber: fünf Kills in kurzer Zeit, dann leert sich das Magazin nicht
	t.fieber_bis = -1.0
	t._serie.clear()
	for i in Talente.FIEBER_KILLS:
		t._serie_zaehlen()
	pruefe(t.fiebert(), "Jagdfieber nach fünf schnellen Kills")
	waffe.magazin.inhalt = 0
	await physics_frame
	await physics_frame
	pruefe(waffe.magazin.inhalt == waffe.magazin.groesse, "im Jagdfieber bleibt das Magazin voll")
	t.fieber_bis = -1.0
	# Funkenschlag und Kernbruch treffen Zombies in der Nähe
	var zaeh: Array[Zombie] = [_talent_zombie(b, Vector3(3.5, 0.05, 8.5), 100000.0), _talent_zombie(b, Vector3(5.5, 0.05, 8.5), 100000.0)]
	t.funkenschlag(sp.global_position + Vector3(0, 1.1, 0), 3)
	pruefe(zaeh.all(func(k: Zombie): return k.leben < 100000.0), "Funkenschlag trifft nahe Zombies")
	var vorher := zaeh.map(func(k: Zombie): return k.leben)
	t.kernbruch()
	pruefe(zaeh[0].leben < vorher[0] and zaeh[1].leben < vorher[1], "Kernbruch trifft jeden Zombie in Reichweite")
	# Adrenalin und Dickes Fell beim Treffer
	var nah := _talent_zombie(b, Vector3(4.5, 0.05, 10.0), 100000.0)
	sp.gesundheit.wert = sp.gesundheit.maximum
	var tempo := sp.sprint_faktor
	sp.schaden_nehmen(20.0, nah.global_position)
	pruefe(is_equal_approx(sp.gesundheit.wert, sp.gesundheit.maximum - 20.0 + 20.0 * 0.24), "Dickes Fell: ein Teil des Schlags heilt gleich (%.1f)" % sp.gesundheit.wert)
	pruefe(is_equal_approx(sp.sprint_faktor, tempo * 1.3) and nah._festgenietet > 0.0, "Adrenalin: schneller und nahe Zombies taumeln")
	Engine.time_scale = 4.0
	pruefe(await warte_bis(func(): return is_equal_approx(sp.sprint_faktor, tempo), 3.0), "Adrenalin lässt wieder nach")
	Engine.time_scale = 1.0
	# Zweites Herz: ein tödlicher Schlag lässt den Spieler stehen
	sp.anzug.injektor_bereit = false
	t.herz_ab = 0.0
	sp.gesundheit.wert = 5.0
	sp.schaden_nehmen(1000.0, nah.global_position)
	pruefe(not sp.tot and sp.gesundheit.wert > sp.gesundheit.maximum * 0.4, "Zweites Herz: der Spieler steht wieder")
	pruefe(not t.herz_bereit() and not sp.anzug.injektor_bereit, "Zweites Herz lädt erst wieder nach")
	t._welle_beginnt(9)
	pruefe(t.herz_bereit(), "neue Welle: Zweites Herz wieder bereit")
	# Bunkerzins am Wellenende
	b.konto.stand = 1000
	t._welle_endet(1)
	pruefe(b.konto.stand == 1120, "Bunkerzins: 12 %% Zinsen am Wellenende (%d)" % b.konto.stand)
	# Kernmagnet: Spezialgegner lassen Kernsplitter fallen, die man einsammelt
	var horcher := _talent_zombie(b, Vector3(4.5, 0.05, 9.0), 50.0, "horcher")
	var splitter := baum.splitter
	horcher.treffer(1000.0, &"koerper", horcher.global_position, Vector3.FORWARD)
	var funde := b.find_children("*", "Splitterfund", false, false)
	pruefe(funde.size() == 2, "Kernmagnet: Spezialgegner lässt zwei Kernsplitter fallen (%d)" % funde.size())
	pruefe(await warte_bis(func(): return b.find_children("*", "Splitterfund", false, false).is_empty(), 4.0), "Kernsplitter fliegen zum Spieler")
	pruefe(baum.splitter == splitter + 2 and t.funde == 2, "eingesammelte Kernsplitter sind gutgeschrieben")
	# aufräumen
	for k: Zombie in zaeh + [nah]:
		k.zurueckziehen()
	Talente.immer = false
	baum.stufen = {}
	baum.splitter = splitter_vorher
	t.einrichten(b)
	t.funde = 0
	r.statistik = statistik_vorher
	sp.gesundheit.wert = sp.gesundheit.maximum
	sp.global_position = zurueck
	sp.reset_physics_interpolation()
	await process_frame
	r.set_physics_process(true)


## Tiefenschicht und Kuriositäten im Bunker: ausgerüstete Perks und eingeschaltete Spielereien wirken während der Partie.
func teste_tiefenschicht(b: Bunker) -> void:
	var sp := b.spieler
	var r := b.regie
	var t := b.talente
	if t == null:
		return
	r.set_physics_process(false)
	for k: Zombie in r.lebend.duplicate():
		k.zurueckziehen()
	await process_frame
	var baum := Steuerung.skilltree
	var splitter_vorher := baum.splitter
	var statistik_vorher := r.statistik.duplicate()
	var zurueck := sp.global_position
	sp.global_position = BunkerPlan.strecken(Vector3(4.5, 0.05, 11.0))
	sp.reset_physics_interpolation()
	baum.stufen = {}
	baum.an = {}
	for id in ["kopfjaeger", "letzte_kugel", "patronengurt", "zielmarke", "atempause", "notration", "gegenwehr", "kernlese"]:
		baum.stufen[id] = Skilltree.max_stufe(id)
		baum.an[id] = true
	for id in ["konfetti", "quietschen", "ansager"]:
		baum.stufen[id] = 1
		baum.an[id] = true
	t.einrichten(b)
	t.gefecht_bis = -1.0   # Letztes Gefecht aus teste_talente ist vorbei
	t.fieber_bis = -1.0
	pruefe(t.spielereien != null and t.spielereien.an("konfetti") and not t.spielereien.an("mond"), "Spielereien laufen mit den Schaltern")
	var normal := Wellen.leben(maxi(r.welle, 1), r.stufe)
	var waffe := sp.waffe
	var faktor := sp.kopfschuss_faktor
	# Kopfschuss-Kill mit der letzten Patrone: Letzte Kugel und Kopfjäger
	waffe.magazin.inhalt = 0
	var stand := b.konto.stand
	var z := _talent_zombie(b, Vector3(4.5, 0.05, 8.0), normal)
	z.treffer(normal * 3.0, &"kopf", z.global_position, Vector3.FORWARD)
	pruefe(b.konto.stand >= stand + Konto.KILL_KOPF + 150, "Letzte Kugel: +150 Punkte (%d)" % (b.konto.stand - stand))
	pruefe(is_equal_approx(sp.kopfschuss_faktor, faktor + 0.12), "Kopfjäger: Serie macht Kopfschüsse stärker (%.2f)" % sp.kopfschuss_faktor)
	z = _talent_zombie(b, Vector3(4.5, 0.05, 8.0), normal)
	z.treffer(normal * 3.0, &"koerper", z.global_position, Vector3.FORWARD)
	pruefe(is_equal_approx(sp.kopfschuss_faktor, faktor), "Kopfjäger: ein Körper-Kill bricht die Serie")
	# Patronengurt und Kernlese zählen Kills
	waffe.magazin.inhalt = waffe.magazin.groesse
	var reserve := waffe.magazin.reserve
	sp.granaten.hand = 0
	t._gurt = Talente.GURT_JEDER[1] - 1
	t._lese = Talente.LESE_JEDER[1] - 1
	z = _talent_zombie(b, Vector3(4.5, 0.05, 8.0), normal)
	z.treffer(normal * 3.0, &"koerper", z.global_position, Vector3.FORWARD)
	pruefe(waffe.magazin.reserve == reserve + waffe.magazin.groesse, "Patronengurt: ein Magazin mehr in der Reserve")
	pruefe(sp.granaten.hand == 1, "Kernlese: eine Handgranate aus Kills")
	# Zielmarke: markierter Zombie bringt beim Kopfschuss Punkte und einen Kernsplitter
	z = _talent_zombie(b, Vector3(4.5, 0.05, 8.0), normal)
	t._marke_vergeben = false
	t._marke_setzen()
	pruefe(t.marke == z and z.find_child("Zielmarke", false, false) != null, "Zielmarke sitzt über einem Zombie")
	stand = b.konto.stand
	var splitter := baum.splitter
	z.treffer(normal * 3.0, &"kopf", z.global_position, Vector3.FORWARD)
	pruefe(b.konto.stand >= stand + 500 and baum.splitter == splitter + 1 and t.marke == null, "Zielmarke: +500 Punkte und ein Kernsplitter")
	# Notration und Gegenwehr beim Treffer, Atempause am Wellenende
	var nah := _talent_zombie(b, Vector3(4.5, 0.05, 10.0), 100000.0)
	t._notration_frei = true
	sp.gesundheit.wert = sp.gesundheit.maximum * 0.3
	sp.schaden_nehmen(sp.gesundheit.maximum * 0.1, nah.global_position)
	pruefe(is_equal_approx(sp.gesundheit.wert, sp.gesundheit.maximum * 0.2 + 80.0) or sp.gesundheit.wert == sp.gesundheit.maximum,
		"Notration: unter einem Viertel spritzt der Anzug 80 Leben nach (%.1f)" % sp.gesundheit.wert)
	pruefe(nah.leben < 100000.0, "Gegenwehr: der Angreifer bekommt einen Schlag zurück")
	sp.gesundheit.wert = 10.0
	t._welle_endet(1)
	pruefe(is_equal_approx(sp.gesundheit.wert, sp.gesundheit.maximum), "Atempause: volles Leben am Wellenende")
	# Blutpreis: nichts aus dem Skilltree heilt mehr
	baum.stufen["blutpreis"] = 1
	baum.an["blutpreis"] = true
	t.einrichten(b)
	sp.gesundheit.wert = 10.0
	t._welle_endet(2)
	pruefe(is_equal_approx(sp.gesundheit.wert, 10.0), "Blutpreis: keine Heilung am Wellenende")
	# Startwerte: Glaskanone, Habenichts, Sprengmeister
	var maximum := sp.gesundheit.maximum
	var konto := b.konto.stand
	t.w = {"glaskanone": 1, "habenichts": 1, "granaten_start": 2}
	sp.granaten.hand = Granaten.HAND_START
	t._start_werte()
	pruefe(is_equal_approx(sp.gesundheit.maximum, roundf(maximum * 0.5)) and is_equal_approx(sp.schaden_faktor, Talente.GLASKANONE_SCHADEN),
		"Glaskanone: halbes Leben, mehr Schaden")
	pruefe(b.konto.stand == 0 and sp.granaten.hand == Granaten.HAND_START + 2, "Habenichts und Sprengmeister wirken zum Start")
	# aufräumen
	nah.zurueckziehen()
	sp.gesundheit.maximum = maximum
	sp.gesundheit.wert = maximum
	sp.schaden_faktor = 1.0
	b.konto.stand = konto
	baum.stufen = {}
	baum.an = {}
	baum.splitter = splitter_vorher
	t.einrichten(b)
	t.funde = 0
	t.marke = null
	r.statistik = statistik_vorher
	sp.global_position = zurueck
	sp.reset_physics_interpolation()
	await process_frame
	r.set_physics_process(true)


func teste_rohrpost_und_anzug(b: Bunker) -> void:
	var sp := b.spieler
	var rohr := b.rohrpost
	var station := rohr.stationen[rohr.aktiv]
	pruefe(rohr.stationen.size() >= 3, "Rohrpost hat mehrere Stationen")
	# vor jeder Station ist Boden frei: nichts verstellt sie
	for s in rohr.stationen:
		var vorn := s.global_position + s.global_basis.z * 1.3
		vorn.y -= 1.18
		var nah := NavigationServer3D.map_get_closest_point(b.get_world_3d().navigation_map, vorn)
		var weg := Vector2(nah.x - vorn.x, nah.z - vorn.z).length()
		pruefe(weg < 0.35, "vor der Rohrpost in %s ist Platz (%.2f m)" % [BunkerPlan.NAMEN[s.bereich], weg])
	pruefe(station.aktiv and not rohr.stationen[1].aktiv, "eine einzige Station ist aktiv")
	pruefe(BunkerPlan.bereich_von(station.global_position) == station.bereich, "Startstation liegt in der Schachthalle")
	for i in 12:
		pruefe(Rohrpost.ziehen(0.0, i) in Arsenal.SONDER and Rohrpost.ziehen(0.8, i) in Arsenal.ALLE, "Rohrpost zieht aus beiden Pools")
	for i in 12:
		pruefe(Rohrpost.ziehen(0.3, i, 0.5) in Arsenal.SONDER, "höhere Sonderchance (Glückskapsel) greift")
	b.konto.gutschrift(10000)
	var vorher := b.konto.stand
	rohr.zuege = 0
	pruefe(station.benutzen(sp), "Rohrpost zieht gegen Punkte")
	pruefe(not station.benutzen(sp), "laufende Rohrpost nimmt keinen zweiten Auftrag")
	pruefe(await warte_bis(func(): return rohr.angebot != "", 4.0), "Kapsel bietet eine Waffe an")
	var geliefert := rohr.angebot
	var genommen := station.benutzen(sp)
	var in_hand := sp.nahkampf.kennung == geliefert if geliefert in Nahkampf.ALLE else sp.arsenal.hat(Arsenal.daten(geliefert))
	pruefe(genommen and in_hand, "angebotene Waffe kann genommen werden (%s)" % geliefert)
	sp.nahkampf.geben(Nahkampf.START, false)
	pruefe(b.konto.stand == vorher - Rohrpost.PREIS, "Rohrpost bucht den Preis genau einmal")
	pruefe(rohr.aktiv == 0 and station.aktiv, "nach einem Zug bleibt die Kapsel an ihrer Station")
	# Am Ende ihrer Züge ist die Leitung gestört: Punkte zurück, keine Waffe, Umzug in einen offenen Bereich
	var waffen := sp.arsenal.waffen.size()
	vorher = b.konto.stand
	rohr.zuege = rohr.bleibt - 1
	pruefe(station.benutzen(sp), "letzter Zug an dieser Station startet")
	pruefe(await warte_bis(func(): return rohr.aktiv != 0, Rohrpost.STOERUNG_DAUER + 3.0), "gestörte Kapsel zieht um")
	pruefe(b.konto.stand == vorher, "Störung erstattet den Preis (%d statt %d)" % [b.konto.stand, vorher])
	pruefe(rohr.angebot == "" and sp.arsenal.waffen.size() == waffen, "bei einer Störung kommt keine Waffe")
	pruefe(b.offen.get(rohr.stationen[rohr.aktiv].bereich, false) and not station.aktiv,
		"Kapsel zieht nach mehreren Zügen in einen geöffneten Bereich um")
	var st := b.anzugstation
	pruefe(st != null and st.kaeufe.size() == Anzug.MODULE.size(), "Anzugstation zeigt alle Module in Vitrinen")
	if st == null:
		return
	var vorn := st.global_position + st.global_basis.z * 1.2
	vorn.y = 0.0
	pruefe((BunkerPlan.raum("anzugraum").rechteck as Rect2).has_point(Vector2(vorn.x, vorn.z)), "Anzugstation steht im Anzugraum")
	var nah := NavigationServer3D.map_get_closest_point(b.get_world_3d().navigation_map, vorn)
	pruefe(Vector2(nah.x - vorn.x, nah.z - vorn.z).length() < 0.3, "vor der Anzugstation ist Platz")
	sp.global_position = vorn + Vector3(0, 0.05, 0)   # wer kauft, steht davor (sonst schläft der Anzugraum)
	sp.reset_physics_interpolation()
	await warte(0.1)
	var modul: Modulkauf
	for k in st.kaeufe:
		if k.modul == "rueckenhalfter":
			modul = k
	var stand := b.konto.stand
	pruefe(modul != null and modul.benutzen(sp), "Rückenhalfter an der Vitrine gekauft")
	pruefe(b.konto.stand == stand - int(Anzug.MODULE["rueckenhalfter"][1]), "Vitrine bucht den Modulpreis ab")
	pruefe(modul != null and not modul.benutzen(sp), "Modul kann nur einmal gekauft werden")
	var lampe: StandardMaterial3D = st._lampen["rueckenhalfter"]
	pruefe(lampe.albedo_color.g > 0.9 and lampe.albedo_color.r < 0.5, "Lämpchen der Vitrine zeigt grün")
	pruefe(not st.am_anzug("rueckenhalfter"), "Greifer trägt das gekaufte Modul erst zum Anzug")
	pruefe(await warte_bis(func(): return st.am_anzug("rueckenhalfter"), 5.0), "gekauftes Modul sitzt danach sichtbar am Anzug")
	pruefe(not st._modelle["rueckenhalfter"].visible, "Vitrine des eingebauten Moduls ist leer")
	for id in Arsenal.SONDER:
		sp.arsenal.geben(Arsenal.daten(id), false)
	sp.arsenal.wechseln(0)
	pruefe(sp.arsenal.waffen.size() == 3 and sp.arsenal.wechseln(2), "drei Waffen können getragen und gewechselt werden")
	sp.modul_einsetzen("panzerplatte")
	pruefe(sp.gesundheit.maximum == Gesundheit.MAX + 30.0, "Panzerplatte vergrößert den Lebensvorrat")
	pruefe(st.am_anzug("panzerplatte"), "Modul ohne Vitrinenkauf erscheint sofort am Anzug der Station")
	sp.modul_einsetzen("handschuh")
	pruefe(is_equal_approx(sp.nachlade_faktor, 0.75), "Handschuh verkürzt Nachladen")
	sp.modul_einsetzen("injektor")
	pruefe(sp.anzug.hindernis("kopflampe") != "", "vier Module belegen alle Plätze")
	sp.schaden_nehmen(1000.0, sp.global_position)
	pruefe(not sp.tot and not sp.anzug.injektor_bereit and sp.gesundheit.wert > 0.0, "Injektor fängt genau einen tödlichen Treffer ab")
	pruefe(await warte_bis(func(): return st._injektor_stoff.emission_energy_multiplier < 0.5, 1.0),
		"verbrauchter Injektor leuchtet am Anzug nicht mehr")
	await teste_anzug_am_koerper(sp)


## Anzugraum: Anzuggerüst (Show beim Laden des Prallschilds), Mark-Leiter und Röhren, Schubstand, Drohnen-Dock,
## Prüfstrecke (die Zeitmessung selbst prüft test_logik).
func teste_anzugraum(b: Bunker) -> void:
	var sp := b.spieler
	var st := b.anzugstation
	var g := st.geruest if st else null
	pruefe(g != null and b.anker.get("anzuggeruest") == g, "vor der Anzugstation steht das Anzuggerüst")
	if g == null:
		return
	var karte := b.get_world_3d().navigation_map
	var mitte := g.global_position
	var nah := NavigationServer3D.map_get_closest_point(karte, mitte)
	pruefe(Vector2(nah.x - mitte.x, nah.z - mitte.z).length() < 0.3, "die Plattform des Gerüsts ist begehbar")
	sp.global_position = mitte + Vector3(0.2, 0.05, 0.1)
	sp.reset_physics_interpolation()
	await warte_bis(func(): return not g.laeuft, Anzuggeruest.DAUER + 1.0)   # der Test davor hat den Schild geladen
	pruefe(g.im_geruest(sp) and not g.laeuft, "wer auf der Plattform steht, steht im Gerüst")
	pruefe(st.schildkauf.global_position.distance_to(mitte + Vector3(0, 1.3, 0)) < 0.1, "der Prallschild wird im Gerüst geladen")
	sp.anzug.schild = 0
	b.konto.gutschrift(Anzug.SCHILD_PREIS)
	pruefe(st.schildkauf.benutzen(sp) and g.laeuft, "beim Laden des Schilds beginnt die Show der Werkzeugarme")
	pruefe(not g.aufruesten(sp), "solange sie läuft, beginnt keine zweite")
	pruefe(await warte_bis(func(): return g._auszug > 0.95, 2.0), "die Arme fahren an den Anzug aus")
	var spitze := g._werkzeug_ort(0)
	pruefe(Vector2(spitze.x - sp.global_position.x, spitze.z - sp.global_position.z).length() < 1.0 and spitze.y < 2.0,
		"der Schweißer arbeitet am Anzug dessen, der im Gerüst steht")
	pruefe(await warte_bis(func(): return not g.laeuft, Anzuggeruest.DAUER + 1.0) and is_zero_approx(g._auszug), "nach der Show hängen die Arme wieder gefaltet unter dem Ring")
	sp.anzug.schild = 0   # spätere Teile rechnen ohne Schild
	st.verbinden(sp.anzug)
	# Mark-Leiter und Röhren (Haken für Mark II bis V)
	pruefe(st.mark == 1 and st._roehren.size() == 4 and not st.roehre_frei(2), "vier Röhren zeigen Mark II bis V hinter Milchglas")
	st.mark_setzen(3)
	var klar: StandardMaterial3D = st._roehren[3].glas
	var milch: StandardMaterial3D = st._roehren[4].glas
	pruefe(g.mark == 3 and klar.albedo_color.a < 0.2 and milch.albedo_color.a > 0.4, "mark_setzen(3): Leiter bis III, Röhren II und III werden klar")
	pruefe(g._lampen[2].emission_energy_multiplier > 2.0 and is_zero_approx(g._lampen[4].emission_energy_multiplier), "die Mark-Leiter leuchtet bis zur Stufe")
	st.mark_setzen(1)
	pruefe(g.markkauf != null and g.markkauf.aktiv and g.markkauf.global_position.distance_to(mitte) < 2.6, "der Kaufpunkt für die Aufrüstung hängt an der Mark-Leiter")
	# Schubstand: Probelauf, dann kühlen die Düsen
	var stand: Schubstand = b.anker.get("schubstand")
	pruefe(stand != null and stand.bereit() and stand.kauf.benutzen(sp) and stand.laeuft, "Probelauf am Schubstand zündet")
	if stand:
		pruefe(not stand.bereit() and stand.kauf.hindernis(sp) == "Düsen kühlen ab", "danach kühlen die Düsen")
		pruefe(await warte_bis(func(): return not stand.laeuft, Schubstand.DAUER + 1.0), "der Strahl reißt nach dem Probelauf ab")
		stand._zeit = Schubstand.DAUER + Schubstand.KUEHLEN
		pruefe(stand.bereit(), "nach dem Kühlen ist er wieder bereit")
	# Drohnen-Dock und Prüfstrecke
	var dock: Drohnendock = b.anker.get("drohnendock")
	pruefe(dock != null and dock.drohne != null and not dock.kauf.aktiv, "die Schulterdrohne sitzt im Dock (noch ohne Kauf)")
	if dock:
		sp.global_position = dock.to_global(Vector3(0, 0.05, 2.5))
		sp.reset_physics_interpolation()
		pruefe(await warte_bis(func(): return dock.wach and dock._hub > 0.5, 3.0), "kommt jemand näher, hebt die Drohne ab")
		dock.abgeben()
		pruefe(not dock.drohne.visible, "abgeben() nimmt die Drohne aus dem Dock")
		dock.zurueck()
	var strecke: Pruefstrecke = b.anker.get("pruefstrecke")
	pruefe(strecke != null and (BunkerPlan.raum("anzugraum").rechteck as Rect2).has_point(Vector2(strecke.ziel_ort().x, strecke.ziel_ort().z)),
		"die Prüfstrecke liegt ganz im Anzugraum")
	if strecke:
		var weg := NavigationServer3D.map_get_path(karte, mitte, strecke.ziel_ort() + Vector3(0, 0, 1.0), true)
		pruefe(weg.size() >= 2 and weg[weg.size() - 1].distance_to(strecke.ziel_ort() + Vector3(0, 0, 1.0)) < 0.8, "vom Gerüst führt ein Weg auf die Prüfstrecke")
		sp.global_position = strecke.start_ort() + Vector3(0, 0.05, 0)
		sp.reset_physics_interpolation()
		await warte(0.1)
		var schritt := (strecke.ziel_ort() - strecke.start_ort()) / 20.0
		for i in 24:
			sp.global_position += schritt
			sp.reset_physics_interpolation()
			await warte(0.05)
		pruefe(strecke.bestzeit > 0.5 and not strecke.laeuft, "ein Lauf durch die Tore steht als Bestzeit auf der Tafel (%.2f s)" % strecke.bestzeit)


## Mark II (Schubdüsen): Kauf im Gerüst mit Punkten und Rohkristallen, Show, dann Ausweichsprung (mit Schutz),
## Schub in der Luft, Sturzflug mit Stampfer, Nachbrenner auf der Prüfstrecke, Zeichen im HUD und Düsen an den Ärmeln.
func teste_mark2(b: Bunker) -> void:
	var sp := b.spieler
	var st := b.anzugstation
	var g := st.geruest if st else null
	if g == null or b.schicht == null:
		return
	var kauf := g.markkauf
	var mitte := g.global_position
	var kristalle_vorher := b.schicht.kristalle
	var blick_vorher := sp._blick
	# keine Welle mischt sich ein: Regie ruht, wer schon unterwegs ist, wird weggeräumt
	b.regie.set_physics_process(false)
	for k in b.get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		if k is Zombie:
			_testzombie_weg(b, k as Zombie)
	await warte(0.1)
	var punkte_vorher: int = b.konto.stand
	sp.global_position = mitte + Vector3(0, 0.05, 3.0)
	sp.reset_physics_interpolation()
	await warte(0.2)
	b.konto.gutschrift(Marks.PUNKTE[2])
	b.schicht.kristalle = Marks.KRISTALLE[2]
	pruefe(kauf.hindernis(sp) == "Stell dich ins Gerüst" and kauf.text.contains("Mark II") and kauf.kosten == Marks.PUNKTE[2], "Mark II kauft man im Gerüst stehend (%s)" % kauf.text)
	sp.global_position = mitte + Vector3(0.1, 0.05, 0.1)
	sp.reset_physics_interpolation()
	await warte(0.2)
	b.schicht.kristalle = Marks.KRISTALLE[2] - 1
	pruefe(kauf.hindernis(sp) == "Zu wenig Rohkristalle" and not kauf.benutzen(sp), "ohne genug Rohkristalle gibt es die Stufe nicht")
	b.schicht.kristalle = Marks.KRISTALLE[2] + 2
	var stand: Schubstand = b.anker.get("schubstand")
	if stand:
		stand._zeit = Schubstand.DAUER + Schubstand.KUEHLEN
	var punkte: int = b.konto.stand
	pruefe(kauf.benutzen(sp) and g.laeuft and sp.anzug.mark == 1, "bezahlt: Die Werkzeugarme bauen die Düsen an, die Stufe sitzt erst danach")
	pruefe(b.schicht.kristalle == 2 and b.konto.stand == punkte - Marks.PUNKTE[2], "Mark II kostet %d Rohkristalle und %d Punkte" % [Marks.KRISTALLE[2], Marks.PUNKTE[2]])
	pruefe(kauf.hindernis(sp) == "Das Gerüst arbeitet", "während der Show kauft niemand")
	pruefe(await warte_bis(func(): return sp.anzug.mark == 2, Anzuggeruest.DAUER + 1.0), "nach der Show trägt der Anzug Mark II")
	pruefe(st.mark == 2 and g.mark == 2 and st.roehre_frei(2) and not st.roehre_frei(3), "Leiter und Röhre zeigen Mark II")
	pruefe(sp.duesen != null and sp.technik.zeiger != null and sp.technik.zeiger.stand().voll == Marks.SCHUB_LADUNGEN, "Schubdüsen sind angebaut, das HUD zeigt zwei volle Ladungen")
	pruefe(stand == null or stand.laeuft, "der Schubstand zündet zur Feier einen Probelauf")
	kauf.vorbereiten(sp)
	pruefe(kauf.text.contains("Mark III"), "als Nächstes steht Mark III an der Leiter")
	if sp.duesen == null:
		return
	await warte(0.3)
	pruefe(sp.waffe == null or sp.waffe._haende == null or sp.waffe._haende.anbauten().has("schubduese"), "an beiden Ärmeln sitzen die Düsen")
	# Ausweichsprung am Boden: trägt weit, kostet eine Ladung, kein Schlag trifft
	sp.global_position = mitte + Vector3(0, 0.05, 2.2)
	sp.velocity = Vector3.ZERO
	sp.reset_physics_interpolation()
	await warte(0.3)
	var start := sp.global_position
	var leben := sp.gesundheit.wert
	var schild := sp.anzug.schild
	sp.anzug.schild = 0
	pruefe(sp.duesen.zuenden(Vector3(0, 0, 1)) and sp.duesen.aktiv and sp.anzug.schub < 1.5, "Schub zündet und kostet eine Ladung")
	sp.schaden_nehmen(30.0, start + Vector3(1, 0, 0))
	pruefe(is_equal_approx(sp.gesundheit.wert, leben), "im Ausweichsprung trifft kein Schlag")
	await warte(0.45)
	var weit := sp.global_position.z - start.z
	pruefe(weit > 2.4 and absf(sp.global_position.x - start.x) < 0.5, "der Ausweichsprung trägt gut zwei Meter in seine Richtung (%.2f m)" % weit)
	pruefe(not sp.duesen.aktiv and sp.horizontal_tempo() < Marks.SCHUB_TEMPO * 0.5, "danach läuft man normal weiter")
	sp.schaden_nehmen(5.0, start)
	pruefe(sp.gesundheit.wert < leben, "nach dem Schub trifft es wieder")
	sp.gesundheit.heilen(100.0)
	sp.anzug.schub = 1.0
	pruefe(sp.duesen.zuenden(Vector3(0, 0, -1)), "zweite Ladung zündet")
	await warte(0.3)
	pruefe(not sp.duesen.zuenden(Vector3(0, 0, 1)), "ohne Ladung kein Schub")
	var leer := sp.anzug.schub
	await warte(0.5)
	pruefe(sp.anzug.schub > leer + 0.1, "die Ladungen füllen sich von selbst")
	# In der Luft noch einmal, dann Sturzflug: Die Landung stampft Zombies um
	b.regie.set_physics_process(false)
	sp.global_position = mitte + Vector3(0, 0.05, 2.6)
	sp.velocity = Vector3.ZERO
	sp.reset_physics_interpolation()
	await warte(0.3)
	var z := Zombie.new().einrichten({"leben": 1000.0, "tempo": 0.0, "schaden": 0.0, "ziel": sp})
	b.add_child(z)
	z.global_position = sp.global_position + Vector3(2.0, 0, 0.6)
	z._aufgetaucht()
	await warte(0.2)
	var z_leben := z.leben
	var z_ort := z.global_position
	sp.anzug.schub = 2.0
	var wuchten: Array[float] = []
	var merken := func(w: float): wuchten.append(w)
	sp.anzug.gestampft.connect(merken)
	sp.springen()
	await warte(0.2)
	pruefe(not sp.is_on_floor() and sp.duesen.zuenden(Vector3(0, 0, 1)) and not sp.duesen.zuenden(Vector3(0, 0, -1)), "in der Luft geht genau ein Schub")
	await warte(0.12)
	pruefe(sp.duesen.sturzflug() and sp.velocity.y <= -Marks.STURZ + 0.5, "in der Luft ducken: Sturzflug")
	pruefe(await warte_bis(func(): return wuchten.size() > 0, 2.0) and wuchten[0] > 0.8, "die Landung stampft mit voller Wucht")
	await warte(0.25)
	pruefe(z.leben < z_leben and Vector2(z.global_position.x - sp.global_position.x, z.global_position.z - sp.global_position.z).length() > 2.0,
		"der Zombie daneben nimmt Schaden und fliegt weg (%.0f Schaden)" % (z_leben - z.leben))
	sp.anzug.gestampft.disconnect(merken)
	sp.springen()
	await warte(1.0)
	pruefe(wuchten.size() == 1, "ein gewöhnlicher Sprung stampft nicht")
	z.queue_free()
	# Nachbrenner: Prüfstrecke unter der Zeit
	st._strecke_gemessen(Marks.PRUEF_ZEIT + 0.3)
	pruefe(sp.anzug.schub_ladungen == Marks.SCHUB_LADUNGEN, "zu langsam auf der Prüfstrecke: kein Nachbrenner")
	st._strecke_gemessen(Marks.PRUEF_ZEIT - 0.05)
	pruefe(sp.anzug.schub_ladungen == Marks.NACHBRENNER and sp.technik.zeiger.stand().plaetze == Marks.NACHBRENNER, "schnell genug: Nachbrenner, drei Ladungen")
	await teste_mark3(b)
	await teste_mark4(b)
	await teste_mark5(b)
	await teste_armschild(b)
	await teste_armschau(b)
	await teste_modulstufen(b)
	# aufräumen: spätere Teile laufen wieder mit Mark I
	var dock_ende: Drohnendock = b.anker.get("drohnendock")
	if dock_ende:
		dock_ende.zurueck()
	if stand:
		stand._zeit = Schubstand.DAUER + Schubstand.KUEHLEN
	sp.technik.ablegen()
	sp._blick = blick_vorher
	st.mark = 1
	st.mark_setzen(1)
	sp.anzug.schild = schild
	sp.gesundheit.heilen(200.0)
	b.schicht.kristalle = kristalle_vorher
	b.konto.stand = punkte_vorher
	b.regie.set_physics_process(true)
	await warte(0.1)


## Mark III (Schulterdrohne): Kauf im Gerüst, die Drohne kommt aus dem Dock zur Schulter, markiert und schießt von
## selbst, der Angriffsbefehl schickt sie zum Ziel im Fadenkreuz, danach lädt sie. Läuft in teste_mark2 mit (Mark II sitzt).
func teste_mark3(b: Bunker) -> void:
	var sp := b.spieler
	var st := b.anzugstation
	var g := st.geruest
	var kauf := g.markkauf
	var mitte := g.global_position
	var dock: Drohnendock = b.anker.get("drohnendock")
	b.regie.set_physics_process(false)
	sp.global_position = mitte + Vector3(0.1, 0.05, 0.1)
	sp.velocity = Vector3.ZERO
	sp.reset_physics_interpolation()
	await warte_bis(func(): return not g.laeuft, Anzuggeruest.DAUER + 1.0)
	b.konto.gutschrift(Marks.PUNKTE[3])
	b.schicht.kristalle = Marks.KRISTALLE[3]
	pruefe(kauf.hindernis(sp) == "" and kauf.kosten == Marks.PUNKTE[3] and kauf.kristalle == Marks.KRISTALLE[3], "Mark III kostet %d Rohkristalle und %d Punkte" % [Marks.KRISTALLE[3], Marks.PUNKTE[3]])
	pruefe(kauf.benutzen(sp) and b.schicht.kristalle == 0, "Mark III bezahlt, das Gerüst arbeitet")
	pruefe(await warte_bis(func(): return sp.anzug.mark == 3, Anzuggeruest.DAUER + 1.0) and sp.technik.drohne != null, "nach der Show hat der Anzug die Schulterdrohne")
	var d := sp.technik.drohne
	if d == null:
		return
	pruefe(dock == null or (dock.abgegeben and not dock.drohne.visible), "sie hat das Dock verlassen")
	kauf.vorbereiten(sp)
	pruefe(st.roehre_frei(3) and sp.technik.zeiger.stand().drohne and kauf.text.contains("Mark IV"), "Röhre III ist klar, das HUD zeigt die Drohne, als Nächstes Mark IV")
	sp.global_position = mitte + Vector3(0, 0.05, 3.0)
	sp.reset_physics_interpolation()
	pruefe(await warte_bis(func(): return d.global_position.distance_to(sp.global_position + Vector3(0, 1.8, 0)) < 1.6, 5.0),
		"sie fliegt vom Dock zur Schulter (%.1f m)" % d.global_position.distance_to(sp.global_position))
	# von selbst: markieren und schießen
	var z := Zombie.new().einrichten({"leben": 5000.0, "tempo": 0.0, "schaden": 0.0, "ziel": sp})
	b.add_child(z)
	z.global_position = sp.global_position + Vector3(0, 0, 5.0)
	z._aufgetaucht()
	var leben := z.leben
	pruefe(await warte_bis(func(): return d.markiert.has(z) and d._rauten[0].visible, 2.0), "ein Zombie in Sicht bekommt die Raute")
	pruefe(await warte_bis(func(): return d.treffer > 0, Marks.DROHNE_TAKT + 2.0) and z.leben <= leben - Marks.drohne_schaden(1) + 0.5,
		"die Drohne schießt von der Schulter auf den Markierten (%.0f Schaden)" % (leben - z.leben))
	# Angriffsbefehl auf das Ziel im Fadenkreuz
	var hin := z.global_position + Vector3(0, 1.1, 0) - sp.kamera.global_position
	sp._blick = Vector2(rad_to_deg(atan2(-hin.x, -hin.z)), rad_to_deg(atan2(hin.y, Vector2(hin.x, hin.z).length())))
	await warte(0.2)
	pruefe(d.befehlen() and d.lage == Schulterdrohne.Lage.ANFLUG and d._vorrang == z and sp.anzug.drohne_sturm, "Angriffsbefehl: Sie fliegt zum Zombie im Fadenkreuz")
	pruefe(not d.befehlen(), "unterwegs nimmt sie keinen zweiten Befehl")
	pruefe(await warte_bis(func(): return d.lage == Schulterdrohne.Lage.STURM, 3.0) and d.global_position.distance_to(z.global_position) < 5.0, "sie bezieht Stellung vor dem Ziel")
	var vorher := d.treffer
	await warte(1.5)
	pruefe(d.treffer - vorher >= 3, "im Sturm feuert sie schnell (%d Schüsse in 1,5 s)" % (d.treffer - vorher))
	pruefe(await warte_bis(func(): return d.lage == Schulterdrohne.Lage.SCHULTER, Marks.DROHNE_STURM + 5.0) and not sp.anzug.drohne_sturm, "danach kehrt sie zur Schulter zurück")
	pruefe(sp.anzug.drohne_bereit < 0.5 and not d.befehlen() and not sp.technik.zeiger.stand().drohne_bereit, "der Befehl lädt erst wieder")
	sp.anzug.drohne_bereit = 1.0
	z.queue_free()
	await warte(0.3)
	pruefe(d.markiert.is_empty() and not d._rauten[0].visible, "ohne Zombies keine Raute")


## Mark IV (Schildkuppel): Kauf, Taste halten zündet, drinnen trifft kein Schlag, Zombies prallen am Rand ab, nach
## fünf Sekunden fällt sie zusammen und lädt. Läuft nach teste_mark3 (Mark III sitzt, die Regie ruht).
func teste_mark4(b: Bunker) -> void:
	var sp := b.spieler
	var st := b.anzugstation
	var g := st.geruest
	var kauf := g.markkauf
	var mitte := g.global_position
	sp.global_position = mitte + Vector3(0.1, 0.05, 0.1)
	sp.velocity = Vector3.ZERO
	sp.reset_physics_interpolation()
	await warte_bis(func(): return not g.laeuft, Anzuggeruest.DAUER + 1.0)
	b.konto.gutschrift(Marks.PUNKTE[4])
	b.schicht.kristalle = Marks.KRISTALLE[4]
	pruefe(kauf.benutzen(sp) and b.schicht.kristalle == 0, "Mark IV kostet %d Rohkristalle und %d Punkte" % [Marks.KRISTALLE[4], Marks.PUNKTE[4]])
	pruefe(await warte_bis(func(): return sp.anzug.mark == 4, Anzuggeruest.DAUER + 1.0) and st.roehre_frei(4), "nach der Show trägt der Anzug Mark IV")
	pruefe(sp.technik.zeiger.stand().kuppel and sp.technik.zeiger.stand().kuppel_bereit, "das HUD zeigt die geladene Kuppel")
	sp.global_position = mitte + Vector3(0, 0.05, 3.2)
	sp.reset_physics_interpolation()
	await warte(0.3)
	# Taste halten zündet (kurz tippen nicht)
	sp.technik.kuppel_taste = true
	await warte(Marks.KUPPEL_HALTEN * 0.4)
	pruefe(sp.technik.kuppel == null and sp.anzug.kuppel_halten > 0.1, "kurz gedrückt: Die Kuppel lädt erst an")
	pruefe(await warte_bis(func(): return sp.technik.kuppel != null, 1.0), "gehalten: Die Kuppel steht")
	sp.technik.kuppel_taste = false
	var k := sp.technik.kuppel
	if k == null:
		return
	pruefe(k.drin(sp.global_position) and is_zero_approx(sp.anzug.kuppel_bereit) and not sp.technik.kuppel_zuenden(), "sie steht um den Spieler, eine zweite geht nicht")
	await warte(0.2)
	var leben := sp.gesundheit.wert
	sp.schaden_nehmen(40.0, sp.global_position + Vector3(1, 0, 0))
	pruefe(is_equal_approx(sp.gesundheit.wert, leben), "in der Kuppel trifft kein Schlag")
	var z := Zombie.new().einrichten({"leben": 5000.0, "tempo": 0.0, "schaden": 0.0, "ziel": sp})
	b.add_child(z)
	z.global_position = k.global_position + Vector3(0.6, 0, 1.6)
	z._aufgetaucht()
	pruefe(await warte_bis(func(): return k.abgeprallt > 0 and not k.drin(z.global_position), 2.0),
		"ein Zombie in der Kuppel prallt ab und fliegt hinaus (%.1f m)" % z.global_position.distance_to(k.global_position))
	sp.global_position = k.global_position + Vector3(0, 0.05, -(Marks.KUPPEL_RADIUS + 1.5))
	sp.reset_physics_interpolation()
	await warte(0.3)
	sp.schaden_nehmen(10.0, sp.global_position + Vector3(1, 0, 0))
	pruefe(sp.gesundheit.wert < leben, "draußen trifft es wieder")
	sp.gesundheit.heilen(100.0)
	var kuppel_id := k.get_instance_id()
	k = null
	pruefe(await warte_bis(func(): return not is_instance_id_valid(kuppel_id), Marks.KUPPEL_DAUER + 1.0), "nach fünf Sekunden fällt sie zusammen")
	pruefe(sp.anzug.kuppel_bereit < 0.3 and not sp.technik.kuppel_zuenden(), "danach lädt sie")
	z.queue_free()
	await warte(0.1)


## Mark V (Überladung): Kauf mit Bosskern, Kills laden, Zünden bringt Zeitlupe, blaues Feuer und Munition ohne Ende,
## nach zehn echten Sekunden ist alles wie vorher. Läuft nach teste_mark4.
func teste_mark5(b: Bunker) -> void:
	var sp := b.spieler
	var st := b.anzugstation
	var g := st.geruest
	var kauf := g.markkauf
	var mitte := g.global_position
	var reliquien: Variant = b.nebenraeume.reliquien if b.nebenraeume else null
	if reliquien == null:
		return
	var kerne_vorher: int = reliquien.kerne
	sp.global_position = mitte + Vector3(0.1, 0.05, 0.1)
	sp.velocity = Vector3.ZERO
	sp.reset_physics_interpolation()
	await warte_bis(func(): return not g.laeuft, Anzuggeruest.DAUER + 1.0)
	b.schicht.kristalle = Marks.KRISTALLE[5]
	reliquien.kerne = 0
	pruefe(kauf.hindernis(sp) == "Bosskern fehlt" and kauf.kosten == 0, "Mark V braucht einen Bosskern (und keine Punkte)")
	reliquien.kerne = 1
	pruefe(kauf.benutzen(sp) and reliquien.kerne == 0 and b.schicht.kristalle == 0, "Mark V kostet %d Rohkristalle und einen Bosskern" % Marks.KRISTALLE[5])
	pruefe(await warte_bis(func(): return sp.anzug.mark == 5, Anzuggeruest.DAUER + 1.0) and st.roehre_frei(5), "nach der Show trägt der Anzug Mark V")
	reliquien.kerne = kerne_vorher
	pruefe(kauf.hindernis(sp) == "Anzug ist voll ausgebaut", "mehr als Mark V gibt es nicht")
	var u := sp.technik.ueber
	pruefe(u != null and sp.technik.zeiger.stand().ueber and not u.zuenden(), "die Überladung ist eingebaut, aber noch leer")
	if u == null:
		return
	sp.global_position = mitte + Vector3(0, 0.05, 3.2)
	sp.reset_physics_interpolation()
	await warte(0.2)
	for i in Marks.UEBER_KILLS - 1:
		sp._getroffen(Waffe.KILL)
	pruefe(sp.anzug.ueber_ladung < 1.0 and not u.zuenden(), "ein Kill fehlt noch")
	sp._getroffen(Waffe.KILL)
	pruefe(sp.anzug.ueber_ladung >= 1.0 and sp.technik.zeiger.stand().ueber_voll, "%d Kills laden sie voll" % Marks.UEBER_KILLS)
	await warte(0.3)   # die Trefferpause der Kills ist vorbei
	var z := Zombie.new().einrichten({"leben": 9000.0, "tempo": 0.0, "schaden": 0.0, "ziel": sp})
	b.add_child(z)
	z.global_position = sp.global_position + Vector3(0, 0, 2.5)
	z._aufgetaucht()
	await warte(0.2)
	var tempo_vorher := sp.ueber_tempo
	var leben := z.leben
	pruefe(u.zuenden() and u.aktiv and is_equal_approx(Engine.time_scale, Marks.UEBER_ZEIT), "gezündet: Die Welt läuft in Zeitlupe")
	pruefe(sp.ueber_tempo > tempo_vorher * 1.5 and is_zero_approx(sp.anzug.ueber_ladung) and not u.zuenden(), "der Träger läuft so schnell wie sonst, die Ladung ist verbraucht")
	if sp.waffe and sp.waffe.magazin:
		sp.waffe.magazin.inhalt = 1
		await warte(0.1)
		pruefe(sp.waffe.magazin.inhalt == sp.waffe.magazin.groesse, "die Waffe verbraucht keine Munition")
	pruefe(await warte_bis(func(): return u.gebrannt >= 2, 3.0) and z.leben <= leben - Marks.ueber_brand(1) * 2.0 + 1.0,
		"wer nah steht, brennt im blauen Feuer (%.0f Schaden)" % (leben - z.leben))
	pruefe(sp.technik.zeiger.stand().ueber_laeuft, "das HUD zeigt die laufende Überladung")
	pruefe(await warte_bis(func(): return not u.aktiv, Marks.UEBER_DAUER + 3.0), "nach zehn Sekunden reißt sie ab")
	pruefe(is_equal_approx(Engine.time_scale, 1.0) and is_equal_approx(sp.ueber_tempo, tempo_vorher) and is_zero_approx(sp.anzug.ueber_rest), "Zeit und Tempo sind wieder wie vorher")
	z.queue_free()
	await warte(0.1)


## Armschild (ab Mark II): Block von vorn zu 70 % (Mark IV 90 %, Elite 50 %), perfekter Block in der ersten
## Viertelsekunde, Energie, leer = vier Sekunden zu, langsamer und mehr Streuung, bei voller Energie halten = Kuppel.
func teste_armschild(b: Bunker) -> void:
	var sp := b.spieler
	var a := sp.anzug
	var s := sp.technik.schild
	pruefe(s != null and a.mark == 5, "der Anzug trägt den Armschild")
	if s == null:
		return
	var schild_vorher := a.schild
	a.schild = 0
	sp.global_position = b.anzugstation.geruest.global_position + Vector3(0, 0.05, 3.2)
	sp.reset_physics_interpolation()
	var blick := sp._blick
	sp._blick = Vector2(180.0, 0.0)   # Blick nach +z
	var vorn := sp.global_position + Vector3(0, 0, 1.5)
	var hinten := sp.global_position + Vector3(0, 0, -1.5)
	sp.gesundheit.rate = 0.0
	sp.gesundheit.wert = sp.gesundheit.maximum
	var platte := a.belegt.has("panzerplatte")
	a.belegt.erase("panzerplatte")
	a.kuppel_bereit = 0.0   # die Kuppel soll hier nicht zünden
	await warte(0.1)
	var voll := sp.gesundheit.wert
	sp.schaden_nehmen(10.0, vorn)
	pruefe(is_equal_approx(sp.gesundheit.wert, voll - 10.0), "zu: der Schlag trifft voll")
	s.taste = true
	await warte(0.1)
	var z := Zombie.new().einrichten({"leben": 9000.0, "tempo": 0.0, "schaden": 0.0, "ziel": sp})
	b.add_child(z)
	z.global_position = vorn
	z._aufgetaucht()
	await warte(0.05)
	pruefe(s.offen and a.block > 0.5 and is_equal_approx(sp.block_tempo, Marks.SCHILD_TEMPO) and is_equal_approx(sp.block_streu, Marks.SCHILD_STREUUNG),
		"Taste halten klappt ihn auf: langsamer, mehr Streuung")
	pruefe(sp.technik.zeiger.stand().schild and sp.technik.zeiger.stand().schild_offen, "das HUD zeigt den offenen Armschild")
	sp.gesundheit.wert = voll
	sp.schaden_nehmen(20.0, vorn)
	pruefe(is_equal_approx(sp.gesundheit.wert, voll) and s.perfekte == 1 and is_equal_approx(a.block_energie, Marks.SCHILD_ENERGIE), "perfekter Block: nichts kommt durch, keine Energie weg")
	await warte(Marks.SCHILD_PERFEKT + 0.1)
	sp.schaden_nehmen(20.0, vorn)
	pruefe(is_equal_approx(sp.gesundheit.wert, voll - 2.0) and is_equal_approx(a.block_energie, Marks.SCHILD_ENERGIE - 18.0), "Mark IV und höher: 90 % weg, Energie sinkt um das Geblockte")
	sp.gesundheit.wert = voll
	sp.schaden_nehmen(20.0, hinten)
	pruefe(is_equal_approx(sp.gesundheit.wert, voll - 20.0), "von hinten hilft er nicht")
	a.mark = 2
	sp.gesundheit.wert = voll
	sp.schaden_nehmen(20.0, vorn)
	pruefe(is_equal_approx(sp.gesundheit.wert, voll - 6.0), "Mark II: 70 % weg")
	z.boss = true
	sp.gesundheit.wert = voll
	sp.schaden_nehmen(20.0, vorn)
	pruefe(is_equal_approx(sp.gesundheit.wert, voll - 10.0), "Boss: höchstens die Hälfte")
	z.boss = false
	a.mark = 5
	# leer: klappt zu und bleibt vier Sekunden gesperrt, danach lädt er
	a.block_energie = 5.0
	sp.gesundheit.wert = voll
	sp.schaden_nehmen(20.0, vorn)
	pruefe(is_equal_approx(sp.gesundheit.wert, voll - 15.0) and not s.offen and a.block_gesperrt > 3.9 and is_equal_approx(sp.block_tempo, 1.0), "leer: nur der Rest wird geblockt, er klappt zu")
	await warte(1.0)
	pruefe(not s.offen and is_zero_approx(a.block_energie), "gesperrt: auch mit gehaltener Taste bleibt er zu")
	pruefe(await warte_bis(func(): return s.offen, Marks.SCHILD_LEER + 0.5), "nach vier Sekunden geht er wieder auf")
	pruefe(await warte_bis(func(): return a.block_energie >= 20.0, 3.0), "nach Ruhe lädt er nach (%.0f)" % a.block_energie)
	# Mark IV: bei voller Energie halten zündet die Kuppel
	a.block_energie = Marks.SCHILD_ENERGIE
	a.kuppel_bereit = 1.0
	pruefe(s.laedt_kuppel(), "volle Energie und offen: die Kuppel lädt")
	var kuppel_da := func(): return sp.technik.kuppel != null and is_instance_valid(sp.technik.kuppel)
	pruefe(await warte_bis(kuppel_da, Marks.SCHILD_KUPPEL + 0.5), "Block eine Sekunde halten: die Schildkuppel steht")
	if kuppel_da.call():
		sp.technik.kuppel.queue_free()
	sp.technik.kuppel = null
	a.kuppel_bereit = 1.0
	a.kuppel_halten = 0.0
	sp.unverwundbar_bis = -1.0
	s.ablegen()
	await warte(0.1)
	pruefe(not s.offen and is_equal_approx(sp.block_streu, 1.0), "losgelassen: zu, Streuung wie vorher")
	z.queue_free()
	sp._blick = blick
	sp.gesundheit.rate = Gesundheit.RATE
	sp.gesundheit.wert = sp.gesundheit.maximum
	if platte:
		a.belegt.append("panzerplatte")
	a.schild = schild_vorher
	await warte(0.1)


## Anzug in der Ich-Sicht: Die Show hebt die eigenen Arme ins Bild (Waffe unten, kein Schuss), die Stufen sitzen als
## Modelle an den Ärmeln, der Visier-Rand liegt an den Bildkanten und lässt sich abschalten.
func teste_armschau(b: Bunker) -> void:
	var sp := b.spieler
	var t := sp.technik
	pruefe(sp.anzug.mark == 5 and t.rand != null, "Mark V: der Visier-Rand hängt am Anzug")
	if t.rand == null:
		return
	var visier := Einstellungen.visier
	Einstellungen.visier = true
	await warte(0.1)
	pruefe(bool(t.rand.stand().sichtbar) and t.rand.stand().teile == ["ecken", "peilskala", "schienen", "kristall"], "Visier-Rand ist zu sehen, auf Mark V mit allen Teilen (%s)" % [t.rand.stand()])
	Einstellungen.visier = false
	await warte(0.1)
	pruefe(not bool(t.rand.stand().sichtbar), "in den Einstellungen abgeschaltet: kein Rand")
	Einstellungen.visier = visier
	var haende: Haende = sp.waffe._haende if sp.waffe else null
	if haende:
		var teile := haende.anbauten()
		pruefe("schubduese" in teile and "kristallader" in teile and "armschild" in teile, "Düsen, Kristalladern und Armschild sitzen an den Ärmeln (%s)" % [teile])
	pruefe(t.schau_starten(0.6) and t.schau.laeuft() and not t.schau_starten(0.6), "die Show in der Ich-Sicht beginnt, eine zweite nicht")
	await warte(0.5)
	pruefe(sp.arme_weg > 0.9 and t.schau.visible, "die Arme sind oben, die Waffe ist unten (%.2f)" % sp.arme_weg)
	pruefe(sp.waffe == null or sp.waffe.nahkampf_weg() > 0.9, "solange schießt man nicht")
	var schau_teile := t.schau._haende.anbauten()
	pruefe("schubduese" in schau_teile, "auch die Arme der Show tragen die Technik (%s)" % [schau_teile])
	pruefe(await warte_bis(func(): return not t.schau.laeuft(), t.schau.dauer() + 1.0), "danach senken sich die Arme")
	pruefe(is_zero_approx(sp.arme_weg) and not t.schau.visible, "die Waffe kommt zurück")
	pruefe(t.schau_starten() and is_equal_approx(t.schau.dauer(), Armschau.HEBEN + Armschau.BLICK + Armschau.SENKEN), "ohne Werkzeug: nur heben, drehen, senken")
	t.schau.ablegen()
	pruefe(is_zero_approx(sp.arme_weg), "abgelegt: Waffe frei")


## Module in drei Stufen: An der Vitrine wertet man ein eingebautes Modul für Rohkristalle auf (4 und 8). Kristallpanzer
## splittert, der Brennstrahl verbrennt Zombies im Lichtkegel, das Kampfserum lädt sich mit Kills wieder.
func teste_modulstufen(b: Bunker) -> void:
	var sp := b.spieler
	var st := b.anzugstation
	var a := sp.anzug
	var kauf: Modulkauf = null
	for k in st.kaeufe:
		if k.modul == "panzerplatte":
			kauf = k
	pruefe(kauf != null and sp.technik.ausbau != null, "Vitrine der Panzerplatte und der Modulausbau am Spieler sind da")
	if kauf == null or sp.technik.ausbau == null:
		return
	var belegt_vorher := a.belegt.duplicate()
	var stufen_vorher := a.stufen.duplicate()
	var bereit_vorher := a.injektor_bereit
	var lampe_vorher := sp.kopflampe
	var lampenstufe := lampe_vorher.stufe if lampe_vorher else 0
	var punkte := b.konto.stand
	for id in ["panzerplatte", "kopflampe", "injektor"]:
		if not a.hat(id):
			a.belegt.append(id)
	a.stufen.clear()
	st.verbinden(a)
	# Kauf: Stufe 2 für 4, Stufe 3 für 8 Rohkristalle, keine Punkte
	b.schicht.kristalle = 3
	pruefe(kauf.hindernis(sp) == "Zu wenig Rohkristalle" and kauf.text.contains("Verbundpanzer") and kauf.kosten == 0, "aufwerten kostet Rohkristalle, keine Punkte (%s)" % kauf.text)
	b.schicht.kristalle = 12
	pruefe(kauf.benutzen(sp) and a.stufe("panzerplatte") == 2 and b.schicht.kristalle == 8, "Stufe 2 kostet 4 Rohkristalle")
	pruefe(is_equal_approx(a.platte_anteil(), 0.6) and a.platte_ruhe() < Anzug.PLATTE_RUHE, "Verbundpanzer fängt mehr ab und ruht kürzer")
	pruefe(kauf.benutzen(sp) and a.stufe("panzerplatte") == 3 and b.schicht.kristalle == 0 and b.konto.stand == punkte, "Stufe 3 kostet 8 Rohkristalle")
	pruefe(kauf.hindernis(sp) == "Voll ausgebaut" and kauf.text.contains("Kristallpanzer") and a.ausbau_name("panzerplatte") == "Kristallpanzer", "mehr als Stufe 3 gibt es nicht")
	# Kristallpanzer: der abgefangene Schlag splittert auf den Zombie daneben
	sp.global_position = st.geruest.global_position + Vector3(0, 0.05, 3.2)
	sp.reset_physics_interpolation()
	var z := Zombie.new().einrichten({"leben": 9000.0, "tempo": 0.0, "schaden": 0.0, "ziel": sp})
	b.add_child(z)
	z.global_position = sp.global_position + Vector3(0, 0, 2.0)
	z._aufgetaucht()
	await warte(0.2)
	var leben := z.leben
	sp.anzug.schild = 0
	sp.gesundheit.wert = sp.gesundheit.maximum
	sp._letzter_treffer = sp.tarnung.uhr - 10.0
	sp.schaden_nehmen(20.0, z.global_position)
	pruefe(is_equal_approx(sp.gesundheit.wert, sp.gesundheit.maximum - 5.0), "Kristallpanzer fängt drei Viertel ab")
	pruefe(sp.technik.ausbau.gesplittert == 1 and is_equal_approx(z.leben, leben - Anzug.SPLITTER_SCHADEN), "die Splitter treffen den Zombie daneben")
	sp.gesundheit.wert = sp.gesundheit.maximum
	# Brennstrahl: Stufe 3 der Kopflampe brennt im Kegel, Stufe 2 nur heller
	if sp.kopflampe == null:
		sp.kopflampe_anlegen()
	var lampe := sp.kopflampe
	if not lampe.an:
		lampe.schalten()
	a.aufwerten("kopflampe")
	await warte(0.2)
	var weit := lampe.licht.spot_range
	pruefe(weit > Kopflampe.REICHWEITE * 1.6 and sp.technik.ausbau.gebrannt == 0, "Fernlicht leuchtet viel weiter, brennt aber nicht")
	a.aufwerten("kopflampe")
	var blick := sp._blick
	var weg := z.global_position + Vector3(0, 1.0, 0) - sp.kamera.global_position
	sp._blick = Vector2(rad_to_deg(atan2(-weg.x, -weg.z)), rad_to_deg(asin(weg.normalized().y)))
	leben = z.leben
	pruefe(await warte_bis(func(): return sp.technik.ausbau.gebrannt >= 2, 3.0) and z.leben <= leben - Anzug.BRENN_SCHADEN * 2.0 + 0.1,
		"der Brennstrahl verbrennt den Zombie im Kegel (%.0f Schaden)" % (leben - z.leben))
	pruefe(sp.technik.ausbau.strahl != null and sp.technik.ausbau.strahl.visible, "man sieht den Kegel")
	lampe.schalten()
	await warte(0.3)
	var stand := sp.technik.ausbau.gebrannt
	await warte(0.6)
	pruefe(sp.technik.ausbau.gebrannt == stand and not sp.technik.ausbau.strahl.visible, "Lampe aus: nichts brennt")
	sp._blick = blick
	z.queue_free()
	# Kampfserum: verbrauchter Injektor lädt sich mit Kills wieder
	a.injektor_bereit = false
	a.injektor_kills = 0
	sp._getroffen(Waffe.KILL)
	pruefe(not a.injektor_bereit and a.injektor_kills == 0, "Stufe 1 lädt sich nicht wieder")
	a.aufwerten("injektor")
	a.aufwerten("injektor")
	for i in Anzug.SERUM_KILLS[3] - 1:
		sp._getroffen(Waffe.KILL)
	pruefe(not a.injektor_bereit, "ein Kill fehlt noch")
	sp._getroffen(Waffe.KILL)
	pruefe(a.injektor_bereit and a.ausbau_name("injektor") == "Kampfserum", "%d Kills laden das Kampfserum wieder" % Anzug.SERUM_KILLS[3])
	await warte(0.3)
	# aufräumen
	if sp.technik.ausbau.strahl:
		sp.technik.ausbau.strahl.queue_free()
		sp.technik.ausbau.strahl = null
	if lampe_vorher == null:
		lampe.queue_free()
		sp.kopflampe = null
		a.lampe_an = false
	else:
		lampe.stufe = lampenstufe
		lampe._staerke_setzen()
		lampe.licht.light_color = Kopflampe.FARBE
		if not lampe.an:
			lampe.schalten()
	a.belegt.assign(belegt_vorher)
	a.stufen.assign(stufen_vorher)
	a.injektor_bereit = bereit_vorher
	a.injektor_kills = 0
	sp.technik.ausbau._lampe_id = 0
	st.verbinden(a)
	await warte(0.1)


## Kopflampe als Anzugmodul (am Helm, ohne Akku, die Hand greift an den Kopf, Zombies sehen das Licht) und Prallschild
## (an der Anzugstation laden, fängt Schläge ganz ab, glüht kurz nach, zerbricht, sichtbar im Bild, am Arm und am Anzug).
func teste_kopflampe_und_schild(b: Bunker) -> void:
	var sp := b.spieler
	var st := b.anzugstation
	if st == null:
		return
	sp.global_position = st.global_position + st.global_basis.z * 1.2 + Vector3(0, 0.05, 0)
	sp.reset_physics_interpolation()
	await warte(0.1)
	var haende: Haende = null
	for h in sp.waffe.find_children("*", "Haende", true, false):
		haende = h
	# Kopflampe: ein fünfter Platz (wie aus dem Skilltree), dann einbauen
	sp.anzug.plaetze += 1
	pruefe(sp.kopflampe != null and sp.kopflampe.stufe == 0, "ohne Modul nur die Grubenlampe vom Start")
	sp.modul_einsetzen("kopflampe")
	var lampe := sp.kopflampe
	pruefe(lampe != null and lampe.stufe == 1 and not lampe.mit_akku and lampe.an, "Kopflampe brennt am Helm, ohne Akku")
	if lampe == null:
		return
	pruefe(lampe.licht.spot_range > Kopflampe.REICHWEITE and lampe.licht.spot_angle > Kopflampe.WINKEL, "Modul: weiter und breiter als die Lampe der Geisterschicht")
	await warte(0.1)
	pruefe(sp.eigenlicht > 0.5 and sp.anzug.lampe_an, "ihr Licht sehen die Zombies (%.2f)" % sp.eigenlicht)
	pruefe(await warte_bis(func(): return st.am_anzug("kopflampe"), 1.0), "Kopflampe sitzt auch am Anzug der Station")
	lampe.tick(0.02, true)
	lampe.tick(0.6, true)   # halten: ohne Akku wird nicht gekurbelt
	lampe.tick(0.02, false)
	pruefe(not lampe.an and not lampe.kurbelt and lampe.akku == Geisterschicht.AKKU_VOLL, "Drücken schaltet sofort, ohne Kurbel und ohne Verbrauch")
	pruefe(haende != null and haende._griff >= 0.0, "beim Schalten greift die linke Hand an den Helm")
	await warte(0.1)
	pruefe(sp.eigenlicht == 0.0 and not sp.anzug.lampe_an, "aus: kein eigenes Licht mehr")
	pruefe(haende != null and await warte_bis(func(): return haende._griff < 0.0, 1.0), "die Hand kehrt vom Helm zurück")
	# Prallschild an der Anzugstation laden
	var k := st.schildkauf
	pruefe(k != null and k.kosten == Anzug.SCHILD_PREIS, "Prallschild hat einen Kaufpunkt am Anzug")
	if k == null:
		return
	b.konto.gutschrift(Anzug.SCHILD_PREIS * 2)
	var stand := b.konto.stand
	pruefe(k.benutzen(sp) and sp.anzug.schild == Anzug.SCHILD_LADUNGEN and b.konto.stand == stand - Anzug.SCHILD_PREIS, "Prallschild geladen und bezahlt")
	pruefe(k.hindernis(sp) == "Prallschild ist voll" and not k.benutzen(sp), "voller Schild lässt sich nicht nachladen")
	await warte(0.2)
	pruefe(sp.prallschild != null and sp.prallschild.sichtbar(), "Schild steht im Bild")
	pruefe(st._blase.visible, "um den Anzug der Station steht die Blase")
	pruefe(haende != null and "schild" in haende.anbauten(), "Schildgeber sitzt am linken Arm")
	# Schläge: der erste kostet eine Ladung, gleich danach glüht er nach, dann wieder eine Ladung
	sp.gesundheit.wert = sp.gesundheit.maximum
	var voll := sp.gesundheit.wert
	sp.schaden_nehmen(30.0, sp.global_position + Vector3(0.5, 0, 0))
	pruefe(sp.gesundheit.wert == voll and sp.anzug.schild == Anzug.SCHILD_LADUNGEN - 1, "Schild fängt den Schlag ganz ab")
	sp.schaden_nehmen(30.0, sp.global_position)
	pruefe(sp.gesundheit.wert == voll and sp.anzug.schild == Anzug.SCHILD_LADUNGEN - 1, "gleich danach glüht er nach: kein Schaden, keine Ladung")
	for i in Anzug.SCHILD_LADUNGEN - 1:
		sp.tarnung.uhr += 1.0
		sp.schaden_nehmen(30.0, sp.global_position)
	pruefe(sp.anzug.schild == 0 and sp.gesundheit.wert == voll and sp.prallschild.bricht >= 0.0, "mit der letzten Ladung zerbricht er")
	pruefe(haende != null and await warte_bis(func(): return not "schild" in haende.anbauten(), 1.0), "Schildgeber ist weg")
	pruefe(await warte_bis(func(): return not sp.prallschild.sichtbar(), 1.5) and not st._blase.visible, "zerbrochen: nichts mehr im Bild und am Anzug")
	sp.tarnung.uhr += 1.0
	sp.schaden_nehmen(30.0, sp.global_position)
	pruefe(sp.gesundheit.wert < voll, "danach trifft ein Schlag wieder")
	pruefe(k.hindernis(sp) == "", "zerbrochen: neu laden geht")
	sp.gesundheit.wert = sp.gesundheit.maximum


## Eingebaute Module sitzen sichtbar an Händen und Ärmeln; Panzerplatte und Injektor wirken spürbar.
func teste_anzug_am_koerper(sp: Spieler) -> void:
	var haende: Haende = sp.waffe.find_children("*", "Haende", true, false)[0] if not sp.waffe.find_children("*", "Haende", true, false).is_empty() else null
	pruefe(haende != null and haende.anzug == sp.anzug, "Hände kennen den Anzug")
	if haende == null:
		return
	await process_frame
	var teile := haende.anbauten()
	for id in ["rueckenhalfter", "panzerplatte", "handschuh", "injektor", "rechner"]:
		pruefe(id in teile, "%s sitzt sichtbar an Händen oder Ärmeln (%s)" % [id, teile])
	pruefe(not "leisesohlen" in teile and not "schild" in teile, "nicht eingebaute Module sieht man nicht")
	pruefe(await warte_bis(func(): return haende._fuellstand < 0.05, 4.0), "Injektor-Kartusche am Arm ist nach dem Spritzen leer")
	pruefe(sp.schub_bis > sp.tarnung.uhr, "Injektor: danach kurz schneller")
	# Panzerplatte: nach Ruhe fängt sie einen Teil des ersten Schlags ab, gleich danach nicht mehr
	sp.gesundheit.wert = sp.gesundheit.maximum
	sp._letzter_treffer = sp.tarnung.uhr - Anzug.PLATTE_RUHE - 1.0
	sp.schaden_nehmen(20.0, sp.global_position)
	pruefe(is_equal_approx(sp.gesundheit.wert, sp.gesundheit.maximum - 20.0 * (1.0 - Anzug.PLATTE_ANTEIL)), "Panzerplatte fängt den ersten Schlag ab")
	pruefe(haende._blitz > 0.0, "Panzerschienen blitzen auf")
	var vorher := sp.gesundheit.wert
	sp.schaden_nehmen(20.0, sp.global_position)
	pruefe(is_equal_approx(sp.gesundheit.wert, vorher - 20.0), "zweiter Schlag gleich danach trifft voll")
	sp.gesundheit.wert = sp.gesundheit.maximum
	# Waffenwechsel: auch die andere Waffe trägt die Module
	sp.arsenal.wechseln(0)
	await process_frame
	await process_frame
	var andere: Array = sp.waffe.find_children("*", "Haende", true, false)
	pruefe(not andere.is_empty() and "panzerplatte" in (andere[0] as Haende).anbauten(), "Module auch an den Händen der anderen Waffe")


## Lampenschläger im Bunker: schlägt in der Schachthalle eine Lampe kaputt, solange er den Spieler nicht sieht.
func teste_lampenschlaeger(b: Bunker) -> void:
	var sp := b.spieler
	b.regie.set_physics_process(false)
	for k: Zombie in b.regie.lebend.duplicate():
		k.zurueckziehen()
	var halle := Bunker.ebene_von(BunkerPlan.EINGANG)
	var lampe: Light3D = null
	for e in b.licht._netz:
		var l: Light3D = e.licht
		if l.visible and not l.has_meta("fuell") and l.light_cull_mask & halle != 0 and BunkerPlan.bereich_von(l.global_position) == BunkerPlan.EINGANG:
			lampe = l
			break
	pruefe(lampe != null, "in der Schachthalle brennt eine Lampe")
	if lampe == null:
		b.regie.set_physics_process(true)
		return
	# Spieler weit weg in der Turbinenhalle, der Lampenschläger ein paar Meter neben der Lampe
	var zurueck := sp.global_position
	var fern: Rect2 = BunkerPlan.raum("turbinenhalle").rechteck
	sp.global_position = Vector3(fern.get_center().x, 0.05, fern.get_center().y)
	sp.reset_physics_interpolation()
	var karte := b.get_world_3d().navigation_map
	var unter := Vector3(lampe.global_position.x, 0.0, lampe.global_position.z)
	var start := NavigationServer3D.map_get_closest_point(karte, unter + Vector3(4.0, 0, 0))
	# er nimmt sich die Lampe vor, die ihm am nächsten ist: Die gilt es
	lampe = b.licht.lampe_bei(start, 30.0)
	unter = Vector3(lampe.global_position.x, 0.0, lampe.global_position.z)
	var werte := Spezialgegner.werte("lampenschlaeger", {"leben": 500.0, "tempo": 2.0, "gang": Wellen.Gang.TRABEN,
		"schaden": 0.0, "ziel": sp, "sorte": "laborant"})
	var z := Zombie.new().einrichten(werte)
	Spezialgegner.ausstatten(z)
	b.add_child(z)
	z.global_position = start
	z.reset_physics_interpolation()
	z._aufgetaucht()
	var v: Spezialverhalten = z.get_node("Spezial")
	pruefe(v != null and z.spezial == "lampenschlaeger", "Lampenschläger hat sein Verhalten")
	Engine.time_scale = 3.0
	var aus := await warte_bis(func(): return not lampe.visible, 15.0)
	Engine.time_scale = 1.0
	pruefe(aus and v.zerschlagen >= 1, "der Lampenschläger schlägt die Lampe kaputt (Abstand %.1f m)" % Vector2(z.global_position.x - unter.x, z.global_position.z - unter.z).length())
	pruefe(b.licht.lampe_bei(unter, 0.5) != lampe, "eine kaputte Lampe zählt nicht mehr")
	z.zurueckziehen()
	sp.global_position = zurueck
	sp.reset_physics_interpolation()
	b.regie.set_physics_process(true)


## Spezialgegner im Testraum: Horcher (blind, hört weit), Schreier (alarmiert weit), Nachtwache (Lampe), Zerfaller.
func teste_spezialgegner_im_testraum() -> void:
	if current_scene:
		current_scene.queue_free()
	for i in 3:
		await process_frame
	var raum := _testraum()
	root.add_child(raum)
	current_scene = raum
	for i in 6:
		await physics_frame
	var sp: Spieler = raum.get_node("Spieler")
	sp.set_process(false)   # die Sichtbarkeit setzt der Test selbst
	sp.tarnung.sichtbarkeit = 1.0
	# 1) Horcher sieht nichts, ein normaler Zombie daneben schon
	var horcher := _spezial(raum, sp, "horcher", Vector3(5, 0.05, 8))
	var normal := _spezial(raum, sp, "", Vector3(-5, 0.05, 8))
	# beide stehen still und schauen zum Spieler; zwei Sekunden lang Blicke werfen
	await physics_frame
	for i in 10:
		for z in [horcher, normal]:
			z.rotation.y = atan2(sp.global_position.x - z.global_position.x, sp.global_position.z - z.global_position.z)
			if not _jagt(z):
				z._wahrnehmung(Zombie.WAHRNEHMEN_TAKT)
	pruefe(_jagt(normal), "ein normaler Zombie sieht den Spieler in 5 m")
	pruefe(not _jagt(horcher) and horcher.aufmerksamkeit == 0.0, "der Horcher ist blind")
	# … hört aber Schritte aus doppelter Entfernung
	var leise := _spezial(raum, sp, "", Vector3(10, 0.05, -8))
	var ohr := _spezial(raum, sp, "horcher", Vector3(-10, 0.05, -8))
	Tarnung.laerm(self, Vector3(0, 0, -8), Tarnung.LAERM_GEHEN)
	pruefe(ohr.alarmiert and ohr.such_grund == Zombie.Grund.GERAEUSCH, "der Horcher hört Schritte in 10 m")
	pruefe(not leise.alarmiert, "ein normaler Zombie hört sie dort nicht")
	for z in [horcher, normal, leise, ohr]:
		z.zurueckziehen()
	# 2) Schreier: wer ihn hört, kommt aus 25 m nachsehen
	sp.tarnung.sichtbarkeit = 0.0
	var fern := _spezial(raum, sp, "", Vector3(-12, 0.05, -12))
	var knurrer := _spezial(raum, sp, "", Vector3(12, 0.05, 10))
	knurrer.entdecken()
	pruefe(not fern.alarmiert, "normales Knurren reicht keine 25 m weit")
	var schreier := _spezial(raum, sp, "schreier", Vector3(12, 0.05, 9))
	schreier.entdecken()
	pruefe(fern.alarmiert, "den Schreier hört man auch in 25 m")
	await warte(0.4)
	pruefe(schreier._stimme.pitch_scale > 1.5, "der Schreier schreit")
	for z in [fern, knurrer, schreier]:
		z.zurueckziehen()
	# 3) Nachtwache: ihre Lampe macht den Spieler sichtbar
	var messpunkte: Array[Vector3] = [sp.global_position + Vector3(0, 0.5, 0), sp.global_position + Vector3(0, 1.5, 0)]
	sp.lichtmesser.neu_suchen()
	var dunkel := sp.lichtmesser.messen(messpunkte)
	var wache := _spezial(raum, sp, "nachtwache", Vector3(0, 0.05, 13))
	wache.rotation.y = PI
	await warte(0.4)
	var v: Spezialverhalten = wache.get_node("Spezial")
	pruefe(v.lampe != null and v.lampe.visible, "die Nachtwache trägt eine Lampe")
	sp.lichtmesser.neu_suchen()
	var hell := sp.lichtmesser.messen(messpunkte)
	pruefe(hell > dunkel + 0.05, "im Lichtkegel ist der Spieler heller (%.2f → %.2f)" % [dunkel, hell])
	wache.zurueckziehen()
	# 4) Zerfaller: zerfällt in drei kleine, die sofort jagen
	var dick := _spezial(raum, sp, "zerfaller", Vector3(0, 0.05, 3.5))
	pruefe(dick.groesse > 1.0, "der Zerfaller ist größer")
	var kinder: Array[Zombie] = []
	dick.nachwuchs.connect(func(k: Zombie): kinder.append(k))
	dick.treffer(10000.0, &"koerper", dick.global_position, Vector3.FORWARD)
	await warte(0.3)
	pruefe(kinder.size() == Spezialgegner.SPLITTER, "der Zerfaller zerfällt in %d (%d)" % [Spezialgegner.SPLITTER, kinder.size()])
	pruefe(kinder.all(func(k: Zombie): return is_instance_valid(k) and k.sorte == "splitter" and k.groesse < 1.0 and _jagt(k)),
		"die Splitter sind klein und jagen sofort")
	for k in kinder:
		if is_instance_valid(k):
			k.zurueckziehen()
	await warte(0.3)
	raum.queue_free()
	current_scene = null
	for i in 6:
		await physics_frame



## Gegner der Etagen im Testraum (gegner/spezial/, gegner/boss/): Ausrüstung sitzt, Schwachstellen und Schild fangen
## Schüsse ab, Wühler, Glüher, Peiler, Porzellangast und Sommelier tun, was sie sollen, und die drei Bosse auch.
func teste_etagen_gegner_im_testraum() -> void:
	if current_scene:
		current_scene.queue_free()
	for i in 3:
		await process_frame
	var raum := _testraum()
	root.add_child(raum)
	current_scene = raum
	for i in 6:
		await physics_frame
	var sp: Spieler = raum.get_node("Spieler")
	sp.set_process(false)   # Blick und Sichtbarkeit setzt der Test selbst
	sp.tarnung.sichtbarkeit = 1.0
	var physik := raum.get_world_3d().direct_space_state
	# 1) Schildträger: das Schild fängt die Kugel ab, der Zombie dahinter bleibt heil; über das Schild hinweg trifft man den Kopf
	var schild := _spezial(raum, sp, "schildtraeger", Vector3(0, 0.05, 3.5))
	for i in 3:
		await physics_frame
	var st: Schildtraeger = schild.get_node("Spezial")
	var platte := st.schild()
	pruefe(platte != null and platte.haelt and schild._figur.ausruestung.size() == Montur.SORTEN.schildtraeger.size(),
		"der Schildträger trägt ein Schild, das Kugeln hält")
	var auge := sp.global_position + Vector3(0, 1.6, 0)
	var abfrage := PhysicsRayQueryParameters3D.create(auge, schild.global_position + Vector3(0, 1.0, 0), Waffe.MASKE_SCHUSS, [sp.get_rid()])
	abfrage.collide_with_areas = true
	var treffer := physik.intersect_ray(abfrage)
	pruefe(treffer.get("collider") == platte, "auf die Brust gezielt trifft die Kugel das Schild (%s)" % [treffer.get("collider")])
	var leben_schild := schild.leben
	if platte:
		Schiessding.melden(platte, platte.global_position, Vector3.FORWARD, 80.0)
	pruefe(schild.leben == leben_schild and st.abgewehrt == 1, "das Schild hält, der Schildträger bleibt heil")
	var kopf_zone: Area3D = null
	for zone in schild._zonen:
		if zone.get_meta("teil") == "kopf":
			kopf_zone = zone
	if kopf_zone:
		abfrage.to = (kopf_zone.get_child(0) as Node3D).global_position
		treffer = physik.intersect_ray(abfrage)
		pruefe(treffer.get("collider") == kopf_zone, "über das Schild hinweg trifft man den Kopf (%s)" % [treffer.get("collider")])
	schild.zurueckziehen()
	# 2) Glüher: ein Schuss auf den Tank, er platzt und trifft Zombies in der Nähe
	var glueher := _spezial(raum, sp, "glueher", Vector3(7, 0.05, -2))
	var nachbar := _spezial(raum, sp, "", Vector3(8.5, 0.05, -2))
	await physics_frame
	var g: Glueher = glueher.get_node("Spezial")
	var tank := g.tank_stelle()
	pruefe(tank != null and not tank.haelt, "der Glüher trägt einen Tank als Schwachstelle")
	var leben_nachbar := nachbar.leben
	if tank:
		Schiessding.melden(tank, tank.global_position, Vector3.FORWARD, 100.0)
	pruefe(glueher.ist_tot(), "ein Schuss auf den Tank tötet den Glüher")
	pruefe(await warte_bis(func(): return g.geplatzt, 2.0), "… und er platzt")
	pruefe(nachbar.leben < leben_nachbar, "die Druckwelle trifft Zombies in der Nähe (%.0f → %.0f)" % [leben_nachbar, nachbar.leben])
	nachbar.zurueckziehen()
	# 3) Peiler: ruft Zombies im Umkreis zum Spieler; ohne Funkgerät ist Schluss damit
	sp.tarnung.sichtbarkeit = 0.0
	var peiler := _spezial(raum, sp, "peiler", Vector3(-7, 0.05, -2))
	var fern := _spezial(raum, sp, "", Vector3(-12, 0.05, -12))
	await physics_frame
	var p: Peiler = peiler.get_node("Spezial")
	p.peilen()
	pruefe(fern.alarmiert and p.gepeilt == 1, "der Peiler ruft Zombies aus 10 m zum Spieler")
	if p.funk():
		Schiessding.melden(p.funk(), p.funk().global_position, Vector3.FORWARD, 100.0)
	pruefe(not p.funkt, "Funkgerät zerschossen: er funkt nicht mehr")
	for z in [peiler, fern]:
		z.zurueckziehen()
	sp.tarnung.sichtbarkeit = 1.0
	# 4) Porzellangast: steht still, solange man hinsieht, und rennt, wenn man wegschaut
	var gast := _spezial(raum, sp, "porzellangast", Vector3(6, 0.05, 3))
	var pg: Porzellangast = gast.get_node("Spezial")
	var zu_ihm := gast.global_position - sp.global_position
	sp.kopf.rotation_degrees = Vector3(0, rad_to_deg(atan2(-zu_ihm.x, -zu_ihm.z)), 0)
	pruefe(await warte_bis(func(): return pg.gesehen, 1.0) and gast._anim.speed_scale == 0.0, "der Porzellangast erstarrt, wenn man ihn ansieht")
	var langsam := gast.tempo
	sp.kopf.rotation_degrees = Vector3(0, rad_to_deg(atan2(zu_ihm.x, zu_ihm.z)), 0)
	pruefe(await warte_bis(func(): return not pg.gesehen, 1.0) and gast.tempo > langsam * 2.0, "schaut man weg, rennt er (%.1f → %.1f)" % [langsam, gast.tempo])
	gast.zurueckziehen()
	sp.kopf.rotation_degrees = Vector3.ZERO
	# 5) Sommelier: die Flasche fliegt im Bogen und trifft
	var sommelier := _spezial(raum, sp, "sommelier", Vector3(-6, 0.05, 2))
	sommelier.schaden = 40.0
	await physics_frame
	var so: Sommelier = sommelier.get_node("Spezial")
	pruefe(so.flasche() != null, "der Sommelier hat eine Flasche in der Hand")
	var gesund := sp.gesundheit.wert
	so.werfen()
	pruefe(await warte_bis(func(): return sp.gesundheit.wert < gesund, 2.5), "die Flasche trifft den Spieler (%.0f → %.0f)" % [gesund, sp.gesundheit.wert])
	sommelier.zurueckziehen()
	sp.gesundheit.heilen(1000.0)
	# 6) Wühler: gräbt sich ein, ist unten nicht zu treffen und bricht nah beim Spieler wieder heraus
	var wuehler := _spezial(raum, sp, "wuehler", Vector3(10, 0.05, -10))
	await physics_frame
	var w: Wuehler = wuehler.get_node("Spezial")
	w.eingraben()
	pruefe(await warte_bis(func(): return w.phase == Wuehler.Phase.UNTEN, 2.0) and wuehler.collision_layer == 0,
		"der Wühler gräbt sich ein und ist unten nicht zu treffen")
	pruefe(await warte_bis(func(): return w.phase == Wuehler.Phase.OBEN, 7.0), "… und kommt wieder heraus")
	var neben := wuehler.global_position - sp.global_position
	pruefe(Vector2(neben.x, neben.z).length() < Wuehler.ABSTAND.y + 1.0, "… nah beim Spieler (%.1f m)" % Vector2(neben.x, neben.z).length())
	wuehler.zurueckziehen()
	await teste_bosse_im_testraum(raum, sp)
	raum.queue_free()
	current_scene = null
	for i in 6:
		await physics_frame


## Die drei Bosse der Etagen (gegner/boss/): eigene Angriffe, Schwachstellen, Helfer, keine Glieder ab, Trugbilder.
func teste_bosse_im_testraum(raum: Node3D, sp: Spieler) -> void:
	sp.gesundheit.heilen(1000.0)
	# Grubenvogt: Bodenriss, Steinwurf, Scheinwerfer als Schwachstelle
	var vogt := _boss(raum, sp, "grubenvogt", Vector3(-8, 0.05, -8))
	for i in 3:
		await physics_frame
	var gv := Bosse.verhalten(vogt) as Grubenvogt
	pruefe(gv != null and gv.scheinwerfer != null and vogt._figur.ausruestung.size() == Montur.SORTEN.grubenvogt.size(),
		"der Grubenvogt trägt Helm mit Scheinwerfer und Presslufthammer")
	var gesund := sp.gesundheit.wert
	var weg := sp.global_position - vogt.global_position
	weg.y = 0.0
	gv.bodenriss(weg)
	pruefe(await warte_bis(func(): return sp.gesundheit.wert < gesund, 3.0), "der Bodenriss läuft zum Spieler und trifft")
	sp.gesundheit.heilen(1000.0)
	gesund = sp.gesundheit.wert
	gv.steinwurf(sp)
	pruefe(await warte_bis(func(): return sp.gesundheit.wert < gesund, 3.0), "der Brocken trifft den Spieler")
	sp.gesundheit.heilen(1000.0)
	vogt.treffer(vogt.max_leben * 0.2, &"glied", vogt.global_position + Vector3(0.6, 1.5, 0), Vector3.FORWARD)
	pruefe(vogt.glieder_ab.is_empty(), "Bosse verlieren keine Glieder")
	var rufe := []
	gv.helfer_rufen.connect(func(n: int, art: String): rufe.append([n, art]))
	vogt.treffer(vogt.max_leben * 0.2, &"koerper", vogt.global_position, Vector3.FORWARD)
	await physics_frame
	await physics_frame
	pruefe(rufe.size() == 1 and rufe[0][1] == Bosse.ARTEN.grubenvogt.helfer_art, "bei zwei Dritteln ruft er Helfer (%s)" % [rufe])
	var leben := vogt.leben
	var helm := gv.stelle("scheinwerfer")
	if helm:
		Schiessding.melden(helm, helm.global_position, Vector3.FORWARD, 300.0)
	pruefe(gv.geblendet and not gv.spuert and gv.ist_betaeubt() and vogt.sicht_faktor < 1.0,
		"Scheinwerfer zerschossen: geblendet, betäubt, sieht schlechter")
	pruefe(vogt.leben < leben - 300.0, "ein Treffer auf die Schwachstelle trifft ihn stärker (%.0f)" % (leben - vogt.leben))
	vogt.treffer(vogt.leben + 1.0, &"koerper", vogt.global_position, Vector3.FORWARD)
	pruefe(vogt.ist_tot(), "der Grubenvogt fällt")
	# Schaltwärter: Lichtbogen trifft im Freien, nicht hinter der Wand; zwei Spulen zerschossen: er bricht zusammen
	var sw := _boss(raum, sp, "schaltwaerter", Vector3(8, 0.05, -6))
	for i in 3:
		await physics_frame
	var s := Bosse.verhalten(sw) as Schaltwaerter
	pruefe(s != null and s.lichter.size() == 2, "der Schaltwärter hat zwei leuchtende Spulen")
	gesund = sp.gesundheit.wert
	s._ziel_punkt = sp.global_position + Vector3(0, 1.0, 0)
	s.lichtbogen(sp)
	pruefe(sp.gesundheit.wert < gesund, "der Lichtbogen trifft, wer stehen bleibt")
	sp.gesundheit.heilen(1000.0)
	sw.global_position = Vector3(0, 0.05, -6)   # hinter der Wand
	gesund = sp.gesundheit.wert
	s._ziel_punkt = sp.global_position + Vector3(0, 1.0, 0)
	s.lichtbogen(sp)
	pruefe(sp.gesundheit.wert == gesund, "hinter der Wand ist man vor dem Blitz sicher")
	for name_stelle: String in Schaltwaerter.SPULEN:
		var spule := s.stelle(name_stelle)
		if spule:
			Schiessding.melden(spule, spule.global_position, Vector3.FORWARD, 300.0)
	pruefe(s.spulen_heil == 0 and s.ist_betaeubt() and s.lichter.is_empty(), "beide Spulen zerschossen: er bricht zusammen")
	sw.zurueckziehen()
	# Betriebsführer: Bescheide treffen, wer stehen bleibt; Kündigung im Umkreis; Durchwahl; ohne Stempel wankt er
	sp.gesundheit.heilen(1000.0)
	var bf := _boss(raum, sp, "betriebsfuehrer", Vector3(6, 0.05, -8))
	for i in 3:
		await physics_frame
	var bt := Bosse.verhalten(bf) as Betriebsfuehrer
	pruefe(bt != null and bt.stelle("stempel") != null and bf._figur.ausruestung.size() == Montur.SORTEN.betriebsfuehrer.size(),
		"der Betriebsführer trägt Stempel, Aktenkoffer und Ehrennadel")
	var bescheide := bt.bescheid(sp)
	pruefe(bescheide.size() == Betriebsfuehrer.BESCHEIDE and bescheide[0].trifft(sp.global_position), "Bescheide: ein Stempelrahmen liegt unter dem Spieler")
	gesund = sp.gesundheit.wert
	bescheide[0].schlagen()
	pruefe(sp.gesundheit.wert < gesund and bescheide[0].getroffen == 1, "der Stempel trifft, wer stehen bleibt")
	sp.gesundheit.heilen(1000.0)
	var b2 := Bescheid.setzen(raum, sp.global_position + Vector3(5, 0, 0), func() -> Array: return [sp], 30.0, bt.farbe())
	gesund = sp.gesundheit.wert
	b2.schlagen()
	pruefe(sp.gesundheit.wert == gesund and b2.getroffen == 0, "wer ausweicht, bleibt heil")
	bf.global_position = sp.global_position + Vector3(2.0, 0, 0)
	gesund = sp.gesundheit.wert
	bt.kuendigung(sp)
	pruefe(sp.gesundheit.wert < gesund, "Kündigung: der Stempelschlag trifft im Umkreis")
	sp.gesundheit.heilen(1000.0)
	bt.einwaehlen(sp)
	pruefe(bt.zug_jetzt == Betriebsfuehrer.Zug.LEITUNG and bf.collision_layer == 0, "er verschwindet in der Leitung und ist nicht zu treffen")
	bt.austreten(sp)
	var abstand_bf := Vector2(bf.global_position.x - sp.global_position.x, bf.global_position.z - sp.global_position.z).length()
	pruefe(bt.zug_jetzt == Betriebsfuehrer.Zug.NICHTS and bf.collision_layer != 0 and abstand_bf < Betriebsfuehrer.AUSTRITT.y + 4.0,
		"… und tritt in der Nähe des Spielers wieder heraus (%.1f m)" % abstand_bf)
	var st := bt.stelle("stempel")
	if st:
		Schiessding.melden(st, st.global_position, Vector3.FORWARD, 300.0)
	pruefe(not bt.stempel_heil and bt.ist_betaeubt(), "Stempel zerschossen: er wankt und stellt keine Bescheide mehr aus")
	bf.zurueckziehen()
	for x in raum.find_children("*", "Bescheid", false, false):
		x.queue_free()
	# Gastgeber: Maskenball mit zwei Trugbildern, die zu Rauch zerfallen; stirbt er, vergehen sie
	var gg := _boss(raum, sp, "gastgeber", Vector3(-6, 0.05, -10))
	for i in 3:
		await physics_frame
	var gast := Bosse.verhalten(gg) as Gastgeber
	pruefe(gast != null and (gast.lichter[0] as OmniLight3D).light_color == Gastgeber.ROT, "der echte Gastgeber trägt ein rotes Licht")
	gast.maskenball(sp)
	pruefe(gast.trugbilder.size() == Gastgeber.TRUGBILDER, "Maskenball: %d Trugbilder (%d)" % [Gastgeber.TRUGBILDER, gast.trugbilder.size()])
	var abstand := Vector2(gg.global_position.x - sp.global_position.x, gg.global_position.z - sp.global_position.z).length()
	pruefe(abstand > Gastgeber.KREIS.x - 1.6 and abstand < Gastgeber.KREIS.y + 1.6, "er taucht im Kreis um den Spieler auf (%.1f m)" % abstand)
	pruefe(gast.trugbilder.all(func(t: Zombie): return t.spezial == Trugbild.SORTE and t.max_leben < gg.max_leben * 0.1 and t.sorte == gg.sorte),
		"die Trugbilder sehen aus wie er, halten aber wenig aus")
	if gast.trugbilder.size() == Gastgeber.TRUGBILDER:
		var eins := gast.trugbilder[0]
		var eins_id := eins.get_instance_id()   # nur die Kennung: der Zombie selbst wird frei gegeben
		var zwei_id := gast.trugbilder[1].get_instance_id()
		var koepfe := raum.find_children("Kopf*", "RigidBody3D", false, false).size()
		eins.treffer(eins.leben + 1.0, &"kopf", eins.global_position + Vector3(0, 2, 0), Vector3.FORWARD)
		pruefe(await warte_bis(func(): return not is_instance_id_valid(eins_id), 1.0), "ein Trugbild zerfällt zu Rauch")
		pruefe(raum.find_children("Kopf*", "RigidBody3D", false, false).size() == koepfe, "… ohne Kopf und Leiche")
		gg.treffer(gg.leben + 1.0, &"koerper", gg.global_position, Vector3.FORWARD)
		pruefe(await warte_bis(func(): return not is_instance_id_valid(zwei_id), 1.0), "stirbt der Gastgeber, vergehen seine Trugbilder")
	await warte(0.3)


func _boss(welt: Node3D, sp: Spieler, art: String, ort: Vector3) -> Zombie:
	var z := Zombie.new().einrichten(Bosse.werte(art, Wellen.Stufe.NORMAL, Wellen.BOSS_AB, sp))
	Bosse.ausstatten(z, art, Wellen.Stufe.NORMAL)
	welt.add_child(z)
	z.global_position = ort
	z.reset_physics_interpolation()
	z._aufgetaucht()
	z.set_physics_process(false)
	return z


## Verhalten im Kampf (gegner/zombie.gd): Umzingeln im Rudel, Anspringen, Haken schlagen, Taumeln mit Wucht,
## Treffer im Einstieg, Festnageln, Pause und was nach dem Tod des Spielers passiert. Im Testraum wie die Tarnung.
func teste_rudel_im_testraum() -> void:
	if current_scene:
		current_scene.queue_free()
	for i in 3:
		await process_frame
	var raum := _testraum()
	root.add_child(raum)
	current_scene = raum
	for i in 6:
		await physics_frame
	var sp: Spieler = raum.get_node("Spieler")
	sp.set_process(false)   # die Sichtbarkeit setzt der Test selbst
	_spieler_hin(sp, Vector3(0, 0.05, 8), 1.0, false)
	# 1) Rudel: der erste geht direkt, die nächsten scheren abwechselnd links und rechts aus
	var rudel: Array[Zombie] = []
	for i in 3:
		var z := _spezial(raum, sp, "", Vector3(-1.0 + i, 0.05, -4.0))
		z.entdecken(false)
		rudel.append(z)
	pruefe(is_zero_approx(rudel[0]._flanke), "der erste Jäger läuft direkt auf den Spieler zu")
	pruefe(rudel[1]._flanke * rudel[2]._flanke < 0.0, "die nächsten kommen von links und rechts (%.2f, %.2f)" % [rudel[1]._flanke, rudel[2]._flanke])
	var seitlich := rudel[1].anlaufpunkt()
	pruefe(seitlich.distance_to(rudel[1].spur) > 2.0, "aus der Ferne läuft ein Flankierer neben den Spieler (%.1f m)" % seitlich.distance_to(rudel[1].spur))
	rudel[1].global_position = sp.global_position + Vector3(0, 0, -2.0)
	pruefe(rudel[1].anlaufpunkt().is_equal_approx(rudel[1].spur), "aus der Nähe geht er direkt auf ihn los")
	for z in rudel:
		z.set_physics_process(true)
	pruefe(await warte_bis(func(): return rudel.all(func(k: Zombie): return k.global_position.distance_to(sp.global_position) < 2.2), 20.0),
		"das Rudel erreicht den Spieler")
	var winkel := rudel.map(func(k: Zombie): return rad_to_deg(atan2(k.global_position.x - sp.global_position.x, k.global_position.z - sp.global_position.z)))
	pruefe(winkel.max() - winkel.min() > 50.0, "das Rudel kommt von verschiedenen Seiten (Winkel: %s)" % [winkel])
	for z in rudel:
		z.zurueckziehen()
	# 2) Wucht: kleine Treffer stecken zähe Zombies weg, ein harter wirft sie zurück, danach sind sie kurz standfest
	var zaeh := _spezial(raum, sp, "", Vector3(0, 0.05, 3.0))
	zaeh.max_leben = 1000.0
	zaeh.leben = 1000.0
	zaeh.entdecken(false)
	zaeh.treffer(20.0, &"koerper", zaeh.global_position, Vector3.BACK)
	pruefe(zaeh._stolpern == 0.0, "ein kleiner Treffer bringt einen zähen Zombie nicht ins Taumeln")
	zaeh.treffer(180.0, &"koerper", zaeh.global_position, Vector3.BACK)
	pruefe(zaeh._stolpern > 0.0 and zaeh._stoss.z > 1.0, "ein harter Treffer wirft ihn in Schussrichtung zurück (%s)" % zaeh._stoss)
	zaeh._stolpern = 0.0
	zaeh.treffer(180.0, &"koerper", zaeh.global_position, Vector3.BACK)
	pruefe(zaeh._stolpern == 0.0, "gleich danach ist er standfest: Dauerfeuer hält ihn nicht fest")
	zaeh._wucht = 0.0
	zaeh.treffer(80.0, &"kopf", zaeh.global_position, Vector3.BACK)
	pruefe(zaeh._wucht > 0.15, "Kopftreffer zählen doppelt")
	zaeh.zurueckziehen()
	# 3) Anspringen: ein schneller Zombie springt aus 3,5 m an; wer stehen bleibt, wird getroffen
	_spieler_hin(sp, Vector3(0, 0.05, 8), 1.0, false)
	var springer := _spezial(raum, sp, "", Vector3(0, 0.05, 4.5))
	springer.gang = Wellen.Gang.RENNEN
	springer.tempo = 4.0
	springer.schaden = 5.0
	pruefe(not _spezial(raum, sp, "", Vector3(9, 0.05, 9))._schnell(), "Schlurfer springen nicht")
	springer.rotation.y = 0.0
	springer.entdecken(false)
	pruefe(springer.kann_springen(), "aus 3,5 m mit freier Bahn springt er an")
	var leben_vorher := sp.gesundheit.wert
	springer._sprung_ab = 0.0
	springer.set_physics_process(true)
	pruefe(await warte_bis(func(): return springer._sprung, 2.0), "der schnelle Zombie holt zum Sprung aus")
	pruefe(await warte_bis(func(): return sp.gesundheit.wert < leben_vorher, 2.0), "der Ansprung trifft (%.0f → %.0f)" % [leben_vorher, sp.gesundheit.wert])
	pruefe(await warte_bis(func(): return not springer._sprung, 2.0), "danach fängt er sich und jagt weiter")
	pruefe(not springer.kann_springen(), "gleich danach springt er nicht noch einmal")
	# … wer während des Ausholens zur Seite geht, bleibt heil
	springer.global_position = Vector3(0, 0.05, 4.5)
	springer.rotation.y = 0.0
	springer.reset_physics_interpolation()
	springer._sprung_ab = 0.0
	springer._angriff_pause = 1.0
	pruefe(await warte_bis(func(): return springer._sprung, 2.0), "er holt noch einmal aus")
	await warte_bis(func(): return springer._angriff_zeit > Zombie.SPRUNG_AUSHOLEN * Zombie.SPRUNG_ZIELEN, 1.0)
	_spieler_hin(sp, Vector3(2.6, 0.05, 8), 1.0, false)
	leben_vorher = sp.gesundheit.wert
	await warte_bis(func(): return not springer._sprung, 2.0)
	pruefe(sp.gesundheit.wert == leben_vorher, "zur Seite ausgewichen: der Sprung geht ins Leere")
	# 4) Haken schlagen: zielt der Spieler auf ihn, weicht er seitlich aus
	springer.global_position = Vector3(0, 0.05, -2.0)
	springer.reset_physics_interpolation()
	springer._haken_ab = 0.0
	springer._zuletzt_gesehen = sp.tarnung.uhr
	sp.kamera.look_at(springer.global_position + Vector3(0, 1.2, 0))
	springer._haken_pruefen(0.0, sp.global_position - springer.global_position)
	pruefe(springer._haken > 0.0, "angezielt: der schnelle Zombie schlägt einen Haken")
	springer.zurueckziehen()
	# 5) im Einstieg getroffen: danach weiß er, wo der Schütze steht
	var kriecher := Zombie.new().einrichten({"sorte": ZombieKoerper.VARIANTEN[0], "leben": 200.0, "tempo": 1.0, "ziel": sp, "schaden": 0.0})
	raum.add_child(kriecher)
	kriecher.global_position = Vector3(-8, 0.05, -8)
	sp.tarnung.sichtbarkeit = 0.0
	kriecher.treffer(10.0, &"koerper", kriecher.global_position, Vector3.FORWARD)
	pruefe(kriecher.zustand == Zombie.Zustand.AUFTAUCHEN, "im Einstieg zuckt er nicht")
	kriecher._aufgetaucht()
	pruefe(_jagt(kriecher), "draußen jagt er gleich den, der auf ihn geschossen hat")
	kriecher.zurueckziehen()
	# 6) festgenagelt beim Suchen: er weiß, wer vor ihm steht, und läuft danach weiter
	var genagelt := _spezial(raum, sp, "", Vector3(4, 0.05, 6))
	genagelt.suchen_bei(Vector3(8, 0, 0), 0)
	genagelt.festnieten(0.3)
	pruefe(_jagt(genagelt) and genagelt.ziel.tarnung.uhr - genagelt._zuletzt_gesehen < 0.1, "festgenagelt: jagt den Schützen")
	genagelt.set_physics_process(true)
	await warte(0.6)
	pruefe(genagelt._anim.current_animation in ["Walk", "Run", "Run_Arms", "HitReact"], "losgerissen läuft er weiter (%s)" % genagelt._anim.current_animation)
	genagelt.zurueckziehen()
	# 7) Pause: die eigene Uhr steht, niemand gilt danach als festgesteckt
	var wartend := _spezial(raum, sp, "", Vector3(-6, 0.05, 2))
	wartend.set_physics_process(true)
	await warte(0.3)
	var vorher := wartend.steckt()
	paused = true
	await create_timer(1.0, true).timeout
	paused = false
	pruefe(wartend.steckt() - vorher < 0.3, "die Pause zählt nicht als Festhängen (%.1f s)" % (wartend.steckt() - vorher))
	wartend.zurueckziehen()
	# 8) der Spieler ist tot: die Zombies laufen nicht weiter geradeaus, sondern bleiben bei ihm stehen
	_spieler_hin(sp, Vector3(0, 0.05, 8), 1.0, false)
	var jaeger := _spezial(raum, sp, "", Vector3(0, 0.05, -6))
	jaeger.tempo = 1.6
	jaeger.entdecken(false)
	jaeger.set_physics_process(true)
	await warte(1.5)
	sp.tot = true
	pruefe(await warte_bis(func(): return jaeger._ruht, 15.0), "nach dem Tod des Spielers bleibt er stehen")
	var halt := jaeger.global_position
	await warte(1.5)
	pruefe(jaeger.global_position.distance_to(halt) < 0.3 and halt.distance_to(sp.global_position) < 2.5,
		"und zwar beim Spieler, ohne weiterzulaufen (%.1f m vom Spieler, %.2f m bewegt)" % [halt.distance_to(sp.global_position), jaeger.global_position.distance_to(halt)])
	sp.tot = false
	jaeger.zurueckziehen()
	await warte(0.3)
	raum.queue_free()
	current_scene = null
	for i in 6:
		await physics_frame

## Zombie einer Art (oder normal) ohne Schaden, schon aus dem Einstieg heraus; er bewegt sich erst, wenn der Test es will.
func _spezial(welt: Node3D, sp: Spieler, art: String, ort: Vector3) -> Zombie:
	var werte := {"sorte": ZombieKoerper.VARIANTEN[0], "leben": 200.0, "tempo": 1.0, "gang": Wellen.Gang.SCHLURFEN,
		"schaden": 0.0, "ziel": sp}
	if art != "":
		werte = Spezialgegner.werte(art, werte)
	var z := Zombie.new().einrichten(werte)
	Spezialgegner.ausstatten(z)
	welt.add_child(z)
	z.global_position = ort
	z.reset_physics_interpolation()
	z._aufgetaucht()
	z.set_physics_process(false)
	return z


## Spielgefühl im Bunker: Rückstoß mit Erholung, Rutschen, Erschütterung, Hitstop bei Kills.
func teste_spielgefuehl(b: Bunker) -> void:
	var sp := b.spieler
	# ohne Zombies der laufenden Welle: Wer den Spieler anrempelt, verfälscht Rutschen und Springen
	b.regie.set_physics_process(false)
	for z: Zombie in b.regie.lebend.duplicate():
		z.zurueckziehen()
	_spieler_hin(sp, BunkerPlan.strecken(Vector3(-4.4, 0.05, 9.0)), 0.5, false)
	await warte(0.3)
	pruefe(sp.is_on_floor(), "Spieler steht für die Bewegungstests")
	# Rückstoß: Blick geht hoch, nach der Feuerpause holt er einen Teil zurück
	sp._blick = Vector2(0.0, 0.0)
	sp.rueckstoss_geben(Vector2(0.0, 4.0))
	var oben := sp._blick.y
	pruefe(oben > 1.0 and sp.rueckzug().y > 0.5, "Rückstoß hebt den Blick (%.2f)" % oben)
	await warte(0.8)
	pruefe(sp.rueckzug().length() < 0.05, "Rückstoß ist zurückgeholt")
	pruefe(sp._blick.y < oben - 0.5 and sp._blick.y > 0.0, "Blick sinkt zurück, aber nicht ganz (%.2f)" % sp._blick.y)
	sp.rueckstoss_geben(Vector2(0.0, 4.0))
	sp.blick_drehen(Vector2(0.0, -3.0))
	pruefe(sp.rueckzug().y == 0.0, "selbst nach unten gezogen: nichts mehr zurückzuholen")
	# Rutschen aus vollem Lauf: schneller als Sprinten, geduckt, aber für die Tarnung nicht versteckt
	sp._blick = Vector2(0.0, 0.0)
	sp.velocity = Vector3(0.0, 0.0, -Spieler.TEMPO_SPRINT)
	pruefe(sp.rutschen_starten(), "Aus vollem Lauf rutscht man los")
	pruefe(sp.horizontal_tempo() > Spieler.TEMPO_SPRINT, "Rutschen ist schneller als Sprinten (%.1f)" % sp.horizontal_tempo())
	await warte(Lichtmesser.TAKT + 0.1)
	pruefe(sp.rutscht() and sp._duckt, "beim Rutschen ist man unten")
	pruefe(not sp.tarnung.duckt, "Rutschen zählt für die Zombies nicht als Ducken")
	pruefe(is_equal_approx(sp.fov_zusatz(),Einstellungen.sichtfeld_versatz()), "Sichtfeld bleibt beim Rutschen stabil")
	pruefe(await warte_bis(func(): return not sp.rutscht(), 2.0), "Rutschen endet von selbst")
	pruefe(await warte_bis(func(): return sp.kann_springen() or not sp.is_on_floor(), 0.3), "nach dem Rutschen kann man springen")
	sp.velocity = Vector3.ZERO
	pruefe(not sp.rutschen_starten(), "im Stehen rutscht man nicht")
	# Erschütterung bei Schlägen klingt ab
	sp.schaden_nehmen(1.0, sp.global_position + Vector3.RIGHT)
	pruefe(sp.erschuetterung() > 0.0 and sp.erschuetterung() <= 0.15, "Leichter Schlag bewegt die Kamera nur schwach")
	await warte(1.0)
	pruefe(sp.erschuetterung() == 0.0, "Beben klingt ab")
	# Hitstop: ein Kill hält die Welt kurz an, danach läuft sie im alten Tempo weiter
	Trefferpause._letzte_ms = -100000   # Abstand zur letzten Pause zählt in echter Zeit
	var tempo := Engine.time_scale
	sp.waffe.getroffen.emit(Waffe.KILL)
	pruefe(Trefferpause.laeuft() and Engine.time_scale < tempo, "Kill hält die Welt kurz an")
	pruefe(b.hud._marker_zeit > 0.0 and b.hud._marker_art == Waffe.KILL, "HUD zeigt den Kill-Marker")
	sp.waffe.getroffen.emit(Waffe.TREFFER)
	pruefe(b.hud._marker_art == Waffe.KILL, "ein Treffer überschreibt den Kill-Marker nicht")
	await create_timer(0.2, true, false, true).timeout
	pruefe(not Trefferpause.laeuft() and is_equal_approx(Engine.time_scale, tempo), "danach läuft die Zeit wieder")
	b.regie.set_physics_process(true)


func teste_tod(b: Bunker) -> void:
	var ende := [{}]
	b.regie.partie_vorbei.connect(func(s): ende[0] = s)
	b.spieler.schaden_nehmen(1000.0, b.spieler.global_position + Vector3.FORWARD)
	pruefe(b.spieler.tot, "Spieler stirbt")
	pruefe(b.regie.vorbei and not ende[0].is_empty(), "Partie ist vorbei")
	pruefe(ende[0].get("welle", 0) == 1 and ende[0].get("kills", 0) == 1, "Statistik am Ende (%s)" % [ende[0]])
	pruefe(not b.spieler.waffe.schiessen(), "Tote schießen nicht")
	var tonspur := root.get_node_or_null("Tonspur") as Musik
	pruefe(tonspur != null and tonspur.letzter_einwurf == "ende" and Musik.lage_von(b).get("tot", false), "Tod: Musik bricht ab, Einwurf „ende“")
	b.spieler.schaden_nehmen(10.0, Vector3.ZERO)
	pruefe(b.spieler.gesundheit.wert == 0.0, "Tote nehmen keinen Schaden mehr")
	pruefe(ende[0].has("splitter") and Steuerung.skilltree.beste_welle == 1, "Partie wird für den Skilltree abgerechnet")
	await warte(0.5)
	pruefe(b.hud._ende.visible, "Endbildschirm erscheint")
	pruefe(b.hud._ende_text.text.contains("Kernsplitter"), "Endbildschirm nennt die Kernsplitter")


# --- Hauptmenü und Zombie-Grube ------------------------------------------------------------------

func teste_menue() -> void:
	pruefe(ProjectSettings.get_setting("application/run/main_scene") == Steuerung.MENUE, "Spiel startet im Hauptmenü")
	Steuerung.zum_menue()
	await warte_bis(func(): return current_scene is Hauptmenue and current_scene.is_node_ready(), 10.0)
	var m := current_scene as Hauptmenue
	pruefe(m != null, "Hauptmenü lädt")
	if m == null:
		return
	pruefe(not paused, "im Menü ist nichts pausiert")
	pruefe(Steuerung.im_menue(), "Steuerung erkennt das Menü")
	pruefe(m.eintraege.size() == 6, "Zechenkolonie, Bunker, Run, Geisterschicht, Grube und Schießstand zur Wahl")
	pruefe(Hauptmenue.EINTRAEGE[0].pfad == Steuerung.KOLONIE and Hauptmenue.EINTRAEGE[0].get("haupt", false) and Hauptmenue.EINTRAEGE[1].pfad == Steuerung.BUNKER
		and not Hauptmenue.EINTRAEGE[1].has("modus"), "die Zechenkolonie steht als Hauptmodus vorne, darunter der Bunker mit Wellen")
	pruefe(await warte_bis(func(): return m.eintraege[0].has_focus(), 1.0), "der Hauptmodus hat den Fokus")
	pruefe(m.eintraege.slice(1).all(func(b: Button): return b.size.y < m.eintraege[0].size.y * 0.6 and b.size.x < m.eintraege[0].size.x), "der Haupteintrag ist der größte")
	await _menue_passt(m, "Deutsch")
	var tonspur := root.get_node_or_null("Tonspur") as Musik
	pruefe(tonspur != null and await warte_bis(func(): return tonspur.stueck == "menue" and tonspur.menue_spieler.playing, 2.0),
		"im Hauptmenü läuft das Thema")
	pruefe(m.figur != null and m.figur.anim != null and m.figur.anim.is_playing(), "Blockmann im Menü bewegt sich")
	pruefe(m.buehne != null and m.buehne.figur == m.figur, "3D-Bühne mit Blockmann hinter dem Menü")
	await warte_bis(func(): return m.buehne.licht.strom and m.buehne.kegel.visible, 5.0)
	pruefe(m.buehne.licht.strom and m.buehne.kegel.visible, "im Menü geht der Strom an, die Lampe über dem Blockmann leuchtet")
	# Skilltree-Seite: drei Spalten mit allen Knoten, Klick lernt die nächste Stufe
	var seite := Skillmenue.new()
	seite.menue = m
	m.add_child(seite)
	await process_frame
	pruefe(seite.knoepfe.size() == Skilltree.KNOTEN.size(), "Skilltree-Seite zeigt alle Knoten")
	Steuerung.skilltree.splitter = 3
	pruefe(seite.lernen("ruhige_hand") and Steuerung.skilltree.stufe("ruhige_hand") == 1, "Klick auf einen Knoten lernt eine Stufe")
	pruefe(not seite.lernen("ruhige_hand") and Steuerung.skilltree.splitter == 0, "ohne Splitter geht nichts mehr")
	pruefe(seite.knoepfe.ruhige_hand.stufe == 1 and seite.gewaehlt == "ruhige_hand", "Knoten zeigt die gelernte Stufe, rechts steht er erklärt")
	pruefe(seite._info_naechste.text.begins_with("Stufe 2") and seite._info_grund.text.contains("fehlen noch 5"), "Erklärung nennt nächste Stufe und was fehlt (%s)" % seite._info_grund.text)
	pruefe(await warte_bis(func(): return seite._stand.text == "0", 2.0), "Splitterzahl zählt herunter")
	pruefe((seite.knoepfe.abpraller as Skillknoten).zustand == Skillknoten.Zustand.GESPERRT, "Kernstück ist anfangs gesperrt")
	seite.queue_free()
	Steuerung.skilltree.zuruecksetzen()
	var vorher := Steuerung.schwierigkeit
	m.stufen[2].pressed.emit()
	pruefe(Steuerung.schwierigkeit == 2, "Schwierigkeit im Menü wählbar")
	Steuerung.setze_schwierigkeit(vorher)
	# Startwaffe: Knöpfe blättern durch alle Waffen; die Wahl gilt in jeder Map
	var waffe_vorher := Steuerung.startwaffe
	Steuerung.startwaffe = Arsenal.START
	m.waffe_waehlen(0)
	pruefe(m.startwahl.text == "Dienstpistole", "Menü zeigt die Startwaffe")
	m.startwahl.pressed.emit()
	pruefe(Steuerung.startwaffe == Arsenal.ALLE[1] and m.startwahl.text == Arsenal.daten(Arsenal.ALLE[1]).name, "Klick nimmt die nächste Waffe")
	m.waffe_waehlen(-2)
	var startwaffen := Arsenal.startwahl(Steuerung.frei)
	pruefe(Steuerung.startwaffe == startwaffen[-1], "vor der ersten kommt die letzte Waffe")
	var gesehen := {}
	for i in startwaffen.size():
		m.waffe_waehlen(1)
		gesehen[Steuerung.startwaffe] = true
	pruefe(gesehen.size() == startwaffen.size(), "alle Waffen des Modus sind als Startwaffe wählbar")
	# Nahkampfwaffe (V): eigene Reihe darunter, blättert genauso und gilt in jeder Map
	var hieb_vorher := Steuerung.nahkampf
	Steuerung.nahkampf = Nahkampf.START
	m.nahkampf_waehlen(0)
	pruefe(m.nahkampfwahl.text == "Grubenmesser", "Menü zeigt die Nahkampfwaffe")
	m.nahkampfwahl.pressed.emit()
	pruefe(Steuerung.nahkampf == Nahkampf.ALLE[1] and m.nahkampfwahl.text == "Machete", "Klick nimmt die nächste Nahkampfwaffe")
	while Steuerung.nahkampf != "feueraxt":
		m.nahkampf_waehlen(1)
	await teste_waffeneditor(m)
	while Steuerung.startwaffe != "pumpgun":
		m.waffe_waehlen(1)
	Steuerung.modus = Steuerung.RUN
	m.eintraege[4].pressed.emit()
	pruefe(Steuerung.modus == Steuerung.WELLEN, "Maps außer dem Run setzen den Modus zurück")
	pruefe(m.startet and current_scene == m, "Map-Wahl blendet erst ab, dann wechselt die Map")
	await warte_bis(func(): return current_scene is Grube and current_scene.is_node_ready(), 20.0)
	var g := current_scene as Grube
	pruefe(g != null, "Knopf startet die Zombie-Grube")
	if g:
		pruefe(not Steuerung.im_menue(), "in der Grube gilt wieder die Spielsteuerung")
		pruefe(g.spieler.waffe.daten.name == "Pumpgun", "Startwaffe aus dem Menü (%s)" % g.spieler.waffe.daten.name)
		pruefe(g.spieler.nahkampf.kennung == "feueraxt", "Nahkampfwaffe aus dem Menü (%s)" % g.spieler.nahkampf.kennung)
		pruefe(g.nahkampfwand.size() == Nahkampf.ALLE.size() and g.nahkampfwand.all(func(n): return absf(n.global_position.z - Grube.HINTEN) < 0.2),
			"alle Nahkampfwaffen hängen an der Rückwand der Grube")
		var w := g.spieler.waffe
		pruefe(w.hat_aufsatz("laser") and w.hat_aufsatz("kurzlauf") and w.resonanz == "seelenfaden" and w.resonanz_stufe == 2,
			"freier Modus: Pumpgun spawnt mit Ausrüstung aus dem Editor (%s, %s %d)" % [w.aufsaetze, w.resonanz, w.resonanz_stufe])
		pruefe(w.magazin.inhalt == w.magazin.groesse and w.werte.schaden > w.daten.schaden, "freier Modus: voll geladen und verstärkt")
		pruefe(g.hud._waffen_name.text.contains("Seelenfaden"), "HUD zeigt die Resonanz der Startwaffe")
		await teste_grube(g)
	Steuerung.setze_startwaffe(waffe_vorher)
	Steuerung.nahkampf = hieb_vorher


## Die linke Spalte ist in jeder Fenstergröße ganz zu sehen, und die Zeile des Hauptmodus läuft nicht unter die Tür.
func _menue_passt(m: Hauptmenue, sprache: String) -> void:
	var vorher := root.size
	for groesse: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(2560, 1440)]:
		root.size = groesse
		await process_frame
		await process_frame
		var draussen := []
		for n: Control in m._rand.get_child(0).find_children("*", "Control", true, false):
			var r := n.get_global_rect()
			if n.is_visible_in_tree() and (n is Button or n is Label) and (r.position.y < 0.0 or r.end.y > groesse.y + 0.5 or r.end.x > groesse.x + 0.5):
				draussen.append(n.get("text"))
		pruefe(m.size.is_equal_approx(Vector2(groesse)) and draussen.is_empty(), "Menü passt in %s, %s (%s, %s)" % [groesse, sprache, m.size, draussen])
	root.size = vorher
	await process_frame
	var tuer := m.eintraege[0].find_children("*", "Menuetuer", true, false)
	var zeilen := m.eintraege[0].find_children("*", "Label", true, false)
	pruefe(tuer.size() == 1 and zeilen.all(func(l: Label): return l.get_theme_font("font").get_string_size(l.atr(l.text), HORIZONTAL_ALIGNMENT_LEFT, -1,
		l.get_theme_font_size("font_size")).x <= l.size.x + 0.5), "Hauptmodus: jede Zeile steht ganz neben der Tür (%s)" % sprache)


## Waffeneditor: Waffe wählen, Plätze und Resonanz durchblättern, Vorschau zeigt alles, Modus-Schalter.
func teste_waffeneditor(m: Hauptmenue) -> void:
	pruefe(m.frei_knopf.button_pressed == Steuerung.frei and m.normal_knopf.button_pressed != Steuerung.frei, "Schalter Frei/Normal zeigt den Modus")
	m.anpassen.pressed.emit()
	await process_frame
	var ed := m.editor
	pruefe(ed != null and ed.is_inside_tree(), "„Anpassen“ öffnet den Waffeneditor")
	if ed == null:
		return
	var altbestand := Steuerung.herausforderungen
	Steuerung.herausforderungen = Herausforderungen.new()
	for id in Arsenal.ALLE+Arsenal.SONDER:
		Steuerung.herausforderungen.abschuesse[id] = 150
	ed._sammlung()
	await process_frame
	pruefe(ed.sammlung.get("eintraege").size()==13,"Archiv mit 13 Modellen")
	ed.sammlung.call("_wechsel",1)
	ed.sammlung.call("_wechsel",1)
	pruefe(ed.sammlung.get("seite")==2,"Archiv blättert bis zum letzten Modell")
	ed.sammlung.call("_wechsel",0)
	await process_frame
	Steuerung.herausforderungen = altbestand
	pruefe(ed._rahmen.visible,"Vorschau nach Archiv wieder sichtbar")
	pruefe(ed.get_index() < m._schalter.get_index(), "Schalter bleibt über dem Editor sichtbar")
	pruefe(ed.vorschau != null and ed.vorschau.daten.name == Steuerung.startwaffe_daten().name, "Editor zeigt die Startwaffe in 3D")
	# alle Waffen aus Arsenal.ALLE (neue kommen von selbst dazu)
	var gesehen := {}
	var startwaffen := Arsenal.startwahl(Steuerung.frei)
	for i in startwaffen.size():
		ed.waffe_waehlen(1)
		gesehen[ed.kennung] = true
		pruefe(Steuerung.startwaffe == ed.kennung and ed.waffen_name.text == ed.vorschau.daten.name, "Editor: Waffe %s wird Startwaffe" % ed.kennung)
	pruefe(gesehen.size() == startwaffen.size(), "Editor blättert durch alle Waffen")
	m.frei_knopf.pressed.emit()
	for i in Arsenal.startwahl(true).size():
		if ed.kennung == "bohrkopf":
			break
		ed.waffe_waehlen(1)
	pruefe(not ed._aufsatzgruppe.visible and ed.vorschau.daten.name == "Bohrkopf", "Sonderwaffe im Freien Modus mit eigener Vorschau")
	m.normal_knopf.pressed.emit()
	pruefe(ed.kennung == Arsenal.START and Steuerung.startwaffe == Arsenal.START, "Normal-Modus ersetzt die ausgewählte Sonderwaffe")
	m.frei_knopf.pressed.emit()
	while ed.kennung != "pumpgun":
		ed.waffe_waehlen(1)
	ed.alles_abnehmen()
	# Tarnung im Editor: im freien Modus alles wählbar, die Vorschau trägt sie sofort; im normalen Modus gesperrt
	var lack_vorher := Steuerung.herausforderungen.lackierung
	pruefe(ed.tarnungen.size() == Herausforderungen.LACKIERUNGEN.size(), "Editor zeigt alle Tarnungen")
	pruefe(ed.tarnung_setzen("glut") and Steuerung.herausforderungen.waffenlack.get(ed.kennung) == "glut" and (ed.tarnungen.glut as Button).button_pressed
		and ed._tarn_text.text == "Herzstillstand · Illustration · gewählt", "Editor: Tarnung gewählt (%s)" % ed._tarn_text.text)
	var lack_stoff := (ed.vorschau.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial
	pruefe(lack_stoff != null and lack_stoff.get_shader_parameter("lack_bild") == Tarnmuster.textur("glut"), "Editor: Vorschau trägt die Tarnung")
	Steuerung.frei = false
	var erledigt_vorher := Steuerung.herausforderungen.erledigt.duplicate()
	Steuerung.herausforderungen.erledigt = []
	pruefe(not ed.tarnung_setzen("schaedel") and Steuerung.herausforderungen.waffenlack.get(ed.kennung) == "glut"
		and ed._tarn_text.text.contains("gesperrt"), "Editor: gesperrte Tarnung bleibt gesperrt (%s)" % ed._tarn_text.text)
	Steuerung.herausforderungen.erledigt = erledigt_vorher
	Steuerung.frei = true
	ed.tarnung_setzen(lack_vorher)
	pruefe(ed.waffen_knoepfe.pumpgun.button_pressed and not ed.waffen_knoepfe.revolver.button_pressed, "Editor: Liste zeigt die gewählte Waffe")
	pruefe(ed._namen.schaft.text == "leer" and not ed.reihen.schaft.disabled, "Editor: leerer Platz heißt „leer“")
	# Kompatibilität: an der Pumpgun kein Griff und kein Dämpfer, an der Doppelflinte keine Optik
	ed.reihen.unterlauf.pressed.emit()
	var ids := ed.optionen.map(func(b: Button): return b.get_meta("id"))
	pruefe(ed.aktiver_platz == "unterlauf" and ids == ["", "laser", "zweibein"], "Editor: am Unterlauf der Pumpgun Laser und Zweibein (%s)" % [ids])
	ed.optionen[1].pressed.emit()
	pruefe(ed._namen.unterlauf.text == "Laser" and ed.vorschau.hat_aufsatz("laser") and ed.optionen[1].button_pressed, "Editor: Laser an der Vorschau")
	ed.platz_waehlen("lauf")
	ids = ed.optionen.map(func(b: Button): return b.get_meta("id"))
	pruefe(not ids.has("schalldaempfer") and ids.has("kurzlauf"), "Editor: kein Schalldämpfer an der Pumpgun (%s)" % [ids])
	ed.aufsatz_setzen("lauf", "kurzlauf")
	pruefe(ed.vorschau.hat_aufsatz("kurzlauf") and ed.vorschau._anbau.get_child_count() >= 2, "Editor: Aufsätze sind an der Vorschau zu sehen")
	ed.optionen[0].mouse_entered.emit()
	pruefe(ed._werte_zeilen.schaden[0].text == str(roundi(Arsenal.daten("pumpgun").schaden)), "Editor: Zeigen auf „ohne“ zeigt die Werte vorab")
	ed.optionen[0].mouse_exited.emit()
	pruefe(ed.marke("lauf") != Vector2.INF and ed.marke("schaft") != Vector2.INF, "Editor: Marken an der Waffe")
	ed.waffe_setzen("doppelflinte")
	pruefe(ed.reihen.optik.disabled and ed._namen.optik.text == "passt nicht" and ed.marke("optik") == Vector2.INF, "Editor: keine Optik an der Doppelflinte")
	ed.waffe_setzen("pumpgun")
	pruefe(ed.vorschau.hat_aufsatz("laser") and ed.vorschau.hat_aufsatz("kurzlauf"), "Editor: Pumpgun behält ihre Aufsätze")
	ed.resonanz_waehlen(-1)
	pruefe(ed.eintrag.resonanz == Resonanz.ARTEN.keys()[-1] and ed.eintrag.stufe == 1, "Editor: Resonanz rückwärts, Stufe I")
	while ed.eintrag.resonanz != "seelenfaden":
		ed.resonanz_waehlen(1)
	pruefe(ed.stufen.size() == Waffenleiter.STUFEN, "Editor: Stufen I bis X zur Wahl")
	ed.stufen[6].pressed.emit()
	pruefe(ed.vorschau.resonanz == "seelenfaden" and ed.vorschau.stufe == 7 and ed.vorschau.resonanz_stufe == 2 and ed.stufen[6].button_pressed,
		"Editor: Seelenfaden VII an der Vorschau")
	pruefe(ed._resonanz_info.text.contains(Resonanz.zwei_name("seelenfaden")), "Editor: Stufe VII nennt den zweiten Effekt")
	pruefe(ed.resonanz_knopf.text == "Seelenfaden", "Editor: Name der Resonanz")
	pruefe(ed._werte_zeilen.schaden[1].text.begins_with("+"), "Editor: Werte zeigen den Gewinn an Schaden")
	var e := Steuerung.ausruestung_von("pumpgun")
	pruefe(e.aufsaetze.has("laser") and e.resonanz == "seelenfaden" and e.stufe == 7, "Editor: Ausrüstung ist gespeichert")
	# Modus: Normal blendet einen Hinweis ein, Frei nicht
	m.normal_knopf.pressed.emit()
	pruefe(not Steuerung.frei and ed._modus_hinweis.visible and m.normal_knopf.button_pressed and not m.frei_knopf.button_pressed, "Schalter auf Normal")
	m.frei_knopf.pressed.emit()
	pruefe(Steuerung.frei and not ed._modus_hinweis.visible, "Schalter auf Frei")
	ed.fertig.pressed.emit()
	await process_frame
	pruefe(m.editor == null and m.startwahl.text == "Pumpgun", "Fertig schließt den Editor, Menü zeigt die Waffe")
	pruefe(m._ausruestung_text.text.contains("Laser") and m._ausruestung_text.text.contains("Seelenfaden VII"), "Menü zeigt die Ausrüstung")
	# Normal: nackte Waffe beim Spawn
	Steuerung.frei = false
	var sp := Spieler.new()
	sp.start_waffe = Arsenal.daten("pumpgun")
	root.add_child(sp)
	pruefe(sp.waffe.aufsaetze.is_empty() and sp.waffe.resonanz == "", "Normal: Pumpgun spawnt nackt")
	sp.free()
	Steuerung.frei = true


func teste_grube(g: Grube) -> void:
	pruefe(await warte_bis(g.navigation_bereit, 60.0), "Navigationsnetz der Grube wird gebacken")
	pruefe(g.einstiege.size() == 10, "zehn Einstiege in der Grube (%d)" % g.einstiege.size())
	var sp := g.spieler
	pruefe(sp.global_position.distance_to(Grube.START) < 0.5, "Spieler startet auf der Galerie")
	pruefe(Musik.lage_von(g).get("harmlos", false), "Musik weiß: die Zombies der Grube sind harmlos")
	# Galerie, Steg und Kanzel liegen für die Wegfindung außer Reichweite
	var karte := g.get_world_3d().navigation_map
	await warte_bis(func(): return NavigationServer3D.map_get_iteration_id(karte) > 0 and NavigationServer3D.map_get_closest_point(karte, Grube.START) != Vector3.ZERO, 10.0)
	for ort in [Grube.START, Vector3(0, 0, -10), Vector3(0, 0, -19)]:
		var nah := NavigationServer3D.map_get_closest_point(karte, ort)
		pruefe(nah.y < -Grube.TIEFE + 1.0, "Zombies kommen nicht nach oben (%s → %s)" % [ort, nah])
	# Geländer: hält den Spieler, lässt Schüsse durch
	await physics_frame
	var raum := g.get_world_3d().direct_space_state
	var quer := PhysicsRayQueryParameters3D.create(Vector3(5, 1.2, 2.5), Vector3(5, 1.2, -1.0), Spieler.EBENE_SPERRE)
	pruefe(not raum.intersect_ray(quer).is_empty(), "unsichtbare Sperre am Geländer")
	var schuss := PhysicsRayQueryParameters3D.create(Vector3(5, 1.2, 2.5), Vector3(5, -2.0, -4.0), Waffe.MASKE_SCHUSS)
	schuss.collide_with_areas = true
	pruefe(raum.intersect_ray(schuss).is_empty(), "Schüsse gehen über das Geländer in die Grube")
	pruefe(sp.test_move(Transform3D(Basis.IDENTITY, Vector3(5, 0.05, 2.0)), Vector3(0, 0, -2.0)), "Spieler kann nicht in die Grube fallen")
	pruefe(sp.test_move(Transform3D(Basis.IDENTITY, Vector3(0, 0.05, -10.0)), Vector3(2.0, 0, 0)), "Steg hat Sperren an der Seite")
	pruefe(not sp.test_move(Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 2.0)), Vector3(0, 0, -6.0)), "über den Steg geht es zur Kanzel")
	# Zombies tauchen auf, sind harmlos und bleiben unten
	var b := g.bude
	Engine.time_scale = 4.0
	pruefe(await warte_bis(func(): return b.lebend.size() >= 2, 15.0), "Zombies kommen in die Grube (%d)" % b.lebend.size())
	if b.lebend.is_empty():
		Engine.time_scale = 1.0
		return
	var erster: Zombie = b.lebend[0]
	pruefe(erster.harmlos and erster.schaden == 0.0, "Zombies in der Grube sind harmlos")
	pruefe(await warte_bis(func(): return b.lebend.size() >= Schiessbude.START_ANZAHL, 30.0),
		"%d Zombies gleichzeitig in der Grube (%d)" % [Schiessbude.START_ANZAHL, b.lebend.size()])
	# sie laufen bis ein paar Meter vor den Spieler und bleiben dort stehen
	var nah_genug := Zombie.HALT_HARMLOS.y + 2.0
	var vorne := func() -> Zombie:
		for k in b.lebend:
			var weg := Vector2(k.global_position.x - sp.global_position.x, k.global_position.z - sp.global_position.z)
			if k.zustand == Zombie.Zustand.JAGEN and weg.length() < nah_genug:
				return k
		return null
	pruefe(await warte_bis(func(): return vorne.call() != null and b.lebend.size() >= 3, 45.0), "Zombies kommen vor den Spieler")
	var z: Zombie = vorne.call()
	if z == null:
		Engine.time_scale = 1.0
		return
	pruefe(await warte_bis(func(): return z._steht, 10.0), "vorne bleibt er stehen und greift ins Leere")
	pruefe(b.lebend.all(func(k: Zombie): return k.global_position.y < -Grube.TIEFE + 0.5), "alle Zombies bleiben unten in der Grube")
	# selbst direkt neben dem Spieler schlägt er nicht zu
	var leben := sp.gesundheit.wert
	z.global_position = sp.global_position + Vector3(0, 0, -1.0)
	z.reset_physics_interpolation()
	await warte(3.0)
	pruefe(sp.gesundheit.wert == leben and z.zustand != Zombie.Zustand.ANGRIFF, "kein Körperkontakt: Spieler bleibt unverletzt")
	Engine.time_scale = 1.0
	# Wertung: Treffer, Kopfschuss-Kill, Kopf fliegt
	var w := b.wertung
	pruefe(z.treffer(5.0, &"brust", z.global_position, Vector3.FORWARD) == false, "leichter Treffer")
	pruefe(z.treffer(1000.0, &"kopf", z.global_position, Vector3.FORWARD), "Kopfschuss tötet")
	pruefe(w.kills == 1 and w.kopfschuesse == 1 and w.serie == 1, "Wertung zählt Kill und Kopfschuss")
	pruefe(w.punkte == 2 * Wertung.TREFFER + Wertung.KOPF_KILL, "Punkte für Treffer und Kopfschuss (%d)" % w.punkte)
	pruefe(g.find_children("Kopf*", "RigidBody3D", false, false).size() == 1, "Kopf fliegt in der Grube")
	pruefe(not b.lebend.has(z), "toter Zombie zählt nicht mehr")
	# ein echter Schuss in die Decke: zählt als Fehlschuss, Munition geht nie aus
	w.schuss()   # die Treffer oben gehörten zu einem Schuss
	pruefe(w.serie == 1, "Schuss mit Treffer hält die Serie")
	sp.waffe.kamera.global_rotation = Vector3(deg_to_rad(80.0), 0, 0)
	var schuesse := w.schuesse
	pruefe(sp.waffe.schiessen(), "Waffe schießt")
	pruefe(w.schuesse == schuesse + 1 and w.serie == 0, "Fehlschuss zählt und beendet die Serie")
	sp.waffe.magazin.reserve = 0
	await warte(0.2)
	pruefe(sp.waffe.munition_voll(), "Munition geht in der Grube nie aus (%d)" % sp.waffe.magazin.reserve)
	# mit der Zeit kommen mehr Zombies auf einmal
	var anfang := b.soll_anzahl()
	b.zeit += Schiessbude.MEHR_ALLE * 3.0
	pruefe(b.soll_anzahl() == anfang + 3, "nach einer Minute drei Zombies mehr")
	b.zeit = 1.0e6
	pruefe(b.soll_anzahl() == Schiessbude.MAX_ANZAHL, "höchstens %d auf einmal" % Schiessbude.MAX_ANZAHL)
	pruefe(g.hud._statistik.visible and g.hud._punkte.visible, "HUD zeigt Punkte und Statistik")
	# Waffenwand hinter dem Start: alles umsonst, Munition geht bei keiner Waffe aus
	pruefe(g.waffenwand.size() == Arsenal.ALLE.size(), "Waffenwand mit allen Waffen (%d)" % g.waffenwand.size())
	var ak: Wandkauf = null
	for t in g.waffenwand:
		pruefe(absf(t.global_position.z - Grube.HINTEN) < 0.2 and absf(t.global_position.x) < Grube.BREITE / 2.0 - 1.0, "%s hängt an der Rückwand" % t.waffe.name)
		if Arsenal.kennung(t.waffe) == "sturmgewehr":
			ak = t
	if ak:
		pruefe(ak.kosten == 0 and ak.benutzen(sp), "Sturmgewehr von der Waffenwand genommen")
		pruefe(sp.arsenal.waffen.size() == 2 and sp.waffe.daten.name == "Sturmgewehr", "Sturmgewehr in der Hand, Pumpgun im zweiten Platz")
		for x in sp.arsenal.waffen:
			x.magazin.reserve = 0
		await warte(0.2)
		pruefe(sp.arsenal.waffen.all(func(x: Waffe): return x.munition_voll()), "Munition geht bei beiden Waffen nie aus")
		var vorher_schuesse := w.schuesse
		await warte_bis(func(): return sp.waffe.ist_bereit(), 2.0)
		pruefe(sp.waffe.schiessen() and w.schuesse == vorher_schuesse + 1, "Schüsse der neuen Waffe zählen in der Wertung")


# --- Pausenmenü und Einstellungen ----------------------------------------------------------------

func teste_pause_und_einstellungen() -> void:
	# nichts davon darf in Jonis Einstellungen bleiben: Stand merken, am Ende zurück
	var stand := Einstellungen.stand()
	var maus := Steuerung.maus_stufe
	var visier := Steuerung.visier_faktor
	var grafik := Steuerung.grafik_stufe
	Steuerung.zum_menue()
	await warte_bis(func(): return current_scene is Hauptmenue and current_scene.is_node_ready(), 10.0)
	var m := current_scene as Hauptmenue
	pruefe(m != null and m.einstellungen != null, "Hauptmenü hat einen Knopf „Einstellungen“")
	if m:
		var seite := m.einstellungen_oeffnen()
		await process_frame
		pruefe(seite != null and seite.is_inside_tree() and m.einstellungen_oeffnen() == seite, "Einstellungen gehen im Hauptmenü auf (nur einmal)")
		for name: String in ["maus", "visier", "sichtfeld", "ton_Master", "ton_Raum", "ton_Musik"]:
			pruefe(seite.regler.has(name), "Regler %s ist da" % name)
		pruefe(seite.stufen.size() == Grafik.NAMEN.size() and seite.stufen[Steuerung.grafik_stufe].button_pressed, "alle Grafikstufen zur Wahl, die aktuelle ist gedrückt")
		(seite.regler.maus as HSlider).value = 2.0
		pruefe(is_equal_approx(Steuerung.maus_stufe, 2.0) and is_equal_approx(Steuerung.empfindlichkeit, Steuerung.GRUND_EMPFINDLICHKEIT * 2.0), "Regler stellt die Mausempfindlichkeit")
		(seite.regler.visier as HSlider).value = 0.5
		pruefe(is_equal_approx(Steuerung.empfindlichkeit_visier, Steuerung.empfindlichkeit * 0.5), "Maus beim Zielen folgt ihrem Regler")
		(seite.regler.ton_Musik as HSlider).value = 40.0
		var musik := AudioServer.get_bus_index(Musik.BUS)
		pruefe(musik >= 0 and absf(AudioServer.get_bus_volume_db(musik) - linear_to_db(0.4)) < 0.01, "Lautstärke „Musik“ wirkt auf den Bus Musik")
		(seite.regler.ton_Master as HSlider).value = 50.0
		pruefe(absf(AudioServer.get_bus_volume_db(0) - linear_to_db(0.5)) < 0.01 and not AudioServer.is_bus_mute(0), "Lautstärke Gesamt wirkt auf den Bus Master")
		(seite.regler.ton_Master as HSlider).value = 0.0
		pruefe(AudioServer.is_bus_mute(0) and (seite.werte.ton_Master as Label).text == "stumm", "Lautstärke 0 schaltet stumm")
		seite.stufen[Grafik.MITTEL].pressed.emit()
		pruefe(Steuerung.grafik_stufe == Grafik.MITTEL, "Knopf wählt die Grafikstufe")
		seite.grenzen[2].pressed.emit()
		pruefe(Engine.max_fps == Einstellungen.GRENZEN[2], "Bildratengrenze wirkt")
		seite.zuruecksetzen()
		pruefe(is_equal_approx(Steuerung.maus_stufe, 1.0) and Engine.max_fps == 0 and not AudioServer.is_bus_mute(0)
			and Steuerung.grafik_stufe == Grafik.HOCH and absf(Einstellungen.sichtfeld_versatz()) < 0.01, "Standardwerte setzen alles zurück")
		pruefe((seite.regler.maus as HSlider).value == 1.0 and (seite.werte.sichtfeld as Label).text == "94°", "Regler zeigen die Standardwerte")
		seite.schliessen()
		await process_frame
		await process_frame
		pruefe(not is_instance_valid(seite), "„Zurück“ schließt die Einstellungen")
	# Pausenmenü im Schießstand
	Steuerung.wechseln(Steuerung.SCHIESSSTAND)
	await warte_bis(func(): return current_scene != null and not (current_scene is Hauptmenue) and current_scene.is_node_ready(), 10.0)
	var huds := current_scene.find_children("*", "Hud", false, false) if current_scene else []
	var spieler := current_scene.find_children("*", "Spieler", false, false) if current_scene else []
	pruefe(huds.size() == 1 and spieler.size() == 1, "Schießstand lädt mit HUD und Spieler")
	if huds.size() == 1 and spieler.size() == 1:
		var hud := huds[0] as Hud
		var sp := spieler[0] as Spieler
		var p := hud.pause
		pruefe(p != null and not p.visible, "Pausenmenü ist da und im Spiel unsichtbar")
		pruefe(absf(sp.fov_zusatz()) < 0.01, "Sichtfeld steht ohne Einstellung wie bisher")
		paused = true
		await process_frame
		await process_frame
		pruefe(p.visible and p._lage.text == "Schießstand", "Pause zeigt das Pausenmenü (%s)" % p._lage.text)
		var musik_bus := AudioServer.get_bus_index(Musik.BUS)
		pruefe(await warte_bis(func(): return AudioServer.is_bus_effect_enabled(musik_bus, 1), 2.0), "in der Pause klingt die Musik gedämpft")
		p.einstellungen_oeffnen()
		await process_frame
		pruefe(p.seite != null and not p._spalte.visible, "Einstellungen gehen aus der Pause auf")
		(p.seite.regler.sichtfeld as HSlider).value = 110.0
		pruefe(sp.fov_zusatz() > 8.0, "Sichtfeld 110° macht das Bild weiter (%.1f)" % sp.fov_zusatz())
		(p.seite.regler.ton_Raum as HSlider).value = 25.0
		var raum := AudioServer.get_bus_index(&"Raum")
		pruefe(raum >= 0 and absf(AudioServer.get_bus_volume_db(raum) - linear_to_db(0.25)) < 0.01, "Lautstärke „Welt und Gegner“ wirkt auf den Bus Raum")
		p.seite.schliessen()
		await process_frame
		await process_frame
		pruefe(p.seite == null and p._spalte.visible and paused, "nach den Einstellungen wieder im Pausenmenü")
		p.hauptmenue.pressed.emit()
		pruefe(current_scene == hud.get_parent() and p.hauptmenue.text.begins_with("Wirklich"), "Hauptmenü fragt erst nach")
		p.weiter.pressed.emit()
		await process_frame
		await process_frame
		pruefe(not paused and not p.visible, "„Weiter“ spielt weiter, das Menü ist weg")
		paused = true
		await process_frame
		await process_frame
		p.hauptmenue.pressed.emit()
		p.hauptmenue.pressed.emit()
		pruefe(await warte_bis(func(): return current_scene is Hauptmenue, 10.0) and not paused, "zweiter Klick führt ins Hauptmenü")
	paused = false
	Einstellungen.zurueck(stand)
	Engine.max_fps = Einstellungen.bildrate
	Steuerung.setze_maus_stufe(maus)
	Steuerung.setze_visier_faktor(visier)
	Steuerung.grafik_stufe = grafik


# --- Tastenbelegung und Gamepad (kern/belegung.gd, ui/tastenmenue.gd) ----------------------------------

func _taste(code: Key) -> void:
	for gedrueckt in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code
		e.keycode = code
		e.pressed = gedrueckt
		Input.parse_input_event(e)
		Input.flush_buffered_events()


func _knopf(nr: JoyButton) -> void:
	for gedrueckt in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = nr
		e.pressed = gedrueckt
		Input.parse_input_event(e)
		Input.flush_buffered_events()


func _achse(achse: JoyAxis, wert: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = achse
	e.axis_value = wert
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func teste_tastenbelegung_und_gamepad() -> void:
	# nichts davon darf in Jonis Einstellungen bleiben
	var belegung := Belegung.stand()
	var stand := Einstellungen.stand()
	var vorher := [Steuerung.pad_stufe, Steuerung.blick_umkehren, Steuerung.zielhilfe]
	Steuerung.zum_menue()
	await warte_bis(func(): return current_scene is Hauptmenue and current_scene.is_node_ready(), 10.0)
	var m := current_scene as Hauptmenue
	if m == null:
		pruefe(false, "Hauptmenü für die Tastenbelegung")
		return
	pruefe(m._hieb_titel.text == "Nahkampf (V)", "Hauptmenü nennt die Taste der Nahkampfwaffe (%s)" % m._hieb_titel.text)
	var seite := m.einstellungen_oeffnen()
	await process_frame
	pruefe(seite.regler.has("pad") and seite.schalter.has("umkehren") and seite.schalter.has("zielhilfe"), "Einstellungen: Gamepad-Blick, Umkehren, Zielhilfe")
	(seite.regler.pad as HSlider).value = 2.0
	(seite.schalter.umkehren as Button).button_pressed = true
	(seite.schalter.zielhilfe as Button).button_pressed = false
	pruefe(is_equal_approx(Steuerung.pad_stufe, 2.0) and Steuerung.blick_umkehren and not Steuerung.zielhilfe, "Regler und Schalter stellen das Gamepad ein")
	var cfg := ConfigFile.new()
	Steuerung._eintragen(cfg)
	pruefe(is_equal_approx(float(cfg.get_value("pad", "stufe", 0.0)), 2.0) and cfg.get_value("maus", "umkehren", false) == true
		and cfg.get_value("pad", "zielhilfe", true) == false, "Gamepad-Werte werden gespeichert")
	seite.zuruecksetzen()
	pruefe(is_equal_approx(Steuerung.pad_stufe, 1.0) and not Steuerung.blick_umkehren and Steuerung.zielhilfe, "Standardwerte gelten auch fürs Gamepad")
	var t := seite.tasten_oeffnen()
	await process_frame
	pruefe(t != null and seite.tasten_oeffnen() == t and not seite._fenster.visible, "Tastenbelegung geht über den Einstellungen auf (nur einmal)")
	pruefe(t.knoepfe.size() == Belegung.aktionen().size() and (t.knoepfe.granate as Array).size() == Belegung.PLAETZE, "jede Aktion hat eine Zeile mit drei Plätzen")
	pruefe((t.knoepfe.granate[0] as Button).text == "G" and (t.knoepfe.granate[2] as Button).text == "LB"
		and (t.knoepfe.blick_links[0] as Button).text == "–", "Plätze zeigen G, LB und leer")
	pruefe(t.meldung.text == "", "ab Werk keine doppelte Belegung")
	# neu belegen mit der Tastatur
	(t.knoepfe.granate[0] as Button).pressed.emit()
	pruefe(t.wartet == "granate" and (t.knoepfe.granate[0] as Button).text == "…", "Klick auf einen Platz wartet auf die Taste")
	_knopf(JOY_BUTTON_A)
	pruefe(t.wartet == "granate", "ein Gamepad-Knopf belegt keinen Tastenplatz")
	_taste(KEY_R)
	await process_frame
	pruefe(t.wartet == "" and Belegung.code_bei("granate", 0) == "k%d" % KEY_R and (t.knoepfe.granate[0] as Button).text == "R", "R belegt die Handgranate")
	pruefe(Input.is_action_pressed("granate") == false and InputMap.action_get_events("granate").any(func(e: InputEvent): return e is InputEventKey and e.physical_keycode == KEY_R),
		"die neue Taste wirkt sofort")
	pruefe(t.meldung.text.contains("R (") and t.meldung.text.contains("Nachladen") and t.meldung.text.contains("Handgranate"),
		"doppelte Belegung wird genannt (%s)" % t.meldung.text)
	pruefe((t.knoepfe.nachladen[0] as Button).get_theme_color("font_color") == Tastenmenue.ROT, "doppelter Platz leuchtet rot")
	(t.knoepfe.granate[0] as Button).pressed.emit()
	_taste(KEY_F3)
	pruefe(t.wartet == "granate" and t.meldung.text.contains("fest"), "F3 ist fest belegt (%s)" % t.meldung.text)
	_taste(KEY_ESCAPE)
	pruefe(t.wartet == "" and Belegung.code_bei("granate", 0) == "k%d" % KEY_R and seite.tasten == t, "Esc bricht nur das Warten ab")
	# Gamepad-Platz: Knopf und Stick
	(t.knoepfe.nahkampf[2] as Button).pressed.emit()
	_taste(KEY_N)
	pruefe(t.wartet == "nahkampf", "eine Taste belegt keinen Gamepad-Platz")
	_knopf(JOY_BUTTON_DPAD_UP)
	pruefe(Belegung.code_bei("nahkampf", Belegung.PAD) == "j%d" % JOY_BUTTON_DPAD_UP and (t.knoepfe.nahkampf[2] as Button).text == "Steuerkreuz ↑",
		"Steuerkreuz ↑ belegt den Nahkampf")
	(t.knoepfe.blick_links[2] as Button).pressed.emit()
	_achse(JOY_AXIS_LEFT_X, 0.3)
	pruefe(t.wartet == "blick_links", "kleine Stickbewegung belegt nichts")
	_achse(JOY_AXIS_LEFT_X, -0.9)
	_achse(JOY_AXIS_LEFT_X, 0.0)
	pruefe(Belegung.code_bei("blick_links", Belegung.PAD) == "a%d-" % JOY_AXIS_LEFT_X, "Stick nach links belegt den Platz")
	# leeren mit Entf, dann alles zurück
	(t.knoepfe.waffe_1[0] as Button).grab_focus()
	await process_frame
	_taste(KEY_DELETE)
	pruefe(Belegung.code_bei("waffe_1", 0) == "", "Entf leert den Platz mit Fokus")
	t.zuruecksetzen()
	pruefe(Belegung.konflikte().is_empty() and Belegung.code_bei("granate", 0) == "k%d" % KEY_G and t.meldung.text == ""
		and Belegung.code_bei("waffe_1", 0) == "k%d" % KEY_1, "Standardbelegung stellt alles zurück")
	_taste(KEY_ESCAPE)
	await process_frame
	await process_frame
	pruefe(seite.tasten == null and seite._fenster.visible and is_instance_valid(seite), "Esc schließt die Tastenbelegung, die Einstellungen bleiben")
	seite.schliessen()
	await process_frame
	# Gamepad im Spiel: Gerät erkennen, Namen im HUD, Stick und Abzug, Pause mit Start
	Steuerung.wechseln(Steuerung.SCHIESSSTAND)
	await warte_bis(func(): return current_scene != null and not (current_scene is Hauptmenue) and current_scene.is_node_ready(), 10.0)
	var huds := current_scene.find_children("*", "Hud", false, false) if current_scene else []
	if huds.size() != 1:
		pruefe(false, "Schießstand mit HUD für den Gamepad-Test")
	else:
		var hud := huds[0] as Hud
		_taste(KEY_W)
		await process_frame
		await warte(0.15)
		pruefe(not Steuerung.pad_aktiv and hud._hilfe.text.begins_with("WASD laufen") and hud._granate.text.begins_with("G "),
			"Tastatur: Hilfe und Gürtel mit Tasten (%s)" % hud._hilfe.text.get_slice("\n", 0))
		_knopf(JOY_BUTTON_LEFT_SHOULDER)
		await process_frame
		await warte(0.15)
		pruefe(Steuerung.pad_aktiv and hud._hilfe.text.begins_with("LS laufen · RS umsehen") and hud._granate.text.begins_with("LB ")
			and hud._hieb.text.begins_with("R3 ·"), "Gamepad: Hilfe und Gürtel mit Knöpfen (%s)" % hud._hilfe.text.get_slice("\n", 0))
		_achse(JOY_AXIS_TRIGGER_RIGHT, 1.0)
		pruefe(Input.is_action_pressed("schiessen"), "RT schießt")
		_achse(JOY_AXIS_TRIGGER_RIGHT, 0.0)
		pruefe(not Input.is_action_pressed("schiessen"), "RT losgelassen")
		_achse(JOY_AXIS_RIGHT_X, 1.0)
		pruefe(Input.get_vector("blick_links", "blick_rechts", "blick_hoch", "blick_runter").x > 0.9, "rechter Stick sieht sich um")
		_achse(JOY_AXIS_RIGHT_X, 0.0)
		_knopf(JOY_BUTTON_START)
		await process_frame
		await process_frame
		pruefe(paused and hud.pause.visible and hud.pause._fuss.text.begins_with("Start oder B weiter"), "Start hält an, das Pausenmenü nennt die Knöpfe (%s)" % hud.pause._fuss.text)
		_knopf(JOY_BUTTON_B)
		await process_frame
		await process_frame
		pruefe(not paused and not hud.pause.visible, "B spielt weiter")
		_taste(KEY_W)
		await process_frame
		pruefe(not Steuerung.pad_aktiv and hud._hilfe.text.begins_with("WASD"), "zurück zur Tastatur")
	paused = false
	Belegung.zurueck(belegung)
	Einstellungen.zurueck(stand)
	Steuerung.setze_pad_stufe(vorher[0])
	Steuerung.blick_umkehren = vorher[1]
	Steuerung.zielhilfe = vorher[2]


# --- Bestwerte und Herausforderungen ---------------------------------------------------------------

func teste_herausforderungen() -> void:
	# eigener Stand nur für diesen Test (der Aufrufer stellt Jonis Stand am Ende wieder her)
	Steuerung.herausforderungen = Herausforderungen.new()
	var splitter := Steuerung.skilltree.splitter
	var zeilen := Steuerung.partie_melden({"welle": 5, "kills": 20, "kopfschuesse": 4, "punkte": 2000, "zeit": 200.0})
	pruefe("Neuer Bestwert: Welle 5" in zeilen and "Herausforderung geschafft: Erste Schicht (+3 Kernsplitter, Lackierung Gefahrgut)" in zeilen,
		"Ende der Partie meldet Bestwert und Herausforderung (%s)" % [zeilen])
	pruefe(Steuerung.skilltree.splitter == splitter + 3, "Herausforderung zahlt Kernsplitter aus")
	# Endbild im Bunker zeigt die Zeilen
	Steuerung.modus = Steuerung.WELLEN
	Steuerung.wechseln(Steuerung.BUNKER)
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	var b := current_scene as Bunker
	pruefe(b != null, "Bunker lädt für das Endbild")
	if b:
		b.regie.set_physics_process(false)
		b.regie.statistik.merge({"welle": 10, "kills": 60, "kopfschuesse": 10}, true)
		b.regie.partie_vorbei.emit(b.regie.statistik)
		pruefe(b.hud._ende_erfolge.visible and b.hud._ende_erfolge.text.contains("Neuer Bestwert: Welle 10")
			and b.hud._ende_erfolge.text.contains("Nachtschicht"), "Endbild zeigt Bestwert und Herausforderung (%s)" % b.hud._ende_erfolge.text)
		pruefe(Steuerung.herausforderungen.lackierung_frei("rost"), "Welle 10 schaltet die Lackierung Feldgrau frei")
	# Zombie-Grube meldet laufend
	zeilen = Steuerung.grube_melden(2500, 3)
	pruefe(zeilen.size() == 1 and zeilen[0].contains("Grubenkönig") and Steuerung.herausforderungen.wert("grube_punkte") == 2500.0, "Grube meldet Punkte und Herausforderung")
	# Seite im Hauptmenü
	Steuerung.zum_menue()
	await warte_bis(func(): return current_scene is Hauptmenue and current_scene.is_node_ready(), 10.0)
	var m := current_scene as Hauptmenue
	pruefe(m != null and m.bestwerte != null, "Hauptmenü hat einen Knopf „Herausforderungen“")
	if m:
		var seite := m.bestwerte_oeffnen()
		await process_frame
		pruefe(seite.zeilen.size() == Herausforderungen.LISTE.size() and seite.bestwerte.size() == Herausforderungen.WERTE.size()
			and seite.lacke.size() == Herausforderungen.LACKIERUNGEN.size(), "Seite zeigt alle Herausforderungen, Bestwerte und Lackierungen")
		pruefe((seite.bestwerte.wellen_welle as Label).text == "10" and (seite.zeilen.nachtschicht.stand as Label).text == "geschafft"
			and (seite.zeilen.doppelschicht.stand as Label).text == "10 / 15", "Seite zeigt den Stand")
		var frei_alt := Steuerung.frei
		Steuerung.frei = false
		pruefe(not seite.lack_waehlen("altgold") and Steuerung.herausforderungen.lackierung == Herausforderungen.WERK, "gesperrte Lackierung lässt sich nicht wählen")
		pruefe(seite.lack_waehlen("rost") and Steuerung.herausforderungen.lackierung == "rost" and (seite.lacke.rost as Button).button_pressed
			and seite._lack_text.text == "Feldgrau · gewählt", "freie Lackierung wird gewählt")
		Steuerung.frei = true
		pruefe(seite.lack_waehlen("asche") and Steuerung.herausforderungen.lackierung == "asche", "im freien Modus ist jedes Tarnmuster wählbar")
		Steuerung.frei = frei_alt
		seite.schliessen()
		await process_frame
		await process_frame
		pruefe(not is_instance_valid(seite), "„Zurück“ schließt die Seite")
		# Raumbuch der Kolonie: frei, gesperrt mit Ziel, falsche Räume erst nach dem ersten Besuch
		var h := Steuerung.herausforderungen
		h.gesehen = ["herzkammer"]
		h.eintragen("kolonie_welle", 7)
		h.abholen(null)
		var buch := m.raumbuch_oeffnen()
		await process_frame
		pruefe(buch.kacheln.size() == Raumvorrat.RAEUME.size() and buch.zeilen.size() == Akte.KARTEN.size() + Akte.BEFEHLE.size(), "Raumbuch zeigt alle Räume, Karten und Befehle")
		pruefe(buch.kacheln.values().all(func(k: Dictionary) -> bool: return (k.bild as TextureRect).texture != null), "jeder Raum hat sein Foto")
		pruefe((buch.kacheln.kristallgarten.text as Label).text == "erspielt" and (buch.kacheln.herzkammer.name as Label).text == "Herzkammer"
			and (buch.kacheln.kopfstand.name as Label).text == "???", "Welle 7: Kristallgarten frei, nur der besuchte falsche Raum hat einen Namen")
		pruefe((buch.zeilen["karte:doppelschicht"].text as Label).text.contains("7 / 10"), "Gesperrtes nennt sein Ziel (%s)" % (buch.zeilen["karte:doppelschicht"].text as Label).text)
		buch.schliessen()
		await process_frame
		await process_frame
		pruefe(not is_instance_valid(buch), "„Zurück“ schließt das Raumbuch")


# --- Run-Modus -------------------------------------------------------------------------------------

## Ein Run im Zeitraffer: gesperrte Schotte, Lager halten, Kartenwahl, Proben im Labor, Kräfte der Karten, Munitionskiste,
## das Reaktorwesen (Stampfer, Ansturm, Helfer) und der Sieg mit Kernsplittern.
func teste_run() -> void:
	Steuerung.modus = Steuerung.RUN
	change_scene_to_file("res://maps/bunker/bunker.tscn")
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	Steuerung.modus = Steuerung.WELLEN
	var b := current_scene as Bunker
	pruefe(b != null and b.regie is RunRegie, "Run startet den Bunker mit der Run-Regie")
	if b == null or not b.regie is RunRegie:
		return
	var r := b.regie as RunRegie
	var sp := b.spieler
	sp.gesundheit.maximum = 1.0e9   # unverwundbar: im Zeitraffer laufen Zombies schneller heran
	sp.gesundheit.wert = 1.0e9
	pruefe(await warte_bis(b.navigation_bereit, 60.0), "Navigationsnetz im Run")
	pruefe(not b.hud._welle.visible and b.hud.find_children("*", "RunAnzeige", true, false).size() == 1, "HUD zeigt Abschnitte statt Welle")
	pruefe(b.quest != null and not b.quest.aktiv and not b.quest.baender[0].punkt.aktiv and not b.quest.haspel.punkt.aktiv and b.quest.haspel_hindernis() == "-",
		"im Run bleibt die Geheimquest stumm (der Run hat sein eigenes Ziel)")
	# Schotte: der Weg öffnet sich nur durch den Run, Nebenräume kann man kaufen
	b.konto.gutschrift(5000)
	var labor := r._schott(BunkerPlan.BRECHER, BunkerPlan.STIMMLABOR)
	pruefe(labor != null and not labor.kaufpunkt.benutzen(sp), "Schott ins Stimmlabor lässt sich nicht kaufen")
	pruefe(labor.kaufpunkt.hindernis(sp).contains("Run"), "Kaufhinweis sagt, wer es öffnet (%s)" % labor.kaufpunkt.hindernis(sp))
	pruefe(not r._schott(BunkerPlan.TURBINE, BunkerPlan.REAKTOR).kaufpunkt.benutzen(sp), "Schott von der Turbinenhalle zum Reaktor bleibt zu")
	pruefe(not r._schott(BunkerPlan.STIMMLABOR, BunkerPlan.LAZARETT).kaufpunkt.benutzen(sp), "auch das Schott ins Lazarett gehört zum Weg des Runs")
	pruefe(r._schott(BunkerPlan.EINGANG, BunkerPlan.WERKSTATT).kaufpunkt.hindernis(sp) == "", "Nebenräume kann man weiter kaufen")
	var kaue := r._schott(BunkerPlan.EINGANG, BunkerPlan.KAUE)
	var brecher := r._schott(BunkerPlan.EINGANG, BunkerPlan.BRECHER)
	pruefe(not kaue.kaufpunkt.benutzen(sp) and not brecher.kaufpunkt.benutzen(sp), "vor der Freigabe sind beide Schotte der Gabelung zu")
	# Kühlschränke im Labor
	var volle := r.schraenke.filter(func(s: Probenschrank) -> bool: return s.voll)
	pruefe(r.schraenke.size() == RunRegie.SCHRAENKE_ROH.size() and volle.size() == int(Run.abschnitt(1).menge), "%d Kühlschränke, %d mit Probe" % [r.schraenke.size(), volle.size()])
	for s in r.schraenke:
		pruefe(BunkerPlan.bereich_von(s.global_position) == BunkerPlan.STIMMLABOR, "Kühlschrank steht im Stimmlabor (%s)" % [s.global_position])
	# Start: Weggabelung. Beide Schotte stehen zur Wahl, das gewählte fährt hoch, das andere bleibt zu.
	Engine.time_scale = 4.0
	var anzeige: RunAnzeige = b.hud.find_children("*", "RunAnzeige", true, false)[0]
	pruefe(r.name_von(0) == "Gabelung" and r.name_von(2) == "Kristallreaktor", "vor der Wahl steht „Gabelung“ in der Anzeige")
	pruefe(await warte_bis(func(): return r.phase == RunRegie.Phase.WAHL, Run.START_PAUSE + 3.0), "nach dem Start steht die Weggabelung an")
	pruefe(r.ziel_text().contains("Brecherhalle") and r.ziel_text().contains("Kaue"), "Ziel nennt beide Wege (%s)" % r.ziel_text())
	pruefe(brecher.kaufpunkt.hindernis(sp) == "" and brecher.kaufpunkt.text.contains("Brecherhalle") and brecher.kaufpunkt.text.contains("Fallhammer"),
		"Schott zur Brecherhalle steht zur Wahl und nennt die Maschine (%s)" % brecher.kaufpunkt.text)
	pruefe(kaue.kaufpunkt.hindernis(sp) == "" and kaue.kaufpunkt.text.contains("Kaue") and kaue.kaufpunkt.text.contains("Lampenstube"),
		"Schott zur Kaue steht zur Wahl (%s)" % kaue.kaufpunkt.text)
	pruefe(r.lebend.is_empty() and not r.laeuft, "an der Gabelung kommt kein Zombie")
	pruefe(brecher.kaufpunkt.benutzen(sp), "Schott zur Brecherhalle lässt sich wählen")
	pruefe(await warte_bis(func(): return b.offen.get(BunkerPlan.BRECHER, false), Schott.DAUER + 3.0), "das gewählte Schott fährt hoch")
	pruefe(r.phase == RunRegie.Phase.LAGER and r.abschnitt == 0, "Abschnitt 1: Brecherhalle")
	pruefe(not kaue.offen and not kaue.kaufpunkt.benutzen(sp) and kaue.kaufpunkt.hindernis(sp).contains("bleibt"), "der andere Weg bleibt zu (%s)" % kaue.kaufpunkt.hindernis(sp))
	pruefe(r.name_von(0) == "Brecherhalle" and anzeige.schritte[0].text == "1 Brecherhalle" and anzeige.schritte[1].text == "2 Gabelung",
		"Anzeige nennt den gewählten Weg (%s, %s)" % [anzeige.schritte[0].text, anzeige.schritte[1].text])
	r._pause = 0.0
	r.welle = int(Run.abschnitt(0).menge) - 1   # gleich zur letzten Welle
	pruefe(await warte_bis(func(): return r.welle == int(Run.abschnitt(0).menge) and r.laeuft, 3.0), "letzte Welle in der Brecherhalle beginnt")
	pruefe(r.ziel_text().contains("Welle 4 von 4"), "Ziel zeigt die Welle (%s)" % r.ziel_text())
	pruefe(await warte_bis(func(): return not r.lebend.is_empty(), 10.0), "Zombies kommen in der Brecherhalle")
	await _alle_erledigen(r)
	pruefe(await warte_bis(func(): return r.phase == RunRegie.Phase.KARTEN, 5.0), "Brecherhalle gehalten: Kartenwahl")
	pruefe(r.abschnitte_geschafft == 1 and r.kartenwahl != null and r.kartenwahl.knoepfe.size() == Run.KARTEN, "drei Karten zur Wahl")
	pruefe(not r.laeuft and r.lebend.is_empty(), "während der Wahl kommt kein Zombie")
	sp.waffe.magazin.reserve = 0
	await _karte_nehmen(b, r, 0)
	pruefe(sp.waffe.magazin.reserve > 0, "nach der Karte sind alle Waffen voll")
	# zweite Gabelung: geradeaus ins Stimmlabor oder zurück durch die Kaue in die Turbinenhalle
	pruefe(r.phase == RunRegie.Phase.WAHL and r.abschnitt == 1, "nach der Karte: zweite Weggabelung")
	pruefe(labor.kaufpunkt.hindernis(sp) == "" and labor.kaufpunkt.text.contains("Stimmlabor"), "Schott ins Stimmlabor steht zur Wahl")
	pruefe(kaue.kaufpunkt.hindernis(sp) == "" and kaue.kaufpunkt.text.contains("Turbinenhalle"), "das Schott zur Kaue führt jetzt zur Turbinenhalle (%s)" % kaue.kaufpunkt.text)
	r.weg_waehlen(0)
	pruefe(r.phase == RunRegie.Phase.LABOR and r.abschnitt == 1, "Abschnitt 2: Stimmlabor")
	pruefe(not kaue.offen and not kaue.kaufpunkt.benutzen(sp), "der Ostweg bleibt zu")
	pruefe(await warte_bis(func(): return b.offen.get(BunkerPlan.STIMMLABOR, false), Schott.DAUER + 2.0), "Schott ins Stimmlabor öffnet sich")
	# Labor: im Labor rücken Zombies ohne Pause nach
	sp.global_position = BunkerPlan.strecken(Vector3(-33, 0.05, 24))
	sp.reset_physics_interpolation()
	pruefe(await warte_bis(func(): return not r.lebend.is_empty(), 6.0), "im Labor rücken Zombies nach")
	# Kräfte der Karten wirken bei Treffern und Kills
	await teste_run_kraefte(b, r)
	# Proben bergen
	volle = r.schraenke.filter(func(s: Probenschrank) -> bool: return s.voll)
	var erster: Probenschrank = volle[0]
	var extra := r._extra
	pruefe(erster.benutzen(sp), "Probe lässt sich bergen")
	pruefe(r.proben == 1 and r.welle == Run.labor_welle(1) and r._extra == extra + Run.PROBE_ALARM, "Probe zählt, Labor wird härter, Alarm lockt mehr an")
	pruefe(not erster.benutzen(sp) and not erster.voll, "leerer Kühlschrank gibt nichts mehr")
	for s: Probenschrank in volle.slice(1):
		s.benutzen(sp)
	pruefe(r.proben == int(Run.abschnitt(1).menge) and r.phase == RunRegie.Phase.AUFRAEUMEN, "alle Proben geborgen: aufräumen")
	pruefe(r._extra == 0, "danach kommt kein Nachschub mehr")
	await _alle_erledigen(r)
	pruefe(await warte_bis(func(): return r.phase == RunRegie.Phase.KARTEN, 5.0), "Labor geschafft: Kartenwahl")
	await _karte_nehmen(b, r, 1)
	pruefe(r.phase == RunRegie.Phase.REAKTOR and r.abschnitt == 2 and r.munitionskiste.aktiv, "Abschnitt 3: Kristallreaktor")
	pruefe(await warte_bis(func(): return b.offen.get(BunkerPlan.REAKTOR, false) and b.offen.get(BunkerPlan.LAZARETT, false), Schott.DAUER + 2.0),
		"die Schotte durchs Lazarett zum Reaktor öffnen sich")
	await warte(1.0)
	pruefe(r.boss == null and r.lebend.is_empty(), "vor der Halle ist es ruhig")
	# im Stollen vor der Halle (gehört schon zum Bereich) bleibt es noch still
	var vor_halle: Rect2 = BunkerPlan.raum("stollen_sw").rechteck
	sp.global_position = Vector3(vor_halle.get_center().x, 0.05, vor_halle.get_center().y)
	sp.reset_physics_interpolation()
	await warte(0.6)
	pruefe(r.boss == null and r.phase == RunRegie.Phase.REAKTOR, "im Stollen vor der Halle schläft das Reaktorwesen noch")
	# Munitionskiste in der Halle
	sp.waffe.magazin.reserve = 0
	pruefe(r.munitionskiste.benutzen(sp) and sp.waffe.magazin.reserve > 0, "Munitionskiste füllt auf")
	sp.waffe.magazin.reserve = 0
	pruefe(not r.munitionskiste.benutzen(sp) and r.munitionskiste.hindernis(sp).contains("bereit"), "Munitionskiste braucht eine Pause")
	await teste_reaktorwesen(b, r)
	Engine.time_scale = 1.0


## Netzlampen, die gerade leuchten (nah: nur im Umkreis um den Spieler).
func _netz_an(b: Bunker, nah := INF) -> int:
	var n := 0
	for e: Dictionary in b.licht._netz:
		var l: Light3D = e.licht
		if is_instance_valid(l) and l.visible and l.light_energy > 0.05 and b.spieler.global_position.distance_to(e.ort) < nah:
			n += 1
	return n


## Geisterschicht (Gruselmodus): dunkler Bunker, Kopflampe mit Akku und Kurbel, Ersatzakkus, Stromausfälle mit
## Kaskade, Spuk, der Schemen, leisere und härtere Zombies, Musik bleibt unheimlich.
func teste_geisterschicht() -> void:
	Steuerung.modus = Steuerung.GEISTER
	change_scene_to_file("res://maps/bunker/bunker.tscn")
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	Steuerung.modus = Steuerung.WELLEN
	var b := current_scene as Bunker
	pruefe(b != null and b.regie is Geisterregie, "Geisterschicht startet den Bunker mit der Geisterregie")
	if b == null or not b.regie is Geisterregie:
		return
	var g := b.regie as Geisterregie
	var sp := b.spieler
	sp.gesundheit.maximum = 1.0e9
	sp.gesundheit.wert = 1.0e9
	pruefe(g.statistik.get("geister", false), "Partie zählt als Geisterschicht (Zuschlag an Kernsplittern)")
	pruefe(await warte_bis(func(): return g.anzeige != null and g.anzeige.is_inside_tree(), 3.0), "Akkuanzeige im HUD")
	# Dunkel: wenig Grundlicht, Scheinwerfer leer, Notlicht gedämpft
	pruefe(b.umgebung.ambient_light_energy < 0.1 and b.umgebung.get_meta("grundlicht", 1.0) == Geisterschicht.GRUNDLICHT,
		"kaum Grundlicht (%.3f)" % b.umgebung.ambient_light_energy)
	var scheinwerfer := b.licht._akku.filter(func(a: Dictionary) -> bool: return a.art == "scheinwerfer")
	pruefe(not scheinwerfer.is_empty() and scheinwerfer.all(func(a: Dictionary) -> bool: return not (a.licht as Light3D).visible),
		"Scheinwerfer auf Stativ sind leer (%d)" % scheinwerfer.size())
	pruefe(b.licht._akku.any(func(a: Dictionary) -> bool: return a.art == "schacht"), "im Schacht glimmt ein Arbeitslicht")
	pruefe(get_nodes_in_group(Spuk.GRUPPE).all(func(s: Spuk) -> bool: return s.pausen == Geisterschicht.SPUK_PAUSEN),
		"Schreckmomente der Map kommen öfter")
	# Kopflampe: brennt, verrät einen, folgt dem Bereich
	var l := g.lampe
	pruefe(l != null and l.get_parent() == sp and l.an, "Kopflampe brennt am Spieler")
	if l == null:
		return
	await warte(0.4)
	pruefe(l.licht.visible and l.licht.light_energy > 1.0, "Lampe leuchtet (%.1f)" % l.licht.light_energy)
	pruefe(sp.eigenlicht > 0.5, "Zombies sehen das Licht der Lampe")
	var bereich := BunkerPlan.bereich_von(sp.global_position)
	pruefe(l.bereich == bereich and l.licht.light_cull_mask & Bunker.ebene_von(bereich) != 0, "Lampe leuchtet den Bereich des Spielers aus")
	pruefe(l.licht.global_position.distance_to(sp.kamera.global_position) < 0.4, "Lampe sitzt am Kopf")
	var sicht_an := sp.tarnung.sichtbarkeit
	l.tick(0.05, true)
	l.tick(0.05, false)
	pruefe(not l.an and l.helligkeit() == 0.0 and sp.eigenlicht == 0.0, "kurz T: Lampe aus, sie verrät einen nicht mehr")
	pruefe(await warte_bis(func(): return sp.tarnung.sichtbarkeit < sicht_an - 0.1, 2.0),
		"im Dunkeln ohne Lampe schlechter zu sehen (%.2f → %.2f)" % [sicht_an, sp.tarnung.sichtbarkeit])
	l.tick(0.05, true)
	l.tick(0.05, false)
	pruefe(l.an, "noch einmal T: Lampe an")
	# Akku: leer geht sie aus, Kurbeln lädt (laut), Ersatzakku lädt
	l.akku = 0.2
	l.tick(1.0, false)
	pruefe(not l.an and l.akku == 0.0 and l.helligkeit() == 0.0, "leerer Akku: Lampe geht aus")
	l.schalten()
	pruefe(not l.an, "ohne Akku lässt sie sich nicht einschalten")
	l.tick(Kopflampe.HALTEN + 0.05, true)
	pruefe(l.kurbelt, "T halten: kurbeln")
	l.tick(2.0, true)
	l.tick(0.01, false)
	pruefe(not l.kurbelt and not l.an and l.akku > 15.0, "Kurbel lädt, Loslassen schaltet nicht (%.0f %%)" % l.akku)
	var akku_vorher := l.akku
	var ersatz: WeakRef = weakref(Ersatzakku.fallen_lassen(b, sp.global_position + Vector3(0.6, 0, 0), l))
	pruefe(await warte_bis(func(): return ersatz.get_ref() == null, 2.0), "Ersatzakku wird aufgesammelt")
	pruefe(absf(l.akku - minf(akku_vorher + Geisterschicht.AKKU_FUND, Geisterschicht.AKKU_VOLL)) < 1.0, "Ersatzakku lädt die Lampe (%.0f %%)" % l.akku)
	l.akku = Geisterschicht.AKKU_VOLL
	l.schalten()
	pruefe(l.an, "geladen geht sie wieder an")
	# Strom: schwaches Netz, dann Ausfall von außen nach innen und Rückkehr
	g.set_physics_process(false)
	b.licht.strom_an()
	Engine.time_scale = 4.0
	pruefe(await warte_bis(func(): return _netz_an(b) > 100, 8.0), "Strom an: das Netz springt an")
	pruefe(b.licht.netz_faktor == Geisterschicht.SPANNUNG, "nur schwache Spannung im Netz")
	var lampe_netz: Dictionary = b.licht._netz.filter(func(e: Dictionary) -> bool: return (e.licht as Light3D).visible)[0]
	pruefe((lampe_netz.licht as Light3D).light_energy < float(lampe_netz.energie) * 0.7, "Netzlampen brennen gedämpft")
	pruefe(await warte_bis(func(): return g._ausfall_in < INF, 8.0), "nach dem Einschalten droht der erste Stromausfall")
	var lage := Musik.lage_von(b)
	pruefe(lage.get("grusel", false) and not lage.get("ausfall", true), "Tonspur weiß: Gruselmodus")
	g.set_physics_process(true)
	g.stromausfall()
	pruefe(g.ausfall and g.ausfaelle == 1 and b.licht.netz_faktor == 0.0, "Stromausfall")
	pruefe(Musik.lage_von(b).get("ausfall", false), "Tonspur weiß vom Ausfall")
	pruefe(_netz_an(b) > 0, "Lampen gehen nicht alle auf einmal aus")
	pruefe(await warte_bis(func(): return _netz_an(b) == 0, 8.0), "dann ist es überall dunkel (%d an)" % _netz_an(b))
	pruefe(l.an and l.licht.visible, "die Kopflampe bleibt")
	Engine.time_scale = 1.0   # der Blitz dauert nur einen Wimpernschlag
	g._ausfall_rest = g._blitz_bei + 0.01
	pruefe(await warte_bis(func(): return _netz_an(b) > 100, 1.0), "mitten im Ausfall zuckt das Netz auf")
	pruefe(await warte_bis(func(): return _netz_an(b) == 0, 1.0), "… und ist gleich wieder dunkel")
	g._ausfall_rest = 0.0
	Engine.time_scale = 4.0
	pruefe(await warte_bis(func(): return not g.ausfall, 1.0), "der Strom kommt zurück")
	pruefe(await warte_bis(func(): return _netz_an(b) > 100, 8.0), "das Licht kommt vom Generator aus zurück")
	pruefe(b.licht.netz_faktor == Geisterschicht.SPANNUNG and g._ausfall_in >= Geisterschicht.AUSFALL_ABSTAND.x - 12.0, "danach wieder schwach, bis zum nächsten Ausfall")
	Engine.time_scale = 1.0
	# Spuk um den Spieler
	g.set_physics_process(false)
	for art: String in Geisterschicht.SPUK_ARTEN:
		g.spuken(art)
		pruefe(g.spuk_zuletzt == art or (art == "radio" and g.spuk_zuletzt == "fluestern"), "Spuk: %s" % art)
		await warte(0.2)
	pruefe(l.stoerung > 0.0 and l.helligkeit() == 0.0, "Spuk: die Lampe setzt aus")
	pruefe(await warte_bis(func(): return l.helligkeit() > 0.0, 2.5), "… und kommt wieder")
	pruefe(g.ruhig(), "niemand jagt: ruhig genug zum Spuken")
	# Der Schemen: steht weit vorn im Dunkeln, ist weg, wenn man ihm zu nahe kommt
	sp.global_position = Vector3(2.0, 0.05, BunkerPlan.GLEIS_ROH.position.y * BunkerPlan.SKALA)   # auf dem Gleis, Blick nach Westen in den Stollen
	sp._blick = Vector2(90.0, 0.0)
	sp.reset_physics_interpolation()
	await warte(0.3)
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 5
	var schemen := Schemen.erscheinen(b, sp, l, zufall)
	pruefe(schemen != null, "der Schemen erscheint vorn auf dem Gleis")
	if schemen:
		var d := Vector2(schemen.global_position.x - sp.global_position.x, schemen.global_position.z - sp.global_position.z).length()
		pruefe(d >= Schemen.NAH and d <= Schemen.WEITE.y + 0.5 and absf(schemen.global_position.y - sp.global_position.y) < 0.5,
			"weit vorn, auf dem Boden (%.1f m)" % d)
		sp.global_position = schemen.global_position.lerp(sp.global_position, 0.3)
		sp.reset_physics_interpolation()
		var fort: WeakRef = weakref(schemen)
		pruefe(await warte_bis(func(): return fort.get_ref() == null or (fort.get_ref() as Schemen).weg, 1.0), "kommt man ihr nah, ist sie weg")
		pruefe(await warte_bis(func(): return fort.get_ref() == null, 1.0), "und verschwindet ganz")
	# Zombies: härter, schneller, leiser
	g.set_physics_process(true)
	Engine.time_scale = 4.0
	g._pause = 0.0
	pruefe(await warte_bis(func(): return not g.lebend.is_empty(), 12.0), "Zombies kommen auch in der Geisterschicht")
	if not g.lebend.is_empty():
		var z: Zombie = g.lebend[0]
		pruefe(z.stimme == Geisterschicht.STIMME and z.schaden > Wellen.schaden(Steuerung.schwierigkeit), "Zombie ist leiser und schlägt härter (%.0f)" % z.schaden)
	g.set_physics_process(false)
	for z: Zombie in g.lebend.duplicate():
		z.zurueckziehen()
	Engine.time_scale = 1.0


func _alle_erledigen(r: Regie) -> void:
	r.zu_spawnen = 0
	for i in 3:
		for z: Zombie in r.lebend.duplicate():
			if is_instance_valid(z) and not z.ist_tot():
				z.treffer(z.leben + 1.0, &"koerper", z.global_position, Vector3.FORWARD)
		await physics_frame


## Nimmt die Karte i und prüft, dass sie wirkt.
func _karte_nehmen(b: Bunker, r: RunRegie, i: int) -> void:
	var sp := b.spieler
	var k: Dictionary = r.karten[i]
	var stand := b.konto.stand
	var kopf := sp.kopfschuss_faktor
	r.kartenwahl.waehlen(i)
	await process_frame
	var wirkt := false
	match String(k.art):
		"kraft":
			wirkt = r.kraefte.has(k.id) and (k.id != "kopfjaeger" or sp.kopfschuss_faktor > kopf)
		"aufsatz":
			wirkt = sp.waffe.hat_aufsatz(k.wert)
		"modul":
			wirkt = sp.anzug.hat(k.wert)
		"resonanz":
			wirkt = sp.waffe.resonanz == k.wert[0] and sp.waffe.resonanz_stufe == k.wert[1]
		"punkte":
			wirkt = b.konto.stand == stand + int(k.wert)
	pruefe(wirkt, "Karte %s wirkt (%s)" % [k.name, k.text])
	pruefe(r.kartenwahl == null and not is_instance_valid(b.find_child("Kartenwahl*", false, false)), "Kartenwahl ist wieder zu")


## Kopfgeld, Blutdurst und Kettenreaktion an echten Zombies im Labor.
func teste_run_kraefte(b: Bunker, r: RunRegie) -> void:
	for id in ["kopfgeld", "blutdurst", "kettenreaktion"]:
		if not r.kraefte.has(id):
			r.karte_anwenden({"id": id, "art": "kraft", "name": Runkarten.KARTEN[id].name, "text": ""})
	r._extra = 2
	pruefe(await warte_bis(func(): return r.lebend.size() >= 2, 8.0), "zwei Zombies im Labor")
	if r.lebend.size() < 2:
		return
	var z1: Zombie = r.lebend[0]
	var z2: Zombie = r.lebend[1]
	z2.global_position = z1.global_position + Vector3(1.2, 0, 0)
	var leben2 := z2.leben
	var stand := b.konto.stand
	b.spieler.gesundheit.wert = 1.0e9 - 50.0
	z1.treffer(z1.leben + 1.0, &"koerper", z1.global_position, Vector3.FORWARD)
	pruefe(b.konto.stand == stand + roundi(Konto.KILL * (1.0 + Runkarten.KOPFGELD)), "Kopfgeld: anderthalbfache Punkte (%d)" % (b.konto.stand - stand))
	pruefe(b.spieler.gesundheit.wert > 1.0e9 - 50.0, "Blutdurst: der Kill heilt")
	await process_frame
	await process_frame
	pruefe(z2.ist_tot() or z2.leben < leben2, "Kettenreaktion: der Nachbar bekommt etwas ab")


## Das Reaktorwesen: erwacht beim Betreten der Halle, Stampfer, Ansturm, Helfer, Tod und Sieg.
func teste_reaktorwesen(b: Bunker, r: RunRegie) -> void:
	var sp := b.spieler
	sp.global_position = BunkerPlan.strecken(Vector3(-8, 0.05, 48))
	sp.reset_physics_interpolation()
	pruefe(await warte_bis(func(): return r.boss != null, 3.0), "in der Halle erwacht das Reaktorwesen")
	if r.boss == null:
		return
	var boss := r.boss
	var rw := r.reaktorwesen
	pruefe(boss.sorte == Reaktorwesen.SORTE and rw != null and rw.zombie == boss, "Reaktorwesen hat sein Verhalten")
	pruefe(Musik.lage_von(b).get("boss", false), "Musik erkennt das Reaktorwesen (Boss-Schicht)")
	nahe_genug(boss.max_leben, Reaktorwesen.LEBEN * Wellen.LEBEN_FAKTOR[r.stufe], "Leben des Reaktorwesens")
	pruefe(BunkerPlan.bereich_von(boss.global_position) == BunkerPlan.REAKTOR, "Reaktorwesen steht in der Halle")
	pruefe(_weg_erreicht(b, boss.global_position, sp.global_position), "Reaktorwesen findet den Weg zum Spieler")
	pruefe(await warte_bis(func(): return boss.zustand in [Zombie.Zustand.JAGEN, Zombie.Zustand.ANGRIFF], 3.0), "Reaktorwesen jagt sofort")
	pruefe(b.hud.find_children("*", "RunAnzeige", true, false)[0]._boss_name.visible, "HUD zeigt den Balken des Reaktorwesens")
	# Stampfer trifft im Umkreis, nicht weiter weg
	sp.global_position = boss.global_position + Vector3(-2.0, 0, 0)
	var vorher := sp.gesundheit.wert
	rw.stampfen()
	pruefe(sp.gesundheit.wert < vorher, "Stampfer trifft den Spieler daneben")
	sp.global_position = boss.global_position + Vector3(-Reaktorwesen.STAMPF_WEITE - 2.0, 0, 0)
	vorher = sp.gesundheit.wert
	rw.stampfen()
	pruefe(sp.gesundheit.wert == vorher, "Stampfer reicht nicht weiter als %.1f m" % Reaktorwesen.STAMPF_WEITE)
	# Ansturm: Spieler weiter weg in freier Sicht
	sp.global_position = boss.global_position + Vector3(-11.0, 0, 0)   # freie Gasse entlang der Südseite der Halle
	sp.reset_physics_interpolation()
	rw._bis_ansturm = 0.0
	rw._bis_stampf = 99.0
	pruefe(await warte_bis(func(): return rw.zug == Reaktorwesen.Zug.ANSTURM, 4.0), "Reaktorwesen holt aus und rennt los")
	pruefe(await warte_bis(func(): return rw.zug == Reaktorwesen.Zug.NICHTS, 4.0), "Ansturm endet")
	# Helfer bei zwei Dritteln
	var extra := r._extra
	boss.treffer(boss.max_leben * 0.4, &"koerper", boss.global_position, Vector3.FORWARD)
	await physics_frame
	await physics_frame
	pruefe(rw.gerufen == 1 and r._extra + r.lebend.size() >= extra + Reaktorwesen.HELFER, "Reaktorwesen ruft Helfer")
	pruefe(await warte_bis(func(): return r.lebend.size() >= 2, 6.0), "Helfer kommen")
	# Sieg über das Reaktorwesen: Akt 1 geschafft, Karten, dann geht es nach oben
	boss.treffer(boss.leben + 1.0, &"kopf", boss.global_position, Vector3.FORWARD)
	pruefe(r.phase in [RunRegie.Phase.AUFRAEUMEN, RunRegie.Phase.KARTEN], "Reaktorwesen besiegt")
	await physics_frame
	pruefe(r.lebend.all(func(z: Zombie) -> bool: return not is_instance_valid(z) or z.ist_tot()), "der sterbende Kern reißt alle Zombies mit")
	await _alle_erledigen(r)
	pruefe(await warte_bis(func(): return r.phase == RunRegie.Phase.KARTEN, 5.0), "nach dem Reaktorwesen: Kartenwahl")
	pruefe(r.abschnitte_geschafft == 3 and not r.statistik.geschafft, "Akt 1 geschafft, der Run geht weiter")
	await _karte_nehmen(b, r, 0)
	pruefe(not b.hud.find_children("*", "RunAnzeige", true, false)[0]._boss_name.visible, "Balken des Reaktorwesens ist weg")
	await teste_run_akt2(b, r)


## Der Ostweg des Runs: Kaue (Grubenlampen laden), Turbinenhalle (Turbine anfahren, Strom schon in Akt 1), von dort zum Reaktor.
func teste_run_ostweg() -> void:
	Steuerung.modus = Steuerung.RUN
	change_scene_to_file("res://maps/bunker/bunker.tscn")
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	Steuerung.modus = Steuerung.WELLEN
	var b := current_scene as Bunker
	pruefe(b != null and b.regie is RunRegie, "zweiter Run startet")
	if b == null or not b.regie is RunRegie:
		return
	var r := b.regie as RunRegie
	var sp := b.spieler
	sp.gesundheit.maximum = 1.0e9
	sp.gesundheit.wert = 1.0e9
	pruefe(await warte_bis(b.navigation_bereit, 60.0), "Navigationsnetz im zweiten Run")
	Engine.time_scale = 4.0
	pruefe(await warte_bis(func(): return r.phase == RunRegie.Phase.WAHL, Run.START_PAUSE + 3.0), "Weggabelung am Start")
	var stand := b.konto.stand
	r.weg_waehlen(1)
	pruefe(r.phase == RunRegie.Phase.LADEN and r.abschnitt_von().name == "Kaue" and r.statistik.ort == "Kaue", "Abschnitt 1 auf dem Ostweg: Kaue")
	pruefe(await warte_bis(func(): return b.offen.get(BunkerPlan.KAUE, false), Schott.DAUER + 3.0), "Schott zur Kaue fährt hoch")
	pruefe(not r._schott(BunkerPlan.EINGANG, BunkerPlan.BRECHER).offen, "die Brecherhalle bleibt zu")
	pruefe(r.ziel_text().contains("Zurück in die Kaue"), "draußen lädt nichts (%s)" % r.ziel_text())
	await warte(0.5)
	pruefe(r.sekunden == 0.0, "außerhalb der Kaue läuft der Fortschritt nicht")
	var lampenstube: Stationsmaschine = b.anker.maschine_schatten
	sp.global_position = lampenstube.konsole.global_position + lampenstube.konsole.global_basis.z * 1.3 + Vector3(0, 0.05, 0)
	sp.reset_physics_interpolation()
	pruefe(await warte_bis(func(): return r.sekunden > 0.5, 4.0), "in der Kaue laden die Lampen")
	pruefe(r.ziel_text().contains("Lade die Grubenlampen"), "Ziel zeigt den Stand (%s)" % r.ziel_text())
	pruefe(await warte_bis(func(): return not r.lebend.is_empty(), 8.0), "beim Laden rücken Zombies nach")
	r.sekunden = float(r.abschnitt_von().menge) - 0.2
	pruefe(await warte_bis(func(): return r.phase == RunRegie.Phase.AUFRAEUMEN, 3.0), "Lampen geladen: aufräumen")
	pruefe(b.konto.stand >= stand + RunRegie.LAMPENGELD, "Lampengeld gutgeschrieben")
	await _alle_erledigen(r)
	pruefe(await warte_bis(func(): return r.phase == RunRegie.Phase.KARTEN, 5.0), "Kaue geschafft: Kartenwahl")
	await _karte_nehmen(b, r, 0)
	pruefe(r.phase == RunRegie.Phase.WAHL and r.abschnitt == 1, "zweite Weggabelung")
	var turbine := r._schott(BunkerPlan.KAUE, BunkerPlan.TURBINE)
	var brecher := r._schott(BunkerPlan.EINGANG, BunkerPlan.BRECHER)
	pruefe(turbine.kaufpunkt.text.contains("Turbinenhalle") and brecher.kaufpunkt.text.contains("Stimmlabor"),
		"von der Kaue aus: Turbinenhalle direkt, Stimmlabor über die Brecherhalle")
	pruefe(turbine.kaufpunkt.benutzen(sp), "Schott zur Turbinenhalle lässt sich wählen")
	pruefe(r.phase == RunRegie.Phase.ANFAHREN and not r.turbine_laeuft and not b.licht.strom, "Abschnitt 2 auf dem Ostweg: Turbinenhalle, noch ohne Strom")
	pruefe(r.ziel_text().contains("Hauptschalter"), "Ziel schickt zum Hauptschalter (%s)" % r.ziel_text())
	pruefe(await warte_bis(func(): return b.offen.get(BunkerPlan.TURBINE, false), Schott.DAUER + 3.0), "Schott zur Turbinenhalle fährt hoch")
	await warte(0.6)
	pruefe(r.lebend.is_empty() and r.sekunden == 0.0, "vor dem Hauptschalter bleibt es ruhig")
	var umformer: Stationsmaschine = b.anker.maschine_strom
	sp.global_position = umformer.konsole.global_position + umformer.konsole.global_basis.z * 1.3 + Vector3(0, 0.05, 0)
	sp.reset_physics_interpolation()
	await warte(0.3)
	var hebel: Kaufpunkt = null
	for k: Kaufpunkt in get_nodes_in_group(Kaufpunkt.GRUPPE):
		if k.text == "Strom einschalten":
			hebel = k
	pruefe(hebel != null and hebel.benutzen(sp), "Hauptschalter lässt sich umlegen")
	pruefe(r.turbine_laeuft and not b.licht.strom, "die Turbine läuft an, der Strom kommt erst, wenn sie läuft")
	pruefe(await warte_bis(func(): return r.sekunden > 0.5 and not r.lebend.is_empty(), 8.0), "die Turbine lockt Zombies an")
	r.sekunden = float(r.abschnitt_von().menge) - 0.2
	pruefe(await warte_bis(func(): return r.phase == RunRegie.Phase.AUFRAEUMEN, 3.0), "Turbine läuft: aufräumen")
	pruefe(b.licht.strom, "der Strom ist schon in Akt 1 an")
	await _alle_erledigen(r)
	pruefe(await warte_bis(func(): return r.phase == RunRegie.Phase.KARTEN, 5.0), "Turbinenhalle geschafft: Kartenwahl")
	await _karte_nehmen(b, r, 0)
	pruefe(r.phase == RunRegie.Phase.REAKTOR and r.abschnitt == 2, "Abschnitt 3: Kristallreaktor")
	pruefe(await warte_bis(func(): return r._schott(BunkerPlan.TURBINE, BunkerPlan.REAKTOR).offen, Schott.DAUER + 2.0), "von der Turbinenhalle geht es direkt zum Reaktor")
	pruefe(not r._schott(BunkerPlan.LAZARETT, BunkerPlan.REAKTOR).offen and not r._schott(BunkerPlan.BRECHER, BunkerPlan.STIMMLABOR).offen, "der Westweg bleibt zu")
	var zeile := Run.ende_zeile(r.statistik)
	pruefe(zeile.contains("Abschnitt 3 von 5: Kristallreaktor"), "Endzeile nennt den Abschnitt (%s)" % zeile)
	Engine.time_scale = 1.0


## Akt 2: Förderkorb, Notruf im Leitstand, Versiegelung im Privatlabor mit Bosswellen, Sieg.
func teste_run_akt2(b: Bunker, r: RunRegie) -> void:
	var sp := b.spieler
	var korb := b.foerderkorb
	pruefe(r.phase == RunRegie.Phase.SENDEN and r.abschnitt == Run.AKT_2, "Abschnitt 4: Leitstand")
	pruefe(korb.zustand == Foerderkorb.Zustand.STEHT and b.licht.strom, "im Run fährt der Förderkorb, der Notstrom ist an")
	pruefe(r.ziel_text().contains("Förderkorb"), "Ziel schickt zum Förderkorb (%s)" % r.ziel_text())
	pruefe(b.ausweis_punkt != null and b.ausweis_punkt.hindernis(sp) == "Erst den Notruf senden", "Ausweis gibt es erst nach dem Notruf")
	pruefe(not korb.ausweis, "Förderkorb fährt noch nicht zur Chefetage")
	await warte(1.0)
	pruefe(r.lebend.is_empty() and r.sekunden == 0.0, "unten bleibt es ruhig, der Notruf wartet")
	pruefe(korb.fahren(1), "Förderkorb fährt zur Hängebank")
	pruefe(await warte_bis(func(): return b.offen.get(BunkerPlan.LEITSTAND, false), Schott.DAUER + 2.0), "Schott zum Leitstand öffnet sich")
	var leit := BunkerPlan.raum("leitstand")
	var rl: Rect2 = leit.rechteck
	sp.global_position = Vector3(rl.get_center().x + 6.0, float(leit.y) + 0.05, rl.get_center().y + 4.5)
	sp.reset_physics_interpolation()
	pruefe(await warte_bis(func(): return r.sekunden > 0.5, 3.0), "im Leitstand läuft der Notruf")
	pruefe(r.ziel_text().begins_with("Sende den Notruf"), "Ziel zeigt den Notruf (%s)" % r.ziel_text())
	pruefe(await warte_bis(func(): return not r.lebend.is_empty(), 8.0), "oben rücken Zombies nach")
	pruefe(r.lebend.all(func(z: Zombie) -> bool: return BunkerPlan.etage_von(z.global_position.y) == 1), "Zombies kommen auf der Etage des Spielers")
	r.sekunden = float(Run.abschnitt(Run.AKT_2).menge) - 0.2
	pruefe(await warte_bis(func(): return r.phase == RunRegie.Phase.AUFRAEUMEN, 3.0), "Notruf gesendet")
	pruefe(korb.ausweis and not b.ausweis_punkt.aktiv, "der Notruf gibt den Ausweis der Bunkerleitung")
	await _alle_erledigen(r)
	pruefe(await warte_bis(func(): return r.phase == RunRegie.Phase.KARTEN, 5.0), "Leitstand geschafft: Kartenwahl")
	await _karte_nehmen(b, r, 0)
	pruefe(r.phase == RunRegie.Phase.SIEGEL and r.abschnitt == 4 and r.siegel.aktiv, "Abschnitt 5: Privatlabor")
	pruefe(await warte_bis(func(): return b.offen.get(BunkerPlan.DIREKTION, false) and b.offen.get(BunkerPlan.PRIVATLABOR, false), Schott.DAUER + 2.0), "Schotte bis ins Privatlabor öffnen sich")
	var pl := BunkerPlan.raum("privatlabor")
	var rp: Rect2 = pl.rechteck
	sp.global_position = Vector3(rp.get_center().x + 2.3, float(pl.y) + 0.05, rp.position.y + RunRegie.SIEGEL_TISCH)
	sp.reset_physics_interpolation()
	await warte(0.5)
	pruefe(r.sekunden == 0.0 and r.ziel_text().contains("Holotisch"), "Versiegelung wartet auf den Holotisch (%s)" % r.ziel_text())
	pruefe(sp.kamera.global_position.distance_to(r.siegel.global_position) < r.siegel.reichweite, "Holotisch ist vom Standplatz aus zu erreichen")
	pruefe(r.siegel.benutzen(sp) and r.versiegelung and not r.siegel.aktiv, "Versiegelung startet am Holotisch")
	pruefe(await warte_bis(func(): return r.sekunden > 0.5, 3.0), "Versiegelung läuft im Privatlabor")
	pruefe(await warte_bis(func(): return not r.lebend.is_empty(), 8.0), "auf der Chefetage rücken Zombies nach")
	var dauer := float(Run.abschnitt(4).menge)
	r.sekunden = float(Run.BOSSWELLEN[0]) * dauer - 0.1
	pruefe(await warte_bis(func(): return r.bosswellen == 1, 3.0), "erste Bosswelle")
	pruefe(await warte_bis(func(): return r._boss_rest < Run.BOSSWELLE, 6.0), "Spezialgegner der Bosswelle kommen")
	# Sieg
	var ende := [{}]
	r.partie_vorbei.connect(func(s): ende[0] = s)
	var splitter := Steuerung.skilltree.splitter
	r.sekunden = dauer - 0.1
	pruefe(await warte_bis(func(): return r.phase == RunRegie.Phase.GESCHAFFT, 3.0), "Schacht 9 ist versiegelt")
	pruefe(r.bosswellen == Run.BOSSWELLEN.size(), "alle Bosswellen kamen")
	await physics_frame
	pruefe(r.lebend.all(func(z: Zombie) -> bool: return not is_instance_valid(z) or z.ist_tot()), "mit dem Siegel fallen alle Zombies")
	pruefe(await warte_bis(func(): return not ende[0].is_empty(), 8.0), "Run endet nach der Versiegelung")
	var s: Dictionary = ende[0]
	pruefe(s.get("geschafft", false) and s.get("abschnitte", 0) == Run.anzahl(), "Statistik: Run geschafft (%s)" % [s])
	pruefe(int(s.get("splitter", 0)) >= Run.splitter_roh(Run.anzahl(), true, 0) and Steuerung.skilltree.splitter > splitter, "Sieg bringt Kernsplitter")
	await warte(0.6)
	pruefe(b.hud._ende.visible and b.hud._ende_titel.text == "Run geschafft", "Endbild: Run geschafft")
	pruefe(b.hud._ende_text.text.contains("Run geschafft in"), "Endbild nennt die Zeit")
	b.hud._ende_aktualisieren({"run": true, "abschnitt": 1, "proben": 2, "kills": 30})
	pruefe(b.hud._ende_titel.text == "Du bist gefallen" and b.hud._ende_text.text.contains("Stimmlabor (2 von 5 Proben)"), "Endbild nach dem Tod im Stimmlabor")


func nahe_genug(a: float, b: float, text: String) -> void:
	pruefe(absf(a - b) < 0.01, "%s (ist %s, erwartet %s)" % [text, a, b])


## Schüsse hallen im Raum (Bus „Schuss“), Klänge hinter einer Wand laufen dumpf (Bus „Dumpf“).
func teste_schuss_und_waende(b: Bunker, regie: Klangregie) -> void:
	var sp := b.spieler
	pruefe(sp.waffe._audio.bus == Klang.BUS_SCHUSS, "Waffe schießt über den Bus „Schuss“")
	pruefe(await warte_bis(func(): return absf(Klang.schuss_effekt().room_size - float(regie.ziel_schuss.room_size)) < 0.05, 3.0), "Hall der Schüsse folgt dem Raum")
	var ohr := Klang.hoerer()
	var vorn := -sp.kamera.global_transform.basis.z
	vorn.y = 0.0
	vorn = vorn.normalized()
	var frei := AudioStreamPlayer3D.new()
	frei.bus = &"Raum"
	b.add_child(frei)
	frei.global_position = ohr + vorn * 2.0
	var fremd := AudioStreamPlayer3D.new()   # anderer Bus: bleibt unberührt
	b.add_child(fremd)
	fremd.global_position = ohr + vorn * 3.5
	var hinten := AudioStreamPlayer3D.new()
	hinten.bus = &"Raum"
	b.add_child(hinten)
	hinten.global_position = ohr + vorn * 3.5
	var wand := b.bau.kollision(Transform3D(Basis.IDENTITY, ohr + vorn * 2.8), Vector3(0.5, 3.0, 0.5))
	await physics_frame
	await physics_frame
	await warte(0.3)
	pruefe(frei.bus == &"Raum", "freie Sicht: Klang bleibt klar")
	pruefe(hinten.bus == Klang.BUS_DUMPF, "hinter der Wand: Klang wird dumpf")
	pruefe(fremd.bus == &"Master", "Klänge auf anderen Bussen bleiben, wie sie sind")
	pruefe(Klangregie.verdeckt(b.get_world_3d().direct_space_state, ohr, hinten.global_position), "Strahl trifft die Wand")
	wand.queue_free()
	b.bau.hindernisse.pop_back()
	await physics_frame
	await physics_frame
	await warte(0.3)
	pruefe(hinten.bus == &"Raum", "Wand weg: wieder klar")
	for k in [frei, fremd, hinten]:
		k.queue_free()
	await process_frame
	# Ein Durchgang prüft höchstens WAND_HOECHSTENS hörbare Klänge: genug Durchgänge, bis jeder einmal dran war
	for i in regie._quellen.size():
		regie._waende_pruefen()
	pruefe(regie._quellen.all(func(q): return is_instance_valid(q)), "freigegebene Klänge fliegen aus der Liste")


func _glied_zone(z: Zombie, art: String, seite: String) -> Area3D:
	for f in z._zonen:
		if f.get_meta("teil") == art and f.get_meta("seite") == seite:
			return f
	return null


func _glied_ort(z: Zombie, art: String, seite: String) -> Vector3:
	return (_glied_zone(z, art, seite).get_child(0) as Node3D).global_position


## Zerlegen: Arm ab (schwächer), Bein ab (kriecht), Tod (fällt in Kästen), Schrot aus der Nähe (zerreißt sofort).
## Granaten: Druckwelle nach Abstand, Wand schützt, nah zerreißt; Werfen, Zünder, eigener Schaden;
## Resonanzkern mit und ohne Resonanz.
func teste_granaten_im_testraum() -> void:
	if current_scene:
		current_scene.queue_free()
	for i in 3:
		await process_frame
	var frei_vorher := Steuerung.frei
	Steuerung.frei = false
	var raum := _testraum()
	root.add_child(raum)
	current_scene = raum
	for i in 6:
		await physics_frame
	var sp: Spieler = raum.get_node("Spieler")
	sp.set_process(false)
	_spieler_hin(sp, Vector3(0, 0.05, 8), 1.0, false)
	pruefe(sp.granaten.hand == Granaten.HAND_START and sp.granaten.kerne == 0, "normaler Modus: zwei Handgranaten am Gürtel")
	# 1) Druckwelle: nah tot und zerrissen, mittel verletzt, weit weg nichts, hinter der Wand nichts
	var knall := Vector3(0, 0.05, -6)
	var nah := _spezial(raum, sp, "", knall + Vector3(1.4, 0, 0))
	var mittel := _spezial(raum, sp, "", knall + Vector3(-4.0, 0, 0))
	mittel.max_leben = 600.0
	mittel.leben = 600.0
	var weit := _spezial(raum, sp, "", knall + Vector3(0, 0, -9.0))
	var versteckt := _spezial(raum, sp, "", Vector3(0, 0.05, 1.2))
	var kills := [0]
	nah.gestorben.connect(func(_z, _zone): kills[0] += 1)
	await physics_frame
	Granate.druckwelle(raum, knall, sp)
	pruefe(nah.ist_tot() and nah._zerrissen, "ganz nah: tot und zerrissen")
	pruefe(kills[0] == 1, "der Tod wird gemeldet (zählt als Kill)")
	pruefe(not mittel.ist_tot() and mittel.leben < 600.0 and mittel.leben > 300.0, "mittlerer Abstand: verletzt (%.0f Leben)" % mittel.leben)
	pruefe(weit.leben == weit.max_leben, "außer Reichweite: nichts")
	pruefe(not Granate.zerreisst, "Zerreißen gilt nur während der Druckwelle")
	Granate.druckwelle(raum, Vector3(0, 0.05, -1.2), sp)
	pruefe(versteckt.leben == versteckt.max_leben, "hinter der Wand: geschützt")
	# 2) eigener Schaden, wenn man zu nah steht
	var leben_vorher := sp.gesundheit.wert
	Granate.druckwelle(raum, sp.global_position + Vector3(1.0, 0, 0), sp)
	pruefe(sp.gesundheit.wert < leben_vorher and sp.gesundheit.wert > leben_vorher - Granaten.SELBST_MAX - 0.1,
		"zu nah an der eigenen Granate tut weh (%.0f → %.0f)" % [leben_vorher, sp.gesundheit.wert])
	sp.gesundheit.wert = sp.gesundheit.maximum
	for z in [mittel, weit, versteckt]:
		z.zurueckziehen()
	# 3) werfen: eine weniger am Gürtel, kurze Pause, Zünder nach zwei Sekunden
	Steuerung.fangen()
	var g := sp.granate_werfen("hand")
	pruefe(g != null and sp.granaten.hand == Granaten.HAND_START - 1, "G wirft eine Handgranate")
	pruefe(sp.granate_werfen("hand") == null and sp.granaten.hand == Granaten.HAND_START - 1, "gleich danach geht kein zweiter Wurf")
	if g:
		var start := g.global_position
		await warte(0.5)
		pruefe(is_instance_valid(g) and g.global_position.distance_to(start) > 2.0, "die Granate fliegt")
		var g_ref: WeakRef = weakref(g)
		pruefe(await warte_bis(func(): return g_ref.get_ref() == null, Granate.ZUENDER + 1.0), "und zündet nach dem Zünder")
	pruefe(sp.granate_werfen("kern") == null, "ohne Kern kein Wurf mit Q")
	# 4) Resonanzkern ohne Resonanz: Schockkern lähmt
	var geschockt := _spezial(raum, sp, "", knall + Vector3(2.0, 0, 0))
	geschockt.max_leben = 2000.0
	geschockt.leben = 2000.0
	await physics_frame
	Granate.kern_zuenden(raum, knall, "", 1, 60.0, sp)
	pruefe(geschockt._festgenietet > 1.0 and geschockt.leben < 2000.0, "Schockkern: Schaden und Lähmung")
	# 5) mit Resonanz: die Wirkung der Resonanz im Großen
	Granate.kern_zuenden(raum, knall, "zeitriss", 2, 60.0, sp)
	pruefe(raum.get_children().any(func(k): return k is Zeitfeld), "Zeitriss-Kern reißt eine Zeitblase auf")
	Granate.kern_zuenden(raum, knall, "singularitaet", 1, 60.0, sp)
	pruefe(raum.get_children().any(func(k): return k is Sogloch), "Singularitäts-Kern öffnet ein Loch")
	# 6) Q wirft einen Kern mit der Resonanz der Waffe in der Hand, er zündet beim Aufprall
	if sp.waffe == null:
		sp.arsenal.geben(Arsenal.daten(Arsenal.START), false)
	sp.granaten.kerne = 1
	sp.waffe.resonanz = "echo"
	sp.waffe.resonanz_stufe = 2
	sp.waffe.stufe = 7
	sp._wurf_pause = 0.0
	var kern := sp.granate_werfen("kern")
	pruefe(kern != null and kern.resonanz == "echo" and kern.stufe == 7 and sp.granaten.kerne == 0, "Q wirft einen Echo-Kern der Waffenstufe VII")
	if kern:
		var k_ref: WeakRef = weakref(kern)
		pruefe(await warte_bis(func(): return k_ref.get_ref() == null, 2.5), "der Kern zündet beim Aufprall")
	sp.waffe.resonanz = ""
	sp.waffe.resonanz_stufe = 0
	sp.waffe.stufe = 0
	geschockt.zurueckziehen()
	await warte(1.0)
	for k in root.get_tree().get_nodes_in_group(Wirkung.GRUPPE_DAUER):
		k.queue_free()
	Steuerung.frei = frei_vorher
	raum.queue_free()
	current_scene = null
	for i in 6:
		await process_frame


## Nahkampf (V) im Testraum: Schlag trifft und lässt taumeln, die Schusswaffe ist solange unten, Schlagfolge, Meucheln
## nur von hinten, der Hammer fegt ein Rudel weg und zerlegt es, an der Mauer prallt der Schlag ab, die Tafel tauscht.
func teste_nahkampf_im_testraum() -> void:
	if current_scene:
		current_scene.queue_free()
	for i in 3:
		await process_frame
	var frei_vorher := Steuerung.frei
	Steuerung.frei = false
	var raum := _testraum()
	root.add_child(raum)
	current_scene = raum
	for i in 6:
		await physics_frame
	var sp: Spieler = raum.get_node("Spieler")
	sp.set_process(false)
	_spieler_hin(sp, Vector3(0, 0.05, 8), 1.0, false)
	var nk := sp.nahkampf
	pruefe(nk != null and nk.daten != null and not nk.visible, "der Spieler trägt eine Nahkampfwaffe, weggesteckt")
	if sp.waffe == null:
		sp.arsenal.geben(Arsenal.daten(Arsenal.START), false)
	if nk and sp.waffe:
		await _nahkampf_schlaege(raum, sp, nk)
	Steuerung.frei = frei_vorher
	raum.queue_free()
	current_scene = null
	for i in 6:
		await process_frame


func _nahkampf_schlaege(raum: Node3D, sp: Spieler, nk: Nahkampf) -> void:
	var fertig := func(): return not nk.aktiv() and nk.weg() <= 0.0
	nk.geben("messer", false)
	await warte(0.6)
	# 1) Treffer: der Zombie vor einem nimmt Schaden und taumelt, die Schusswaffe ist so lange unten
	var z := _spezial(raum, sp, "", Vector3(0, 0.05, 6.4))
	z.max_leben = 130.0
	z.leben = 130.0
	z.entdecken(false)
	await physics_frame
	pruefe(nk.schlagen() and not nk.meuchelt, "V schlägt zu")
	pruefe(sp.granate_werfen("hand") == null, "mitten im Schlag fliegt keine Granate")
	await warte(0.08)
	pruefe(nk.weg() > 0.5 and not sp.waffe.kann_schiessen(), "die Schusswaffe geht aus dem Bild und schießt nicht (%.2f)" % nk.weg())
	pruefe(await warte_bis(func(): return nk.treffer_zahl > 0, 1.0), "der Schlag trifft den Zombie vor einem")
	pruefe(z.leben < z.max_leben and not z.ist_tot(), "Schaden ohne Kill (%.0f Leben)" % z.leben)
	pruefe(z._wucht > 0.0, "der Treffer lässt ihn taumeln")
	# 2) Schlagfolge: ein weiteres V nach dem Treffer setzt mit der Rückhand fort
	pruefe(nk.schlagen() and nk._vorgemerkt, "der nächste Schlag ist vorgemerkt")
	pruefe(await warte_bis(func(): return nk.art() == "hieb_links", 1.0), "die Folge geht mit der Rückhand weiter")
	pruefe(await warte_bis(func(): return z.ist_tot(), 1.0) and nk.kills == 1, "der zweite Hieb tötet")
	pruefe(await warte_bis(fertig, 3.0), "danach steckt man die Klinge weg, die Schusswaffe kommt zurück")
	await warte(0.2)
	pruefe(sp.waffe.kann_schiessen(), "und schießt wieder")
	# 3) Meucheln: ein ahnungsloser Zombie, der wegsieht, stirbt lautlos an einem Stich
	var opfer := _spezial(raum, sp, "", Vector3(0, 0.05, 6.4))
	opfer.max_leben = 900.0
	opfer.leben = 900.0
	opfer.rotation.y = PI
	await physics_frame
	pruefe(opfer.zustand == Zombie.Zustand.SUCHEN, "der Zombie hat einen nicht bemerkt")
	var wertung := [-1]
	opfer.gestorben.connect(func(_z, _zone): wertung[0] = Nahkampf.art_des_treffers())
	nk.schlagen()
	pruefe(nk.meuchelt and nk.art() == "meucheln", "von hinten wird gemeuchelt")
	pruefe(await warte_bis(func(): return opfer.ist_tot(), 1.5), "ein Stich genügt, auch bei 900 Leben")
	pruefe(wertung[0] == 2, "der Kill zählt als Meucheln (Punkte)")
	pruefe(Steuerung.meldung == "Lautlos", "Meldung: lautlos")
	await warte_bis(fertig, 3.0)
	# 4) wer einem entgegensieht, wird nicht gemeuchelt, bemerkt einen aber
	var wach := _spezial(raum, sp, "", Vector3(0, 0.05, 6.4))
	wach.max_leben = 900.0
	wach.leben = 900.0
	await physics_frame
	var zahl := nk.treffer_zahl
	nk.schlagen()
	pruefe(not nk.meuchelt, "kein Meucheln von vorn")
	pruefe(await warte_bis(func(): return nk.treffer_zahl > zahl, 1.0) and not wach.ist_tot() and wach.zustand != Zombie.Zustand.SUCHEN,
		"er überlebt den Hieb und weiß jetzt, wo man steht")
	wach.zurueckziehen()
	await warte_bis(fertig, 3.0)
	# 5) Vorschlaghammer: drei nebeneinander, alle tot und in Kästen zerlegt
	nk.geben("vorschlaghammer", false)
	var rudel: Array[Zombie] = []
	for x in [-0.7, 0.0, 0.7]:
		var k := _spezial(raum, sp, "", Vector3(x, 0.05, 6.4))
		k.entdecken(false)
		rudel.append(k)
	await physics_frame
	nk.schlagen()
	pruefe(nk.art() == "schwung", "der Hammer schwingt quer")
	pruefe(await warte_bis(func(): return rudel.all(func(k): return k.ist_tot()), 2.5), "der Hammer fegt drei Zombies auf einmal weg")
	pruefe(rudel.all(func(k): return k._zerrissen), "und zerlegt sie")
	await warte_bis(fertig, 4.0)
	# 6) an der Mauer prallt der Schlag ab
	_spieler_hin(sp, Vector3(0, 0.05, 1.3), 1.0, false)
	nk.geben("machete", false)
	await warte(0.3)
	zahl = nk.treffer_zahl
	nk.schlagen()
	pruefe(await warte_bis(func(): return nk._getroffen, 1.0) and nk._zaeh_tempo < 0.2 and nk.treffer_zahl == zahl, "an der Mauer prallt der Schlag ab")
	await warte_bis(fertig, 3.0)
	# 7) Tafel: E nimmt die Waffe von der Wand
	var tafel := Nahkampftafel.new().fuer("feueraxt", null)
	raum.add_child(tafel)
	tafel.aufhaengen(Vector3(3, 0, 1.3), Vector3(-1, 0, 0))
	pruefe(tafel.hindernis(sp) == "" and tafel.benutzen(sp) and nk.kennung == "feueraxt" and nk.daten.zweihaendig, "die Tafel gibt die Feueraxt")
	pruefe(tafel.hindernis(sp) == "Schon in der Hand", "dieselbe Waffe gibt es nicht zweimal")
	tafel.vorbereiten(sp)
	pruefe(tafel.text == "Feueraxt nehmen", "Hinweis an der Tafel (%s)" % tafel.text)
	nk.geben(Nahkampf.START, false)


func teste_zerlegen_im_testraum() -> void:
	if current_scene:
		current_scene.queue_free()
	for i in 3:
		await process_frame
	var raum := _testraum()
	root.add_child(raum)
	current_scene = raum
	for i in 6:
		await physics_frame
	var sp: Spieler = raum.get_node("Spieler")
	sp.set_process(false)
	_spieler_hin(sp, Vector3(0, 0.05, 8), 1.0, false)
	# 1) Arm: hält GLIED_LEBEN aus, dann ist er ab und der Zombie schlägt schwächer
	var z := _spezial(raum, sp, "", Vector3(0, 0.05, -2))
	z.schaden = 40.0
	z.entdecken(false)
	await physics_frame
	await physics_frame
	pruefe(not z.schrot_nah(), "ohne Schrotflinte in der Hand wird nichts zerrissen")
	var arm := _glied_ort(z, "arm_u", "L")
	z.treffer(z.max_leben * Zombie.GLIED_LEBEN * 0.6, &"glied", arm, Vector3.FORWARD)
	pruefe(z.glieder_ab.is_empty(), "ein leichter Treffer trennt den Arm nicht ab")
	z.treffer(z.max_leben * Zombie.GLIED_LEBEN * 0.6, &"glied", arm, Vector3.FORWARD)
	pruefe(z.glieder_ab == ["arm_L"] and not z.kriecht and not z.ist_tot(), "genug Treffer: der Arm ist ab, er lebt und läuft weiter")
	nahe_genug(z.schaden, 40.0 * Zombie.ARM_SCHADEN, "ohne Arm schlägt er schwächer")
	pruefe(_glied_zone(z, "arm_o", "L").get_meta("nummer") not in z._figur.ab, "der Oberarm ist noch dran")
	# Körpertreffer zählen nicht aufs Glied
	z.treffer(10.0, &"koerper", _glied_ort(z, "bein_u", "R"), Vector3.FORWARD)
	pruefe(z.glieder_ab.size() == 1, "Körpertreffer trennen nichts ab")
	# 2) Bein: er fällt hin und kriecht langsamer weiter, niedrig am Boden
	z.gang = Wellen.Gang.RENNEN
	z.tempo = 4.0
	var hoehe := (z._form.shape as CapsuleShape3D).height
	z.treffer(z.max_leben * Zombie.GLIED_LEBEN, &"glied", _glied_ort(z, "bein_u", "R"), Vector3.FORWARD)
	pruefe(z.kriecht and "bein_R" in z.glieder_ab and not z.ist_tot(), "Bein ab: er kriecht weiter")
	pruefe(z.tempo <= Zombie.KRIECH_GRENZEN.y and z.tempo >= Zombie.KRIECH_GRENZEN.x and not z._schnell(), "Kriecher sind langsam und springen nicht (%.2f)" % z.tempo)
	pruefe((z._form.shape as CapsuleShape3D).height < hoehe * 0.6, "Kriecher sind niedrig")
	pruefe(z._anim.current_animation == "Crawl", "er spielt die Kriech-Bewegung")
	z._spiele("Punch")
	pruefe(z._anim.current_animation == "Crawl", "auch beim Zuschlagen bleibt er am Boden")
	pruefe(_jagt(z), "er jagt weiter")
	z.set_physics_process(true)
	var start := z.global_position
	await warte(1.0)
	pruefe(z.global_position.distance_to(start) > 0.2, "er kommt kriechend voran (%.2f m)" % z.global_position.distance_to(start))
	# 3) Tod eines Kriechers: fällt sofort in Kästen auseinander
	var vorher := Blockfigur.brocken()
	z.treffer(1000.0, &"koerper", z.global_position, Vector3.FORWARD)
	await process_frame
	await process_frame
	pruefe(z.ist_tot() and not z._figur.visible and Blockfigur.brocken() > vorher + 5, "toter Kriecher zerfällt in Kästen (%d)" % (Blockfigur.brocken() - vorher))
	# 4) normaler Tod: kippt erst, fällt dann auseinander; Blutfleck am Boden
	var n := _spezial(raum, sp, "", Vector3(3, 0.05, -2))
	await physics_frame
	var flecken := Effekte.lachen()
	vorher = Blockfigur.brocken()
	n.treffer(1000.0, &"kopf", n.global_position + Vector3(0, 1.6, 0), Vector3.FORWARD)
	await process_frame
	pruefe(n._figur.visible and not n._figur.hat_kopf(), "Kopfschuss: der Kopf fliegt, der Körper kippt erst")
	pruefe(await warte_bis(func(): return not n._figur.visible, 2.0), "danach fällt er in Kästen auseinander")
	pruefe(Blockfigur.brocken() > vorher + 8 and Effekte.lachen() > flecken, "Kästen und Blutfleck liegen da")
	var liegt: Node3D = Blockfigur._brocken[-1]
	await warte(1.5)
	pruefe(is_instance_valid(liegt) and liegt.global_position.y > -0.2 and liegt.global_position.y < 1.0, "die Kästen bleiben auf dem Boden liegen (%.2f)" % liegt.global_position.y)
	# 5) Resonanz-Tode gehen vor: dann zerfällt er nicht in Kästen
	var r := _spezial(raum, sp, "", Vector3(-3, 0.05, -2))
	await physics_frame
	vorher = Blockfigur.brocken()
	r.treffer(1000.0, &"koerper", r.global_position, Vector3.FORWARD)
	r.set_meta(Resonanztod.TOD_META, true)
	await warte(Zombie.ZERFALL_NACH + 0.3)
	pruefe(r._figur.visible and Blockfigur.brocken() <= vorher, "bei einem Resonanz-Tod bleibt die Figur ganz")
	r.zurueckziehen()
	# 6) Schrot aus der Nähe: Glieder halten weniger aus, der Tote wird sofort zerrissen
	var waffe_vorher := sp.waffe
	var flinte := Waffe.new()
	flinte.werte = Arsenal.daten("pumpgun")
	flinte.spieler = sp
	sp.waffe = flinte
	var s := _spezial(raum, sp, "", Vector3(0, 0.05, 8.0 - Zombie.SCHROT_NAH + 1.0))
	var fern := _spezial(raum, sp, "", Vector3(0, 0.05, 8.0 - Zombie.SCHROT_NAH - 2.0))
	await physics_frame
	await physics_frame
	pruefe(not s.schrot_nah() and s.schuetze() == null, "Flinte nur in der Hand: zerlegt nichts, solange sie nicht schießt")
	# es zählt die Waffe, die schießt – auch wenn der Zombie einen anderen jagt (Koop)
	Waffe.schiesst = flinte
	s.ziel = null
	pruefe(s.schuetze() == sp and s.schrot_nah(), "es zählt der Schütze, nicht das Ziel des Zombies")
	s.ziel = sp
	pruefe(s.schrot_nah() and not fern.schrot_nah(), "Schrot zerlegt nur aus der Nähe")
	var pistole := Waffe.new()
	pistole.werte = Arsenal.daten("dienstpistole")
	pistole.spieler = sp
	Waffe.schiesst = pistole
	pruefe(not s.schrot_nah(), "schießt eine Pistole, zerreißt nichts – auch mit Flinte auf dem Rücken")
	Waffe.schiesst = flinte
	pistole.free()
	s.treffer(s.max_leben * Zombie.GLIED_LEBEN * 0.6, &"glied", _glied_ort(s, "arm_o", "R"), Vector3.FORWARD)
	pruefe(s.glieder_ab == ["arm_R"], "Schrot aus der Nähe reißt den Arm sofort ab")
	pruefe(_glied_zone(s, "arm_u", "R").get_meta("nummer") in s._figur.ab, "mit dem Oberarm geht der Unterarm")
	fern.treffer(fern.max_leben * Zombie.GLIED_LEBEN * 0.6, &"glied", _glied_ort(fern, "arm_o", "R"), Vector3.FORWARD)
	pruefe(fern.glieder_ab.is_empty(), "aus der Ferne nicht")
	s.treffer(1000.0, &"koerper", s.global_position, Vector3.FORWARD)
	await process_frame
	await process_frame
	pruefe(not s._figur.visible and s._zerrissen, "tödliche Schrotladung zerreißt ihn sofort")
	Waffe.schiesst = null
	pruefe(Blockfigur.brocken() <= Blockfigur.MAX_BROCKEN, "Obergrenze der Brocken hält (%d)" % Blockfigur.brocken())
	sp.waffe = waffe_vorher
	flinte.free()
	fern.zurueckziehen()
	# 7) das Reaktorwesen bleibt ganz
	var boss := _spezial(raum, sp, "", Vector3(6, 0.05, 0))
	boss.spezial = Reaktorwesen.SORTE
	await physics_frame
	boss.treffer(boss.max_leben * 0.9, &"glied", _glied_ort(boss, "bein_u", "L"), Vector3.FORWARD)
	pruefe(boss.glieder_ab.is_empty() and not boss.kriecht, "dem Reaktorwesen schießt man nichts ab")
	boss.zurueckziehen()
	await warte(0.3)


## Koop-Vorbereitung: Zombies wählen ihr Ziel unter mehreren Spielern. Allein bleibt alles beim Alten.
## Spielwirkung der Resonanzen (magie/): Sog und Kollaps, Lähmung, springendes Echo, Kristallkette, Seelenlichter,
## Zeitschuld. Zombies laufen hier nicht selbst (_spezial), damit nur die Resonanz sie bewegt.
func teste_resonanzen_im_testraum() -> void:
	if current_scene:
		current_scene.queue_free()
	for i in 3:
		await process_frame
	var raum := _testraum()
	root.add_child(raum)
	current_scene = raum
	for i in 6:
		await physics_frame
	var sp: Spieler = raum.get_node("Spieler")
	sp.set_process(false)
	_spieler_hin(sp, Vector3(0, 0.05, 8), 1.0, false)
	var lila := Resonanz.farbe_von("singularitaet")
	# 1) Singularität: zieht zusammen, hinter der Wand nicht; Kollaps schadet und schleudert weg
	var links := _spezial(raum, sp, "", Vector3(-3.5, 0.05, -2.5))
	var rechts := _spezial(raum, sp, "", Vector3(3.0, 0.05, -1.5))
	var hinten := _spezial(raum, sp, "", Vector3(0, 0.05, 2.5))   # hinter der Wand (z = 0)
	for z in [links, rechts, hinten]:
		z.leben = 1.0e6
	var w := Resonanz.singularitaet(Resonanz.STUFEN)
	w.stufe = Resonanz.STUFEN
	w.toechter = 0   # Tochterlöcher prüft teste_resonanz_stufe_zwei, hier würden sie die Geschleuderten wieder fangen
	var loch := Wirkung.singularitaet(raum, Vector3(0, 0.7, -2.0), w, 40.0, lila)
	await warte(1.2)
	var mitte := Vector2(0, -2.0)
	pruefe(Vector2(links.global_position.x, links.global_position.z).distance_to(mitte) < 1.3
		and Vector2(rechts.global_position.x, rechts.global_position.z).distance_to(mitte) < 1.3,
		"Singularität zieht die Zombies zusammen (%.1f / %.1f m)" % [Vector2(links.global_position.x, links.global_position.z).distance_to(mitte),
		Vector2(rechts.global_position.x, rechts.global_position.z).distance_to(mitte)])
	pruefe(links._festgenietet > 0.0 and loch.gefangen.size() == 2, "Gefangene im Loch laufen und schlagen nicht")
	nahe_genug(hinten.global_position.z, 2.5, "hinter der Wand zieht das Loch nicht")
	pruefe(links.leben < 1.0e6, "der Kern zerreibt")
	var vorher := links.leben
	await warte(float(w.dauer))
	pruefe(not is_instance_valid(loch) or loch.is_queued_for_deletion(), "das Loch fällt am Ende in sich zusammen")
	pruefe(vorher - links.leben >= 40.0 * float(w.kollaps) * 0.6, "der Kollaps schadet (%.0f)" % (vorher - links.leben))
	pruefe(links._stoss.length() > 1.0 and hinten._stoss.length() < 0.1, "die Druckwelle schleudert die Gefangenen weg")
	for z in [links, rechts, hinten]:
		z.queue_free()
	# Hunger: ein Kill im Kern verlängert das Loch
	var futter := _spezial(raum, sp, "", Vector3(0, 0.05, -4.0))
	futter.leben = 1.0
	loch = Wirkung.singularitaet(raum, Vector3(0, 0.7, -4.0), w, 40.0, lila)
	await warte(0.5)
	pruefe(loch.kills == 1 and loch.rest > float(w.dauer) - 0.5, "ein Kill im Loch verlängert es")
	loch.queue_free()
	if is_instance_valid(futter):
		futter.queue_free()
	# 2) Überspannung: der Bogen lähmt
	var quelle := _spezial(raum, sp, "", Vector3(-2, 0.05, -3))
	var nachbar := _spezial(raum, sp, "", Vector3(-0.5, 0.05, -3.5))
	for z in [quelle, nachbar]:
		z.leben = 1.0e6
	var u := Resonanz.ueberspannung(2)
	u.stufe = 2
	Wirkung.ueberspannung(raum, quelle, u, 40.0, Resonanz.farbe_von("ueberspannung"))
	pruefe(quelle._festgenietet > 0.0 and nachbar._festgenietet > 0.0 and nachbar.leben < 1.0e6, "Überspannung: der Bogen trifft und lähmt")
	# 3) Echo: ist das Ziel tot, springt der Geisterschuss zum Nächsten
	if sp.waffe == null:
		sp.arsenal.geben(Arsenal.daten("dienstpistole"), false)
		await warte_bis(func(): return sp.waffe != null, 2.0)
	var w_sp := sp.waffe
	pruefe(w_sp != null, "Spieler hat eine Waffe")
	if w_sp:
		w_sp.resonanz_setzen("echo", 1)
		var opfer := _spezial(raum, sp, "", Vector3(-1.5, 0.05, -5.5))
		var leben_vorher := nachbar.leben + quelle.leben
		opfer.leben = 1.0
		var punkt := opfer.global_position + Vector3(0, 1, 0)
		var tot := opfer.treffer(10.0, &"koerper", punkt, Vector3.FORWARD)
		Wirkung.ausloesen(w_sp, opfer, 50.0, &"koerper", punkt, Vector3.FORWARD, tot)
		await warte(Resonanz.echo(1).verzug + 0.2)
		pruefe(nachbar.leben + quelle.leben < leben_vorher, "Echo springt vom Toten zum nächsten Zombie")
		w_sp.resonanz_setzen("", 0)
	for z in [quelle, nachbar]:
		z.queue_free()
	# 4) Kristallsaat: bremst, ein Kill sprengt den Kristall sofort, Splitter säen weiter
	Wirkung.immer = true
	var k := Resonanz.kristallsaat(Resonanz.STUFEN)
	k.stufe = Resonanz.STUFEN
	k.dornen_radius = 0.0   # das Dornenfeld (Stufe II) bremst sonst weiter
	var wirt := _spezial(raum, sp, "", Vector3(2, 0.05, -3))
	var nebenan := _spezial(raum, sp, "", Vector3(3, 0.05, -3.5))
	nebenan.leben = 1.0e6
	pruefe(Wirkung.kristall(raum, wirt, wirt.global_position + Vector3(0, 1.2, 0), k, 40.0, Resonanz.farbe_von("kristallsaat")),
		"Kristall gesät")
	pruefe(not Wirkung.kristall(raum, wirt, wirt.global_position + Vector3(0, 1.0, 0), k, 40.0, Color.GREEN), "ein Kristall je Zombie")
	nahe_genug(float(wirt.get_meta(Wirkung.ZEITLUPE_META, 1.0)), float(k.bremse), "der Kristall bremst den Träger")
	wirt.treffer(1.0e4, &"koerper", wirt.global_position + Vector3(0, 1, 0), Vector3.FORWARD)
	await process_frame
	await process_frame
	pruefe(nebenan.leben < 1.0e6, "Kill sprengt den Kristall sofort, die Splitter treffen")
	pruefe(nebenan.has_meta(Wirkung.KRISTALL_META), "Splitter säen einen neuen Kristall")
	Wirkung.immer = false
	await warte(float(k.zeit) + 0.3)
	pruefe(not nebenan.has_meta(Wirkung.KRISTALL_META) and not nebenan.has_meta(Wirkung.ZEITLUPE_META), "nach dem Platzen wieder frei und schnell")
	nebenan.queue_free()
	# 5) Seelenfaden: Kills rufen Seelenlichter, die sich auf nahe Zombies stürzen
	var s := Resonanz.seelenfaden(2)
	s.stufe = 2
	for i in 4:
		Seelenlicht.rufen(raum, sp.global_position + Vector3(0, 1, -3), sp, s, 40.0, Resonanz.farbe_von("seelenfaden"))
	await process_frame
	pruefe(Seelenlicht.von(sp).size() == int(s.lichter), "höchstens %d Seelenlichter" % int(s.lichter))
	var naher := _spezial(raum, sp, "", sp.global_position + Vector3(2.5, 0, -1))
	naher.leben = 1.0e6
	await warte(0.8)
	pruefe(naher.leben < 1.0e6 and Seelenlicht.von(sp).size() < int(s.lichter), "ein Seelenlicht stürzt sich auf den nahen Zombie")
	naher.queue_free()
	_resonanzen_abraeumen()
	# 6) Zeitriss: Schaden in der Blase kommt als Zeitschuld noch einmal
	var zr := Resonanz.zeitriss(Resonanz.STUFEN)
	zr.stufe = Resonanz.STUFEN
	zr.dauer = 0.8
	var schuldner := _spezial(raum, sp, "", Vector3(-3, 0.05, -5))
	schuldner.leben = 1000.0
	var feld := Wirkung.zeitriss(raum, schuldner.global_position, zr, Resonanz.farbe_von("zeitriss"))
	await warte(0.3)
	schuldner.treffer(100.0, &"koerper", schuldner.global_position + Vector3(0, 1, 0), Vector3.FORWARD)
	nahe_genug(feld.offen(schuldner), 100.0, "die Blase merkt sich den Schaden")
	await warte(0.8)
	nahe_genug(schuldner.leben, 900.0 - 100.0 * float(zr.schuld), "beim Platzen wird die Zeitschuld ausgezahlt")
	schuldner.queue_free()


## Stufe II jeder Resonanz (magie/): Tochterlöcher, Kugelblitz, Geisterschütze, Dornenfeld, Seelennova, Stillstand.
func teste_resonanz_stufe_zwei() -> void:
	if current_scene:
		current_scene.queue_free()
	for i in 3:
		await process_frame
	var raum := _testraum()
	root.add_child(raum)
	current_scene = raum
	for i in 6:
		await physics_frame
	var sp: Spieler = raum.get_node("Spieler")
	sp.set_process(false)
	_spieler_hin(sp, Vector3(0, 0.05, 8), 1.0, false)
	# 1) Tochterlöcher: der Kollaps reißt kleine Löcher auf, die selbst keine Töchter haben
	var s1 := Resonanz.singularitaet(1)
	s1.stufe = 1
	s1.dauer = 0.4
	var einzeln := Wirkung.singularitaet(raum, Vector3(0, 0.7, -4.0), s1, 40.0, Resonanz.farbe_von("singularitaet")).get_instance_id()
	pruefe(await warte_bis(func(): return not is_instance_id_valid(einzeln), 2.0)
		and get_nodes_in_group(Wirkung.GRUPPE_DAUER).filter(func(n): return n is Sogloch).is_empty(), "Stufe I: das Loch kollabiert ohne Töchter")
	var s2 := Resonanz.singularitaet(2)
	s2.stufe = 2
	s2.dauer = 0.4
	var opfer := _spezial(raum, sp, "", Vector3(1.0, 0.05, -4.0))
	opfer.leben = 1.0e6
	Wirkung.singularitaet(raum, Vector3(0, 0.7, -4.0), s2, 40.0, Resonanz.farbe_von("singularitaet"))
	await warte(0.75)
	var toechter := get_nodes_in_group(Wirkung.GRUPPE_DAUER).filter(func(n): return n is Sogloch and n.ist_tochter())
	pruefe(toechter.size() == int(s2.toechter),
		"Stufe II: %d Tochterlöcher nach dem Kollaps (%d)" % [int(s2.toechter), toechter.size()])
	for t in toechter:
		pruefe(Vector2(t.global_position.x, t.global_position.z).distance_to(Vector2(0, -4.0)) > 1.5, "Tochterloch am Rand der Druckwelle")
	await warte(float(s2.tochter_dauer) + 0.8)
	pruefe(get_nodes_in_group(Wirkung.GRUPPE_DAUER).filter(func(n): return n is Sogloch).is_empty(), "Töchter kollabieren ohne neue Töchter")
	opfer.queue_free()
	# 2) Kugelblitz: die Entladung lässt eine Kugel zurück, die treibt und einschlägt
	if sp.waffe == null:
		sp.arsenal.geben(Arsenal.daten("dienstpistole"), false)
		await warte_bis(func(): return sp.waffe != null, 2.0)
	var w := sp.waffe
	pruefe(w != null, "Spieler hat eine Waffe")
	if w == null:
		return
	var ziel := _spezial(raum, sp, "", Vector3(2.0, 0.05, -3.0))
	ziel.leben = 1.0e6
	w.resonanz_setzen("ueberspannung", 1)
	for i in int(Resonanz.ueberspannung(1).ladung):
		Wirkung.ausloesen(w, ziel, 1.0, &"koerper", ziel.global_position + Vector3(0, 1, 0), Vector3.FORWARD, false)
	pruefe(get_nodes_in_group(Kugelblitz.GRUPPE).is_empty(), "Stufe I: Entladung ohne Kugelblitz")
	w.resonanz_setzen("ueberspannung", 2)
	ziel.set_meta(Wirkung.LADUNG_META, 0)
	for i in int(Resonanz.ueberspannung(2).ladung):
		Wirkung.ausloesen(w, ziel, 1.0, &"koerper", ziel.global_position + Vector3(0, 1, 0), Vector3.FORWARD, false)
	pruefe(get_nodes_in_group(Kugelblitz.GRUPPE).size() == 1, "Stufe II: die Entladung lässt einen Kugelblitz zurück")
	var vorher := ziel.leben
	await warte(0.6)
	pruefe(ziel.leben < vorher, "der Kugelblitz schlägt in den Zombie ein (%.0f)" % (vorher - ziel.leben))
	var u2 := Resonanz.ueberspannung(2)
	for i in Kugelblitz.HOECHSTENS + 1:
		Kugelblitz.rufen(raum, Vector3(-2.0, 1.3, -3.0), u2, 40.0, Color.CYAN)
	pruefe(get_nodes_in_group(Kugelblitz.GRUPPE).size() == Kugelblitz.HOECHSTENS, "höchstens %d Kugelblitze" % Kugelblitz.HOECHSTENS)
	_resonanzen_abraeumen()
	await process_frame
	# 3) Geisterschütze: auf Stufe II schwebt ein Geisterbild neben der Waffe und rächt jeden Kill
	w.resonanz_setzen("echo", 1)
	pruefe(w._optik != null and w._optik._schuetze == null, "Echo I: kein Geisterschütze")
	w.resonanz_setzen("echo", 2)
	pruefe(w._optik != null and w._optik._schuetze != null, "Echo II: Geisterschütze an der Waffe")
	var beute := _spezial(raum, sp, "", Vector3(-1.5, 0.05, -5.5))
	beute.leben = 1.0
	vorher = ziel.leben
	var punkt := beute.global_position + Vector3(0, 1, 0)
	var tot := beute.treffer(10.0, &"koerper", punkt, Vector3.FORWARD)
	Wirkung.ausloesen(w, beute, 0.0, &"koerper", punkt, Vector3.FORWARD, tot)   # 0 Schaden: es trifft nur die Rache
	await warte(0.5)
	pruefe(vorher - ziel.leben >= w.werte.schaden * float(Resonanz.echo(2).rache) * 0.8,
		"der Geisterschütze rächt den Kill am nächsten Zombie (%.0f)" % (vorher - ziel.leben))
	# 4) Dornenfeld: wo ein Kristall platzt, wachsen Dornen, die bremsen und stechen
	var k := Resonanz.kristallsaat(2)
	k.stufe = 2
	k.saat = 0.0
	var wirt := _spezial(raum, sp, "", Vector3(2.0, 0.05, -6.0))
	var daneben := _spezial(raum, sp, "", Vector3(2.8, 0.05, -6.0))
	daneben.leben = 1.0e6
	Wirkung.kristall(raum, wirt, wirt.global_position + Vector3(0, 1.2, 0), k, 40.0, Resonanz.farbe_von("kristallsaat"))
	wirt.treffer(1.0e4, &"koerper", wirt.global_position + Vector3(0, 1, 0), Vector3.FORWARD)
	await process_frame
	await process_frame
	var felder := get_nodes_in_group(Dornenfeld.GRUPPE)
	pruefe(felder.size() == 1, "Stufe II: der geplatzte Kristall lässt ein Dornenfeld wachsen")
	if felder.size() == 1:
		pruefe(absf((felder[0] as Node3D).global_position.y) < 0.1, "die Dornen stehen auf dem Boden")
	await physics_frame
	await physics_frame
	vorher = daneben.leben
	pruefe(float(daneben.get_meta(Wirkung.ZEITLUPE_META, 1.0)) <= float(k.dornen_bremse) + 0.01, "das Dornenfeld bremst")
	await warte(Dornenfeld.TAKT + 0.1)
	pruefe(daneben.leben < vorher, "das Dornenfeld sticht")
	await warte(float(k.dornen_dauer))
	pruefe(get_nodes_in_group(Dornenfeld.GRUPPE).is_empty() and not daneben.has_meta(Wirkung.ZEITLUPE_META), "die Dornen ziehen sich zurück")
	daneben.queue_free()
	# 5) Seelennova: fällt das Leben tief, stürzen die Lichter in den Spieler, heilen ihn und werfen Zombies weg
	var sl := Resonanz.seelenfaden(2)
	sl.stufe = 2
	var nah := _spezial(raum, sp, "", sp.global_position + Vector3(3.0, 0, -1.0))
	nah.leben = 1.0e6
	for i in int(sl.lichter):
		Seelenlicht.rufen(raum, sp.global_position + Vector3(0, 1, -1), sp, sl, 40.0, Resonanz.farbe_von("seelenfaden"))
	sp.gesundheit.wert = sp.gesundheit.maximum * 0.2
	var leben_sp := sp.gesundheit.wert
	await physics_frame
	await physics_frame
	pruefe(sp.gesundheit.wert >= leben_sp + float(sl.nova_heilung) * float(sl.lichter) * 0.9, "die Nova heilt je Licht")
	pruefe(nah.leben < 1.0e6 and nah._stoss.length() > 1.0, "die Nova trifft und wirft den Zombie weg")
	pruefe(not Seelenlicht.nova_bereit(sp), "danach braucht die Nova eine Pause")
	sp.gesundheit.wert = sp.gesundheit.maximum
	sp.remove_meta(Seelenlicht.NOVA_META)
	nah.queue_free()
	_resonanzen_abraeumen()
	# 6) Stillstand: in der Blase steht die Zeit erst ganz still, dann taut alles auf
	var zr := Resonanz.zeitriss(2)
	zr.stufe = 2
	var steif := _spezial(raum, sp, "", Vector3(-3.0, 0.05, -5.0))
	steif.leben = 1.0e6
	var feld := Wirkung.zeitriss(raum, steif.global_position, zr, Resonanz.farbe_von("zeitriss"))
	await warte(0.4)
	pruefe(feld._eingefroren.has(steif.get_instance_id()) and steif._festgenietet > 0.0, "Stillstand: der Zombie ist festgenagelt")
	pruefe(steif._anim == null or steif._anim.speed_scale == 0.0, "Stillstand: die Animation steht")
	await warte(float(zr.stillstand))
	pruefe(feld.eingefroren() == 0 and (steif._anim == null or steif._anim.speed_scale == 1.0), "nach dem Stillstand taut er auf")
	pruefe(float(steif.get_meta(Wirkung.ZEITLUPE_META, 1.0)) < 0.5, "danach läuft die Zeitlupe weiter")
	var z1 := Resonanz.zeitriss(1)
	z1.stufe = 1
	var feld1 := Wirkung.zeitriss(raum, Vector3(3.0, 0.05, -5.0), z1, Color.GOLD)
	pruefe(feld1.stillstand == 0.0, "Stufe I: kein Stillstand")
	feld.queue_free()
	feld1.queue_free()
	steif.queue_free()
	ziel.queue_free()
	w.resonanz_setzen("", 0)
	_resonanzen_abraeumen()
	await process_frame


## Stufe X jeder Resonanz (Resonanz.KRONE): Schwarzer Stern, Gewitter, Geisterchor, Kristallwald, Seelensturm, Zeitbruch.
## Einzeln: … -- nur=resonanz_krone
func teste_resonanz_krone() -> void:
	if current_scene:
		current_scene.queue_free()
	for i in 3:
		await process_frame
	var raum := _testraum()
	root.add_child(raum)
	current_scene = raum
	for i in 6:
		await physics_frame
	var sp: Spieler = raum.get_node("Spieler")
	sp.set_process(false)
	_spieler_hin(sp, Vector3(0, 0.05, 8), 1.0, false)
	if sp.waffe == null:
		sp.arsenal.geben(Arsenal.daten("dienstpistole"), false)
		await warte_bis(func(): return sp.waffe != null, 2.0)
	var w := sp.waffe
	pruefe(w != null, "Krone: Spieler hat eine Waffe")
	if w == null:
		return
	# 1) Schwarzer Stern: die Töchter reißen selbst noch Löcher auf
	var s := Resonanz.werte("singularitaet", 10)
	s.dauer = 0.4
	s.tochter_dauer = 0.6
	var zahl := 0
	Wirkung.singularitaet(raum, Vector3(0, 0.7, -5.0), s, 40.0, Resonanz.farbe_von("singularitaet"))
	await warte(0.8)
	pruefe(get_nodes_in_group(Wirkung.GRUPPE_DAUER).filter(func(n): return n is Sogloch and n.ist_tochter()).size() == int(s.toechter),
		"Schwarzer Stern: %d Tochterlöcher" % int(s.toechter))
	await warte(0.75)
	zahl = get_nodes_in_group(Wirkung.GRUPPE_DAUER).filter(func(n): return n is Sogloch and n.ist_tochter()).size()
	pruefe(zahl >= 1, "Schwarzer Stern: die Töchter reißen Enkel auf (%d)" % zahl)
	await warte(1.2)
	pruefe(get_nodes_in_group(Wirkung.GRUPPE_DAUER).filter(func(n): return n is Sogloch).is_empty(), "die Kaskade endet")
	# 2) Gewitter: jede Entladung ruft Blitzschläge von oben
	var ziel := _spezial(raum, sp, "", Vector3(2.0, 0.05, -3.0))
	ziel.leben = 1.0e6
	var nachbar := _spezial(raum, sp, "", Vector3(3.5, 0.05, -3.5))
	nachbar.leben = 1.0e6
	w.stufe_setzen("ueberspannung", 10)
	pruefe(w.resonanz_grad() == 10, "Waffe auf Stufe X hat Grad 10")
	var u := Resonanz.werte("ueberspannung", 10)
	var vorher := nachbar.leben
	for i in int(u.ladung):
		Wirkung.ausloesen(w, ziel, 1.0, &"koerper", ziel.global_position + Vector3(0, 1, 0), Vector3.FORWARD, false)
	await warte(0.3)
	pruefe(vorher - nachbar.leben >= w.werte.schaden * float(u.schlag_schaden) * 0.9, "Gewitter: der Blitzschlag trifft auch den Nachbarn (%.0f)" % (vorher - nachbar.leben))
	_resonanzen_abraeumen()
	nachbar.queue_free()
	await process_frame
	# 3) Geisterchor: ein tötendes Echo hallt zum Nächsten weiter
	w.stufe_setzen("echo", 10)
	var erste := _spezial(raum, sp, "", Vector3(-1.5, 0.05, -5.5))
	erste.leben = 1.0
	var zweite := _spezial(raum, sp, "", Vector3(-3.0, 0.05, -5.5))
	zweite.leben = 1.0
	vorher = ziel.leben
	Wirkung.echo(raum, w, erste, 50.0, &"koerper", Vector3.FORWARD, 0.05, Color.WHITE, 10, 10.0, 0.0, 3)
	await warte(0.6)
	pruefe(erste.ist_tot() and zweite.ist_tot(), "Geisterchor: das Echo tötet und hallt zum Nächsten weiter")
	pruefe(ziel.leben < vorher, "Geisterchor: und noch weiter (%.0f)" % (vorher - ziel.leben))
	# 4) Kristallwald: das Dornenfeld birst am Ende
	var k := Resonanz.werte("kristallsaat", 10)
	k.saat = 0.0
	k.dornen_dauer = 0.6
	var wirt := _spezial(raum, sp, "", Vector3(2.0, 0.05, -6.0))
	var daneben := _spezial(raum, sp, "", Vector3(2.8, 0.05, -6.0))
	daneben.leben = 1.0e6
	Wirkung.kristall(raum, wirt, wirt.global_position + Vector3(0, 1.2, 0), k, 40.0, Resonanz.farbe_von("kristallsaat"))
	wirt.treffer(1.0e4, &"koerper", wirt.global_position + Vector3(0, 1, 0), Vector3.FORWARD)
	await warte(0.3)
	vorher = daneben.leben
	await warte(float(k.dornen_dauer))
	pruefe(vorher - daneben.leben >= 40.0 * float(k.berst_schaden) * 0.9, "Kristallwald: die Dornen bersten (%.0f)" % (vorher - daneben.leben))
	pruefe(get_nodes_in_group(Dornenfeld.GRUPPE).is_empty(), "nach dem Bersten ist das Feld weg")
	daneben.queue_free()
	# 5) Seelensturm: ein Licht stürzt sich mehrmals
	var sl := Resonanz.werte("seelenfaden", 10)
	var licht := Seelenlicht.rufen(raum, sp.global_position + Vector3(0, 1, -1), sp, sl, 40.0, Resonanz.farbe_von("seelenfaden"))
	var nah := _spezial(raum, sp, "", sp.global_position + Vector3(2.0, 0, -1.0))
	nah.leben = 1.0e6
	var licht_id := licht.get_instance_id()
	pruefe(await warte_bis(func(): return is_instance_id_valid(licht_id) and (instance_from_id(licht_id) as Seelenlicht)._stuerze >= 1, 3.0),
		"Seelensturm: das Licht stürzt sich")
	pruefe(is_instance_id_valid(licht_id), "Seelensturm: … und kehrt danach zurück")
	pruefe(await warte_bis(func(): return not is_instance_id_valid(licht_id), 4.0), "Seelensturm: nach dem letzten Sturz verglüht es")
	nah.queue_free()
	_resonanzen_abraeumen()
	# 6) Zeitbruch: die Blase zerspringt und zahlt die Schuld ein zweites Mal
	var zr := Resonanz.werte("zeitriss", 10)
	zr.dauer = 0.5
	zr.stillstand = 0.0
	var schuldner := _spezial(raum, sp, "", Vector3(-3.0, 0.05, -5.0))
	schuldner.leben = 1.0e6
	var feld := Wirkung.zeitriss(raum, schuldner.global_position, zr, Resonanz.farbe_von("zeitriss"))
	await warte(0.25)
	schuldner.treffer(100.0, &"koerper", schuldner.global_position + Vector3(0, 1, 0), Vector3.FORWARD)
	vorher = schuldner.leben
	await warte(0.4 + float(zr.bruch) + 0.3)
	pruefe(not is_instance_valid(feld), "die Blase ist geplatzt")
	pruefe(vorher - schuldner.leben >= 100.0 * (float(zr.schuld) + float(zr.bruch_anteil)) * 0.95,
		"Zeitbruch: die Schuld wird zweimal gezahlt (%.0f)" % (vorher - schuldner.leben))
	schuldner.queue_free()
	ziel.queue_free()
	w.resonanz_setzen("", 0)
	_resonanzen_abraeumen()
	await process_frame


func _resonanzen_abraeumen() -> void:
	for n in get_nodes_in_group(Wirkung.GRUPPE_DAUER):
		n.queue_free()


func teste_zielwahl_im_testraum() -> void:
	if current_scene:
		current_scene.queue_free()
	for i in 3:
		await process_frame
	var raum := _testraum()
	root.add_child(raum)
	current_scene = raum
	for i in 6:
		await physics_frame
	var sp: Spieler = raum.get_node("Spieler")
	sp.set_process(false)
	_spieler_hin(sp, Vector3(-8, 0.05, 8), 1.0, false)
	# allein: die Zielwahl ändert nichts
	var z := _spezial(raum, sp, "", Vector3(6, 0.05, 6))
	z.ziel_waehlen()
	pruefe(z.ziel == sp and z.ziele.is_empty(), "ein Spieler: das Ziel bleibt")
	# zweiter Spieler steht näher: über die Gruppe gefunden
	var zweiter := Spieler.new()
	zweiter.name = "Spieler2"
	zweiter.position = Vector3(8, 0.05, 8)
	raum.add_child(zweiter)
	zweiter.set_process(false)
	for i in 3:
		await physics_frame
	zweiter.kamera.current = false
	sp.add_to_group(Zielwahl.GRUPPE)
	zweiter.add_to_group(Zielwahl.GRUPPE)
	z.ziel_waehlen()
	pruefe(z.ziel == zweiter, "zwei Spieler: er nimmt den näheren")
	pruefe(not _jagt(z) and z.aufmerksamkeit == 0.0, "beim Suchen muss er das neue Ziel erst selbst bemerken")
	# auf der Jagd bleibt er dran, solange der andere nicht deutlich näher ist
	z.entdecken(false)
	_spieler_hin(sp, Vector3(1.0, 0.05, 6), 1.0, false)   # 5 m, das Ziel steht in 2,8 m
	z.ziel_waehlen()
	pruefe(z.ziel == zweiter and _jagt(z), "auf der Jagd bleibt er an seinem Ziel")
	_spieler_hin(sp, Vector3(5.2, 0.05, 6), 1.0, false)
	z.ziel_waehlen()
	pruefe(z.ziel == sp and _jagt(z) and z.spur.distance_to(sp.global_position) < 0.1, "läuft ihm einer vor die Füße, jagt er den")
	# stirbt das Ziel, nimmt er den anderen; sind alle tot, bleibt er beim Toten
	sp.tot = true
	z.ziel_waehlen()
	pruefe(z.ziel == zweiter, "das Ziel ist tot: er jagt den anderen")
	zweiter.tot = true
	z.ziel_waehlen()
	pruefe(z.ziel == zweiter, "alle tot: er bleibt bei seinem Ziel")
	sp.tot = false
	zweiter.tot = false
	# feste Liste aus einrichten geht vor der Gruppe
	var fest := Zombie.new().einrichten({"sorte": ZombieKoerper.VARIANTEN[0], "ziel": sp, "ziele": [sp], "schaden": 0.0})
	raum.add_child(fest)
	fest.global_position = Vector3(8, 0.05, 6)
	fest._aufgetaucht()
	fest.set_physics_process(false)
	fest.ziel_waehlen()
	pruefe(fest.ziel == sp and fest.ziele.size() == 1, "mit eigener Liste zählt nur die Liste")
	# im Lauf: der Takt wählt von selbst
	_spieler_hin(sp, Vector3(-8, 0.05, 8), 1.0, false)   # sein Ziel steht weit weg, der zweite Spieler nah
	var lauf := _spezial(raum, sp, "", Vector3(7, 0.05, 5))
	lauf.set_physics_process(true)
	pruefe(await warte_bis(func(): return lauf.ziel == zweiter, 3.0), "im Spiel wählt er sein Ziel von selbst")
	for k in [z, fest, lauf]:
		k.zurueckziehen()
	await warte(0.2)


# --- Englisch -------------------------------------------------------------------------------------

## Was auf Englisch noch deutsch aussieht: Umlaute, ß oder typisch deutsche Wörter.
const DEUTSCHE_WOERTER := ["und", "der", "die", "das", "mit", "für", "nicht", "noch", "jetzt", "Welle", "Punkte", "Schuss",
	"Waffe", "Waffen", "Zurück", "Stufe", "Leben", "schneller", "Lager", "Kernsplitter", "gesperrt", "geschafft", "frei",
	"kaufen", "nehmen", "Einstellungen", "Herausforderungen", "Schott", "Munition", "Rohrpost", "Strom", "Aus", "An"]


func _deutsch(text: String) -> bool:
	for zeichen in ["ä", "ö", "ü", "Ä", "Ö", "Ü", "ß"]:
		if text.contains(zeichen):
			return true
	var woerter := RegEx.create_from_string("[A-Za-z]+").search_all(text).map(func(m: RegExMatch): return m.get_string())
	for w: String in DEUTSCHE_WOERTER:
		if w in woerter:
			return true
	return false


## Alle sichtbaren Texte unter einem Knoten (Labels, Knöpfe, Schilder in 3D) so, wie sie angezeigt werden.
func _reste(wurzel: Node) -> PackedStringArray:
	var reste := PackedStringArray()
	for n in wurzel.find_children("*", "", true, false):
		var text := ""
		if n is Label or n is Button or n is Label3D:
			text = n.atr(String(n.get("text")))
		if text != "" and _deutsch(text):
			reste.append(text.replace("\n", " / "))
	return reste


func teste_englisch() -> void:
	var stand := Einstellungen.stand()
	Steuerung.zum_menue()
	await warte_bis(func(): return current_scene is Hauptmenue and current_scene.is_node_ready(), 10.0)
	var m := current_scene as Hauptmenue
	pruefe(m != null and m.sprach_knoepfe.size() == 2, "Hauptmenü bietet Deutsch und English")
	if m == null:
		return
	(m.sprach_knoepfe.en as Button).pressed.emit()
	await process_frame
	pruefe(Sprache.aktuell == "en" and TranslationServer.get_locale() == "en", "Klick auf English stellt um")
	pruefe(m.eintraege[0].find_children("*", "Label", true, false).any(func(l: Label): return l.atr(l.text) == "Miners' Colony") and m.eintraege[1].find_children("*", "Label", true, false).any(func(l: Label): return l.atr(l.text) == "Bunker Classic"),
		"Menüeinträge auf Englisch")
	await _menue_passt(m, "Englisch")
	pruefe(m.startwahl.atr(m.startwahl.text) == "Service Pistol" or Steuerung.startwaffe != Arsenal.START, "Startwaffe heißt auf Englisch")
	var reste := _reste(m)
	pruefe(reste.is_empty(), "Hauptmenü ganz auf Englisch (%s)" % [reste])
	# jede Seite des Menüs
	for oeffnen: Callable in [m.einstellungen_oeffnen, m.bestwerte_oeffnen, m.raumbuch_oeffnen, m.editor_oeffnen]:
		var seite: Node = oeffnen.call()
		await process_frame
		await process_frame
		var s: Node = seite if seite else m.editor
		reste = _reste(s)
		pruefe(reste.is_empty(), "%s auf Englisch (%s)" % [s.get_class() if s.get_script() == null else s.get_script().get_global_name(), reste])
		s.queue_free()
		await process_frame
	m.editor = null
	var einst := m.einstellungen_oeffnen()
	await process_frame
	var tasten := einst.tasten_oeffnen()
	await process_frame
	reste = _reste(tasten)
	pruefe(reste.is_empty() and (tasten.knoepfe.springen[0] as Button).text == "Space", "Tastenbelegung auf Englisch (%s)" % [reste])
	einst.schliessen()
	await process_frame
	var skills := Skillmenue.new()
	skills.menue = m
	m.add_child(skills)
	await process_frame
	skills._waehlen("abpraller")
	reste = _reste(skills)
	pruefe(reste.is_empty(), "Skilltree auf Englisch (%s)" % [reste])
	skills.queue_free()
	# Bunker: HUD, Kaufhinweise, Schilder an den Wänden, Pause und Endbild
	Steuerung.modus = Steuerung.WELLEN
	Steuerung.wechseln(Steuerung.BUNKER)
	await warte_bis(func(): return current_scene is Bunker and current_scene.is_node_ready(), 20.0)
	var b := current_scene as Bunker
	pruefe(b != null, "Bunker lädt auf Englisch")
	if b:
		b.regie.set_physics_process(false)
		await process_frame
		reste = _reste(b)
		pruefe(reste.is_empty(), "Bunker und HUD auf Englisch (%s)" % [reste])
		var kauf_reste := PackedStringArray()
		for k: Kaufpunkt in get_nodes_in_group(Kaufpunkt.GRUPPE):
			k.vorbereiten(b.spieler)
			var zeile := "%s %s" % [b.hud.tr(k.text), b.hud.tr(k.hindernis(b.spieler))]
			if _deutsch(zeile):
				kauf_reste.append(zeile)
		pruefe(kauf_reste.is_empty(), "Kaufhinweise auf Englisch (%s)" % [kauf_reste])
		b.hud.ansage(b.hud.tr("Welle %d") % 4)
		pruefe(b.hud._ansage.text == "Wave 4", "Ansage auf Englisch (%s)" % b.hud._ansage.text)
		pruefe(not _deutsch(b.hud._lage()), "Lage im Pausenmenü auf Englisch (%s)" % b.hud._lage())
		b.regie.partie_vorbei.emit(b.regie.statistik)
		await process_frame
		pruefe(not _deutsch(b.hud._ende_text.text + b.hud._ende_titel.atr(b.hud._ende_titel.text)), "Endbild auf Englisch (%s)" % b.hud._ende_text.text)
	Sprache.setze("de")
	Einstellungen.zurueck(stand)
	Steuerung._speichern()



func teste_klub(b: Bunker) -> void:
	var k := b.klub
	var sp := b.spieler
	k.los.seed = 9
	var vorher := root.size
	var ort := sp.position
	root.size = Vector2i(1280,720)
	b.schicht.kristalle = 5
	var markt := b.nebenraeume._ziel("markt")
	var bude := markt+Vector3(Boersenbau.BUDEN_X,0,float(Boersenbau.BUDEN[1][1]))
	await _am_tisch(b,bude+Vector3(-1.9,0,0),b.nebenraeume.tresen.global_position,b.nebenraeume.tresen)
	pruefe(k.feld.visible and k.besucht, "Bajo begrüßt den Spieler")
	await _klub_klick(b,"Tauschtisch")
	var preis := k.angebot
	await _klub_klick(b,"Feilschen")
	pruefe(k.angebot > preis, "einmal feilschen")
	var punkte := b.konto.stand
	await _klub_klick(b,"Annehmen")
	pruefe(b.schicht.kristalle == 3 and k.ruf == 1 and b.konto.stand == punkte+preis+125, "Tausch und Ruf")
	var kasse := b.konto.stand
	b.konto.stand = 9500
	k._bestellen()
	pruefe(b.konto.stand == 0 and b.nebenraeume.boerse.werk.gewechselt == 4, "die Rohrpost kostet den Kurs der Wechselstube und zählt dort mit")
	b.konto.stand = kasse
	b.nebenraeume.boerse.werk.gewechselt = 0
	k._welle(b.regie.welle)
	pruefe(k.post == null, "noch keine Lieferung")
	k._welle(b.regie.welle+1)
	pruefe(k.post.benutzen(sp) and b.schicht.kristalle == 7, "Lieferung in der nächsten Welle")
	k._annehmen(0)
	k._kill(null,&"")
	pruefe(k.stand == 0, "Markt zählt nicht zur Brecherhalle")
	k.auftrag = -1
	root.size = Vector2i(800,450)
	b.nebenraeume.boerse.saal.tuer.oeffnen(true)
	k.betreten(sp,"casino")   # Bajos Blackjack-Menü (auch am geheimen Tisch der Chefetage); den echten Tisch prüft teste_blackjack
	punkte = b.konto.stand
	b.schicht.kristalle = 12
	await _klub_klick(b,"Blackjack")
	pruefe(k.hand.size()==2 and k.stapel.size()==48 and b.konto.stand==punkte and b.schicht.kristalle==12-Boerse.BLACKJACK_EINSATZ,"Blackjack gibt vier Karten, gesetzt wird in Kristallen")
	await _klub_klick(b,"Halten")
	pruefe(k.hand.is_empty(),"Blackjack rechnet ab")
	await _klub_klick(b,"Schließen")
	pruefe(not k.rahmen.visible,"Menü gibt Eingabe frei")
	await _klub_bilder(b)
	b.schicht.kristalle = 7
	root.size = vorher
	sp.position = ort
	var m: Stationsmaschine = b.anker.maschine_eisen
	pruefe(m.griff.benutzen(sp) and k.seite=="maschine","Handgriff am Fallhammer")
	k.griffe.beginnen(0)
	k._abbruch(1.0,Vector3.ZERO)
	pruefe(not k.feld.visible and b.schicht.kristalle==7,"Störung ohne Verlust")
	m.griff.benutzen(sp)
	k.griffe.beginnen(0)
	for t in [0.5,2.0,2.0]:
		k.griffe.tick(t)
		k.griffe.druecken()
	k.griffe.tick(1.51)
	pruefe(sp.waffe.haertung==3 and b.schicht.kristalle==6,"drei Schläge an der eigenen Waffe")


## Bajos Karten zeigen, was man gibt und bekommt (Fehlendes rot), Reiter und Casino auch auf Englisch.
func _klub_bilder(b: Bunker) -> void:
	var k := b.klub
	var sp := b.spieler
	b.schicht.kristalle = 1
	b.konto.stand += 2000
	k.betreten(sp,"bajo")
	var karten := k.liste.find_children("*","Button",true,false).filter(func(n: Button): return n.has_meta("titel"))
	pruefe(karten.size() == 4 and k.reiter.get_child_count() == 4 and k.boerse.get_child_count() == 4,"Bajo: vier Angebote, vier Reiter, Börse")
	var tausch: Button = karten[0]
	var muenzen := tausch.find_children("*","PanelContainer",true,false).filter(func(n: Control): return n.get_child_count() == 1 and n.get_child(0) is HBoxContainer)
	pruefe(muenzen.size() == 2,"Tauschtisch: eine Münze links, eine rechts (%d)" % muenzen.size())
	if muenzen.size() == 2:
		var rot := (muenzen[0] as PanelContainer).get_theme_stylebox("panel") as StyleBoxFlat
		pruefe(rot.border_color == preload("res://maps/bunker/markt/auslage.gd").FEHLT,"zu wenig Kristalle: Münze rot umrandet")
	b.schicht.kristalle = 6
	k.falsch = "blut"
	k.menue("waren")
	var siegel := k.liste.find_children("*","",true,false).filter(func(n: Node): return n.get("zahl") == "90")
	pruefe(siegel.size() == 1,"gefälschte Ware trägt das Siegel 90")
	k.falsch = ""
	Sprache.setze("en")
	for wo in ["bajo","waren","jobs","hinten","casino"]:
		k.ruf = 4
		k.menue(wo)
		await process_frame
		var reste := _reste(k)
		pruefe(reste.is_empty(),"Klub %s auf Englisch (%s)" % [wo,reste])
	for zug: Callable in [k._geben,k._halten,k._tausch]:
		zug.call()
		await process_frame
		var reste := _reste(k)
		pruefe(reste.is_empty(),"Klub nach %s auf Englisch (%s)" % [zug.get_method(),reste])
	Sprache.setze("de")
	var steine_alt: int = b.schicht.kristalle
	k.ruf = 0
	k.hinten_frei = false
	b.schicht.kristalle = Boerse.HINTERZIMMER - 1
	k.menue("bajo")
	k._hinten()
	pruefe(k.seite != "hinten" and not k.hinten_frei, "Hinterzimmer bleibt ohne acht Kristalle zu")
	b.schicht.kristalle = Boerse.HINTERZIMMER
	k._hinten()
	pruefe(k.seite == "hinten" and k.hinten_frei and b.schicht.kristalle == 0, "Hinterzimmer: einmalig acht Kristalle, Ruf spielt keine Rolle")
	k.menue("bajo")
	k._hinten()
	pruefe(k.seite == "hinten" and b.schicht.kristalle == 0, "danach ist der Eintritt frei")
	b.schicht.kristalle = steine_alt
	k.zu()


func _am_tisch(b: Bunker, ort: Vector3, ziel: Vector3, erwartet: Kaufpunkt) -> void:
	var sp := b.spieler
	sp.global_position = ort
	sp.velocity = Vector3.ZERO
	for i in 12:
		await process_frame
	sp.kamera.look_at(ziel)
	sp._kaufpunkt_suchen()
	pruefe(sp.kaufpunkt == erwartet and sp.kaufpunkt.benutzen(sp), "Anvisiert und geöffnet · "+erwartet.text)


func _klub_klick(b: Bunker, titel: String) -> void:
	for i in 5:
		await process_frame
	var k := b.klub
	var fenster := root.get_visible_rect()
	pruefe(fenster.encloses(k.feld.get_global_rect()),"Klub im Bild · "+titel)
	for knopf: Button in k.feld.find_children("*","Button",true,false):
		if knopf.is_visible_in_tree() and String(knopf.get_meta("titel",knopf.text)).begins_with(titel):
			var ort: Vector2 = knopf.get_global_rect().get_center()
			pruefe(fenster.has_point(ort),"Knopf im Bild · "+titel)
			for unten in [true,false]:
				var e := InputEventMouseButton.new()
				e.position = ort
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = unten
				root.push_input(e,true)
				await process_frame
			return
	pruefe(false,"Knopf fehlt · "+titel)


## Tiefe Börse (markt/boersenbau.gd): Die Buden öffnen ihre Seite im Klub, der Stuhl die Implantate, die Kopfgeld-Tafel
## startet die Jagd; die Tor-Uhr läuft nur in der Halle, wirft am Ende hinaus und hält das Tor bis zur nächsten Welle zu.
func teste_boerse(b: Bunker) -> void:
	var n := b.nebenraeume
	var bau := n.boerse
	var sp := b.spieler
	var k := b.klub
	var m := n._ziel("markt")
	pruefe((BunkerPlan.raum("markt").rechteck as Rect2).size.x > 24.0 and (BunkerPlan.raum("markt").rechteck as Rect2).size.y > 19.0, "die Börse ist eine Halle von 25 × 20 m")
	for kennung: String in ["waren", "jobs"]:
		var punkt: Kaufpunkt = bau.buden[kennung]
		await _am_tisch(b, punkt.global_position + Vector3(-1.6, -1.5, 0), punkt.global_position, punkt)
		pruefe(k.feld.visible and k.seite == kennung, "Bude öffnet die Seite „%s“" % kennung)
		k.zu()
	await _am_tisch(b, bau.stuhl.global_position + Vector3(-1.2, -1.25, 1.0), bau.stuhl.global_position, bau.stuhl)
	pruefe(k.feld.visible and k.seite == "stuhl", "der Stuhl öffnet die Implantate")
	k.zu()
	await teste_boersenwerk(b)
	sp.gesundheit.wert = sp.gesundheit.maximum * 0.5
	pruefe(bau.heilung.benutzen(sp) and sp.gesundheit.anteil() >= 1.0, "Medizin am Stuhl heilt voll")
	# Tor-Uhr
	var uhr := bau.uhr
	var laeuft := b.regie.laeuft
	b.regie.laeuft = true
	_spieler_hin(sp, n.rueckweg, 1.0, false)
	uhr.rest = 100.0
	await warte(0.4)
	pruefe(is_equal_approx(uhr.rest, 100.0), "die Uhr steht, solange niemand in der Halle ist")
	_spieler_hin(sp, m + Boersenbau.ANKUNFT, 1.0, false)
	await warte(1.0)
	pruefe(uhr.rest < 99.5 and uhr.rest > 98.0, "in der Halle läuft sie in Spielzeit (%.2f)" % uhr.rest)
	pruefe(not uhr.gesperrt() and uhr._anzeige.text == Boerse.uhrtext(uhr.rest), "Anzeige unter der Uhr")
	uhr.rest = 0.3
	pruefe(await warte_bis(func(): return sp.global_position.distance_to(n.rueckweg) < 1.0, 2.0), "abgelaufen: Bajo wirft hinaus zur Hängebank")
	pruefe(uhr.gesperrt() and n.einlass.hindernis(sp) != "", "das Tor bleibt zu (%s)" % n.einlass.hindernis(sp))
	uhr._welle(b.regie.welle + 1)
	uhr.zu_bis = b.regie.welle
	pruefe(not uhr.gesperrt() and is_equal_approx(uhr.rest, Boerse.TOR_ZEIT), "die nächste Welle zieht die Uhr neu auf")
	b.regie.laeuft = laeuft
	_spieler_hin(sp, m + Boersenbau.ANKUNFT, 1.0, false)
	await warte(0.2)


## Bajos Spielsaal (markt/spielsaal/): Die Tresortür sperrt, bis sie aufgeht; Grubenrad, Druckkessel und Schmuggelaufzug
## nehmen und zahlen Rohkristalle wie in Saalplan; die Geber schauen dem Spieler nach (Zahlen prüft test_logik).
func teste_spielsaal(b: Bunker) -> void:
	var n := b.nebenraeume
	var saal := n.boerse.saal
	var sp := b.spieler
	var tuer := saal.tuer
	pruefe(BunkerPlan.etage_von(BunkerPlan.raum("spielsaal").y) == 1 and BunkerPlan.bereich_von(saal.poker_mitte + Vector3.UP) == BunkerPlan.HAENGEBANK,
		"der Saal liegt auf der Zeche, im Bereich der Hängebank")
	pruefe(n._im_markt(saal.poker_mitte + Vector3.UP) and n._im_markt(tuer.global_position - tuer.global_basis.z * 1.0 + Vector3.UP),
		"Saal und Tresorgang zählen zur Börse (Tor-Uhr, Ausgänge)")
	pruefe(saal.geber.size() == 2 and saal.gaeste.size() == 2 and saal.sessel.size() == 4, "zwei Geber, zwei Stammgäste, vier Sessel")
	# Tresortür: zu sperrt sie, offen ist der Weg frei
	tuer.offen = false
	tuer.oeffnet = false
	tuer.griff.aktiv = true
	tuer._sperre.collision_layer = 1
	tuer.fluegel.rotation.y = 0.0
	await physics_frame
	var raum := b.get_world_3d().direct_space_state
	var von := tuer.global_position + tuer.global_basis.z * 1.5 + Vector3.UP
	var nach := tuer.global_position - tuer.global_basis.z * 1.5 + Vector3.UP
	pruefe(not raum.intersect_ray(PhysicsRayQueryParameters3D.create(von, nach, 1)).is_empty(), "die Tresortür sperrt den Gang")
	await _am_tisch(b, tuer.global_position + tuer.global_basis.z * 1.6, tuer.griff.global_position, tuer.griff)
	pruefe(await warte_bis(func(): return tuer.offen and absf(tuer.fluegel.rotation_degrees.y - Tresortuer.OFFEN) < 1.0, 5.0), "Handrad, Riegel, der Flügel schwenkt auf")
	await physics_frame
	pruefe(raum.intersect_ray(PhysicsRayQueryParameters3D.create(von, nach, 1)).is_empty(), "offen ist der Gang frei")
	# Grubenrad
	var rad := saal.rad
	b.schicht.kristalle = 30
	await _am_tisch(b, rad.global_position + rad.global_basis.z * 1.8, rad.mulden[0].global_position, rad.mulden[0])
	pruefe(int(rad.einsaetze.get("rot", 0)) == 1 and b.schicht.kristalle == 29, "die rote Mulde nimmt einen Kristall")
	rad.setzen("rot")
	rad.setzen("rot")
	rad.setzen("gruen")
	pruefe(rad.summe() == 4 and b.schicht.kristalle == 26 and rad._stapel["rot"].get_child_count() == 3, "Chips liegen auf den Mulden")
	rad.wurf_fest = 1.5 / Saalplan.RAD_FELDER
	rad.drehen()
	pruefe(rad.laeuft and rad.mulden[0].hindernis(sp) != "" and rad.anwerfen.hindernis(sp) != "", "solange das Rad läuft, setzt niemand")
	pruefe(await warte_bis(func(): return not rad.laeuft, Saalplan.RAD_DAUER + 2.0), "das Rad läuft aus")
	pruefe(Saalplan.feld_bei(rad.winkel) == 1 and b.schicht.kristalle == 32 and rad.summe() == 0 and rad._stapel["rot"].get_child_count() == 0,
		"Rot fällt: doppelt zurück, Grün ist weg (%d)" % b.schicht.kristalle)
	b.schicht.kristalle = 100
	for i in 7:
		rad.setzen("schwarz")
	pruefe(rad.summe() == 20 and b.schicht.kristalle == 80 and rad.mulden[1].hindernis(sp) != "", "höchstens 20 ◆ je Runde")
	rad.setzen("schwarz")
	pruefe(rad.summe() == 1 and b.schicht.kristalle == 99, "danach von vorn, der Rest kommt zurück")
	rad.wurf_fest = 0.5 / Saalplan.RAD_FELDER
	rad.drehen()
	await warte_bis(func(): return not rad.laeuft, Saalplan.RAD_DAUER + 2.0)
	pruefe(Saalplan.rad_farbe(Saalplan.feld_bei(rad.winkel)) == "gruen" and b.schicht.kristalle == 99, "Grün fällt: Schwarz verliert")
	# Druckkessel
	var kessel := saal.kessel
	b.schicht.kristalle = 20
	for i in 4:
		kessel.waehlen()
	pruefe(kessel.einsatz == 10, "Einsatz am Kessel in Stufen (2, 4, 6, 10)")
	kessel.wurf_fest = 1.0
	await _am_tisch(b, kessel.global_position + kessel.global_basis.z * 1.7, kessel.hahn.global_position, kessel.hahn)
	pruefe(kessel.laeuft and b.schicht.kristalle == 10, "Anheizen nimmt den Einsatz")
	await warte(Saalplan.KESSEL_ZEIT * 0.8)
	pruefe(kessel.druck() > 0.75 and kessel.druck() < 0.9, "der Druck steigt in Spielzeit (%.2f)" % kessel.druck())
	kessel.ablassen()
	pruefe(not kessel.laeuft and b.schicht.kristalle == 26, "bei 80 %% abgelassen: ×1,6 (%d)" % b.schicht.kristalle)
	kessel.wurf_fest = 0.0
	kessel.anheizen()
	pruefe(await warte_bis(func(): return not kessel.laeuft, Saalplan.KESSEL_ZEIT) and b.schicht.kristalle == 16, "das Ventil fliegt: Einsatz weg")
	# Schmuggelaufzug
	var aufzug := saal.aufzug
	b.schicht.kristalle = 10
	aufzug.waehlen()
	aufzug.waehlen()
	aufzug.wurf_fest = 100
	await _am_tisch(b, aufzug.global_position + aufzug.global_basis.z * 1.7, aufzug.hebel.global_position, aufzug.hebel)
	pruefe(aufzug.laeuft and b.schicht.kristalle == 6 and aufzug._kiste.visible, "die Kiste ist bestellt (4 ◆)")
	pruefe(await warte_bis(func(): return not aufzug.laeuft, 8.0) and b.schicht.kristalle == 16 and not aufzug._kiste.visible, "×2,5: zehn Kristalle in der Kiste")
	# Geber schauen dem Spieler nach
	var g: Geber = saal.geber[0]
	_spieler_hin(sp, g.global_position + g.global_basis.z * 1.5 + g.global_basis.x * 1.5, 1.0, false)
	await warte(1.5)
	pruefe(g.kopf.rotation.y > 0.35, "der Geber dreht den Kopf zum Spieler (%.2f)" % g.kopf.rotation.y)
	b.schicht.kristalle = 7
	_spieler_hin(sp, n._ziel("markt") + Boersenbau.ANKUNFT, 1.0, false)
	await warte(0.2)


## Pokertisch im Spielsaal (markt/spielsaal/pokertisch.gd): Tischwahl am Pult, Platz nehmen kauft Chips, eine Hand läuft mit
## Stammgästen durch (Chips bleiben erhalten, Bajo nimmt den Rake), Aufstehen zahlt aus, Bajos Lohntüte gibt eine Gabe, die
## Tor-Uhr lässt die Hand fertig laufen und zahlt dann aus (Regeln und KI prüft test_logik).
func teste_poker(b: Bunker) -> void:
	var saal := b.nebenraeume.boerse.saal
	var t: Pokertisch = saal.poker
	var sp := b.spieler
	var k := b.klub
	pruefe(not t.offen and t.plaetze.size() == 4 and t.sitze.size() == 4, "der Pokertisch wartet mit vier Plätzen")
	var fenster := root.size
	root.size = Vector2i(1280, 720)
	b.schicht.kristalle = 40
	var pult := saal.tischwahl.global_position
	var zum_tisch := Vector3(saal.poker_mitte.x - pult.x, 0, saal.poker_mitte.z - pult.z).normalized()
	await _am_tisch(b, Vector3(pult.x, saal.poker_mitte.y, pult.z) + zum_tisch * 1.4, pult, saal.tischwahl)
	pruefe(k.feld.visible and k.seite == "tische", "das Pult öffnet die Tischwahl")
	await _klub_klick(b, "Freier Tisch")
	pruefe(k.seite == "freier", "der freie Tisch zeigt seine Regeln")
	await _klub_klick(b, "Tisch eröffnen")
	await process_frame
	pruefe(t.offen and t.menschen() == [t.spieler_an.find(sp)] and sp.platz in t.plaetze and not k.feld.visible,
		"Tisch eröffnet, der Spieler sitzt")
	pruefe(b.schicht.kristalle == 30 and t.pult.visible and not sp.waffe.visible, "Buy-in 10 ◆, Pult offen, Waffe weg")
	var mein := t.spieler_an.find(sp)
	pruefe(int(t.runde.sitze[mein].chips) == 100 and t.gaeste[mein] == null, "100 Chips, der Stammgast ist aufgestanden")
	# chillig: Waffe ruht, HUD still, Klicks neben dem Pult fangen die Maus nicht, die Tor-Uhr steht
	pruefe(sp.platz.tisch and sp.platz.sichtfeld < 0.0 and sp.arme_weg >= 1.0 and not sp.waffe.kann_schiessen() and b.hud.ruhig,
		"am Tisch ruht die Waffe, das HUD ist still")
	var klick := InputEventMouseButton.new()
	klick.button_index = MOUSE_BUTTON_LEFT
	klick.pressed = true
	klick.position = Vector2(4, 4)
	root.push_input(klick)
	pruefe(root.is_input_handled(), "ein Klick neben das Pult bleibt beim Pult")
	var tor := b.nebenraeume.boerse.uhr
	tor.rest = 30.0
	await warte(0.3)
	pruefe(tor._am_tisch and is_equal_approx(tor.rest, 30.0), "am Tisch steht die Tor-Uhr")
	t.ki_fest = "mitgehen"
	var spielen := func() -> void:
		if t.mein_zug() and not t.zug("schieben"):
			t.zug("mitgehen")
	pruefe(await warte_bis(func():
		spielen.call()
		return t.runde.hand_nr >= 1 and not t.runde.laeuft() and t._schlange.is_empty(), 60.0), "eine Hand läuft durch")
	var summe := 0
	for s: Dictionary in t.runde.sitze:
		summe += int(s.chips)
	pruefe(summe + t.runde.letzter_rake == 400 and t.runde.letzter_rake <= Poker.RAKE_MAX * Poker.CHIPS_JE_KRISTALL,
		"Chips bleiben erhalten, Bajo nimmt den Rake (%d + %d)" % [summe, t.runde.letzter_rake])
	var chips := int(t.runde.sitze[mein].chips)
	var vorher := b.schicht.kristalle
	pruefe(t.aufstehen(mein) == chips / 10 and b.schicht.kristalle == vorher + chips / 10, "Aufstehen zahlt den Stapel aus")
	pruefe(sp.platz == null and not t.offen and not t.pult.visible and sp.waffe.visible, "der Tisch schließt, die Waffe ist zurück")
	pruefe(sp.arme_weg <= 0.0 and not b.hud.ruhig and t._hand.is_empty(), "aufgestanden: Arme frei, HUD zurück, keine Karten an der Kamera")
	await warte(0.1)
	pruefe(not tor._am_tisch and (tor.rest >= Boerse.TOR_NACH_TISCH - 0.5 or not b.regie.laeuft), "nach dem Aufstehen bleibt Zeit für die Halle")
	# Bajos Lohntüte: alle Stammgäste pleite = Gabe nach Wahl
	b.schicht.kristalle = 30
	pruefe(t.eroeffnen(Pokertisch.haus_regeln("lohntuete")) and t.platz_nehmen(sp, 1) and b.schicht.kristalle == 20, "Lohntüte eröffnet")
	var gewonnen := []
	t.preis.connect(func(wer: Spieler, art: String): gewonnen.append(art), CONNECT_ONE_SHOT)
	for i in Poker.SITZE:
		if i != 1:
			t.runde.sitze[i].chips = 0
	var faktor := sp.schaden_faktor
	t._hand_ende()
	pruefe(gewonnen == ["gabe"] and t.pult.gabe_offen, "Tisch leer gespielt: die Lohntüte geht auf")
	await process_frame
	var gabe: Button = null
	for knopf: Button in t.pult.find_children("*", "Button", true, false):
		if String(knopf.get_meta("titel", "")) == Poker.LOHNTUETE[0]:
			gabe = knopf
	pruefe(gabe != null, "sechs Gaben zur Wahl")
	if gabe:
		gabe.pressed.emit()
	pruefe(is_equal_approx(sp.schaden_faktor, faktor * (1.0 + 0.08 * Poker.GABE_FAKTOR)) and not t.pult.gabe_offen, "Gabe ×1,5: Impuls")
	sp.schaden_faktor = faktor
	t._hand_ende()
	pruefe(gewonnen.size() == 1 and t.gaeste[0] != null and int(t.runde.sitze[0].chips) > 0, "der Preis kommt nur einmal, neue Gäste setzen sich")
	# Tor-Uhr: die laufende Hand wird fertig gespielt, dann zahlt Bajo aus
	pruefe(await warte_bis(func(): return t.runde.laeuft(), 10.0), "die nächste Hand beginnt")
	t.letzte_hand()
	pruefe(sp.platz != null and t.letzte, "letzte Hand: man sitzt noch")
	pruefe(await warte_bis(func():
		spielen.call()
		return sp.platz == null, 60.0) and not t.offen, "nach der Hand steht man auf")
	t.ki_fest = ""
	root.size = fenster
	b.schicht.kristalle = 7
	_spieler_hin(sp, b.nebenraeume._ziel("markt") + Boersenbau.ANKUNFT, 1.0, false)
	await warte(0.2)


## Blackjack-Tisch (markt/spielsaal/blackjacktisch.gd): an den Ring treten, Einsatz, Geben, Karte ziehen und gewinnen,
## Verdoppeln und verlieren, vor dem Austeilen wegtreten gibt den Einsatz zurück (Regeln und Hausvorteil prüft test_logik).
func teste_blackjack(b: Bunker) -> void:
	var saal := b.nebenraeume.boerse.saal
	var t: Blackjacktisch = saal.bj_tisch
	var sp := b.spieler
	pruefe(t.ringe.size() == 4 and b.nebenraeume.casino == t.ringe[1], "vier Einsatzringe, einer ist das Ziel im Grubenplan")
	b.schicht.kristalle = 30
	await _am_tisch(b, t.plaetze[1].global_position, t.ringe[1].global_position, t.ringe[1])
	pruefe(sp.platz == t.plaetze[1] and t.pult.visible and t.platz_von(sp) == 1 and not sp.waffe.visible, "am Ring, das Pult ist offen")
	pruefe(sp.platz.tisch and sp.arme_weg >= 1.0 and b.hud.ruhig, "am Blackjack-Tisch ruht die Waffe")
	t.einsatz_weiter(1)
	pruefe(int(t.spots[1].einsatz) == 3, "Einsatz in Stufen")
	t.karten_fest = [8, 5, 4, 9, 3]   # du 10 + 6, Bank 7 + Bube, dann eine 5
	pruefe(t.bereit(1) and b.schicht.kristalle == 27, "Geben: der Einsatz liegt im Ring")
	pruefe(await warte_bis(func(): return t.phase == "spiel" and t.am_zug == 1 and t._schlange.is_empty() and t._warte <= 0.0, 10.0),
		"der Geber teilt aus, du bist dran")
	pruefe(Blackjack.wert(t.spots[1].hand) == 16 and t.verdeckt and t._bank_karten.size() == 2, "16 gegen eine 7, die zweite Bankkarte liegt verdeckt")
	pruefe(t.zug(1, "ziehen"), "Karte")
	pruefe(await warte_bis(func(): return t.phase == "warten", 12.0) and b.schicht.kristalle == 33, "21 gegen 17: doppelt zurück (%d)" % b.schicht.kristalle)
	t.karten_fest = [3, 9, 4, 7, 0]   # du 5 + 6, Bank Bube + 9, dann eine 2
	t.bereit(1)
	await warte_bis(func(): return t.phase == "spiel" and t.am_zug == 1 and t._schlange.is_empty() and t._warte <= 0.0, 10.0)
	pruefe(t.kann_doppeln(1) and t.zug(1, "doppeln") and int(t.spots[1].gesetzt) == 6 and b.schicht.kristalle == 27, "Verdoppeln auf 11")
	pruefe(await warte_bis(func(): return t.phase == "warten", 12.0) and b.schicht.kristalle == 27, "13 gegen 19: beide Einsätze weg")
	t.bereit(1)
	pruefe(b.schicht.kristalle == 24, "wieder gesetzt")
	t.aufstehen(1)
	pruefe(b.schicht.kristalle == 27 and sp.platz == null and not t.pult.visible and sp.waffe.visible, "vor dem Austeilen wegtreten gibt den Einsatz zurück")
	pruefe(sp.arme_weg <= 0.0 and not b.hud.ruhig, "weggetreten: Arme frei, HUD zurück")
	await warte(0.5)
	pruefe(t.phase == "warten" and t._bank_karten.is_empty(), "ohne Spieler teilt niemand aus")
	b.schicht.kristalle = 7
	_spieler_hin(sp, b.nebenraeume._ziel("markt") + Boersenbau.ANKUNFT, 1.0, false)
	await warte(0.2)


## Wechselstube, Bar, Übertaktung und Kopfgeld für die nächste Welle (Zahlen prüft test_logik).
func teste_boersenwerk(b: Bunker) -> void:
	var bau := b.nebenraeume.boerse
	var werk := bau.werk
	var sp := b.spieler
	var kasse := b.konto.stand
	var steine: int = b.schicht.kristalle
	pruefe(werk != null and bau.wechsel != null and bau.presse != null and bau.drinks.size() == 4, "Wechselstube, Presse und vier Drinks stehen in der Halle")
	if werk == null:
		return
	# Wechselstube
	b.konto.stand = 4300
	b.schicht.kristalle = 0
	pruefe(bau.wechsel.benutzen(sp) and b.konto.stand == 2300 and b.schicht.kristalle == 1, "der erste Kristall kostet 2000 Punkte")
	pruefe(bau.kurstafel.text.contains("2250") and bau.wechsel.benutzen(sp) and b.konto.stand == 50 and b.schicht.kristalle == 2, "der zweite 2250, die Tafel zeigt den Kurs")
	pruefe(not bau.wechsel.benutzen(sp) and b.schicht.kristalle == 2, "ohne Punkte kein Kristall")
	werk.gewechselt = 0
	bau.tafeln()
	# Bar
	b.schicht.kristalle = 10
	var schaden := sp.schaden_faktor
	var welle: int = b.regie.welle
	pruefe(bau.drinks.steiger.benutzen(sp) and is_equal_approx(sp.schaden_faktor, schaden * 1.2) and b.schicht.kristalle == 7, "Schwarzer Steiger: +20 % Schaden für 3 Kristalle")
	pruefe(not bau.drinks.wetterschnaps.benutzen(sp) and b.schicht.kristalle == 7, "nur ein Drink zur selben Zeit")
	werk._welle(werk.glas_bis)
	pruefe(not werk.glas.is_empty(), "der Drink hält die Welle durch")
	werk._welle(werk.glas_bis + 1)
	pruefe(werk.glas.is_empty() and is_equal_approx(sp.schaden_faktor, schaden), "mit der Welle danach ist er weg")
	var sprint := sp.sprint_faktor
	werk.wurf_fest = 0.1
	pruefe(bau.drinks.hausbrand.benutzen(sp) and is_equal_approx(sp.sprint_faktor, sprint * 0.9), "Hausbrand mit Pech: Kater")
	werk.ausnuechtern()
	pruefe(is_equal_approx(sp.sprint_faktor, sprint), "nüchtern wie vorher")
	# Übertaktung
	var w := sp.waffe
	var art := w.resonanz
	var stufe := w.stufe
	var mut: Array[String] = w.mutationen.duplicate()
	var relikt := w.relikt      # die Presse nimmt keine Relikte: für die Probe gilt die Waffe als gewöhnlich
	pruefe(relikt == "" or werk.presse_hindernis(w) != "", "Relikte nimmt die Presse nicht")
	w.relikt = ""
	w.stufe_setzen("echo", 9)
	b.schicht.kristalle = 200
	pruefe(werk.presse_hindernis(w) != "" and not bau.presse.benutzen(sp), "unter Stufe X nimmt die Presse nichts")
	w.stufe_setzen("echo", 10)
	var grund := w.werte.schaden
	werk.wurf_fest = 0.9
	pruefe(bau.presse.benutzen(sp) and w.uebertakt == 1 and b.schicht.kristalle == 160 and is_equal_approx(w.werte.schaden, grund * Boerse.uebertakt_schaden(1)),
		"Übertaktung auf XI: 40 Kristalle, mehr Schaden")
	pruefe(bau.presse.benutzen(sp) and bau.presse.benutzen(sp) and w.uebertakt == 3 and b.schicht.kristalle == 35, "XII und XIII für 55 und 70")
	pruefe(werk.presse_hindernis(w) != "", "über XIII geht nichts")
	sp.arsenal._merken(w)
	pruefe(int(sp.arsenal.gemerkt[Arsenal.kennung(w.daten)].uebertakt) == 3, "die Übertaktung bleibt bei der Waffenart gemerkt")
	sp.arsenal.gemerkt.erase(Arsenal.kennung(w.daten))
	w.uebertakt_setzen(1)
	b.schicht.kristalle = 60
	werk.wurf_fest = 0.0
	pruefe(not werk.uebertakten(sp) and w.stufe == Boerse.UEBERTAKT_FALL and w.uebertakt == 0 and b.schicht.kristalle == 5, "geplatzt: zurück auf VIII, Kristalle weg")
	await warte(1.4)
	w.relikt = relikt
	w.mutationen = mut
	w.stufe_setzen(art, stufe)
	# Kopfgeld für die nächste Welle
	werk.wurf_fest = -1.0
	b.schicht.kristalle = 3
	var brief := werk.aushang()
	pruefe(bau.steckbrief.text.contains(tr(String(brief.name))), "der Steckbrief hängt an der Tafel")
	pruefe(bau.kopfgeld.benutzen(sp) and b.schicht.kristalle == 2 and werk.steckbrief == brief and werk.steckbrief_welle == welle + 1, "Kopfgeld kostet ein Pfand und gilt für die nächste Welle")
	pruefe(not bau.kopfgeld.benutzen(sp), "ein Kopfgeld zur selben Zeit")
	werk.erlegt = int(brief.ziel) - 1
	var echte: int = b.regie.welle
	b.regie.welle = welle + 1
	var puppe := Zombie.new()
	puppe.spezial = "probe"
	Nahkampf.schlaegt = sp.nahkampf
	werk._kill(puppe, &"kopf")
	Nahkampf.schlaegt = null
	puppe.free()
	pruefe(werk.steckbrief.is_empty() and b.schicht.kristalle == 2 + Boerse.kopfgeld_lohn(welle + 1) + Boerse.KOPFGELD_PFAND, "geschafft: Lohn und Pfand in Kristallen")
	b.regie.welle = echte
	b.schicht.kristalle = 1
	werk.kopfgeld_annehmen(sp)
	werk._welle(werk.steckbrief_welle + 1)
	pruefe(werk.steckbrief.is_empty() and b.schicht.kristalle == 0, "nicht geschafft: Pfand weg")
	# Die Grube: setzen, läuten, Auszahlung
	var kampf := bau.kampf
	pruefe(kampf != null and kampf.zustand == Grubenkampf.WETTEN and kampf._figuren.size() == 2 and bau.wetttafel.text.contains("×"), "in der Grube stehen zwei Kämpfer, die Tafel nennt die Quoten")
	if kampf != null:
		b.schicht.kristalle = 10
		pruefe(bau.wetten[0].benutzen(sp) and bau.wetten[0].benutzen(sp) and kampf.einsatz == 4 and b.schicht.kristalle == 6, "zweimal auf Rot gesetzt: 4 Kristalle")
		pruefe(not bau.wetten[1].benutzen(sp), "nur eine Ecke je Kampf")
		var soll := Boerse.gewinn(4, kampf.chance_von(0))
		kampf.wurf_fest = 0.0
		pruefe(bau.glocke.benutzen(sp) and kampf.zustand == Grubenkampf.KAMPF and not bau.glocke.benutzen(sp), "die Glocke startet den Kampf")
		pruefe(await warte_bis(func(): return kampf.zustand == Grubenkampf.AUS, Boerse.GRUBE_DAUER + 3.0), "der Kampf endet")
		pruefe(kampf.sieger == 0 and b.schicht.kristalle == 6 + soll and bau.wetttafel.text.contains(tr("ROT")), "Rot siegt: Auszahlung nach Quote")
		pruefe(not bau.wetten[0].benutzen(sp), "bis zur nächsten Welle ist Ruhe")
		kampf.aufstellen(b.regie.welle + 1)
		b.schicht.kristalle = 4
		kampf.setzen(1)
		kampf.wurf_fest = 0.0
		kampf.laeuten()
		kampf.zeit = Boerse.GRUBE_DAUER - 0.2
		pruefe(await warte_bis(func(): return kampf.zustand == Grubenkampf.AUS, 3.0) and b.schicht.kristalle == 2, "falsche Ecke: Einsatz weg")
		kampf.aufstellen(b.regie.welle + 2)
		kampf.setzen(0)
		kampf.aufstellen(b.regie.welle + 3)
		pruefe(b.schicht.kristalle == 2 and kampf.einsatz == 0, "kommt die nächste Welle vor der Glocke, gibt Bajo den Einsatz zurück")
		kampf.wurf_fest = -1.0
	b.schicht.kristalle = steine
	b.konto.stand = kasse


func teste_notnetz(b: Bunker) -> void:
	var netz := b.nebenraeume.notnetz
	var karte := b.get_world_3d().navigation_map
	var vorher := b.schicht.kristalle
	var ruf := b.klub.ruf
	var funde: int = b.nebenraeume.schluesselfunde
	for etage in 3:
		for i in 4:
			var nr := netz.naechster(b.spieler.position,etage)
			pruefe(nr>=0,"SOS-Ziel vorhanden")
			if nr<0:
				return
			var k := netz.punkte[nr]
			var a := k.position-Vector3.UP*1.45+netz.ORTE[nr][3]*0.89 as Vector3
			var nah := NavigationServer3D.map_get_closest_point(karte,a)
			pruefe(nah.distance_to(a)<1.0 and nah.distance_to(k.position-Vector3.UP*1.45)<2.2,"SOS erreichbar %s · %s / %s"%[netz.ORTE[nr][0],a,nah])
			pruefe(k.benutzen(b.spieler) and not k.benutzen(b.spieler),"Notruf zählt einmal")
		pruefe(netz.naechster(b.spieler.position,etage)==-1 and netz.erledigt[etage]==4,"Funkstrecke beendet")
	pruefe(b.schicht.kristalle==vorher+12+(Boerse.SCHLUESSEL_WERT if b.nebenraeume.schluesselfunde>funde else 0) and b.klub.ruf==ruf+6,"Belohnungen aus drei Etagen")
	b.nebenraeume.schluesselfunde = funde
	b.nebenraeume._preise()


## Offene Geheimkammern lassen den Spieler durch: Eine Kapsel in seiner Größe fährt von 1,6 m vor der Tür bis in den
## Gang. Nichts aus dem Raum davor (Bildschirm, Schild, Möbel) darf im Durchgang hängen. Der Spieler steht dabei vor
## der Tür, sonst schläft ihr Bereich und das Schott fährt nicht herunter.
func teste_kammern_begehbar(b: Bunker) -> void:
	var sp := b.spieler
	var zurueck := sp.global_position
	var raum := b.get_world_3d().direct_space_state
	var form := CapsuleShape3D.new()
	form.radius = 0.38
	form.height = 1.8
	for t: Geheimtuer in b.nebenraeume.tueren:
		var id := String(t.name).trim_prefix("Siegel_")
		sp.global_position = t.global_position + t.global_basis.z * 2.5
		sp.velocity = Vector3.ZERO
		await warte(Geheimtuer.DAUER + 0.3)
		await physics_frame
		var anfrage := PhysicsShapeQueryParameters3D.new()
		anfrage.shape = form
		anfrage.collision_mask = sp.collision_mask
		anfrage.exclude = [sp.get_rid()]
		var vor := t.global_position + t.global_basis.z * 1.6 + Vector3.UP * (form.height / 2.0 + 0.2)
		anfrage.transform = Transform3D(Basis.IDENTITY, vor)
		anfrage.motion = -t.global_basis.z * 3.2
		var weg := raum.cast_motion(anfrage)
		var im_weg := ""
		if weg[0] < 1.0:
			# Wer steht im Weg? (Pfad des Körpers, an dem die Kapsel hängen bleibt)
			anfrage.transform = Transform3D(Basis.IDENTITY, vor + anfrage.motion * weg[1])
			anfrage.motion = Vector3.ZERO
			for treffer: Dictionary in raum.intersect_shape(anfrage, 4):
				im_weg += " " + (str((treffer.collider as Node).get_path()) if treffer.collider is Node else str(treffer.collider))
		pruefe(t.offen and weg[0] >= 1.0, "%s offen begehbar (frei bis %.2f)%s" % [id, weg[0], im_weg])
	sp.global_position = zurueck
	sp.velocity = Vector3.ZERO


func teste_bunkerlebt(b: Bunker) -> void:
	var plan := _grubenplan(b)
	var taste := InputEventAction.new()
	taste.action = "uebersicht"
	taste.pressed = true
	plan._unhandled_input(taste)
	plan._process(1)
	pruefe(plan.gross_offen and plan.etagenkarte.visible and plan.ort == b.spieler.global_position,"Tab zeigt Standort %s %s %s %s" % [plan.gross_offen,plan.etagenkarte.visible,plan.ort,b.spieler.global_position])
	await process_frame
	var ping := InputEventAction.new()
	ping.action = "sammelpunkt"
	ping.pressed = true
	plan._unhandled_input(ping)
	pruefe(plan.treffpunkt == b.spieler.global_position,"Sammelpunkt setzen")
	plan._unhandled_input(ping)
	plan._unhandled_input(taste)
	pruefe(not plan.gross_offen and not plan.treffpunkt.is_finite(),"Sammelpunkt lösen und Tab schließen")
	var w := b.spieler.waffe
	var alt := Steuerung.herausforderungen
	var profil := Herausforderungen.new()
	Steuerung.herausforderungen = profil
	profil.abschuesse[w.serie] = 49
	w.abschuss()
	pruefe(profil.rang(w.serie)==1 and w.ziffern.text=="000050" and b.hud._meisterstand.text.begins_with("P1  /  50 KILLS"),"Prestige und Zähler ab 50")
	pruefe(profil.modul(w.serie)==1,"Erstes Modul automatisch aktiv")
	w.meisterwechsel()
	w.meisterwechsel()
	pruefe(profil.modul(w.serie)==3,"Alle drei Module bei 50")
	w.zaehler_wechseln()
	var cfg := ConfigFile.new()
	profil.speichern(cfg)
	var neu := Herausforderungen.new()
	neu.laden(cfg)
	pruefe(not w.zaehler.visible and neu.ohne_zaehler.has(w.serie) and neu.modul(w.serie)==3 and neu.rang(w.serie)==1,"Zählermodul und Rang bleiben gespeichert")
	Steuerung.herausforderungen = alt
	w._zaehler_neu()
	var cam := Einstellungen.bodycam
	Einstellungen.bodycam = true
	b.grusel.bildrauschen(0.1,0.5)
	pruefe(b.grusel.stoerung.visible,"kurze Kamerastörung")
	var ort := Vector3(0,100,0)
	var ruf := _gleis_zombie(b,ort,100.0)
	var nah := _gleis_zombie(b,ort+Vector3.RIGHT*3,100.0)
	var fern := _gleis_zombie(b,ort+Vector3.RIGHT*10,100.0)
	ruf.chortraeger = true
	ruf._chorkrone()
	ruf.treffer(52.0,&"rumpf",ort,Vector3.RIGHT)
	pruefe(ruf._gerufen and nah.chor_bis==0,"Ruf kündigt sich vorher an")
	ruf._stolpern = 0
	await warte(1.7)
	pruefe(nah.chor_bis>0 and fern.chor_bis==0,"Ruf stärkt nur nahe Zombies")
	pruefe(not b.grusel.stoerung.visible,"Störung verschwindet")
	Einstellungen.bodycam = cam
	for z in [ruf,nah,fern]:
		_testzombie_weg(b,z)


func teste_wegweiser(b: Bunker) -> void:
	_teste_kampfzeiger(b)
	var plan := Grubenplan.new(b)
	b.hud.add_child(plan)
	var leiste := Zielleiste.new(b, plan)
	b.hud.add_child(leiste)
	var vorher := Steuerung.guide
	Steuerung.guide = true
	plan._process(1)
	pruefe(plan.ziel==b.nebenraeume.startwahl[1].global_position,"Weg zur Startkiste")
	# solange Kapitel 1 der Geschichte „Der Chor“ offen ist, führt es (sonst der Schichtbeginn mit drei Schritten)
	var chor := b.chor != null and b.chor.aktiv and not b.chor.logik.gebaut_fertig()
	var frei := b.chor != null and b.chor.schlaeft()   # freie Schicht: Kiste, Marke, Strom, Grubenfunk (freiwillig)
	var geschichte := b.licht.generator if chor else b.quest.baender[0].global_position
	if frei:
		geschichte = (b.anker.markenbrett as Markenbrett).to_global(Markenbrett.HAKEN)
	pruefe(plan.kapitel.length() > 0 and plan.schritte.size() == (4 if chor or frei else 3) and plan.schritte[0][1] == Grubenplan.JETZT,
		"die Leiste zeigt den Anfang mit seinen Schritten (%s)" % [plan.schritte])
	pruefe(leiste.inhalt().sichtbar and String(leiste.inhalt().titel) != "", "die Zielleiste ist zu sehen")
	pruefe(not plan.visible, "der Grubenplan ist ab Werk zu")
	b.nebenraeume.startwahl[0].aktiv = false
	plan._process(1)
	pruefe(plan.ziel==geschichte or ((chor or frei) and plan.ziel.is_finite() and plan.titel != ""),"nach der Kiste zum Hauptschalter (über das nächste Schott) bzw. zum Tonband")
	geschichte = plan.ziel
	pruefe(plan.schritte[0][1] == Grubenplan.FERTIG and plan.schritte[1][1] == Grubenplan.JETZT, "Startkiste abgehakt, der nächste Schritt ist dran")
	if plan.neben_titel != "":
		plan.ziel_wechseln(false)
		plan._process(1)
		pruefe(plan.fokus == 1 and plan.ziel != geschichte, "Ziel wechseln: nebenher (%s)" % plan.titel)
	plan.ziel_wechseln(false)
	plan._process(1)
	pruefe(not Steuerung.guide and not plan.ziel.is_finite() and not leiste.zeigt(), "Ziel wechseln: aus")
	plan.ziel_wechseln(false)
	plan._process(1)
	pruefe(Steuerung.guide and plan.fokus == 0 and plan.ziel==geschichte, "Ziel wechseln: wieder die Geschichte")
	b.nebenraeume.startwahl[0].aktiv = true
	plan.bereich = BunkerPlan.HAENGEBANK
	plan.ebene = 1
	plan._weg(BunkerPlan.EMPFANG)
	pruefe(plan.titel.contains("Ausweis") or plan.titel.contains("Zombies"),"Chefetage braucht Ausweis")
	Steuerung.guide = vorher
	leiste.free()
	plan.free()


func teste_langnacht() -> void:
	Steuerung.frei = false
	Steuerung.modus = Steuerung.WELLEN
	change_scene_to_file("res://maps/bunker/bunker.tscn")
	await scene_changed
	var b := current_scene as Bunker
	b.regie.set_physics_process(false)
	var n := b.nacht
	var sp := b.spieler
	var terminal := b.hud.terminal
	pruefe(b.nebenraeume.startwahl[0].benutzen(sp) and not b.nebenraeume.startwahl[1].benutzen(sp),"Ein Schichtpuls je Run")
	n.aufladen()
	n.aufladen()
	pruefe(not n.entladen(),"Puls braucht drei Kills")
	n.aufladen()
	pruefe(n.entladen() and sp.anzug.schild==1 and n.soll==12 and not n.entladen(),"Puls gibt einen Schildstoß, danach 12 Kills")
	sp.anzug.schild = 0
	terminal.melden("Fund","Effekt")
	b.hud.ansage("Alarm")
	pruefe(terminal.wartend.size()==2 and terminal.logbuch[0].titel=="Fund","Belohnungen bleiben in der Warteschlange")
	Input.action_press("armterminal")
	await process_frame
	await process_frame
	pruefe(terminal.offen,"Armterminal auf")
	Input.action_release("armterminal")
	await process_frame
	await process_frame
	pruefe(not terminal.offen and sp.anzug.uhr!="","Uhr läuft nach Schließen")
	await warte_bis(func(): return not b._backt and b.navigation_bereit(),120)
	await warte(0.5)
	b.konto.stand = 70000
	b.klub.betreten(sp,"bajo")
	b.klub.menue("null")
	pruefe(b.klub.liste.find_children("*","Button",true,false).size()==5,"Sektor 09 vollständig")
	b.klub.menue("stuhl")
	var karten := b.klub.liste.find_children("*","Button",true,false)
	pruefe(karten.size()==12 and b.klub.liste.find_children("*","Control",true,false).any(func(c: Node): return "belegt" in c),
		"Der Stuhl: Körper und zwölf Karten (%d Knöpfe)" % karten.size())
	b.klub._einkauf(7)
	b.klub._einkauf(8)
	pruefe(n.jagd and n.zielpunkt.aktiv,"Bajos Aufträge")
	b.klub.zu()
	pruefe(n.zielpunkt.benutzen(sp) and not n.zielpunkt.aktiv,"Archiv abgeben")
	n.expedition()
	pruefe(not n.zielpunkt.aktiv,"Kein unbegrenzter Archivlohn")
	var signalgeber := Zombie.new().einrichten({"ziel":sp})
	b.add_child(signalgeber)
	signalgeber.sofort_da(sp.global_position+Vector3.RIGHT*2)
	n.markieren(signalgeber)
	var preis := n.preis(0)
	n._kill(signalgeber,&"koerper")
	pruefe(n.gefunden and n.preis(0)==preis-900,"Signal 043 senkt den Implantatpreis")
	n.profil = 1
	n.ladung = n.soll
	pruefe(n.entladen(),"Gold Rush aktivieren")
	var vorher := b.konto.stand
	n.aufladen()
	pruefe(b.konto.stand==vorher+80,"Bonus pro Kill")
	n.profil = 2
	n.ladung = n.soll
	pruefe(not n.entladen() and n.ladung==n.soll,"Rift ohne Ziel nicht verbraucht")
	b.regie.lebend.append(signalgeber)
	pruefe(n.entladen() and signalgeber._festgenietet>0,"Rift stoppt Gegner")
	b.regie.lebend.erase(signalgeber)
	signalgeber.queue_free()
	pruefe(n.kaufen(0) and not n.kaufen(0) and n.kaufen(1) and not n.kaufen(2) and n.kaufen(5) and not n.kaufen(3) and n.teile.size()==3,
		"Ein Implantat je Steckplatz, keine Duplikate")
	pruefe(n.guthaben==0,"Startgutschrift einmal einlösen")
	pruefe(sp.anzug.implantate.size()==3 and sp.anzug.implantate[1]==Implantate.farbe(1),"Implantate leuchten am Arm")
	n._treffer(3,Vector3.ZERO)
	sp.tarnung_messen()
	pruefe(sp.tarnung.sichtbarkeit == 0,"Phantom")
	sp.schaden_nehmen(10000,sp.global_position)
	pruefe(not sp.tot and sp.gesundheit.wert==45 and not n.retten(),"Lazarus einmal")
	# Ausbauen und Nachschärfen kosten Rohkristalle
	b.schicht.kristalle = 0
	pruefe(not n.ausbauen(0) and not n.nachschaerfen(1),"ohne Rohkristalle kein Umbau")
	b.schicht.kristalle = 40
	pruefe(n.ausbauen(0) and 0 not in n.teile and b.schicht.kristalle==40-Implantate.AUSBAU and n.kaufen(2),"Ausbauen macht den Platz frei")
	var rate := sp.gesundheit.rate
	pruefe(n.ausbauen(2) and is_equal_approx(sp.gesundheit.rate,rate*2.0),"Blutreaktor ausgebaut: Regeneration wieder voll")
	pruefe(n.nachschaerfen(1) and n.stufe_von(1)==2 and not n.nachschaerfen(1),"Nachschärfen auf Stufe II, nur einmal")
	b.klub.menue("stuhl")
	pruefe(b.klub.liste.find_children("*","Button",true,false).any(func(k: Button): return String(k.get_meta("titel",""))=="ausbauen:1"),"Tafel bietet Ausbauen an")
	b.klub._melden("")
	b.klub.zu()
	n.ausbauen(1)
	n.ausbauen(5)
	pruefe(n.teile.is_empty() and sp.anzug.implantate.is_empty(),"alles ausgebaut")
	# die neuen sechs
	var laden := sp.nachlade_faktor
	var streu := sp.streu_faktor
	var schlag := sp.nahkampf_faktor
	pruefe(n.kaufen(Implantate.STAHLSEHNE) and sp.nachlade_faktor<laden and sp.streu_faktor>streu and sp.nahkampf_faktor>schlag,"Stahlsehne")
	n.ausbauen(Implantate.STAHLSEHNE)
	pruefe(is_equal_approx(sp.nachlade_faktor,laden) and is_equal_approx(sp.streu_faktor,streu) and is_equal_approx(sp.nahkampf_faktor,schlag),"Stahlsehne ausgebaut")
	pruefe(n.kaufen(Implantate.WUENSCHELRUTE) and sp.drusen_extra==1 and n.nachschaerfen(Implantate.WUENSCHELRUTE) and sp.drusen_extra==2,"Wünschelrute: mehr aus jeder Druse")
	var sicht := sp.sicht_faktor
	pruefe(n.kaufen(Implantate.GRUBENAUGE) and sp.sicht_faktor>sicht,"Grubenauge: man wird leichter gesehen")
	var ziel := Zombie.new().einrichten({"ziel":sp})
	b.add_child(ziel)
	ziel.sofort_da(sp.global_position+Vector3.RIGHT*1.5)
	b.regie.lebend.append(ziel)
	n._marken_zeigen(0.1)
	pruefe(n._marken.any(func(m: MeshInstance3D): return m.visible),"Grubenauge: Raute über dem Zombie")
	pruefe(n.kaufen(Implantate.ADRENALIN),"Adrenalinpumpe eingebaut")
	var sprint := sp.sprint_faktor
	sp.gesundheit.wert = 20
	n._treffer(5,ziel.global_position)
	pruefe(n.adrenalin_bis>0 and sp.sprint_faktor>sprint and sp.nachlade_faktor<laden,"Adrenalin unter 35 % LP")
	b.regie.statistik.zeit = n.adrenalin_bis+0.1
	n._physics_process(0.1)
	pruefe(n.atemlos_bis>0 and sp.sprint_faktor<sprint,"danach außer Atem")
	b.regie.statistik.zeit = n.atemlos_bis+0.1
	n._physics_process(0.1)
	pruefe(is_equal_approx(sp.sprint_faktor,sprint) and is_equal_approx(sp.nachlade_faktor,laden),"Atem wieder da")
	n.ausbauen(Implantate.WUENSCHELRUTE)
	pruefe(sp.drusen_extra==0 and n.kaufen(Implantate.SPLITTERHAUT),"Splitterhaut eingebaut")
	var leben := ziel.leben
	n._treffer(5,ziel.global_position)
	pruefe(ziel.leben<leben,"Splitterhaut: wer schlägt, nimmt Schaden")
	n.ausbauen(Implantate.GRUBENAUGE)
	pruefe(is_equal_approx(sp.sicht_faktor,sicht) and n.kaufen(Implantate.AKKORDLOHN),"Akkordlohn eingebaut")
	var steine := b.schicht.kristalle
	for i in Implantate.AKKORD_KILLS[0]:
		n._kill(ziel,&"koerper")
	pruefe(b.schicht.kristalle==steine+1,"Akkordlohn: jeder 15. Kill ein Rohkristall")
	b.regie.lebend.erase(ziel)
	ziel.queue_free()
	for i in [Implantate.AKKORDLOHN,Implantate.ADRENALIN,Implantate.SPLITTERHAUT]:
		n.ausbauen(i)
	pruefe(n.teile.is_empty() and is_equal_approx(sp.sprint_faktor,sprint),"alles wieder ausgebaut")
	n.guthaben = 0
	pruefe(n.kaufen(3) and n.kaufen(4) and n.kaufen(5),"Zweite Ausrüstung")
	n.schmuggel()
	var konto := b.konto.stand
	n.schmuggel()
	pruefe(konto == b.konto.stand,"Schmuggel limitiert")
	b.licht.strom = true
	for i in 6:
		n.spuk(i)
	pruefe(n.blackout>0,"Blackout ausgelöst")
	n._physics_process(10.0)
	pruefe(n.dunkel.is_empty(),"Blackout zurückgesetzt")
	b.regie.statistik.zeit = 3599
	pruefe(not n.aktivieren(),"DEFCON vor 60 Minuten gesperrt")
	b.regie.statistik.zeit = 3600
	pruefe(n.aktivieren() and not n.aktivieren(),"DEFCON optional und einmalig")
	b.regie.laeuft = true
	b.regie.welle = 12
	n._chef(0.1)
	pruefe(is_instance_valid(n.direktor),"Revisor erscheint")
	if is_instance_valid(n.direktor):
		n._chef(7)
		pruefe(n.warnung.is_finite(),"Revisor warnt vor Puls")
		n._kill(n.direktor,&"kopf")
		pruefe(n.zielpunkt.aktiv and n.direktorakte,"Privatlabor nach DEFCON")
		var lp := sp.gesundheit.maximum
		n._bergen(sp)
		n._bergen(sp)
		pruefe(sp.gesundheit.maximum==lp+25,"Akte nur einmal")
	b.klub.ruf = 4
	pruefe(n.vip_kaufen() and not n.vip_kaufen(),"VIP-Schlüssel limitiert")
	b.regie.statistik.zeit = 5400
	for i in 3: n._physics_process(0.1)
	pruefe(n.stufe==3,"Endlosphase ab 90 Minuten")
	var h := Steuerung.herausforderungen
	var id := "dienstpistole"
	pruefe(h.siegel9 and h.lack_offen(id,4),"Obsidian freigeschaltet")
	h.abschuesse[id] = 10000
	h.kopfserie[id] = 300
	pruefe(h.pruefung(id),"Meisterprüfung")
	for i in range(1,5):
		h.lack_weiter(id)
		pruefe(h.finish(id)==i and Waffenoptik._lack_textur(Waffenoptik.lackierung(id)) != null,"Meisterlack %d" % i)
	var cfg := ConfigFile.new()
	h.speichern(cfg)
	var neu := Herausforderungen.new()
	neu.laden(cfg)
	pruefe(neu.finish(id)==4 and neu.pruefung(id),"Trophäen gespeichert")
	Steuerung.herausforderungen = Herausforderungen.new()
	b.queue_free()
	await process_frame


## Elite im Testraum (gegner/elite/): Der Kristallpanzer mindert Treffer von vorn, von hinten und ab Stufe VI nicht;
## die offene Ader im Rücken ist eine Schwachstelle, und ist sie zerschossen, platzt der Panzer ab.
## Einzeln: … -- nur=elite_im_testraum
func teste_elite_im_testraum() -> void:
	if current_scene:
		current_scene.queue_free()
	for i in 3:
		await process_frame
	var raum := _testraum()
	root.add_child(raum)
	current_scene = raum
	for i in 6:
		await physics_frame
	var sp: Spieler = raum.get_node("Spieler")
	sp.set_process(false)
	for art: String in Elite.ARTEN:
		var werte := Elite.werte(art, {"sorte": "kumpel", "leben": 300.0, "tempo": 1.0, "gang": Wellen.Gang.SCHLURFEN, "schaden": 0.0, "ziel": sp}, 20)
		var z := Zombie.new().einrichten(werte)
		var panzer := Elite.ausstatten(z, art)
		raum.add_child(z)
		z.global_position = Vector3(0, 0.05, 4.0)
		z.rotation.y = PI   # schaut zum Spieler (nach −z)
		z.reset_physics_interpolation()
		z._aufgetaucht()
		z.set_physics_process(false)
		for i in 3:
			await physics_frame
		pruefe(z.panzer == panzer and z.get_meta("elite", "") == art, "%s trägt den Panzer und ist als Elite markiert" % art)
		pruefe(z._figur.ausruestung.size() == Montur.SORTEN[art].size(), "%s: alle Stücke sitzen (%d)" % [art, z._figur.ausruestung.size()])
		var ader := panzer.ader()
		pruefe(ader != null and absf(ader.max_leben - z.max_leben * Elite.ADER_LEBEN) < 0.01, "%s: die Ader hält 30 %% seines Lebens" % art)
		var brust := z.global_position + Vector3(0, 1.2, 0)
		var blick := z.global_basis.z
		var vorher := z.leben
		z.treffer(100.0, &"koerper", brust, -blick)
		pruefe(absf(vorher - z.leben - 30.0) < 0.01 and panzer.abgeprallt == 1, "%s: von vorn kommen 30 von 100 durch (%.1f)" % [art, vorher - z.leben])
		vorher = z.leben
		z.treffer(100.0, &"kopf", brust, -blick)
		pruefe(absf(vorher - z.leben - 30.0) < 0.01, "%s: auch der Kopf steckt unter Kristall" % art)
		vorher = z.leben
		z.treffer(100.0, &"koerper", brust, blick)
		pruefe(absf(vorher - z.leben - 100.0) < 0.01, "%s: von hinten zählt der Treffer voll" % art)
		Elite.stufe_fest = Elite.BRICHT_AB
		vorher = z.leben
		z.treffer(100.0, &"koerper", brust, -blick)
		pruefe(absf(vorher - z.leben - 100.0) < 0.01 and panzer.durchschlagen == 1, "%s: Stufe VI schlägt durch" % art)
		Elite.stufe_fest = -1
		# die Ader: von hinten ist sie das Erste, was eine Kugel trifft; ein Schuss darauf zählt stärker
		vorher = z.leben
		if ader:
			var mitte := (ader.get_child(0) as Node3D).global_position
			var abfrage := PhysicsRayQueryParameters3D.create(mitte - blick * 3.0, mitte + blick * 0.5, Waffe.MASKE_SCHUSS, [sp.get_rid()])
			abfrage.collide_with_areas = true
			var t := raum.get_world_3d().direct_space_state.intersect_ray(abfrage)
			pruefe(t.get("collider") == ader, "%s: von hinten gezielt trifft die Kugel die Ader (%s)" % [art, t.get("collider")])
			Schiessding.melden(ader, mitte, blick, 40.0)
		pruefe(absf(vorher - z.leben - 40.0 * Elite.ADER_FAKTOR) < 0.01 and not panzer.gebrochen, "%s: Treffer in die Ader zählt anderthalbfach (%.1f)" % [art, vorher - z.leben])
		z.leben = z.max_leben * 10.0   # er soll das Zerschießen der Ader überleben
		if ader:
			Schiessding.melden(ader, ader.global_position, blick, ader.leben + 1.0)
		for i in 3:
			await physics_frame
		var sichtbar := 0
		for stueck in z._figur.ausruestung:
			if is_instance_valid(stueck) and stueck.visible:
				sichtbar += 1
		pruefe(panzer.gebrochen and sichtbar == 0 and not z.ist_tot(), "%s: die Ader ist zerschossen, der Panzer platzt ab (%d Stücke noch dran)" % [art, sichtbar])
		vorher = z.leben
		z.treffer(100.0, &"koerper", brust, -blick)
		pruefe(absf(vorher - z.leben - 100.0) < 0.01, "%s: ohne Panzer zählt auch von vorn alles" % art)
		z.zurueckziehen()
		for i in 3:
			await physics_frame
	for k in raum.get_children():
		if k is RigidBody3D and String(k.name).begins_with("Montur"):
			k.queue_free()
	for i in 3:
		await physics_frame


## Serie und Ausraster als Zeichen unten in der Mitte (ui/kampfzeiger.gd): nur zu sehen, wenn es etwas zu zeigen gibt.
func _teste_kampfzeiger(b: Bunker) -> void:
	var zeiger: Kampfzeiger = null
	for kind in b.hud.get_children():
		if kind is Kampfzeiger:
			zeiger = kind
	pruefe(zeiger != null, "der Kampfzeiger hängt im HUD")
	if zeiger == null:
		return
	var s := b.schicht
	var w := b.spieler.waffe
	var alt := {"serie": s.serie, "art": w.resonanz, "stufe": w.stufe, "mutationen": w.mutationen.duplicate(), "ausraster": w.ausraster}
	s.serie = 0
	pruefe(not zeiger.stand().serie_sichtbar and not zeiger.stand().ausraster_sichtbar, "ohne Serie und ohne Ausraster zeigt er nichts")
	s.serie = int(Zweige.SERIE[1][0]) + 2
	var st := zeiger.stand()
	pruefe(st.serie_sichtbar and st.serie == s.serie and st.rauten == 2, "Serie: Striche bis zum Stand, zwei Rauten erreicht (%s)" % [st])
	s.serie = Zweige.serie_voll() + 3
	pruefe(zeiger.stand().serie == 3 and zeiger.stand().rauten == 0, "nach der vollen Serie zählt die Anzeige von vorn")
	var ausraster := ""
	for id: String in Waffenleiter.MUTATIONEN:
		if int(Waffenleiter.MUTATIONEN[id].platz) == 2:
			ausraster = id
	w.stufe_setzen("echo", int(Waffenleiter.MUTATION_AUF[2]), ausraster)
	w.ausraster = Waffenleiter.AUSRASTER_KILLS / 2
	st = zeiger.stand()
	pruefe(st.ausraster_sichtbar and is_equal_approx(float(st.ausraster), 0.5), "Ausraster: der Ring ist halb geladen (%s)" % [st])
	zeiger._process(0.1)
	zeiger.queue_redraw()
	w.stufe_setzen(String(alt.art), int(alt.stufe))
	w.mutationen.assign(alt.mutationen)
	w.ausraster = int(alt.ausraster)
	s.serie = int(alt.serie)
	pruefe(not zeiger.stand().ausraster_sichtbar, "ohne Mutation auf Stufe IX kein Ring")


## Bildeffekt der falschen Tür (kolonie/riss.gd), ohne Map: Ruf im Dunkeln genau einmal, danach unsichtbar; Traum und Ruck.
func teste_riss_allein() -> void:
	var stand := Einstellungen.bodycam
	for ruhig: bool in [false, true]:
		Einstellungen.bodycam = not ruhig
		var art := "ruhig" if ruhig else "bewegt"
		var r := Riss.new()
		root.add_child(r)
		pruefe(not r.visible and not r.is_processing() and not r.laeuft and r.layer == 0, "Riss (%s): in Ruhe unsichtbar und ohne Arbeit" % art)
		var stoff := r._stoff
		var rufe := []
		r.kippen(func(): rufe.append([r._phase, stoff.get_shader_parameter("dunkel")]))
		pruefe(r.laeuft and r.visible and rufe.is_empty(), "Riss (%s): kippen läuft, der Ruf wartet auf das Dunkel" % art)
		await warte(Kolonieklang.SCHLAG - 0.1)
		pruefe(rufe.is_empty(), "Riss (%s): vor dem Schlag passiert nichts" % art)
		await warte_bis(func(): return not rufe.is_empty(), 1.0)
		pruefe(rufe == [[Riss.SCHWARZ, 1.0]], "Riss (%s): der Ruf kommt, wenn alles schwarz ist (%s)" % [art, rufe])
		pruefe(await warte_bis(func(): return not r.laeuft, 2.0) and not r.visible and rufe.size() == 1, "Riss (%s): danach offen und unsichtbar, ein einziger Ruf" % art)
		# zweites Kippen, während das erste zugeht: beide Rufe im selben Dunkel; während es aufgeht: ein eigenes danach
		var zaehler := [0]
		var zaehlen := func(): zaehler[0] += 1
		r.kippen(zaehlen)
		await warte(0.1)
		r.kippen(zaehlen)
		await warte_bis(func(): return r._phase == Riss.AUF, 2.0)
		pruefe(zaehler[0] == 2, "Riss (%s): zwei Rufe in einem Dunkel (%d)" % [art, zaehler[0]])
		r.kippen(zaehlen)
		pruefe(await warte_bis(func(): return zaehler[0] == 3, 3.0), "Riss (%s): ein Ruf beim Aufgehen kommt danach dran" % art)
		# Ziel des Rufs ist schon weg: Das Auge geht trotzdem auf
		await warte_bis(func(): return not r.laeuft, 2.0)
		var weg := Node3D.new()
		r.kippen(weg.hide)
		weg.free()
		pruefe(await warte_bis(func(): return not r.laeuft, 3.0) and not r.visible, "Riss (%s): ein Ruf ins Leere wird übersprungen" % art)
		r.traum(true)
		pruefe(r.visible, "Riss (%s): Traum an" % art)
		await warte(Riss.TRAUM_BLENDE + 0.2)
		pruefe(is_equal_approx(float(stoff.get_shader_parameter("traum")), 1.0) and r.visible and not r.laeuft, "Riss (%s): Traum ganz da" % art)
		r.traum(false)
		pruefe(await warte_bis(func(): return not r.visible, Riss.TRAUM_BLENDE + 1.0) and not r.is_processing(), "Riss (%s): Traum aus, wieder unsichtbar" % art)
		r.zucken()
		pruefe(r.visible and await warte_bis(func(): return not r.visible, 1.0), "Riss (%s): der Ruck klingt aus" % art)
		# mitten im Kippen freigegeben: kein Ruf mehr
		r.kippen(zaehlen)
		await warte(0.1)
		r.queue_free()
		await warte(1.0)
		pruefe(zaehler[0] == 3, "Riss (%s): freigegeben ruft er nicht mehr" % art)
	Einstellungen.bodycam = stand
