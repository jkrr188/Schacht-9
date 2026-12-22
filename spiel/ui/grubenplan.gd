class_name Grubenplan
extends Control
## Ziele im Bunker: rechnet aus, wohin es als Nächstes geht (Hauptziel der Geschichte und eine Sache nebenher), und
## zeichnet auf Wunsch den nordfesten Grubenplan (Taste „karte“) aus dem vorhandenen Grundriss, ohne zweite Kamera.
## Die Ziele zeigt die Zielleiste links (ui/zielleiste.gd). Die Taste „ziel“ schaltet Story → Nebenher → aus.
const FERN := Color("70938d")
const LICHT := Color("a7ffdf")
const GOLD := Color("ffc479")
const MITTE := Vector2(151, 110)
const FELD := Rect2(10, 36, 282, 148)
## Zustand eines Schritts in der Zielleiste
const OFFEN := 0
const JETZT := 1
const FERTIG := 2
var b: Bunker
var ziel := Vector3.INF
var titel := ""
var hinweis := ""
var kapitel := ""                      ## Überschrift über dem Auftrag (Kapitel der Geschichte oder Art der Nebensache)
var warum := ""                        ## ein Satz, warum man das tut
var schritte: Array = []               ## [Text, Zustand] (höchstens vier zeigt die Leiste)
var neben_titel := ""                  ## die andere Sache: was „ziel“ als Nächstes zeigen würde
var neben_hinweis := ""
var fokus := 0                         ## 0: Hauptziel (Ortsziele in der Nähe gehen vor), 1: Nebenher
var karte_offen := false
signal team_markiert(spieler: Spieler, position_welt: Vector3)
var treffpunkt := Vector3.INF
var gross_offen := false
var etagenkarte: Control
var kartenziele: Array[Vector3] = []
var kartenziel := Vector3.INF
var sichtbar := false
var ort := Vector3.ZERO
var bereich := -1
var ebene := 0
var rest := 0.0
var blick := Vector2.UP
var marken: Array[Vector3] = []
var pfad := PackedVector3Array()
var naechste_suche := 0.0
var letztes_ziel := Vector3.INF
var etappenziel := Vector3.INF
var _nah := false
var zeigt_neben := false               ## die Leiste zeigt gerade die Nebensache (die Geschichte steht unten)


func _init(bunker: Bunker) -> void:
	b = bunker
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(302, 192)
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -322
	offset_right = -20
	offset_top = 84
	offset_bottom = 276


func txt(de: String, en: String) -> String:
	return en if Sprache.aktuell == "en" else de


func _unhandled_input(e: InputEvent) -> void:
	if not e.is_pressed() or e.is_echo() or (b.klub and b.klub.feld.visible):
		return
	if gross_offen and e.is_action_pressed("sammelpunkt"):
		var position_welt := b.spieler.global_position
		treffpunkt = Vector3.INF if treffpunkt.distance_squared_to(position_welt)<4.0 else position_welt
		team_markiert.emit(b.spieler,treffpunkt)
		rest = 0.0
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("uebersicht") and etagenkarte != null:
		gross_offen = not gross_offen
		rest = 0.0
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("karte"):
		gross_offen = false
		karte_offen = not karte_offen
		rest = 0.0
	elif e.is_action_pressed("ziel") and Steuerung.modus != Steuerung.RUN:
		ziel_wechseln()


## Story → Nebenher (nur wenn es etwas nebenher gibt) → aus → Story.
func ziel_wechseln(speichern := true) -> void:
	if not Steuerung.guide:
		Steuerung.guide = true
		fokus = 0
	elif fokus == 0 and neben_titel != "":
		fokus = 1
	else:
		Steuerung.guide = false
		fokus = 0
	if speichern:
		Steuerung._speichern()
	rest = 0.0
	if Steuerung.guide:
		b.hud.ansage(txt("Ziel: Nebenher", "Goal: side task") if fokus == 1 else txt("Ziel: Geschichte", "Goal: story"))
	else:
		b.hud.ansage(txt("Ziele aus", "Goals off"))


func _process(delta: float) -> void:
	naechste_suche -= delta
	rest -= delta
	if rest > 0.0:
		return
	rest = 0.1
	sichtbar = is_instance_valid(b.spieler) and not b.spieler.tot and not b.hud._ende.visible and not b.hud._fernrohr.visible
	visible = sichtbar and karte_offen and not gross_offen
	if etagenkarte != null:
		etagenkarte.visible = sichtbar and gross_offen and not (b.klub and b.klub.feld.visible)
		if etagenkarte.visible:
			etagenkarte.queue_redraw()
	for kind in get_parent().get_children():
		if kind is Schichtzettel:   # liegt unter dem offenen Plan
			(kind as Control).modulate.a = 0.0 if visible else 1.0
	if not sichtbar:
		return
	ort = b.spieler.global_position
	var v := -b.spieler.kamera.global_basis.z
	blick = Vector2(v.x, v.z).normalized()
	ebene = BunkerPlan.etage_von(ort.y)
	bereich = BunkerPlan.bereich_nahe(ort)
	# Hauptziel: Run, Schichtbeginn oder die Geschichte
	_leeren()
	if b.regie is RunRegie:
		_run(b.regie as RunRegie)
	elif b.nebenraeume and b.nebenraeume.dauerschicht:
		_echoauftrag()
	elif BunkerPlan.kolonie:
		_kolonie()
	elif b.chor and b.chor.aktiv and not b.chor.logik.gebaut_fertig():
		_chor(b.chor)
	elif b.chor and b.chor.schlaeft():
		_frei()
	elif b.klub and not _einstieg_fertig():
		_einstieg()
	elif b.quest and b.quest.aktiv:
		_schicht(b.quest)
	var haupt := _sichern()
	# Nebenher: was hier im Raum zu tun ist (geht vor) oder ein Auftrag weiter weg
	_leeren()
	var nah := false
	if not b.regie is RunRegie and Steuerung.guide:
		nah = _nebenher()
	var neben := _sichern()
	# Halten, Fahrt mit der Bombe, Bosse der Geschichte: dann verdrängt kein Ortsziel die Geschichte
	if nah and b.chor != null and b.chor.dringend():
		nah = false
	var zeige_neben: bool = neben.titel != "" and (nah or fokus == 1 or haupt.titel == "")
	if neben.titel == "":
		fokus = 0
	_laden(neben if zeige_neben else haupt)
	_nah = zeige_neben and nah
	zeigt_neben = zeige_neben
	var andere: Dictionary = haupt if zeige_neben else neben
	neben_titel = andere.titel
	neben_hinweis = andere.hinweis
	kartenziele.assign(marken)
	kartenziel = ziel
	if kartenziel.is_finite() and not kartenziele.has(kartenziel):
		kartenziele.append(kartenziel)
	if zeigt_neben and haupt.ziel.is_finite() and not kartenziele.has(haupt.ziel):
		kartenziele.append(haupt.ziel)
	if not Steuerung.guide and not b.regie is RunRegie:
		ziel = Vector3.INF
		marken.clear()
	if ziel.is_finite():
		marken.append(ziel)
	if Steuerung.guide:
		_route()
	queue_redraw()


func _leeren() -> void:
	ziel = Vector3.INF
	marken.clear()
	titel = ""
	hinweis = ""
	kapitel = ""
	warum = ""
	schritte = []


func _sichern() -> Dictionary:
	return {"ziel": ziel, "marken": marken.duplicate(), "titel": titel, "hinweis": hinweis, "kapitel": kapitel,
		"warum": warum, "schritte": schritte}


func _laden(d: Dictionary) -> void:
	ziel = d.ziel
	marken.assign(d.marken)
	titel = d.titel
	hinweis = d.hinweis
	kapitel = d.kapitel
	warum = d.warum
	schritte = d.schritte


