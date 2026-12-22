class_name Langnacht
extends Node
## Run-Zustand bleibt im Bunker. Nur die Trophäen gehen ins Profil.
## Implantate (Arten und Zahlen in Implantate): eingebaut in teile, Stufe je Nummer in stufen.
var b: Bunker
var teile: Array[int] = []
var bereit := {}
var gebraucht := false
var anker := Vector3.INF
var paket := -1
var vip := -1
var jagd := false
var beute := 0
var defcon := false
var gewonnen := false
var direktor: Zombie
var puls := 0.0
var warnung := Vector3.INF
var naechstes := 155.0
var letzte := -1
var stufe := 0
var letzte_lieferung := -1
var zielpunkt: Kaufpunkt
var zielraum := ""
var direktorakte := false
var akte_geborgen := false
var blackout := 0.0
var dunkel: Array[Dictionary] = []
var gast: Node3D
var ablauf := 0.0
var gesehen := false
var stufen := {}              ## Nummer → Stufe (1 oder 2)
var gebraucht_welle := 0      ## Lazarus II: in welcher Welle er verbraucht wurde
var akkord := 0               ## Akkordlohn: Kills seit dem letzten Lohn
var akkord_uhr := 0.0         ## … und Sekunden ohne Kill
var adrenalin_bis := -1.0
var atemlos_bis := -1.0
var _marken: Array[MeshInstance3D] = []   ## Rauten von Grubenauge und Wünschelrute
var _marken_uhr := 0.0

func text(de: String, en: String) -> String:
	return en if Sprache.englisch() else de

func starten(welt: Bunker) -> void:
	b = welt
	b.regie.kill.connect(_kill)
	b.regie.welle_beginnt.connect(_welle)
	b.spieler.verletzt.connect(_treffer)
	b.spieler.nacht = self
	zielpunkt = b.nebenraeume._punkt(Vector3.ZERO,"")
	zielpunkt.aktiv = false
	zielpunkt.benutzt.connect(_bergen)

func runde() -> int:
	return maxi(0,b.regie.welle-1)/5

func preis(i: int) -> int:
	return Implantate.preis(i,runde(),teile.size(),guthaben)

func stufe_von(i: int) -> int:
	return int(stufen.get(i,1))

func kaufen(i: int) -> bool:
	if Implantate.hindernis(teile,i) != "":
		return false
	if not b.konto.ausgeben(preis(i)):
		return false
	guthaben = 0
	teile.append(i)
	stufen[i] = 1
	if i == Implantate.LAZARUS: gebraucht = false   # frisch eingebaut: rettet wieder
	_anwenden(i,1,true)
	_farben()
	b.hud.terminal.melden(Implantate.titel(i),Implantate.info(i),Implantate.farbe(i))
	b.klub.ruf += 1
	return true

## Stufe II für Rohkristalle: der Vorteil wird stärker, die Nebenwirkung bleibt.
func nachschaerfen(i: int) -> bool:
	if i not in teile or stufe_von(i) >= Implantate.STUFEN or not b.schicht.kristall_ausgeben(Implantate.NACHSCHAERFEN):
		return false
	_anwenden(i,1,false)
	stufen[i] = 2
	_anwenden(i,2,true)
	b.hud.terminal.melden(Implantate.titel(i)+"  II",Implantate.info(i,2),Implantate.farbe(i))
	return true

## Bajo baut eins aus: Der Platz ist wieder frei, die Wirkung geht mit.
func ausbauen(i: int) -> bool:
	if i not in teile or not b.schicht.kristall_ausgeben(Implantate.AUSBAU):
		return false
	_anwenden(i,stufe_von(i),false)
	teile.erase(i)
	stufen.erase(i)
	bereit.erase(i)
	_farben()
	return true

func _farben() -> void:
	var f: Array[Color] = []
	for i in teile:
		f.append(Implantate.farbe(i))
	b.spieler.anzug.implantate = f

