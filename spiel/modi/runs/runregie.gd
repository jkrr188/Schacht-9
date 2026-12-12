class_name RunRegie
extends Regie
## Regie im Run-Modus: führt durch drei Abschnitte der Kristallgrube zum Kristallreaktor (Akt 1), dann mit dem Förderkorb
## hinauf in den Leitstand und ins Privatlabor der Chefetage (Akt 2, Run.ABSCHNITTE). Vor den ersten beiden Abschnitten
## steht eine Weggabelung (Run.ABZWEIGE): Zwei Schotte stehen zur Wahl, das gewählte fährt hoch, das andere bleibt zu.
## Westweg: Brecherhalle, Stimmlabor, durchs Lazarett zum Reaktor. Ostweg: Kaue, Turbinenhalle, von dort zum Reaktor.
## Man kann auch kreuzen (der Run öffnet dann die Schotte dazwischen, Run.WEGE). Die Zombies
## schickt sie wie im Wellen-Modus (Regie: Einstiege der offenen Bereiche, Spezialgegner, Nachzügler), nur das Tempo
## bestimmt der Abschnitt:
##   Brecherhalle: Wellen wie im Wellen-Modus halten.
##   Stimmlabor: Zombies rücken ohne Pause nach, bis alle Proben aus den Kühlschränken (Probenschrank) geborgen sind; jede
##          Probe löst Alarm aus und lockt mehr an. Danach die letzten erledigen.
##   Kaue (Abzweig): Die Grubenlampen laden nur, solange man in der Kaue bleibt; Zombies rücken ohne Pause nach.
##   Turbinenhalle (Abzweig): ruhig, bis man den Hauptschalter umlegt; dann läuft die Turbine an, solange man in der
##          Halle bleibt. Läuft sie, ist der Strom schon in Akt 1 an.
##   Kristallreaktor: ruhig, bis man in die Halle geht, dann erwacht das Reaktorwesen (gegner/boss/) mit Begleitern und Helfern.
##   Leitstand: Der Förderkorb fährt (Notstrom), oben läuft der Notruf nur, solange man im Leitstand steht; Zombies
##          rücken ohne Pause nach. Ist er gesendet, gibt es den Ausweis der Bunkerleitung für die Chefetage.
##   Privatlabor: Am Holotisch startet man die Versiegelung von Schacht 9; sie läuft nur, solange man im Labor bleibt,
##          bei einem und zwei Dritteln kommt eine Bosswelle aus Spezialgegnern. Versiegelt = Run geschafft.
## Ist ein Ziel erfüllt und kein Zombie mehr übrig, kommt die Kartenwahl (ui/kartenwahl.gd, Runkarten), danach sind alle
## Waffen voll und das Schott zum nächsten Abschnitt fährt hoch. Die Schotte auf dem Weg kann man nicht kaufen.

signal abschnitt_beginnt(nummer: int)      ## 0 = Brecherhalle, 1 = Stimmlabor, 2 = Kristallreaktor, 3 = Leitstand, 4 = Privatlabor
signal ziel_geaendert(text: String)
signal ansage(text: String, farbe: Color)
signal karten_gezogen(karten: Array)

enum Phase { START, LAGER, LABOR, AUFRAEUMEN, KARTEN, REAKTOR, BOSS, SENDEN, SIEGEL, GESCHAFFT, WAHL, LADEN, ANFAHREN }

const FARBE := Color(1.0, 0.82, 0.35)
## Kühlschränke im Labor (Rohmaß, Ort an der Wand, blick in den Raum); zufällig Run.ABSCHNITTE[1].menge davon mit Probe.
const SCHRAENKE_ROH := [
	{"ort": Vector3(-41.6, 0, 24.0), "blick": Vector3(1, 0, 0)},
	{"ort": Vector3(-41.6, 0, 27.6), "blick": Vector3(1, 0, 0)},
	{"ort": Vector3(-39.0, 0, 17.4), "blick": Vector3(0, 0, 1)},
	{"ort": Vector3(-35.0, 0, 17.4), "blick": Vector3(0, 0, 1)},
	{"ort": Vector3(-29.0, 0, 17.4), "blick": Vector3(0, 0, 1)},
	{"ort": Vector3(-35.5, 0, 30.6), "blick": Vector3(0, 0, -1)},
	{"ort": Vector3(-30.0, 0, 30.6), "blick": Vector3(0, 0, -1)},
]
const BOSS_ROH := Vector3(0, 0.05, 59.5)                                          ## hinter dem Reaktorkern
const MUNITION_ROH := {"ort": Vector3(10.6, 0, 53.0), "blick": Vector3(-1, 0, 0)}   ## Munitionskiste an der Ostwand
const MUNITION_PAUSE := 30.0
const LAMPENGELD := 750     ## Punkte für die geladenen Grubenlampen (Abzweig Kaue)
const SIEGEL_TISCH := 6.2   ## Holotisch im Privatlabor: so weit von der Nordwand, mittig (chefetage.gd)

