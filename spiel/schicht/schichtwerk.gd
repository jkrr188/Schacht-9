class_name Schichtwerk
extends Node
## Was eine Schicht in der Kristallgrube aus dem Spieler macht: seine Marke (Grubenmarken), die Meisterstücke, die er an
## den Stationsmaschinen gefertigt hat (Zweige.AUSBAUTEN, jedes mit mehreren Wirkungen), seine Rohkristalle und die Dinge
## aus den Trichtern (Zweige.DINGE). Der Bunker legt einen Knoten an (Bunker._ready) und ruft einrichten() auf;
## das Schichtwerk hört dann auf die Kills der Regie, die Wellen und die Treffer am Spieler. Zahlen stehen in Grubenmarken
## und Zweige, hier steht nur, was sie im Spiel tun. Stellschrauben, an denen es dreht, liegen bei ihren Besitzern
## (Spieler, Gesundheit, Granaten, Grubenbahn, Bordgeschütz, Seilbahn, Stimmring, Lokwerkstatt).
## Schaden richtet sich nach dem Leben eines normalen Zombies dieser Welle, damit Bosse nicht umfallen.

signal marke_genommen(kennung: String)
signal ausbau_genommen(kennung: String)
signal kristalle_geaendert(anzahl: int)
signal ding_genommen(zweig: String)

const HINWEIS_NACH := 9.0     ## Sekunden bis zum Wink zum Markenbrett

var bunker: Bunker
var spieler: Spieler
var marke := ""
var ausbauten: Array[String] = []         ## gefertigte Meisterstücke
var kristalle := 0                        ## Rohkristalle in der Tasche
var kristalle_gefunden := 0               ## alle, die man in dieser Schicht aufgesammelt hat
static var funde_an := true               ## Zombies der Grube lassen Rohkristalle fallen (Tests und Fotos schalten ab)
var marken_gehabt: Array[String] = []     ## Startausrüstung gibt es je Marke nur einmal
var kills := 0
var serie := 0                            ## Kills am Stück, ohne selbst getroffen zu werden (Zweige.SERIE)
var ohne_fund := 0                        ## Kills seit dem letzten Rohkristall (Zweige.FUND_PECH)
var fund_faktor := 1.0                    ## Stellschraube: Chance auf Rohkristalle von Zombies (Umbaukarten der Kolonie)
var stehauf_frei := true
var widerhall_ab := 0.0
var funken_ab := 0.0
var ausgeloest := {}                      ## Kennung → wie oft eine Wirkung ausgelöst hat (Tests, Anzeige)

var _klang_ladung := 0
var _glut_ladung := 0
var _schiene := 0.0
var _lud_nach := false
var _rutsch_zeit := {}
var _in_wirkung := false
var _wirkungen := {}
var _patronen_bis := -1.0
var _russ_bis := -1.0
var _zufall := RandomNumberGenerator.new()


func einrichten(b: Bunker) -> void:
	bunker = b
	_zufall.randomize()
	spieler = b.spieler
	b.regie.kill.connect(_kill)
	b.regie.welle_beginnt.connect(_welle_beginnt)
	spieler.verletzt.connect(_verletzt)
	# Wer nach ein paar Sekunden noch keine Marke trägt, bekommt einen Wink zum Brett
	var wink := Timer.new()
	wink.one_shot = true
	wink.wait_time = HINWEIS_NACH
	wink.autostart = true
	wink.timeout.connect(_hinweis)
	add_child(wink)


func _hinweis() -> void:
	if marke == "" and is_instance_valid(bunker) and bunker.hud:
		bunker.hud.ansage("Ohne Marke keine Seilfahrt · Schichtmarken hängen an der Südwand der Schachthalle", Color(0.95, 0.8, 0.45))


## Hat der Spieler diese Wirkung (aus einem seiner Meisterstücke)?
func hat(wirkung: String) -> bool:
	return _wirkungen.has(wirkung)


func uhr() -> float:
	return spieler.tarnung.uhr if is_instance_valid(spieler) else 0.0


# --- Marke -----------------------------------------------------------------------------------------

