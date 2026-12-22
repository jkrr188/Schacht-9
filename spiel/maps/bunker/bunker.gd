class_name Bunker
extends Node3D
## Hauptszene: baut den Forschungsbunker aus dem Grundriss (BunkerPlan), richtet Licht, Nebel und
## Wegfindung ein und startet eine Partie im Wellen-Modus (Regie) oder einen Run (RunRegie, Steuerung.modus).

const MUNITION_PREIS := 250

## Zechenkolonie unter Tage (maps/bunker/kolonie/): eine Etage mit eigenem Grundriss (KoloniePlan) statt der drei
## Etagen des Bunkers. Grube, Zeche und Chefetage samt ihrer Systeme gibt es dann nicht (Abfrage über BunkerPlan.kolonie).
@export var kolonie := false

## Eine Sicherung wurde aufgehoben (anzahl = so viele hat man jetzt); die Waffenkammer braucht BunkerPlan.SICHERUNGEN.
signal sicherung_gefunden(anzahl: int)
signal stromhebel_gezogen            ## nur mit strom_abfangen (Run: Der Hauptschalter fährt erst die Turbine an)

var bau: Bau
var licht: Beleuchtung
var konto := Konto.new()
var spieler: Spieler
var hud: Hud
var regie: Regie
var schotte: Array[Schott] = []
var wandkaeufe: Array[Wandkauf] = []
var werkbank: Werkbank
var resonanzkammer: Resonanzkammer
var anzugstation: Anzugstation
var rohrpost: Rohrpost
var talente: Talente         ## Skilltree-Knoten, die während der Partie wirken (skilltree/talente.gd)
var strom_abfangen := false  ## der Stromhebel schaltet nicht selbst, sondern meldet nur (stromhebel_gezogen)
var schicht: Schichtwerk     ## Marke und Ausbauten der Schicht in der Kristallgrube (schicht/schichtwerk.gd)
var grusel: Grubengrusel     ## Lauernde, Schreckmomente, Ereignisse der Grube, Strom-Show (grusel/grubengrusel.gd)
var quest: Questwerk         ## Geheimquest „Die letzte Schicht“ mit Obersteiger und Mutterader (quest/questwerk.gd)
var schichtwechsel: Schichtwechsel   ## Akte und Schichtwechsel in Bajos Börse, nur in der Zechenkolonie (kolonie/schichtwechsel.gd)
var chor: Chorwerk           ## Geschichte „Der Chor“: Chor-Pegel und Kapitel, nur im Wellenmodus (quest/chorwerk.gd)
var verwaltung: Zechengrusel ## Verwaltungs-Grusel der Zeche: Telefone, Durchsagen, Fernschreiber, Kameras (grusel/)
var einstiege: Array[Einstieg] = []
var offen := {BunkerPlan.EINGANG: true}   ## freigeschaltete Bereiche
var umgebung: Environment

var bahn: Grubenbahn           ## Grubenbahn der Kristallgrube (fahrzeuge/grubenbahn.gd), fährt den Gleisring
var seilbahn: Seilbahn         ## Gondel über den Kristallkrater (fahrzeuge/seilbahn.gd)
var foerderkorb: Foerderkorb   ## fährt zwischen Schachthalle und Hängebank (maps/bunker/foerderkorb.gd)
var ausweis_punkt: Kaufpunkt   ## Ausweis der Bunkerleitung im Leitstand (im Run gibt ihn erst der Notruf frei)
var geheimtueren: Array[Geheimtuer] = []   ## versteckte Türen (Bücherregal vor dem Pokerraum); zu = Wand im Navigationsnetz
const Klub = preload("res://maps/bunker/markt/klub.gd")
var nacht: Langnacht
var klub: Klub
var nebenraeume: Nebenraeume
var zahlenschloss: Zahlenschloss
var sammlung: Sammlung   ## zählt Wichtel, Notizen und die Schießbude (maps/bunker/leben.gd)   ## Zahlenpad der Geheimkammer im Labor (maps/bunker/geheimkammer.gd)
var drohne: Waechterdrohne    ## Prototyp aus dem Privatlabor, begleitet den Spieler (spieler/waechterdrohne.gd)
var sicherungen := 0          ## aufgehobene Sicherungen (öffnen zusammen mit Punkten die Waffenkammer)
## Feste Stellen der Einrichtung, auf die sich spätere Schritte beziehen (Theke der Kantine, Gabelstapler …): Name → Ort.
## Die Räume tragen sie beim Bauen ein, leben.gd stellt darauf, was man anfassen kann.
var anker := {}
## Tiefen des gewölbten Felses je Raum (Felshaut), damit Einschläge auf dem Fels sitzen und nicht dahinter.
var fels: Array[Array] = []

var _boden_y := 0.0          ## Bodenhöhe des Raums, der gerade gebaut wird (obere Etage: BunkerPlan.ETAGE_HOEHE)
var _navigation: NavigationRegion3D
var _backt := false
var _nochmal_backen := false
var _sonden: Array[ReflectionProbe] = []
var lichtblick: Lichtblick   ## schaltet Lampen hinter Wänden ab (spart Grafikleistung)
var raumschlaf: Raumschlaf   ## legt Bereiche schlafen, die mehr als einen Schritt vom Spieler weg sind
var _hall: Array[Dictionary] = []          ## Geräusche der Umgebung: {zeit, klang, orte}
var _zufall := RandomNumberGenerator.new()


## Render-Ebene eines Bereichs: Ebenen 4 bis 9, die Werkstatt auf 11 (Ebene 10 gehört den Zombies), die obere Etage 12 bis 14,
## die Bereiche der Erweiterung 15 bis 20 (damit sind alle 20 Ebenen belegt).
## Die Bereiche der Chefetage teilen sich die Ebene eines Bereichs der unteren Etage (BunkerPlan.TEILT).
static func ebene_von(bereich: int) -> int:
	bereich = BunkerPlan.TEILT.get(bereich, bereich)
	var bit := 3 + bereich
	if bit >= 9:
		bit += 1
	return 1 << bit


## Bereich zu einer Render-Ebene (Maske eines Modells oder einer Lampe, ohne die allgemeinen Ebenen) in der Höhe y:
## Teilen sich zwei Bereiche die Ebene (BunkerPlan.TEILT), entscheidet die Etage. -1, wenn die Maske keinen Bereich nennt.
static func bereich_der_ebene(maske: int, y: float) -> int:
	maske &= ~Beleuchtung.ALLGEMEIN
	if maske == 0 or (maske & (maske - 1)) != 0:
		return -1
	var etage := BunkerPlan.etage_von(y)
	var treffer := -1
	for b in BunkerPlan.NAMEN.size():
		if ebene_von(b) == maske:
			if BunkerPlan.etage_des_bereichs(b) == etage:
				return b
			treffer = b if treffer < 0 else treffer
	return treffer


## Render-Ebene am Ort (0 außerhalb aller Räume). Für den Lichtmesser: Lampen leuchten nur in ihrem Bereich.
static func ebene_bei(ort: Vector3) -> int:
	var bereich := BunkerPlan.bereich_von(ort)
	return ebene_von(bereich) if bereich >= 0 else 0


