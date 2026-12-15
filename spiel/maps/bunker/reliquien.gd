extends Grubenbau
## Lokale Bühnen. +Z zeigt immer zur Tür. Erst beim Öffnen ausgestattet.
const FUNDE := {
	"kapelle": ["Vesper IX", "wachpistole", "seelenfaden"],
	"eis": ["Null Kelvin", "pumpgun", "zeitriss"],
	"null": ["Entgleisung", "nietkanone", "singularitaet"],
	"echo": ["Sender 03:12", "maschinenpistole", "echo"],
	"exo": ["Titanenherz", "zerleger", "ueberspannung"],
	"gold": ["Erbsünde", "wespe", "kristallsaat"],
}
const PREIS := 3500
const BONUS := {
	"kapelle": "Heilung bei Kills", "eis": "Gegner einfrieren",
	"null": "Kopftreffer-Kill füllt nach", "echo": "Zeitversetztes Echo",
	"exo": "Druckwelle bei Treffern", "gold": "Bonuslohn für Kills"
}
var kerne := 0
var siege := 0
var mitte: Vector3
var achsen: Basis
var winkel: float
var leucht: Material
var angebote := {}
var sigille := {}
var los := RandomNumberGenerator.new()
var handel: Kaufpunkt
var muster: Node3D
var marktort: Vector3
var zuletzt := ""


func anzahl_siege() -> int:
	return siege


func bosskern(z: Zombie) -> void:
	if bunker.regie.vorbei or bunker.regie.welle < 5 or z.spezial not in Bosse.ETAGEN:
		return
	siege += 1
	kerne += 1
	for id: String in angebote:
		_beschriften(id)
	var info := "Relikt II an der Resonanzkammer verfügbar" if siege == 2 else "Im Geheimraum gegen ein Relikt tauschen"
	if siege==2 and bunker.hud.terminal:
		bunker.hud.terminal.melden("RELIKT II" if not Sprache.englisch() else "RELIC II",Sprache.t(info))


func _beschriften(id: String) -> void:
	var k: Kaufpunkt = angebote[id]
	var titel: String = FUNDE[id][0]
	k.text = "%s · %s" % [Sprache.t(titel), Sprache.t(BONUS[id])]
	if Steuerung.modus == Steuerung.WELLEN:
		k.text += Sprache.t(" · 1 Bosskern") if kerne > 0 else Sprache.t(" · Etagenboss ab Welle 5")


func _freigabe(sp: Spieler, id: String) -> String:
	if Steuerung.modus == Steuerung.WELLEN and kerne < 1:
		return Sprache.t("%s · Bosskern fehlt · Etagenboss ab Welle 5") % Sprache.t(FUNDE[id][0])
	return _pruefen(sp,FUNDE[id][1])


func _p(x: float, y: float, z: float) -> Vector3:
	return mitte + achsen * Vector3(x,y,z)


func _bau(x: float, y: float, z: float, groesse: Vector3, stoff: Material) -> void:
	bau.block(_p(x,y,z),groesse,stoff,false,winkel,false)


func _stueck(id: String, x: float, y: float, z: float, dreh := 0.0, s := 1.0) -> void:
	_req(id,_p(x,y,z),winkel+dreh,{},false,Vector3.ONE*s)