## Dauerhafte Wirkung eines Implantats an- (an) oder wieder abbauen. Alles Übrige fragt teile zur rechten Zeit.
func _anwenden(i: int, st: int, an: bool) -> void:
	var sp := b.spieler
	var g := sp.gesundheit
	var mal := func(feld: String, f: float) -> void: sp.set(feld,float(sp.get(feld))*(f if an else 1.0/f))
	match i:
		Implantate.BLUTREAKTOR:
			g.rate *= Implantate.BLUT_REGEN if an else 1.0/Implantate.BLUT_REGEN
		Implantate.SCHWARZES_HERZ:
			var lp: float = Implantate.wert(Implantate.HERZ_LP,st)
			g.maximum += lp if an else -lp
			if an:
				g.heilen(lp)
			else:
				g.wert = minf(g.wert,g.maximum)
		Implantate.QUANTENANKER:
			if an:
				_anker_setzen()
			else:
				anker = Vector3.INF
		Implantate.GRUBENAUGE:
			mal.call("sicht_faktor",Implantate.AUGE_SICHT)
		Implantate.ADRENALIN:
			if not an:
				_adrenalin_ende(true)
		Implantate.STAHLSEHNE:
			mal.call("nachlade_faktor",Implantate.wert(Implantate.STAHL_LADEN,st))
			mal.call("nahkampf_faktor",Implantate.wert(Implantate.STAHL_SCHLAG,st))
			mal.call("streu_faktor",Implantate.STAHL_STREU)
		Implantate.SPLITTERHAUT:
			mal.call("sprint_faktor",Implantate.SPLITTER_SPRINT)
		Implantate.WUENSCHELRUTE:
			var extra: int = Implantate.wert(Implantate.RUTE_EXTRA,st)
			sp.drusen_extra += extra if an else -extra
			mal.call("drusen_laerm",Implantate.RUTE_LAERM)

func vip_kaufen() -> bool:
	if b.klub.ruf < 4 or vip == runde() or not b.nebenraeume.schluessel_noetig() or not b.konto.ausgeben(4800):
		return false
	vip = runde()
	b.nebenraeume.schluessel_fund()
	return true

func schmuggel() -> String:
	if paket == runde() or not b.konto.ausgeben(1700):
		return text("Nicht verfügbar","Unavailable")
	paket = runde()
	var s := b.spieler
	match randi_range(0,2):
		0:
			s.gesundheit.maximum += 12
			s.gesundheit.heilen(12)
			return "+12 HP"
		1:
			s.schaden_faktor += 0.04
			return text("+4 % Grundschaden","+4% base damage")
		_:
			s.gesundheit.rate += 4
			return text("+4 LP/s Regeneration","+4 HP/s regen")

func _anker_setzen() -> void:
	var sp := b.spieler
	anker = Vector3.INF
	if sp.is_on_floor() and sp.platz == null and not b.nebenraeume._im_markt(sp.global_position):
		anker = sp.global_position

func _welle(n: int) -> void:
	if Implantate.QUANTENANKER in teile:
		_anker_setzen()
	akkord_uhr = 0.0
	if gebraucht and stufe_von(Implantate.LAZARUS) >= 2 and n - gebraucht_welle >= Implantate.LAZARUS_WIEDER:
		gebraucht = false
		b.hud.ansage("LAZARUS  /  "+text("wieder bereit","ready again"),Implantate.farbe(Implantate.LAZARUS))
	if defcon and gewonnen and n%3 == 0:
		b.regie.zu_spawnen += 6
		b.hud.ansage("DEFCON 9   /   +6")
	if n == 4:
		b.hud.ansage(text("Bajo · Implantate im Schwarzmarkt","Bajo · Implants at the black market"))

func retten() -> bool:
	if gebraucht or not teile.has(0):
		return false
	gebraucht = true
	gebraucht_welle = b.regie.welle
	var g := b.spieler.gesundheit
	var lp: float = Implantate.wert(Implantate.LAZARUS_LP,stufe_von(Implantate.LAZARUS))
	g.tot = false
	g.heilen(lp)
	b.grusel.schreck("fluestern")
	b.hud.ansage("LAZARUS  /  +%d HP" % int(lp))
	return true

func _bereit(i: int, dauer: float) -> bool:
	if i not in teile or bereit.get(i,0.0) > b.regie.statistik.zeit:
		return false
	bereit[i] = b.regie.statistik.zeit + dauer
	return true

