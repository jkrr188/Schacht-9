extends CanvasLayer
## Klub 09: Bajos Handel (Tauschtisch, Waren, Aufträge, Hinterzimmer) und das Casino, dazu die Handgriffe der
## Stationsmaschinen (schicht/handgriffe.gd) auf derselben Ebene. Die Partie läuft weiter, ein Treffer schließt das Menü.
## Aussehen: Jedes Angebot ist eine Karte „Du gibst → Du bekommst“ mit Bildern (auslage.gd, marktbilder.gd), oben die
## Börse (Punkte, Rohkristalle, Bosskerne, Ruf), unten die letzte Abrechnung.
const Regeln := preload("res://maps/bunker/markt/handel.gd")
const Auslage := preload("res://maps/bunker/markt/auslage.gd")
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
var hinten_frei := false   ## Eintritt ins Hinterzimmer bezahlt (Boerse.HINTERZIMMER, einmal je Partie)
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
## Bild je Ware (Zweige.DINGE), Farbe kommt vom Zweig
const WAREN_BILD := {"eisen": "patrone", "klang": "resonanz", "blut": "ampulle", "glut": "granate", "strom": "blitz", "schatten": "beutel"}
## Bild und Farbe der Teile im Hinterzimmer
const TEILE := [["Phasenkern", "+15 % Schaden, langsamer laden", "phasenkern", Color("b48cff")],
	["Flüstern", "präziser, weniger Tempo", "daempfer", Color("9fd0ff")]]
var stand := 0
var verdient := false
var lieferung := -1
var post: Kaufpunkt
var ziel := Vector3.INF
var ort := Vector3.ZERO
var einsatz := 0
var druckzeit := 0.0
var grenze := 0.0
var a := Auslage.new(1.0)
var schleier := ColorRect.new()
var bau := VBoxContainer.new()
var titel := Label.new()
var unter := Label.new()
var boerse := HBoxContainer.new()
var reiter := HBoxContainer.new()
var linie := ColorRect.new()
var fuss := HBoxContainer.new()
var meldung := HBoxContainer.new()
var knoepfe := HBoxContainer.new()
var spruch := ""
var fokus_titel := ""
var ergebnis := {}
var uhr: Auslage.Druckuhr


func starten(welt: Bunker) -> void:
	b = welt
	griffe.einrichten(b,self)
	layer = 76
	los.randomize()
	# Das Layout richtet sich nach dem Fenster und nach der aktuellen Seite.
	# Keine additiven Offsets beim Wechsel zwischen langen und kurzen Menüs.
	schleier.color = Color(0, 0, 0, 0.45)
	schleier.mouse_filter = Control.MOUSE_FILTER_IGNORE
	schleier.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	schleier.hide()
	add_child(schleier)
	add_child(rahmen)
	rahmen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rahmen.add_child(feld)
	rahmen.resized.connect(_groesse)
	rahmen.hide()
	feld.add_child(bau)
	var kopf := HBoxContainer.new()
	kopf.add_child(titel)
	unter.size_flags_vertical = Control.SIZE_SHRINK_END
	kopf.add_child(unter)
	var luft := Control.new()
	luft.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	kopf.add_child(luft)
	boerse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	kopf.add_child(boerse)
	bau.add_child(kopf)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bau.add_child(info)
	bau.add_child(reiter)
	linie.custom_minimum_size.y = 2
	linie.color = Color(Auslage.MESSING, 0.35)
	linie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bau.add_child(linie)
	bau.add_child(rollen)
	rollen.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rollen.follow_focus = true
	rollen.add_child(liste)
	liste.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	liste.minimum_size_changed.connect(_groesse,CONNECT_DEFERRED)
	bau.minimum_size_changed.connect(_groesse,CONNECT_DEFERRED)
	meldung.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fuss.add_child(meldung)
	fuss.add_child(knoepfe)
	bau.add_child(fuss)
	_masse()
	feld.hide()
	b.spieler.verletzt.connect(_abbruch)
	b.regie.welle_beginnt.connect(_welle)
	b.regie.kill.connect(_kill)
	b.regie.partie_vorbei.connect(func(_s): zu())
	set_process(false)


## Maße und Schriften nach der Fenstergröße (1,0 bei 1080 Zeilen).
func _masse() -> void:
	a = Auslage.new(UiStil.masstab(get_viewport()))
	var stil := Auslage.flaeche(Color("0e1113f4"), Color(Auslage.MESSING, 0.6), 2)
	stil.border_width_top = a.px(4)
	stil.border_color = Color(Auslage.MESSING, 0.8)
	stil.shadow_color = Color(0, 0, 0, 0.6)
	stil.shadow_size = a.px(40)
	stil.content_margin_left = a.px(28)
	stil.content_margin_right = a.px(28)
	stil.content_margin_top = a.px(20)
	stil.content_margin_bottom = a.px(16)
	feld.add_theme_stylebox_override("panel",stil)
	bau.add_theme_constant_override("separation",a.px(8))
	liste.add_theme_constant_override("separation",a.px(12))
	boerse.add_theme_constant_override("separation",a.px(8))
	reiter.add_theme_constant_override("separation",a.px(4))
	knoepfe.add_theme_constant_override("separation",a.px(8))
	meldung.add_theme_constant_override("separation",a.px(8))
	titel.add_theme_font_override("font",Auslage.schrift("titel"))
	titel.add_theme_font_size_override("font_size",a.px(44))
	titel.add_theme_color_override("font_color",Auslage.MESSING)
	titel.add_theme_constant_override("outline_size",0)
	unter.add_theme_font_override("font",Auslage.schrift("titel"))
	unter.add_theme_font_size_override("font_size",a.px(26))
	unter.add_theme_color_override("font_color",Color(Auslage.KNOCHEN,0.6))
	info.add_theme_font_size_override("font_size",a.px(19))