## Der Spieler nimmt eine Marke (die alte gibt er zurück). false, wenn es diese Marke nicht gibt oder er sie schon trägt.
func marke_nehmen(kennung: String) -> bool:
	if not Grubenmarken.gibt_es(kennung) or kennung == marke:
		return false
	if marke != "":
		_gabe(marke, false)
	marke = kennung
	spieler.marke = kennung
	_gabe(kennung, true)
	if kennung not in marken_gehabt:
		if marken_gehabt.is_empty():
			# zur ersten Marke gehört eine frisch geladene Lampe: Die Grubenlampe vom Start brennt ab jetzt voll
			spieler.grubenlampe_nehmen()
			if spieler.kopflampe.voll_machen():
				Steuerung.melden(tr("Frische Grubenlampe zur Marke: heller und weiter"))
		marken_gehabt.append(kennung)
		_startausruestung(kennung)
	marke_genommen.emit(kennung)
	return true


## Gabe einer Marke ein- oder ausschalten (beim Tausch geht die alte wieder weg).
func _gabe(kennung: String, an: bool) -> void:
	var g := spieler.gesundheit
	match kennung:
		"stimmer":
			var ring := _stimmring()
			if ring:
				ring.pause_faktor *= Grubenmarken.GEHOER_RING if an else 1.0 / Grubenmarken.GEHOER_RING
			spieler.granaten.kern_faktor *= Grubenmarken.GEHOER_KERN if an else 1.0 / Grubenmarken.GEHOER_KERN
		"sanitaeter":
			g.maximum += Grubenmarken.HILFE_LEBEN if an else -Grubenmarken.HILFE_LEBEN
			g.verzoegerung += -Grubenmarken.HILFE_FRUEHER if an else Grubenmarken.HILFE_FRUEHER
			if an:
				g.heilen(Grubenmarken.HILFE_LEBEN)
			else:
				g.wert = minf(g.wert, g.maximum)
		"sprengmeister":
			spieler.granaten.selbst = not an
			spieler.granaten.nachschub_menge = Grubenmarken.NACHSCHUB if an else 1
		"elektriker":
			var werkstatt: Lokwerkstatt = bunker.anker.get("lokwerkstatt")
			if werkstatt:
				werkstatt.nachlass_setzen(Grubenmarken.DRAHT if an else 0.0)
		"hauer":
			spieler.nahkampf_faktor *= Grubenmarken.SCHULE if an else 1.0 / Grubenmarken.SCHULE


func _startausruestung(kennung: String) -> void:
	match kennung:
		"steiger":
			bunker.konto.erstatten(Grubenmarken.START_PUNKTE)
		"stimmer":
			var gr := spieler.granaten
			gr.kerne = mini(gr.kerne + 1, gr.kern_max)
			gr.geaendert.emit()
		"sanitaeter":
			spieler.anzug.schild_ladung()
		"sprengmeister":
			spieler.granaten.hand = spieler.granaten.hand_max
			spieler.granaten.geaendert.emit()
		"elektriker":
			if bunker.bahn and not bunker.bahn.hat("licht"):
				bunker.bahn.ausbauen("licht")
		"hauer":
			if spieler.nahkampf and spieler.nahkampf.kennung != Grubenmarken.HAUER_WAFFE:
				spieler.nahkampf.geben(Grubenmarken.HAUER_WAFFE, false)


# --- Ausbauten -------------------------------------------------------------------------------------

## Der Spieler nimmt ein Meisterstück aus der Ausgabe einer Maschine. false, wenn er es schon hat.
func ausbau_nehmen(kennung: String) -> bool:
	if not Zweige.AUSBAUTEN.has(kennung) or kennung in ausbauten:
		return false
	ausbauten.append(kennung)
	_wirkungen = Zweige.wirkungen_von(ausbauten)
	ausbau_anwenden(kennung)
	_zeichen()
	ausbau_genommen.emit(kennung)
	return true


## Was ein Meisterstück sofort ändert: jede seiner Wirkungen.
func ausbau_anwenden(kennung: String) -> void:
	for w: String in Zweige.AUSBAUTEN[kennung].wirkungen:
		_wirkung_anwenden(w)


