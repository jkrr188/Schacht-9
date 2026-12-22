class_name Schichtwechsel
extends Node
## Akte der Zechenkolonie (Zahlen in Akte, modi/wellen/akte.gd), nur im Wellenmodus (bunker.schichtwechsel): Nach der
## Bosswelle eines Akts läutet Bajo. Wer es in EINLASS Sekunden in die Börse schafft, ist drin; wer draußen bleibt, den
## holt Bajo mit dem Lastenaufzug. Dann ist dicht: Die Regie hält an, drinnen wählt man eine Umbaukarte (Segen und Fluch
## für den nächsten Akt) und schmilzt einmal seine Waffe um. Die Schichtglocke (oder RUHE_MAX) öffnet das Tor: Der neue
## Akt beginnt, die Kolonie steht in neuer Gestalt da (Wandel, kolonie/wandel.gd) und das Rüstwerk baut höher.
## Fremde Bereiche bekommen nur Stellschrauben: Regie.halt/pause_faktor, Konto.faktor, Schichtwerk.fund_faktor,
## Ruestwerk.bis_stufe und zombie_werte (über Regie.chor_werte).

signal akt_beginnt(akt: int)

enum Phase { AKT, EINLASS, DICHT }

var bunker: Bunker
var phase := Phase.AKT
var akt := 1
var karte := ""                         ## Umbaukarte des laufenden Akts ("" = keine)
var befehl := ""                        ## Schichtbefehl der ganzen Partie (Akte.BEFEHLE)
static var befehl_fest := ""            ## Tests und Fotos: dieser Befehl statt gewürfelt ("-" = keiner)
var angebot: Array[String] = []         ## drei Karten auf der Tafel
var wahl := -1                          ## gewählte Karte (−1 = noch keine: dann würfelt Bajo)
var schmelz_angebot: Array[String] = [] ## drei Waffen an der Umschmelze
var geschmolzen := false                ## einmal je Schichtwechsel
var rest := 0.0                         ## Sekunden bis Bajo holt (EINLASS) bzw. das Tor aufgeht (DICHT)
var dicht := false
var stand: Schichtstand
var wurf_fest := -1                     ## Tests: so würfelt alles fest
var _zufall := RandomNumberGenerator.new()
var _warteschlange: Array[String] = []  ## Zeilen geschaffter Herausforderungen, noch nicht angesagt
var _ansager: Tween


func einrichten(b: Bunker) -> Schichtwechsel:
	bunker = b
	name = "Schichtwechsel"
	_zufall.randomize()
	befehl = befehl_fest if befehl_fest != "" else Akte.befehl_ziehen(_zufall, Steuerung.herausforderungen.freie("befehl", Akte.BEFEHLE.keys()))
	if not Akte.BEFEHLE.has(befehl):
		befehl = ""
	stand = b.anker.get("schichtstand")
	b.regie.welle_endet.connect(_welle_endet)
	b.regie.welle_beginnt.connect(_welle_beginnt)
	b.regie.boss_besiegt.connect(_boss_besiegt)
	b.regie.statistik["kolonie"] = true
	var umbau: Umbau = b.anker.get("umbau")
	if umbau:
		umbau.traum_endet.connect(_traum_endet)
		umbau.traum_beginnt.connect(func(_platz: String, raum: String) -> void: Steuerung.raum_gesehen(raum))
	return self


func _ready() -> void:
	_befehl_anwenden()
	_anwenden()
	if stand:
		stand.zeigen(self)
		for i in stand.kartenpunkte.size():
			stand.kartenpunkte[i].benutzt.connect(func(_sp: Spieler): karte_waehlen(i))
		for i in stand.schmelzpunkte.size():
			stand.schmelzpunkte[i].benutzt.connect(func(sp: Spieler): umschmelzen(sp, i))
			stand.schmelzpunkte[i].pruefung = _schmelz_frei
		stand.glocke.benutzt.connect(func(_sp: Spieler): tor_auf())


func _welle_endet(nummer: int) -> void:
	if Akte.ist_aktende(nummer) and not bunker.regie.vorbei:
		einlass()


## Bajo läutet: alle in die Börse.
func einlass() -> void:
	if phase != Phase.AKT:
		return
	phase = Phase.EINLASS
	rest = Akte.EINLASS
	bunker.regie.halt = true
	if wurf_fest >= 0:
		_zufall.seed = wurf_fest
	angebot = Akte.karten_ziehen(_zufall, Steuerung.herausforderungen.freie("karte", Akte.KARTEN.keys()))
	wahl = -1
	geschmolzen = false
	var w := _waffe()
	schmelz_angebot = Akte.angebote(_zufall, bunker.spieler.arsenal.namen() if w else [])   # nichts, was man schon trägt
	var uhr := _uhr()
	if uhr:
		uhr.zu_bis = -1
		uhr.rest = Boerse.TOR_ZEIT
	_ansage(Sprache.t("SCHICHT %s GESCHAFFT · Bajo läutet zum Schichtwechsel\nAb in die Börse: Lastenaufzug im Bahnhof") % Akte.roemisch(akt))
	_glocke_klang()
	if stand:
		stand.zeigen(self)


