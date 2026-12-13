extends Control
## Der gesamte Grundriss bleibt sichtbar, auch wenn Führungsziele aus sind.
const HELL := Color("e1f4ec")
const MINT := Color("60ffcc")
const GELB := Color("ffcb63")
var plan: Grubenplan
var start := Vector2.ZERO
var mass := 1.0
var etagen := []
var gross := []
var rahmen: Rect2

func _init(p: Grubenplan) -> void:
	plan = p
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 80
	set_anchors_preset(Control.PRESET_FULL_RECT)
	hide()
	for e in 3:
		var raeume := []
		var namen := {}
		for r: Dictionary in BunkerPlan.RAEUME:
			if r.etage != e or r.name in ["geheimkammer","gang_geheimkammer","pokerraum","gang_poker"]:
				continue
			raeume.append(r)
			if not r.get("gang",false) and not r.has("kammer") and (not namen.has(r.bereich) or r.rechteck.get_area() > namen[r.bereich].get_area()):
				namen[r.bereich] = r.rechteck
		etagen.append(raeume)
		gross.append(namen)

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _wort(p: Vector2, text: String, farbe: Color, h := 15, w := -1.0, mitte := false) -> void:
	var font := get_theme_default_font()
	var pos := p
	if mitte:
		pos.x -= font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,h).x/2
	draw_string_outline(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,w,h,4,Color("071316"))
	draw_string(font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,w,h,farbe)

func punkt(v: Vector3) -> Vector2:
	return start+Vector2(v.x,v.z)*mass