func _treffer(_menge: float, von: Vector3) -> void:
	var sp := b.spieler
	if sp.gesundheit.tot or sp.platz != null:
		return
	if sp.gesundheit.wert < Implantate.ANKER_SCHWELLE and anker.is_finite() and not b.regie.endkampf and not b.chor.dringend() \
			and _bereit(Implantate.QUANTENANKER,Implantate.wert(Implantate.ANKER_PAUSE,stufe_von(Implantate.QUANTENANKER))):
		sp.global_position = anker
		sp.velocity = Vector3.ZERO
		sp.gesundheit.heilen(Implantate.wert(Implantate.ANKER_HEILT,stufe_von(Implantate.QUANTENANKER)))
		Tarnung.laerm(get_tree(),anker,35)
		anker = Vector3.INF
		b.hud.ansage("QUANTUM  /  RESET")
	if _bereit(Implantate.PHANTOM,Implantate.wert(Implantate.PHANTOM_PAUSE,stufe_von(Implantate.PHANTOM))):
		var zeit: float = Implantate.wert(Implantate.PHANTOM_ZEIT,stufe_von(Implantate.PHANTOM))
		sp.phantom_bis = sp.tarnung.uhr + zeit
		b.grusel.bildrauschen(0.6,0.45)
		b.hud.ansage("PHANTOM  /  %d s" % int(zeit))
	if _bereit(Implantate.CHRONOS,Implantate.CHRONOS_PAUSE):
		var weite: float = Implantate.wert(Implantate.CHRONOS_WEITE,stufe_von(Implantate.CHRONOS))
		var zeit: float = Implantate.wert(Implantate.CHRONOS_ZEIT,stufe_von(Implantate.CHRONOS))
		for z in b.regie.lebend:
			if not z.boss and z.global_position.distance_squared_to(sp.global_position)<weite*weite:
				z.zeitlupe = zeit
		Tarnung.laerm(get_tree(),sp.global_position,35)
		b.hud.ansage("CHRONOS  /  %d s" % int(zeit))
	if Implantate.ADRENALIN in teile and adrenalin_bis < 0 and sp.gesundheit.anteil() < Implantate.ADRENALIN_SCHWELLE and _bereit(Implantate.ADRENALIN,Implantate.ADRENALIN_PAUSE):
		adrenalin_bis = b.regie.statistik.zeit + float(Implantate.wert(Implantate.ADRENALIN_ZEIT,stufe_von(Implantate.ADRENALIN)))
		sp.sprint_faktor *= Implantate.ADRENALIN_SPRINT
		sp.nachlade_faktor *= Implantate.ADRENALIN_LADEN
		Effekte.lichtblitz(b,sp.global_position+Vector3.UP,Implantate.farbe(Implantate.ADRENALIN),3,4,0.3)
		b.hud.ansage("ADRENALIN  /  %d s" % int(Implantate.wert(Implantate.ADRENALIN_ZEIT,stufe_von(Implantate.ADRENALIN))),Implantate.farbe(Implantate.ADRENALIN))
	if Implantate.SPLITTERHAUT in teile:
		var schaden: float = Implantate.wert(Implantate.SPLITTER_SCHADEN,stufe_von(Implantate.SPLITTERHAUT))
		var naechster: Zombie = null
		var best := Implantate.SPLITTER_WEITE*Implantate.SPLITTER_WEITE
		for z in b.regie.lebend:
			if not is_instance_valid(z) or z.ist_tot():
				continue
			var d := z.global_position.distance_squared_to(von if von.is_finite() and von != Vector3.ZERO else sp.global_position)
			if d < best:
				best = d
				naechster = z
		if naechster:
			var mitte := naechster.global_position+Vector3.UP*1.2
			Wirkung._funken(b,mitte,Implantate.farbe(Implantate.SPLITTERHAUT),12)
			naechster.treffer(schaden,&"koerper",mitte,sp.global_position.direction_to(mitte))


## Adrenalin lässt nach: kurz außer Atem (sofort = beim Ausbauen, ohne Atemnot).
func _adrenalin_ende(sofort := false) -> void:
	var sp := b.spieler
	if adrenalin_bis >= 0:
		adrenalin_bis = -1.0
		sp.sprint_faktor /= Implantate.ADRENALIN_SPRINT
		sp.nachlade_faktor /= Implantate.ADRENALIN_LADEN
		if not sofort:
			atemlos_bis = b.regie.statistik.zeit + Implantate.ATEMLOS_ZEIT
			sp.sprint_faktor *= Implantate.ATEMLOS_SPRINT
			return
	if atemlos_bis >= 0:
		atemlos_bis = -1.0
		sp.sprint_faktor /= Implantate.ATEMLOS_SPRINT


