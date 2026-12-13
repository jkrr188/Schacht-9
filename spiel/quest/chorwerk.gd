class_name Chorwerk
extends Node
## Die Geschichte „Der Chor“ im Bunker (bunker.chor; Zahlen und Rechenlogik ohne Szene in Chor). Führt den Chor-Pegel
## (lauter mit jeder Welle, leiser mit jedem Kapitel), dreht über Stellschrauben an der Regie (Anzahl je Welle,
## Gegnerleben über Regie.zombie_werte) und führt die Kapitel. Lejla funkt dazu von der Hängebank (Text in der
## Zielleiste, kein Sprecher). Nur im Wellenmodus; Run und Geisterschicht haben ihre eigene Regie.
## Steht außerhalb des Raumschlafs: Die Turbine darf nicht mit der Turbinenhalle einschlafen.

signal geaendert

const FARBE := Color(1.0, 0.45, 0.6)          ## Farbe des Chors (Pegel, Ansagen)
const LEJLA := Color(0.35, 0.86, 0.75)
const FUNK_DAUER := 9.0

## Was Lejla funkt (deutsch; jede Zeile steht auch in Englisch.TEXTE).
const FUNK := {
	"start": "Lejla hier, Funkstelle Hängebank. Der Korb ist weg, ihr seid unten und blind. Turbinenhalle, Hauptschalter. Dann reden wir.",
	"turbine": "Die Turbine läuft an. Das hört die ganze Grube. Haltet die Halle, bis sie oben ist!",
	"halb": "Halb oben! Auf meinem Pult gehen die ersten Lampen an. Nicht raus aus der Halle!",
	"strom": "Licht! Station für Station. Und der Chor ist leiser, ich hör's im Rauschen.",
	"boss": "Da kommt was die Fahrten hoch. Das ist Vollrath. Das war mal euer Obersteiger.",
	"fertig": "Kapitel eins. Der Pegel fällt. Die Bahn hat wieder Saft, das Bordgeschütz baut euch die Werkstatt umsonst ein.",
	"warnung0": "Der Chor wird lauter. Je länger ihr wartet, desto mehr kommen hoch.",
	"warnung1": "Es geht auf sechs zu. Ich hör ihn schon im Funk, wie ein Summen unter allem.",
	"warnung2": "Gleich sechs Uhr! Wenn er singt, kommt alles auf einmal!",
	"chorwelle": "Sechs Uhr. Er singt. Haltet durch, ich drück ihn runter, so gut ich kann!",
	"chorwelle_vorbei": "Hab ihn runtergedrückt. Nicht lange. Macht weiter!",
	"festung": "Jetzt die Bombe. Im Reaktor liegt Kristall vom Herzen der Ader. Bahn hin, aufladen, dann die Rampe hoch zur Hängebank.",
	"geladen": "Sie ist drauf. Die riechen das. Lasst nichts an die Fracht, und schießt um Himmels willen nicht drauf!",
	"rampe": "Ihr seid auf der Zahnstange. Langsam jetzt, aber nicht anhalten!",
	"knapp": "Die Fracht summt! Noch ein paar Treffer und sie geht hoch!",
	"geplatzt": "Sie ist weg. Ich hab's bis hier oben gespürt. Zurück zum Reaktor, eine neue!",
	"oben": "Die Bombe steht in der Hängebank. Jetzt die Grubenwarte, von dort steuert ihr die ganze Etage.",
	"warte": "Ihr schaltet die Warte um. Die Werksleitung merkt das sofort. Haltet sie!",
	"betriebsfuehrer": "Der Betriebsführer. Er hat jeden Bescheid unterschrieben. Auch euren.",
	"fertig2": "Die Warte gehört euch. Selbstschuss und Wettertüren hören jetzt auf euch, umsonst. Der Chor fällt wieder.",
}

var bunker: Bunker
var logik := Chor.new()
var aktiv := false
var obersteiger: Zombie
var funk_text := ""                     ## was Lejla gerade funkt (Zielleiste)
var funk_bis := 0                       ## bis dahin steht es da (Millisekunden der Uhr, nur Anzeige)

