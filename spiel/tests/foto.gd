extends SceneTree
## Bildschirmfotos zur Sichtkontrolle (braucht ein Fenster, z. B. Xvfb):
##   godot --path spiel --rendering-method gl_compatibility --script res://tests/foto.gd -- /tmp/fotos [schlüssel=wert …]
## Schlüssel: szene=schiessstand (Ordner in maps/, ohne: bunker; menue = Hauptmenü) · strom=1 · welle=1 (Zombies kommen lassen) · warten=Sekunden · schuesse=3 · zielen=1
##            lack=rosttarn (Lackierung der Waffen aus Herausforderungen.LACKIERUNGEN)
##            laden=0.4 (Waffe mitten im Nachladen zeigen: Anteil des Magazinwechsels, bei der Pumpgun Takt der Patronen)
##            waffe=pumpgun (Startwaffe, Kennung aus Arsenal.ALLE; wird nicht gespeichert)
##            aufsaetze=rotpunkt,griff (Aufsätze aus Aufsaetze.ALLE an die Waffe in der Hand)
##            module=panzerplatte,kopflampe (Anzugmodule einbauen; Anzugstation und HUD zeigen sie), schild=1 (Prallschild laden;
##            schild=2: einen Schlag abfangen, schild=3: zerbrechen lassen) · helm=1 (mit module=kopflampe: die linke Hand
##            greift gerade an den Helm)
##            editor=1 (nur szene=menue: Waffeneditor offen, mit waffe=, aufsaetze= und resonanz=echo:7, Stufe I bis X)
##            resonanz=zeitriss:2 (in einer Map: Resonanz an der Waffe in der Hand)
##            waffenstufe=10 (Waffe in der Hand auf Stufe I bis X: Endbild ab IV, VII, X; takt=1 Register bzw. Trefferserie,
##            geladen=1 Sonderschuss wartet; hitze=1 nach Dauerfeuer, standbild=1 hält den letzten Schuss fest, wow=1 nach dem Sonderschuss, aufbau=0.7 Aufstiegs-Show bis
##            zu dieser Sekunde, besichtigen=1.2 Waffe ansehen; Werkstattfotos ohne Map: tests/foto_endbild.gd)
##            skilltree=1 (nur szene=menue: Skilltree-Seite mit Beispielstand) · skillseite=1 (Tiefenschicht, 2 = Kuriositäten,
##            mit späterem Beispielstand)
##            herausforderungen=1 (nur szene=menue: Seite mit Bestwerten, Herausforderungen und Lackierungen)
##            raumbuch=1 (nur szene=menue: Räume, Karten und Befehle der Kolonie mit Beispielstand)
##            einstellungen=1 (Einstellungen offen: im Menü oder über dem Pausenmenü) · pause=1 (Map: Pausenmenü)
##            geister=1 (Bunker als Geisterschicht; lampe=0 Kopflampe aus, ausfall=1 Stromausfall, schemen=1 Erscheinung vor dem Spieler)
##            tasten=1 (mit einstellungen=1: Seite Tastenbelegung) · gamepad=1 (Hinweise mit den Knöpfen des Gamepads)
##            run=1 (Bunker als Run) · karten=1 (Run: Kartenwahl zeigen) · boss=1 (Run: Reaktorwesen wecken)
##            siegel=1 (Run: Akt 2, Versiegelung im Privatlabor läuft; Ansicht mit 6. Wert 24)
##            sprache=en (Oberfläche auf Englisch; nicht gespeichert)
##            wirkung=singularitaet:7 (Resonanz auf Waffenstufe I–X an fünf Zombies vor dem Spieler auslösen) · wirkzeit=0.8 (Sekunden bis zum Foto)
##            wirkung=nova (Seelennova: drei Seelenlichter, Leben tief) · stimmwerk=echo:2 (Resonanzkammer arbeitet; stimmzeit=2.5
##            Sekunden in die Show, dann steht alles still; ohne ansichten= Fotos von vorn, blicke=abstand,seite,nick;…)
##            wirkung=granate (Handgranate zwischen den Zombies, mit zeitlupe=0.03) · wirkung=kern:zeitriss:2 (Resonanzkern, kern: = Schockkern)
##            ruestwerk=7:3.2 (Rüstwerk der Zeche: Waffe auf Stufe 7 heben, nach 3,2 s Show anhalten; ruestwerk=0 nur der Raum;
##            mutationen=1 offene Mutation am Pult, treffer=1 Schuss auf den Prüfstand; ohne ansichten= fünf Fotos)
##            pult=2 (Blick auf Kristall 2 des Stimmpults: er hebt sich und glüht; pultweite=1.0 Meter davor)
##            kammer=1 (Geheimkammer offen) · kammer=pad (Zahlenpad auf dem Schirm)
##            kammertuer=kapelle (Siegeltür einer der sechs Kammern aus Nebenraeume.KAMMERN offen)
##            markt=schieber|tausch|waren|jobs|tauschtisch|hinterzimmer|casino|blackjack|runde|sektor|stuhl|stuhl_leer (Klub 09:
##            Bajos Reiter, Tauschtisch, Casino, laufendes Blackjack, abgerechnete Runde, Sektor 09, der Stuhl mit
##            Implantaten; rollen=600 scrollt die Seite)
##            saal=tuer|eingang|poker|blackjack|rad|kessel|aufzug|sued (Bajos Spielsaal, saalzug=1 mitten im Spiel)
##            boerse=halle|tor|grube|buden|stuhl|kopfgeld|tresor|sued|bar|wechsel|presse (Tiefe Börse, toruhr=45 stellt die Tor-Uhr)
##            schleuse=schott|kammer|markt (Sicher raus: Wetterwache am offenen Schott, Siegeltür mit Bullauge, Ausgänge des Markts)
##            nahkampf=feueraxt (Nahkampfwaffe für V, Kennung aus Nahkampf.ALLE) · hieb=0.3 (mitten im Schlag anhalten: Anteil
##            0..1; hiebart=spalten wählt den Schlag aus Schwung.ARTEN) · hiebziel=1 (Zombie vor dem Spieler, Schlag läuft
##            in Zeitlupe bis zum Anteil, mit Treffer)
##            gegner=kumpel,wuehler,grubenvogt (Sorten, Spezialgegner und Bosse in einer Reihe vor dem Spieler, stehend;
##            gegnerweite=6 Abstand, gegnerzeit=1.5 Sekunden Bewegung vor dem Foto, gegnerpose=Idle Animation,
##            gegnerraum=kantine (vorher in diesen Raum aus BunkerPlan.RAEUME_ROH, Blick nach Norden),
##            gegnerdreh=135 (Grad, um die sie sich vom Spieler weg drehen),
##            gegnerzug=1 ihr Verhalten läuft (Angriffe der Bosse, Graben, Werfen; sonst stehen sie still),
##            verwest=1 (verwest und zerfetzt wie in der Kristallgrube), lauern=liegt|steht|mix (Zombie.lauern);
##            Elite: gegner=panzerhauer,splitterlaeufer,drusenkoloss mit panzer=abprall|durch|bruch (panzerzeit=0.12 s danach))
##            lauerer=x:z:gier:liegt;… oder lauerer=kaue:3 · ereignis=grubengas ereignisort=x:z ereigniszeit=3 ·
##            grubenlampe=1 (Grusel der Kristallgrube, _grusel_zeigen)
##            quest=band:2 (Tonband 2 läuft, mit Untertitel) · quest=haspel:0.6 (die Haspel läuft, Seil zu 60 % oben) ·
##            quest=obersteiger (er steigt auf der Förderinsel aus) · quest=ader:1 (Mutterader wach, Phase 1 bis 3;
##            ader:1:offen = Knoten zerschlagen, das Herz liegt frei; ader:2:puls / ader:2:saat = Angriff läuft) ·
##            quest=sieg (Endbild) · questzeit=2.0 Sekunden bis zum Foto (Geheimquest, _quest_zeigen)
##            hud=0 (ohne Anzeigen und Waffe, für Raumfotos)
##            hell=1.5 (Arbeitslicht: Grundlicht in dieser Stärke, um Formen zu prüfen; nicht das Bild im Spiel)
##            bahn=akku,pflug,licht,geschuetz (Ausbau der Grubenbahn) · bahnort=gleis:s (0 = Ring, 1 = Werkstattgleis,
##            2 = Gleis zur Zeche über die Zahnradrampe) · weiche=1|zeche (Werkstatt- bzw. Zechenweiche gestellt)
##            sitz=fahrer|schuetze (der Spieler fährt mit; hebel=2 stellt den Fahrhebel, fahrzeit=s lässt sie so lange rollen)
##            kran=pflug:4.5 (Bahn unter den Kran, Teil bestellen, nach so vielen Sekunden anhalten) · weiche=1 (Abzweig)
##            gondel=nord|insel|sued (Gondel dorthin; gondelfahrt=insel:3 fährt mit dem Spieler so viele Sekunden dorthin)
##            maschine=eisen (vor die Stationsmaschine des Zweigs; maschine=eisen:1.2 hält die Show nach so vielen Sekunden an,
##            maschine=eisen:offen zeigt die offene Ausgabe mit den Meisterstücken, maschine=eisen:griff den Handgriff
##            am Pult. maschinenweite=2.6 Meter vor dem Pult, maschinenseite=1.0 daneben,
##            maschinenblick=0.4 Blick zwischen Maschine (0) und Pult (1), maschinennick=-5) · marke=steiger (Schichtmarke nehmen) · brett=1 (vor das Markenbrett)
##            meister=kristallmantel,kammerton (Meisterstücke: Zeichen am Ärmel) · druse=1 (die Drusen der Grube brechen)
##            kanal=12 (im Wetterkanal, kanalblick=gier:nick) · alarm=3 (Wachanlage scharf, Sekunden) · warte=4 (Wahlschalter)
##            werfer=2 (Wasserwerfer spritzt, Sekunden; werferblick=90:-8 = der Spieler steht selbst am Rohr)
##            bahn=4 (Schießbahn der Waffenkammer läuft so viele Sekunden; bahnliste=1 füllt die Bestenliste,
##            bahnalle=1 stellt danach alle Scheiben auf, zwei davon als Kumpel)
##            telefon=lohnhalle (vor das Telefon des Raums, es klingelt; telefon=lohnhalle:ohr hebt ab, Untertitel läuft;
##            telefonweite=1.6) · kamera=0.6 (vor einen Kameraschirm der Zeche, Gestalt so weit heran; kameraweite=1.2)
##            fernschreiben=1 (vor den Fernschreiber, er druckt; fernschreiben=2 liest es auch)
##            anzugraum=show:1.4 (Anzuggerüst mitten in der Show, Sekunde; show:1.4:innen = man steht selbst darin) ·
##            anzugraum=schub (Probelauf am Schubstand) · anzugraum=dock (vor der Schulterdrohne) · anzugraum=lauf (Lauf
##            auf der Prüfstrecke) · anzugraum=mark:3 (Mark-Leiter und Röhren bis Stufe 3)
##            anzugraum=duesen (Mark II: Schub aus der Ich-Sicht mit Düsen am Ärmel und HUD) · anzugraum=stampf (Druckring) · anzugraum=drohne (Mark III: Drohne, Raute, Schuss) · anzugraum=kuppel (Mark IV) · anzugraum=ueber (Mark V: Überladung läuft)
##            ansichten=name:x:z:gier:nick;name:x:z:gier:nick  (ohne: ein Foto vom Startpunkt; sechster Wert: Höhe des Bodens)
##            varianten="u.ssil_enabled:1|u.ssil_enabled:0,s:2" (je Ansicht ein Foto je Variante ohne neues Laden: u. = Eigenschaft
##            der Umgebung, r. = des Fensters, s = Güte der weichen Schatten; gilt weiter bis zur nächsten Variante)
## Blick: gier 0 = Norden (-z), 90 = Westen, -90 = Osten, 180 = Süden.