var phase := Phase.START
var abschnitt := 0
var abschnitte_geschafft := 0
var stand := 0                     ## geschaffte Wellen bzw. geborgene Proben im aktuellen Abschnitt
var proben := 0
var schraenke: Array[Probenschrank] = []
var reaktorwesen: Reaktorwesen
var kraefte := {}                  ## genommene Kräfte (Runkarten) → true
var genommen: Array[String] = []
var karten: Array[Dictionary] = []
var kartenwahl: Kartenwahl
var munitionskiste: Kaufpunkt
var siegel: Kaufpunkt              ## Holotisch im Privatlabor: startet die Versiegelung
var sekunden := 0.0                ## gesendet bzw. versiegelt (Ziele auf Zeit)
var versiegelung := false          ## läuft die Versiegelung?
var bosswellen := 0                ## so viele Bosswellen sind gekommen
var route: Array = []              ## der Abschnitt je Etappe (Run.ABSCHNITTE, an einer Weggabelung der gewählte)
var turbine_laeuft := false        ## Abzweig Turbinenhalle: Hauptschalter umgelegt?

var _wahl: Array[Dictionary] = []  ## Weggabelung: {abschnitt, schott} je Möglichkeit

var _start := Run.START_PAUSE
var _ruhe := Run.LABOR_RUHE
var _extra := 0                    ## so viele Zombies kommen noch zusätzlich (Alarm, Helfer)
var _ende_in := 0.0
var _munition_ab := 0.0
var _boss_rest := 0                ## Spezialgegner der laufenden Bosswelle, die noch kommen
var _ausweis_frei := false
var _melden_in := 0.0


func _ready() -> void:
	super._ready()
	bosswellen_an = false   # der Run hat das Reaktorwesen und eigene Bosswellen
	statistik.merge({"run": true, "abschnitt": 0, "abschnitte": 0, "proben": 0, "geschafft": false})
	route = Run.ABSCHNITTE.duplicate()
	bunker.strom_abfangen = true   # der Hauptschalter fährt im Run die Turbine an (turbine_starten)
	bunker.stromhebel_gezogen.connect(turbine_starten)
	welle_beginnt.connect(_welle_beginnt)
	welle_endet.connect(_welle_geschafft)
	_schotte_sperren()
	_schraenke_aufstellen()
	_munitionskiste_aufstellen()
	_siegel_aufstellen()
	if bunker.ausweis_punkt:
		bunker.ausweis_punkt.pruefung = func(_sp: Spieler) -> String:
			return "" if _ausweis_frei else "Erst den Notruf senden"
	bunker.navigation_backen()


func _physics_process(delta: float) -> void:
	if vorbei:
		return
	if phase == Phase.LAGER:
		super._physics_process(delta)   # Wellen wie im Wellen-Modus, zählt auch die Zeit
		return
	statistik.zeit += delta
	_pruef_zeit -= delta
	if _pruef_zeit <= 0.0:
		_pruef_zeit = 1.0
		_nachzuegler_pruefen()
	match phase:
		Phase.START:
			_start -= delta
			if _start <= 0.0:
				_weiter(0)
		Phase.LABOR:
			if proben == 0 and _ruhe > 0.0 and _bereich_spieler() != BunkerPlan.STIMMLABOR:
				_ruhe -= delta   # erst Luft holen, im Labor geht es sofort los
			else:
				_nachschub(delta, Run.labor_max(stufe), Wellen.abstand(welle) * Run.LABOR_ABSTAND)
		Phase.AUFRAEUMEN:
			if lebend.is_empty():
				ziel_erfuellt()
		Phase.REAKTOR:
			# erst in der Halle selbst: Der Stollen davor gehört auch zum Bereich, dort bleibt es noch still
			var o := bunker.spieler.global_position
			if _bereich_spieler() == BunkerPlan.REAKTOR and (BunkerPlan.raum("reaktor").rechteck as Rect2).has_point(Vector2(o.x, o.z)):
				boss_wecken()
		Phase.BOSS:
			_nachschub(delta, Run.BOSS_BEGLEITER, Run.BOSS_ABSTAND)
		Phase.LADEN:
			_auf_zeit(delta, true)
		Phase.ANFAHREN:
			_auf_zeit(delta, turbine_laeuft)
		Phase.SENDEN:
			_senden(delta)
		Phase.SIEGEL:
			_versiegeln(delta)
		Phase.GESCHAFFT:
			_ende_in -= delta
			if _ende_in <= 0.0:
				_run_ende()


