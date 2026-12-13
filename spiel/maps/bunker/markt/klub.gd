extends CanvasLayer
const Regeln := preload("res://maps/bunker/markt/handel.gd")
var griffe := preload("res://schicht/handgriffe.gd").new()
var b: Bunker
var rahmen := CenterContainer.new()
var rollen := ScrollContainer.new()
var feld := PanelContainer.new()
var liste := VBoxContainer.new()
var info := Label.new()
var los := RandomNumberGenerator.new()
var ruf := 0
var besucht := false
var seite := ""
var feilschen := 0
var angebot := 0
var hand := []
var bank := []
var stapel := []
var falsch := ""
var auftrag := -1
const ORTE := [BunkerPlan.BRECHER,BunkerPlan.STIMMLABOR,BunkerPlan.REAKTOR,BunkerPlan.TURBINE,BunkerPlan.KAUE,BunkerPlan.LAZARETT]
const STATIONEN := ["eisen","klang","glut","strom","schatten","blut"]
var stand := 0
var verdient := false
var lieferung := -1
var post: Kaufpunkt
var ziel := Vector3.INF
var ort := Vector3.ZERO
var einsatz := 0
var druckzeit := 0.0
var grenze := 0.0


func starten(welt: Bunker) -> void:
	b = welt
	griffe.einrichten(b,self)
	layer = 76
	los.randomize()
	# Das Layout richtet sich nach dem Fenster und nach der aktuellen Seite.
	# Keine additiven Offsets beim Wechsel zwischen langen und kurzen Menüs.
	add_child(rahmen)
	rahmen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rahmen.add_child(feld)
	rahmen.resized.connect(_groesse)
	rahmen.hide()
	var stil := StyleBoxFlat.new()
	stil.bg_color = Color("101316fa")
	stil.border_color = Color("b88643")
	stil.set_border_width_all(2)
	stil.set_content_margin_all(22)
	feld.add_theme_stylebox_override("panel",stil)
	feld.add_child(rollen)
	rollen.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rollen.follow_focus = true
	rollen.add_child(liste)
	liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	liste.minimum_size_changed.connect(_groesse)
	_groesse()
	liste.add_theme_constant_override("separation",7)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.modulate = Color("ffd794")
	info.add_theme_font_size_override("font_size",19)
	liste.add_child(info)
	feld.hide()
	b.spieler.verletzt.connect(_abbruch)
	b.regie.welle_beginnt.connect(_welle)
	b.regie.kill.connect(_kill)
	b.regie.partie_vorbei.connect(func(_s): zu())
	set_process(false)


func _groesse() -> void:
	var platz := get_viewport().get_visible_rect().size
	rollen.custom_minimum_size = Vector2(clampf(platz.x-80,160,650),clampf(liste.get_combined_minimum_size().y,60,maxf(60,platz.y-80)))


func _abbruch(_wert: float,_von: Vector3) -> void:
	if feld.visible:
		zu()


func zu() -> void:
	if not feld.visible:
		return
	feld.hide()
	rahmen.hide()
	set_process(false)
	seite = ""
	griffe.aktion = ""
	if not b.regie.vorbei and not b.spieler.tot:
		Steuerung.fangen()


func _physics_process(_delta: float) -> void:
	griffe.strom()