var _zufall := RandomNumberGenerator.new()
var _start_in := 3.0                    ## Sekunden bis zum ersten Funkspruch
var _bis_nachschub := 1.0
var _bis_laerm := 0.0
var _boss_in := -1.0
var _halb := false
var _prozent := -1
# Kapitel 2
var ladepunkt: Kaufpunkt                ## am Reaktor: Kristallbombe auf die Bahn laden
var wartepunkt: Kaufpunkt               ## in der Grubenwarte: übernehmen
var fracht: Kristallfracht              ## die Bombe auf der Bahn
var betriebsfuehrer: Zombie
var _lager: Kristallfracht              ## die Bombe, die am Reaktor auf die Bahn wartet
var _lade_s := 0.0                      ## Ort des Ladepunkts auf dem Ring
var _knapp := false
var _rampe := false


func einrichten(b: Bunker) -> Chorwerk:
	bunker = b
	_zufall.randomize()
	aktiv = Steuerung.modus == Steuerung.WELLEN
	if not aktiv:
		return self
	b.strom_abfangen = true   # der Hauptschalter fährt erst die Turbine an (turbine_starten)
	b.stromhebel_gezogen.connect(turbine_starten)
	b.licht.strom_ist_an.connect(_strom_da)
	b.regie.welle_beginnt.connect(_welle_beginnt)
	b.regie.welle_endet.connect(_welle_endet)
	if b.hud != null:
		b.hud.add_child(Chorpegel.new(self))
	return self


func _process(delta: float) -> void:
	if not aktiv or bunker.regie.vorbei:
		return
	if _start_in >= 0.0:
		_start_in -= delta
		if _start_in < 0.0 and logik.kapitel == 1 and logik.schritt == Chor.Schritt.SCHALTER:
			funk("start")
		elif _start_in < 0.0 and logik.kapitel == 2:
			funk("festung")
	if logik.kapitel == 2:
		_festung(delta)
		return
	match logik.schritt:
		Chor.Schritt.TURBINE:
			_turbine(delta)
		Chor.Schritt.OBERSTEIGER:
			if _boss_in >= 0.0:
				_boss_in -= delta
				if _boss_in < 0.0:
					if bunker.regie.is_physics_processing():
						obersteiger_rufen()
					else:
						_boss_in = 1.0   # die Regie ruht (Fotos, Zeitraffer in Tests): kein Boss dazwischen


## Lejla funkt eine Zeile aus FUNK.
func funk(kennung: String) -> void:
	funk_text = tr(String(FUNK.get(kennung, kennung)))
	funk_bis = Time.get_ticks_msec() + int(FUNK_DAUER * 1000.0)
	if is_instance_valid(bunker.spieler):
		Effekte.klang_bei(bunker, Kleinklang.radio(), bunker.spieler.global_position, -8.0)


## Läuft gerade etwas, bei dem die Geschichte in der Zielleiste vorgeht (Halten, Fahrt mit der Bombe, Bosse)?
func dringend() -> bool:
	if not aktiv:
		return false
	if logik.kapitel == 1:
		return logik.schritt in [Chor.Schritt.TURBINE, Chor.Schritt.OBERSTEIGER]
	if logik.kapitel == 2:
		return logik.festung in [Chor.Festung.FAHRT, Chor.Festung.UEBERNAHME, Chor.Festung.BOSS]
	return false


func funk_laeuft() -> bool:
	return funk_text != "" and Time.get_ticks_msec() < funk_bis


func _ansage(text: String, farbe := FARBE) -> void:
	if bunker.hud != null:
		bunker.hud.ansage(text, farbe)


# --- Pegel -----------------------------------------------------------------------------------------------------------

func _welle_beginnt(_nummer: int) -> void:
	var regie := bunker.regie
	if logik.welle():
		regie.sonderwelle = "HETZJAGD"   # alle sprinten
		_ansage(tr("06:00 · DER CHOR SINGT"))
		funk("chorwelle")
		if is_instance_valid(bunker.spieler):
			bunker.spieler.erschuettern(0.4)
	regie.zu_spawnen = logik.anzahl(regie.zu_spawnen)
	geaendert.emit()


func _welle_endet(_nummer: int) -> void:
	var war_chor := logik.chorwelle
	logik.welle_vorbei()
	if war_chor:
		funk("chorwelle_vorbei")
	else:
		var w := logik.warnung()
		if w >= 0:
			funk("warnung%d" % w)
	geaendert.emit()


## Stellschraube der Regie: Der Chor macht neue Gegner zäher.
func zombie_werte(werte: Dictionary) -> Dictionary:
	if aktiv and werte.has("leben"):
		werte["leben"] = float(werte.leben) * logik.leben_faktor()
	return werte


# --- Kapitel 1: Blackout ---------------------------------------------------------------------------------------------

