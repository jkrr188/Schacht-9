class_name Chor
extends RefCounted
## Die Geschichte „Der Chor“: Zahlen und Rechenlogik ohne Szene (headless getestet), den Ablauf im Bunker macht das
## Chorwerk (quest/chorwerk.gd).
##
## Der Direktor hat Schacht 9 zum Sender umgebaut. Um 06:00 singt die Mutterader über den Förderturm, und alles im
## Umkreis von 200 km wird zu dem, was unten herumläuft. Der Chor-Pegel ist die Uhr dazu: Jede Welle macht den Chor
## lauter (mehr und stärkere Zombies), jedes geschaffte Kapitel dreht ihn zurück. Ist er voll, singt der Chor: eine
## Chorwelle mit Sprintern und mehr Gegnern, danach fällt der Pegel ein Stück zurück (keine Niederlage, nur Druck).
##
## Kapitel 1 „Blackout“ (unten): Hauptschalter in der Turbinenhalle umlegen, die Turbine halten, bis die Lichter Station
## für Station zurückkommen, dann kommt der Obersteiger. Belohnung: das Bordgeschütz der Grubenbahn umsonst.
## Kapitel 2 „Rollende Festung“ (Mitte): Kristallbombe am Reaktor auf die Grubenbahn laden und die Zahnradrampe hinauf
## bis in die Hängebank fahren. Zombies an der Fracht und eigene Treffer setzen ihr zu; bricht sie, fliegt alles in die
## Luft (der Chor wird lauter, eine neue Bombe muss her). Oben die Grubenwarte übernehmen (halten), dann der
## Betriebsführer. Belohnung: Selbstschuss im Werkschutz und Wettertüren gehören euch (umsonst, ohne Sperre je Welle).
## Kapitel 3 „Der Sender“ (oben): mit dem Ausweis aus der Grubenwarte in die Chefetage. In der Direktion ist der
## Sendemast durch das Parkett gebrochen. Er schickt alle PULS_ALLE Sekunden einen Puls durch die Etage: Wer ihn
## dann sieht, den trifft er (Schaden, und der Chor singt ein Stück durch einen hindurch). Drei Verstärker an den Wänden
## zerschießen, dann steigt der Direktor (der Gastgeber) selbst aus dem Mast. Belohnung: Der Sender stimmt die Waffe in
## der Hand eine Resonanzstufe höher.
## Kapitel 4 „Herz + Ausfahrt“ (Finale, unten): hinab in den Krater, die Mutterader erwacht (Questwerk.ader_wecken).
## Ist ihr Herz zerschlagen, kommt die Wahl an der Haspel: die Kristallbombe scharf machen und in die Ader lassen oder
## die Prämie der Werksleitung nehmen. Scharf heißt: AUSFAHRT_DAUER Sekunden bis zur Zündung, alle müssen mit dem
## Förderkorb mindestens bis zur Zeche hinauf. Drei Enden: Die Grube schweigt (rechtzeitig oben), Prämie (der Chor singt
## trotzdem, Durchlauf 4), Ihr singt mit (zu spät).

enum Schritt { SCHALTER, TURBINE, OBERSTEIGER, FERTIG }
enum Festung { LADEN, FAHRT, WARTE, UEBERNAHME, BOSS, FERTIG }
enum Sender { HINAUF, VERSTAERKER, DIREKTOR, FERTIG }
enum Finale { HERZ, ADER, WAHL, AUSFAHRT, ENDE }
enum Ende { KEINS, SCHWEIGT, PRAEMIE, MITSINGEN }