func _ready() -> void:
	if kolonie:
		Raumvorrat.wuerfeln()   # welche Räume heute auf den Bauplätzen stehen (kolonie/raumvorrat.gd)
	BunkerPlan.plan_setzen(kolonie)
	_zufall.randomize()
	Klang.raum_hall()
	bau = Bau.new(self)
	licht = Beleuchtung.new(bau)
	licht.stimmung = true   # Lichtinseln statt Flutlicht, auch mit Strom (Lichtstimmung)
	add_child(licht)
	_umgebung()
	for i in BunkerPlan.RAEUME.size():
		if not BunkerPlan.RAEUME[i].has("variante"):   # Bauplätze der Kolonie baut der Umbau, alle Räume übereinander
			Stoffe.boden = Stoffe.boden_von(BunkerPlan.RAEUME[i])
			_raum(i)
	Stoffe.boden = NAN
	var huelle := get_child_count()   # bis hier Raumhülle, danach Einrichtung (schläft mit ihrem Bereich, Raumschlaf)
	Leben.sammlung_anlegen(self)
	if kolonie:
		Kolonie.new(self).alles()   # Zechenkolonie (kolonie/)
	else:
		Kristallgrube.new(self).alles()
		Ruestkammer.new(self).alles()
		Zeche.new(self).alles()   # mittlere Etage (zeche/)
		Chefetage.new(self).alles()
		Geheimkammer.new(self).alles()
	nebenraeume = Nebenraeume.new(self)
	nebenraeume.bauen()
	if not kolonie:
		Leitsystem.new(self).alles()
		Fundstuecke.new(self).alles()
	rohrpost = Rohrpost.new()
	add_child(rohrpost)
	rohrpost.aufstellen(self)
	var einrichtung: Array[Node] = get_children().slice(huelle)
	_schotte()
	_einstiege()
	einrichtung.append_array(einstiege)
	einrichtung.append_array(_felshaut(huelle))
	einrichtung.append_array(Spuren.streuen(self, ebene_von))
	Fuhrpark.aufstellen(self)   # nach den Schotten und außerhalb der Einrichtung: Fahrzeuge schlafen nicht mit einem Raum
	_navigation_anlegen()
	Grafik.anwenden(get_tree(), Steuerung.grafik_stufe)
	Klang.vorbereiten()
	for etage: int in ([1] if kolonie else [0, 1, 2]):
		ZombieKoerper.vorbauen(etage)
	spieler = Spieler.new()
	_skilltree_anwenden()
	spieler.start_waffe = Steuerung.startwaffe_daten()
	spieler.position = BunkerPlan.START
	add_child(spieler)
	spieler.gestorben.connect(_spieler_gestorben)
	spieler.lichtmesser.ebene_bei = ebene_bei
	spieler.add_child(Schwebstaub.new())
	if anzugstation:
		anzugstation.verbinden(spieler.anzug)
	lichtblick = Lichtblick.new()
	add_child(lichtblick)
	lichtblick.einrichten(self, spieler)
	raumschlaf = Raumschlaf.new()
	add_child(raumschlaf)
	raumschlaf.einrichten(self, spieler, einrichtung, _sonden, schotte)
	lichtblick.schlaf = raumschlaf
	add_child(Klangregie.new(BunkerPlan.RAEUME))   # Hall je Raum, Boden für Schritte, Geräusche der Ferne
	match Steuerung.modus:
		Steuerung.RUN:
			regie = RunRegie.new(self)
		Steuerung.GEISTER:
			regie = Geisterregie.new(self)   # Gruselmodus: dunkel, Kopflampe, Stromausfälle (modi/geisterschicht/)
		_:
			regie = Regie.new(self)
	add_child(regie)
	regie.partie_vorbei.connect(_splitter_abrechnen)   # vor dem HUD, damit das Endbild die Splitter kennt
	regie.welle_beginnt.connect(_granaten_nachschub)
	talente = Talente.new()
	add_child(talente)
	talente.einrichten(self)
	schicht = Schichtwerk.new()
	add_child(schicht)
	schicht.einrichten(self)
	hud = Hud.new()
	add_child(hud)
	hud.verbinden(spieler.waffe)
	hud.verbinden_partie(self)
	hud.add_child(Schichtzettel.new().verbinden(schicht))
	grusel = Grubengrusel.new().einrichten(self)
	add_child(grusel)
	quest = Questwerk.new().einrichten(self)
	add_child(quest)
	chor = Chorwerk.new().einrichten(self)
	add_child(chor)
	verwaltung = Zechengrusel.new().einrichten(self)
	add_child(verwaltung)
	if Steuerung.modus == Steuerung.WELLEN:
		klub = Klub.new()
		add_child(klub)
		klub.starten(self)
		nacht = Langnacht.new()
		add_child(nacht)
		nacht.starten(self)
	licht.strom_ist_an.connect(_strom_ist_an)
	licht.strom_kommt.connect(_belichtung_fangen)
	if kolonie:
		licht.strom_an()   # die Kolonie hat keinen Hauptschalter: Laternen und Fenster brennen von Anfang an
		if Steuerung.modus == Steuerung.WELLEN:
			schichtwechsel = Schichtwechsel.new().einrichten(self)
			add_child(schichtwechsel)
		(anker.umbau as Umbau).starten()
	if not kolonie and Steuerung.modus == Steuerung.WELLEN and ("--einfahrt" in OS.get_cmdline_user_args() or (DisplayServer.get_name() != "headless" and OS.get_cmdline_user_args().is_empty())):
		preload("res://maps/bunker/einfahrt.gd").new().abfahrt(self)
	else:
		nebenraeume.start()


func _exit_tree() -> void:
	Tonband.schweigen(self)


func _process(delta: float) -> void:
	for h in _hall:
		h.zeit -= delta
		if h.zeit <= 0.0:
			h.zeit = _zufall.randf_range(h.abstand.x, h.abstand.y)
			_umgebungsklang(h)


# --- Umgebung ----------------------------------------------------------------------------------

func _umgebung() -> void:
	var u := Environment.new()
	u.background_mode = Environment.BG_COLOR
	u.background_color = Color(0.01, 0.012, 0.015)
	u.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	u.ambient_light_color = Color(0.32, 0.38, 0.48)
	u.ambient_light_energy = 0.25
	u.tonemap_mode = Environment.TONE_MAPPER_AGX
	u.tonemap_exposure = 1.1
	u.sdfgi_enabled = true
	u.sdfgi_use_occlusion = true
	u.sdfgi_energy = 1.0
	# Drei Stufen reichen im Bunker: Die dritte deckt rund 50 m um den Spieler ab, weiter sieht man durch keinen Raum,
	# und dort ist es ohnehin dunkel (Lampen blenden ab 26 m aus, Nebel endet bei 48 m). Die vierte kostete bei jedem
	# Bild Rechenzeit für die Lichtsonden und beim Gehen fürs Nachziehen, ohne etwas zum Bild beizutragen.
	u.sdfgi_cascades = 3
	u.sdfgi_min_cell_size = 0.2
	u.ssr_enabled = true
	u.ssr_max_steps = 96
	u.ssr_fade_in = 0.1
	u.ssr_fade_out = 2.5
	u.ssr_depth_tolerance = 0.3
	u.ssao_enabled = true
	u.ssao_radius = 1.4
	u.ssao_intensity = 2.2
	u.ssil_enabled = true
	u.glow_enabled = true
	u.glow_intensity = 0.7
	u.glow_bloom = 0.06
	u.glow_hdr_threshold = 1.1
	u.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	u.volumetric_fog_enabled = true
	u.volumetric_fog_density = 0.024
	u.volumetric_fog_albedo = Color(0.75, 0.8, 0.85)
	u.volumetric_fog_anisotropy = 0.35
	u.volumetric_fog_length = 48.0
	u.volumetric_fog_ambient_inject = 0.15
	u.adjustment_enabled = true
	u.adjustment_contrast = 1.08
	u.adjustment_saturation = 0.92
	Grafik.farbstimmung(u)
	umgebung = u
	var welt := WorldEnvironment.new()
	welt.environment = u
	welt.add_to_group(Grafik.GRUPPE_UMGEBUNG)
	add_child(welt)


# --- Räume -------------------------------------------------------------------------------------

