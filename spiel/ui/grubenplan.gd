extends Control
## Nordfester Schichtplan aus dem vorhandenen Grundriss, ohne zweite Kamera.
const FERN := Color("70938d")
const LICHT := Color("a7ffdf")
const GOLD := Color("ffc479")
const MITTE := Vector2(151, 110)
const FELD := Rect2(10, 36, 282, 148)
var b: Bunker
var ziel := Vector3.INF
var titel := ""
var hinweis := ""
var ort := Vector3.ZERO
var bereich := -1
var ebene := 0
var rest := 0.0
var blick := Vector2.UP
var marken: Array[Vector3] = []
var story := false
var reise := 0
var pfad := PackedVector3Array()
var naechste_suche := 0.0
var letztes_ziel := Vector3.INF
var etappenziel := Vector3.INF


func _init(bunker: Bunker) -> void:
	b = bunker
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(302, 252)
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -322
	offset_right = -20
	offset_top = 84
	offset_bottom = 336


func txt(de: String, en: String) -> String:
	return en if Sprache.aktuell == "en" else de


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F8 and b.klub and not b.klub.feld.visible:
		Steuerung.guide = true
		story = false
		b.nebenraeume.notnetz.spur = -1
		reise = (reise+1)%3
		rest = 0.0
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F7 and b.klub and not b.klub.feld.visible:
		Steuerung.guide = true
		reise = 0
		story = not story
		b.nebenraeume.notnetz.spur = -1
		b.hud.ansage(txt("Hauptmission fixiert","Story pinned") if story else txt("Lokale Ziele aktiv","Local goals enabled"))
		rest = 0.0
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_J and Steuerung.guide and b.klub and not b.klub.feld.visible:
		var netz := b.nebenraeume.notnetz
		story = false
		reise = 0
		netz.spur = -1 if netz.spur==ebene or netz.erledigt[ebene]==4 else ebene
		rest = 0.0
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F6 and Steuerung.modus == Steuerung.WELLEN:
		Steuerung.guide = not Steuerung.guide
		Steuerung._speichern()
		b.hud.ansage("Guide ON" if Steuerung.guide else "Guide OFF")