## Die Meisterstücke sitzen als Zeichen am linken Ärmel (Haende liest Anzug.zeichen): eine Glut je Stück in seiner Zweigfarbe.
func _zeichen() -> void:
	var farben: Array[Color] = []
	for k in ausbauten:
		farben.append(Zweige.ZWEIGE[Zweige.zweig_von(k)].farbe)
	spieler.anzug.zeichen = farben


## Was eine Wirkung sofort ändert; was erst bei Kills, Treffern oder Wellen wirkt, steht weiter unten.
func _wirkung_anwenden(wirkung: String) -> void:
	var g := spieler.gesundheit
	var gr := spieler.granaten
	match wirkung:
		"schmiedegriff":
			spieler.nachlade_faktor /= Zweige.SCHMIEDEGRIFF
		"volle_taschen":
			for w in spieler.arsenal.waffen:
				w.munition_auffuellen()
		"spitzgeschoss":
			spieler.kopfschuss_faktor += Zweige.SPITZGESCHOSS
		"stahlmantel":
			spieler.durchschlag_bonus += 1
		"kerntasche":
			gr.kern_max += 1
			gr.kerne = mini(gr.kerne + 1, gr.kern_max)
			gr.geaendert.emit()
		"nachhall":
			var ring := _stimmring()
			if ring:
				ring.pause_faktor *= Zweige.NACHHALL_PAUSE
				ring.starre_faktor *= Zweige.NACHHALL_STARRE
				ring.bereit_ab = minf(ring.bereit_ab, ring._zeit + Stimmring.PAUSE * ring.pause_faktor)
		"obertoene":
			gr.kern_faktor *= Zweige.OBERTOENE
		"dickes_blut":
			g.maximum += Zweige.DICKES_BLUT
			g.heilen(Zweige.DICKES_BLUT)
		"schnelle_naht":
			g.verzoegerung = maxf(g.verzoegerung - (Gesundheit.VERZOEGERUNG - Zweige.NAHT_VERZOEGERUNG), 0.5)   # zählt auch, wenn der Sanitäter sie schon verkürzt hat
			g.rate *= Zweige.NAHT_RATE
		"grosser_guertel":
			gr.hand_max += Zweige.GUERTEL
			gr.hand = gr.hand_max
			gr.geaendert.emit()
		"brisanz":
			gr.radius_faktor *= Zweige.BRISANZ_RADIUS
			gr.schaden_faktor *= Zweige.BRISANZ_SCHADEN
		"schnellgang":
			if bunker.bahn:
				bunker.bahn.tempo_faktor *= Zweige.SCHNELLGANG_BAHN
			if bunker.seilbahn:
				bunker.seilbahn.tempo_faktor *= Zweige.SCHNELLGANG_SEIL
		"rammsporn":
			if bunker.bahn:
				bunker.bahn.ramm_faktor *= Zweige.RAMMSPORN
		"kuehlrippen":
			_kuehlrippen()
		"russgesicht":
			spieler.sicht_faktor *= Zweige.RUSS
			spieler.sicht_geduckt *= Zweige.RUSS_GEDUCKT / Zweige.RUSS
		"scharfer_schliff":
			spieler.nahkampf_faktor *= Zweige.SCHLIFF
		"schichtwechsel":
			spieler.sprint_faktor += Zweige.SCHICHTWECHSEL


## Kühlrippen sitzen am Bordgeschütz; wird es erst später aufgesetzt, bekommt es sie dann (Grubenbahn.ausgebaut).
func _kuehlrippen(_kennung := "") -> void:
	var bahn := bunker.bahn
	if bahn == null:
		return
	if bahn.geschuetz == null:
		if not bahn.ausgebaut.is_connected(_kuehlrippen):
			bahn.ausgebaut.connect(_kuehlrippen)
		return
	if not bahn.geschuetz.has_meta(&"kuehlrippen"):
		bahn.geschuetz.set_meta(&"kuehlrippen", true)
		bahn.geschuetz.hitze_faktor *= Zweige.KUEHLRIPPEN_HITZE
		bahn.geschuetz.schaden_faktor *= Zweige.KUEHLRIPPEN_SCHADEN