func _echoauftrag() -> void:
	var n := b.nebenraeume
	kapitel = "ECHO  /  %02d" % (n.durchgang+1)
	warum = txt("Forschen im Schwarzmarkt · Ausstieg in der Startschleuse", "Research at the market · Extract at the airlock")
	ziel = n.verschluss.global_position
	match n.phase:
		0:
			titel = txt("Grubenwarte · Schachtverschluss", "Control room · Shaft lock")
			hinweis = txt("In der Welle sperren · dann 10 m Umkreis halten", "Seal during a wave · stay within 10 m")
			if not b.regie.laeuft or b.regie.welle == n.halt_welle:
				hinweis = txt("Nächste Welle am Hebel starten lassen", "Wait for the next wave at the lever")
		1:
			titel = txt("Grubenwarte halten · %d s", "Hold control room · %d s") % ceili(n.halten)
			hinweis = txt("Nur während der Welle · im Umkreis von 10 m", "During waves only · within 10 m")
		2:
			ziel = Vector3.INF
			titel = txt("Noch %d Echos", "%d echoes left") % n.echos
			hinweis = txt("Erledige Zombies auf beliebiger Etage", "Kill zombies on any floor")
		3:
			ziel = n.relais.global_position
			titel = txt("Fernmeldezentrale · Sender", "Communications · Transmitter")
			hinweis = txt("Echos übertragen und Lohn abholen", "Transmit echoes to collect pay")


## Nebenher: zuerst, was am Ort zu tun ist (Rückgabe true), sonst ein Auftrag weiter weg (false).
func _nebenher() -> bool:
	if BunkerPlan.kolonie:
		return false
	if b.nacht and b.nacht.zielpunkt.aktiv:
		kapitel = "BAJO"
		ziel = b.nacht.zielpunkt.global_position
		titel = txt("Archiv bergen","Recover archive")
		hinweis = b.nacht.zielraum+("   /   +25 HP" if b.nacht.direktorakte else "   /   +2000")
		return ort.distance_squared_to(ziel) < 36
	if b.nebenraeume and b.regie.ausfahrt and not b.nebenraeume.dauerschicht and b.nebenraeume.verschluss:
		_echoauftrag()
		return false
	_ortsaufgabe()
	if titel != "":
		kapitel = txt("HIER", "HERE")
		return true
	if Steuerung.modus == Steuerung.WELLEN and b.bahn:
		var kran: Lokwerkstatt = b.anker.get("lokwerkstatt")
		if kran and (b.spieler.platz in b.bahn.plaetze or ort.distance_to(kran.mitte) < 6.0):
			kapitel = txt("LOKSCHUPPEN", "DEPOT")
			ziel = kran.mitte
			titel = txt("Bahn ausbauen", "Upgrade the cart")
			hinweis = txt("Bahn unter dem Kran stoppen", "Stop the cart under the crane")
			if b.bahn.gleis == kran.gleis and absf(b.bahn.s-kran.halt) <= Lokwerkstatt.NAH and b.bahn.steht():
				hinweis = txt("Absteigen · Bauteil auswählen", "Get off · choose a component")
			return true
		if b.spieler.platz == null and ort.distance_to(b.bahn.global_position) < 3.8:
			kapitel = txt("GRUBENBAHN", "MINE CART")
			titel = txt("Draisine · Werkstattgleis", "Handcar · workshop track")
			hinweis = txt("Einsteigen · %s / %s bewegt den Hebel", "Board · %s / %s moves the lever") % [Steuerung.taste("vor"), Steuerung.taste("zurueck")]
			ziel = b.bahn.global_position
			return true
	if not b.klub:
		return false
	var k := b.klub
	var netz := b.nebenraeume.notnetz
	if b.nebenraeume._im_markt(ort):
		kapitel = "KLUB 09"
		titel = txt("Bajo am Tresen", "Bajo at the bar")
		hinweis = txt("Handel & Jobs · Spielsaal hinter dem Tresor", "Trade & jobs · gaming hall behind the vault")
		ziel = b.nebenraeume.tresen.global_position
		if b.spieler.kaufpunkt == b.nebenraeume.casino:
			ziel = b.nebenraeume.casino.global_position
			titel = txt("Am Kartentisch", "At the card table")
			hinweis = txt("Blackjack · gegen die Bank", "Blackjack · against the house")
		elif b.nebenraeume.im_saal(ort):
			kapitel = txt("BAJOS SPIELSAAL", "BAJO'S GAMING HALL")
			titel = txt("Spieltische", "Gaming tables")
			hinweis = txt("Grubenrad · Druckkessel · Schmuggelaufzug · Blackjack", "Mine wheel · pressure boiler · smuggler's lift · blackjack")
			ziel = b.nebenraeume.casino.global_position if b.nebenraeume.casino else ort
		elif k.auftrag >= 0 and k.stand >= 6:
			hinweis = k.jobtext()
		if fokus == 1 or b.regie.ausfahrt:
			titel = txt("Klub verlassen", "Leave the club")
			hinweis = txt("%s · Zurück zur Hängebank", "%s · Return to the landing") % Steuerung.taste("benutzen")
			ziel = b.nebenraeume.rueckpunkt.global_position
		return true
	if b.anker.has("salontisch") and b.anker.salontisch.aktiv and ort.distance_to(b.anker.salontisch.position) < 5:
		kapitel = "KLUB 09   /   21"
		titel = txt("Am Tisch", "At the table")
		hinweis = txt("Blackjack · gegen die Bank", "Blackjack · against the house")
		ziel = b.anker.salontisch.position
		return true
	if b.spieler.kaufpunkt and b.spieler.kaufpunkt in netz.punkte:
		kapitel = "SOS   /   " + netz.NAMEN[ebene]
		titel = txt("Notruf beantworten", "Answer the distress call")
		hinweis = txt("2 Signale → Ruf   ·   4 → ", "2 signals → rep   ·   4 → ") + ["+15 HP", txt("Schlüssel", "key"), "3500 P"][ebene]
		ziel = b.spieler.kaufpunkt.global_position
		return true
	# weiter weg: laufende Aufträge, Abholung, Notrufe, Bajo finden
	if is_instance_valid(k.post) and k.post.aktiv:
		kapitel = txt("ROHRPOST", "TUBE MAIL")
		titel = txt("Lieferung abholen", "Collect the delivery")
		hinweis = txt("Vier Rohkristalle", "Four raw crystals")
		ziel = k.post.global_position
		_weg(BunkerPlan.bereich_nahe(ziel))
	elif k.auftrag >= 0:
		kapitel = txt("BAJOS AUFTRAG", "BAJO’S CONTRACT")
		titel = k.jobtext()
		ziel = k.ziel
		_weg(k.gebiet())
	elif _ruestziel():
		pass
	elif b.regie.ausfahrt and not b.regie.endkampf:
		kapitel = txt("ABHOLUNG", "EXTRACTION")
		titel = txt("Ausfahren (optional)", "Extract (optional)")
		hinweis = txt("Am Terminal zweimal bestätigen", "Confirm twice at the terminal")
		ziel = b.nebenraeume.ausgang.global_position
		_weg(BunkerPlan.EINGANG)
		return bereich == BunkerPlan.EINGANG
	elif netz.erledigt[ebene] < 4 and netz.naechster(ort, ebene) >= 0:
		var nr := netz.naechster(ort, ebene)
		kapitel = "SOS   /   %s   %d/4" % [netz.NAMEN[ebene], netz.erledigt[ebene]]
		titel = tr(netz.ORTE[nr][4])
		ziel = netz.punkte[nr].global_position
		_weg(BunkerPlan.raum(netz.ORTE[nr][0]).bereich)
	elif not k.besucht:
		kapitel = "KLUB 09"
		titel = txt("Finde Bajo", "Find Bajo")
		hinweis = txt("Unter dem Glas der Hängebank · Handel & Jobs", "Below the glass of the landing · trade & jobs")
		ziel = b.nebenraeume.einlass.global_position
		_weg(BunkerPlan.HAENGEBANK)
	return false