func _process(delta: float) -> void:
	naechste_suche -= delta
	rest -= delta
	if rest > 0.0:
		return
	rest = 0.1
	visible = is_instance_valid(b.spieler) and not b.spieler.tot and not b.hud._ende.visible and not b.hud._fernrohr.visible
	if not visible:
		return
	ort = b.spieler.global_position
	var v := -b.spieler.kamera.global_basis.z
	blick = Vector2(v.x, v.z).normalized()
	ebene = BunkerPlan.etage_von(ort.y)
	bereich = BunkerPlan.bereich_nahe(ort)
	ziel = Vector3.INF
	marken.clear()
	titel = ""
	hinweis = ""
	if b.regie is RunRegie:
		_run(b.regie as RunRegie)
	elif b.quest and b.quest.aktiv:
		_schicht(b.quest)
	var hauptziel := ziel
	var aufgabe := titel
	var schritt := hinweis
	if not b.regie is RunRegie:
		_ortsaufgabe()
	if Steuerung.guide and Steuerung.modus == Steuerung.WELLEN and b.bahn:
		var kran: Lokwerkstatt = b.anker.get("lokwerkstatt")
		if kran and (b.spieler.platz in b.bahn.plaetze or ort.distance_to(kran.mitte) < 6.0):
			ziel = kran.mitte
			titel = txt("Lokschuppen · Ausbau", "Depot · upgrades")
			hinweis = txt("Bahn unter dem Kran stoppen", "Stop the cart under the crane")
			if b.bahn.gleis == kran.gleis and absf(b.bahn.s-kran.halt) <= Lokwerkstatt.NAH and b.bahn.steht():
				hinweis = txt("Absteigen · Bauteil auswählen", "Get off · choose a component")
		elif b.spieler.platz == null and ort.distance_to(b.bahn.global_position) < 3.8:
			titel = txt("Draisine · Werkstattgleis", "Handcar · workshop track")
			hinweis = txt("Einsteigen · W / S bewegt Hebel", "Board · W / S moves lever")
			ziel = b.bahn.global_position
	if b.klub:
		var k := b.klub
		var netz := b.nebenraeume.notnetz
		var nr := netz.naechster(ort,ebene) if Steuerung.guide and netz.spur==ebene else -1
		if b.nebenraeume._im_markt(ort):
			titel = "KLUB 09"
			hinweis = txt("Bajo am Tresen · Karten am Tisch","Bajo at the bar · cards at the table")
			ziel = b.nebenraeume.tresen.global_position
			if b.spieler.kaufpunkt == b.nebenraeume.casino:
				ziel = b.nebenraeume.casino.global_position
				hinweis = txt("Am Tisch · vier Spiele", "At the table · four games")
			elif k.auftrag >= 0 and k.stand>=6:
				hinweis = k.jobtext()
		elif nr >= 0:
			titel = "SOS   /   %s   %d/4" % [netz.NAMEN[ebene],netz.erledigt[ebene]]
			hinweis = tr(netz.ORTE[nr][4])
			ziel = netz.punkte[nr].global_position
			_weg(BunkerPlan.raum(netz.ORTE[nr][0]).bereich)
		elif b.anker.has("salontisch") and b.anker.salontisch.aktiv and ort.distance_to(b.anker.salontisch.position)<5:
			titel = "KLUB 09   /   21"
			hinweis = txt("Am Tisch · vier Spiele","At the table · four games")
			ziel = b.anker.salontisch.position
		elif b.spieler.kaufpunkt and b.spieler.kaufpunkt in netz.punkte:
			titel = "SOS   /   "+netz.NAMEN[ebene]
			hinweis = txt("2 Signale → Ruf   ·   4 → ","2 signals → rep   ·   4 → ")+["+15 HP",txt("Schlüssel","key"),"3500 P"][ebene]
			ziel = b.spieler.kaufpunkt.global_position
		elif is_instance_valid(k.post) and k.post.aktiv:
			titel = txt("Rohrpost · Lieferung","Tube · delivery")
			hinweis = txt("Vier Rohkristalle abholen","Collect four raw crystals")
			ziel = k.post.global_position
			_weg(BunkerPlan.bereich_nahe(ziel))
		elif k.auftrag >= 0:
			titel = txt("Bajos Auftrag","Bajo’s contract")
			hinweis = k.jobtext()
			ziel = k.ziel
			_weg(k.gebiet())
		elif Steuerung.guide and not k.besucht and bereich == BunkerPlan.HAENGEBANK:
			titel = txt("Klub 09 · Finde Bajo","Club 09 · Find Bajo")
			hinweis = txt("Unter dem Glas · Handel & Jobs","Below the glass · trade & jobs")
			ziel = b.nebenraeume.einlass.global_position
	if b.klub and Steuerung.guide and not b.nebenraeume._im_markt(ort):
		if reise==1:
			titel = txt("Klub 09 · Zu Bajo","Club 09 · Find Bajo")
			hinweis = txt("%s · Lastenaufzug nehmen","%s · Take the freight lift") % Steuerung.taste("benutzen")
			ziel = b.nebenraeume.einlass.global_position
			_weg(BunkerPlan.HAENGEBANK)
		elif reise==2:
			titel = txt("Chefetage · Empfang","Executive floor · Reception")
			hinweis = txt("Empfang erreicht · F8 beendet","Reception reached · F8 to end")
			ziel = b.nebenraeume._ziel("empfang")
			_weg(BunkerPlan.EMPFANG)
		elif story and hauptziel.is_finite():
			ziel = hauptziel
			titel = aufgabe
			hinweis = schritt
		elif not story and bereich==BunkerPlan.EINGANG and b.nebenraeume.notnetz.spur!=ebene and b.klub.auftrag<0 and not is_instance_valid(b.klub.post) and b.spieler.platz==null:
			_einstieg()
	if b.regie.ausfahrt and not b.regie.endkampf and ((bereich == BunkerPlan.EINGANG and not story and reise==0) or Input.is_key_pressed(KEY_H)):
		titel = txt("Extraction · optional", "Extraction · optional")
		hinweis = txt("Am Terminal zweimal bestätigen", "Confirm twice at the terminal")
		ziel = b.nebenraeume.ausgang.global_position
		_weg(BunkerPlan.EINGANG)
	if b.klub and Steuerung.guide and b.nebenraeume._im_markt(ort) and (story or reise==2 or (b.regie.ausfahrt and Input.is_key_pressed(KEY_H))):
		titel = txt("Klub verlassen","Leave the club")
		hinweis = txt("%s · Zurück zur Hängebank","%s · Return to the landing") % Steuerung.taste("benutzen")
		ziel = b.nebenraeume.rueckpunkt.global_position
	if ziel.is_finite():
		marken.append(ziel)
	if b.klub and Steuerung.guide:
		_route()
	queue_redraw()