# --- Wellen, Kills, Treffer ------------------------------------------------------------------------

func _welle_beginnt(nummer: int) -> void:
	stehauf_frei = true
	# die Drusen der Grube wachsen nach
	for d in get_tree().get_nodes_in_group(Druse.GRUPPE):
		(d as Druse).nachwachsen()
	if nummer <= 1 or not is_instance_valid(spieler) or spieler.tot:
		return
	if hat("volle_taschen"):
		for w in spieler.arsenal.waffen:
			w.magazin.reserve += w.magazin.groesse
			w.munition_geaendert.emit(w.magazin.inhalt, w.magazin.reserve)


func _kill(z: Zombie, zone: StringName) -> void:
	if not is_instance_valid(spieler) or spieler.tot:
		return
	kills += 1
	var nahkampf := Nahkampf.art_des_treffers()
	var fund := fund_fuer(z, zone) + _serie_weiter()
	if fund > 0:
		kristall_fallen.call_deferred(z.global_position + Vector3(0, 0.8, 0), fund)
	if marke == "steiger":
		bunker.konto.gutschrift(roundi(Konto.wert(zone, true, nahkampf) * Grubenmarken.LOHN))
	if marke == "hauer" and nahkampf > 0:
		spieler.gesundheit.heilen(Grubenmarken.SCHULE_HEILEN)
	if hat("aderlass"):
		spieler.gesundheit.heilen(Zweige.ADERLASS)
	if hat("meuchler") and nahkampf == 2:
		spieler.gesundheit.heilen(Zweige.MEUCHLER_HEILEN)
		bunker.konto.gutschrift(Konto.wert(zone, true, nahkampf))
		_gezaehlt("meuchler")
	if _in_wirkung:
		return   # Kills der eigenen Wirkungen laden nichts auf (sonst kettet es endlos)
	if hat("klangstoss"):
		_klang_ladung += 1
		if _klang_ladung >= Zweige.KLANGSTOSS_JEDER:
			_klang_ladung = 0
			klangstoss.call_deferred()
	if hat("glutnest"):
		_glut_ladung += 1
		if _glut_ladung >= Zweige.GLUTNEST_JEDER:
			_glut_ladung = 0
			glutnest.call_deferred(z.global_position + Vector3(0, 0.9, 0))


## Klangstoß: eine Welle um den Spieler wirft alles zurück und tut ein wenig weh.
func klangstoss() -> void:
	if not is_inside_tree() or not is_instance_valid(spieler):
		return
	var mitte := spieler.global_position
	var farbe: Color = Zweige.ZWEIGE.klang.farbe
	Bossverhalten.ring(bunker, mitte + Vector3(0, 0.15, 0), farbe, Zweige.KLANGSTOSS_WEITE, 0.5)
	Effekte.klang_bei(bunker, load(Kammerklang.pfad("anschlag")), mitte + Vector3(0, 1.2, 0), -6.0, 1.9)
	_in_wirkung = true
	for z in _lebende(mitte, Zweige.KLANGSTOSS_WEITE):
		var weg := z.global_position - mitte
		weg.y = 0.0
		var nach := z.global_position + Vector3(0, 1.0 * z.groesse, 0)
		var menge := _normal_leben() * Zweige.KLANGSTOSS_SCHADEN
		if not z.treffer(menge, &"koerper", nach, weg.normalized()) and not z.boss:
			z.stossen(weg.normalized(), 2.2)
		Effekte.schadenszahl(bunker, nach, menge, false)
	_in_wirkung = false
	_gezaehlt("klangstoss")