func _groesse() -> void:
	var platz := get_viewport().get_visible_rect().size
	feld.custom_minimum_size.x = minf(1080.0*a.k,platz.x-40)
	var huelle := feld.get_combined_minimum_size().y-rollen.get_combined_minimum_size().y
	rollen.custom_minimum_size = Vector2(0,clampf(liste.get_combined_minimum_size().y,40,maxf(40,platz.y-24-huelle)))


func _abbruch(_wert: float,_von: Vector3) -> void:
	if feld.visible:
		zu()


func zu() -> void:
	if not feld.visible:
		return
	feld.hide()
	rahmen.hide()
	schleier.hide()
	set_process(false)
	seite = ""
	uhr = null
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


# --- Aufbau einer Seite -------------------------------------------------------------------------

## Leert die Seite und setzt Maße, Börse und Kopf neu.
func _leeren() -> void:
	_masse()
	for kind in liste.get_children()+reiter.get_children()+knoepfe.get_children()+boerse.get_children():
		kind.get_parent().remove_child(kind)
		kind.queue_free()
	uhr = null
	rollen.scroll_vertical = 0
	reiter.hide()
	linie.show()


## Kopf einer Klub-Seite: KLUB 09 / Unterzeile, Bajos Satz, Börse, Reiter (offen = Seite des Reiters, leer = keine).
func _seite(wo: String, satz: String, offen := "", zurueck := false) -> void:
	_leeren()
	titel.text = "KLUB 09"
	unter.text = "   /  "+tr(wo).to_upper()
	info.text = ("“%s”" if Sprache.englisch() else "„%s“") % satz if satz != "" else ""
	info.add_theme_font_override("font",Auslage.schrift("hand"))
	info.add_theme_font_size_override("font_size",a.px(28))
	info.add_theme_color_override("font_color",Auslage.GOLD)
	info.modulate = Color.WHITE
	_geldbeutel(true)
	var sterne := HBoxContainer.new()
	sterne.add_theme_constant_override("separation",a.px(1))
	sterne.add_child(a.text(tr("Ruf").to_upper()+" ",15,Color(Auslage.KNOCHEN,0.5)))
	for i in 5:
		sterne.add_child(a.bild("stern" if i < Regeln.ruf(ruf) else "stern_leer",Auslage.STERN,21))
	boerse.add_child(sterne)
	if offen != "":
		reiter.show()
		for r: Array in [["Handel","waage","bajo"],["Waren","kiste","waren"],["Aufträge","schaedel","jobs"],["Hinterzimmer","tuer","hinten"]]:
			var zu_: bool = r[2] == "hinten" and not hinten_frei and b.schicht.kristalle < Boerse.HINTERZIMMER
			var k := a.reiter(r[0],r[1],r[2] == offen,zu_)
			_verbinden(k,_hinten if r[2] == "hinten" else menue.bind(r[2],"",true))
			reiter.add_child(k)
	if zurueck:
		var k := a.knopf("Zurück","zurueck",Auslage.KNOCHEN,false,17)
		_verbinden(k,menue.bind("casino" if seite == "casino" else "bajo","",true))
		knoepfe.add_child(k)
	_fuss_schliessen()


## Für die Handgriffe der Maschinen: Titel, eine Zeile, darunter Knöpfe mit _knopf.
func _kopf(name: String, zeile: String) -> void:
	_leeren()
	titel.text = name.to_upper()
	unter.text = ""
	info.text = zeile
	info.add_theme_font_override("font",Auslage.schrift())
	info.add_theme_font_size_override("font_size",a.px(19))
	info.add_theme_color_override("font_color",Color.WHITE)
	info.modulate = Color("ffd794")
	_geldbeutel(false)
	_melden("")
	linie.hide()


## Börse oben rechts: Punkte, Rohkristalle und (beim Bajo) Bosskerne.
func _geldbeutel(kerne: bool) -> void:
	boerse.add_child(a.muenze("punkte",Auslage.PUNKTE,str(b.konto.stand),Auslage.NEUTRAL,24))
	boerse.add_child(a.muenze("kristall",Auslage.KRISTALL,str(b.schicht.kristalle),Auslage.NEUTRAL,24))
	if kerne:
		var n := b.nebenraeume.reliquien.kerne if b.nebenraeume and b.nebenraeume.reliquien else 0
		boerse.add_child(a.muenze("kern",Auslage.KERN,str(n),Auslage.NEUTRAL,24))


func _knopf(text: String, aktion: Callable) -> void:
	var knopf := a.knopf(text,"",Color.WHITE,true,18)
	_verbinden(knopf,aktion)
	liste.add_child(knopf)
	if liste.get_child_count() == 1:
		knopf.grab_focus()


func _fuss_schliessen() -> void:
	knoepfe.add_child(a.taste("B" if Steuerung.pad_aktiv else "Esc"))
	var k := a.knopf("Schließen","kreuz",Auslage.KNOCHEN,false,17)
	_verbinden(k,zu)
	knoepfe.add_child(k)


func _verbinden(knopf: Button, aktion: Callable) -> void:
	knopf.pressed.connect(func() -> void: fokus_titel = String(knopf.get_meta("titel","")))
	knopf.pressed.connect(aktion)