# Ein einziger Zeichenaufruf pro Lichtzeichnung. Der Träger steht am hinteren
# Sockelrand, damit der Umriss des Fundes aus dem Gang frei bleibt.
func _sigill(id: String) -> void:
	var stab := BoxMesh.new()
	stab.material = leucht
	var bild := MultiMesh.new()
	bild.transform_format = MultiMesh.TRANSFORM_3D
	bild.mesh = stab
	bild.instance_count = 48
	for i in bild.instance_count:
		var t := TAU*i/bild.instance_count
		var d := Vector3(sin(t),cos(t),0)
		var ort := d*0.68
		var laenge := 0.1
		var dreh := -t
		match id:
			"eis":
				laenge = 0.09+0.38*pow(maxf(0,cos(t*6)),4)
			"kapelle":
				laenge = 0.32 if i%4 == 0 else 0.065
				ort.y += 0.09
			"null":
				ort = Vector3((i%24-11.5)*0.084,0.48 if i<24 else -0.43,0)
				dreh = -0.34
				laenge = 0.26 if i%6 == 0 else 0.11
			"echo":
				ort = Vector3((i-23.5)*0.041,0.0,0)
				laenge = 0.06+absf(sin(t*3)*cos(t*7))*1.28
				dreh = 0
			"exo":
				ort *= 1.0/maxf(absf(d.x),absf(d.y))
				laenge = 0.19 if i%3 == 0 else 0.07
			"gold":
				ort *= 0.82+0.24*cos(t*4)
				laenge = 0.28 if i%6 == 0 else 0.09
		var form := Basis(Vector3.BACK,dreh).scaled_local(Vector3(0.021,laenge,0.025))
		bild.set_instance_transform(i,Transform3D(form,ort))
	var zeichen := MultiMeshInstance3D.new()
	zeichen.multimesh = bild
	zeichen.layers = bau.ebene
	zeichen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zeichen.transform = Transform3D(achsen,_p(0,1.77,-2.07))
	bau.wurzel.add_child(zeichen)
	sigille[id] = zeichen