func _init() -> void:
	Lichtregie.unruhe_an = false   # kein zufälliges Zucken der Lampen im Foto
	Grubengrusel.an = false   # nichts Gewürfeltes im Foto (Lauernde, Schreckmomente, Ereignisse nur auf Wunsch)
	var argumente := OS.get_cmdline_user_args()
	var ordner := argumente[0] if argumente.size() > 0 else "/tmp"
	var wahl := {}
	for a in argumente.slice(1):
		var teile := a.split("=", true, 1)
		wahl[teile[0]] = teile[1] if teile.size() > 1 else "1"
	# auch bei sehr niedriger Bildrate (Software-Renderer) soll die Spielzeit normal weiterlaufen
	Engine.max_physics_steps_per_frame = 240
	if wahl.has("waffe"):
		# erst nach dem Laden der Einstellungen (Autoload) setzen, sonst gilt die gespeicherte Wahl
		var waffe: String = wahl.waffe
		(func(): Steuerung.startwaffe = waffe).call_deferred()
	if wahl.has("run"):
		Steuerung.modus = Steuerung.RUN
	if wahl.has("geister"):
		Steuerung.modus = Steuerung.GEISTER
	if wahl.has("sprache"):
		var sprache: String = wahl.sprache
		(func(): Sprache.setze(sprache)).call_deferred()
	if wahl.has("gamepad"):
		(func(): Steuerung.pad_aktiv = true; Steuerung.tasten_stand += 1).call_deferred()
	if wahl.has("lack"):
		# Lackierung der Waffen (frei geschaltet nur fürs Foto, nicht gespeichert)
		var lack: String = wahl.lack
		(func(): Steuerung.frei = true; Steuerung.herausforderungen.setze_lackierung(lack)).call_deferred()
	var karte: String = wahl.get("szene", "bunker")
	var pfad := Steuerung.MENUE if karte == "menue" else "res://maps/%s/%s.tscn" % [karte, karte]
	if karte == "kolonie":
		pfad = Steuerung.KOLONIE
		Schichtwechsel.befehl_fest = String(wahl.get("befehl", "-"))   # befehl=grubenbrand|kristallflut|…
		# vorrat=sprengmeisterei,kristallgarten: diese Räume auf ihre Bauplätze, die übrigen bleiben die alten (ohne: alle alt)
		Raumvorrat.fest = {}
		var vorrat: Array = String(wahl.get("vorrat", "")).split(",", false)
		for platz: String in Raumvorrat.PLAETZE:
			var liste: Array = Raumvorrat.PLAETZE[platz]
			Raumvorrat.fest[platz] = liste[0]
			for v: String in vorrat:
				if v in liste:
					Raumvorrat.fest[platz] = v
		Umbau.regeln_an = false   # kein Raumtausch von selbst; vorrat=herzkammer|kopfstand|riesenstube stellt falsche Räume hin
	change_scene_to_file.call_deferred(pfad)
	while current_scene == null or not current_scene.is_node_ready():
		await process_frame
	var szene := current_scene
	if szene is Hauptmenue:
		if wahl.has("editor"):
			# Waffeneditor offen, mit Ausrüstung aus aufsaetze= und resonanz=art:stufe (nur für das Foto, nicht gespeichert)
			var kennung: String = wahl.get("waffe", Steuerung.startwaffe)
			var teile := String(wahl.get("resonanz", ":0")).split(":")
			Steuerung.startwaffe = kennung
			Steuerung.ausruestung[kennung] = {"aufsaetze": Array(String(wahl.get("aufsaetze", "")).split(",", false)),
				"resonanz": teile[0], "stufe": int(teile[1]) if teile.size() > 1 else 1, "leiter": true}   # Stufe I bis X
			(szene as Hauptmenue).editor_oeffnen()
		if wahl.has("skilltree"):
			# Skilltree-Seite mit Beispielstand (nur für das Foto, nicht gespeichert)
			Steuerung.skilltree.splitter = 23
			Steuerung.skilltree.stufen = {"ruhige_hand": 3, "schnellgriff": 2, "kopfgeld": 1, "kaltes_blut": 1, "zaeh": 3, "lebensfunke": 2,
				"lange_beine": 1, "adrenalin": 1, "kernsinn": 2, "kernmagnet": 1}
			if wahl.has("skillseite"):   # weiter hinten im Spiel: Grundschicht voll, ein paar Tiefen-Perks und Schalter
				Steuerung.skilltree.splitter = 140
				for id: String in Skilltree.knoten_auf_seite(0):
					Steuerung.skilltree.stufen[id] = Skilltree.max_stufe(id)
				for id in ["kopfjaeger", "letzte_kugel", "atempause", "notration", "splitterspur", "kernlese", "konfetti", "quietschen", "habenichts"]:
					Steuerung.skilltree.stufen[id] = Skilltree.max_stufe(id)
				Steuerung.skilltree.an = {"kopfjaeger": true, "atempause": true, "splitterspur": true, "konfetti": true, "habenichts": true}
			var seite := Skillmenue.new()
			seite.menue = szene
			szene.add_child(seite)
			if wahl.has("skillseite"):
				seite.zeige_seite(int(wahl.skillseite))
		if wahl.has("einstellungen"):
			var seite := (szene as Hauptmenue).einstellungen_oeffnen()
			if wahl.has("tasten"):
				seite.tasten_oeffnen()
		if wahl.has("raumbuch"):
			var h := Herausforderungen.new()
			h.partie_melden({"kolonie": true, "welle": 7, "kills": 84}, Wellen.Stufe.NORMAL)
			h.abholen(null)
			h.gesehen = ["herzkammer"]
			Steuerung.herausforderungen = h
			(szene as Hauptmenue).raumbuch_oeffnen()
		if wahl.has("herausforderungen"):
			# Seite mit Beispielstand (nur für das Foto, nicht gespeichert)
			var h := Herausforderungen.new()
			h.partie_melden({"welle": 11, "kills": 84, "kopfschuesse": 37, "punkte": 9450, "zeit": 840.0}, Wellen.Stufe.NORMAL)
			h.partie_melden({"run": true, "abschnitte": 2, "kills": 61, "zeit": 700.0}, Wellen.Stufe.NORMAL)
			h.grube_melden(1340, 6)
			h.abholen(null)
			h.setze_lackierung("rost")
			Steuerung.herausforderungen = h
			(szene as Hauptmenue).bestwerte_oeffnen()
		var bis := Time.get_ticks_msec() + int(float(wahl.get("warten", "1.0")) * 1000.0)
		while Time.get_ticks_msec() < bis:
			await process_frame
		get_root().get_texture().get_image().save_png("%s/menue.png" % ordner)
		print("Foto: %s/menue.png" % ordner)
		quit()
		return
	if szene is Bunker and not wahl.has("welle"):
		(szene as Bunker).regie.set_physics_process(false)   # ohne Zombies, damit niemand stört
	var spieler: Spieler = szene.find_children("*", "Spieler", true, false)[0]
	if wahl.has("welle") or wahl.has("boss"):
		spieler.gesundheit.wert = 1.0e9   # fürs Foto unverwundbar (gleich zu Beginn: langsame Bilder lassen viel Spielzeit vergehen)
	for i in 10:
		await process_frame
	if wahl.has("strom") and szene is Bunker:
		(szene as Bunker).licht.strom_an()
	if wahl.has("kammertuer") and szene is Bunker:
		# Siegeltür einer Geheimkammer offen (kammertuer=kapelle, Kennung aus Nebenraeume.KAMMERN), gleich ganz unten
		for t: Geheimtuer in (szene as Bunker).nebenraeume.tueren:
			if t.name == "Siegel_" + String(wahl.kammertuer):
				t.oeffnen()
				t.fahrt.custom_step(Geheimtuer.DAUER + 0.1)
	if wahl.has("boerse") and szene is Bunker:
		# Tiefe Börse (markt/boersenbau.gd): boerse=halle|tor|grube|buden|stuhl|kopfgeld|tresor, toruhr=45 stellt die Uhr
		var b := szene as Bunker
		var m := b.nebenraeume._ziel("markt")
		var blicke := {"halle": [Vector3(-1.5,2.2,-8.6),Vector3(2.5,1.6,2.0)], "tor": [Vector3(0.6,0,-4.6),Vector3(0,3.0,-9.8)],
			"grube": [Vector3(-6.6,0,0.8),Vector3(0,1.9,0.8)], "buden": [Vector3(4.6,0,-1.5),Vector3(10.6,1.5,2.4)],
			"stuhl": [Vector3(8.9,0,-4.3),Vector3(10.2,1.3,-7.4)], "kopfgeld": [Vector3(-6.5,0,5.6),Vector3(-7.5,1.5,9.8)],
			"tresor": [Vector3(-6.6,0,-5.0),Vector3(-12.6,1.4,-6.2)], "sued": [Vector3(1.5,2.2,8.8),Vector3(-1.0,1.8,-2.0)],
			"bar": [Vector3(3.6,0,4.2),Vector3(5.6,1.5,9.8)], "wechsel": [Vector3(-0.2,0,5.4),Vector3(-1.5,1.5,9.8)],
			"presse": [Vector3(-7.2,0,1.6),Vector3(-11.6,1.6,0.0)]}
		var blick: Array = blicke.get(String(wahl.boerse), blicke.halle)
		_quest_hin(spieler,m+blick[0],m+blick[1])
		if wahl.has("toruhr"):
			b.nebenraeume.boerse.uhr.rest = float(wahl.toruhr)
			b.nebenraeume.boerse.uhr._zeigen()
		for i in 12:
			await process_frame
		get_root().get_texture().get_image().save_png("%s/boerse_%s.png" % [ordner,wahl.boerse])
		quit()
		return
	var umbau: Umbau = (szene as Bunker).anker.get("umbau") if szene is Bunker else null
	if umbau:
		for platz: String in umbau.plaetze:
			for v: String in String(wahl.get("vorrat", "")).split(",", false):
				if v in Raumvorrat.TRAEUME[platz]:
					umbau.schalten(platz, v)
		if wahl.has("tuer"):   # tuer=falsch: Schild auf 6, tuer=auf: alle Raumtüren stehen offen
			for platz: String in umbau.plaetze:
				for t: Raumtuer in umbau.plaetze[platz].tueren:
					t.falsch_setzen(wahl.tuer == "falsch", false)
					if wahl.tuer == "auf":
						t.set_physics_process(false)
						t.offen = 1.0
						t._stellen()
	if wahl.has("falle") and szene is Bunker and (szene as Bunker).anker.has("schaltanlage"):
		# falle=1,2,3|voll: Stromfallen der Schaltwarte stehen unter Strom (kolonie/schaltanlage.gd; mit vorrat=schaltwarte)
		var anlage: Schaltanlage = (szene as Bunker).anker.schaltanlage
		for i: String in ("4" if wahl.falle == "voll" else String(wahl.falle)).split(","):
			anlage.ziehen(clampi(int(i) - 1, 0, 3))
		for f in anlage.fallen:
			if f.an:
				f.rest = 9999.0
	if wahl.has("schichtwechsel") and szene is Bunker:
		# Schichtwechsel in Bajos Börse (kolonie/schichtwechsel.gd): schichtwechsel=tafel|schmelze|gestell|halle
		var b := szene as Bunker
		var w := b.schichtwechsel
		w.wurf_fest = 3
		w.einlass()
		w.dichtmachen()
		w.karte_waehlen(1)
		var m := Schichtwechsel.ankunft() - Boersenbau.ANKUNFT
		var blicke := {"tafel": [Schichtbau.TAFEL + Vector3(0.3, 0, -2.6), Schichtbau.TAFEL + Vector3(0, 1.6, 0)],
			"schmelze": [Schichtbau.SCHMELZE + Vector3(-0.3, 0, -2.5), Schichtbau.SCHMELZE + Vector3(0.3, 1.3, 0)],
			"gestell": [Schichtbau.SCHMELZE + Vector3(-0.9, 0, -1.9), Schichtbau.SCHMELZE + Vector3(-0.85, 1.3, 0)],
			"halle": [Boersenbau.ANKUNFT + Vector3(-0.8, 0, -0.6), Vector3(0, 1.4, -3.0)]}
		var blick: Array = blicke.get(String(wahl.schichtwechsel), blicke.halle)
		_quest_hin(spieler, m + blick[0], m + blick[1])
		if wahl.get("hud", "1") == "0":
			for ebene in szene.find_children("*", "CanvasLayer", true, false):
				(ebene as CanvasLayer).visible = false
			spieler.waffe.visible = false
		for i in 12:
			await process_frame
		get_root().get_texture().get_image().save_png("%s/schichtwechsel_%s.png" % [ordner, wahl.schichtwechsel])
		quit()
		return
	if wahl.has("saal") and szene is Bunker:
		# Bajos Spielsaal (markt/spielsaal/saalbau.gd): saal=tuer|eingang|poker|blackjack|rad|kessel|aufzug|sued, saalzug=1 mitten im Spiel
		var b := szene as Bunker
		var saal := b.nebenraeume.boerse.saal
		var zug := wahl.has("saalzug")
		saal.tuer.oeffnen(not wahl.saal == "tuer" or not zug)
		var blicke := {
			"tuer": [saal.tuer.global_position + saal.tuer.global_basis.z * 4.2 + saal.tuer.global_basis.x * 1.6, saal.tuer.global_position + Vector3(0, 1.5, 0)],
			"eingang": [saal.tuer.global_position - saal.tuer.global_basis.z * 3.4, saal.poker_mitte + Vector3(0, 0.9, 0)],
			"poker": [saal.poker_mitte + Vector3(3.2, 0, 1.6), saal.poker_mitte + Vector3(-0.6, 0.9, 0)],
			"blackjack": [saal.blackjack_mitte + Vector3(-0.6, 0, -2.8), saal.blackjack_mitte + Vector3(0, 0.9, 0.3)],
			"rad": [saal.rad.global_position + Vector3(0.8, 0, 2.6), saal.rad.global_position + Vector3(0, 1.4, 0)],
			"kessel": [saal.kessel.global_position + Vector3(0.9, 0, 2.1), saal.kessel.global_position + Vector3(0, 1.3, 0)],
			"aufzug": [saal.aufzug.global_position + Vector3(2.9, 0, 0.9), saal.aufzug.global_position + Vector3(0, 1.2, 0)],
			"sued": [saal.rad.global_position + Vector3(-1.0, 0.3, 1.2), saal.blackjack_mitte + Vector3(-3.0, 0.8, 0)]}
		var blick: Array = blicke.get(String(wahl.saal), blicke.poker)
		_quest_hin(spieler, blick[0], blick[1])
		b.schicht.kristalle = 40
		if zug:
			match String(wahl.saal):
				"rad":
					for f: String in ["rot", "rot", "rot", "rot", "gruen", "schwarz", "schwarz"]:
						saal.rad.setzen(f)
					saal.rad.drehen()
				"kessel":
					for i in 4:
						saal.kessel.waehlen()
					saal.kessel.wurf_fest = 1.0
					saal.kessel.anheizen()
					saal.kessel.zeit = Saalplan.KESSEL_ZEIT * 0.86
				"aufzug":
					saal.aufzug.waehlen()
					saal.aufzug.wurf_fest = 100
					saal.aufzug.bestellen()
				"poker":
					# am Tisch sitzen, eine Hand bis zum Flop (brett=5 bis zum River)
					var t := saal.poker
					t.eroeffnen(Pokertisch.frei_regeln(10, Poker.BLINDS[0], 30.0, "schnell", String(wahl.get("variante", "holdem"))))
					t.ki_fest = "mitgehen"
					t.platz_nehmen(spieler, 2)
					t.stapel_fest = [40, 24, 3, 33, 43, 21, 35, 0, 18, 41, 10, 38, 45]   # du K♥ 10♥, Brett 7♥ 4♣ D♠ A♦ 8♣
					for i in 1800:
						await process_frame
						if t.runde.laeuft() and t.runde.tisch.size() >= int(wahl.get("brett", 3)) and t._schlange.is_empty():
							break
						if t.mein_zug() and not t.zug("schieben"):
							t.zug("mitgehen")
					for i in 40:
						t.uhr = 0.0   # langsame Bilder: die Bedenkzeit nicht ablaufen lassen
						await process_frame
					Engine.time_scale = 0.0
				"blackjack":
					# am Ring 1 stehen, Einsatz liegt, Hand läuft (Ass + 7 gegen eine 10)
					var t := saal.bj_tisch
					t.antreten(spieler, 1)
					t.einsatz_weiter(1)
					t.einsatz_weiter(1)
					t.karten_fest = [12, 8, 31, 22]
					t.bereit(1)
					for i in 1800:
						await process_frame
						if t.phase == "spiel" and t._schlange.is_empty() and t._warte <= 0.0:
							break
					for i in 30:
						t.uhr = 0.0   # langsame Bilder: die Bedenkzeit nicht ablaufen lassen
						await process_frame
					Engine.time_scale = 0.0
				"tische":
					b.klub.betreten(spieler, "tische")
				"lohntuete":
					var t := saal.poker
					t.eroeffnen(Pokertisch.haus_regeln("lohntuete"))
					t.platz_nehmen(spieler, 2)
					for i in Poker.SITZE:
						if i != 2:
							t.runde.sitze[i].chips = 0
					t._hand_ende()
		var warten := float(wahl.get("warte", 8.0 if wahl.saal == "aufzug" else (1.4 if wahl.saal == "tuer" else 0.6)))
		for i in roundi(warten * 60.0):
			await process_frame
			if zug and wahl.saal == "aufzug" and saal.aufzug._deckel.rotation.x < deg_to_rad(-100.0):
				Engine.time_scale = 0.0   # langsame Bilder: anhalten, bevor die Klappe wieder zufällt
				for j in 3:
					await process_frame
				break
		get_root().get_texture().get_image().save_png("%s/saal_%s%s.png" % [ordner, wahl.saal, "_zug" if zug else ""])
		quit()
		return
	if wahl.has("markt") and szene is Bunker:
		var b := szene as Bunker
		var m := b.nebenraeume._ziel("markt")
		_quest_hin(spieler,m+Vector3(7.6,0,1.6),m+Vector3(11.5,1.5,1.6))
		for i in 6:
			await process_frame
		if wahl.markt != "schieber":
			var k := b.klub
			b.schicht.kristalle = 6
			k.ruf = 4
			k.los.seed = 9
			var casino: bool = wahl.markt in ["casino", "blackjack", "runde"]
			k.betreten(spieler,"casino" if casino else "bajo")
			match String(wahl.markt):
				"hinterzimmer": k._hinten()
				"waren", "jobs": k.menue(wahl.markt)
				"sektor": k.menue("null")
				"stuhl", "stuhl_leer":
					if wahl.markt == "stuhl":
						b.konto.stand = 30000
						b.schicht.kristalle = 14
						b.nacht.kaufen(Implantate.PHANTOM)
						b.nacht.kaufen(Implantate.ADRENALIN)
						b.nacht.nachschaerfen(Implantate.PHANTOM)
						b.konto.stand = 5200
					k.menue("stuhl")
					if wahl.has("rollen"):
						await process_frame
						k.rollen.scroll_vertical = int(wahl.rollen)
				"tauschtisch": k._tausch()
				"blackjack": k._geben()
				"runde":
					k._geben()
					k._halten()
		for i in 8:
			await process_frame
		get_root().get_texture().get_image().save_png("%s/%s.png" % [ordner,wahl.markt])
		quit()
		return
	if wahl.has("schleuse") and szene is Bunker:
		await _schleuse_zeigen(szene as Bunker, wahl)
	if wahl.has("anzugraum") and szene is Bunker:
		await _anzugraum_zeigen(szene as Bunker, spieler, wahl)
	if wahl.has("kammer") and szene is Bunker:
		# Geheimkammer: kammer=1 tippt den Code (Tür offen), kammer=pad zeigt das Zahlenpad mit zwei getippten Stellen
		var schloss := (szene as Bunker).zahlenschloss
		if String(wahl.kammer) == "pad":
			schloss._bedienen(spieler)
			schloss.eingeben(1)
			schloss.eingeben(8)
		else:
			for z in Geheimkammer.CODE:
				schloss.eingeben(int(z))
	if wahl.has("welle") and szene is Bunker:
		(szene as Bunker).regie._pause = 0.0
	if szene is Bunker and (szene as Bunker).regie is RunRegie:
		var run := (szene as Bunker).regie as RunRegie
		if wahl.has("karten"):
			run.ziel_erfuellt()
		if wahl.has("boss"):
			run.boss_wecken()
			run.boss.festnieten(1000.0)   # fürs Foto an Ort und Stelle (kein Ansturm)
			run.reaktorwesen.process_mode = Node.PROCESS_MODE_DISABLED
		if wahl.has("siegel"):
			run.abschnitte_geschafft = Run.anzahl() - 1
			run.abschnitt_starten(Run.anzahl() - 1)
			run.versiegeln_starten()
			run.sekunden = 0.4 * float(Run.abschnitt(run.abschnitt).menge)
			run.stand = Run.prozent(run.abschnitt, run.sekunden)
			run._ziel_melden()
	if wahl.has("module"):
		for id in String(wahl.module).split(","):
			spieler.modul_einsetzen(id)
	if wahl.has("schild"):
		spieler.anzug.schild_laden()
	if wahl.has("aufsaetze"):
		for id in String(wahl.aufsaetze).split(","):
			spieler.waffe.aufsatz_anbringen(id)
	if wahl.has("resonanz"):   # Resonanz an der Waffe in der Hand (resonanz=zeitriss:2)
		var teile := String(wahl.resonanz).split(":")
		spieler.waffe.resonanz_setzen(teile[0], int(teile[1]) if teile.size() > 1 else 1)
	if wahl.has("waffenstufe"):   # Waffenstufe I bis X (Endbild ab IV, VII, X); Art aus resonanz=, sonst Singularität
		var art := String(wahl.get("resonanz", "singularitaet")).split(":")[0]
		spieler.waffe.stufe_setzen(art, int(wahl.waffenstufe))
		if wahl.has("takt"):
			spieler.waffe.takt = int(wahl.takt)
			spieler.waffe.sonder_geladen = wahl.has("geladen")
	if wahl.has("zielen"):
		spieler.waffe.zielen = 1.0
		spieler.waffe.set_process(false)
		spieler.waffe.position = spieler.waffe.position_visier()
		spieler.waffe.rotation = Vector3.ZERO
		spieler.kamera.fov = spieler.waffe.werte.fov_visier
	if wahl.has("nahkampf"):
		spieler.nahkampf.geben(String(wahl.nahkampf), false)
	var ende := Time.get_ticks_msec() + int(float(wahl.get("warten", "1.0")) * 1000.0)
	while Time.get_ticks_msec() < ende:
		await process_frame
	if wahl.has("hieb"):
		await _hieb_zeigen(szene, spieler, String(wahl.get("hiebart", "")), float(wahl.hieb), wahl.has("hiebziel"))
	var schuesse := int(wahl.get("schuesse", "0"))
	for i in schuesse:
		if i == schuesse - 1 and wahl.has("standbild"):
			# standbild=1: Mündungsbild des letzten Schusses festhalten (unter Xvfb dauert ein Bild Sekunden,
			# time_scale gilt erst ab dem übernächsten Bild)
			Engine.time_scale = 0.002
			for j in 2:
				await process_frame
		spieler.waffe._abklingen = 0.0
		spieler.waffe.schiessen()
		for j in 3:
			await process_frame
	if is_instance_valid(spieler.waffe._endbild):   # Endbild: Spektakel fürs Foto
		var eb := spieler.waffe._endbild
		if wahl.has("hitze"):
			eb._hitze = float(wahl.hitze)
		if wahl.has("wow"):
			eb.wow(1.0)
		var zeit := -1.0
		if wahl.has("aufbau") or wahl.has("besichtigen"):
			# in Spielzeit bis zur gewünschten Sekunde (unter Xvfb dauert ein Bild Sekunden: Zeitlupe, ab dem übernächsten Bild)
			Engine.time_scale = 0.03
			for j in 2:
				await process_frame
		if wahl.has("aufbau"):   # Aufstiegs-Show bis zu dieser Sekunde
			eb.aufbauen()
			zeit = float(wahl.aufbau)
		elif wahl.has("besichtigen"):   # Waffe besichtigen bis zu dieser Sekunde
			spieler.waffe.inspektion = 2.8
			zeit = float(wahl.besichtigen)
		var gezaehlt := 0.0
		while zeit >= 0.0 and gezaehlt >= 0.0 and gezaehlt < zeit:
			await process_frame
			gezaehlt = eb._aufbau if wahl.has("aufbau") else 2.8 - spieler.waffe.inspektion
		if zeit >= 0.0:
			spieler.waffe.set_process(false)
			eb.set_process(false)
			Engine.time_scale = 1.0
	if wahl.has("laden"):
		# Nachladen bis zum Anteil laden=0.4 (Magazinwechsel) bzw. bis zum Takt laden=1.5 (Patrone für Patrone), dann anhalten
		var w := spieler.waffe
		w.magazin.inhalt = 0
		w.nachladen()
		var bis := float(wahl.laden)
		while w.laedt_nach and (w._lade_takt if w.werte.einzeln_laden else w._lade_phase) < bis:
			await process_frame
		w.set_process(false)
		if w._lade_tween:
			w._lade_tween.pause()
	if wahl.has("pause") or wahl.has("einstellungen"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		paused = true
		for i in 3:
			await process_frame
		if wahl.has("einstellungen"):
			var p := szene.find_children("*", "Pausenmenue", true, false)[0] as Pausenmenue
			p.einstellungen_oeffnen()
			if wahl.has("tasten"):
				p.seite.tasten_oeffnen()
		for i in 40:
			await process_frame
	if wahl.has("stimmwerk") and szene is Bunker:
		await _stimmwerk_zeigen(szene as Bunker, spieler, String(wahl.stimmwerk), float(wahl.get("stimmzeit", "2.5")), wahl)
	if wahl.has("pult") and szene is Bunker and not wahl.has("ansichten"):
		wahl["ansichten"] = _pult_blick(szene as Bunker, int(wahl.pult), float(wahl.get("pultweite", "1.0")))
	if wahl.has("ruestwerk") and szene is Bunker:
		await _ruestwerk_zeigen(szene as Bunker, spieler, String(wahl.ruestwerk), wahl)
	if wahl.has("wirkung"):
		wahl_zeitlupe = float(wahl.get("zeitlupe", "1.0"))
		wahl_wirkbilder = int(wahl.get("wirkbilder", "0"))
		await _wirkung_zeigen(szene, spieler, String(wahl.wirkung), float(wahl.get("wirkzeit", "0.8")))
	if szene is Bunker and (szene as Bunker).regie is Geisterregie:
		await _geister_zeigen(szene as Bunker, wahl)
	if wahl.has("gegner"):
		await _gegner_zeigen(szene, spieler, String(wahl.gegner).split(","), wahl)
	if szene is Bunker and (wahl.has("bahn") or wahl.has("bahnort") or wahl.has("sitz") or wahl.has("kran") or wahl.has("gondel") or wahl.has("weiche")):
		await _fuhrpark_zeigen(szene as Bunker, spieler, wahl)
	if szene is Bunker and (wahl.has("maschine") or wahl.has("marke") or wahl.has("brett") or wahl.has("meister") or wahl.has("druse")):
		await _schicht_zeigen(szene as Bunker, spieler, wahl)
	if szene is Bunker and (wahl.has("lauerer") or wahl.has("ereignis") or wahl.has("grubenlampe")):
		await _grusel_zeigen(szene as Bunker, spieler, wahl)
	if szene is Bunker and wahl.has("quest"):
		await _quest_zeigen(szene as Bunker, spieler, wahl)
	if szene is Bunker and wahl.has("kampf"):
		# Kampfzeiger (ui/kampfzeiger.gd): kampf=serie:ladung, z. B. kampf=12:0.7 (Serie 12, Ausraster zu 70 % geladen)
		var teile := String(wahl.kampf).split(":")
		(szene as Bunker).schicht.serie = int(teile[0])
		if teile.size() > 1:
			spieler.waffe.stufe_setzen("ueberspannung", 9, "zwilling")
			spieler.waffe.ausraster = int(float(teile[1]) * Waffenleiter.AUSRASTER_KILLS)
		for kind in (szene as Bunker).hud.get_children():
			if kind is Kampfzeiger:
				kind._deckung = 1.0
				kind._ladung = kind.ladung()
	if szene is Bunker and wahl.has("chor"):
		# Geschichte „Der Chor“: chor=funk (Grubenfunk, die Geschichte schläft noch)|turbine|boss|chorwelle|laden|fahrt|warte|mast|laden3|direktor|verstaerker (nummer=0..2)|wahl|ausfahrt, pegel=0.6, funk=start (Kennung aus Chorwerk.FUNK)
		var c := (szene as Bunker).chor
		(szene as Bunker).nebenraeume.startwahl[0].aktiv = false
		if String(wahl.chor) != "funk":
			c.annehmen()   # die Geschichte ist freiwillig; chor=funk zeigt den Grubenfunk, solange sie noch schläft
		match String(wahl.chor):
			"funk":
				var f := c.funkgeraet.global_position
				spieler.global_position = Vector3(f.x + 0.35, 0.05, f.z - 1.7)
				spieler._blick = Vector2(168.0, 2.0)
			"turbine":
				c.vorspulen(Chor.Schritt.TURBINE)
				c.logik.turbine = Chor.TURBINE_DAUER * 0.62
				var g := (szene as Bunker).licht.generator
				spieler.global_position = Vector3(g.x - 6.0, 0.05, g.z - 1.0)
				spieler._blick = Vector2(90.0, -4.0)
			"boss":
				c.vorspulen(Chor.Schritt.OBERSTEIGER)
			"chorwelle":
				c.logik.pegel = 1.0
				c.logik.chorwelle = true
			"laden", "fahrt", "warte":
				# Kapitel 2: Bombe am Reaktor (laden), auf der Bahn (fahrt) oder oben, Warte dran (warte)
				var bis: int = {"laden": Chor.Festung.LADEN, "fahrt": Chor.Festung.FAHRT, "warte": Chor.Festung.WARTE}[String(wahl.chor)]
				c.vorspulen_festung(bis)
				var bahn := (szene as Bunker).bahn
				var blick_auf: Vector3 = c._lager.global_position if String(wahl.chor) == "laden" and c._lager != null else bahn.global_position
				var quer := Vector3(1, 0, 0) if bahn == null else bahn.global_basis.x.normalized()
				var stand := blick_auf + quer * 3.6 + Vector3(0, 0.05, 0)
				spieler.global_position = Vector3(stand.x, blick_auf.y + 0.05, stand.z)
				if String(wahl.chor) == "fahrt" and bahn != null and c.fracht != null:
					# auf dem Gleis hinter der Bahn stehen und auf die Fracht schauen
					blick_auf = c.fracht.global_position + Vector3(0, 0.4, 0)
					var hinten := bahn.netz.punkt(bahn.gleis, bahn.s - 4.5)
					spieler.global_position = hinten + Vector3(0, 0.05, 0)
				var hin := blick_auf - (spieler.global_position + Vector3(0, 1.6, 0))
				spieler._blick = Vector2(rad_to_deg(atan2(-hin.x, -hin.z)), rad_to_deg(atan2(hin.y, Vector2(hin.x, hin.z).length())))
			"mast", "laden3", "direktor", "verstaerker":
				# Kapitel 3: der wache Sendemast (mast), kurz vor dem Puls (laden3) oder der Direktor davor (direktor)
				var bis3: int = Chor.Sender.DIREKTOR if String(wahl.chor) == "direktor" else Chor.Sender.VERSTAERKER
				c.vorspulen_sender(bis3)
				var mast := c.mast
				if mast != null:
					var raum: Rect2 = BunkerPlan.raum("direktion").rechteck
					var stand := Vector3(raum.get_center().x - 3.0, mast.global_position.y + 0.05, raum.get_center().y - 5.0)
					spieler.global_position = stand
					var auf := mast.global_position + Vector3(0, 2.6, 0)
					if String(wahl.chor) == "verstaerker" and not mast.verstaerker.is_empty():
						var v := mast.verstaerker[int(wahl.get("nummer", "2"))]
						auf = v.global_position + v.global_basis * Vector3(0, 0.55, 0.2)
						stand = auf + v.global_basis * Vector3(0, -1.0, 3.2)
						stand.y = mast.global_position.y + 0.05
						spieler.global_position = stand
					if String(wahl.chor) == "laden3":
						c.logik.puls_bis = 1.5
						c.logik.puls_warnt = true
						mast.laden(true)
					elif String(wahl.chor) == "direktor":
						c.direktor_rufen()
						if is_instance_valid(c.direktor):
							c.direktor.set_physics_process(false)
							auf = c.direktor.global_position + Vector3(0, 1.8, 0)
					var hin := auf - (stand + Vector3(0, 1.6, 0))
					spieler._blick = Vector2(rad_to_deg(atan2(-hin.x, -hin.z)), rad_to_deg(atan2(hin.y, Vector2(hin.x, hin.z).length())))
			"wahl", "ausfahrt":
				# Finale: die Bombe an der Haspel, Wahl offen (wahl) oder scharf mit laufender Zündung (ausfahrt)
				c.vorspulen_finale(Chor.Finale.AUSFAHRT if String(wahl.chor) == "ausfahrt" else Chor.Finale.WAHL)
				if String(wahl.chor) == "ausfahrt":
					c.logik.ausfahrt = 57.0
				var bombe: Vector3 = c.zuendung.global_position if c.zuendung != null else c._haspel_ort()
				var stand := BunkerPlan.krater_mitte() + Vector3(0.6, BunkerPlan.INSEL_Y + 0.05, 0.4)
				spieler.global_position = stand
				var hin := bombe + Vector3(0, 0.6, 0) - (stand + Vector3(0, 1.6, 0))
				spieler._blick = Vector2(rad_to_deg(atan2(-hin.x, -hin.z)), rad_to_deg(atan2(hin.y, Vector2(hin.x, hin.z).length())))
		if wahl.has("pegel"):
			c.logik.pegel = float(wahl.pegel)
		for kind in (szene as Bunker).hud.get_children():
			if kind is Chorpegel:
				kind._gezeigt = -1.0   # gleich auf dem echten Stand, nicht hinterherlaufend
		if String(wahl.chor) != "funk" or wahl.has("funk"):
			c.funk(String(wahl.get("funk", "turbine")))
	if szene is Bunker and (wahl.has("kanal") or wahl.has("alarm") or wahl.has("warte") or wahl.has("werfer") or wahl.has("bahn")):
		await _werk_zeigen(szene as Bunker, spieler, wahl)
	if szene is Bunker and (wahl.has("telefon") or wahl.has("kamera") or wahl.has("fernschreiben")):
		await _verwaltung_zeigen(szene as Bunker, spieler, wahl)
	if wahl.get("hud", "1") == "0":
		# Raumfotos ohne Anzeigen und ohne Waffe in der Hand
		for ebene in szene.find_children("*", "CanvasLayer", true, false):
			(ebene as CanvasLayer).visible = false
		spieler.waffe.visible = false
	if wahl.has("mk") and szene is Bunker and (szene as Bunker).anker.get("wandel") != null:
		# Wandel der Kolonie (kolonie/wandel.gd): mk=2|3 zeigt den Akt, z. B. die Armory 09 als Mk II bzw. Mk III
		((szene as Bunker).anker.wandel as Wandel).akt_setzen(int(wahl.mk))
		for i in 4:
			await process_frame
	if wahl.has("hell"):
		# Arbeitslicht nur für die Sichtkontrolle der Formen (Xvfb zeigt die Grube sonst fast schwarz)
		for we in szene.find_children("*", "WorldEnvironment", true, false):
			var u := (we as WorldEnvironment).environment
			u.ambient_light_color = Color(0.8, 0.82, 0.85)
			u.ambient_light_energy = float(wahl.hell)
	var ansichten: PackedStringArray = String(wahl.get("ansichten", "start")).split(";")
	for ansicht in ansichten:
		var t := ansicht.split(":")
		if t.size() >= 4:
			# sechster Wert: Höhe des Bodens (12 = obere Etage), z. B. leitstand:-3:-9:30:0:12
			spieler.global_position = Vector3(float(t[1]), 0.05 + (float(t[5]) if t.size() > 5 else 0.0), float(t[2]))
			spieler.velocity = Vector3.ZERO
			spieler.reset_physics_interpolation()
			spieler._blick = Vector2(float(t[3]), float(t[4]) if t.size() > 4 else 0.0)
		if geister_schemen and szene is Bunker:
			for alt in szene.find_children("*", "Schemen", true, false):
				alt.queue_free()
			for i in 2:
				await process_frame
			var g := (szene as Bunker).regie as Geisterregie
			var zufall := RandomNumberGenerator.new()
			zufall.seed = 5
			var s := Schemen.erscheinen(szene, spieler, g.lampe, zufall)
			if s:
				s.set_process(false)   # steht still, auch im Lampenkegel
		var schild := int(wahl.get("schild", "0"))
		if schild >= 2:
			# Prallschild: einen Schlag von vorn rechts abfangen (schild=3: mit der letzten Ladung), in Zeitlupe festhalten
			for i in 4:
				await process_frame
			Engine.time_scale = 0.004   # unter Xvfb dauert ein Bild Sekunden (gilt erst ab dem übernächsten Bild)
			for i in 2:
				await process_frame
			if schild >= 3:
				spieler.anzug.schild = 1
			spieler.tarnung.uhr += 1.0
			var vorn := -spieler.kamera.global_basis.z
			spieler.schaden_nehmen(10.0, spieler.global_position + vorn * 1.0 + spieler.kamera.global_basis.x * 0.5)
		if wahl.has("helm") and spieler.kopflampe:
			var h: Array = spieler.waffe.find_children("*", "Haende", true, false)
			for i in 4:
				await process_frame
			Engine.time_scale = 0.01
			for i in 2:
				await process_frame
			spieler.kopflampe.schalten()
			spieler.kopflampe.schalten()
			for i in 40:
				await process_frame
				if h.is_empty() or (h[0] as Haende)._griff >= 0.24 or (h[0] as Haende)._griff < 0.0:
					break
		# Fahrzeuge blenden sich im Takt selbst ein und aus: nach dem Ortswechsel etwas länger warten
		for i in (14 if wahl.has("gondel") or wahl.has("bahn") or wahl.has("bahnort") else 4):
			await process_frame
		var varianten := String(wahl.get("varianten", "")).split("|")
		for i in varianten.size():
			if varianten.size() > 1:
				_variante(varianten[i])
				for j in int(wahl.get("nach", "14")):
					await process_frame
			var ziel := "%s/%s%s.png" % [ordner, t[0], "_%d" % i if varianten.size() > 1 else ""]
			get_root().get_texture().get_image().save_png(ziel)
			print("Foto: ", ziel)
		if wahl.has("helm"):
			Engine.time_scale = 1.0
		if schild >= 2:
			Engine.time_scale = 1.0
			spieler.anzug.schild = 0
			spieler.anzug.schild_laden()
	quit()


var wahl_wirkbilder := 0   ## wirkbilder=48: Foto nach so vielen Bildern (mit --fixed-fps 60 genau 0,8 s Spielzeit)
var wahl_zeitlupe := 1.0   ## zeitlupe=0.03: Spieltempo während der Wirkung (Explosionen festhalten)


## Nahkampf fürs Foto: Schlag beginnen und beim Anteil anhalten. Ohne Ziel wird die Pose gesetzt; mit Ziel steht ein
## Zombie vor dem Spieler und der Schlag läuft in Zeitlupe bis dorthin (mit Treffer, Blut und Taumeln).
func _hieb_zeigen(welt: Node3D, sp: Spieler, art: String, anteil: float, mit_ziel: bool) -> void:
	var nk := sp.nahkampf
	if mit_ziel:
		var vorne := -sp.kamera.global_basis.z
		vorne.y = 0.0
		vorne = vorne.normalized()
		var z := Zombie.new().einrichten({"sorte": ZombieKoerper.VARIANTEN[0], "leben": 1.0e6, "tempo": 1.0,
			"gang": Wellen.Gang.SCHLURFEN, "schaden": 0.0, "ziel": sp})
		welt.add_child(z)
		z.global_position = sp.global_position + vorne * 1.5
		z.rotation.y = atan2(-vorne.x, -vorne.z)
		z._aufgetaucht()
		z.set_physics_process(false)
		for i in 6:
			await process_frame
	Steuerung.fangen()
	nk.schlagen()
	if art != "":
		nk._art = art
		nk._start = Schwung.UNTEN.duplicate()
	if mit_ziel:
		var lauf := nk._art
		Engine.time_scale = 0.02
		while nk.art() != "" and nk._t < anteil:
			await process_frame
		Engine.time_scale = 0.0001
		nk.set_process(false)
		# Der erste Treffer baut Shader (langes Bild): der Schlag springt dann weit. Zurück auf den gewünschten Anteil.
		nk._art = lauf
		nk._t = anteil
		nk._pose = Schwung.pose(lauf, anteil, nk._start, nk._ruhe())
		nk._raus = 0.0
		nk._weg = 1.0
		nk.visible = true
	else:
		nk._t = anteil
		nk._getroffen = true
		nk._pose = Schwung.pose(nk._art, anteil, nk._start, nk._ruhe())
		nk.set_process(false)
		for i in 8:
			nk._weg = 1.0
			await process_frame
	nk._zeigen(1.0)


## Gegner fürs Foto: die genannten Sorten, Spezialgegner und Bosse in einer Reihe vor dem Spieler, zu ihm gedreht.
## Sie bekommen ihr Verhalten (Lampen, Spulen …), bewegen sich aber nicht vom Fleck.
func _gegner_zeigen(welt: Node3D, sp: Spieler, liste: PackedStringArray, w: Dictionary) -> void:
	if welt is Bunker:
		(welt as Bunker).regie.set_physics_process(false)   # keine Welle dazwischen
		var raum := BunkerPlan.raum(String(w.get("gegnerraum", "")))
		if not raum.is_empty():
			var r: Rect2 = raum.rechteck
			sp.global_position = Vector3(r.get_center().x, float(raum.y) + 0.05, r.get_center().y + r.size.y * 0.3)
			sp.velocity = Vector3.ZERO
			sp.reset_physics_interpolation()
			sp._blick = Vector2.ZERO
			for i in 12:
				await process_frame
	var vorne := -sp.kamera.global_basis.z
	vorne.y = 0.0
	vorne = vorne.normalized()
	var seite := vorne.cross(Vector3.UP)
	var weite := float(w.get("gegnerweite", "6"))
	var abstand := 1.5 if liste.size() > 4 else 2.0
	for i in liste.size():
		var art := liste[i]
		var werte := {"sorte": art, "leben": 1.0e6, "tempo": 1.0, "gang": Wellen.Gang.SCHLURFEN, "schaden": 0.0, "ziel": sp,
			"verwest": w.has("verwest")}
		if Bosse.ARTEN.has(art):
			werte = Bosse.werte(art, Wellen.Stufe.NORMAL, 5, sp)
			werte.leben = 1.0e6
			werte.schaden = 0.0
		elif Spezialgegner.ARTEN.has(art):
			werte = Spezialgegner.werte(art, werte)
		elif Elite.ARTEN.has(art):
			werte = Elite.werte(art, werte)
			werte.leben = 1.0e6
		var z := Zombie.new().einrichten(werte)
		if Bosse.ARTEN.has(art):
			Bosse.ausstatten(z, art, Wellen.Stufe.NORMAL)
		else:
			Spezialgegner.ausstatten(z)
		var panzer := Elite.ausstatten(z, art)
		if panzer and not w.has("gegnerzug"):
			panzer.set_physics_process(false)
		welt.add_child(z)
		if not w.has("gegnerzug"):
			for b in z.get_children():
				if b is Bossverhalten or String(b.name) == "Spezial":
					b.set_physics_process(false)
		var ort := sp.global_position + vorne * (weite + (1.5 if Bosse.ARTEN.has(art) else 0.0)) + seite * (i - (liste.size() - 1) * 0.5) * abstand
		z.global_position = ort
		z.rotation.y = atan2(-vorne.x, -vorne.z) + deg_to_rad(float(w.get("gegnerdreh", "0")))
		z.reset_physics_interpolation()
		z._aufgetaucht()
		z.festnieten(1.0e6)
		z._spiele(String(w.get("gegnerpose", "Idle")), 1.0)
		if w.has("lauern"):   # liegt (wie tot) oder steht (reglos); jeder zweite andersherum bei lauern=mix
			var art_l := String(w.lauern)
			z.lauern(ort, z.rotation.y + (0.0 if art_l == "steht" else _zufall_dreh(i)), art_l == "liegt" or (art_l == "mix" and i % 2 == 0))
	var ende := Time.get_ticks_msec() + int(float(w.get("gegnerzeit", "1.5")) * 1000.0)
	while Time.get_ticks_msec() < ende:
		await process_frame
	if w.has("panzer"):   # Elite: abprall = Kugeln prallen vorn ab, durch = schlagen durch (Stufe VI), bruch = Panzer platzt
		for z in welt.get_children():
			if z is Zombie and (z as Zombie).panzer != null:
				var p: Kristallpanzer = (z as Zombie).panzer
				var brust: Vector3 = (z as Zombie).global_position + Vector3(0, 1.25, 0) + (z as Zombie).global_basis.z * 0.3
				match String(w.panzer):
					"bruch":
						p.brechen()
					_:
						Elite.stufe_fest = Elite.BRICHT_AB if String(w.panzer) == "durch" else 0
						for k in 3:
							p._funken_ab = 0.0
							(z as Zombie).treffer(40.0, &"koerper", brust + Vector3(randf_range(-0.15, 0.15), randf_range(-0.2, 0.2), 0), -(z as Zombie).global_basis.z)
						Elite.stufe_fest = -1
		var nach := Time.get_ticks_msec() + int(float(w.get("panzerzeit", "0.12")) * 1000.0)
		while Time.get_ticks_msec() < nach:
			await process_frame


## Grusel der Kristallgrube: lauerer=x:z:gier:liegt|steht;… (Lauernde an diesen Orten, gier in Grad) oder
## lauerer=kaue:3 (die Regie sucht selbst drei Plätze im Raum und nennt sie), ereignis=steinschlag|grubengas|
## kristallsingen|wasser mit ereignisort=x:z und ereigniszeit=Sekunden, grubenlampe=1 (einfache Lampe am Helm, an).
## Umgebung, Fenster oder Schattengüte fürs Vergleichsfoto umstellen (varianten=).
func _variante(text: String) -> void:
	for satz in text.split(",", false):
		var teile := satz.split(":")
		if teile[0] == "s":
			RenderingServer.positional_soft_shadow_filter_set_quality(int(teile[1]))
			continue
		var ziel: Object = root if teile[0].begins_with("r.") else (get_first_node_in_group(Grafik.GRUPPE_UMGEBUNG) as WorldEnvironment).environment
		ziel.set(teile[0].substr(2), float(teile[1]))


## Geheimquest „Die letzte Schicht“ an einer Stelle zeigen. Der Spieler steht danach am passenden Ort (ohne ansichten=).
func _quest_zeigen(b: Bunker, sp: Spieler, w: Dictionary) -> void:
	var q := b.quest
	var t := String(w.quest).split(":")
	var zeit := float(w.get("questzeit", "2.0"))
	b.regie.set_physics_process(false)
	sp.gesundheit.maximum = 1.0e9   # fürs Foto: Brut, Saat und Pulswelle sollen ihn nicht fällen
	sp.gesundheit.wert = 1.0e9
	match t[0]:
		"band":
			var nummer := clampi(int(t[1]) - 1 if t.size() > 1 else 0, 0, q.baender.size() - 1)
			var band := q.baender[nummer]
			_quest_hin(sp, band.global_position + band.global_basis.z * 1.7, band.global_position + Vector3(0, 1.25, 0))
			await _quest_warten(0.3)
			q.band_anwerfen(nummer)
		"haspel":
			_quest_hin(sp, q.haspel.global_position + q.haspel.global_basis.z * 2.6 + q.haspel.global_basis.x * 1.2, q.haspel.global_position + Vector3(0, 1.3, 0))
			await _quest_warten(0.3)
			q.vorspulen(LetzteSchicht.Schritt.VERTEIDIGEN)
			q.haspel_stand = LetzteSchicht.HASPEL_DAUER * (float(t[1]) if t.size() > 1 else 0.5)
		"obersteiger":
			_quest_hin(sp, q.haspel.global_position + q.haspel.global_basis.z * 3.4, q._seil_oben + Vector3(-1.5, -0.6, 0))
			await _quest_warten(0.3)
			q.vorspulen(LetzteSchicht.Schritt.OBERSTEIGER)
			q._warten = -1.0
			q.obersteiger_rufen()
			if is_instance_valid(q.obersteiger):
				q.obersteiger.schaden = 0.0
		"ader", "sieg":
			var ader := q.ader
			var hin := (BunkerPlan.krater_mitte() - ader.global_position) * Vector3(1, 0, 1)
			var seitlich := hin.normalized().rotated(Vector3.UP, deg_to_rad(float(w.get("questwinkel", "-75"))))
			_quest_hin(sp, ader.global_position + seitlich * float(w.get("questweite", "10.0")), ader.herz_ort() + Vector3(0, -1.2, 0))
			await _quest_warten(0.3)
			q.vorspulen(LetzteSchicht.Schritt.OBERSTEIGER)
			q._warten = -1.0
			q.logik.obersteiger_gefallen()
			q.ader_wecken()
			await _quest_warten(2.4)
			var phase := clampi(int(t[1]) - 1 if t.size() > 1 else 0, 0, 2)
			for i in phase:
				for k: Adernknoten in ader.knoten.duplicate():
					k.treffer(9999.0, k.global_position)
				await _quest_warten(1.0)
				ader.treffer(ader.leben - ader.max_leben * float(LetzteSchicht.ADER_PHASEN[i]), &"koerper", ader.herz_ort(), Vector3.UP)
				await _quest_warten(2.0)
			if t[0] == "sieg":
				for i in 4:
					for k: Adernknoten in ader.knoten.duplicate():
						k.treffer(9999.0, k.global_position)
					await _quest_warten(1.0)
					ader.treffer(99999.0, &"koerper", ader.herz_ort(), Vector3.UP)
					await _quest_warten(0.6)
					if ader.tot:
						break
				zeit += 12.0
			elif t.size() > 2:
				match t[2]:
					"offen":
						for k: Adernknoten in ader.knoten.duplicate():
							k.treffer(9999.0, k.global_position)
					"puls":
						ader.puls()
					"saat":
						ader.saat(sp)
	await _quest_warten(zeit)


func _quest_hin(sp: Spieler, ort: Vector3, blick: Vector3) -> void:
	sp.global_position = ort + Vector3(0, 0.05, 0)
	sp.velocity = Vector3.ZERO
	sp.reset_physics_interpolation()
	var d := blick - (sp.global_position + Vector3(0, 1.6, 0))
	sp._blick = Vector2(rad_to_deg(atan2(-d.x, -d.z)), rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())))