## Wandgestaltung je Raum: Grundstoff, Sockel (Farbe oder Fliesen) und Höhe des Sockels.
func _stil(raum: Dictionary) -> Dictionary:
	var beton := Stoffe.beton(Color(0.42, 0.41, 0.39), 0.85, 0.35)
	if BunkerPlan.kolonie and raum.name in ["grubenwehr", "gang_grubenwehr", "gang_wehr_wagen"]:
		# Armory 09 der Kolonie (kolonie/armory.gd): geschwärzter Stahl, Riffelblech, warme Lichtfuge
		return {"wand": Stoffe.paneel(Color(0.2, 0.205, 0.21), 1.2, 0.45, 0.3), "sockel": Stoffe.riffelblech(Color(0.1, 0.1, 0.1)),
			"hoehe": 1.0, "streifen": true, "band": Color(0.95, 0.55, 0.1), "fuge": Color(1.0, 0.78, 0.52),
			"rippe": Stoffe.metall(Color(0.09, 0.09, 0.095), 0.45, 0.35), "decke": Stoffe.paneel(Color(0.08, 0.08, 0.085), 1.2, 0.5, 0.3)}
	match raum.get("variante", ""):   # Raumvorrat der Kolonie: Räume, die sich auf einem Bauplatz abwechseln
		"herzkammer":
			return Herzkammer.stil()
		"riesenstube":
			return Riesenstube.stil()
		"kopfstand":                 # derselbe Raum auf dem Kopf: Hülle des echten Raums, Boden und Decke vertauscht
			var echt := raum.duplicate()
			echt.erase("variante")
			return Kopfstand.stil(_stil(echt), raum.name)
		"sprengmeisterei":   # Pulverkammer: Bunkerbeton, Sockel im Warnanstrich, rote Lichtfuge
			return {"wand": Stoffe.schalbeton(Color(0.33, 0.32, 0.3)), "sockel": Stoffe.paneel(Color(0.5, 0.36, 0.05), 1.0, 0.45, 0.3), "hoehe": 1.1,
				"streifen": true, "band": Color(0.95, 0.68, 0.06), "fuge": Color(1.0, 0.3, 0.12),
				"rippe": Stoffe.metall(Color(0.12, 0.12, 0.12), 0.5, 0.5), "decke": Stoffe.schalbeton(Color(0.2, 0.2, 0.19))}
		"schaltwarte":       # Umspannwerk: petrolgrüne Kacheln, kalkiger Anstrich, kaltes Licht in der Fuge
			return {"wand": Stoffe.anstrich(Color(0.42, 0.45, 0.42)), "sockel": Stoffe.fliesen(Color(0.1, 0.27, 0.27), 0.2), "hoehe": 1.7,
				"streifen": true, "band": Color(0.62, 0.32, 0.14), "fuge": Color(0.45, 0.8, 1.0),
				"rippe": Stoffe.metall(Color(0.1, 0.12, 0.12), 0.45, 0.5), "decke": Stoffe.schalbeton(Color(0.17, 0.18, 0.18))}
		"kristallgarten":    # Treibhaus: grün glasierte Kacheln über Klinker, violette Lichtfuge, schwarze Decke über dem Glasdach
			return {"wand": Stoffe.fliesen(Color(0.42, 0.55, 0.48), 0.3), "sockel": Stoffe.ziegel(Color(0.4, 0.18, 0.12)), "hoehe": 0.9,
				"streifen": true, "band": Color(0.2, 0.28, 0.22), "fuge": Color(0.72, 0.5, 1.0),
				"rippe": Stoffe.metall(Color(0.16, 0.2, 0.18), 0.5, 0.4), "decke": Stoffe.farbe(Color(0.03, 0.03, 0.035), 0.9)}
	match raum.name:
		"eingang":      # Füllort: gekalktes Ziegelgewölbe, unten geteert
			return {"wand": Stoffe.ziegel(Color(0.74, 0.72, 0.66), true), "sockel": Stoffe.ziegel(Color(0.12, 0.11, 0.1)), "hoehe": 1.3, "streifen": true,
				"band": Color(0.75, 0.6, 0.12)}
		"lokschuppen":
			return {"wand": Stoffe.wellblech(Color(0.2, 0.27, 0.24)), "sockel": Stoffe.schalbeton(Color(0.35, 0.35, 0.33)), "hoehe": 1.5, "streifen": false}
		"brecherhalle":
			return {"wand": Stoffe.wellblech(Color(0.36, 0.33, 0.28)), "sockel": Stoffe.schalbeton(Color(0.4, 0.38, 0.33)), "hoehe": 3.2, "streifen": true,
				"band": Color(0.9, 0.7, 0.1)}
		"stimmlabor":   # schalltot: die Keile hängt Stimmlabor davor
			return {"wand": Stoffe.farbe(Color(0.05, 0.055, 0.06), 0.95), "sockel": null, "hoehe": 0.0, "streifen": false}
		"lazarett":
			return {"wand": Stoffe.anstrich(Color(0.66, 0.67, 0.6)), "sockel": Stoffe.fliesen(Color(0.36, 0.56, 0.47), 0.2), "hoehe": 2.2, "streifen": true,
				"band": Color(0.16, 0.3, 0.24)}
		"reaktor":
			return {"wand": Stoffe.schalbeton(Color(0.22, 0.25, 0.28), 3.4), "sockel": Stoffe.paneel(Color(0.3, 0.32, 0.34), 1.6, 0.45, 0.7), "hoehe": 3.0, "streifen": true,
				"band": Color(0.2, 0.9, 0.85)}
		"turbinenhalle":
			return {"wand": Stoffe.ziegel(Color(0.36, 0.13, 0.09)), "sockel": Stoffe.fliesen(Color(0.8, 0.74, 0.58), 0.2), "hoehe": 1.8, "streifen": true,
				"band": Color(0.75, 0.38, 0.16)}
		"kaue":
			return {"wand": Stoffe.anstrich(Color(0.72, 0.68, 0.5)), "sockel": Stoffe.fliesen(Color(0.84, 0.82, 0.72), 0.15), "hoehe": 2.6, "streifen": true,
				"band": Color(0.15, 0.2, 0.3)}
		"kantine", "gang_kantine":
			return {"wand": Stoffe.anstrich(Color(0.56, 0.5, 0.38)), "sockel": Stoffe.fliesen(Color(0.26, 0.48, 0.4), 0.25), "hoehe": 1.7, "streifen": true,
				"band": Color(0.85, 0.8, 0.62)}
		"ruestkammer", "gang_ruestkammer":
			return {"wand": Stoffe.paneel(Color(0.2, 0.215, 0.22), 1.8, 0.55, 0.5), "sockel": Stoffe.riffelblech(Color(0.13, 0.14, 0.14)), "hoehe": 1.0, "streifen": true,
				"band": Color(0.9, 0.36, 0.06), "fuge": Color(1.0, 0.52, 0.18), "rippe": Stoffe.metall(Color(0.12, 0.13, 0.13), 0.5, 0.8)}
		"anzugraum", "gang_anzugraum":
			return {"wand": Stoffe.paneel(Color(0.56, 0.59, 0.6), 1.2, 0.4, 0.3), "sockel": Stoffe.paneel(Color(0.78, 0.4, 0.08), 0.9, 0.45, 0.3), "hoehe": 0.9, "streifen": true,
				"band": Color(0.1, 0.1, 0.1), "fuge": Color(0.6, 0.9, 1.0), "rippe": Stoffe.metall(Color(0.3, 0.32, 0.33), 0.4, 0.7)}
		"geheimkammer", "gang_geheim":
			return {"wand": Stoffe.schalbeton(Color(0.27, 0.27, 0.26)), "sockel": Stoffe.paneel(Color(0.2, 0.22, 0.16)), "hoehe": 1.1, "streifen": false}
		# Zeche (mittlere Etage): Zechenverwaltung, die zum Bunker wurde. Jeder Raum hat seinen eigenen Stil (zeche/).
		"haengebank", "gang_umlauf":   # rote Ziegel der alten Zeche, unten Beton des Bunkers
			return {"wand": Stoffe.ziegel(Color(0.44, 0.2, 0.13)), "sockel": Stoffe.schalbeton(Color(0.38, 0.37, 0.35)), "hoehe": 1.3, "streifen": true,
				"band": Color(0.9, 0.7, 0.12), "decke": Stoffe.metall(Color(0.12, 0.12, 0.12), 0.7, 0.6)}
		"lohnhalle":                   # Jugendstil: grün gekachelt bis Schulterhöhe, darüber Kalkputz
			return {"wand": Stoffe.putz(Color(0.74, 0.7, 0.58)), "sockel": Stoffe.fliesen(Color(0.2, 0.42, 0.35), 0.3), "hoehe": 2.1, "streifen": true,
				"band": Color(0.12, 0.2, 0.17), "decke": Stoffe.putz(Color(0.62, 0.6, 0.52), 3.0, true)}
		"wagenhalle", "gang_wagen":    # dunkler Klinker, Betonsockel mit weißem Band
			return {"wand": Stoffe.ziegel(Color(0.3, 0.13, 0.09)), "sockel": Stoffe.schalbeton(Color(0.34, 0.34, 0.32)), "hoehe": 1.1, "streifen": true,
				"band": Color(0.86, 0.82, 0.68)}
		"grubenwehr", "gang_grubenwehr", "gang_wehr_wagen":   # Wache: weiß gekachelt, rote Fliesen unten
			return {"wand": Stoffe.fliesen(Color(0.8, 0.8, 0.76), 0.3), "sockel": Stoffe.fliesen(Color(0.5, 0.11, 0.07), 0.3), "hoehe": 1.3, "streifen": true,
				"band": Color(0.1, 0.1, 0.1)}
		"archiv", "gang_archiv", "gang_archiv_nord", "gang_archiv_ost":   # Amtsstube: Putz über dunkler Täfelung
			return {"wand": Stoffe.putz(Color(0.6, 0.58, 0.5)), "sockel": Stoffe.taefelung(Color(0.24, 0.15, 0.09)), "hoehe": 1.5, "streifen": false,
				"decke": Stoffe.putz(Color(0.5, 0.49, 0.44), 3.0, true)}
		"leitstand", "gang_leitstand", "gang_warte_nord":   # Grubenwarte der Sechziger: Teak, Akustikdecke
			return {"wand": Stoffe.taefelung(Color(0.38, 0.24, 0.13)), "sockel": Stoffe.farbe(Color(0.07, 0.08, 0.08), 0.6), "hoehe": 0.25, "streifen": false,
				"decke": Stoffe.lochplatte(Color(0.68, 0.66, 0.6))}
		"funkzentrale", "gang_funk":   # Fernmeldezentrale: grünlicher Putz, Täfelung, Messingleiste
			return {"wand": Stoffe.putz(Color(0.5, 0.54, 0.46)), "sockel": Stoffe.taefelung(Color(0.2, 0.13, 0.08)), "hoehe": 1.3, "streifen": true,
				"band": Color(0.62, 0.46, 0.2), "decke": Stoffe.putz(Color(0.44, 0.46, 0.4), 3.0, true)}
		"lueftung", "gang_lueftung":   # Wetterwarte: Bunkerbeton, kaltes Blech
			return {"wand": Stoffe.schalbeton(Color(0.34, 0.36, 0.37)), "sockel": Stoffe.paneel(Color(0.2, 0.29, 0.31)), "hoehe": 1.0, "streifen": true,
				"band": Color(0.06, 0.72, 0.74)}
		"werkschutz", "gang_werkschutz", "gang_werkschutz_sued":   # Werkschutz: feldgrauer Bunker
			return {"wand": Stoffe.schalbeton(Color(0.3, 0.33, 0.28)), "sockel": Stoffe.paneel(Color(0.22, 0.27, 0.2)), "hoehe": 1.6, "streifen": true,
				"band": Color(0.88, 0.84, 0.74)}
		"waffenkammer", "gang_waffenkammer":   # Tresorraum aus Stahl
			return {"wand": Stoffe.paneel(Color(0.25, 0.26, 0.25), 1.2, 0.45, 0.7), "sockel": Stoffe.riffelblech(Color(0.16, 0.17, 0.17)), "hoehe": 0.9,
				"streifen": true, "band": Color(0.85, 0.15, 0.1), "decke": Stoffe.paneel(Color(0.16, 0.17, 0.17), 1.2, 0.5, 0.6)}
		# Zechenkolonie (kolonie/): Straßen und Plätze in Felshallen, die Häuserfronten stehen davor
		"strasse", "platz", "gasse", "hinterhof":
			return {"wand": Stoffe.fels(Color(0.24, 0.22, 0.2)), "sockel": Stoffe.fels(Color(0.16, 0.15, 0.14)), "hoehe": 0.6, "streifen": false,
				"decke": Stoffe.fels(Color(0.15, 0.14, 0.13))}
		"portal", "gang_hof":
			return {"wand": Stoffe.ziegel(Color(0.4, 0.17, 0.11)), "sockel": Stoffe.schalbeton(Color(0.3, 0.3, 0.29)), "hoehe": 0.9, "streifen": false}
		"kneipe", "gang_kneipe", "gang_kneipe_hof":   # verrauchter Ocker über dunkler Täfelung
			return {"wand": Stoffe.putz(Color(0.55, 0.42, 0.24)), "sockel": Stoffe.taefelung(Color(0.22, 0.12, 0.06)), "hoehe": 1.4, "streifen": true,
				"band": Color(0.55, 0.38, 0.16), "decke": Stoffe.putz(Color(0.3, 0.24, 0.16), 3.0, true)}
		"lohnbuero", "gang_lohn":
			return {"wand": Stoffe.putz(Color(0.72, 0.68, 0.56)), "sockel": Stoffe.fliesen(Color(0.2, 0.42, 0.35), 0.3), "hoehe": 1.8, "streifen": true,
				"band": Color(0.12, 0.2, 0.17), "decke": Stoffe.putz(Color(0.6, 0.58, 0.5), 3.0, true)}
		"verwaltung", "gang_verwaltung":
			return {"wand": Stoffe.putz(Color(0.62, 0.6, 0.52)), "sockel": Stoffe.taefelung(Color(0.3, 0.19, 0.1)), "hoehe": 1.4, "streifen": true,
				"band": Color(0.62, 0.46, 0.2), "decke": Stoffe.putz(Color(0.52, 0.5, 0.44), 3.0, true)}
		"lichtspiele", "gang_kino", "gang_kino_bahnhof":   # Kinosaal: Ochsenblut über Nussbaum, schwarze Decke
			return {"wand": Stoffe.tapete(Color(0.3, 0.06, 0.06)), "sockel": Stoffe.taefelung(Color(0.2, 0.11, 0.06)), "hoehe": 1.3, "streifen": true,
				"band": Color(0.75, 0.56, 0.22), "decke": Stoffe.farbe(Color(0.04, 0.035, 0.035), 0.9)}
		"markt":                       # Tiefe Börse im alten Wetterschacht: rußiger Klinker über geteertem Beton
			return {"wand": Stoffe.ziegel(Color(0.2, 0.1, 0.08)), "sockel": Stoffe.schalbeton(Color(0.2, 0.2, 0.19)), "hoehe": 1.2, "streifen": false,
				"decke": Stoffe.metall(Color(0.07, 0.07, 0.075), 0.8, 0.5)}
		"spielsaal":                   # Bajos Spielsaal im alten Lohntresor: dunkle Täfelung, darüber flaschengrüner Putz
			return {"wand": Stoffe.tapete(Color(0.11, 0.23, 0.16)), "sockel": Stoffe.taefelung(Color(0.3, 0.16, 0.08)), "hoehe": 1.5, "streifen": false,
				"decke": Stoffe.farbe(Color(0.05, 0.045, 0.04), 0.9)}
		"tresorgang":                  # Laibung des Tresors: Panzerstahl
			return {"wand": Stoffe.paneel(Color(0.2, 0.21, 0.2), 1.0, 0.45, 0.7), "sockel": null, "hoehe": 0.0, "streifen": false,
				"decke": Stoffe.paneel(Color(0.13, 0.14, 0.14), 1.0, 0.5, 0.6)}
		"empfang":
			return {"wand": Stoffe.beton(Color(0.5, 0.46, 0.38), 0.6, 0.3), "sockel": Stoffe.holz(Color(0.2, 0.11, 0.06)), "hoehe": 1.7, "streifen": true}
		"konferenz", "gang_konferenz":
			return {"wand": Stoffe.tapete(Color(0.1, 0.18, 0.14)), "sockel": Stoffe.holz(Color(0.22, 0.12, 0.06)), "hoehe": 1.5, "streifen": true}
		"salon", "gang_salon", "pokerraum", "gang_poker":
			return {"wand": Stoffe.tapete(Color(0.26, 0.07, 0.07)), "sockel": Stoffe.holz(Color(0.17, 0.09, 0.05)), "hoehe": 1.5, "streifen": true}
		"bibliothek", "gang_bibliothek", "gang_west":
			return {"wand": Stoffe.holz(Color(0.24, 0.14, 0.08)), "sockel": Stoffe.holz(Color(0.15, 0.08, 0.045)), "hoehe": 1.2, "streifen": false}
		"speisesaal", "gang_speisesaal", "gang_ost":
			return {"wand": Stoffe.tapete(Color(0.09, 0.12, 0.22)), "sockel": Stoffe.holz(Color(0.22, 0.12, 0.06)), "hoehe": 1.5, "streifen": true}
		"direktion", "galerie", "gang_bib_direktion":
			return {"wand": Stoffe.holz(Color(0.2, 0.11, 0.06)), "sockel": Stoffe.holz(Color(0.12, 0.065, 0.04)), "hoehe": 2.0, "streifen": true}
		"gemaecher", "gang_gemaecher", "gang_dienst":
			return {"wand": Stoffe.tapete(Color(0.2, 0.1, 0.17)), "sockel": Stoffe.holz(Color(0.2, 0.11, 0.06)), "hoehe": 1.4, "streifen": true}
		"bad", "gang_bad":
			return {"wand": Stoffe.beton(Color(0.5, 0.5, 0.48), 0.5, 0.3), "sockel": Stoffe.fliesen(Color(0.8, 0.8, 0.76), 0.3), "hoehe": 2.4, "streifen": false}
		"privatlabor", "gang_privatlabor":
			return {"wand": Stoffe.metall(Color(0.2, 0.22, 0.24), 0.4, 0.7), "sockel": Stoffe.farbe(Color(0.05, 0.06, 0.07), 0.5), "hoehe": 1.0, "streifen": false}
	if raum.get("fels", false):
		var f := FELS_ALT if raum.bereich == BunkerPlan.STOLLEN else FELS
		return {"wand": Stoffe.fels(f), "sockel": null, "hoehe": 0.0, "streifen": false, "decke": Stoffe.fels(f.darkened(0.2))}
	return {"wand": beton, "sockel": null, "hoehe": 0.0, "streifen": false}