func ausstellen(id: String, n: Vector3, farbe: Color) -> void:
	_in(id)
	mitte = _mitte()
	achsen = Basis(Vector3.UP,atan2(n.x,n.z))
	winkel = rad_to_deg(atan2(n.x,n.z))
	leucht = Stoffe.leucht(farbe,1.8)
	var boden := Stoffe.metall(Color("242b2c"),0.64)
	match id:
		"kapelle":
			boden = Stoffe.fels(Color("261e24"))
			_bau(0,0.04,0.7,Vector3(1.95,0.025,6.6),Stoffe.farbe(Color("5c1119"),0.8))
			_bau(0,1.77,-4,Vector3(0.13,2.1,0.1),leucht)
			_bau(0,1.23,-4,Vector3(1.28,0.11,0.1),leucht)
			for i in 12:
				var t := TAU*i/12
				_stueck("kerzen",2.4*sin(t),0.07,2.4*cos(t)-0.65,rad_to_deg(t))
			for s: float in [-1,1]:
				for i in 3:
					_stueck("hallenbank",s*2.7,0.04,0.35+i*1.35,180)
				_stueck("kandelaber",s*1.58,0,-2.55)
				_kristall("kristall_2",_p(3.2*s,0,-3.15),winkel,1.55,farbe)
		"eis":
			boden = Stoffe.fliesen(Color("92abb3"),0.24)
			for s: float in [-1,1]:
				for i in 3:
					if s < 0 and i == 2:
						_bau(-3.96,1.4,2.97,Vector3(0.21,1.75,1.26),_dunkel)
						for seite: float in [-1,1]:
							_bau(-3.82,1.4,2.97+seite*0.6,Vector3(0.08,1.75,0.06),leucht)
						continue
					_glasroehre(_p(3.1*s,0,-2.7+2.55*i),0.71,3.8,false)
					_kristall("kristall_1",_p(3.1*s,0.26,-2.7+2.55*i),winkel,0.67,farbe)
				# Eine leere, aufgebrochene Zelle direkt neben dem Implantat.
				_bau(1.65*s,1.85,-3.92,Vector3(0.54,3.7,0.32),_dunkel)
				for j in 4:
					_bau(1.65*s,0.45+j*0.89,-3.74,Vector3(0.64,0.09,0.11),_stahl)
				_bau(1.65*s,2.1,-3.66,Vector3(0.055,2.64,0.055),leucht)
				_bau(1.65*s,3.8,0,Vector3(0.1,0.07,7.8),leucht)
			_fleck(_p(1,0.055,1),Vector2(1.8,2.7),winkel,Color("471a17"))
		"null":
			boden = Stoffe.riffelblech(Color("48382d"))
			for i in 12:
				_bau(-1.85,0.055,i*0.68-3.8,Vector3(2.4,0.1,0.22),_dunkel)
			for x in [-2.5,-1.2]:
				_bau(x,0.13,0,Vector3(0.1,0.15,8.35),_stahl)
			_stueck("grubenlok",-2.0,0.2,-1.65,8,0.84)
			_stueck("hunt",2.7,0.05,1.3,-25)
			_stueck("rampensignal",2.9,0,-2.4)
			for i in 3:
				_stueck("stahlbogen",0,0,i*3.1-3.2,0,1.04)
		"echo":
			for x in range(-2,3):
				for y in 2:
					_schirm(_p(x*1.42,1.0+y*1.14,-4.07),n,1.28,["kamera","zahlen","testbild"][(x+2+y)%3])
			for s: float in [-1,1]:
				_stueck("rechnerschrank",3.42*s,0,-2.4,-90*s)
				_stueck("fernschreiber",3*s,0,1.1,-90*s)
				_stueck("stuhl",2*s,0,1.35,-80*s)
			_stueck("mikrofon",0,0,-2.8)
			# Aufnahmeleuchte und Tonbandspulen unter der Monitorwand.
			_leuchtkasten("REC   /   03:12",_p(0,3.67,-4.12),n,2.0,Color("ff4928"),0.26)
			for s: float in [-1,1]:
				_bau(2.42*s,0.48,-3.65,Vector3(1.67,0.91,0.6),_dunkel)
				for x: float in [-0.38,0.38]:
					var achse := Vector3.RIGHT if absf(n.x)>0.5 else Vector3.BACK
					bau.zylinder(_p(2.42*s+x,0.46,-3.31),0.32,0.09,_stahl,achse)
					bau.zylinder(_p(2.42*s+x,0.46,-3.25),0.09,0.05,leucht,achse)
		"exo":
			for s: float in [-1,1]:
				_stueck("roboterarm",2.5*s,0,-1.7,-90*s)
				_stueck("werkzeugschrank",3.68*s,0,1.8,-90*s)
				_bau(1.68*s,1.96,-2.8,Vector3(0.28,3.92,0.42),_stahl)
				_bau(1.68*s,1.96,-2.57,Vector3(0.08,3.55,0.06),leucht)
			_stueck("tankrahmen",0,0,-3,0,0.81)
			_schutzanzug(_p(0,0.47,-2.9),winkel,farbe,Color("292f33"))
			_bau(0,3.65,-2.8,Vector3(3.42,0.28,0.43),Stoffe.warnstreifen())
		"gold":
			boden = Stoffe.holz(Color("352118"))
			var gold := Stoffe.metall(farbe,0.24,0.94)
			_stueck("kronleuchter",0,3.88,0,0,0.66)
			_stueck("bueste",0,0,-3.65)
			for s: float in [-1,1]:
				_bau(3.92*s,1.95,0,Vector3(0.4,3.9,8.3),boden)
				for i in 6:
					_bau(3.68*s,1.96,i*1.35-3.4,Vector3(0.06,3.9,0.055),gold)
				_stueck("tresortuer",s*3.3,0,1.8,-90*s,0.82)
				_stueck("palette",s*2.4,0,-1.75)
				for i in 12:
					_bau(s*2.4+(i%3-1)*0.4,0.24+floori(i/3.0)*0.2,-1.75,Vector3(0.38,0.185,0.86),gold)
	_bau(0,0.012,0,Vector3(8.35,0.024,8.35),boden)
	_bau(0,0.57,-1.65,Vector3(2.2,1.14,0.9),_dunkel)
	_bau(0,0.12,-1.65,Vector3(2.26,0.16,0.98),_stahl)
	_bau(0,1.13,-1.65,Vector3(2.24,0.08,0.95),_stahl)
	_bau(0,1.18,-1.65,Vector3(1.93,0.025,0.62),leucht)
	for s: float in [-1,1]:
		_bau(s*1.04,0.63,-1.18,Vector3(0.08,0.88,0.05),_stahl)
		_bau(s*0.97,1.56,-2.07,Vector3(0.075,0.94,0.08),_stahl)
		_bau(s*0.97,2.07,-2.07,Vector3(0.11,0.09,0.11),leucht)
	_sigill(id)
	var d: Array = FUNDE[id]
	var modell := _modell(d[1],_p(0,1.66,-1.65),n,d[0])
	_leuchtkasten(Sprache.t(d[0]).to_upper(),_p(0,0.85,-1.19),n,2.04,farbe,0.3)
	_leuchtkasten(Sprache.t(Waffe.SIEGEL[d[0]]).to_upper() + Sprache.t("  /  +22 % LADEZEIT"),_p(0,0.46,-1.19),n,2.02,farbe,0.2)
	var k := Kaufpunkt.new().einrichten("",PREIS,bunker.konto,2.55)
	k.position = _p(0,1.46,-1.2)
	k.pruefung = _freigabe.bind(id)
	k.benutzt.connect(_bergen.bind(id,modell))
	bunker.add_child(k)
	angebote[id] = k
	_beschriften(id)