## Grubenauge und Wünschelrute: Rauten über Gegnern bzw. Drusen, durch die Wände sichtbar.
func _marken_zeigen(dt: float) -> void:
	var auge := Implantate.GRUBENAUGE in teile
	var rute := Implantate.WUENSCHELRUTE in teile
	if not auge and not rute:
		for m in _marken:
			m.visible = false
		return
	_marken_uhr += dt
	var sp := b.spieler
	var p := sp.global_position
	var ziele: Array = []
	if auge:
		var weite: float = Implantate.wert(Implantate.AUGE_WEITE,stufe_von(Implantate.GRUBENAUGE))
		var liste: Array = []
		for z in b.regie.lebend:
			if is_instance_valid(z) and not z.ist_tot():
				var d := z.global_position.distance_squared_to(p)
				if d < weite*weite:
					liste.append([d,z.global_position+Vector3.UP*(2.1*z.groesse),Implantate.farbe(Implantate.GRUBENAUGE)])
		liste.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
		ziele.append_array(liste.slice(0,Implantate.AUGE_MARKEN))
	if rute:
		var weite: float = Implantate.wert(Implantate.RUTE_WEITE,stufe_von(Implantate.WUENSCHELRUTE))
		var liste: Array = []
		for d: Node in get_tree().get_nodes_in_group(Druse.GRUPPE):
			var druse := d as Druse
			if druse and not druse.kaputt and druse.is_inside_tree():
				var abstand := druse.mitte().distance_squared_to(p)
				if abstand < weite*weite:
					liste.append([abstand,druse.mitte()+Vector3.UP*0.9,Implantate.farbe(Implantate.WUENSCHELRUTE)])
		liste.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
		ziele.append_array(liste.slice(0,Implantate.RUTE_MARKEN))
	while _marken.size() < ziele.size():
		var raute := MeshInstance3D.new()
		var prisma := PrismMesh.new()
		prisma.size = Vector3(0.22,0.22,0.03)
		raute.mesh = prisma
		raute.rotation_degrees.x = 180.0
		raute.layers = Zombie.EBENE_ZOMBIE
		raute.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		raute.top_level = true
		add_child(raute)
		_marken.append(raute)
	for i in _marken.size():
		var m := _marken[i]
		m.visible = i < ziele.size()
		if not m.visible:
			continue
		var farbe: Color = ziele[i][2]
		if m.get_meta("farbe",Color.BLACK) != farbe:
			m.set_meta("farbe",farbe)
			m.material_override = Schulterdrohne._hell(Color(farbe,0.85),true)
		m.global_position = ziele[i][1] + Vector3.UP*sin(_marken_uhr*4.0+i)*0.05
		m.rotation.y = _marken_uhr*2.0


func _kill(z: Zombie, _zone: StringName) -> void:
	if is_instance_valid(signal43) and z==signal43 and not gefunden:
		gefunden = true
		guthaben = 900
		b.hud.terminal.melden("043   /   −900",text("Deine Uhr. Todeszeit 06:00. Noch vier Stunden. −900 auf das nächste Implantat bei Bajo.","Your watch. Death at 06:00. Four hours from now. Save 900 on your next implant at Bajo."))
		Bossverhalten.ring(b,z.global_position,Color("79f6dc"),2.4,0.6)
	if not b.spieler.tot: aufladen()
	if Implantate.BLUTREAKTOR in teile and not b.spieler.tot:
		b.spieler.gesundheit.heilen(Implantate.wert(Implantate.BLUT_LP,stufe_von(Implantate.BLUTREAKTOR)))
	akkord_uhr = 0.0
	if Implantate.AKKORDLOHN in teile and not b.spieler.tot:
		akkord += 1
		if akkord >= int(Implantate.wert(Implantate.AKKORD_KILLS,stufe_von(Implantate.AKKORDLOHN))):
			akkord = 0
			b.schicht.kristall_nehmen(1)
			b.hud.ansage(text("AKKORDLOHN  /  +1 Rohkristall","PIECEWORK  /  +1 raw crystal"),Implantate.farbe(Implantate.AKKORDLOHN))
	if jagd and not z.spezial.is_empty():
		beute += 1
		b.hud.ansage("BAJO  /  %d / 3" % beute)
		if beute >= 3:
			jagd = false
			b.klub.ruf += 2
			b.konto.gutschrift(3200)
			b.hud.ansage("BAJO  /  +3200")
	if defcon and not gewonnen and z == direktor:
		gewonnen = true
		warnung = Vector3.INF
		b.konto.gutschrift(12000)
		Steuerung.herausforderungen.siegel9 = true
		Steuerung._bestwerte_offen = true
		b.hud.terminal.melden("OBSIDIAN   /   +12 000",text("Dauerhafter Meisterlack im Editor. Archivinhalte im Privatlabor bergen.","Permanent finish in the editor. Recover the file in the private lab."))
		if not zielpunkt.aktiv:
			expedition()

func aktivieren() -> bool:
	var r := b.regie
	if defcon or r.statistik.zeit < 3600 or r.endkampf or b.chor.dringend() or r.vorbei:
		return false
	defcon = true
	b.hud.ansage(text("DEFCON 9 · Markt verlassen · Abstand zum roten Kreis!","DEFCON 9 · Leave market · Avoid red circles!"))
	return true

