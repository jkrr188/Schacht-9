class_name Chorwerk
extends Node
## Die Geschichte „Der Chor“ im Bunker (bunker.chor; Zahlen und Rechenlogik ohne Szene in Chor). Führt den Chor-Pegel
## (lauter mit jeder Welle, leiser mit jedem Kapitel), dreht über Stellschrauben an der Regie (Anzahl je Welle,
## Gegnerleben über Regie.zombie_werte) und führt die Kapitel. Lejla funkt dazu von der Hängebank (Text in der
## Zielleiste, kein Sprecher). Nur im Wellenmodus; Run und Geisterschicht haben ihre eigene Regie.
## Die Geschichte ist freiwillig: Sie wartet (bereit), bis jemand am Grubenfunk in der Schachthalle Lejlas Ruf annimmt
## (annehmen). Vorher gibt es keinen Pegel, keinen Funk und kein Ziel, und der Hauptschalter schaltet den Strom direkt.
## Steht außerhalb des Raumschlafs: Die Turbine darf nicht mit der Turbinenhalle einschlafen.

signal geaendert

const FARBE := Color(1.0, 0.45, 0.6)          ## Farbe des Chors (Pegel, Ansagen)
const LEJLA := Color(0.35, 0.86, 0.75)
const FUNK_DAUER := 9.0
const FUNK_ORT := Vector2(5.0, 0.141)         ## Grubenfunk: Meter von der Westwand der Schachthalle, Tiefe der Wandvorlage

## Was Lejla funkt (deutsch; jede Zeile steht auch in Englisch.TEXTE).
const FUNK := {
	"start_strom": "Lejla hier, Funkstelle Hängebank. Licht habt ihr schon, gut. Aber das hat ihn geweckt: Da kommt was die Fahrten hoch.",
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
	"sender": "Jetzt nach oben. Der Ausweis liegt in der Warte. In der Direktion steht, was der Direktor gebaut hat. Von dort sendet er.",
	"mast": "Das ist der Sender. Er ist durch den Boden gewachsen. Drei Verstärker an den Wänden, die speisen ihn. Schießt sie runter!",
	"laden": "Er lädt! Geht ihm aus den Augen, duckt euch hinter irgendwas!",
	"getroffen": "Er hat euch erwischt. Ich hab euch im Funk singen hören. Bleibt in Deckung, wenn er lädt!",
	"verstaerker2": "Einer ist hin! Noch zwei.",
	"verstaerker1": "Noch einer! Er wird schon leiser.",
	"still": "Der Mast schweigt. Und jetzt kommt er selbst raus. Der Gastgeber. So hat sich der Direktor immer genannt.",
	"fertig3": "Der Direktor ist tot. Der Sender gehört euch, und er hat eure Waffe gestimmt. Bleibt nur noch das Herz.",
	"finale": "Letzter Gang. Runter in den Krater, zum Herzen der Ader. Die Bombe schick ich euch mit dem Korb nach.",
	"ader": "Sie wacht auf. Alles, was ihr bisher gehört habt, kommt von da unten. Zerschlagt ihr das Herz!",
	"wahl": "Das Herz liegt offen. Die Bombe hängt an der Haspel. Und die Werksleitung ist auf meiner Leitung: fünfzigtausend, wenn die Bombe kalt bleibt. Ich sag nichts dazu.",
	"scharf": "Sie ist scharf! Neunzig Sekunden! Zum Korb, rauf bis zur Zeche, sofort!",
	"dreissig": "Dreißig Sekunden! Ich halt den Korb für euch!",
	"praemie": "Ihr nehmt das Geld. Gut. Um sechs singt er trotzdem. Lejla Ende.",
	"ausgefahren": "Ihr seid oben! Gleich … Haltet euch fest!",
}

var bunker: Bunker
var logik := Chor.new()
var bereit := false                     ## Wellenmodus: Die Geschichte gibt es, sie wartet am Grubenfunk
var aktiv := false                      ## sie läuft: Jemand hat Lejlas Ruf angenommen (annehmen)
var funkgeraet: Grubenfunk              ## der Apparat in der Schachthalle
var obersteiger: Zombie
var funk_text := ""                     ## was Lejla gerade funkt (Zielleiste)
var funk_bis := 0                       ## bis dahin steht es da (Millisekunden der Uhr, nur Anzeige)