func _gitter(spalten: int) -> GridContainer:
	var g := GridContainer.new()
	var breite := minf(1080.0*a.k,get_viewport().get_visible_rect().size.x-40)
	g.columns = clampi(floori(breite/(250.0*a.k)),1,spalten)
	g.add_theme_constant_override("h_separation",a.px(12))
	g.add_theme_constant_override("v_separation",a.px(12))
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	liste.add_child(g)
	return g


func _reihe(mitte := true) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation",a.px(12))
	if mitte:
		r.alignment = BoxContainer.ALIGNMENT_CENTER
	liste.add_child(r)
	return r


## Fokus wie vor dem Neuaufbau (gleicher Titel), sonst der erste Knopf im Inhalt.
func _fokus() -> void:
	var alle := liste.find_children("*","Button",true,false)
	for k: Button in alle+reiter.get_children():
		if fokus_titel != "" and String(k.get_meta("titel","")) == fokus_titel:
			k.grab_focus()
			return
	if not alle.is_empty():
		(alle[0] as Button).grab_focus()
	_groesse.call_deferred()


## Zeile unten: was zuletzt passiert ist. gut: 1 ✔ grün, -1 ✖ rot, 0 Hinweis. muenzen: [[motiv, farbe, text, art], …]
func _melden(text: String, gut := 1, muenzen := []) -> void:
	for kind in meldung.get_children():
		meldung.remove_child(kind)
		kind.queue_free()
	if text == "":
		return
	var farbe := Auslage.KRIEGT if gut > 0 else (Color("ff8a70") if gut < 0 else Color(Auslage.GOLD,0.85))
	if gut != 0:
		var z := a.bild("haken" if gut > 0 else "kreuz",farbe,20)
		z.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		meldung.add_child(z)
	var l := a.text(text,19,farbe)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meldung.add_child(l)
	for m: Array in muenzen:
		var c := a.muenze(m[0],m[1],m[2],m[3],18)
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		meldung.add_child(c)


func _p(n: int) -> Array:
	return ["punkte",Auslage.PUNKTE,str(n)]


func _k(n: Variant) -> Array:
	return ["kristall",Auslage.KRISTALL,str(n)]


# --- Bajo ---------------------------------------------------------------------------------------

func betreten(sp: Spieler, wo: String) -> void:
	if feld.visible or sp.tot or sp.platz != null:
		return
	ort = sp.global_position
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	rahmen.show()
	schleier.show()
	feld.show()
	fokus_titel = ""
	ergebnis = {}
	if wo == "maschine":
		seite = wo
		return
	if wo == "bajo":
		besucht = true
		Effekte.klang_bei(b,Kleinklang.knack(),ort,-6,0.65)
		spruch = tr("Brate, schauen ist gratis. Alles andere kostet.") if ruf < 4 else tr("Familie zahlt weniger. Meistens.")
	menue(wo)


func menue(wo: String, text := "", gut := true) -> void:
	seite = wo
	set_process(false)
	_melden(text,1 if gut else -1)
	match wo:
		"null":
			_nullmarkt()
		"alarm9":
			_alarm9()
		"bajo":
			_handel()
		"waren":
			_waren()
		"jobs":
			_jobs()
		"hinten":
			_hinterzimmer()
		"casino":
			_casino()
	_fokus()


func _handel() -> void:

	_seite("Bajo",spruch,"bajo")
	var illegal := a.knopf("SEKTOR 09","kern",Auslage.KERN,false,17)
	_verbinden(illegal,menue.bind("null"))
	knoepfe.add_child(illegal)
	var kr: int = b.schicht.kristalle
	var kerne := b.nebenraeume.reliquien.kerne if b.nebenraeume and b.nebenraeume.reliquien else 0
	var g := _gitter(2)
	var satt := feilschen >= 2
	var preis := Regeln.angebot(Regeln.ruf(ruf),mini(feilschen,1))
	_angebot(g,"Tauschtisch",tr("Heute nicht mehr. Komm nächste Welle wieder.") if satt else tr("Bajo kauft Rohkristalle. Feilschen hebt den Preis."),
		"waage",Auslage.MESSING,[_k(2)],[_p(preis)],kr < 2,_tausch,satt)
	_angebot(g,"Bosskern abgeben",tr("Etagenbosse lassen Kerne fallen."),"kern",Auslage.KERN,[["kern",Auslage.KERN,"1"]],[_k(6)],kerne < 1,_kern)
	_angebot(g,"Gerücht",tr("Ein Hinweis aus der Werksleitung."),"blase",Auslage.KNOCHEN,[_p(150)],[["blase",Auslage.KNOCHEN,tr("Tipp")]],
		b.konto.stand < 150,_geruecht)
	var laeuft := lieferung >= 0
	_angebot(g,"Rohrpost-Bestellung",tr("Bestellung läuft bereits") if laeuft else tr("Kommt zur nächsten Welle an die Rohrpost."),"rohrpost",
		Auslage.MESSING,[_p(_postpreis())],[_k(4)],b.konto.stand < _postpreis(),_bestellen,laeuft)
	if kr < 2 and meldung.get_child_count() == 0:
		_melden(tr("Siegel 09 · ohne Kristalle? Auftrag annehmen oder Rohrpost bestellen."),0)


func _angebot(g: GridContainer, name: String, zeile: String, motiv: String, farbe: Color, gibt: Array, kriegt: Array, knapp: bool,
		aktion: Callable, aus := false) -> void:
	var k := a.karte(name,zeile,motiv,farbe,a.tausch(gibt,kriegt,knapp),false,"",aus or knapp)
	_verbinden(k,aktion)
	g.add_child(k)