func _quest_warten(sekunden: float) -> void:
	var ende := Time.get_ticks_msec() + int(sekunden * 1000.0)
	while Time.get_ticks_msec() < ende:
		await process_frame


func _grusel_zeigen(b: Bunker, sp: Spieler, w: Dictionary) -> void:
	if w.has("grubenlampe"):
		sp.grubenlampe_nehmen()
	for eintrag in String(w.get("lauerer", "")).split(";", false):
		var t := eintrag.split(":")
		if t.size() == 2:
			var raum := BunkerPlan.raum(t[0])
			for i in int(t[1]):
				for versuch in 80:
					var platz := b.grusel._platz_in(raum, i % 2 == 0)
					if not platz.is_empty():
						b.grusel.lauerer_stellen(platz.ort, platz.blick, i % 2 == 0)
						print("Lauerer: %.1f:%.1f:%d:%s" % [platz.ort.x, platz.ort.z, int(rad_to_deg(platz.blick)), "liegt" if i % 2 == 0 else "steht"])
						break
		elif t.size() >= 4:
			b.grusel.lauerer_stellen(Vector3(float(t[0]), 0.0, float(t[1])), deg_to_rad(float(t[2])), t[3] == "liegt")
	if w.has("ereignis"):
		var wo := Vector3.INF
		if w.has("ereignisort"):
			var t := String(w.ereignisort).split(":")
			wo = Vector3(float(t[0]), float(t[2]) if t.size() > 2 else 0.0, float(t[1]))
		if w.has("ereignisraum"):   # der Spieler steht dafür mitten in diesem Raum
			var raum := BunkerPlan.raum(String(w.ereignisraum))
			var r: Rect2 = raum.rechteck
			sp.global_position = Vector3(r.get_center().x, float(raum.get("y", 0.0)) + 0.05, r.get_center().y)
			sp.reset_physics_interpolation()
			for i in 6:
				await process_frame
		var e := b.grusel.ereignis_schicken(String(w.ereignis), sp, wo)
		print("Ereignis %s: %s" % [w.ereignis, e.ort if e else "kein Platz"])
	var ende := Time.get_ticks_msec() + int(float(w.get("ereigniszeit", "1.0")) * 1000.0)
	while Time.get_ticks_msec() < ende:
		await process_frame


