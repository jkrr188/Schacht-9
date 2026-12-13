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
		if _start_in < 0.0 and logik.schritt == Chor.Schritt.SCHALTER:
			funk("start")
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