func _waren() -> void:
	_seite("Bajo",tr("Das echte Siegel trägt die 09."),"waren")
	var g := _gitter(3)
	for id: String in Zweige.DINGE:
		var d: Dictionary = Zweige.DINGE[id]
		var grund := b.schicht.ding_unnoetig(id)
		var farbe: Color = Zweige.ZWEIGE[id].farbe
		var motiv: String = WAREN_BILD.get(id,"kiste")
		var knapp: bool = b.schicht.kristalle < int(d.kristalle)
		var reihe := a.tausch([_k(d.kristalle)],[[motiv,farbe,"× 1"]],knapp,"","")
		var zeile: String = tr(grund) if grund not in ["","-"] else tr(d.text)
		var k := a.karte(d.name,zeile,motiv,farbe,reihe,false,"90" if id == falsch else "09",grund not in ["","-"] or knapp,
			Color("ff8a70") if grund not in ["","-"] else Color(Auslage.KNOCHEN,0.6))
		_verbinden(k,_kaufen.bind(id))
		g.add_child(k)


func _jobs() -> void:
	_seite("Bajo",tr("Sechs Stück. Ich zähle mit."),"jobs")
	if auftrag >= 0:
		var farbe: Color = Zweige.ZWEIGE[STATIONEN[auftrag]].farbe
		var reihe := HBoxContainer.new()
		reihe.add_theme_constant_override("separation",a.px(4))
		for i in 6:
			reihe.add_child(a.bild("schaedel",farbe if i < stand else Color(Auslage.KNOCHEN,0.22),30))
		var pfeil := a.bild("pfeil",Auslage.MESSING,26)
		reihe.add_child(pfeil)
		reihe.add_child(a.muenze("punkte",Auslage.PUNKTE,"1500",Auslage.BEKOMMEN))
		reihe.add_child(a.muenze("stern",Auslage.STERN,"+2",Auslage.BEKOMMEN))
		var k := a.karte(_titel(auftrag),tr("Lohn bei Bajo abholen") if stand >= 6 else "%d / 6" % stand,"schaedel",farbe,reihe)
		liste.add_child(k)
		var r := _reihe()
		if stand >= 6:
			var lohn := a.knopf("Abholen · 1500 P + Ruf","haken",Auslage.KRIEGT,false,21,320)
			_verbinden(lohn,_lohn)
			r.add_child(lohn)
		else:
			var weg := a.knopf("Auftrag aufgeben","kreuz",Color("ff8a70"),false,21,280)
			_verbinden(weg,_aufgeben)
			r.add_child(weg)
		return
	for i in 3:
		var nr := (b.regie.welle+2*i)%ORTE.size()
		var farbe: Color = Zweige.ZWEIGE[STATIONEN[nr]].farbe
		var reihe := a.tausch([["schaedel",farbe,"× 6"]],[_p(1500),["stern",Auslage.STERN,"+2"]],false,"Aufgabe","Lohn")
		var k := a.karte(_titel(nr),tr("Heute nicht mehr. Komm nächste Welle wieder.") if verdient else "","schaedel",farbe,reihe,false,"",verdient)
		_verbinden(k,_annehmen.bind(nr))
		liste.add_child(k)


func _hinterzimmer() -> void:
	_seite("Hinterzimmer",tr("Gilt für die aktuelle Waffe bis zum Ende der Schicht."),"hinten")
	var w := b.spieler.waffe
	var g := _gitter(2)
	for n in TEILE.size():
		var t: Array = TEILE[n]
		var drin := w.klubteile.has(n)
		var reihe := a.tausch([_p(3200)],[[t[2],t[3],"× 1"]],b.konto.stand < 3200)
		var k := a.karte(t[0],tr("Schon eingebaut") if drin else tr(t[1]),t[2],t[3],reihe,false,"",drin or w.in_kammer or b.konto.stand < 3200)
		_verbinden(k,_teil.bind(n))
		g.add_child(k)


func _kern() -> void:
	var laden := b.nebenraeume.reliquien
	if laden.kerne < 1:
		menue("bajo",tr("Bosskern fehlt"),false)
		return
	laden.kerne -= 1
	for id: String in laden.angebote:
		laden._beschriften(id)
	b.schicht.kristall_nehmen(6)
	ruf += 1
	menue("bajo",tr("Abgemacht."))
	_melden(tr("Abgemacht."),1,[["kern",Auslage.KERN,"−1",Auslage.GEBEN],["kristall",Auslage.KRISTALL,"+6",Auslage.BEKOMMEN]])


func _kaufen(id: String) -> void:
	var grund := b.schicht.ding_unnoetig(id)
	var d: Dictionary = Zweige.DINGE[id]
	if grund != "":
		menue("waren",tr(grund),false)
	elif b.schicht.kristall_ausgeben(d.kristalle):
		if id == falsch:
			falsch = ""
			b.schicht.kristall_nehmen(1)
			menue("waren",tr("Falsches Siegel. Nur ein Kristall im Paket."),false)
			return
		b.schicht.ding_nehmen(id)
		ruf += 1
		menue("waren",tr(d.name))
		_melden(tr("Abgemacht."),1,[["kristall",Auslage.KRISTALL,"−%d" % d.kristalle,Auslage.GEBEN],
			[WAREN_BILD.get(id,"kiste"),Zweige.ZWEIGE[id].farbe,tr(d.name),Auslage.BEKOMMEN]])
	else:
		menue("waren",tr("Zu wenig Rohkristalle"),false)