func _input(e: InputEvent) -> void:
	if feld.visible and griffe.aktion in ["eisen","glut"] and e.is_action_pressed("benutzen"):
		get_viewport().set_input_as_handled()
		griffe.druecken()
		return
	if feld.visible and (e.is_action_pressed("pause") or e.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		zu()


func _unhandled_input(e: InputEvent) -> void:
	if feld.visible and (e is InputEventMouseButton or e is InputEventKey or e is InputEventJoypadButton):
		get_viewport().set_input_as_handled()


func _knopf(text: String, aktion: Callable) -> void:
	var knopf := Button.new()
	knopf.text = text
	knopf.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	knopf.custom_minimum_size.y = 39
	knopf.add_theme_font_size_override("font_size",17)
	knopf.pressed.connect(aktion)
	liste.add_child(knopf)
	if liste.get_child_count() == 2:
		knopf.grab_focus()


func _kopf(titel: String, meldung: String) -> void:
	for kind in liste.get_children().slice(1):
		liste.remove_child(kind)
		kind.queue_free()
	info.modulate = Color("ffd794")
	info.text = "%s    /    %d P    ·    ◆ %d    ·    ★ %d\n%s" % [titel,b.konto.stand,b.schicht.kristalle,Regeln.ruf(ruf),meldung]
	rollen.scroll_vertical = 0


func betreten(sp: Spieler, wo: String) -> void:
	if feld.visible or sp.tot or sp.platz != null:
		return
	ort = sp.global_position
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	rahmen.show()
	feld.show()
	if wo == "maschine":
		seite = wo
		return
	if wo == "bajo":
		besucht = true
		Effekte.klang_bei(b,Kleinklang.knack(),ort,-6,0.65)
		menue("bajo",tr("Brate, schauen ist gratis. Alles andere kostet.") if ruf < 4 else tr("Familie zahlt weniger. Meistens."))
	else:
		menue(wo)


func menue(wo: String, meldung := "") -> void:
	seite = wo
	set_process(false)
	_kopf("KLUB 09   /   BAJO",meldung)
	match wo:
		"bajo":
			if b.schicht.kristalle<2:
				info.text += "\n"+tr("Siegel 09 · ohne Kristalle? Auftrag annehmen oder Rohrpost bestellen.")
			_knopf(tr("Tauschtisch · 2 Rohkristalle anbieten"),_tausch)
			_knopf(tr("1 Bosskern gegen 6 Rohkristalle"),_kern)
			_knopf(tr("Verbrauchsware · gegen Kristalle"),menue.bind("waren",""))
			_knopf(tr("Aufträge · einen auswählen"),menue.bind("jobs",""))
			_knopf(tr("Gerücht kaufen · 150 P"),_geruecht)
			_knopf(tr("Rohrpost · 4 Kristalle nächste Welle · 1400 P"),_bestellen)
			_knopf(tr("Hinterzimmer · ab 2 Sternen"),_hinten)
		"waren":
			if meldung == "":
				info.text += tr("Das echte Siegel trägt die 09.")
			for id: String in Zweige.DINGE:
				var d: Dictionary = Zweige.DINGE[id]
				_knopf(( "90  " if id==falsch else "09  ")+"%s    ◆ %d    ·    %s" % [tr(d.name),d.kristalle,tr(d.text)],_kaufen.bind(id))
		"jobs":
			if auftrag >= 0:
				info.text += "\n" + jobtext()
				if stand>=6:
					_knopf(tr("Abholen · 1500 P + Ruf"),_lohn)
				else:
					_knopf(tr("Auftrag aufgeben"),_aufgeben)
			else:
				for i in 3:
					var nr := (b.regie.welle+2*i)%ORTE.size()
					_knopf(_titel(nr),_annehmen.bind(nr))
		"casino":
			_kopf("KLUB 09   /   CASINO",meldung)
			if not hand.is_empty():
				_blackjack()
			elif einsatz > 0:
				_zeiger()
			else:
				_knopf(tr("Blackjack · 250 P"),_geben)
				_knopf(tr("Rot oder Schwarz · 200 P"),_farben)
				_knopf(tr("Versiegelte Kiste · 600 P"),_kiste)
				_knopf(tr("Grubendruck · 1 Kristall riskieren"),_druck)
		"hinten":
			_knopf(tr("Phasenkern · +15 % Schaden, langsamer laden · 3200 P"),_teil.bind(0))
			_knopf(tr("Flüstern · präziser, weniger Tempo · 3200 P"),_teil.bind(1))
	if wo not in ["bajo","casino"]:
		_knopf(tr("Zurück"),menue.bind("bajo",""))
	_knopf(tr("Schließen"),zu)


func _kern() -> void:
	var laden := b.nebenraeume.reliquien
	if laden.kerne < 1:
		menue("bajo",tr("Bosskern fehlt"))
		return
	laden.kerne -= 1
	for id: String in laden.angebote:
		laden._beschriften(id)
	b.schicht.kristall_nehmen(6)
	ruf += 1
	menue("bajo",tr("Abgemacht."))


func _kaufen(id: String) -> void:
	var grund := b.schicht.ding_unnoetig(id)
	if grund != "":
		menue("waren",tr(grund))
	elif b.schicht.kristall_ausgeben(Zweige.DINGE[id].kristalle):
		if id == falsch:
			falsch = ""
			b.schicht.kristall_nehmen(1)
			menue("waren",tr("Falsches Siegel. Nur ein Kristall im Paket."))
			return
		b.schicht.ding_nehmen(id)
		ruf += 1
		menue("waren",tr(Zweige.DINGE[id].name))
	else:
		menue("waren",tr("Zu wenig Rohkristalle"))


func _tausch() -> void:
	if b.schicht.kristalle < 2:
		menue("bajo",tr("Zu wenig Rohkristalle"))
		return
	if feilschen >= 2:
		menue("bajo",tr("Jebiga. Komm nächste Welle wieder."))
		return
	angebot = Regeln.angebot(Regeln.ruf(ruf),feilschen)
	_kopf("BAJO",tr("2 Kristalle gegen %d Punkte") % angebot)
	_knopf(tr("Annehmen"),_verkauf)
	_knopf(tr("Feilschen"),_handeln)
	_knopf(tr("Zurück"),menue.bind("bajo",""))


func _handeln() -> void:
	feilschen += 1
	if feilschen == 2:
		ruf = maxi(0,ruf-1)
	_tausch()


func _verkauf() -> void:
	if b.schicht.kristall_ausgeben(2):
		b.konto.gutschrift(angebot)
		ruf += 1
		feilschen = 0
	menue("bajo",tr("Abgemacht."))


func _geruecht() -> void:
	if b.konto.ausgeben(150):
		menue("bajo",tr("Im Salon hinter dem Billardtisch. Sie haben zwei Gehälter auf denselben Namen ausgezahlt."))
	else:
		menue("bajo",tr("Zu wenig Punkte"))


func _hinten() -> void:
	if Regeln.ruf(ruf) < 2:
		menue("bajo",tr("Vier Geschäfte. Dann reden wir."))
	else:
		menue("hinten",tr("Gilt für die aktuelle Waffe bis zum Ende der Schicht."))


func _teil(n: int) -> void:
	var w := b.spieler.waffe
	if w.in_kammer or w.klubteile.has(n):
		menue("hinten",tr("Nicht verfügbar"))
	elif b.konto.ausgeben(3200):
		w.klubteile.append(n)
		w._werte_neu()
		menue("hinten",tr("Abgemacht."))
	else:
		menue("hinten",tr("Zu wenig Punkte"))


func _titel(i: int) -> String:
	return [tr("6 Gegner in der Brecherhalle töten"),tr("6 Gegner im Stimmlabor töten"),tr("6 Gegner am Reaktor töten"),tr("6 Gegner an der Turbine töten"),tr("6 Gegner in der Kaue töten"),tr("6 Gegner im Lazarett töten")][i]


func jobtext() -> String:
	return tr("Lohn bei Bajo abholen") if stand >= 6 else _titel(auftrag)+" · %d/6" % stand


func gebiet() -> int:
	return BunkerPlan.HAENGEBANK if stand >= 6 else ORTE[auftrag]


func _annehmen(i: int) -> void:
	if verdient:
		menue("jobs",tr("Jebiga. Komm nächste Welle wieder."))
		return
	auftrag = i
	stand = 0
	ziel = b.anker["maschine_"+STATIONEN[i]].global_position
	zu()
	b.hud.ansage(jobtext())


func _kill(_z: Zombie,_zone: StringName) -> void:
	if auftrag >= 0 and stand < 6 and BunkerPlan.bereich_von(b.spieler.global_position) == gebiet():
		stand += 1
		if stand == 6:
			ziel = b.nebenraeume.einlass.global_position
			b.hud.ansage(jobtext())


func _aufgeben() -> void:
	auftrag = -1
	stand = 0
	ziel = Vector3.INF
	menue("jobs")


func _lohn() -> void:
	if auftrag < 0 or stand < 6:
		return
	b.konto.gutschrift(1500)
	ruf += 2
	auftrag = -1
	verdient = true
	menue("bajo",tr("Abgemacht."))


func _bestellen() -> void:
	if lieferung >= 0:
		menue("bajo",tr("Bestellung läuft bereits"))
	elif b.konto.ausgeben(1400):
		lieferung = b.regie.welle+1
		menue("bajo",tr("Nächste Welle an der Rohrpost abholen."))
	else:
		menue("bajo",tr("Zu wenig Punkte"))


func _welle(n: int) -> void:
	feilschen = 0
	verdient = false
	falsch = ""
	if Regeln.faelschung(Regeln.ruf(ruf),los.randf()):
		falsch = STATIONEN[los.randi_range(0,5)]
	if lieferung < 0 or n < lieferung or is_instance_valid(post):
		return
	var station := b.rohrpost.stationen[b.rohrpost.aktiv]
	var dist := INF
	for kandidat in b.rohrpost.stationen:
		var d := kandidat.global_position.distance_squared_to(b.spieler.global_position)
		if b.offen.has(kandidat.bereich) and d < dist:
			dist = d
			station = kandidat
	post = Kaufpunkt.new().einrichten(tr("Bajos Lieferung abholen"),0,null,3.0)
	b.add_child(post)
	post.global_position = station.to_global(Vector3(0,0.82,0.18))
	var bau := Bau.new(post)
	bau.ebene = Bunker.ebene_von(station.bereich)
	bau.block(Vector3.ZERO,Vector3(0.6,0.24,0.21),Stoffe.warnstreifen(),false)
	bau.block(Vector3.UP*0.13,Vector3(0.32,0.03,0.14),Stoffe.leucht(Color("ffbe51"),1.8),false)
	post.benutzt.connect(_abholen)
	b.hud.ansage(tr("Lieferung an der Rohrpost bereit"))


func _abholen(_sp: Spieler) -> void:
	post.aktiv = false
	post.queue_free()
	lieferung = -1
	b.schicht.kristall_nehmen(4)
	ruf += 1


func _geben() -> void:
	if not b.konto.ausgeben(250):
		menue("casino",tr("Zu wenig Punkte"))
		return
	stapel.clear()
	for i in 52:
		stapel.append(1+i%13)
	for i in range(51,0,-1):
		var j := los.randi_range(0,i)
		var k: int = stapel[i]
		stapel[i] = stapel[j]
		stapel[j] = k
	hand = [stapel.pop_back(),stapel.pop_back()]
	bank = [stapel.pop_back(),stapel.pop_back()]
	menue("casino")


func _karten(blatt: Array) -> String:
	var werte := PackedStringArray()
	for rang: int in blatt:
		werte.append(["A","2","3","4","5","6","7","8","9","10","J","Q","K"][rang-1])
	return "  ".join(werte)


func _blackjack() -> void:
	_kopf("BLACKJACK",tr("Bank %s + ?     Deine Karten %s    = %d") % [_karten([bank[0]]),_karten(hand),Regeln.wert(hand)])
	if Regeln.wert(hand)<21:
		_knopf(tr("Karte ziehen"),_ziehen)
	_knopf(tr("Halten"),_halten)


func _ziehen() -> void:
	hand.append(stapel.pop_back())
	if Regeln.wert(hand)>=21:
		_halten()
	else:
		menue("casino")


func _halten() -> void:
	while Regeln.wert(bank)<17:
		bank.append(stapel.pop_back())
	var gewinn := Regeln.auszahlung(hand,bank,250)
	b.konto.gutschrift(gewinn)
	var text := tr("Bank %d · Du %d · Auszahlung %d P") % [Regeln.wert(bank),Regeln.wert(hand),gewinn]
	hand.clear()
	menue("casino",text)


func _farben() -> void:
	_kopf("KLUB 09",tr("Farbe wählen · 200 Punkte Einsatz"))
	_knopf(tr("Rot"),_farbe.bind(0))
	_knopf(tr("Schwarz"),_farbe.bind(1))
	_knopf(tr("Zurück"),menue.bind("casino",""))


func _farbe(i: int) -> void:
	if not b.konto.ausgeben(200):
		menue("casino",tr("Zu wenig Punkte"))
		return
	var karte := los.randi_range(0,1)
	if karte == i:
		b.konto.gutschrift(400)
	menue("casino",(tr("Rot") if karte==0 else tr("Schwarz"))+" · %d P" % (400 if karte==i else 0))


func _kiste() -> void:
	if not b.konto.ausgeben(600):
		menue("casino",tr("Zu wenig Punkte"))
		return
	var n := los.randi_range(1,100)
	var fund := Regeln.kiste(n)
	b.schicht.kristall_nehmen(fund)
	menue("casino",tr("Schmuggelkiste · %d Rohkristalle") % fund)


func _druck() -> void:
	if not b.schicht.kristall_ausgeben(1):
		menue("casino",tr("Zu wenig Rohkristalle"))
		return
	einsatz = 1
	druckzeit = 0
	grenze = los.randf_range(4.7,7.2)
	menue("casino")


func _zeiger() -> void:
	_knopf(tr("Druck ablassen"),_stopp)
	set_process(true)


func _process(delta: float) -> void:
	if seite == "maschine":
		griffe.tick(delta)
		return
	druckzeit += delta
	if druckzeit >= grenze:
		einsatz = 0
		menue("casino",tr("Überdruck · Kristall verloren"))
	else:
		info.text = tr("Grubendruck %d %% · ab 65 / 90 %% gibt es 2 / 4 Kristalle") % Regeln.druck(druckzeit,6.8)


func _stopp() -> void:
	var wert := Regeln.druck(druckzeit,6.8)
	einsatz = 0
	var n := 4 if wert >= 90 else (2 if wert>=65 else 1)
	b.schicht.kristall_nehmen(n)
	menue("casino",tr("Auszahlung · %d Rohkristalle") % n)
