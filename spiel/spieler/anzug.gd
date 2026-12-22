class_name Anzug
extends RefCounted
## Module des Schutzanzugs (Anzugstation). Was eingebaut ist, sieht man auch am Körper: Haende baut die Teile an Ärmel
## und Handschuhe (Panzerschienen, Ladeclips, Dämpfpolster, Injektor-Kartusche, Halfterriemen, Armbandrechner).
## Die Kopflampe sitzt am Helm (Kopflampe, wie in der Geisterschicht): Die linke Hand greift zum Schalten an den Kopf.
## Dazu kommt der Prallschild: Er belegt keinen Platz, sondern wird an der Anzugstation geladen, fängt ein paar Schläge
## ganz ab, stößt den Schlagenden zurück und zerbricht dann (Prallschild im Bild, Schildgeber am linken Unterarm).

const PLAETZE := 4
const MODULE := {
	"panzerplatte": ["Panzerplatte", 1200, "+30 maximales Leben, fängt nach Ruhe den ersten Schlag ab"],
	"handschuh": ["Schnelllade-Handschuh", 1000, "25 % schneller nachladen"],
	"leisesohlen": ["Leisesohlen", 900, "75 % weniger Bewegungslärm"],
	"kopflampe": ["Kopflampe", 1100, "Helmlampe heller, weiter und breiter, Zombies sehen ihr Licht"],
	"injektor": ["Notfallinjektor", 1800, "Fängt einmal einen tödlichen Treffer ab, danach kurz schneller"],
	"rueckenhalfter": ["Rückenhalfter", 1500, "Dritter Waffenplatz"],
}
## Leuchtfarbe je Modul (Armbandrechner, Leuchtteile an den Händen)
const FARBEN := {
	"panzerplatte": Color(0.95, 0.72, 0.25),
	"handschuh": Color(1.0, 0.5, 0.15),
	"leisesohlen": Color(0.45, 0.75, 1.0),
	"kopflampe": Color(1.0, 0.88, 0.62),
	"injektor": Color(0.35, 1.0, 0.45),
	"rueckenhalfter": Color(0.85, 0.6, 0.4),
}
const PLATTE_RUHE := 6.0       ## Panzerplatte: so lange ohne Treffer, dann fängt sie den nächsten Schlag ab …
const PLATTE_ANTEIL := 0.4     ## … zu diesem Anteil
const SCHUB_DAUER := 4.0       ## Notfallinjektor: so lange danach schneller …
const SCHUB := 1.3             ## … um diesen Faktor

# --- Module in drei Stufen: Stufe 2 und 3 kosten Rohkristalle (Modulkauf an der Vitrine) -------------------------
const AUSBAU := {
	"panzerplatte": ["Panzerplatte", "Verbundpanzer", "Kristallpanzer"],
	"kopflampe": ["Kopflampe", "Fernlicht", "Brennstrahl"],
	"injektor": ["Notfallinjektor", "Doppelinjektor", "Kampfserum"],
}
const AUSBAU_TEXT := {
	"panzerplatte": ["", "fängt mehr ab und ist schneller wieder bereit", "abgefangene Schläge splittern auf alle ringsum"],
	"kopflampe": ["", "heller und viel weiter", "der Lichtkegel verbrennt Zombies vor dir"],
	"injektor": ["", "lädt sich mit Kills wieder auf", "lädt schneller, heilt mehr, langer Rausch"],
}
const AUSBAU_MAX := 3
const AUSBAU_KRISTALLE := [0, 0, 4, 8]     ## Rohkristalle für Stufe 2 und 3 (gemeinsame Zahlen des Umbaus)
const AUSBAU_FARBE := Color(0.45, 0.9, 1.0)
const PLATTE_RUHEN := [6.0, 6.0, 4.0, 3.0]      ## Ruhe je Stufe, bis die Platte wieder fängt
const PLATTE_ANTEILE := [0.4, 0.4, 0.6, 0.75]   ## … und so viel fängt sie ab
const SPLITTER_RADIUS := 3.2     ## Kristallpanzer: so weit fliegen die Splitter …
const SPLITTER_SCHADEN := 45.0   ## … und so hart treffen sie (dazu ein Stoß)
const FERNLICHT := [[1.0, 1.0], [1.0, 1.0], [1.3, 1.4], [1.5, 1.5]]   ## Lampe je Stufe: Helligkeit und Reichweite mal
const BRENN_WEITE := 9.0         ## Brennstrahl: so weit brennt der Kegel …
const BRENN_WINKEL := 13.0       ## … mit diesem halben Öffnungswinkel (Grad)
const BRENN_TAKT := 0.25
const BRENN_SCHADEN := 7.0       ## Schaden je Takt
const BRENN_FARBE := Color(1.0, 0.62, 0.3)
const SERUM_KILLS := [0, 0, 30, 18]            ## so viele Kills laden den Injektor wieder (0 = nie)
const SERUM_DAUER := [4.0, 4.0, 6.0, 9.0]      ## so lange danach schneller
const SERUM_HEILUNG := [0.55, 0.55, 0.55, 0.8] ## so viel vom vollen Leben gibt er zurück
const SERUM_FARBE := Color(0.75, 0.4, 1.0)