const START := 0.2                      ## Pegel bei der Einfahrt
const PRO_WELLE := 0.05                 ## so viel lauter je geschaffter Welle
const KAPITEL_ZURUECK := 0.25           ## so viel dreht ein geschafftes Kapitel zurück
const NACH_CHORWELLE := 0.85            ## dorthin fällt der Pegel nach einer Chorwelle
const LEBEN_MEHR := 0.6                 ## Gegnerleben bei vollem Druck: +60 %
const ANZAHL_MEHR := 0.4                ## Gegner je Welle bei vollem Druck: +40 %
const CHORWELLE_MEHR := 0.5             ## eine Chorwelle bringt noch einmal die Hälfte dazu
const UHR_VON := 120                    ## Pegel 0 = 02:00 (Minuten seit Mitternacht)
const UHR_BIS := 360                    ## Pegel 1 = 06:00
const WARNUNGEN := [0.5, 0.75, 0.9]     ## bei diesen Pegeln funkt Lejla eine Warnung

const TURBINE_DAUER := 45.0             ## so lange muss die Turbine laufen, bis der Strom kommt
const TURBINE_RUECKLAUF := 0.3          ## Sekunden Fortschritt je Sekunde, in der niemand in der Halle ist
const TURBINE_LAERM := 40.0             ## so weit hört man die anlaufende Turbine
const TURBINE_NACHSCHUB := Vector2(2.2, 3.2)   ## Abstand, in dem die Grube beim Halten nachschickt
const TURBINE_PUNKTE := 1000            ## Gutschrift, wenn der Strom da ist
const BOSS_NACH := 4.0                  ## so lange nach dem Strom kommt der Obersteiger
const KAPITEL_PUNKTE := 2000

const FRACHT_STABIL := 100.0            ## so viel hält die Kristallbombe aus
const FRACHT_NAH := 2.2                 ## Zombies so nah an der Fracht setzen ihr zu …
const FRACHT_ZOMBIE := 7.0              ## … mit so viel je Sekunde und Zombie
const FRACHT_SCHUSS := 0.5              ## Anteil der Wucht eines eigenen Treffers
const FRACHT_LAERM := 32.0              ## so weit hört man die beladene Bahn
const FRACHT_NACHSCHUB := Vector2(2.6, 3.6)
const FRACHT_PEGEL := 0.1               ## eine geplatzte Bombe macht den Chor so viel lauter
const EXPLOSION_SCHADEN := 70.0
const EXPLOSION_WEITE := 7.0
const ANKUNFT := 4.0                    ## so nah am Prellbock in der Hängebank gilt die Fracht als angekommen
const UEBERNAHME_DAUER := 30.0          ## so lange muss man die Grubenwarte halten

const VERSTAERKER := 3                  ## so viele Verstärker hängen am Mast
const VERSTAERKER_LEBEN := 600.0        ## so viel hält jeder aus
const PULS_ALLE := 20.0                 ## Abstand der Pulse
const PULS_ERSTER := 8.0                ## der erste Puls nach dem Betreten der Direktion
const PULS_WARNUNG := 3.0               ## so lange vorher lädt der Mast hörbar und sichtbar auf
const PULS_SCHADEN := 30.0
const PULS_PEGEL := 0.02                ## so viel lauter wird der Chor, wenn der Puls jemanden erwischt
const PULS_WEITE := 40.0                ## so weit reicht er (nur auf der Chefetage)
const SENDER_NACHSCHUB := Vector2(2.4, 3.4)

const HERZ_NAH := 16.0                  ## so nah (waagerecht) an der Mutterader erwacht sie
const AUSFAHRT_DAUER := 90.0            ## so lange brennt die Zündung
const AUSFAHRT_NACHSCHUB := Vector2(1.6, 2.4)
const PRAEMIE := 50000                  ## was die Werksleitung bietet, wenn die Bombe kalt bleibt
const ZAEHLWERK := 5                    ## so viele zählt das Zählwerk am Korb (der Twist)

const KAPITEL := [
	{"name": "Blackout", "etage": 0, "kurz": "Unten"},
	{"name": "Rollende Festung", "etage": 1, "kurz": "Mitte"},
	{"name": "Der Sender", "etage": 2, "kurz": "Oben"},
	{"name": "Herz + Ausfahrt", "etage": 0, "kurz": "Finale"},
]
const GEBAUT := 4                       ## so viele Kapitel gibt es schon