## Hauptschalter in der Turbinenhalle umgelegt: Die Turbine läuft an, der Lärm lockt alles an.
func turbine_starten() -> void:
	if not logik.schalter_umlegen():
		bunker.licht.strom_an()   # schon geschafft (oder kein Kapitel 1 mehr): einfach Strom
		return
	_bis_nachschub = 1.0
	_bis_laerm = 0.0
	Effekte.klang_bei(bunker, Klang.maschine("hochlauf"), bunker.licht.generator, 2.0, 0.7)
	if is_instance_valid(bunker.spieler):
		bunker.spieler.erschuettern(0.5)
	_ansage(tr("Die Turbine läuft an · halte die Turbinenhalle"), LEJLA)
	funk("turbine")
	geaendert.emit()


func jemand_in_der_halle() -> bool:
	for sp: Spieler in _alle_spieler():
		if is_instance_valid(sp) and not sp.tot and BunkerPlan.bereich_von(sp.global_position) == BunkerPlan.TURBINE:
			return true
	return false


func _alle_spieler() -> Array:
	if bunker.grusel != null:
		return bunker.grusel.alle_spieler()
	return [bunker.spieler] if is_instance_valid(bunker.spieler) else []


func _turbine(delta: float) -> void:
	var da := jemand_in_der_halle()
	if logik.turbine_laufen(delta, da):
		turbine_fertig()
		return
	var prozent := int(100.0 * logik.turbine_anteil())
	if prozent != _prozent:
		_prozent = prozent
		geaendert.emit()
	if not _halb and logik.turbine_anteil() >= 0.5:
		_halb = true
		funk("halb")
	_bis_laerm -= delta
	if _bis_laerm <= 0.0:
		_bis_laerm = 3.0
		Tarnung.laerm(get_tree(), bunker.licht.generator, Chor.TURBINE_LAERM)
	# die Grube schickt nach, solange die Turbine läuft (auch zwischen den Wellen)
	_bis_nachschub -= delta
	if _bis_nachschub <= 0.0:
		_bis_nachschub = _zufall.randf_range(Chor.TURBINE_NACHSCHUB.x, Chor.TURBINE_NACHSCHUB.y)
		var regie := bunker.regie
		if regie.lebend.size() < Wellen.max_gleichzeitig(regie.stufe):
			regie._spawne()


## Die Turbine läuft voll: Der Strom kommt (Station für Station), kurz darauf der Obersteiger.
func turbine_fertig() -> void:
	if logik.schritt == Chor.Schritt.TURBINE:
		logik.turbine = Chor.TURBINE_DAUER
		logik.turbine_laufen(0.0, true)
	if logik.schritt != Chor.Schritt.OBERSTEIGER:
		return
	bunker.licht.strom_an()
	Effekte.klang_bei(bunker, Klang.strom(), bunker.licht.generator, 0.0)
	bunker.konto.gutschrift(Chor.TURBINE_PUNKTE)
	funk("strom")
	_boss_in = Chor.BOSS_NACH
	geaendert.emit()


func _strom_da() -> void:
	# Strom auf anderem Weg (Tests, freier Modus): Kapitel 1 überspringt die Turbine nicht, zählt aber mit
	if logik.schritt == Chor.Schritt.SCHALTER or logik.schritt == Chor.Schritt.TURBINE:
		logik.schritt = Chor.Schritt.OBERSTEIGER
		logik.turbine = Chor.TURBINE_DAUER
		_boss_in = Chor.BOSS_NACH
		geaendert.emit()


func obersteiger_rufen() -> bool:
	if is_instance_valid(obersteiger) or logik.schritt != Chor.Schritt.OBERSTEIGER:
		return false
	if not bunker.regie.boss_rufen("obersteiger"):
		_boss_in = 1.0   # gerade kein Einstieg frei: gleich noch mal
		return false
	obersteiger = bunker.regie.boss
	obersteiger.gestorben.connect(_obersteiger_tot)
	Effekte.klang_bei(bunker, Klang.quest("ruf"), obersteiger.global_position + Vector3(0, 2.0, 0), 8.0)
	funk("boss")
	geaendert.emit()
	return true


func _obersteiger_tot(_z: Zombie, _zone: StringName) -> void:
	if not logik.obersteiger_gefallen():
		return
	bunker.konto.gutschrift(Chor.KAPITEL_PUNKTE)
	var werkstatt: Lokwerkstatt = bunker.anker.get("lokwerkstatt")
	if werkstatt != null:
		werkstatt.verschenken("geschuetz")
	_ansage(tr("KAPITEL 1 GESCHAFFT · der Chor wird leiser"), LEJLA)
	funk("fertig")
	_festung_aufbauen()
	_start_in = 12.0   # nach dem Kapitel funkt Lejla, was als Nächstes kommt
	geaendert.emit()