# --- Prallschild: kein Modul, sondern eine Ladung, die sich verbraucht ------------------------------------------
const SCHILD_LADUNGEN := 3      ## so viele Schläge fängt ein frisch geladener Schild ganz ab
const SCHILD_PREIS := 1500
const SCHILD_NACHGLUEHEN := 0.35   ## so lange nach einem abgefangenen Schlag fängt der Schirm weitere umsonst ab
const SCHILD_STOSS := 1.3       ## so hart prallt der Schlagende zurück (Zombie.stossen)
const SCHILD_FARBE := Color(0.35, 0.85, 1.0)

## die Panzerplatte hat einen Schlag abgefangen (die Hände blitzen auf)
signal platte_faengt
## der Notfallinjektor hat gespritzt (die Kartusche am Arm leert sich)
signal injiziert

## ein Modul hat eine neue Stufe (2 oder 3)
signal aufgewertet(id: String, stufe: int)
## der Kristallpanzer hat einen Schlag in Splitter verwandelt (von = Ort des Schlagenden)
signal splittert(von: Vector3)
## der Injektor hat sich mit Kills wieder geladen
signal injektor_geladen

## ein Modul steckt jetzt im Anzug (Anzugstation und HUD zeigen es)
signal eingesetzt(id: String)
## Prallschild: frisch geladen, hat einen Schlag abgefangen (rest Ladungen übrig, von = Ort des Schlagenden), ist zerbrochen
signal schild_geladen
signal schild_getroffen(rest: int, von: Vector3)
signal schild_zerbrochen(von: Vector3)
## die linke Hand greift an den Helm (Kopflampe schalten)
signal helmgriff
## der Anzug hat eine neue Stufe (Mark II bis V, spieler/marks.gd)
signal mark_gestiegen(stufe: int)
## Schubdüsen (Mark II): gezündet (luft = in der Luft), die Landung hat gestampft (wucht 0..1)
signal geschoben(luft: bool)
signal gestampft(wucht: float)
## Armschild: hat einen Schlag geblockt (perfekt = ganz, der Schlagende taumelt), ist leer zugeklappt
signal geblockt(perfekt: bool, von: Vector3)
signal block_leer
## Schildkuppel (Mark IV) steht
signal kuppel_gezuendet
## Überladung (Mark V) gezündet
signal ueberladen

var plaetze := PLAETZE            ## der Skilltree (Anzugtasche) kann einen dazugeben
var belegt: Array[String] = []
var stufen: Dictionary[String, int] = {}   ## Ausbau je Modul (fehlt = Stufe 1)
var injektor_bereit := false
var injektor_kills := 0           ## Kills seit dem letzten Stich (ab Stufe 2 laden sie ihn wieder)
var schild := 0                   ## Ladungen des Prallschilds
var mark := 1                     ## Stufe des Anzugs (Mark I bis V), gekauft im Anzuggerüst
var schub_ladungen := Marks.SCHUB_LADUNGEN   ## Schubdüsen: so viele Schübe fasst der Tank (Nachbrenner: drei)
var schub := 0.0                  ## … und so viele sind gerade geladen (für HUD und Hände)
var drohne_bereit := 1.0          ## Schulterdrohne (Mark III): 1 = der Angriffsbefehl ist geladen
var drohne_sturm := false         ## … sie ist gerade auf Befehl unterwegs
var kuppel_bereit := 1.0          ## Schildkuppel (Mark IV): 1 = geladen
var kuppel_halten := 0.0          ## … so weit ist die Taste schon gehalten (0..1)
var kuppel_rest := 0.0            ## … so lange steht die Kuppel noch (Sekunden)
var block := 0.0                  ## Armschild (ab Mark II): 0 = zu, 1 = ganz aufgeklappt (Hände, HUD)
var block_energie := Marks.SCHILD_ENERGIE   ## … seine Energie
var block_gesperrt := 0.0         ## … so lange bleibt er nach dem Leerlaufen noch zu (Sekunden)
var ueber_ladung := 0.0           ## Überladung (Mark V): 0..1, Kills laden sie
var ueber_rest := 0.0             ## … so lange läuft sie noch (echte Sekunden), 0 = aus
var schub_feuer := 0.0            ## 1 beim Zünden, klingt in einer Drittelsekunde ab (Flammen am Ärmel, Fahrtstriche, Sog)
var lampe_an := false             ## Kopflampe brennt gerade (für das HUD)
var uhr := ""
var pulsfarbe := Color("637979")
var implantate: Array[Color] = []
var puls_voll := false
var forschung := 0
var zeichen: Array[Color] = []    ## Meisterstücke der Schicht (Schichtwerk): je eine Glut am linken Ärmel
var _schild_bis := -100.0


