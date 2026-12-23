extends SceneTree
## Headless-Tests der Spiellogik:
##   godot --headless --path spiel --script res://tests/test_logik.gd

var fehler := 0
var anzahl := 0


func pruefe(bedingung: bool, text: String) -> void:
	anzahl += 1
	if not bedingung:
		fehler += 1
		printerr("FEHLER: ", text)


func nahe(a: float, b: float, text: String) -> void:
	pruefe(absf(a - b) < 0.001, "%s (ist %s, erwartet %s)" % [text, a, b])


func _init() -> void:
	_alle.call_deferred()


func _alle() -> void:
	var handel := preload("res://maps/bunker/markt/handel.gd")
	pruefe(handel.wert([1,1,9])==21 and handel.wert([1,10,5])==16,"Asse zählen flexibel")
	pruefe(handel.auszahlung([13,12],[10,10],250)==250,"Gleichstand erstattet Einsatz")
	pruefe(handel.auszahlung([10,8],[10,6,9],250)==500,"Bank überkauft")
	pruefe(handel.auszahlung([10,9,3],[10,6,9],250)==0,"Spieler zuerst überkauft")
	pruefe(handel.ruf(3)==1 and handel.ruf(4)==2 and handel.ruf(90)==5,"Rufstufen")
	pruefe(handel.faelschung(0,0.1) and not handel.faelschung(5,0.0),"Vertrauen schützt vor Fälschungen")
	var pistole: WaffenDaten = load("res://waffen/daten/dienstpistole.tres")
	teste_schaden(pistole)
	teste_magazin(pistole)
	teste_rueckstoss(pistole)
	teste_waffen()
	teste_waffenoptik()
	teste_effektwerk()
	teste_haende()
	teste_aufsaetze()
	teste_resonanz()
	teste_resonanz_grade()
	teste_waffenleiter()
	teste_endbilder()
	teste_resonanz_wirkungen()
	teste_sprache()
	teste_ausruestung()
	teste_fortschritt_und_sonderwaffen()
	teste_spezialgegner()
	teste_etagen_gegner()
	teste_elite()
	teste_run()
	teste_schicht()
	teste_werk()
	teste_anzugraum()
	teste_marks()
	teste_schleusen()
	teste_boerse()
	teste_implantate()
	teste_saalplan()
	teste_akte()
	teste_raumvorrat()
	teste_kolonieklang()
	teste_poker()
	teste_blackjack()
	teste_verwaltung()
	teste_grusel()
	teste_quest()
	teste_chor()
	teste_runkarten()
	teste_wellen(pistole)
	teste_konto()
	teste_granaten()
	teste_nahkampf()
	teste_wertung()
	teste_gesundheit()
	teste_tarnung()
	teste_geisterschicht()
	teste_lichtstimmung()
	teste_optik()
	teste_anzug_schild()
	teste_atlas()
	teste_raumgraph()
	teste_kristallgrube()
	teste_fahrzeuge()
	teste_stoffe()
	teste_fels_und_spuren()
	teste_spielgefuehl()
	teste_einstellungen()
	teste_belegung()
	teste_gamepad()
	teste_herausforderungen()
	await teste_trefferpause()
	await teste_blockmaenner()
	for methode in get_method_list():
		if String(methode.name).begins_with("teste_szene_"):
			call(methode.name, pistole)
	await teste_schuss_im_testraum()
	await teste_zerlegen()
	teste_zielwahl()
	# Musik vor dem Beenden anhalten: sonst hält der Audiothread manchmal noch ein Stück fest („resources still in use“)
	var tonspur := root.get_node_or_null("Tonspur")
	if tonspur:
		for spieler in tonspur.find_children("*", "AudioStreamPlayer", false, false):
			(spieler as AudioStreamPlayer).stop()
	# Der Audiothread läuft nach der Uhr: mit --fixed-fps vergehen ein paar Bilder in Millisekunden, darum echte Zeit
	var bis := Time.get_ticks_msec() + 300
	while Time.get_ticks_msec() < bis:
		await process_frame
	if fehler == 0:
		print("Alle Tests bestanden (%d Prüfungen)" % anzahl)
	else:
		printerr("%d von %d Prüfungen fehlgeschlagen" % [fehler, anzahl])
	quit(1 if fehler else 0)


func teste_waffen() -> void:
	var namen := {}
	for kennung in Arsenal.ALLE:
		var d := Arsenal.daten(kennung)
		pruefe(d != null and Arsenal.kennung(d) == kennung, "Waffe %s lädt" % kennung)
		if d == null:
			continue
		pruefe(not namen.has(d.name), "Name %s ist eindeutig" % d.name)
		namen[d.name] = true
		pruefe(ResourceLoader.exists(d.modell), "Modell von %s liegt in assets/waffen" % d.name)
		var modell := Waffe.modell_bauen(d)
		var netze := modell.find_children("*", "MeshInstance3D", true, false)
		pruefe(netze.size() == 1, "%s hat ein gemeinsames Waffennetz" % d.name)
		if netze.size() == 1:
			var netz := netze[0] as MeshInstance3D
			pruefe(netz.mesh.get_surface_count() == 1, "%s braucht eine Materialfläche" % d.name)
			var stoff := netz.get_active_material(0) as ShaderMaterial
			pruefe(stoff != null and stoff.shader == Waffenoptik.STAHL and stoff.get_shader_parameter("atlas") != null
				and stoff.get_shader_parameter("orm") != null, "%s lädt Farbe und gepackte Materialkarte" % d.name)
		modell.free()
		pruefe(d.magazin > 0 and d.reserve >= d.magazin * 3 and d.feuerrate > 0.5 and d.schaden > 0.0, "Werte von %s sind sinnvoll" % d.name)
		pruefe(d.reichweite_null > d.reichweite_voll and d.min_faktor > 0.0 and d.min_faktor <= 1.0, "Reichweite von %s" % d.name)
		pruefe(d.preis >= 300 and d.preis % 50 == 0, "Preis von %s (%d)" % [d.name, d.preis])
		pruefe(d.art in ["pistole", "schrot", "mp", "gewehr"], "Art von %s (%s)" % [d.name, d.art])
		pruefe(Klang.SCHUSS.has(d.klang), "Schussklang von %s (%s)" % [d.name, d.klang])
		pruefe(d.beschreibung != "", "Beschreibung von %s" % d.name)
		pruefe(d.ist_schrot() == (d.art == "schrot"), "nur Schrotflinten verschießen Schrot (%s)" % d.name)
		pruefe(d.skala > 0.05 and d.skala < 0.2, "Größe in der Hand von %s" % d.name)
	pruefe(Arsenal.ALLE[0] == Arsenal.START, "Dienstpistole ist die Standard-Startwaffe")
	pruefe(Arsenal.daten("gibt_es_nicht").name == "Dienstpistole", "unbekannte Startwaffe: Dienstpistole")
	var pump := Arsenal.daten("pumpgun")
	var flinte := Arsenal.daten("doppelflinte")
	var ak := Arsenal.daten("sturmgewehr")
	var pistole := Arsenal.daten("dienstpistole")
	var nah := pump.schrot * Schaden.berechne(pump, &"koerper", 3.0)
	pruefe(nah >= Wellen.leben(5, Wellen.Stufe.NORMAL), "Pumpgun legt aus 3 m einen Zombie aus Welle 5 um (%.0f)" % nah)
	pruefe(flinte.schrot * Schaden.berechne(flinte, &"koerper", 3.0) >= nah, "Doppelflinte ist nah noch stärker")
	var weit := pump.schrot * Schaden.berechne(pump, &"koerper", 30.0)
	pruefe(weit < Schaden.berechne(ak, &"koerper", 30.0) * 2.0, "auf 30 m ist die Pumpgun schwach (%.0f)" % weit)
	pruefe(not ak.halbautomatisch and ak.feuerrate >= 8.0 and ak.magazin == 30, "Sturmgewehr: Dauerfeuer mit 30 Schuss")
	pruefe(ak.schaden * ak.feuerrate > pistole.schaden * pistole.feuerrate * 1.5, "Sturmgewehr macht deutlich mehr Schaden pro Sekunde")
	pruefe(pump.einzeln_laden and pump.repetieren and not flinte.einzeln_laden, "Pumpgun lädt Patrone für Patrone, die Doppelflinte beide Läufe auf einmal")
	pruefe(Wandkauf.munitionspreis(1200) == 600 and Wandkauf.munitionspreis(750) == 400 and Wandkauf.munitionspreis(100) == 50,
		"Munition an der Wand kostet die Hälfte, auf 50 gerundet")
	# zwei Plätze: frei, sonst ersetzt die neue Waffe die in der Hand; vorhandene behalten ihren Platz
	pruefe(Arsenal.platz_fuer([], -1, "pumpgun") == 0, "erste Waffe in Platz 1")
	pruefe(Arsenal.platz_fuer(["dienstpistole"], 0, "pumpgun") == 1, "zweite Waffe in den freien Platz")
	pruefe(Arsenal.platz_fuer(["dienstpistole", "pumpgun"], 1, "sturmgewehr") == 1, "dritte Waffe ersetzt die in der Hand (Platz 2)")
	pruefe(Arsenal.platz_fuer(["dienstpistole", "pumpgun"], 0, "sturmgewehr") == 0, "dritte Waffe ersetzt die in der Hand (Platz 1)")
	pruefe(Arsenal.platz_fuer(["dienstpistole", "pumpgun"], 0, "pumpgun") == 1, "vorhandene Waffe behält ihren Platz")
	# Patrone für Patrone
	var m := Magazin.new(pump)
	m.inhalt = 4
	m.reserve = 1
	pruefe(m.nachladen_eine() and m.inhalt == 5 and m.reserve == 0, "eine Patrone rutscht ins Magazin")
	pruefe(not m.nachladen_eine() and m.inhalt == 5, "ohne Reserve keine Patrone")
	m.inhalt = 6
	m.reserve = 10
	pruefe(not m.nachladen_eine() and m.reserve == 10, "volles Röhrenmagazin nimmt nichts")
	# Streukegel: alle Richtungen liegen im Kegel
	var im_kegel := true
	for i in 200:
		var r := Waffe.streuen(Vector3.FORWARD, 5.0, Vector3.RIGHT, Vector3.UP)
		im_kegel = im_kegel and rad_to_deg(r.angle_to(Vector3.FORWARD)) <= 5.0001 and absf(r.length() - 1.0) < 0.001
	pruefe(im_kegel, "Schrotkugeln bleiben im Streukegel")


func teste_aufsaetze() -> void:
	var plaetze := {}
	for id: String in Aufsaetze.ALLE:
		var a: Dictionary = Aufsaetze.ALLE[id]
		pruefe(a.platz in Aufsaetze.PLAETZE, "%s hat einen Platz" % id)
		pruefe(int(a.preis) >= 300 and int(a.preis) % 50 == 0, "Preis von %s" % id)
		plaetze[a.platz] = true
		var m := Aufsaetze.modell(id)
		pruefe(m.find_children("*", "MeshInstance3D", true, false).size() > 0, "%s hat ein Modell" % id)
		m.free()
	pruefe(plaetze.size() == Aufsaetze.PLAETZE.size(), "jeder Platz hat Aufsätze")
	# Umbauen: MP wird zum Gewehr, Sturmgewehr fast zur MP
	var mp_gewehr := Aufsaetze.werte(Arsenal.daten("maschinenpistole"), ["schwerer_lauf", "praezisionsschaft", "feinabzug", "praezisionslauf"].slice(0, 3))
	var ak_roh := Arsenal.daten("sturmgewehr")
	pruefe(mp_gewehr.schaden >= ak_roh.schaden and mp_gewehr.halbautomatisch, "MP mit schwerem Lauf und Feinabzug trifft wie ein Gewehr (%.0f)" % mp_gewehr.schaden)
	var ak_mp := Aufsaetze.werte(ak_roh, ["kurzlauf", "klappschaft", "schnellabzug"])
	pruefe(ak_mp.feuerrate >= Arsenal.daten("maschinenpistole").feuerrate and ak_mp.streuung_huefte < ak_roh.streuung_huefte * 0.7,
		"Sturmgewehr mit Kurzlauf, Klappschaft und Schnellabzug feuert wie eine MP (%.1f)" % ak_mp.feuerrate)
	pruefe(Aufsaetze.werte(Arsenal.daten("maschinenpistole"), ["trommel"]).magazin == 75, "Trommel: 75 Schuss in der MP")
	pruefe(Aufsaetze.werte(ak_roh, ["gurt"]).magazin == 100, "Gurt: 100 Schuss")
	var reihen := Werkbank.verteilen(Aufsaetze.ALLE.keys(), Werkbank.REIHEN.size())
	var laengen: Array[int] = []
	var am_stueck := true
	for reihe: Array in reihen:
		laengen.append(reihe.size())
		for i in reihe.size() - 1:
			# ein Platz endet in seiner Reihe, er taucht in keiner späteren wieder auf
			if Aufsaetze.platz_von(reihe[i]) != Aufsaetze.platz_von(reihe[i + 1]):
				for spaeter: Array in reihen.slice(reihen.find(reihe) + 1):
					am_stueck = am_stueck and not spaeter.any(func(id: String) -> bool: return Aufsaetze.platz_von(id) == Aufsaetze.platz_von(reihe[i]))
	pruefe(laengen.reduce(func(a: int, b: int) -> int: return a + b, 0) == Aufsaetze.ALLE.size() and laengen.max() - laengen.min() <= 4
		and laengen.max() * Werkbank.ABSTAND <= Werkbank.BREITE, "Werkbank: %d ähnlich lange Reihen, die auf die Wand passen (%s)" % [reihen.size(), laengen])
	pruefe(am_stueck, "Werkbank: kein Platz wird auf zwei Reihen zerrissen")
	# Neue Aufsätze: Prismenvisier, Mündungsbremse, Zweibein, Doppelmagazin, Patronenschaft, Salvenabzug
	var mpd := Arsenal.daten("maschinenpistole")
	pruefe(Aufsaetze.werte(mpd, ["prisma"]).fov_visier == Aufsaetze.FOV_PRISMA and Aufsaetze.werte(mpd, ["prisma"]).streuung_visier < mpd.streuung_visier * 0.5,
		"Prismenvisier vergrößert mittel und ist genau")
	pruefe(Aufsaetze.werte(mpd, ["muendungsbremse"]).rueckstoss_hoch < mpd.rueckstoss_hoch * 0.6 and Aufsaetze.hoerweite(["muendungsbremse"]) > Tarnung.LAERM_SCHUSS,
		"Mündungsbremse: kaum Rückstoß, aber weiter zu hören")
	pruefe(Aufsaetze.rueckstoss_faktor(["zweibein"], true) < 0.5 and Aufsaetze.rueckstoss_faktor(["zweibein"], false) == 1.0
		and Aufsaetze.rueckstoss_faktor([], true) == 1.0, "Zweibein stützt nur geduckt")
	var patronen := Aufsaetze.werte(mpd, ["patronenschaft", "magazin_gross"])
	pruefe(patronen.reserve == Aufsaetze.werte(mpd, ["magazin_gross", "patronenschaft"]).reserve
		and patronen.reserve == roundi(Aufsaetze.werte(mpd, ["magazin_gross"]).reserve * Aufsaetze.PATRONEN_RESERVE),
		"Patronenschaft verdoppelt die Reserve, egal in welcher Reihenfolge (%d)" % patronen.reserve)
	var salve := Aufsaetze.werte(Arsenal.daten("dienstpistole"), ["salvenabzug"])
	pruefe(salve.salve == Aufsaetze.SALVE and salve.halbautomatisch and salve.feuerrate >= Aufsaetze.SALVE_TAKT and mpd.salve == 0,
		"Salvenabzug: Dreierstoß je Druck, schnell in der Salve")
	pruefe(Aufsaetze.passt("doppelmagazin", mpd) == "" and Aufsaetze.passt("doppelmagazin", Arsenal.daten("pumpgun")) != "",
		"Doppelmagazin nur an Stangenmagazine")
	var mp := Arsenal.daten("maschinenpistole")
	var ak := Arsenal.daten("sturmgewehr")
	var pistole := Arsenal.daten("dienstpistole")
	var flinte := Arsenal.daten("doppelflinte")
	# ein Aufsatz pro Platz: der neue ersetzt den alten
	var liste := Aufsaetze.einsetzen([], "rotpunkt")
	liste = Aufsaetze.einsetzen(liste, "griff")
	liste = Aufsaetze.einsetzen(liste, "holo")
	pruefe(liste == ["griff", "holo"], "Holo ersetzt das Rotpunktvisier (%s)" % [liste])
	# Werte ändern nur die Kopie
	var w := Aufsaetze.werte(mp, ["griff", "magazin_gross", "schalldaempfer"])
	pruefe(mp.magazin == 30 and mp.klang == "mp", "Daten der Waffe bleiben unverändert")
	pruefe(w.magazin == 45 and w.reserve > mp.reserve, "großes Magazin: 45 Schuss (%d)" % w.magazin)
	pruefe(w.rueckstoss_hoch < mp.rueckstoss_hoch * 0.7, "Griff mindert den Rückstoß")
	pruefe(w.klang == "gedaempft" and Klang.SCHUSS.has(w.klang) and w.schaden < mp.schaden, "Schalldämpfer: leiser, etwas weniger Schaden")
	pruefe(Aufsaetze.hoerweite(["schalldaempfer"]) < Tarnung.LAERM_SCHUSS / 3.0 and Aufsaetze.hoerweite([]) == Tarnung.LAERM_SCHUSS,
		"gedämpfte Schüsse hört man viel weniger weit")
	pruefe(Aufsaetze.werte(mp, ["laser"]).streuung_huefte < mp.streuung_huefte * 0.6, "Laser: genauer aus der Hüfte")
	var fern := Aufsaetze.werte(ak, ["zielfernrohr"])
	pruefe(fern.fov_visier < 20.0 and fern.streuung_visier < ak.streuung_visier * 0.2, "Zielfernrohr vergrößert und ist genau")
	pruefe(Schaden.berechne(Aufsaetze.werte(ak, ["langer_lauf"]), &"koerper", 30.0) > Schaden.berechne(ak, &"koerper", 30.0) * 1.2,
		"langer Lauf: mehr Schaden auf 30 m")
	pruefe(Aufsaetze.grosses_magazin(6) == 9 and Aufsaetze.grosses_magazin(2) == 4, "großes Magazin rundet auf")
	# was wohin passt
	pruefe(Aufsaetze.passt("zielfernrohr", ak) == "" and Aufsaetze.passt("zielfernrohr", pistole) != "", "Zielfernrohr nur ans Gewehr")
	pruefe(Aufsaetze.passt("griff", pistole) != "" and Aufsaetze.passt("griff", mp) == "", "Griff nicht an Pistolen")
	pruefe(Aufsaetze.passt("magazin_gross", flinte) != "" and Aufsaetze.passt("schalldaempfer", flinte) != "", "Doppelflinte nimmt kein Magazin und keinen Dämpfer")
	for kennung in Arsenal.ALLE:
		var anzahl := 0
		for id: String in Aufsaetze.ALLE:
			if Aufsaetze.passt(id, Arsenal.daten(kennung)) == "":
				anzahl += 1
		pruefe(anzahl >= 4, "an %s passen mindestens vier Aufsätze (%d)" % [kennung, anzahl])
	teste_halterungen()


## Halterungen: was an welche Waffe passt, wo es sitzt und welche Teile des Modells es ersetzt.
func teste_halterungen() -> void:
	for kennung: String in Arsenal.ALLE:
		pruefe(Halterungen.hat(kennung), "%s hat Halterungen" % kennung)
		var h: Dictionary = Halterungen.WAFFEN.get(kennung, {})
		for id: String in h.get("passt", []):
			pruefe(Aufsaetze.ALLE.has(id), "%s: bekannter Aufsatz %s" % [kennung, id])
			pruefe(not Halterungen.orte(kennung, id).is_empty(), "%s: %s hat einen Ort" % [kennung, id])
			var form := Halterungen.form(kennung, id, Arsenal.daten(kennung).skala)
			var m := Aufsaetze.modell(id, 1, form)
			pruefe(m.find_children("*", "MeshInstance3D", true, false).size() > 0, "%s: %s hat ein Modell an der Waffe" % [kennung, id])
			m.free()
	for kennung: String in Arsenal.SONDER:
		pruefe(not Halterungen.hat(kennung) and Aufsaetze.passt("rotpunkt", Arsenal.daten(kennung)) == "Eigenes Rohrpost-System", "%s: keine Aufsätze" % kennung)
	var flinte := Arsenal.daten("doppelflinte")
	var pumpe := Arsenal.daten("pumpgun")
	var revolver := Arsenal.daten("revolver")
	for id in ["schalldaempfer", "rotpunkt", "holo", "kurzlauf", "magazin_gross", "gurt", "klappschaft", "schnellabzug"]:
		pruefe(Aufsaetze.passt(id, flinte) != "", "Doppelflinte: kein %s" % Aufsaetze.name_von(id))
	for id in ["schalldaempfer", "griff", "trommel", "gurt", "zielfernrohr"]:
		pruefe(Aufsaetze.passt(id, pumpe) != "", "Pumpgun: kein %s" % Aufsaetze.name_von(id))
	pruefe(Aufsaetze.passt("schnellwechsel", revolver) == "" and Aufsaetze.passt("schalldaempfer", revolver) != "",
		"Revolver: Schnelllader ja, Dämpfer nein")
	pruefe(Aufsaetze.passt("zielfernrohr", pumpe) == "Nur für Revolver und Sturmgewehr", "Grund nennt die passenden Waffen")
	pruefe(Halterungen.orte("doppelflinte", "langer_lauf").size() == 2, "Doppelflinte: Laufaufsatz an beiden Läufen")
	pruefe(Halterungen.magazin_art("pumpgun", "schnellwechsel") == "halter" and Halterungen.magazin_art("pumpgun", "magazin_gross") == "rohr",
		"Pumpgun: Patronenhalter und Röhrenverlängerung")
	# ersetzte Teile: genau das Magazin (Schaft, Abzug) fällt aus dem Netz, der Rest bleibt
	for kennung: String in Arsenal.ALLE:
		var d := Arsenal.daten(kennung)
		var modell := (load(d.modell) as PackedScene).instantiate()
		var netz := (modell.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		var alle := (netz.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
		for id: String in ["magazin_gross", "klappschaft", "feinabzug"]:
			var weg := Halterungen.verdeckt(kennung, [id])
			if weg.is_empty() or not Halterungen.passt_an(kennung, id):
				continue
			var ohne := Halterungen.ohne_teile(netz, weg)
			var rest := (ohne.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
			pruefe(rest < alle and rest > alle * 0.55, "%s: %s ersetzt ein Teil des Modells (%d von %d Ecken bleiben)" % [kennung, id, rest, alle])
		modell.free()


## Ausrüstung aus dem Waffeneditor: nur Passendes bleibt, Blättern mit „nichts“, Speicherform.
func teste_ausruestung() -> void:
	var e := Ausruestung.bereinigen("dienstpistole", {"aufsaetze": ["rotpunkt", "holo", "griff", "gibt_es_nicht", "laser", 7],
		"resonanz": "echo", "stufe": 14, "leiter": true})
	pruefe(e.aufsaetze == ["rotpunkt", "laser"], "Editor: eine Optik, kein Holo und kein Griff an der Pistole (%s)" % [e.aufsaetze])
	pruefe(e.resonanz == "echo" and e.stufe == Waffenleiter.STUFEN, "Editor: Stufe wird auf X begrenzt")
	pruefe(Ausruestung.bereinigen("pumpgun", {"resonanz": "echo", "stufe": 7, "leiter": true}).stufe == 7, "Editor: Stufe I bis X bleibt")
	var alt := Ausruestung.bereinigen("sturmgewehr", {"aufsaetze": [], "resonanz": "zeitriss", "stufe": 3})
	pruefe(alt.resonanz == "zeitriss" and alt.stufe == Waffenleiter.AB_ENTFESSELT, "alter Speicherstand: Form III/II wird Stufe V (%s)" % [alt])
	pruefe(Ausruestung.bereinigen("sturmgewehr", {"resonanz": "echo", "stufe": 2}).stufe == 5
		and Ausruestung.bereinigen("sturmgewehr", {"resonanz": "echo", "stufe": 1}).stufe == 1, "alter Speicherstand: I bleibt I, II wird V")
	pruefe(Ausruestung.zusammenfassung({"aufsaetze": [], "resonanz": "echo", "stufe": 10}).ends_with("Echo X"), "Menü zeigt Stufe X")
	pruefe(Ausruestung.bereinigen("pumpgun", "Unsinn") == {"aufsaetze": [], "resonanz": "", "stufe": 0, "leiter": true}, "Editor: kaputter Eintrag wird leer")
	pruefe(Ausruestung.bereinigen("pumpgun", {"resonanz": "zauber", "stufe": 2}).resonanz == "", "Editor: unbekannte Resonanz fällt weg")
	pruefe(Ausruestung.bereinigen("pumpgun", {"resonanz": "echo", "stufe": 0}).resonanz == "", "Editor: Resonanz braucht Stufe")
	var mp := Arsenal.daten("maschinenpistole")
	pruefe(Ausruestung.auswahl("magazin", mp) == ["magazin_gross", "trommel", "schnellwechsel", "doppelmagazin"], "Editor: Magazine für die MP, kein Gurt")
	pruefe(Ausruestung.auswahl("schaft", Arsenal.daten("dienstpistole")).is_empty(), "Editor: kein Schaft für Pistolen")
	for kennung: String in Arsenal.ALLE:
		var d := Arsenal.daten(kennung)
		if d.get("sonder"):
			continue   # Sonderwaffen (Rohrpost) nehmen keine Aufsätze
		var zahl := 0
		for platz: String in Aufsaetze.PLAETZE:
			zahl += Ausruestung.auswahl(platz, d).size()
		pruefe(zahl > 0, "Editor: %s hat Aufsätze zur Wahl" % d.name)
	pruefe(Ausruestung.blaettern(["a", "b"], "", 1) == "a" and Ausruestung.blaettern(["a", "b"], "b", 1) == "", "Editor: Blättern vorwärts mit „nichts“")
	pruefe(Ausruestung.blaettern(["a", "b"], "", -1) == "b", "Editor: Blättern rückwärts")
	var liste := Ausruestung.belegen(["rotpunkt", "griff"], "optik", "holo")
	pruefe(liste.has("holo") and not liste.has("rotpunkt") and liste.has("griff"), "Editor: Platz neu belegen")
	pruefe(Ausruestung.belegen(liste, "unterlauf", "") == ["holo"], "Editor: Aufsatz abnehmen")
	pruefe(Ausruestung.am_platz(liste, "unterlauf") == "griff" and Ausruestung.am_platz(liste, "schaft") == "", "Editor: Aufsatz am Platz")
	pruefe(Ausruestung.zusammenfassung({"aufsaetze": ["rotpunkt"], "resonanz": "zeitriss", "stufe": 2}) == "Rotpunktvisier · Zeitriss II",
		"Editor: Kurzfassung fürs Menü")
	# Speicherform: übersteht ConfigFile
	var cfg := ConfigFile.new()
	cfg.set_value("editor", "ausruestung", {"sturmgewehr": e})
	var wieder := ConfigFile.new()
	wieder.parse(cfg.encode_to_text())
	var zurueck: Variant = wieder.get_value("editor", "ausruestung", {})
	pruefe(zurueck is Dictionary and Ausruestung.bereinigen("sturmgewehr", zurueck.sturmgewehr).resonanz == "echo", "Editor: Ausrüstung lässt sich speichern")


## Kernstücke, Rang und das nächste Ziel (die Karotte am Ende jeder Partie).
func teste_skilltree_ziele() -> void:
	var baum := Skilltree.new()
	for seite in 2:
		for zweig: String in Skilltree.SEITEN[seite].zweige:
			var kerne := Skilltree.knoten_auf_seite(seite, zweig).filter(func(id): return Skilltree.KNOTEN[id].get("kern", false))
			pruefe(kerne.size() == 1, "%s hat auf Seite %d genau ein Kernstück" % [zweig, seite])
			var summe := 0
			for id: String in Skilltree.knoten_im_zweig(zweig):
				if not Skilltree.KNOTEN[id].get("kern", false) and Skilltree.seite_von(id) <= seite:
					for s in Skilltree.max_stufe(id):
						summe += Skilltree.kosten(id, s)
			for id: String in Skilltree.knoten_im_zweig(zweig):   # Kernstücke früherer Seiten zählen mit
				if Skilltree.KNOTEN[id].get("kern", false) and Skilltree.seite_von(id) < seite:
					summe += Skilltree.kosten(id, 0)
			pruefe(summe >= int(Skilltree.KNOTEN[kerne[0]].einsatz), "%s: der Zweig reicht für das Kernstück (%d)" % [zweig, summe])
	baum.splitter = 1000
	for id in ["ruhige_hand", "schnellgriff", "schnellgriff", "kaltes_blut", "jagdfieber"]:
		baum.lernen(id)
	pruefe(baum.einsatz("schuetze") == 3 + 4 + 6 + 8 + 12 and baum.einsatz("arkan") == 0, "Einsatz je Zweig (%d)" % baum.einsatz("schuetze"))
	pruefe(baum.hindernis("abpraller").begins_with("Erst 90 Kernsplitter in Schütze"), "Kernstück braucht Einsatz im Zweig (%s)" % baum.hindernis("abpraller"))
	for id in ["ruhige_hand", "ruhige_hand", "schnellgriff", "kopfgeld", "kopfgeld", "kopfgeld", "kriegskasse", "kriegskasse", "jagdfieber"]:
		baum.lernen(id)
	pruefe(baum.einsatz("schuetze") >= 90 and baum.lernen("abpraller"), "mit genug Einsatz geht das Kernstück")
	pruefe(baum.wirkung().get("abpraller", 0) == 1, "Kernstück wirkt")
	pruefe(Skilltree.rang(0).nummer == 1 and Skilltree.rang(0).titel == "Neuling" and Skilltree.rang(30).nummer == 3, "Rang nach Einsatz")
	var letzter: Array = Skilltree.RAENGE[-1]
	pruefe(Skilltree.rang(99999).bis == -1 and Skilltree.rang(99999).titel == letzter[1], "höchster Rang")
	pruefe(Skilltree.stufen_text("zaeh", 2) == "+30 Leben" and Skilltree.stufen_text("zaeh", 0) == "", "Text je Stufe")
	var neu := Skilltree.new()
	pruefe(neu.naechstes_ziel().id in ["ruhige_hand", "zaeh", "kernsinn"] and neu.naechstes_ziel().fehlt == 3, "ohne Splitter: günstigster Einstieg als Ziel")
	pruefe(neu.ziel_text().contains("noch 3 Kernsplitter"), "Endbild nennt das nächste Ziel (%s)" % neu.ziel_text())
	neu.splitter = 3
	pruefe(neu.ziel_text().contains("jetzt lernbar"), "Endbild sagt, wenn etwas lernbar ist")
	neu.fund_gutschreiben(2)
	pruefe(neu.splitter == 5, "gefundene Kernsplitter werden gutgeschrieben")
	var voll := Skilltree.new()
	voll.splitter = 100000
	for runde in 16:
		for id: String in Skilltree.KNOTEN:
			voll.lernen(id)
	pruefe(voll.naechstes_ziel().is_empty() and voll.ziel_text().begins_with("Skilltree komplett"), "alles gelernt: kein Ziel mehr")
	var gesamt := 0
	for id: String in Skilltree.KNOTEN:
		pruefe(voll.stufe(id) == Skilltree.max_stufe(id), "%s lässt sich ganz lernen" % id)
		for s in Skilltree.max_stufe(id):
			gesamt += Skilltree.kosten(id, s)
	pruefe(voll.eingesetzt() == gesamt and gesamt >= 450, "der ganze Baum ist ein langes Ziel (%d Kernsplitter)" % gesamt)


## Kuriositäten: Schalter lernen, an- und ausschalten, im freien Modus ohne Lernen; Wagnis bringt mehr Kernsplitter.
func teste_skilltree_schalter() -> void:
	var frei_vorher := Steuerung.frei
	Steuerung.frei = false
	var baum := Skilltree.new()
	baum.splitter = 1000
	pruefe(not baum.verfuegbar("konfetti") and not baum.umschalten("konfetti"), "ungelernter Schalter ist im normalen Modus nicht verfügbar")
	pruefe(baum.lernen("konfetti") and baum.ist_an("konfetti") and baum.wirkung().has("konfetti"), "gelernter Schalter ist gleich an")
	pruefe(baum.umschalten("konfetti") and not baum.ist_an("konfetti") and not baum.wirkung().has("konfetti"), "Schalter lässt sich ausschalten")
	pruefe(baum.hindernis("konfetti") == "Ausgereizt", "Schalter lernt man nur einmal")
	pruefe(baum.hindernis("glaskanone").begins_with("Erst Dickhäuter"), "Wagnis-Schalter bauen aufeinander auf")
	for id in ["habenichts", "sprinter", "dickhaeuter", "glaskanone", "blutpreis"]:
		baum.lernen(id)
	var w := baum.wirkung()
	pruefe(is_equal_approx(float(w.splitter), 0.45) and is_equal_approx(float(w.sprint), 0.05) and is_equal_approx(float(w.leben), 50.0),
		"Wagnis: Abwägungen und mehr Kernsplitter summieren sich (%s)" % w)
	pruefe(baum.partie_abrechnen(11, 0) == 44, "Wagnis-Bonus kommt bei den Kernsplittern an")
	var cfg := ConfigFile.new()
	baum.speichern(cfg)
	var geladen := Skilltree.new()
	geladen.laden(cfg)
	pruefe(geladen.an == baum.an and not geladen.ist_an("konfetti") and geladen.ist_an("blutpreis"), "Schalter werden gespeichert")
	Steuerung.frei = true
	var frei := Skilltree.new()
	pruefe(frei.verfuegbar("finale") and frei.umschalten("finale") and frei.wirkung().has("finale") and frei.stufe("finale") == 0,
		"freier Modus: jeder Schalter ohne Lernen")
	pruefe(not frei.verfuegbar("kopfjaeger") and not frei.verfuegbar("ruhige_hand"), "freier Modus schenkt nur Schalter, keine Perks")
	Steuerung.frei = false
	pruefe(not frei.wirkung().has("finale"), "zurück im normalen Modus wirkt der ungelernte Schalter nicht mehr")
	baum.zuruecksetzen()
	pruefe(baum.an.is_empty() and baum.stufen.is_empty(), "Zurücksetzen räumt auch die Schalter ab")
	Steuerung.frei = frei_vorher
	# Ansager und Zeitlupe
	var spass := Spielereien.new()
	pruefe(spass.ansagen() == "" and spass.ansagen() == "Doppel!" and spass.ansagen() == "Dreifach!", "Ansager zählt schnelle Kills")
	for i in 5:
		spass.ansagen()
	pruefe(spass.ansagen() == "Massaker!", "lange Serie: Massaker")
	spass.free()
	var tempo := Engine.time_scale
	pruefe(Spielereien.zeitlupe(self) and Engine.time_scale < tempo, "Zeitlupen-Finale bremst die Zeit")
	pruefe(not Spielereien.zeitlupe(self), "keine zweite Zeitlupe obendrauf")
	Spielereien.zeitlupe_ende()
	pruefe(is_equal_approx(Engine.time_scale, tempo), "danach läuft die Zeit wie vorher")


## Tiefenschicht: Perks bleiben gelernt, wirken aber nur auf begrenzten Ausrüst-Plätzen, die mit dem Rang mehr werden.
func teste_skilltree_ausruesten() -> void:
	var baum := Skilltree.new()
	pruefe(baum.hindernis("kopfjaeger").begins_with("Erst Abpraller"), "Tiefenschicht öffnet sich hinter dem Kernstück")
	baum.stufen["abpraller"] = 1
	baum.splitter = 1000
	pruefe(baum.lernen("kopfjaeger") and baum.ausgeruestet("kopfjaeger"), "erster gelernter Tiefen-Perk ist gleich ausgerüstet")
	pruefe(not Skilltree.ist_ausruestbar("kopfsalve") and not Skilltree.ist_ausruestbar("ruhige_hand") and Skilltree.ist_ausruestbar("notration"),
		"nur Perks der Tiefenschicht brauchen Plätze, Kernstücke wirken immer")
	for id in ["atempause", "splitterspur", "patronengurt"]:
		baum.stufen[id] = 1
	pruefe(baum.plaetze() == Skilltree.PLAETZE_START, "zu Beginn %d Plätze (%d)" % [Skilltree.PLAETZE_START, baum.plaetze()])
	pruefe(baum.ausruesten("atempause") == "" and baum.ausruesten("splitterspur") == "", "Perks ausrüsten")
	pruefe(baum.ausruesten("patronengurt") == "Alle Plätze belegt" and not baum.wirkung().has("patronengurt"), "mehr als die Plätze geht nicht")
	pruefe(baum.ausruesten("kopfjaeger") == "" and baum.ausruesten("patronengurt") == "", "umstecken kostet nichts")
	var w := baum.wirkung()
	pruefe(w.has("patronengurt") and w.has("atempause") and not w.has("kopfserie"), "nur ausgerüstete Perks wirken (%s)" % w)
	pruefe(baum.ausruesten("zielmarke") == "Noch nicht gelernt", "ungelernte Perks lassen sich nicht ausrüsten")
	var cfg := ConfigFile.new()
	baum.speichern(cfg)
	var geladen := Skilltree.new()
	geladen.laden(cfg)
	pruefe(geladen.ausgeruestet("patronengurt") and not geladen.ausgeruestet("kopfjaeger"), "Ausrüstung wird gespeichert")
	var voll := Skilltree.new()
	for id: String in Skilltree.KNOTEN:
		voll.stufen[id] = Skilltree.max_stufe(id)
	var tief := Skilltree.knoten_auf_seite(1).filter(func(id): return Skilltree.ist_ausruestbar(id))
	pruefe(voll.plaetze() > Skilltree.PLAETZE_START and voll.plaetze() < tief.size(),
		"mit höchstem Rang mehr Plätze, aber nie alle Perks auf einmal (%d von %d)" % [voll.plaetze(), tief.size()])
	var gesamt := voll.eingesetzt()
	pruefe(gesamt >= 4000, "der ganze Skilltree trägt viele Stunden (%d Kernsplitter)" % gesamt)
	pruefe(Skilltree.rang(gesamt).bis == -1, "alles gelernt: höchster Rang")


func teste_fortschritt_und_sonderwaffen() -> void:
	var baum := Skilltree.new()
	pruefe(Skilltree.splitter_fuer(1, 7) == 0 and Skilltree.splitter_fuer(4, 16) == 11 and Skilltree.splitter_fuer(4, 16, 0.2) == 13,
		"Kernsplitter: drei je überstandene Welle, einer je acht Kills, Bonus aus Kernsinn")
	pruefe(baum.partie_abrechnen(3, 8) == 7 and baum.splitter == 7 and baum.beste_welle == 3, "Partie bringt Kernsplitter")
	pruefe(baum.hindernis("schnellgriff").begins_with("Erst Ruhige Hand"), "Schnellgriff braucht erst Ruhige Hand")
	pruefe(baum.lernen("ruhige_hand") and baum.splitter == 4 and baum.stufe("ruhige_hand") == 1, "erste Stufe kostet 3")
	pruefe(baum.lernen("schnellgriff") and baum.splitter == 0, "danach geht Schnellgriff (4)")
	pruefe(baum.hindernis("ruhige_hand") == "Zu wenig Kernsplitter" and not baum.lernen("ruhige_hand"), "ohne Splitter keine Stufe")
	baum.splitter = 100
	for i in 5:
		baum.lernen("zaeh")
	pruefe(baum.stufe("zaeh") == 3 and baum.hindernis("zaeh") == "Ausgereizt", "Zäh hat höchstens drei Stufen")
	pruefe(baum.hindernis("anzugtasche").begins_with("Erst Lange Beine") and baum.lernen("lange_beine") and baum.lernen("anzugtasche"),
		"Anzugtasche nach Lange Beine")
	var w := baum.wirkung()
	pruefe(is_equal_approx(w.leben, 45.0) and w.anzug_plaetze == 1 and is_equal_approx(w.kopfschuss, 0.1) and is_equal_approx(w.sprint, 0.06)
		and not w.has("lebensfunke"),
		"Wirkungen summieren sich je Stufe (%s)" % w)
	for id: String in Skilltree.KNOTEN:
		var k: Dictionary = Skilltree.KNOTEN[id]
		var kosten: Array = k.kosten
		pruefe(k.zweig in Skilltree.ZWEIGE and kosten.size() == int(k.stufen) and k.get("braucht", "") in Skilltree.KNOTEN.keys() + [""],
			"Knoten %s ist vollständig" % id)
		for schluessel: String in k.wirkung:
			pruefe(Skilltree.WIRKUNGEN.has(schluessel), "Wirkung %s ist bekannt" % schluessel)
		pruefe((k.stufen_text as Array).size() == int(k.stufen) and String(k.symbol) != "", "Knoten %s hat Text je Stufe und ein Bild" % id)
		pruefe(k.zweig in Skilltree.SEITEN[Skilltree.seite_von(id)].zweige, "Knoten %s steht auf einer Seite mit seinem Zweig" % id)
		for anderer: String in Skilltree.KNOTEN:
			if anderer != id and Skilltree.KNOTEN[anderer].zweig == k.zweig and Skilltree.seite_von(anderer) == Skilltree.seite_von(id):
				pruefe(Skilltree.KNOTEN[anderer].platz != k.platz, "%s und %s liegen nicht übereinander" % [id, anderer])
	teste_skilltree_ziele()
	teste_skilltree_schalter()
	teste_skilltree_ausruesten()
	var cfg := ConfigFile.new()
	baum.speichern(cfg)
	var geladen := Skilltree.new()
	geladen.laden(cfg)
	pruefe(geladen.stufen == baum.stufen and geladen.splitter == baum.splitter and geladen.beste_welle == 3, "Skilltree kann gespeichert werden")
	var gesamt := baum.splitter
	for id: String in baum.stufen:
		for s in int(baum.stufen[id]):
			gesamt += Skilltree.kosten(id, s)
	baum.zuruecksetzen()
	pruefe(baum.stufen.is_empty() and baum.splitter == gesamt, "Zurücksetzen gibt alle Splitter zurück")
	# erster Skilltree (Punkte, Knoten ausdauer/montage/vorrat) wird zu Kernsplittern
	var alt := ConfigFile.new()
	alt.set_value("skilltree", "punkte", 2)
	alt.set_value("skilltree", "freigeschaltet", ["ausdauer", "montage"])
	alt.set_value("skilltree", "beste_welle", 5)
	var umgezogen := Skilltree.new()
	umgezogen.laden(alt)
	pruefe(umgezogen.splitter == 5 * Skilltree.SPLITTER_JE_ALTEM_PUNKT and umgezogen.beste_welle == 5, "alte Skillpunkte werden zu Kernsplittern")
	umgezogen.speichern(alt)
	pruefe(not alt.has_section_key("skilltree", "punkte") and not alt.has_section_key("skilltree", "freigeschaltet"),
		"alte Einträge werden nur einmal umgerechnet")
	for id: String in Arsenal.SONDER:
		var d := Arsenal.daten(id)
		pruefe(id not in Arsenal.startwahl(false) and id in Arsenal.startwahl(true), "%s nur im Freien Modus als Startwaffe" % id)
		pruefe(Arsenal.kennung(d) == id and d.art == "sonder", "%s hat eigene Waffendaten" % id)
		pruefe(Ausruestung.auswahl("optik", d).is_empty(), "%s zeigt keine unpassenden Aufsätze" % id)
		var m := Waffe.modell_bauen(d)
		pruefe(not m.find_children("*", "MeshInstance3D", true, false).is_empty(), "%s hat ein eigenes Modell" % id)
		m.free()


## Endbilder der Waffen (waffen/endbilder.gd): Ausbau auf IV, VII, X, eigener Klang ab V, Name und Sonderschuss auf X.
func teste_endbilder() -> void:
	pruefe(Endbilder.ausbau(0) == 0 and Endbilder.ausbau(3) == 0 and Endbilder.ausbau(4) == 1 and Endbilder.ausbau(6) == 1 and Endbilder.ausbau(7) == 2
		and Endbilder.ausbau(9) == 2 and Endbilder.ausbau(10) == 3, "Ausbau ab Stufe IV, VII und X")
	for kennung: String in Endbilder.WAFFEN:
		var e: Dictionary = Endbilder.WAFFEN[kennung]
		pruefe(kennung in Arsenal.ALLE or kennung in Arsenal.SONDER, "Endbild %s gehört zu einer Waffe" % kennung)
		pruefe(Englisch.TEXTE.has(e.name) and Englisch.TEXTE.has(e.info), "%s: Name und Beschreibung in beiden Sprachen" % e.name)
		pruefe(Schussklang.ARTEN.has(e.klang), "%s hat seinen eigenen Schussklang" % e.name)
		for a in [1, 2, 3]:
			pruefe(Endbild.gibt_es(kennung, a), "%s: Modell für Ausbau %d liegt in assets/waffen/endbild" % [e.name, a])
		pruefe(Endbild.BAU.has(kennung) and (Endbild.BAU[kennung] as Array).size() == 3, "%s: Anbau für drei Ausbaustufen beschrieben" % e.name)
		pruefe(Endbilder.name_von(kennung, 9) == "" and Endbilder.name_von(kennung, 10) == e.name, "%s: Name erst auf Stufe X" % e.name)
		pruefe(Endbilder.klang(kennung, 4, "resonanz") == "resonanz" and Endbilder.klang(kennung, 5, "resonanz") == e.klang, "%s: eigener Klang ab Stufe V" % e.name)
		pruefe(Endbilder.sonder(kennung, 9) == "" and Endbilder.sonder(kennung, 10) == e.sonder, "%s: Sonderschuss erst auf Stufe X" % e.name)
	for r: String in Endbilder.REGISTER:
		pruefe(Englisch.TEXTE.has(r), "Register %s in beiden Sprachen" % r)
	pruefe(Endbilder.klang("keine", 10, "resonanz") == "resonanz" and Endbilder.name_von("keine", 10) == "", "Waffe ohne Endbild bleibt, wie sie ist")
	pruefe(Endbilder.anzeige("sturmgewehr", "Sturmgewehr", "singularitaet", 9) == "Sturmgewehr · Singularität IX"
		and Endbilder.anzeige("sturmgewehr", "Sturmgewehr", "singularitaet", 10) == "Schichtende · Singularität X", "auf Stufe X trägt die Waffe ihren Namen")
	pruefe(Endbilder.anzeige("pumpgun", "Pumpgun", "echo", 10, 1) == "Die Schrotorgel · Echo X · Schlag", "die Schrotorgel nennt ihr Register")
	# Schrotorgel
	pruefe(Endbilder.register_weiter(0) == 1 and Endbilder.register_weiter(2) == 0, "Register laufen im Kreis")
	var pumpe := Aufsaetze.werte(Arsenal.daten("pumpgun"), [])
	var faecher := Endbilder.schuss_werte(pumpe, "register", 0, false)
	var schlag := Endbilder.schuss_werte(pumpe, "register", 1, false)
	var welle := Endbilder.schuss_werte(pumpe, "register", 2, false)
	pruefe(faecher.schrot == roundi(pumpe.schrot * 1.5) and faecher.schrot_streuung > pumpe.schrot_streuung, "Fächer: mehr Kugeln, breiter")
	pruefe(schlag.schrot == pumpe.schrot and schlag.schrot_streuung < pumpe.schrot_streuung * 0.5 and schlag.durchschlag == pumpe.durchschlag + 2
		and schlag.reichweite_voll > pumpe.reichweite_voll, "Schlag: eng, weit, durchschlägt")
	pruefe(welle.schrot == pumpe.schrot and is_equal_approx(welle.schrot_streuung, pumpe.schrot_streuung), "Druckwelle: der Schuss selbst bleibt")
	pruefe(pumpe.schrot == 8 and Endbilder.schuss_werte(pumpe, "", 0, false) == pumpe, "die Werte der Waffe bleiben unberührt")
	pruefe(Endbilder.in_welle(Vector3.ZERO, Vector3.FORWARD, Vector3(1, 0, -4)) and not Endbilder.in_welle(Vector3.ZERO, Vector3.FORWARD, Vector3(0, 0, -9))
		and not Endbilder.in_welle(Vector3.ZERO, Vector3.FORWARD, Vector3(4, 0, -1)) and not Endbilder.in_welle(Vector3.ZERO, Vector3.FORWARD, Vector3(0, 0, 3)),
		"Druckwelle trifft nur den Kegel vor der Mündung")
	# Hornisse
	pruefe(is_equal_approx(Endbilder.schwarm_faktor(0), 1.0) and is_equal_approx(Endbilder.schwarm_faktor(12), 1.3) and is_equal_approx(Endbilder.schwarm_faktor(99), 1.6),
		"Hornisse: Dauerfeuer bis +60 %")
	var koepfe: Array[Vector3] = [Vector3(0.5, 0, -10), Vector3(3, 0, -10), Vector3(0.1, 0, -50)]
	var hin := Endbilder.kopf_suchen(Vector3.ZERO, Vector3.FORWARD, koepfe)
	pruefe(hin.is_equal_approx(Vector3(0.5, 0, -10).normalized()), "Hornisse: Kugel biegt zum Kopf im Kegel")
	pruefe(Endbilder.kopf_suchen(Vector3.ZERO, Vector3.FORWARD, [Vector3(3, 0, -10)] as Array[Vector3]) == Vector3.FORWARD, "kein Kopf im Kegel: Richtung bleibt")
	# Schichtende
	var serie := 0
	var geladen := false
	for i in Endbilder.STEMPEL_TREFFER:
		var r := Endbilder.stempeln(serie, true)
		serie = r[0]
		geladen = r[1]
	pruefe(geladen and serie == 0, "Stempeluhr: zwölf Treffer in Folge laden den Bohrschuss")
	pruefe(Endbilder.stempeln(7, false) == [0, false] and Endbilder.stempeln(3, true) == [4, false], "ein Fehlschuss stellt die Uhr auf null")
	var gewehr := Aufsaetze.werte(Arsenal.daten("sturmgewehr"), [])
	var bohr := Endbilder.schuss_werte(gewehr, "stempel", 0, true)
	pruefe(is_equal_approx(bohr.schaden, gewehr.schaden * Endbilder.BOHRSCHUSS_SCHADEN) and bohr.durchschlag >= 12 and Endbilder.schuss_werte(gewehr, "stempel", 5, false) == gewehr,
		"Bohrschuss: fünffacher Schaden durch alle hindurch, sonst normale Schüsse")
	# Letzte Instanz und Richter: Zähler bis zum besonderen Schuss
	for art: String in ["instanz", "urteil"]:
		var takt := 0
		var bereit := false
		var besondere: Array[int] = []
		for schuss in range(1, 31):
			if bereit:
				besondere.append(schuss)
			var z := Endbilder.zaehlen(takt, art, bereit)
			takt = z[0]
			bereit = z[1]
		var n := Endbilder.schritte(art)
		pruefe(besondere.size() == 30 / n and besondere[0] == n and besondere[1] == 2 * n, "%s: jeder %d. Schuss ist besonders (%s)" % [art, n, str(besondere)])
	var dienst := Aufsaetze.werte(Arsenal.daten("dienstpistole"), [])
	var doppel := Endbilder.schuss_werte(dienst, "instanz", 0, true)
	pruefe(is_equal_approx(doppel.schaden, dienst.schaden * Endbilder.INSTANZ_SCHADEN) and doppel.durchschlag >= 20
		and Endbilder.schuss_werte(dienst, "instanz", 3, false) == dienst, "Letzte Instanz: Doppelschuss stark und durch alle, sonst normal")
	# Nachtwächter
	pruefe(is_equal_approx(Endbilder.laterne_schaden(10.0, 200, 100), 20.0) and is_equal_approx(Endbilder.laterne_schaden(10.0, 100, 100), 10.0),
		"Nachtwächter: Geblendete nehmen doppelten Schaden, bis die Blendung endet")
	# Näherin
	var genaeht: Array[Vector3] = [Vector3(0, 0, 0), Vector3(8, 0, 0), Vector3(2, 0, 0), Vector3(20, 0, 0), Vector3(1, 0, 0), Vector3(3, 0, 0),
		Vector3(4, 0, 0)]
	pruefe(Array(Endbilder.naht_ziele(Vector3.ZERO, genaeht)) == [4, 2, 5, 6], "Näherin: Schaden springt zu den nächsten vier, nicht zu sich selbst und nicht zu weit")
	# Richter
	pruefe(is_equal_approx(Endbilder.urteil_schaden(10.0, 0.0), 30.0) and Endbilder.urteil_schaden(10.0, 3.0) < 30.0
		and Endbilder.urteil_schaden(10.0, 3.0) > 15.0 and Endbilder.urteil_schaden(10.0, 4.0) == 0.0, "Richter: Urteil explodiert, nach außen schwächer")
	# Zwillingsschlund
	pruefe(Endbilder.schlund(100, 110, 60) and not Endbilder.schlund(100, 140, 60) and not Endbilder.schlund(0, 10, 60),
		"Zwillingsschlund: nur zwei Schüsse kurz hintereinander werden zum Feuerstoß")
	pruefe(Endbilder.in_kegel(Vector3.ZERO, Vector3.FORWARD, Vector3(2, 0, -6), Endbilder.SCHLUND_WEITE, Endbilder.SCHLUND_WINKEL)
		and not Endbilder.in_kegel(Vector3.ZERO, Vector3.FORWARD, Vector3(0, 0, -9), Endbilder.SCHLUND_WEITE, Endbilder.SCHLUND_WINKEL)
		and not Endbilder.in_kegel(Vector3.ZERO, Vector3.FORWARD, Vector3(0, 0, 4), Endbilder.SCHLUND_WEITE, Endbilder.SCHLUND_WINKEL),
		"Feuerstoß trifft den breiten Kegel vor der Mündung")
	# Vernieter
	pruefe(is_equal_approx(Endbilder.niet_schaden(100.0, 2, 0.0), 100.0 * Endbilder.NIET_SCHADEN * 2)
		and is_equal_approx(Endbilder.niet_schaden(100.0, 99, 0.0), 100.0 * Endbilder.NIET_SCHADEN * Endbilder.NIET_HOECHSTENS)
		and Endbilder.niet_schaden(100.0, 2, Endbilder.NIET_RADIUS + 0.1) == 0.0 and Endbilder.niet_schaden(100.0, 0, 0.0) == 0.0,
		"Vernieter: je mehr Nieten, desto stärker platzen sie (mit Obergrenze), nur im Umkreis")
	# Schwarm
	var serie_s := 0
	for i in Endbilder.SPLITTER_TREFFER * 2:
		serie_s = Endbilder.splitter_serie(serie_s, true)
	pruefe(Endbilder.splitter(serie_s) == 2 and Endbilder.splitter_serie(serie_s, false) == 0 and Endbilder.splitter(5) == 0
		and Endbilder.splitter(999) == Endbilder.SPLITTER_HOECHSTENS, "Schwarm: je sechs Treffer in Folge ein Splitter, ein Fehlschuss weckt alle auf null")
	# Grubenbrand
	pruefe(is_equal_approx(Endbilder.gas_schaden(100.0, 0.0), 100.0 * Endbilder.GAS_SCHADEN) and Endbilder.gas_schaden(100.0, Endbilder.GAS_RADIUS + 0.1) == 0.0,
		"Grubenbrand: die Wolke zündet in der Mitte voll, außerhalb gar nicht")
	# Teufe
	pruefe(Endbilder.teufe_bisse() == 12, "Teufe: der stehende Bohrer beißt zwölfmal")


## Stufenleiter I bis X (magie/waffenleiter.gd): Kosten, Schaden, Mutationen und die Gegenprobe der Balance.
func teste_waffenleiter() -> void:
	pruefe(Waffenleiter.STUFEN == 10 and Waffenleiter.KRISTALLE == [2, 3, 5, 7, 9, 12, 15, 19, 24, 30] and Waffenleiter.kristalle_bis(10) == 126,
		"zehn Stufen, zusammen 126 Rohkristalle")
	pruefe(Waffenleiter.SCHADEN == [1.5, 2.0, 2.4, 3.0, 3.8, 4.6, 5.6, 7.0, 8.4, 10.0], "Schaden je Stufe")
	for n in range(2, 11):
		var plus := Waffenleiter.schaden_faktor(n) / Waffenleiter.schaden_faktor(n - 1)
		pruefe(plus >= 1.19 and plus <= 1.34 and Waffenleiter.kristalle(n) > Waffenleiter.kristalle(n - 1), "Stufe %d: +%d %% Schaden, teurer als die vorige" % [n, roundi((plus - 1.0) * 100.0)])
	pruefe(Waffenleiter.bosskerne(10) == 1 and Waffenleiter.bosskerne(9) == 0, "nur Stufe X braucht einen Bosskern")
	pruefe(Waffenleiter.effekt(0) == 0 and Waffenleiter.effekt(1) == 1 and Waffenleiter.effekt(4) == 1 and Waffenleiter.effekt(5) == 2 and Waffenleiter.effekt(10) == 2,
		"Resonanz: I bis IV gestimmt, ab V entfesselt")
	pruefe(Waffenleiter.aus_effekt(1) == 1 and Waffenleiter.aus_effekt(1, 3) == 3 and Waffenleiter.aus_effekt(2) == 5 and Waffenleiter.aus_effekt(2, 8) == 8
		and Waffenleiter.aus_effekt(0, 8) == 0, "altes Resonanz I/II wird Stufe I bzw. mindestens V")
	pruefe(Waffenleiter.roemisch(4) == "IV" and Waffenleiter.roemisch(9) == "IX" and Waffenleiter.roemisch(10) == "X", "römische Ziffern")
	pruefe(Waffenleiter.waffen_name("Sturmgewehr", "singularitaet", 7) == "Sturmgewehr · Singularität VII" and Waffenleiter.waffen_name("Revolver", "", 0) == "Revolver",
		"Name der Waffe mit Stufe")
	# Mutationen: drei Plätze, je drei zur Wahl
	pruefe(Waffenleiter.MUTATIONEN.size() == 9 and Waffenleiter.platz_auf(3) == 0 and Waffenleiter.platz_auf(6) == 1 and Waffenleiter.platz_auf(9) == 2
		and Waffenleiter.platz_auf(5) == -1, "neun Mutationen auf Stufe III, VI und IX")
	for platz in 3:
		var wahl := Waffenleiter.wahl(platz)
		pruefe(wahl.size() == 3 and Englisch.TEXTE.has(Waffenleiter.PLAETZE[platz]), "Platz %d: drei zur Wahl (%s)" % [platz, ", ".join(wahl)])
	for id: String in Waffenleiter.MUTATIONEN:
		var m: Dictionary = Waffenleiter.MUTATIONEN[id]
		pruefe(Englisch.TEXTE.has(m.name) and Englisch.TEXTE.has(m.info), "%s hat Name und Beschreibung in beiden Sprachen" % id)
	pruefe(Waffenleiter.mutationen_bereinigen(["bohrer", "rausch", "zwilling"], 6) == ["bohrer", "rausch", ""], "Mutationen über der Stufe fallen weg")
	pruefe(Waffenleiter.mutationen_bereinigen(["rausch", "quatsch"], 10) == ["", "", ""], "falscher Platz und Unbekanntes fallen weg")
	# Angebot der Kammer
	var a := Waffenleiter.angebot("", 0, "echo")
	pruefe(a.stufe == 1 and a.kristalle == 2 and not a.umstimmen, "ohne Resonanz: Stufe I für 2")
	a = Waffenleiter.angebot("echo", 2, "echo")
	pruefe(a.stufe == 3 and a.kristalle == 5 and a.platz == 0, "gleiche Resonanz: nächste Stufe, auf III mit Mutation")
	a = Waffenleiter.angebot("echo", 7, "zeitriss")
	pruefe(a.stufe == 7 and a.umstimmen and a.kristalle == Waffenleiter.UMSTIMMEN and a.platz == -1, "andere Resonanz: nur umstimmen, die Stufe bleibt")
	pruefe(Waffenleiter.angebot("echo", 10, "echo").stufe == 0, "nach X ist Schluss")
	# Werte
	var mp := Arsenal.daten("maschinenpistole")
	var w1 := Aufsaetze.werte(mp, [])
	Waffenleiter.verstaerken(w1, "echo", 1)
	pruefe(is_equal_approx(w1.schaden, mp.schaden * 1.5) and w1.magazin == mp.magazin and w1.klang != "resonanz", "Stufe I: Schaden × 1,5")
	var w5 := Aufsaetze.werte(mp, [])
	Waffenleiter.verstaerken(w5, "echo", 5)
	pruefe(is_equal_approx(w5.schaden, mp.schaden * 3.8) and w5.magazin == ceili(mp.magazin * 1.2) and w5.klang == "resonanz", "Stufe V: × 3,8, Magazin +20 %, eigener Schussklang")
	var w10 := Aufsaetze.werte(mp, [])
	Waffenleiter.verstaerken(w10, "echo", 14)
	pruefe(is_equal_approx(w10.schaden, mp.schaden * 10.0) and w10.magazin == ceili(mp.magazin * 1.5) and w10.reserve == ceili(mp.reserve * 1.5), "Stufe X: × 10, Magazin und Reserve +50 %")
	pruefe(is_equal_approx(Waffenleiter.rausch_faktor(2), 1.0 + 2 * Waffenleiter.RAUSCH_JE_KILL) and is_equal_approx(Waffenleiter.rausch_faktor(9), Waffenleiter.rausch_faktor(Waffenleiter.RAUSCH_STAPEL)),
		"Rausch stapelt bis fünf")
	var stand := 0
	var los := false
	for i in Waffenleiter.AUSRASTER_KILLS:
		var r := Waffenleiter.ausraster_laden(stand)
		stand = r[0]
		los = r[1]
	pruefe(los and stand == 0, "Ausraster nach 20 Kills, dann wieder von vorn")
	# Gegenprobe der Balance (gemeinsame Zahlen, Balance v2): Leben eines normalen Zombies = 60 + 18·(min(w,10)−1), ab
	# Welle 11 × 1,06 je Welle; Stufe n hat man etwa in Welle 2n+1. Auf erwarteter Stufe fällt er durch 2 Körpertreffer
	# Sturmgewehr bzw. höchstens 3 MP; ohne Stufe braucht das Sturmgewehr in Welle 10 schon 6, in Welle 20 schon 10.
	var leben := func(welle: int) -> float:
		return (60.0 + 18.0 * (mini(welle, 10) - 1)) * pow(1.06, maxi(welle - 10, 0))
	var sg := Arsenal.daten("sturmgewehr")
	for n in range(1, 11):
		var hp: float = leben.call(2 * n + 1)
		var treffer_sg := ceili(hp / (sg.schaden * Waffenleiter.schaden_faktor(n)))
		var treffer_mp := ceili(hp / (mp.schaden * Waffenleiter.schaden_faktor(n)))
		pruefe(treffer_sg == 2 and treffer_mp >= 2 and treffer_mp <= 3, "Stufe %d in Welle %d: Sturmgewehr %d, MP %d Körpertreffer" % [n, 2 * n + 1, treffer_sg, treffer_mp])
	pruefe(ceili(float(leben.call(10)) / sg.schaden) == 6 and ceili(float(leben.call(20)) / sg.schaden) == 10, "ohne Stufe: 6 Treffer in Welle 10, 10 in Welle 20")


func teste_resonanz() -> void:
	pruefe(Resonanz.ARTEN.size() == 6, "sechs Resonanzen")
	var farben := {}
	for art: String in Resonanz.ARTEN:
		farben[Resonanz.farbe_von(art).to_html()] = true
		pruefe(Resonanz.name_von(art) != "" and Resonanz.ARTEN[art].info != "", "%s hat Name und Beschreibung" % art)
	pruefe(farben.size() == 6, "jede Resonanz hat ihre eigene Farbe")
	pruefe(Resonanz.STUFEN == 2 and Resonanz.PREISE == [5000, 20000], "zwei Stufen, sie kosten 5000 und 20000")
	pruefe(Resonanz.naechste_stufe("", 0, "echo") == 1 and Resonanz.naechste_stufe("echo", 1, "echo") == 2
		and Resonanz.naechste_stufe("echo", 2, "echo") == 0 and Resonanz.naechste_stufe("echo", 2, "zeitriss") == 1,
		"Kammer: gleiche Resonanz steigt, andere beginnt bei I, nach II ist Schluss")
	pruefe(Resonanz.stufe_begrenzen(3) == 2 and Resonanz.stufe_begrenzen(1) == 1 and Resonanz.stufe_begrenzen(0) == 0, "alte Stufe III wird II")
	for art: String in Resonanz.ARTEN:
		pruefe(Resonanz.zwei_name(art) != "" and Resonanz.zwei_info(art) != "", "%s: Stufe II hat einen eigenen Effekt mit Namen" % art)
	pruefe(Resonanzkammer.dauer(3) > Resonanzkammer.dauer(1) and Resonanzkammer.dauer(1) >= 3.0 and Resonanzkammer.schau(2) == 1
		and Resonanzkammer.schau(5) == 2 and Resonanzkammer.schau(10) == 2, "große Show auf III, V, VI, IX und X dauert länger")
	for art: String in Resonanz.ARTEN:
		pruefe(Resonanzkammer.STIMMTON.has(art), "%s hat einen eigenen Ton im Stimmwerk" % art)
	for art: String in Kammerklang.ARTEN:
		var k := Klang.kammer(art)
		pruefe(k != null and k.get_length() >= float(Kammerklang.ARTEN[art]) * 0.9, "Stimmwerk-Klang %s ist gebacken (%.1f s)" % [art, k.get_length() if k else 0.0])
	pruefe(Resonanz.waffen_name("Sturmgewehr", "singularitaet", 2) == "Sturmgewehr · Singularität II", "Name der aufgeladenen Waffe")
	pruefe(Resonanz.waffen_name("Revolver", "", 0) == "Revolver", "ohne Resonanz bleibt der Name")
	var mp := Arsenal.daten("maschinenpistole")
	var w := Aufsaetze.werte(mp, [])
	Resonanz.verstaerken(w, "echo", 1)
	pruefe(is_equal_approx(w.schaden, mp.schaden * 2.25) and w.magazin > mp.magazin and w.reserve > mp.reserve and w.klang != "resonanz",
		"Relikt-Stufe I: mehr als doppelter Schaden, mehr Munition")
	var w2 := Aufsaetze.werte(mp, [])
	Resonanz.verstaerken(w2, "echo", 2)
	pruefe(w2.schaden > w.schaden * 1.3 and w2.magazin > w.magazin and w2.klang == "resonanz" and Klang.SCHUSS.has("resonanz"),
		"Stufe II: deutlich stärker und eigener Schussklang")
	var w9 := Aufsaetze.werte(mp, [])
	Resonanz.verstaerken(w9, "echo", 3)
	pruefe(is_equal_approx(w9.schaden, w2.schaden), "Stufe III gibt es nicht mehr: wirkt wie II")
	for stufe in [1, 2]:
		pruefe(int(Resonanz.singularitaet(stufe).ladung) > 1 and float(Resonanz.zeitriss(stufe).faktor) < 1.0, "Werte für Stufe %d" % stufe)
	pruefe(float(Resonanz.echo(2).anteil) > float(Resonanz.echo(1).anteil) and float(Resonanz.seelenfaden(2).heilung) > float(Resonanz.seelenfaden(1).heilung),
		"Stufe II wirkt stärker")
	var l := Resonanz.aufladen(0, 1)
	for i in int(Resonanz.ueberspannung(1).ladung) - 2:
		l = Resonanz.aufladen(l[0], 1)
	pruefe(not l[1], "Überspannung lädt erst auf")
	l = Resonanz.aufladen(l[0], 1)
	pruefe(l[1] and l[0] == 0, "… und entlädt sich nach %d Treffern" % int(Resonanz.ueberspannung(1).ladung))
	for art in ["sog", "blitz", "echo", "splitter", "seele", "zeit", "implosion"]:
		pruefe(Klang.resonanz_klang(art).data.size() > 1000, "Klang %s" % art)
	for art: String in Resonanz.ARTEN:
		pruefe(Klang.resonanz_klang("schuss_" + art).data.size() > 1000, "%s hat eine eigene Klangschicht über dem Schuss" % art)
	pruefe(Schussspur.takt(13.0) == 3 and Schussspur.takt(10.0) == 3 and Schussspur.takt(6.0) == 2 and Schussspur.takt(4.2) == 1
		and Schussspur.takt(1.1) == 1, "Schussspur: MP und Sturmgewehr jeder dritte, schnelle Pistolen jeder zweite Schuss")
	var achse := Vector3(0.3, -0.2, -1.0).normalized()
	var basis := Schussspur.basis_zu(achse)
	pruefe(basis.y.is_equal_approx(achse) and absf(basis.x.dot(achse)) < 0.001 and absf(basis.z.dot(achse)) < 0.001, "Ringe stehen quer zur Schussrichtung")
	var zufall := RandomNumberGenerator.new()
	var zacken := Schussspur.zickzack(Vector3.ZERO, Vector3(0, 0, -5), 8, 0.1, zufall)
	pruefe(zacken.size() == 9 and zacken[0] == Vector3.ZERO and zacken[-1] == Vector3(0, 0, -5), "Blitz: Enden bleiben fest")
	var g := Gesundheit.new()
	g.schaden(50.0)
	g.heilen(20.0)
	pruefe(is_equal_approx(g.wert, 70.0), "Seelenfaden heilt sofort")
	g.heilen(500.0)
	pruefe(g.wert == Gesundheit.MAX, "nicht über das Maximum")


## Spielwirkung der Resonanzen (magie/resonanz.gd): Ladung, Werte je Stufe.
func teste_resonanz_wirkungen() -> void:
	var r := [0, false]
	var schuesse := 0
	while not r[1] and schuesse < 50:
		r = Resonanz.laden(r[0], 6)
		schuesse += 1
	pruefe(schuesse == 6 and r[0] == 0, "Ladung: jeder 6. Treffer löst aus, danach beginnt sie neu")
	for stufe in [1]:
		var a := Resonanz.singularitaet(stufe)
		var b := Resonanz.singularitaet(stufe + 1)
		pruefe(int(b.ladung) <= int(a.ladung) and float(b.sog) > float(a.sog) and float(b.kollaps) > float(a.kollaps)
			and float(b.radius) > float(a.radius), "Singularität %d → %d: öfter, stärkerer Sog und Kollaps" % [stufe, stufe + 1])
		pruefe(float(Resonanz.ueberspannung(stufe + 1).laehmung) > float(Resonanz.ueberspannung(stufe).laehmung),
			"Überspannung %d → %d: längere Lähmung" % [stufe, stufe + 1])
		pruefe(float(Resonanz.kristallsaat(stufe + 1).bremse) < float(Resonanz.kristallsaat(stufe).bremse)
			and float(Resonanz.kristallsaat(stufe + 1).saat) > float(Resonanz.kristallsaat(stufe).saat),
			"Kristallsaat %d → %d: bremst mehr, sät öfter weiter" % [stufe, stufe + 1])
		pruefe(int(Resonanz.seelenfaden(stufe + 1).lichter) > int(Resonanz.seelenfaden(stufe).lichter),
			"Seelenfaden %d → %d: mehr Seelenlichter" % [stufe, stufe + 1])
		pruefe(float(Resonanz.zeitriss(stufe + 1).schuld) > float(Resonanz.zeitriss(stufe).schuld)
			and int(Resonanz.zeitriss(stufe + 1).ladung) < int(Resonanz.zeitriss(stufe).ladung), "Zeitriss %d → %d: mehr Zeitschuld, öfter" % [stufe, stufe + 1])
	pruefe(float(Resonanz.kristallsaat(1).saat) == 0.0, "Kristallsaat I sät nicht weiter")
	pruefe(float(Resonanz.echo(2).nachhall) > 0.0 and float(Resonanz.echo(1).nachhall) == 0.0 and float(Resonanz.echo(1).sprung) > 0.0,
		"Echo springt immer weiter, hallt erst auf Stufe II nach")
	# die eigenen Effekte von Stufe II gibt es nur dort
	pruefe(int(Resonanz.singularitaet(1).toechter) == 0 and int(Resonanz.singularitaet(2).toechter) > 0, "Tochterlöcher erst auf Stufe II")
	pruefe(int(Resonanz.ueberspannung(1).kugelblitz) == 0 and int(Resonanz.ueberspannung(2).kugelblitz) > 0, "Kugelblitz erst auf Stufe II")
	pruefe(float(Resonanz.echo(1).rache) == 0.0 and float(Resonanz.echo(2).rache) > 0.0, "Geisterschütze erst auf Stufe II")
	pruefe(float(Resonanz.kristallsaat(1).dornen_radius) == 0.0 and float(Resonanz.kristallsaat(2).dornen_radius) > 1.0, "Dornenfeld erst auf Stufe II")
	pruefe(float(Resonanz.seelenfaden(1).nova_schwelle) == 0.0 and float(Resonanz.seelenfaden(2).nova_schwelle) > 0.0, "Seelennova erst auf Stufe II")
	pruefe(float(Resonanz.zeitriss(1).stillstand) == 0.0 and float(Resonanz.zeitriss(2).stillstand) > 0.5, "Stillstand erst auf Stufe II")
	pruefe(float(Resonanz.zeitriss(2).stillstand) < float(Resonanz.zeitriss(2).dauer), "nach dem Stillstand läuft die Zeitlupe weiter")
	for stufe in [1, 2]:
		var s := Resonanz.singularitaet(stufe)
		pruefe(float(s.dauer) > 1.0 and float(s.kollaps_radius) <= float(s.radius) and float(Resonanz.ueberspannung(stufe).kurzschluss) > 0.0,
			"Werte der Wirkungen für Stufe %d stimmen" % stufe)


## Grade: die Effekte wachsen mit der Waffenstufe I bis X stetig, V bringt die zweite Form, X die Krone.
func teste_resonanz_grade() -> void:
	pruefe(Resonanz.GRADE == Waffenleiter.STUFEN and Resonanz.AB_ZWEI == Waffenleiter.AB_ENTFESSELT, "Grade passen zur Waffenleiter")
	var alt := {"singularitaet": Resonanz.singularitaet, "ueberspannung": Resonanz.ueberspannung, "echo": Resonanz.echo,
		"kristallsaat": Resonanz.kristallsaat, "seelenfaden": Resonanz.seelenfaden, "zeitriss": Resonanz.zeitriss}
	for art: String in Resonanz.ARTEN:
		var form: Callable = alt[art]
		pruefe(Resonanz.werte(art, 1) == form.call(1) and Resonanz.werte(art, Resonanz.AB_ZWEI) == form.call(2),
			"%s: alte Form I = Grad 1, Form II = Grad V" % art)
		pruefe(Englisch.TEXTE.has(Resonanz.KRONE[art][0]) and Englisch.TEXTE.has(Resonanz.KRONE[art][1]), "%s: Krone in beiden Sprachen" % art)
		pruefe(Resonanz.neu_auf(art, 5) == Resonanz.zwei_name(art) and Resonanz.neu_auf(art, 10) == Resonanz.krone_name(art)
			and Resonanz.neu_auf(art, 7) == "", "%s: V und X bringen etwas Neues" % art)
		for g in range(1, Resonanz.GRADE + 1):
			var w := Resonanz.werte(art, g)
			pruefe(int(w.grad) == g and int(w.stufe) == (2 if g >= 5 else 1) and bool(w.krone) == (g == 10), "%s %d: Form und Krone" % [art, g])
	pruefe(Resonanz.pracht(1) == 1.0 and Resonanz.pracht(5) == 2.0, "Pracht: I und V wie die alten Formen")
	var steigt := {
		"singularitaet": ["radius", "sog", "kollaps", "dauer"], "ueberspannung": ["radius", "ziele", "schaden", "laehmung"],
		"echo": ["anteil", "sprung"], "kristallsaat": ["chance", "radius", "schaden"], "seelenfaden": ["heilung", "licht_schaden", "lichter"],
		"zeitriss": ["radius", "dauer", "schuld"]}
	var faellt := {"singularitaet": ["ladung"], "ueberspannung": ["ladung"], "kristallsaat": ["bremse"], "zeitriss": ["ladung", "faktor"]}
	for g in range(1, Resonanz.GRADE):
		pruefe(Resonanz.pracht(g + 1) > Resonanz.pracht(g), "Pracht steigt von %d auf %d" % [g, g + 1])
		for art: String in steigt:
			var a := Resonanz.werte(art, g)
			var b := Resonanz.werte(art, g + 1)
			for feld: String in steigt[art]:
				pruefe(float(b[feld]) >= float(a[feld]), "%s %d → %d: %s sinkt nicht" % [art, g, g + 1, feld])
			for feld: String in faellt.get(art, []):
				pruefe(float(b[feld]) <= float(a[feld]), "%s %d → %d: %s steigt nicht" % [art, g, g + 1, feld])
	for art: String in steigt:
		for feld: String in steigt[art]:
			pruefe(float(Resonanz.werte(art, 10)[feld]) > float(Resonanz.werte(art, 5)[feld]) * 1.2, "%s X: %s deutlich über V" % [art, feld])
	# zweite Form erst ab V, Krone erst auf X
	pruefe(int(Resonanz.werte("singularitaet", 4).toechter) == 0 and int(Resonanz.werte("singularitaet", 5).toechter) == 2
		and int(Resonanz.werte("singularitaet", 8).toechter) == 3 and int(Resonanz.werte("singularitaet", 10).toechter) == 4,
		"Tochterlöcher: keine bis IV, zwei ab V, drei ab VIII, vier auf X")
	pruefe(int(Resonanz.werte("singularitaet", 9).enkel) == 0 and int(Resonanz.werte("singularitaet", 10).enkel) > 0, "Schwarzer Stern nur auf X")
	pruefe(int(Resonanz.werte("ueberspannung", 9).schlaege) == 0 and int(Resonanz.werte("ueberspannung", 10).schlaege) > 0, "Gewitter nur auf X")
	pruefe(int(Resonanz.werte("echo", 9).kette) == 0 and int(Resonanz.werte("echo", 10).kette) > 0, "Geisterchor nur auf X")
	pruefe(float(Resonanz.werte("kristallsaat", 9).berst_schaden) == 0.0 and float(Resonanz.werte("kristallsaat", 10).berst_schaden) > 0.0,
		"Kristallwald nur auf X")
	pruefe(int(Resonanz.werte("seelenfaden", 9).sturz) == 1 and int(Resonanz.werte("seelenfaden", 10).sturz) > 1, "Seelensturm nur auf X")
	pruefe(float(Resonanz.werte("zeitriss", 9).bruch) == 0.0 and float(Resonanz.werte("zeitriss", 10).bruch) > 0.0, "Zeitbruch nur auf X")
	pruefe(float(Resonanz.werte("zeitriss", 10).stillstand) < float(Resonanz.werte("zeitriss", 10).dauer), "auf X läuft nach dem Stillstand noch Zeitlupe")
	pruefe(int(Resonanz.werte("ueberspannung", 5).kugel_max) == Kugelblitz.HOECHSTENS, "Kugelblitze auf V wie bisher")


func teste_spezialgegner() -> void:
	pruefe(Spezialgegner.anteil(2) == 0.0 and Spezialgegner.anteil(3) > 0.0, "Spezialgegner ab Welle 3")
	nahe(Spezialgegner.anteil(200), Spezialgegner.ANTEIL_MAX, "höchstens ein Viertel Spezialgegner")
	pruefe(Spezialgegner.verfuegbar(5) == ["lampenschlaeger", "horcher", "nachtwache"], "bis Welle 5 drei Arten (%s)" % [Spezialgegner.verfuegbar(5)])
	for art: String in Spezialgegner.ARTEN:
		pruefe(ZombieKoerper.SORTEN.has(art), "%s hat ein Aussehen" % art)
		pruefe(not art in ZombieKoerper.VARIANTEN, "%s kommt nicht über den normalen Zufall" % art)
	var z := RandomNumberGenerator.new()
	z.seed = 11
	var zaehler := {}
	for i in 4000:
		var art := Spezialgegner.waehlen(10, z)
		zaehler[art] = int(zaehler.get(art, 0)) + 1
	var erwartet := 4000.0 * Spezialgegner.anteil(10)
	var spezial := 4000 - int(zaehler.get("", 0))
	pruefe(absf(spezial - erwartet) < erwartet * 0.25, "Welle 10: etwa %.0f Spezialgegner (%d)" % [erwartet, spezial])
	pruefe(zaehler.size() == Spezialgegner.verfuegbar(10).size() + 1, "alle Arten (ohne die der Etagen) kommen in Welle 10 vor")
	var frueh := 0
	for i in 2000:
		var art := Spezialgegner.waehlen(4, z)
		if art in ["nachtwache", "schreier", "zerfaller"]:
			frueh += 1
	pruefe(frueh == 0, "keine Art vor ihrer Welle")
	var basis := {"sorte": "laborant", "leben": 200.0, "tempo": 2.0, "schaden": 40.0}
	var h := Spezialgegner.werte("horcher", basis)
	pruefe(h.sorte == "horcher" and h.spezial == "horcher" and h.sicht == 0.0 and h.hoeren > 2.0, "Horcher: blind, hört weiter")
	nahe(h.leben, 200.0 * float(Spezialgegner.ARTEN.horcher.leben), "Horcher hat mehr Leben")
	pruefe(basis.sorte == "laborant", "die Grundwerte bleiben unverändert")
	pruefe(Spezialgegner.werte("", basis) == basis, "ohne Art bleibt alles gleich")


## Gegner der Etagen: Belegschaft je Etage (ZombieKoerper.ETAGEN), eigene Spezialgegner (Spezialgegner „etage“), Ausrüstung
## aus Blender (Montur) und die Bosse mit ihren Bosswellen (gegner/boss/bosse.gd, Wellen.ist_bosswelle).
func teste_etagen_gegner() -> void:
	pruefe(ZombieKoerper.ETAGEN.size() == BunkerPlan.ETAGEN and Bosse.ETAGEN.size() == BunkerPlan.ETAGEN, "Belegschaft und Boss für jede Etage")
	var z := RandomNumberGenerator.new()
	z.seed = 7
	for etage in ZombieKoerper.ETAGEN.size():
		var belegschaft: Dictionary = ZombieKoerper.ETAGEN[etage]
		var gesehen := {}
		for i in 600:
			gesehen[ZombieKoerper.zufall_etage(z, etage)] = true
		pruefe(gesehen.size() == belegschaft.size() and gesehen.keys().all(func(s: String): return belegschaft.has(s) and ZombieKoerper.SORTEN.has(s)),
			"Etage %d: genau ihre Belegschaft kommt vor (%s)" % [etage, gesehen.keys()])
	pruefe(ZombieKoerper.ETAGEN[0].has("kumpel") and ZombieKoerper.ETAGEN[1].has("soldat") and ZombieKoerper.ETAGEN[2].has("kellner"),
		"unten Kumpel, in der Mitte Soldaten, oben Kellner")
	var ueberall := Spezialgegner.verfuegbar(20)
	for art: String in Spezialgegner.ARTEN:
		var eigene := int(Spezialgegner.ARTEN[art].get("etage", -1))
		pruefe((eigene < 0) == (art in ueberall), "%s: überall nur ohne eigene Etage" % art)
		for etage in BunkerPlan.ETAGEN:
			if eigene >= 0:
				pruefe((art in Spezialgegner.verfuegbar(20, etage)) == (etage == eigene), "%s nur auf Etage %d" % [art, eigene])
	for etage in BunkerPlan.ETAGEN:
		var eigene := Spezialgegner.verfuegbar(20, etage).filter(func(a: String): return Spezialgegner.ARTEN[a].has("etage"))
		var soll := 3 if etage == 1 else 2   # die Zeche hat dazu den Lohnbuchhalter
		pruefe(eigene.size() == soll and Spezialgegner.verfuegbar(20, etage).size() == ueberall.size() + soll,
			"Etage %d: %d eigene Spezialgegner zu den übrigen (%s)" % [etage, soll, eigene])
	var nur_unten := 0
	for i in 3000:
		var art := Spezialgegner.waehlen(12, z, 1.0, 2)
		if art == "wuehler" or art == "schildtraeger":
			nur_unten += 1
	pruefe(nur_unten == 0, "auf der Chefetage kommen weder Wühler noch Schildträger")
	# Ausrüstung: jedes Modell ist gebaut, kostet wenig Draw Calls und hängt an einem Platz, den es gibt
	for sorte: String in Montur.SORTEN:
		pruefe(ZombieKoerper.SORTEN.has(sorte), "Ausrüstung für %s: die Sorte gibt es" % sorte)
		for e: Dictionary in Montur.SORTEN[sorte]:
			var netz := Montur.netz_von(String(e.modell))
			pruefe(netz != null and netz.get_surface_count() <= 3, "%s: Modell %s gebaut, höchstens drei Flächen" % [sorte, e.modell])
			pruefe(String(e.anker) in ["kopf", "ruecken", "brust", "hand_r", "hand_l"], "%s: Platz %s gibt es" % [sorte, e.anker])
	# Bosse
	for etage in BunkerPlan.ETAGEN:
		var art := Bosse.fuer_etage(etage)
		var d: Dictionary = Bosse.ARTEN[art]
		pruefe(ZombieKoerper.SORTEN.has(art) and Montur.SORTEN.has(art), "Boss der Etage %d (%s) hat Aussehen und Ausrüstung" % [etage, art])
		pruefe(Spezialgegner.ARTEN.has(d.helfer_art) and int(Spezialgegner.ARTEN[d.helfer_art].etage) == etage,
			"%s ruft Helfer seiner Etage (%s)" % [art, d.helfer_art])
		pruefe(float(d.groesse) >= 1.4 and float(d.groesse) * Zombie.AUGEN < 3.0, "%s ist groß, passt aber durch die Türen" % art)
		pruefe(Englisch.TEXTE.has(String(d.name)) and Englisch.TEXTE.has(String(d.titel)) and Englisch.TEXTE.has(String(d.text)),
			"%s: Name, Titel und Hinweis auch auf Englisch" % art)
	pruefe(Bosse.fuer_etage(7) == Bosse.ETAGEN[-1] and Bosse.fuer_etage(-1) == Bosse.ETAGEN[0], "Etage außerhalb: nächster Boss")
	var w := Bosse.werte("grubenvogt", Wellen.Stufe.NORMAL, Wellen.BOSS_AB, null)
	pruefe(w.boss == true and w.spezial == "grubenvogt" and w.sorte == "grubenvogt", "Werte des Bosses: Sorte, Art, Boss")
	nahe(w.leben, roundf(float(Bosse.ARTEN.grubenvogt.leben) * Bosse.leiter_faktor(Wellen.BOSS_AB)), "erste Bosswelle auf Normal: Grundleben mal Leiter")
	pruefe(Bosse.leben("gastgeber", Wellen.Stufe.NORMAL, 10) > Bosse.leben("gastgeber", Wellen.Stufe.NORMAL, 5)
		and Bosse.leben("gastgeber", Wellen.Stufe.LEICHT, 5) < Bosse.leben("gastgeber", Wellen.Stufe.NORMAL, 5),
		"Bossleben: mehr mit jeder Bosswelle, weniger auf Leicht")
	# Bossleben hängt an der Waffenleiter: bei erwarteter Stufe 9 bis 15 s Dauerfeuer eines Sturmgewehrs
	var ziel_faktor := {5: 3.3, 10: 5.0, 15: 9.5, 20: 14.0, 25: 17.0}
	for welle: int in ziel_faktor:
		var f := Bosse.leiter_faktor(welle)
		pruefe(absf(f - float(ziel_faktor[welle])) < float(ziel_faktor[welle]) * 0.06, "Welle %d: Faktor etwa %.1f (ist %.2f)" % [welle, ziel_faktor[welle], f])
		var dps := Bosse.BEZUG_DPS * Waffenleiter.schaden_faktor(Bosse.erwartete_stufe(welle))
		for art: String in Bosse.ETAGEN:
			var zeit := Bosse.leben(art, Wellen.Stufe.NORMAL, welle) / dps
			pruefe(zeit >= 9.0 and zeit <= 15.0, "%s in Welle %d: %.1f s Dauerfeuer bei erwarteter Stufe" % [art, welle, zeit])
		pruefe(Bosse.leben("grubenvogt", Wellen.Stufe.NORMAL, welle) / Bosse.BEZUG_DPS > 24.0, "Welle %d: ohne Ausbau wird der Boss zur Wand" % welle)
	pruefe(Bosse.erwartete_stufe(1) == 0 and Bosse.erwartete_stufe(3) == 1 and Bosse.erwartete_stufe(13) == 6 and Bosse.erwartete_stufe(40) == 10,
		"erwartete Stufe: n etwa in Welle 2n + 1")
	nahe(Bosse.leiter_faktor(30) - Bosse.leiter_faktor(25), Bosse.NACH_LEITER, "nach Stufe X wächst der Faktor um 3 je Bosswelle")
	nahe(Bosse.leiter_faktor(35) - Bosse.leiter_faktor(25), 2.0 * Bosse.NACH_LEITER, "… und weiter")
	pruefe(Bosse.leben("schichtfuehrer", Wellen.Stufe.NORMAL, 8) > Bosse.leben("schichtfuehrer", Wellen.Stufe.NORMAL, 3), "Zwischenbosse folgen derselben Leiter")
	nahe(Bosse.koop_faktor(1), 1.0, "allein: kein Zuschlag")
	nahe(Bosse.koop_faktor(4), 3.25, "zu viert: Leben × 3,25")
	Bosse.spieler = 2
	nahe(Bosse.leben("grubenvogt", Wellen.Stufe.NORMAL, 5), roundf(3000.0 * Bosse.leiter_faktor(5) * 1.75), "Stellschraube Koop wirkt")
	Bosse.spieler = 1
	pruefe(not Wellen.ist_bosswelle(4) and Wellen.ist_bosswelle(5) and not Wellen.ist_bosswelle(6) and Wellen.ist_bosswelle(10)
		and Wellen.ist_bosswelle(15), "Bosswellen: 5, 10, 15 …")
	pruefe(Wellen.bossnummer(4) == 0 and Wellen.bossnummer(5) == 1 and Wellen.bossnummer(9) == 1 and Wellen.bossnummer(10) == 2,
		"Nummer der Bosswelle")
	pruefe(Wellen.anzahl_mit_boss(5) < Wellen.anzahl(5) and Wellen.anzahl_mit_boss(6) == Wellen.anzahl(6), "in Bosswellen kommen weniger Zombies")
	var h := Herausforderungen.new()
	h.partie_melden({"welle": 5, "kills": 30, "kopfschuesse": 3, "punkte": 900, "bosse": 1}, Wellen.Stufe.NORMAL)
	pruefe(h.erreicht("vorgesetzte") and not h.erreicht("betriebsrat"), "Herausforderung: einen Etagen-Boss besiegt")


## Rohkristalle einer ganzen Partie (allein, Normal, 35 % Kopfschuss-Kills): gewürfelt mit den echten Zahlen, gegen die
## Zielwerte des Plans Langzeitspaß (kumuliert etwa 70 bis Welle 10, etwa 250 bis Welle 20).
func teste_kristalle() -> void:
	pruefe(Zweige.serie_bonus(5) == 1 and Zweige.serie_bonus(10) == 1 and Zweige.serie_bonus(20) == 2 and Zweige.serie_bonus(7) == 0,
		"Serie: 5, 10, 20 Kills ohne eigenen Treffer bringen 1, 1, 2 Rohkristalle")
	nahe(Zweige.fund_chance(&"koerper"), Zweige.FUND_CHANCE, "Fund nach einem Körpertreffer")
	nahe(Zweige.fund_chance(&"kopf"), Zweige.FUND_KOPF, "Kopfschüsse bringen öfter einen Rohkristall")
	nahe(Zweige.fund_chance(&"koerper", Zweige.FUND_PECH - 1), 1.0, "Pechschutz: spätestens der %d. Kill bringt einen" % Zweige.FUND_PECH)
	var zufall := RandomNumberGenerator.new()
	var summen := {10: 0.0, 20: 0.0}
	var partien := 40
	for partie in partien:
		zufall.seed = 100 + partie
		var kum := 0
		var ohne := 0
		for w in range(1, 21):
			var n := Wellen.anzahl_mit_boss(w)
			var elite := roundi(n * Wellen.elite_anteil(w))
			for i in n:
				if i < elite:
					kum += Zweige.FUND_ELITE
				elif zufall.randf() < Spezialgegner.anteil(w):
					kum += 1 if zufall.randf() < Zweige.FUND_SPEZIAL else 0
				elif zufall.randf() < Zweige.fund_chance(&"kopf" if zufall.randf() < 0.35 else &"koerper", ohne):
					kum += 1
					ohne = 0
				else:
					ohne += 1
			kum += 2 if w >= 3 else 1          # Serien im Schnitt
			kum += Zweige.DRUSE_KRISTALLE     # eine Druse je Welle, wer hingeht
			if Wellen.ist_bosswelle(w):
				kum += Zweige.FUND_BOSS
			elif Wellen.ist_zwischenwelle(w):
				kum += Zweige.FUND_ZWISCHENBOSS
			if summen.has(w):
				summen[w] += kum
	var bis10: float = summen[10] / partien
	var bis20: float = summen[20] / partien
	pruefe(bis10 > 55.0 and bis10 < 85.0, "bis Welle 10 kommen etwa 70 Rohkristalle zusammen (%.0f)" % bis10)
	pruefe(bis20 > 210.0 and bis20 < 290.0, "bis Welle 20 kommen etwa 250 Rohkristalle zusammen (%.0f)" % bis20)


func teste_wellen(p: WaffenDaten) -> void:
	pruefe(Wellen.anzahl(1) == 8 and Wellen.anzahl(7) == 30, "Zombies pro Welle laut Tabelle (Anfahren)")
	pruefe(Wellen.anzahl(8) == 36 and Wellen.anzahl(10) == 48 and Wellen.anzahl(14) == 72, "Horde: sechs mehr pro Welle")
	pruefe(Wellen.anzahl(15) == 76 and Wellen.anzahl(20) == 96 and Wellen.anzahl(30) == 136, "Elite: vier mehr pro Welle")
	pruefe(Wellen.phase(1) == Wellen.Phase.ANFAHREN and Wellen.phase(7) == Wellen.Phase.ANFAHREN and Wellen.phase(8) == Wellen.Phase.HORDE
		and Wellen.phase(14) == Wellen.Phase.HORDE and Wellen.phase(15) == Wellen.Phase.ELITE, "drei Phasen: Anfahren 1–7, Horde 8–14, Elite ab 15")
	pruefe(Wellen.max_gleichzeitig(Wellen.Stufe.NORMAL, 7) == 28 and Wellen.max_gleichzeitig(Wellen.Stufe.NORMAL, 8) == 40
		and Wellen.max_gleichzeitig(Wellen.Stufe.LEICHT, 8) == 34 and Wellen.max_gleichzeitig(Wellen.Stufe.SCHWER, 20) == 46, "gleichzeitig: 28 beim Anfahren, 40 in der Horde")
	pruefe(Wellen.max_gleichzeitig(Wellen.Stufe.NORMAL) == 20, "ohne Welle gefragt (Run, Geschichte) bleibt die alte Obergrenze")
	nahe(Wellen.leben(10, Wellen.Stufe.NORMAL), 222.0, "Welle 10: 222 Leben statt 285")
	nahe(Wellen.leben(20, Wellen.Stufe.NORMAL), 398.0, "Welle 20: 398 Leben statt 615")
	nahe(Wellen.elite_anteil(14), 0.0, "vor Welle 15 keine Elite")
	nahe(Wellen.elite_anteil(15), 0.04, "Welle 15: 4 % Elite")
	nahe(Wellen.elite_anteil(40), 0.12, "Elite höchstens 12 %")
	# Regel 3 des Plans: Ohne Upgrade wird es eng, mit der erwarteten Stufe fällt ein Zombie durch zwei, drei Körpertreffer
	var gewehr: WaffenDaten = load("res://waffen/daten/sturmgewehr.tres")
	pruefe(ceili(Wellen.leben(10, Wellen.Stufe.NORMAL) / gewehr.schaden) == 6 and ceili(Wellen.leben(20, Wellen.Stufe.NORMAL) / gewehr.schaden) == 10,
		"Sturmgewehr ohne Upgrade: 6 Körpertreffer in Welle 10, 10 in Welle 20")
	pruefe(Wellen.anzahl(0) == 0, "Welle 0 hat keine Zombies")
	var kopfschuss := Schaden.berechne(p, &"kopf", 10.0)
	for stufe in Wellen.Stufe.values():
		pruefe(Wellen.leben(1, stufe) <= kopfschuss, "Welle 1 fällt mit einem Kopfschuss (%s)" % Wellen.STUFEN_NAMEN[stufe])
	pruefe(Wellen.leben(2, Wellen.Stufe.NORMAL) <= kopfschuss, "Welle 2 auf Normal: ein Kopfschuss reicht noch")
	pruefe(Wellen.leben(3, Wellen.Stufe.NORMAL) > kopfschuss, "ab Welle 3 braucht es mehr als einen Kopfschuss")
	var vorher := 0.0
	for w in range(1, 31):
		var l := Wellen.leben(w, Wellen.Stufe.NORMAL)
		pruefe(l > vorher, "Leben steigt mit jeder Welle (Welle %d)" % w)
		vorher = l
	pruefe(Wellen.leben(5, Wellen.Stufe.LEICHT) < Wellen.leben(5, Wellen.Stufe.NORMAL), "Leicht hat weniger Leben")
	pruefe(Wellen.leben(5, Wellen.Stufe.SCHWER) > Wellen.leben(5, Wellen.Stufe.NORMAL), "Schwer hat mehr Leben")
	nahe(Wellen.schaden(Wellen.Stufe.LEICHT), 20.0, "Leicht: halber Schaden")
	nahe(Wellen.schaden(Wellen.Stufe.SCHWER), 60.0, "Schwer: anderthalbfacher Schaden")
	for w in range(1, 25):
		for stufe in Wellen.Stufe.values():
			var a := Wellen.anteile(w, stufe)
			nahe(a.x + a.y + a.z, 1.0, "Anteile der Gangarten ergeben 1 (Welle %d)" % w)
	pruefe(Wellen.gang(1, Wellen.Stufe.NORMAL, 0.99) == Wellen.Gang.TRABEN and Wellen.gang(1, Wellen.Stufe.NORMAL, 0.1) == Wellen.Gang.SCHLURFEN,
		"Welle 1: Schlurfen und Traben gemischt")
	pruefe(Wellen.gang(12, Wellen.Stufe.NORMAL, 0.99) == Wellen.Gang.RENNEN, "Welle 12: es wird gerannt")
	pruefe(Wellen.gang(3, Wellen.Stufe.LEICHT, 0.99) == Wellen.Gang.SCHLURFEN, "Leicht: Welle 3 noch gemütlich")
	pruefe(Wellen.tempo(Wellen.Gang.RENNEN, 1.0, 20) < Spieler.TEMPO_SPRINT, "Rennende sind langsamer als der sprintende Spieler")
	pruefe(Wellen.tempo(Wellen.Gang.RENNEN, 0.0, Wellen.HORDE_AB) > Spieler.TEMPO_GEHEN and Wellen.tempo(Wellen.Gang.RENNEN, 0.0, 3) < Spieler.TEMPO_GEHEN,
		"ab der Horde sind Renner schneller, als der Spieler geht")
	pruefe(Wellen.tempo(Wellen.Gang.SCHLURFEN, 0.0) > 0.5, "Schlurfer bewegen sich")
	pruefe(Wellen.abstand(1) > Wellen.abstand(8) and Wellen.abstand(40) >= 0.35, "Zombies rücken mit den Wellen dichter nach")
	pruefe(Wellen.max_gleichzeitig(Wellen.Stufe.LEICHT) < Wellen.max_gleichzeitig(Wellen.Stufe.SCHWER), "Schwer: mehr gleichzeitig")
	teste_kristalle()


## Englisch: Platzhalter passen zu den deutschen Texten, umschalten wirkt, Deutsch ist Standard und kommt zurück.
func teste_sprache() -> void:
	var platzhalter := RegEx.create_from_string("%[-+0-9.]*[sdf%]")
	for deutsch: String in Englisch.TEXTE:
		var englisch: String = Englisch.TEXTE[deutsch]
		var a := platzhalter.search_all(deutsch).map(func(m: RegExMatch): return m.get_string())
		var b := platzhalter.search_all(englisch).map(func(m: RegExMatch): return m.get_string())
		pruefe(a == b and englisch != "", "Platzhalter gleich: „%s“ → „%s“" % [deutsch, englisch])
	var vorher := Sprache.aktuell
	pruefe(String(ProjectSettings.get_setting("internationalization/locale/fallback")) == "de", "ohne Eintrag bleibt es deutsch (Rückfallsprache de)")
	Sprache.setze("de")
	pruefe(Sprache.t("Welle %d") == "Welle %d" and Sprache.t("Dienstpistole") == "Dienstpistole", "Deutsch zeigt die Texte, wie sie im Code stehen")
	Sprache.setze("en")
	pruefe(TranslationServer.get_locale() == "en" and Sprache.englisch(), "Englisch eingestellt")
	pruefe(Sprache.t("Welle %d") % 3 == "Wave 3" and Sprache.t("Dienstpistole") == "Service Pistol", "Englisch übersetzt Vorlagen und Namen")
	pruefe(Resonanz.waffen_name("Sturmgewehr", "singularitaet", 2) == "Assault Rifle · Singularity II", "aufgeladene Waffe auf Englisch")
	var pumpe: WaffenDaten = load("res://waffen/daten/pumpgun.tres")
	pruefe(Aufsaetze.passt("zielfernrohr", pumpe) == "Only for Revolver and Assault Rifle", "Grund auf Englisch (%s)" % Aufsaetze.passt("zielfernrohr", pumpe))
	pruefe(Herausforderungen.zeile("erste_schicht") == "Challenge completed: First Shift (+3 core shards, Finish Hazardous Cargo)", "Herausforderung auf Englisch")
	var baum := Skilltree.new()
	pruefe(baum.hindernis("abpraller").begins_with("Erst ") and baum.hindernis_text("abpraller").begins_with("Requires "),
		"Hindernis bleibt für die Logik deutsch, die Anzeige ist englisch (%s)" % baum.hindernis_text("abpraller"))
	Sprache.setze("xx")
	pruefe(Sprache.aktuell == Sprache.STANDARD, "unbekannte Sprache fällt auf Deutsch zurück")
	# Speichern und Laden über die Einstellungen
	var cfg := ConfigFile.new()
	Sprache.setze("en")
	Einstellungen.speichern(cfg)
	Sprache.setze("de")
	Einstellungen.laden(cfg)
	pruefe(Sprache.aktuell == "en" and String(cfg.get_value(Einstellungen.ABSCHNITT, "sprache", "")) == "en", "Sprache wird gespeichert und geladen")
	Einstellungen.laden(ConfigFile.new())
	pruefe(Sprache.aktuell == "de", "ohne gespeicherte Wahl: Deutsch")
	Sprache.setze(vorher)


func teste_konto() -> void:
	var k := Konto.new()
	pruefe(k.stand == 500, "Start mit 500 Punkten")
	pruefe(Konto.startpunkte(false) == 500 and Konto.startpunkte(true) == 20000, "freier Modus startet mit 20000 Punkten")
	pruefe(Munitionskiste.preis_fuer(Arsenal.daten("pumpgun")) == 850, "Munitionskiste: halber Waffenpreis plus Aufschlag")
	for n in Arsenal.SONDER:
		pruefe(Munitionskiste.preis_fuer(Arsenal.daten(n)) == Munitionskiste.SONDER_PREIS, "Munitionskiste füllt %s für %d" % [n, Munitionskiste.SONDER_PREIS])
	pruefe(Konto.wert(&"koerper", false) == 10, "Treffer bringt 10")
	pruefe(Konto.wert(&"kopf", true) == 100, "Kopfschuss-Kill bringt 100")
	pruefe(Konto.wert(&"koerper", true) == 60, "Kill bringt 60")
	pruefe(Konto.wert(&"glied", true) == 50, "Kill über Arm oder Bein bringt 50")
	var meldungen := []
	k.geaendert.connect(func(stand, aenderung): meldungen.append([stand, aenderung]))
	k.fuer_treffer(&"kopf", true)
	pruefe(k.stand == 600 and k.verdient == 100, "Gutschrift landet auf dem Konto")
	pruefe(not k.ausgeben(750), "Zu teuer wird abgelehnt")
	pruefe(k.stand == 600, "Abgelehnter Kauf ändert nichts")
	pruefe(k.ausgeben(250) and k.stand == 350, "Kauf bucht ab")
	pruefe(k.ausgeben(0) and k.stand == 350, "Kostenloses geht immer")
	pruefe(not k.ausgeben(-5), "Negative Kosten gibt es nicht")
	k.gutschrift(0)
	pruefe(meldungen.size() == 2 and meldungen[1] == [350, -250], "Änderungen werden gemeldet (%s)" % [meldungen])


func teste_granaten() -> void:
	var g := Granaten.fuer_start(false)
	pruefe(g.hand == Granaten.HAND_START and g.kerne == 0, "normal: zwei Handgranaten, kein Kern")
	var frei := Granaten.fuer_start(true)
	pruefe(frei.hand == Granaten.HAND_MAX and frei.kerne == Granaten.KERN_MAX, "freier Modus: Gürtel voll")
	pruefe(Granaten.schaden(0.0) == Granaten.SCHADEN_MITTE and Granaten.schaden(Granaten.RADIUS) == 0.0, "Handgranate: voller Schaden in der Mitte, nichts am Rand")
	pruefe(Granaten.schaden(2.0) > Granaten.schaden(4.0) and Granaten.schaden(Granaten.RADIUS - 0.01) >= Granaten.SCHADEN_MITTE * Granaten.SCHADEN_RAND * 0.95,
		"Schaden fällt nach außen ab")
	pruefe(Granaten.selbst_schaden(0.5) > Granaten.selbst_schaden(2.0) and Granaten.selbst_schaden(Granaten.SELBST_RADIUS) == 0.0
		and Granaten.selbst_schaden(0.0) <= Granaten.SELBST_MAX, "eigene Granate: nah tut weh, weiter weg nicht")
	var meldungen := [0]
	g.geaendert.connect(func(): meldungen[0] += 1)
	pruefe(g.nehmen("hand") and g.nehmen("hand") and not g.nehmen("hand") and g.hand == 0, "zwei Handgranaten, dann ist der Gürtel leer")
	pruefe(not g.nehmen("kern"), "ohne Kern kein Wurf")
	pruefe(g.preis("hand") == Granaten.HAND_MAX * Granaten.HAND_PREIS, "Kiste: Preis je fehlende Granate")
	g.auffuellen("hand")
	pruefe(g.voll("hand") and g.preis("hand") == 0, "aufgefüllt")
	g.auffuellen("kern")
	g.auffuellen("kern")
	g.auffuellen("kern")
	pruefe(g.kerne == Granaten.KERN_MAX and g.voll("kern") and g.preis("kern") == Granaten.KERN_PREIS, "höchstens %d Kerne" % Granaten.KERN_MAX)
	g.hand = 1
	g.nachschub()
	pruefe(g.hand == 2, "neue Welle legt eine Granate nach")
	g.hand = Granaten.HAND_MAX
	g.nachschub()
	pruefe(g.hand == Granaten.HAND_MAX, "nicht über das Maximum")
	pruefe(meldungen[0] >= 6, "Änderungen werden gemeldet (%d)" % meldungen[0])
	pruefe(Klang.SCHUSS.has("explosion"), "Explosion hat einen gebackenen Klang")


## Nahkampf (V): Daten, Modelle, Schlagbewegungen ohne Sprünge, Trefferfächer, Meucheln, Punkte, Rohrpost.
func teste_nahkampf() -> void:
	for id: String in Nahkampf.ALLE:
		var d := Nahkampf.laden(id)
		pruefe(d != null and d.name != "" and d.beschreibung != "", "Nahkampf %s hat Daten" % id)
		if d == null:
			continue
		pruefe(d.schaden > 0.0 and d.dauer > 0.2 and d.reichweite >= 1.8 and d.ziele >= 1, "%s: Schaden, Dauer, Reichweite, Ziele" % id)
		pruefe(not d.schwuenge.is_empty() and Array(d.schwuenge).all(func(s): return Schwung.ARTEN.has(s)) and Schwung.ARTEN.has(d.sturm),
			"%s: alle Schläge gibt es in Schwung" % id)
		pruefe(Nahkampf.schaden(d, &"kopf") > Nahkampf.schaden(d, &"koerper"), "%s: Kopf zählt mehr als Rumpf" % id)
		pruefe(Englisch.TEXTE.has(d.name) and Englisch.TEXTE.has(d.beschreibung), "%s: Name und Beschreibung auf Englisch" % id)
		var modell := Nahkampfmodell.bauen(id, true)
		var netze := modell.find_children("*", "MeshInstance3D", true, false)
		var stoffe_ok := not netze.is_empty()
		for n: MeshInstance3D in netze:
			for i in n.mesh.get_surface_count():
				var s := n.get_active_material(i) as ShaderMaterial
				stoffe_ok = stoffe_ok and s != null and s.shader == Waffenoptik.STAHL
		pruefe(stoffe_ok, "%s: Modell aus Blender, alle Flächen im Waffenstahl" % id)
		pruefe((modell.get_meta("klingen") as Array).size() == 1, "%s: Schneide mit eigenem Stoff (Blut)" % id)
		var l := Nahkampfmodell.laenge(id)
		pruefe(l > 0.25 and l < 0.8, "%s: Länge %.2f m" % [id, l])
		modell.free()
	pruefe(Nahkampf.laden("gibtsnicht").name == Nahkampf.laden(Nahkampf.START).name, "unbekannte Kennung: Grubenmesser")
	pruefe(not "stimmgabel" in Nahkampf.startwahl(false) and Nahkampf.startwahl(false).size() == Nahkampf.ALLE.size() - Nahkampf.SONDER.size(),
		"normal: alles außer der Stimmgabel wählbar")
	pruefe(Nahkampf.startwahl(true) == Nahkampf.ALLE, "frei: alle wählbar")
	var messer := Nahkampf.laden("messer")
	var hammer := Nahkampf.laden("vorschlaghammer")
	pruefe(hammer.dauer > messer.dauer and hammer.schaden > messer.schaden and hammer.ziele > messer.ziele and hammer.laerm > messer.laerm,
		"Hammer: langsamer, stärker, mehr Ziele, lauter")
	pruefe(Nahkampf.ALLE.all(func(id): return id == "messer" or Nahkampf.laden(id).laerm > messer.laerm), "das Messer ist am leisesten")
	pruefe(hammer.zerreisst and not messer.zerreisst and Nahkampf.laden("keilhaue").festhalten > 0.0 and Nahkampf.laden("stimmgabel").welle > 0.0,
		"Hammer zerlegt, Keilhaue hält fest, Stimmgabel schickt eine Welle")
	# Bewegungen: beginnen an der Startpose, enden in der Deckung, ohne Sprünge dazwischen
	for art: String in Schwung.ARTEN:
		var e: Dictionary = Schwung.ARTEN[art]
		var vorher := 0.0
		var reihenfolge := true
		for k: Array in e.folge:
			reihenfolge = reihenfolge and float(k[0]) > vorher and float(k[0]) < 1.0
			vorher = float(k[0])
		pruefe(reihenfolge, "%s: Posen in Reihenfolge" % art)
		pruefe(e.folge.any(func(k): return is_equal_approx(float(k[0]), Schwung.treffer_anteil(art))), "%s: Treffer sitzt auf einer Pose" % art)
		for ruhe: Dictionary in [Schwung.RUHE, Schwung.RUHE_ZWEI]:
			var p0 := Schwung.pose(art, 0.0, Schwung.UNTEN, ruhe)
			var p1 := Schwung.pose(art, 1.0, Schwung.UNTEN, ruhe)
			pruefe((p0.o as Vector3).is_equal_approx(Schwung.UNTEN.o), "%s beginnt an der Startpose" % art)
			pruefe((p1.o as Vector3).is_equal_approx(ruhe.o) and (p1.a as Vector3).angle_to(ruhe.a) < 0.01, "%s endet in der Deckung" % art)
			var sprung := 0.0
			var dreh := 0.0
			var alt := p0
			var gerade := true
			for i in range(1, 201):
				var p := Schwung.pose(art, i / 200.0, Schwung.UNTEN, ruhe)
				sprung = maxf(sprung, (p.o as Vector3).distance_to(alt.o))
				dreh = maxf(dreh, (p.a as Vector3).angle_to(alt.a))
				gerade = gerade and absf((p.b as Basis).determinant() - 1.0) < 0.01
				alt = p
			pruefe(sprung < 0.05 and dreh < 0.25, "%s: keine Sprünge (Schritt %.3f m, %.2f rad)" % [art, sprung, dreh])
			pruefe(gerade, "%s: Drehung bleibt eine reine Drehung" % art)
		var fan := Schwung.strahlen(art, 9)
		pruefe(fan.size() >= 9 and fan.all(func(r): return r.z < -0.3 and is_equal_approx(r.length(), 1.0)), "%s: Trefferfächer zeigt nach vorn" % art)
	var hieb := Schwung.strahlen("hieb_rechts", 9)
	pruefe(hieb[0].x > 0.5 and hieb[hieb.size() - 1].x < -0.5, "Vorhand streicht von rechts nach links")
	var links := Schwung.strahlen("hieb_links", 9)
	pruefe(links[0].x < -0.5 and links[links.size() - 1].x > 0.5, "Rückhand streicht von links nach rechts")
	var spalt := Schwung.strahlen("spalten", 9)
	pruefe(spalt[0].y > 0.4 and spalt[spalt.size() - 1].y < -0.4 and spalt.size() == 27, "Spaltschlag von oben nach unten, drei Spalten breit")
	pruefe(Schwung.strahlen("schwung", 9, hammer.bogen)[0].x > Schwung.strahlen("schwung", 9)[0].x, "Hammer: breiterer Fächer")
	pruefe(Schwung.strahlen("schwung", 9, hammer.bogen).all(func(r): return r.z < 0.0), "auch der Hammer schlägt nicht nach hinten")
	var b := Schwung.basis_von(Vector3(0, 1, -1), Vector3(0, -1, -1))
	pruefe(b.y.is_equal_approx(Vector3(0, 1, -1).normalized()) and (-b.z).dot(Vector3(0, -1, -1).normalized()) > 0.99, "Basis: Stiel und Schneide wie angegeben")
	pruefe(Schwung.stossrichtung("hieb_rechts").x < -0.3 and Schwung.stossrichtung("hieb_links").x > 0.3, "Hiebe stoßen in Schlagrichtung")
	pruefe(Schwung.links("meucheln") == "greifen" and Schwung.links("hieb_rechts") == "deckung", "beim Meucheln packt die linke Hand zu")
	# Meucheln: nur wer sucht, nicht herschaut und kein Reaktorwesen ist
	var z := Zombie.new()
	z.zustand = Zombie.Zustand.SUCHEN
	pruefe(Nahkampf.kann_meucheln(z), "suchender Zombie kann gemeuchelt werden")
	pruefe(Nahkampf.sieht_her(0.0, Vector3.ZERO, Vector3(0.5, 0, 3)), "er sieht einem entgegen: kein Meucheln")
	pruefe(not Nahkampf.sieht_her(0.0, Vector3.ZERO, Vector3(0, 0, -3)) and not Nahkampf.sieht_her(0.0, Vector3.ZERO, Vector3(3, 0, 0)),
		"von hinten und von der Seite schon")
	pruefe(Nahkampf.sieht_her(PI, Vector3(1, 0, 1), Vector3(1, 0, -2)), "die Drehung zählt")
	z.zustand = Zombie.Zustand.JAGEN
	pruefe(not Nahkampf.kann_meucheln(z), "wer jagt, kann nicht gemeuchelt werden")
	z.zustand = Zombie.Zustand.SUCHEN
	z.spezial = Reaktorwesen.SORTE
	pruefe(not Nahkampf.kann_meucheln(z), "das Reaktorwesen nie")
	pruefe(not Nahkampf.kann_meucheln(null) and not Nahkampf.kann_meucheln(RefCounted.new()), "nur Zombies")
	z.free()
	# Punkte: Kills im Nahkampf zählen mehr, Meucheln am meisten
	pruefe(Konto.wert(&"koerper", true, 1) == Konto.KILL + Konto.KILL_NAHKAMPF, "Nahkampf-Kill bringt einen Zuschlag")
	pruefe(Konto.wert(&"kopf", true, 2) == Konto.KILL_KOPF + Konto.KILL_MEUCHELN, "Meucheln bringt mehr")
	pruefe(Konto.wert(&"koerper", false, 2) == Konto.TREFFER, "ohne Kill kein Zuschlag")
	pruefe(Nahkampf.art_des_treffers() == 0, "ohne Schlag zählt kein Treffer als Nahkampf")
	# Rohrpost: meist Schusswaffen, manchmal eine Nahkampfwaffe, selten die Stimmgabel
	pruefe(Rohrpost.nahkampf_ziehen(Rohrpost.NAHKAMPF_CHANCE + 0.01, 3) == "", "über der Chance kommt eine Schusswaffe")
	pruefe(Rohrpost.nahkampf_ziehen(0.0, 3) == "stimmgabel", "ganz unten im Wurf die Stimmgabel")
	var gezogen := {}
	for i in 8:
		gezogen[Rohrpost.nahkampf_ziehen(Rohrpost.GABEL_CHANCE + 0.01, i)] = true
	pruefe(gezogen.size() == Nahkampf.ROHRPOST.size() and gezogen.keys().all(func(k): return k in Nahkampf.ROHRPOST), "Rohrpost liefert alle Nahkampfwaffen ihres Pools")
	pruefe(Rohrpost.name_von("feueraxt") == "Feueraxt" and Rohrpost.name_von("pumpgun") == Arsenal.daten("pumpgun").name, "Name einer Lieferung")
	pruefe(Werkstoffe.ARTEN.has("holz"), "Werkstoffe kennen Holz")


func teste_wertung() -> void:
	var w := Wertung.new()
	var serien: Array[int] = []
	w.serie_erreicht.connect(func(n: int): serien.append(n))
	pruefe(w.treffer_melden(&"koerper", false) == Wertung.TREFFER, "Treffer bringt %d" % Wertung.TREFFER)
	w.schuss()
	pruefe(w.schuesse == 1 and w.treffer == 1 and w.serie == 0, "Schuss mit Treffer gezählt")
	pruefe(w.treffer_melden(&"kopf", true) == Wertung.TREFFER + Wertung.KOPF_KILL, "erster Kopfschuss-Kill einfach")
	w.schuss()
	pruefe(w.serie == 1, "Treffer-Schuss beendet die Serie nicht")
	pruefe(w.treffer_melden(&"kopf", true) == Wertung.TREFFER + 2 * Wertung.KOPF_KILL, "zweiter Kopfschuss-Kill doppelt")
	w.schuss()
	pruefe(w.treffer_melden(&"kopf", true) == Wertung.TREFFER + 3 * Wertung.KOPF_KILL, "dritter dreifach")
	w.schuss()
	pruefe(serien == [3], "Serie 3 wird angesagt (%s)" % [serien])
	w.schuss()
	pruefe(w.serie == 0 and w.beste_serie == 3, "Fehlschuss beendet die Serie, beste bleibt")
	pruefe(w.treffer_melden(&"kopf", true) == Wertung.TREFFER + Wertung.KOPF_KILL, "neue Serie beginnt einfach")
	pruefe(w.treffer_melden(&"brust", true) == Wertung.TREFFER + Wertung.KILL, "Kill ohne Kopfschuss")
	pruefe(w.serie == 0, "Kill ohne Kopfschuss beendet die Serie")
	for i in 7:
		w.treffer_melden(&"kopf", true)
	pruefe(w.faktor() == Wertung.MAX_FAKTOR and w.serie == 7, "Vervielfacher höchstens %d" % Wertung.MAX_FAKTOR)
	pruefe(serien == [3, 3, 5], "Serien 3 und 5 angesagt (%s)" % [serien])
	pruefe(w.kills == 12 and w.kopfschuesse == 11, "Kills und Kopfschüsse gezählt (%d, %d)" % [w.kills, w.kopfschuesse])
	nahe(w.quote(), 1.0, "Trefferquote höchstens 1")
	var leer := Wertung.new()
	nahe(leer.quote(), 0.0, "ohne Schuss keine Quote")
	leer.schuss()
	leer.schuss()
	leer.treffer_melden(&"bein", false)
	leer.schuss()
	nahe(leer.quote(), 1.0 / 3.0, "ein Treffer bei drei Schüssen")
	var summe := [0]
	w.geaendert.connect(func(p: int, plus: int): summe[0] = p - plus)
	var vorher := w.punkte
	w.treffer_melden(&"arm", false)
	pruefe(summe[0] == vorher, "Signal meldet Stand und Änderung")


## Geisterschicht (Gruselmodus): Akku und Kurbel der Kopflampe, Flackern, Licht für die Zombies, Zombiewerte, Zuschlag.
## Lichtstimmung: Lose der Lampen (fest nach Ort, Anteile wie verlangt), Belichtung beim Einschalten, Sensorrauschen.
func teste_lichtstimmung() -> void:
	var zahl := {"tot": 0, "zuckt": 0, "matt": 0, "": 0}
	for i in 2000:
		var ort := Vector3(fposmod(i * 7.3, 90.0) - 40.0, float(i % 3) * 12.0 + 3.6, fposmod(i * 3.1, 70.0) - 30.0)
		zahl[Lichtstimmung.los(ort)] += 1
	pruefe(absf(zahl.tot / 2000.0 - Lichtstimmung.TOT) < 0.04 and absf(zahl.matt / 2000.0 - Lichtstimmung.MATT) < 0.05,
		"Lose: etwa %d %% tot, %d %% matt (%s)" % [Lichtstimmung.TOT * 100, Lichtstimmung.MATT * 100, zahl])
	pruefe(zahl[""] > 800, "fast die Hälfte der Lampen brennt normal")
	var ort := Vector3(3.2, 15.6, -8.4)
	pruefe(Lichtstimmung.los(ort) == Lichtstimmung.los(ort) and Lichtstimmung.wurf(ort) >= 0.0 and Lichtstimmung.wurf(ort) < 1.0,
		"gleicher Ort, gleiches Los")
	nahe(Lichtstimmung.belichtung_nach(0.0), Lichtstimmung.BLENDEN, "beim Einschalten blendet es")
	nahe(Lichtstimmung.belichtung_nach(99.0), Lichtstimmung.BELICHTUNG, "danach hat sich die Belichtung gefangen")
	pruefe(Lichtstimmung.belichtung_nach(1.0) < Lichtstimmung.BLENDEN and Lichtstimmung.belichtung_nach(1.0) > Lichtstimmung.belichtung_nach(2.0),
		"die Belichtung fällt gleichmäßig")
	pruefe(Lichtstimmung.BELICHTUNG <= 1.0 and Lichtstimmung.FUELL < 0.5 and Lichtstimmung.REICHWEITE < 1.0, "mit Strom bleibt es düster")
	pruefe(Lichtstimmung.rauschen_fuer(0.0) > Lichtstimmung.rauschen_fuer(1.0), "im Dunkeln rauscht der Sensor mehr")
	nahe(Lichtstimmung.rauschen_fuer(0.0), Lichtstimmung.RAUSCHEN_DUNKEL, "ganz dunkel: volles Rauschen")
	# Lichtregie: welche Lampen Schatten werfen
	var weiten := {1: 9.0, 2: 3.0, 3: 6.0, 4: 40.0, 5: 7.0}
	pruefe(Lichtstimmung.schattenwahl(weiten, [], 2) == [2, 3], "Schatten werfen die nächsten Lampen")
	pruefe(Lichtstimmung.schattenwahl(weiten, [5], 2) == [2, 5], "wer schon wirft, gibt seinen Platz nicht für einen Meter her")
	pruefe(Lichtstimmung.schattenwahl(weiten, [1], 2) == [2, 3], "… für drei Meter schon")
	pruefe(Lichtstimmung.schattenwahl(weiten, [], 9) == [2, 3, 5, 1], "zu weit weg wirft keine")
	pruefe(Lichtstimmung.schattenwahl(weiten, [2], 0).is_empty(), "ohne Plätze (Leistung) wirft keine")
	pruefe(Lichtstimmung.SCHATTEN_PLAETZE.size() == Grafik.NAMEN.size() and Lichtstimmung.SCHATTEN_PLAETZE[Grafik.LEISTUNG] == 0
		and Lichtstimmung.SCHATTEN_PLAETZE[Grafik.ULTRA] >= Lichtstimmung.SCHATTEN_PLAETZE[Grafik.HOCH], "je Grafikstufe eine Zahl, Leistung ohne")
	pruefe(Lichtstimmung.stoerung_fuer(1.0) > Lichtstimmung.stoerung_fuer(8.0) and Lichtstimmung.stoerung_fuer(8.0) > 0.0
		and Lichtstimmung.stoerung_fuer(30.0) == 0.0, "nah am Boss reißt das Bild, weit weg nicht")
	pruefe(Lichtstimmung.ton(ort) == Lichtstimmung.ton(ort) and Lichtstimmung.ton(Vector3.INF) == Color.WHITE, "gleicher Ort, gleicher Farbstich")
	var toene := {}
	for i in 200:
		toene[Lichtstimmung.ton(Vector3(i * 1.7, 3.0, i * 0.9))] = true
	pruefe(toene.size() == 4, "die Lampen leuchten in verschiedenen Farbstichen (%d)" % toene.size())
	var k := Lichtstimmung.automatik()
	pruefe(k.auto_exposure_min_sensitivity < k.auto_exposure_max_sensitivity and k.auto_exposure_scale / (k.auto_exposure_min_sensitivity * 0.00125) <= 1.3
		and k.auto_exposure_scale / (k.auto_exposure_max_sensitivity * 0.00125) < 0.6, "die Belichtungsautomatik hellt das Dunkel kaum auf und regelt Helles herunter")
	# Schattenwahl nach Wirkung: ein Glimmen dicht daneben verdrängt keine Deckenlampe
	pruefe(Lichtstimmung.schatten_abstand(1.0, 0.0, 9.0) == INF and Lichtstimmung.schatten_abstand(1.0, 0.3, 9.0) == INF, "dunkle Lampen und Glimmen werfen keinen Schatten")
	pruefe(Lichtstimmung.schatten_abstand(12.0, 2.0, 6.0) == INF and Lichtstimmung.schatten_abstand(5.0, 2.0, 6.0) < Lichtstimmung.schatten_abstand(5.0, 0.6, 6.0), "zu weit weg zählt nicht, helle Lampen gehen vor")
	# Bodennebel: unten dicht, oben kaum
	var unten := Bodennebel.dichte_bei(Vector3(0, 0.1, 15))
	pruefe(unten > Bodennebel.dichte_bei(Vector3(0, BunkerPlan.ETAGE_HOEHE + 0.1, 0)) and Bodennebel.dichte_bei(Vector3(0, BunkerPlan.ETAGE_HOEHE * 2.0 + 0.1, 0)) > 0.0, "der Dunst steht in der Grube am dichtesten")


## Linse der Helmkamera (effekte/optik.gd): Sichtfeld und Orte auf dem Bild passen zur Wölbung.
func teste_optik() -> void:
	var vorher := Optik.woelbung
	Optik.woelbung = 0.0
	nahe(Optik.weit(62.0), 62.0, "ohne Wölbung bleibt das Sichtfeld")
	pruefe(Optik.bildort(Vector2(100, 80), Vector2(1920, 1080)) == Vector2(100, 80), "… und jeder Ort im Bild")
	Optik.woelbung = Optik.WOELBUNG_VOLL
	pruefe(Optik.weit(62.0) > 66.0, "mit Linse schaut die Kamera weiter")
	nahe(Optik.eng(Optik.weit(62.0)), 62.0, "eng macht weit rückgängig")
	var bild := Vector2(1920, 1080)
	pruefe(Optik.bildort(bild / 2.0, bild) == bild / 2.0, "die Mitte bleibt die Mitte")
	# die Linse zeigt am Bildpunkt p das Kamerabild von q · (1 + k r²) / (1 + k): bildort muss das umkehren
	for soll: Vector2 in [Vector2(1500, 300), Vector2(200, 900), Vector2(1910, 1070), Vector2(960, 700)]:
		var halb := bild.length() / 2.0
		var q := (soll - bild / 2.0) / halb
		var kamera_bild := bild / 2.0 + q * (1.0 + Optik.woelbung * q.length_squared()) / (1.0 + Optik.woelbung) * halb
		pruefe(Optik.bildort(kamera_bild, bild).distance_to(soll) < 0.5, "Ort im Bild nach der Linse stimmt (%s)" % soll)
	Optik.woelbung = vorher
	# Einstellung: drei Stufen, alte Datei kennt nur an und aus
	var stand := Einstellungen.stand()
	var cfg := ConfigFile.new()
	cfg.set_value(Einstellungen.ABSCHNITT, "bodycam", false)
	Einstellungen.laden(cfg)
	pruefe(Einstellungen.helmkamera == Einstellungen.KAMERA_AUS and not Einstellungen.bodycam, "alte Einstellung „Helmkamera aus“ gilt weiter")
	Einstellungen.laden(ConfigFile.new())
	pruefe(Einstellungen.helmkamera == Einstellungen.KAMERA_HELM and Einstellungen.bodycam and Einstellungen.wischen, "ohne Einstellung: Helmkamera")
	Einstellungen.helmkamera = Einstellungen.KAMERA_BODYCAM
	Einstellungen.bodycam = true
	pruefe(Einstellungen.helmkamera == Einstellungen.KAMERA_BODYCAM, "einschalten stellt die Bodycam nicht zurück")
	var neu := ConfigFile.new()
	Einstellungen.speichern(neu)
	Einstellungen.helmkamera = Einstellungen.KAMERA_AUS
	Einstellungen.laden(neu)
	pruefe(Einstellungen.helmkamera == Einstellungen.KAMERA_BODYCAM, "die Stufe wird gespeichert und geladen")
	Einstellungen.zurueck(stand)
	for text: String in Einstellungen.KAMERAS + ["Kamera am Helm", "Bewegungsunschärfe beim Umsehen", "SCHACHT 9 · HELMKAMERA 04"]:
		pruefe(Englisch.TEXTE.has(text), "übersetzt: %s" % text)


func teste_geisterschicht() -> void:
	nahe(Geisterschicht.akku_nach(100.0, 10.0, true, false), 100.0 - Geisterschicht.VERBRAUCH * 10.0, "brennende Lampe zehrt am Akku")
	nahe(Geisterschicht.akku_nach(50.0, 10.0, false, false), 50.0, "ausgeschaltet hält der Akku")
	nahe(Geisterschicht.akku_nach(10.0, 2.0, false, true), 10.0 + Geisterschicht.KURBELN * 2.0, "Kurbel lädt")
	pruefe(Geisterschicht.akku_nach(10.0, 2.0, true, true) > 10.0, "Kurbeln lädt schneller, als die Lampe verbraucht")
	nahe(Geisterschicht.akku_nach(1.0, 5.0, true, false), 0.0, "Akku wird nicht negativ")
	nahe(Geisterschicht.akku_nach(95.0, 5.0, false, true), Geisterschicht.AKKU_VOLL, "Akku läuft nicht über")
	pruefe(Geisterschicht.AKKU_VOLL / Geisterschicht.VERBRAUCH > 120.0, "voller Akku hält über zwei Minuten (%.0f s)" % (Geisterschicht.AKKU_VOLL / Geisterschicht.VERBRAUCH))
	nahe(Geisterschicht.helligkeit(80.0), 1.0, "voller Akku: volles Licht")
	nahe(Geisterschicht.helligkeit(0.0), 0.0, "leerer Akku: kein Licht")
	pruefe(Geisterschicht.helligkeit(5.0) < Geisterschicht.helligkeit(15.0) and Geisterschicht.helligkeit(15.0) < 1.0 and Geisterschicht.helligkeit(0.5) >= Geisterschicht.TRUEB,
		"schwacher Akku: Licht wird trüb, aber nicht schlagartig dunkel")
	nahe(Geisterschicht.flacker_rate(80.0, INF), 0.0, "volle Lampe, niemand nah: kein Flackern")
	pruefe(Geisterschicht.flacker_rate(5.0, INF) > Geisterschicht.flacker_rate(15.0, INF) and Geisterschicht.flacker_rate(15.0, INF) > 0.0, "schwacher Akku flackert, je leerer desto öfter")
	pruefe(Geisterschicht.flacker_rate(80.0, 2.0) > Geisterschicht.flacker_rate(80.0, 6.0) and Geisterschicht.flacker_rate(80.0, 6.0) > 0.0, "naher Zombie lässt die Lampe zucken")
	nahe(Geisterschicht.eigenlicht(false, 100.0), 0.0, "aus: die Zombies sehen kein Lampenlicht")
	nahe(Geisterschicht.eigenlicht(true, 100.0), Geisterschicht.EIGENLICHT, "an: das Licht verrät einen")
	pruefe(Tarnung.berechne(Geisterschicht.EIGENLICHT, false, 0.0) > Tarnung.berechne(0.0, false, 0.0) + 0.3, "mit Lampe ist man deutlich besser zu sehen")
	var w := Geisterschicht.zombie_werte({"leben": 150.0, "tempo": 1.5, "schaden": 40.0})
	pruefe(float(w.schaden) > 40.0 and float(w.tempo) > 1.5 and float(w.leben) == 150.0, "Zombies: härter und schneller, Leben gleich")
	pruefe(float(w.stimme) < 0.5, "Zombies: leiser")
	var ohne := Geisterschicht.zombie_werte({})
	pruefe(float(ohne.schaden) > Wellen.SCHADEN_GRUND and ohne.has("tempo"), "Zombiewerte auch ohne Vorgaben")
	pruefe(Geisterschicht.splitter_bonus(10) == 5 and Geisterschicht.splitter_bonus(0) == 0 and Geisterschicht.splitter_bonus(-3) == 0, "Zuschlag an Kernsplittern")
	pruefe(Geisterschicht.lampen_ebenen(-1) == 0, "außerhalb des Bunkers leuchtet die Lampe nichts aus")
	var maske := Geisterschicht.lampen_ebenen(BunkerPlan.BRECHER)
	pruefe(maske & Bunker.ebene_von(BunkerPlan.BRECHER) != 0, "Lampe leuchtet den eigenen Bereich aus")
	for n: int in BunkerPlan.NACHBARN.get(BunkerPlan.BRECHER, []):
		if BunkerPlan.etage_des_bereichs(n) == BunkerPlan.etage_des_bereichs(BunkerPlan.BRECHER):
			pruefe(maske & Bunker.ebene_von(n) != 0, "… und den Nachbarn %d" % n)
	pruefe(Geisterschicht.SPUK_ARTEN.size() >= 6 and Geisterschicht.SPUK_PAUSEN < 1.0, "Spuk: mehrere Arten, Schreckmomente öfter")
	for text in ["Geisterschicht", "{lampe}: Kopflampe · {lampe} halten: kurbeln", "Akku leer · {lampe} halten: kurbeln", "Kopflampe",
			"Ersatzakku · Kopflampe %d %%", "Schacht 9 · Geisterschicht"]:
		pruefe(Englisch.TEXTE.has(text), "englischer Text für „%s“" % text)
	nahe(Geisterschicht.akku_nach(100.0, 10.0, true, false, Kopflampe.AUFGERUESTET["verbrauch"]),
		100.0 - Geisterschicht.VERBRAUCH * 10.0 * float(Kopflampe.AUFGERUESTET["verbrauch"]), "mit Anzugmodul zehrt die Lampe weniger")
	nahe(Geisterschicht.akku_nach(10.0, 2.0, false, true, 0.5), 10.0 + Geisterschicht.KURBELN * 2.0, "… die Kurbel lädt gleich schnell")


## Anzugraum: Die Werkzeugarme des Gerüsts erreichen ihr Ziel, die Prüfstrecke stoppt die Zeit.
func teste_anzugraum() -> void:
	var schulter := Vector3(1.0, 2.76, 1.0)
	for ziel: Vector3 in [Vector3(0.3, 1.4, 0.3), Vector3(0.1, 1.1, 0.5), Vector3(0.4, 1.65, -0.1)]:
		var w := Anzuggeruest.greifen(schulter, ziel)
		pruefe(Anzuggeruest.spitze(schulter, w).distance_to(ziel) < 0.02, "Werkzeugarm erreicht sein Ziel %s" % ziel)
		pruefe(w.z > 0.0 and w.z < PI, "der Ellbogen beugt nach unten (%.2f)" % w.z)
	var fern := Anzuggeruest.greifen(schulter, Vector3(0, -3.0, 0))
	pruefe(Anzuggeruest.spitze(schulter, fern).distance_to(schulter) <= Anzuggeruest.ARM_OBER + Anzuggeruest.ARM_UNTER, "zu ferne Ziele: der Arm streckt sich nur")
	for i in Anzuggeruest.WINKEL.size():
		var w := deg_to_rad(float(Anzuggeruest.WINKEL[i]))
		var s := Vector3(Anzuggeruest.RING_RADIUS * cos(w), Anzuggeruest.RING_HOEHE - Anzuggeruest.SCHULTER, Anzuggeruest.RING_RADIUS * sin(w))
		var ziel := Vector3(cos(w) * 0.5, 0, sin(w)).normalized() * Anzuggeruest.ABSTAND + Vector3(0.4, float(Anzuggeruest.HOEHEN[i]) - 0.1, 0)
		pruefe(Anzuggeruest.spitze(s, Anzuggeruest.greifen(s, ziel)).distance_to(ziel) < 0.05, "Arm %d reicht bis an den Anzug, auch wenn man am Rand steht" % i)
	var takte_ok := true
	for t: Array in Anzuggeruest.TAKTE:
		takte_ok = takte_ok and Anzugklang.ARTEN.has(t[1]) and float(t[0]) < Anzuggeruest.DAUER
	pruefe(takte_ok and Anzuggeruest.WERKZEUGE.size() == Anzuggeruest.WINKEL.size(), "jeder Takt der Show hat seinen Klang, jeder Arm sein Werkzeug")
	# Prüfstrecke: ein Punkt läuft durch die Tore
	var p := Pruefstrecke.new()
	var zeiten: Array = []
	p.gemessen.connect(func(z: float): zeiten.append(z))
	p.messen(Vector3(0, 1.6, 1.0), 0.1)
	p.messen(Vector3(0, 1.6, 0.2), 0.1)
	pruefe(not p.laeuft, "vor dem Starttor läuft keine Zeit")
	var z := 0.2
	while z > -Pruefstrecke.LAENGE - 0.5:
		z -= 0.5
		p.messen(Vector3(0.3, 1.6, z), 0.1)
	pruefe(zeiten.size() == 1 and not p.laeuft, "ein Lauf durch alle Tore wird einmal gestoppt")
	nahe(p.bestzeit, 1.8, "Zeit vom Starttor bis zum Ziel (18 Schritte nach dem Start)")
	pruefe(Pruefstrecke.zeit_text(2.4137) == "2,41", "die Tafel zeigt Hundertstel mit Komma")
	p.messen(Vector3(0, 1.6, 1.0), 0.1)
	p.messen(Vector3(0, 1.6, -0.5), 0.1)
	p.messen(Vector3(2.5, 1.6, -1.0), 0.1)
	pruefe(not p.laeuft and zeiten.size() == 1 and is_equal_approx(p.bestzeit, 1.8), "wer die Bahn verlässt, bricht ab: die Bestzeit bleibt")
	p.messen(Vector3(0, 1.6, 1.0), 0.1)
	z = 1.0
	while z > -Pruefstrecke.LAENGE - 0.5:
		z -= 1.0
		p.messen(Vector3(0, 1.6, z), 0.1)
	pruefe(zeiten.size() == 2 and p.bestzeit < 1.2, "ein schnellerer Lauf setzt die Bestzeit (%.2f)" % p.bestzeit)
	p.free()
	for text: String in Ruestkammer.MARK_NAMEN.values():
		pruefe(Englisch.TEXTE.has(text), "%s auf Englisch" % text)
	pruefe(Englisch.TEXTE.has("Schubdüsen zünden (Probelauf)") and Englisch.TEXTE.has("Düsen kühlen ab"), "Schubstand auf Englisch")


## Anzug Mark II bis V: Kosten (gemeinsame Zahlen), Stufen nur aufwärts, Doppeltipp, Schub und Stampfer der Schubdüsen.
func teste_marks() -> void:
	pruefe(Visierrand.teile(1).is_empty() and Visierrand.teile(2) == ["ecken"] and Visierrand.teile(5).size() == 4, "Visier-Rand: ab Mark II, je Stufe ein Teil mehr")
	var schau := Armschau.new()
	schau._arbeit = 2.8
	pruefe(is_zero_approx(schau.oben(0.0)) and is_equal_approx(schau.oben(1.5), 1.0) and schau.oben(schau.dauer()) < 0.01, "Armschau: Arme hoch, am Ende wieder unten")
	pruefe(is_zero_approx(schau.drehung(2.8)) and schau.drehung(2.8 + 0.4 * Armschau.BLICK) > 1.0 and schau.drehung(2.8 + 0.75 * Armschau.BLICK) < -0.3
		and absf(schau.drehung(2.8 + Armschau.BLICK)) < 0.01, "Armschau: Hände drehen nach außen, nach innen und zurück")
	schau.free()
	pruefe(is_zero_approx(Marks.schild_block(1, false)) and is_equal_approx(Marks.schild_block(2, false), 0.7) and is_equal_approx(Marks.schild_block(4, false), 0.9)
		and is_equal_approx(Marks.schild_block(5, true), 0.5) and is_equal_approx(Marks.schild_block(2, true), 0.5), "Armschild: 70 %, ab Mark IV 90 %, Elite und Bosse höchstens 50 %")
	pruefe(Marks.schild_vorn(Vector3.FORWARD, Vector3(0, 0, -2)) and Marks.schild_vorn(Vector3.FORWARD, Vector3(1.6, 0, -1)) and not Marks.schild_vorn(Vector3.FORWARD, Vector3(2, 0, -1))
		and not Marks.schild_vorn(Vector3.FORWARD, Vector3(0, 0, 2)) and Marks.schild_vorn(Vector3.FORWARD, Vector3.ZERO), "Armschild deckt 120° nach vorn")
	var anzug := Anzug.new()
	pruefe(Anzug.AUSBAU_KRISTALLE.slice(2) == [4, 8] and anzug.stufe("injektor") == 0 and anzug.ausbau_hindernis("injektor") == "Erst einbauen",
		"Module: Stufe 2 und 3 kosten 4 und 8 Rohkristalle, aufwerten geht erst nach dem Einbau")
	anzug.einsetzen("injektor")
	anzug.einsetzen("handschuh")
	pruefe(anzug.stufe("injektor") == 1 and anzug.aufwerten("injektor") and anzug.aufwerten("injektor") and not anzug.aufwerten("injektor") and anzug.stufe("injektor") == 3,
		"ein Modul steigt bis Stufe 3")
	pruefe(not anzug.aufwerten("handschuh") and anzug.ausbau_hindernis("handschuh") == "Kein Ausbau" and anzug.ausbau_name("handschuh") == "Schnelllade-Handschuh", "Module ohne Ausbau bleiben, wie sie sind")
	for id: String in Anzug.AUSBAU:
		pruefe(Anzug.AUSBAU[id].size() == 3 and Anzug.AUSBAU_TEXT[id].size() == 3 and Anzug.AUSBAU[id][0] == Anzug.MODULE[id][0], "%s hat drei Stufen mit Namen und Text" % id)
	anzug.injektor_bereit = false
	var voll := false
	for i in Anzug.SERUM_KILLS[3]:
		voll = anzug.kill()
	pruefe(voll and anzug.injektor_bereit and not anzug.kill(), "Kampfserum lädt sich nach %d Kills, voll zählt nicht weiter" % Anzug.SERUM_KILLS[3])
	pruefe(Marks.KRISTALLE.slice(2) == [10, 20, 35, 60] and Marks.PUNKTE.slice(2) == [3000, 6000, 10000, 0] and Marks.BOSSKERNE[5] == 1,
		"Mark II bis V kosten 10/20/35/60 Rohkristalle, dazu Punkte, Mark V einen Bosskern")
	pruefe(Marks.kosten(2) == {"kristalle": 10, "punkte": 3000, "bosskerne": 0} and int(Marks.kosten(1).kristalle) == 0 and int(Marks.kosten(6).punkte) == 0,
		"kosten(stufe) gibt alle drei Preise, außerhalb nichts")
	pruefe(Marks.NAMEN.size() == Marks.MAX + 1 and Marks.ZIFFERN.size() == Marks.MAX + 1 and Marks.titel(2).begins_with("Mark II · "), "jede Stufe hat Ziffer und Namen")
	for i in range(1, Marks.MAX + 1):
		pruefe(Englisch.TEXTE.has(Marks.NAMEN[i]) and (i < 2 or Englisch.TEXTE.has(Markkauf.BESCHREIBUNG[i])), "Mark %d: Name und Beschreibung auch englisch" % i)
	pruefe(Marks.hindernis(Marks.MAX) != "" and Marks.hindernis(1) == "" and Marks.GEBAUT >= 2, "Mark II ist freigegeben, über Mark V geht nichts")
	var a := Anzug.new()
	var stufen: Array[int] = []
	a.mark_gestiegen.connect(func(s: int): stufen.append(s))
	pruefe(a.mark == 1 and a.mark_setzen(2) and not a.mark_setzen(2) and not a.mark_setzen(1) and a.mark == 2 and stufen == [2], "die Stufe steigt nur aufwärts und meldet sich einmal")
	pruefe(a.mark_setzen(9) and a.mark == Marks.MAX, "mehr als Mark V gibt es nicht")
	# Doppeltipp
	var d := Marks.Doppeltipp.new()
	pruefe(not d.tipp(2, 1.0) and d.tipp(2, 1.0 + Marks.DOPPELTIPP * 0.8), "zweimal dieselbe Richtung kurz hintereinander = Doppeltipp")
	pruefe(not d.tipp(2, 1.3), "ein dritter Druck zählt wieder als erster")
	pruefe(not d.tipp(3, 1.35) and not d.tipp(2, 1.4), "andere Richtung dazwischen: kein Doppeltipp")
	pruefe(not d.tipp(0, 5.0) and not d.tipp(0, 5.0 + Marks.DOPPELTIPP * 1.5), "zu langsam getippt: kein Doppeltipp")
	# Schub: deutlich schneller als der Sprint, trägt knapp drei Meter, endet mit Schwung
	var weg := 0.0
	var t := 0.0
	while t < Marks.SCHUB_DAUER:
		weg += Marks.schub_tempo(t) / 60.0
		t += 1.0 / 60.0
	pruefe(weg > 2.4 and weg < 3.8, "ein Schub trägt etwa drei Meter (%.2f m)" % weg)
	pruefe(Marks.schub_tempo(0.0) > Spieler.TEMPO_SPRINT * 2.0 and is_equal_approx(Marks.schub_tempo(Marks.SCHUB_DAUER), Marks.SCHUB_ENDE), "er beginnt schnell und endet mit Schwung")
	pruefe(Marks.SCHUB_SCHUTZ >= Marks.SCHUB_DAUER and Marks.SCHUB_LADUNGEN == 2 and Marks.NACHBRENNER == 3, "der Schutz hält den ganzen Schub, zwei Ladungen, mit Nachbrenner drei")
	pruefe(Pruefstrecke.LAENGE / Spieler.TEMPO_SPRINT > Marks.PRUEF_ZEIT, "die Prüfstrecke ist zu Fuß nicht unter der Zeit des Nachbrenners zu schaffen")
	# Stampfer
	pruefe(is_zero_approx(Marks.stampf_wucht(Marks.STAMPF_AB - 0.1)) and Marks.stampf_wucht(Marks.STAMPF_AB) > 0.2 and is_equal_approx(Marks.stampf_wucht(Marks.STURZ), 1.0),
		"sanfte Landung stampft nicht, der Sturzflug mit voller Wucht")
	pruefe(Marks.stampf_radius(1.0) > Marks.stampf_radius(0.3), "mehr Wucht, größerer Umkreis")
	pruefe(Marks.stampf_schaden(1.0, 0.0) == Marks.STAMPF_SCHADEN.y and Marks.stampf_schaden(1.0, Marks.stampf_radius(1.0) - 0.01) < Marks.STAMPF_SCHADEN.y * 0.4
		and is_zero_approx(Marks.stampf_schaden(1.0, Marks.stampf_radius(1.0) + 0.1)), "Schaden fällt zum Rand auf ein Drittel, dahinter nichts")
	pruefe(Steuerung.BELEGUNG.has("schub") and Belegung.NAMEN.has("schub") and Englisch.TEXTE.has(Belegung.NAMEN.schub), "die Taste der Schubdüsen ist frei belegbar")
	pruefe(Anzugklang.ARTEN.has("duese") and Anzugklang.ARTEN.has("stampfer"), "Düse und Stampfer haben ihren Klang")
	# Schulterdrohne
	pruefe(Marks.GEBAUT >= 3 and Marks.hindernis(2) == "", "Mark III ist freigegeben")
	pruefe(Marks.drohne_schaden(10) > Marks.drohne_schaden(1) and is_equal_approx(Marks.drohne_schaden(1), Marks.DROHNE_SCHADEN), "die Drohne wird mit den Wellen stärker")
	pruefe(Marks.DROHNE_TAKT_STURM < Marks.DROHNE_TAKT * 0.5 and Marks.DROHNE_LADEN > Marks.DROHNE_STURM, "auf Befehl feuert sie viel schneller, danach lädt sie länger als der Angriff dauert")
	pruefe(Marks.drohne_schaden(1) / Marks.DROHNE_TAKT < 40.0, "von der Schulter ersetzt sie keine Waffe (%.0f Schaden/s)" % (Marks.drohne_schaden(1) / Marks.DROHNE_TAKT))
	# Schildkuppel
	pruefe(Marks.GEBAUT >= 4 and is_equal_approx(Marks.KUPPEL_DAUER, 5.0) and Marks.KUPPEL_RADIUS >= 3.0, "Mark IV: die Kuppel steht fünf Sekunden und fasst vier")
	pruefe(Marks.KUPPEL_LADEN > Marks.KUPPEL_DAUER * 4.0 and Marks.KUPPEL_HALTEN > 0.2, "sie lädt lange und zündet nicht bei einem versehentlichen Tippen")
	pruefe(Steuerung.BELEGUNG.has("kuppel") and Belegung.NAMEN.has("kuppel") and Englisch.TEXTE.has(Belegung.NAMEN.kuppel) and Anzugklang.ARTEN.has("kuppel"), "Taste und Klang der Kuppel")
	# Überladung
	pruefe(Marks.GEBAUT == Marks.MAX and Marks.hindernis(4) == "" and is_equal_approx(Marks.UEBER_DAUER, 10.0) and Marks.UEBER_ZEIT < 0.8, "Mark V: zehn Sekunden Zeitlupe")
	pruefe(Marks.ueber_brand(20) > Marks.ueber_brand(1) and Marks.UEBER_KILLS >= 20, "das Feuer wächst mit den Wellen, die Ladung braucht viele Kills")
	pruefe(Steuerung.MAUS.has("ueberladung") and Belegung.NAMEN.has("ueberladung") and Englisch.TEXTE.has(Belegung.NAMEN.ueberladung)
		and Anzugklang.ARTEN.has("ueberladung") and Anzugklang.ARTEN.has("ueberladung_ende"), "Taste und Klänge der Überladung")
	pruefe(Steuerung.BELEGUNG.has("drohne") and Belegung.NAMEN.has("drohne") and Englisch.TEXTE.has(Belegung.NAMEN.drohne), "der Angriffsbefehl ist frei belegbar")
	pruefe(Anzugklang.ARTEN.has("drohnenschuss") and Anzugklang.ARTEN.has("drohnenbefehl"), "Schuss und Befehl der Drohne haben ihren Klang")


## Anzug: Kopflampe als Modul, Prallschild (Ladungen, Nachglühen, Bruch), Griff an den Helm.
func teste_anzug_schild() -> void:
	pruefe(Anzug.MODULE.has("kopflampe") and not Anzug.MODULE.has("restlicht") and Anzug.FARBEN.has("kopflampe"), "Kopflampe ersetzt die Restlichtlinse")
	pruefe(Anzug.MODULE.size() == 6 and Modulleiste.FARBEN.has("kopflampe") and Anzugstation.ANKER.has("kopflampe"), "sechs Module, alle mit Farbe und Platz am Anzug")
	var a := Anzug.new()
	var getroffen: Array = []
	var zerbrochen: Array = []
	a.schild_getroffen.connect(func(rest: int, _von: Vector3): getroffen.append(rest))
	a.schild_zerbrochen.connect(func(_von: Vector3): zerbrochen.append(true))
	pruefe(not a.schild_faengt(0.0, Vector3.ZERO), "ohne Schild fängt nichts ab")
	pruefe(a.schild_hindernis() == "" and a.schild_laden() and a.schild == Anzug.SCHILD_LADUNGEN, "Schild lädt voll")
	pruefe(a.schild_hindernis() != "" and not a.schild_laden(), "voller Schild lädt nicht nach")
	pruefe(a.schild_faengt(10.0, Vector3.ZERO) and a.schild == Anzug.SCHILD_LADUNGEN - 1 and getroffen == [Anzug.SCHILD_LADUNGEN - 1], "Schlag kostet eine Ladung")
	pruefe(a.schild_faengt(10.0 + Anzug.SCHILD_NACHGLUEHEN * 0.5, Vector3.ZERO) and a.schild == Anzug.SCHILD_LADUNGEN - 1, "Nachglühen fängt umsonst ab")
	var t := 20.0
	while a.schild > 0:
		pruefe(a.schild_faengt(t, Vector3.ZERO), "jede Ladung fängt einen Schlag")
		t += 1.0
	pruefe(zerbrochen.size() == 1 and getroffen.size() == Anzug.SCHILD_LADUNGEN - 1, "mit der letzten Ladung zerbricht er, einmal")
	pruefe(not a.schild_faengt(t + 1.0, Vector3.ZERO), "zerbrochen fängt er nichts mehr")
	pruefe(a.schild_hindernis() == "" and a.schild_laden(), "zerbrochen lässt er sich neu laden")
	pruefe(Anzug.SCHILD_PREIS > 0 and Anzug.SCHILD_LADUNGEN >= 2, "Schild kostet und hält mehrere Schläge")
	nahe(Haende.helmgriff_anteil(0.0), 0.0, "Griff an den Helm beginnt unten")
	nahe(Haende.helmgriff_anteil(1.0), 0.0, "… und endet wieder unten")
	pruefe(Haende.helmgriff_anteil(0.4) > 0.9 and Haende.helmgriff_anteil(0.2) < Haende.helmgriff_anteil(0.34), "dazwischen ist die Hand oben am Helm")
	for text in ["Kopflampe", "Helmlampe heller, weiter und breiter, Zombies sehen ihr Licht", "{lampe}: Kopflampe an/aus", "Prallschild",
			"Prallschild laden", "Prallschild laden (fängt %d Schläge ab und stößt Zombies zurück)", "Prallschild ist voll",
			"Prallschild zerbrochen", "%d/%d Ladungen", "Schild %d/%d"]:
		pruefe(Englisch.TEXTE.has(text), "englischer Text für „%s“" % text)


func teste_tarnung() -> void:
	# Sichtbarkeit aus Licht, Haltung und Bewegung
	var dunkel_geduckt := Tarnung.berechne(0.0, true, 0.0)
	var dunkel_stehend := Tarnung.berechne(0.0, false, 0.0)
	var hell_stehend := Tarnung.berechne(1.5, false, 0.0)
	var hell_laufend := Tarnung.berechne(1.5, false, Spieler.TEMPO_GEHEN)
	var hell_geduckt := Tarnung.berechne(1.5, true, 0.0)
	pruefe(dunkel_geduckt < dunkel_stehend and dunkel_stehend < hell_stehend, "im Dunkeln und geduckt ist man am schwersten zu sehen")
	pruefe(hell_geduckt < hell_stehend and hell_stehend < hell_laufend, "Ducken und Stillhalten helfen auch im Licht")
	pruefe(dunkel_geduckt > 0.0, "ganz unsichtbar ist niemand")
	pruefe(Tarnung.berechne(0.3, false, 0.0) < Tarnung.berechne(0.8, false, 0.0), "mehr Licht, besser zu sehen")
	nahe(Tarnung.TEMPO_BEZUG, Spieler.TEMPO_GEHEN, "Bezugstempo ist das Gehtempo")
	pruefe(Tarnung.stufe_von(dunkel_geduckt) == 0 and Tarnung.STUFEN[0] == "Versteckt", "dunkel und geduckt: Versteckt")
	pruefe(Tarnung.stufe_von(hell_laufend) == Tarnung.STUFEN.size() - 1, "im Licht laufend: Gut sichtbar")
	# Erkennungsweite: im Dunkeln geduckt nur aus nächster Nähe, im Licht von weit her
	pruefe(Tarnung.erkennungsweite(dunkel_geduckt) < 3.0, "versteckt bemerkt ein Zombie den Spieler erst unter 3 m (%.1f m)" % Tarnung.erkennungsweite(dunkel_geduckt))
	pruefe(Tarnung.erkennungsweite(hell_laufend) > 18.0, "im Licht sieht er ihn von weit her (%.1f m)" % Tarnung.erkennungsweite(hell_laufend))
	pruefe(Tarnung.erkennungsweite(hell_geduckt) < Tarnung.erkennungsweite(hell_stehend), "geduckt auch im Licht kürzere Erkennungsweite")
	# Aufmerksamkeit: direkt daneben sofort, am Rand langsam, außer Sicht nie
	pruefe(Tarnung.zunahme(1.0, 2.0) * 0.2 >= 1.0, "direkt neben dem Zombie: mit einem Blick entdeckt")
	pruefe(Tarnung.zunahme(19.0, 20.0) < 1.0, "am Rand der Sicht dauert es über eine Sekunde")
	pruefe(Tarnung.zunahme(5.0, 20.0) > Tarnung.zunahme(15.0, 20.0), "nah wächst die Aufmerksamkeit schneller")
	nahe(Tarnung.zunahme(21.0, 20.0), 0.0, "außerhalb der Erkennungsweite keine Aufmerksamkeit")
	# Meldungen der Zombies: Ring im HUD und Jagd
	var t := Tarnung.new()
	t.melden(0.4, false, 10.0)
	nahe(t.beachtet(10.1), 0.4, "Aufmerksamkeit wird gemeldet")
	t.melden(0.2, false, 10.2)
	nahe(t.beachtet(10.3), 0.4, "die größte Aufmerksamkeit zählt")
	nahe(t.beachtet(11.0), 0.0, "ohne neue Meldung erlischt sie")
	pruefe(not t.gejagt(11.0), "noch jagt niemand")
	t.melden(1.0, true, 12.0)
	pruefe(t.gejagt(12.3) and not t.gejagt(13.0), "Jagd gilt, solange Zombies sie melden")
	nahe(t.unentdeckt(12.0), 0.0, "Jagd setzt die Zeit unentdeckt zurück")
	# Verfolgung: wer jagt, behält den Spieler etwas weiter im Auge, einen versteckten aber nur aus der Nähe
	pruefe(Tarnung.halteweite(hell_laufend) > Tarnung.erkennungsweite(hell_laufend), "jagende Zombies halten Sichtkontakt etwas länger")
	pruefe(Tarnung.halteweite(dunkel_geduckt) < 4.0, "versteckt ist man ab 4 m aus den Augen (%.1f m)" % Tarnung.halteweite(dunkel_geduckt))
	# Anzeige: Jagd vor Geräusch vor Suche vor der Stufe
	var a := Tarnung.new()
	a.sichtbarkeit = dunkel_geduckt
	pruefe(a.anzeige(5.0) == "Versteckt", "ohne Zombies zeigt die Anzeige die Stufe")
	a.melden_spur(false, 5.0)
	pruefe(a.anzeige(5.1) == Tarnung.GESUCHT and a.anzeige(6.0) == "Versteckt", "„Gesucht“, solange ein Zombie die verlorene Spur absucht")
	a.melden_spur(true, 6.0)
	a.melden_spur(false, 6.0)
	pruefe(a.anzeige(6.1) == Tarnung.GEHOERT, "„Gehört“ geht vor „Gesucht“")
	a.melden(1.0, true, 6.0)
	pruefe(a.anzeige(6.1) == Tarnung.ENTDECKT, "„Entdeckt“ geht allem vor")
	# Witterung: Zombies ohne Spur streifen um den Spieler herum, nicht auf ihn zu, und erst spät enger
	nahe(Tarnung.witterung_radius(0.0), Tarnung.WITTERUNG_WEIT, "Witterung anfangs weit")
	pruefe(Tarnung.witterung_radius(20.0) > 10.0, "nach 20 Sekunden unentdeckt noch weit (%.1f m)" % Tarnung.witterung_radius(20.0))
	pruefe(Tarnung.witterung_radius(45.0) < 7.0, "nach 45 Sekunden schon deutlich enger (%.1f m)" % Tarnung.witterung_radius(45.0))
	nahe(Tarnung.witterung_radius(Tarnung.WITTERUNG_DAUER * 2.0), Tarnung.WITTERUNG_ENG, "nach langem Verstecken eng")
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 7
	var mitte := Vector3(3, 0, 4)
	var weit := 0.0
	var innen := 100.0
	var eng := 0.0
	for i in 80:
		var d := t.witterung(mitte, 12.0, zufall).distance_to(mitte)
		weit = maxf(weit, d)
		innen = minf(innen, d)
		eng = maxf(eng, t.witterung(mitte, 12.0 + Tarnung.WITTERUNG_DAUER, zufall).distance_to(mitte))
	pruefe(weit <= Tarnung.WITTERUNG_WEIT + 0.01 and weit > Tarnung.WITTERUNG_WEIT - 2.0, "Witterung streut im weiten Umkreis (%.1f m)" % weit)
	pruefe(innen >= Tarnung.WITTERUNG_WEIT * Tarnung.WITTERUNG_INNEN - 0.01, "Ziele liegen nicht direkt beim Spieler (%.1f m)" % innen)
	pruefe(eng <= Tarnung.WITTERUNG_ENG + 0.01, "nach langem Verstecken nur noch dicht am Spieler (%.1f m)" % eng)
	t.uhr = 500.0
	t.neu_wittern()
	nahe(t.unentdeckt(500.0), 0.0, "neue Welle: Witterung beginnt wieder weit")
	# Licht wie in Godots Beleuchtung: Abklingen und Kegel
	nahe(Lichtmesser.abklingen(9.0, 9.0, 1.0), 0.0, "am Ende der Reichweite kein Licht")
	pruefe(Lichtmesser.abklingen(2.0, 9.0, 1.2) > Lichtmesser.abklingen(4.0, 9.0, 1.2), "Licht nimmt mit dem Abstand ab")
	nahe(Lichtmesser.kegel(1.0, 40.0, 1.0), 1.0, "Mitte des Lichtkegels voll hell")
	nahe(Lichtmesser.kegel(cos(deg_to_rad(45.0)), 40.0, 1.0), 0.0, "außerhalb des Kegels dunkel")
	pruefe(Lichtmesser.kegel(cos(deg_to_rad(20.0)), 40.0, 1.0) > 0.3, "im Kegel hell")


func teste_gesundheit() -> void:
	var g := Gesundheit.new()
	pruefe(not g.schaden(Wellen.schaden(Wellen.Stufe.NORMAL)), "Ein Schlag tötet nicht")
	nahe(g.wert, 60.0, "Schlag zieht 40 ab")
	g.tick(Gesundheit.VERZOEGERUNG - 0.1)
	nahe(g.wert, 60.0, "Keine Heilung direkt nach dem Schlag")
	for i in 120:
		g.tick(1.0 / 60.0)
	pruefe(g.wert > 60.0, "Danach heilt es")
	for i in 600:
		g.tick(1.0 / 60.0)
	nahe(g.wert, Gesundheit.MAX, "Heilt bis voll, nicht darüber")
	g.schaden(40.0)
	g.schaden(40.0)
	pruefe(g.schaden(40.0) and g.tot, "Drei Schläge auf Normal töten")
	pruefe(not g.schaden(40.0), "Tote sterben nicht zweimal")
	g.tick(10.0)
	nahe(g.wert, 0.0, "Tote heilen nicht")
	var leicht := Gesundheit.new()
	for i in 4:
		leicht.schaden(Wellen.schaden(Wellen.Stufe.LEICHT))
	pruefe(not leicht.tot, "Auf Leicht überlebt man vier Schläge am Stück")


func teste_schaden(p: WaffenDaten) -> void:
	nahe(Schaden.berechne(p, &"kopf", 5.0), 85.0, "Kopfschuss nah")
	nahe(Schaden.berechne(p, &"koerper", 5.0), 34.0, "Körper nah")
	nahe(Schaden.berechne(p, &"glied", 5.0), 25.5, "Glied nah")
	nahe(Schaden.berechne(p, &"koerper", 50.0), 34.0 * 0.6, "Körper weit")
	nahe(Schaden.berechne(p, &"koerper", 30.0), 34.0 * 0.8, "Körper mittlere Distanz")


func teste_magazin(p: WaffenDaten) -> void:
	var m := Magazin.new(p)
	pruefe(not m.kann_nachladen(), "volles Magazin kann nicht nachladen")
	for i in 15:
		pruefe(m.schiessen(), "Schuss %d" % (i + 1))
	pruefe(not m.schiessen(), "16. Schuss schlägt fehl")
	pruefe(m.kann_nachladen(), "leeres Magazin kann nachladen")
	m.nachladen()
	pruefe(m.inhalt == 15 and m.reserve == 75, "Nachladen füllt aus Reserve (%d/%d)" % [m.inhalt, m.reserve])
	m.inhalt = 3
	m.reserve = 5
	m.nachladen()
	pruefe(m.inhalt == 8 and m.reserve == 0, "Nachladen mit wenig Reserve (%d/%d)" % [m.inhalt, m.reserve])
	m.inhalt = 0
	pruefe(not m.kann_nachladen(), "ohne Reserve kein Nachladen")
	m.nachladen()
	pruefe(m.inhalt == 0 and m.reserve == 0, "Nachladen ohne Reserve ändert nichts")


func teste_rueckstoss(p: WaffenDaten) -> void:
	var r := Rueckstoss.new()
	r.zufall.seed = 7
	for i in 50:
		var k := r.schuss(p)
		pruefe(absf(k.x) <= p.rueckstoss_seite and k.y > 0.0, "Rückstoß im Rahmen")
	var v := Vector2(2.0, 3.0)
	var w := v
	for i in 200:
		w = Rueckstoss.erholen(w, 1.0 / 60.0, 10.0)
		pruefe(w.y >= 0.0 and w.x >= 0.0, "Erholen überschießt nicht")
	pruefe(w.length() < 0.01, "Erholen geht gegen null")
	# bildratenunabhängig: 1 Schritt à 0.1 s == 10 Schritte à 0.01 s
	var a := Rueckstoss.erholen(v, 0.1, 10.0)
	var b := v
	for i in 10:
		b = Rueckstoss.erholen(b, 0.01, 10.0)
	nahe(a.y, b.y, "Erholen bildratenunabhängig")


## Spielgefühl (spieler/): Feder, Rutschen, Waffenhaltung.
func teste_spielgefuehl() -> void:
	var t := 1.0 / 60.0
	var f := Feder.new()
	f.versetzen(Vector3(3.0, 0.0, 0.0))
	var tiefst := 0.0
	for i in 120:
		f.tick(t)
		tiefst = minf(tiefst, f.wert.x)
	pruefe(absf(f.wert.x) < 0.01 and f.ruhig(), "Feder kommt nach zwei Sekunden zur Ruhe (%.3f)" % f.wert.x)
	pruefe(tiefst > -0.4 and tiefst < 0.0, "Feder schwingt nur leicht über (%.3f)" % tiefst)
	var lang := Feder.new()
	lang.versetzen(Vector3(3.0, 0.0, 0.0))
	lang.tick(5.0)
	pruefe(is_finite(lang.wert.x) and absf(lang.wert.x) <= 3.0, "Feder bleibt bei einem langen Bild stabil")
	# Rutschen: aus dem Sprint schneller als Sprinten, Reibung bremst, endet von selbst, dann kurze Pause
	var r := Rutschen.new()
	pruefe(not r.starten(Vector3.ZERO, 0.0), "Ohne Lauf kein Rutschen")
	pruefe(r.starten(Vector3(0, 0, -7.0), 7.0), "Rutschen startet aus dem Sprint")
	pruefe(r.tempo >= Rutschen.START_MIN and r.tempo > Spieler.TEMPO_SPRINT, "Rutschen ist schneller als Sprinten (%.1f)" % r.tempo)
	pruefe(not r.starten(Vector3(0, 0, -7.0), 7.0), "kein zweites Rutschen, solange eins läuft")
	var zeit := 0.0
	var weg := 0.0
	var anteil_start := r.anteil()
	while r.aktiv and zeit < 3.0:
		weg += r.tick(t, Vector3.ZERO).length() * t
		zeit += t
	pruefe(zeit > 0.3 and zeit <= Rutschen.MAX_DAUER + 0.02, "Rutschen endet nach %.2f s" % zeit)
	pruefe(weg > 3.0 and weg < 7.0, "Rutschweg %.1f m" % weg)
	pruefe(anteil_start > 0.9 and r.anteil() == 0.0, "Anteil fällt von voll auf null")
	pruefe(not r.kann_starten(), "kurz nach dem Rutschen geht es nicht gleich wieder")
	for i in int(Rutschen.PAUSE / t) + 2:
		r.tick(t, Vector3.ZERO)
	pruefe(r.kann_starten(), "nach der Pause geht es wieder")
	r.starten(Vector3(0, 0, -8.0), 8.0)
	for i in 10:
		r.tick(t, Vector3(0, 0, 1))
	pruefe(r.richtung.z < -0.99, "Rückwärts drücken dreht das Rutschen nicht um")
	for i in 10:
		r.tick(t, Vector3(1, 0, 0))
	pruefe(r.richtung.x > 0.05 and r.richtung.z < -0.8, "Lenken geht nur wenig (%s)" % r.richtung)
	r.beenden()
	pruefe(not r.aktiv and r.tick(t, Vector3.ZERO) == Vector3.ZERO, "beendetes Rutschen schiebt nicht mehr")
	# Waffenhaltung: hängt beim Drehen hinterher, kippt in die Drehung, beim Zielen fast ruhig
	var h := Haltung.new()
	var hz := Haltung.new()
	for i in 30:
		h.tick(t, Vector2(3.0, 0.0), Vector3.ZERO, true, 0.0, 0.0, 0.0, 0.0)   # 180 Grad/s nach rechts
		hz.tick(t, Vector2(3.0, 0.0), Vector3.ZERO, true, 1.0, 0.0, 0.0, 0.0)
	pruefe(h.drehung.y > 0.0 and h.drehung.z < 0.0, "Waffe hängt beim Rechtsdrehen hinterher und kippt (%s)" % h.drehung)
	pruefe(rad_to_deg(h.drehung.y) <= Haltung.SCHWANKEN_MAX * 1.3, "Schwanken ist begrenzt")
	pruefe(absf(hz.drehung.y) < absf(h.drehung.y) * 0.3, "beim Zielen schwankt die Waffe kaum")
	var flick := Haltung.new()
	for i in 5:
		flick.tick(t, Vector2(40.0, -30.0), Vector3.ZERO, true, 0.0, 0.0, 0.0, 0.0)
	pruefe(rad_to_deg(flick.drehung.length()) < 15.0, "auch ein schneller Schwenk reißt die Waffe nicht weg")
	var seit := Haltung.new()
	for i in 60:
		seit.tick(t, Vector2.ZERO, Vector3(4.5, 0, 0), true, 0.0, 0.0, 0.0, 0.0)
	pruefe(seit.drehung.z < 0.0, "beim Rechtsgehen lehnt die Waffe nach rechts")
	var land := Haltung.new()
	land.landen(1.0)
	var tief := 0.0
	for i in 30:
		land.tick(t, Vector2.ZERO, Vector3.ZERO, true, 0.0, 0.0, 0.0, 0.0)
		tief = minf(tief, land.position.y)
	pruefe(tief < -0.015, "Landung lässt die Waffe einsacken (%.3f)" % tief)
	for i in 120:
		land.tick(t, Vector2.ZERO, Vector3.ZERO, true, 0.0, 0.0, 0.0, 0.0)
	pruefe(absf(land.position.y) <= Haltung.ATMEN + 0.002, "danach liegt sie wieder ruhig (%.4f)" % land.position.y)
	var rutsch := Haltung.new()
	for i in 30:
		rutsch.tick(t, Vector2.ZERO, Vector3(0, 0, -8.0), true, 0.0, 0.0, 1.0, float(i) * 0.3)
	pruefe(rad_to_deg(rutsch.drehung.z) > Haltung.RUTSCH_KIPPEN * 0.7, "beim Rutschen kippt die Waffe zur Seite")
	h.tick(0.0, Vector2(100.0, 0.0), Vector3.ZERO, true, 0.0, 0.0, 0.0, 0.0)
	pruefe(is_finite(h.drehung.y), "ein Bild ohne Zeit bleibt ohne Folgen")


## Hitstop: hält die Zeit kurz an, gibt den alten Wert zurück, lässt fremde Zeitlupe stehen.
func teste_trefferpause() -> void:
	Engine.time_scale = 1.0
	pruefe(Trefferpause.ausloesen(self), "Trefferpause startet")
	pruefe(Engine.time_scale < 0.2 and Trefferpause.laeuft(), "Welt läuft fast nicht (%.2f)" % Engine.time_scale)
	pruefe(not Trefferpause.ausloesen(self), "keine zweite Pause gleichzeitig")
	await create_timer(0.2, true, false, true).timeout
	nahe(Engine.time_scale, 1.0, "danach läuft die Zeit wieder normal")
	pruefe(not Trefferpause.laeuft(), "Trefferpause ist vorbei")
	Trefferpause._letzte_ms = -100000   # Abstand in echter Zeit; Timer laufen headless nach Bildzeit
	Engine.time_scale = 2.0
	pruefe(Trefferpause.ausloesen(self), "Trefferpause auch bei schnellerer Zeit")
	await create_timer(0.2, true, false, true).timeout
	nahe(Engine.time_scale, 2.0, "vorheriges Tempo kommt zurück")
	Trefferpause._letzte_ms = -100000
	Trefferpause.ausloesen(self)
	Engine.time_scale = 0.5   # jemand anderes stellt die Zeit um
	await create_timer(0.2, true, false, true).timeout
	nahe(Engine.time_scale, 0.5, "fremde Zeitlupe bleibt stehen")
	Trefferpause.an = false
	pruefe(not Trefferpause.ausloesen(self), "abgeschaltet: keine Pause")
	Trefferpause.an = true
	Engine.time_scale = 1.0


func teste_szene_klang(_p: WaffenDaten) -> void:
	var s := Klang.schuss()
	pruefe(s is AudioStreamRandomizer and (s as AudioStreamRandomizer).streams_count == Schussklang.VARIANTEN, "Schussklang: gebackene Varianten")
	pruefe(Klang.schuss() == s and Klang.schuss("pistole") == s, "Klang wird zwischengespeichert")
	var arten := {}
	for art in Klang.SCHUSS:
		arten[Klang.schuss(art).get_instance_id()] = true
	pruefe(arten.size() == Klang.SCHUSS.size(), "jede Waffenart klingt anders")
	for k in [Klang.klick(), Klang.treffer(), Klang.kopfschuss(), Klang.kill(), Klang.magazin_raus(), Klang.magazin_rein(), Klang.schlitten(),
			Klang.einschlag(), Klang.pumpe(), Klang.patrone()]:
		pruefe(k.data.size() > 100, "Klang hat Daten")
	teste_zombie_stimmen()
	teste_boden_und_hall()


## Soundtrack: alle Stücke gebacken, Schleifen in ganzen Takten (bleiben zusammen im Takt), Spannung aus der Lage,
## Schichten blenden der Reihe nach ein, Bus „Musik“ mit Regler.
func teste_szene_musik(_p: WaffenDaten) -> void:
	pruefe(Musikstueck.takt_proben("kampf") == 80000 and Musikstueck.takt_proben("menue") == 120000, "Takt in ganzen Proben (96 und 64 Schläge je Minute)")
	var laengste := Musikstueck.proben("ruhe")
	for name: String in Musikstueck.alle():
		var strom := Musik.laden(name) as AudioStreamWAV
		pruefe(strom != null and strom.mix_rate == Musikstueck.RATE, "Musik %s ist gebacken" % name)
		if strom == null:
			continue
		var proben := strom.data.size() / 2
		pruefe(proben == Musikstueck.proben(name), "Musik %s hat die richtige Länge (%d)" % [name, proben])
		if Musikstueck.ist_schleife(name):
			pruefe(strom.loop_mode == AudioStreamWAV.LOOP_FORWARD and strom.loop_end == proben and proben % Musikstueck.takt_proben(name) == 0,
				"%s läuft als Schleife aus ganzen Takten" % name)
		else:
			pruefe(strom.loop_mode != AudioStreamWAV.LOOP_FORWARD, "Einwurf %s läuft einmal" % name)
	for schicht: String in Musikstueck.SCHICHTEN:
		pruefe(laengste % Musikstueck.proben(schicht) == 0, "Schicht %s passt in die Ruhe-Schicht (bleibt im Takt)" % schicht)
	var herz := Musikstueck.rechnen("herz")
	var proben := PackedFloat32Array()
	var daten := herz.data
	proben.resize(daten.size() / 2)
	for i in proben.size():
		proben[i] = daten.decode_s16(i * 2) / 32767.0
	nahe(Musikstueck.effektivwert(proben, Musikstueck.HOERGRENZE), Musikstueck.ZIEL_RMS.herz, "gebackene Schicht hat die geplante Lautheit")
	var spitze := 0.0
	for v in proben:
		spitze = maxf(spitze, absf(v))
	pruefe(spitze < 0.96, "keine Übersteuerung (%.2f)" % spitze)
	pruefe(absf(proben[0] - proben[-1]) < 0.05, "Schleife ohne Sprung an der Naht")
	# Spannung aus der Lage
	pruefe(Spannung.ziel({}) == 0.0, "keine Welle, niemand jagt: Ruhe")
	var welle := Spannung.ziel({"kampf": true, "welle": 1})
	pruefe(welle > Spannung.EIN.lauern.x and welle < Spannung.AUS.ruhe.x, "Welle läuft, niemand da: Ruhe mit etwas Lauern (%.2f)" % welle)
	var suchen := Spannung.ziel({"kampf": true, "welle": 1, "suchen": 2})
	pruefe(suchen >= Spannung.EIN.lauern.y and suchen < Spannung.EIN.kampf.x, "Zombies suchen in der Nähe: Lauern (%.2f)" % suchen)
	var gefecht := Spannung.ziel({"kampf": true, "welle": 3, "jagen": 2, "kills_neu": 2})
	pruefe(gefecht >= Spannung.EIN.kampf.y and gefecht < Spannung.EIN.hetze.x, "zwei jagen, es wird geschossen: Kampf (%.2f)" % gefecht)
	var horde := Spannung.ziel({"kampf": true, "welle": 5, "jagen": 6, "nah": 2, "kills_neu": 2})
	pruefe(horde >= Spannung.EIN.hetze.y, "Horde: Hetze (%.2f)" % horde)
	pruefe(Spannung.ziel({"leben": 0.2}) > Spannung.ziel({"leben": 0.4}) and Spannung.ziel({"leben": 0.7}) == 0.0, "je knapper das Leben, desto mehr Spannung")
	pruefe(Spannung.knapp_von({"leben": 0.1}) == 1.0 and Spannung.knapp_von({"leben": 0.6}) == 0.0 and Spannung.knapp_von({"leben": 0.1, "tot": true}) == 0.0,
		"Herz rast nur bei wenig Leben, nicht im Tod")
	pruefe(Spannung.ziel({"boss": true}) >= 0.85, "Boss: hohe Spannung")
	pruefe(Spannung.ziel({"kampf": true, "welle": 9, "jagen": 3, "kills_neu": 1, "tisch": true}) <= Spannung.TISCH_DECKEL,
		"am Spieltisch bleibt die Musik ruhig")
	pruefe(Spannung.ziel({"kampf": true, "jagen": 20, "nah": 10, "harmlos": true}) < Spannung.EIN.hetze.x, "harmlose Zombies (Grube): höchstens Kampf")
	pruefe(Spannung.ziel({"kampf": true, "jagen": 8, "boss": true, "tot": true}) == 0.0, "tot: Ruhe")
	# Geisterschicht: immer ein Lauern, Stromausfall spannt an, Hetze nur beim Boss
	var grusel := Spannung.ziel({"grusel": true})
	pruefe(grusel >= Spannung.EIN.lauern.x and grusel < Spannung.AUS.ruhe.x, "Geisterschicht: Ruhe mit Lauern (%.2f)" % grusel)
	pruefe(Spannung.ziel({"grusel": true, "ausfall": true}) > grusel, "Stromausfall legt Spannung drauf")
	pruefe(Spannung.ziel({"grusel": true, "kampf": true, "welle": 9, "jagen": 8, "nah": 3, "kills_neu": 4}) < Spannung.EIN.hetze.x,
		"Geisterschicht: auch bei vielen Zombies kein Hetzen")
	pruefe(Spannung.ziel({"grusel": true, "boss": true}) >= 0.85, "Boss bleibt laut, auch im Gruselmodus")
	pruefe(Spannung.ziel({"grusel": true, "tot": true}) == 0.0, "tot: Ruhe, auch im Gruselmodus")
	var sp := Spannung.new()
	var lage := {"kampf": true, "welle": 5, "jagen": 8, "nah": 3, "leben": 0.1}
	for i in 30:
		sp.schritt(lage, 0.1)
	pruefe(sp.wert > 0.9 and sp.knapp > 0.9, "Spannung und Herz steigen schnell (%.2f nach 3 s)" % sp.wert)
	for i in 50:
		sp.schritt({}, 0.1)
	pruefe(sp.wert > 0.9 and sp.knapp < 0.3, "Höchststand hält eine Weile, das Herz beruhigt sich (%.2f)" % sp.wert)
	for i in 120:
		sp.schritt({}, 0.1)
	pruefe(sp.wert < 0.2 and sp.wert > 0.0, "dann fällt sie langsam zurück in die Ruhe (%.2f)" % sp.wert)
	for i in 30:
		sp.schritt({"kampf": true, "jagen": 8}, 0.1)
	for i in 30:
		sp.schritt({"kampf": true, "jagen": 8, "tot": true}, 0.1)
	pruefe(sp.wert < 0.05, "nach dem Tod fällt sie gleich (%.2f)" % sp.wert)
	for i in 40:
		sp.schritt({"boss": true}, 0.1)
	pruefe(sp.boss > 0.9, "Boss blendet seine Schicht ein")
	# Schichten lösen einander ab
	var ruhe := Spannung.anteile(0.0, 0.0)
	pruefe(ruhe.ruhe == 1.0 and ruhe.lauern == 0.0 and ruhe.kampf == 0.0 and ruhe.hetze == 0.0 and ruhe.boss == 0.0 and ruhe.herz == 0.0,
		"in Ruhe nur die Ruhe-Schicht")
	var lauern := Spannung.anteile(0.25, 0.0)
	pruefe(lauern.lauern == 1.0 and lauern.ruhe > 0.5 and lauern.kampf == 0.0, "Lauern: Herzschlag über der Ruhe")
	var kampf := Spannung.anteile(0.6, 0.0)
	pruefe(kampf.kampf == 1.0 and kampf.ruhe == 0.0 and kampf.lauern < 0.6 and kampf.hetze == 0.0, "Kampf: Action statt Ruhe")
	var voll := Spannung.anteile(1.0, 0.0, 1.0)
	pruefe(voll.kampf == 1.0 and voll.hetze == 1.0 and voll.ruhe == 0.0 and voll.herz == 1.0, "volle Spannung: Kampf, Hetze und rasendes Herz")
	var still := Spannung.lautstaerken(0.0, 0.0)
	pruefe(still.ruhe > -6.0 and still.kampf == Spannung.STILL and still.boss == Spannung.STILL, "stille Schichten schweigen ganz")
	var boss := Spannung.anteile(1.0, 1.0)
	pruefe(boss.boss == 1.0 and boss.hetze < 0.5, "Boss verdrängt die Hetze ein Stück")
	pruefe(Einstellungen.BUSSE.has("Musik") and Englisch.TEXTE.has(Einstellungen.BUSSE["Musik"]), "Regler „Musik“ in den Einstellungen")
	pruefe(AudioServer.get_bus_index(Musik.BUS) >= 0, "Bus „Musik“ ist angelegt")
	var tonspur := root.get_node_or_null("Tonspur") as Musik
	pruefe(tonspur != null and tonspur.schichten.stream_count == Musikstueck.SCHICHTEN.size(), "Tonspur läuft als Autoload mit allen Schichten")


## Neue Zombie-Stimmen: kein Furzen mehr (wenig Energie unter 150 Hz), alle gebackenen Laute da, Rufe begrenzt.
func teste_zombie_stimmen() -> void:
	for art in Stimme.ARTEN:
		var w := Stimme.rechnen(art, 0)
		var tief := Stimme.anteil_tief(w)
		pruefe(w.data.size() > Stimme.RATE and tief < 0.25, "Stimme %s klingt nicht nach Furz (Anteil unter 150 Hz %.2f)" % [art, tief])
		for v in Stimme.VARIANTEN:
			pruefe(Klang.datei_unter(Stimme.pfad(art, v)) != null, "gebackene Stimme %s_%d liegt bereit" % [art, v])
	pruefe(Stimme.rechnen("stoehnen", 0).data == Stimme.rechnen("stoehnen", 0).data, "Backen ist wiederholbar")
	pruefe(Stimme.rechnen("stoehnen", 0).data != Stimme.rechnen("stoehnen", 1).data, "Varianten klingen verschieden")
	pruefe(Klang.zombie_angriff() != null and Klang.zombie_tod() != null and Klang.zombie_stimme() != null, "Angriff, Tod und Stöhnen")
	Klang._rufe.clear()
	for i in Klang.STIMMEN_HOECHSTENS:
		pruefe(Klang.stimme_frei(8.0, 100.0), "Ruf %d ist frei" % i)
	pruefe(not Klang.stimme_frei(8.0, 100.5), "zu viele Rufe auf einmal: der nächste schweigt")
	pruefe(Klang.stimme_frei(8.0, 100.0 + Klang.STIMMEN_FENSTER + 0.1), "danach darf wieder einer")
	pruefe(not Klang.stimme_frei(Klang.FERN + 5.0, 100.0 + Klang.STIMMEN_FENSTER + 0.2), "ferne rufen nur, wenn es still ist")
	Klang._rufe.clear()
	pruefe(Klang.stimme_frei(Klang.FERN + 5.0, 300.0), "in der Stille ruft auch ein ferner")
	Klang._rufe.clear()
	for art in Atmo.ARTEN:
		pruefe(Klang.atmo(art) != null, "Geräusch der Ferne %s liegt bereit" % art)
	var grund := Klang.atmo("grundton") as AudioStreamWAV
	pruefe(grund != null and grund.loop_mode == AudioStreamWAV.LOOP_FORWARD, "Grundton läuft als Schleife")


## Schritte je Boden und Hall je Raum.
func teste_boden_und_hall() -> void:
	pruefe(Boden.aus_plan("fliesen") == "fliesen" and Boden.aus_plan("werk") == "beton" and Boden.aus_plan("nass") == "nass", "Boden aus dem Plan")
	for art in Boden.ARTEN:
		for i in 6:
			pruefe(Boden.schritt(art) != null, "Schritt auf %s" % art)
	pruefe(Boden.schritt("metall") is AudioStreamSynchronized, "Metall: Schuh und Blech zusammen")
	pruefe(Boden.schritt("beton") is AudioStreamWAV, "Beton: nur der Schuh")
	for s in ["pfuetze", "feucht", "fliesen", "metall"]:
		pruefe(Boden.schicht_klang(s, 0).data.size() > 1000, "Bodenschicht %s" % s)
	var blech := MeshInstance3D.new()
	blech.mesh = BoxMesh.new()
	blech.material_override = Stoffe.metall(Color(0.4, 0.4, 0.4), 0.5, 0.75)
	pruefe(Boden.metallisch(blech), "Blech zählt als Metall")
	blech.material_override = Stoffe.nasser_boden()
	pruefe(not Boden.metallisch(blech), "nasser Beton nicht")
	blech.free()
	var raeume := BunkerPlan.RAEUME
	var gang: Dictionary = raeume.filter(func(r): return r.name == "stollen_west")[0]
	var reaktor: Dictionary = raeume.filter(func(r): return r.name == "reaktor")[0]
	var lazarett: Dictionary = raeume.filter(func(r): return r.name == "lazarett")[0]
	var brecher: Dictionary = raeume.filter(func(r): return r.name == "brecherhalle")[0]
	var stimmlabor: Dictionary = raeume.filter(func(r): return r.name == "stimmlabor")[0]
	var h_gang := Klangregie.hall_fuer(gang)
	var h_reaktor := Klangregie.hall_fuer(reaktor)
	pruefe(h_reaktor.room_size > h_gang.room_size + 0.3, "Reaktorhalle hallt viel weiter als ein Gang")
	pruefe(h_reaktor.predelay_msec > h_gang.predelay_msec, "große Halle: späteres erstes Echo")
	pruefe(h_gang.predelay_feedback > h_reaktor.predelay_feedback, "Gang flattert")
	pruefe(Klangregie.hall_fuer(lazarett).damping < Klangregie.hall_fuer(brecher).damping, "Fliesen im Lazarett werfen mehr zurück als der Beton der Brecherhalle")
	var h_still := Klangregie.hall_fuer(stimmlabor)
	pruefe(stimmlabor.get("schalltot", false) and h_still.wet == 0.0 and h_still.room_size < 0.1 and h_still.damping == 1.0, "das Stimmlabor ist schalltot: kein Hall")
	pruefe(Klangregie.schuss_hall_fuer(stimmlabor).wet < 0.05 and Klangregie.schuss_hall_fuer(brecher).wet > 0.3, "auch Schüsse verhallen dort nicht")
	pruefe(Boden.aus_plan("klinker") == Boden.aus_plan("fliesen") and Boden.aus_plan("ziegel") == Boden.aus_plan("werk"), "Schritte: Klinker klingt wie Fliesen, Ziegelpflaster wie Beton")
	var mitte: Vector2 = (reaktor.rechteck as Rect2).get_center()
	pruefe(Klangregie.raum_bei(raeume, Vector3(mitte.x, 1.0, mitte.y)).name == "reaktor", "Raum am Ort")
	pruefe(Klangregie.raum_bei(raeume, Vector3(999, 0, 999)).is_empty(), "außerhalb: kein Raum")
	Klang.raum_hall()
	var hall := Klang.raum_effekt()
	hall.room_size = 0.95
	Klang.raum_hall()
	nahe(Klang.raum_effekt().room_size, 0.7, "Grube und Schießstand bekommen wieder den Grundhall")


## Geometrie der Kristallgrube (BunkerPlan.krater_*, steg_*, gleis_punkte): Krater, Steg und Gleis der Grubenbahn.
func teste_kristallgrube() -> void:
	var mitte := BunkerPlan.krater_mitte()
	var radius := BunkerPlan.krater_radius()
	var raum: Rect2 = BunkerPlan.raum("krater").rechteck
	pruefe(raum.get_center().distance_to(Vector2(mitte.x, mitte.z)) < 0.01 and absf(raum.size.x - 2.0 * radius) < 0.01, "der Raum „krater“ ist das Quadrat um den Krater")
	nahe(BunkerPlan.krater_punkt(0.0, radius).x, mitte.x - radius, "Winkel 0 liegt im Westen (Zugang vom Stimmlabor)")
	nahe(BunkerPlan.krater_punkt(90.0, radius).z, mitte.z + radius, "Winkel 90 liegt im Süden")
	nahe(BunkerPlan.steg_hoehe(0.0), 0.0, "am Zugang liegt das Podest auf Höhe der Etage")
	nahe(BunkerPlan.steg_hoehe(BunkerPlan.STEG_UNTEN), -BunkerPlan.KRATER_TIEFE, "der Steg kommt am Grund an")
	var vorher := 0.0
	for w in range(0, 345, 15):
		var h := BunkerPlan.steg_hoehe(float(w))
		pruefe(h <= vorher + 0.001, "der Steg führt nur abwärts (bei %d°)" % w)
		pruefe(vorher - h < 1.0, "… und nie steiler als eine Rampe (bei %d°: %.2f m auf 15°)" % [w, vorher - h])
		vorher = h
	var innen := BunkerPlan.steg_punkt(120.0, 0.0)
	var aussen := BunkerPlan.steg_punkt(120.0, 1.0)
	nahe(innen.distance_to(aussen), BunkerPlan.STEG_BREITE, "Breite des Stegs")
	nahe(Vector2(aussen.x - mitte.x, aussen.z - mitte.z).length(), radius, "die Außenkante liegt an der Kraterwand")
	pruefe(BunkerPlan.etage_von(-BunkerPlan.KRATER_TIEFE) == 0 and BunkerPlan.bereich_von(mitte + Vector3(0, -BunkerPlan.KRATER_TIEFE, 0)) == BunkerPlan.KRATER,
		"auch der Grund des Kraters gehört zur unteren Etage und zum Bereich Krater")
	pruefe(BunkerPlan.INSEL_RADIUS < radius - BunkerPlan.STEG_BREITE - 3.0, "zwischen Förderinsel und Steg bleibt Luft")
	# Gleis: geschlossener Ring durch alle Stollen, immer in einem Raum der unteren Etage, nie im Krater
	var gleis := BunkerPlan.gleis_punkte()
	pruefe(gleis.size() > 40, "das Gleis hat runde Ecken (%d Punkte)" % gleis.size())
	var durch := {}
	var laenge := 0.0
	for i in gleis.size():
		var p := gleis[i]
		var q := gleis[(i + 1) % gleis.size()]
		laenge += p.distance_to(q)
		for t: float in [0.0, 0.5]:
			var b := BunkerPlan.bereich_nahe(p.lerp(q, t) + Vector3(0, 0.5, 0), 1.0)
			pruefe(b >= 0 and b != BunkerPlan.KRATER, "Gleis bei %s liegt in einer Station oder einem Stollen (%d)" % [p.lerp(q, t), b])
			durch[b] = true
	for b: int in [BunkerPlan.EINGANG, BunkerPlan.BRECHER, BunkerPlan.STIMMLABOR, BunkerPlan.LAZARETT, BunkerPlan.REAKTOR, BunkerPlan.TURBINE, BunkerPlan.KAUE]:
		pruefe(durch.has(b), "die Grubenbahn fährt durch: %s" % BunkerPlan.NAMEN[b])
	pruefe(laenge > 200.0, "ein Rundweg von über 200 m (%.0f m)" % laenge)
	# jede Station hat ihre eigene Hülle: kein Boden und kein Stil kommt im Ring zweimal vor
	var boeden := {}
	for name: String in ["eingang", "lokschuppen", "brecherhalle", "stimmlabor", "lazarett", "reaktor", "turbinenhalle", "kaue"]:
		var r := BunkerPlan.raum(name)
		pruefe(not r.is_empty(), "Station %s steht im Plan" % name)
		boeden[String(r.get("boden", ""))] = true
	pruefe(boeden.size() >= 5, "die Stationen haben verschiedene Böden (%s)" % [boeden.keys()])
	for e in BunkerPlan.EINSTIEGE:
		if e.bereich == BunkerPlan.KRATER:
			var o: Vector3 = e.ort
			pruefe(Vector2(o.x - mitte.x, o.z - mitte.z).length() <= radius + 0.01 and o.y <= 0.01, "Felsspalt im Krater liegt an der Wand (%s)" % o)


## Grubenbahn und Seilbahn ohne Szene: Fahrwerte, Gleisnetz mit Weiche und Prellbock, Seilverlauf, Klänge (fahrzeuge/).
func teste_fahrzeuge() -> void:
	var dt := 1.0 / 60.0
	# Fahrhebel und Tempo
	var voll := Bahnwerte.RASTEN
	pruefe(voll == 4 and Bahnwerte.STUFEN.size() == voll + 1 and Bahnwerte.STUFEN_NAMEN.size() == voll + 1, "vier Fahrstufen je Richtung")
	nahe(Bahnwerte.zieltempo(voll, false), Bahnwerte.TEMPO_HAND, "volle Fahrt der Handdraisine")
	nahe(Bahnwerte.zieltempo(-1, true), -Bahnwerte.TEMPO_AKKU * 0.25, "Schrittfahrt zurück mit Akku")
	nahe(Bahnwerte.zieltempo(2, true), Bahnwerte.TEMPO_AKKU * 0.5, "halbe Fahrt")
	nahe(Bahnwerte.zieltempo(0, true), 0.0, "Raste 0 heißt Halt")
	nahe(Bahnwerte.zieltempo(9, false), Bahnwerte.TEMPO_HAND, "mehr Rasten als vier gibt es nicht")
	var stufen_steigen := true
	for i in range(1, voll + 1):
		stufen_steigen = stufen_steigen and Bahnwerte.zieltempo(i, true) > Bahnwerte.zieltempo(i - 1, true)
	pruefe(stufen_steigen, "jede Fahrstufe ist schneller als die davor")
	pruefe(Bahnwerte.stufe_name(-2) == "Halbe Fahrt" and Bahnwerte.stufe_name(0) == "Halt", "Namen der Fahrstufen (ohne Richtung)")
	# Zahnstange: langsamer, rollt nie von selbst
	nahe(Bahnwerte.tempo_neu(Bahnwerte.ZAHN_TEMPO, voll, true, true, 0.1, 1.0, true), Bahnwerte.ZAHN_TEMPO, "auf der Zahnstange hält sie ihr Zahnradtempo")
	pruefe(Bahnwerte.tempo_neu(8.0, voll, true, true, 0.1, 1.0, true) < 8.0, "wer schnell auf die Zahnstange fährt, wird abgebremst")
	pruefe(Bahnwerte.zahn_tempo(false) < Bahnwerte.zahn_tempo(true) and Bahnwerte.zahn_tempo(true) < Bahnwerte.TEMPO_HAND, "mit der Wippe geht es noch langsamer hinauf")
	nahe(Bahnwerte.tempo_neu(2.0, voll, false, false, 0.1, 1.0, true), 2.0 - Bahnwerte.BREMSE * 0.1, "ohne Antrieb hält das Zahnrad sie fest (bremst statt auszurollen)")
	pruefe(Bahnwerte.TEMPO_AKKU > Bahnwerte.TEMPO_HAND * 1.5, "der Akkuantrieb ist deutlich schneller als die Wippe")
	var v := 0.0
	for i in 600:
		v = Bahnwerte.tempo_neu(v, voll, false, true, dt)
	nahe(v, Bahnwerte.TEMPO_HAND, "nach zehn Sekunden fährt die Draisine ihre Höchstfahrt")
	var aus := v
	for i in 60:
		aus = Bahnwerte.tempo_neu(aus, voll, false, false, dt)
	pruefe(absf(aus - (v - Bahnwerte.ROLLEN)) < 0.01, "pumpt niemand, rollt sie langsam aus (%.2f)" % aus)
	pruefe(Bahnwerte.tempo_neu(4.0, 0, false, true, 0.1) < Bahnwerte.tempo_neu(4.0, voll, false, false, 0.1), "Hebel auf Halt bremst stärker als Ausrollen")
	nahe(Bahnwerte.tempo_neu(4.0, -voll, true, true, 0.1), 4.0 - Bahnwerte.BREMSE * 0.1, "Gegenhebel bremst erst, bevor es rückwärts geht")
	nahe(Bahnwerte.tempo_neu(0.0, -voll, true, true, 0.1), -Bahnwerte.ANZUG_AKKU * 0.1, "… und zieht dann rückwärts an")
	pruefe(Bahnwerte.laerm(0.1, false) == 0.0 and is_equal_approx(Bahnwerte.laerm(Bahnwerte.TEMPO_HAND, false), Bahnwerte.LAERM_HAND),
		"die stehende Bahn ist still, bei voller Fahrt hört man die Draisine am weitesten")
	pruefe(Bahnwerte.laerm(Bahnwerte.TEMPO_AKKU, true) < Bahnwerte.laerm(Bahnwerte.TEMPO_HAND, false), "mit Akku ist sie leiser, obwohl sie schneller fährt")
	# Rammen
	var ohne := Bahnwerte.rammen(4.0, false, false)
	var mit := Bahnwerte.rammen(4.0, true, false)
	pruefe(float(mit.schaden) > float(ohne.schaden) * 2.0, "der Schienenräumer trifft viel härter (%d gegen %d)" % [mit.schaden, ohne.schaden])
	pruefe(float(mit.faktor) > 0.9 and float(ohne.faktor) < 0.5 and not mit.halt and not ohne.halt, "ohne Räumer kostet jeder Treffer mehr als die halbe Fahrt")
	pruefe(Bahnwerte.rammen(8.0, true, true).halt and float(Bahnwerte.rammen(8.0, true, true).schaden) > 500.0, "ein Boss hält die Bahn auf, nimmt aber Schaden")
	var schritt := Bahnwerte.rammen(0.5, false, false)
	pruefe(schritt.halt and float(schritt.schaden) == 0.0, "in Schrittfahrt rammt sie nicht, sie bleibt stehen")
	pruefe(not Bahnwerte.rammen(0.5, true, false).halt, "… mit Räumer schiebt sie beiseite")
	pruefe(Bahnwerte.spieler_schaden(0.5) == 0.0 and Bahnwerte.spieler_schaden(100.0) == Bahnwerte.SPIELER_SCHADEN_MAX, "Mitspieler stößt sie nur an (höchstens %d)" % int(Bahnwerte.SPIELER_SCHADEN_MAX))
	# Bordgeschütz
	var salve := ceili(1.0 / Bahnwerte.GESCHUETZ_HITZE)
	pruefe(salve >= 20 and salve <= 45, "das Bordgeschütz hält eine Salve von %d Schuss, dann ist es heiß" % salve)
	nahe(Bahnwerte.hitze_neu(0.8, 0.1, 1.0), 0.8, "im Feuer kühlt es nicht")
	nahe(Bahnwerte.hitze_neu(0.8, 1.0, 1.0), 0.8 - Bahnwerte.GESCHUETZ_KUEHLEN, "in der Feuerpause kühlt es ab")
	# Ausbau
	pruefe(Bahnwerte.preis("akku") == 2500 and Bahnwerte.preis("akku", 0.2) == 2000 and Bahnwerte.preis("gibtsnicht") == 0, "Preise mit und ohne Nachlass")
	for kennung: String in Bahnwerte.REIHENFOLGE:
		pruefe(Bahnwerte.AUSBAU.has(kennung) and Lokwerkstatt.TEILE.has(kennung), "Ausbau %s hat Werte und einen Platz in der Werkstatt" % kennung)
	pruefe(Bahnwerte.REIHENFOLGE.size() == Bahnwerte.AUSBAU.size(), "jeder Ausbau steht in der Reihenfolge")
	# Gleisnetz: Ring und Werkstattgleis
	var netz := Bahnnetz.kristallgrube()
	var ring := Bahnnetz.RING
	pruefe(netz.laenge > 200.0, "der Ring ist über 200 m lang (%.0f m)" % netz.laenge)
	var w := netz.weiter(ring, netz.laenge - 1.0, 3.0)
	pruefe(int(w.gleis) == ring and absf(float(w.s) - 2.0) < 0.001 and not w.ende, "der Ring schließt sich (vorwärts über den Anfang)")
	w = netz.weiter(ring, 1.0, -3.0)
	pruefe(absf(float(w.s) - (netz.laenge - 2.0)) < 0.001, "… und rückwärts")
	var gleis := netz.abzweig("werkstatt")
	pruefe(gleis == 1 and netz.abzweig("nirgends") == -1, "das Werkstattgleis ist Gleis 1")
	var a: Dictionary = netz.abzweige[gleis - 1]
	var spitze: float = a.s
	nahe(a.laenge, BunkerPlan.WERKSTATTGLEIS, "Länge des Werkstattgleises")
	pruefe(netz.punkt(gleis, 0.0).distance_to(netz.punkt(ring, spitze)) < 0.05, "die Weichenspitze liegt auf dem Ring")
	w = netz.weiter(ring, spitze + 2.0, -5.0)
	pruefe(int(w.gleis) == ring and absf(float(w.s) - (spitze - 3.0)) < 0.001, "Weiche auf Ring: rückwärts über die Weiche bleibt man auf dem Ring")
	netz.stellen(gleis, true)
	pruefe(netz.gestellt(gleis), "die Weiche lässt sich stellen")
	w = netz.weiter(ring, spitze + 2.0, -5.0)
	pruefe(int(w.gleis) == gleis and absf(float(w.s) - 3.0) < 0.001 and not w.ende, "Weiche auf Abzweig: rückwärts fährt man ins Werkstattgleis")
	w = netz.weiter(ring, spitze - 2.0, 5.0)
	pruefe(int(w.gleis) == ring and absf(float(w.s) - (spitze + 3.0)) < 0.001, "vorwärts über die gestellte Weiche bleibt man auf dem Ring")
	w = netz.weiter(gleis, 3.0, 5.0)
	pruefe(int(w.gleis) == ring and absf(float(w.s) - (spitze + 2.0)) < 0.001, "„vor“ führt aus dem Werkstattgleis zurück auf den Ring")
	w = netz.weiter(gleis, 3.0, -100.0)
	pruefe(w.ende and absf(float(w.s) - float(a.laenge)) < 0.001, "am Gleisende ist Schluss (Prellbock)")
	nahe(netz.weg_zur_weiche(gleis, 4.0, gleis), 4.0, "Weg zur Weiche vom Werkstattgleis")
	pruefe(absf(netz.weg_zur_weiche(ring, spitze + 3.0, gleis) - 3.0) < 0.001 and absf(netz.weg_zur_weiche(ring, spitze - 3.0, gleis) - 3.0) < 0.001, "… und vom Ring, von beiden Seiten")
	nahe(netz.ringweg(10.0, 5.0, -1.0), 5.0, "Weg auf dem Ring rückwärts")
	nahe(netz.ringweg(10.0, 5.0, 1.0), netz.laenge - 5.0, "… vorwärts einmal fast herum")
	var nah := netz.ring_naechster(netz.punkt(ring, 50.0) + Vector3(0, 2.0, 0))
	pruefe(absf(float(nah.s) - 50.0) < 0.2 and float(nah.abstand) < 0.05, "nächster Ort auf dem Ring (%.1f)" % nah.s)
	var lage := netz.lage(ring, 10.0, Grubenbahn.ACHSE)
	pruefe(lage.basis.z.dot((netz.punkt(ring, 11.0) - netz.punkt(ring, 9.0)).normalized()) > 0.99, "die Bahn zeigt mit +z in Fahrtrichtung")
	pruefe(netz.lage(gleis, 8.0, Grubenbahn.ACHSE).basis.z.dot(Vector3(0, 0, 1)) > 0.99, "im Werkstattgleis zeigt „vor“ zur Weiche zurück (Süden)")
	var schuppen: Rect2 = BunkerPlan.raum("lokschuppen").rechteck
	for u in range(1, 15):
		var p := netz.punkt(gleis, float(u))
		pruefe(schuppen.grow(-1.5).has_point(Vector2(p.x, p.z)), "das Werkstattgleis liegt im Lokschuppen (bei %d m)" % u)
	var halt := Lokschuppen.WEICHE_Z - Lokschuppen.KRAN_Z
	pruefe(float(netz.ring_naechster(netz.punkt(gleis, halt - Grubenbahn.HALB_PFLUG)).abstand) > 2.7, "unter dem Kran steht die Bahn frei vom Ring")
	pruefe(halt + 1.0 + Grubenbahn.HALB_PFLUG < float(a.laenge) - 0.4, "auch fürs Bordgeschütz (Bahn 1 m weiter hinten) reicht das Gleis")
	# Gleis zur Zeche: Weiche in der Brecherhalle, Zahnradrampe hinauf, Prellbock in der Hängebank
	var zeche := netz.abzweig("zeche")
	pruefe(zeche == 2, "das Gleis zur Zeche ist Gleis 2")
	var za: Dictionary = netz.abzweige[zeche - 1]
	pruefe(int(za.sinn) == 1 and netz.punkt(zeche, 0.0).distance_to(netz.punkt(ring, float(za.s))) < 0.05, "es zweigt vorwärts vom Ring ab, die Spitze liegt auf dem Ring")
	pruefe(BunkerPlan.bereich_von(netz.punkt(zeche, 0.0) + Vector3(0, 0.5, 0)) == BunkerPlan.BRECHER, "die Weiche liegt in der Brecherhalle")
	var ende := netz.punkt(zeche, float(za.laenge))
	pruefe(absf(ende.y - BunkerPlan.ETAGE_HOEHE) < 0.01 and BunkerPlan.bereich_von(ende + Vector3(0, 0.5, 0)) == BunkerPlan.HAENGEBANK, "es endet oben in der Hängebank (%s)" % ende)
	netz.stellen(zeche, true)
	w = netz.weiter(ring, float(za.s) - 2.0, 5.0)
	pruefe(int(w.gleis) == zeche and absf(float(w.s) - 3.0) < 0.01, "Weiche gestellt: vorwärts geht es zur Zeche")
	w = netz.weiter(zeche, 3.0, -5.0)
	pruefe(int(w.gleis) == ring and absf(float(w.s) - (float(za.s) - 2.0)) < 0.01, "rückwärts zurück auf den Ring")
	netz.stellen(zeche, false)
	var zahn: Vector2 = za.zahn
	pruefe(zahn.x > 10.0 and zahn.y > zahn.x + 25.0, "auf der Rampe liegt eine Zahnstange (%.1f bis %.1f m)" % [zahn.x, zahn.y])
	pruefe(not netz.zahnstange(zeche, zahn.x - 1.0) and netz.zahnstange(zeche, (zahn.x + zahn.y) / 2.0) and not netz.zahnstange(ring, 10.0), "nur dort greift das Zahnrad")
	pruefe(netz.punkt(zeche, zahn.x).y < 0.3 and netz.punkt(zeche, zahn.y).y > BunkerPlan.ETAGE_HOEHE - 0.3, "die Zahnstange reicht über die ganze Steigung")
	var schraeg := netz.lage(zeche, (zahn.x + zahn.y) / 2.0, Grubenbahn.ACHSE)
	pruefe(schraeg.basis.z.y > 0.3 and absf(schraeg.basis.x.y) < 0.001 and schraeg.basis.y.y > 0.85, "auf der Rampe neigt sich die Bahn mit dem Gleis, quer bleibt sie waagrecht")
	# Rampenboden: steigt stetig, ohne Knick unten und oben
	var fuss := BunkerPlan.RAMPE_UNTEN_ROH * BunkerPlan.SKALA
	var kopf := BunkerPlan.RAMPE_OBEN_ROH * BunkerPlan.SKALA
	nahe(BunkerPlan.rampe_y(fuss), 0.0, "Rampe unten auf dem Boden der Grube")
	nahe(BunkerPlan.rampe_y(kopf), BunkerPlan.ETAGE_HOEHE, "… oben auf dem Boden der Zeche")
	var stetig := true
	var steilste := 0.0
	var z := fuss
	while z > kopf:
		var d := BunkerPlan.rampe_y(z - 0.1) - BunkerPlan.rampe_y(z)
		stetig = stetig and d >= 0.0
		steilste = maxf(steilste, d / 0.1)
		z -= 0.1
	pruefe(stetig and absf(steilste - BunkerPlan.rampe_steigung()) < 0.02, "die Rampe steigt stetig, höchstens %.0f %%" % (steilste * 100.0))
	pruefe(rad_to_deg(atan(steilste)) < 30.0, "flach genug für Spieler und Zombies (%.0f°, Navigation bis 40°)" % rad_to_deg(atan(steilste)))
	pruefe((BunkerPlan.rampe_y(fuss - 0.1) - BunkerPlan.rampe_y(fuss)) / 0.1 < 0.05, "unten rundet sie aus")
	# Seilbahn: Seilverlauf
	var n := Vector3(0, 0, -14)
	var insel := Vector3(0, -1.2, 0)
	var s := Vector3(0, 0, 14)
	nahe(Seilbahn.seil(n, insel, s, 0.0).y, Seilbahn.SEIL_RAND, "Seilhöhe am Nordmast")
	nahe(Seilbahn.seil(n, insel, s, 14.0).y, -1.2 + Seilbahn.SEIL_INSEL, "Seilhöhe am Inselmast")
	nahe(Seilbahn.seil(n, insel, s, 28.0).y, Seilbahn.SEIL_RAND, "Seilhöhe am Südmast")
	nahe(Seilbahn.seil(n, insel, s, 7.0).y, (Seilbahn.SEIL_RAND - 1.2 + Seilbahn.SEIL_INSEL) / 2.0 - Seilbahn.DURCHHANG, "in der Mitte hängt das Seil durch")
	nahe(Seilbahn.seil(n, insel, s, 21.0).z, 7.0, "Weg auf dem Seil ist waagrecht gemessen")
	nahe(Seilbahn.seil(n, insel, s, 3.0).x, Seilbahn.SEIL_X, "die Gondel hängt am östlichen Seil")
	# Klänge: alle gebacken, Schleifen laufen rund
	for art: String in Bahnklang.ARTEN:
		var strom := Klang.bahn(art) as AudioStreamWAV
		pruefe(FileAccess.file_exists(Bahnklang.pfad(art)) or ResourceLoader.exists(Bahnklang.pfad(art)), "Bahnklang %s ist gebacken" % art)
		pruefe(strom != null and absf(strom.get_length() - float(Bahnklang.ARTEN[art])) < 0.05, "Bahnklang %s hat seine Länge" % art)
		pruefe(strom != null and (strom.loop_mode == AudioStreamWAV.LOOP_FORWARD) == (art in Bahnklang.SCHLEIFEN), "Bahnklang %s: Schleife nur, wo sie hingehört" % art)


## Raum-Graph des Bunkers (BunkerPlan.NACHBARN, abstand): Grundlage für den Raumschlaf.
func teste_raumgraph() -> void:
	var n := BunkerPlan.NACHBARN
	pruefe(n.size() == BunkerPlan.NAMEN.size(), "jeder Bereich hat einen Eintrag im Raum-Graph")
	pruefe(n[BunkerPlan.EINGANG] == [BunkerPlan.BRECHER, BunkerPlan.KAUE, BunkerPlan.WERKSTATT, BunkerPlan.HAENGEBANK, BunkerPlan.KRATER],
		"Schachthalle grenzt an Brecherhalle, Kaue, Rüstkammer, (Förderkorb) Hängebank und über den Balkon an den Krater (%s)" % [n[BunkerPlan.EINGANG]])
	for s in BunkerPlan.SCHOTTE:
		pruefe(BunkerPlan.abstand(s.von, s.nach) == 1, "Schott %s – %s verbindet Nachbarn" % [BunkerPlan.NAMEN[s.von], BunkerPlan.NAMEN[s.nach]])
	for a in BunkerPlan.NAMEN.size():
		pruefe(BunkerPlan.abstand(a, a) == 0, "%s ist von sich selbst 0 Schritte weg" % BunkerPlan.NAMEN[a])
		pruefe(BunkerPlan.abstand(BunkerPlan.EINGANG, a) < 99, "%s ist von der Schachthalle aus erreichbar" % BunkerPlan.NAMEN[a])
		for b in BunkerPlan.NAMEN.size():
			pruefe(BunkerPlan.abstand(a, b) == BunkerPlan.abstand(b, a), "Abstand %s – %s gilt in beide Richtungen" % [BunkerPlan.NAMEN[a], BunkerPlan.NAMEN[b]])
	pruefe(BunkerPlan.abstand(BunkerPlan.EINGANG, BunkerPlan.EMPFANG) == 2, "Chefetage: zwei Fahrten mit dem Korb")
	pruefe(BunkerPlan.abstand(BunkerPlan.LAZARETT, BunkerPlan.REAKTOR) == 1, "Lazarett und Kristallreaktor sind Nachbarn (Schott und Kammer K)")
	pruefe(BunkerPlan.abstand(BunkerPlan.EINGANG, BunkerPlan.REAKTOR) == 2, "Kristallreaktor: über den Krater hinweg zwei Schritte von der Schachthalle")
	pruefe(BunkerPlan.abstand(BunkerPlan.EINGANG, BunkerPlan.STOLLEN) == 4 and BunkerPlan.NACHBARN[BunkerPlan.STOLLEN] == [BunkerPlan.LAZARETT], "der Alte Stollen liegt am weitesten weg, nur hinter dem Lazarett")
	for b: int in [BunkerPlan.EINGANG, BunkerPlan.KAUE, BunkerPlan.STIMMLABOR, BunkerPlan.REAKTOR]:
		pruefe(BunkerPlan.abstand(b, BunkerPlan.KRATER) == 1, "%s sieht in den Krater" % BunkerPlan.NAMEN[b])
	var lager: Rect2 = BunkerPlan.raum("brecherhalle").rechteck
	var in_der_wand := Vector3(lager.position.x - BunkerPlan.WAND / 2.0, 0.5, lager.get_center().y)
	pruefe(BunkerPlan.bereich_von(in_der_wand) < 0 and BunkerPlan.bereich_nahe(in_der_wand) == BunkerPlan.BRECHER, "in der Wand gilt der nächste Raum")
	pruefe(BunkerPlan.bereich_nahe(Vector3(500, 0, 500)) < 0, "weit draußen: kein Bereich")
	for b in BunkerPlan.NAMEN.size():
		var y := BunkerPlan.etage_des_bereichs(b) * BunkerPlan.ETAGE_HOEHE + 1.0
		pruefe(Bunker.bereich_der_ebene(Bunker.ebene_von(b) | Beleuchtung.ALLGEMEIN, y) == b, "Render-Ebene und Höhe nennen %s" % BunkerPlan.NAMEN[b])
	pruefe(Bunker.bereich_der_ebene(Bunker.ebene_von(0) | Bunker.ebene_von(1), 1.0) < 0, "zwei Ebenen: kein eindeutiger Bereich")
	# Durchblicke: in jeder Öffnung zwischen zwei Nachbarn einer, klein wie eine Tür bzw. der Schacht
	var paare := {}
	for d in BunkerPlan.durchblicke():
		var k: AABB = d.kasten
		pruefe(BunkerPlan.abstand(d.a, d.b) == 1, "Durchblick %s – %s verbindet Nachbarn" % [BunkerPlan.NAMEN[d.a], BunkerPlan.NAMEN[d.b]])
		pruefe(k.size.x > 0.5 and k.size.z > 0.5 and maxf(k.size.x, k.size.z) <= (14.0 if d.a in [BunkerPlan.HAENGEBANK,BunkerPlan.LOHNHALLE] and d.b in [BunkerPlan.HAENGEBANK,BunkerPlan.LOHNHALLE] else 8.0) and k.size.y <= 12.0,
			"Durchblick %s – %s ist so groß wie eine Öffnung (%s)" % [BunkerPlan.NAMEN[d.a], BunkerPlan.NAMEN[d.b], k.size])
		paare[mini(d.a, d.b) * 100 + maxi(d.a, d.b)] = true
	for a: int in BunkerPlan.NACHBARN:
		for b: int in BunkerPlan.NACHBARN[a]:
			pruefe(paare.has(mini(a, b) * 100 + maxi(a, b)), "zwischen %s und %s gibt es einen Durchblick" % [BunkerPlan.NAMEN[a], BunkerPlan.NAMEN[b]])


## Werkstoffe (maps/baukasten/stoffe.gd): Alle Bilder liegen vor, Aufstellungen gleicher Art teilen sie sich, und getönt
## bleibt die mittlere Helligkeit beim Grundton (die Belichtung der Räume hängt daran).
func teste_stoffe() -> void:
	for name: String in Stoffe.SCAN:
		for karte in ["farbe", "normal", "arh"]:
			pruefe(ResourceLoader.exists("%s%s_%s.webp" % [Stoffe.ORDNER, name, karte]), "Werkstoff %s hat die Karte %s" % [name, karte])
	for art: String in Stoffe.ABNUTZEN:
		pruefe(Stoffe.SCAN.has(Stoffe.ABNUTZEN[art].bild), "Abnutzung %s zeichnet aus einem vorhandenen Werkstoff" % art)
	var a := Stoffe.beton(Color(0.31, 0.32, 0.33))
	var b := Stoffe.beton(Color(0.41, 0.32, 0.33))
	pruefe(a != b and a.get_shader_parameter("normal_bild") == b.get_shader_parameter("normal_bild"), "zwei Betonfarben teilen sich die Normalenkarte")
	pruefe(a == Stoffe.beton(Color(0.31, 0.32, 0.33)), "gleicher Beton ist dasselbe Material")
	for ton in [Color(0.2, 0.25, 0.17), Color(0.78, 0.4, 0.08)]:
		for paar: Array in [["paneel", Stoffe.paneel(ton)], ["schalbeton", Stoffe.schalbeton(ton)], ["hallenboden", Stoffe.hallenboden(ton)],
				["fliesen", Stoffe.fliesen(ton)], ["riffel", Stoffe.riffelblech(ton)], ["terrazzo", Stoffe.terrazzo(ton)]]:
			var mittel: Vector3 = Stoffe.SCAN[paar[0]][0]
			var ist := Stoffe._hell(mittel * ((paar[1] as ShaderMaterial).get_shader_parameter("toenung") as Vector3))
			var soll := Stoffe._hell(Stoffe._linear(ton))
			pruefe(absf(ist - soll) < soll * 0.02, "%s %s: bleibt im Mittel so hell wie der Grundton" % [paar[0], ton])
	pruefe(Stoffe.ist_metall(Stoffe.metall(Color.GRAY)) and Stoffe.ist_metall(Stoffe.riffelblech(Color.GRAY)) and not Stoffe.ist_metall(Stoffe.farbe(Color.GRAY)),
		"Metall und Riffelblech zählen als Metall, Farbe nicht")


## Felshaut und Spuren sind nur Bild: Der Fels darf niemandem im Weg stehen und keine Tür zuwachsen, Abziehbilder
## hängen nicht in Durchgängen. Geprüft in beiden Grundrissen, danach gilt wieder der Bunker.
func teste_fels_und_spuren() -> void:
	for kolonie in [true, false]:
		BunkerPlan.plan_setzen(kolonie)
		var wo := "Kolonie" if kolonie else "Bunker"
		var hallen := 0
		var vor := 0.0
		var zu := 0
		var hoehen := 0
		var schuesse := 0
		var auf_fels := 0
		var daneben := 0
		for i in BunkerPlan.RAEUME.size():
			var raum: Dictionary = BunkerPlan.RAEUME[i]
			if not Felshaut.hat(raum):
				continue
			var haut := Felshaut.bauen(i, null, 1, [] as Array[AABB])
			if haut == null:
				continue
			hallen += 1
			hoehen += int(not is_equal_approx(haut.position.y, raum.y))
			var r: Rect2 = raum.rechteck
			var netz: Array = haut.mesh.surface_get_arrays(0)
			var punkte: PackedVector3Array = netz[Mesh.ARRAY_VERTEX]
			for k in punkte.size():
				punkte[k] += haut.position
			for p in punkte:
				var hoch := p.y - float(raum.y)
				if hoch < Felshaut.GREIFHOEHE - 0.3:
					vor = maxf(vor, minf(minf(p.x - r.position.x, r.end.x - p.x), minf(p.z - r.position.y, r.end.y - p.z)))
			var ecken: PackedInt32Array = netz[Mesh.ARRAY_INDEX]
			for seite in BunkerPlan.seiten(r):
				var quer: bool = seite.seite in ["w", "o"]
				for t in BunkerPlan.durchgaenge(i, seite):
					var mitte := BunkerPlan.punkt(seite, (float(t.von) + float(t.bis)) / 2.0, float(raum.y))
					var frei := minf(t.hoehe, 5.0) - Felshaut.ZELLE   # darüber darf das Gewölbe der Decke hängen
					for e in range(0, ecken.size(), 3):
						var m := (punkte[ecken[e]] + punkte[ecken[e + 1]] + punkte[ecken[e + 2]]) / 3.0
						var ab := (m - mitte).abs()
						if (ab.x if quer else ab.z) < 0.3 and (ab.z if quer else ab.x) < (float(t.bis) - float(t.von)) / 2.0 - Felshaut.ZELLE \
								and ab.y < frei:
							zu += 1
			# Schüsse schräg nach oben gegen die Nordwand: Der Einschlag sitzt vor der Wand auf dem Fels, nie weiter weg als er reicht
			var felder: Array = haut.get_meta("felder")
			var nord: Dictionary = felder[0]
			for t in 12:
				var ziel := Vector3(r.position.x + r.size.x * (t + 0.5) / 12.0, float(raum.y) + float(raum.hoehe) * 0.62, r.position.y)
				if BunkerPlan.durchgaenge(i, BunkerPlan.seiten(r)[0]).any(func(d: Dictionary) -> bool: return ziel.x > float(d.von) - 0.5 and ziel.x < float(d.bis) + 0.5):
					continue
				var von := Vector3(r.get_center().x, float(raum.y) + 1.6, r.end.y - 0.4)
				var neu := Felshaut.treffpunkt([felder], ziel, Vector3.BACK, von)
				var ort: Vector3 = neu[0]
				schuesse += 1
				auf_fels += int(ort.z > ziel.z + 0.01)
				daneben += int(ort.z - ziel.z > float(nord.hoechstens) + 1.0 or (ziel - von).normalized().cross(ort - von).length() > 0.02 \
					or not (neu[1] as Vector3).is_normalized() or not Felshaut._im_fels(felder, ort + (von - ort).normalized() * 0.05).is_empty())
			var frei_schwebend := Felshaut.treffpunkt([felder], Vector3(r.get_center().x, float(raum.y) + 1.0, r.get_center().y), Vector3.BACK, Vector3.ZERO)
			pruefe(frei_schwebend[1] == Vector3.BACK and (frei_schwebend[0] as Vector3).z == r.get_center().y, "%s: Treffer mitten im Raum bleiben, wo sie sind" % raum.name)
			haut.free()
		pruefe(hallen >= (4 if kolonie else 6), "%s hat Räume mit Fels (%d)" % [wo, hallen])
		pruefe(hoehen == 0, "%s: jeder Fels hängt auf der Höhe seines Raums (%d falsch)" % [wo, hoehen])
		pruefe(schuesse > 20 and auf_fels > schuesse * 0.8 and daneben == 0, "%s: Einschläge sitzen auf dem Fels (%d von %d, %d daneben)" % [wo, auf_fels, schuesse, daneben])
		pruefe(vor <= Felshaut.UNTEN + Felshaut.FREI + 0.01, "%s: Fels steht in Greifhöhe höchstens %.2f m vor (%.2f)" % [wo, Felshaut.UNTEN, vor])
		pruefe(zu == 0, "%s: kein Fels in Durchgängen (%d Dreiecke)" % [wo, zu])
		var welt := Node3D.new()
		var spuren := Spuren.streuen(welt, func(_b: int) -> int: return 2)
		pruefe(spuren.size() > 40, "%s: Spuren in den Räumen (%d)" % [wo, spuren.size()])
		var falsch := 0
		for d: Decal in spuren:
			var drin := false
			for raum: Dictionary in BunkerPlan.RAEUME:
				var kiste := AABB(Vector3(raum.rechteck.position.x, raum.y, raum.rechteck.position.y),
					Vector3(raum.rechteck.size.x, raum.hoehe, raum.rechteck.size.y))
				drin = drin or kiste.grow(0.05).has_point(d.position)
			if not drin or d.texture_albedo == null or d.cull_mask != 2:
				falsch += 1
		pruefe(falsch == 0, "%s: jede Spur sitzt an einem Raum, hat ein Bild und die Ebene ihres Bereichs (%d falsch)" % [wo, falsch])
		welt.free()
	BunkerPlan.plan_setzen(false)
	# Label3D hat beim Bauen noch kein Netz: Der Umriss kommt aus der Schrift, bei wechselndem Text zählt der längste
	var l := Label3D.new()
	l.text = "GLÜCK AUF"
	l.pixel_size = 0.01
	var kurz := Felshaut.schriftfeld(l)
	l.set_meta("texte", ["GLÜCK AUF", "GLÜCK AUF, UND KOMMT WIEDER"])
	var lang := Felshaut.schriftfeld(l)
	pruefe(kurz.size.x > 0.8 and kurz.size.y > 0.2 and lang.size.x > kurz.size.x * 2.0 and kurz.get_center().length() < 0.01, "Umriss einer Schrift (%s, %s)" % [kurz.size, lang.size])
	l.free()
	# Querformat wird nicht gestreckt, Dreck am Wandfuß kennt den Boden des Raums
	var t2 := Stoffe.taefelung(Color(0.2, 0.1, 0.05)).get_shader_parameter("kachel") as Vector2
	pruefe(is_equal_approx(t2.y, t2.x * 2.0), "Täfelung (2:1) behält ihr Seitenverhältnis (%s)" % t2)
	pruefe(is_nan(Stoffe.boden_von({"y": 12.0, "hoehe": 4.0})) and Stoffe.boden_von({"y": 15.2, "hoehe": 8.0}) == 15.2 and Stoffe.boden_von({"y": 12.0, "hoehe": 13.0}) == 12.0,
		"Bodenhöhe für den Dreck: nur wo die Etage sie nicht hergibt")
	pruefe(is_nan(Stoffe.boden) and Stoffe.metall(Color.RED, 0.5, 0.9, false) != Stoffe.metall(Color.RED, 0.5, 0.9), "bewegtes Metall hat seinen eigenen Stoff")


func teste_szene_zombie(p: WaffenDaten) -> void:
	var z := ZielZombie.new()
	z.sorte = ""
	var zaehler := [0]
	z.getoetet.connect(func(): zaehler[0] += 1)
	z.leben = 100.0
	var kopf := Schaden.berechne(p, &"kopf", 5.0)
	pruefe(not z.nimm_schaden(kopf, &"kopf"), "erster Kopfschuss tötet nicht")
	pruefe(z.nimm_schaden(kopf, &"kopf"), "zweiter Kopfschuss tötet")
	pruefe(not z.nimm_schaden(kopf, &"kopf"), "Treffer auf Tote zählt nicht")
	pruefe(zaehler[0] == 1, "getoetet genau einmal (%d)" % zaehler[0])
	z.free()


## Ganzer Ablauf im Testraum: auf den Kopf des nächsten Zombies zielen, schießen, Schaden prüfen.
func teste_schuss_im_testraum() -> void:
	Steuerung.startwaffe = Arsenal.START   # nicht speichern: die Wahl im Menü bleibt
	change_scene_to_file("res://maps/schiessstand/schiessstand.tscn")
	for i in 20:
		await physics_frame
	var szene := current_scene
	var spieler: Spieler = szene.find_children("*", "Spieler", true, false)[0]
	var ziele := szene.find_children("*", "ZielZombie", true, false)
	pruefe(ziele.size() == 7, "sieben Zombie-Ziele im Testraum (%d)" % ziele.size())
	var naechster: ZielZombie = ziele[0]
	for z in ziele:
		if z.global_position.distance_to(spieler.global_position) < naechster.global_position.distance_to(spieler.global_position):
			naechster = z
	var kopf: Area3D = null
	for a in naechster.find_children("*", "Area3D", true, false):
		if a.get_meta("zone") == &"kopf":
			kopf = a
	pruefe(kopf != null, "Zombie hat eine Kopfzone")
	if kopf == null:
		return
	var ziel_punkt := (kopf.get_child(0) as Node3D).global_position
	var richtung := (ziel_punkt - spieler.kamera.global_position).normalized()
	spieler._blick = Vector2(rad_to_deg(atan2(-richtung.x, -richtung.z)), rad_to_deg(asin(richtung.y)))
	spieler.waffe.zielen = 1.0
	spieler.waffe.daten.streuung_visier = 0.0
	for i in 3:
		await process_frame
	var vorher := naechster.leben
	var zaehler := [0]
	spieler.waffe.getroffen.connect(func(art): zaehler[0] += 1)
	pruefe(spieler.waffe.schiessen(), "Schuss wird abgegeben")
	pruefe(spieler.waffe.magazin.inhalt == 14, "Magazin zählt runter (%d)" % spieler.waffe.magazin.inhalt)
	pruefe(naechster.leben < vorher, "Zombie nimmt Schaden (%s → %s)" % [vorher, naechster.leben])
	pruefe(zaehler[0] == 1, "Trefferanzeige meldet genau einen Treffer")
	pruefe(not spieler.waffe.schiessen(), "Feuerrate verhindert sofortigen zweiten Schuss")
	# zweiter Kopfschuss tötet: der Blockkopf fliegt davon und ist nach dem Aufstehen wieder dran
	spieler.waffe._abklingen = 0.0
	pruefe(spieler.waffe.schiessen(), "zweiter Schuss wird abgegeben")
	pruefe(naechster.tot, "zweiter Kopfschuss tötet das Ziel")
	pruefe(not naechster._figur.hat_kopf(), "Kopf ist abgeschlagen")
	pruefe(szene.find_children("Kopf*", "RigidBody3D", false, false).size() == 1, "Kopf fliegt als Klotz durch den Raum")
	# Messtafel des Testlabors: zwei Schüsse, zwei Treffer, zwei Kopftreffer, Schaden je Sekunde läuft
	var stand := szene as Schiessstand
	stand._tafel_auffrischen()
	pruefe(stand.schuesse == 2 and stand.treffer == 2, "Messtafel zählt Schüsse und Treffer (%d/%d)" % [stand.treffer, stand.schuesse])
	pruefe(stand.kopfschuesse == 2, "Messtafel zählt Kopftreffer (%d)" % stand.kopfschuesse)
	pruefe(stand.schaden_je_sekunde() > 0.0 and stand.salve > 0.0, "Messtafel zeigt Schaden je Sekunde und Salve")
	pruefe("%d" % roundi(stand.salve) in stand.tafel.text, "Tafel zeigt die Salve")
	naechster.aufstehen()
	pruefe(naechster._figur.hat_kopf() and not naechster.tot, "nach dem Aufstehen ist der Kopf wieder dran")
	spieler.waffe.daten.streuung_visier = 0.25
	await teste_pumpgun_im_testraum(szene, spieler, naechster)
	await teste_haende_im_testraum(spieler)
	var bohrer := spieler.arsenal.geben(Arsenal.daten("bohrkopf"), false)
	bohrer.werte.streuung_huefte = 0.0
	naechster.leben = 1000.0
	# Aus fester Position durch zwei Ziele bohren, unabhängig von deren Animation.
	var vorne := _bohrziel(szene, Vector3(110, 1, 0))
	var hinten := _bohrziel(szene, Vector3(110, 1, -3))
	await physics_frame
	var projektil := Bohrgeschoss.new()
	szene.add_child(projektil)
	projektil.starten(bohrer, Vector3(110, 1, 2), Vector3.FORWARD)
	pruefe(await warte_bis(func(): return hinten.leben < 1000.0, 3.0), "Bohrer trifft zwei Ziele hintereinander")
	pruefe(vorne.leben < hinten.leben and vorne.leben >= 1000.0 - bohrer.werte.schaden, "Bohrer trifft jedes Ziel einmal und verliert Wirkung")
	await teste_durchschlag_im_testraum(szene, spieler)


func _bohrziel(szene: Node, ort: Vector3) -> ZielZombie:
	var z := ZielZombie.new()
	z.sorte = ""
	z.max_leben = 1000.0
	z.position = ort
	szene.add_child(z)
	var zone := Area3D.new()
	zone.collision_layer = 4
	zone.collision_mask = 0
	zone.set_meta("zone", &"koerper")
	zone.set_meta("besitzer", z)
	z.add_child(zone)
	var form := CollisionShape3D.new()
	form.shape = SphereShape3D.new()
	zone.add_child(form)
	return z


func warte_bis(bedingung: Callable, sekunden: float) -> bool:
	var ende := Time.get_ticks_msec() + int(sekunden * 1000.0)
	while Time.get_ticks_msec() < ende:
		if bedingung.call():
			return true
		await process_frame
	return bedingung.call()


## Waffenwand im Testraum: Pumpgun nehmen, ein Schrotschuss trifft mit allen Kugeln und zählt als ein Treffer,
## Patrone für Patrone nachladen und abbrechen, zurück zur Pistole wechseln.
func teste_pumpgun_im_testraum(szene: Node, spieler: Spieler, ziel: ZielZombie) -> void:
	var wand := szene.get_tree().get_nodes_in_group(Wandkauf.GRUPPE_WAND)
	pruefe(wand.size() == Arsenal.ALLE.size(), "Waffenwand mit allen Waffen (%d)" % wand.size())
	var tafel: Wandkauf = null
	for w in wand:
		if Arsenal.kennung((w as Wandkauf).waffe) == "pumpgun":
			tafel = w
	if tafel == null:
		pruefe(false, "Pumpgun hängt an der Waffenwand")
		return
	pruefe(tafel.hindernis(spieler) == "" and tafel.kosten == 0 and tafel.text == "Pumpgun nehmen", "Waffenwand ist umsonst (%s)" % tafel.text)
	pruefe(tafel.benutzen(spieler), "Pumpgun von der Wand genommen")
	pruefe(spieler.arsenal.namen() == ["dienstpistole", "pumpgun"], "Pistole bleibt im ersten Platz (%s)" % [spieler.arsenal.namen()])
	var w := spieler.waffe
	pruefe(w.daten.name == "Pumpgun", "Pumpgun ist in der Hand")
	pruefe(not w.kann_schiessen(), "beim Ziehen wird noch nicht geschossen")
	pruefe(await warte_bis(w.ist_bereit, 2.0), "nach dem Ziehen ist die Pumpgun bereit")
	var hud: Hud = szene.find_children("*", "Hud", false, false)[0]
	pruefe(hud.waffe == w and hud._waffen_name.text == "Pumpgun", "HUD zeigt die Pumpgun")
	pruefe(hud._zweitwaffe.text.contains("Dienstpistole"), "HUD zeigt die zweite Waffe (%s)" % hud._zweitwaffe.text)
	# auf die Brust zielen, Streuung aus: alle acht Kugeln treffen denselben Zombie
	var brust: Area3D = null
	for a in ziel.find_children("*", "Area3D", true, false):
		if a.get_meta("zone") == &"koerper" and (brust == null or (a.get_child(0) as Node3D).global_position.y > (brust.get_child(0) as Node3D).global_position.y):
			brust = a
	var punkt := (brust.get_child(0) as Node3D).global_position
	var richtung := (punkt - spieler.kamera.global_position).normalized()
	spieler._blick = Vector2(rad_to_deg(atan2(-richtung.x, -richtung.z)), rad_to_deg(asin(richtung.y)))
	var streu := [w.werte.streuung_visier, w.werte.schrot_streuung]
	w.werte.streuung_visier = 0.0
	w.werte.schrot_streuung = 0.1   # eng, sonst trifft manchmal eine Kugel den Kopf
	w.zielen = 1.0
	for i in 3:
		await process_frame
	ziel.leben = 1000.0
	var zaehler := [0]
	w.getroffen.connect(func(_art): zaehler[0] += 1)
	pruefe(w.schiessen(), "Pumpgun schießt")
	var erwartet := w.daten.schrot * Schaden.berechne(w.daten, &"koerper", spieler.kamera.global_position.distance_to(punkt))
	pruefe(absf((1000.0 - ziel.leben) - erwartet) < erwartet * 0.1, "alle Kugeln treffen (%.0f von %.0f)" % [1000.0 - ziel.leben, erwartet])
	pruefe(zaehler[0] == 1, "eine Ladung Schrot ist ein Treffer (%d)" % zaehler[0])
	pruefe(w.magazin.inhalt == 5, "eine Patrone verbraucht (%d)" % w.magazin.inhalt)
	w.werte.streuung_visier = streu[0]
	w.werte.schrot_streuung = streu[1]
	# nachladen Patrone für Patrone, Schießen bricht ab
	w._abklingen = 0.0
	w.magazin.inhalt = 2
	w.nachladen()
	pruefe(w.laedt_nach and w.magazin.inhalt == 2, "Nachladen beginnt")
	pruefe(await warte_bis(func(): return w.magazin.inhalt >= 3, 2.0), "eine Patrone nach der anderen (%d)" % w.magazin.inhalt)
	pruefe(w.magazin.inhalt < 6, "nicht alles auf einmal")
	w.nachladen_abbrechen()
	var drin := w.magazin.inhalt
	pruefe(not w.laedt_nach and w.kann_schiessen(), "Abbrechen: sofort wieder schussbereit")
	await warte_bis(func(): return false, 0.8)
	pruefe(w.magazin.inhalt == drin, "nach dem Abbruch kommen keine Patronen mehr dazu")
	w.nachladen()
	pruefe(await warte_bis(func(): return not w.laedt_nach, 6.0) and w.magazin.inhalt == 6, "ganz nachgeladen (%d)" % w.magazin.inhalt)
	# zurück zur Pistole
	pruefe(spieler.arsenal.wechseln(0) and spieler.waffe.daten.name == "Dienstpistole", "Wechsel zurück zur Pistole")
	pruefe(not w.visible and spieler.waffe.visible, "nur die Waffe in der Hand ist zu sehen")
	pruefe(hud.waffe == spieler.waffe and hud._zweitwaffe.text.contains("Pumpgun"), "HUD folgt dem Wechsel")
	pruefe(not spieler.arsenal.wechseln(0), "Wechsel auf dieselbe Waffe tut nichts")


func teste_atlas() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 5
	var groessen: Array[Vector2i] = []
	for i in 90:
		groessen.append(Vector2i(z.randi_range(2, 30), z.randi_range(2, 30)))
	var atlas := ZombieKoerper.packen(groessen, 128)
	var orte: Array[Vector2i] = atlas.orte
	var format: Vector2i = atlas.groesse
	pruefe(format.x == 128 and format.y >= 32 and (format.y & (format.y - 1)) == 0, "Atlas ist eine Zweierpotenz hoch (%s)" % format)
	var ok_innen := true
	var ok_frei := true
	for i in groessen.size():
		var a := Rect2i(orte[i] - Vector2i.ONE, groessen[i] + Vector2i(2, 2))
		ok_innen = ok_innen and a.position.x >= 0 and a.position.y >= 0 and a.end.x <= format.x and a.end.y <= format.y
		for j in range(i + 1, groessen.size()):
			var b := Rect2i(orte[j] - Vector2i.ONE, groessen[j] + Vector2i(2, 2))
			ok_frei = ok_frei and not a.intersects(b)
	pruefe(ok_innen, "alle Flächen samt Rand liegen im Atlas")
	pruefe(ok_frei, "keine Fläche überdeckt eine andere")
	var zaehler := {}
	for i in 3000:
		var sorte := ZombieKoerper.zufall(z)
		zaehler[sorte] = zaehler.get(sorte, 0) + 1
	pruefe(zaehler.size() == ZombieKoerper.VARIANTEN.size(), "Zufall liefert alle Sorten")
	pruefe(zaehler.get("koloss", 0) < zaehler.get("laborant", 0), "der Koloss kommt seltener")


## Blockmänner: Kästen, Netze, Texturen, Trefferzonen und der abfliegende Kopf.
func teste_blockmaenner() -> void:
	var welt := Node3D.new()
	root.add_child(welt)
	for sorte: String in ZombieKoerper.SORTEN:   # auch die Spezialgegner
		var f := ZombieKoerper.laden(welt, sorte)
		pruefe(f.skelett != null and f.anim != null, "%s: Skelett und Animationen" % sorte)
		if f.skelett == null or f.anim == null:
			continue
		for a in ["Idle", "Walk", "Run", "Run_Arms", "Crawl", "Punch", "HitReact", "Death"]:
			pruefe(f.anim.has_animation(a), "%s: Animation %s vorhanden" % [sorte, a])
		var netze := f.skelett.find_children("*", "MeshInstance3D", false, false)
		pruefe(netze.size() == 2, "%s: nur Körper- und Kopfnetz, die Vorlage ist weg (%d)" % [sorte, netze.size()])
		var bau := ZombieKoerper.bau_fuer(sorte, f.skelett)
		var skala: float = bau.skala
		var teile: Array = bau.teile
		var arten := {}
		var zonen := {}
		var mitten := {}
		var gut := true
		for t: Dictionary in teile:
			arten[t.art] = arten.get(t.art, 0) + 1
			zonen[t.zone] = true
			var g: Vector3 = t.groesse
			gut = gut and g.x > 0.01 and g.y > 0.01 and g.z > 0.01 and f.skelett.find_bone(t.knochen) >= 0
			mitten[t.art + String(t.seite_lr) + str(arten[t.art])] = ZombieKoerper._ruhe(f.skelett, t.knochen) * (t.lage as Transform3D).origin
		pruefe(gut, "%s: alle Kästen haben Maße und hängen an echten Knochen" % sorte)
		pruefe(arten.get("kopf", 0) == 1 and arten.get("brust", 0) == 1 and arten.get("becken", 0) == 1, "%s: ein Kopf, eine Brust, ein Becken" % sorte)
		for glied in ["arm_o", "arm_u", "bein_o", "bein_u", "schuh"]:
			pruefe(arten.get(glied, 0) == 2, "%s: zwei Teile %s" % [sorte, glied])
		pruefe(zonen.has(&"kopf") and zonen.has(&"koerper") and zonen.has(&"glied"), "%s: Kopf-, Körper- und Gliedzonen" % sorte)
		var stumpf: Dictionary = teile.filter(func(t: Dictionary) -> bool: return t.art == "stumpf")[0]
		var kopf_teil: Dictionary = teile.filter(func(t: Dictionary) -> bool: return t.art == "kopf")[0]
		var im_kopf := AABB(-(kopf_teil.groesse as Vector3) * 0.5, kopf_teil.groesse).grow(0.001)
		var stumpf_im_kopf := (kopf_teil.lage as Transform3D).affine_inverse() * (stumpf.lage as Transform3D)
		var drin := true
		for ecke in 8:
			var e := Vector3(1 if ecke & 1 else -1, 1 if ecke & 2 else -1, 1 if ecke & 4 else -1) * (stumpf.groesse as Vector3) * 0.5
			drin = drin and im_kopf.has_point(stumpf_im_kopf * e)
		pruefe(drin and stumpf.knochen == kopf_teil.knochen, "%s: Halsstumpf steckt unsichtbar im Kopf" % sorte)
		var kopf: Vector3 = mitten["kopf1"]
		pruefe(kopf.y > (mitten["brust1"] as Vector3).y and kopf.y > (mitten["becken1"] as Vector3).y, "%s: Kopf sitzt über dem Rumpf" % sorte)
		pruefe(kopf.y * skala > 1.1 and kopf.y * skala < 2.2, "%s: Kopfhöhe passt zum Spieler (%.2f m)" % [sorte, kopf.y * skala])
		for art in ["arm_o", "bein_u", "schuh"]:
			var l: Vector3 = mitten[art + "L" + "1"]
			var r: Vector3 = mitten[art + "R" + "2"]
			pruefe(l.x > 0.0 and absf(l.x + r.x) < 0.02 and absf(l.y - r.y) < 0.02, "%s: %s links und rechts spiegelbildlich" % [sorte, art])
		for t: Dictionary in teile:
			if t.art == "schuh":
				var unten := (mitten["schuh" + String(t.seite_lr) + ("1" if t.seite_lr == "L" else "2")] as Vector3).y - (t.groesse as Vector3).y * 0.5
				pruefe(unten > -0.03 and unten < 0.05, "%s: Schuh steht auf dem Boden (%.3f)" % [sorte, unten])
		var stoff: ShaderMaterial = bau.stoff
		var atlas: Texture2D = stoff.get_shader_parameter("atlas")
		pruefe(atlas != null and Vector2i(atlas.get_size()) == bau.atlas, "%s: Pixeltextur im Atlasformat" % sorte)
		var leucht: Texture2D = stoff.get_shader_parameter("leucht")
		var bild := leucht.get_image()
		bild.clear_mipmaps()
		var helle := 0
		for y in bild.get_height():
			for x in bild.get_width():
				if bild.get_pixel(x, y).r > 0.3:
					helle += 1
		pruefe(helle >= 2 and helle < 40, "%s: nur die Augen leuchten (%d Pixel samt Rand)" % [sorte, helle])
		var besitzer := RefCounted.new()
		var z := f.zonen(besitzer)
		var mit_zone := teile.filter(func(t: Dictionary) -> bool: return t.zone != &"")
		pruefe(z.size() == mit_zone.size() and z.size() == teile.size() - 1, "%s: eine Trefferzone pro Kasten, nur der Halsstumpf ohne" % sorte)
		var richtig := true
		for flaeche in z:
			richtig = richtig and flaeche.collision_layer == 4 and flaeche.get_meta("besitzer") == besitzer and flaeche.get_meta("zone") in [&"kopf", &"koerper", &"glied"]
		pruefe(richtig, "%s: Zonen auf Ebene 4 mit Zone und Besitzer" % sorte)
		await process_frame
		var kopf_zone: Area3D = null
		for flaeche in z:
			if flaeche.get_meta("teil") == "kopf":
				kopf_zone = flaeche
		var klotz := f.kopf_ab(welt, Vector3(0, 0, -1))
		pruefe(klotz != null and not f.hat_kopf() and klotz.get_parent() == welt, "%s: Kopf fliegt ab" % sorte)
		if klotz and kopf_zone:
			var abstand := klotz.global_position.distance_to((kopf_zone.get_child(0) as Node3D).global_position)
			pruefe(abstand < 0.05, "%s: abgeflogener Kopf startet am Hals (%.3f)" % [sorte, abstand])
			pruefe(klotz.linear_velocity.y > 0.0 and klotz.linear_velocity.z < 0.0, "%s: Kopf fliegt hoch und in Schussrichtung" % sorte)
			pruefe(klotz.collision_layer == 0, "%s: abgeflogener Kopf hält keine Schüsse auf" % sorte)
		pruefe(f.kopf_ab(welt, Vector3.FORWARD) == null, "%s: ohne Kopf fliegt nichts mehr" % sorte)
		f.kopf_wieder()
		pruefe(f.hat_kopf(), "%s: Kopf wieder dran" % sorte)
	welt.queue_free()
	await process_frame


# --- Tastenbelegung (kern/belegung.gd) -------------------------------------------------------------

func teste_belegung() -> void:
	var stand := Belegung.stand()
	Belegung.zuruecksetzen()
	var ab_werk := Belegung.standard()
	pruefe(Belegung.aktionen().size() == ab_werk.size() and Belegung.aktionen().size() >= 20, "jede belegbare Aktion hat ihren Standard")
	for a in Belegung.aktionen():
		pruefe(Belegung.NAMEN.has(a) and Englisch.TEXTE.has(Belegung.NAMEN[a]), "%s hat einen Namen, auch auf Englisch" % a)
		pruefe(InputMap.has_action(a), "%s steht in der InputMap" % a)
	for a: String in Steuerung.BELEGUNG:
		pruefe(a in Steuerung.FEST or a in ab_werk, "Taste %s ist fest oder belegbar" % a)
	pruefe(Belegung.konflikte().is_empty(), "ab Werk ist nichts doppelt belegt (%s)" % [Belegung.konflikte()])
	pruefe(Belegung.code_bei("schiessen", 0) == "m%d" % MOUSE_BUTTON_LEFT and Belegung.code_bei("schiessen", Belegung.PAD) == "a%d+" % JOY_AXIS_TRIGGER_RIGHT,
		"Schießen: Linksklick und RT")
	pruefe(Belegung.code_bei("ducken", 0) == "k%d" % KEY_CTRL and Belegung.code_bei("ducken", 1) == "k%d" % KEY_C, "Ducken auf Strg und C")
	pruefe(Belegung.code_bei("benutzen", Belegung.PAD) == Belegung.code_bei("nachladen", Belegung.PAD), "X lädt nach oder benutzt (ohne Konflikt)")
	pruefe(Belegung.laufen_text(false) == "WASD" and Belegung.laufen_text(true) == "LS"
		and Belegung.richtungen_text(Belegung.BLICK, true) == "RS", "Laufen heißt WASD bzw. LS, Umsehen RS")
	# Texte und Ereignisse hin und zurück
	for code: String in ["k87", "m1", "m5", "j0", "j11", "a5+", "a1-"]:
		var e := Belegung.ereignis(code)
		if not (e is InputEventJoypadMotion):
			e.set("pressed", true)
		pruefe(Belegung.code_von(e) == code, "%s wird ein Ereignis und zurück" % code)
		pruefe(Belegung.text(code) != "", "%s hat einen Namen (%s)" % [code, Belegung.text(code)])
	for kaputt: String in ["", "x1", "k", "kabc", "a9+", "a2", "j99", "m0", "k-3"]:
		pruefe(Belegung.ereignis(kaputt) == null, "„%s“ ist keine Eingabe" % kaputt)
	var schwach := InputEventJoypadMotion.new()
	schwach.axis = JOY_AXIS_RIGHT_X
	schwach.axis_value = 0.3
	pruefe(Belegung.code_von(schwach) == "", "kleine Stickbewegung belegt nichts")
	pruefe(Belegung.text("a5+") == "RT" and Belegung.text("j9") == "LB" and Belegung.text("m1") == "Linksklick", "Namen der Eingaben")
	Belegung.sony = true
	pruefe(Belegung.text("j0") == "Kreuz" and Belegung.text("a4+") == "L2", "Sony-Pads heißen Kreuz, L2 …")
	Belegung.sony = false
	# Belegen, Konflikte, feste Tasten, falsche Plätze
	pruefe(not Belegung.setze("granate", 0, "j3") and not Belegung.setze("granate", Belegung.PAD, "k82"), "Gamepad nur auf den Gamepad-Platz, Tasten nicht dorthin")
	pruefe(not Belegung.setze("granate", 0, "k%d" % KEY_ESCAPE) and not Belegung.setze("granate", 0, "k%d" % KEY_F3)
		and not Belegung.setze("granate", Belegung.PAD, "j%d" % JOY_BUTTON_START), "Esc, F3 und Start sind fest")
	pruefe(Belegung.setze("granate", 0, "k%d" % KEY_R), "Handgranate auf R")
	var k := Belegung.konflikte()
	pruefe(k.get("granate", []) == ["nachladen"] and k.get("nachladen", []) == ["granate"], "R ist jetzt doppelt (%s)" % [k])
	pruefe(Belegung.doppelt("granate", 0) == ["nachladen"] and Belegung.doppelt("granate", Belegung.PAD).is_empty(), "nur der Tastenplatz ist doppelt")
	Belegung.anwenden()
	var r := InputEventKey.new()
	r.physical_keycode = KEY_R
	r.pressed = true
	pruefe(r.is_action("granate") and r.is_action("nachladen"), "R löst jetzt beide aus")
	var g := InputEventKey.new()
	g.physical_keycode = KEY_G
	g.pressed = true
	pruefe(not g.is_action("granate"), "G wirft keine Granate mehr")
	var rt := InputEventJoypadMotion.new()
	rt.device = 1
	rt.axis = JOY_AXIS_TRIGGER_RIGHT
	rt.axis_value = 0.8
	pruefe(rt.is_action_pressed("schiessen"), "RT schießt (auch am zweiten Gamepad)")
	pruefe(Belegung.setze("granate", 1, "") and Belegung.setze("granate", Belegung.PAD, ""), "Plätze lassen sich leeren")
	# Speichern: nur Abweichungen, fremde Abschnitte bleiben, kaputte Werte fliegen raus
	var cfg := ConfigFile.new()
	cfg.set_value("fremd", "wert", 7)
	Belegung.speichern(cfg)
	pruefe(cfg.has_section(Belegung.ABSCHNITT) and cfg.get_section_keys(Belegung.ABSCHNITT) == PackedStringArray(["granate"]), "nur die geänderte Aktion wird gespeichert")
	Belegung.zuruecksetzen()
	Belegung.laden(cfg)
	pruefe(Belegung.code_bei("granate", 0) == "k%d" % KEY_R and Belegung.code_bei("granate", Belegung.PAD) == "", "Belegung übersteht Speichern und Laden")
	Belegung.zuruecksetzen()
	Belegung.speichern(cfg)
	pruefe(not cfg.has_section(Belegung.ABSCHNITT) and int(cfg.get_value("fremd", "wert", 0)) == 7, "ab Werk kein Abschnitt [tasten], Fremdes bleibt")
	var kaputt := ConfigFile.new()
	kaputt.set_value(Belegung.ABSCHNITT, "granate", ["k%d" % KEY_ESCAPE, "j2", "zz"])
	kaputt.set_value(Belegung.ABSCHNITT, "gibtsnicht", ["k82", "", ""])
	kaputt.set_value(Belegung.ABSCHNITT, "nahkampf", "k82")
	Belegung.laden(kaputt)
	pruefe(Belegung.code_bei("granate", 0) == "" and Belegung.code_bei("granate", 1) == "" and Belegung.code_bei("granate", Belegung.PAD) == ""
		and not Belegung.plaetze.has("gibtsnicht") and Belegung.code_bei("nahkampf", 0) == "k%d" % KEY_V, "kaputte Belegung wird beim Laden bereinigt")
	# Steuerung schreibt die Belegung mit
	Belegung.setze("kern", 1, "k%d" % KEY_T)
	var alles := ConfigFile.new()
	Steuerung._eintragen(alles)
	pruefe(alles.get_value(Belegung.ABSCHNITT, "kern", []) == ["k%d" % KEY_Q, "k%d" % KEY_T, "j%d" % JOY_BUTTON_RIGHT_SHOULDER], "Steuerung speichert die Belegung mit")
	pruefe(Steuerung.tasten_einsetzen("{korb_runter} nach unten") == "F nach unten" and Steuerung.tasten_einsetzen("ohne") == "ohne", "Hinweise bekommen die Taste eingesetzt")
	Belegung.zurueck(stand)


## Umsehen mit dem Stick: Kurve, Wende am Anschlag, Umkehren und Zielhilfe über Gegnern.
func teste_gamepad() -> void:
	pruefe(Gamepad.blick(Vector2.ZERO) == Vector2.ZERO, "Stick in Ruhe dreht nicht")
	var voll := Gamepad.blick(Vector2(1, 0))
	nahe(voll.x, Gamepad.DREH, "voller Ausschlag dreht mit DREH Grad je Sekunde")
	pruefe(Gamepad.blick(Vector2(0.5, 0)).x < voll.x * 0.3, "halber Ausschlag dreht viel feiner (Kurve)")
	pruefe(Gamepad.blick(Vector2(0, -1)).y > 0.0 and Gamepad.blick(Vector2(0, -1), 0.0, true).y < 0.0, "Stick hoch sieht hoch, umgekehrt runter")
	pruefe(absf(Gamepad.blick(Vector2(0, -1)).y) < voll.x, "hoch und runter langsamer als seitwärts")
	nahe(Gamepad.blick(Vector2(1, 0), 2.0).x, Gamepad.DREH * Gamepad.WENDE, "am Anschlag dreht man nach kurzer Zeit schneller")
	nahe(Gamepad.blick(Vector2(1, 0), 0.1).x, Gamepad.DREH, "… aber nicht sofort")
	var welt := Node3D.new()
	root.add_child(welt)
	var ziel := Node3D.new()
	welt.add_child(ziel)
	ziel.global_position = Vector3(0, 0, -10)
	var auge := Vector3(0, 1.6, 0)
	pruefe(Gamepad.zielhilfe(auge, Vector3(0, 0, -1), [ziel]) < 0.7, "Fadenkreuz auf dem Gegner: Blick ruhiger")
	pruefe(Gamepad.zielhilfe(auge, Vector3(1, 0, -1).normalized(), [ziel]) == 1.0, "daneben dreht der Blick wie immer")
	pruefe(Gamepad.zielhilfe(auge, Vector3(0, 0, 1), [ziel]) == 1.0, "hinter einem zählt er nicht")
	ziel.global_position = Vector3(0, 0, -80)
	pruefe(Gamepad.zielhilfe(auge, Vector3(0, 0, -1), [ziel]) == 1.0, "zu weit weg hilft nichts")
	welt.free()


# --- Einstellungen (ui/einstellungen.gd) -----------------------------------------------------------

func teste_einstellungen() -> void:
	var stand := Einstellungen.stand()
	var maus := Steuerung.maus_stufe
	var visier := Steuerung.visier_faktor
	nahe(Einstellungen.senkrecht(Einstellungen.waagerecht(62.0)), 62.0, "Sichtfeld waagerecht und senkrecht passen zusammen")
	pruefe(absf(Einstellungen.waagerecht(Waffe.FOV_HUEFTE) - 94.0) < 1.0, "Sichtfeld der Hüfte sind rund 94° waagerecht")
	Einstellungen.setze_sichtfeld(Einstellungen.waagerecht(Waffe.FOV_HUEFTE))
	pruefe(absf(Einstellungen.sichtfeld_versatz()) < 0.001, "ohne Einstellung bleibt das Sichtfeld, wie es war")
	Einstellungen.setze_sichtfeld(500.0)
	pruefe(Einstellungen.sichtfeld == Einstellungen.SICHTFELD_MAX and Einstellungen.sichtfeld_versatz() > 10.0, "Sichtfeld ist begrenzt und wird weiter")
	Einstellungen.setze_sichtfeld(80.0)
	pruefe(Einstellungen.sichtfeld_versatz() < -5.0, "kleines Sichtfeld wird enger")
	Einstellungen.setze_lautstaerke("Master", 0.5)
	nahe(AudioServer.get_bus_volume_db(0), linear_to_db(0.5), "halbe Lautstärke in Dezibel")
	Einstellungen.setze_lautstaerke("Master", 0.0)
	pruefe(AudioServer.is_bus_mute(0), "Lautstärke 0 ist stumm")
	Einstellungen.setze_lautstaerke("Raum", 0.3)   # den Bus gibt es hier vielleicht noch nicht: nur merken
	Einstellungen.setze_bildrate(77)
	pruefe(Einstellungen.bildrate == 0, "unbekannte Bildratengrenze heißt keine")
	Einstellungen.bildrate = 144
	Einstellungen.aufloesung = 0.9
	Einstellungen.vsync = true
	Einstellungen.vollbild = false
	Steuerung.setze_maus_stufe(1.5)
	Steuerung.setze_visier_faktor(0.5)
	nahe(Steuerung.empfindlichkeit_visier, Steuerung.GRUND_EMPFINDLICHKEIT * 0.75, "Maus beim Zielen rechnet mit ihrem Faktor")
	# Speichern lässt stehen, was sonst in der Datei steht, und alles kommt wieder
	var cfg := ConfigFile.new()
	cfg.set_value("fremd", "wert", 7)
	cfg.set_value("editor", "ausruestung", {"dienstpistole": {"aufsaetze": {}, "resonanz": "echo"}})
	var ausruestung := Steuerung.ausruestung
	Steuerung._eintragen(cfg)
	pruefe(int(cfg.get_value("fremd", "wert", 0)) == 7, "Speichern lässt fremde Abschnitte stehen")
	pruefe(cfg.get_value("editor", "ausruestung") == ausruestung, "Ausrüstung wird mit dem Stand der Steuerung gespeichert")
	Einstellungen.zurueck(stand)
	Einstellungen.laden(cfg)
	pruefe(is_equal_approx(Einstellungen.sichtfeld, 80.0) and is_equal_approx(Einstellungen.lautstaerke_von("Raum"), 0.3)
		and Einstellungen.lautstaerke_von("Master") == 0.0 and Einstellungen.bildrate == 144 and Einstellungen.vsync
		and not Einstellungen.vollbild, "Einstellungen überstehen Speichern und Laden")
	pruefe(Einstellungen.aufloesung == 0.9 and Grafik.aufloesung == 0.9, "3D-Auflösung übersteht Speichern und Laden")
	pruefe(is_equal_approx(float(cfg.get_value("maus", "stufe")), 1.5) and is_equal_approx(float(cfg.get_value("maus", "visier")), 0.5), "Maus wird gespeichert")
	var kaputt := ConfigFile.new()
	kaputt.set_value("einstellungen", "lautstaerke", {"Master": "laut", 3: 0.5, "Raum": 9.0})
	kaputt.set_value("einstellungen", "sichtfeld", 10.0)
	kaputt.set_value("einstellungen", "aufloesung", 0.55)
	Einstellungen.laden(kaputt)
	pruefe(Einstellungen.aufloesung == 1.0, "unbekannte 3D-Auflösung heißt volle Auflösung")
	pruefe(Einstellungen.lautstaerke_von("Master") == 1.0 and Einstellungen.lautstaerke_von("Raum") == 1.0
		and Einstellungen.sichtfeld == Einstellungen.SICHTFELD_MIN, "kaputte Werte werden beim Laden bereinigt")
	Einstellungen.zurueck(stand)
	Steuerung.setze_maus_stufe(maus)
	Steuerung.setze_visier_faktor(visier)


# --- Bestwerte und Herausforderungen (herausforderungen/herausforderungen.gd) ----------------------

func teste_herausforderungen() -> void:
	for id: String in Herausforderungen.LISTE:
		var e: Dictionary = Herausforderungen.LISTE[id]
		pruefe(Herausforderungen.WERTE.has(e.wert) and int(e.ziel) > 0 and String(e.titel) != "" and String(e.text) != "",
			"Herausforderung %s ist vollständig" % id)
		pruefe(int(e.get("splitter", 0)) > 0 or e.has("lackierung") or e.has("frei"), "Herausforderung %s hat eine Belohnung" % id)
		pruefe(not e.has("frei") or not e.has("splitter"), "Freispielen bringt Abwechslung, keine Stärke (%s)" % id)
		for was: String in e.get("frei", []):
			var topf: Dictionary = {"raum": Raumvorrat.RAEUME, "karte": Akte.KARTEN, "befehl": Akte.BEFEHLE}[was.get_slice(":", 0)]
			pruefe(topf.has(was.get_slice(":", 1)) and Herausforderungen.sperre(was) == id, "%s schaltet %s frei, und nur sie" % [id, was])
			pruefe(Englisch.TEXTE.has(String(topf[was.get_slice(":", 1)].titel)), "%s auch auf Englisch" % was)
		pruefe(Englisch.TEXTE.has(String(e.titel)) and Englisch.TEXTE.has(String(e.text)), "Herausforderung %s auch auf Englisch" % id)
		pruefe(not e.has("lackierung") or Herausforderungen.LACKIERUNGEN.has(e.lackierung), "Lackierung von %s gibt es" % id)
	for lack: String in Herausforderungen.LACKIERUNGEN:
		pruefe(lack == Herausforderungen.WERK or Herausforderungen.quelle(lack) != "", "Lackierung %s kann man freischalten" % lack)
	for schluessel: String in Herausforderungen.WERTE:
		pruefe(Herausforderungen.GRUPPEN.has(Herausforderungen.WERTE[schluessel].gruppe), "Bestwert %s hat eine Gruppe" % schluessel)
	var h := Herausforderungen.new()
	var baum := Skilltree.new()
	pruefe(h.abholen(baum).is_empty() and h.text("wellen_welle") == "–" and h.anteil("erste_schicht") == 0.0, "am Anfang ist nichts geschafft")
	var frei_vorher := Steuerung.frei
	Steuerung.frei = false
	pruefe(h.lackierung_frei("werk") and not h.lackierung_frei("rost") and not h.setze_lackierung("rost"), "Lackierungen sind anfangs gesperrt")
	Steuerung.frei = true
	pruefe(h.freie("karte", Akte.KARTEN.keys()).size() == Akte.KARTEN.size() and h.freie("befehl", Akte.BEFEHLE.keys()).size() == Akte.BEFEHLE.size()
		and h.freie("raum", Raumvorrat.RAEUME.keys()).size() == Raumvorrat.RAEUME.size() and not h.ist_erspielt("raum:kristallgarten"),
		"im freien Modus liegt in der Kolonie alles im Topf, erspielt ist es damit nicht")
	pruefe(h.lackierung_frei("rost") and h.lackierung_frei("splitter") and not h.lackierung_frei("gibtsnicht"),
		"im freien Modus sind alle Lackierungen frei")
	Steuerung.frei = false
	# Freispielen: von Anfang an genug im Topf, das Gesperrte kommt mit seiner Herausforderung
	pruefe(h.freie("karte", Akte.KARTEN.keys()).size() >= 5 and h.freie("befehl", Akte.BEFEHLE.keys()).size() >= 2
		and h.ist_frei("raum:lichtspiele") and not h.ist_frei("raum:kristallgarten"), "Kolonie: Anfangstopf")
	for platz: String in Raumvorrat.PLAETZE:
		pruefe(not h.freie("raum", Raumvorrat.PLAETZE[platz]).is_empty() and not h.freie("raum", Raumvorrat.TRAEUME[platz]).is_empty(),
			"Kolonie: auf %s steht von Anfang an ein Raum, auch ein falscher" % platz)
	var k := Herausforderungen.new()
	k.partie_melden({"kolonie": true, "welle": 5, "kills": 1}, Wellen.Stufe.NORMAL)
	pruefe("eingelebt" in k.abholen(null) and k.ist_frei("raum:kristallgarten") and not k.ist_frei("karte:doppelschicht"), "Welle 5 in der Kolonie bringt den Kristallgarten")
	pruefe(Herausforderungen.zeile("eingelebt") == "Herausforderung geschafft: Eingelebt (Raum Kristallgarten)", "Zeile nennt den Raum (%s)" % Herausforderungen.zeile("eingelebt"))
	var ohne := Herausforderungen.new()
	ohne.partie_melden({"welle": 20, "kills": 1}, Wellen.Stufe.NORMAL)
	pruefe(not "eingelebt" in ohne.abholen(null), "Wellen im alten Bunker zählen nicht für die Kolonie")
	# Wellen: Welle 6 mit 45 Kills, davon 30 Kopfschüsse
	var zeilen := h.partie_melden({"welle": 6, "kills": 45, "kopfschuesse": 30, "punkte": 4200, "zeit": 300.0}, Wellen.Stufe.NORMAL)
	pruefe("Neuer Bestwert: Welle 6" in zeilen, "neuer Bestwert wird gemeldet (%s)" % [zeilen])
	pruefe(h.wert("wellen_welle") == 6.0 and h.wert("wellen_quote") == 66.0 and h.wert("wellen_welle_schwer") == 0.0
		and h.wert("gesamt_kills") == 45.0 and h.wert("gesamt_partien") == 1.0, "Bestwerte der Partie stehen (%s)" % [h.werte])
	var neu := h.abholen(baum)
	pruefe(neu.has("erste_schicht") and neu.has("kopfarbeit") and neu.has("praezision") and neu.size() == 3, "drei Herausforderungen geschafft (%s)" % [neu])
	pruefe(baum.splitter == 3 + 4 + 5, "Belohnung: Kernsplitter landen im Skilltree (%d)" % baum.splitter)
	pruefe(h.abholen(baum).is_empty() and baum.splitter == 12, "jede Belohnung gibt es nur einmal")
	pruefe(h.lackierung_frei("knochen") and h.setze_lackierung("knochen") and h.lackierung_farbe() == Herausforderungen.LACKIERUNGEN.knochen.farbe,
		"Belohnung: Lackierung ist frei und wählbar")
	pruefe(Herausforderungen.zeile("praezision") == "Herausforderung geschafft: Präzisionsarbeit (+5 Kernsplitter, Lackierung Totenvogel)", "Zeile fürs Endbild")
	nahe(h.anteil("nachtschicht"), 0.6, "Fortschritt zur nächsten Herausforderung")
	pruefe(h.stand_text("nachtschicht") == "6 / 10" and h.stand_text("erste_schicht") == "5 / 5", "Stand als Text")
	# schlechtere Partie: Bestwerte bleiben, Summen wachsen
	zeilen = h.partie_melden({"welle": 3, "kills": 12, "kopfschuesse": 1, "punkte": 900, "zeit": 100.0}, Wellen.Stufe.SCHWER)
	pruefe(zeilen.is_empty() and h.wert("wellen_welle") == 6.0 and h.wert("wellen_welle_schwer") == 3.0 and h.wert("wellen_quote") == 66.0
		and h.wert("gesamt_kills") == 57.0, "schlechtere Partie ändert keine Bestwerte, zählt aber mit")
	# Run: erst gefallen im Labor, dann geschafft
	h.partie_melden({"run": true, "abschnitte": 1, "geschafft": false, "kills": 30, "zeit": 400.0}, Wellen.Stufe.NORMAL)
	pruefe(h.wert("run_bestzeit") == 0.0 and h.wert("wellen_welle") == 6.0 and not h.erreicht("eilauftrag") and h.anteil("eilauftrag") == 0.0,
		"ein verlorener Run setzt keine Bestzeit und keine Welle")
	zeilen = h.partie_melden({"run": true, "abschnitte": 3, "geschafft": true, "kills": 80, "zeit": 1000.0}, Wellen.Stufe.NORMAL)
	pruefe("Neue Bestzeit: 16:40 min" in zeilen and Array(h.abholen(baum)) == ["probenehmer", "kern_gerettet"], "Run geschafft: Bestzeit und Herausforderungen (%s)" % [zeilen])
	h.partie_melden({"run": true, "abschnitte": 3, "geschafft": true, "kills": 70, "zeit": 1200.0}, Wellen.Stufe.NORMAL)
	pruefe(h.wert("run_bestzeit") == 1000.0 and h.wert("run_siege") == 2.0, "langsamerer Run lässt die Bestzeit stehen")
	h.partie_melden({"run": true, "abschnitte": 3, "geschafft": true, "kills": 70, "zeit": 850.0}, Wellen.Stufe.NORMAL)
	pruefe(Array(h.abholen(baum)) == ["eilauftrag"] and h.text("run_bestzeit") == "14:10 min", "schneller Run schafft den Eilauftrag")
	# Zombie-Grube
	h.grube_melden(900, 4)
	h.grube_melden(2100, 11)
	h.grube_melden(50, 0)
	pruefe(h.wert("grube_punkte") == 2100.0 and h.wert("grube_serie") == 11.0 and h.abholen(baum).size() == 2, "Grube: Punkte und Serie zählen")
	# Speichern und Laden
	var cfg := ConfigFile.new()
	pruefe(h.setze_lackierung("splitter", "dienstpistole") and h.setze_lackierung("werk", "maschinenpistole"),
		"Pro Waffe eine eigene Freischaltung oder Werklack")
	h.speichern(cfg)
	var wieder := Herausforderungen.new()
	wieder.laden(cfg)
	pruefe(wieder.lack_fuer("dienstpistole") == "splitter" and wieder.lack_fuer("maschinenpistole") == "werk"
		and wieder.lack_fuer("sturmgewehr") == "knochen", "Einzellack und Standardlack überstehen Speichern und Laden")
	pruefe(wieder.werte == h.werte and wieder.erledigt == h.erledigt and wieder.lackierung == "knochen", "Herausforderungen überstehen Speichern und Laden")
	cfg.set_value("herausforderungen", "lackierung", "altgold")
	cfg.set_value("herausforderungen", "erledigt", ["erste_schicht", "gibtsnicht", 7, "erste_schicht"])
	cfg.set_value("herausforderungen", "werte", {"wellen_welle": 6, "quatsch": 3, "run_bestzeit": "schnell"})
	wieder.laden(cfg)
	pruefe(wieder.lack_fuer("dienstpistole") == Herausforderungen.WERK, "Gesperrter Einzellack bleibt gesperrt")
	pruefe(wieder.lackierung == Herausforderungen.WERK and Array(wieder.erledigt) == ["erste_schicht"] and wieder.werte == {"wellen_welle": 6.0},
		"kaputter Stand wird beim Laden bereinigt (%s, %s)" % [wieder.erledigt, wieder.werte])
	Steuerung.frei = frei_vorher


# --- Schicht: Marken und Stationsmaschinen ----------------------------------------------------------

## Grusel der Kristallgrube (grusel/grusel.gd): Lauernde, Schreckmomente, Ereignisse, Strom-Show – nur die Rechenlogik.
func teste_grusel() -> void:
	# Lauernde: erst ab Welle LAUER_AB, mit den Wellen mehr, zusammen nie über LAUER_MAX
	pruefe(Grusel.lauerer_fuer(1, 0) == 0 and Grusel.lauerer_fuer(Grusel.LAUER_AB, 0) == 1, "ab Welle %d lauert der erste Zombie" % Grusel.LAUER_AB)
	pruefe(Grusel.lauerer_fuer(8, 0) > Grusel.lauerer_fuer(2, 0), "spätere Wellen bringen mehr Lauernde")
	pruefe(Grusel.lauerer_fuer(30, Grusel.LAUER_MAX - 1) == 1 and Grusel.lauerer_fuer(30, Grusel.LAUER_MAX) == 0, "nie mehr als %d Lauernde zugleich" % Grusel.LAUER_MAX)
	# Aufwachen: Der Liegende springt auf, wenn man vorbeigeht; geduckt kommt man näher heran
	var z := Vector3(0, 0, 0)
	pruefe(Grusel.weckt(true, z, Vector3(2.0, 0, 0), false, false) == "nah", "an einem Liegenden kommt man aufrecht nicht vorbei")
	pruefe(Grusel.weckt(true, z, Vector3(2.0, 0, 0), true, false) == "", "geduckt schleicht man an ihm vorbei")
	pruefe(Grusel.weckt(true, z, Vector3(1.2, 0, 0), true, false) == "nah", "ganz nah wacht er trotzdem auf")
	pruefe(Grusel.weckt(true, z, Vector3(2.0, 0, 0), false, true) == "nah" and Grusel.weckt(true, z, Vector3(6.0, 0, 0), false, true) == "", "Licht weckt einen Liegenden nicht")
	# der Stehende: reglos im Dunkeln, das Licht der Helmlampe lässt ihn losstürmen
	pruefe(Grusel.weckt(false, z, Vector3(6.0, 0, 0), false, false) == "", "ohne Licht bleibt der Stehende reglos")
	pruefe(Grusel.weckt(false, z, Vector3(6.0, 0, 0), false, true) == "licht", "die Helmlampe weckt den Stehenden")
	pruefe(Grusel.weckt(false, z, Vector3(1.8, 0, 0), false, false) == "nah", "wer ihn fast berührt, weckt ihn auch ohne Licht")
	pruefe(Grusel.weckt(false, z, Vector3(1.0, 4.0, 0), false, true) == "", "eine Etage höher weckt niemanden")
	var lampe := Vector3(0, 1.6, 0)
	pruefe(Grusel.im_kegel(lampe, Vector3.FORWARD, Vector3(0, 1.2, -10.0), 24.0, 27.0), "geradeaus im Kegel der Lampe")
	pruefe(not Grusel.im_kegel(lampe, Vector3.FORWARD, Vector3(0, 1.2, -16.0), 24.0, 27.0), "am Ende der Reichweite ist das Licht zu schwach")
	pruefe(not Grusel.im_kegel(lampe, Vector3.FORWARD, Vector3(9.0, 1.2, -8.0), 24.0, 27.0), "neben dem Kegel bleibt er im Dunkeln")
	pruefe(not Grusel.im_kegel(lampe, Vector3.FORWARD, Vector3(0, 1.2, 6.0), 24.0, 27.0), "hinter der Lampe ist kein Licht")
	# Schreckmomente: je Lage ein anderer, mitten im Kampf keiner
	pruefe(Grusel.schreck_fuer(5.0, false, true, 0.5) == "", "mitten in der Jagd kein Schreckmoment")
	pruefe(Grusel.schreck_fuer(10.0, false, false, 0.5) == "stille", "Zombies nah, aber ahnungslos: Stille vor dem Angriff")
	pruefe(Grusel.schreck_fuer(INF, true, false, 0.2) == "atem" and Grusel.schreck_fuer(INF, true, false, 0.8) == "fluestern", "im Dunkeln: Atem im Nacken oder Flüstern")
	pruefe(Grusel.schreck_fuer(INF, false, false, 0.2) == "fluestern" and Grusel.schreck_fuer(INF, false, false, 0.9) == "klopfen", "im Licht: Flüstern oder Klopfzeichen")
	pruefe(Grusel.SCHRECK_PAUSE.x >= 30.0, "Schreckmomente bleiben selten (dosiert)")
	# Platz für einen Lauernden
	var gleis := BunkerPlan.gleis_punkte()
	var frei := Vector3(3.0, 0, 5.0)
	while not Grusel.platz_taugt(frei, [], [], [], gleis) and frei.x < 60.0:
		frei.x += 1.0
	pruefe(Grusel.platz_taugt(frei, [frei + Vector3(20, 0, 0)], [frei + Vector3(0, 0, 9)], [frei + Vector3(4, 0, 0)], gleis), "ein freier Platz taugt")
	pruefe(not Grusel.platz_taugt(frei, [frei + Vector3(8, 0, 0)], [], [], gleis), "nicht in der Nähe eines Spielers")
	pruefe(not Grusel.platz_taugt(frei, [], [frei + Vector3(3, 0, 0)], [], gleis), "nicht neben einem anderen Lauernden")
	pruefe(not Grusel.platz_taugt(frei, [], [], [frei + Vector3(1, 0, 1)], gleis), "nicht vor einem Einstieg")
	pruefe(not Grusel.platz_taugt(gleis[3], [], [], [], gleis), "nicht auf dem Gleis")
	# Ereignisse der Grube
	var arten := {}
	for i in 40:
		var art := Grusel.ereignis_fuer(false, false, false, "", i / 40.0)
		arten[art] = true
		pruefe(art in Grusel.EREIGNISSE, "Ereignis %s gibt es" % art)
	pruefe(arten.has("steinschlag") and arten.has("grubengas") and not arten.has("wasser") and not arten.has("kristallsingen"), "ohne Kristalle und fern vom Grund: nur Steinschlag und Gas (%s)" % [arten.keys()])
	arten.clear()
	for i in 40:
		arten[Grusel.ereignis_fuer(true, true, true, "steinschlag", i / 40.0)] = true
	pruefe(arten.has("wasser") and arten.has("kristallsingen") and not arten.has("steinschlag"), "am Kratergrund steigt auch das Wasser, und nichts kommt zweimal hintereinander (%s)" % [arten.keys()])
	pruefe(Grusel.EREIGNIS_PAUSE.x >= 60.0 and Grusel.STEINSCHLAG_WARNUNG >= 1.5, "Ereignisse sind selten und kündigen sich an")
	# Strom-Show: Station für Station
	pruefe(Grusel.strom_verzug(0) > 0.0 and Grusel.strom_verzug(3) > Grusel.strom_verzug(2), "die Stationen schalten nacheinander")
	pruefe(Grusel.strom_verzug(9) < 7.0, "nach wenigen Sekunden brennt die ganze Grube")
	# Klänge sind gebacken
	for art: String in Gruselklang.ARTEN:
		var klang := Klang.grusel(art)
		pruefe(ResourceLoader.exists(Gruselklang.pfad(art)) and klang != null and absf(klang.get_length() - float(Gruselklang.ARTEN[art])) < 0.1, "Gruselklang „%s“ ist gebacken" % art)
	# verwest: grauer, fahler, die Sorte selbst bleibt unberührt
	var frisch: Dictionary = ZombieKoerper.SORTEN["kumpel"]
	var haut_davor: Color = frisch.haut
	var alt := ZombieKoerper.verwesen(frisch)
	pruefe(alt.get("verwest", false) and not frisch.has("verwest") and (frisch.haut as Color) == haut_davor, "verwesen ändert die Sorte nicht")
	pruefe((alt.haut as Color).s < haut_davor.s + 0.001 and (alt.hose as Color).v < (frisch.hose as Color).v, "verweste Haut ist fahl, die Kluft dunkler")
	pruefe(float(Kopflampe.GRUBENLAMPE.reichweite) < 1.0 and float(Kopflampe.GRUBENLAMPE.energie) < 1.0, "die Grubenlampe ist schwächer als die Kopflampe der Anzugstation")


func teste_quest() -> void:
	# Geheimquest „Die letzte Schicht“: Zahlen je Partie gewürfelt, kein Schieber steht schon richtig
	var zufall := RandomNumberGenerator.new()
	for saat in 30:
		zufall.seed = saat
		var w := LetzteSchicht.new()
		w.wuerfeln(zufall)
		var gut := w.folge_soll.size() == LetzteSchicht.STAEBE and w.folge_soll != [1, 2, 3, 4]
		for name: String in LetzteSchicht.SCHIEBER:
			var soll: int = w.schieber_soll[name]
			var ist: int = w.schieber_ist[name]
			gut = gut and soll >= 1 and soll <= LetzteSchicht.STUFEN and ist >= 1 and ist <= LetzteSchicht.STUFEN and ist != soll
		for n in range(1, LetzteSchicht.STAEBE + 1):
			gut = gut and w.folge_soll.count(n) == 1
		if not gut:
			pruefe(false, "Würfel %d: Schieber %s/%s, Folge %s" % [saat, w.schieber_soll, w.schieber_ist, w.folge_soll])
	zufall.seed = 4
	var q := LetzteSchicht.new()
	q.wuerfeln(zufall)
	pruefe(q.schritt == LetzteSchicht.Schritt.VERBORGEN and q.zettel().is_empty(), "die Quest ist am Anfang verborgen (kein Eintrag im Schichtzettel)")
	pruefe(q.haspel_hindernis() == "Verriegelt" and not q.haspel_anwerfen(), "die Haspel ist verriegelt")
	# Tonbänder: sechs Stück, jedes in einer anderen Station, alle Zahlen der Partie stehen auf den Bändern
	var raeume := {}
	var alles := ""
	for i in LetzteSchicht.BAENDER.size():
		var band: Dictionary = LetzteSchicht.BAENDER[i]
		raeume[band.raum] = true
		pruefe(BunkerPlan.raum(String(band.raum)).get("etage", 0) == 0, "Band %d liegt in der Kristallgrube (%s)" % [i + 1, band.raum])
		pruefe(Englisch.TEXTE.has(String(band.titel)), "Band %d: Titel ist übersetzt" % (i + 1))
		for zeile: String in band.zeilen:
			pruefe(Englisch.TEXTE.has(zeile), "Band %d: Zeile ist übersetzt (%s)" % [i + 1, zeile.left(30)])
			if Englisch.TEXTE.has(zeile):
				for platz in ["{brecher}", "{turbine}", "{reaktor}", "{f1}", "{f2}", "{f3}", "{f4}"]:
					pruefe(zeile.count(platz) == String(Englisch.TEXTE[zeile]).count(platz), "Band %d: %s auch im englischen Text" % [i + 1, platz])
		for zeile in q.band_zeilen(i):
			pruefe(not zeile.contains("{"), "Band %d: alle Platzhalter gefüllt (%s)" % [i + 1, zeile.left(30)])
			alles += zeile + "\n"
	pruefe(raeume.size() == LetzteSchicht.BAENDER.size(), "jedes Tonband liegt in einer anderen Station")
	for platz in ["{brecher}", "{turbine}", "{reaktor}", "{f1}", "{f2}", "{f3}", "{f4}"]:
		var n := 0
		for band: Dictionary in LetzteSchicht.BAENDER:
			for zeile: String in band.zeilen:
				n += zeile.count(platz)
		pruefe(n >= 1, "die Bänder nennen %s" % platz)
	pruefe(LetzteSchicht.zeilen_dauer("Kurz.") >= 2.5 and LetzteSchicht.zeilen_dauer("x".repeat(300)) <= 8.5, "eine Zeile steht lang genug zum Lesen, aber nicht ewig")
	pruefe(q.band_hoeren(2) and q.schritt == LetzteSchicht.Schritt.SUCHEN and not q.band_hoeren(2), "das erste Band deckt die Quest auf, zweimal Hören zählt einmal")
	pruefe(q.zettel().size() == 4 and q.zettel()[1].contains("1/6"), "Schichtzettel zählt die Bänder (%s)" % [q.zettel()])
	# Schieber: weiterdrehen bis zur Stellung vom Band, dann rasten sie ein
	var drehungen := 0
	for name: String in LetzteSchicht.SCHIEBER:
		var vorher: int = q.schieber_ist[name]
		pruefe(q.rad_drehen(name) == vorher % LetzteSchicht.STUFEN + 1, "Schieber %s dreht eine Stellung weiter, nach 5 kommt 1" % name)
		while q.schieber_ist[name] != q.schieber_soll[name] and drehungen < 40:
			q.rad_drehen(name)
			drehungen += 1
	pruefe(q.schieber_stehen() and q.schieber_fertig, "alle drei Schieber richtig: eingerastet")
	var stand: int = q.schieber_ist.brecher
	pruefe(q.rad_drehen("brecher") == stand and q.schieber_fertig, "eingerastete Schieber drehen nicht mehr")
	pruefe(q.haspel_hindernis() == "Die Ader hält das Seil fest" and q.schritt == LetzteSchicht.Schritt.SUCHEN, "ohne Tonfolge hält die Ader das Seil")
	# Tonfolge: falscher Stab = Misston und von vorn
	var falsch := q.folge_soll[1] if q.folge_soll[1] != q.folge_soll[0] else q.folge_soll[2]
	pruefe(q.stab_schlagen(falsch) == "falsch" and q.folge_ist.is_empty(), "falscher erster Stab: Misston")
	pruefe(q.stab_schlagen(q.folge_soll[0]) == "weiter" and q.stab_schlagen(q.folge_soll[0]) == "falsch" and q.folge_ist.is_empty(), "mittendrin falsch: die Folge beginnt von vorn")
	for i in LetzteSchicht.STAEBE:
		var antwort := q.stab_schlagen(q.folge_soll[i])
		pruefe(antwort == ("richtig" if i == LetzteSchicht.STAEBE - 1 else "weiter"), "Stab %d der Folge: %s" % [i + 1, antwort])
	pruefe(q.folge_fertig and q.stab_schlagen(1) == "stumm", "nach der Folge bleiben die Stäbe stumm")
	pruefe(q.haspel_frei() and q.schritt == LetzteSchicht.Schritt.HASPEL and q.haspel_hindernis() == "", "Schieber und Folge: die Haspel ist frei")
	# andere Reihenfolge: erst die Folge, dann die Schieber
	var q2 := LetzteSchicht.new()
	zufall.seed = 11
	q2.wuerfeln(zufall)
	for n: int in q2.folge_soll.duplicate():
		q2.stab_schlagen(n)
	pruefe(q2.folge_fertig and q2.haspel_hindernis() == "Kein Druck: Die Schieber stehen falsch", "nur die Folge: kein Druck auf der Leitung")
	for text in ["Verriegelt", "Kein Druck: Die Schieber stehen falsch", "Die Ader hält das Seil fest"]:
		pruefe(Englisch.TEXTE.has(text), "englischer Text für „%s“" % text)
	# Haspel: läuft nur unter Aufsicht, sonst läuft das Seil zurück
	pruefe(q.haspel_anwerfen() and q.schritt == LetzteSchicht.Schritt.VERTEIDIGEN and q.haspel_hindernis() == "-", "die Haspel läuft an, zweimal anwerfen geht nicht")
	pruefe(is_equal_approx(LetzteSchicht.haspel_schritt(10.0, 1.0, true), 11.0), "mit jemandem daneben läuft das Seil")
	pruefe(is_equal_approx(LetzteSchicht.haspel_schritt(10.0, 1.0, false), 10.0 - LetzteSchicht.HASPEL_RUECKLAUF), "ohne Aufsicht läuft es zurück, aber langsamer")
	pruefe(LetzteSchicht.haspel_schritt(0.1, 1.0, false) == 0.0 and LetzteSchicht.haspel_schritt(LetzteSchicht.HASPEL_DAUER - 0.1, 1.0, true) == LetzteSchicht.HASPEL_DAUER, "… zwischen null und der vollen Dauer")
	q.haspel_oben()
	pruefe(q.schritt == LetzteSchicht.Schritt.OBERSTEIGER, "Seil oben: der Obersteiger")
	q.ader_zerschlagen()
	pruefe(q.schritt == LetzteSchicht.Schritt.OBERSTEIGER, "die Ader fällt nicht vor dem Obersteiger")
	q.obersteiger_gefallen()
	pruefe(q.schritt == LetzteSchicht.Schritt.MUTTERADER, "Obersteiger gefallen: die Mutterader")
	q.ader_zerschlagen()
	pruefe(q.schritt == LetzteSchicht.Schritt.SIEG and q.zettel() == PackedStringArray(["Die Grube schweigt"]), "Mutterader zerschlagen: Sieg")
	for s in [LetzteSchicht.Schritt.SUCHEN, LetzteSchicht.Schritt.HASPEL, LetzteSchicht.Schritt.VERTEIDIGEN, LetzteSchicht.Schritt.OBERSTEIGER, LetzteSchicht.Schritt.MUTTERADER, LetzteSchicht.Schritt.SIEG]:
		var z := LetzteSchicht.new()
		z.schritt = s
		for zeile in z.zettel():
			var roh := zeile
			pruefe(z.zettel(func(t: String) -> String: return "#" + t)[0].begins_with("#"), "Schichtzettel wird übersetzt (%s)" % roh)
			break
	for text in ["Die letzte Schicht", "· Tonbänder %d/%d", "· Schieber: stehen", "· Schieber: %d von %d richtig", "· Tonfolge: geschlagen", "· Tonfolge: offen",
			"· Die Haspel auf der Förderinsel ist frei", "· Bleib bei der Haspel", "· Bleib bei der Haspel: %d %%", "· Der Obersteiger", "· Die Mutterader", "Die Grube schweigt",
			"Tonband abspielen", "Das Band läuft", "Klangstab %d anschlagen", "Schieber stellen (steht auf %d)", "Misston. Die Grube hat es gehört.", "Die Ader schweigt.",
			"Die Schieber stehen. Druck auf der Leitung.", "Die Haspel auf der Förderinsel ist frei.", "Die Haspel läuft. Bleib bei ihr.",
			"Der Pfropfen ist gezogen. Etwas kommt mit herauf.", "Unter dir regt sich die Ader.", "Die Mutterader erwacht", "Das Herz liegt frei",
			"Die Ader bäumt sich auf", Questwerk.SIEG_TEXT, Mutterader.NAME, Mutterader.TITEL, Mutterader.HINWEIS]:
		pruefe(Englisch.TEXTE.has(text), "englischer Text für „%s“" % text)
	# Mutterader: drei Phasen, das Herz fällt je Phase nie unter die Schwelle
	pruefe(LetzteSchicht.ader_phase(1.0) == 0 and LetzteSchicht.ader_phase(0.66) == 1 and LetzteSchicht.ader_phase(0.5) == 1 and LetzteSchicht.ader_phase(0.2) == 2, "Phasen der Ader nach ihrem Leben")
	pruefe(is_equal_approx(LetzteSchicht.ader_treffer(1000.0, 1000.0, 5000.0, 0), 660.0), "Phase 1: ein Riesentreffer endet an der Schwelle")
	pruefe(is_equal_approx(LetzteSchicht.ader_treffer(660.0, 1000.0, 5000.0, 1), 330.0) and LetzteSchicht.ader_treffer(330.0, 1000.0, 5000.0, 2) == 0.0, "Phase 2 bis zur nächsten Schwelle, Phase 3 bis null")
	pruefe(is_equal_approx(LetzteSchicht.ader_treffer(900.0, 1000.0, 100.0, 0), 800.0), "ein gewöhnlicher Treffer zählt voll")
	pruefe(LetzteSchicht.KNOTEN_LEBEN.size() == 3 and LetzteSchicht.SAAT_PAUSE.size() == 3 and LetzteSchicht.SAAT_ANZAHL.size() == 3 and LetzteSchicht.PULS_PAUSE.size() == 3
		and LetzteSchicht.ADER_BRUT.size() == 3 and LetzteSchicht.ADER_BRUT_PAUSE.size() == 3 and Mutterader.FARBEN.size() == 3, "jede Phase hat ihre Zahlen")
	pruefe(LetzteSchicht.SAAT_ANZAHL[2] > LetzteSchicht.SAAT_ANZAHL[0] and LetzteSchicht.PULS_PAUSE[2] < LetzteSchicht.PULS_PAUSE[0] and LetzteSchicht.KNOTEN_LEBEN[2] > LetzteSchicht.KNOTEN_LEBEN[0],
		"spätere Phasen sind härter")
	pruefe(Mutterader.KNOTEN_ORTE.size() >= LetzteSchicht.KNOTEN + 2, "mehr Plätze für Knoten als Knoten")
	# Pulswelle: ein Ring, über den man springt
	pruefe(LetzteSchicht.puls_trifft(10.0, 10.2, 0.0) and not LetzteSchicht.puls_trifft(10.0, 13.0, 0.0), "die Pulswelle trifft nur an ihrem Ring")
	pruefe(not LetzteSchicht.puls_trifft(10.0, 10.0, LetzteSchicht.PULS_SPRUNG + 0.1), "wer springt, den trifft sie nicht")
	pruefe(LetzteSchicht.PULS_WEITE / LetzteSchicht.PULS_TEMPO < LetzteSchicht.PULS_PAUSE[2], "eine Welle ist ausgelaufen, bevor die nächste kommt")
	# Kristallsaat: zielt voraus, weitere Sporne in einer Reihe
	zufall.seed = 3
	var orte := LetzteSchicht.saat_orte(Vector3(0, 0, 0), Vector3(4.0, 0, 0), 5, zufall)
	pruefe(orte.size() == 5 and orte[0].x > 2.0 and absf(orte[0].z) < 0.01, "die Saat zielt dorthin, wo der Läufer gleich ist (%s)" % orte[0])
	var abstand := 99.0
	for i in orte.size():
		for k in range(i + 1, orte.size()):
			abstand = minf(abstand, orte[i].distance_to(orte[k]))
	pruefe(abstand > 1.0, "die Sporne stehen nicht aufeinander (%.1f m)" % abstand)
	pruefe(LetzteSchicht.saat_orte(Vector3(5, 0, 5), Vector3.ZERO, 1, zufall)[0].is_equal_approx(Vector3(5, 0, 5)), "wer steht, bekommt sie unter die Füße")
	pruefe(LetzteSchicht.SAAT_WARNUNG >= 1.0, "die Saat kündigt sich mindestens eine Sekunde an")
	# Zwischenbosse: Schichtführer zwei Wellen vor jeder Bosswelle; Obersteiger nur über die Quest
	pruefe(Wellen.ist_zwischenwelle(Wellen.BOSS_AB - Wellen.ZWISCHEN_VOR) and Wellen.ist_zwischenwelle(Wellen.BOSS_AB - Wellen.ZWISCHEN_VOR + Wellen.BOSS_ALLE), "Zwischenwellen: Welle 3, 8, …")
	var gemischt := false
	for w in range(1, 40):
		gemischt = gemischt or (Wellen.ist_zwischenwelle(w) and Wellen.ist_bosswelle(w))
	pruefe(not gemischt and not Wellen.ist_zwischenwelle(1) and not Wellen.ist_zwischenwelle(Wellen.BOSS_AB), "nie Zwischenboss und Boss in derselben Welle")
	for art: String in ["schichtfuehrer", "obersteiger"]:
		var d: Dictionary = Bosse.ARTEN[art]
		pruefe(not Bosse.ETAGEN.has(art), "%s kommt nicht als Etagen-Boss" % art)
		pruefe(ZombieKoerper.SORTEN.has(art) and Montur.SORTEN.has(art), "%s hat Aussehen und Ausrüstung" % art)
		pruefe(Englisch.TEXTE.has(String(d.name)) and Englisch.TEXTE.has(String(d.titel)) and Englisch.TEXTE.has(String(d.text)) and Englisch.TEXTE.has(Bosse.ansage(art)),
			"%s: Name, Titel, Hinweis und Ansage auf Englisch" % art)
	pruefe(Bosse.punkte_fuer("schichtfuehrer") < Bosse.punkte_fuer("grubenvogt") and Bosse.splitter_fuer("schichtfuehrer") < Bosse.splitter_fuer("grubenvogt"), "der Zwischenboss bringt weniger als ein Etagen-Boss")
	pruefe(float(Bosse.ARTEN.schichtfuehrer.leben) < float(Bosse.ARTEN.grubenvogt.leben) * 0.5 and float(Bosse.ARTEN.obersteiger.leben) > float(Bosse.ARTEN.grubenvogt.leben), "Schichtführer klein, Obersteiger größer als der Grubenvogt")
	pruefe(Bosse.ansage("grubenvogt").contains("%s") and Bosse.ansage("gibtsnicht").contains("%s"), "Etagen-Bosse behalten die Ansage „Bosswelle: …“")
	# Klänge der Quest sind gebacken
	for art: String in Questklang.ARTEN:
		pruefe(ResourceLoader.exists("res://klang/gebacken/quest_%s.wav" % art), "Questklang gebacken: %s" % art)


## Verwaltungs-Grusel der Zeche (grusel/verwaltung.gd), Lohnbuchhalter und Betriebsführer: Zahlen, Texte, Wahl.
func teste_verwaltung() -> void:
	# Anrufe: erst die Geschichte der Reihe nach, dann Spuk; alles übersetzt
	pruefe(Verwaltung.ANRUFE.size() >= 5 and Verwaltung.anruf(0, 0.9) == Verwaltung.ANRUFE[0] and Verwaltung.anruf(2, 0.1) == Verwaltung.ANRUFE[2],
		"Anrufe der Geschichte kommen der Reihe nach")
	pruefe(Verwaltung.SPUK_ANRUFE.has(Verwaltung.anruf(Verwaltung.ANRUFE.size(), 0.99)) and not Verwaltung.ist_geschichte(Verwaltung.ANRUFE.size()),
		"danach ruft nur noch Spuk an")
	var fehlt := []
	for anruf: Dictionary in Verwaltung.ANRUFE + Verwaltung.SPUK_ANRUFE:
		for t: String in [String(anruf.wer)] + Array(anruf.zeilen):
			if not Englisch.TEXTE.has(t):
				fehlt.append(t)
	for lage: String in Verwaltung.DURCHSAGEN:
		for t: String in Verwaltung.DURCHSAGEN[lage]:
			if not Englisch.TEXTE.has(t):
				fehlt.append(t)
	for fs: Dictionary in Verwaltung.FERNSCHREIBEN:
		for t: String in [String(fs.kopf), String(fs.text)]:
			if not Englisch.TEXTE.has(t):
				fehlt.append(t)
	for t: String in ["Abheben", "Telefon", "Durchsage", "Fernschreiben lesen", "HINTER DIR", "ABGELEHNT", "Lohnabzug: −%d", "Lohn zurück: +%d"]:
		if not Englisch.TEXTE.has(t):
			fehlt.append(t)
	pruefe(fehlt.is_empty(), "Anrufe, Durchsagen und Fernschreiben auch auf Englisch (%s)" % [fehlt])
	pruefe(Verwaltung.durchsage("ruhe", "", 0.0) != Verwaltung.durchsage("ruhe", Verwaltung.durchsage("ruhe", "", 0.0), 0.0),
		"nie zweimal dieselbe Durchsage hintereinander")
	pruefe(Verwaltung.DURCHSAGEN.welle.has(Verwaltung.durchsage("welle", "", 0.5)) and Verwaltung.DURCHSAGEN.ruhe.has(Verwaltung.durchsage("gibtsnicht", "", 0.5)),
		"Durchsage passend zur Lage (unbekannte Lage: Ruhe)")
	pruefe(Verwaltung.fernschreiben(0) == Verwaltung.FERNSCHREIBEN[0] and Verwaltung.fernschreiben(Verwaltung.FERNSCHREIBEN.size()).is_empty(),
		"Fernschreiben der Reihe nach, dann keins mehr")
	# Telefon: nicht direkt neben dem Spieler, nicht zu weit, nur auf seiner Etage und nur wache
	var sp := Vector3(0, 12, 0)
	var orte := [Vector3(2, 13.25, 0), Vector3(12, 13.25, 0), Vector3(40, 13.25, 0), Vector3(10, 1.25, 0), Vector3(-15, 13.25, 0)]
	pruefe(Verwaltung.telefon_waehlen(orte, [true, true, true, true, true], sp, 0.0) == 1 and Verwaltung.telefon_waehlen(orte, [true, true, true, true, true], sp, 0.99) == 4,
		"es klingelt ein Telefon in passender Entfernung auf der Etage des Spielers")
	pruefe(Verwaltung.telefon_waehlen(orte, [true, false, true, true, false], sp, 0.5) == -1, "schlafende Telefone klingeln nicht")
	# Kamera: man muss nah davor stehen und hinsehen
	var schirm := Vector3(0, 13.9, -3)
	pruefe(Verwaltung.sieht_schirm(Vector3(0, 13.6, 0), Vector3(0, 0, -1), schirm, Vector3(0, 0, 1)), "wer vor dem Schirm steht und hinsieht, sieht die Kamera")
	pruefe(not Verwaltung.sieht_schirm(Vector3(0, 13.6, 0), Vector3(1, 0, 0), schirm, Vector3(0, 0, 1)), "wer wegsieht, nicht")
	pruefe(not Verwaltung.sieht_schirm(Vector3(0, 13.6, -6), Vector3(0, 0, 1), schirm, Vector3(0, 0, 1)), "von hinten sieht man das Bild nicht")
	pruefe(not Verwaltung.sieht_schirm(Vector3(0, 13.6, 9), Vector3(0, 0, -1), schirm, Vector3(0, 0, 1)), "zu weit weg auch nicht")
	# Lohnbuchhalter: zieht ab, aber nie mehr, als da ist; zurück gibt es mit Zuschlag
	pruefe(Verwaltung.lohnabzug(0) == 0 and Verwaltung.lohnabzug(10) == 10 and Verwaltung.lohnabzug(1000) == 120 and Verwaltung.lohnabzug(99999) == Verwaltung.LOHN_MAX,
		"Lohnabzug: ein Anteil, gerundet, nie mehr als der Stand, gedeckelt")
	pruefe(Verwaltung.lohn_zurueck(120) == 180, "wer ihn erwischt, bekommt den Lohn mit Zuschlag zurück")
	var lb: Dictionary = Spezialgegner.ARTEN.lohnbuchhalter
	pruefe(int(lb.etage) == 1 and ZombieKoerper.SORTEN.has("lohnbuchhalter") and Montur.SORTEN.lohnbuchhalter.any(func(e: Dictionary) -> bool: return e.get("ziel", "") == "kasse"),
		"der Lohnbuchhalter gehört zur Zeche und trägt eine Kassette als Schwachstelle")
	pruefe(Englisch.TEXTE.has(String(lb.name)) and Englisch.TEXTE.has(String(lb.text)), "Lohnbuchhalter übersetzt")
	# Belegschaft und Boss der Zeche
	pruefe(ZombieKoerper.ETAGEN[1].has("angestellter") and ZombieKoerper.ETAGEN[1].has("werkschuetzer"), "in der Zeche gehen Angestellte und Werkschutz um")
	pruefe(Bosse.fuer_etage(1) == "betriebsfuehrer" and Bosse.ARTEN.has("schaltwaerter"), "Boss der Zeche ist der Betriebsführer (der Schaltwärter bleibt als Art)")
	pruefe(Montur.SORTEN.betriebsfuehrer.any(func(e: Dictionary) -> bool: return e.get("ziel", "") == "stempel"), "der Betriebsführer trägt den Stempel als Schwachstelle")
	# Klänge des Verwaltungs-Grusels sind gebacken
	for art: String in ["klingeln", "gabel", "gong", "fernschreiber", "rauschen", "stempel", "kasse"]:
		pruefe(Gruselklang.ARTEN.has(art) and FileAccess.file_exists(Gruselklang.pfad(art)), "Klang %s gebacken" % art)


## Mechaniken der Zeche ohne Szene (werk/werk.gd): Grubensteuerung, Wachanlage, Wetterkanal.
func teste_werk() -> void:
	# Grubenwarte: acht Stationen der Kristallgrube, jede mit eigenem Bereich und Platz auf dem Grubenbild
	pruefe(Werk.STATIONEN.size() == 8, "acht Stationen am Wahlschalter")
	var bereiche := {}
	for i in Werk.STATIONEN.size():
		var st: Dictionary = Werk.STATIONEN[i]
		bereiche[st.bereich] = true
		pruefe(BunkerPlan.etage_des_bereichs(int(st.bereich)) == 0, "%s liegt in der Kristallgrube" % st.name)
		pruefe(Werk.station_von(int(st.bereich)) == i, "%s findet ihre Station wieder" % st.name)
		pruefe(Englisch.TEXTE.has(String(st.name)) and Englisch.TEXTE.has(String(st.name).to_upper()), "%s ist übersetzt" % st.name)
		pruefe(absf((st.lampe as Vector2).x) <= 5.0 and (st.lampe as Vector2).y > 1.1 and (st.lampe as Vector2).y < 4.4, "Lampe von %s liegt auf dem Grubenbild" % st.name)
	pruefe(bereiche.size() == 8, "jede Station ein anderer Bereich")
	pruefe(Werk.naechste(7) == 0 and Werk.naechste(2) == 3, "der Wahlschalter rastet rundum")
	pruefe(Werk.station_von(BunkerPlan.WERKSCHUTZ) == -1, "der Werkschutz ist keine Station der Grube")
	pruefe(Werk.lampe(0) == 0.0 and Werk.lampe(Werk.LAMPE_VOLL) == 1.0 and Werk.lampe(50) == 1.0 and Werk.lampe(4) > 0.0, "Lampen brennen nach der Zahl der Zombies")
	pruefe(Werk.schlag_schaden(200.0, 5000.0, false) > 200.0, "Schlagwetter fällt normale Zombies")
	pruefe(is_equal_approx(Werk.schlag_schaden(200.0, 5000.0, true), 5000.0 * Werk.SCHLAG_BOSS), "Bosse verlieren nur einen Teil")
	pruefe(Werk.hindernis_warte(false, false, 3, -1, false) == "Die Warte hat keinen Strom", "ohne Strom schaltet die Warte nichts")
	pruefe(Werk.hindernis_warte(true, false, 3, 3, true) == "", "Wettertüren gehen immer, auch während der Zündung")
	pruefe(Werk.hindernis_warte(true, true, 3, 2, true) == "Die Zündung läuft", "keine zweite Zündung, solange eine läuft")
	pruefe(Werk.hindernis_warte(true, true, 3, 3, false) == "Erst in der nächsten Welle wieder", "Schlagwetter einmal je Welle")
	pruefe(Werk.hindernis_warte(true, true, 4, 3, false) == "", "in der nächsten Welle wieder Schlagwetter")
	# Wachanlage
	pruefe(Werk.hindernis_alarm(false, false, 2, -1) == "Die Anlage hat keinen Strom", "Selbstschuss braucht Strom")
	pruefe(Werk.hindernis_alarm(true, true, 2, 2) == "Die Anlage schießt schon", "kein zweiter Alarm, solange sie schießt")
	pruefe(Werk.hindernis_alarm(true, false, 2, 2) == "Erst in der nächsten Welle wieder", "Alarm einmal je Welle")
	pruefe(Werk.hindernis_alarm(true, false, 3, 2) == "", "in der nächsten Welle wieder Alarm")
	var k := Konto.new()
	k.ohne_punkte = true
	pruefe(k.fuer_treffer(&"kopf", true) == 0 and k.stand == Konto.START, "Treffer der Anlage bringen keine Punkte")
	k.ohne_punkte = false
	pruefe(k.fuer_treffer(&"kopf", true) > 0, "danach zählen Treffer wieder")
	# Wasserwerfer: Strom und Tank, Kegel, Stoß nimmt mit der Weite ab, Elite steht fester
	pruefe(Werk.hindernis_wasser(false, 1.0) == "Die Pumpe hat keinen Strom", "ohne Strom spritzt der Wasserwerfer nicht")
	pruefe(Werk.hindernis_wasser(true, 0.0) == "Der Tank ist leer", "leerer Tank spritzt nicht")
	pruefe(Werk.hindernis_wasser(true, 0.2) == "", "mit Strom und Wasser spritzt er")
	var duese := Vector3(1, 1, 1)
	pruefe(is_equal_approx(Werk.im_strahl(duese, Vector3.FORWARD, 20.0, duese + Vector3(0.3, 0, -6.0)), 6.0), "mitten im Strahl: Abstand 6 m")
	pruefe(Werk.im_strahl(duese, Vector3.FORWARD, 20.0, duese + Vector3(0, 0, 2.0)) < 0.0, "hinter der Düse trifft er nicht")
	pruefe(Werk.im_strahl(duese, Vector3.FORWARD, 20.0, duese + Vector3(3.0, 0, -4.0)) < 0.0, "neben dem Kegel trifft er nicht")
	pruefe(Werk.im_strahl(duese, Vector3.FORWARD, 5.0, duese + Vector3(0, 0, -7.0)) < 0.0, "hinter der Wand trifft er nicht")
	pruefe(Werk.im_strahl(duese, Vector3.FORWARD, 40.0, duese + Vector3(0, 0, -Werk.WASSER_WEITE - 1.0)) < 0.0, "weiter als die Weite reicht er nicht")
	pruefe(Werk.strahl_radius(10.0) > Werk.strahl_radius(1.0), "der Strahl weitet sich auf")
	pruefe(Werk.wasser_stoss(1.0, false) > Werk.wasser_stoss(12.0, false), "aus der Nähe drückt er stärker")
	pruefe(Werk.wasser_stoss(4.0, true) < Werk.wasser_stoss(4.0, false), "Elite steht fester")
	pruefe(Werk.wasser_stoss(Werk.WASSER_WEITE, false) >= 3.0, "auch am Ende stößt er noch spürbar")
	pruefe(Werk.WASSER_START > 0.0 and Werk.WASSER_START < 1.0 and Werk.WASSER_TANK >= 10.0, "zu Beginn ein Teil im Tank, voll hält er lange")
	for t: String in ["Wasserwerfer bedienen", "Wassertank füllen", "Der Tank ist voll", "Der Tank ist leer",
			"Die Pumpe hat keinen Strom", "Am Wasserwerfer steht schon einer", "Wasserwerfer: %s spritzt, %s steigt ab", "TANK %d %%", "KEIN STROM"]:
		pruefe(Englisch.TEXTE.has(t), "„%s“ ist übersetzt" % t)
	# Schießbahn (Waffenkammer): Wertung, Tempo, Lohn je Welle, Bestenliste, Würfel
	pruefe(Werk.hindernis_bahn(false, false) == "Die Schießbahn hat keinen Strom" and Werk.hindernis_bahn(true, true) == "Die Bahn läuft"
		and Werk.hindernis_bahn(true, false) == "", "die Schießbahn braucht Strom und startet nur, wenn sie steht")
	pruefe(Werk.bahn_offen(Werk.BAHN_DAUER) < Werk.bahn_offen(0.0) and Werk.bahn_takt(Werk.BAHN_DAUER) < Werk.bahn_takt(0.0)
		and Werk.bahn_offen(Werk.BAHN_DAUER) >= 0.9, "die Scheiben kommen schneller und bleiben kürzer, aber nie unter 0,9 s")
	pruefe(Werk.bahn_wertung("zombie", true, 1.0) > Werk.bahn_wertung("zombie", false, 1.0)
		and Werk.bahn_wertung("zombie", false, 0.2) == Werk.BAHN_RUMPF + Werk.BAHN_FLINK_BONUS
		and Werk.bahn_wertung("kumpel", true, 0.1) == Werk.BAHN_KUMPEL and Werk.BAHN_KUMPEL < 0, "Kopf zählt mehr, flink gibt mehr, Kumpel kostet")
	pruefe(Werk.bahn_lohn(Werk.BAHN_SILBER - 1) == 0 and Werk.bahn_lohn(Werk.BAHN_SILBER) == 1 and Werk.bahn_lohn(Werk.BAHN_GOLD) == 2,
		"Silber = ein Rohkristall, Gold = zwei")
	# erreichbar: etwa 40 Scheiben in 30 s, davon ~82 % Zombies; Gold braucht Köpfe, Silber reicht mit Rumpf
	var scheiben_zahl := 0
	var t_bahn := 0.2
	while t_bahn < Werk.BAHN_DAUER:
		scheiben_zahl += 1
		t_bahn += Werk.bahn_takt(t_bahn)
	var zombies_bahn := int(scheiben_zahl * (1.0 - Werk.BAHN_KUMPEL_ANTEIL))
	pruefe(zombies_bahn * Werk.BAHN_RUMPF >= Werk.BAHN_SILBER and zombies_bahn * Werk.BAHN_RUMPF < Werk.BAHN_GOLD
		and zombies_bahn * Werk.BAHN_KOPF > Werk.BAHN_GOLD * 1.5, "Silber geht mit Rumpftreffern, Gold nur mit Köpfen (%d Scheiben)" % scheiben_zahl)
	var bestliste: Array = []
	for p_bahn: int in [200, 450, 300, 100, 380, 50]:
		Werk.bahn_eintragen(bestliste, p_bahn, 1)
	pruefe(bestliste.size() == Werk.BAHN_LISTE and int(bestliste[0].punkte) == 450 and int(bestliste[-1].punkte) == 100
		and Werk.bahn_eintragen(bestliste, 10, 2) == -1 and Werk.bahn_eintragen(bestliste, 500, 2) == 0, "die Bestenliste sortiert und hält fünf")
	var wuerfel := RandomNumberGenerator.new()
	wuerfel.seed = 3
	var kumpel_zwei := false
	for i in 200:
		var w: Array = Werk.bahn_naechste(wuerfel, [0, 1, 2] as Array[int], true)
		kumpel_zwei = kumpel_zwei or w[1] == "kumpel"
	pruefe(not kumpel_zwei and Werk.bahn_naechste(wuerfel, [] as Array[int], false)[0] == -1, "nie zwei Kumpel zugleich, ohne freie Scheibe keine")
	for t: String in ["Schießbahn starten", "Die Schießbahn hat keinen Strom", "Die Bahn läuft", "Kumpel getroffen! %d", "Schießbahn: %d Punkte",
			"Gold", "Silber", "Lohn dieser Welle schon abgeholt", "Neuer Bestwert!", "ZEIT", "PUNKTE", "BESTWERT", "BESTENLISTE", "ACHTUNG",
			"BEREIT", "AUS", "%d.   %d   ·   WELLE %d", "SCHIESSBAHN · NUR MIT GEHÖRSCHUTZ", "+%d Rohkristall"]:
		pruefe(Englisch.TEXTE.has(t), "„%s“ ist übersetzt" % t)
	for t: String in ["Station wählen: %s", "Wettertüren schließen: %s", "Schlagwetter zünden: %s", "Alarm auslösen: Selbstschussanlagen",
			"In den Wetterkanal steigen", "Aussteigen: %s", "Die Anlage hat keinen Strom", "Die Warte hat keinen Strom"]:
		pruefe(Englisch.TEXTE.has(t), "„%s“ ist übersetzt" % t)
	# Wetterkanal: Weg, Länge, Ausstiege auf dem Weg, über allen Decken, unter der Chefetage
	var laenge := Werk.kanal_laenge()
	pruefe(absf(laenge - (30.8 + 62.6)) < 0.01, "der Wetterkanal ist %.1f m lang" % laenge)
	pruefe(Werk.kanal_punkt(0.0).is_equal_approx(Vector3(-13.3, Werk.KANAL_Y, 24.6)) and Werk.kanal_punkt(laenge + 5.0).is_equal_approx(Vector3(17.5, Werk.KANAL_Y, -38.0)),
		"der Weg beginnt an der Wetterwarte und endet im Werkschutz")
	pruefe(absf(Werk.kanal_s(Vector2(Werk.kanal_punkt(40.0).x, Werk.kanal_punkt(40.0).z)) - 40.0) < 0.01, "Weg und Ort passen zueinander")
	pruefe(Werk.kanal_richtung(10.0).is_equal_approx(Vector3.RIGHT) and Werk.kanal_richtung(50.0).is_equal_approx(Vector3.FORWARD), "erst nach Osten, dann nach Norden")
	pruefe(BunkerPlan.etage_von(Werk.KANAL_Y) == 1 and BunkerPlan.etage_von(Werk.KANAL_Y + Werk.KANAL_KOPF) == 1, "im Kanal ist man auf der Etage der Zeche")
	pruefe(Werk.KANAL_Y + 1.1 < BunkerPlan.ETAGE_HOEHE * 2.0, "der Kanal bleibt unter der Chefetage")
	var zu_tief := ""
	var w := 0.0
	while w <= laenge:
		var p := Werk.kanal_punkt(w)
		for raum: Dictionary in BunkerPlan.RAEUME:
			if int(raum.get("etage", 0)) == 1 and (raum.rechteck as Rect2).grow(Werk.KANAL_BREITE / 2.0).has_point(Vector2(p.x, p.z)):
				if BunkerPlan.ETAGE_HOEHE + float(raum.hoehe) + 0.5 > Werk.KANAL_Y - 0.04:
					zu_tief += " %s bei %.0f m" % [raum.name, w]
		w += 0.5
	pruefe(zu_tief.is_empty(), "der Kanal liegt über allen Decken (%s)" % zu_tief)
	for a: Dictionary in Werk.KANAL_AUSSTIEGE:
		var s := Werk.kanal_s(a.kanal)
		var p := Werk.kanal_punkt(s)
		pruefe(Vector2(p.x, p.z).distance_to(a.kanal) < 0.01, "Ausstieg %s liegt am Kanal" % a.name)
		pruefe(BunkerPlan.bereich_nahe(Vector3(a.leiter.x + a.wand.x, BunkerPlan.ETAGE_HOEHE, a.leiter.y + a.wand.y)) == int(a.bereich), "die Leiter zu %s steht im Raum" % a.name)
		pruefe(Englisch.TEXTE.has(String(a.name)), "%s ist übersetzt" % a.name)
		var fuss := Vector3(a.leiter.x + a.wand.x * 0.5, BunkerPlan.ETAGE_HOEHE, a.leiter.y + a.wand.y * 0.5)
		for e: Dictionary in BunkerPlan.EINSTIEGE:
			var vor: Vector3 = (e.ort as Vector3) + (e.get("blick", Vector3.ZERO) as Vector3) * 0.75
			pruefe(Vector2(fuss.x - vor.x, fuss.z - vor.z).length() > 1.0 or absf(fuss.y - (e.ort as Vector3).y) > 3.0, "die Leiter zu %s steht keinem Einstieg im Weg" % a.name)
	# Kriechen: in Blickrichtung vor, gegen den Blick zurück, quer weiter wie zuvor, an den Enden Schluss
	var r: Array = Werk.kriechen(10.0, 1.0, Vector3(1, 0, 0), -1.0, 1.0)
	pruefe(is_equal_approx(float(r[0]), 10.0 + Werk.KANAL_TEMPO) and float(r[1]) == 1.0, "vor kriecht in Blickrichtung")
	r = Werk.kriechen(10.0, 1.0, Vector3(-1, 0, 0), 1.0, 1.0)
	pruefe(is_equal_approx(float(r[0]), 10.0 - Werk.KANAL_TEMPO), "wer zurückschaut, kriecht zurück")
	r = Werk.kriechen(10.0, -1.0, Vector3(0, 0, 1), 1.0, 1.0)
	pruefe(is_equal_approx(float(r[0]), 10.0 - Werk.KANAL_TEMPO) and float(r[1]) == 1.0, "quer geschaut: weiter wie zuvor")
	r = Werk.kriechen(0.5, -1.0, Vector3(1, 0, 0), 1.0, 1.0)
	pruefe(float(r[0]) == 0.0, "am Anfang ist Schluss")
	r = Werk.kriechen(laenge - 0.2, 1.0, Vector3(0, 0, -1), 1.0, 1.0)
	pruefe(is_equal_approx(float(r[0]), laenge), "am Ende ist Schluss")
	var ecke := Wetterkanal.ecke_drehung(Vector2(1, 0), Vector2(0, -1))
	var o1 := Basis(Vector3.UP, ecke) * Vector3(0, 0, 1)
	var o2 := Basis(Vector3.UP, ecke) * Vector3(1, 0, 0)
	pruefe(o1.is_equal_approx(Vector3(-1, 0, 0)) or o2.is_equal_approx(Vector3(-1, 0, 0)), "die Ecke ist offen zum ankommenden Kanal")
	pruefe(o1.is_equal_approx(Vector3(0, 0, -1)) or o2.is_equal_approx(Vector3(0, 0, -1)), "die Ecke ist offen zum abgehenden Kanal")


func teste_schicht() -> void:
	# Marken: sechs Rollen, jede mit eigenem Fach, eigener Nummer und Farbe
	pruefe(Grubenmarken.REIHENFOLGE.size() == 6 and Grubenmarken.MARKEN.size() == 6, "sechs Schichtmarken")
	var faecher := {}
	var nummern := {}
	for k: String in Grubenmarken.REIHENFOLGE:
		var m: Dictionary = Grubenmarken.MARKEN[k]
		faecher[m.fach] = true
		nummern[m.nummer] = true
		pruefe(Zweige.gibt_es(String(m.fach)) and Grubenmarken.marke_fuer(String(m.fach)) == k, "Marke %s gehört zu einem Zweig" % m.name)
		pruefe(Grubenmarken.zeilen(k).size() >= 2, "Marke %s erklärt sich auf der Tafel" % m.name)
		pruefe(Englisch.TEXTE.has(m.name) and Englisch.TEXTE.has(m.text) and Englisch.TEXTE.has(m.gabe) and Englisch.TEXTE.has(m.start), "Marke %s ist übersetzt" % m.name)
	pruefe(faecher.size() == 6 and nummern.size() == 6, "jede Marke hat ihr eigenes Fach und ihre eigene Nummer")
	pruefe(Grubenmarken.preis("") == 0 and Grubenmarken.preis("steiger") == Grubenmarken.TAUSCH, "die erste Marke ist frei, tauschen kostet")
	pruefe(Grubenmarken.hindernis("steiger", "", []) == "" and Grubenmarken.hindernis("steiger", "steiger", []) == "Das ist deine Marke", "eigene Marke nimmt man nicht noch einmal")
	pruefe(Grubenmarken.hindernis("hauer", "steiger", ["hauer"]) == "Diese Marke trägt schon jemand", "im Koop gibt es jede Marke nur einmal")
	pruefe(Grubenmarken.hindernis("gibtsnicht", "", []) == "-" and not Grubenmarken.gibt_es("gibtsnicht") and Grubenmarken.fach("") == "", "unbekannte Marke")
	nahe(Grubenmarken.nachlass("steiger", "eisen"), Grubenmarken.NACHLASS, "Nachlass im eigenen Fach")
	nahe(Grubenmarken.nachlass("steiger", "klang"), 0.0, "kein Nachlass im fremden Fach")
	nahe(Grubenmarken.nachlass("", "eisen"), 0.0, "ohne Marke kein Nachlass")
	# Zweige: sechs Maschinen mit je zwei Meisterstücken (jedes bündelt Wirkungen) und einem Ding aus dem Trichter
	pruefe(Zweige.REIHENFOLGE.size() == 6 and Zweige.ZWEIGE.size() == 6 and Zweige.AUSBAUTEN.size() == 12 and Zweige.DINGE.size() == 6,
		"sechs Zweige, zwölf Meisterstücke, sechs Dinge")
	var bereiche := {}
	var alle_wirkungen := {}
	for z: String in Zweige.REIHENFOLGE:
		var zw: Dictionary = Zweige.ZWEIGE[z]
		bereiche[zw.bereich] = true
		pruefe(Zweige.vorrat(z).size() == Zweige.WAHL, "Zweig %s hat zwei Meisterstücke" % zw.name)
		pruefe(Englisch.TEXTE.has(zw.name) and Englisch.TEXTE.has(zw.maschine) and Englisch.TEXTE.has(zw.thema) and Englisch.TEXTE.has("%s anwerfen" % zw.maschine),
			"Zweig %s ist übersetzt" % zw.name)
		for k in Zweige.vorrat(z):
			var a: Dictionary = Zweige.AUSBAUTEN[k]
			pruefe(Zweige.zweig_von(k) == z and Englisch.TEXTE.has(a.name) and Englisch.TEXTE.has(a.text), "Meisterstück %s ist übersetzt" % a.name)
			pruefe(Stationsmaschine._umbrechen(String(a.text), 30).split("\n").size() <= 3, "Text von %s passt ins Fach" % a.name)
			pruefe((a.wirkungen as Array).size() >= 2, "%s bündelt mehrere Wirkungen" % a.name)
			for w: String in a.wirkungen:
				pruefe(not alle_wirkungen.has(w), "Wirkung %s gehört zu genau einem Meisterstück" % w)
				alle_wirkungen[w] = k
		var d: Dictionary = Zweige.DINGE[z]
		pruefe(Englisch.TEXTE.has(d.name) and Englisch.TEXTE.has(d.text) and int(d.kristalle) >= 1 and ResourceLoader.exists("res://assets/bunker/%s.glb" % d.modell),
			"Ding %s: übersetzt, kostet Rohkristalle, hat ein Modell" % d.name)
	pruefe(bereiche.size() == 6, "jede Maschine steht in einer anderen Station")
	pruefe(alle_wirkungen.size() >= 24, "die Meisterstücke tragen zusammen %d Wirkungen" % alle_wirkungen.size())
	pruefe(Zweige.zweig_von("gibtsnicht") == "" and not Zweige.gibt_es(""), "unbekanntes Meisterstück und Zweig")
	var eisen := Zweige.vorrat("eisen")
	pruefe(Zweige.preis("eisen", []) == Zweige.PREIS and Zweige.preis("eisen", [eisen[0], "resonanzpanzer"]) == Zweige.PREIS + Zweige.PREIS_SCHRITT,
		"das zweite Meisterstück desselben Zweigs kostet mehr, fremde nicht")
	pruefe(Zweige.kristalle("eisen", []) == Zweige.KRISTALLE[0] and Zweige.kristalle("eisen", [eisen[1]]) == Zweige.KRISTALLE[1] and Zweige.KRISTALLE[1] > Zweige.KRISTALLE[0],
		"das zweite braucht mehr Rohkristalle")
	pruefe(Zweige.preis("eisen", [], Grubenmarken.NACHLASS) < Zweige.PREIS and Zweige.preis("eisen", [], Grubenmarken.NACHLASS) % 50 == 0, "Nachlass der Marke, auf 50 gerundet")
	pruefe(Zweige.angebot("eisen", []) == eisen and Zweige.angebot("eisen", [eisen[0]]) == ["", eisen[1]], "jedes Meisterstück hat sein festes Fach, Gefertigtes bleibt leer")
	var w := Zweige.wirkungen_von(["kristallmantel", "resonanzpanzer"])
	pruefe(w.has("stahlmantel") and w.has("spitzgeschoss") and w.has("widerhall") and w.has("klangstoss") and not w.has("aderlass"), "Wirkungen der gefertigten Meisterstücke")
	pruefe(Zweige.hindernis("blut", [], false, false) == "" and Zweige.hindernis("blut", [], true, false) == "Die Maschine läuft", "läuft die Maschine, wartet man")
	pruefe(Zweige.hindernis("blut", [], false, true) == "Nimm erst, was in der Ausgabe liegt", "erst nehmen")
	pruefe(Zweige.hindernis("blut", [], false, false, Zweige.KRISTALLE[0] - 1) == "Zu wenig Rohkristalle" and Zweige.hindernis("blut", [], false, false, Zweige.KRISTALLE[0]) == "", "ohne Rohkristalle kein Meisterstück")
	pruefe(Zweige.hindernis("blut", Zweige.vorrat("blut"), false, false) == "Beide Meisterstücke sind gefertigt" and Zweige.hindernis("x", [], false, false) == "-", "fertig")
	pruefe(Zweige.ding_hindernis("schatten", false, false, 1) == "" and Zweige.ding_hindernis("blut", false, false, 2) == "Zu wenig Rohkristalle", "der Trichter will Rohkristalle")
	pruefe(Zweige.ding_hindernis("eisen", true, false, 9) == "Die Maschine läuft" and Zweige.ding_hindernis("eisen", false, true, 9) != "", "der Trichter wartet auf die Maschine")
	pruefe(Englisch.TEXTE.has(Zweige.hindernis("blut", [], false, false, 0)) and Englisch.TEXTE.has("Beide Meisterstücke sind gefertigt") and Englisch.TEXTE.has("Nimm erst, was in der Ausgabe liegt"), "Hindernisse sind übersetzt")
	pruefe(Stationsmaschine._umbrechen("eins zwei drei vier", 9) == "eins zwei\ndrei vier", "Umbruch an Wortgrenzen")
	for z: String in Zweige.REIHENFOLGE:
		pruefe(Stationsmaschine.MODELL.has(z) and Stationsmaschine.PULT.has(z), "Maschine %s hat Modell und Pultplatz" % z)
	# Klänge der Maschinen sind gebacken
	for art: String in Maschinenklang.ARTEN:
		pruefe(ResourceLoader.exists(Maschinenklang.pfad(art)), "Maschinenklang %s ist gebacken" % art)


# --- Run-Modus -------------------------------------------------------------------------------------

func teste_run() -> void:
	pruefe(Run.anzahl() == 5, "ein Run hat fünf Abschnitte")
	var namen := []
	for i in Run.anzahl():
		var a := Run.abschnitt(i)
		namen.append(a.name)
		pruefe(not BunkerPlan.schott_lage(a.von, a.bereich).is_empty(), "Schott vor %s steht im Grundriss" % a.name)
		var start := int(a.von)
		for paar: Array in a.get("weg", []):
			pruefe(not BunkerPlan.schott_lage(paar[0], paar[1]).is_empty(), "Schott auf dem Weg zu %s steht im Grundriss" % a.name)
			start = int(paar[0])
		if a.get("korb", false):
			# mit dem Förderkorb: Der Weg beginnt an seiner Haltestelle auf der Etage des Abschnitts
			var halt := BunkerPlan.HAENGEBANK if int(a.etage) == 1 else BunkerPlan.EMPFANG
			pruefe(start == halt and int(a.etage) > 0 and i >= Run.AKT_2, "%s erreicht man mit dem Förderkorb" % a.name)
			pruefe(BunkerPlan.etage_des_bereichs(int(a.bereich)) == int(a.etage), "%s liegt auf Etage %d" % [a.name, int(a.etage)])
		elif i > 0:
			pruefe(start == int(Run.abschnitt(i - 1).bereich), "%s schließt an den Abschnitt davor an" % a.name)
	pruefe(namen == ["Brecherhalle", "Stimmlabor", "Kristallreaktor", "Leitstand", "Privatlabor"], "Akt 1 unten, Akt 2 oben (%s)" % [namen])
	pruefe(int(Run.abschnitt(0).von) == BunkerPlan.EINGANG, "der Run beginnt in der Schachthalle")
	pruefe(Run.abschnitt(99).name == "Privatlabor" and Run.abschnitt(-1).name == "Brecherhalle", "Abschnitt außerhalb wird begrenzt")
	# Kernsplitter: jeder Abschnitt zählt, ein ganzer Run deutlich mehr als eine gute Partie im Wellen-Modus
	pruefe(Run.splitter_roh(0, false, 0) == 0, "ohne Abschnitt keine Splitter")
	pruefe(Run.splitter_roh(1, false, 16) == Run.SPLITTER_ABSCHNITT + 2, "ein Abschnitt und 16 Kills")
	var ganz := Run.splitter_roh(3, true, 160)
	pruefe(ganz > Run.splitter_roh(2, false, 160) + Run.SPLITTER_ABSCHNITT, "der ganze Run bringt einen Bonus")
	pruefe(ganz > Skilltree.splitter_fuer(10, 160) * 1.5, "ganzer Run bringt deutlich mehr als Welle 10 (%d)" % ganz)
	var baum := Skilltree.new()
	pruefe(baum.run_abrechnen(20) == 20 and baum.splitter == 20, "Run wird im Skilltree gutgeschrieben")
	baum.stufen = {"kernsinn": 2}
	pruefe(baum.run_abrechnen(20) == 24, "Kernsinn gibt auch im Run mehr Splitter")
	pruefe(baum.beste_welle == 0, "ein Run ändert die beste Welle nicht")
	# Labor wird mit jeder Probe härter, Texte
	pruefe(Run.labor_welle(0) == Run.LABOR_WELLE and Run.labor_welle(3) == Run.LABOR_WELLE + 3, "jede Probe macht das Labor härter")
	pruefe(Run.labor_max(Wellen.Stufe.NORMAL) < Wellen.max_gleichzeitig(Wellen.Stufe.NORMAL), "im Labor weniger gleichzeitig als in einer Welle")
	pruefe(Run.ziel_text(0, 1) == "Halte die Brecherhalle · Welle 2 von 4", "Ziel in der Brecherhalle (%s)" % Run.ziel_text(0, 1))
	pruefe(Run.ziel_text(1, 2) == "Birg die Proben · 2 von 5", "Ziel im Labor (%s)" % Run.ziel_text(1, 2))
	pruefe(Run.ziel_text(1, 5).begins_with("Proben geborgen"), "alle Proben: aufräumen")
	pruefe(Run.ende_zeile({"geschafft": true, "zeit": 1394.0}) == "Run geschafft in 23:14 min", "Endzeile geschafft")
	var zeile := Run.ende_zeile({"abschnitt": 1, "proben": 3})
	pruefe(zeile == "Gefallen in Abschnitt 2 von 5: Stimmlabor (3 von 5 Proben)", "Endzeile gefallen (%s)" % zeile)
	# Akt 2: Ziele auf Zeit
	pruefe(Run.prozent(3, 0.0) == 0 and Run.prozent(3, float(Run.abschnitt(3).menge) / 2.0) == 50 and Run.prozent(3, 999.0) == 100, "Notruf in Prozent")
	pruefe(Run.ziel_text(3, 40) == "Sende den Notruf · 40 %", "Ziel im Leitstand (%s)" % Run.ziel_text(3, 40))
	pruefe(Run.ziel_text(3, 100).begins_with("Notruf gesendet"), "Notruf gesendet: aufräumen")
	pruefe(Run.ziel_text(4, 66).begins_with("Versiegelung · 66 %"), "Ziel im Privatlabor (%s)" % Run.ziel_text(4, 66))
	# Weggabelungen: zwei Wege durch Akt 1, kreuzen geht, jedes Schott der Wahl ist ein anderes
	pruefe(Run.wahl(0).size() == 2 and Run.wahl(1).size() == 2 and Run.wahl(2).size() == 1 and Run.wahl(3).size() == 1, "Gabelungen vor Abschnitt 1 und 2")
	pruefe(Run.wahl(0)[1].name == "Kaue" and Run.wahl(1)[1].name == "Turbinenhalle", "der Ostweg führt durch Kaue und Turbinenhalle")
	for i: int in Run.ABZWEIGE:
		var a: Dictionary = Run.ABZWEIGE[i]
		pruefe(Zweige.gibt_es(String(a.maschine)) and int(Zweige.ZWEIGE[a.maschine].bereich) == int(a.bereich), "im Abzweig %s steht die Maschine ihres Zweigs" % a.name)
	for i in 3:
		for a: Dictionary in Run.wahl(i):
			pruefe(Zweige.gibt_es(String(a.get("maschine", ""))), "%s nennt seine Maschine" % a.name)
			var herkuenfte := [BunkerPlan.EINGANG] if i == 0 else Run.wahl(i - 1).map(func(v: Dictionary) -> int: return int(v.bereich))
			for herkunft: int in herkuenfte:
				var weg := Run.wege(a, herkunft)
				pruefe(not weg.is_empty() and int(weg[-1][1]) == int(a.bereich), "Weg nach %s endet dort (von %s)" % [a.name, BunkerPlan.NAMEN[herkunft]])
				var ort := herkunft
				var haengt := true
				for paar: Array in weg:
					haengt = haengt and not BunkerPlan.schott_lage(paar[0], paar[1]).is_empty() and (int(paar[0]) == ort or int(paar[0]) == BunkerPlan.EINGANG)
					ort = int(paar[1])
				pruefe(haengt, "Schotte nach %s hängen zusammen (von %s: %s)" % [a.name, BunkerPlan.NAMEN[herkunft], weg])
	for herkunft: int in [BunkerPlan.BRECHER, BunkerPlan.KAUE]:
		var tore := Run.wahl(1).map(func(v: Dictionary) -> Array: return Run.wege(v, herkunft)[0])
		pruefe(tore[0] != tore[1], "zweite Gabelung von %s: zwei verschiedene Schotte" % BunkerPlan.NAMEN[herkunft])
	pruefe(Run.wege(Run.abschnitt(2), BunkerPlan.TURBINE) == [[BunkerPlan.TURBINE, BunkerPlan.REAKTOR]], "von der Turbinenhalle geht es direkt zum Reaktor")
	pruefe(Run.wege(Run.abschnitt(3), BunkerPlan.REAKTOR) == [[BunkerPlan.HAENGEBANK, BunkerPlan.LEITSTAND]], "Akt 2 hat feste Wege")
	pruefe(Run.alle_schotte().size() == 10, "zehn Schotte öffnet nur der Run (%d)" % Run.alle_schotte().size())
	pruefe(Run.ziel_text_von(Run.ABZWEIGE[0], 40) == "Lade die Grubenlampen · 40 % · bleib in der Kaue", "Ziel in der Kaue")
	pruefe(Run.ziel_text_von(Run.ABZWEIGE[1], 100).begins_with("Die Turbine läuft ·"), "Turbine läuft: aufräumen")
	pruefe(Run.prozent_von(Run.ABZWEIGE[0], float(Run.ABZWEIGE[0].menge) / 2.0) == 50, "Laden in Prozent")
	pruefe(Run.ende_zeile({"abschnitt": 1, "ort": "Turbinenhalle", "proben": 0}) == "Gefallen in Abschnitt 2 von 5: Turbinenhalle", "Endzeile auf dem Ostweg")
	pruefe(Run.BOSSWELLEN.size() == 2 and Run.BOSSWELLE_ARTEN.all(func(art): return Spezialgegner.ARTEN.has(art)), "Bosswellen aus echten Spezialgegnern")
	pruefe(Run.oben_max(Wellen.Stufe.NORMAL) > Run.labor_max(Wellen.Stufe.NORMAL), "oben ist mehr los als im Labor")
	# Endboss
	pruefe(ZombieKoerper.SORTEN.has(Reaktorwesen.SORTE) and Reaktorwesen.SORTE not in ZombieKoerper.VARIANTEN, "Reaktorwesen hat ein eigenes Aussehen")
	pruefe("kern" in ZombieKoerper.SORTEN[Reaktorwesen.SORTE].extras, "Reaktorwesen hat einen glühenden Kern")
	var leicht := Reaktorwesen.werte(Wellen.Stufe.LEICHT, null)
	var schwer := Reaktorwesen.werte(Wellen.Stufe.SCHWER, null)
	pruefe(leicht.leben < Reaktorwesen.LEBEN and schwer.leben > Reaktorwesen.LEBEN and schwer.schaden > leicht.schaden, "Reaktorwesen folgt der Schwierigkeit")
	pruefe(1.75 * Reaktorwesen.GROESSE < 3.2, "Reaktorwesen passt durch die Schotte")
	pruefe(Reaktorwesen.HELFER_BEI[0] > Reaktorwesen.HELFER_BEI[1], "Helfer bei zwei Dritteln, dann bei einem Drittel")


func teste_runkarten() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 5
	var mp := Arsenal.daten("maschinenpistole")
	var lage := {"waffe": mp, "aufsaetze": ["rotpunkt"], "resonanz": "", "resonanz_stufe": 0, "module": [], "plaetze": 4, "abschnitt": 1}
	var arten := {}
	var ids := {}
	for i in 300:
		var zug := Runkarten.ziehen(z, lage, [], 3)
		pruefe(zug.size() == 3, "drei Karten pro Zug")
		var im_zug := {}
		var selten := 0
		for k in zug:
			im_zug[k.id] = true
			arten[k.art] = true
			ids[k.id] = true
			if k.selten:
				selten += 1
			pruefe(String(k.text) != "", "Karte %s hat einen Text" % k.id)
			if k.art == "aufsatz":
				pruefe(Aufsaetze.passt(k.wert, mp) == "" and k.wert != "rotpunkt", "Aufsatz %s passt an die MP" % k.wert)
				pruefe(Aufsaetze.platz_von(k.wert) != "optik", "zuerst Aufsätze für leere Plätze (%s)" % k.wert)
			if k.art == "punkte":
				pruefe(k.wert == Runkarten.KRIEGSKASSE[1], "Kriegskasse nach Abschnitt 2")
			if k.art == "resonanz":
				pruefe(Resonanz.ARTEN.has(k.wert[0]) and k.wert[1] == 1, "Resonanz beginnt bei Stufe I")
		pruefe(im_zug.size() == zug.size(), "keine Karte doppelt im Zug")
		pruefe(selten <= 1, "höchstens eine seltene Karte im Zug")
		if fehler > 0:
			break
	pruefe(arten.size() == Runkarten.ART_NAMEN.size(), "alle Arten kommen vor (%s)" % [arten.keys()])
	pruefe(ids.size() == Runkarten.KARTEN.size(), "jede Karte kommt vor (%d von %d)" % [ids.size(), Runkarten.KARTEN.size()])
	# was nichts bringt, kommt nicht
	var voll := {"waffe": mp, "aufsaetze": [], "resonanz": "echo", "resonanz_stufe": 2, "module": ["panzerplatte", "handschuh", "leisesohlen", "injektor"],
		"plaetze": 4, "abschnitt": 0}
	var kraefte: Array = []
	for id: String in Runkarten.KARTEN:
		if Runkarten.KARTEN[id].art == "kraft":
			kraefte.append(id)
	for i in 100:
		for k in Runkarten.ziehen(z, voll, kraefte, 3):
			pruefe(k.art in ["aufsatz", "punkte"], "voller Anzug, Resonanz II, alle Kräfte genommen: nur Aufsatz oder Punkte (%s)" % k.id)
	var zerleger := {"waffe": Arsenal.daten("zerleger"), "aufsaetze": [], "resonanz": "zeitriss", "resonanz_stufe": 1, "module": [],
		"plaetze": 4, "abschnitt": 2}
	for i in 100:
		for k in Runkarten.ziehen(z, zerleger, [], 3):
			pruefe(k.art != "aufsatz", "Sonderwaffen bekommen keine Aufsätze")
			if k.art == "resonanz":
				pruefe(k.wert[0] == "zeitriss" and k.wert[1] == 2, "Resonanz: dieselbe eine Stufe höher")
	pruefe(Runkarten.ziehen(z, {}, kraefte, 3).size() <= 3, "ohne Waffe geht es auch")


## Schussklang aus Schichten: gebacken, wuchtig (Tiefe und Dichte), jede Art mit eigenem Charakter, eigener Bus mit Hall.
func teste_szene_schussklang(_p: WaffenDaten) -> void:
	var dichte := {}
	var tief := {}
	for art in Schussklang.ARTEN:
		for v in Schussklang.VARIANTEN:
			pruefe(Klang.datei_unter(Schussklang.pfad(art, v)) != null, "gebackener Schuss %s_%d liegt bereit" % [art, v])
		var w := Schussklang.rechnen(art, 0)
		var werte: Dictionary = Schussklang.ARTEN[art]
		pruefe(w.mix_rate == Schussklang.RATE and absf(w.data.size() / 2.0 / Schussklang.RATE - float(werte.dauer)) < 0.01, "Schuss %s hat seine Länge" % art)
		var spitze := 0.0
		for i in w.data.size() / 2:
			spitze = maxf(spitze, absf(w.data.decode_s16(i * 2) / 32767.0))
		pruefe(absf(spitze - float(werte.laut)) < 0.02, "Schuss %s ist ausgesteuert (Spitze %.2f)" % [art, spitze])
		pruefe(absf(w.data.decode_s16(w.data.size() - 2)) < 200, "Schuss %s endet ohne Knacks" % art)
		dichte[art] = Schussklang.dichte(w)
		tief[art] = Schussklang.anteil_tief(w)
	pruefe(Schussklang.rechnen("mp", 1).data == Schussklang.rechnen("mp", 1).data, "Backen der Schüsse ist wiederholbar")
	pruefe(Schussklang.rechnen("mp", 0).data != Schussklang.rechnen("mp", 1).data, "Varianten eines Schusses klingen verschieden")
	pruefe(Schussklang.rechnen("schrot", 0).data.size() > Schussklang.rechnen("mp", 0).data.size(), "Schrot hallt länger als die MP")
	pruefe(dichte["schrot"] > dichte["pistole"] and dichte["pistole"] > dichte["gedaempft"] * 1.8, "Wucht: Schrot vor Pistole vor Schalldämpfer (%s)" % [dichte])
	pruefe(dichte["revolver"] > dichte["mp"] and dichte["doppelflinte"] > dichte["schnellfeuerpistole"], "schwere Waffen schlagen härter")
	pruefe(tief["schrot"] > 0.12 and tief["bohrkopf"] > tief["mp"] and tief["gedaempft"] < tief["pistole"], "tiefer Druck je Waffe (%s)" % [tief])
	# eigener Bus: Hall und Begrenzer; wer einen Schussklang spielt, landet dort
	var bus := Klang.schuss_bus()
	var nr := AudioServer.get_bus_index(bus)
	pruefe(nr >= 0 and Klang.schuss_effekt() != null and AudioServer.get_bus_effect(nr, 1) is AudioEffectHardLimiter, "Bus „Schuss“ mit Hall und Begrenzer")
	Klang.schuss_effekt().wet = 0.9
	Klang.vorbereiten()
	nahe(Klang.schuss_effekt().wet, Klang.SCHUSS_GRUNDHALL.wet, "neue Map: Schüsse bekommen wieder den Grundhall")
	var laut := AudioStreamPlayer.new()
	laut.stream = Klang.schuss("revolver")
	var leise := AudioStreamPlayer.new()
	leise.stream = Klang.klick()
	root.add_child(laut)
	root.add_child(leise)
	pruefe(laut.bus == Klang.BUS_SCHUSS and leise.bus == &"Master", "Schüsse laufen über den Bus „Schuss“, Klicks nicht")
	laut.free()
	leise.free()
	var gang: Dictionary = BunkerPlan.RAEUME.filter(func(r): return r.name == "stollen_west")[0]
	var reaktor: Dictionary = BunkerPlan.RAEUME.filter(func(r): return r.name == "reaktor")[0]
	var s_reaktor := Klangregie.schuss_hall_fuer(reaktor)
	pruefe(s_reaktor.wet > Klangregie.hall_fuer(reaktor).wet and s_reaktor.room_size > Klangregie.schuss_hall_fuer(gang).room_size, "Schüsse regen den Raum stärker an, die Halle am meisten")
	# hinter Wänden dumpf
	Klang.raum_hall()
	var dumpf := AudioServer.get_bus_index(Klang.dumpf_bus())
	pruefe(dumpf >= 0 and AudioServer.get_bus_effect(dumpf, 0) is AudioEffectLowPassFilter and AudioServer.get_bus_send(dumpf) == &"Raum", "Bus „Dumpf“: Tiefpass, weiter in den Raumhall")




## Zerlegen der Blockmänner: Gliederketten, lose Kästen, abgetrennte Glieder, Obergrenzen für Brocken und Blutflecken.
func teste_zerlegen() -> void:
	pruefe(ZombieKoerper.glied_von("arm_u", "L") == "arm_L" and ZombieKoerper.glied_von("schuh", "R") == "bein_R", "Kästen gehören zu ihrem Glied")
	pruefe(ZombieKoerper.glied_von("brust", "") == "" and ZombieKoerper.glied_von("kopf", "") == "", "Rumpf und Kopf sind kein Glied")
	pruefe(ZombieKoerper.GLIED_KETTE.arm_o == ["arm_o", "arm_u"] and ZombieKoerper.GLIED_KETTE.arm_u == ["arm_u"], "Oberarm nimmt den Unterarm mit, nicht umgekehrt")
	pruefe("schuh" in ZombieKoerper.GLIED_KETTE.bein_u and "bein_u" in ZombieKoerper.GLIED_KETTE.schuh, "Unterschenkel und Schuh gehen zusammen")
	var welt := Node3D.new()
	root.add_child(welt)
	var f := ZombieKoerper.laden(welt, "arbeiter")
	var zonen := f.zonen(RefCounted.new())
	await process_frame
	await process_frame
	var bau := ZombieKoerper.bau_fuer("arbeiter", f.skelett)
	var teile: Array[Dictionary] = bau.teile
	var nummer := {}
	for i in teile.size():
		nummer[String(teile[i].art) + String(teile[i].seite_lr)] = i
	var lose := ZombieKoerper.teil_netz(bau, nummer["arm_uL"])
	pruefe(lose.get_surface_count() == 1 and lose.get_aabb().size.is_equal_approx(teile[nummer["arm_uL"]].groesse), "loser Kasten hat genau die Maße seines Teils")
	pruefe(lose.get_aabb().get_center().length() < 0.001, "loser Kasten liegt um seine eigene Mitte")
	pruefe(ZombieKoerper.teil_netz(bau, nummer["arm_uL"]) == lose, "lose Kästen werden nur einmal gebaut")
	# Treffpunkt → Glied
	var arm_zone: Area3D = zonen.filter(func(z: Area3D) -> bool: return z.get_meta("nummer") == nummer["arm_uL"])[0]
	var punkt := (arm_zone.get_child(0) as Node3D).global_position
	pruefe(f.glied_bei(punkt) == arm_zone, "Treffpunkt am linken Unterarm findet den linken Unterarm")
	# Unterarm ab: nur der Unterarm, die Haut der anderen Zombies bleibt heil
	var vorher := Blockfigur.brocken()
	var entfernt := f.glied_ab(welt, nummer["arm_uL"], Vector3.FORWARD)
	pruefe(entfernt == ["arm_u"] and f.ab.size() == 1, "Unterarm ab: nur der Unterarm (%s)" % [entfernt])
	pruefe(Blockfigur.brocken() == vorher + 1, "der Unterarm fliegt als ein Brocken davon")
	pruefe(f.koerper.skin != bau.haut, "die Figur hat eine eigene Haut bekommen")
	var haut_ganz: Skin = bau.haut
	var ganz := true
	for b in haut_ganz.get_bind_count():
		ganz = ganz and haut_ganz.get_bind_pose(b).basis.get_scale().x > 0.5
	pruefe(ganz, "die gemeinsame Haut der Sorte ist unverändert")
	pruefe(f.glied_ab(welt, nummer["arm_uL"], Vector3.FORWARD).is_empty(), "was ab ist, geht nicht noch einmal ab")
	pruefe(f.glied_bei(punkt) != arm_zone, "abgetrennte Kästen werden nicht mehr getroffen")
	pruefe(f.skelett.find_children("Stumpf_*", "BoneAttachment3D", false, false).size() == 1, "aus dem Stumpf spritzt Blut")
	# Oberschenkel ab: das ganze Bein
	entfernt = f.glied_ab(welt, nummer["bein_oR"], Vector3.FORWARD)
	pruefe(entfernt == ["bein_o", "bein_u", "schuh"], "Oberschenkel ab: das ganze Bein (%s)" % [entfernt])
	# Rest zerlegen: alle übrigen Kästen (ohne Halsstumpf, Kopfteile zählen als ein Kopf) werden Brocken
	var kopfteile := teile.filter(func(t: Dictionary) -> bool: return t.art in ZombieKoerper.KOPF_TEILE).size()
	var erwartet := teile.size() - 1 - kopfteile + 1 - 4
	vorher = Blockfigur.brocken()
	var menge := f.zerlegen(welt, Vector3.FORWARD, 1.0)
	pruefe(menge == erwartet and Blockfigur.brocken() == vorher + erwartet, "zerlegt in %d Kästen (ist %d)" % [erwartet, menge])
	pruefe(not f.visible and f.zerlegen(welt, Vector3.FORWARD) == 0, "die Figur ist weg und zerfällt nicht zweimal")
	# Obergrenze: viele Zombies zerlegen, es bleiben höchstens MAX_BROCKEN
	for i in 6:
		var g := ZombieKoerper.laden(welt, "laborant")
		g.position.x = 2.0 + i
		g.zerlegen(welt, Vector3.FORWARD, 0.2)
	pruefe(Blockfigur.brocken() == Blockfigur.MAX_BROCKEN, "höchstens %d Brocken liegen herum (%d)" % [Blockfigur.MAX_BROCKEN, Blockfigur.brocken()])
	var schatten := 0
	for b in Blockfigur._brocken:
		if (b.get_child(1) as MeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			schatten += 1
	pruefe(schatten <= 6, "zerlegte Kästen werfen keinen Schatten (%d mit)" % schatten)
	for i in Effekte.MAX_LACHEN + 5:
		Effekte.blutlache(welt, Vector3(i, 0, 0))
	pruefe(Effekte.lachen() == Effekte.MAX_LACHEN, "höchstens %d Blutflecken" % Effekte.MAX_LACHEN)
	for t in Effekte._lachen_bilder():
		var bild := t.get_image()
		bild.decompress()
		pruefe(bild.get_pixel(0, 0).a < 0.05 and bild.get_pixel(bild.get_width() / 2, bild.get_height() / 3).a > 0.5, "Blutfleck: satt in der Mitte, am Rand durchsichtig")
	Effekte.pixelblut(welt, Vector3.ZERO, Vector3.UP)
	welt.queue_free()
	await process_frame
	await process_frame


## Koop-Vorbereitung: Welchen von mehreren Spielern ein Zombie jagt.
func teste_zielwahl() -> void:
	var lebt: Array[bool] = [false, false]
	pruefe(Zielwahl.beste([], [], -1, false) == -1, "ohne Spieler kein Ziel")
	pruefe(Zielwahl.beste([5.0], [false], -1, false) == 0, "ein Spieler: der ist das Ziel")
	pruefe(Zielwahl.beste([8.0, 3.0], lebt, -1, false) == 1, "ohne Ziel: der nächste Spieler")
	pruefe(Zielwahl.beste([8.0, 7.0], lebt, 0, false) == 0, "bleibt beim Ziel, wenn der andere kaum näher ist")
	pruefe(Zielwahl.beste([8.0, 5.0], lebt, 0, false) == 1, "wechselt, wenn der andere deutlich näher ist")
	pruefe(Zielwahl.beste([8.0, 5.0], lebt, 0, true) == 0, "auf der Jagd bleibt er eher dran …")
	pruefe(Zielwahl.beste([8.0, 3.0], lebt, 0, true) == 1, "… wechselt aber, wenn ihm einer vor die Füße läuft")
	pruefe(Zielwahl.beste([2.0, 9.0], [true, false], 0, true) == 1, "ist das Ziel tot, nimmt er den anderen")
	pruefe(Zielwahl.beste([2.0, 9.0], [true, true], 0, true) == -1, "sind alle tot, gibt es kein neues Ziel")
	pruefe(Zielwahl.TREUE_JAGD < Zielwahl.TREUE and Zielwahl.TREUE < 1.0, "Treue: auf der Jagd größer als beim Suchen")


## Waffenoptik: flache Kanten werden weich, rechte Winkel bleiben hart; jedes Waffenmodell bekommt Relief und behält seine Ecken.
func teste_waffenoptik() -> void:
	# zwei Dreiecke mit gemeinsamer Kante, einmal um 30° geknickt, einmal um 90°
	for knick: float in [30.0, 90.0]:
		var w := deg_to_rad(knick)
		var orte := PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 0),
			Vector3(0, 0, 0), Vector3(-cos(w), sin(w), 0), Vector3(0, 0, 1)])
		var n1 := (orte[2] - orte[0]).cross(orte[1] - orte[0]).normalized()
		var n2 := (orte[5] - orte[3]).cross(orte[4] - orte[3]).normalized()
		var normalen := PackedVector3Array([n1, n1, n1, n2, n2, n2])
		var weich := Waffenoptik.weiche_normalen(orte, normalen, PackedInt32Array(), 50.0)
		nahe(rad_to_deg(n1.angle_to(n2)), knick, "Testknick hat %d°" % knick)
		if knick < 50.0:
			pruefe(weich[0].is_equal_approx(weich[3]) and weich[0].angle_to(n1) > 0.1, "flache Kante: gemeinsame, gemittelte Normale")
		else:
			pruefe(weich[0].is_equal_approx(n1) and weich[3].is_equal_approx(n2), "rechter Winkel bleibt hart")
		pruefe(weich[2].is_equal_approx(n1), "Ecke ohne Nachbarn behält ihre Normale")
	for kennung: String in Arsenal.ALLE:
		var d := Arsenal.daten(kennung)
		var roh := (load(d.modell) as PackedScene).instantiate() as Node3D
		var fein := Waffe.modell_bauen(d)
		var a := (roh.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		var b := (fein.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		var felder := b.surface_get_arrays(0)
		pruefe(b.get_faces().size() == a.get_faces().size(), "%s: veredeltes Netz hat dieselben Dreiecke" % kennung)
		var stoff := b.surface_get_material(0) as ShaderMaterial
		pruefe(stoff != null and stoff.get_shader_parameter("normal_bild") != null and stoff.get_shader_parameter("gebrauch") != null,
			"%s: Relief und Gebrauchsspuren" % kennung)
		pruefe(stoff != null and (stoff.get_shader_parameter("atlas") as Texture2D).resource_path.ends_with("_pixel.png"), "%s: Pixel-Atlas" % kennung)
		pruefe(felder[Mesh.ARRAY_TEX_UV2] != null, "%s: Tarnung kachelt über die zweite UV-Ebene" % kennung)
		# jedes Dreieck kennt seinen Abstand zu den blanken Kanten: an der Kante 0, weit weg FERN, dazwischen echte Längen
		var rand: PackedFloat32Array = felder[Mesh.ARRAY_CUSTOM0]
		pruefe(rand.size() == felder[Mesh.ARRAY_VERTEX].size() * 3 and rand.has(0.0) and rand.has(Waffenoptik.FERN), "%s: kennt seine Kanten" % kennung)
		var zweites := Waffe.modell_bauen(d)
		pruefe(zweites.find_children("*", "MeshInstance3D", true, false)[0].mesh == b, "%s: Netz wird geteilt" % kennung)
		zweites.free()
		roh.free()
		fein.free()
	# Tarnungen: jede hat ein gebackenes, kachelbares Bild; einfarbige bleiben einfarbig, Muster haben viele Töne
	var toene := {}
	for id: String in Herausforderungen.LACKIERUNGEN:
		var e: Dictionary = Herausforderungen.LACKIERUNGEN[id]
		var bild := Tarnmuster.bild(id)
		var stufen := {}
		for y in range(0, Tarnmuster.PIXEL, 4):
			for x in range(0, Tarnmuster.PIXEL, 4):
				stufen[snappedf(bild.get_pixel(x, y).get_luminance(), 0.05)] = true
		toene[id] = stufen.size()
		pruefe(bild.get_width() == Tarnmuster.PIXEL and bild.get_height() == Tarnmuster.PIXEL, "Tarnung %s: Bild in voller Größe" % id)
		pruefe(ResourceLoader.exists(Tarnmuster.ORDNER + id + ".png"), "Tarnung %s ist gebacken" % id)
		pruefe((stufen.size() <= 2) == (not e.has("art")), "Tarnung %s: Muster nur mit „art“ (%d Töne)" % [id, stufen.size()])
		pruefe(not e.has("art") or e.get("stil", "") in ["material", "illustration"], "Tarnung %s hat einen Stil" % id)
	var gebacken := (load(Tarnmuster.ORDNER + "glut.png") as Texture2D).get_image()
	gebacken.convert(Image.FORMAT_RGB8)
	pruefe(gebacken.get_pixel(40, 90).is_equal_approx(Tarnmuster.bild("glut").get_pixel(40, 90)), "gebackenes Bild ist auf dem Stand des Codes")
	var werk := Tarnmuster.bild(Herausforderungen.WERK)
	pruefe(werk.get_pixel(5, 5).get_luminance() < Herausforderungen.LACKIERUNGEN.werk.farbe.get_luminance(), "Lack ist dunkler als sein Farbfeld")
	var stile := {"material": 0, "illustration": 0}
	for id: String in Herausforderungen.LACKIERUNGEN:
		var stil := str(Herausforderungen.LACKIERUNGEN[id].get("stil", ""))
		if stil != "":
			stile[stil] += 1
	pruefe(stile.material == 7 and stile.illustration == 12, "Tarnungen in beiden Stilen (%s)" % [stile])
	# Werkstoffe für Hände, Ausbauteile und Aufsätze: Bilder für Farbe, Relief und Glanz, je Art und Farbe ein geteilter Stoff
	for art: String in Werkstoffe.ARTEN:
		pruefe(Werkstoffe.bild(art, "farbe") != null and Werkstoffe.bild(art, "normal") != null and Werkstoffe.bild(art, "rau") != null
			and Werkstoffe.GLANZ.has(art) and Werkstoffe.GROB.has(art), "Werkstoff %s ist vollständig" % art)
	var s1 := Werkstoffe.stoff("gummi", Color.DIM_GRAY, 9.0)
	pruefe(s1 == Werkstoffe.stoff("gummi", Color.DIM_GRAY, 9.0) and s1 != Werkstoffe.stoff("anzug", Color.DIM_GRAY, 9.0)
		and s1.uv1_triplanar and s1.albedo_texture != null, "Werkstoff wird geteilt und triplanar gekachelt")


## Effekte: Blitzbahnen, Befall und Kanten rechnen ohne Bild (effekte/effektwerk.gd, magie/befall.gd, waffen/waffenoptik.gd).
func teste_effektwerk() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 3
	var bahn := Effektwerk.blitzbahn(Vector3.ZERO, Vector3(0, 0, -4), z)
	pruefe(bahn[0] == Vector3.ZERO and bahn[-1] == Vector3(0, 0, -4) and bahn.size() > 8, "Blitz läuft von a nach b (%d Punkte)" % bahn.size())
	var weit := 0.0
	for p in bahn:
		weit = maxf(weit, Vector2(p.x, p.y).length())
	pruefe(weit > 0.1 and weit < 2.5, "Blitz ist gezackt, bleibt aber bei seinem Ziel (%.2f m)" % weit)
	var band := Effektwerk.band([[Vector3.ZERO, Vector3(0, 0, -1), Vector3(0, 0, -2)], [Vector3.ZERO]])
	pruefe(band.get_faces().size() == 12, "Band: zwei Vierecke je Bahn mit drei Punkten, einzelne Punkte zählen nicht")
	pruefe(Befall.REIHE.size() == Resonanz.ARTEN.size() and Befall.WUCHS_WAFFE.size() == Resonanz.GRADE + 1, "Befall kennt jede Resonanz und Stufe")
	for art: String in Resonanz.ARTEN:
		pruefe(Befall.art_von(Resonanz.farbe_von(art)) == art, "Befall erkennt %s an der Farbe" % art)
		var m := Befall.muster(art)
		pruefe(m.form != null and m.glutbild != null and int(m.art) == Befall.REIHE.find(art), "Muster von %s ist da" % art)
	pruefe(Befall.art_von(Color.WHITE) == "", "Weiß ist keine Resonanz")
	for i in range(1, Befall.WUCHS_WAFFE.size()):
		pruefe(Befall.WUCHS_WAFFE[i] > Befall.WUCHS_WAFFE[i - 1], "der Befall wächst mit Stufe %d" % i)
	# ein Würfel aus zwölf Dreiecken: alle zwölf Kanten springen vor, keine ein
	var box := BoxMesh.new().get_mesh_arrays()
	var kanten := Waffenoptik.kanten(box[Mesh.ARRAY_VERTEX], box[Mesh.ARRAY_INDEX])
	var blank := 0
	for i in range(0, kanten[0].size(), 9):
		for e in 3:
			if kanten[0][i + e] < Waffenoptik.FERN:
				blank += 1
	pruefe(blank == 24 and kanten[1].count(Waffenoptik.FERN) == kanten[1].size(), "Würfel hat nur blanke Kanten (%d)" % blank)


## Hände: Ablauf des Magazinwechsels und Takt beim Laden Patrone für Patrone (spieler/haende.gd).
func teste_haende() -> void:
	var rein := 0.46
	var hebel := 0.71
	var a := Haende.ablauf(0.0, rein, hebel)
	pruefe(a.von == "ruhe" and is_zero_approx(a.t) and not a.haelt, "Nachladen beginnt in Ruhe, Magazin sitzt")
	a = Haende.ablauf(Haende.GREIFEN + 0.01, rein, hebel)
	pruefe(a.von == "magazin" and a.nach == "weg" and a.haelt, "nach dem Greifen zieht die Hand das Magazin heraus")
	a = Haende.ablauf(Haende.HERAUS + 0.01, rein, hebel)
	pruefe(a.von == "weg" and a.nach == "weg" and a.haelt, "altes Magazin unten weg, neues wird geholt")
	a = Haende.ablauf(rein - 0.02, rein, hebel)
	pruefe(a.nach == "magazin" and a.haelt and a.t > 0.5, "kurz vor dem Klang ist das neue Magazin fast drin")
	a = Haende.ablauf(rein + 0.01, rein, hebel)
	pruefe(not a.haelt and a.von == "magazin", "ab dem Klang sitzt das Magazin, die Hand lässt los")
	a = Haende.ablauf(hebel, rein, hebel)
	pruefe(a.von == "hebel" and a.nach == "zug", "zum Klang des Durchladens ist die Hand am Hebel")
	a = Haende.ablauf(1.0, rein, hebel)
	pruefe(a.nach == "ruhe" and is_equal_approx(a.t, 1.0), "am Ende wieder in Ruhe")
	var vorher := -1.0
	for i in 101:   # sehr kurze und sehr lange Nachladezeiten: Marken bleiben in Reihenfolge, t bleibt in 0..1
		for r: float in [0.34, 0.46, 0.6]:
			var b := Haende.ablauf(i / 100.0, r, r + 0.25)
			pruefe(b.t >= 0.0 and b.t <= 1.0, "Ablauf %d %%: t in 0..1" % i)
	nahe(Haende.patronentakt(0.0), 0.0, "Takt beginnt am Gürtel")
	nahe(Haende.patronentakt(0.8), 1.0, "bei 80 % steckt die Patrone")
	pruefe(Haende.patronentakt(0.99) < 1.0 and Haende.patronentakt(0.99) > 0.5, "danach holt die Hand schon die nächste")
	for i in 80:
		var w := Haende.patronentakt(i / 100.0)
		pruefe(w >= vorher, "Hand nähert sich der Luke stetig")
		vorher = w
	nahe(Haende.patronentakt(2.4), Haende.patronentakt(0.4), "jede Patrone derselbe Takt")


## Hände an der Waffe: Das Magazin hängt für sich, wandert beim Nachladen mit der linken Hand hinaus und sitzt am Ende wieder.
func teste_haende_im_testraum(spieler: Spieler) -> void:
	var w := spieler.arsenal.geben(Arsenal.daten("sturmgewehr"), false)
	w._zieh = 0.0
	pruefe(w._haende != null and w._haende.get_child_count() == 2, "Waffe in der Hand hat zwei Hände")
	pruefe(w._magazin_halter.get_child_count() == 1, "Sturmgewehr: Magazin hängt als eigenes Teil im Magazinhalter")
	var ganz := w._netz_ganz.get_faces().size()
	var ohne := w._netz.mesh.get_faces().size()
	var nur := (w._magazin_halter.get_child(0) as MeshInstance3D).mesh.get_faces().size()
	pruefe(nur > 0 and ohne + nur == ganz, "Gehäuse und Magazin ergeben zusammen das ganze Modell (%d + %d = %d)" % [ohne, nur, ganz])
	w.magazin.inhalt = 3
	w.nachladen()
	var tiefster := 0.0
	var hand_weg := 0.0
	var ruhe := w._haende.ruhe_links
	while w.laedt_nach:
		await process_frame
		tiefster = minf(tiefster, w._magazin_halter.position.y)
		hand_weg = maxf(hand_weg, w._haende._ort_links.distance_to(ruhe))
	pruefe(tiefster < -0.1, "beim Nachladen wandert das Magazin mit der Hand nach unten hinaus (%.2f m)" % tiefster)
	pruefe(hand_weg > 0.15, "die linke Hand verlässt dabei den Handschutz (%.2f m)" % hand_weg)
	await process_frame
	pruefe(w._magazin_halter.position.is_zero_approx() and w.magazin.inhalt == w.magazin.groesse, "danach sitzt das Magazin und ist voll")
	w.aufsatz_anbringen("magazin_gross")
	pruefe(w._magazin_halter.get_child_count() == 1 and not (w._magazin_halter.get_child(0) is MeshInstance3D),
		"großes Magazin ersetzt das Original und hängt selbst im Magazinhalter")
	var pistole := spieler.arsenal.geben(Arsenal.daten("wachpistole"), false)
	pruefe(pistole._magazin_block != null and not pistole._magazin_block.visible, "Pistole: Magazin steckt unsichtbar im Griff")
	var pump := spieler.arsenal.waffe_mit(Arsenal.daten("pumpgun"))
	if pump:
		spieler.arsenal.geben(Arsenal.daten("pumpgun"), false)
		pump._zieh = 0.0
		pump.magazin.inhalt = 2
		pump.nachladen()
		var patrone := false
		while pump.laedt_nach:
			await process_frame
			patrone = patrone or pump._haende._patrone.visible
		pruefe(patrone, "Pumpgun: die Hand bringt Patronen zur Ladeluke")
		pruefe(not pump._haende._patrone.visible or not pump.laedt_nach, "nach dem Laden ist die Hand leer")


## Durchschlag: Gewehr und Revolver treffen durch den ersten Zombie den nächsten dahinter, mit weniger Wucht.
func teste_durchschlag_im_testraum(szene: Node, spieler: Spieler) -> void:
	nahe(Schaden.nach_durchschlag(100.0, 0), 100.0, "erster Zombie: voller Schaden")
	nahe(Schaden.nach_durchschlag(100.0, 2), 100.0 * Schaden.FAKTOR_DURCHSCHLAG * Schaden.FAKTOR_DURCHSCHLAG, "dritter Zombie: zweimal geschwächt")
	pruefe(Arsenal.daten("sturmgewehr").durchschlag == 1 and Arsenal.daten("revolver").durchschlag == 2
		and Arsenal.daten("dienstpistole").durchschlag == 0 and Arsenal.daten("pumpgun").durchschlag == 0, "Durchschlag je Waffe")
	pruefe(Aufsaetze.werte(Arsenal.daten("maschinenpistole"), ["schwerer_lauf"]).durchschlag == 1, "schwerer Lauf durchschlägt einen Zombie")
	var ziele: Array[ZielZombie] = []
	for i in 4:
		ziele.append(_bohrziel(szene, Vector3(130, 1, -3.0 * i)))
	await physics_frame
	for fall: Array in [["dienstpistole", 1], ["sturmgewehr", 2], ["revolver", 3]]:
		var w := spieler.arsenal.geben(Arsenal.daten(fall[0]), false)
		w.werte.streuung_huefte = 0.0
		w.werte.streuung_visier = 0.0
		spieler.velocity = Vector3.ZERO
		for z in ziele:
			z.leben = 1000.0
		spieler.kamera.global_transform = Transform3D(Basis.IDENTITY, Vector3(130, 1, 4))
		var treffer := [0]
		var zaehlen := func(_art): treffer[0] += 1
		w.getroffen.connect(zaehlen)
		w._schuss_strahlen()
		w.getroffen.disconnect(zaehlen)
		var getroffen := 0
		for z in ziele:
			if z.leben < 1000.0:
				getroffen += 1
		pruefe(getroffen == fall[1], "%s trifft %d Ziele in einer Reihe (%d)" % [fall[0], fall[1], getroffen])
		pruefe(ziele[0].leben < 1000.0 and treffer[0] == 1, "%s: das vorderste Ziel ist getroffen, die Anzeige meldet einmal" % fall[0])
		if fall[1] >= 2:
			var erster := 1000.0 - ziele[0].leben
			var zweiter := 1000.0 - ziele[1].leben
			pruefe(zweiter < erster and zweiter > erster * 0.5, "%s: hinten kommt weniger an (%.0f, dann %.0f)" % [fall[0], erster, zweiter])
	for z in ziele:
		z.queue_free()
	await create_timer(2.0).timeout   # Blut und Schadenszahlen ausklingen lassen, sonst meldet Godot beim Beenden belegte Ressourcen


## Sicher raus (maps/bunker/schleuse/schleusen.gd): Sperrkreise der fairen Regie, Zählbereich der Wetterlampe, Schirm.
## Geschichte „Der Chor“ (quest/chor.gd): Pegel, Uhr, Stellschrauben, Kapitel 1.
func teste_chor() -> void:
	var c := Chor.new()
	pruefe(c.uhr() == "02:48" and is_zero_approx(c.druck()), "bei der Einfahrt: 02:48, noch kein Druck (%s)" % c.uhr())
	pruefe(c.anzahl(6) == 6 and is_equal_approx(c.leben_faktor(), 1.0), "am Anfang ändert der Chor die Wellen nicht")
	pruefe(not c.welle(), "die erste Welle ist keine Chorwelle")
	c.welle_vorbei()
	pruefe(is_equal_approx(c.pegel, Chor.START + Chor.PRO_WELLE), "jede geschaffte Welle macht den Chor lauter")
	c.pegel = 1.0
	pruefe(c.uhr() == "06:00" and c.anzahl(10) == 10 + 4 and c.leben_faktor() > 1.5, "bei vollem Pegel: 06:00, mehr und zähere Gegner")
	pruefe(c.welle() and c.anzahl(10) == 19, "voll: Chorwelle mit noch mehr Gegnern (%d)" % c.anzahl(10))
	c.welle_vorbei()
	pruefe(not c.chorwelle and is_equal_approx(c.pegel, Chor.NACH_CHORWELLE), "nach der Chorwelle fällt der Pegel zurück")
	var w := []
	c.gewarnt = 0
	for i in 4:
		w.append(c.warnung())
	pruefe(w == [0, 1, -1, -1], "Warnungen bei halbem und drei Viertel Pegel, je einmal (%s)" % str(w))
	# Kapitel 1: Hauptschalter, Turbine halten, Obersteiger
	c = Chor.new()
	pruefe(c.kapitel == 1 and c.kapitel_name() == "Blackout" and not c.gebaut_fertig(), "Kapitel 1 heißt Blackout")
	pruefe(not c.obersteiger_gefallen(), "der Obersteiger zählt erst, wenn der Strom da ist")
	pruefe(c.schalter_umlegen() and not c.schalter_umlegen(), "der Hauptschalter liegt nur einmal um")
	pruefe(not c.turbine_laufen(10.0, true) and is_equal_approx(c.turbine, 10.0), "mit jemandem in der Halle läuft die Turbine hoch")
	c.turbine_laufen(10.0, false)
	pruefe(is_equal_approx(c.turbine, 10.0 - 10.0 * Chor.TURBINE_RUECKLAUF), "ohne jemanden läuft sie langsam zurück")
	var voll := false
	for i in 100:
		voll = c.turbine_laufen(1.0, true) or voll
	pruefe(voll and c.schritt == Chor.Schritt.OBERSTEIGER, "voll gelaufen: Strom, dann der Obersteiger")
	var pegel := c.pegel
	pruefe(c.obersteiger_gefallen() and c.kapitel == 2 and not c.gebaut_fertig(), "der Obersteiger fällt: Kapitel 1 geschafft")
	pruefe(is_equal_approx(c.pegel, maxf(0.0, pegel - Chor.KAPITEL_ZURUECK)) and c.uhr() < "02:48", "das Kapitel dreht den Chor zurück (%s)" % c.uhr())
	# Kapitel 2: Bombe laden, Fahrt, Warte, Betriebsführer
	pruefe(c.festung_laeuft() and c.festung == Chor.Festung.LADEN and c.kapitel_name() == "Rollende Festung", "Kapitel 2 heißt Rollende Festung")
	pruefe(not c.fracht_angekommen() and not c.warte_uebernehmen(), "ohne Bombe geht es nicht weiter")
	pruefe(c.bombe_laden() and not c.bombe_laden() and is_equal_approx(c.fracht, Chor.FRACHT_STABIL), "die Bombe kommt auf die Bahn, voll heil")
	pruefe(not c.fracht_schaden(Chor.fracht_zehrt(2, 1.0)) and is_equal_approx(c.fracht, Chor.FRACHT_STABIL - 2.0 * Chor.FRACHT_ZOMBIE), "zwei Zombies an der Fracht zehren doppelt")
	pegel = c.pegel
	pruefe(c.fracht_schaden(1000.0) and c.festung == Chor.Festung.LADEN and c.bomben == 1, "zu viel: die Bombe platzt, eine neue muss her")
	pruefe(is_equal_approx(c.pegel, pegel + Chor.FRACHT_PEGEL), "eine geplatzte Bombe macht den Chor lauter")
	c.bombe_laden()
	pruefe(c.fracht_angekommen() and c.festung == Chor.Festung.WARTE and not c.fracht_schaden(1000.0), "oben angekommen ist die Fracht sicher")
	pruefe(c.warte_uebernehmen() and not c.uebernahme_laufen(10.0, true) and not c.uebernahme_laufen(5.0, false), "die Grubenwarte will gehalten werden")
	var boss := false
	for i in 60:
		boss = c.uebernahme_laufen(1.0, true) or boss
	pruefe(boss and c.festung == Chor.Festung.BOSS, "übernommen: der Betriebsführer kommt")
	pruefe(c.betriebsfuehrer_gefallen() and c.kapitel == 3 and not c.gebaut_fertig(), "Kapitel 2 geschafft, weiter mit Kapitel 3")
	# Kapitel 3: hinauf, Pulse mit Warnung, Verstärker, Direktor
	pruefe(c.kapitel_name() == "Der Sender" and c.sender == Chor.Sender.HINAUF, "Kapitel 3 heißt Der Sender")
	pruefe(c.puls_takt(100.0) == 0 and not c.verstaerker_zerstoert() and not c.direktor_gefallen(), "vor der Direktion pulst nichts")
	pruefe(c.sender_erreicht() and not c.sender_erreicht() and c.sender == Chor.Sender.VERSTAERKER, "in der Direktion wacht der Mast auf")
	var takte := []
	for i in roundi(Chor.PULS_ERSTER + Chor.PULS_ALLE):
		var t := c.puls_takt(1.0)
		if t != 0:
			takte.append([i + 1, t])
	pruefe(takte == [[roundi(Chor.PULS_ERSTER - Chor.PULS_WARNUNG), 1], [roundi(Chor.PULS_ERSTER), 2],
		[roundi(Chor.PULS_ERSTER + Chor.PULS_ALLE - Chor.PULS_WARNUNG), 1], [roundi(Chor.PULS_ERSTER + Chor.PULS_ALLE), 2]],
		"erst die Warnung, dann der Puls, im festen Takt (%s)" % str(takte))
	pegel = c.pegel
	c.puls_trifft()
	pruefe(is_equal_approx(c.pegel, pegel + Chor.PULS_PEGEL) and c.puls_treffer == 1, "ein Puls ohne Deckung macht den Chor lauter")
	pruefe(not c.verstaerker_zerstoert() and not c.verstaerker_zerstoert() and c.verstaerker == 1, "zwei Verstärker zerschossen, einer steht")
	pruefe(c.verstaerker_zerstoert() and c.sender == Chor.Sender.DIREKTOR and c.puls_takt(100.0) == 0, "der letzte: der Mast schweigt, der Direktor kommt")
	pruefe(c.direktor_gefallen() and c.kapitel == 4 and not c.gebaut_fertig(), "Kapitel 3 geschafft, weiter mit dem Finale")
	# Kapitel 4: Herz, Ader, Wahl, Ausfahrt, drei Enden
	pruefe(c.kapitel_name() == "Herz + Ausfahrt" and c.finale == Chor.Finale.HERZ, "Kapitel 4 heißt Herz + Ausfahrt")
	pruefe(not c.bombe_scharf() and not c.praemie_nehmen() and not c.ader_gefallen(), "erst das Herz, dann die Wahl")
	pruefe(c.herz_erreicht() and not c.herz_erreicht() and c.ader_gefallen() and c.finale == Chor.Finale.WAHL, "am Krater erwacht die Ader, ihr Herz fällt")
	var p2 := Chor.new()
	p2.kapitel = 4
	p2.herz_erreicht()
	p2.ader_gefallen()
	pruefe(p2.praemie_nehmen() and p2.ende == Chor.Ende.PRAEMIE and p2.gebaut_fertig() and not p2.bombe_scharf(), "Ende Prämie: die Bombe bleibt kalt")
	pruefe(c.bombe_scharf() and is_equal_approx(c.ausfahrt, Chor.AUSFAHRT_DAUER), "scharf: die Zündung läuft")
	pruefe(c.ausfahrt_laufen(30.0, false) == Chor.Ende.KEINS and is_equal_approx(c.ausfahrt, Chor.AUSFAHRT_DAUER - 30.0), "die Zeit läuft, solange nicht alle oben sind")
	var p3 := Chor.new()
	p3.kapitel = 4
	p3.herz_erreicht()
	p3.ader_gefallen()
	p3.bombe_scharf()
	pruefe(p3.ausfahrt_laufen(Chor.AUSFAHRT_DAUER + 1.0, false) == Chor.Ende.MITSINGEN, "zu spät: Ihr singt mit")
	pruefe(c.ausfahrt_laufen(1.0, true) == Chor.Ende.SCHWEIGT and c.pegel == 0.0 and c.gebaut_fertig(), "alle oben: Die Grube schweigt")
	for e in [Chor.Ende.SCHWEIGT, Chor.Ende.PRAEMIE, Chor.Ende.MITSINGEN]:
		pruefe(Englisch.TEXTE.has(Chorwerk.ende_titel(e)) and Englisch.TEXTE.has(Chorwerk.ende_text(e)), "Ende %d hat Titel und Text auf Englisch" % e)
	pruefe(Chorwerk.ende_text(Chor.Ende.SCHWEIGT).contains(str(Chor.ZAEHLWERK)), "das Zählwerk zeigt 5")
	pruefe(Chor.sender_resonanz("", 0, "echo") == ["echo", 1], "ohne Resonanz stimmt der Sender Stufe I")
	pruefe(Chor.sender_resonanz("zeitriss", 1, "echo") == ["zeitriss", 2], "mit Resonanz eine Stufe höher, dieselbe Art")
	pruefe(Chor.sender_resonanz("zeitriss", 4, "echo") == ["zeitriss", 5] and Chor.sender_resonanz("zeitriss", Waffenleiter.STUFEN, "echo").is_empty(), "eine Stufe der Waffenleiter mehr, auf Stufe X nichts zu stimmen")
	for kennung: String in Chorwerk.FUNK:
		pruefe(Englisch.TEXTE.has(String(Chorwerk.FUNK[kennung])), "Lejlas Funk „%s“ hat eine englische Zeile" % kennung)


## Bajos Spielsaal (maps/bunker/markt/spielsaal/saalplan.gd): Einsätze 1–20 Kristalle, jedes Gerät mit Hausvorteil.
func _k(r: int, f := 0) -> int:   # Karte: Rang 0 = Zwei … 12 = Ass, Farbe 0 … 3
	return f * 13 + r


func teste_poker() -> void:
	# Kartenbild: Zahlkarten zeigen so viele Augen wie ihr Wert (früher sah jede Karte wie ein Ass aus)
	var bilder := preload("res://maps/bunker/markt/marktbilder.gd")
	for r in range(2, 11):
		var augen: Array[Vector2] = bilder.augen(r)
		var verschieden := {}
		for a: Vector2 in augen:
			verschieden[a] = true
			pruefe(a.x >= 0.0 and a.x <= 1.0 and a.y >= 0.0 and a.y <= 1.0, "Auge der %d liegt im Feld" % r)
		pruefe(augen.size() == r and verschieden.size() == r, "die %d hat %d Augen" % [r, r])
	pruefe(bilder.rang_name(1) == "A" and bilder.rang_name(10) == "10" and bilder.rang_name(13) == "K", "Index in der Ecke")
	var w := Poker.wert
	var royal: int = w.call([_k(12), _k(11), _k(10), _k(9), _k(8), _k(2, 1), _k(3, 2)])
	var vierling: int = w.call([_k(5), _k(5, 1), _k(5, 2), _k(5, 3), _k(12, 1)])
	var full: int = w.call([_k(4), _k(4, 1), _k(4, 2), _k(9, 3), _k(9, 1)])
	var flush: int = w.call([_k(1), _k(4), _k(7), _k(9), _k(11)])
	var strasse: int = w.call([_k(4), _k(5, 1), _k(6, 2), _k(7, 3), _k(8, 1)])
	var rad: int = w.call([_k(12), _k(0, 1), _k(1, 2), _k(2, 3), _k(3, 1)])
	var drilling: int = w.call([_k(7), _k(7, 1), _k(7, 2), _k(1, 3), _k(3, 1)])
	var zwei: int = w.call([_k(7), _k(7, 1), _k(3, 2), _k(3, 3), _k(12, 1)])
	var paar: int = w.call([_k(7), _k(7, 1), _k(3, 2), _k(5, 3), _k(12, 1)])
	var hoch: int = w.call([_k(0), _k(2, 1), _k(5, 2), _k(7, 3), _k(12, 1)])
	pruefe(royal > vierling and vierling > full and full > flush and flush > strasse and strasse > rad and rad > drilling
		and drilling > zwei and zwei > paar and paar > hoch, "Poker: Reihenfolge der Hände von Straßenflush bis höchste Karte")
	pruefe(Poker.kategorie(royal) == 8 and Poker.kategorie(rad) == 4 and Poker.kategorie(hoch) == 0, "Poker: Kategorien, A-2-3-4-5 ist eine Straße")
	pruefe(w.call([_k(12), _k(12, 1), _k(5), _k(2, 2), _k(0, 3)]) > w.call([_k(11), _k(11, 1), _k(12, 2), _k(10, 3), _k(9)]),
		"Poker: Paar Asse schlägt Paar Könige")
	pruefe(w.call([_k(9), _k(9, 1), _k(9, 2), _k(4), _k(4, 1), _k(4, 2), _k(0)]) == w.call([_k(9), _k(9, 1), _k(9, 2), _k(4), _k(4, 1)]),
		"Poker: zwei Drillinge sind ein Full House")
	pruefe(Poker.rake(100, true) == 10 and Poker.rake(1000, true) == 30 and Poker.rake(100, false) == 0,
		"Poker: Rake 10 %, höchstens 3 Kristalle, ohne Flop nichts")
	pruefe(Poker.auszahlung(99) == 9 and Poker.auszahlung(-5) == 0, "Poker: Auszahlung in ganzen Kristallen, Rest bleibt bei Bajo")
	# Eine Hand heads-up: Blinds, Passen ohne Rake
	var r := Pokerrunde.new()
	r.setzen(0, "Du", 100, true)
	r.setzen(2, "Gast", 100, false)
	r.starten()
	pruefe(r.knopf == 0 and int(r.sitze[0].einsatz) == r.klein and int(r.sitze[2].einsatz) == r.gross and r.am_zug == 0,
		"Poker: heads-up setzt der Knopf den kleinen Blind und beginnt")
	pruefe(not r.handeln(2, "schieben") and r.handeln(0, "passen") and r.phase == Pokerrunde.Phase.ENDE
		and int(r.sitze[2].chips) == 101 and r.letzter_rake == 0, "Poker: wer passt, verliert seinen Blind, ohne Flop kein Rake")
	# Bis zum Ende: feste Karten, Asse gegen Könige
	r.stapel_fest = [_k(12), _k(11), _k(12, 1), _k(11, 1), _k(0, 2), _k(4, 3), _k(7, 2), _k(9, 3), _k(2, 2)]
	r.starten()   # Knopf jetzt Platz 2, gegeben wird links vom Knopf
	var asse: int = 0 if Poker.rang(r.sitze[0].karten[0]) == 12 else 2
	pruefe(r.handeln(r.am_zug, "erhoehen", 20) and r.handeln(r.am_zug, "mitgehen"), "Poker: erhöhen und mitgehen vor dem Flop")
	pruefe(r.tisch.size() == 3 and r.strasse == 1, "Poker: Flop liegt nach der ersten Setzrunde")
	for _n in 6:
		if r.phase == Pokerrunde.Phase.SETZEN:
			r.handeln(r.am_zug, "schieben")
	pruefe(r.phase == Pokerrunde.Phase.ENDE and r.tisch.size() == 5 and r.letzter_rake == 4
		and int(r.sitze[asse].chips) + int(r.sitze[2 - asse].chips) == 200 - 4, "Poker: Asse gewinnen, Bajo nimmt 10 % vom Pot")
	pruefe(int(r.sitze[asse].chips) > int(r.sitze[2 - asse].chips), "Poker: die bessere Hand bekommt den Pot")
	# Seitentopf: drei Spieler alles drin mit verschiedenen Stapeln
	var s := Pokerrunde.new()
	s.setzen(0, "A", 30, true)
	s.setzen(1, "B", 80, false)
	s.setzen(2, "C", 200, false)
	s.stapel_fest = [_k(12), _k(11), _k(10), _k(12, 1), _k(11, 1), _k(10, 1), _k(0, 2), _k(4, 3), _k(7, 2), _k(9, 3), _k(2, 2)]
	s.starten()
	var vorher := 310
	for _n in 10:
		if s.phase == Pokerrunde.Phase.SETZEN:
			s.handeln(s.am_zug, "alles")
	var summe := 0
	for p in s.sitze:
		summe += int(p.chips)
	pruefe(s.phase == Pokerrunde.Phase.ENDE and summe + s.letzter_rake == vorher, "Poker: Seitentöpfe verlieren und erfinden keine Chips")
	pruefe(s.letzter_rake == 30, "Poker: Rake höchstens 3 Kristalle (30 Chips)")
	# Grubenpoker: fünf Karten, einmal tauschen
	var g := Pokerrunde.new()
	g.variante = "grubenpoker"
	g.setzen(1, "Du", 100, true)
	g.setzen(3, "Gast", 100, false)
	g.starten()
	pruefe((g.sitze[1].karten as Array).size() == 5, "Grubenpoker: fünf Karten auf die Hand")
	g.handeln(g.am_zug, "mitgehen")
	g.handeln(g.am_zug, "schieben")
	pruefe(g.phase == Pokerrunde.Phase.TAUSCH, "Grubenpoker: nach der ersten Setzrunde wird getauscht")
	var alt: Array = (g.sitze[g.am_zug].karten as Array).duplicate()
	var wer := g.am_zug
	g.tauschen(wer, [0, 1, 2, 3])
	pruefe(int(alt[3]) == int(g.sitze[wer].karten[3]) and int(alt[0]) != int(g.sitze[wer].karten[0]), "Grubenpoker: höchstens drei Karten tauschen")
	g.tauschen(g.am_zug, [])
	pruefe(g.phase == Pokerrunde.Phase.SETZEN, "Grubenpoker: nach dem Tausch zweite Setzrunde")
	# Viele Hände nur Stammgäste: keine Chips verloren außer Rake, Bajo verdient
	var t := Pokerrunde.new()
	t.los.seed = 9
	for i in 4:
		t.setzen(i, "G%d" % i, 150, false)
	var rake_summe := 0
	var gut := true
	for _h in 60:
		if not t.starten():
			break
		for _z in 60:
			if not t.laeuft():
				break
			t.ki_handeln(t.am_zug, Poker.FREI_GESCHICK)
		rake_summe += t.letzter_rake
		var chips := 0
		for p in t.sitze:
			chips += int(p.chips)
		gut = gut and t.phase == Pokerrunde.Phase.ENDE and chips + rake_summe == 600
	pruefe(gut, "Poker: Stammgäste spielen jede Hand zu Ende, Chips + Rake bleiben gleich")
	pruefe(rake_summe > 0, "Poker: auf Dauer gewinnt Bajo (Rake)")
	pruefe(Poker.staerke([_k(12), _k(12, 1)], [], 1, true, t.los, 300) > 0.75 and Poker.staerke([_k(0), _k(5, 1)], [], 3, true, t.los, 300) < 0.25,
		"Poker: Asse sind stark, 2-7 ist schwach")
	for id: String in Poker.HAUSTISCHE:
		var h: Dictionary = Poker.HAUSTISCHE[id]
		pruefe(int(h.buyin) in Poker.BUYINS and float(h.geschick) > Poker.FREI_GESCHICK - 0.1, "Haustisch %s: Buy-in wie am freien Tisch" % id)
	var direktor: Dictionary = Herausforderungen.LISTE["direktorentisch"]
	pruefe(Herausforderungen.WERTE.has(String(direktor.wert)) and String(direktor.lackierung) == Poker.LACK
		and ResourceLoader.exists("res://waffen/tarnungen/%s.png" % Poker.LACK), "Direktorentisch: der Direktorenlack ist eine Herausforderung mit Motiv")


## Blackjack-Tisch (markt/spielsaal/blackjack.gd): Werte, Bank zieht auf weiche 17, Auszahlung, Hausvorteil.
func teste_blackjack() -> void:
	pruefe(Blackjack.wert([_k(12), _k(11)]) == 21 and Blackjack.ist_blackjack([_k(12), _k(8)]), "Blackjack: Ass und Bild sind 21")
	pruefe(Blackjack.wert([_k(12), _k(12, 1), _k(7)]) == 21 and Blackjack.weich([_k(12), _k(4)]) and not Blackjack.weich([_k(12), _k(4), _k(9)]),
		"Blackjack: Asse zählen 11 oder 1")
	pruefe(Blackjack.bank_zieht([_k(12), _k(4)]) and not Blackjack.bank_zieht([_k(8), _k(5)]) and Blackjack.bank_zieht([_k(8), _k(4)]),
		"Blackjack: die Bank zieht auf weiche 17, hält auf harter 17")
	pruefe(Blackjack.auszahlung([_k(12), _k(8)], [_k(8), _k(7)], 5) == 12 and Blackjack.auszahlung([_k(12), _k(8)], [_k(12, 1), _k(9)], 5) == 5,
		"Blackjack zahlt 3 : 2 abgerundet, gegen einen Blackjack der Bank zurück")
	pruefe(Blackjack.auszahlung([_k(8), _k(7)], [_k(8), _k(5), _k(8)], 4) == 8 and Blackjack.auszahlung([_k(8), _k(5), _k(9)], [_k(8), _k(5), _k(8)], 4) == 0
		and Blackjack.auszahlung([_k(8), _k(7)], [_k(8), _k(7)], 4) == 4, "Blackjack: Bank über 21 zahlt doppelt, wer selbst drüber ist, verliert zuerst")
	pruefe(Blackjack.bester_zug([_k(7), _k(0)], _k(4)) == "doppeln" and Blackjack.bester_zug([_k(8), _k(4)], _k(4)) == "halten"
		and Blackjack.bester_zug([_k(8), _k(4)], _k(8)) == "ziehen", "Blackjack: beste Strategie (11 doppeln, 16 gegen 6 halten, gegen 10 ziehen)")
	pruefe(Blackjack.naechster_einsatz(0, 30) == 1 and Blackjack.naechster_einsatz(20, 30) == 1 and Blackjack.naechster_einsatz(5, 6) == 1,
		"Blackjack: Einsatz in Stufen bis 20 Kristalle")
	var los := RandomNumberGenerator.new()
	los.seed = 21
	var ev := Blackjack.erwartung(60000, 4, los)
	pruefe(ev < 0.995 and ev > 0.94, "Blackjack: Bajo gewinnt auch gegen die beste Strategie (%.3f)" % ev)


## Klänge der wandelnden Kolonie (klang/kolonieklang.gd): gebacken, richtig lang, die Schleifen laufen rund, der Schlag
## von „kippen“ und die Glocke von „aufwachen“ sitzen dort, wo der Riss dunkel wird, das Schild ist nur ein leiser Hinweis.
func teste_kolonieklang() -> void:
	var spitze := {}
	for art: String in Kolonieklang.ARTEN:
		pruefe(ResourceLoader.exists(Kolonieklang.pfad(art)), "Kolonieklang gebacken: %s" % art)
		var klang := Klang.kolonie(art) as AudioStreamWAV
		pruefe(klang != null and absf(klang.get_length() - float(Kolonieklang.ARTEN[art])) < 0.05, "Kolonieklang „%s“ ist %.1f s lang" % [art, Kolonieklang.ARTEN[art]])
		pruefe((klang.loop_mode == AudioStreamWAV.LOOP_FORWARD) == (art in Kolonieklang.SCHLEIFEN), "Kolonieklang „%s“: Schleife stimmt" % art)
		if art in ["brand", "glut"]:
			continue
		var roh := Kolonieklang.rechnen(art)
		var laut := 0
		var vor := 0
		var schlag := 0
		var um := int(Kolonieklang.SCHLAG * Kolonieklang.RATE)
		for i in roh.data.size() / 2:
			var x := absi(roh.data.decode_s16(i * 2))
			laut = maxi(laut, x)
			if i > um - 300 and i < um - 100:
				vor = maxi(vor, x)
			elif i >= um and i < um + 1200:
				schlag = maxi(schlag, x)
		spitze[art] = laut / 32767.0
		if art == "kippen":
			pruefe(vor < laut / 6 and schlag > laut * 0.9, "kippen: ein Wimpernschlag Stille, dann der Schlag (%d, %d)" % [vor, schlag])
		elif art == "aufwachen":
			pruefe(schlag > laut * 0.7, "aufwachen: der Glockenton sitzt auf dem Schlag")
		elif art == "traum":
			var n := roh.data.size() / 2
			var schritt := 0
			for i in range(1, n):
				schritt = maxi(schritt, absi(roh.data.decode_s16(i * 2) - roh.data.decode_s16(i * 2 - 2)))
			var naht := absi(roh.data.decode_s16(0) - roh.data.decode_s16(n * 2 - 2))
			pruefe(n == int(Kolonieklang.RATE * float(Kolonieklang.ARTEN.traum)) and naht <= schritt, "traum läuft ohne Sprung rund (%d, größter Schritt %d)" % [naht, schritt])
	pruefe(float(spitze.schild) < float(spitze.tuer_auf) * 0.5 and float(spitze.traum) < float(spitze.kippen) * 0.6, "Schild und Traumbett bleiben unter Tür und Kippen (%s)" % [spitze])


## Akte der Zechenkolonie (modi/wellen/akte.gd): Wellen je Akt, Umschmelzen, Umbaukarten, Rüstwerk je Akt.
## Raumvorrat der Kolonie (kolonie/raumvorrat.gd): würfeln, fest, Varianten im Plan.
func teste_raumvorrat() -> void:
	var stand := Steuerung.herausforderungen
	Steuerung.herausforderungen = Herausforderungen.new()
	var frei_vorher := Steuerung.frei
	Steuerung.frei = false
	var anfang := RandomNumberGenerator.new()
	anfang.seed = 4
	for i in 20:
		pruefe(Raumvorrat.wuerfeln(anfang).lichtspiele == "lichtspiele" and Raumvorrat.naechster("lichtspiele", "", anfang, true) == "kopfstand",
			"Raumvorrat: Gesperrtes kommt nicht")
	pruefe(Raumvorrat.naechster("lichtspiele", "lichtspiele", anfang) == "lichtspiele", "ohne freien zweiten Raum bleibt der alte")
	Steuerung.frei = true
	pruefe(Raumvorrat.naechster("lichtspiele", "lichtspiele", anfang) == "kristallgarten", "im freien Modus kommt der Kristallgarten sofort")
	Steuerung.frei = frei_vorher
	for id: String in Herausforderungen.LISTE:
		Steuerung.herausforderungen.erledigt.append(id)
	var z := RandomNumberGenerator.new()
	z.seed = 9
	var gesehen := {}
	for i in 40:
		var w := Raumvorrat.wuerfeln(z)
		for platz: String in w:
			pruefe(w[platz] in Raumvorrat.PLAETZE[platz], "Raumvorrat: %s steht auf %s" % [w[platz], platz])
			gesehen[w[platz]] = true
	pruefe(Raumvorrat.RAEUME.keys().all(func(r: String): return gesehen.has(r) != Raumvorrat.ist_traum(r)),
		"Raumvorrat: jeder echte Raum kommt einmal dran, ein falscher steht nie am Anfang da")
	Raumvorrat.fest = {"lohnbuero": "sprengmeisterei", "lichtspiele": "falsch"}
	Raumvorrat.wuerfeln(z)
	pruefe(Raumvorrat.raum("lohnbuero") == "sprengmeisterei" and Raumvorrat.steht("sprengmeisterei") and not Raumvorrat.steht("lohnbuero"),
		"Raumvorrat: fest gewinnt")
	pruefe(Raumvorrat.raum("lichtspiele") in Raumvorrat.PLAETZE["lichtspiele"], "Raumvorrat: unbekannter Raum würfelt")
	var raeume := Raumvorrat.raeume(KoloniePlan.RAEUME_ROH)
	var buero: Dictionary = raeume.filter(func(r: Dictionary): return r.name == "lohnbuero")[0]
	var gang: Dictionary = raeume.filter(func(r: Dictionary): return r.name == "gang_lohn")[0]
	var strasse: Dictionary = raeume.filter(func(r: Dictionary): return r.name == "strasse")[0]
	pruefe(buero.variante == "sprengmeisterei" and buero.boden == Raumvorrat.RAEUME.sprengmeisterei.boden and not gang.has("variante")
		and not strasse.has("variante") and buero.rechteck == KoloniePlan.RAEUME_ROH.filter(func(r: Dictionary): return r.name == "lohnbuero")[0].rechteck,
		"Raumvorrat: der Bauplatz trägt den Raum, Rechteck und Nachbarn bleiben")
	pruefe(not KoloniePlan.RAEUME_ROH.filter(func(r: Dictionary): return r.name == "lohnbuero")[0].has("variante"), "Raumvorrat: der Grundriss selbst bleibt unberührt")
	for r: String in Raumvorrat.RAEUME:
		if not Raumvorrat.ist_traum(r):
			pruefe(Englisch.TEXTE.has(Raumvorrat.titel(r)) and Englisch.TEXTE.has(String(Raumvorrat.RAEUME[r].schild)), "Raumvorrat: %s auch auf Englisch" % r)
	# Regeln des falschen Raums: erst unter Druck, mit Geduld sicher, Lohn und Ziel wachsen mit der Welle
	pruefe(Raumvorrat.druck(0, 1.0) == 0.0 and Raumvorrat.druck(8, 1.0) > Raumvorrat.DRUCK_AB and Raumvorrat.druck(2, 0.3) > Raumvorrat.DRUCK_AB
		and Raumvorrat.druck(40, 0.0) == 1.0, "Druck: Zombies in der Nähe und verlorenes Leben")
	pruefe(Raumvorrat.traum_chance(1, 1.0, 9) == 0.0 and Raumvorrat.traum_chance(5, 0.1, 9) == 0.0, "falscher Raum: nicht in Welle 1, nicht in Ruhe")
	pruefe(Raumvorrat.traum_chance(5, 0.5, 0) < Raumvorrat.traum_chance(5, 0.5, 1) and Raumvorrat.traum_chance(5, 0.5, 4) == 1.0,
		"falscher Raum: Mit jedem Mal wird er wahrscheinlicher, irgendwann sicher")
	for welle in range(2, 40):
		pruefe(Raumvorrat.traum_ziel(welle) <= Raumvorrat.traum_ziel(welle + 1) and Raumvorrat.traum_lohn(welle) <= Raumvorrat.traum_lohn(welle + 1), "Ziel und Lohn wachsen (Welle %d)" % welle)
	# Schaltwarte: Volllast lohnt sich gegenüber drei Hebeln, wer durch den Streifen läuft, überlebt ihn kaum
	pruefe(Raumvorrat.SCHALT_VOLLLAST > Raumvorrat.SCHALT_PREIS and Raumvorrat.SCHALT_VOLLLAST < Raumvorrat.SCHALT_PREIS * Raumvorrat.SCHALT_FALLEN
		and Raumvorrat.SCHALT_PAUSE > Raumvorrat.SCHALT_DAUER, "Schaltwarte: Preise und Pause")
	pruefe(Raumvorrat.SCHALT_BREITE / (3.0 * Raumvorrat.SCHALT_BREMSE) * Raumvorrat.SCHALT_SCHADEN > 1.0, "Schaltwarte: ein Zombie mit 3 m/s stirbt im Vorhang")
	var bogen := Lichtbogen.zacken(Vector3.ZERO, Vector3(10, 0, 0), 0.4)
	pruefe(bogen.size() == (1 << Lichtbogen.STUFEN) + 1 and bogen[0] == Vector3.ZERO and bogen[-1] == Vector3(10, 0, 0), "Lichtbogen: Anfang und Ende bleiben am Mast")
	pruefe(Raumvorrat.traum_ziel(99) * Raumvorrat.TRAUM_TAKT < Raumvorrat.TRAUM_DAUER, "auch spät kommen in der Zeit genug Zombies fürs Ziel")
	for platz: String in Raumvorrat.PLAETZE:
		for i in 12:
			pruefe(Raumvorrat.naechster(platz, Raumvorrat.PLAETZE[platz][0], z) in Raumvorrat.PLAETZE[platz].slice(1), "stiller Tausch: ein anderer echter Raum")
			pruefe(Raumvorrat.naechster(platz, "", z, true) in Raumvorrat.TRAEUME[platz], "falscher Raum aus der Liste der Träume")
	Raumvorrat.fest = {}
	Raumvorrat.gewaehlt = {}
	Steuerung.herausforderungen = stand


func teste_akte() -> void:
	pruefe(Akte.akt_von(0) == 1 and Akte.akt_von(5) == 1 and Akte.akt_von(6) == 2 and Akte.akt_von(20) == 4, "Akt zu Welle")
	pruefe(Akte.ist_aktende(5) and Akte.ist_aktende(10) and not Akte.ist_aktende(0) and not Akte.ist_aktende(7), "Akt endet mit der Bosswelle")
	pruefe(Akte.WELLEN_JE_AKT == Wellen.BOSS_ALLE, "ein Akt dauert genau bis zur nächsten Bosswelle")
	pruefe(Akte.umschmelzen(10) == 9 and Akte.umschmelzen(0) == 0, "Umschmelzen: X wird IX, ohne Stufe bleibt nichts")
	for stufe in range(1, 11):
		var neu := Akte.umschmelzen(stufe)
		pruefe(neu <= stufe and Waffenleiter.kristalle_bis(neu) <= Waffenleiter.kristalle_bis(stufe) * Akte.SCHMELZ_REST + 0.001,
			"Umschmelzen kostet etwas (Stufe %d → %d)" % [stufe, neu])
	pruefe(Akte.ruestwerk_bis(1) == Waffenleiter.STIMMWERK_BIS and Akte.ruestwerk_bis(2) == 7 and Akte.ruestwerk_bis(3) == 10
		and Akte.ruestwerk_bis(9) == 10, "Rüstwerk baut je Akt höher (III, VII, X)")
	var z := RandomNumberGenerator.new()
	z.seed = 7
	var karten := Akte.karten_ziehen(z)
	pruefe(Akte.karten_ziehen(z, ["hetze", "lohntag"]).size() == 2 and Akte.befehl_ziehen(z, ["akkord"]) == "akkord", "gezogen wird nur aus dem, was frei ist")
	pruefe(karten.size() == 3 and karten[0] != karten[1] and karten[1] != karten[2] and karten[0] != karten[2], "drei verschiedene Umbaukarten")
	for id: String in Akte.KARTEN:
		var k: Dictionary = Akte.KARTEN[id]
		var gut := 0
		var schlecht := 0
		for wirkung in ["punkte", "funde", "bosskern", "traumlohn", "pause"]:
			gut += 1 if Akte.faktor(id, wirkung) > 1.0 or (wirkung == "bosskern" and k.has("bosskern")) else 0
		schlecht += 1 if Akte.faktor(id, "traum") > 1.0 or Akte.faktor(id, "funde") < 1.0 else 0
		for wirkung in ["anzahl", "leben", "tempo", "boss"]:
			gut += 1 if Akte.faktor(id, wirkung) < 1.0 else 0
			schlecht += 1 if Akte.faktor(id, wirkung) > 1.0 else 0
		schlecht += 1 if Akte.faktor(id, "punkte") < 1.0 or Akte.faktor(id, "pause") < 1.0 else 0
		pruefe(gut > 0 and schlecht > 0 and k.has("titel") and k.has("segen") and k.has("fluch"), "Karte %s hat Segen und Fluch" % id)
	pruefe(is_equal_approx(Akte.faktor("", "punkte"), 1.0) and is_equal_approx(Akte.faktor("lohntag", "leben"), 1.0), "ohne Karte bleibt alles")
	var angebot := Akte.angebote(z, ["pumpgun"])
	pruefe(angebot.size() == Akte.ANGEBOTE and not angebot.has("pumpgun"), "die eigene Waffe hängt nicht an der Umschmelze")
	# Schichtbefehle: jeder hat Titel, Segen und Fluch (auch englisch), Faktoren multiplizieren sich mit der Karte
	for id: String in Akte.BEFEHLE:
		var b: Dictionary = Akte.BEFEHLE[id]
		pruefe(b.has("titel") and b.has("segen") and b.has("fluch") and Englisch.TEXTE.has(b.titel) and Englisch.TEXTE.has(b.segen)
			and Englisch.TEXTE.has(b.fluch), "Schichtbefehl %s: Titel, Segen, Fluch (DE/EN)" % id)
	pruefe(is_equal_approx(Akte.faktor_mit("lohntag", "stromsperre", "punkte"), 1.5 * 1.25)
		and is_equal_approx(Akte.faktor_mit("", "", "anzahl"), 1.0), "Karte und Befehl wirken zusammen")
	pruefe(Akte.bosskerne("doppelschicht", "sonderschicht") == 2 and Akte.bosskerne("", "") == 0, "Bosskerne aus Karte und Befehl")
	z.seed = 3
	pruefe(Akte.BEFEHLE.has(Akte.befehl_ziehen(z)), "ein Befehl wird gewürfelt")


func teste_saalplan() -> void:
	pruefe(Saalplan.naechster_einsatz(0) == 1 and Saalplan.naechster_einsatz(3) == 5 and Saalplan.naechster_einsatz(20) == 1
		and Saalplan.naechster_einsatz(5, 7) == 1 and Saalplan.naechster_einsatz(0, 0) == 0, "Einsatz in Stufen bis 20, dann von vorn, nie mehr als da ist")
	pruefe(Saalplan.naechster_einsatz(0, 20, Saalplan.KESSEL_STUFEN) == 2 and Saalplan.naechster_einsatz(0, 1, Saalplan.KESSEL_STUFEN) == 0,
		"Kessel und Kiste fangen bei 2 an")
	for stufen: Array in [Saalplan.STUFEN, Saalplan.KESSEL_STUFEN, Saalplan.KISTE_EINSAETZE]:
		pruefe(int(stufen[0]) >= Saalplan.EINSATZ_MIN and int(stufen[-1]) == Saalplan.EINSATZ_MAX, "jede Leiter von Einsätzen endet bei 20")
	# Grubenrad: 9 rot, 9 schwarz, 2 grün; Quoten 2 und 9 → 90 %
	var zahl := {"rot": 0, "schwarz": 0, "gruen": 0}
	for f in Saalplan.RAD_FELDER:
		zahl[Saalplan.rad_farbe(f)] += 1
		pruefe(Saalplan.feld_bei(Saalplan.rad_winkel(f)) == f and Saalplan.feld_bei(Saalplan.rad_winkel(f) + 8.5) == f
			and Saalplan.feld_bei(Saalplan.rad_winkel(f) - 8.5) == f, "Feld %d steht unter dem Zeiger, auch knapp neben der Mitte" % f)
	pruefe(zahl.rot == 9 and zahl.schwarz == 9 and zahl.gruen == 2, "Rad: 9 rot, 9 schwarz, 2 grün (%s)" % zahl)
	for farbe: String in Saalplan.RAD_FARBEN:
		pruefe(Saalplan.rad_erwartung(farbe) < 0.95 and Saalplan.rad_erwartung(farbe) > 0.8, "Rad: %s gibt im Schnitt %.2f zurück" % [farbe, Saalplan.rad_erwartung(farbe)])
	pruefe(Saalplan.rad_auszahlung({"rot": 5, "gruen": 2}, 1) == 10 and Saalplan.rad_auszahlung({"rot": 5, "gruen": 2}, 0) == 18
		and Saalplan.rad_auszahlung({"rot": 5}, 2) == 0, "Rad zahlt nur die Farbe, die fällt")
	pruefe(Saalplan.rad_feld(0.0) == 0 and Saalplan.rad_feld(0.999) == 19 and Saalplan.rad_feld(1.0) == 19, "Wurf 0 bis 1 trifft jedes Feld")
	# Druckkessel: jede Strategie unter 92 %
	var bestes := 0.0
	for i in 101:
		bestes = maxf(bestes, Saalplan.kessel_erwartung(i / 100.0, 10))
	pruefe(bestes < 0.92 and bestes > 0.75, "Kessel: auch die beste Strategie gibt im Schnitt höchstens %.2f zurück" % bestes)
	pruefe(Saalplan.kessel_auszahlung(10, 0.3) == 5 and Saalplan.kessel_auszahlung(10, 0.76) == 16 and Saalplan.kessel_auszahlung(10, 0.95) == 38
		and Saalplan.kessel_auszahlung(2, 0.5) == 1, "Kessel: Bögen 0,5 / 0,8 / 1,6 / 3,8")
	pruefe(is_equal_approx(Saalplan.kessel_grenze(0.0), Saalplan.KESSEL_PLATZT_AB) and is_equal_approx(Saalplan.kessel_grenze(1.0), 1.0)
		and is_equal_approx(Saalplan.kessel_zeiger(0.0), 120.0) and is_equal_approx(Saalplan.kessel_zeiger(1.0), -120.0), "Ventil und Zeiger")
	# Kiste: im Schnitt 82 %, nie leer
	for e: int in Saalplan.KISTE_EINSAETZE:
		pruefe(Saalplan.kiste_erwartung(e) < 0.9 and Saalplan.kiste_inhalt(e, 1) >= 1, "Kiste mit %d ◆: im Schnitt %.2f zurück, nie leer" % [e, Saalplan.kiste_erwartung(e)])
	pruefe(Saalplan.kiste_inhalt(2, 60) == 1 and Saalplan.kiste_inhalt(2, 61) == 2 and Saalplan.kiste_inhalt(2, 100) == 5 and Saalplan.kiste_inhalt(20, 100) == 50,
		"Kiste: halb, gleich oder zweieinhalbfach")
	# Sitze am Pokertisch schauen zum Tisch
	for i in Saalplan.SITZE.size():
		var s: Vector3 = Saalplan.SITZE[i]
		var blick := Basis(Vector3.UP, deg_to_rad(Saalplan.sitz_dreh(i))) * Vector3.BACK
		pruefe(blick.dot(-s.normalized()) > 0.5, "Sitz %d schaut zum Tisch" % i)


## Bajos Implantate (maps/bunker/implantate.gd): drei Steckplätze, je vier Arten, Preise, Texte.
func teste_implantate() -> void:
	pruefe(Implantate.anzahl() == 12, "zwölf Implantate")
	for p: String in Implantate.PLAETZE:
		var n := 0
		for i in Implantate.anzahl():
			if Implantate.platz(i) == p:
				n += 1
		pruefe(n == 4, "vier Implantate für %s" % p)
	for i in Implantate.anzahl():
		var a := Implantate.art(i)
		for t: String in [String(a.name), String(a.vorteil), String(a.vorteil2), String(a.neben)]:
			pruefe(Englisch.TEXTE.has(t) or t in ["Lazarus", "Phantom", "Chronos"], "„%s“ ist übersetzt" % t)
		pruefe(String(a.vorteil) != String(a.vorteil2), "%s wird auf Stufe II stärker" % a.name)
	pruefe(Implantate.platz(Implantate.LAZARUS) == "herz" and Implantate.platz(Implantate.PHANTOM) == "kopf"
		and Implantate.platz(Implantate.QUANTENANKER) == "hand", "die alten sechs sitzen an ihrem Platz")
	pruefe(Implantate.hindernis([], Implantate.LAZARUS) == "" and Implantate.hindernis([Implantate.BLUTREAKTOR], Implantate.LAZARUS) == "Steckplatz belegt"
		and Implantate.hindernis([Implantate.LAZARUS], Implantate.LAZARUS) == "Schon eingebaut"
		and Implantate.hindernis([Implantate.LAZARUS, Implantate.PHANTOM], Implantate.STAHLSEHNE) == "", "ein Implantat je Steckplatz")
	pruefe(Implantate.im_platz([Implantate.PHANTOM, Implantate.SPLITTERHAUT], "hand") == Implantate.SPLITTERHAUT
		and Implantate.im_platz([Implantate.PHANTOM], "herz") == -1, "wer steckt wo")
	pruefe(Implantate.preis(0, 0, 0) == 2400 and Implantate.preis(1, 0, 0) == 3600 and Implantate.preis(1, 0, 2) == 6800
		and Implantate.preis(1, 0, 0, 900) == 2700 and Implantate.preis(Implantate.angebot(13), 13, 0) == 2400, "Preise wie bisher, Angebot reihum")
	pruefe(Implantate.wert(Implantate.HERZ_LP, 1) == 45.0 and Implantate.wert(Implantate.HERZ_LP, 2) == 75.0 and Implantate.wert(Implantate.AKKORD_KILLS, 5) == 10,
		"Zahlen je Stufe")


## Tiefe Börse (maps/bunker/markt/boerse.gd): Tor-Uhr.
func teste_boerse() -> void:
	pruefe(Boerse.tor_rest(30.0, 1.0, true, false) == 30.0 and Boerse.tor_rest(30.0, 1.0, false, false) == 29.0
		and is_equal_approx(Boerse.tor_rest(5.0, 0.1, false, true), Boerse.TOR_NACH_TISCH - 0.1) and Boerse.tor_rest(200.0, 1.0, false, true) == 199.0,
		"am Spieltisch steht die Tor-Uhr, nach dem Aufstehen bleibt Zeit für die Halle")
	pruefe(Boerse.uhrtext(240.0) == "4:00" and Boerse.uhrtext(59.2) == "1:00" and Boerse.uhrtext(9.0) == "0:09" and Boerse.uhrtext(-3.0) == "0:00", "Anzeige der Tor-Uhr")
	pruefe(is_zero_approx(Boerse.zeiger(Boerse.TOR_ZEIT)) and is_equal_approx(Boerse.zeiger(0.0), -TAU) and is_equal_approx(Boerse.zeiger(60.0), -TAU * 0.75),
		"der Zeiger läuft einmal im Uhrzeigersinn herum, die letzte Minute ist das letzte Viertel")
	pruefe(Boerse.warnung(61.0, 59.9) == 60 and Boerse.warnung(59.9, 59.0) == 0 and Boerse.warnung(10.1, 9.9) == 10 and Boerse.warnung(240.0, 239.0) == 0,
		"Warnungen bei 60, 30 und 10 Sekunden, jede einmal")
	for t: String in ["Das Tor hält noch %d Sekunden", "Das Tor ist auf. Bajo wirft dich raus.", "Tor zu · ab nächster Welle", "Bajos Ware", "Bajos Aufträge",
			"Der Stuhl · Implantate", "Kopfgeld für die nächste Welle annehmen", "Kopfgeld läuft · %d / %d", "WECHSELSTUBE", "ÜBERTAKTUNG", "Übertakten auf %s · %d ◆ · %d %% platzen", "Wetterschnaps", "Kopfjäger", "DAS TOR HÄLT", "WARE", "AUFTRÄGE",
			"DER STUHL", "eins je Stelle. raus kostet.", "KOPFGELD", "GESCHLOSSENE GESELLSCHAFT", "DIE GRUBE\nRUHETAG", "GESUCHT", "%s SIEGT\nnächste Welle wieder", "Glocke läuten · der Kampf beginnt"]:
		pruefe(Englisch.TEXTE.has(t), "„%s“ ist übersetzt" % t)
	# Wechselstube: 2000 für den ersten, jeder weitere 250 mehr
	pruefe(Boerse.wechselpreis(0) == 2000 and Boerse.wechselpreis(1) == 2250 and Boerse.wechselpreis(4) == 3000, "Kurs der Wechselstube steigt je Kristall um 250")
	pruefe(Boerse.wechselpreis_fuer(0, 4) == 9500 and Boerse.wechselpreis_fuer(4, 4) == 13500, "die Rohrpost zahlt denselben Kurs für vier am Stück")
	# Übertaktung: XI, XII, XIII für 40, 55, 70 Kristalle, 15, 25, 35 % platzen
	pruefe(Boerse.uebertakt_max() == 3 and Boerse.uebertakt_kristalle(0) == 40 and Boerse.uebertakt_kristalle(1) == 55 and Boerse.uebertakt_kristalle(2) == 70
		and Boerse.uebertakt_kristalle(3) == 0, "Übertaktung kostet 40, 55, 70 Kristalle")
	pruefe(Boerse.platzt(0, 0.149) and not Boerse.platzt(0, 0.151) and Boerse.platzt(1, 0.249) and not Boerse.platzt(2, 0.351), "sie platzt zu 15, 25 und 35 %")
	pruefe(is_equal_approx(Boerse.uebertakt_schaden(0), 1.0) and Boerse.uebertakt_schaden(1) > 1.15 and Boerse.uebertakt_schaden(3) > Boerse.uebertakt_schaden(2)
		and Boerse.uebertakt_schaden(2) > Boerse.uebertakt_schaden(1), "jede Stufe über X schlägt härter zu")
	pruefe(Boerse.UEBERTAKT_FALL == 8 and Boerse.UEBERTAKT_ROEMISCH[3] == "XIII", "geplatzt fällt sie auf VIII, Ende ist XIII")
	# Bar
	for id: String in Boerse.DRINKS:
		var d: Dictionary = Boerse.DRINKS[id]
		pruefe(Englisch.TEXTE.has(String(d.name)) and Englisch.TEXTE.has(String(d.zeile)) and int(d.kristalle) >= 1, "Drink „%s“ ist übersetzt und kostet Kristalle" % d.name)
	pruefe(Boerse.drink("steiger").schaden > 1.0 and Boerse.drink("wetterschnaps").tempo > 1.0 and Boerse.drink("flinke_finger").nachladen < 1.0, "drei Drinks, drei Wirkungen")
	pruefe(Boerse.drink("hausbrand", 0.1) == Boerse.KATER and Boerse.KATER.tempo < 1.0, "Hausbrand: Pech ist der Kater")
	pruefe(is_equal_approx(Boerse.drink("hausbrand", 0.31).tempo, 1.24) and is_equal_approx(Boerse.drink("hausbrand", 0.6).schaden, 1.4)
		and is_equal_approx(Boerse.drink("hausbrand", 0.99).nachladen, 0.6), "Hausbrand: Glück ist ein anderer Drink doppelt stark")
	# Kopfgeld
	var arten := {}
	for w in 6:
		var s: Dictionary = Boerse.kopfgeld(w)
		arten[s.id] = true
		pruefe(Englisch.TEXTE.has(String(s.name)) and Englisch.TEXTE.has(String(s.zeile)) and int(s.ziel) > 0, "Steckbrief „%s“ ist übersetzt" % s.name)
	pruefe(arten.size() == Boerse.KOPFGELD.size(), "jede Welle hängt ein anderer Steckbrief aus")
	pruefe(Boerse.kopfgeld_lohn(3) == 3 and Boerse.kopfgeld_lohn(10) == 3 and Boerse.kopfgeld_lohn(11) == 4 and Boerse.KOPFGELD_PFAND == 1, "Kopfgeld: Pfand 1, Lohn 3, nach Welle 10 dann 4")
	# Schlüssel, Ruf und Casino in Kristallen
	pruefe(Boerse.KAMMER_KRISTALLE == 6 and Boerse.SCHLUESSEL_WERT == 2 and Boerse.SCHLUESSEL_WERT * Boerse.SCHLUESSEL_FUNDE <= 10 and Boerse.HINTERZIMMER == 8,
		"Siegelkammer 6 Kristalle, alte Schlüsselfunde geben zusammen höchstens 10, Hinterzimmer 8")
	var handel := preload("res://maps/bunker/markt/handel.gd")
	pruefe(float(handel.angebot(5, 0)) / handel.angebot(0, 0) <= 1.15, "Ruf hebt Bajos Preis um höchstens 15 %")
	# Die Grube
	var paar := Boerse.paarung(4, 7)
	pruefe(paar.size() == 2 and paar[0] != paar[1] and Boerse.GRUBE_KAEMPFER.has(paar[0]) and Boerse.GRUBE_KAEMPFER.has(paar[1]) and paar == Boerse.paarung(4, 7),
		"die Grube stellt je Welle zwei verschiedene Kämpfer, derselbe Wurf dieselben")
	for sorte: String in Boerse.GRUBE_KAEMPFER:
		pruefe(ZombieKoerper.SORTEN.has(sorte) and Englisch.TEXTE.has(String(Grubenkampf.NAMEN.get(sorte, sorte.capitalize()))), "Kämpfer „%s“ gibt es und er ist übersetzt" % sorte)
	var stark := Boerse.grube_chance("koloss", "laborant")
	pruefe(is_equal_approx(stark, 0.8) and is_equal_approx(Boerse.grube_chance("laborant", "koloss"), 0.2), "die Kraft gibt die Chance")
	pruefe(is_equal_approx(Boerse.quote(0.5), 1.8) and is_equal_approx(Boerse.quote(0.8), 1.1) and is_equal_approx(Boerse.quote(0.2), 4.5), "Quote = fair minus Bajos Anteil")
	pruefe(Boerse.gewinn(10, 0.5) == 18 and Boerse.gewinn(2, 0.8) == 3 and Boerse.gewinn(0, 0.5) == 0 and Boerse.quotentext(0.2) == "4,5", "Auszahlung nach Quote, mindestens ein Kristall Gewinn")
	for c: float in [0.2, 0.35, 0.5, 0.65, 0.8]:
		pruefe(c * Boerse.quote(c) < 1.0 or is_equal_approx(Boerse.quote(c), 1.1), "auf Dauer gewinnt Bajo (Chance %.2f)" % c)


func teste_schleusen() -> void:
	var tor := Vector3(10, 0, 0)
	var sperre: Array[Vector3] = [tor]
	pruefe(Schleusen.gesperrt(Vector3(14, 0, 3), sperre), "Einstieg 5 m neben dem Schott ist gesperrt")
	pruefe(not Schleusen.gesperrt(Vector3(30, 0, 0), sperre), "Einstieg 20 m weg ist frei")
	pruefe(not Schleusen.gesperrt(Vector3(12, 12, 0), sperre), "Einstieg eine Etage höher zählt nicht")
	var kandidaten := [{"ort": Vector3(12, 0, 0), "name": "nah"}, {"ort": Vector3(40, 0, 0), "name": "fern"}]
	var frei := Schleusen.auswahl(kandidaten, sperre)
	pruefe(frei.size() == 1 and frei[0].name == "fern", "Faire Regie nimmt den Einstieg am Schott heraus")
	var alle := Schleusen.auswahl([{"ort": Vector3(12, 0, 0)}], sperre)
	pruefe(alle.size() == 1, "Sind alle Einstiege gesperrt, gelten doch alle (die Welle kommt trotzdem)")
	pruefe(Schleusen.auswahl(kandidaten, [] as Array[Vector3]).size() == 2, "Ohne Sperrpunkte bleiben alle Einstiege")
	# Wetterlampe: nur die Seite hinter der Tür, nur in Reichweite und auf gleicher Höhe
	var orte := [Vector3(10, 0, 3), Vector3(10, 0, -3), Vector3(10, 0, 30), Vector3(10, 6, 3)]
	pruefe(Schleusen.zaehlen(orte, tor, Schleusen.LAMPE_WEITE, Vector3.BACK) == 1, "Lampe zählt nur hinter der Tür")
	pruefe(Schleusen.zaehlen(orte, tor, Schleusen.LAMPE_WEITE) == 2, "Ohne Seite zählt sie rundherum")
	pruefe(Schleusen.stufe(0) == 0 and Schleusen.stufe(Schleusen.GELB) == 1 and Schleusen.stufe(Schleusen.ROT) == 2, "Lampe: grün, gelb, rot")
	pruefe(Schleusen.seite(Vector3(10, 0, 2), tor, Vector3.BACK) == 1 and Schleusen.seite(Vector3(10, 0, -2), tor, Vector3.BACK) == -1,
			"Seite vor und hinter der Türebene")
	var p := Schleusen.schirm_punkt(tor + Vector3(0, 0, -6), tor, 12.0)
	pruefe(p.is_equal_approx(Vector2(0, -0.5)), "Spähschirm: Norden ist oben")
	pruefe(Schleusen.schirm_punkt(tor + Vector3(20, 0, 0), tor, 12.0) == Vector2.INF, "Spähschirm: zu weit weg fehlt")
	pruefe(Schleusen.DUESE_PAUSE > Schleusen.NOTSCHOTT_DAUER, "Düse lädt länger, als das Notschott unten bleibt")


## Elite mit Kristallpanzer (gegner/elite/elite.gd): Anteil und Leben der Welle, Panzer, Rücken, Waffenstufe.
func teste_elite() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = 23
	pruefe(Elite.waehlen(Wellen.ELITE_AB - 1, z) == "" and Elite.verfuegbar(Wellen.ELITE_AB - 1).is_empty(), "vor der Elite-Phase kommt keiner")
	pruefe(Elite.verfuegbar(15) == ["panzerhauer", "splitterlaeufer"] and Elite.verfuegbar(18).size() == 3, "zwei Arten ab Welle 15, der Koloss ab 18")
	var zaehler := {}
	for i in 20000:
		var art := Elite.waehlen(20, z)
		zaehler[art] = int(zaehler.get(art, 0)) + 1
	var erwartet := 20000.0 * Wellen.elite_anteil(20)
	var elite := 20000 - int(zaehler.get("", 0))
	pruefe(absf(elite - erwartet) < erwartet * 0.12, "Welle 20: etwa %.0f Elite von 20000 (%d)" % [erwartet, elite])
	pruefe(zaehler.size() == 4 and int(zaehler.get("panzerhauer", 0)) > int(zaehler.get("splitterlaeufer", 0))
		and int(zaehler.get("splitterlaeufer", 0)) > int(zaehler.get("drusenkoloss", 0)),
		"alle drei Arten kommen, der Panzerhauer am häufigsten (%s)" % [zaehler])
	# Leben: im Schnitt genau das Dreifache der Welle (gemeinsame Zahl des Plans)
	var summe := 0.0
	var gewicht := 0.0
	for art: String in Elite.ARTEN:
		var a: Dictionary = Elite.ARTEN[art]
		summe += float(a.leben) * float(a.gewicht)
		gewicht += float(a.gewicht)
		pruefe(ZombieKoerper.SORTEN.has(art) and Montur.SORTEN.has(art), "%s hat Körper und Panzer" % art)
		pruefe(not art in ZombieKoerper.VARIANTEN and not Spezialgegner.ARTEN.has(art), "%s kommt nur als Elite" % art)
		pruefe(Englisch.TEXTE.has(a.name) and Englisch.TEXTE.has(a.text), "%s ist übersetzt" % art)
		var hat_ader := false
		for eintrag: Dictionary in Montur.SORTEN[art]:
			hat_ader = hat_ader or (eintrag.get("ziel", "") == "ader" and eintrag.anker == "ruecken")
			pruefe(ResourceLoader.exists(Montur.ORDNER + String(eintrag.modell) + ".glb"), "Modell %s ist da" % eintrag.modell)
		pruefe(hat_ader, "%s hat die offene Ader im Rücken" % art)
	nahe(summe / gewicht, 1.0, "Lebensfaktoren der Arten ergeben im Schnitt das Elite-Leben")
	var basis := {"sorte": "kumpel", "leben": 400.0, "tempo": 3.0, "gang": Wellen.Gang.TRABEN, "schaden": 40.0, "verwest": true}
	var hauer := Elite.werte("panzerhauer", basis, 20)
	nahe(float(hauer.leben), 400.0 * Wellen.ELITE_LEBEN, "Panzerhauer: dreifaches Leben")
	pruefe(hauer.sorte == "panzerhauer" and not hauer.verwest and basis.sorte == "kumpel", "eigene Sorte, die Vorlage bleibt heil")
	var laeufer := Elite.werte("splitterlaeufer", basis, 20)
	pruefe(int(laeufer.gang) == Wellen.Gang.RENNEN and float(laeufer.tempo) > Wellen.TEMPO_HORDE.x and float(laeufer.tempo) < 7.0,
		"der Splitterläufer rennt, bleibt aber unter dem Sprint des Spielers (%.2f)" % float(laeufer.tempo))
	var koloss := Elite.werte("drusenkoloss", basis, 20)
	pruefe(float(koloss.leben) > float(hauer.leben) and float(koloss.tempo) < 3.0 and float(koloss.schaden) > 40.0, "der Koloss ist zäh, langsam und schlägt hart")
	# Panzer: 70 % weg unter Stufe VI, von hinten und ab VI voll
	nahe(Elite.durch(100.0, 5, false), 30.0, "Stufe V von vorn: 30 von 100 kommen durch")
	nahe(Elite.durch(100.0, 0, false), 30.0, "ohne Stufe ebenso")
	nahe(Elite.durch(100.0, 6, false), 100.0, "ab Stufe VI schlägt die Kugel durch")
	nahe(Elite.durch(100.0, 0, true), 100.0, "von hinten zählt jeder Treffer voll")
	nahe(Elite.durch(100.0, 0, false, false), 100.0, "ist der Panzer ab, schützt nichts mehr")
	var blick := Vector3(0, 0, 1)
	pruefe(Elite.von_hinten(blick, Vector3(0, 0, 1)) and not Elite.von_hinten(blick, Vector3(0, 0, -1)), "Kugel in Blickrichtung = von hinten, entgegen = von vorn")
	pruefe(not Elite.von_hinten(blick, Vector3(1, 0, 0)) and Elite.von_hinten(blick, Vector3(0.5, 0, 1)), "von der Seite hält der Panzer, schräg von hinten nicht")
	pruefe(not Elite.von_hinten(blick, Vector3.UP), "von oben (ohne Richtung) hält er")
	# Waffenstufe: Feld „stufe“ der Waffenleiter, sonst die Resonanzstufe; ohne Schütze 0
	pruefe(Elite.waffenstufe(null) == 0, "ohne Waffe Stufe 0")
	# ohne Schützen (Granate, Kern, Echo) zählt die Waffe in der Hand, die Bahn als VI, Relikte als VI bzw. X
	var hand := Waffe.new()
	hand.stufe = 8
	pruefe(Elite.waffenstufe(null, hand) == 8, "Granate und Echo zählen mit der Stufe der Waffe in der Hand")
	var schuetze := Waffe.new()
	schuetze.stufe = 3
	pruefe(Elite.waffenstufe(schuetze, hand) == 3, "wer schießt, zählt mit seiner eigenen Stufe")
	schuetze.relikt = "Null Kelvin"
	schuetze.stufe = 1
	pruefe(Elite.waffenstufe(schuetze) == 6, "Relikt Stufe 1 zählt als VI und bricht den Panzer")
	schuetze.stufe = 2
	pruefe(Elite.waffenstufe(schuetze) == 10, "Relikt Stufe 2 zählt als X")
	Elite.stufe_quelle = Elite.BAHN
	pruefe(Elite.waffenstufe(null) == 6 and Elite.BAHN >= Elite.BRICHT_AB, "die Grubenbahn zählt als Stufe VI")
	Elite.stufe_quelle = -1
	hand.free()
	schuetze.free()
	Elite.stufe_fest = 7
	pruefe(Elite.waffenstufe(null) == 7, "die Stellschraube legt die Stufe fest")
	Elite.stufe_fest = -1
	for art: String in Eliteklang.ARTEN:
		pruefe(Eliteklang.rechnen(art).data.size() > 1000, "Klang elite_%s lässt sich rechnen" % art)