var _zufall := RandomNumberGenerator.new()
var _start_in := -1.0                   ## Sekunden bis zum nächsten Funkspruch, der sagt, was ansteht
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
# Kapitel 3
var mast: Sendemast                     ## der Sendemast in der Direktion (bunker.anker.sendemast)
var direktor: Zombie
var _sekunde := -1
var _getroffen_gefunkt := false
# Kapitel 4
var dauerpunkt: Kaufpunkt
var scharfpunkt: Kaufpunkt              ## an der Haspel: Bombe scharf machen
var praemienpunkt: Kaufpunkt            ## an der Haspel: Prämie der Werksleitung
var zuendung: Kristallfracht            ## die scharfe Bombe an der Haspel
var _ende_in := -1.0                    ## Sekunden bis zum Endbild
var _dreissig := false


func einrichten(b: Bunker) -> Chorwerk:
	bunker = b
	_zufall.randomize()
	bereit = Steuerung.modus == Steuerung.WELLEN
	if not bereit:
		return self
	b.stromhebel_gezogen.connect(turbine_starten)
	b.licht.strom_ist_an.connect(_strom_da)
	b.regie.welle_beginnt.connect(_welle_beginnt)
	b.regie.welle_endet.connect(_welle_endet)
	if b.hud != null:
		b.hud.add_child(Chorpegel.new(self))
	_funk_aufstellen()
	return self


## Der Grubenfunk hängt an der Wandvorlage der Südwand der Schachthalle (Fuellort._lisenen), neben dem Markenbrett.
func _funk_aufstellen() -> void:
	if BunkerPlan.kolonie:   # die Kolonie hat keine Schachthalle: die Geschichte schläft dort
		return
	var raum := BunkerPlan.raum("eingang")
	var r: Rect2 = raum.rechteck
	funkgeraet = Grubenfunk.new().bauen(bunker, Bunker.ebene_von(raum.bereich))
	funkgeraet.position = Vector3(r.position.x + FUNK_ORT.x, float(raum.y) + Grubenfunk.HOEHE, r.end.y - FUNK_ORT.y)
	funkgeraet.rotation.y = PI
	bunker.add_child(funkgeraet)
	funkgeraet.abgehoben.connect(annehmen)


## Schläft die Geschichte noch (es gibt sie, aber niemand hat Lejlas Ruf angenommen)?
func schlaeft() -> bool:
	return bereit and not aktiv


## Jemand nimmt Lejlas Ruf an: Ab jetzt läuft die Geschichte (Pegel, Funk, Ziele). Brennt das Licht schon, fällt die
## Turbine weg und der Obersteiger kommt gleich; sonst fährt der Hauptschalter ab jetzt erst die Turbine an.
func annehmen(_sp: Spieler = null) -> bool:
	if not bereit or aktiv or bunker.regie.vorbei:
		return false
	aktiv = true
	if funkgeraet != null:
		funkgeraet.angenommen()
	if bunker.licht.strom:
		logik.schritt = Chor.Schritt.OBERSTEIGER
		logik.turbine = Chor.TURBINE_DAUER
		_boss_in = Chor.BOSS_NACH
		funk("start_strom")
	else:
		bunker.strom_abfangen = true   # der Hauptschalter fährt erst die Turbine an (turbine_starten)
		funk("start")
	_ansage(tr("DER CHOR · Kapitel 1 · Blackout"), LEJLA)
	geaendert.emit()
	return true


func _process(delta: float) -> void:
	if not aktiv or bunker.regie.vorbei:
		return
	if _start_in >= 0.0:
		_start_in -= delta
		if _start_in < 0.0 and logik.kapitel == 1 and logik.schritt == Chor.Schritt.SCHALTER:
			funk("start")
		elif _start_in < 0.0 and logik.kapitel == 2:
			funk("festung")
		elif _start_in < 0.0 and logik.kapitel == 3:
			funk("sender")
		elif _start_in < 0.0 and logik.kapitel == 4:
			funk("finale")
	if _ende_in >= 0.0:
		_ende_in -= delta
		if _ende_in < 0.0:
			_ende_zeigen()
		return
	if logik.kapitel == 2:
		_festung(delta)
		return
	if logik.kapitel == 3:
		_sender(delta)
		return
	if logik.kapitel == 4:
		_finale(delta)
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
	if logik.kapitel == 3:
		return logik.sender in [Chor.Sender.VERSTAERKER, Chor.Sender.DIREKTOR]
	if logik.kapitel == 4:
		return logik.finale in [Chor.Finale.ADER, Chor.Finale.WAHL, Chor.Finale.AUSFAHRT]
	return false