func _modell(id: String, p: Vector3, n: Vector3, titel := "") -> Node3D:
	var modell := Waffe.modell_bauen(Arsenal.daten(id),titel)
	var box := Bau.umriss(modell)
	var s := minf(1.7/maxf(0.01,box.size.x),0.68/maxf(0.01,box.size.y))
	modell.rotation.y = atan2(n.x,n.z)
	modell.scale = Vector3.ONE*s
	modell.position = p - modell.basis*box.get_center()
	for teil in modell.find_children("*","MeshInstance3D",true,false):
		teil.layers = bau.ebene
		teil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bunker.add_child(modell)
	return modell


func _pruefen(sp: Spieler, id: String) -> String:
	if sp.waffe.in_kammer or sp.waffe.ruht:
		return "Hände belegt"
	var alt := sp.arsenal.waffe_mit(Arsenal.daten(id))
	if alt and (alt.resonanz_stufe >= 2 or alt.in_kammer or alt.relikt != ""):
		return "Bereits ausgerüstet oder höherwertig"
	return ""


func _bergen(sp: Spieler, id: String, modell: Node3D) -> void:
	var d: Array = FUNDE[id]
	angebote[id].aktiv = false
	sigille[id].visible = false
	modell.queue_free()
	if Steuerung.modus == Steuerung.WELLEN:
		kerne -= 1
		for raum: String in angebote:
			_beschriften(raum)
	var w := sp.arsenal.geben(Arsenal.daten(d[1]),true,d[0])
	w.resonanz_setzen(d[2],1)
	var farbe: Color = Nebenraeume.KAMMERN[id][3]
	var ort: Vector3 = angebote[id].global_position
	Bossverhalten.ring(bunker,ort - Vector3.UP*0.25,farbe,1.35,0.42)
	Effekte.lichtblitz(bunker,ort,farbe,3.8,3.1,0.38)
	Effekte.klang_bei(bunker,Klang.resonanz_klang("schuss_"+d[2]),ort,-7.0,0.8)
	if bunker.hud.terminal:
		bunker.hud.terminal.melden(w.anzeige_name(),Sprache.t(BONUS[id]),farbe)
	else:
		bunker.hud.ansage(w.anzeige_name(),Resonanz.farbe_von(d[2]))
	Effekte.klang_bei(bunker,Klang.kaufen(),sp.global_position,-5)