## Die Waffe in der Hand ist am Stimmwerk ausgereizt (Stufe III) oder hat eine Mutation offen: Weg ins Rüstwerk
## der Grubenwehr (sonst findet es niemand).
func _ruestziel() -> bool:
	var w := b.spieler.waffe
	if w == null or w.resonanz == "" or Waffe.SIEGEL.has(w.relikt):
		return false
	var mutation := Mutationspult.offener_platz(w) >= 0
	if not mutation and w.stufe != Waffenleiter.STIMMWERK_BIS:
		return false
	var anker: Node3D = b.anker.get("mutationspult" if mutation else "ruestwerk")
	if anker == null:
		return false
	kapitel = txt("RÜSTWERK", "FORGE")
	titel = txt("Mutation wählen", "Choose a mutation") if mutation else txt("Waffe auf Stufe IV bringen", "Take the weapon to level IV")
	hinweis = txt("Mutationspult · Grubenwehr, Zeche", "Mutation console · mine rescue, colliery") if mutation \
			else txt("Rüstwerk · Grubenwehr, Zeche", "Forge · mine rescue, colliery")
	ziel = anker.global_position
	_weg(BunkerPlan.GRUBENWEHR)
	return true


func _einstieg_fertig() -> bool:
	return not b.nebenraeume.startwahl[0].aktiv and (not b.quest or not b.quest.aktiv or b.quest.logik.gehoert.has(0)) \
		and b.schicht.marke != ""


func _einstieg() -> void:
	var taste := Steuerung.taste("benutzen")
	kapitel = txt("SCHICHTBEGINN", "SHIFT START")
	warum = txt("Schicht 3 ist nicht ausgefahren. 42 Mann fehlen. Findet heraus, was passiert ist.",
		"Shift three never came back up. 42 men are missing. Find out what happened.")
	var kiste := not b.nebenraeume.startwahl[0].aktiv
	var band := not b.quest.aktiv or b.quest.logik.gehoert.has(0)
	var marke := b.schicht.marke != ""
	schritte = [[txt("Startkiste wählen", "Pick a supply case"), FERTIG if kiste else JETZT],
		[txt("Erstes Tonband anhören", "Play the first tape"), FERTIG if band else (JETZT if kiste else OFFEN)],
		[txt("Schichtmarke am Brett", "Shift token at the board"), FERTIG if marke else (JETZT if kiste and band else OFFEN)]]
	if not kiste:
		titel = txt("Eine Startkiste wählen", "Pick one supply case")
		hinweis = txt("%s · Heilung, Bonuspunkte oder Frost", "%s · Healing, bonus points or frost") % taste
		ziel = b.nebenraeume.startwahl[1].global_position
	elif not band:
		titel = txt("Was geschah mit den 42?", "What happened to the 42?")
		hinweis = txt("%s · Erstes Tonband abspielen", "%s · Play the first tape") % taste
		ziel = b.quest.baender[0].global_position
		_weg(BunkerPlan.raum(LetzteSchicht.BAENDER[0].raum).bereich)
	else:
		var brett: Markenbrett = b.anker.markenbrett
		titel = txt("Schichtmarke nehmen", "Take a shift token")
		hinweis = txt("%s · Wähle einen Startbonus", "%s · Choose a starting perk") % taste
		ziel = brett.to_global(Markenbrett.HAKEN)
		_weg(BunkerPlan.bereich_nahe(ziel))


## Zechenkolonie (kolonie/): Wellen überleben, Schotte öffnen, in der Pause zu Bajo in die Tiefe Börse.
func _kolonie() -> void:
	kapitel = txt("ZECHENKOLONIE", "MINERS' COLONY")
	var n := b.nebenraeume
	var unten: bool = ort.y < float(BunkerPlan.raum("markt").y) - 0.5
	titel = txt("Überleben · Welle %d", "Survive · wave %d") % b.regie.welle
	var u: Umbau = b.anker.get("umbau")
	if u != null and u.phase == Umbau.Phase.TRAUM:
		# hinter der Tür lag ein anderer Raum (kolonie/umbau.gd): Aufwachen ist das einzige Ziel
		kapitel = txt("FALSCHER RAUM", "WRONG ROOM")
		titel = txt("Wach auf · %d von %d", "Wake up · %d of %d") % [mini(u.kills, u.ziel), u.ziel]
		hinweis = txt("Räum den Raum oder halte %d s durch", "Clear the room or hold out for %d s") % ceili(maxf(u.rest, 0.0))
		return
	var w := b.schichtwechsel
	if w != null:
		kapitel = "%s · %s %s" % [txt("ZECHENKOLONIE", "MINERS' COLONY"), txt("SCHICHT", "SHIFT"), Akte.roemisch(w.akt)]
		if w.phase == Schichtwechsel.Phase.EINLASS:
			# Bajo läutet: rein in die Börse, bevor er einen holt
			kapitel = txt("SCHICHTWECHSEL", "SHIFT CHANGE")
			titel = txt("Ab in Bajos Börse · %d s", "Into Bajo's exchange · %d s") % ceili(w.rest)
			if unten and n.einlass:
				ziel = n.einlass.global_position
				_weg(BunkerPlan.HAENGEBANK)
			return
		if w.phase == Schichtwechsel.Phase.DICHT and w.stand:
			kapitel = txt("SCHICHTWECHSEL", "SHIFT CHANGE")
			titel = txt("Bajo hat dichtgemacht", "Bajo has shut up shop")
			hinweis = txt("Umrüsten, pokern, dann die Schichtglocke", "Gear up, play cards, then ring the shift bell")
			schritte = [[txt("Umbaukarte wählen", "Choose a rebuild card"), FERTIG if w.wahl >= 0 else JETZT],
				[txt("Waffe umschmelzen (freiwillig)", "Remelt your weapon (optional)"), FERTIG if w.geschmolzen else OFFEN],
				[txt("Schichtglocke läuten · %d s", "Ring the shift bell · %d s") % ceili(w.rest), JETZT if w.wahl >= 0 else OFFEN]]
			ziel = w.stand.glocke.global_position if w.wahl >= 0 else w.stand.kartenpunkte[0].global_position
			return
	if unten and n.einlass and n.einlass.aktiv and not n.boerse.uhr.gesperrt():
		hinweis = txt("Bajos Börse · Lastenaufzug im Bahnhof", "Bajo's exchange · freight lift at the station")
		ziel = n.einlass.global_position
		_weg(BunkerPlan.HAENGEBANK)


