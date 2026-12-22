class_name Regie
extends Node
## Führt Regie im Wellen-Modus: zählt Wellen hoch, schickt Zombies aus den Einstiegen der offenen
## Bereiche, verbucht Punkte und meldet das Ende der Partie. Welche Zombies kommen, hängt von der Etage des Einstiegs
## ab (ZombieKoerper.ETAGEN, Spezialgegner mit „etage“), ab Wellen.ELITE_AB mischt sie Elite mit Kristallpanzer
## darunter (gegner/elite/elite.gd); in Bosswellen (Wellen.ist_bosswelle) bricht der Boss der
## Etage herein, auf der der Spieler gerade steht (gegner/boss/bosse.gd), und ruft unterwegs Helfer.

signal welle_beginnt(nummer: int)
signal welle_endet(nummer: int)
signal partie_vorbei(statistik: Dictionary)
signal spezial_erscheint(art: String)   ## eine Art Spezialgegner taucht zum ersten Mal in der Partie auf
signal kill(zombie: Zombie, zone: StringName)   ## ein Zombie der Partie ist gestorben (Skilltree: Talente)
signal boss_erscheint(boss: Zombie)     ## ein Boss betritt die Partie (Bosswelle; im Run das Reaktorwesen)
signal boss_besiegt(boss: Zombie)

const MIN_ABSTAND := 6.0       ## so nah taucht kein Zombie neben dem Spieler auf
const ZU_WEIT := 42.0          ## wer so weit weg ist, wird näher neu eingesetzt
const ZU_WEIT_DAUER := 6.0
const FEST_DAUER := 9.0        ## so lange ohne Vorankommen = festgesteckt
const EINSTIEG_PAUSE := 2.2
const BOSS_NACH := 3.5         ## so lange nach dem Beginn einer Bosswelle bricht der Boss herein
const BOSS_ABSTAND := 18.0     ## am liebsten so weit vom Spieler (aus einem Einstieg seiner Etage)
const HELFER_PAUSE := 0.6

var bunker: Bunker
var welle := 0
var stufe := Wellen.Stufe.NORMAL
var laeuft := false
const ABHOLUNG := 35 * 60
var ausfahrt := false
var sonderwelle := ""
var vorbei := false
var zu_spawnen := 0
var lebend: Array[Zombie] = []
var statistik := {"welle": 0, "kills": 0, "kopfschuesse": 0, "punkte": 0, "zeit": 0.0, "bosse": 0}
var boss: Zombie               ## der Boss der laufenden (oder letzten) Bosswelle
var endkampf := false          ## die Mutterader kämpft (quest/questwerk.gd): keine neuen Wellen, Musik in der Boss-Schicht
var bosswellen_an := true      ## der Run hat seine eigenen Bosse (RunRegie)
var halt := false              ## Stellschraube: die Pause läuft nicht ab (Schichtwechsel der Kolonie)
var umgeleitet := false        ## Stellschraube: Der Nachschub kommt gerade woanders her (falscher Raum der Kolonie, traum_zombie)
var pause_faktor := 1.0        ## Stellschraube: Länge der Wellenpause

var _pause := Wellen.PAUSE_ERSTE
var _bis_naechster := 0.0
var _weit_weg := {}            ## Zombie -> Sekunden zu weit weg
var _pruef_zeit := 1.0
var _zufall := RandomNumberGenerator.new()
var _gesehen := {}             ## Arten von Spezialgegnern, die schon angekündigt wurden
var _boss_in := -1.0           ## Sekunden, bis der Boss der laufenden Welle kommt; < 0: kommt keiner (mehr)
var _boss_art := ""            ## welcher Boss dann kommt ("" = der Boss der Etage)
var _helferliste: Array[String] = []   ## Helfer, die der Boss gerufen hat und die noch kommen (Art der Spezialgegner)
var _bis_helfer := 0.0


func _init(b: Bunker) -> void:
	bunker = b
	_zufall.randomize()


func _ready() -> void:
	stufe = Steuerung.schwierigkeit