func funk_laeuft() -> bool:
	return funk_text != "" and Time.get_ticks_msec() < funk_bis


func _ansage(text: String, farbe := FARBE) -> void:
	if bunker.hud != null:
		bunker.hud.ansage(text, farbe)


# --- Pegel -----------------------------------------------------------------------------------------------------------

func _welle_beginnt(_nummer: int) -> void:
	if not aktiv:
		return   # ohne Geschichte kein Chor: Die Wellen laufen, wie die Regie sie stellt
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
	if not aktiv:
		return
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
	if not aktiv:
		bunker.licht.strom_an()
		return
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
	if not aktiv:
		return   # freie Schicht: Strom ist einfach Strom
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
	bunker.hud.terminal.melden("01   /   +%d" % Chor.KAPITEL_PUNKTE, "Free turret upgrade. Park the cart under the depot crane." if Sprache.englisch() else "Gratis Geschütz für die Lore. Im Lokschuppen unter dem Kran parken.")
	funk("fertig")
	_festung_aufbauen()
	_start_in = 12.0   # nach dem Kapitel funkt Lejla, was als Nächstes kommt
	geaendert.emit()


## Hat das Chorwerk den Obersteiger schon gelegt (die letzte Schicht ruft ihn dann nicht noch einmal)?
func obersteiger_besiegt() -> bool:
	return logik.kapitel > 1   # bleibt 1, solange die Geschichte schläft; auch nach der Dauerschicht ist er besiegt


## Für Tests und foto.gd: Wer vorspult, hat Lejlas Ruf angenommen.
func _wach() -> bool:
	if not aktiv:
		annehmen()
	return aktiv


## Spult Kapitel 1 vor (Tests, foto.gd): bis = Chor.Schritt, bei OBERSTEIGER steht die Turbine voll.
func vorspulen(bis: int) -> void:
	if not _wach():
		return
	if bis >= Chor.Schritt.TURBINE and logik.schritt == Chor.Schritt.SCHALTER:
		turbine_starten()
	if bis >= Chor.Schritt.OBERSTEIGER and logik.schritt == Chor.Schritt.TURBINE:
		turbine_fertig()
	geaendert.emit()


## Spult bis Kapitel 2 vor (Tests, foto.gd): Kapitel 1 gilt als geschafft, Kapitel 2 bis zum Schritt bis (Chor.Festung).
func vorspulen_festung(bis: int) -> void:
	if not _wach():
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
var fracht_feinde := 0

func reststrecke() -> float:
	var bahn := bunker.bahn
	if bahn == null or bahn.gleis <= 0 or bahn.gleis != _zeche_gleis():
		return -1.0
	return maxf(0.0,float(bahn.netz.abzweige[bahn.gleis-1].laenge)-bahn.s)

func _fahrt(delta: float) -> void:
	var bahn := bunker.bahn
	if fracht == null or bahn == null:
		return
	var ort := fracht.global_position
	var nah := 0
	for z: Zombie in bunker.regie.lebend:
		if is_instance_valid(z) and not z.ist_tot() and z.global_position.distance_squared_to(ort) < Chor.FRACHT_NAH * Chor.FRACHT_NAH:
			nah += 1
	fracht_feinde = nah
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
	bunker.hud.terminal.melden("02   /   +%d" % Chor.KAPITEL_PUNKTE, "Free security alarms and ventilation doors. Activate them in the control room." if Sprache.englisch() else "Wachalarm und Wettertüren sind jetzt kostenlos. Nutze die Steuerung in der Grubenwarte.")
	funk("fertig2")
	_sender_aufbauen()
	_start_in = 12.0
	geaendert.emit()


## Spult bis Kapitel 3 vor (Tests, foto.gd): Kapitel 1 und 2 gelten als geschafft, Kapitel 3 bis zum Schritt bis
## (Chor.Sender).
func vorspulen_sender(bis: int) -> void:
	if not _wach():
		return
	if logik.kapitel < 3:
		logik.schritt = Chor.Schritt.FERTIG
		logik.festung = Chor.Festung.FERTIG
		logik.kapitel = 3
		_sender_aufbauen()
	if bis >= Chor.Sender.VERSTAERKER and logik.sender == Chor.Sender.HINAUF:
		sender_erreicht()
	if bis >= Chor.Sender.DIREKTOR and logik.sender == Chor.Sender.VERSTAERKER and mast != null:
		mast.alle_zerschiessen()
	geaendert.emit()