func _chef(dt: float) -> void:
	if not is_instance_valid(direktor):
		if not b.regie.laeuft or b.regie._boss_in >= 0 or (is_instance_valid(b.regie.boss) and not b.regie.boss.ist_tot()):
			return
		if not b.regie.boss_rufen("gastgeber"):
			return
		direktor = b.regie.boss
		direktor.max_leben *= 1.4
		direktor.leben = direktor.max_leben
		var kranz := MeshInstance3D.new()
		var form := TorusMesh.new()
		form.inner_radius = 0.43
		form.outer_radius = 0.48
		form.rings = 24
		form.ring_segments = 5
		kranz.mesh = form
		kranz.layers = Zombie.EBENE_ZOMBIE
		kranz.material_override = Stoffe.leucht(Color("ff4a24"),2.1)
		kranz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		direktor.add_child(kranz)
		kranz.position = Vector3(0,1.56*direktor.groesse,-0.26)
		kranz.rotation.x = PI/2
		if b.hud.bossbalken:
			b.hud.bossbalken.zeigen_frei(direktor,text("Der Revisor","The Auditor"),"DEFCON 9",text("Raus aus dem roten Kreis","Leave the red circle"),Color("ff6636"),[0.5])
		puls = 6
		b.hud.ansage(text("DER REVISOR · Roten Kreis verlassen","THE AUDITOR · Leave the red circle"))
	puls -= dt
	if puls > 0:
		return
	var sp := b.spieler
	if not warnung.is_finite():
		warnung = sp.global_position
		Bossverhalten.ring(b,warnung,Color("ff3920"),3.0,2.4)
		Effekte.klang_bei(b,Klang.schott_ende(),warnung,-6,0.65)
		puls = 2.4
	else:
		if sp.global_position.distance_to(warnung)<3:
			sp.schaden_nehmen(18,warnung)
		Effekte.lichtblitz(b,warnung+Vector3.UP,Color("ff3825"),4,6,0.35)
		warnung = Vector3.INF
		puls = 4 if direktor.leben < direktor.max_leben*0.5 else 8

func _physics_process(dt: float) -> void:
	if b.regie.vorbei:
		return
	var sp := b.spieler
	var zeit: float = b.regie.statistik.zeit
	if int(zeit)!=uhrzeit:
		uhrzeit = int(zeit)
		sp.anzug.uhr = b.hud.terminal.uhr()
	sp.anzug.puls_voll = ladung>=soll
	_marken_zeigen(dt)
	if adrenalin_bis >= 0 and zeit >= adrenalin_bis or atemlos_bis >= 0 and zeit >= atemlos_bis:
		_adrenalin_ende()
	if Implantate.AKKORDLOHN in teile and b.regie.laeuft and not b.regie.lebend.is_empty() and not sp.tot and sp.platz == null \
			and not b.nebenraeume._im_markt(sp.global_position):
		akkord_uhr += dt
		if akkord_uhr >= Implantate.AKKORD_FRIST:
			akkord_uhr = 0.0
			sp.gesundheit.wert = maxf(minf(sp.gesundheit.wert,1.0),sp.gesundheit.wert-Implantate.AKKORD_STRAFE)
			b.hud.ansage(text("AKKORDLOHN  /  Zu langsam · −6 LP","PIECEWORK  /  Too slow · −6 HP"),Color("ff8a70"))
	if blackout > 0:
		blackout -= dt
		if blackout <= 0:
			for e in dunkel:
				e.aus = false
				if b.licht.strom and not e.get("kaputt",false): b.licht._setze(e,1.0)
			dunkel.clear()
	if is_instance_valid(gast):
		ablauf -= dt
		var blick := -sp.kamera.global_basis.z.dot(sp.kamera.global_position.direction_to(gast.global_position+Vector3.UP))
		if ablauf <= 0 or (gesehen and blick<0.6):
			gast.queue_free()
		elif blick > 0.87:
			gesehen = true
	if b.regie.endkampf or b.chor.dringend() or sp.platz != null or b.nebenraeume._im_markt(sp.global_position):
		warnung = Vector3.INF
		return
	if defcon and not gewonnen:
		_chef(dt)
	if gebraucht and Grubengrusel.an and zeit >= bereit.get(10,0.0):
		bereit[10] = zeit+randf_range(105,185)
		b.grusel.schreck("fluestern")
	if zeit >= 2700 and stufe == 0:
		stufe = 1
		b.hud.ansage(text("45 MIN · Der Chor mutiert","45 MIN · The choir mutates"))
	if zeit >= 3600 and stufe == 1:
		stufe = 2
		b.hud.ansage(text("60 MIN · DEFCON 9 bei Bajo verfügbar","60 MIN · DEFCON 9 at Bajo"))
	if zeit >= 5400 and stufe == 2:
		stufe = 3
		b.hud.ansage(text("90 MIN · Instabilität · Doppelter Echo-Lohn","90 MIN · Instability · Double echo pay"))
	if Grubengrusel.an and zeit >= naechstes and b.regie.laeuft:
		naechstes = zeit + randf_range(140,220) - teile.size()*15 - stufe*12
		letzte = (letzte + randi_range(1,5))%6 if letzte >= 0 else randi_range(0,5)
		spuk(letzte)