var pegel := START
var kapitel := 1                        ## das laufende Kapitel (1 bis 4), GEBAUT + 1 = alle gebauten geschafft
var schritt := Schritt.SCHALTER
var turbine := 0.0                      ## Sekunden, die die Turbine schon gelaufen ist
var chorwelle := false                  ## die laufende Welle ist eine Chorwelle
var gewarnt := 0                        ## so viele WARNUNGEN sind schon gefunkt
var festung := Festung.LADEN            ## Schritt in Kapitel 2
var fracht := 0.0                       ## was die Kristallbombe noch aushält
var uebernahme := 0.0                   ## Sekunden, die die Grubenwarte schon gehalten ist
var bomben := 0                         ## so viele Bomben sind geplatzt
var sender := Sender.HINAUF             ## Schritt in Kapitel 3
var verstaerker := VERSTAERKER          ## so viele Verstärker stehen noch
var puls_bis := PULS_ERSTER             ## Sekunden bis zum nächsten Puls
var puls_warnt := false                 ## der Mast lädt gerade auf
var puls_treffer := 0                   ## so oft hat ein Puls jemanden erwischt
var finale := Finale.HERZ               ## Schritt in Kapitel 4
var ende := Ende.KEINS                  ## wie die Geschichte ausgeht
var ausfahrt := AUSFAHRT_DAUER          ## Sekunden bis zur Zündung


## Eine Welle beginnt: true, wenn der Chor voll ist und diese Welle eine Chorwelle wird.
func welle() -> bool:
	chorwelle = pegel >= 1.0
	return chorwelle


## Eine Welle ist geschafft: Die Zeit läuft, der Chor wird lauter. Nach einer Chorwelle fällt er dagegen zurück.
func welle_vorbei() -> void:
	if chorwelle:
		chorwelle = false
		pegel = minf(pegel, NACH_CHORWELLE)
	else:
		pegel = minf(1.0, pegel + PRO_WELLE)


## Nächste fällige Warnung (Index in WARNUNGEN) oder -1.
func warnung() -> int:
	if gewarnt < WARNUNGEN.size() and pegel >= float(WARNUNGEN[gewarnt]):
		gewarnt += 1
		return gewarnt - 1
	return -1


## Ein Kapitel ist geschafft: Der Pegel fällt, das nächste beginnt.
func kapitel_geschafft() -> void:
	pegel = maxf(0.0, pegel - KAPITEL_ZURUECK)
	gewarnt = 0
	for i in WARNUNGEN.size():
		if pegel >= float(WARNUNGEN[i]):
			gewarnt = i + 1
	kapitel += 1


func kapitel_name(nummer := -1) -> String:
	var i := clampi((kapitel if nummer < 0 else nummer) - 1, 0, KAPITEL.size() - 1)
	return String(KAPITEL[i].name)


## Uhrzeit bis zum Chor: 02:00 bei leerem, 06:00 bei vollem Pegel.
func uhr() -> String:
	var minuten := roundi(lerpf(UHR_VON, UHR_BIS, clampf(pegel, 0.0, 1.0)))
	return "%02d:%02d" % [minuten / 60, minuten % 60]


## Wie sehr der Chor über den Anfang hinaus drückt (0 = Einfahrt oder leiser, 1 = voll).
func druck() -> float:
	return clampf((pegel - START) / (1.0 - START), 0.0, 1.0)


func leben_faktor() -> float:
	return 1.0 + LEBEN_MEHR * druck()


## Gegner einer Welle mit dem Chor (n = wie viele die Welle ohne ihn hätte).
func anzahl(n: int) -> int:
	if n <= 0:
		return n
	return ceili(n * (1.0 + ANZAHL_MEHR * druck() + (CHORWELLE_MEHR if chorwelle else 0.0)) - 0.001)


# --- Kapitel 1: Blackout ---------------------------------------------------------------------------------------------

