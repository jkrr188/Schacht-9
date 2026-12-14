class_name Langnacht
extends Node
## Run-Zustand bleibt im Bunker. Nur die Trophäen gehen ins Profil.
const TECH := ["Lazarus", "Phantom", "Blutreaktor", "Chronos", "Schwarzes Herz", "Quantenanker"]
const EN := ["Lazarus", "Phantom", "Blood reactor", "Chronos", "Black heart", "Quantum anchor"]
const DE_INFO := ["Einmal +45 LP statt Tod · danach Stimmen", "Bei Treffer 4 s getarnt · Funkstörung", "+4 LP pro Kill · halbe Regeneration", "Bei Treffer 3 s Gegner verlangsamen · Lärm", "+45 LP · mehr Chorträger", "Unter 25 LP zurück zum Wellenstart · Lärm"]
const EN_INFO := ["Revive once at 45 HP · voices follow", "Hit to cloak for 4 s · static", "+4 HP per kill · half regen", "Hit to slow enemies for 3 s · noise", "+45 HP · more carriers", "Below 25 HP return to wave start · noise"]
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
	return (2400 if i == runde()%6 else 3600) + teile.size()*1600

func kaufen(i: int) -> bool:
	if i < 0 or i >= TECH.size() or teile.has(i) or teile.size() >= 3:
		return false
	if not b.konto.ausgeben(preis(i)):
		return false
	teile.append(i)
	var g := b.spieler.gesundheit
	if i == 2:
		g.rate *= 0.5
	if i == 4:
		g.maximum += 45
		g.heilen(45)
	if i == 5:
		_anker_setzen()
	b.klub.ruf += 1
	return true

func vip_kaufen() -> bool:
	if b.klub.ruf < 4 or vip == runde() or not b.nebenraeume.schluessel_noetig() or not b.konto.ausgeben(4800):
		return false
	vip = runde()
	b.nebenraeume.schluessel += 1
	b.nebenraeume._preise()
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
	if 5 in teile:
		_anker_setzen()
	if defcon and gewonnen and n%3 == 0:
		b.regie.zu_spawnen += 6
		b.hud.ansage("DEFCON 9   /   +6")
	if n == 4:
		b.hud.ansage(text("Bajo · Implantate im Schwarzmarkt","Bajo · Implants at the black market"))

func retten() -> bool:
	if gebraucht or not teile.has(0):
		return false
	gebraucht = true
	var g := b.spieler.gesundheit
	g.tot = false
	g.heilen(45)
	b.grusel.schreck("fluestern")
	b.hud.ansage("LAZARUS  /  +45 HP")
	return true

func _bereit(i: int, dauer: float) -> bool:
	if i not in teile or bereit.get(i,0.0) > b.regie.statistik.zeit:
		return false
	bereit[i] = b.regie.statistik.zeit + dauer
	return true

func _treffer(_menge: float, _von: Vector3) -> void:
	var sp := b.spieler
	if sp.gesundheit.tot or sp.platz != null:
		return
	if sp.gesundheit.wert < 25 and anker.is_finite() and not b.regie.endkampf and not b.chor.dringend() and _bereit(5,90):
		sp.global_position = anker
		sp.velocity = Vector3.ZERO
		Tarnung.laerm(get_tree(),anker,35)
		anker = Vector3.INF
		b.hud.ansage("QUANTUM  /  RESET")
	if _bereit(1,32):
		sp.phantom_bis = sp.tarnung.uhr + 4
		b.grusel.bildrauschen(0.6,0.45)
		b.hud.ansage("PHANTOM  /  4 s")
	if _bereit(3,40):
		for z in b.regie.lebend:
			if not z.boss and z.global_position.distance_squared_to(sp.global_position)<144:
				z.zeitlupe = 3.0
		Tarnung.laerm(get_tree(),sp.global_position,35)
		b.hud.ansage("CHRONOS  /  3 s")

func _kill(z: Zombie, _zone: StringName) -> void:
	if 2 in teile and not b.spieler.tot:
		b.spieler.gesundheit.heilen(4)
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
		b.hud.ansage("DEFCON 9  /  +12000  /  OBSIDIAN")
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