## Freie Schicht: Niemand hat Lejlas Funkruf angenommen, die Geschichte schläft (Chorwerk.schlaeft). Die Leiste führt
## nur durch den Anfang (Kiste, Marke, Strom) und nennt den Grubenfunk als freiwilligen letzten Punkt, ohne Wegweiser.
func _frei() -> void:
	var taste := Steuerung.taste("benutzen")
	kapitel = txt("FREIE SCHICHT", "OPEN SHIFT")
	var kiste := not b.nebenraeume.startwahl[0].aktiv
	var marke := b.schicht.marke != ""
	var strom := b.licht.strom
	schritte = [[txt("Startkiste wählen", "Pick a supply case"), FERTIG if kiste else JETZT],
		[txt("Schichtmarke am Brett", "Shift token at the board"), FERTIG if marke else (JETZT if kiste else OFFEN)],
		[txt("Strom für die Grube", "Power for the mine"), FERTIG if strom else (JETZT if kiste and marke else OFFEN)],
		[txt("Grubenfunk · Lejlas Ruf (freiwillig)", "Mine radio · Lejla's call (optional)"), OFFEN]]
	if not kiste:
		titel = txt("Eine Startkiste wählen", "Pick one supply case")
		hinweis = txt("%s · Heilung, Bonuspunkte oder Frost", "%s · Healing, bonus points or frost") % taste
		ziel = b.nebenraeume.startwahl[1].global_position
	elif not marke:
		var brett: Markenbrett = b.anker.markenbrett
		titel = txt("Schichtmarke nehmen", "Take a shift token")
		hinweis = txt("%s · Wähle einen Startbonus", "%s · Choose a starting perk") % taste
		ziel = brett.to_global(Markenbrett.HAKEN)
		_weg(BunkerPlan.bereich_nahe(ziel))
	elif not strom:
		titel = txt("Strom für die Grube", "Power for the mine")
		warum = txt("Ohne Strom kein Licht, kein Korb, keine Bahn.", "No power means no light, no cage, no railcar.")
		hinweis = txt("%s · Hauptschalter in der Turbinenhalle", "%s · Main switch in the turbine hall") % taste
		ziel = b.licht.generator
		_weg(BunkerPlan.TURBINE)
	else:
		titel = txt("Halte durch · Welle %d", "Hold out · wave %d") % maxi(1, b.regie.welle)
		warum = txt("Sammle Kristalle, bau Waffe und Anzug aus. Wie weit kommst du?",
			"Gather crystals, upgrade weapon and suit. How far can you get?")
		hinweis = txt("Der Grubenfunk in der Schachthalle blinkt. Abheben, wenn du die Geschichte willst.",
			"The mine radio in the shaft hall is blinking. Pick up if you want the story.")


## Geschichte „Der Chor“, Kapitel 1 „Blackout“ (quest/chorwerk.gd): Strom für die Grube, dann der Obersteiger.
func _chor(c: Chorwerk) -> void:
	var l := c.logik
	if l.kapitel == 2:
		_festung(c)
		return
	if l.kapitel == 3:
		_sender(c)
		return
	if l.kapitel >= 4:
		_finale(c)
		return
	var S := Chor.Schritt
	var taste := Steuerung.taste("benutzen")
	kapitel = txt("KAPITEL 1 · BLACKOUT", "CHAPTER 1 · BLACKOUT")
	var kiste := not b.nebenraeume.startwahl[0].aktiv
	var hebel := l.schritt > S.SCHALTER
	var strom := l.schritt > S.TURBINE
	var prozent := int(100.0 * l.turbine_anteil())
	schritte = [[txt("Startkiste wählen", "Pick a supply case"), FERTIG if kiste else JETZT],
		[txt("Hauptschalter umlegen", "Throw the main switch"), FERTIG if hebel else (JETZT if kiste else OFFEN)],
		[txt("Turbine halten · %d %%", "Hold the turbine · %d %%") % prozent, FERTIG if strom else (JETZT if hebel else OFFEN)],
		[txt("Obersteiger Vollrath", "Foreman Vollrath"), JETZT if strom else OFFEN]]
	if not kiste:
		titel = txt("Eine Startkiste wählen", "Pick one supply case")
		warum = txt("Um 06:00 singt die Ader über den Förderturm. Bis dahin braucht ihr alles, was ihr kriegen könnt.",
			"At 06:00 the vein sings from the headframe. Until then you need everything you can get.")
		hinweis = txt("%s · Heilung, Bonuspunkte oder Frost", "%s · Healing, bonus points or frost") % taste
		ziel = b.nebenraeume.startwahl[1].global_position
		return
	match l.schritt:
		S.SCHALTER:
			titel = txt("Strom für die Grube", "Power for the mine")
			warum = txt("Ohne Strom kein Licht, kein Korb, keine Bahn. Und im Dunkeln wird die Grube wach.",
				"No power means no light, no cage, no railcar. And in the dark the mine wakes up.")
			hinweis = txt("%s · Hauptschalter in der Turbinenhalle", "%s · Main switch in the turbine hall") % taste
			ziel = b.licht.generator
			_weg(BunkerPlan.TURBINE)
		S.TURBINE:
			titel = txt("Turbine halten · %d %%", "Hold the turbine · %d %%") % prozent
			warum = txt("Die Turbine lockt die ganze Grube an. Bleibt in der Halle, sonst läuft sie zurück.",
				"The turbine draws the whole mine in. Stay in the hall or it spins down.")
			if c.jemand_in_der_halle():
				hinweis = txt("Bleib in der Turbinenhalle.", "Stay in the turbine hall.")
			else:
				hinweis = txt("Zurück in die Turbinenhalle, sie läuft aus!", "Back to the turbine hall, it is spinning down!")
				ziel = b.licht.generator
				_weg(BunkerPlan.TURBINE)
		_:
			titel = txt("Der Obersteiger", "The foreman")
			warum = txt("Vollrath hält die Grube für den Chor. Fällt er, wird der Chor leiser.",
				"Vollrath holds the mine for the choir. If he falls, the choir grows quieter.")
			hinweis = txt("Besiege Vollrath.", "Defeat Vollrath.") if is_instance_valid(c.obersteiger) else txt("Er kommt. Halte dich bereit.", "He is coming. Get ready.")
			if is_instance_valid(c.obersteiger):
				ziel = c.obersteiger.global_position


## Kapitel 2 „Rollende Festung“: Kristallbombe laden, die Rampe hoch, Grubenwarte übernehmen, Betriebsführer.
func _festung(c: Chorwerk) -> void:
	var l := c.logik
	var F := Chor.Festung
	var taste := Steuerung.taste("benutzen")
	kapitel = txt("KAPITEL 2 · ROLLENDE FESTUNG", "CHAPTER 2 · ROLLING FORTRESS")
	var f := l.festung
	var fracht := int(100.0 * l.fracht / Chor.FRACHT_STABIL)
	var warte := int(100.0 * l.uebernahme_anteil())
	schritte = [[txt("Kristallbombe aufladen", "Load the crystal bomb"), FERTIG if f > F.LADEN else JETZT],
		[txt("Hoch in die Hängebank · Fracht %d %%", "Up to the pithead · cargo %d %%") % fracht if f == F.FAHRT else txt("Hoch in die Hängebank", "Up to the pithead"),
			FERTIG if f > F.FAHRT else (JETZT if f == F.FAHRT else OFFEN)],
		[txt("Grubenwarte halten · %d %%", "Hold the control room · %d %%") % warte if f == F.UEBERNAHME else txt("Grubenwarte übernehmen", "Take the control room"),
			FERTIG if f > F.UEBERNAHME else (JETZT if f in [F.WARTE, F.UEBERNAHME] else OFFEN)],
		[txt("Betriebsführer", "Works manager"), JETZT if f == F.BOSS else (FERTIG if f > F.BOSS else OFFEN)]]
	var bahn := b.bahn
	match f:
		F.LADEN:
			titel = txt("Die Kristallbombe", "The crystal bomb")
			warum = txt("Kristall vom Herzen der Ader, scharf gemacht. Damit bringt ihr die Ader zum Schweigen.",
				"Crystal from the heart of the vein, armed. That is how you silence it.")
			if bahn != null and bahn.platz_von(b.spieler) != null:
				hinweis = txt("Fahr die Bahn zum Kristallreaktor und halte dort.", "Drive the railcar to the crystal reactor and stop there.")
			else:
				hinweis = txt("Bahn zum Reaktor, dann %s · Bombe aufladen", "Railcar to the reactor, then %s · load the bomb") % taste
			if c.ladepunkt != null:
				ziel = c.ladepunkt.global_position
				_weg(BunkerPlan.REAKTOR)
		F.FAHRT:
			titel = txt("Fracht hochbringen · %d %%", "Haul the cargo · %d %%") % fracht
			warum = txt("Zombies springen auf. Lasst nichts an die Fracht und schießt nicht drauf, sonst fliegt alles.",
				"Zombies jump on. Keep them off the cargo and do not shoot it, or everything blows.")
			hinweis = txt("Über die Weiche in der Brecherhalle die Zahnradrampe hoch.", "Through the switch in the crusher hall, up the cog ramp.")
			var rest := c.reststrecke()
			if rest >= 0:
				hinweis = txt("Jetzt anhalten und die Fracht abliefern!", "Stop now to deliver the cargo!") if rest <= Chor.ANKUNFT else txt("Noch %d m · am Ende anhalten.", "%d m left · stop at the end.") % ceili(rest)
			if c.fracht_feinde > 0:
				titel += txt(" · %d an der Fracht!", " · %d on cargo!") % c.fracht_feinde
			if bahn != null and bahn.platz_von(b.spieler) == null:
				ziel = bahn.global_position + Vector3(0, 1.2, 0)
				hinweis = txt("Zurück auf die Bahn!", "Back on the railcar!")
		F.WARTE, F.UEBERNAHME:
			titel = txt("Grubenwarte halten · %d %%", "Hold the control room · %d %%") % warte if f == F.UEBERNAHME else txt("Die Grubenwarte", "The control room")
			warum = txt("Von der Warte aus steuert man die ganze Etage: Selbstschuss, Wettertüren, Sprengungen.",
				"The control room runs the whole level: sentry guns, air doors, blasting.")
			if f == F.WARTE:
				hinweis = txt("%s · Grubenwarte übernehmen", "%s · Take the control room") % taste
				if c.wartepunkt != null:
					ziel = c.wartepunkt.global_position
			elif c.jemand_in_der_warte():
				hinweis = txt("Bleib in der Grubenwarte.", "Stay in the control room.")
			else:
				hinweis = txt("Zurück in die Grubenwarte!", "Back to the control room!")
				if c.wartepunkt != null:
					ziel = c.wartepunkt.global_position
			_weg(BunkerPlan.LEITSTAND)
		_:
			titel = txt("Der Betriebsführer", "The works manager")
			warum = txt("Er hat jeden Bescheid unterschrieben. Fällt er, gehört euch die Etage.",
				"He signed every order. If he falls, the level is yours.")
			hinweis = txt("Besiege den Betriebsführer.", "Defeat the works manager.") if is_instance_valid(c.betriebsfuehrer) else txt("Er kommt. Halte dich bereit.", "He is coming. Get ready.")
			if is_instance_valid(c.betriebsfuehrer):
				ziel = c.betriebsfuehrer.global_position


