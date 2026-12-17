class_name Armterminal
extends Control
## Das Protokoll gehört zur Partie. Normale Ansagen können es nicht überschreiben.
const GOLD := Color("ffcb77")
const EIS := Color("83eee0")
const TEXT := Color("f4f4e9")
const HELL := Color("bbcdd0")
const GLAS := Color("101d22")
const AKTE := Color("1d3036")
const FARBEN := [Color("82ebbc"),GOLD,Color("92d7ff")]
var b: Bunker
var plan: Grubenplan
var logbuch: Array[Dictionary] = []
var wartend: Array[Dictionary] = []
var rest := 0.0
var offen := false
var seite := 0
var takt := 0.0
var aus := false
const schrift := preload("res://assets/schriften/barlow_semi_condensed_semibold.ttf")

func txt(de: String,en: String) -> String:
	return en if Sprache.englisch() else de

func starten(welt: Bunker, karte: Grubenplan) -> void:
	b = welt
	plan = karte
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	z_index = 12

func melden(titel: String,info: String,farbe := GOLD) -> void:
	var zeile := {"titel":titel,"info":info,"farbe":farbe,"zeit":uhr()}
	logbuch.push_front(zeile)
	if logbuch.size()>60: logbuch.pop_back()
	wartend.append(zeile)
	if wartend.size()==1: rest = 10.0
	queue_redraw()

func uhr() -> String:
	var s := int(b.regie.statistik.zeit)
	return "%02d:%02d" % [s/60,s%60]

func _unhandled_input(e: InputEvent) -> void:
	if offen and e is InputEventKey and e.pressed and e.keycode in [KEY_PAGEUP,KEY_PAGEDOWN]:
		seite = clampi(seite+(1 if e.keycode==KEY_PAGEDOWN else -1),0,maxi(0,logbuch.size()-2))
		queue_redraw()
		get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	if not b.nacht: return
	var weg := b.regie.vorbei or b.spieler.tot or plan.gross_offen or b.klub.feld.visible or not b.spieler.is_physics_processing() \
		or b.hud.ruhig
	var zeigen := not weg and Input.is_action_pressed("armterminal")
	if offen!=zeigen or weg!=aus:
		aus = weg
		offen = zeigen
		seite = 0
		queue_redraw()
	if aus: return
	if not offen and not wartend.is_empty():
		rest -= dt
		if rest<=0:
			wartend.pop_front()
			rest = 10 if wartend.size() else 0
	takt -= dt
	if takt<=0:
		takt = 0.2 if offen or rest>0 else 0.5
		queue_redraw()

func feld(x: float,y: float,w: float,h: float,c: Color) -> void:
	draw_rect(Rect2(x,y,w,h),c)

func zeile(s: String,x: float,y: float,w: float,px: int,c := TEXT) -> void:
	while px>14 and schrift.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w:
		px -= 1
	draw_string(schrift,Vector2(x,y),s,HORIZONTAL_ALIGNMENT_LEFT,w,px,c)