func _tausch() -> void:
	if b.schicht.kristalle < 2:
		menue("bajo",tr("Zu wenig Rohkristalle"),false)
		return
	if feilschen >= 2:
		menue("bajo",tr("Jebiga. Komm nächste Welle wieder."),false)
		return
	angebot = Regeln.angebot(Regeln.ruf(ruf),feilschen)
	seite = "tausch"
	_seite("Tauschtisch",tr("Zwei Steine? Ich geb dir %d. Heute.") % angebot,"bajo",true)
	var r := _reihe()
	r.add_child(_waagschale("Du gibst",Auslage.GIBT,[a.bild("kristall",Auslage.KRISTALL,64),a.bild("kristall",Auslage.KRISTALL,64)],
		tr("2 Rohkristalle"),Auslage.KNOCHEN))
	var w := a.bild("waage",Auslage.MESSING,84)
	w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(w)
	r.add_child(_waagschale("Du bekommst",Auslage.KRIEGT,[a.bild("punkte",Auslage.PUNKTE,64)],"%d P" % angebot,Auslage.PUNKTE))
	var knoepfe_ := _reihe()
	var ja := a.knopf("Annehmen","haken",Auslage.KRIEGT,false,22,260)
	_verbinden(ja,_verkauf)
	knoepfe_.add_child(ja)
	var handeln := a.knopf("Feilschen","waage",Auslage.MESSING,false,22,260)
	_verbinden(handeln,_handeln)
	knoepfe_.add_child(handeln)
	var risiko := a.text(tr("Feilschen: +125 P. Beim zweiten Mal wird Bajo sauer (−Ruf).") if feilschen == 0 else tr("Noch einmal? Bajo wird sauer: −Ruf, kein Handel bis zur nächsten Welle."),
		16,Color("ff8a70") if feilschen > 0 else Color(Auslage.KNOCHEN,0.6))
	risiko.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	risiko.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	liste.add_child(risiko)
	_fokus()


func _waagschale(name: String, farbe: Color, bilder: Array, zeile: String, zeile_farbe: Color) -> VBoxContainer:
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation",a.px(6))
	var kopf := a.text(tr(name).to_upper(),14,Color(Auslage.KNOCHEN,0.55))
	kopf.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	spalte.add_child(kopf)
	var kasten := PanelContainer.new()
	var stil := Auslage.flaeche(Color(farbe,0.09),Color(farbe,0.5),1)
	stil.set_content_margin_all(a.px(16))
	kasten.add_theme_stylebox_override("panel",stil)
	kasten.custom_minimum_size.x = a.px(230)
	var innen := VBoxContainer.new()
	innen.alignment = BoxContainer.ALIGNMENT_CENTER
	var reihe := HBoxContainer.new()
	reihe.alignment = BoxContainer.ALIGNMENT_CENTER
	for bl: Control in bilder:
		reihe.add_child(bl)
	innen.add_child(reihe)
	var z := a.text(zeile,30 if zeile_farbe == Auslage.PUNKTE else 22,zeile_farbe)
	z.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	innen.add_child(z)
	kasten.add_child(innen)
	spalte.add_child(kasten)
	return spalte


func _handeln() -> void:
	feilschen += 1
	if feilschen == 2:
		ruf = maxi(0,ruf-1)
	_tausch()


func _verkauf() -> void:
	var preis := angebot
	if b.schicht.kristall_ausgeben(2):
		b.konto.gutschrift(angebot)
		ruf += 1
		feilschen = 0
	menue("bajo",tr("Abgemacht."))
	_melden(tr("Abgemacht."),1,[["kristall",Auslage.KRISTALL,"−2",Auslage.GEBEN],["punkte",Auslage.PUNKTE,"+%d" % preis,Auslage.BEKOMMEN]])


func _geruecht() -> void:
	if b.konto.ausgeben(150):
		spruch = tr("Im Salon hinter dem Billardtisch. Sie haben zwei Gehälter auf denselben Namen ausgezahlt.")
		menue("bajo",tr("Abgemacht."))
	else:
		menue("bajo",tr("Zu wenig Punkte"),false)


func _hinten() -> void:
	if not hinten_frei and not b.schicht.kristall_ausgeben(Boerse.HINTERZIMMER):
		menue(seite if seite in ["bajo","waren","jobs"] else "bajo",tr("Hinterzimmer · einmalig %d Rohkristalle") % Boerse.HINTERZIMMER,false)
	else:
		hinten_frei = true
		menue("hinten")


func _teil(n: int) -> void:
	var w := b.spieler.waffe
	if w.in_kammer or w.klubteile.has(n):
		menue("hinten",tr("Nicht verfügbar"),false)
	elif b.konto.ausgeben(3200):
		w.klubteile.append(n)
		w._werte_neu()
		menue("hinten",tr("Abgemacht."))
	else:
		menue("hinten",tr("Zu wenig Punkte"),false)


func _titel(i: int) -> String:
	return [tr("6 Gegner in der Brecherhalle töten"),tr("6 Gegner im Stimmlabor töten"),tr("6 Gegner am Reaktor töten"),tr("6 Gegner an der Turbine töten"),tr("6 Gegner in der Kaue töten"),tr("6 Gegner im Lazarett töten")][i]


func jobtext() -> String:
	return tr("Lohn bei Bajo abholen") if stand >= 6 else _titel(auftrag)+" · %d/6" % stand