func _zufall_dreh(i: int) -> float:
	return [0.6, -1.9, 2.4, -0.4, 1.3][i % 5]


## Resonanz-Wirkung fürs Foto: fünf stehende Zombies im Bogen vor dem Spieler, an der mittleren wird ausgelöst.
func _wirkung_zeigen(welt: Node3D, sp: Spieler, wert: String, zeit: float) -> void:
	var teile := wert.split(":")
	var art := teile[0]
	var stufe := int(teile[1]) if teile.size() > 1 else Resonanz.GRADE   # Waffenstufe I bis X (Grad der Effekte)
	if art == "kern":
		stufe = int(teile[2]) if teile.size() > 2 else Resonanz.GRADE
	if Resonanz.ARTEN.has(art):
		sp.waffe.stufe_setzen(art, stufe)
	var vorne := -sp.kamera.global_basis.z
	vorne.y = 0.0
	vorne = vorne.normalized()
	var seite := vorne.cross(Vector3.UP)
	var zombies: Array[Zombie] = []
	for i in 5:
		var ort := sp.global_position + vorne * (5.5 + absf(i - 2) * -0.6) + seite * (i - 2) * 1.6
		var z := Zombie.new().einrichten({"sorte": ZombieKoerper.VARIANTEN[i % ZombieKoerper.VARIANTEN.size()], "leben": 1.0e6, "tempo": 1.0,
			"gang": Wellen.Gang.SCHLURFEN, "schaden": 0.0, "ziel": sp})
		welt.add_child(z)
		z.global_position = ort
		z.rotation.y = atan2(-vorne.x, -vorne.z)
		z._aufgetaucht()
		z.set_physics_process(false)
		zombies.append(z)
	for i in 10:
		await process_frame
	Wirkung.immer = true
	Engine.time_scale = float(wahl_zeitlupe)   # Explosionen sind bei einem Bild pro Sekunde sonst vorbei
	var mitte := zombies[2]
	var punkt := mitte.global_position + Vector3(0, 1.1, 0)
	match art:
		"granate":
			for z in zombies:
				z.leben = 150.0
			Granate.druckwelle(welt, mitte.global_position - vorne * 1.2, sp)
		"kern":
			Granate.kern_zuenden(welt, mitte.global_position - vorne * 1.2, teile[1] if teile.size() > 1 else "", stufe, 80.0, sp)
		"ueberspannung":
			for i in int(Resonanz.werte("ueberspannung", stufe).ladung):
				Wirkung.ausloesen(sp.waffe, mitte, 10.0, &"koerper", punkt, vorne, false)
		"nova":
			# Seelennova: Lichter um den Spieler, das Leben fällt unter die Schwelle
			var w := Resonanz.werte("seelenfaden", maxi(stufe, Resonanz.AB_ZWEI))
			for i in int(w.lichter):
				Seelenlicht.rufen(welt, sp.global_position + Vector3(0, 1.2, 0), sp, w, 40.0, Resonanz.farbe_von("seelenfaden"))
			for i in 3:
				await process_frame
			sp.gesundheit.wert = sp.gesundheit.maximum * 0.2
		"echo", "seelenfaden":
			for z: Zombie in [mitte, zombies[0]]:
				z.leben = 1.0
				var tot: bool = z.treffer(10.0, &"koerper", z.global_position + Vector3(0, 1.1, 0), vorne)
				Wirkung.ausloesen(sp.waffe, z, 10.0, &"koerper", z.global_position + Vector3(0, 1.1, 0), vorne, tot)
		_:
			Wirkung.ausloesen(sp.waffe, mitte, 10.0, &"koerper", punkt, vorne, false)
	Wirkung.immer = false
	if wahl_wirkbilder > 0:
		# genau so viele Bilder Spielzeit (mit --fixed-fps 60: wirkbilder/60 s), egal wie langsam Xvfb zeichnet; danach
		# steht das Bild fast still (zeitlupe gilt erst dann)
		Engine.time_scale = 1.0
		for i in wahl_wirkbilder:
			await process_frame
		Engine.time_scale = minf(float(wahl_zeitlupe), 0.02)
		return
	var ende := Time.get_ticks_msec() + int(zeit * 1000.0)
	while Time.get_ticks_msec() < ende:
		await process_frame