func absatz(s: String,x: float,y: float,w: float,px: int,farbe := HELL) -> void:
	var wort := ""
	for teil in s.split(" "):
		if schrift.get_string_size(wort+" "+teil,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>w and wort!="":
			zeile(wort,x,y,w,px,farbe)
			y += px+5
			wort = ""
		wort = teil if wort=="" else wort+" "+teil
	zeile(wort,x,y,w,px,farbe)

func _draw() -> void:
	if aus or not b or not b.nacht or size.x<=0: return
	var k := minf(size.x/1280.0,size.y/720.0)
	if k<=0: return
	var taste := Steuerung.taste("armterminal")
	if offen:
		feld(0,0,size.x,size.y,Color(0,0.025,0.035,0.76))
		draw_set_transform(size*0.5-Vector2(575,330)*k,0,Vector2.ONE*k)
		_akte()
		return
	var n := b.nacht
	draw_set_transform(Vector2(size.x-380*k,size.y*0.49),0,Vector2.ONE*k)
	if wartend.size():
		var e := wartend[0]
		feld(0,0,364,164,GLAS)
		feld(0,0,5,164,e.farbe)
		zeile(txt("ERHALTEN","RECEIVED")+"   /   "+e.zeit,20,25,175,16,e.farbe)
		zeile("[%s]  %s" % [taste,txt("Protokoll","Log")],222,25,130,16,HELL)
		zeile(e.titel,20,56,332,23)
		absatz(e.info,20,82,328,17)
		feld(5,160,359*clampf(rest/10,0,1),4,e.farbe)
		if n.profil>=0:
			feld(95,-36,269,36,GLAS)
			zeile(n.status(),109,-12,246,19,EIS if n.ladung<n.soll else GOLD)
	else:
		var s := "[%s]  %s" % [taste,txt("Ausrüstung","Loadout")]
		if n.profil>=0:
			s = n.status()+"    ·    ["+taste+"]"
		feld(95,0,269,36,Color(0.03,0.07,0.09,0.91))
		zeile(s,106,24,248,17,EIS if n.ladung<n.soll else GOLD)
		for i in 3:
			feld(101+i*87,35,83,3,Implantate.farbe(n.teile[i]) if i<n.teile.size() else AKTE)

func _akte() -> void:
	var sp := b.spieler
	var n := b.nacht
	var a := sp.anzug
	feld(0,0,1150,660,GLAS)
	feld(0,0,1150,4,EIS)
	zeile("S–09    /    "+txt("EINSATZAKTE","FIELD RECORD"),24,44,460,28)
	zeile("HP  %d / %d     ·     %s  %d     /     %s" % [sp.gesundheit.wert,sp.gesundheit.maximum,txt("WELLE","WAVE"),b.regie.welle,uhr()],670,43,455,22,EIS)
	zeile(txt("01    IMPLANTATE","01    IMPLANTS")+"   %d / 3" % n.teile.size(),24,87,344,20,GOLD)
	for i in 3:
		var y := 100+i*112
		var platz: String = Implantate.PLAETZE[i]
		var id := Implantate.im_platz(n.teile,platz)
		feld(24,y,366,104,AKTE)
		if id < 0:
			zeile("%s    —    %s" % [Implantate.platz_name(platz).to_upper(),txt("Frei · Der Stuhl / Tiefe Börse","Empty · The chair / Deep exchange")],40,y+54,328,18,HELL)
			continue
		var farbe := Implantate.farbe(id)
		var stufe := n.stufe_von(id)
		feld(24,y,5,104,farbe)
		zeile(Implantate.titel(id)+("  II" if stufe >= 2 else ""),40,y+29,209,21,farbe)
		zeile(n.zustand(id),253,y+28,132,16)
		absatz(Implantate.info(id,stufe),40,y+56,330,17)
	zeile(txt("02    ANZUG","02    SUIT")+"    %d / %d" % [a.belegt.size(),a.plaetze],410,87,310,20,GOLD)
	for i in a.plaetze:
		var y := 100+i*int(328.0/a.plaetze)
		feld(410,y,330,int(328.0/a.plaetze)-4,AKTE)
		if i>=a.belegt.size():
			zeile("0%d    —" % (i+1),424,y+34,250,18,HELL)
			continue
		var id := a.belegt[i]
		var daten: Array = Anzug.MODULE[id]
		var name := Sprache.t(daten[0])
		if id=="injektor" and not a.injektor_bereit: name += txt(" · leer"," · spent")
		zeile(name,424,y+22,305,18,Anzug.FARBEN[id].lerp(TEXT,0.35))
		absatz(Sprache.t(daten[2]).replace("{lampe}",Steuerung.taste("lampe")),424,y+42,303,14)
	zeile(txt("03    IN DER HAND","03    EQUIPPED"),760,87,354,20,GOLD)
	feld(760,100,366,328,AKTE)
	var w := sp.waffe
	zeile(w.anzeige_name(),775,133,336,22)
	zeile(Steuerung.herausforderungen.modultext(w.serie),775,163,336,18,EIS)
	var teile := PackedStringArray()
	for id in w.aufsaetze:
		if Aufsaetze.ALLE.has(id): teile.append(Sprache.t(Aufsaetze.ALLE[id].name))
	absatz("  ·  ".join(teile) if teile.size() else txt("Keine Aufsätze","No attachments"),775,194,336,16)
	zeile(txt("Schild","Shield")+" × %d    /    R&D %d" % [a.schild,b.nebenraeume.rang],775,296,336,19)
	zeile("%s × %d" % [txt("Kerne","Cores"),b.nebenraeume.reliquien.kerne],775,325,336,19)
	zeile(n.status(),775,357,336,19,GOLD)
	absatz(n.effekt(),775,382,336,16)
	zeile(txt("04    BELOHNUNGEN","04    REWARDS")+"    /    %d" % logbuch.size(),24,466,540,20,GOLD)
	zeile(txt("Bild ↑ ↓   ·   Blättern","PgUp / PgDn   ·   Browse"),846,466,274,17,HELL)
	if logbuch.is_empty(): zeile(txt("Hier bleiben deine Funde dieser Runde lesbar.","Run rewards appear here."),24,520,800,20)
	for i in mini(2,logbuch.size()-seite):
		var e := logbuch[seite+i]
		var y := 480+i*82
		feld(24,y,1102,76,AKTE)
		zeile(e.zeit+"    "+e.titel,40,y+43,390,21,e.farbe)
		absatz(e.info,450,y+31,652,18,TEXT)