func _einstieg() -> void:
	var taste := Steuerung.taste("benutzen")
	if b.nebenraeume.startwahl[0].aktiv:
		titel = txt("1 · Eine Startkiste wählen","1 · Pick one supply case")
		hinweis = txt("%s · Leben, Punkte oder Tempo","%s · Health, points or speed") % taste
		ziel = b.nebenraeume.startwahl[1].global_position
	elif b.quest.aktiv and not b.quest.logik.gehoert.has(0):
		titel = txt("2 · Was geschah mit den 42?", "2 · What happened to the 42?")
		hinweis = txt("%s · Erstes Tonband abspielen","%s · Play the first tape") % taste
		ziel = b.quest.baender[0].global_position
	elif b.schicht.marke=="":
		var brett: Markenbrett = b.anker.markenbrett
		titel = txt("3 · Schichtmarke am Brett","3 · Get a shift token")
		hinweis = txt("%s · Wähle einen Startbonus","%s · Choose a starting perk") % taste
		ziel = brett.to_global(Markenbrett.HAKEN)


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


func _kompass() -> void:
	if not etappenziel.is_finite() or b.klub.feld.visible or b.spieler.platz!=null:
		return
	var davor := MITTE
	for i in range(1,pfad.size()):
		var punkt := _punkt(pfad[i])
		if not FELD.grow(-3).has_point(punkt):
			break
		draw_line(davor,punkt,GOLD,2,true)
		davor = punkt
	var richtung := (_punkt(etappenziel)-MITTE).normalized()
	var winkel := blick.angle_to(richtung)
	var nah := (_punkt(ziel)-MITTE).length()<6.0
	var text := txt("Geradeaus","Straight ahead")
	if nah and absf(winkel)<0.6:
		text = txt("Ziel ansehen","Face target")
		var k := b.spieler.kaufpunkt
		if is_instance_valid(k) and k.aktiv and k.global_position.distance_to(ziel)<1.5:
			text = txt("%s · Benutzen","%s · Use") % Steuerung.taste("benutzen")
	elif absf(winkel)>2.45:
		text = txt("Umdrehen","Turn around")
	elif absf(winkel)>0.34:
		text = txt("Links","Left") if winkel<0 else txt("Rechts","Right")
	var fenster := get_viewport_rect().size
	var mitte := Vector2(fenster.x*0.5,fenster.y*0.16)-global_position
	var p := mitte-Vector2(80,0)
	var v := Vector2.UP.rotated(winkel)
	draw_rect(Rect2(mitte-Vector2(101,17),Vector2(202,34)),Color("081416e5"))
	draw_colored_polygon(PackedVector2Array([p+v*12,p-v*9+v.orthogonal()*8,p-v*5,p-v*9-v.orthogonal()*8]),GOLD)
	draw_string(get_theme_default_font(),mitte+Vector2(-61,6),text+" · %d m"%roundi(_punkt(ziel).distance_to(MITTE)/2.8),HORIZONTAL_ALIGNMENT_CENTER,155,15,LICHT)