## Der Hauptschalter liegt um: Die Turbine läuft an. false, wenn das gerade nicht dran ist.
func schalter_umlegen() -> bool:
	if kapitel != 1 or schritt != Schritt.SCHALTER:
		return false
	schritt = Schritt.TURBINE
	turbine = 0.0
	return true


## Turbine weiterlaufen lassen: da = jemand ist in der Turbinenhalle. true, sobald sie voll läuft (der Strom kommt).
func turbine_laufen(delta: float, da: bool) -> bool:
	if schritt != Schritt.TURBINE:
		return false
	turbine = halten(turbine, delta, da, TURBINE_DAUER)
	if turbine >= TURBINE_DAUER:
		schritt = Schritt.OBERSTEIGER
		return true
	return false


func turbine_anteil() -> float:
	return turbine / TURBINE_DAUER


## Der Obersteiger ist gefallen: Kapitel 1 ist geschafft.
func obersteiger_gefallen() -> bool:
	if kapitel != 1 or schritt != Schritt.OBERSTEIGER:
		return false
	schritt = Schritt.FERTIG
	kapitel_geschafft()
	return true


## Ist das gebaute Stück der Geschichte durch (danach führt wieder die letzte Schicht)?
func gebaut_fertig() -> bool:
	return kapitel > GEBAUT


## Halten (Turbine, Grubenwarte): mit jemandem vor Ort läuft es hoch, sonst langsam zurück.
static func halten(stand: float, delta: float, da: bool, dauer: float) -> float:
	return clampf(stand + (delta if da else -delta * TURBINE_RUECKLAUF), 0.0, dauer)


# --- Kapitel 2: Rollende Festung -------------------------------------------------------------------------------------

func festung_laeuft() -> bool:
	return kapitel == 2


## Die Kristallbombe liegt auf der Bahn.
func bombe_laden() -> bool:
	if kapitel != 2 or festung != Festung.LADEN:
		return false
	festung = Festung.FAHRT
	fracht = FRACHT_STABIL
	return true


## Der Fracht etwas zusetzen. true, wenn sie dabei platzt: Der Chor wird lauter, eine neue Bombe muss geladen werden.
func fracht_schaden(menge: float) -> bool:
	if festung != Festung.FAHRT or menge <= 0.0:
		return false
	fracht = maxf(0.0, fracht - menge)
	if fracht > 0.0:
		return false
	festung = Festung.LADEN
	bomben += 1
	pegel = minf(1.0, pegel + FRACHT_PEGEL)
	return true


## Schaden je Sekunde durch Zombies an der Fracht.
static func fracht_zehrt(zombies_nah: int, delta: float) -> float:
	return FRACHT_ZOMBIE * zombies_nah * delta


## Die Bahn steht mit der Bombe oben in der Hängebank.
func fracht_angekommen() -> bool:
	if festung != Festung.FAHRT:
		return false
	festung = Festung.WARTE
	return true


## Die Übernahme der Grubenwarte beginnt.
func warte_uebernehmen() -> bool:
	if festung != Festung.WARTE:
		return false
	festung = Festung.UEBERNAHME
	uebernahme = 0.0
	return true


## Grubenwarte halten: true, sobald sie übernommen ist (dann kommt der Betriebsführer).
func uebernahme_laufen(delta: float, da: bool) -> bool:
	if festung != Festung.UEBERNAHME:
		return false
	uebernahme = halten(uebernahme, delta, da, UEBERNAHME_DAUER)
	if uebernahme >= UEBERNAHME_DAUER:
		festung = Festung.BOSS
		return true
	return false


func uebernahme_anteil() -> float:
	return uebernahme / UEBERNAHME_DAUER


func betriebsfuehrer_gefallen() -> bool:
	if kapitel != 2 or festung != Festung.BOSS:
		return false
	festung = Festung.FERTIG
	kapitel_geschafft()
	return true



# --- Kapitel 3: Der Sender -------------------------------------------------------------------------------------------

## Jemand steht in der Direktion vor dem Mast: Er fängt an zu pulsen.
func sender_erreicht() -> bool:
	if kapitel != 3 or sender != Sender.HINAUF:
		return false
	sender = Sender.VERSTAERKER
	puls_bis = PULS_ERSTER
	puls_warnt = false
	return true


