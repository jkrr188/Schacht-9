extends Grubenbau
## Drei voneinander unabhängige Notrufe. Jeder Anschluss hat eine lokale Aufgabe.
## Die Reihenfolge ergibt sich aus den Türen, die das Team tatsächlich öffnet.
const ORTE := [
	["kantine",70.0,40.6,Vector3.FORWARD,"Rationen sichern","Die Brotdosen sind noch warm. Im Kühlraum klopft jemand von innen."],
	["lazarett",-52.4,70.0,Vector3.FORWARD,"Blutkonserven freigeben","Die Beutel tragen das morgige Datum. Und meinen Namen."],
	["turbinenhalle",33.6,58.6,Vector3.RIGHT,"Pumpen überbrücken","Der Pegel sinkt. Unter uns liegt noch eine Station."],
	["lokschuppen",23.2,-8.4,Vector3.BACK,"Rettungslore schicken","Die Lore kommt leer zurück. Auf dem Sitz liegt eine zweite Uniform von mir."],
	["wagenhalle",-29.8,-61.6,Vector3.BACK,"Seilwinde lösen","Der Käfig ist frei. Da unten sind mehr Leute als auf der Liste."],
	["grubenwehr",15.4,-58.8,Vector3.LEFT,"Atemluft umleiten","Drei Masken für vier Mann. Jebiga. Wir wechseln uns ab."],
	["archiv",-36.4,3.6,Vector3.RIGHT,"Schichtliste übertragen","42 Namen. Jede Unterschrift sieht exakt gleich aus."],
	["funkzentrale",23.0,30.8,Vector3.FORWARD,"Störsender trennen","Die Stimme auf dem Notkanal war meine. Ich habe noch gar nicht gesendet."],
	["konferenz",-35.6,2.8,Vector3.BACK,"Abstimmung offenlegen","Sie haben über unsere Rettung abgestimmt. Alle 42 Stimmen dagegen kamen aus der Grube."],
	["bibliothek",-37.8,40.6,Vector3.RIGHT,"Tonarchiv entsperren","Die Bänder sind keine Aufnahmen. Das sind Proben für ein Gespräch."],
	["speisesaal",37.8,32.6,Vector3.LEFT,"Tischfunk abhören","Sie decken für 42 Gäste. Niemand hier oben hat einen Schatten."],
	["privatlabor",11.2,68.5,Vector3.LEFT,"Echos trennen","Das Original sitzt noch unten. Wer ist dann mit euch hochgefahren?"],
]
const NAMEN := ["LEJLA","MIRZA","VERA"]
const FARBEN := [Color("68d5bc"),Color("ffb553"),Color("ed9777")]
var punkte: Array[Kaufpunkt] = []
var status: Array[Label3D] = []
var erledigt := [0,0,0]
var spur := -1
var nachricht := ""
var bis := 0