## Resonanzkammer mitten in der Show: art:stufe aufladen, zeit Sekunden laufen lassen, dann anhalten. Ohne ansichten=
## steht der Spieler vor dem Pult und schaut auf die Gabel.
func _stimmwerk_zeigen(b: Bunker, sp: Spieler, wert: String, zeit: float, wahl: Dictionary) -> void:
	var k := b.resonanzkammer
	if k == null or sp.waffe == null:
		return
	var teile := wert.split(":")
	var art := teile[0] if Resonanz.ARTEN.has(teile[0]) else "echo"
	var stufe := int(teile[1]) if teile.size() > 1 else 1
	var vorne := k.global_basis.z
	vorne.y = 0.0
	vorne = vorne.normalized()
	var ort := k.global_position + vorne * 4.6
	if not wahl.has("ansichten"):
		# blicke=abstand,seite,nick;… (Meter vor der Kammer, nach rechts, Grad nach oben), je ein Foto auf die Gabel
		var liste: Array[String] = []
		for blick in String(wahl.get("blicke", "4.6,0,12")).split(";"):
			var w := blick.split(",")
			var da := k.global_position + vorne * float(w[0]) + vorne.cross(Vector3.UP) * (float(w[1]) if w.size() > 1 else 0.0)
			var hin := k.global_position - da
			liste.append("stimmwerk_%s_%d_%d:%.2f:%.2f:%.1f:%.1f:%.2f" % [art, stufe, liste.size(), da.x, da.z, rad_to_deg(atan2(-hin.x, -hin.z)),
				float(w[2]) if w.size() > 2 else 12.0, k.global_position.y])
		wahl["ansichten"] = ";".join(liste)
	sp.global_position = Vector3(ort.x, k.global_position.y + 0.05, ort.z)
	sp.reset_physics_interpolation()
	k.strom_da = func() -> bool: return true
	if stufe >= 2:
		sp.waffe.resonanz_setzen(art, 1)
	# in Zeitlupe bis zum Zeitpunkt der Show (bei einem Bild pro Sekunde wäre er sonst nur auf eine Sekunde genau)
	Engine.time_scale = 0.12
	k.aufladen(sp, art, stufe)
	while k._zeit < zeit:
		await process_frame
	Engine.time_scale = 0.0001
	b.hud._ansage.visible = false   # „Der Strom ist an“ verdeckt sonst das Schild