func markt() -> void:
	_in("markt")
	los.randomize()
	marktort = _wand("w",4.4)   # die Tresortür zum Spielsaal steht jetzt im Süden der Wand
	var blau := Color("44ebda")
	_leuchtkasten("KONTRABANDE",marktort+Vector3.UP*2.7,Vector3.RIGHT,3.8,blau)
	bau.block(marktort+Vector3(0.44,0.54,0),Vector3(0.88,1.08,3.6),_dunkel)
	handel = Kaufpunkt.new()
	handel.position = marktort+Vector3(0.72,1.45,0)
	bunker.add_child(handel)
	handel.benutzt.connect(_handeln)
	_wechsel()
	var p := _wand("n",4.4)
	_leuchtkasten("PFANDHAUS",p+Vector3.UP*2.52,Vector3.BACK,2.4,GLUT)
	_req("markenschrank",p,0,{},false,Vector3.ONE*0.68)
	var tausch := Kaufpunkt.new().einrichten("2 Rohkristalle gegen 950 Punkte tauschen",0,null)
	tausch.position = p+Vector3(0,1.35,0.45)
	tausch.pruefung = _pfand
	tausch.benutzt.connect(_tauschen)
	bunker.add_child(tausch)
	var fach := _wand("w",12.9)
	_leuchtkasten("NACHTVERTRAG",fach+Vector3.UP*2.5,Vector3.RIGHT,2.6,blau)
	_req("steuerpult",fach,90,{},false,Vector3.ONE*0.71)
	var vertrag := Kaufpunkt.new().einrichten("Pakt · −15 maximale Leben für +12 % Punkte pro Kill",0,null)
	vertrag.position = fach+Vector3(0.52,1.32,0)
	vertrag.pruefung = func(sp: Spieler): return "Zu wenig Leben" if sp.gesundheit.maximum <= 35 else ""
	vertrag.benutzt.connect(_vertrag.bind(vertrag))
	bunker.add_child(vertrag)


func _vertrag(sp: Spieler,k: Kaufpunkt) -> void:
	k.aktiv = false
	sp.gesundheit.maximum -= 15
	sp.gesundheit.wert = minf(sp.gesundheit.wert,sp.gesundheit.maximum)
	bunker.regie.kill.connect(_praemie)
	bunker.hud.ansage(Sprache.t("Nachtvertrag unterschrieben"),GLUT)


func _praemie(_z: Zombie, zone: StringName) -> void:
	bunker.konto.gutschrift(roundi(Konto.wert(zone,true)*0.12))


func _pfand(_sp: Spieler) -> String:
	return "Zu wenig Rohkristalle" if bunker.schicht == null or int(bunker.schicht.kristalle) < 2 else ""


func _tauschen(_sp: Spieler) -> void:
	if bunker.schicht.kristall_ausgeben(2):
		bunker.konto.gutschrift(950)


func _wechsel(_welle := 0) -> void:
	_in("markt")
	if is_instance_valid(muster):
		muster.queue_free()
	var auswahl := Arsenal.SONDER.duplicate()
	auswahl.erase(zuletzt)
	zuletzt = auswahl[los.randi_range(0,auswahl.size()-1)]
	muster = _modell(zuletzt,marktort+Vector3(0.52,1.65,0),Vector3.RIGHT)
	var d := Arsenal.daten(zuletzt)
	handel.einrichten(Sprache.t("Schmuggelware · %s") % Sprache.t(d.name),maxi(3200,d.preis),bunker.konto)
	handel.aktiv = true
	handel.pruefung = _handelspruefung


func _handelspruefung(sp: Spieler) -> String:
	return "Bereits im Inventar" if sp.arsenal.hat(Arsenal.daten(zuletzt)) else _pruefen(sp,zuletzt)


func _handeln(sp: Spieler) -> void:
	handel.aktiv = false
	muster.queue_free()
	sp.arsenal.geben(Arsenal.daten(zuletzt))
	bunker.hud.ansage(Sprache.t("Neue Lieferung zur nächsten Welle"),GLUT)