func bauen() -> void:
	for i in ORTE.size():
		var d: Array = ORTE[i]
		_in(d[0])
		var etage := int(i/4.0)
		var n: Vector3 = d[3]
		var ort := Vector3(d[1],_y,d[2])
		var basis := Basis(Vector3.UP,atan2(n.x,n.z))
		var pos := Transform3D(basis,ort)
		var winkel := rad_to_deg(atan2(n.x,n.z))
		var farbe: Color = FARBEN[etage]
		var rahmen := [_stahl,Stoffe.warnstreifen(),Stoffe.metall(Color("91623c"),0.35)][etage] as Material
		# Ein eingelassener Sprechkasten mit Kabelkanal, Statusfenster und Hörer.
		bau.block(pos*Vector3(0,1.35,0.31),Vector3(1.42,1.95,0.24),_dunkel,false,winkel)
		bau.block(pos*Vector3(0,1.36,0.44),Vector3(1.32,1.77,0.04),rahmen,false,winkel,false)
		bau.block(pos*Vector3(0,1.38,0.48),Vector3(1.21,1.39,0.061),_dunkel,false,winkel,false)
		_leuchtkasten("SOS   /   "+NAMEN[etage],pos*Vector3(0,2.18,0.46),n,1.35,farbe,0.23)
		var anzeige := _schild("09   /   %02d"%(i+1),pos*Vector3(0.13,1.7,0.53),n,0.0015,farbe)
		anzeige.shaded = false
		status.append(anzeige)
		_rohr(pos*Vector3(-0.41,1.08,0.61),pos*Vector3(-0.41,1.72,0.61),0.04)
		for y in [1.08,1.72]:
			_rohr(pos*Vector3(-0.41,y,0.52),pos*Vector3(-0.41,y,0.71),0.095,_stahl)
		_rohr(pos*Vector3(0.49,2.25,0.26),pos*Vector3(0.49,_raum.hoehe,0.26),0.037)
		var lampe := Stoffe.leucht(farbe,1.3)
		for j in 3:
			bau.block(pos*Vector3(-0.09+0.22*j,1.29,0.54),Vector3(0.15,0.07,0.04),lampe,false,winkel,false)
		if etage == 0:
			_kristall("kristall_wand",pos*Vector3(-0.67,0.43,0.38),winkel,0.29,farbe)
		elif etage == 1:
			_req("fernschreiber",pos*Vector3(0,0,0.76),winkel,{},false,Vector3.ONE*0.58)
		else:
			for x in [-0.71,0.71]:
				bau.block(pos*Vector3(x,1.29,0.42),Vector3(0.065,2.54,0.09),rahmen,false,winkel,false)
		bau.kollision(Transform3D(basis,pos*Vector3(0,1.14,0.43)),Vector3(1.42,2.28,0.54 if etage!=1 else 1.15))
		var k := Kaufpunkt.new().einrichten("SOS · "+NAMEN[etage]+" · "+Sprache.t(d[4]),0,null,2.75)
		bunker.add_child(k)
		k.position = pos*Vector3(0,1.45,0.81)
		k.benutzt.connect(_antwort.bind(i))
		punkte.append(k)


func _antwort(sp: Spieler, i: int) -> void:
	var k := punkte[i]
	if sp.tot or sp.platz != null or not k.aktiv:
		return
	k.aktiv = false
	var etage := int(i/4.0)
	erledigt[etage] += 1
	var anzahl: int = erledigt[etage]
	status[i].text = "✓   /   09"
	status[i].modulate = Color("7dc98c")
	var lohn := "+1 ◆"
	bunker.schicht.kristall_nehmen()
	if anzahl == 2:
		bunker.klub.ruf += 2
		lohn += "   +1 ★"
	if anzahl == 4:
		if etage == 0:
			sp.gesundheit.maximum += 15
			sp.gesundheit.heilen(15)
			lohn += "   +15 HP"
		elif etage == 1:
			bunker.nebenraeume.schluessel += 1
			bunker.nebenraeume._preise()
			lohn += "   "+Sprache.t("+1 Universalschlüssel")
		else:
			bunker.konto.gutschrift(3500)
			lohn += "   +3500 P"
	if anzahl == 4 and spur == etage:
		spur = -1
	nachricht = NAMEN[etage]+"   /   "+Sprache.t(ORTE[i][5])
	bis = Time.get_ticks_msec()+8500
	Effekte.klang_bei(bunker,Kleinklang.radio() if anzahl<4 else Kleinklang.fluestern(),k.position,-6)
	bunker.hud.ansage("%s   %d/4   %s"%[NAMEN[etage],anzahl,lohn],FARBEN[etage])


func naechster(ort: Vector3, etage: int) -> int:
	var nr := -1
	var beste := INF
	for i in range(etage*4,etage*4+4):
		if not punkte[i].aktiv:
			continue
		var d := ort.distance_to(punkte[i].position)
		var gebiet: int = BunkerPlan.raum(ORTE[i][0]).bereich
		if not bunker.offen.get(gebiet,false):
			d += 1000
		if d < beste:
			nr = i
			beste = d
	return nr