func gebiet() -> int:
	return BunkerPlan.HAENGEBANK if stand >= 6 else ORTE[auftrag]


func _annehmen(i: int) -> void:
	if verdient:
		menue("jobs",tr("Jebiga. Komm nächste Welle wieder."),false)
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
	_melden(tr("Abgemacht."),1,[["punkte",Auslage.PUNKTE,"+1500",Auslage.BEKOMMEN],["stern",Auslage.STERN,"+2",Auslage.BEKOMMEN]])


## Die Rohrpost liefert vier Kristalle zum Kurs der Wechselstube (Boerse.wechselpreis) und zählt dort mit.
func _werk() -> Boersenwerk:
	return b.nebenraeume.boerse.werk if b.nebenraeume and b.nebenraeume.boerse else null


func _postpreis() -> int:
	return Boerse.wechselpreis_fuer(_werk().gewechselt if _werk() else 0,4)


func _bestellen() -> void:
	if lieferung >= 0:
		menue("bajo",tr("Bestellung läuft bereits"),false)
	elif b.konto.ausgeben(_postpreis()):
		if _werk():
			_werk().gewechselt += 4
		lieferung = b.regie.welle+1
		menue("bajo",tr("Nächste Welle an der Rohrpost abholen."))
	else:
		menue("bajo",tr("Zu wenig Punkte"),false)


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
	var bau_ := Bau.new(post)
	bau_.ebene = Bunker.ebene_von(station.bereich)
	bau_.block(Vector3.ZERO,Vector3(0.6,0.24,0.21),Stoffe.warnstreifen(),false)
	bau_.block(Vector3.UP*0.13,Vector3(0.32,0.03,0.14),Stoffe.leucht(Color("ffbe51"),1.8),false)
	post.benutzt.connect(_abholen)
	b.hud.ansage(tr("Lieferung an der Rohrpost bereit"))


func _abholen(_sp: Spieler) -> void:
	post.aktiv = false
	post.queue_free()
	lieferung = -1
	b.schicht.kristall_nehmen(4)
	ruf += 1


# --- Casino -------------------------------------------------------------------------------------

func _casino() -> void:
	if not hand.is_empty():
		_blackjack()
		return
	if einsatz > 0:
		_zeiger()
		return
	_seite("Casino",tr("Die Bank gewinnt. Meistens."))
	var g := _gitter(4)
	var spiele := [["Blackjack",tr("Näher an 21 als die Bank"),"karte",Auslage.KNOCHEN,[_k(Boerse.BLACKJACK_EINSATZ)],[_k(2*Boerse.BLACKJACK_EINSATZ)],b.schicht.kristalle < Boerse.BLACKJACK_EINSATZ,_geben],
		["Rot oder Schwarz",tr("Eine Karte, halbe Chance"),"rad",Color("c84a35"),[_k(Boerse.FARBE_EINSATZ)],[_k(Boerse.FARBE_GEWINN)],b.schicht.kristalle < Boerse.FARBE_EINSATZ,_farben],
		["Versiegelte Kiste",tr("Meist 1, oft 2, selten 5 Rohkristalle"),"kiste",Auslage.MESSING,[_k(Boerse.KISTE_EINSATZ)],[_k("1–5")],b.schicht.kristalle < Boerse.KISTE_EINSATZ,_kiste],
		["Grubendruck",tr("Ablassen, bevor es knallt"),"druck",Auslage.KNOCHEN,[_k(1)],[_k("1–4")],b.schicht.kristalle < 1,_druck]]
	for s: Array in spiele:
		var k := a.karte(s[0],s[1],s[2],s[3],a.tausch(s[4],s[5],s[6],"",""),true,"",s[6])
		_verbinden(k,s[7])
		g.add_child(k)
	if not ergebnis.is_empty():
		_ergebnis()


## Der Tisch mit dem letzten Spiel unter den Spielen.
func _ergebnis() -> void:
	var tisch := _filz()
	var reihe := HBoxContainer.new()
	reihe.alignment = BoxContainer.ALIGNMENT_CENTER
	reihe.add_theme_constant_override("separation",a.px(22))
	tisch.add_child(reihe)
	match String(ergebnis.art):
		"blackjack":
			reihe.add_child(_blatt(tr("Bank · %d") % Regeln.wert(ergebnis.bank),ergebnis.bank,false,70))
			reihe.add_child(_blatt(tr("Du · %d") % Regeln.wert(ergebnis.hand),ergebnis.hand,false,70))
		"farbe":
			var karte := Auslage.Spielkarte.new(1,0 if ergebnis.karte == 0 else 2,a.px(70))
			reihe.add_child(karte)
			reihe.add_child(_ansage(tr("Rot") if ergebnis.karte == 0 else tr("Schwarz"),ergebnis.karte == ergebnis.wahl))
		"kiste":
			reihe.add_child(a.bild("kiste",Auslage.MESSING,70))
			for i in int(ergebnis.fund):
				reihe.add_child(a.bild("kristall",Auslage.KRISTALL,46))
		"druck":
			var u := Auslage.Druckuhr.new(a.px(170))
			u.wert = ergebnis.wert
			reihe.add_child(u)
			reihe.add_child(_ansage(tr("Überdruck") if ergebnis.platzt else "+%d" % ergebnis.n,not ergebnis.platzt))


func _ansage(text: String, gut: bool) -> Label:
	var l := a.text(text,30,Auslage.KRIEGT if gut else Color("ff8a70"))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