## Glutnest: Der Tote geht in einer Stichflamme auf und nimmt die Nachbarn mit.
func glutnest(ort: Vector3) -> void:
	if not is_inside_tree():
		return
	var farbe: Color = Zweige.ZWEIGE.glut.farbe
	Effekte.lichtblitz(bunker, ort, farbe, 7.0, Zweige.GLUTNEST_WEITE * 2.0, 0.45)
	Wirkung._funken(bunker, ort, farbe, 22)
	Bossverhalten.ring(bunker, ort - Vector3(0, 0.75, 0), farbe, Zweige.GLUTNEST_WEITE, 0.35)
	Effekte.klang_bei(bunker, Klang.einschlag(), ort, 1.0, 0.7)
	Tarnung.locken(get_tree(), ort, 16.0)
	_in_wirkung = true
	for z in _lebende(ort, Zweige.GLUTNEST_WEITE + 0.6):
		var nach := z.global_position + Vector3(0, 1.0 * z.groesse, 0)
		var menge := _normal_leben() * Zweige.GLUTNEST_SCHADEN
		z.treffer(menge, &"koerper", nach, (nach - ort).normalized())
		Effekte.schadenszahl(bunker, nach, menge, false)
	_in_wirkung = false
	_gezaehlt("glutnest")


func _verletzt(_menge: float, von: Vector3) -> void:
	_serie_reisst()
	var g := spieler.gesundheit
	if g.tot:
		if spieler.nacht and not spieler.nacht.gebraucht and spieler.nacht.teile.has(Implantate.LAZARUS):
			return   # Lazarus rettet zuerst, Stehauf bleibt aufgespart
		# Stehauf: wie ein eingebauter Notfallinjektor, aber einmal je Welle (Spieler.schaden_nehmen fragt gleich danach)
		if hat("stehauf") and stehauf_frei and not spieler.anzug.injektor_bereit:
			stehauf_frei = false
			spieler.anzug.injektor_bereit = true
			_stehauf.call_deferred()
		return
	if hat("widerhall") and uhr() >= widerhall_ab:
		widerhall_ab = uhr() + Zweige.WIDERHALL_PAUSE
		widerhall.call_deferred()
	if hat("funkenmantel") and uhr() >= funken_ab:
		funken_ab = uhr() + Zweige.FUNKENMANTEL_PAUSE
		funkenmantel.call_deferred(von)


## Nach dem abgefangenen Schlag: Der Injektor hat 55 % geheilt, Stehauf lässt davon nur wenig, wirft aber alles zurück.
func _stehauf() -> void:
	if not is_instance_valid(spieler) or spieler.tot:
		return
	var g := spieler.gesundheit
	g.wert = minf(g.wert, Zweige.STEHAUF_LEBEN)
	var mitte := spieler.global_position
	var farbe: Color = Zweige.ZWEIGE.blut.farbe
	Bossverhalten.ring(bunker, mitte + Vector3(0, 0.15, 0), farbe, Zweige.STEHAUF_WEITE, 0.45)
	Effekte.lichtblitz(bunker, mitte + Vector3(0, 1.2, 0), farbe, 4.0, 7.0, 0.5)
	for z in _lebende(mitte, Zweige.STEHAUF_WEITE):
		if not z.boss:
			var weg := z.global_position - mitte
			weg.y = 0.0
			z.stossen(weg.normalized(), 2.4)
	Steuerung.melden("Stehauf: Du bist noch nicht dran")
	_gezaehlt("stehauf")


## Widerhall: Der Schlag klingt im Anzug nach, alles ringsum erstarrt kurz.
func widerhall() -> void:
	if not is_inside_tree() or not is_instance_valid(spieler) or spieler.tot:
		return
	var mitte := spieler.global_position
	var farbe: Color = Zweige.ZWEIGE.klang.farbe
	Bossverhalten.ring(bunker, mitte + Vector3(0, 0.15, 0), farbe, Zweige.WIDERHALL_WEITE, 0.4)
	Effekte.klang_bei(bunker, load(Kammerklang.pfad("anschlag")), mitte + Vector3(0, 1.2, 0), -8.0, 1.5)
	for z in _lebende(mitte, Zweige.WIDERHALL_WEITE):
		if not z.boss:
			z.festnieten(Zweige.WIDERHALL_STARRE)
	_gezaehlt("widerhall")


