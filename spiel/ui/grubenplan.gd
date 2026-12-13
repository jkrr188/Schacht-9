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
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_J and Steuerung.guide and b.klub and not b.klub.feld.visible:
		var netz := b.nebenraeume.notnetz
		netz.spur = -1 if netz.spur==ebene or netz.erledigt[ebene]==4 else ebene
		rest = 0.0
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F6 and Steuerung.modus == Steuerung.WELLEN:
		Steuerung.guide = not Steuerung.guide
		Steuerung._speichern()
		b.hud.ansage("Guide ON" if Steuerung.guide else "Guide OFF")


func _process(delta: float) -> void:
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
	if b.regie.ausfahrt and not b.regie.endkampf and (bereich == BunkerPlan.EINGANG or Input.is_key_pressed(KEY_H)):
		titel = txt("Extraction · optional", "Extraction · optional")
		hinweis = txt("Am Terminal zweimal bestätigen", "Confirm twice at the terminal")
		ziel = b.nebenraeume.ausgang.global_position
		_weg(BunkerPlan.EINGANG)
	if ziel.is_finite():
		marken.append(ziel)
	queue_redraw()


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
		ziel = b.foerderkorb.global_position
		hinweis = txt("Nimm den Förderkorb.", "Take the lift.")
		id = BunkerPlan.KORB_HALTE[ebene]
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
	if Steuerung.modus == Steuerung.WELLEN and Steuerung.guide and (b.regie.statistik.zeit < 150 or Input.is_key_pressed(KEY_H)):
		draw_rect(Rect2(0,252,302,90), Color("091b1de8"))
		_text(271,txt("F6 · Guide aus   /   Ausfahrten %d","F6 · Hide guide   /   Escapes %d") % Steuerung.ausfahrten,LICHT,14)
		var baender := b.quest.logik.gehoert.size() if b.quest and b.quest.aktiv else 0
		_text(291,txt("42 vermisst · Tonbänder %d/6","42 missing · tapes %d/6") % baender,GOLD,14)
		var tipp := txt("3 Treffer auf Drusen → Kristalle","Hit a cluster 3 times → crystals")
		if b.nebenraeume.startwahl[0].aktiv:
			tipp = txt("Nimm rechts eine Startkiste","Take one supply case on the right")
		elif b.schicht.marke == "":
			tipp = txt("Südwand → Marke für den Lift","South wall → token for the lift")
		elif b.schicht.kristalle > 0:
			tipp = txt("Kristall → Handgriff am Pult","Crystal → operate a machine")
		_text(311,tipp,LICHT,14)
		_text(331,txt("Ab 35 min → raus oder forschen","After 35 min → exit or research"),LICHT,14)
	if Steuerung.modus == Steuerung.WELLEN and b.nebenraeume.reliquien.kerne > 0:
		draw_rect(Rect2(12,38,151,23),Color("061014e0"))
		draw_string(get_theme_default_font(),Vector2(18,54),txt("N  ·  Bosskerne × %d","N  ·  Boss cores × %d") % b.nebenraeume.reliquien.kerne,HORIZONTAL_ALIGNMENT_LEFT,144,13,GOLD)
	if b.klub and Steuerung.guide:
		var netz := b.nebenraeume.notnetz
		var y := 345 if b.regie.statistik.zeit<150 or Input.is_key_pressed(KEY_H) else 254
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