## Kapitel 3 „Der Sender“: mit dem Ausweis hinauf in die Direktion, Verstärker zerschießen, Deckung vor dem Puls,
## dann der Direktor.
func _sender(c: Chorwerk) -> void:
	var l := c.logik
	var S := Chor.Sender
	kapitel = txt("KAPITEL 3 · DER SENDER", "CHAPTER 3 · THE TRANSMITTER")
	var s := l.sender
	var weg := Chor.VERSTAERKER - l.verstaerker
	schritte = [[txt("Hinauf in die Direktion", "Up to the director's office"), FERTIG if s > S.HINAUF else JETZT],
		[txt("Verstärker zerschießen · %d/%d", "Shoot the amplifiers · %d/%d") % [weg, Chor.VERSTAERKER],
			FERTIG if s > S.VERSTAERKER else (JETZT if s == S.VERSTAERKER else OFFEN)],
		[txt("In Deckung, wenn er lädt", "Take cover when it charges"), FERTIG if s > S.VERSTAERKER else (JETZT if s == S.VERSTAERKER else OFFEN)],
		[txt("Der Direktor", "The director"), JETZT if s == S.DIREKTOR else (FERTIG if s > S.DIREKTOR else OFFEN)]]
	match s:
		S.HINAUF:
			titel = txt("Der Sender", "The transmitter")
			warum = txt("Von der Chefetage aus sendet der Direktor den Chor. Dort oben muss er verstummen.",
				"The director broadcasts the choir from the executive floor. Up there it has to fall silent.")
			hinweis = txt("Mit dem Ausweis im Förderkorb ganz nach oben, dann in die Direktion.",
				"Take the pass, ride the cage to the top, then into the director's office.")
			if c.mast != null:
				ziel = c.mast.global_position + Vector3(0, 1.5, 0)
			_weg(BunkerPlan.DIREKTION)
		S.VERSTAERKER:
			if l.puls_warnt:
				var sicher := c.in_deckung(b.spieler)
				titel = (txt("In Deckung bleiben · %d s", "Stay covered · %d s") if sicher else txt("IN DECKUNG! · %d s", "TAKE COVER! · %d s")) % c.puls_in()
				hinweis = txt("Nach dem Puls weiter auf die Verstärker.", "Resume shooting the amplifiers after the pulse.") if sicher else txt("Hinter den Schreibtisch ducken oder hinter eine Wand!", "Duck behind the desk or get behind a wall!")
				warum = txt("Der Mast braucht Sichtkontakt.", "The mast needs line of sight.")
				return
			else:
				titel = txt("Verstärker zerschießen · Puls in %d s", "Shoot the amplifiers · pulse in %d s") % c.puls_in()
				hinweis = txt("Drei Verstärker an den Wänden speisen den Mast.", "Three amplifiers on the walls feed the mast.")
			warum = txt("Der Puls trifft jeden, der den Mast sieht, und der Chor singt ein Stück durch ihn hindurch.",
				"The pulse hits everyone who can see the mast, and the choir sings a little through them.")
			if c.mast != null:
				var naechster := Vector3.INF
				for v in c.mast.verstaerker:
					if not v.kaputt and (not naechster.is_finite() or ort.distance_to(v.global_position) < ort.distance_to(naechster)):
						naechster = v.global_position + v.global_basis * Vector3(0, 0.55, 0.3)
				if naechster.is_finite():
					ziel = naechster
			_weg(BunkerPlan.DIREKTION)
		_:
			titel = txt("Der Direktor", "The director")
			warum = txt("Er hat Schacht 9 zum Sender gemacht. Fällt er, gehört der Sender euch.",
				"He turned Shaft 9 into a transmitter. If he falls, the transmitter is yours.")
			hinweis = txt("Besiege den Gastgeber.", "Defeat the Host.") if is_instance_valid(c.direktor) else txt("Er kommt aus dem Mast. Halte dich bereit.", "He is coming out of the mast. Get ready.")
			if is_instance_valid(c.direktor):
				ziel = c.direktor.global_position