## Hat das Chorwerk den Obersteiger schon gelegt (die letzte Schicht ruft ihn dann nicht noch einmal)?
func obersteiger_besiegt() -> bool:
	return aktiv and logik.kapitel > 1


## Spult Kapitel 1 vor (Tests, foto.gd): bis = Chor.Schritt, bei OBERSTEIGER steht die Turbine voll.
func vorspulen(bis: int) -> void:
	if not aktiv:
		return
	if bis >= Chor.Schritt.TURBINE and logik.schritt == Chor.Schritt.SCHALTER:
		turbine_starten()
	if bis >= Chor.Schritt.OBERSTEIGER and logik.schritt == Chor.Schritt.TURBINE:
		turbine_fertig()
	geaendert.emit()


## Spult bis Kapitel 2 vor (Tests, foto.gd): Kapitel 1 gilt als geschafft, Kapitel 2 bis zum Schritt bis (Chor.Festung).
func vorspulen_festung(bis: int) -> void:
	if not aktiv:
		return
	if logik.kapitel == 1:
		logik.schritt = Chor.Schritt.OBERSTEIGER
		logik.obersteiger_gefallen()
		_festung_aufbauen()
	if bis >= Chor.Festung.FAHRT and logik.festung == Chor.Festung.LADEN:
		bombe_laden()
	if bis >= Chor.Festung.WARTE and logik.festung == Chor.Festung.FAHRT:
		fracht_oben()
	if bis >= Chor.Festung.UEBERNAHME and logik.festung == Chor.Festung.WARTE:
		warte_uebernehmen()
	geaendert.emit()


# --- Kapitel 2: Rollende Festung -------------------------------------------------------------------------------------

## Ladepunkt am Reaktor (mit einer Bombe neben dem Gleis) und Übernahmepunkt in der Grubenwarte.
func _festung_aufbauen() -> void:
	if ladepunkt != null:
		return
	var bahn := bunker.bahn
	var kristall: Node3D = bunker.anker.get("reaktorkristall")
	if bahn != null and kristall != null:
		_lade_s = float(bahn.netz.ring_naechster(kristall.global_position).s)
		var gleis := bahn.netz.punkt(Bahnnetz.RING, _lade_s)
		var weiter := bahn.netz.punkt(Bahnnetz.RING, _lade_s + 1.0)
		var quer := (weiter - gleis).cross(Vector3.UP).normalized()
		if (kristall.global_position - gleis).dot(quer) < 0.0:
			quer = -quer   # die Bombe steht auf der Seite zum Reaktor hin
		_lager = Kristallfracht.new().bauen(Bunker.ebene_von(BunkerPlan.bereich_nahe(gleis)), 1.0, false)
		bunker.add_child(_lager)
		_lager.global_position = Vector3(gleis.x, 0.0, gleis.z) + quer * 1.6
		_lager.look_at(Vector3(gleis.x, 0.0, gleis.z), Vector3.UP, true)
		ladepunkt = Kaufpunkt.new().einrichten("Kristallbombe aufladen", 0, null, 3.2)
		bunker.add_child(ladepunkt)
		ladepunkt.global_position = _lager.global_position + Vector3(0, 1.1, 0)
		ladepunkt.pruefung = _lade_hindernis
		ladepunkt.benutzt.connect(func(_sp: Spieler) -> void: bombe_laden())
	var warte: Grubensteuerung = bunker.anker.get("grubensteuerung")
	if warte != null and warte.wahlschalter != null:
		wartepunkt = Kaufpunkt.new().einrichten("Grubenwarte übernehmen", 0, null, 2.6)
		bunker.add_child(wartepunkt)
		var w := warte.wahlschalter
		wartepunkt.global_position = w.global_position + w.global_basis.x.normalized() * 0.8 + Vector3(0, 0.15, 0)
		wartepunkt.aktiv = false
		wartepunkt.benutzt.connect(func(_sp: Spieler) -> void: warte_uebernehmen())


## Warum die Bombe gerade nicht auf die Bahn kann ("" = es geht).
func _lade_hindernis(_sp: Spieler) -> String:
	if logik.festung != Chor.Festung.LADEN:
		return "-"
	var bahn := bunker.bahn
	if bahn == null or _lager == null or bahn.gleis != Bahnnetz.RING or bahn.global_position.distance_to(_lager.global_position) > 6.0:
		return "Die Bahn muss am Reaktor halten"
	if not bahn.steht():
		return "Die Bahn muss stehen"
	return ""