# --- Kapitel 3: Der Sender -------------------------------------------------------------------------------------------

func _sender_aufbauen() -> void:
	if mast != null:
		return
	mast = bunker.anker.get("sendemast")
	if mast != null:
		mast.verstaerker_kaputt.connect(_verstaerker_kaputt)


func jemand_in_der_direktion() -> bool:
	for sp: Spieler in _alle_spieler():
		if is_instance_valid(sp) and not sp.tot and BunkerPlan.bereich_von(sp.global_position) == BunkerPlan.DIREKTION:
			return true
	return false


## Sekunden bis zum nächsten Puls (für die Zielleiste).
func puls_in() -> int:
	return ceili(maxf(0.0, logik.puls_bis))


func _sender(delta: float) -> void:
	match logik.sender:
		Chor.Sender.HINAUF:
			if jemand_in_der_direktion():
				sender_erreicht()
		Chor.Sender.VERSTAERKER:
			match logik.puls_takt(delta):
				1:
					_puls_laden()
				2:
					puls()
			var sekunde := puls_in()
			if sekunde != _sekunde:
				_sekunde = sekunde
				geaendert.emit()
			_bis_nachschub -= delta
			if _bis_nachschub <= 0.0:
				_bis_nachschub = _zufall.randf_range(Chor.SENDER_NACHSCHUB.x, Chor.SENDER_NACHSCHUB.y)
				var regie := bunker.regie
				if regie.lebend.size() < Wellen.max_gleichzeitig(regie.stufe):
					regie._spawne()
		Chor.Sender.DIREKTOR:
			if _boss_in >= 0.0:
				_boss_in -= delta
				if _boss_in < 0.0:
					if bunker.regie.is_physics_processing():
						direktor_rufen()
					else:
						_boss_in = 1.0


## Jemand steht in der Direktion: Der Mast wacht auf.
func sender_erreicht() -> bool:
	if not logik.sender_erreicht():
		return false
	if mast != null:
		mast.wecken()
		Effekte.klang_bei(bunker, Klang.quest("herz"), mast.global_position + Vector3(0, Sendemast.KERN, 0), 2.0, 0.6)
	_bis_nachschub = 2.0
	_ansage(tr("Der Sender · zerschieß die drei Verstärker"), FARBE)
	funk("mast")
	geaendert.emit()
	return true


func _puls_laden() -> void:
	if mast == null:
		return
	mast.laden(true)
	Effekte.klang_bei(bunker, Klang.quest("saat_warnung"), mast.global_position + Vector3(0, Sendemast.KERN, 0), 6.0, 0.55)
	if _spieler_oben():
		_ansage(tr("Der Sender lädt · geh in Deckung!"), FARBE)
		if logik.puls_treffer == 0 and not _getroffen_gefunkt:
			funk("laden")


func _spieler_oben() -> bool:
	for sp: Spieler in _alle_spieler():
		if is_instance_valid(sp) and not sp.tot and BunkerPlan.etage_von(sp.global_position.y) == BunkerPlan.CHEFETAGE:
			return true
	return false


## Der Puls geht durch die Etage: Wer den Mast sieht, den trifft er.
func in_deckung(sp: Spieler) -> bool:
	if mast == null or BunkerPlan.etage_von(sp.global_position.y) != BunkerPlan.CHEFETAGE:
		return true
	var kern := mast.global_position + Vector3(0, Sendemast.KERN, 0)
	var auge := sp.kamera.global_position - Vector3(0, 0.3, 0) if sp.kamera != null else sp.global_position + Vector3(0, 1.2, 0)
	var ausser: Array[RID] = [sp.get_rid()]
	return auge.distance_to(kern) > Chor.PULS_WEITE or mast.deckung(auge, ausser)

func puls() -> void:
	if mast == null:
		return
	mast.puls()
	var kern := mast.global_position + Vector3(0, Sendemast.KERN, 0)
	Effekte.klang_bei(bunker, Klang.quest("puls"), kern, 8.0, 0.8)
	var getroffen := false
	for sp: Spieler in _alle_spieler():
		if not is_instance_valid(sp) or sp.tot or BunkerPlan.etage_von(sp.global_position.y) != BunkerPlan.CHEFETAGE:
			continue
		if in_deckung(sp):
			continue
		sp.schaden_nehmen(Chor.PULS_SCHADEN, kern)
		sp.erschuettern(0.6)
		logik.puls_trifft()
		getroffen = true
	if getroffen:
		_ansage(tr("Der Chor singt durch dich · der Pegel steigt"), Color(1.0, 0.35, 0.3))
		if not _getroffen_gefunkt:
			_getroffen_gefunkt = true
			funk("getroffen")
	geaendert.emit()