func hat(id: String) -> bool:
	return id in belegt


func hindernis(id: String) -> String:
	if not MODULE.has(id):
		return "Unbekanntes Modul"
	if hat(id):
		return "Bereits eingebaut"
	if belegt.size() >= plaetze:
		return Sprache.t("Alle %d Plätze belegt") % plaetze
	return ""


func einsetzen(id: String) -> bool:
	if hindernis(id) != "":
		return false
	belegt.append(id)
	if id == "injektor":
		injektor_bereit = true
	eingesetzt.emit(id)
	return true


## Stufe eines Moduls: 0 = nicht eingebaut, sonst 1 bis 3.
func stufe(id: String) -> int:
	return int(stufen.get(id, 1)) if hat(id) else 0


## Name des Moduls auf seiner jetzigen (oder der genannten) Stufe.
func ausbau_name(id: String, auf := 0) -> String:
	var s := auf if auf > 0 else maxi(stufe(id), 1)
	if AUSBAU.has(id):
		return AUSBAU[id][clampi(s, 1, AUSBAU_MAX) - 1]
	return MODULE[id][0] if MODULE.has(id) else id


func ausbau_hindernis(id: String) -> String:
	if not AUSBAU.has(id):
		return "Kein Ausbau"
	if not hat(id):
		return "Erst einbauen"
	if stufe(id) >= AUSBAU_MAX:
		return "Voll ausgebaut"
	return ""


## Hebt ein eingebautes Modul um eine Stufe. false, wenn es nicht geht.
func aufwerten(id: String) -> bool:
	if ausbau_hindernis(id) != "":
		return false
	stufen[id] = stufe(id) + 1
	aufgewertet.emit(id, stufen[id])
	return true


func platte_ruhe() -> float:
	return PLATTE_RUHEN[clampi(stufe("panzerplatte"), 0, AUSBAU_MAX)]


func platte_anteil() -> float:
	return PLATTE_ANTEILE[clampi(stufe("panzerplatte"), 0, AUSBAU_MAX)]


## Ein Kill: Ab Stufe 2 lädt sich ein verbrauchter Injektor damit wieder. true, wenn er gerade voll wurde.
func kill() -> bool:
	var noetig: int = SERUM_KILLS[clampi(stufe("injektor"), 0, AUSBAU_MAX)]
	if noetig <= 0 or injektor_bereit:
		return false
	injektor_kills += 1
	if injektor_kills < noetig:
		return false
	injektor_kills = 0
	injektor_bereit = true
	injektor_geladen.emit()
	return true


## Hebt den Anzug auf Stufe stufe (nur aufwärts). false, wenn er sie schon hat.
func mark_setzen(stufe: int) -> bool:
	var neu := clampi(stufe, 1, Marks.MAX)
	if neu <= mark:
		return false
	mark = neu
	mark_gestiegen.emit(mark)
	return true


func schild_hindernis() -> String:
	return "Prallschild ist voll" if schild >= SCHILD_LADUNGEN else ""


## Lädt den Prallschild voll (Anzugstation).
func schild_laden() -> bool:
	if schild_hindernis() != "":
		return false
	schild = SCHILD_LADUNGEN
	_schild_bis = -100.0
	schild_geladen.emit()
	return true


## Legt eine einzelne Ladung nach (Schicht: Sanitäter, Kondensator aus dem Umformer). false, wenn der Schild schon voll ist.
func schild_ladung() -> bool:
	if schild >= SCHILD_LADUNGEN:
		return false
	schild += 1
	schild_geladen.emit()
	return true


## Ein Schlag trifft (jetzt = Spielzeit, von = Ort des Schlagenden): true, wenn der Prallschild ihn ganz abfängt.
## Jeder Schlag kostet eine Ladung; kurz danach glüht der Schirm nach und fängt weitere Schläge umsonst ab, damit
## eine Meute ihn nicht in einem Atemzug leert. Mit der letzten Ladung zerbricht er.
func schild_faengt(jetzt: float, von: Vector3) -> bool:
	if jetzt < _schild_bis:
		return true
	if schild <= 0:
		return false
	schild -= 1
	_schild_bis = jetzt + SCHILD_NACHGLUEHEN
	if schild > 0:
		schild_getroffen.emit(schild, von)
	else:
		schild_zerbrochen.emit(von)
	return true