## Funkenmantel: Wer zugeschlagen hat, bekommt einen Stromschlag zurück.
func funkenmantel(von: Vector3) -> void:
	if not is_inside_tree() or not is_instance_valid(spieler) or spieler.tot:
		return
	var naechste := _lebende(von, Zweige.FUNKENMANTEL_WEITE)
	if naechste.is_empty():
		naechste = _lebende(spieler.global_position, Zweige.FUNKENMANTEL_WEITE)
	if naechste.is_empty():
		return
	var z: Zombie = naechste[0]
	var brust := spieler.global_position + Vector3(0, 1.1, 0)
	var nach := z.global_position + Vector3(0, 1.1 * z.groesse, 0)
	var farbe: Color = Zweige.ZWEIGE.glut.farbe
	Wirkung.blitz(bunker, brust, nach, farbe.lightened(0.3), 0.28)
	Wirkung._funken(bunker, nach, farbe, 10)
	Effekte.klang_bei(bunker, Klang.resonanz_klang("blitz"), nach, -4.0)
	var menge := _normal_leben() * Zweige.FUNKENMANTEL_SCHADEN
	_in_wirkung = true
	if not z.treffer(menge, &"koerper", nach, (nach - brust).normalized()) and not z.boss:
		z.festnieten(Zweige.FUNKENMANTEL_STARRE)
	_in_wirkung = false
	Effekte.schadenszahl(bunker, nach, menge, false)
	_gezaehlt("funkenmantel")


# --- laufend ---------------------------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if not is_instance_valid(spieler) or spieler.tot:
		return
	if hat("ueberdruck"):
		var w := spieler.waffe
		var laedt := w != null and w.laedt_nach
		if laedt and not _lud_nach and w.magazin.inhalt == 0:
			ueberdruck()
		_lud_nach = laedt
	if hat("stromschiene"):
		_schiene -= delta
		if _schiene <= 0.0:
			_schiene = Zweige.STROMSCHIENE_TAKT
			stromschiene()
	if hat("rutschpartie") and spieler.rutschen.aktiv:
		_rutschen()
	if _patronen_bis >= 0.0 and uhr() >= _patronen_bis:
		_patronen_bis = -1.0
		spieler.schaden_faktor /= Zweige.KRISTALLPATRONEN
		Steuerung.melden("Die Kristallpatronen sind verschossen")
	if _russ_bis >= 0.0 and uhr() >= _russ_bis:
		_russ_bis = -1.0
		spieler.sicht_faktor /= Zweige.RUSSBEUTEL
		Steuerung.melden("Der Ruß ist abgewaschen")


## Überdruck: Das leere Magazin fliegt heraus, die Zombies gleich mit.
func ueberdruck() -> void:
	var mitte := spieler.global_position
	var farbe: Color = Zweige.ZWEIGE.glut.farbe
	Bossverhalten.ring(bunker, mitte + Vector3(0, 0.15, 0), farbe, Zweige.UEBERDRUCK_WEITE, 0.3)
	Effekte.klang_bei(bunker, Klang.einschlag(), mitte + Vector3(0, 1.0, 0), -6.0, 1.5)
	for z in _lebende(mitte, Zweige.UEBERDRUCK_WEITE):
		if not z.boss:
			var weg := z.global_position - mitte
			weg.y = 0.0
			z.stossen(weg.normalized(), Zweige.UEBERDRUCK_WUCHT)
	_gezaehlt("ueberdruck")


## Stromschiene: Solange jemand auf der Grubenbahn sitzt, lähmt sie, was neben dem Gleis steht.
func stromschiene() -> int:
	var bahn := bunker.bahn
	if bahn == null or not bahn.besetzt():
		return 0
	var mitte := bahn.global_position
	var farbe: Color = Zweige.ZWEIGE.strom.farbe
	var n := 0
	for z in _lebende(mitte, Zweige.STROMSCHIENE_WEITE):
		if z.boss:
			continue
		var nach := z.global_position + Vector3(0, 0.9 * z.groesse, 0)
		Wirkung.blitz(bunker, mitte + Vector3(0, 0.35, 0), nach, farbe.lightened(0.4), 0.2)
		z.festnieten(Zweige.STROMSCHIENE_STARRE)
		n += 1
	if n > 0:
		Effekte.klang_bei(bunker, Klang.resonanz_klang("blitz"), mitte, -10.0, 1.3)
		_gezaehlt("stromschiene")
	return n