## Fels der Grube (Stollen, Krater) und der dunklere, ältere im Alten Stollen
const FELS := Color(0.27, 0.26, 0.25)
const FELS_ALT := Color(0.24, 0.21, 0.18)

## Boden der Hallen: versiegelter Anstrich in der Farbe des Raums; nur wo Wasser steht (Lüftung, Gänge, Kammer K),
## bleibt der nasse Beton mit Pfützen.
func _hallenboden(raum: Dictionary, anstrich: Dictionary) -> Material:
	if raum.etage >= BunkerPlan.CHEFETAGE or raum.get("gang", false) or raum.name in ["pumpwerk", "lueftung", "schleuse", "geheimkammer"]:
		return Stoffe.nasser_boden(Color(0.36, 0.37, 0.36))
	return Stoffe.hallenboden(anstrich.get(raum.name, Color(0.33, 0.34, 0.33)))


## Anstrich der Hallenböden je Raum
const ANSTRICH := {"lokschuppen": Color(0.2, 0.21, 0.2), "brecherhalle": Color(0.33, 0.3, 0.25), "reaktor": Color(0.15, 0.2, 0.23),
	"werkschutz": Color(0.25, 0.29, 0.24), "waffenkammer": Color(0.19, 0.19, 0.19)}
## Grundton von Linoleum und Fliesen der Zeche je Bereich
const LINOLEUM := {BunkerPlan.LEITSTAND: Color(0.2, 0.3, 0.26), BunkerPlan.ARCHIV: Color(0.42, 0.26, 0.17)}


func _raum(i: int) -> void:
	var raum: Dictionary = BunkerPlan.RAEUME[i]
	var r: Rect2 = raum.rechteck
	var h: float = raum.hoehe
	var w := BunkerPlan.WAND
	bau.ebene = ebene_von(raum.bereich)
	_boden_y = raum.y
	if raum.get("kaverne", false):
		return   # der Krater baut sich selbst: Fels, Steg, Insel (kristallgrube/krater.gd)
	if raum.get("rampe", false):
		return   # die Zahnradrampe ist schräg und baut sich selbst (kristallgrube/rampe.gd)
	var mitte := Vector3(r.get_center().x, _boden_y, r.get_center().y)
	var boden: Material
	match raum.boden:
		"fliesen":
			var hell := {"lazarett": Color(0.6, 0.66, 0.6), "grubenwehr": Color(0.46, 0.22, 0.16), "gang_grubenwehr": Color(0.46, 0.22, 0.16),
				"gang_wehr_wagen": Color(0.46, 0.22, 0.16)}
			boden = Stoffe.fliesen(hell.get(raum.name, Color(0.66, 0.7, 0.7)), 0.3, true)
		"werk":
			boden = _hallenboden(raum, ANSTRICH)
		"marmor":
			boden = Stoffe.schachbrett(Color(0.74, 0.72, 0.66), Color(0.07, 0.07, 0.08), 1.0)
		"parkett":
			boden = Stoffe.holz(Color(0.3, 0.18, 0.1), 0.35, 1.2)
		"teppich":
			var ton := {"gemaecher": Color(0.2, 0.06, 0.1), "pokerraum": Color(0.05, 0.16, 0.1), "gang_poker": Color(0.05, 0.16, 0.1)}
			boden = Stoffe.teppich(ton.get(raum.name, Color(0.3, 0.05, 0.06)))
		"labor":
			boden = Stoffe.fliesen(Color(0.1, 0.12, 0.14), 0.6, true)
		"stahl":
			boden = Stoffe.riffelblech(Color(0.2, 0.21, 0.22)) if raum.name == "ruestkammer" else Stoffe.hallenboden(Color(0.5, 0.52, 0.53), 2.0)
		"kachel":
			boden = Stoffe.schachbrett(Color(0.56, 0.53, 0.43), Color(0.13, 0.2, 0.17), 0.7)
		"ziegel":
			boden = Stoffe.pflaster()
		"kopfstein":   # Basaltpflaster der Kolonie (kolonie/)
			boden = Stoffe.pflaster(Color(0.24, 0.22, 0.21), 0.95)
		"klinker":
			boden = Stoffe.schachbrett(Color(0.5, 0.26, 0.16), Color(0.72, 0.66, 0.52), 0.6)
		"fels":
			boden = Stoffe.fels((FELS_ALT if raum.bereich == BunkerPlan.STOLLEN else FELS).darkened(0.25), 2.4)
		"terrazzo":
			boden = Stoffe.terrazzo(Color(0.6, 0.56, 0.48))
		"linoleum":
			boden = Stoffe.linoleum(LINOLEUM.get(raum.bereich, Color(0.3, 0.3, 0.28)))
		"dielen":
			boden = Stoffe.dielen(Color(0.36, 0.24, 0.14))
		"riffel":
			boden = Stoffe.riffelblech(Color(0.2, 0.21, 0.21))
		_:
			boden = _hallenboden(raum, ANSTRICH)
	var stil := _stil(raum)
	boden = stil.get("boden", boden)   # falsche Räume (kolonie/umbau.gd) bringen ihren Boden mit
	for teil in _ohne_loch(r, raum.get("bodenloch", Rect2())):
		var t: Rect2 = teil
		var b := bau.block(Vector3(t.get_center().x, _boden_y - 0.25, t.get_center().y), Vector3(t.size.x, 0.5, t.size.y), boden)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_decke(r.grow(w), _boden_y + h, raum.get("deckenloch", Rect2()), stil.get("decke"))
	_verdecker(mitte + Vector3(0, h + 0.25, 0), Vector3(r.size.x, 0.5, r.size.y), raum.get("deckenloch", Rect2()))
	# Lichtfuge und Pfetten nur noch im Herzen der Grube (Rüstkammer, Anzugraum mit eigenem Stil): Jede Station der
	# Kristallgrube (kristallgrube/) und jeder Raum der Zeche (zeche/) baut seine eigene Hülle.
	for seite in BunkerPlan.seiten(r):
		_wand(i, seite, stil)
	if not raum.get("gang", false):
		if raum.etage == BunkerPlan.CHEFETAGE or stil.has("fuge"):
			_traeger(r, h, raum.get("deckenloch", Rect2()), raum.get("edel", false))
		if stil.has("fuge"):
			_huelle(i, stil)
		# Kleine Kammern kommen ohne eigene Spiegelaufnahme aus.
		if raum.has("kammer"):
			return
		var sonde := ReflectionProbe.new()
		sonde.size = Vector3(r.size.x, h, r.size.y)
		sonde.position = mitte + Vector3(0, h / 2.0, 0)
		sonde.box_projection = true
		sonde.interior = true
		sonde.update_mode = ReflectionProbe.UPDATE_ONCE
		sonde.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		add_child(sonde)
		_sonden.append(sonde)


