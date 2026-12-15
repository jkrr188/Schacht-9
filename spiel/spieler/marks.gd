class_name Marks
extends RefCounted
## Die Stufen des Anzugs, Mark I bis V: Zahlen und Regeln ohne Szene. Jede Mark gibt eine neue Bewegung oder Taste
## (nicht nur Prozente): II Schubdüsen (Ausweichsprung, in der Luft noch einmal, Landen stampft Zombies um),
## III Schulterdrohne, IV Schildkuppel, V Überladung. Gekauft wird im Anzuggerüst (kaufen/markkauf.gd), bezahlt mit
## Rohkristallen und Punkten, Mark V dazu mit einem Bosskern. Die Stufe steht in Anzug.mark; was sie am Spieler tut,
## führt Anzugtechnik (spieler/anzugtechnik.gd). Kosten sind gemeinsame Zahlen des Umbaus „Langzeitspaß“.

const MAX := 5
const NAMEN := ["", "Schutzanzug", "Schubdüsen", "Schulterdrohne", "Schildkuppel", "Überladung"]
const ZIFFERN := ["", "I", "II", "III", "IV", "V"]
const KRISTALLE := [0, 0, 10, 20, 35, 60]
const PUNKTE := [0, 0, 3000, 6000, 10000, 0]
const BOSSKERNE := [0, 0, 0, 0, 0, 1]
const GEBAUT := 5                      ## bis zu dieser Stufe ist die Technik im Spiel (wächst mit jedem Schritt)
const FARBE := Color(0.45, 0.8, 1.0)   ## Düsenblau: Flammen, Zeichen im HUD, Glut an den Ärmeln

# --- Mark II: Schubdüsen ------------------------------------------------------------------------------------
const DOPPELTIPP := 0.28               ## zweimal dieselbe Richtung in dieser Zeit = Ausweichsprung
const SCHUB_TEMPO := 17.0              ## m/s am Anfang des Schubs …
const SCHUB_ENDE := 7.5                ## … und an seinem Ende (so viel Schwung bleibt)
const SCHUB_DAUER := 0.22
const SCHUB_LADUNGEN := 2
const SCHUB_NACHLADEN := 2.4           ## Sekunden je Ladung (eine nach der anderen)
const SCHUB_SCHUTZ := 0.3              ## so lange nach dem Zünden trifft kein Schlag
const SCHUB_HUB := 2.4                 ## in der Luft hebt der Schub etwas an (m/s nach oben, mindestens)
const SCHUB_LAERM := 12.0
const STURZ := 19.0                    ## Sturzflug (in der Luft ducken): so schnell nach unten
const STURZ_HOEHE := 0.9               ## so lange (Sekunden × Fall) muss man schon in der Luft sein: 0,15 s
const STAMPF_AB := 6.5                 ## ab dieser Fallgeschwindigkeit stampft die Landung nach einem Schub in der Luft
const STAMPF_VOLL := 16.0              ## … und ab dieser mit voller Wucht
const STAMPF_RADIUS := Vector2(2.6, 4.6)     ## Umkreis bei schwacher und voller Wucht
const STAMPF_SCHADEN := Vector2(30.0, 90.0)  ## Schaden in der Mitte (fällt zum Rand auf ein Drittel)
const STAMPF_STOSS := Vector2(5.0, 9.0)      ## so schnell fliegen sie weg (Zombie.wegblasen)
const STAMPF_LAERM := 26.0
const NACHBRENNER := 3                 ## Ladungen mit Nachbrenner (Prüfstrecke unter PRUEF_ZEIT)
const PRUEF_ZEIT := 1.05               ## Sekunden über die Prüfstrecke: zu Fuß (7 m/s) nicht zu schaffen, mit zwei Schüben schon