func _physics_process(delta: float) -> void:
	if vorbei:
		return
	statistik.zeit += delta
	if not ausfahrt and statistik.zeit >= ABHOLUNG and Steuerung.modus == Steuerung.WELLEN and not BunkerPlan.kolonie:
		ausfahrt = true
		bunker.nebenraeume.freigeben()
	if ausfahrt and not endkampf and Steuerung.modus == Steuerung.WELLEN:
		bunker.nebenraeume.schicht_tick(delta)
	if endkampf:
		return   # das Finale der Geheimquest gehört der Mutterader und ihrer Brut
	if not laeuft:
		if halt:
			return
		_pause -= delta
		if _pause <= 0.0:
			_naechste_welle()
		return
	_bis_naechster -= delta
	if _boss_in >= 0.0:
		_boss_in -= delta
		if _boss_in < 0.0 and not boss_rufen(_boss_art):
			_boss_in = 0.5   # gerade kein Einstieg frei: gleich noch mal
	_helfer_schicken(delta)
	if zu_spawnen > 0 and not umgeleitet and _bis_naechster <= 0.0 and lebend.size() < Wellen.max_gleichzeitig(stufe, welle):
		if _spawne():
			zu_spawnen -= 1
			_bis_naechster = Wellen.abstand(welle) * _zufall.randf_range(0.7, 1.3)
		else:
			_bis_naechster = 0.5
	_pruef_zeit -= delta
	if _pruef_zeit <= 0.0:
		_pruef_zeit = 1.0
		_nachzuegler_pruefen()
	if zu_spawnen == 0 and not umgeleitet and lebend.is_empty() and _boss_in < 0.0 and _helferliste.is_empty():
		laeuft = false
		_pause = Wellen.PAUSE * pause_faktor
		welle_endet.emit(welle)


func _naechste_welle() -> void:
	stufe = Steuerung.schwierigkeit
	welle += 1
	statistik.welle = welle
	zu_spawnen = Wellen.anzahl(welle)
	_boss_in = -1.0
	_boss_art = ""
	if bosswellen_an and Wellen.ist_bosswelle(welle):
		zu_spawnen = Wellen.anzahl_mit_boss(welle)
		_boss_in = BOSS_NACH
	elif bosswellen_an and Wellen.ist_zwischenwelle(welle) and BunkerPlan.etage_von(bunker.spieler.global_position.y) == 0:
		# Kristallgrube: Zwei Wellen vor dem Boss führt ein Schichtführer die Welle an
		_boss_art = "schichtfuehrer"
		_boss_in = BOSS_NACH
	sonderwelle = ""
	if Steuerung.modus == Steuerung.WELLEN and welle >= 6 and not Wellen.ist_bosswelle(welle):
		# (der frühere Zuschlag auf den Nachschub steckt jetzt in Wellen.ANZAHL)
		if welle % 5 == 2:
			sonderwelle = "HETZJAGD" if welle % 10 == 7 else "STIMMENFANG"
			bunker.hud.ansage(tr("HETZJAGD · Sprinter") if sonderwelle == "HETZJAGD" else tr("STIMMENFANG · Horcher und Schreier"), Color("ff9158"))
	_bis_naechster = 1.5
	bunker.spieler.tarnung.neu_wittern()   # neue Zombies streifen erst wieder weit herum
	laeuft = true
	welle_beginnt.emit(welle)


## Wählt einen Einstieg in einem offenen Bereich: nicht zu nah, eher in der Nähe, nicht gerade belegt.
func waehle_einstieg(spieler_ort: Vector3, jetzt: float) -> Einstieg:
	var kandidaten: Array[Dictionary] = []
	for e in bunker.einstiege:
		if not bunker.offen.get(e.bereich, false) or e.frei_ab > jetzt:
			continue
		if BunkerPlan.etage_von(e.ausgang.y) != BunkerPlan.etage_von(spieler_ort.y):
			continue   # Zombies kommen auf der Etage des Spielers; zwischen den Etagen fährt nur der Förderkorb
		var d := e.ausgang.distance_to(spieler_ort)
		if d < MIN_ABSTAND:
			continue
		kandidaten.append({"e": e, "d": d, "ort": e.ausgang})
	if kandidaten.is_empty():
		return null
	# faire Regie (Schleusen): nicht direkt hinter dem Durchgang, auf den der Spieler zugeht
	kandidaten.assign(Schleusen.auswahl(kandidaten, bunker.sperrpunkte(spieler_ort)))
	kandidaten.sort_custom(func(a, b): return a.d < b.d)
	var auswahl := kandidaten.slice(0, 4)
	var summe := 0.0
	for k in auswahl:
		k.g = 1.0 / (1.0 + k.d / 8.0)
		summe += k.g
	var wurf := _zufall.randf() * summe
	for k in auswahl:
		wurf -= k.g
		if wurf <= 0.0:
			return k.e
	return auswahl[-1].e