## Gewölbter Fels in den Felshallen (Felshaut), wenn alles steht: Er weicht zurück, wo etwas an der Wand ist. ab: erstes
## Kind der Map nach der Raumhülle.
func _felshaut(ab: int) -> Array[Node]:
	var dinge := Felshaut.umrisse(get_children().slice(ab))
	var neu: Array[Node] = []
	for i in BunkerPlan.RAEUME.size():
		var raum: Dictionary = BunkerPlan.RAEUME[i]
		if not Felshaut.hat(raum):
			continue
		Stoffe.boden = Stoffe.boden_von(raum)
		var haut := Felshaut.bauen(i, _stil(raum).wand, ebene_von(raum.bereich), dinge)
		Stoffe.boden = NAN
		if haut:
			fels.append(haut.get_meta("felder"))
			add_child(haut)
			neu.append(haut)
	return neu


## Stahlträger unter der Decke quer über die kürzere Seite, etwa alle 5 m, dazu Eckpfeiler. Gliedert große
## Räume und wirft im Licht der Lampen Schatten. Über einem Deckenloch bleibt die Stelle frei.
## edel (Chefetage): dunkle Holzbalken und getäfelte Eckpfeiler statt Stahl und Beton.
func _traeger(r: Rect2, h: float, loch: Rect2, edel := false) -> void:
	var stahl: Material = Stoffe.holz(Color(0.13, 0.07, 0.04)) if edel else Stoffe.metall(Color(0.22, 0.23, 0.23), 0.55, 0.8)
	var quer_x := r.size.x <= r.size.y   # Träger laufen entlang x und folgen einander in z
	var laenge := r.size.y if quer_x else r.size.x
	var anzahl := maxi(int(round(laenge / 5.0)) - 1, 1)
	for k in anzahl:
		var t := (k + 1) * laenge / (anzahl + 1)
		var ort := Vector3(r.get_center().x, _boden_y + h - 0.22, r.position.y + t) if quer_x else Vector3(r.position.x + t, _boden_y + h - 0.22, r.get_center().y)
		var groesse := Vector3(r.size.x, 0.44, 0.3) if quer_x else Vector3(0.3, 0.44, r.size.y)
		var streifen := Rect2(ort.x - groesse.x / 2.0, ort.z - groesse.z / 2.0, groesse.x, groesse.z)
		if loch.size != Vector2.ZERO and streifen.intersects(loch.grow(0.3)):
			continue
		bau.block(ort, groesse, stahl, false)
		bau.block(ort + Vector3(0, -0.2, 0), Vector3(groesse.x + 0.0, 0.04, groesse.z + 0.0) * (Vector3(1, 1, 1.6) if quer_x else Vector3(1.6, 1, 1)), stahl, false, 0.0, false)
	for x in [r.position.x + 0.25, r.end.x - 0.25]:
		for z in [r.position.y + 0.25, r.end.y - 0.25]:
			bau.block(Vector3(x, _boden_y + h / 2.0, z), Vector3(0.5, h, 0.5), stahl if edel else Stoffe.beton(Color(0.3, 0.3, 0.29), 0.9, 0.4))


## Hülle der Hallen in der unteren Etage: Pfetten quer unter den Trägern, Wandpfeiler unter den Trägerenden und eine
## Lichtfuge rundum unter der Decke (stil.fuge = Farbe). Die Fuge hängt am Netz, dazu ein schwaches Fülllicht in der
## Raummitte, damit die Farbe des Raums an Wänden und Decke ankommt.
func _huelle(i: int, stil: Dictionary) -> void:
	var raum: Dictionary = BunkerPlan.RAEUME[i]
	var r: Rect2 = raum.rechteck
	var h: float = raum.hoehe
	var loch: Rect2 = raum.get("deckenloch", Rect2())
	var stahl := Stoffe.metall(Color(0.2, 0.21, 0.21), 0.55, 0.8)
	var quer_x := r.size.x <= r.size.y
	var laenge := r.size.y if quer_x else r.size.x
	var kurz := r.size.x if quer_x else r.size.y
	var anzahl := maxi(int(round(laenge / 5.0)) - 1, 1)
	for k in maxi(int(round(kurz / 2.4)) - 1, 1):
		var t := (k + 1) * kurz / (maxi(int(round(kurz / 2.4)) - 1, 1) + 1)
		var ort := Vector3(r.position.x + t, _boden_y + h - 0.07, r.get_center().y) if quer_x else Vector3(r.get_center().x, _boden_y + h - 0.07, r.position.y + t)
		var groesse := Vector3(0.1, 0.14, r.size.y) if quer_x else Vector3(r.size.x, 0.14, 0.1)
		if loch.size != Vector2.ZERO and Rect2(ort.x - groesse.x / 2.0, ort.z - groesse.z / 2.0, groesse.x, groesse.z).intersects(loch.grow(0.3)):
			continue
		bau.block(ort, groesse, stahl, false, 0.0, false)
	var leuchte := Stoffe.leucht(stil.fuge, 2.2)
	var fassung := Stoffe.dunkel()
	for seite in BunkerPlan.seiten(r):
		var n: Vector3 = seite.normale
		var laengs: bool = seite.seite in ["n", "s"]
		var frei := BunkerPlan.durchgaenge(i, seite)
		if laengs != quer_x:
			for k in anzahl:
				var t := (r.position.y if quer_x else r.position.x) + (k + 1) * laenge / (anzahl + 1)
				var offen := false
				for d in frei:
					offen = offen or (t > d.von - 0.5 and t < d.bis + 0.5)
				if not offen:
					bau.block(BunkerPlan.punkt(seite, t, _boden_y + h / 2.0) - n * 0.1, Vector3(0.4, h, 0.2) if laengs else Vector3(0.2, h, 0.4), stil.rippe, false)
		var a: float = seite.von
		var stuecke := []
		for d in frei:
			stuecke.append([a, d.von])
			if d.hoehe < h - 0.9:
				stuecke.append([d.von, d.bis])
			a = d.bis
		stuecke.append([a, seite.bis])
		for st: Array in stuecke:
			var lang: float = st[1] - st[0]
			if lang < 0.05:
				continue
			var ort := BunkerPlan.punkt(seite, (st[0] + st[1]) / 2.0, _boden_y + h - 0.62) - n * 0.04
			bau.block(ort, Vector3(lang, 0.07, 0.06) if laengs else Vector3(0.06, 0.07, lang), leuchte, false, 0.0, false)
			bau.block(ort + Vector3(0, 0.075, 0) - n * 0.02, Vector3(lang, 0.08, 0.12) if laengs else Vector3(0.12, 0.08, lang), fassung, false, 0.0, false)
	# Fülllicht: eins in der Raummitte; steht dort der Schacht, zwei links und rechts davon
	var orte: Array[Vector2] = [r.get_center()]
	if loch.size != Vector2.ZERO:
		orte = [r.get_center() + Vector2(r.size.x * 0.3, 0), r.get_center() - Vector2(r.size.x * 0.3, 0)]
	for o in orte:
		var fuell := OmniLight3D.new()
		fuell.position = Vector3(o.x, _boden_y + h * 0.62, o.y)
		fuell.light_color = stil.fuge
		fuell.light_energy = stil.get("fuell", 1.2)
		fuell.omni_range = maxf(r.size.x, r.size.y) * 0.72 + h
		fuell.omni_attenuation = 0.7
		fuell.light_specular = 0.2
		fuell.light_cull_mask = bau.ebene | Beleuchtung.ALLGEMEIN
		Bau.ausblenden(fuell, 44.0)
		fuell.set_meta("fuell", true)
		add_child(fuell)
		licht.am_netz(fuell, leuchte)