## Kapitel 4 „Herz + Ausfahrt“: hinab zur Mutterader, ihr Herz zerschlagen, Bombe oder Prämie, dann der Korb.
func _finale(c: Chorwerk) -> void:
	var l := c.logik
	var F := Chor.Finale
	var taste := Steuerung.taste("benutzen")
	kapitel = txt("FINALE · HERZ + AUSFAHRT", "FINALE · HEART + EXTRACTION")
	var f := l.finale
	var sek := ceili(l.ausfahrt)
	schritte = [[txt("Hinab zum Herzen der Ader", "Down to the heart of the vein"), FERTIG if f > F.HERZ else JETZT],
		[txt("Die Mutterader", "The mother vein"), FERTIG if f > F.ADER else (JETZT if f == F.ADER else OFFEN)],
		[txt("Bombe · Dauerschicht · Prämie", "Bomb · Endless · Bonus"), FERTIG if f > F.WAHL else (JETZT if f == F.WAHL else OFFEN)],
		[txt("Ausfahrt · %d s", "Extraction · %d s") % sek if f == F.AUSFAHRT else txt("Ausfahrt", "Extraction"),
			JETZT if f == F.AUSFAHRT else (FERTIG if f > F.AUSFAHRT else OFFEN)]]
	match f:
		F.HERZ:
			titel = txt("Das Herz der Ader", "The heart of the vein")
			warum = txt("Alles, was hier singt, kommt aus dem Krater. Dort unten muss es enden.",
				"Everything that sings down here comes from the crater. It has to end down there.")
			hinweis = txt("Hinab in den Kristallkrater.", "Down into the crystal crater.")
			if b.anker.has("mutterader"):
				ziel = b.anker.mutterader
			_weg(BunkerPlan.KRATER)
		F.ADER:
			titel = txt("Die Mutterader", "The mother vein")
			warum = txt("Zerschlagt das Herz, dann kann die Bombe hinein.", "Shatter the heart, then the bomb can go in.")
			hinweis = txt("Knoten zerschießen, Pulsen ausweichen.", "Shoot the nodes, dodge the pulses.")
		F.WAHL:
			titel = txt("Bombe · Dauerschicht · Prämie", "Bomb · Endless · Bonus")
			warum = txt("Scharf heißt neunzig Sekunden bis zum Korb. Die Werksleitung zahlt, wenn sie kalt bleibt.",
				"Armed means ninety seconds to the cage. Management pays if it stays cold.")
			hinweis = txt("%s mittig oben für Endlosspiel", "%s at top center for endless play") % taste
			if c.scharfpunkt != null:
				ziel = c.scharfpunkt.global_position
		F.AUSFAHRT:
			hinweis = txt("Zum Förderkorb, hinauf!", "To the cage, go up!")
			if ebene == 0:
				_weg(BunkerPlan.HAENGEBANK)   # Hinweis zum Korb; der Countdown bleibt der Titel
			titel = txt("AUSFAHRT · %d s", "EXTRACTION · %d s") % sek
			warum = txt("Alle müssen mit dem Korb mindestens bis zur Zeche, bevor die Bombe zündet.",
				"Everyone has to ride the cage at least up to the colliery before the bomb goes off.")
		_:
			titel = txt("Ende", "The end")
			warum = ""
			hinweis = ""


## Das Navigationsnetz liefert die erste Kurve. Keine neue Suche bei jedem Bild.
func _route() -> void:
	etappenziel = ziel
	if not ziel.is_finite() or b.spieler.platz!=null:
		pfad.clear()
		letztes_ziel = Vector3.INF
		return
	if ziel.distance_to(letztes_ziel)>1.0 or naechste_suche<=0:
		naechste_suche = 0.45
		letztes_ziel = ziel
		pfad.clear()
		var karte := b.get_world_3d().navigation_map
		if b.navigation_bereit() and NavigationServer3D.map_get_iteration_id(karte)>0 and ort.distance_to(ziel)>3.0:
			pfad = NavigationServer3D.map_get_path(karte,ort,ziel,true)
			if pfad.size()<2 or pfad[0].distance_to(ort)>2.0 or pfad[-1].distance_to(ziel)>3.2:
				pfad.clear()
	for i in range(1,pfad.size()-1):
		if _punkt(pfad[i]).distance_to(MITTE)>3.6:
			etappenziel = pfad[i]
			break


## Weg auf dem Grubenplan: die ersten Kurven des Navigationsnetzes.
func _kompass() -> void:
	if not etappenziel.is_finite() or b.spieler.platz!=null:
		return
	var davor := MITTE
	for i in range(1,pfad.size()):
		var punkt := _punkt(pfad[i])
		if not FELD.grow(-3).has_point(punkt):
			break
		draw_line(davor,punkt,GOLD,2,true)
		davor = punkt


## Kurze Ortsziele wechseln zurück zur Hauptspur, sobald man weitergeht.
func _ortsaufgabe() -> void:
	var n := b.nebenraeume
	if bereich == BunkerPlan.LAZARETT and b.anker.has("injektor"):
		var schrank: Kaufpunkt = b.anker.injektor
		if schrank.aktiv and ort.distance_squared_to(schrank.global_position) < 121.0:
			titel = txt("Lazarett · +%d maximales Leben", "Infirmary · +%d max health") % int(Lazarett.SPRITZE_LEBEN)
			ziel = schrank.global_position
			var fehlen := schrank.kosten - b.konto.stand
			hinweis = txt("Grünes Kreuz · noch %d Punkte nötig.", "Green cross · earn %d more points.") % fehlen if fehlen > 0 else txt("Am grünen Kreuz für %d Punkte kaufen.", "Buy at the green cross for %d points.") % schrank.kosten
	elif bereich == BunkerPlan.KAUE and b.anker.has("dosenstand") and (BunkerPlan.raum("kantine").rechteck as Rect2).has_point(Vector2(ort.x,ort.z)):
		var automat: Dosenautomat = b.anker.kantinenautomat
		var stand := b.sammlung.stand("bude")
		var gesamt := b.sammlung.gesamt("bude")
		if automat.rest > 0 and ort.distance_squared_to(automat.global_position) < 9.0:
			titel = txt("Kantine · roter Automat", "Cafeteria · red machine")
			hinweis = automat.punkt.text if b.spieler.schub_bis <= b.spieler.tarnung.uhr else txt("Sprintschub aktiv", "Sprint boost active")
			ziel = automat.punkt.global_position
		elif stand < gesamt and ort.distance_squared_to(b.anker.dosenstand) < 64.0:
			titel = txt("Schießbude · %d / %d", "Shooting gallery · %d / %d") % [stand,gesamt]
			hinweis = txt("Leuchtende Dosen treffen · +%d Punkte.", "Hit the glowing cans · +%d points.") % Leben.BUDE_LOHN
			ziel = b.anker.dosenstand
	elif bereich == BunkerPlan.LOHNHALLE and n.restladung != 0:
		titel = txt("Notstrom · 1 Schlüssel", "Backup power · 1 key") if n.schluessel_noetig() else txt("Notstrom · 1250 Punkte", "Backup power · 1,250 points")
		hinweis = txt("Starte das Pult, dann 6 Kills in der Lohnhalle.", "Start the console, then get 6 kills in the wage hall.") if n.restladung < 0 else txt("In der Lohnhalle bleiben · %d / 6 Kills", "Stay in the wage hall · %d / 6 kills") % (6 - n.restladung)
		ziel = n.generator.global_position
	elif bereich == BunkerPlan.HAENGEBANK:
		if ort.y >= BunkerPlan.raum("markt").y and (BunkerPlan.raum("markt").rechteck as Rect2).has_point(Vector2(ort.x,ort.z)):
			titel = txt("Schwarzmarkt", "Black market")
			hinweis = txt("Neue Ware pro Welle", "New stock every wave")
			ziel = n.reliquien.handel.global_position if n.reliquien.handel.aktiv else Vector3.INF
		elif ort.distance_to(n.einlass.global_position) < 11:
			titel = txt("Händlerloge", "Trading floor")
			hinweis = txt("Schleuse unter dem Glas", "Airlock below the glass")
			ziel = n.einlass.global_position
	elif bereich == BunkerPlan.SALON and not b.geheimtueren[0].offen:
		titel = txt("Die letzte Pokerpartie", "The last poker game")
		hinweis = txt("Sieh hinter dem Billardtisch nach.", "Look behind the pool table.")
		ziel = b.geheimtueren[0].global_position
	for t: Geheimtuer in n.tueren:
		var id := String(t.name).trim_prefix("Siegel_")
		var lokal := t.to_local(ort)
		if absf(lokal.x) > 6.0 or absf(lokal.y) > 3.2:
			continue
		if not t.offen and lokal.z > 0 and lokal.z < 4.0 and absf(lokal.x) < 1.9:
			titel = tr(Nebenraeume.KAMMERN[id][0])
			ziel = t.griff.global_position
			if n.offen.has(id):
				hinweis = txt("Schott gratis wieder öffnen.", "Reopen the bulkhead for free.")
			else:
				hinweis = txt("%d Rohkristalle · %s", "%d raw crystals · %s") % [Boerse.KAMMER_KRISTALLE, tr(Nebenraeume.KAMMERN[id][1])]
			return
		if not n.offen.has(id) or lokal.z >= 0 or lokal.z < -12:
			continue
		var raum: Rect2 = BunkerPlan.raum(id).rechteck
		if not raum.has_point(Vector2(ort.x,ort.z)) and (lokal.z < -3.0 or absf(lokal.x) > 1.55):
			continue
		var fund: Kaufpunkt = n.reliquien.angebote[id]
		var bonus: Kaufpunkt = n.beute[id]
		titel = tr(Nebenraeume.KAMMERN[id][0])
		var fehlt := Steuerung.modus == Steuerung.WELLEN and n.reliquien.kerne == 0
		if bonus.aktiv:
			hinweis = txt("Gratis-Implantat · ", "Free implant · ") + tr(bonus.text)
			ziel = bonus.global_position
		elif fund.aktiv and not fehlt and b.konto.stand >= fund.kosten and fund.hindernis(b.spieler) == "":
			hinweis = "%s · %d" % [fund.text,fund.kosten]
			ziel = fund.global_position
		else:
			ziel = n.hebel[id].global_position if not t.offen else t.griff.global_position
			hinweis = txt("Zurück durch das Schott.", "Return through the bulkhead.")
			if fund.aktiv:
				if fehlt:
					hinweis = txt("Etagenboss ab Welle 5 besiegen, dann zurück.", "Defeat a floor boss from wave 5, then return.")
				elif b.konto.stand < fund.kosten:
					hinweis = txt("Noch %d Punkte sammeln, dann zurück.", "Earn %d more points, then return.") % (fund.kosten-b.konto.stand)
				else:
					hinweis = tr(fund.hindernis(b.spieler))
			if not t.offen:
				hinweis = txt("Ausgang · Hebel neben dem Schott.", "Exit · pull the lever by the bulkhead.")
		return