## art: Spezialgegner, der auf jeden Fall kommen soll (Bosswelle im Run); leer = wie die Welle es würfelt.
## ueber: dieser Einstieg statt eines gewählten (traum_zombie).
func _spawne(art := "", ueber: Einstieg = null) -> bool:
	var jetzt := Time.get_ticks_msec() / 1000.0
	var e := ueber if ueber else waehle_einstieg(bunker.spieler.global_position, jetzt)
	if e == null:
		return false
	e.frei_ab = jetzt + EINSTIEG_PAUSE
	var etage := BunkerPlan.etage_von(e.ausgang.y)
	var gangart := Wellen.gang(welle, stufe, _zufall.randf())
	if art == "" and sonderwelle == "HETZJAGD":
		gangart = 2
	elif art == "" and sonderwelle == "STIMMENFANG" and zu_spawnen % 3 == 0:
		art = "horcher" if zu_spawnen % 2 == 0 else "schreier"
	var werte := {
		"sorte": ZombieKoerper.zufall_etage(_zufall, etage),
		"verwest": etage == 0 or ueber != null,   # die Belegschaft der Kristallgrube ist verwest und zerfetzt
		"leben": Wellen.leben(welle, stufe),
		"tempo": Wellen.tempo(gangart, _zufall.randf(), welle),
		"gang": gangart,
		"schaden": Wellen.schaden(stufe),
		"ziel": bunker.spieler,
	}
	if art == "":
		art = Spezialgegner.waehlen(welle, _zufall, Wellen.LEBEN_FAKTOR[stufe], etage)
	if art == "" and ausfahrt and _zufall.randf() < 0.16:
		art = ["glueher", "schildtraeger", "schreier"][etage]
	if art != "":
		werte = Spezialgegner.werte(art, werte)
	# Elite mit Kristallpanzer (gegner/elite/): ab Wellen.ELITE_AB ein Anteil der gewöhnlichen Zombies
	var elite := Elite.waehlen(welle, _zufall) if art == "" else ""
	if elite != "":
		werte = Elite.werte(elite, werte, welle)
	if art == "" and elite == "" and Steuerung.modus == Steuerung.WELLEN and welle >= 8 and _zufall.randf() < minf(0.13,0.055+(welle-8)*0.005):
		werte["chortraeger"] = true
	if bunker.nacht and art == "" and elite == "":
		var nacht := bunker.nacht
		var risiko := 0.07 * nacht.stufe + (0.12 if 4 in nacht.teile else 0.0)
		if risiko > 0 and _zufall.randf() < risiko:
			werte["chortraeger"] = true
			werte.tempo *= 1.12
	var z := Zombie.new().einrichten(zombie_werte(werte))
	Spezialgegner.ausstatten(z)
	Elite.ausstatten(z, elite)
	bunker.add_child(z)
	z.auftauchen(e)
	anmelden(z)
	if elite != "" and not _gesehen.has(elite):
		_gesehen[elite] = true
		bunker.hud.ansage(Elite.ansage(elite), Elite.FARBE)
		Effekte.klang_bei(bunker, Klang.elite("auftritt"), e.ausgang + Vector3(0, 1.2, 0), 5.0)
	if welle==1 and bunker.nacht: bunker.nacht.markieren(z)
	if art != "" and not _gesehen.has(art):
		_gesehen[art] = true
		spezial_erscheint.emit(art)
	return true


## Falscher Raum der Kolonie (kolonie/umbau.gd): ein Zombie der Welle kommt aus e statt aus einem Einstieg der Map. Ist
## der Nachschub der Welle schon aufgebraucht, kommt er obendrauf.
func traum_zombie(e: Einstieg) -> void:
	if _spawne("", e):
		zu_spawnen = maxi(zu_spawnen - 1, 0)


## Werte eines neuen Zombies, bevor er entsteht: Andere Modi passen sie hier an (Geisterregie: leiser, gefährlicher).
func zombie_werte(werte: Dictionary) -> Dictionary:
	return chor_werte(werte)


## Der Chor-Pegel (quest/chorwerk.gd) macht neue Gegner zäher; Unterklassen, die zombie_werte überschreiben, rufen das mit.
func chor_werte(werte: Dictionary) -> Dictionary:
	if bunker.schichtwechsel != null:
		werte = bunker.schichtwechsel.zombie_werte(werte)
	if bunker.chor != null:
		return bunker.chor.zombie_werte(werte)
	return werte


## Zählt einen Zombie zur Welle (Punkte, Kills, Ende der Welle), auch die Splitter eines Zerfallers.
func anmelden(z: Zombie) -> void:
	z.verletzt.connect(_verletzt)
	z.gestorben.connect(_gestorben)
	z.nachwuchs.connect(anmelden)
	z.tree_exiting.connect(_weg.bind(z))
	lebend.append(z)