# --- Mark III: Schulterdrohne -------------------------------------------------------------------------------
const DROHNE_WEITE := 15.0             ## so weit sieht und schießt sie
const DROHNE_MARKEN := 3               ## so viele Zombies markiert sie zugleich
const DROHNE_TAKT := 1.3               ## Sekunden zwischen zwei Schüssen von der Schulter …
const DROHNE_TAKT_STURM := 0.32        ## … und nach dem Angriffsbefehl
const DROHNE_SCHADEN := 34.0
const DROHNE_SCHADEN_JE_WELLE := 5.0
const DROHNE_STURM := 8.0              ## so lange hält sie nach dem Befehl die Stellung
const DROHNE_LADEN := 20.0             ## danach lädt sie so lange, bis der nächste Befehl geht
const DROHNE_TEMPO := 16.0             ## m/s im Anflug
const DROHNE_BEFEHL_WEITE := 30.0      ## so weit reicht der Befehl
const DROHNE_LEINE := 40.0             ## weiter weg vom Spieler bricht sie ab und kommt zurück

# --- Mark IV: Schildkuppel ----------------------------------------------------------------------------------
const KUPPEL_HALTEN := 0.35            ## so lange muss man die Taste halten, bis sie zündet
const KUPPEL_DAUER := 5.0
const KUPPEL_RADIUS := 3.2             ## Platz für vier
const KUPPEL_LADEN := 45.0             ## Sekunden, bis die nächste geht (zählt ab dem Zünden)
const KUPPEL_STOSS := 7.0              ## so schnell fliegen Zombies vom Rand zurück
const KUPPEL_TAKT := 0.4               ## ein Zombie prallt höchstens so oft ab
const KUPPEL_LAERM := 18.0

# --- Mark V: Überladung -------------------------------------------------------------------------------------
const UEBER_KILLS := 40                ## so viele Kills laden sie voll
const UEBER_DAUER := 10.0              ## echte Sekunden
const UEBER_ZEIT := 0.5                ## so langsam läuft die Welt (Engine.time_scale), der Träger läuft normal
const UEBER_RADIUS := 4.5              ## so weit brennt das blaue Feuer
const UEBER_TAKT := 0.5                ## echte Sekunden zwischen zwei Brandtreffern
const UEBER_BRAND := 30.0
const UEBER_BRAND_JE_WELLE := 6.0
const UEBER_LAERM := 30.0
const UEBER_FARBE := Color(0.3, 0.6, 1.0)


# --- Armschild (ab Mark II): Fächer am linken Unterarm, Aktion „blocken“ halten ---------------------------------
const SCHILD_AB := 2              ## ab dieser Stufe trägt der Anzug den Armschild
const SCHILD_BLOCK := 0.7         ## so viel eines Schlags von vorn fängt er ab …
const SCHILD_BLOCK_MK4 := 0.9     ## … ab Mark IV
const SCHILD_BLOCK_ELITE := 0.5   ## … bei Elite und Bossen höchstens
const SCHILD_WINKEL := 120.0      ## Öffnung nach vorn (Grad, ganz)
const SCHILD_PERFEKT := 0.25      ## so lange nach dem Aufklappen ist der Block perfekt: alles weg, der Zombie taumelt
const SCHILD_ENERGIE := 100.0     ## geblockter Schaden zieht davon ab
const SCHILD_LEER := 4.0          ## leer: so lange bleibt er funkenschlagend zu
const SCHILD_RUHE := 2.0          ## so lange nach dem letzten Block, dann lädt er …
const SCHILD_LADEN := 25.0        ## … mit so viel je Sekunde
const SCHILD_STREUUNG := 1.5      ## beim Blocken streut die Waffe so viel mehr
const SCHILD_TEMPO := 0.7         ## … und man läuft so viel langsamer
const SCHILD_KUPPEL := 1.0        ## Mark IV: Block so lange bei voller Energie halten = Schildkuppel
const SCHILD_STOSS := 1.6         ## perfekter Block: so hart taumelt der Schlagende zurück
const SCHILD_FARBE := Color(0.4, 0.88, 1.0)


## Anteil, den der Armschild abfängt: nach Stufe des Anzugs, Elite und Bosse höchstens zur Hälfte.
static func schild_block(stufe: int, elite: bool) -> float:
	if stufe < SCHILD_AB:
		return 0.0
	var anteil := SCHILD_BLOCK_MK4 if stufe >= 4 else SCHILD_BLOCK
	return minf(anteil, SCHILD_BLOCK_ELITE) if elite else anteil