## ruestwerk=stufe:zeit: Rüstwerk in der Grubenwehr. Die Waffe steht vorher eine Stufe darunter, zeit Sekunden Show.
func _ruestwerk_zeigen(b: Bunker, sp: Spieler, wert: String, wahl: Dictionary) -> void:
	var rw: Ruestwerk = b.anker.get("ruestwerk")
	if rw == null or sp.waffe == null:
		return
	var teile := wert.split(":")
	var stufe := int(teile[0])
	var zeit := float(teile[1]) if teile.size() > 1 else 3.2
	var m := rw.global_position
	sp.global_position = m + Vector3(1.2, 0.05, 4.6)
	sp.reset_physics_interpolation()
	for i in 30:
		await process_frame
	if not wahl.has("ansichten"):
		var liste: Array[String] = []
		for a: Array in [["werk", 1.4, 5.6, 14.0, 4.0], ["nah", -2.6, 3.4, -37.0, 6.0], ["schmelze", -1.0, 3.6, 62.0, 2.0], ["pult", 2.4, 1.3, -72.0, -4.0],
				["wand", 0.5, -1.5, 0.0, 6.0], ["stand", -3.6, 3.4, 162.0, 6.0], ["raum", 0.0, 9.0, 0.0, 3.0]]:
			liste.append("ruestwerk_%s:%.2f:%.2f:%.1f:%.1f:%.2f" % [a[0], m.x + a[1], m.z + a[2], a[3], a[4], m.y])
		wahl["ansichten"] = ";".join(liste)
	rw.strom_da = func() -> bool: return true
	b.schicht.kristalle = 99
	if wahl.has("mutationen"):
		sp.waffe.stufe_setzen("singularitaet", 6)
	if wahl.has("treffer"):
		(b.anker.pruefstand as Pruefstand).beschossen(b.anker.pruefstand.global_position + Vector3(0, 1.4, 0), Vector3.FORWARD, 348.0)
	if stufe >= Ruestwerk.AB_STUFE:
		sp.waffe.stufe_setzen("ueberspannung", stufe - 1)
		(b.anker.meisterwand as Meisterwand).eintragen(sp.waffe)
		Engine.time_scale = 0.12
		rw.aufladen(sp, stufe)
		while rw._zeit < zeit and rw.beschaeftigt:
			await process_frame
		Engine.time_scale = 0.0001
	else:
		for i in 30:
			await process_frame
	b.hud._ansage.visible = false


## pult=2: Blick auf Kristall i des Stimmpults (pultweite = Meter vor dem Pult), damit er sich im Blick hebt und glüht.
func _pult_blick(b: Bunker, i: int, weite: float) -> String:
	var k := b.resonanzkammer
	if k == null or k.pult == null:
		return "start"
	k.strom_da = func() -> bool: return true
	var kristall := k.global_transform * Stimmpult.ort(i)
	var raus := kristall - k.global_position
	raus.y = 0.0
	var da := k.global_position + raus.normalized() * (Stimmpult.R + 0.22 + weite)
	var auge := da + Vector3(0, 1.62, 0)
	var hin := kristall - auge
	return "pult_%d:%.2f:%.2f:%.1f:%.1f:%.2f" % [i, da.x, da.z, rad_to_deg(atan2(-hin.x, -hin.z)),
		rad_to_deg(asin(hin.normalized().y)), k.global_position.y]