# --- Abschnitte ------------------------------------------------------------------------------------

## Der Abschnitt der Etappe i (ohne Angabe: der laufenden), an einer Weggabelung der gewählte.
func abschnitt_von(i := -1) -> Dictionary:
	return route[clampi(abschnitt if i < 0 else i, 0, route.size() - 1)]


## Aus diesem Bereich kommt man in die Etappe i.
func _herkunft(i: int) -> int:
	return BunkerPlan.EINGANG if i <= 0 else int(abschnitt_von(i - 1).bereich)


## Name der Etappe i für die Anzeige: vor einer Weggabelung steht dort noch „Gabelung“.
func name_von(i: int) -> String:
	if Run.wahl(i).size() > 1 and (i > abschnitt or (i == abschnitt and phase in [Phase.START, Phase.WAHL])):
		return "Gabelung"
	return abschnitt_von(i).name


## Weiter mit Etappe i: gibt es dort eine Weggabelung, stehen erst die Schotte zur Wahl.
func _weiter(i: int) -> void:
	var moeglich := Run.wahl(i)
	if moeglich.size() < 2:
		abschnitt_starten(i)
		return
	abschnitt = i
	stand = 0
	statistik.abschnitt = i
	laeuft = false
	phase = Phase.WAHL
	_wahl.clear()
	var herkunft := _herkunft(i)
	for a: Dictionary in moeglich:
		var erstes: Array = Run.wege(a, herkunft)[0]
		var s := _schott(erstes[0], erstes[1])
		var nummer := _wahl.size()
		_wahl.append({"abschnitt": a, "schott": s})
		if s:
			s.waehlbar(_wahl_text(a), weg_waehlen.bind(nummer))
	abschnitt_beginnt.emit(i)
	ansage.emit("Weggabelung · wähle dein Schott", FARBE)
	_ziel_melden()


## Was am Schott einer Weggabelung steht: wohin, was dort zu tun ist und welche Maschine dort steht.
func _wahl_text(a: Dictionary) -> String:
	var maschine: String = Zweige.ZWEIGE[a.maschine].maschine if Zweige.gibt_es(String(a.get("maschine", ""))) else ""
	if maschine == "":
		return tr("Weg wählen: %s · %s") % [tr(a.name), tr(a.auftrag)]
	return tr("Weg wählen: %s · %s · Maschine: %s") % [tr(a.name), tr(a.auftrag), tr(maschine)]


## Der Spieler hat an der Weggabelung die Möglichkeit k gewählt: Das andere Schott bleibt in diesem Run zu.
func weg_waehlen(k: int) -> void:
	if phase != Phase.WAHL or k < 0 or k >= _wahl.size():
		return
	route[abschnitt] = _wahl[k].abschnitt
	for j in _wahl.size():
		var s: Schott = _wahl[j].schott
		if j != k and s and not s.offen:
			s.sperren(tr("bleibt in diesem Run zu"))
	_wahl.clear()
	abschnitt_starten(abschnitt)


## Öffnet die Schotte in den Abschnitt i und startet sein Ziel.
func abschnitt_starten(i: int) -> void:
	abschnitt = i
	stand = 0
	statistik.abschnitt = i
	var a := abschnitt_von(i)
	statistik.ort = a.name
	for paar: Array in Run.wege(a, _herkunft(i)):
		var w := _schott(paar[0], paar[1])
		if w:
			w.oeffnen()
	if a.get("korb", false):
		_korb_bereit()
	laeuft = false
	match int(a.ziel):
		Run.Ziel.HALTEN:
			phase = Phase.LAGER
			_pause = Wellen.PAUSE_ERSTE
		Run.Ziel.BERGEN:
			phase = Phase.LABOR
			welle = Run.labor_welle(0)
			statistik.welle = welle
			_ruhe = Run.LABOR_RUHE
			_bis_naechster = 2.0
			laeuft = true
			bunker.spieler.tarnung.neu_wittern()
		Run.Ziel.BOSS:
			phase = Phase.REAKTOR
			munitionskiste.aktiv = true
		Run.Ziel.LADEN, Run.Ziel.ANFAHREN:
			phase = Phase.LADEN if int(a.ziel) == Run.Ziel.LADEN else Phase.ANFAHREN
			welle = Run.LADEN_WELLE if phase == Phase.LADEN else Run.ANFAHREN_WELLE
			statistik.welle = welle
			sekunden = 0.0
			turbine_laeuft = false
			_bis_naechster = 2.0
			laeuft = true
			bunker.spieler.tarnung.neu_wittern()
		Run.Ziel.SENDEN, Run.Ziel.SIEGEL:
			phase = Phase.SENDEN if int(a.ziel) == Run.Ziel.SENDEN else Phase.SIEGEL
			welle = Run.SENDEN_WELLE if phase == Phase.SENDEN else Run.SIEGEL_WELLE
			statistik.welle = welle
			sekunden = 0.0
			_bis_naechster = 2.0
			laeuft = true
			if phase == Phase.SIEGEL:
				_ausweis_geben()   # falls er im Leitstand liegen geblieben ist
				siegel.aktiv = true
	abschnitt_beginnt.emit(i)
	ansage.emit(tr("Abschnitt %d · %s") % [i + 1, tr(a.auftrag)], FARBE)
	_ziel_melden()


