extends RefCounted
const DAUER := 6.0
const MUTATIONEN := ["Fremdblut · +3 Leben je Kill","Knochenpanzer · +45 Leben, −8 % Sprint","Adrenalin · +22 % Sprint","Parasit · +18 % Schaden, −2 Heilung/s","Schattenhaut · −24 % Sichtbarkeit"]
const GABEN := ["Impuls · +8 % Schaden","Motor · +9 % Sprint","Filter · −12 % Sichtbarkeit","Gewebe · +2 Heilung/s","Prisma · +15 % Kopftreffer","Hülle · +15 Leben"]
const FARBEN := [Color("ff4d31"),Color("eab337"),Color("63abff"),Color("6fe799"),Color("ecdfff"),Color("fff9e9")]
var mutationen: Array[int] = []
var stecker: Array[int] = []
var lampe := -1
var netz := false
var auswahl := []
var zeit := 0.0
var aktion := ""
var index := 0
var schlaege := 0
var gut := 0
var zuletzt := -1
var position := 0.0
var grenze := 0.0
var maschine: Stationsmaschine
var w: Waffe
var b: Bunker
var ui: CanvasLayer


static func glut(t: float) -> float:
	return pingpong(t,1.0)


func einrichten(welt: Bunker, anzeige: CanvasLayer) -> void:
	b = welt
	ui = anzeige
	for id: String in Zweige.REIHENFOLGE:
		var m: Stationsmaschine = b.anker.get("maschine_"+id)
		if not m:
			continue
		m.griff.benutzt.connect(_start.bind(m))
	b.regie.kill.connect(_kill)


func _kill(_z: Zombie,_zone: StringName) -> void:
	if 0 in mutationen and not b.spieler.tot:
		b.spieler.gesundheit.heilen(3)


func _start(sp: Spieler,m: Stationsmaschine) -> void:
	if ui.feld.visible or m.laeuft or sp.platz != null or sp.waffe.in_kammer:
		return
	maschine = m
	w = sp.waffe
	ui.betreten(sp,"maschine")
	auswahl.clear()
	for i in MUTATIONEN.size():
		if i not in mutationen:
			auswahl.append(i)
	for i in range(auswahl.size()-1,0,-1):
		var j: int = ui.los.randi_range(0,i)
		var tmp: int = auswahl[i]
		auswahl[i] = auswahl[j]
		auswahl[j] = tmp
	zeigen()


func zeigen(text := "") -> void:
	var id := maschine.zweig
	ui._kopf(Sprache.t(Zweige.ZWEIGE[id].maschine),text if text != "" else Sprache.t("1 Rohkristall · Treffer bricht ab, Einsatz bleibt"))
	match id:
		"eisen":
			ui._knopf(Sprache.t("Schmieden · Stufe %d/5 · dreimal in der Mitte treffen") % w.haertung,beginnen.bind(0))
		"klang":
			for i in 3:
				ui._knopf(Sprache.t(["Wucht · +12 % Schaden","Tempo · +12 % Feuerrate","Fokus · +20 % Kopftreffer"][i]),beginnen.bind(i))
		"blut":
			for i in 3:
				ui._knopf("−%d HP  /  "%(10*(i+1))+Sprache.t(MUTATIONEN[auswahl[i]]),beginnen.bind(i))
		"glut":
			ui._knopf(Sprache.t("Druck aufbauen · vor der Explosion ablassen"),beginnen.bind(0))
		"strom","schatten":
			for i in GABEN.size():
				var aktiv := i in stecker if id=="strom" else i==lampe
				ui._knopf(("◆  " if aktiv else "◇  ")+Sprache.t(GABEN[i]),beginnen.bind(i))
	ui._knopf(Sprache.t("Schließen"),ui.zu)


func beginnen(i: int) -> void:
	var id := maschine.zweig
	if b.schicht.kristalle < 1:
		zeigen(Sprache.t("Zu wenig Rohkristalle"))
		return
	if id=="blut" and (mutationen.size()>=2 or b.spieler.gesundheit.maximum<=30+10*(i+1)):
		zeigen(Sprache.t("Zwei Mutationen oder Lebensgrenze erreicht"))
		return
	if id=="klang" and w.resonanz=="":
		zeigen(Sprache.t("Zuerst eine Resonanz in der Kammer kaufen"))
		return
	if id=="strom" and (not b.licht.strom or (i not in stecker and stecker.size()>=mini(5,2+floori(b.regie.welle/5.0)))):
		zeigen(Sprache.t("Strom einschalten oder Stecker lösen"))
		return
	if id=="schatten" and b.schicht.marke=="":
		zeigen(Sprache.t("Zuerst am Brett eine Grubenmarke nehmen"))
		return
	aktion = id
	index = i
	zeit = 0
	position = 0.08
	grenze = ui.los.randf_range(5.6,8.0)
	schlaege = 0
	gut = 0
	zuletzt = -1
	maschine._aufglimmen(4,1,DAUER)
	ui._kopf(Sprache.t(Zweige.ZWEIGE[id].maschine),"")
	if id in ["eisen","glut"]:
		ui._knopf(Sprache.t("Schlagen" if id=="eisen" else "Druck ablassen"),druecken)
	elif id=="klang":
		ui._knopf(Sprache.t("Rad nach links"),_rad.bind(-0.07))
		ui._knopf(Sprache.t("Rad nach rechts"),_rad.bind(0.07))
	ui._knopf(Sprache.t("Abbrechen"),ui.zu)
	ui.set_process(true)