func _run(r: RunRegie) -> void:
	kapitel = txt("RUN", "RUN")
	if r.phase == RunRegie.Phase.WAHL:
		titel = txt("Wähle deinen Weg", "Choose a route")
		for option: Dictionary in r._wahl:
			marken.append(option.schott.global_position)
		hinweis = txt("Gehe zu einem gelben Schott.", "Go to either amber gate.")
		return
	if r.phase == RunRegie.Phase.START:
		titel = txt("Schichtbeginn", "Shift start")
		hinweis = txt("Warte auf die Freigabe der Schotte.", "Wait for the gates to unlock.")
		return
	if r.route.is_empty() or r.phase in [RunRegie.Phase.KARTEN, RunRegie.Phase.GESCHAFFT]:
		kapitel = ""
		return
	var abschnitt := r.abschnitt_von()
	var id := int(abschnitt.bereich)
	titel = tr(abschnitt.name)
	hinweis = tr(r.ziel_text())
	if id != bereich:
		_weg(id)
	elif r.phase == RunRegie.Phase.LABOR:
		for schrank in r.schraenke:
			if schrank.voll:
				marken.append(schrank.global_position)
		hinweis = txt("Proben aus den Schränken bergen", "Collect samples from cabinets")
	elif r.phase == RunRegie.Phase.SIEGEL and not r.versiegelung and r.siegel:
		ziel = r.siegel.global_position
		hinweis = txt("Versiegelung am Holotisch starten", "Start sealing at the holo table")
	elif r.phase == RunRegie.Phase.ANFAHREN and not r.turbine_laeuft:
		ziel = b.licht.generator
		hinweis = txt("Hauptschalter umlegen", "Turn on the main switch")


func _schicht(q: Questwerk) -> void:
	var l := q.logik
	var taste := Steuerung.taste("benutzen")
	_schicht_schritte(l)
	match l.schritt:
		LetzteSchicht.Schritt.VERBORGEN, LetzteSchicht.Schritt.SUCHEN:
			for band in q.baender:
				if l.gehoert.has(band.nummer):
					continue
				var nr := band.nummer + 1
				titel = txt("Was geschah mit der Schicht?", "What happened to the crew?") if nr == 1 else tr(LetzteSchicht.BAENDER[band.nummer].titel)
				hinweis = txt("%s  Vollraths Band %d anhören", "%s  Play Vollrath’s tape %d") % [taste, nr]
				ziel = band.global_position
				_weg(BunkerPlan.raum(LetzteSchicht.BAENDER[band.nummer].raum).bereich)
				return
			for key in LetzteSchicht.SCHIEBER:
				if l.schieber_ist[key] != l.schieber_soll[key] and q.raeder.has(key):
					titel = txt("Druck von der Ader nehmen", "Relieve vein pressure")
					hinweis = txt("Stellrad prüfen · Band 2 und 4", "Check valve · tapes 2 and 4")
					ziel = q.raeder[key].global_position
					_weg(BunkerPlan.bereich_nahe(ziel))
					return
			if not l.folge_fertig and not q.staebe.is_empty():
				titel = txt("Die Ader zum Schweigen bringen", "Silence the vein")
				hinweis = txt("Spiele die Tonfolge von Band 3.", "Play the notes from tape 3.")
				ziel = q.staebe[0].global_position
				_weg(BunkerPlan.STIMMLABOR)
		LetzteSchicht.Schritt.HASPEL, LetzteSchicht.Schritt.VERTEIDIGEN:
			titel = txt("Förderinsel", "Hoist island")
			hinweis = txt("Bleib bei der Haspel.", "Stay near the hoist.") if l.schritt == LetzteSchicht.Schritt.VERTEIDIGEN else txt("Wirf die Haspel an.", "Start the hoist.")
			ziel = q.haspel.global_position
			_weg(BunkerPlan.bereich_nahe(ziel))
		LetzteSchicht.Schritt.OBERSTEIGER:
			titel = txt("Der Obersteiger", "The foreman")
			hinweis = txt("Besiege Vollrath im Krater.", "Defeat Vollrath in the crater.")
			if is_instance_valid(q.obersteiger):
				ziel = q.obersteiger.global_position
		LetzteSchicht.Schritt.MUTTERADER:
			titel = txt("Die Mutterader", "The mother lode")
			hinweis = txt("Zerschlage die Ader im Krater.", "Shatter the vein in the crater.")
			ziel = BunkerPlan.krater_mitte()


## Kapitel, Grund und Schritte der Geheimquest für die Zielleiste (höchstens vier um den laufenden herum).
func _schicht_schritte(l: LetzteSchicht) -> void:
	kapitel = txt("DIE LETZTE SCHICHT", "THE LAST SHIFT")
	var S := LetzteSchicht.Schritt
	var liste := [
		[txt("Tonbänder %d/%d", "Tapes %d/%d") % [l.gehoert.size(), LetzteSchicht.BAENDER.size()], l.gehoert.size() >= LetzteSchicht.BAENDER.size() or l.schritt >= S.HASPEL],
		[txt("Schieber stellen", "Set the valves"), l.schieber_fertig],
		[txt("Tonfolge schlagen", "Strike the notes"), l.folge_fertig],
		[txt("Haspel halten", "Hold the hoist"), l.schritt >= S.OBERSTEIGER],
		[txt("Obersteiger Vollrath", "Foreman Vollrath"), l.schritt >= S.MUTTERADER],
		[txt("Mutterader zerschlagen", "Shatter the mother lode"), l.schritt >= S.SIEG]]
	var jetzt := liste.size() - 1
	for i in liste.size():
		if not liste[i][1]:
			jetzt = i
			break
	var von := clampi(jetzt - 1, 0, maxi(0, liste.size() - 4))
	schritte = []
	for i in range(von, mini(von + 4, liste.size())):
		schritte.append([liste[i][0], FERTIG if liste[i][1] else (JETZT if i == jetzt else OFFEN)])
	match l.schritt:
		S.VERBORGEN, S.SUCHEN:
			warum = txt("Obersteiger Vollrath hat die Ader verriegelt. Seine Bänder sagen, wie man sie öffnet.",
				"Foreman Vollrath sealed the vein. His tapes tell you how to open it.")
		S.HASPEL, S.VERTEIDIGEN:
			warum = txt("Die Haspel zieht den Pfropfen aus der Ader. Dann kommt alles hoch.",
				"The hoist pulls the plug from the vein. Everything down there comes up.")
		S.OBERSTEIGER:
			warum = txt("Vollrath ist nie ausgefahren. Er steigt jetzt selbst herauf.", "Vollrath never left. Now he climbs up himself.")
		S.MUTTERADER:
			warum = txt("Zerschlag das Herz der Ader, dann schweigt die Grube.", "Shatter the heart of the vein and the mine falls silent.")