func _welle_beginnt(n: int) -> void:
	if phase == Phase.LAGER:
		stand = n - 1
		_ziel_melden()


func _welle_geschafft(n: int) -> void:
	if phase != Phase.LAGER:
		return
	stand = n
	if n >= int(abschnitt_von().menge):
		ziel_erfuellt()
	else:
		_ziel_melden()


## Ziel des Abschnitts erfüllt und kein Zombie mehr da: Karten ziehen und zeigen.
func ziel_erfuellt() -> void:
	abschnitte_geschafft = abschnitt + 1
	statistik.abschnitte = abschnitte_geschafft
	laeuft = false
	phase = Phase.KARTEN
	ansage.emit(tr("%s geschafft") % tr(abschnitt_von().name), Color(0.5, 1.0, 0.55))
	abschnitt_beginnt.emit(abschnitt)   # Anzeige: Abschnitt abhaken
	karten = Runkarten.ziehen(_zufall, lage(), genommen, Run.KARTEN)
	karten_gezogen.emit(karten)
	if karten.is_empty():
		karte_gewaehlt({})
		return
	kartenwahl = Kartenwahl.new().zeigen(karten)
	kartenwahl.gewaehlt.connect(karte_gewaehlt)
	bunker.add_child(kartenwahl)
	ziel_geaendert.emit("Wähle eine Karte")


func karte_gewaehlt(k: Dictionary) -> void:
	kartenwahl = null
	if not k.is_empty():
		karte_anwenden(k)
	for w in bunker.spieler.arsenal.waffen:
		w.munition_auffuellen()
	_weiter(abschnitt + 1)


## Was der Spieler gerade hat (für Runkarten.ziehen).
func lage() -> Dictionary:
	var sp := bunker.spieler
	var w := sp.waffe
	return {
		"waffe": w.daten if w else null,
		"aufsaetze": w.aufsaetze if w else [],
		"resonanz": w.resonanz if w else "",
		"resonanz_stufe": w.resonanz_stufe if w else 0,
		"module": sp.anzug.belegt,
		"plaetze": sp.anzug.plaetze,
		"abschnitt": abschnitt,
	}


func karte_anwenden(k: Dictionary) -> void:
	var sp := bunker.spieler
	var id: String = k.id
	match String(k.art):
		"kraft":
			genommen.append(id)
			kraefte[id] = true
			match id:
				"kopfjaeger":
					sp.kopfschuss_faktor += 0.25
				"flinke_haende":
					sp.nachlade_faktor /= 1.2
				"dickes_fell":
					sp.gesundheit.maximum += 25.0
					sp.gesundheit.heilen(25.0)
				"leichtfuss":
					sp.sprint_faktor += 0.1
		"aufsatz":
			var a: String = k.wert
			if sp.waffe and Aufsaetze.passt(a, sp.waffe.daten) == "":
				sp.waffe.aufsatz_anbringen(a)
		"modul":
			sp.modul_einsetzen(String(k.wert))
		"resonanz":
			var r: Array = k.wert
			if sp.waffe:
				sp.waffe.resonanz_setzen(String(r[0]), int(r[1]))
		"punkte":
			bunker.konto.gutschrift(int(k.wert))
	Steuerung.melden("%s: %s" % [tr(k.name), tr(k.text)])


# --- Labor -----------------------------------------------------------------------------------------

func _schraenke_aufstellen() -> void:
	var bau := bunker.bau
	var ebene_vorher := bau.ebene
	bau.ebene = Bunker.ebene_von(BunkerPlan.STIMMLABOR)
	var mit_probe: Array[int] = []
	for i in SCHRAENKE_ROH.size():
		mit_probe.append(i)
	mit_probe.shuffle()
	mit_probe.resize(int(Run.abschnitt(1).menge))
	for i in SCHRAENKE_ROH.size():
		var roh: Dictionary = SCHRAENKE_ROH[i]
		var blick: Vector3 = roh.blick
		var wand := BunkerPlan.wand_hinter(BunkerPlan.strecken(roh.ort), blick)
		var s := Probenschrank.new()
		bunker.add_child(s)
		s.aufstellen(bau, wand, blick, i in mit_probe)
		s.geborgen.connect(_probe_geborgen)
		schraenke.append(s)
	bau.ebene = ebene_vorher