## Die Bombe kommt auf die Bahn (hinten am Fahrerplatz).
func bombe_laden() -> bool:
	if not logik.bombe_laden():
		return false
	var bahn := bunker.bahn
	if bahn != null:
		fracht = Kristallfracht.new().bauen(Zombie.EBENE_ZOMBIE, 0.55)
		bahn.add_child(fracht)
		fracht.position = Vector3(0, Grubenbahn.SCHIENE + Grubenbahn.DECK, -1.5)
		fracht.getroffen.connect(_fracht_getroffen)
		Effekte.klang_bei(bunker, Klang.maschine("stellmotor"), fracht.global_position, 0.0, 0.8)
	if _lager != null:
		_lager.visible = false
	if ladepunkt != null:
		ladepunkt.aktiv = false
	_knapp = false
	_rampe = false
	_bis_nachschub = 2.0
	_ansage(tr("Kristallbombe geladen · ab in die Hängebank"), FARBE)
	funk("geladen")
	geaendert.emit()
	return true


func _fracht_getroffen(wucht: float) -> void:
	_fracht_schaden(wucht * Chor.FRACHT_SCHUSS)


func _fracht_schaden(menge: float) -> void:
	if fracht == null:
		return
	var ort := fracht.global_position
	if logik.fracht_schaden(menge):
		_fracht_platzt(ort)
		return
	fracht.unruhe_setzen(1.0 - logik.fracht / Chor.FRACHT_STABIL)
	if not _knapp and logik.fracht < Chor.FRACHT_STABIL * 0.35:
		_knapp = true
		funk("knapp")


## Die Bombe platzt: Explosion, der Chor wird lauter, am Reaktor wartet die nächste.
func _fracht_platzt(ort: Vector3) -> void:
	if fracht != null:
		fracht.queue_free()
		fracht = null
	Granate.druckwelle(bunker, ort, null)
	Effekte.lichtblitz(bunker, ort + Vector3(0, 1.0, 0), FARBE, 10.0, 24.0, 1.2)
	for sp: Spieler in _alle_spieler():
		if is_instance_valid(sp) and not sp.tot:
			var d := sp.global_position.distance_to(ort)
			if d < Chor.EXPLOSION_WEITE:
				sp.schaden_nehmen(Chor.EXPLOSION_SCHADEN * (1.0 - d / Chor.EXPLOSION_WEITE * 0.6), ort)
	if _lager != null:
		_lager.visible = true
	if ladepunkt != null:
		ladepunkt.aktiv = true
	_ansage(tr("Die Kristallbombe ist geplatzt · der Chor wird lauter"), Color(1.0, 0.35, 0.3))
	funk("geplatzt")
	geaendert.emit()


func _zeche_gleis() -> int:
	var bahn := bunker.bahn
	if bahn == null:
		return -1
	for i in bahn.netz.abzweige.size():
		if bahn.netz.abzweige[i].name == "zeche":
			return i + 1
	return -1


func _festung(delta: float) -> void:
	match logik.festung:
		Chor.Festung.FAHRT:
			_fahrt(delta)
		Chor.Festung.UEBERNAHME:
			_uebernahme(delta)
		Chor.Festung.BOSS:
			if _boss_in >= 0.0:
				_boss_in -= delta
				if _boss_in < 0.0:
					if bunker.regie.is_physics_processing():
						betriebsfuehrer_rufen()
					else:
						_boss_in = 1.0


## Die Fahrt mit der Bombe: Zombies an der Fracht zehren an ihr, die Bahn lockt alles an, oben ist das Ziel.
func _fahrt(delta: float) -> void:
	var bahn := bunker.bahn
	if fracht == null or bahn == null:
		return
	var ort := fracht.global_position
	var nah := 0
	for z: Zombie in bunker.regie.lebend:
		if is_instance_valid(z) and not z.ist_tot() and z.global_position.distance_to(ort) < Chor.FRACHT_NAH:
			nah += 1
	if nah > 0:
		_fracht_schaden(Chor.fracht_zehrt(nah, delta))
		if fracht == null:
			return
	var zeche := _zeche_gleis()
	if bahn.gleis == zeche:
		if not _rampe and bahn.netz.zahnstange(bahn.gleis, bahn.s):
			_rampe = true
			funk("rampe")
		if bahn.s >= float(bahn.netz.abzweige[zeche - 1].laenge) - Chor.ANKUNFT and bahn.steht():
			fracht_oben()
			return
	_bis_laerm -= delta
	if _bis_laerm <= 0.0:
		_bis_laerm = 3.0
		Tarnung.laerm(get_tree(), ort, Chor.FRACHT_LAERM)
	_bis_nachschub -= delta
	if _bis_nachschub <= 0.0:
		_bis_nachschub = _zufall.randf_range(Chor.FRACHT_NACHSCHUB.x, Chor.FRACHT_NACHSCHUB.y)
		var regie := bunker.regie
		if regie.lebend.size() < Wellen.max_gleichzeitig(regie.stufe):
			regie._spawne()