## Rutschpartie: Wer beim Rutschen im Weg steht, fliegt.
func _rutschen() -> void:
	var mitte := spieler.global_position
	var voraus := spieler.rutschen.richtung
	_in_wirkung = true
	for z in _lebende(mitte, Zweige.RUTSCH_WEITE):
		var id := z.get_instance_id()
		if z.boss or uhr() - float(_rutsch_zeit.get(id, -10.0)) < 1.0:
			continue
		var weg := z.global_position - mitte
		weg.y = 0.0
		if weg.normalized().dot(voraus) < 0.2:
			continue
		_rutsch_zeit[id] = uhr()
		var nach := z.global_position + Vector3(0, 0.45, 0)
		var menge := _normal_leben() * Zweige.RUTSCH_SCHADEN
		if not z.treffer(menge, &"glied", nach, voraus):
			z.stossen((voraus + weg.normalized()).normalized(), Zweige.RUTSCH_WUCHT)
		Effekte.schadenszahl(bunker, nach, menge, false)
		spieler.erschuettern(0.18)
		_gezaehlt("rutschpartie")
	_in_wirkung = false


# --- Rohkristalle ---------------------------------------------------------------------------------

## Wie viele Rohkristalle ein toter Zombie fallen lässt, auf jeder Etage: Bosse und Elite immer, sonst gewürfelt
## (Spezialgegner und Kopfschüsse öfter), spätestens nach FUND_PECH Kills ohne Fund.
func fund_fuer(z: Zombie, zone: StringName = &"") -> int:
	if not funde_an or z == null:
		return 0
	if z.boss:
		return Zweige.FUND_BOSS if z.spezial in Bosse.ETAGEN else Zweige.FUND_ZWISCHENBOSS
	if z.has_meta("elite"):
		return Zweige.FUND_ELITE
	if z.spezial != "":
		return 1 if _zufall.randf() < Zweige.FUND_SPEZIAL else 0
	if _zufall.randf() < Zweige.fund_chance(zone, ohne_fund) * fund_faktor:
		ohne_fund = 0
		return 1
	ohne_fund += 1
	return 0


## Ein Kill mehr in der Serie. Gibt die Rohkristalle zurück, die es an dieser Stelle obendrauf gibt.
func _serie_weiter() -> int:
	if not funde_an:
		return 0
	serie += 1
	var bonus := Zweige.serie_bonus((serie - 1) % Zweige.serie_voll() + 1)   # nach der vollen Serie zählt sie von vorn
	if bonus > 0:
		Steuerung.melden(tr("Serie %d · +%d Rohkristall") % [serie, bonus])
	return bonus


## Der Spieler wurde getroffen: Die Serie beginnt von vorn.
func _serie_reisst() -> void:
	if serie >= Zweige.SERIE[0][0]:
		Steuerung.melden(tr("Serie gerissen (%d)") % serie)
	serie = 0


## Legt anzahl Rohkristalle zum Aufsammeln an den Ort (sie springen auseinander und ziehen zum Spieler).
func kristall_fallen(ort: Vector3, anzahl := 1) -> Array[Rohkristall]:
	var liste: Array[Rohkristall] = []
	if not is_inside_tree():
		return liste
	for i in anzahl:
		var k := Rohkristall.new()
		k.schicht = self
		bunker.add_child(k)
		var a := TAU * (float(i) / maxf(anzahl, 1) + _zufall.randf() * 0.2)
		k.global_position = ort + Vector3(cos(a), 0, sin(a)) * (0.25 if anzahl > 1 else 0.0)
		liste.append(k)
	return liste


## Ein Rohkristall wurde eingesammelt.
func kristall_nehmen(anzahl := 1) -> void:
	kristalle += anzahl
	kristalle_gefunden += anzahl
	if kristalle_gefunden == anzahl:
		Steuerung.melden("Rohkristall · Die Stationsmaschinen fertigen daraus Meisterstücke und Dinge")
	else:
		Steuerung.melden(tr("+%d Rohkristall") % anzahl)
	kristalle_geaendert.emit(kristalle)