func _probe_geborgen(s: Probenschrank) -> void:
	if phase != Phase.LABOR:
		return
	proben += 1
	stand = proben
	statistik.proben = proben
	welle = Run.labor_welle(proben)
	statistik.welle = welle
	_ruhe = 0.0
	Tarnung.laerm(get_tree(), s.global_position, Run.PROBE_LAERM)
	var menge: int = abschnitt_von().menge
	if proben >= menge:
		phase = Phase.AUFRAEUMEN
		_extra = 0
		ansage.emit("Alle Proben geborgen", FARBE)
	else:
		_extra += Run.PROBE_ALARM
		ansage.emit(tr("Probe %d von %d · Alarm") % [proben, menge], Color(1.0, 0.45, 0.35))
	_ziel_melden()


# --- Abzweige: Kaue und Turbinenhalle --------------------------------------------------------------

## Ziel auf Zeit in Akt 1: Zombies rücken ohne Pause nach, der Fortschritt läuft nur im Bereich des Abschnitts.
func _auf_zeit(delta: float, es_laeuft: bool) -> void:
	if es_laeuft:
		var a := abschnitt_von()
		_nachschub(delta, Run.labor_max(stufe), Wellen.abstand(welle) * Run.LABOR_ABSTAND)
		if _bereich_spieler() == int(a.bereich):
			sekunden += delta
			stand = Run.prozent_von(a, sekunden)
			if sekunden >= float(a.menge):
				_zeit_erfuellt()
				return
	_melden_alle(delta)


func _zeit_erfuellt() -> void:
	var turbine := phase == Phase.ANFAHREN
	phase = Phase.AUFRAEUMEN
	stand = 100
	_extra = 0
	if turbine:
		bunker.licht.strom_an()
		Effekte.klang_bei(bunker, Klang.strom(), bunker.licht.generator, 0.0)
		ansage.emit("Die Turbine läuft · der Strom ist an", FARBE)
	else:
		bunker.konto.gutschrift(LAMPENGELD)
		ansage.emit(tr("Die Grubenlampen sind geladen · %d Punkte Lampengeld") % LAMPENGELD, FARBE)
	_ziel_melden()


## Hauptschalter in der Turbinenhalle umgelegt: Die Turbine läuft an, der Lärm lockt alles an.
func turbine_starten() -> void:
	if phase != Phase.ANFAHREN or turbine_laeuft:
		return
	turbine_laeuft = true
	_bis_naechster = 1.0
	Tarnung.laerm(get_tree(), bunker.licht.generator, Run.TURBINE_LAERM)
	Effekte.klang_bei(bunker, Klang.maschine("hochlauf"), bunker.licht.generator, 2.0, 0.7)
	bunker.spieler.erschuettern(0.5)
	ansage.emit("Die Turbine läuft an · halte die Turbinenhalle", FARBE)
	_ziel_melden()


# --- Reaktorhalle ----------------------------------------------------------------------------------

func _munitionskiste_aufstellen() -> void:
	var bau := bunker.bau
	var ebene_vorher := bau.ebene
	bau.ebene = Bunker.ebene_von(BunkerPlan.REAKTOR)
	var blick: Vector3 = MUNITION_ROH.blick
	var wand := BunkerPlan.wand_hinter(BunkerPlan.strecken(MUNITION_ROH.ort), blick)
	var drehung := rad_to_deg(atan2(blick.x, blick.z))
	var ort := wand + blick * 0.4
	bau.block(ort + Vector3(0, 0.3, 0), Vector3(1.1, 0.6, 0.7), Stoffe.metall(Color(0.22, 0.27, 0.16), 0.6, 0.4), true, drehung)
	bau.block(ort + Vector3(0, 0.62, 0), Vector3(1.14, 0.06, 0.74), Stoffe.warnstreifen(), false, drehung)
	var schild := Label3D.new()
	schild.text = "MUNITION"
	schild.font_size = 48
	schild.pixel_size = 0.004
	schild.outline_size = 8
	schild.modulate = Color(0.95, 0.85, 0.5)
	schild.position = ort + Vector3(0, 0.35, 0) + blick * 0.36
	schild.rotation.y = deg_to_rad(drehung)
	schild.layers = bau.ebene
	Schilder.gestalten(schild, "schablone", schild.modulate)   # auf die Kiste gesprüht
	bunker.add_child(schild)
	bau.ebene = ebene_vorher
	munitionskiste = Kaufpunkt.new().einrichten("Munition auffüllen", 0, null, 2.2)
	munitionskiste.position = ort + Vector3(0, 0.9, 0)
	munitionskiste.aktiv = false
	munitionskiste.pruefung = func(sp: Spieler) -> String:
		if sp.waffe == null or sp.waffe.munition_voll():
			return "Munition ist voll"
		var rest: float = _munition_ab - float(statistik.zeit)
		return tr("Wieder bereit in %d s") % ceili(rest) if rest > 0.0 else ""
	munitionskiste.benutzt.connect(func(sp: Spieler):
		sp.waffe.munition_auffuellen()
		_munition_ab = float(statistik.zeit) + MUNITION_PAUSE
		Effekte.klang_bei(bunker, Klang.magazin_rein(), munitionskiste.global_position, 0.0))
	bunker.add_child(munitionskiste)