## Ein Lauernder (grusel/): Treffer und Kill zählen, aber er hält die Welle nicht auf und wird nicht nachgeholt,
## solange er lauert. Wacht er auf, gehört er zur Welle.
func lauerer_anmelden(z: Zombie) -> void:
	z.verletzt.connect(_verletzt)
	z.gestorben.connect(_gestorben)
	z.aufgewacht.connect(_lauerer_wach)


func _lauerer_wach(z: Zombie) -> void:
	if vorbei or lebend.has(z) or z.ist_tot():
		return
	z.nachwuchs.connect(anmelden)
	z.tree_exiting.connect(_lauerer_weg.bind(z))
	lebend.append(z)


func _lauerer_weg(z: Zombie) -> void:
	lebend.erase(z)   # zurückgezogen: kommt nicht als neuer Zombie wieder
	_weit_weg.erase(z)


func _verletzt(_z: Zombie, zone: StringName, _menge: float, toedlich: bool) -> void:
	bunker.konto.fuer_treffer(zone, toedlich, Nahkampf.art_des_treffers())


func _gestorben(z: Zombie, zone: StringName) -> void:
	statistik.kills += 1
	if zone == &"kopf":
		statistik.kopfschuesse += 1
	lebend.erase(z)
	_weit_weg.erase(z)
	kill.emit(z, zone)


func _weg(z: Zombie) -> void:
	if lebend.has(z):
		lebend.erase(z)
		_weit_weg.erase(z)
		if not vorbei:
			zu_spawnen += 1   # kommt später wieder, zählt nicht als Kill


## Zombies, die weit weg herumirren oder festhängen, werden näher am Spieler neu eingesetzt.
func _nachzuegler_pruefen() -> void:
	var ort := bunker.spieler.global_position
	for z: Zombie in lebend.duplicate():
		if z.zustand != Zombie.Zustand.JAGEN and z.zustand != Zombie.Zustand.SUCHEN:
			continue
		var weit := z.global_position.distance_to(ort) > ZU_WEIT or \
			BunkerPlan.etage_von(z.global_position.y) != BunkerPlan.etage_von(ort.y)   # auf der anderen Etage zurückgeblieben
		_weit_weg[z] = (_weit_weg.get(z, 0.0) + 1.0) if weit else 0.0
		var fest := z.steckt() > FEST_DAUER and z.global_position.distance_to(ort) > 4.0
		if _weit_weg[z] >= ZU_WEIT_DAUER or fest:
			if z.boss:
				_boss_umsetzen(z)   # ein Boss verschwindet nicht einfach, er kommt näher
			else:
				z.zurueckziehen()


# --- Bosswellen ------------------------------------------------------------------------------------

## Der Boss der Etage, auf der der Spieler steht, bricht aus einem Einstieg herein (eher weit weg) und ist sofort auf
## der Jagd. Gibt false zurück, wenn gerade kein Einstieg passt.
## art: "" = der Boss der Etage des Spielers. ort: dort erscheint er (sonst aus einem Einstieg in der Nähe).
func boss_rufen(art := "", ort := Vector3.INF) -> bool:
	var sp := bunker.spieler
	var e: Einstieg = null
	if ort == Vector3.INF:
		e = _boss_einstieg(sp.global_position, BOSS_ABSTAND)
		if e == null:
			return false
		ort = e.ausgang
	if art == "":
		art = Bosse.fuer_etage(BunkerPlan.etage_von(sp.global_position.y))
	var z := Zombie.new().einrichten(zombie_werte(Bosse.werte(art, stufe, welle, sp)))
	var verhalten := Bosse.ausstatten(z, art, stufe)
	bunker.add_child(z)
	z.sofort_da(ort)
	if e != null:
		e.frei_ab = Time.get_ticks_msec() / 1000.0 + EINSTIEG_PAUSE
	anmelden(z)
	z.gestorben.connect(_boss_tot)
	verhalten.helfer_rufen.connect(_helfer_rufen)
	boss = z
	_auftritt(z, true)
	boss_erscheint.emit(z)
	return true


## Einstieg auf der Etage des Spielers in einem offenen Bereich, möglichst nah an weite Metern entfernt.
func _boss_einstieg(ort: Vector3, weite: float) -> Einstieg:
	var bester: Einstieg = null
	var abweichung := INF
	for e in bunker.einstiege:
		if not bunker.offen.get(e.bereich, false):
			continue
		if BunkerPlan.etage_von(e.ausgang.y) != BunkerPlan.etage_von(ort.y):
			continue
		var d := e.ausgang.distance_to(ort)
		if d < MIN_ABSTAND + 2.0:
			continue
		if absf(d - weite) < abweichung:
			abweichung = absf(d - weite)
			bester = e
	return bester