## Decke über dem Rechteck r, mit Loch (z. B. für den Förderschacht der Schachthalle).
func _decke(r: Rect2, h: float, loch: Rect2, stoff: Variant = null) -> void:
	var m: Material = stoff if stoff is Material else Stoffe.beton(Color(0.2, 0.2, 0.2), 0.9, 0.4)
	for teil in _ohne_loch(r, loch):
		var t: Rect2 = teil
		bau.block(Vector3(t.get_center().x, h + 0.25, t.get_center().y), Vector3(t.size.x, 0.5, t.size.y), m)


## Rechteck r ohne das Loch, als bis zu vier Streifen (Nord, Süd, West, Ost).
static func _ohne_loch(r: Rect2, loch: Rect2) -> Array[Rect2]:
	if loch.size == Vector2.ZERO:
		return [r]
	var teile: Array[Rect2] = [
		Rect2(r.position.x, r.position.y, r.size.x, loch.position.y - r.position.y),
		Rect2(r.position.x, loch.end.y, r.size.x, r.end.y - loch.end.y),
		Rect2(r.position.x, loch.position.y, loch.position.x - r.position.x, loch.size.y),
		Rect2(loch.end.x, loch.position.y, r.end.x - loch.end.x, loch.size.y),
	]
	return teile.filter(func(t: Rect2) -> bool: return t.size.x > 0.01 and t.size.y > 0.01)


func _wand(i: int, seite: Dictionary, stil: Dictionary) -> void:
	var raum: Dictionary = BunkerPlan.RAEUME[i]
	var h: float = raum.hoehe
	var laengs: bool = seite.seite in ["n", "s"]
	var ueberstand := BunkerPlan.WAND if laengs and not raum.get("gang", false) else 0.0
	var t: float = seite.von - ueberstand
	for d in BunkerPlan.durchgaenge(i, seite):
		_wandstueck(seite, t, d.von, 0.0, h, stil)
		if d.hoehe < h:
			_wandstueck(seite, d.von, d.bis, d.hoehe, h, stil, false)
		t = d.bis
	_wandstueck(seite, t, seite.bis + ueberstand, 0.0, h, stil)


func _wandstueck(seite: Dictionary, a: float, b: float, y0: float, y1: float, stil: Dictionary, sockel := true) -> void:
	if b - a < 0.01 or y1 - y0 < 0.01:
		return
	var w := BunkerPlan.WAND
	var n: Vector3 = seite.normale
	var laengs: bool = seite.seite in ["n", "s"]
	var ort := BunkerPlan.punkt(seite, (a + b) / 2.0, _boden_y + (y0 + y1) / 2.0) + n * (w / 2.0)
	var groesse := Vector3(b - a, y1 - y0, w) if laengs else Vector3(w, y1 - y0, b - a)
	bau.block(ort, groesse, stil.wand)
	_verdecker(ort, groesse)
	if sockel and stil.sockel and stil.hoehe > 0.0:
		var sh: float = stil.hoehe
		var s_ort := BunkerPlan.punkt(seite, (a + b) / 2.0, _boden_y + sh / 2.0) - n * 0.02
		var s_groesse := Vector3(b - a, sh, 0.04) if laengs else Vector3(0.04, sh, b - a)
		bau.block(s_ort, s_groesse, stil.sockel, false, 0.0, false)
		if stil.streifen:
			var st_ort := BunkerPlan.punkt(seite, (a + b) / 2.0, _boden_y + sh + 0.03) - n * 0.025
			var st_groesse := Vector3(b - a, 0.06, 0.05) if laengs else Vector3(0.05, 0.06, b - a)
			bau.block(st_ort, st_groesse, Stoffe.farbe(stil.get("band", Color(0.75, 0.6, 0.12))), false, 0.0, false)


## Verdecker für die Verdeckungsrechnung: was hinter Wänden liegt, wird gar nicht erst gezeichnet.
## Mit loch (nur für Decken, Rechteck in x/z) bleibt die Stelle frei.
func _verdecker(ort: Vector3, groesse: Vector3, loch := Rect2()) -> void:
	if loch.size != Vector2.ZERO:
		var flaeche := Rect2(ort.x - groesse.x / 2.0, ort.z - groesse.z / 2.0, groesse.x, groesse.z)
		for teil in _ohne_loch(flaeche, loch):
			var t: Rect2 = teil
			_verdecker(Vector3(t.get_center().x, ort.y, t.get_center().y), Vector3(t.size.x, groesse.y, t.size.y))
		return
	var v := OccluderInstance3D.new()
	var box := BoxOccluder3D.new()
	box.size = groesse
	v.occluder = box
	v.position = ort
	add_child(v)


# --- Schotte, Einstiege, Kaufpunkte -------------------------------------------------------------

func _schotte() -> void:
	for daten in BunkerPlan.SCHOTTE:
		var lage := BunkerPlan.schott_lage(daten.von, daten.nach)
		if lage.is_empty():
			push_error("Kein Durchgang für Schott %s" % [daten])
			continue
		var s := Schott.new()
		add_child(s)
		s.bauen(lage, daten, konto, ebene_von(daten.von) | ebene_von(daten.nach))
		s.geoeffnet.connect(_schott_offen)
		schotte.append(s)
		Wetterwache.new().anbauen(self, s, ebene_von(daten.von) | ebene_von(daten.nach))   # Lampen, Düse, Notschott
		if daten.nach == BunkerPlan.WAFFENKAMMER:
			s.kaufpunkt.pruefung = func(_sp: Spieler) -> String:
				return "" if sicherungen >= BunkerPlan.SICHERUNGEN else "Sicherungen fehlen"


## Faire Regie (Schleusen): Orte, in deren Nähe gerade kein Zombie einsteigen soll. Offene Schotte nah am Spieler und
## die Ausgänge der Schleuse, in der er steht (Schwarzmarkt, Kammer).
func sperrpunkte(ort: Vector3) -> Array[Vector3]:
	var punkte: Array[Vector3] = []
	for s in schotte:
		if s.offen and s.global_position.distance_to(ort) < Schleusen.SPERRE_NAH:
			punkte.append(s.global_position)
	if nebenraeume:
		punkte.append_array(nebenraeume.sperrpunkte(ort))
	return punkte


func _schott_offen(s: Schott) -> void:
	for bereich in [s.von, s.nach]:
		if not offen.get(bereich, false):
			offen[bereich] = true
			if hud:
				hud.ansage(tr("%s geöffnet") % tr(BunkerPlan.NAMEN[bereich]))
	if offen.has(BunkerPlan.KAUE) and offen.has(BunkerPlan.KRATER) and not nebenraeume.osttor.offen:
		nebenraeume.osttor.oeffnen()
		if hud:
			hud.ansage(tr("Oststeg offen · Kaue ↔ Förderinsel"))
	else:
		navigation_backen()


func _einstiege() -> void:
	for daten in BunkerPlan.EINSTIEGE:
		bau.ebene = ebene_von(daten.bereich)
		var e := Einstieg.new()
		add_child(e)
		e.bauen(bau, daten)
		einstiege.append(e)


## Munitionsschrank: füllt die Reserve der Pistole in der Hand auf (andere Waffen: Munition an ihrer Wand).
func munitionsschrank(ort: Vector3, normale: Vector3) -> Kaufpunkt:
	var k := Kaufpunkt.new()
	k.einrichten("Pistolenmunition", MUNITION_PREIS, konto, 2.2)
	k.position = ort + normale * 0.3 + Vector3(0, 1.3, 0)
	k.pruefung = func(sp: Spieler) -> String:
		if sp.waffe and sp.waffe.daten.art != "pistole":
			return "Nur für Pistolen"
		return "Munition ist voll" if sp.waffe and sp.waffe.munition_voll() else ""
	k.benutzt.connect(func(sp: Spieler):
		sp.waffe.munition_auffuellen()
		Effekte.klang_bei(self, Klang.kaufen(), k.global_position, -4.0))
	add_child(k)
	return k


## Waffe an der Wand (Wandkauf); boden liegt auf der Wandlinie, normale zeigt in den Raum.
func wandkauf(waffe: String, boden: Vector3, normale: Vector3) -> Wandkauf:
	var w := Wandkauf.new().fuer_waffe(Arsenal.daten(waffe), konto)
	add_child(w)
	w.aufhaengen(boden, normale, bau.ebene, bau.ebene | Beleuchtung.ALLGEMEIN)
	wandkaeufe.append(w)
	return w


## Werkbank für Aufsätze; wand liegt auf der Wandlinie, normale zeigt in den Raum.
func werkbank_aufstellen(wand: Vector3, normale: Vector3) -> Werkbank:
	werkbank = Werkbank.new()
	add_child(werkbank)
	werkbank.aufstellen(bau, wand, normale, konto, bau.ebene, bau.ebene | Beleuchtung.ALLGEMEIN)
	return werkbank


## Anzugstation mit den sechs Modulen; wand liegt auf der Wandlinie, normale zeigt in den Raum.
func anzugstation_aufstellen(wand: Vector3, normale: Vector3) -> Anzugstation:
	anzugstation = Anzugstation.new()
	add_child(anzugstation)
	anzugstation.aufstellen(bau, wand, normale, konto, bau.ebene, bau.ebene | Beleuchtung.ALLGEMEIN)
	return anzugstation


## Resonanzkammer (läuft nur mit Strom); ort = Mitte, blick zeigt zum Pult und zum Spieler.
func resonanzkammer_aufstellen(ort: Vector3, blick: Vector3) -> Resonanzkammer:
	resonanzkammer = Resonanzkammer.new()
	add_child(resonanzkammer)
	resonanzkammer.aufstellen(bau, ort, blick, konto, bau.ebene, bau.ebene | Beleuchtung.ALLGEMEIN)
	resonanzkammer.strom_da = func() -> bool: return licht.strom
	resonanzkammer.spieler_holen = func() -> Spieler: return spieler
	resonanzkammer.fertig.connect(func(w: Waffe):
		if hud:
			hud.ansage(w.anzeige_name(), Resonanz.farbe_von(w.resonanz)))
	return resonanzkammer