## Kurze Ortsziele wechseln zurück zur Hauptspur, sobald man weitergeht.
func _ortsaufgabe() -> void:
	var n := b.nebenraeume
	if bereich == BunkerPlan.EINGANG and ort.distance_to(BunkerPlan.START) < 7 and n.startwahl[0].aktiv:
		titel = txt("Wähle eine Startkiste", "Pick one supply case")
		hinweis = txt("Leben, Punkte oder Tempo", "Health, points or speed")
		ziel = n.startwahl[1].global_position
	elif bereich == BunkerPlan.LOHNHALLE and n.restladung != 0:
		titel = txt("Notstrom · 1 Schlüssel", "Backup power · 1 key")
		hinweis = txt("Starte das Pult am Generator.", "Start the generator console.") if n.restladung < 0 else txt("Bleib in der Halle · %d / 6", "Stay in the hall · %d / 6") % (6 - n.restladung)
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
	for id in n.offen:
		var fund: Kaufpunkt = n.reliquien.angebote.get(id)
		if fund and ort.distance_to(fund.global_position) < 7.5:
			var bonus: Kaufpunkt = n.beute[id]
			if fund.aktiv or bonus.aktiv:
				titel = tr(Nebenraeume.KAMMERN[id][0])
				var erst_bonus := bonus.aktiv and (not fund.aktiv or n.reliquien.kerne==0 or b.konto.stand<fund.kosten)
				hinweis = bonus.text if erst_bonus else fund.text
				ziel = bonus.global_position if erst_bonus else fund.global_position
				if not erst_bonus and n.reliquien.kerne==0:
					hinweis = txt("Bosskern · Etagenboss ab Welle 5","Core · floor boss from wave 5")