## Grüner Filz als Spieltisch.
func _filz() -> VBoxContainer:
	var kasten := PanelContainer.new()
	var stil := Auslage.flaeche(Color("17301f"),Color(Auslage.MESSING,0.45),2)
	stil.set_content_margin_all(a.px(14))
	stil.set_corner_radius_all(a.px(6))
	kasten.add_theme_stylebox_override("panel",stil)
	liste.add_child(kasten)
	var innen := VBoxContainer.new()
	innen.add_theme_constant_override("separation",a.px(10))
	kasten.add_child(innen)
	return innen


## Eine Hand Karten mit Überschrift; verdeckt = zweite Karte zugedeckt (Bank während des Spiels).
func _blatt(name: String, karten: Array, verdeckt: bool, breite: float) -> VBoxContainer:
	var spalte := VBoxContainer.new()
	spalte.add_theme_constant_override("separation",a.px(6))
	spalte.add_child(a.text(name.to_upper(),17,Color(Auslage.GOLD,0.9)))
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation",a.px(8))
	for i in karten.size():
		var rang: int = karten[i]
		reihe.add_child(Auslage.Spielkarte.new(0 if verdeckt and i == 1 else rang,(rang*7+i*3)%4,a.px(breite)))
	spalte.add_child(reihe)
	return spalte


func _geben() -> void:
	if not b.schicht.kristall_ausgeben(Boerse.BLACKJACK_EINSATZ):
		menue("casino",tr("Zu wenig Rohkristalle"),false)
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


func _blackjack() -> void:
	_seite("Blackjack",tr("Näher an 21 als die Bank. Über 21 ist weg."))
	var tisch := _filz()
	var reihe := HBoxContainer.new()
	reihe.add_theme_constant_override("separation",a.px(60))
	reihe.alignment = BoxContainer.ALIGNMENT_CENTER
	tisch.add_child(reihe)
	reihe.add_child(_blatt(tr("Bank · %d + ?") % Regeln.wert([bank[0]]),bank,true,84))
	reihe.add_child(_blatt(tr("Du · %d") % Regeln.wert(hand),hand,false,84))
	var r := _reihe()
	if Regeln.wert(hand)<21:
		var ziehen := a.knopf("Karte ziehen","karte",Auslage.KNOCHEN,false,22,260)
		_verbinden(ziehen,_ziehen)
		r.add_child(ziehen)
	var halten := a.knopf("Halten","haken",Auslage.KRIEGT,false,22,260)
	_verbinden(halten,_halten)
	r.add_child(halten)
	_melden(tr("Einsatz %d ◆ · Gewinn bis %d ◆") % [Boerse.BLACKJACK_EINSATZ,2*Boerse.BLACKJACK_EINSATZ],0)


func _ziehen() -> void:
	hand.append(stapel.pop_back())
	if Regeln.wert(hand)>=21:
		_halten()
	else:
		menue("casino")


func _halten() -> void:
	while Regeln.wert(bank)<17:
		bank.append(stapel.pop_back())
	var gewinn := Regeln.auszahlung(hand,bank,Boerse.BLACKJACK_EINSATZ)
	if gewinn > 0:
		b.schicht.kristall_nehmen(gewinn)
	var text := tr("Bank %d · Du %d · Auszahlung %d ◆") % [Regeln.wert(bank),Regeln.wert(hand),gewinn]
	ergebnis = {"art": "blackjack", "hand": hand.duplicate(), "bank": bank.duplicate()}
	hand.clear()
	menue("casino",text,gewinn > 0)


func _farben() -> void:
	seite = "casino"
	_seite("Rot oder Schwarz",tr("Farbe wählen · %d Rohkristalle Einsatz") % Boerse.FARBE_EINSATZ,"",true)
	var g := _gitter(2)
	for i in 2:
		var k := a.karte(["Rot","Schwarz"][i],"",["rot","schwarz"][i],[Color("e0483a"),Auslage.KNOCHEN][i],a.tausch([_k(Boerse.FARBE_EINSATZ)],[_k(Boerse.FARBE_GEWINN)],
			b.schicht.kristalle < Boerse.FARBE_EINSATZ,"",""),true)
		_verbinden(k,_farbe.bind(i))
		g.add_child(k)
	_fokus()


func _farbe(i: int) -> void:
	if not b.schicht.kristall_ausgeben(Boerse.FARBE_EINSATZ):
		menue("casino",tr("Zu wenig Rohkristalle"),false)
		return
	var karte := los.randi_range(0,1)
	if karte == i:
		b.schicht.kristall_nehmen(Boerse.FARBE_GEWINN)
	ergebnis = {"art": "farbe", "karte": karte, "wahl": i}
	menue("casino",(tr("Rot") if karte==0 else tr("Schwarz"))+" · %d ◆" % (Boerse.FARBE_GEWINN if karte==i else 0),karte == i)


func _kiste() -> void:
	if not b.schicht.kristall_ausgeben(Boerse.KISTE_EINSATZ):
		menue("casino",tr("Zu wenig Rohkristalle"),false)
		return
	var n := los.randi_range(1,100)
	var fund := Regeln.kiste(n)
	b.schicht.kristall_nehmen(fund)
	ergebnis = {"art": "kiste", "fund": fund}
	menue("casino",tr("Schmuggelkiste · %d Rohkristalle") % fund,fund > 1)


func _druck() -> void:
	if not b.schicht.kristall_ausgeben(1):
		menue("casino",tr("Zu wenig Rohkristalle"),false)
		return
	einsatz = 1
	druckzeit = 0
	grenze = los.randf_range(4.7,7.2)
	menue("casino")