## Kommt der Schlag von vorn? blick = Blickrichtung, weg = vom Spieler zum Schlagenden (beide in der Ebene).
static func schild_vorn(blick: Vector3, weg: Vector3) -> bool:
	var w := Vector2(weg.x, weg.z)
	var b := Vector2(blick.x, blick.z)
	if w.length() < 0.05 or b.length() < 0.001:
		return true
	return b.normalized().dot(w.normalized()) >= cos(deg_to_rad(SCHILD_WINKEL / 2.0))


static func ueber_brand(welle: int) -> float:
	return UEBER_BRAND + UEBER_BRAND_JE_WELLE * maxi(welle - 1, 0)


static func drohne_schaden(welle: int) -> float:
	return DROHNE_SCHADEN + DROHNE_SCHADEN_JE_WELLE * maxi(welle - 1, 0)


## Was Stufe stufe kostet: {kristalle, punkte, bosskerne}.
static func kosten(stufe: int) -> Dictionary:
	if stufe < 2 or stufe > MAX:
		return {"kristalle": 0, "punkte": 0, "bosskerne": 0}
	return {"kristalle": int(KRISTALLE[stufe]), "punkte": int(PUNKTE[stufe]), "bosskerne": int(BOSSKERNE[stufe])}


## „Mark II · Schubdüsen“
static func titel(stufe: int) -> String:
	var s := clampi(stufe, 1, MAX)
	return "Mark %s · %s" % [ZIFFERN[s], Sprache.t(NAMEN[s])]


## Warum man von mark aus die nächste Stufe (noch) nicht bekommt ("" = geht).
static func hindernis(mark: int) -> String:
	if mark >= MAX:
		return "Anzug ist voll ausgebaut"
	if mark + 1 > GEBAUT:
		return "Dieser Ausbausatz ist noch nicht freigegeben"
	return ""


## Tempo des Schubs nach zeit Sekunden: fällt weich von SCHUB_TEMPO auf SCHUB_ENDE.
static func schub_tempo(zeit: float) -> float:
	var t := clampf(zeit / SCHUB_DAUER, 0.0, 1.0)
	return lerpf(SCHUB_TEMPO, SCHUB_ENDE, t * t)


## Wucht einer Landung, 0..1 (0 = stampft nicht). fall = Fallgeschwindigkeit beim Aufsetzen (positiv).
static func stampf_wucht(fall: float) -> float:
	if fall < STAMPF_AB:
		return 0.0
	return clampf(inverse_lerp(STAMPF_AB, STAMPF_VOLL, fall), 0.0, 1.0) * 0.75 + 0.25


static func stampf_radius(wucht: float) -> float:
	return lerpf(STAMPF_RADIUS.x, STAMPF_RADIUS.y, clampf(wucht, 0.0, 1.0))


## Schaden des Stampfers im abstand von der Mitte (0 außerhalb des Umkreises).
static func stampf_schaden(wucht: float, abstand: float) -> float:
	var r := stampf_radius(wucht)
	if wucht <= 0.0 or abstand > r:
		return 0.0
	return roundf(lerpf(STAMPF_SCHADEN.x, STAMPF_SCHADEN.y, wucht) * lerpf(1.0, 1.0 / 3.0, abstand / r))


## Erkennt den Doppeltipp: tipp(richtung, jetzt) bei jedem frischen Druck einer Richtung (0 vor, 1 zurück, 2 links,
## 3 rechts); true beim zweiten Druck derselben Richtung innerhalb von DOPPELTIPP. Ein dritter zählt wieder als erster.
class Doppeltipp:
	var _richtung := -1
	var _zeit := -10.0

	func tipp(richtung: int, jetzt: float) -> bool:
		var doppelt := richtung == _richtung and jetzt - _zeit <= Marks.DOPPELTIPP
		_richtung = -1 if doppelt else richtung
		_zeit = jetzt
		return doppelt