## Auf dem Weg zum Ziel zuerst das nächste Schott anzeigen. Offene Wege bevorzugen.
func _weg(id: int) -> void:
	if bereich < 0 or id < 0 or bereich == id:
		return
	if BunkerPlan.etage_des_bereichs(id) != ebene and b.foerderkorb:
		var korb := b.foerderkorb
		var nach := BunkerPlan.etage_des_bereichs(id)
		id = BunkerPlan.KORB_HALTE[ebene]
		var taste := Steuerung.taste("benutzen")
		if korb.kauf.aktiv and not b.licht.strom and ebene==0:
			titel = txt("Strom für den Förderkorb","Power the lift")
			hinweis = txt("%s · Hauptschalter in der Turbine","%s · Turbine main switch") % taste
			ziel = b.licht.generator
			id = BunkerPlan.TURBINE
		elif nach==2 and not korb.ausweis and ebene==1 and b.ausweis_punkt:
			titel = txt("Ausweis für die Chefetage","Executive pass")
			hinweis = txt("%s · Tisch in der Grubenwarte","%s · Control room desk") % taste
			ziel = b.ausweis_punkt.global_position
			id = BunkerPlan.LEITSTAND
		elif korb.kauf.aktiv:
			ziel = korb.kauf.global_position
			hinweis = txt("%s · Lift reparieren · %d P","%s · Repair lift · %d P") % [taste,korb.kauf.kosten]
		elif korb.rufe[ebene].aktiv:
			ziel = korb.rufe[ebene].global_position
			hinweis = txt("%s · Förderkorb rufen","%s · Call lift") % taste
		elif korb.fahrt.aktiv and korb.etage==ebene:
			ziel = korb.fahrt.global_position
			if nach<ebene and korb.ziel_hoch()>ebene:
				taste = Steuerung.taste("korb_runter")
			hinweis = (txt("%s · Im Korb nach oben","%s · Ride up") if nach>ebene else txt("%s · Im Korb nach unten","%s · Ride down")) % taste
		else:
			ziel = korb.rufe[ebene].global_position
			hinweis = txt("Auf den Förderkorb warten","Wait for the lift")
		if id == bereich:
			return
	var kosten := {bereich: 0}
	var erster := {}
	var suche: Array[int] = [bereich]
	while not suche.is_empty():
		var hier: int = suche.pop_front()
		for s in b.schotte:
			if s.von != hier and s.nach != hier:
				continue
			var nach := s.nach if s.von == hier else s.von
			if b.regie is RunRegie and not s.offen:
				continue
			var preis := int(kosten[hier]) + 1 + (0 if s.offen else s.kosten)
			if preis >= int(kosten.get(nach, 999999)):
				continue
			kosten[nach] = preis
			erster[nach] = s if hier == bereich else erster[hier]
			suche.append(nach)
	if not erster.has(id):
		return
	var tor: Schott = erster[id]
	ziel = tor.global_position
	var name_ort := tr(BunkerPlan.NAMEN[tor.nach if tor.von == bereich else tor.von])
	if tor.offen or b.regie is RunRegie:
		hinweis = txt("Durchgang · %s", "Passage · %s") % name_ort
	else:
		var fehlt := tor.kosten - b.konto.stand
		if fehlt > 0:
			titel = txt("Zombies töten für Punkte", "Kill zombies for points")
			hinweis = txt("%s · noch %d Punkte", "%s · earn %d more points") % [name_ort, fehlt]
		else:
			hinweis = "%s  %s · %d" % [Steuerung.taste("benutzen"), name_ort, tor.kosten]


func _punkt(v: Vector3) -> Vector2:
	return MITTE + Vector2(v.x - ort.x, v.z - ort.z) * 2.8


func _text(y: float, wert: String, farbe: Color, groesse: int) -> void:
	var font := get_theme_default_font()
	while groesse > 12 and font.get_string_size(wert, HORIZONTAL_ALIGNMENT_LEFT, -1, groesse).x > 274:
		groesse -= 1
	draw_string(font, Vector2(14, y), wert, HORIZONTAL_ALIGNMENT_LEFT, 274, groesse, farbe)


func _draw() -> void:
	if not karte_offen:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("091b1de8"))
	draw_rect(Rect2(Vector2.ZERO, size), FERN, false, 1)
	draw_rect(FELD, Color("061014"))
	var lokal := tr(BunkerPlan.NAMEN[bereich]) if bereich >= 0 else txt("Schacht", "Shaft")
	_text(24, "S9   /   %02d   ·   %s" % [3 - ebene, lokal.to_upper()], LICHT, 15)
	for raum in BunkerPlan.RAEUME:
		if raum.has("kammer") and raum.kammer != "markt" and not b.nebenraeume.offen.has(raum.kammer):
			continue
		if raum.etage != ebene:
			continue
		var r: Rect2 = raum.rechteck
		var flaeche := Rect2(MITTE + (r.position - Vector2(ort.x, ort.z)) * 2.8, r.size * 2.8).intersection(FELD)
		if flaeche.has_area():
			draw_rect(flaeche, Color("22504a") if raum.bereich == bereich else Color("193334") if b.offen.get(raum.bereich,false) else Color("101e24"))
			draw_rect(flaeche, FERN, false, 1)
	for s in b.schotte:
		var p := _punkt(s.global_position)
		if BunkerPlan.etage_des_bereichs(s.von) == ebene and FELD.grow(-5).has_point(p) and (b.offen.has(s.von) or b.offen.has(s.nach)):
			draw_rect(Rect2(p - Vector2(3,3), Vector2(6,6)), LICHT if s.offen else Color("d57b59"))
	draw_string(get_theme_default_font(), Vector2(17,54), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, LICHT)
	if b.klub:
		var netz := b.nebenraeume.notnetz
		for i in range(4*ebene,4*ebene+4):
			var k := netz.punkte[i]
			var p := _punkt(k.global_position)
			if k.aktiv and FELD.grow(-9).has_point(p) and b.offen.get(BunkerPlan.raum(netz.ORTE[i][0]).bereich,false):
				draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),netz.FARBEN[ebene],false,2)
	if Steuerung.guide:
		_kompass()
	for m in marken:
		var d := _punkt(m) - MITTE
		var p := MITTE + d / maxf(1.0, maxf(absf(d.x)/130, absf(d.y)/63))
		if not FELD.has_point(_punkt(m)):
			var richtung := d.normalized()
			draw_line(p - richtung * 19, p - richtung * 9, GOLD, 2, true)
		draw_arc(p, 8, 0, TAU, 20, GOLD, 2, true)
		draw_circle(p, 3, GOLD)
	var neben := b.nebenraeume
	for tor in neben.tueren:
		if tor.offen or BunkerPlan.etage_von(tor.position.y) != ebene:
			continue
		var punkt := _punkt(tor.global_position)
		if FELD.grow(-6).has_point(punkt) and tor.global_position.distance_to(ort) < 10:
			draw_arc(punkt, 4, 0, TAU, 12, GOLD, 2)
	var quer := blick.orthogonal() * 5
	draw_colored_polygon(PackedVector2Array([MITTE + blick * 10, MITTE - blick * 6 + quer, MITTE - blick * 6 - quer]), LICHT)
	_text(size.y - 6, txt("%s · Plan schließen", "%s · Close map") % Steuerung.taste("karte"), FERN, 12)