## Krachend herein: Licht in seiner Farbe, Staub, Ring am Boden, Gebrüll, der Boden bebt.
func _auftritt(z: Zombie, laut: bool) -> void:
	var ort := z.global_position
	var farbe := Bosse.farbe_von(z.spezial)
	Effekte.lichtblitz(bunker, ort + Vector3(0, 1.5, 0), farbe, 6.0, 10.0, 0.8)
	Effekte._partikel(bunker, ort, Vector3.UP, Effekte._staub(), 24, 3.0, 1.4, Vector3(0.18, 0.18, 0.18))
	Bossverhalten.ring(bunker, ort, farbe, 4.0, 0.5)
	if not laut:
		return
	Effekte.klang_bei(bunker, Klang.schott_ende(), ort + Vector3(0, 1.0, 0), 6.0, 0.55)
	Effekte.klang_bei(bunker, Klang.zombie_angriff(), ort + Vector3(0, 2.5, 0), 6.0, 0.5)
	Tarnung.laerm(get_tree(), ort, 30.0)
	if is_instance_valid(bunker.spieler):
		bunker.spieler.erschuettern(0.35)


## Ein Boss, der weit weg herumirrt oder festhängt (oder auf der anderen Etage ist), kommt aus einem Einstieg näher
## beim Spieler wieder heraus.
func _boss_umsetzen(z: Zombie) -> void:
	var e := _boss_einstieg(bunker.spieler.global_position, 12.0)
	if e == null:
		return
	_weit_weg[z] = 0.0
	z.sofort_da(e.ausgang)
	z.steckt_seit = z._jetzt()
	_auftritt(z, false)


func _helfer_rufen(anzahl: int, art: String) -> void:
	for i in anzahl:
		_helferliste.append(art)
	_bis_helfer = 0.3


## Die gerufenen Helfer kommen schnell nacheinander, auch wenn die Welle schon voll ist.
func _helfer_schicken(delta: float) -> void:
	if _helferliste.is_empty():
		return
	_bis_helfer -= delta
	if _bis_helfer > 0.0:
		return
	if _spawne(_helferliste[0]):
		_helferliste.pop_front()
		_bis_helfer = HELFER_PAUSE
	else:
		_bis_helfer = 0.5


## Der Boss ist besiegt: Punkte, Kernsplitter zum Einsammeln, Statistik.
func _boss_tot(z: Zombie, _zone: StringName) -> void:
	statistik["bosse"] = int(statistik.get("bosse", 0)) + 1
	bunker.konto.gutschrift(Bosse.punkte_fuer(z.spezial))
	if bunker.talente:
		for i in Bosse.splitter_fuer(z.spezial):
			bunker.talente._fund_bei(z.global_position)
	Effekte.lichtblitz(bunker, z.global_position + Vector3(0, 1.5, 0), Bosse.farbe_von(z.spezial), 5.0, 9.0, 1.2)
	boss_besiegt.emit(z)


## Sieg: Die Geheimquest der Kristallgrube ist geschafft (quest/questwerk.gd). Die Partie endet wie beim Tod, nur
## steht im Endbild der Sieg; text = die Zeile darunter.
func evakuieren() -> void:
	if not ausfahrt or vorbei or endkampf or bunker.spieler.tot:
		return
	vorbei = true
	laeuft = false
	statistik.merge({"punkte": bunker.konto.verdient, "sieg": true, "extraction": true,
		"sieg_text": "Ausgefahren · +3 Kernsplitter. Auf dem Band hörst du dich noch unten."}, true)
	partie_vorbei.emit(statistik)


func sieg(text := "") -> void:
	if vorbei:
		return
	vorbei = true
	laeuft = false
	statistik.punkte = bunker.konto.verdient
	statistik["sieg"] = true
	statistik["sieg_text"] = text
	for z: Zombie in lebend.duplicate():
		if is_instance_valid(z) and not z.ist_tot():
			z.treffer(1.0e6, &"koerper", z.global_position + Vector3(0, 1.0, 0), Vector3.UP)
	partie_vorbei.emit(statistik)


func spieler_gestorben() -> void:
	if vorbei:
		return   # nach Sieg oder Abholung ist schon abgerechnet
	vorbei = true
	laeuft = false
	statistik.punkte = bunker.konto.verdient
	partie_vorbei.emit(statistik)