func _physics_process(delta: float) -> void:
	if phase == Phase.AKT:
		return
	rest -= delta
	var sp := bunker.spieler
	if phase == Phase.EINLASS:
		if is_instance_valid(sp) and not sp.tot and bunker.nebenraeume._im_markt(sp.global_position):
			dichtmachen()
		elif rest <= 0.0:
			_hereinholen(sp)
			dichtmachen()
	elif rest <= 0.0:
		tor_auf()


## Wer draußen geblieben ist, holt Bajo mit dem Lastenaufzug herein.
func _hereinholen(sp: Spieler) -> void:
	if not is_instance_valid(sp) or sp.tot:
		return
	if sp.platz != null:
		sp.platz.raeumen(ankunft())
	bunker.nebenraeume._fahrt(sp, ankunft())
	_ansage(Sprache.t("Bajo holt dich herein"))


## Ort in der Börse, an dem der Lastenaufzug absetzt.
static func ankunft() -> Vector3:
	var r := BunkerPlan.raum("markt")
	var c: Vector2 = r.rechteck.get_center()
	return Vector3(c.x, float(r.y), c.y) + Boersenbau.ANKUNFT


## Bajo macht dicht: die Regie ruht, drinnen Karte wählen und umschmelzen, die Glocke öffnet.
func dichtmachen() -> void:
	if phase != Phase.EINLASS:
		return
	phase = Phase.DICHT
	dicht = true
	rest = Akte.RUHE_MAX
	_ansage(Sprache.t("Bajo macht dicht · Umbaukarte wählen, umschmelzen, dann die Schichtglocke"))
	Effekte.klang_bei(bunker, Klang.schott(), ankunft(), -4.0, 0.6)
	if stand:
		stand.zeigen(self)


func karte_waehlen(i: int) -> void:
	if phase == Phase.AKT or i < 0 or i >= angebot.size():
		return
	wahl = i
	Effekte.klang_bei(bunker, Klang.kaufen(), stand.karten[i].global_position if stand else ankunft(), -6.0)
	if stand:
		stand.zeigen(self)


func _schmelz_frei(sp: Spieler) -> String:
	if geschmolzen:
		return "Einmal je Schichtwechsel"
	var w := sp.waffe if sp else null
	if w == null or w.relikt != "":
		return "Keine Waffe mit Stufen in der Hand"
	if w.stufe <= 0:
		return "Die Waffe hat noch keine Stufe"
	return ""


## Schmilzt die Waffe in der Hand um: Die Waffe vom Haken i bekommt ihre Resonanz und Stufe nach Akte.umschmelzen,
## Mutationen wählt man neu. Die alte Waffe ist weg (sie bleibt nicht gemerkt).
func umschmelzen(sp: Spieler, i: int) -> bool:
	if phase == Phase.AKT or i < 0 or i >= schmelz_angebot.size() or _schmelz_frei(sp) != "":
		return false
	var alt := sp.waffe
	var art := alt.resonanz
	var stufe: int = alt.stufe if Akte.BEFEHLE.get(befehl, {}).get("schmelze_voll", false) else Akte.umschmelzen(alt.stufe)
	var d := Arsenal.daten(schmelz_angebot[i])
	if d == null or sp.arsenal.hat(d):
		return false
	var neu := sp.arsenal.geben(d)
	sp.arsenal.ablegen(alt)   # war noch ein Platz frei, läge die alte sonst weiter im Halfter
	sp.arsenal.gemerkt.erase(Arsenal.kennung(alt.daten))
	neu.mutationen = []
	neu.stufe_setzen(art, stufe)
	geschmolzen = true
	_melden("kolonie_schmelzen")
	_ansage(Sprache.t("Umgeschmolzen · %s Stufe %s") % [Sprache.t(d.name), Waffenleiter.roemisch(stufe)])
	if stand:
		Effekte.klang_bei(bunker, Klang.schott(), stand.glutlicht.global_position if stand.glutlicht else ankunft(), -6.0, 1.6)
		stand.zeigen(self)
	return true


## Die Glocke: das Tor geht auf, der nächste Akt beginnt.
func tor_auf() -> void:
	if phase == Phase.AKT:
		return
	if wahl < 0 and not angebot.is_empty():
		wahl = _zufall.randi_range(0, angebot.size() - 1) if wurf_fest < 0 else 0
	karte = angebot[wahl] if wahl >= 0 else ""
	akt += 1
	phase = Phase.AKT
	dicht = false
	_anwenden()
	bunker.regie.halt = false
	bunker.regie._pause = Akte.PAUSE_DANACH
	var k: Dictionary = Akte.KARTEN.get(karte, {})
	var zeile := "" if k.is_empty() else "\n%s: + %s · − %s" % [Sprache.t(k.titel), Sprache.t(k.segen), Sprache.t(k.fluch)]
	_ansage("%s %s · %s%s" % [Sprache.t("SCHICHT"), Akte.roemisch(akt), Sprache.t(Akte.name_von(akt)).to_upper(), zeile])
	_glocke_klang()
	if stand:
		stand.zeigen(self)
	akt_beginnt.emit(akt)