## Der Spieler betritt die Halle: das Reaktorwesen erwacht hinter dem Kern.
func boss_wecken() -> void:
	phase = Phase.BOSS
	welle = Run.BOSS_WELLE
	statistik.welle = welle
	laeuft = true
	_bis_naechster = Run.BOSS_ABSTAND
	var z := Zombie.new().einrichten(Reaktorwesen.werte(stufe, bunker.spieler))
	reaktorwesen = Reaktorwesen.ausstatten(z, stufe)
	bunker.add_child(z)
	z.sofort_da(BunkerPlan.strecken(BOSS_ROH))
	z.verletzt.connect(_verletzt)
	z.gestorben.connect(_boss_tot)
	reaktorwesen.helfer_rufen.connect(_helfer)
	boss = z
	boss_erscheint.emit(z)
	ansage.emit("Das Reaktorwesen erwacht", Reaktorwesen.KERN)
	_ziel_melden()


func _helfer(anzahl: int) -> void:
	_extra += anzahl
	_bis_naechster = 0.3
	ansage.emit("Das Reaktorwesen ruft Hilfe", Color(1.0, 0.45, 0.35))


## Das Reaktorwesen stirbt: Der Kern reißt alle übrigen Zombies mit, danach geht es mit Akt 2 weiter (Karten, Förderkorb).
func _boss_tot(_z: Zombie, zone: StringName) -> void:
	statistik.kills += 1
	if zone == &"kopf":
		statistik.kopfschuesse += 1
	if abschnitt >= Run.anzahl() - 1:
		_geschafft("Das Reaktorwesen ist besiegt")
		return
	phase = Phase.AUFRAEUMEN
	laeuft = false
	_extra = 0
	_alle_erledigen()
	ansage.emit("Das Reaktorwesen ist besiegt", Color(0.5, 1.0, 0.55))
	_ziel_melden()


## Letztes Ziel erfüllt: alle übrigen Zombies fallen um, nach vier Sekunden kommt das Endbild.
func _geschafft(text: String) -> void:
	phase = Phase.GESCHAFFT
	abschnitte_geschafft = Run.anzahl()
	statistik.abschnitte = abschnitte_geschafft
	statistik.geschafft = true
	laeuft = false
	_extra = 0
	_boss_rest = 0
	_ende_in = 4.0
	_alle_erledigen()
	abschnitt_beginnt.emit(abschnitt)
	ansage.emit(text, Color(0.5, 1.0, 0.55))
	ziel_geaendert.emit("Run geschafft")


func _alle_erledigen() -> void:
	for z: Zombie in lebend.duplicate():
		if is_instance_valid(z) and not z.ist_tot():
			z.treffer(z.leben + 1.0, &"koerper", z.global_position, Vector3.UP)


# --- Akt 2: Leitstand und Privatlabor --------------------------------------------------------------

## Notstrom an und Förderkorb in Betrieb (im Run kann man ihn nicht kaufen).
func _korb_bereit() -> void:
	var korb := bunker.foerderkorb
	if korb == null or korb.zustand != Foerderkorb.Zustand.GESPERRT:
		return
	bunker.licht.strom_an()
	korb.instandsetzen()


func _etage_spieler() -> int:
	return BunkerPlan.etage_von(bunker.spieler.global_position.y)


## Notruf: läuft nur, solange der Spieler im Leitstand steht; Zombies kommen, sobald er oben ist.
func _senden(delta: float) -> void:
	if _etage_spieler() >= int(abschnitt_von().etage):
		_nachschub(delta, Run.oben_max(stufe), Wellen.abstand(welle) * Run.LABOR_ABSTAND)
	if _bereich_spieler() == BunkerPlan.LEITSTAND:
		sekunden += delta
		stand = Run.prozent(abschnitt, sekunden)
		if sekunden >= float(abschnitt_von().menge):
			notruf_gesendet()
			return
	_melden_alle(delta)


func notruf_gesendet() -> void:
	phase = Phase.AUFRAEUMEN
	stand = 100
	_extra = 0
	_ausweis_geben()
	ansage.emit("Notruf gesendet · der Ausweis der Bunkerleitung gehört dir", FARBE)
	_ziel_melden()