func _run(r: RunRegie) -> void:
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
		visible = false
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
	draw_rect(Rect2(Vector2.ZERO, size), Color("091b1de8"))
	draw_rect(Rect2(Vector2.ZERO, size), FERN, false, 1)
	draw_rect(FELD, Color("061014"))
	var lokal := tr(BunkerPlan.NAMEN[bereich]) if bereich >= 0 else txt("Schacht", "Shaft")
	_text(24, "S9   /   %02d   ·   %s" % [3 - ebene, lokal.to_upper()], LICHT, 15)
	for raum in BunkerPlan.RAEUME:
		if raum.has("kammer") and raum.kammer != "markt" and not b.nebenraeume.offen.has(raum.kammer):
			continue
		if raum.etage != ebene or not b.offen.get(raum.bereich, false):
			continue
		var r: Rect2 = raum.rechteck
		var flaeche := Rect2(MITTE + (r.position - Vector2(ort.x, ort.z)) * 2.8, r.size * 2.8).intersection(FELD)
		if flaeche.has_area():
			draw_rect(flaeche, Color("22504a") if raum.bereich == bereich else Color("193334"))
			draw_rect(flaeche, FERN, false, 1)
	for s in b.schotte:
		var p := _punkt(s.global_position)
		if BunkerPlan.etage_des_bereichs(s.von) == ebene and FELD.grow(-5).has_point(p) and (b.offen.has(s.von) or b.offen.has(s.nach)):
			draw_rect(Rect2(p - Vector2(3,3), Vector2(6,6)), LICHT if s.offen else Color("d57b59"))
	draw_string(get_theme_default_font(), Vector2(17,54), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, LICHT)
	if b.klub and Steuerung.guide:
		var netz := b.nebenraeume.notnetz
		for i in range(4*ebene,4*ebene+4):
			var k := netz.punkte[i]
			var p := _punkt(k.global_position)
			if k.aktiv and FELD.grow(-9).has_point(p) and b.offen.get(BunkerPlan.raum(netz.ORTE[i][0]).bereich,false):
				draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),netz.FARBEN[ebene],false,2)
	if b.klub and Steuerung.guide:
		_kompass()
	for m in marken:
		var d := _punkt(m) - MITTE
		var p := MITTE + d / maxf(1.0, maxf(absf(d.x)/130, absf(d.y)/63))
		if not FELD.has_point(_punkt(m)):
			var richtung := d.normalized()
			draw_line(p - richtung * 19, p - richtung * 9, GOLD, 2, true)
		draw_arc(p, 8, 0, TAU, 20, GOLD, 2, true)
		draw_circle(p, 3, GOLD)
	if marken.size() == 1:
		var dist := roundi(_punkt(marken[0]).distance_to(MITTE) / 2.8)
		draw_rect(Rect2(222, 38, 68, 23), Color("061014e0"))
		draw_string(get_theme_default_font(), Vector2(225, 55), "%d m" % dist, HORIZONTAL_ALIGNMENT_RIGHT, 59, 14, GOLD)
	var neben := b.nebenraeume
	for tor in neben.tueren:
		if tor.offen or BunkerPlan.etage_von(tor.position.y) != ebene:
			continue
		var punkt := _punkt(tor.global_position)
		if FELD.grow(-6).has_point(punkt) and tor.global_position.distance_to(ort) < 10:
			draw_arc(punkt, 4, 0, TAU, 12, GOLD, 2)
	draw_rect(Rect2(14, 156, 115, 24), Color("061014e0"))
	draw_string(get_theme_default_font(), Vector2(18, 174), txt("Schlüssel", "Keys") + " × %d" % b.nebenraeume.schluessel, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, GOLD)
	if Steuerung.modus == Steuerung.WELLEN:
		var sek := maxi(0, ceili(Regie.ABHOLUNG - float(b.regie.statistik.zeit)))
		var status := "EXIT  %02d:%02d" % [floori(sek / 60.0), sek % 60] if sek else txt("H · Exit-Route", "H · Exit route")
		draw_rect(Rect2(164,156,126,24), Color("061014e0"))
		draw_string(get_theme_default_font(),Vector2(170,174),status,HORIZONTAL_ALIGNMENT_LEFT,116,13,LICHT)
	if Steuerung.modus == Steuerung.WELLEN and Steuerung.guide:
		draw_rect(Rect2(0,252,302,90), Color("091b1de8"))
		_text(271,txt("F6 · Guide    F7 · Lokale Ziele","F6 · Guide    F7 · Local goals") if story else txt("F6 · Guide    F7 · Hauptmission","F6 · Guide    F7 · Main story"),LICHT,14)
		var baender := b.quest.logik.gehoert.size() if b.quest and b.quest.aktiv else 0
		var zielwahl := ["Bajo",txt("Chefetage","Executive floor"),txt("Route aus","Stop route")][reise] as String
		_text(291,txt("Bänder %d/6   ·   F8 → %s","Tapes %d/6   ·   F8 → %s") % [baender,zielwahl],GOLD,14)
		var tipp := txt("3 Treffer auf Drusen → Kristalle","Hit a cluster 3 times → crystals")
		if reise>0:
			tipp = txt("Route aktiv · ","Route active · ")+("Bajo" if reise==1 else txt("Chefetage","Executive floor"))
		elif story:
			tipp = txt("Story fixiert · F7 für lokale Ziele","Story pinned · F7 for local goals")
		elif b.nebenraeume.startwahl[0].aktiv:
			tipp = txt("Nimm rechts eine Startkiste","Take one supply case on the right")
		elif baender==0:
			tipp = txt("Gold führt zum ersten Tonband","Follow gold to the first tape")
		elif b.schicht.marke == "":
			tipp = txt("Südwand → Marke für Startbonus","South wall → token for a perk")
		elif b.schicht.kristalle > 0:
			tipp = txt("Kristall → Handgriff am Pult","Crystal → operate a machine")
		_text(311,tipp,LICHT,14)
		_text(331,txt("Ab 35 min → raus oder forschen","After 35 min → exit or research"),LICHT,14)
	if Steuerung.modus == Steuerung.WELLEN and b.nebenraeume.reliquien.kerne > 0:
		draw_rect(Rect2(12,38,151,23),Color("061014e0"))
		draw_string(get_theme_default_font(),Vector2(18,54),txt("N  ·  Bosskerne × %d","N  ·  Boss cores × %d") % b.nebenraeume.reliquien.kerne,HORIZONTAL_ALIGNMENT_LEFT,144,13,GOLD)
	if b.klub and Steuerung.guide:
		var netz := b.nebenraeume.notnetz
		var y := 345
		var funk := Time.get_ticks_msec()<netz.bis
		draw_rect(Rect2(0,y,302,94 if funk else 30),Color("091b1de8"))
		var aktion := txt("Route aus","Stop route") if netz.spur==ebene else "Route"
		var text := "SOS  /  %s  %d/4" % [netz.NAMEN[ebene],netz.erledigt[ebene]]
		if netz.erledigt[ebene]<4:
			text += "     J  ·  "+aktion
		_text(y+21,text,netz.FARBEN[ebene],14)
		if funk:
			draw_multiline_string(get_theme_default_font(),Vector2(11,y+42),netz.nachricht,HORIZONTAL_ALIGNMENT_LEFT,280,14,3,LICHT)
	var quer := blick.orthogonal() * 5
	draw_colored_polygon(PackedVector2Array([MITTE + blick * 10, MITTE - blick * 6 + quer, MITTE - blick * 6 - quer]), LICHT)
	_text(210, titel, GOLD, 18)
	_text(235, hinweis, Color("f4f0dc"), 16)