func _verstaerker_kaputt(rest: int) -> void:
	if not logik.verstaerker_zerstoert():
		if logik.sender == Chor.Sender.VERSTAERKER:
			bunker.konto.gutschrift(Chor.TURBINE_PUNKTE / 2)
			funk("verstaerker%d" % clampi(rest, 1, 2))
			geaendert.emit()
		return
	bunker.konto.gutschrift(Chor.TURBINE_PUNKTE)
	if mast != null:
		mast.verstummen()
	_ansage(tr("Der Sender schweigt"), LEJLA)
	funk("still")
	_boss_in = Chor.BOSS_NACH
	geaendert.emit()


## Der Direktor steigt aus dem Mast (der Gastgeber, Boss der Chefetage).
func direktor_rufen() -> bool:
	if is_instance_valid(direktor) or logik.sender != Chor.Sender.DIREKTOR:
		return false
	var ort := Vector3.INF
	if mast != null:
		var r: Rect2 = BunkerPlan.raum("direktion").rechteck
		var mitte := r.get_center()
		var weg := Vector3(mitte.x, mast.global_position.y, mitte.y) - mast.global_position
		ort = mast.global_position + weg.normalized() * 2.0
	if not bunker.regie.boss_rufen("gastgeber", ort):
		_boss_in = 1.0
		return false
	direktor = bunker.regie.boss
	direktor.gestorben.connect(_direktor_tot)
	if mast != null:
		mast.puls()
	Effekte.klang_bei(bunker, Klang.quest("ruf"), direktor.global_position + Vector3(0, 2.0, 0), 8.0, 0.8)
	geaendert.emit()
	return true


func _direktor_tot(_z: Zombie, _zone: StringName) -> void:
	if not logik.direktor_gefallen():
		return
	bunker.konto.gutschrift(Chor.KAPITEL_PUNKTE)
	_ansage(tr("KAPITEL 3 GESCHAFFT · der Chor wird leiser"), LEJLA)
	funk("fertig3")
	var w := bunker.spieler.waffe
	var vorher := w.stufe
	var titel := sender_stimmt(bunker.spieler)
	var voll := w.stufe <= vorher   # schon ganz oben: sender_stimmt hat Punkte gutgeschrieben
	var bonus := Chor.KAPITEL_PUNKTE
	var info := ""
	if voll:
		bonus += int(Resonanz.PREISE[Resonanz.STUFEN-1])/2
		info = "Resonance already maxed. Compensation included." if Sprache.englisch() else "Resonanz bereits maximal. Ausgleich im Betrag enthalten."
	elif Resonanz.ARTEN.has(w.resonanz):
		info = Sprache.t(Resonanz.zwei_info(w.resonanz) if w.resonanz_stufe==2 else Resonanz.ARTEN[w.resonanz].info)
	bunker.hud.terminal.melden("%s   /   +%d" % [titel,bonus],info)
	_finale_aufbauen()
	_start_in = 12.0
	geaendert.emit()


## Belohnung: Der Sender stimmt die Waffe in der Hand eine Resonanzstufe höher (ohne Resonanz: eine zufällige in
## Stufe I). Ist sie schon voll, gibt es den Preis der Stufe II als Punkte. Gibt den neuen Namen der Waffe zurück.
func sender_stimmt(sp: Spieler) -> String:
	if not is_instance_valid(sp) or sp.waffe == null:
		return ""
	var w := sp.waffe
	var arten := Resonanz.ARTEN.keys()
	var neu := Chor.sender_resonanz(w.resonanz, w.stufe, String(arten[_zufall.randi() % arten.size()]))
	var vorher := w.stufe
	if not neu.is_empty():
		w.stufe_setzen(String(neu[0]), int(neu[1]))   # eine Stufe der Waffenleiter (magie/waffenleiter.gd) umsonst
	if w.stufe <= vorher:
		bunker.konto.gutschrift(int(Resonanz.PREISE[Resonanz.STUFEN - 1]) / 2)   # schon ganz oben: Punkte statt Stufe
		return w.anzeige_name()
	var name := w.anzeige_name()
	_ansage(tr("Der Sender stimmt deine Waffe · %s") % name, Resonanz.farbe_von(w.resonanz))
	return name