## Gibt den Ausweis der Bunkerleitung frei und steckt ihn gleich ein: Der Förderkorb fährt dann bis zur Chefetage.
func _ausweis_geben() -> void:
	_ausweis_frei = true
	var k := bunker.ausweis_punkt
	if k and is_instance_valid(k) and k.aktiv:
		k.benutzen(bunker.spieler)
	elif bunker.foerderkorb and not bunker.foerderkorb.ausweis:
		bunker.foerderkorb.ausweis_nehmen()


## Versiegelung: Zombies kommen, sobald man auf der Chefetage ist; der Fortschritt läuft nur im Privatlabor.
func _versiegeln(delta: float) -> void:
	if _etage_spieler() >= int(abschnitt_von().etage):
		_nachschub(delta, Run.oben_max(stufe), Wellen.abstand(welle) * Run.LABOR_ABSTAND)
	if versiegelung and _bereich_spieler() == BunkerPlan.PRIVATLABOR:
		sekunden += delta
		stand = Run.prozent(abschnitt, sekunden)
		var dauer := float(abschnitt_von().menge)
		while bosswellen < Run.BOSSWELLEN.size() and sekunden >= float(Run.BOSSWELLEN[bosswellen]) * dauer:
			bosswelle()
		if sekunden >= dauer:
			_geschafft("Schacht 9 ist versiegelt")
			return
	_melden_alle(delta)


func versiegeln_starten() -> void:
	if phase != Phase.SIEGEL or versiegelung:
		return
	versiegelung = true
	siegel.aktiv = false
	Tarnung.laerm(get_tree(), siegel.global_position, Run.PROBE_LAERM)
	ansage.emit("Versiegelung läuft · halte das Privatlabor", FARBE)
	_ziel_melden()


## Bosswelle: ein Schub Spezialgegner, laut angekündigt.
func bosswelle() -> void:
	bosswellen += 1
	_boss_rest += Run.BOSSWELLE
	_bis_naechster = 0.3
	Tarnung.laerm(get_tree(), siegel.global_position, 60.0)
	ansage.emit(tr("Bosswelle %d von %d") % [bosswellen, Run.BOSSWELLEN.size()], Color(1.0, 0.45, 0.35))


func _melden_alle(delta: float) -> void:
	_melden_in -= delta
	if _melden_in <= 0.0:
		_melden_in = 0.5
		_ziel_melden()


func _siegel_aufstellen() -> void:
	var raum := BunkerPlan.raum("privatlabor")
	var r: Rect2 = raum.rechteck
	siegel = Kaufpunkt.new().einrichten("Schacht 9 versiegeln", 0, null, 2.8)
	siegel.position = Vector3(r.get_center().x, float(raum.y) + 1.1, r.position.y + SIEGEL_TISCH)
	siegel.aktiv = false
	siegel.benutzt.connect(func(_sp: Spieler): versiegeln_starten())
	bunker.add_child(siegel)


func _run_ende() -> void:
	vorbei = true
	laeuft = false
	statistik.punkte = bunker.konto.verdient
	partie_vorbei.emit(statistik)


func spieler_gestorben() -> void:
	if phase == Phase.GESCHAFFT:
		_run_ende()   # gewonnen ist gewonnen
		return
	if kartenwahl:
		kartenwahl.queue_free()
		kartenwahl = null
	super.spieler_gestorben()


# --- Zombies ---------------------------------------------------------------------------------------

## Schickt ohne Wellenpause Zombies nach, solange weniger als max_lebend da sind; zusätzliche (Alarm, Helfer) schneller.
func _nachschub(delta: float, max_lebend: int, abstand: float) -> void:
	_bis_naechster -= delta
	if _bis_naechster > 0.0:
		return
	if _boss_rest > 0:
		var art: String = Run.BOSSWELLE_ARTEN[_zufall.randi() % Run.BOSSWELLE_ARTEN.size()]
		if _spawne(art):
			_boss_rest -= 1
			_bis_naechster = 0.8
		else:
			_bis_naechster = 0.5
		return
	if _extra > 0 and lebend.size() < max_lebend + _extra:
		if _spawne():
			_extra -= 1
			_bis_naechster = 0.6
		else:
			_bis_naechster = 0.5
	elif lebend.size() < max_lebend:
		_bis_naechster = abstand * _zufall.randf_range(0.7, 1.3) if _spawne() else 0.5


## Kräfte aus den Karten: mehr Punkte (Kopfgeld).
func _verletzt(z: Zombie, zone: StringName, menge: float, toedlich: bool) -> void:
	super._verletzt(z, zone, menge, toedlich)
	if kraefte.has("kopfgeld"):
		bunker.konto.gutschrift(roundi(Konto.wert(zone, toedlich) * Runkarten.KOPFGELD))