## Förderkorb im Schacht der Schachthalle (ort = Schachtmitte am Boden); fährt nach der Instandsetzung zur Hängebank.
func foerderkorb_aufstellen(ort: Vector3) -> Foerderkorb:
	var ebene := bau.ebene
	foerderkorb = Foerderkorb.new()
	add_child(foerderkorb)
	foerderkorb.bauen(self, ort)
	bau.ebene = ebene
	foerderkorb.instandgesetzt.connect(func():
		offen[BunkerPlan.HAENGEBANK] = true
		if hud:
			hud.ansage(tr("Förderkorb in Betrieb"))
		navigation_backen())
	foerderkorb.angekommen.connect(func(etage: int):
		if etage == BunkerPlan.CHEFETAGE and not offen.get(BunkerPlan.EMPFANG, false):
			offen[BunkerPlan.EMPFANG] = true
		if hud:
			hud.ansage(tr(["Ebene -3 · Schachthalle", "Ebene -2 · Hängebank", "Ebene -1 · Bunkerleitung"][etage])))
	foerderkorb.ausweis_genommen.connect(func():
		Effekte.klang_bei(self, Klang.kaufen(), spieler.global_position if spieler else Vector3.ZERO, -4.0)
		if hud:
			hud.ansage(tr("Ausweis der Bunkerleitung · Förderkorb fährt zur Ebene -1")))
	return foerderkorb


## Aufbauspritze aus der Krankenstation: einmal pro Partie mehr Leben (k = der Kaufpunkt, kreuz = sein Leuchtzeichen).
func aufbauspritze(sp: Spieler, k: Kaufpunkt, leben: float, kreuz: StandardMaterial3D) -> void:
	k.aktiv = false
	sp.gesundheit.maximum += leben
	sp.gesundheit.heilen(leben)
	kreuz.emission_energy_multiplier = 0.2
	Effekte.klang_bei(self, Klang.kaufen(), k.global_position, -4.0)


## Sicherung zum Aufheben (ort = wo sie liegt, auf einem Tisch oder im Kasten): leuchtet gelb, verschwindet beim Nehmen.
func sicherung_auslegen(ort: Vector3, drehung: float) -> Kaufpunkt:
	var teil := Node3D.new()
	teil.position = ort
	teil.rotation_degrees.y = drehung
	add_child(teil)
	var glut := Stoffe.leucht(Color(1.0, 0.72, 0.15), 2.5)
	for stueck: Array in [[Vector3(0, 0.09, 0), Vector3(0.14, 0.18, 0.1), Stoffe.farbe(Color(0.12, 0.12, 0.12), 0.6)],
			[Vector3(0, 0.09, 0), Vector3(0.15, 0.06, 0.11), glut], [Vector3(0, 0.2, 0), Vector3(0.05, 0.05, 0.05), Stoffe.metall(Color(0.7, 0.6, 0.3), 0.3, 1.0)],
			[Vector3(0, -0.02, 0), Vector3(0.05, 0.05, 0.05), Stoffe.metall(Color(0.7, 0.6, 0.3), 0.3, 1.0)]]:
		var netz := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = stueck[1]
		box.material = stueck[2]
		netz.mesh = box
		netz.position = stueck[0]
		netz.layers = bau.ebene
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		teil.add_child(netz)
	var puls := teil.create_tween().set_loops()
	puls.tween_property(glut, "emission_energy_multiplier", 0.6, 0.8)
	puls.tween_property(glut, "emission_energy_multiplier", 2.5, 0.8)
	var k := Kaufpunkt.new()
	k.einrichten("Sicherung nehmen", 0, konto, 2.0)
	k.position = ort + Vector3(0, 0.1, 0)
	add_child(k)
	k.benutzt.connect(func(_sp):
		k.aktiv = false
		puls.kill()
		teil.queue_free()
		sicherung_nehmen())
	return k


## Ausweis der Bunkerleitung zum Aufheben (liegt im Leitstand): Mit ihm fährt der Förderkorb bis zur Chefetage.
func ausweis_auslegen(ort: Vector3, drehung: float) -> Kaufpunkt:
	var teil := Node3D.new()
	teil.position = ort
	teil.rotation_degrees.y = drehung
	add_child(teil)
	var glut := Stoffe.leucht(Color(1.0, 0.8, 0.3), 2.2)
	for stueck: Array in [[Vector3(0, 0.008, 0), Vector3(0.2, 0.012, 0.13), Stoffe.farbe(Color(0.08, 0.08, 0.09), 0.4)],
			[Vector3(0, 0.016, 0), Vector3(0.18, 0.006, 0.03), glut], [Vector3(-0.055, 0.016, 0.035), Vector3(0.05, 0.006, 0.04), Stoffe.metall(Color(0.8, 0.65, 0.3), 0.3, 1.0)]]:
		var netz := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = stueck[1]
		box.material = stueck[2]
		netz.mesh = box
		netz.position = stueck[0]
		netz.layers = bau.ebene
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		teil.add_child(netz)
	var puls := teil.create_tween().set_loops()
	puls.tween_property(glut, "emission_energy_multiplier", 0.5, 0.9)
	puls.tween_property(glut, "emission_energy_multiplier", 2.2, 0.9)
	var k := Kaufpunkt.new()
	k.einrichten("Ausweis der Bunkerleitung nehmen", 0, konto, 2.0)
	k.position = ort + Vector3(0, 0.1, 0)
	add_child(k)
	ausweis_punkt = k
	k.benutzt.connect(func(_sp):
		k.aktiv = false
		puls.kill()
		teil.queue_free()
		if foerderkorb:
			foerderkorb.ausweis_nehmen())
	if foerderkorb and foerderkorb.ausweis:   # Freier Modus: man hat ihn schon
		k.aktiv = false
		puls.kill()
		teil.queue_free()
	return k


## Der Pot auf dem Pokertisch im versteckten Raum: einmal Punkte für den, der ihn findet (k = der Kaufpunkt).
func pot_einstreichen(_sp: Spieler, k: Kaufpunkt, punkte: int) -> void:
	k.aktiv = false
	konto.gutschrift(punkte)
	Effekte.klang_bei(self, Klang.kaufen(), k.global_position, -4.0)
	if hud:
		hud.ansage(tr("Pot eingestrichen · +%d Punkte") % punkte, Color(1.0, 0.85, 0.4))


## Der Code am Zahlenpad stimmt: Das Wandstück im Labor fährt in den Boden, die Kammer K ist offen.
## Krach in der Map (Hupe des Gabelstaplers, Schaltknöpfe): Klang am Ort; ab weite > 0 kommen Zombies nachsehen.
func krach(_sp: Spieler, ort: Vector3, art: String, weite: float) -> void:
	Effekte.klang_bei(self, Kleinklang.hupe() if art == "hupe" else Kleinklang.knack(), ort, 0.0 if art == "hupe" else -6.0)
	if weite > 0.0:
		Tarnung.laerm(get_tree(), ort, weite)


func kammer_oeffnen(tuer: Geheimtuer) -> void:
	if is_instance_valid(tuer):
		tuer.oeffnen()
	if hud:
		hud.ansage(tr("Kammer K ist offen"), Color(1.0, 0.55, 0.2))


## Wächterdrohne aus dem Privatlabor starten (k = Kaufpunkt am Dock, dock = das Ausstellungsstück, das verschwindet).
func drohne_starten(sp: Spieler, k: Kaufpunkt, dock: Node3D) -> void:
	k.aktiv = false
	drohne = Waechterdrohne.new()
	add_child(drohne)
	drohne.starten(sp, dock.global_position if is_instance_valid(dock) else sp.global_position + Vector3(0, 2, 0))
	drohne.welle = regie.welle if regie else 1
	if is_instance_valid(dock):
		dock.queue_free()
	Effekte.klang_bei(self, Klang.strom(), k.global_position, -6.0)
	if hud:
		hud.ansage(tr("Wächterdrohne W-9 folgt dir"), Waechterdrohne.FARBE)


func sicherung_nehmen() -> void:
	sicherungen += 1
	Effekte.klang_bei(self, Klang.kaufen(), spieler.global_position if spieler else Vector3.ZERO, -4.0)
	if hud:
		hud.ansage(tr("Sicherung %d von %d") % [sicherungen, BunkerPlan.SICHERUNGEN] if sicherungen < BunkerPlan.SICHERUNGEN
			else tr("Alle Sicherungen gefunden · Waffenkammer"))
	sicherung_gefunden.emit(sicherungen)


## Sicherungskasten neben dem Schott der Waffenkammer: je gefundener Sicherung leuchtet ein Platz grün.
func sicherungskasten_aufhaengen(wand: Vector3, normale: Vector3) -> void:
	var dreh := rad_to_deg(atan2(normale.x, normale.z))
	var b := Basis(Vector3.UP, deg_to_rad(dreh))
	bau.block(wand + b * Vector3(0, 1.5, 0.1), Vector3(1.0, 1.2, 0.2), Stoffe.metall(Color(0.3, 0.33, 0.31), 0.55, 0.6), false, dreh, false)
	bau.block(wand + b * Vector3(0, 2.2, 0.06), Vector3(1.0, 0.12, 0.12), Stoffe.warnstreifen(), false, dreh, false)
	var plaetze: Array[StandardMaterial3D] = []
	for i in BunkerPlan.SICHERUNGEN:
		var stoff := Stoffe.leucht(Color(1.0, 0.15, 0.05), 2.0)
		plaetze.append(stoff)
		bau.block(wand + b * Vector3(-0.3 + i * 0.3, 1.5, 0.21), Vector3(0.16, 0.3, 0.03), stoff, false, dreh, false)
	sicherung_gefunden.connect(func(anzahl: int):
		for i in plaetze.size():
			if i < anzahl:
				plaetze[i].albedo_color = Color(0.3, 1.0, 0.4)
				plaetze[i].emission = Color(0.3, 1.0, 0.4))
	var s := Label3D.new()
	s.text = tr("SICHERUNGEN")
	s.font_size = 64
	s.pixel_size = 0.004
	s.modulate = Color(0.95, 0.85, 0.3, 0.9)
	s.position = wand + b * Vector3(0, 1.95, 0.22)
	s.rotation.y = atan2(normale.x, normale.z)
	s.layers = bau.ebene
	Schilder.gestalten(s, "druck", s.modulate)
	add_child(s)