## Anzugraum (_anzugraum_zeigen): Der Spieler steht passend (ohne ansichten=), die Show hält an der gewünschten Stelle.
func _anzugraum_zeigen(b: Bunker, spieler: Spieler, wahl: Dictionary) -> void:
	var t := String(wahl.anzugraum).split(":")
	var station := b.anzugstation
	var g := station.geruest.global_position
	var auge := g + Vector3(1.3, 0, 3.7)
	var ziel := g
	var nick := 6.0
	spieler.global_position = g + Vector3(0, 0.05, 3.0)   # der Bereich muss wach sein
	spieler.reset_physics_interpolation()
	for i in 6:
		await process_frame
	match t[0]:
		"show":
			if t.size() > 2 and t[2] == "innen":
				auge = g + Vector3(0.1, 0, 0.2)
				ziel = g + Vector3(0.15, 0, -3.0)
				nick = 4.0
			spieler.global_position = auge + Vector3(0, 0.05, 0)
			spieler.reset_physics_interpolation()
			await process_frame
			station.geruest.aufruesten(spieler, "foto")
			station.geruest.vorspulen(float(t[1]) if t.size() > 1 else 1.4)
		"arme":
			# Show in der Ich-Sicht: arme:<mark>[:zeit[:module]] (zeit in der Show, 3.2 = Hände betrachten)
			auge = g + Vector3(0.0, 0, 0.1)
			ziel = g + Vector3(0.1, 0, -3.0)
			nick = -8.0
			spieler.global_position = auge + Vector3(0, 0.05, 0)
			spieler.reset_physics_interpolation()
			b.regie.set_physics_process(false)
			spieler.technik.drohne_start = spieler.global_position + Vector3(0.6, 1.9, -0.7)
			var stufe8 := int(t[1]) if t.size() > 1 else 2
			spieler.anzug.mark_setzen(stufe8)
			station.mark_setzen(stufe8)
			if t.size() > 3:
				spieler.anzug.plaetze = 6
				for id8: String in ["panzerplatte", "injektor"]:
					spieler.modul_einsetzen(id8)
					for i in int(t[3]) - 1:
						spieler.anzug.aufwerten(id8)
			await process_frame
			var zeit8 := float(t[2]) if t.size() > 2 else 3.2
			if zeit8 < Anzuggeruest.DAUER:
				station.geruest.aufruesten(spieler, "foto")
				station.geruest.vorspulen(zeit8)
			spieler.technik.schau_starten(Anzuggeruest.DAUER)
			spieler.technik.schau.vorspulen(zeit8)
		"mark":
			station.mark_setzen(int(t[1]) if t.size() > 1 else 3)
			auge = g + Vector3(0, 0, 6.0)
		"schub":
			var stand: Schubstand = b.anker.schubstand
			auge = stand.global_position + Vector3(1.6, 0, -3.3)
			ziel = stand.global_position + Vector3(-0.4, 0, -0.5)
			nick = -2.0
			stand.zuenden()
			stand.vorspulen(0.7)
		"dock":
			var dock: Drohnendock = b.anker.drohnendock
			auge = dock.global_position + Vector3(-2.7, 0, 1.0)
			ziel = dock.global_position + Vector3(0, 0, 0.1)
			nick = 4.0
		"duesen", "stampf":
			# Mark II: duesen = Blick über die Ärmel beim Schub (Flammen, Fahrtstriche, HUD), stampf = Druckring von außen
			var strecke2: Pruefstrecke = b.anker.pruefstrecke
			spieler.anzug.mark_setzen(2)
			station.mark_setzen(2)
			auge = strecke2.to_global(Vector3(0.0, 0, 1.6))
			ziel = strecke2.to_global(Vector3(0, 0, -6.0))
			nick = -4.0
			spieler.duesen.set_process(false)
			spieler.anzug.schub = 1.35
			if t[0] == "duesen":
				spieler.anzug.schub_feuer = 0.85
				spieler.anzug.geschoben.emit(false)
			else:
				auge = strecke2.to_global(Vector3(2.6, 0, 1.5))
				ziel = strecke2.to_global(Vector3(0, -1.2, -3.0))
				nick = -14.0
				var ring := Stampfring.zeigen(b, strecke2.to_global(Vector3(0, 0, -3.0)), Marks.stampf_radius(1.0))
				ring._process(0.2)
				ring.set_process(false)
				Effekte.lichtblitz(b, strecke2.to_global(Vector3(0, 0.4, -3.0)), Marks.FARBE, 4.0, 7.0, 30.0)
		"drohne":
			# Mark III: die Schulterdrohne am Bildrand, ein Zombie mit Raute, sie schießt
			var bahn: Pruefstrecke = b.anker.pruefstrecke
			auge = bahn.to_global(Vector3(0.0, 0, 1.6))
			ziel = bahn.to_global(Vector3(0, 0, -6.0))
			nick = 2.0
			spieler.global_position = auge + Vector3(0, 0.05, 0)
			spieler._blick = Vector2(rad_to_deg(atan2(-(ziel - auge).x, -(ziel - auge).z)), nick)
			spieler.reset_physics_interpolation()
			b.regie.set_physics_process(false)
			spieler.technik.drohne_start = spieler.global_position + Vector3(0.6, 1.9, -0.7)
			spieler.anzug.mark_setzen(3)
			station.mark_setzen(3)
			var z := Zombie.new().einrichten({"sorte": ZombieKoerper.VARIANTEN[0], "leben": 5000.0, "tempo": 0.0, "schaden": 0.0, "ziel": spieler})
			b.add_child(z)
			z.global_position = bahn.to_global(Vector3(0.4, 0, -4.5))
			z._aufgetaucht()
			var d := spieler.technik.drohne
			for i in 30:
				d._process(0.05)
			d.schiessen()
			d._spur_zeit = 99.0
			d.set_process(false)
		"kuppel":
			# Mark IV: die Schildkuppel von außen, ein Zombie am Rand
			var ort := g + Vector3(0, 0, 4.6)
			auge = ort + Vector3(4.6, 0, 3.6)
			ziel = ort + Vector3(0, -0.3, 0)
			nick = -4.0
			b.regie.set_physics_process(false)
			var kuppel := Schildkuppel.aufbauen(b, ort, null)
			var zk := Zombie.new().einrichten({"sorte": ZombieKoerper.VARIANTEN[0], "leben": 5000.0, "tempo": 0.0, "schaden": 0.0, "ziel": spieler})
			b.add_child(zk)
			zk.global_position = ort + Vector3(-Marks.KUPPEL_RADIUS - 0.5, 0, 0.6)
			zk._aufgetaucht()
			for i in 30:
				kuppel._physics_process(0.02)
			kuppel._treffer = 0.12
			kuppel._stoff.set_shader_parameter("treffer_richtung", Vector3(-1, 0.3, 0.2).normalized())
			kuppel._stoff.set_shader_parameter("treffer_alter", 0.12)
			kuppel.set_physics_process(false)
		"ueber":
			# Mark V: Überladung läuft (blaue Flammen am Rand, Ring um die Raute, Zombie brennt)
			var bahn5: Pruefstrecke = b.anker.pruefstrecke
			auge = bahn5.to_global(Vector3(0.0, 0, 1.6))
			ziel = bahn5.to_global(Vector3(0, 0, -6.0))
			nick = 0.0
			spieler.global_position = auge + Vector3(0, 0.05, 0)
			spieler.reset_physics_interpolation()
			b.regie.set_physics_process(false)
			spieler.technik.drohne_start = spieler.global_position + Vector3(0.6, 1.9, -0.7)
			spieler.anzug.mark_setzen(5)
			station.mark_setzen(5)
			var z5 := Zombie.new().einrichten({"sorte": ZombieKoerper.VARIANTEN[0], "leben": 9000.0, "tempo": 0.0, "schaden": 0.0, "ziel": spieler})
			b.add_child(z5)
			z5.global_position = bahn5.to_global(Vector3(0.3, 0, -1.6))
			z5._aufgetaucht()
			spieler.anzug.ueber_ladung = 1.0
			spieler.technik.ueber.zuenden()
			for i in 12:
				spieler.technik.ueber._process(0.05)
			Engine.time_scale = 1.0
			spieler.technik.ueber.set_process(false)
		"schild":
			# Armschild in der Ich-Sicht: schild:zu|offen|perfekt|leer[:mark[:ladungen]]
			var bahn7: Pruefstrecke = b.anker.pruefstrecke
			auge = bahn7.to_global(Vector3(0.0, 0, 1.6))
			ziel = bahn7.to_global(Vector3(0, 0, -6.0))
			nick = -6.0
			spieler.global_position = auge + Vector3(0, 0.05, 0)
			spieler.reset_physics_interpolation()
			b.regie.set_physics_process(false)
			var lage7 := t[1] if t.size() > 1 else "offen"
			spieler.technik.drohne_start = spieler.global_position + Vector3(2.5, 2.4, 1.5)
			spieler.anzug.mark_setzen(int(t[2]) if t.size() > 2 else 2)
			if t.size() > 3:
				spieler.anzug.schild = int(t[3])
				spieler.anzug.schild_geladen.emit()
			var z7 := Zombie.new().einrichten({"sorte": ZombieKoerper.VARIANTEN[0], "leben": 9000.0, "tempo": 0.0, "schaden": 0.0, "ziel": spieler})
			b.add_child(z7)
			z7.global_position = bahn7.to_global(Vector3(-0.1, 0, -0.3))
			z7._aufgetaucht()
			var s7 := spieler.technik.schild
			spieler.anzug.kuppel_bereit = 0.0
			if lage7 != "zu":
				s7.taste = true
				for i in 40:
					await physics_frame
				if lage7 == "perfekt":
					s7.seit = 0.0
					spieler.schaden_nehmen(20.0, z7.global_position)
					for i in 3:
						await process_frame
				elif lage7 == "leer":
					spieler.anzug.block_energie = 1.0
					spieler.schaden_nehmen(20.0, z7.global_position)
					for i in 30:
						await physics_frame
		"module":
			# Module auf Stufe 3: Kristallpanzer und Kampfserum am Arm, Brennstrahl der Kopflampe auf einem Zombie
			var bahn6: Pruefstrecke = b.anker.pruefstrecke
			auge = bahn6.to_global(Vector3(0.0, 0, 1.6))
			ziel = bahn6.to_global(Vector3(0, 0, -6.0))
			nick = -4.0
			spieler.global_position = auge + Vector3(0, 0.05, 0)
			spieler.reset_physics_interpolation()
			b.regie.set_physics_process(false)
			spieler.anzug.plaetze = 6
			for id6: String in ["panzerplatte", "injektor", "kopflampe"]:
				spieler.modul_einsetzen(id6)
				spieler.anzug.aufwerten(id6)
				spieler.anzug.aufwerten(id6)
			station.verbinden(spieler.anzug)
			var z6 := Zombie.new().einrichten({"sorte": ZombieKoerper.VARIANTEN[0], "leben": 9000.0, "tempo": 0.0, "schaden": 0.0, "ziel": spieler})
			b.add_child(z6)
			z6.global_position = bahn6.to_global(Vector3(0.2, 0, -2.2))
			z6._aufgetaucht()
		"lauf":
			var strecke: Pruefstrecke = b.anker.pruefstrecke
			auge = strecke.to_global(Vector3(0.6, 0, 2.4))
			ziel = strecke.to_global(Vector3(0, 0, -6.0))
			nick = 3.0
			strecke.set_physics_process(false)
			for i in 30:
				strecke.messen(Vector3(0, 1.6, 0.6 - i * 0.2), 0.047)
	if not wahl.has("ansichten"):
		var hin := ziel - auge
		wahl["ansichten"] = "anzugraum_%s:%.2f:%.2f:%.1f:%.1f" % [t[0], auge.x, auge.z, rad_to_deg(atan2(-hin.x, -hin.z)), nick]
	if t[0] == "dock":
		# die Drohne braucht einen Augenblick, bis sie schwebt und herschaut
		spieler.global_position = auge + Vector3(0, 0.05, 0)
		spieler.reset_physics_interpolation()
		var dock: Drohnendock = b.anker.drohnendock
		for i in 40:
			dock._process(0.1)
		dock.set_process(false)


## Sicher raus (maps/bunker/schleuse/): schleuse=schott (Schott zur Brecherhalle offen, drei Zombies dahinter, Lampe rot),
## schleuse=kammer (in der Goldreserve vor der Siegeltür mit Bullauge, zwei Zombies draußen), schleuse=markt (Ausgänge
## des Schwarzmarkts mit Lampe und Spähschirm, zwei Zombies am Ankunftsort Hängebank).
func _schleuse_zeigen(b: Bunker, wahl: Dictionary) -> void:
	var art := String(wahl.schleuse)
	var orte: Array[Vector3] = []
	var auge := Vector3.ZERO
	var ziel := Vector3.ZERO
	if art == "schott":
		for s in b.schotte:
			if s.von == BunkerPlan.EINGANG and s.nach == BunkerPlan.BRECHER:
				s.oeffnen()
				Engine.time_scale = 8.0
				for i in 40:
					await process_frame
				Engine.time_scale = 1.0
				var vorne := s.global_basis.z.normalized()
				var quer := s.global_basis.x.normalized()
				var seite := 1.0 if BunkerPlan.bereich_von(s.global_position + vorne * 3.0) == BunkerPlan.BRECHER else -1.0
				for v: Vector2 in [Vector2(-0.8, 2.6), Vector2(0.9, 3.4), Vector2(0.1, 5.2)]:
					orte.append(s.global_position + vorne * seite * v.y + quer * v.x)
				auge = s.global_position - vorne * seite * 4.2 + quer * 0.9
				ziel = s.global_position + Vector3(0, 2.0, 0)
	elif art == "kammer":
		var tor: Vector3 = b.nebenraeume.kammer_tore["gold"][0]
		var n: Vector3 = b.nebenraeume.kammer_tore["gold"][1]
		orte.append(tor + n * 2.2 + n.cross(Vector3.UP) * 0.5)
		orte.append(tor + n * 3.6 - n.cross(Vector3.UP) * 0.7)
		auge = tor - n * 3.4 + n.cross(Vector3.UP) * 0.6
		ziel = tor + Vector3(0, 1.75, 0)
	else:
		var nr := b.nebenraeume
		var z0: Vector3 = nr.ausgangsziele[0]
		orte.append(z0 + Vector3(2.0, 0, 1.0))
		orte.append(z0 + Vector3(-1.5, 0, 3.0))
		var lampe := nr.ausgangslampen[0]
		var mitte := (lampe.global_position + nr.ausgangslampen[1].global_position) / 2.0
		auge = Vector3(mitte.x - 1.2, mitte.y - 2.2, mitte.z + 5.0)
		ziel = Vector3(mitte.x - 1.2, mitte.y - 0.6, mitte.z)
	for o in orte:
		var werte := {"sorte": ZombieKoerper.VARIANTEN[0], "leben": 500.0, "tempo": 1.0, "gang": Wellen.Gang.SCHLURFEN, "schaden": 0.0, "ziel": b.spieler}
		var z := Zombie.new().einrichten(werte)
		b.add_child(z)
		z.global_position = o
		z.reset_physics_interpolation()
		z._aufgetaucht()
		z.set_physics_process(false)
		b.regie.anmelden(z)
	var hin := ziel - (auge + Vector3(0, 1.62, 0))
	var boden := auge.y
	wahl["ansichten"] = "schleuse_%s:%.2f:%.2f:%.1f:%.1f:%.2f" % [art, auge.x, auge.z, rad_to_deg(atan2(-hin.x, -hin.z)),
		rad_to_deg(asin(hin.normalized().y)), boden]
	for i in 6:
		await process_frame
	for l in b.find_children("*", "Wetterlampe", true, false):
		(l as Wetterlampe).neu_zaehlen()
	for sch in b.find_children("*", "Spaehschirm", true, false):
		(sch as Spaehschirm).neu_zeigen()