## Kräfte aus den Karten: Heilung (Blutdurst) und platzende Zombies (Kettenreaktion).
func _gestorben(z: Zombie, zone: StringName) -> void:
	super._gestorben(z, zone)
	if kraefte.has("blutdurst"):
		bunker.spieler.gesundheit.heilen(Runkarten.BLUTDURST)
	if kraefte.has("kettenreaktion"):
		_platzen.call_deferred(z.global_position + Vector3(0, 1.0, 0), z.max_leben * Runkarten.KETTE_ANTEIL)


func _platzen(ort: Vector3, schaden: float) -> void:
	if not is_inside_tree():
		return
	Effekte.klang_bei(bunker, Klang.einschlag(), ort, 2.0, 0.6)
	var blitz := OmniLight3D.new()
	blitz.light_color = Color(1.0, 0.55, 0.2)
	blitz.light_energy = 6.0
	blitz.omni_range = Runkarten.KETTE_WEITE * 1.6
	bunker.add_child(blitz)
	blitz.global_position = ort
	var t := blitz.create_tween()
	t.tween_property(blitz, "light_energy", 0.0, 0.35)
	t.tween_callback(blitz.queue_free)
	var ziele: Array[Zombie] = lebend.duplicate()
	if is_instance_valid(boss):
		ziele.append(boss)
	for z in ziele:
		if is_instance_valid(z) and not z.ist_tot() and z.global_position.distance_to(ort) < Runkarten.KETTE_WEITE + 1.0:
			z.treffer(schaden, &"koerper", z.global_position, (z.global_position - ort).normalized())


# --- Hilfen ----------------------------------------------------------------------------------------

## Was gerade zu tun ist (für die Anzeige).
func ziel_text() -> String:
	match phase:
		Phase.START:
			return "Gleich werden die Schotte freigegeben"
		Phase.WAHL:
			if _wahl.size() >= 2:
				return tr("Weggabelung · wähle am Schott: %s oder %s") % [tr(_wahl[0].abschnitt.name), tr(_wahl[1].abschnitt.name)]
		Phase.LADEN:
			if _bereich_spieler() != BunkerPlan.KAUE:
				return tr("Zurück in die Kaue · Lampen %d %%") % stand
		Phase.ANFAHREN:
			if not turbine_laeuft:
				return "Leg den Hauptschalter in der Turbinenhalle um"
			if _bereich_spieler() != BunkerPlan.TURBINE:
				return tr("Zurück in die Turbinenhalle · Turbine %d %%") % stand
		Phase.KARTEN:
			return "Wähle eine Karte"
		Phase.REAKTOR:
			return "Geh in die Reaktorhalle · Munitionskiste an der Ostwand"
		Phase.BOSS:
			return abschnitt_von().auftrag
		Phase.AUFRAEUMEN:
			if int(abschnitt_von().ziel) == Run.Ziel.BOSS:
				return "Erledige die letzten Zombies"
		Phase.SENDEN:
			if _etage_spieler() < int(abschnitt_von().etage):
				return "Fahr mit dem Förderkorb zur Hängebank"
			if _bereich_spieler() != BunkerPlan.LEITSTAND:
				return tr("Zurück in den Leitstand · Notruf %d %%") % stand
		Phase.SIEGEL:
			if _etage_spieler() < int(abschnitt_von().etage):
				return "Fahr mit dem Förderkorb zur Chefetage"
			if not versiegelung:
				return "Starte die Versiegelung am Holotisch im Privatlabor"
			if _bereich_spieler() != BunkerPlan.PRIVATLABOR:
				return tr("Zurück ins Privatlabor · Versiegelung %d %%") % stand
		Phase.GESCHAFFT:
			return "Run geschafft"
	return Run.ziel_text_von(abschnitt_von(), stand)


func _ziel_melden() -> void:
	ziel_geaendert.emit(ziel_text())


func _bereich_spieler() -> int:
	return BunkerPlan.bereich_von(bunker.spieler.global_position)


func _schott(von: int, nach: int) -> Schott:
	for s in bunker.schotte:
		if (s.von == von and s.nach == nach) or (s.von == nach and s.nach == von):
			return s
	return null


## Die Schotte auf allen Wegen öffnet nur der Run (an einer Weggabelung das, das man wählt).
func _schotte_sperren() -> void:
	for paar: Array in Run.alle_schotte():
		var s := _schott(paar[0], paar[1])
		if s:
			s.sperren(tr("öffnet nur der Run"))
	# die Zahnradrampe hinauf zur Zeche gehört nicht zum Run
	var rampe := _schott(BunkerPlan.BRECHER, BunkerPlan.WAGENHALLE)
	if rampe:
		rampe.sperren(tr("bleibt in diesem Run zu"))