func spuk(i: int) -> void:
	var sp := b.spieler
	var p := sp.global_position
	match i:
		0:
			if not b.licht.strom or blackout > 0:
				b.grusel.schreck("atem")
				return
			for e in b.licht._netz:
				if is_instance_valid(e.licht) and not e.get("aus",false) and not e.get("kaputt",false) and BunkerPlan.etage_von(e.licht.global_position.y)==BunkerPlan.etage_von(p.y):
					e.aus = true
					b.licht._setze(e,0)
					dunkel.append(e)
			blackout = 9
			b.hud.ansage("BLACKOUT  /  9 s")
		1,3:
			_gestalt(i == 3)
		2:
			b.hud.ansage("RADIO 09  /  Help me. I'm right behind you.")
			b.grusel.schreck("fluestern")
			Tarnung.laerm(get_tree(),p,28)
		4:
			var bereich := BunkerPlan.bereich_von(p)
			for s in b.schotte:
				if not s.offen or s.not_zu or bereich not in [s.von,s.nach] or s.global_position.distance_to(p)>14:
					continue
				var w := s.get_node_or_null("Wetterwache") as Wetterwache
				if w and not w._belegt():
					s.notschliessen(7.0)
					Effekte.lichtblitz(b,s.global_position+Vector3.UP*2,Color("ff1c0c"),5,6,1.2)
					b.hud.ansage(text("Quarantäne · Schott gesperrt · 7 s","Quarantine · Bulkhead locked · 7 s"))
					return
			if b.grusel.ereignis_schicken("grubengas",sp):
				b.hud.ansage(text("Gasleck · Abstand halten","Gas leak · Keep clear"))
		5:
			b.grusel.schreck("stille")
			var ort := p + Vector3.UP*7 + Vector3.RIGHT*12
			for z in b.regie.lebend:
				if not z.boss and z.global_position.distance_squared_to(p)<625:
					z.festnieten(2.6)
					z.rotation.y = atan2(ort.x-z.global_position.x,ort.z-z.global_position.z)

func _gestalt(frueher: bool) -> void:
	if is_instance_valid(gast): return
	var sp := b.spieler
	var ort := b.grusel._boden_nahe(sp.global_position,5,11)
	if not ort.is_finite(): return
	gast = Node3D.new()
	b.add_child(gast)
	gast.global_position = ort
	ablauf = 6
	gesehen = false
	for i in (3 if frueher else 1):
		var mensch := preload("res://assets/bunker/bajo.glb").instantiate() as Node3D
		gast.add_child(mensch)
		mensch.position.x = i*0.86
		mensch.look_at(Vector3(sp.global_position.x,ort.y,sp.global_position.z),Vector3.UP,true)
		var stoff := Stoffe.leucht(Color("956946") if frueher else Color("07090b"),0.7)
		for mesh: MeshInstance3D in mensch.find_children("*","MeshInstance3D",true,false):
			mesh.layers = Zombie.EBENE_ZOMBIE
			mesh.material_override = stoff
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mensch.scale *= 0.87 if frueher else 1.24
	b.grusel.schreck("fluestern")

func expedition() -> void:
	if zielpunkt.aktiv: return
	direktorakte = gewonnen and not akte_geborgen
	if not direktorakte and letzte_lieferung == runde(): return
	if not direktorakte: letzte_lieferung = runde()
	var raum: String = "privatlabor" if direktorakte else ["lazarett","kantine","leitstand","bibliothek"][runde()%4]
	if BunkerPlan.kolonie: raum = "verwaltung" if direktorakte else ["kneipe","verwaltung","wagenhalle","waffenkammer"][runde()%4]
	var mitte := b.nebenraeume._ziel(raum)
	var ort := NavigationServer3D.map_get_closest_point(b.get_world_3d().navigation_map,mitte)
	zielpunkt.global_position = (ort if ort.distance_to(mitte)<5 else mitte)+Vector3.UP
	if zielpunkt.get_child_count() == 0:
		var kiste := Bau.new(zielpunkt)
		kiste.ebene = Zombie.EBENE_ZOMBIE
		kiste.block(Vector3.DOWN*0.77,Vector3(0.7,0.42,0.45),Stoffe.metall(Color("334844"),0.6,0.45),false)
		kiste.block(Vector3.DOWN*0.61,Vector3(0.71,0.04,0.46),Stoffe.leucht(Color("ff9f3b"),1.8),false)
	zielpunkt.show()
	zielraum = [text("LAZARETT","INFIRMARY"),text("KANTINE","CAFETERIA"),text("GRUBENWARTE","CONTROL ROOM"),text("BIBLIOTHEK","LIBRARY")][runde()%4]
	if direktorakte: zielraum = text("PRIVATLABOR","PRIVATE LAB")
	if BunkerPlan.kolonie:   # die Kolonie hat eigene Räume
		zielraum = [text("KNEIPE","PUB"),text("VERWALTUNG","ADMINISTRATION"),text("WAGENHALLE","TRAM DEPOT"),text("WAFFENKAMMER","ARMOURY")][1 if direktorakte else runde()%4]
	zielpunkt.text = "DEFCON 9 · +25 HP" if direktorakte else text("Bajos Archiv bergen","Recover Bajo's archive")
	zielpunkt.aktiv = true