## Hebel im Generatorraum: schaltet den Strom ein (kostenlos, nur einmal).
func stromhebel(k: Kaufpunkt) -> void:
	k.einrichten("Strom einschalten", 0, konto, 2.4)
	k.benutzt.connect(func(_sp):
		k.aktiv = false
		if strom_abfangen:
			stromhebel_gezogen.emit()
			return
		licht.strom_an()
		Effekte.klang_bei(self, Klang.strom(), licht.generator, 0.0))


## Helmkamera beim Einschalten: Das Licht blendet erst, dann fängt sich die Belichtung (Lichtstimmung.belichtung_nach).
func _belichtung_fangen() -> void:
	if umgebung == null:
		return
	if not umgebung.has_meta("belichtung"):
		umgebung.set_meta("belichtung", umgebung.tonemap_exposure)
	var grund: float = umgebung.get_meta("belichtung")
	var t := create_tween()
	t.tween_interval(0.35)   # die ersten Lampen in der Nähe springen an
	t.tween_method(func(s: float): umgebung.tonemap_exposure = grund * Lichtstimmung.belichtung_nach(s),
		0.0, Lichtstimmung.BLENDEN_DAUER, Lichtstimmung.BLENDEN_DAUER)


func _strom_ist_an() -> void:
	if hud:
		hud.ansage("Der Strom ist an")
	lichtblick.alle_an()   # die Sonden sehen nur Lampen, die gerade an sind
	for s in _sonden:
		s.max_distance += 0.001   # Spiegelungen neu aufnehmen, jetzt mit Licht
	for h in _hall:
		if h.get("strom", false):
			h.aktiv = true


# --- Wegfindung --------------------------------------------------------------------------------

func _navigation_anlegen() -> void:
	_navigation = NavigationRegion3D.new()
	add_child(_navigation)
	navigation_backen()


## Backt das Navigationsnetz aus allen festen Teilen; geschlossene Schotte sind Wände.
func navigation_backen() -> void:
	if _backt:
		_nochmal_backen = true
		return
	_backt = true
	var quelle := NavigationMeshSourceGeometryData3D.new()
	for h in bau.hindernisse:
		if h.has("satz") and not (h.satz as Raumsatz).an:
			continue   # gehört zu einem Raum, der gerade nicht dasteht (kolonie/umbau.gd)
		quelle.add_faces(Bau.quader_flaechen(h.groesse), h.xform)
	for s in schotte:
		if not s.offen:
			var g := Vector3(s.breite, s.hoehe, Schott.DICKE + 0.1)
			quelle.add_faces(Bau.quader_flaechen(g), s.transform * Transform3D(Basis.IDENTITY, Vector3(0, s.hoehe / 2.0, 0)))
	if foerderkorb:
		for h in foerderkorb.nav_quader():
			quelle.add_faces(Bau.quader_flaechen(h.groesse), h.xform)
	for t in geheimtueren + nebenraeume.tueren + [nebenraeume.osttor]:
		if is_instance_valid(t) and not t.offen:
			quelle.add_faces(Bau.quader_flaechen(t.groesse), t.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, t.groesse.y / 2.0, 0)))
	var netz := NavigationMesh.new()
	# Werte als Vielfache der Zellgröße, sonst rundet Godot sie mit Warnung
	netz.agent_radius = 0.5
	netz.agent_height = 1.75
	netz.agent_max_climb = 0.25
	netz.agent_max_slope = 40.0
	netz.cell_size = 0.25
	netz.cell_height = 0.25
	netz.region_min_size = 4.0
	# Das Backen läuft im Hintergrund und kann länger dauern als die Map lebt (Wechsel ins Menü): der Rückruf
	# geht deshalb über eine statische Funktion und eine schwache Referenz statt über ein Lambda auf self.
	NavigationServer3D.bake_from_source_geometry_data_async(netz, quelle, Bunker._gebacken.bind(weakref(self), netz))


static func _gebacken(wer: WeakRef, netz: NavigationMesh) -> void:
	# Auch beim Szenenwechsel erst im Hauptthread auf Knoten zugreifen.
	Bunker._netz_setzen.call_deferred(wer, netz)


static func _netz_setzen(wer: WeakRef, netz: NavigationMesh) -> void:
	var b := wer.get_ref() as Bunker
	if b == null or not is_instance_valid(b) or not b.is_inside_tree():
		return
	b._navigation.navigation_mesh = netz
	b._backt = false
	if b._nochmal_backen:
		b._nochmal_backen = false
		b.navigation_backen()


func navigation_bereit() -> bool:
	return _navigation.navigation_mesh != null and _navigation.navigation_mesh.get_polygon_count() > 0


# --- Klänge der Umgebung -----------------------------------------------------------------------

## Wiederkehrendes Geräusch an zufälligen Orten (Tropfen, fernes Poltern).
func umgebungsgeraeusch(klaenge: Array, orte: Array, abstand: Vector2, lautstaerke := -12.0, nur_mit_strom := false) -> void:
	_hall.append({"klaenge": klaenge, "orte": orte, "abstand": abstand, "lautstaerke": lautstaerke,
		"zeit": _zufall.randf_range(abstand.x, abstand.y), "aktiv": not nur_mit_strom, "strom": nur_mit_strom})


func _umgebungsklang(h: Dictionary) -> void:
	if not h.aktiv or spieler == null:
		return
	var ort: Vector3 = h.orte[_zufall.randi() % h.orte.size()]
	if ort.distance_to(spieler.global_position) > 30.0:
		return
	Effekte.klang_bei(self, h.klaenge[_zufall.randi() % h.klaenge.size()], ort, h.lautstaerke, _zufall.randf_range(0.85, 1.1))


# --- Ende ---------------------------------------------------------------------------------------

## Was im Skilltree gelernt ist, wirkt hier (Schlüssel siehe Skilltree.WIRKUNGEN).
func _skilltree_anwenden() -> void:
	var w := Steuerung.skilltree.wirkung()
	var leben: float = w.get("leben", 0.0)
	spieler.gesundheit.maximum += leben
	spieler.gesundheit.wert = spieler.gesundheit.maximum
	spieler.nachlade_faktor /= 1.0 + float(w.get("nachladen", 0.0))
	spieler.kopfschuss_faktor = 1.0 + float(w.get("kopfschuss", 0.0))
	spieler.sprint_faktor = 1.0 + float(w.get("sprint", 0.0))
	spieler.anzug.plaetze = Anzug.PLAETZE + int(w.get("anzug_plaetze", 0))
	if Steuerung.frei and Steuerung.modus != Steuerung.RUN:
		konto.stand = Konto.startpunkte(true)
	konto.stand += int(w.get("startpunkte", 0))
	rohrpost.sonder_chance = Rohrpost.SONDER_CHANCE * (1.0 + float(w.get("glueck", 0.0)))


## Ende der Partie: Kernsplitter für den Skilltree gutschreiben und speichern (im Run nach geschafften Abschnitten).
func _splitter_abrechnen(statistik: Dictionary) -> void:
	if statistik.get("run", false):
		statistik["splitter"] = Steuerung.skilltree.run_abrechnen(Run.splitter_roh(int(statistik.get("abschnitte", 0)),
			bool(statistik.get("geschafft", false)), int(statistik.get("kills", 0))))
	else:
		statistik["splitter"] = Steuerung.skilltree.partie_abrechnen(int(statistik.get("welle", 0)), int(statistik.get("kills", 0)))
		if statistik.get("geister", false):   # Geisterschicht: Zuschlag für die Nacht
			var zuschlag := Geisterschicht.splitter_bonus(int(statistik.splitter))
			Steuerung.skilltree.splitter += zuschlag
			statistik["splitter"] += zuschlag
	if statistik.get("extraction", false):
		Steuerung.ausfahrten += 1
		Steuerung.skilltree.splitter += 3
		statistik["splitter"] += 3
	elif statistik.get("sieg", false):   # Geheimquest geschafft: Die Mutterader ist zerschlagen
		Steuerung.skilltree.splitter += LetzteSchicht.SIEG_SPLITTER
		statistik["splitter"] += LetzteSchicht.SIEG_SPLITTER
	statistik["funde"] = talente.funde   # schon beim Einsammeln gutgeschrieben (Kernmagnet)
	statistik["splitter"] += talente.funde
	statistik["erfolge"] = Steuerung.partie_melden(statistik)   # Bestwerte und Herausforderungen (fürs Endbild)
	Steuerung._speichern()


## Jede neue Welle legt eine Handgranate an den Gürtel (die erste Welle nicht: man startet mit zwei).
func _granaten_nachschub(welle: int) -> void:
	if welle > 1 and is_instance_valid(spieler) and not spieler.tot:
		spieler.granaten.nachschub()
	if is_instance_valid(drohne):
		drohne.welle = welle


func _spieler_gestorben() -> void:
	regie.spieler_gestorben()