# --- Kapitel 4: Herz + Ausfahrt --------------------------------------------------------------------------------------

## Spult bis Kapitel 4 vor (Tests, foto.gd): Kapitel 1 bis 3 gelten als geschafft, Kapitel 4 bis zum Schritt bis
## (Chor.Finale). Die Ader wird dabei nicht geweckt (ADER zählt nur den Schritt).
func vorspulen_finale(bis: int) -> void:
	if not _wach():
		return
	if logik.kapitel < 4:
		logik.schritt = Chor.Schritt.FERTIG
		logik.festung = Chor.Festung.FERTIG
		logik.sender = Chor.Sender.FERTIG
		logik.kapitel = 4
		_finale_aufbauen()
	if bis >= Chor.Finale.ADER and logik.finale == Chor.Finale.HERZ:
		logik.herz_erreicht()
	if bis >= Chor.Finale.WAHL and logik.finale == Chor.Finale.ADER:
		ader_gefallen()
	if bis >= Chor.Finale.AUSFAHRT and logik.finale == Chor.Finale.WAHL:
		bombe_scharf()
	geaendert.emit()


## Übernimmt das Chorwerk das Ende der Partie (dann ruft die letzte Schicht keinen eigenen Sieg aus)?
func uebernimmt_sieg() -> bool:
	return (aktiv and logik.kapitel >= 4) or bunker.nebenraeume.dauerschicht


## Die Wahl an der Haspel (erst sichtbar, wenn das Herz zerschlagen ist).
func _finale_aufbauen() -> void:
	if scharfpunkt != null:
		return
	var ort := _haspel_ort()
	if not ort.is_finite():
		return
	# am Rand der Insel unter dem Ausleger, wo die Bombe hängt (nicht an der Haspel selbst, die hat ihren eigenen Punkt)
	var teile: Dictionary = bunker.anker.get("quest", {})
	var quer := Vector3(1, 0, 0)
	if teile.has("pfropfen_oben"):
		var oben: Vector3 = teile.pfropfen_oben
		var rand := Vector3(oben.x, ort.y, oben.z)
		var mitte := BunkerPlan.krater_mitte()
		var hin := (Vector3(mitte.x, ort.y, mitte.z) - rand).normalized()
		ort = rand + hin * 1.5
		# Der Ursprung der Haspel liegt unter dem begehbaren Inselboden.
		ort.y = BunkerPlan.raum("krater").y
		quer = hin.cross(Vector3.UP).normalized()
	dauerpunkt = Kaufpunkt.new().einrichten("Endless · Stay underground" if Sprache.englisch() else "Dauerschicht · Im Bunker bleiben", 0, null, 2.4)
	bunker.add_child(dauerpunkt)
	dauerpunkt.global_position = ort + Vector3.UP * 1.7
	dauerpunkt.aktiv = false
	dauerpunkt.hide()
	var schild := Label3D.new()
	schild.text = "∞  ENDLESS" if Sprache.englisch() else "∞  DAUERSCHICHT"
	schild.pixel_size = 0.0016
	schild.modulate = FARBE
	schild.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	dauerpunkt.add_child(schild)
	dauerpunkt.benutzt.connect(func(_sp: Spieler) -> void: weiterarbeiten())
	scharfpunkt = Kaufpunkt.new().einrichten("Bombe scharf machen", 0, null, 2.0)
	bunker.add_child(scharfpunkt)
	scharfpunkt.global_position = ort + quer * 0.8 + Vector3(0, 1.1, 0)
	scharfpunkt.aktiv = false
	scharfpunkt.benutzt.connect(func(_sp: Spieler) -> void: bombe_scharf())
	praemienpunkt = Kaufpunkt.new().einrichten("Prämie annehmen · Bombe bleibt kalt", 0, null, 2.0)
	bunker.add_child(praemienpunkt)
	praemienpunkt.global_position = ort - quer * 0.8 + Vector3(0, 1.1, 0)
	praemienpunkt.aktiv = false
	praemienpunkt.benutzt.connect(func(_sp: Spieler) -> void: praemie_nehmen())
	var ader: Mutterader = bunker.quest.ader if bunker.quest != null else null
	if ader != null and not ader.zerschlagen.is_connected(ader_gefallen):
		ader.zerschlagen.connect(ader_gefallen)


## Wo die Bombe in die Ader geht: an der Haspel auf der Insel (sonst über der Ader).
func _haspel_ort() -> Vector3:
	if bunker.quest != null and bunker.quest.haspel != null:
		return bunker.quest.haspel.global_position
	if bunker.anker.has("mutterader"):
		return bunker.anker.mutterader
	return Vector3.INF