## Gibt Rohkristalle aus. false, wenn nicht genug da sind.
func kristall_ausgeben(anzahl: int) -> bool:
	if anzahl > kristalle:
		return false
	kristalle -= anzahl
	kristalle_geaendert.emit(kristalle)
	return true


# --- Dinge aus dem Trichter ------------------------------------------------------------------------

## Warum man ein Ding gerade nicht brauchen kann ("" = geht): Was voll ist, fertigt der Trichter nicht.
func ding_unnoetig(zweig: String) -> String:
	if not is_instance_valid(spieler):
		return "-"
	var gr := spieler.granaten
	match zweig:
		"klang":
			return "Kein Platz für noch einen Kern" if gr.kerne >= gr.kern_max else ""
		"blut":
			return "Du bist heil und abgesichert" if spieler.anzug.injektor_bereit and spieler.gesundheit.wert >= spieler.gesundheit.maximum else ""
		"glut":
			return "Der Gürtel ist voll" if gr.hand >= gr.hand_max else ""
		"strom":
			return "Der Prallschild ist voll" if spieler.anzug.schild >= Anzug.SCHILD_LADUNGEN else ""
	return ""


## Der Spieler nimmt das Ding aus der Ausgabe: Es wirkt sofort.
func ding_nehmen(zweig: String) -> bool:
	if not Zweige.DINGE.has(zweig) or not is_instance_valid(spieler):
		return false
	var gr := spieler.granaten
	match zweig:
		"eisen":
			for w in spieler.arsenal.waffen:
				w.munition_auffuellen()
			if _patronen_bis < 0.0:
				spieler.schaden_faktor *= Zweige.KRISTALLPATRONEN
			_patronen_bis = uhr() + Zweige.KRISTALLPATRONEN_DAUER
		"klang":
			gr.kerne = mini(gr.kerne + 1, gr.kern_max)
			gr.geaendert.emit()
		"blut":
			spieler.gesundheit.heilen(spieler.gesundheit.maximum)
			spieler.anzug.injektor_bereit = true
		"glut":
			gr.hand = gr.hand_max
			gr.geaendert.emit()
		"strom":
			spieler.anzug.schild_ladung()
		"schatten":
			if _russ_bis < 0.0:
				spieler.sicht_faktor *= Zweige.RUSSBEUTEL
			_russ_bis = uhr() + Zweige.RUSSBEUTEL_DAUER
	ding_genommen.emit(zweig)
	return true


## Restzeit einer Wirkung auf Zeit ("patronen", "russ"), 0 = keine.
func rest(art: String) -> float:
	var bis := _patronen_bis if art == "patronen" else _russ_bis
	return maxf(bis - uhr(), 0.0) if bis >= 0.0 else 0.0


# --- Hilfen ----------------------------------------------------------------------------------------

func _gezaehlt(kennung: String) -> void:
	ausgeloest[kennung] = int(ausgeloest.get(kennung, 0)) + 1


func _stimmring() -> Stimmring:
	return bunker.anker.get("stimmring") as Stimmring


## Leben eines normalen Zombies in dieser Welle: Maß für den Schaden der Ausbauten.
func _normal_leben() -> float:
	return Wellen.leben(maxi(bunker.regie.welle, 1), bunker.regie.stufe)


## Lebende Zombies im Umkreis, die nächsten zuerst.
func _lebende(ort: Vector3, weite: float) -> Array[Zombie]:
	var liste: Array[Zombie] = []
	for k in get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		var z := k as Zombie
		if z == null or z.ist_tot() or z.zustand == Zombie.Zustand.AUFTAUCHEN:
			continue
		if z.global_position.distance_to(ort) <= weite:
			liste.append(z)
	liste.sort_custom(func(a: Zombie, b: Zombie) -> bool: return a.global_position.distance_squared_to(ort) < b.global_position.distance_squared_to(ort))
	return liste