## Geisterschicht fürs Foto: Lampe aus (lampe=0), Stromausfall bis zur Dunkelheit (ausfall=1), Schemen vor dem
## Spieler (schemen=1; erst nach den Ansichten-Koordinaten, daher hier nur vorgemerkt).
func _geister_zeigen(b: Bunker, wahl: Dictionary) -> void:
	var g := b.regie as Geisterregie
	g.set_physics_process(wahl.has("welle"))
	if wahl.get("lampe", "1") == "0":
		g.lampe.an = false
	if wahl.has("ausfall") and b.licht.strom:
		var warten := g.bunker.licht.spannung(0.0, b.spieler.global_position, true)
		g.ausfall = true
		var ende := Time.get_ticks_msec() + int((warten + 0.5) * 1000.0)
		while Time.get_ticks_msec() < ende:
			await process_frame
	if wahl.has("schemen"):
		geister_schemen = true


var geister_schemen := false   ## schemen=1: vor jedem Foto steht der Schemen vor dem Spieler



## Grubenbahn und Seilbahn für das Foto herrichten (siehe Kopf: bahn=, bahnort=, sitz=, kran=, weiche=, gondel=).
func _fuhrpark_zeigen(bunker: Bunker, spieler: Spieler, wahl: Dictionary) -> void:
	var bahn := bunker.bahn
	for kennung in String(wahl.get("bahn", "")).split(",", false):
		bahn.ausbauen(kennung)
	if wahl.has("weiche"):
		var welche := "zeche" if String(wahl.weiche) == "zeche" else "werkstatt"
		(bunker.anker["weiche_" + welche] as Weiche).stellen(true)
	if wahl.has("bahnort"):
		var t := String(wahl.bahnort).split(":")
		bahn.versetzen(int(t[0]), float(t[1]))
	if wahl.has("kran"):
		var t := String(wahl.kran).split(":")
		var werkstatt: Lokwerkstatt = bunker.anker.lokwerkstatt
		spieler.global_position = werkstatt.mitte + Vector3(-2.2, 0.05, 3.2)
		bahn.versetzen(werkstatt.gleis, werkstatt.halt)
		for i in 6:
			await process_frame
		werkstatt.bestellen(t[0])
		var bis := Time.get_ticks_msec() + int(float(t[1]) * 1000.0)
		while Time.get_ticks_msec() < bis:
			await process_frame
		werkstatt._lauf.pause()
		werkstatt._motor.stop()
	if wahl.has("sitz"):
		spieler.global_position = bahn.global_position + Vector3(0, 0.7, 0)
		(bahn.schuetze if String(wahl.sitz) == "schuetze" else bahn.fahrer).besetzen(spieler)
		for i in int(wahl.get("hebel", "0")):
			bahn.hebel_stellen(1)
		var bis := Time.get_ticks_msec() + int(float(wahl.get("fahrzeit", "0.5")) * 1000.0)
		while Time.get_ticks_msec() < bis:
			await process_frame
	if wahl.has("gondel"):
		var stationen := {"nord": Seilbahn.NORD, "insel": Seilbahn.INSEL, "sued": Seilbahn.SUED}
		bunker.seilbahn.versetzen(stationen[String(wahl.gondel)])
		if wahl.has("gondelfahrt"):
			var t := String(wahl.gondelfahrt).split(":")
			spieler.global_position = bunker.seilbahn.masten[bunker.seilbahn.stand] + Vector3(1.4, 0.05, 0.0)
			for i in 4:
				await process_frame
			bunker.seilbahn.hebel_ziehen(spieler, bunker.seilbahn.stand, stationen[t[0]])
			var bis := Time.get_ticks_msec() + int(float(t[1]) * 1000.0)
			while Time.get_ticks_msec() < bis:
				await process_frame
			bunker.seilbahn.set_physics_process(false)
	for i in 4:
		await process_frame


## Mechaniken der Zeche (werk/): kanal=weg (im Wetterkanal, kanalblick=gier:nick), alarm=sekunden (Wachanlage
## ausgelöst, so lange laufen lassen), warte=station (Wahlschalter der Grubenwarte auf diese Station), werfer=sekunden
## (Wasserwerfer spritzt so lange; mit werferblick=gier:nick steht der Spieler selbst am Rohr, sonst spritzt er leer).
func _werk_zeigen(bunker: Bunker, spieler: Spieler, wahl: Dictionary) -> void:
	if wahl.has("werfer"):
		var ww: Wasserwerfer = bunker.anker.wasserwerfer
		ww.tank = 1.0
		if wahl.has("werferblick"):
			ww.aufsteigen(spieler)
			var b := String(wahl.werferblick).split(":")
			spieler._blick = Vector2(float(b[0]), float(b[1]) if b.size() > 1 else 0.0)
			if not wahl.has("ansichten"):
				wahl["ansichten"] = "werfer"
		ww.druecken = true
		var bis := Time.get_ticks_msec() + int(float(wahl.werfer) * 1000.0)
		while Time.get_ticks_msec() < bis:
			await process_frame
	if wahl.has("bahn"):
		var sb: Schiessbahn = bunker.anker.schiessbahn
		if wahl.has("bahnliste"):
			for e: Array in [[465, 6], [430, 4], [365, 5], [290, 3], [215, 2]]:
				Werk.bahn_eintragen(sb.liste, e[0], e[1])
			sb._liste_zeigen()
		sb.wurf_fest = 7
		sb.starten()
		sb.zeit = 0.0
		var bis := Time.get_ticks_msec() + int(float(wahl.bahn) * 1000.0)
		while Time.get_ticks_msec() < bis:
			await process_frame
		if wahl.has("bahnalle"):
			sb.set_physics_process(false)
			for s in sb.scheiben:
				s.hoch("kumpel" if s.nummer in [2, 7] else "zombie", 99.0)
			for i in 20:
				await process_frame
	if wahl.has("warte"):
		(bunker.anker.grubensteuerung as Grubensteuerung).waehlen(int(wahl.warte))
	if wahl.has("alarm"):
		var w: Wachanlage = bunker.anker.wachanlage
		w.ausloesen()
		var bis := Time.get_ticks_msec() + int(float(wahl.alarm) * 1000.0)
		while Time.get_ticks_msec() < bis:
			await process_frame
	if wahl.has("kanal"):
		var k: Wetterkanal = bunker.anker.wetterkanal
		k.hinein(spieler, float(wahl.kanal))
		var b := String(wahl.get("kanalblick", "0:0")).split(":")
		spieler._blick = Vector2(float(b[0]), float(b[1]) if b.size() > 1 else 0.0)
		if not wahl.has("ansichten"):
			wahl["ansichten"] = "kanal"
		for i in 30:
			await process_frame


## Verwaltungs-Grusel der Zeche (siehe Kopf: telefon=, kamera=, fernschreiben=).
func _verwaltung_zeigen(bunker: Bunker, spieler: Spieler, wahl: Dictionary) -> void:
	var v := bunker.verwaltung
	if v == null:
		return
	bunker.raumschlaf.abschalten(true)
	if wahl.has("telefon"):
		var t := String(wahl.telefon).split(":")
		var tel: Telefon = null
		for x in v.telefone:
			if x.raum == t[0]:
				tel = x
		if tel != null:
			_vor(spieler, tel.vorne(float(wahl.get("telefonweite", "1.6"))), tel.global_position + Vector3(0, 0.1, 0))
			for i in 6:
				await process_frame
			tel.klingeln(60.0)
			if t.size() > 1 and t[1] == "ohr":
				tel.abheben(spieler)
				for i in 60:
					await process_frame
					if v.untertitel_text() != "":
						break
				v._lauf.pause()   # erste Zeile stehen lassen
			else:
				for i in 40:
					await process_frame
	if wahl.has("kamera") and not v.kameras.is_empty():
		var s: Bildschirm = v.kameras[0]
		var vorn := s.global_basis.z
		var p := s.global_position + vorn * float(wahl.get("kameraweite", "1.2"))
		_vor(spieler, Vector3(p.x, BunkerPlan.ETAGE_HOEHE, p.z), s.global_position)
		for i in 6:
			await process_frame
		v.kamera_starten(s)
		v.kamera = {}   # nicht weiterlaufen lassen: die Gestalt bleibt, wo das Foto sie will
		s.wache_gestalt = float(wahl.kamera)
		for i in 30:
			await process_frame
	if wahl.has("fernschreiben") and v.fernschreiber != null:
		var f := v.fernschreiber
		_vor(spieler, f.global_transform * Vector3(0, 0, 1.5), f.global_transform * Vector3(0, 1.0, 0))
		for i in 6:
			await process_frame
		f.drucken(0)
		while f.druckt:
			await process_frame
		if wahl.fernschreiben == "2":
			f.lesen(spieler)
		for i in 3:
			await process_frame


## Stellt den Spieler auf den Boden bei ort und lässt ihn auf ziel sehen.
func _vor(spieler: Spieler, ort: Vector3, ziel: Vector3) -> void:
	spieler.global_position = Vector3(ort.x, ort.y + 0.05, ort.z)
	spieler.velocity = Vector3.ZERO
	spieler.reset_physics_interpolation()
	var d := ziel - (spieler.global_position + Vector3(0, 1.6, 0))
	spieler._blick = Vector2(rad_to_deg(atan2(-d.x, -d.z)), rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())))


## Stationsmaschinen und Markenbrett für das Foto herrichten (siehe Kopf: maschine=, marke=, brett=).
func _schicht_zeigen(bunker: Bunker, spieler: Spieler, wahl: Dictionary) -> void:
	if wahl.has("marke") or wahl.has("brett"):
		var brett: Markenbrett = bunker.anker.markenbrett
		if wahl.has("marke"):
			brett.nehmen(String(wahl.marke))
		if wahl.has("brett"):
			var vorn := brett.global_basis.z
			spieler.global_position = brett.global_position + vorn * float(wahl.brett) + Vector3(0, 0.05, 0)
			spieler._blick = Vector2(rad_to_deg(atan2(vorn.x, vorn.z)), float(wahl.get("maschinennick", "0")))
	if wahl.has("meister"):
		for k in String(wahl.meister).split(","):
			bunker.schicht.ausbau_nehmen(k)
	if wahl.has("druse"):
		Schichtwerk.funde_an = false
		for d in bunker.get_tree().get_nodes_in_group(Druse.GRUPPE):
			(d as Druse).brechen()
	if wahl.has("maschine"):
		var t := String(wahl.maschine).split(":")
		bunker.schicht.kristalle = 30
		var m: Stationsmaschine = bunker.anker["maschine_" + t[0]]
		var pult := m.konsole.global_transform
		spieler.global_position = pult.origin + pult.basis.z * float(wahl.get("maschinenweite", "2.6")) \
			+ pult.basis.x * float(wahl.get("maschinenseite", "0")) + Vector3(0, 0.05, 0)
		spieler.velocity = Vector3.ZERO
		spieler.reset_physics_interpolation()
		var ziel := m.to_global(Vector3(0, 0, 0.7)).lerp(pult.origin, float(wahl.get("maschinenblick", "0.4"))) - spieler.global_position
		spieler._blick = Vector2(rad_to_deg(atan2(-ziel.x, -ziel.z)), float(wahl.get("maschinennick", "0")))
		for i in 8:
			await process_frame
		if t.size() > 1 and t[1] == "griff":
			m.griff.benutzen(spieler)
		elif t.size() > 1 and t[1] == "offen":
			m.eile = 30.0
			m.anwerfen()
			for i in 200:
				await process_frame
				if not m.laeuft and m.wartet():
					break
			m.eile = 1.0
			for i in 6:
				await process_frame
		elif t.size() > 1:
			m.eile = 0.1
			m.anwerfen()
			var bis := Time.get_ticks_msec() + int(float(t[1]) * 10000.0)
			while Time.get_ticks_msec() < bis:
				await process_frame
			m._lauf.pause()
	for i in 4:
		await process_frame