func jemand_am_herz() -> bool:
	if not bunker.anker.has("mutterader"):
		return false
	var herz: Vector3 = bunker.anker.mutterader
	for sp: Spieler in _alle_spieler():
		if is_instance_valid(sp) and not sp.tot and BunkerPlan.etage_von(sp.global_position.y) == 0:
			var d := Vector2(sp.global_position.x - herz.x, sp.global_position.z - herz.z).length()
			if d < Chor.HERZ_NAH:
				return true
	return false


## Alle Lebenden stehen mindestens auf der Zeche (der Korb hat sie hinaufgebracht).
func alle_oben() -> bool:
	var jemand := false
	for sp: Spieler in _alle_spieler():
		if is_instance_valid(sp) and not sp.tot:
			jemand = true
			if BunkerPlan.etage_von(sp.global_position.y) < 1:
				return false
	return jemand


func _finale(delta: float) -> void:
	match logik.finale:
		Chor.Finale.HERZ:
			if jemand_am_herz():
				herz_erreicht()
		Chor.Finale.AUSFAHRT:
			_ausfahrt(delta)


## Am Krater: Die Mutterader erwacht (Kampf wie in der letzten Schicht).
func herz_erreicht() -> bool:
	if not logik.herz_erreicht():
		return false
	if bunker.quest != null:
		bunker.quest.ader_wecken()
	funk("ader")
	geaendert.emit()
	return true


## Das Herz ist zerschlagen: Die Bombe hängt an der Haspel, die Wahl liegt bei euch.
func ader_gefallen() -> bool:
	if not logik.ader_gefallen():
		return false
	_finale_aufbauen()
	var teile: Dictionary = bunker.anker.get("quest", {})
	var ort: Vector3 = teile.get("pfropfen_oben", _haspel_ort())
	if ort.is_finite():
		# die Bombe hängt am Seil unter dem Ausleger der Haspel, über dem Loch zur Ader
		zuendung = Kristallfracht.new().bauen(Bunker.ebene_von(BunkerPlan.bereich_nahe(ort)), 0.8, false)
		bunker.add_child(zuendung)
		zuendung.global_position = ort - Vector3(0, 1.05 if teile.has("pfropfen_oben") else 0.0, 0)
	if scharfpunkt != null:
		scharfpunkt.aktiv = true
		praemienpunkt.aktiv = true
		dauerpunkt.aktiv = true
		dauerpunkt.show()
	_ansage("Bomb · Endless · Bonus" if Sprache.englisch() else "Bombe · Dauerschicht · Prämie", FARBE)
	funk("wahl")
	geaendert.emit()
	return true


func weiterarbeiten() -> bool:
	if not aktiv or logik.kapitel != 4 or logik.finale != Chor.Finale.WAHL or not dauerpunkt or not dauerpunkt.aktiv:
		return false
	_wahl_weg()
	logik.finale = Chor.Finale.ENDE
	logik.kapitel_geschafft()
	aktiv = false
	bereit = false   # erzählt ist erzählt: Die Dauerschicht weckt die Geschichte nicht noch einmal
	bunker.regie.welle_beginnt.disconnect(_welle_beginnt)
	bunker.regie.welle_endet.disconnect(_welle_endet)
	bunker.regie.endkampf = false
	bunker.nebenraeume.dauerschicht = true
	if not bunker.regie.ausfahrt:
		bunker.regie.ausfahrt = true
		bunker.nebenraeume.freigeben()
	_ansage("Endless · Control room on the middle floor" if Sprache.englisch() else "Dauerschicht · Grubenwarte auf der mittleren Etage", FARBE)
	geaendert.emit()
	return true


func _wahl_weg() -> void:
	if dauerpunkt:
		dauerpunkt.aktiv = false
		dauerpunkt.hide()
	if scharfpunkt != null:
		scharfpunkt.aktiv = false
		praemienpunkt.aktiv = false


## Scharf: neunzig Sekunden bis zur Zündung, alles hinauf zur Zeche.
func bombe_scharf() -> bool:
	if not logik.bombe_scharf():
		return false
	_wahl_weg()
	if zuendung != null:
		zuendung.unruhe_setzen(0.6)
	_bis_nachschub = 1.0
	_bis_laerm = 0.0
	_dreissig = false
	_sekunde = -1
	bunker.regie.endkampf = false
	_ansage(tr("Die Bombe ist scharf · rauf zur Zeche!"), Color(1.0, 0.35, 0.3))
	funk("scharf")
	if is_instance_valid(bunker.spieler):
		bunker.spieler.erschuettern(0.4)
	geaendert.emit()
	return true