## Die Bombe steht oben in der Hängebank: Punkte, die Grubenwarte ist dran.
func fracht_oben() -> void:
	if not logik.fracht_angekommen():
		return
	if fracht != null:
		fracht.unruhe_setzen(0.0)
	bunker.konto.gutschrift(Chor.TURBINE_PUNKTE)
	if wartepunkt != null:
		wartepunkt.aktiv = true
	_ansage(tr("Die Bombe ist oben · übernehmt die Grubenwarte"), LEJLA)
	funk("oben")
	geaendert.emit()


func warte_uebernehmen() -> bool:
	if not logik.warte_uebernehmen():
		return false
	if wartepunkt != null:
		wartepunkt.aktiv = false
		Effekte.klang_bei(bunker, Klang.maschine("stellmotor"), wartepunkt.global_position, 0.0, 1.1)
		Tarnung.laerm(get_tree(), wartepunkt.global_position, 40.0)
	_bis_nachschub = 1.0
	_halb = false
	funk("warte")
	geaendert.emit()
	return true


func jemand_in_der_warte() -> bool:
	for sp: Spieler in _alle_spieler():
		if is_instance_valid(sp) and not sp.tot and BunkerPlan.bereich_von(sp.global_position) == BunkerPlan.LEITSTAND:
			return true
	return false


func _uebernahme(delta: float) -> void:
	if logik.uebernahme_laufen(delta, jemand_in_der_warte()):
		uebernahme_fertig()
		return
	var prozent := int(100.0 * logik.uebernahme_anteil())
	if prozent != _prozent:
		_prozent = prozent
		geaendert.emit()
	_bis_nachschub -= delta
	if _bis_nachschub <= 0.0:
		_bis_nachschub = _zufall.randf_range(Chor.TURBINE_NACHSCHUB.x, Chor.TURBINE_NACHSCHUB.y)
		var regie := bunker.regie
		if regie.lebend.size() < Wellen.max_gleichzeitig(regie.stufe):
			regie._spawne()


## Die Warte ist übernommen: kurz darauf der Betriebsführer.
func uebernahme_fertig() -> void:
	if logik.festung == Chor.Festung.UEBERNAHME:
		logik.uebernahme = Chor.UEBERNAHME_DAUER
		logik.uebernahme_laufen(0.0, true)
	if logik.festung != Chor.Festung.BOSS:
		return
	bunker.konto.gutschrift(Chor.TURBINE_PUNKTE)
	_ansage(tr("Grubenwarte übernommen"), LEJLA)
	_boss_in = Chor.BOSS_NACH
	geaendert.emit()


func betriebsfuehrer_rufen() -> bool:
	if is_instance_valid(betriebsfuehrer) or logik.festung != Chor.Festung.BOSS:
		return false
	if not bunker.regie.boss_rufen("betriebsfuehrer"):
		_boss_in = 1.0
		return false
	betriebsfuehrer = bunker.regie.boss
	betriebsfuehrer.gestorben.connect(_betriebsfuehrer_tot)
	funk("betriebsfuehrer")
	geaendert.emit()
	return true


func _betriebsfuehrer_tot(_z: Zombie, _zone: StringName) -> void:
	if not logik.betriebsfuehrer_gefallen():
		return
	bunker.konto.gutschrift(Chor.KAPITEL_PUNKTE)
	var wache: Wachanlage = bunker.anker.get("wachanlage")
	if wache != null:
		wache.uebergeben()
	var warte: Grubensteuerung = bunker.anker.get("grubensteuerung")
	if warte != null and warte.wettertueren != null:
		warte.wettertueren.kosten = 0
	_ansage(tr("KAPITEL 2 GESCHAFFT · der Chor wird leiser"), LEJLA)
	funk("fertig2")
	geaendert.emit()