## Stellschrauben für den laufenden Akt setzen (Karte und Akt).
func _anwenden() -> void:
	bunker.konto.faktor = Akte.faktor_mit(karte, befehl, "punkte")
	if bunker.schicht:
		bunker.schicht.fund_faktor = Akte.faktor_mit(karte, befehl, "funde")
	bunker.regie.pause_faktor = Akte.faktor_mit(karte, befehl, "pause")
	var rw: Ruestwerk = bunker.anker.get("ruestwerk")
	if rw:
		rw.bis_stufe = Akte.ruestwerk_bis(akt)
	var wandel = bunker.anker.get("wandel")
	if wandel:
		wandel.akt_setzen(akt)


## Schichtbefehl der Partie: Gruppen des Wandels vorziehen, Netz drosseln, ansagen.
func _befehl_anwenden() -> void:
	var b: Dictionary = Akte.BEFEHLE.get(befehl, {})
	if b.is_empty():
		return
	var wandel = bunker.anker.get("wandel")
	if wandel:
		for g in b.get("vorziehen", []):
			wandel.vorziehen(String(g))
	if b.has("netz") and bunker.licht:
		bunker.licht.spannung(float(b.netz))
	var tafel = bunker.anker.get("befehlstafel")
	if tafel:
		tafel.zeigen(befehl)
	_ansage(Sprache.t("SCHICHTBEFEHL · %s\n%s · %s") % [Sprache.t(String(b.titel)).to_upper(), Sprache.t(String(b.segen)), Sprache.t(String(b.fluch))])


func _traum_endet(geschafft: bool) -> void:
	if geschafft:
		_melden("kolonie_traeume")


## Freispielen (Herausforderungen „frei“): Was mitten in der Schicht geschafft ist, liegt sofort im Topf. Angesagt wird
## es, wenn die Ansage davor gelesen ist.
func _melden(schluessel: String, zahl := 1.0) -> void:
	for zeile in Steuerung.kolonie_melden(schluessel, zahl):
		_warteschlange.append(zeile)
	if _warteschlange.is_empty() or (_ansager and _ansager.is_running()):
		return
	_ansager = create_tween()
	_ansager.tween_interval(5.0)
	_ansager.tween_callback(_naechste_zeile)


func _naechste_zeile() -> void:
	if _warteschlange.is_empty():
		return
	bunker.hud.ansage(_warteschlange.pop_front(), Color(1.0, 0.82, 0.2))
	if not _warteschlange.is_empty():
		_ansager = create_tween()
		_ansager.tween_interval(5.0)
		_ansager.tween_callback(_naechste_zeile)


## Faktor aus Karte und Befehl (1 = unverändert), für Bereiche ohne eigene Stellschraube (Umbau).
func faktor(wirkung: String) -> float:
	return Akte.faktor_mit(karte, befehl, wirkung)


func _welle_beginnt(n: int) -> void:
	_melden("kolonie_welle", n)
	var f := Akte.faktor_mit(karte, befehl, "anzahl")
	if f != 1.0:
		bunker.regie.zu_spawnen = maxi(1, roundi(bunker.regie.zu_spawnen * f))


## Stellschraube der Regie: Leben und Tempo neuer Zombies nach der Karte, der Akt-Boss nach „boss“.
func zombie_werte(werte: Dictionary) -> Dictionary:
	if karte == "" and befehl == "":
		return werte
	if werte.has("leben"):
		werte["leben"] = float(werte.leben) * Akte.faktor_mit(karte, befehl, "leben") * (Akte.faktor_mit(karte, befehl, "boss") if werte.get("boss", false) else 1.0)
	if werte.has("tempo"):
		werte["tempo"] = float(werte.tempo) * Akte.faktor_mit(karte, befehl, "tempo")
	return werte


func _boss_besiegt(_boss: Zombie) -> void:
	var extra := Akte.bosskerne(karte, befehl)
	if extra > 0 and bunker.nebenraeume and bunker.nebenraeume.reliquien:
		bunker.nebenraeume.reliquien.kerne += extra
		_ansage(Sprache.t("Doppelschicht · ein Bosskern mehr") if extra == 1 else Sprache.t("Akt-Boss · %d Bosskerne mehr") % extra)


func _waffe() -> Waffe:
	var sp := bunker.spieler
	return sp.waffe if is_instance_valid(sp) else null


func _uhr() -> Toruhr:
	var n := bunker.nebenraeume
	return n.boerse.uhr if n and n.boerse else null


func _ansage(text: String) -> void:
	if bunker.hud:
		bunker.hud.ansage(text, Color(1.0, 0.72, 0.36))


func _glocke_klang() -> void:
	var ort := stand.glockenort if stand else ankunft()
	Effekte.klang_bei(bunker, Klang.bahn("glocke"), ort, 4.0, 0.8)