func praemie_nehmen() -> bool:
	if not logik.praemie_nehmen():
		return false
	_wahl_weg()
	bunker.konto.gutschrift(Chor.PRAEMIE)
	funk("praemie")
	_ende_in = 6.0
	geaendert.emit()
	return true


func _ausfahrt(delta: float) -> void:
	var ende := logik.ausfahrt_laufen(delta, alle_oben())
	if ende != Chor.Ende.KEINS:
		_zuenden(ende)
		return
	var sekunde := ceili(logik.ausfahrt)
	if sekunde != _sekunde:
		_sekunde = sekunde
		if zuendung != null:
			zuendung.unruhe_setzen(1.0 - logik.ausfahrt / Chor.AUSFAHRT_DAUER * 0.4)
		geaendert.emit()
	if not _dreissig and logik.ausfahrt <= 30.0:
		_dreissig = true
		funk("dreissig")
	_bis_laerm -= delta
	if _bis_laerm <= 0.0 and zuendung != null:
		_bis_laerm = 3.0
		Tarnung.laerm(get_tree(), zuendung.global_position, Chor.FRACHT_LAERM)
	_bis_nachschub -= delta
	if _bis_nachschub <= 0.0:
		_bis_nachschub = _zufall.randf_range(Chor.AUSFAHRT_NACHSCHUB.x, Chor.AUSFAHRT_NACHSCHUB.y)
		var regie := bunker.regie
		if regie.lebend.size() < Wellen.max_gleichzeitig(regie.stufe):
			regie._spawne()


## Die Bombe zündet: unten reißt die Ader, oben bebt alles. Kurz darauf das Endbild.
func _zuenden(ende: int) -> void:
	if ende == Chor.Ende.SCHWEIGT:
		funk("ausgefahren")
	var ort := zuendung.global_position if zuendung != null else _haspel_ort()
	if zuendung != null:
		zuendung.queue_free()
		zuendung = null
	if ort.is_finite():
		Granate.druckwelle(bunker, ort, null)
		Effekte.lichtblitz(bunker, ort + Vector3(0, 2.0, 0), FARBE, 20.0, 60.0, 2.5)
		Effekte.klang_bei(bunker, Klang.quest("ader_tod"), ort + Vector3(0, 2.0, 0), 10.0, 0.8)
	for k: Dictionary in bunker.anker.get("kristalle", []):
		var schein: OmniLight3D = k.schein
		if is_instance_valid(schein):
			schein.create_tween().tween_property(schein, "light_energy", 0.0, 2.0)
	for sp: Spieler in _alle_spieler():
		if is_instance_valid(sp):
			sp.erschuettern(1.0)
	_ende_in = 3.5
	geaendert.emit()


## Titel und Text des Endbilds.
static func ende_titel(ende: int) -> String:
	match ende:
		Chor.Ende.SCHWEIGT:
			return "Die Grube schweigt"
		Chor.Ende.PRAEMIE:
			return "Prämie ausgezahlt"
		Chor.Ende.MITSINGEN:
			return "Ihr singt mit"
	return ""


static func ende_text(ende: int) -> String:
	match ende:
		Chor.Ende.SCHWEIGT:
			return "Die Ader ist gesprengt, der Chor verstummt vor sechs. Am Korb zählt das Zählwerk die Ausgefahrenen. Es zeigt 5."
		Chor.Ende.PRAEMIE:
			return "Fünfzigtausend auf dem Konto. Die Bombe bleibt kalt, und um sechs singt der Chor trotzdem. Durchlauf 4 beginnt."
		Chor.Ende.MITSINGEN:
			return "Der Korb kam zu spät. Die Bombe zerreißt die Ader und euch mit. Lejla hört euch noch im Rauschen."
	return ""


func _ende_zeigen() -> void:
	var r := bunker.regie
	if r.vorbei:
		return
	r.statistik["ende_titel"] = ende_titel(logik.ende)
	r.statistik["ende_farbe"] = LEJLA if logik.ende == Chor.Ende.SCHWEIGT else (Color(1.0, 0.82, 0.35) if logik.ende == Chor.Ende.PRAEMIE else FARBE)
	r.sieg(ende_text(logik.ende))