func _rad(d: float) -> void:
	position = clampf(position+d,0,1)


func druecken() -> void:
	if aktion=="glut":
		_ende()
	elif aktion=="eisen" and floori(zeit/2)!=zuletzt:
		zuletzt = floori(zeit/2)
		schlaege += 1
		if absf(glut(zeit)-0.5)<0.14:
			gut += 1
		maschine._schlag(schlaege-1)


func tick(delta: float) -> void:
	if not is_instance_valid(w) or b.spieler.waffe != w or b.spieler.global_position.distance_to(ui.ort)>1.2:
		ui.zu()
		return
	if aktion=="strom" and not b.licht.strom:
		ui.zu()
		return
	zeit += delta
	var t := zeit/DAUER
	if aktion=="klang":
		_rad(Input.get_axis("links","rechts")*delta*0.42)
		t = position
	elif aktion=="eisen":
		t = glut(zeit)
	elif aktion=="glut":
		t = zeit/7.9
	var n := clampi(roundi(t*28),0,28)
	var zeile := "━".repeat(n)+"◆"+"━".repeat(28-n)
	ui.info.modulate = Color("ffd794")
	if aktion in ["klang","eisen"] and absf(t-0.5)<(0.075 if aktion=="klang" else 0.14):
		ui.info.modulate = Color("80ffd1")
	elif aktion=="glut":
		ui.info.modulate = Color("fc5949") if t>=0.9 else (Color("ffb448") if t>=0.6 else Color("84e69d"))
	ui.info.text = Sprache.t(Zweige.ZWEIGE[aktion].maschine)+"   "+zeile+"   %d %%"%roundi(t*100)
	if aktion=="klang" or aktion=="eisen":
		ui.info.text += "\n"+Sprache.t("Ziel 50 %% · noch %.1f s") % maxf(0,DAUER-zeit)
	if zeit >= (grenze if aktion=="glut" else DAUER):
		_ende()


func _ende() -> void:
	var sp := b.spieler
	var g := sp.gesundheit
	var meldung := Sprache.t("Umbau abgeschlossen")
	if not b.schicht.kristall_ausgeben(1):
		ui.zu()
		return
	match aktion:
		"eisen":
			w.fehler = gut<2
			w.haertung = mini(5,w.haertung+gut)
			w._werte_neu()
			meldung = Sprache.t("Stufe %d/5 · %d saubere Schläge") % [w.haertung,gut]
			if w.fehler:
				meldung += Sprache.t(" · Materialfehler bis zur nächsten guten Schmiedung")
		"klang":
			if absf(position-0.5)<0.075:
				w.stimmung = index
				w._werte_neu()
			else:
				Tarnung.laerm(b.get_tree(),sp.position,45)
				meldung = Sprache.t("Fehlton · sie haben dich gehört")
		"blut":
			var art: int = auswahl[index]
			mutationen.append(art)
			g.maximum -= 10*(index+1)
			g.wert = minf(g.maximum,g.wert)
			match art:
				1:
					g.maximum += 45
					sp.sprint_faktor *= 0.92
				2: sp.sprint_faktor *= 1.22
				3:
					sp.schaden_faktor *= 1.18
					g.rate -= 2
				4: sp.sicht_faktor *= 0.76
			meldung = Sprache.t(MUTATIONEN[art])
		"strom":
			strom()
			if index in stecker:
				stecker.erase(index)
				_gabe(index,false)
			else:
				stecker.append(index)
				_gabe(index,true)
		"schatten":
			if lampe>=0:
				_gabe(lampe,false)
			lampe = index
			_gabe(index,true)
			sp.grubenlampe_nehmen()
			sp.kopflampe.licht.light_color = FARBEN[index]
		"glut":
			var anteil := zeit/7.9
			if zeit>=grenze:
				Tarnung.laerm(b.get_tree(),sp.position,50)
				Effekte.lichtblitz(b,maschine.global_position,Color.ORANGE_RED,8,7,0.42)
				sp.schaden_nehmen(30,maschine.global_position)
				meldung = Sprache.t("Überdruck · Kristall verloren")
			else:
				var preis := 300 if anteil<0.6 else (850 if anteil<0.9 else 1800)
				b.konto.gutschrift(preis)
				meldung = "+%d P"%preis
				if anteil>0.95:
					b.schicht.kristall_nehmen(2)
	ui.zu()
	b.hud.ansage(meldung)


func strom() -> void:
	if netz != b.licht.strom:
		netz = b.licht.strom
		for i in stecker:
			_gabe(i,netz)


func _gabe(i: int,an: bool) -> void:
	var sp := b.spieler
	match i:
		0: sp.schaden_faktor *= 1.08 if an else 1.0/1.08
		1: sp.sprint_faktor *= 1.09 if an else 1.0/1.09
		2: sp.sicht_faktor *= 0.88 if an else 1.0/0.88
		3: sp.gesundheit.rate += 2 if an else -2
		4: sp.kopfschuss_faktor *= 1.15 if an else 1.0/1.15
		5:
			sp.gesundheit.maximum += 15 if an else -15
			sp.gesundheit.wert = minf(sp.gesundheit.wert,sp.gesundheit.maximum)