func _draw() -> void:
	var b := plan.b
	var e := plan.ebene
	var f := minf(size.x/1120.0,size.y/680.0)
	if f <= 0:
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("020809ac"))
	draw_set_transform((size-Vector2(1120,680)*f)*0.5,0,f*Vector2.ONE)
	draw_rect(Rect2(10,10,1100,660),Color("091618fa"))
	draw_rect(Rect2(10,10,1100,660),Color("446364"),false,1)
	var g := Leitsystem.grenze_der_etage(e)
	for r: Dictionary in etagen[e]:
		g = g.merge(r.rechteck)
	g = g.expand(Vector2(plan.ort.x,plan.ort.z)).grow(3)
	mass = minf(753/g.size.x,579/g.size.y)
	start = Vector2(411,344)-g.get_center()*mass
	rahmen = Rect2(26,46,770,600)
	for i in 19:
		draw_line(Vector2(32+i*42,48),Vector2(32+i*42,642),Color("11282b"))
	for i in 15:
		draw_line(Vector2(30,52+i*42),Vector2(792,52+i*42),Color("11282b"))
	for r: Dictionary in etagen[e]:
		var rect: Rect2 = r.rechteck
		var feld := Rect2(start+rect.position*mass,rect.size*mass)
		var ton: Color = Leitsystem.FARBEN.get(r.bereich,HELL)
		var frei: bool = b.offen.get(r.bereich,false)
		draw_rect(feld,ton.darkened(0.39 if r.bereich==plan.bereich else 0.62 if frei else 0.79))
		draw_rect(feld,ton.lightened(0.1) if frei else Color("51676b"),false,1)
	for id: int in gross[e]:
		var r: Rect2 = gross[e][id]
		var name := Leitsystem.name_von(id)
		var h := clampi(int(r.size.x*mass/(name.length()*0.66)),10,14)
		_wort(start+r.get_center()*mass+Vector2(0,4),name,HELL,h,-1,true)
	for s in b.schotte:
		if not s.offen and BunkerPlan.etage_von(s.global_position.y)==e:
			draw_rect(Rect2(punkt(s.global_position)-Vector2(3,3),Vector2(6,6)),Color("ff805f"))
	for t: Geheimtuer in b.nebenraeume.tueren:
		if BunkerPlan.etage_von(t.global_position.y)!=e:
			continue
		var id := String(t.name).trim_prefix("Siegel_")
		var pos := punkt(b.nebenraeume._ziel(id))
		draw_circle(pos,10,Color("100e1a"))
		_wort(pos+Vector2(0,5),"✓" if b.nebenraeume.offen.has(id) else "?",Color("e1aeff"),16,-1,true)
	var y := 210
	for v: Vector3 in plan.kartenziele:
		if not v.is_finite() or BunkerPlan.etage_von(v.y)!=e:
			continue
		var p := punkt(v)
		if rahmen.has_point(p):
			draw_arc(p,10,0,TAU,24,GELB,2,true)
			draw_circle(p,3,GELB)
	if b.grusel:
		for sp: Spieler in b.grusel.alle_spieler():
			if sp == b.spieler or not is_instance_valid(sp) or BunkerPlan.etage_von(sp.global_position.y)!=e:
				continue
			var p := punkt(sp.global_position)
			draw_circle(p,6,Color("79bbff"))
			_wort(p+Vector2(9,4),"+" if sp.tot else str(sp.name),HELL,12,100)
	if plan.treffpunkt.is_finite() and BunkerPlan.etage_von(plan.treffpunkt.y)==e:
		var ping := punkt(plan.treffpunkt)
		draw_arc(ping,19,0,TAU,32,Color("79bbff"),2,true)
		_wort(ping+Vector2(0,-24),plan.txt("TREFFPUNKT","RALLY"),Color("79bbff"),13,-1,true)
	var hier := punkt(plan.ort)
	var d := plan.blick
	var q := d.orthogonal()*7
	draw_circle(hier,13,Color("06181b"))
	draw_arc(hier,14,0,TAU,28,MINT,1.5,true)
	draw_colored_polygon(PackedVector2Array([hier+d*11,hier-d*7+q,hier-d*3,hier-d*7-q]),MINT)
	_wort(Vector2(34,36),"S9   /   "+plan.txt("EBENE ","LEVEL ")+str(e-3),HELL,17)
	_wort(Vector2(727,36),"N  ↑",MINT)
	draw_line(Vector2(805,32),Vector2(805,648),Color("345357"))
	_wort(Vector2(828,63),plan.txt("STANDORT","LOCATION"),MINT,13)
	_wort(Vector2(828,94),Leitsystem.name_von(plan.bereich) if plan.bereich>=0 else "S9",HELL,19,260)
	_wort(Vector2(828,145),plan.txt("MISSION","OBJECTIVE"),GELB,13)
	for s: String in [plan.titel,plan.hinweis]:
		for zeile in Zielleiste._umbrechen(s,get_theme_default_font(),15,250):
			if y > 365: break
			_wort(Vector2(828,y-32),zeile,HELL,15,254)
			y += 21
		y += 7
	if plan.kartenziel.is_finite() and BunkerPlan.etage_von(plan.kartenziel.y)!=e:
		_wort(Vector2(828,366),plan.txt("Ziel auf Ebene ","Target on level ")+str(BunkerPlan.etage_von(plan.kartenziel.y)-3),GELB)
	var namen := [plan.txt("Du · Blickrichtung","You · heading"),plan.txt("Missionsziel","Objective"),plan.txt("Geheimraum / offen","Secret room / unlocked"),plan.txt("Geschlossenes Schott","Closed bulkhead"),plan.txt("Team · gleiche Etage","Squad · same floor")]
	for i in namen.size():
		_wort(Vector2(829,414+i*31),["▲","◎","? ✓","■","●"][i],[MINT,GELB,Color("e1aeff"),Color("ff805f"),Color("79bbff")][i],16)
		_wort(Vector2(864,414+i*31),namen[i],HELL,14)
	_wort(Vector2(828,580),Steuerung.taste("sammelpunkt")+plan.txt("   Treffpunkt hier setzen/lösen","   Set/clear rally here"),Color("79bbff"),14)
	_wort(Vector2(828,607),Steuerung.taste("ziel")+plan.txt("   Ziel wechseln","   Cycle objective"),HELL,14)
	_wort(Vector2(828,634),Steuerung.taste("uebersicht")+plan.txt("   Schließen","   Close"),MINT,14)