func _zeiger() -> void:
	_seite("Grubendruck",tr("Ablassen, bevor es knallt. Ab 65 % gibt es 2, ab 90 % 4 Kristalle."))
	var mitte := CenterContainer.new()
	liste.add_child(mitte)
	uhr = Auslage.Druckuhr.new(a.px(360))
	mitte.add_child(uhr)
	var r := _reihe()
	var ab := a.knopf("Druck ablassen","druck",Auslage.KNOCHEN,false,24,320)
	_verbinden(ab,_stopp)
	r.add_child(ab)
	set_process(true)


func _process(delta: float) -> void:
	if seite == "maschine":
		griffe.tick(delta)
		return
	druckzeit += delta
	if druckzeit >= grenze:
		einsatz = 0
		ergebnis = {"art": "druck", "wert": Regeln.druck(druckzeit,6.8)/100.0, "platzt": true, "n": 0}
		menue("casino",tr("Überdruck · Kristall verloren"),false)
	elif uhr:
		uhr.wert = Regeln.druck(druckzeit,6.8)/100.0
		uhr.zittern = los.randf_range(-1.0,1.0)*0.06*pow(uhr.wert,3.0)
		uhr.queue_redraw()


func _stopp() -> void:
	var wert := Regeln.druck(druckzeit,6.8)
	einsatz = 0
	var n := 4 if wert >= 90 else (2 if wert>=65 else 1)
	b.schicht.kristall_nehmen(n)
	ergebnis = {"art": "druck", "wert": wert/100.0, "platzt": false, "n": n}
	menue("casino",tr("Auszahlung · %d Rohkristalle") % n)


func _nullmarkt() -> void:
	var n := b.nacht
	var satz := "Brate, three implants. After that, even the dead call you family." if Sprache.englisch() else "Brate, drei Implantate. Danach sagt sogar der Chor Familie zu dir."
	if n.guthaben>0:
		satz = "Jebiga. I buried you yesterday. 900 off." if Sprache.englisch() else "Jebiga. Ich hab dich gestern begraben. 900 Rabatt."
	if n.teile.size() == 3:
		satz = "Jebiga. They know your name now." if Sprache.englisch() else "Jebiga. Jetzt kennen sie deinen Namen."
	_seite("SEKTOR 09",satz,"",true)
	_knopf(("DEFCON 9   /   60 MIN" if not n.defcon else "DEFCON 9   /   ONLINE"),menue.bind("alarm9"))
	if ruf >= 4:
		_knopf(n.text("VIP · Universalschlüssel","VIP · Master key")+"  /  4800" if n.vip != n.runde() and b.nebenraeume.schluessel_noetig() else "VIP  /  SOLD OUT",_einkauf.bind(9))
	var lager := n.text("Schmuggel","Contraband")+"  ·  1700  /  "+n.text("Einmal je 5 Wellen","Once per 5 waves")
	_knopf(lager if n.paket != n.runde() else "SOLD OUT",_einkauf.bind(6))
	_knopf(n.text("Kopfgeld · 3 Spezialgegner","Bounty · 3 specials")+"  +3200  ·  %d/3" % n.beute,_einkauf.bind(7))
	_knopf(n.text("Archiv bergen","Recover archive")+("  +25 HP  /  " if n.direktorakte and n.zielpunkt.aktiv else "  +2000  /  ")+(n.zielraum if n.zielpunkt.aktiv else ("SOLD OUT" if n.letzte_lieferung==n.runde() else "TAB")),_einkauf.bind(8))
	for j in 6:
		var i := (j+n.runde())%6
		var tech: String = (n.EN if Sprache.englisch() else n.TECH)[i]
		var details: String = (n.EN_INFO if Sprache.englisch() else n.DE_INFO)[i]
		var preis := "✓" if i in n.teile else str(n.preis(i))
		_knopf(("%s   /   %s   ·   %s" % [tech,preis,details]),_einkauf.bind(i))


func _einkauf(i: int) -> void:
	var n := b.nacht
	if i == 9:
		var erfolg := ruf >= 4 and n.vip_kaufen()
		menue("null","+1 KEY" if erfolg else n.text("Nicht verfügbar","Unavailable"),erfolg)
	elif i == 6:
		menue("null",n.schmuggel())
	elif i == 7:
		if not n.jagd:
			n.jagd = true
			n.beute = 0
		menue("null",n.text("Kopfgeld aktiv","Bounty active"))
	elif i == 8:
		n.expedition()
		menue("null",n.zielraum if n.zielpunkt.aktiv else "SOLD OUT")
	else:
		var ok := n.kaufen(i)
		menue("null",("%d / 3" % n.teile.size()) if ok else n.text("Prüfe Punkte und freie Plätze","Check funds and free slots"),ok)


func _alarm9() -> void:
	var n := b.nacht
	_seite("DEFCON 9",n.text("Bis zur Extraction aktiv. Der Revisor jagt dich.","Active until extraction. The Auditor hunts you."),"",true)
	if n.defcon:
		_knopf("OBSIDIAN" if n.gewonnen else "ONLINE",menue.bind("null"))
	elif b.regie.statistik.zeit < 3600:
		_knopf("60 MIN  /  %02d:%02d" % [int(b.regie.statistik.zeit)/60,int(b.regie.statistik.zeit)%60],menue.bind("null"))
	else:
		_knopf(n.text("Bestätigen · Revisor rufen","Confirm · Summon Auditor"),func():
			if n.aktivieren():
				zu()
			else:
				menue("null",n.text("Erst Finale beenden","Finish the finale first"),false))