## Takt des Mastes: 0 = nichts, 1 = er beginnt aufzuladen (Warnung), 2 = der Puls geht los.
func puls_takt(delta: float) -> int:
	if kapitel != 3 or sender != Sender.VERSTAERKER:
		return 0
	puls_bis -= delta
	if puls_bis <= 0.0:
		puls_bis = PULS_ALLE
		puls_warnt = false
		return 2
	if not puls_warnt and puls_bis <= PULS_WARNUNG:
		puls_warnt = true
		return 1
	return 0


## Der Puls hat jemanden ohne Deckung erwischt: Der Chor singt durch ihn hindurch.
func puls_trifft() -> void:
	puls_treffer += 1
	pegel = minf(1.0, pegel + PULS_PEGEL)


## Ein Verstärker ist zerschossen. true, wenn es der letzte war (der Mast schweigt, der Direktor kommt).
func verstaerker_zerstoert() -> bool:
	if kapitel != 3 or sender != Sender.VERSTAERKER or verstaerker <= 0:
		return false
	verstaerker -= 1
	if verstaerker > 0:
		return false
	sender = Sender.DIREKTOR
	puls_warnt = false
	return true


func direktor_gefallen() -> bool:
	if kapitel != 3 or sender != Sender.DIREKTOR:
		return false
	sender = Sender.FERTIG
	kapitel_geschafft()
	return true


## Welche Resonanz der Sender der Waffe gibt: dieselbe eine Stufe höher, ohne Resonanz die gewünschte in Stufe I.
## Leer, wenn sie schon voll ist (dann gibt es Punkte statt der Stimmung).
static func sender_resonanz(art_jetzt: String, stufe_jetzt: int, art_neu: String) -> Array:
	if art_jetzt == "" or stufe_jetzt <= 0:
		return [art_neu, 1]
	if stufe_jetzt >= Waffenleiter.STUFEN:
		return []
	return [art_jetzt, stufe_jetzt + 1]


# --- Kapitel 4: Herz + Ausfahrt --------------------------------------------------------------------------------------

## Jemand steht am Krater: Die Mutterader erwacht.
func herz_erreicht() -> bool:
	if kapitel != 4 or finale != Finale.HERZ:
		return false
	finale = Finale.ADER
	return true


## Das Herz der Ader ist zerschlagen: Jetzt kommt die Wahl.
func ader_gefallen() -> bool:
	if kapitel != 4 or finale != Finale.ADER:
		return false
	finale = Finale.WAHL
	return true


## Die Bombe ist scharf: Die Zündung läuft.
func bombe_scharf() -> bool:
	if kapitel != 4 or finale != Finale.WAHL:
		return false
	finale = Finale.AUSFAHRT
	ausfahrt = AUSFAHRT_DAUER
	return true


## Die Prämie der Werksleitung: Die Bombe bleibt kalt, die Geschichte endet ohne Sieg über den Chor.
func praemie_nehmen() -> bool:
	if kapitel != 4 or finale != Finale.WAHL:
		return false
	finale = Finale.ENDE
	ende = Ende.PRAEMIE
	pegel = 1.0
	kapitel += 1
	return true


## Ausfahrt: alle_oben = alle Lebenden stehen mindestens auf der Zeche. Gibt das Ende zurück, sobald es feststeht.
func ausfahrt_laufen(delta: float, alle_oben: bool) -> int:
	if finale != Finale.AUSFAHRT:
		return Ende.KEINS
	if alle_oben:
		finale = Finale.ENDE
		ende = Ende.SCHWEIGT
		pegel = 0.0
		kapitel += 1
		return ende
	ausfahrt = maxf(0.0, ausfahrt - delta)
	if ausfahrt > 0.0:
		return Ende.KEINS
	finale = Finale.ENDE
	ende = Ende.MITSINGEN
	kapitel += 1
	return ende