func _bergen(_sp: Spieler) -> void:
	if not zielpunkt.aktiv: return
	zielpunkt.aktiv = false
	zielpunkt.hide()
	if direktorakte:
		akte_geborgen = true
		b.spieler.gesundheit.maximum += 25
		b.spieler.gesundheit.heilen(25)
		b.hud.ansage("DEFCON 9  /  +25 HP")
		return
	b.konto.gutschrift(2000)
	b.klub.ruf += 1
	b.hud.ansage("ARCHIVE  /  +2000")
	if gewonnen and not akte_geborgen: expedition()


var signal43: Zombie
var gefunden := false
var guthaben := 0
var profil := -1
var ladung := 0
var soll := 3
var gold_bis := 0.0
var startgeist: Node3D
var uhrzeit := -1

func zustand(id: int) -> String:
	if id==0 and gebraucht: return text("Verbraucht","Spent")
	if id==5 and not anker.is_finite(): return text("Kein Anker","No anchor")
	if id==1 and b.spieler.phantom_bis>b.spieler.tarnung.uhr: return text("Getarnt","Cloaked")
	if id==Implantate.ADRENALIN and adrenalin_bis>=0: return text("Pumpt","Pumping")
	if id==Implantate.AKKORDLOHN: return "%d / %d" % [akkord,int(Implantate.wert(Implantate.AKKORD_KILLS,stufe_von(id)))]
	var zeit := ceili(float(bereit.get(id,0.0))-float(b.regie.statistik.zeit))
	if zeit>0: return "%d s" % zeit
	if id in [Implantate.PHANTOM,Implantate.CHRONOS,Implantate.QUANTENANKER,Implantate.ADRENALIN,Implantate.LAZARUS]:
		return text("Bereit","Ready")
	return text("Passiv","Passive")

func profilname(i: int) -> String:
	return ["PULSE", "GOLD RUSH", "RIFT"][i]

func effekt() -> String:
	match profil:
		0: return text("Heilt 25 LP und lädt einen Schildstoß.","Heal 25 HP and gain one shield charge.")
		1: return text("12 s lang +80 Punkte pro Kill.","+80 points per kill for 12 seconds.")
		2: return text("Stoppt Gegner im Umkreis von 8 m für 3 s. Kein Boss.","Freeze nearby enemies within 8 m for 3 s. Excludes bosses.")
	return text("Eine Kiste rechts vom Start wählen.","Pick one case on the right at spawn.")

func status() -> String:
	if profil<0: return text("Startkisten  →","Supply cases  →")
	if gold_bis>b.regie.statistik.zeit: return "GOLD RUSH  ·  %d s" % ceili(gold_bis-b.regie.statistik.zeit)
	return profilname(profil)+"  /  "+(("[%s] "%Steuerung.taste("schichtpuls"))+text("Bereit","Ready") if ladung>=soll else "%d / %d KILLS"%[ladung,soll])

func ausruesten(i: int) -> void:
	if profil>=0: return
	profil = i
	b.spieler.anzug.pulsfarbe = Armterminal.FARBEN[i]
	b.hud.terminal.melden(profilname(i)+"  /  01",effekt()+"  "+text("3 Kills → [%s]","3 kills → [%s]")%Steuerung.taste("schichtpuls"),Armterminal.FARBEN[i])
	if not b.regie.laeuft and b.regie.welle==0:
		b.regie._pause = minf(b.regie._pause,5.0)
	_geist_weg()

func aufladen() -> void:
	if profil<0: return
	if gold_bis>b.regie.statistik.zeit: b.konto.gutschrift(80)
	if ladung>=soll: return
	ladung += 1
	if ladung==soll:
		b.hud.ansage(status(),Armterminal.FARBEN[profil])
		Effekte.klang_bei(b,Klang.kaufen(),b.spieler.global_position,-8.0)

func entladen() -> bool:
	var sp := b.spieler
	if profil<0 or ladung<soll or sp.tot or sp.platz!=null or b.regie.vorbei or b.klub.feld.visible or b.hud.terminal.plan.gross_offen:
		return false
	match profil:
		0:
			if sp.anzug.schild>=Anzug.SCHILD_LADUNGEN and sp.gesundheit.anteil()>=1.0:
				b.hud.ansage(text("Schild und Leben voll","Shield and health full"))
				return false
			sp.gesundheit.heilen(25)
			sp.anzug.schild_ladung()
		1:
			if gold_bis>b.regie.statistik.zeit: return false
			gold_bis = b.regie.statistik.zeit+12
		2:
			var treffer := false
			for z in b.regie.lebend:
				if not z.boss and not z.ist_tot() and z.zustand!=Zombie.Zustand.AUFTAUCHEN and z.global_position.distance_squared_to(sp.global_position)<64 and z.sieht_frei(z.global_position+Vector3.UP):
					z.festnieten(3)
					treffer = true
			if not treffer:
				b.hud.ansage(text("Kein Gegner in 8 m","No enemy within 8 m"))
				return false
	ladung = 0
	soll = 12
	Bossverhalten.ring(b,sp.global_position,Armterminal.FARBEN[profil],8 if profil==2 else 3,0.65)
	Effekte.klang_bei(b,Klang.schott_ende(),sp.global_position,-7,1.35)
	b.hud.ansage(profilname(profil)+"   /   "+effekt(),Armterminal.FARBEN[profil])
	return true

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("schichtpuls") and entladen():
		get_viewport().set_input_as_handled()

func einfahrt() -> void:
	if not Grubengrusel.an: return
	startgeist = preload("res://assets/bunker/bajo.glb").instantiate() as Node3D
	b.add_child(startgeist)
	startgeist.global_position = BunkerPlan.START + Vector3(0,0,-4.3)
	for m: MeshInstance3D in startgeist.find_children("*","MeshInstance3D",true,false):
		m.layers = Zombie.EBENE_ZOMBIE
		m.material_override = Stoffe.leucht(Color("0c191b"),0.55)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var nummer := Label3D.new()
	nummer.text = "043   /   "+text("DU","YOU")
	nummer.pixel_size = 0.003
	nummer.modulate = Color("98e5db")
	nummer.position = Vector3(0,2.1,0)
	nummer.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	startgeist.add_child(nummer)
	var t := create_tween()
	t.tween_interval(1.05)
	t.tween_callback(func():
		if is_instance_valid(startgeist):
			Effekte.lichtblitz(b,startgeist.global_position+Vector3.UP*2+Vector3.FORWARD,Color("65dbda"),6,6,2.1)
			Effekte.klang_bei(b,Klang.schott_ende(),startgeist.global_position,-9,0.45))
	t.tween_interval(2.2)
	t.tween_callback(_geist_weg)

func _geist_weg() -> void:
	if not is_instance_valid(startgeist): return
	var p := startgeist.global_position
	startgeist.queue_free()
	startgeist = null
	Bossverhalten.ring(b,p,Color("7eece1"),2.6,0.65)
	b.grusel.schreck("fluestern")
	for i in 3:
		var ort := b.nebenraeume.startwahl[i].global_position
		var bau := Bau.new(b)
		bau.ebene = Zombie.EBENE_ZOMBIE
		var licht := bau.block(p+Vector3.UP*1.3,Vector3.ONE*0.095,Stoffe.leucht(Armterminal.FARBEN[i],3),false)
		var t := licht.create_tween()
		t.tween_property(licht,"global_position",ort+Vector3.UP*0.5,0.65+0.12*i).set_trans(Tween.TRANS_SINE)
		t.tween_callback(licht.queue_free)


func markieren(z: Zombie) -> void:
	if gefunden or is_instance_valid(signal43) or z.boss: return
	signal43 = z
	var kennung := Label3D.new()
	kennung.text = "043   /   "+text("DEIN SIGNAL","YOUR SIGNAL")
	kennung.position.y = z.groesse*2.15
	kennung.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	kennung.modulate = Color("7dfadf")
	kennung.font_size = 42
	kennung.pixel_size = 0.003
	kennung.layers = Zombie.EBENE_ZOMBIE
	kennung.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	z.add_child(kennung)
	z.gestorben.connect(func(_z: Zombie,_zone: StringName): kennung.hide(),CONNECT_ONE_SHOT)
	b.hud.ansage(text("Signal 043 bewegt sich · Finde den markierten Träger","Signal 043 is moving · Find the marked carrier"),Color("89ffee"))
