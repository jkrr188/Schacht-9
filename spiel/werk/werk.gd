class_name Werk
extends RefCounted
## Mechaniken der Zeche (mittlere Etage), je Raum eine (Jonis Wahl vom 12.12.): Zahlen und Regeln ohne Szene.
##   Grubenwarte (Grubensteuerung): Von der Warte aus steuert man die Grube. Am Wahlschalter eine Station wählen, das
##     Grubenbild zeigt, wie viele Zombies dort sind; Wettertüren schließen bremst sie, Schlagwetter sprengt die Station
##     (einmal je Welle). Braucht Strom. Im Koop hilft einer oben den anderen unten.
##   Werkschutz (Wachanlage): Der Alarm schaltet zwei Selbstschussanlagen scharf, die eine Weile auf alles schießen, was
##     in den Werkschutz kommt. Einmal je Welle.
##   Werkschutz (Wasserwerfer, Paket 9): Der alte Wasserwerfer des Werkschutzes auf seinem Stand. Wer ihn bedient, drückt
##     die Horde mit dem Strahl zurück und lässt sie straucheln; aus der Nähe tut der Strahl weh. Der Tank wird mit
##     Punkten gefüllt.
##   Wetterwarte (Wetterkanal): Über eine Steigleiter in den Wetterkanal über den Decken, darin kriecht man ungesehen und
##     steigt über einem anderen Raum wieder hinab.

## Die Stationen der Kristallgrube am Wahlschalter (Reihenfolge = Rasten), mit dem Platz ihrer Lampe auf dem Grubenbild
## (x, y in Metern auf dem Bild, Mitte des Bilds = 0, Unterkante 1,1 m).
const STATIONEN := [
	{"bereich": BunkerPlan.EINGANG, "name": "Schachthalle", "lampe": Vector2(-1.0, 2.1)},
	{"bereich": BunkerPlan.BRECHER, "name": "Brecherhalle", "lampe": Vector2(-2.0, 2.1)},
	{"bereich": BunkerPlan.STIMMLABOR, "name": "Stimmlabor", "lampe": Vector2(-3.5, 2.1)},
	{"bereich": BunkerPlan.LAZARETT, "name": "Lazarett", "lampe": Vector2(-3.5, 1.3)},
	{"bereich": BunkerPlan.KRATER, "name": "Krater", "lampe": Vector2(0.0, 1.7)},
	{"bereich": BunkerPlan.REAKTOR, "name": "Kristallreaktor", "lampe": Vector2(2.0, 1.3)},
	{"bereich": BunkerPlan.TURBINE, "name": "Turbinenhalle", "lampe": Vector2(3.5, 1.3)},
	{"bereich": BunkerPlan.KAUE, "name": "Kaue", "lampe": Vector2(3.5, 2.1)},
]

const WETTERTUER_PREIS := 500
const WETTERTUER_BREMSE := 0.4      ## Zombie.bremse hinter geschlossenen Wettertüren …
const WETTERTUER_DAUER := 20.0      ## … so lange
const SCHLAG_PREIS := 2000
const SCHLAG_ZUENDEN := 3.0         ## Sekunden zwischen Warnung und Knall
const SCHLAG_SCHADEN := 2.5         ## mal Leben eines normalen Zombies dieser Welle (Bosse: Anteil unten)
const SCHLAG_BOSS := 0.15           ## so viel vom Leben eines Bosses
const SCHLAG_SPIELER := 35.0        ## wer selbst in der Station steht, bekommt das ab
const LAMPE_VOLL := 8               ## so viele Zombies lassen eine Lampe ganz rot leuchten

const ALARM_PREIS := 1500
const ALARM_DAUER := 40.0           ## so lange schießen die Selbstschussanlagen
const SELBSTSCHUSS_TAKT := 0.14     ## Sekunden zwischen zwei Schüssen
const SELBSTSCHUSS_WEITE := 22.0
const SELBSTSCHUSS_SCHADEN := 0.22  ## mal Leben eines normalen Zombies dieser Welle je Schuss
const SELBSTSCHUSS_DREHEN := 4.0    ## Bogenmaß je Sekunde

const WASSER_PREIS := 1000         ## Tank voll füllen
const WASSER_TANK := 15.0           ## so viele Sekunden Strahl hält ein voller Tank
const WASSER_START := 0.35          ## so voll ist der Tank zu Beginn (zum Ausprobieren)
const WASSER_WEITE := 16.0          ## Meter
const WASSER_KEGEL := 0.35          ## Halbmesser des Strahls an der Düse; wächst je Meter um …
const WASSER_AUFWEITEN := 0.07
const WASSER_STOSS_NAH := 8.5       ## Tempo, mit dem der Strahl einen Zombie wegdrückt (an der Düse) …
const WASSER_STOSS_FERN := 3.2      ## … und am Ende der Weite
const WASSER_ELITE := 0.45          ## Elite steht fester (Anteil des Stoßes)
const WASSER_NAH := 4.5             ## bis hierhin tut der Strahl weh …
const WASSER_SCHADEN := 0.4         ## … so viel vom Leben eines normalen Zombies dieser Welle je Sekunde

const BAHN_PREIS := 250             ## ein Durchgang auf der Schießbahn (Waffenkammer)
const BAHN_DAUER := 30.0            ## Sekunden je Durchgang …
const BAHN_VORLAUF := 3.0           ## … nach dem Countdown an der Ampel
const BAHN_RUMPF := 10              ## Punkte der Tafel für einen Treffer auf den Rumpf …
const BAHN_KOPF := 25               ## … auf den Kopf …
const BAHN_FLINK := 0.45            ## … und so viel mehr, wer innerhalb dieser Sekunden nach dem Hochklappen trifft
const BAHN_FLINK_BONUS := 5
const BAHN_KUMPEL := -40            ## wer einen Kumpel trifft
const BAHN_KUMPEL_ANTEIL := 0.18    ## so viele Scheiben sind Kumpel (höchstens einer zugleich)
const BAHN_SILBER := 250            ## ab so vielen Punkten Silber: ein Rohkristall …
const BAHN_GOLD := 420              ## … ab so vielen Gold: zwei (je Welle höchstens zwei, Gold holt Silber nach)
const BAHN_LISTE := 5               ## Einträge der Bestenliste (nur in dieser Partie)
const BAHN_SCHEIBEN := 9            ## drei Bahnen mit je drei Entfernungen

const KANAL_TEMPO := 2.4            ## Meter je Sekunde beim Kriechen
const KANAL_KOPF := 0.62            ## Augenhöhe beim Kriechen über dem Boden des Kanals
const KANAL_LEITER := 1.9           ## Meter je Sekunde auf der Steigleiter
const KANAL_Y := 18.7               ## Boden des Wetterkanals (über den Decken von Funk, Warte, Werkschutz; Etage 1)
const KANAL_BREITE := 1.38          ## außen
## Der Weg des Kanals (x, z): von der Mündung in der Ostwand der Wetterwarte nach Osten bis über die Fernmeldezentrale,
## dann an den Westwänden entlang nach Norden über die Grubenwarte bis in den Werkschutz.
const KANAL := [Vector2(-13.3, 24.6), Vector2(17.5, 24.6), Vector2(17.5, -38.0)]
## Ausstiege: wo im Kanal (kanal), Fuß der Steigleiter an der Wand (leiter, x/z), Blick von der Wand in den Raum
## (wand), Höhe des Raums (hoehe; die Wetterwarte hat statt einer Luke die Mündung mit Podest).
const KANAL_AUSSTIEGE := [
	{"name": "Wetterwarte", "bereich": BunkerPlan.LUEFTUNG, "kanal": Vector2(-12.9, 24.6), "leiter": Vector2(-14.0, 25.55),
		"wand": Vector2(-1, 0), "hoehe": 0.0},
	{"name": "Fernmeldezentrale", "bereich": BunkerPlan.FUNK, "kanal": Vector2(17.5, 24.6), "leiter": Vector2(16.8, 24.6),
		"wand": Vector2(1, 0), "hoehe": 4.6},
	{"name": "Grubenwarte", "bereich": BunkerPlan.LEITSTAND, "kanal": Vector2(17.5, -1.0), "leiter": Vector2(16.8, -1.0),
		"wand": Vector2(1, 0), "hoehe": 6.0},
	{"name": "Werkschutz", "bereich": BunkerPlan.WERKSCHUTZ, "kanal": Vector2(17.5, -37.6), "leiter": Vector2(16.8, -37.6),
		"wand": Vector2(1, 0), "hoehe": 4.6},
]


## Die nächste Raste des Wahlschalters.
static func naechste(i: int) -> int:
	return (i + 1) % STATIONEN.size()


## Index der Station eines Bereichs (−1 = keine).
static func station_von(bereich: int) -> int:
	for i in STATIONEN.size():
		if int(STATIONEN[i].bereich) == bereich:
			return i
	return -1


## Wie hell die Lampe einer Station brennt (0 … 1) bei so vielen Zombies.
static func lampe(anzahl: int) -> float:
	return clampf(float(anzahl) / LAMPE_VOLL, 0.0, 1.0)


## Schaden des Schlagwetters an einem Zombie: normale fallen, Bosse verlieren einen Teil.
static func schlag_schaden(normal_leben: float, max_leben: float, boss: bool) -> float:
	return max_leben * SCHLAG_BOSS if boss else normal_leben * SCHLAG_SCHADEN


## Warum die Warte gerade nicht schalten kann ("" = geht). schlag: true für das Schlagwetter.
static func hindernis_warte(strom: bool, schlag: bool, welle: int, letzte_welle: int, zuendet: bool) -> String:
	if not strom:
		return "Die Warte hat keinen Strom"
	if schlag and zuendet:
		return "Die Zündung läuft"
	if schlag and welle == letzte_welle:
		return "Erst in der nächsten Welle wieder"
	return ""


## Warum der Alarm im Werkschutz gerade nicht geht ("" = geht).
static func hindernis_alarm(strom: bool, scharf: bool, welle: int, letzte_welle: int) -> String:
	if not strom:
		return "Die Anlage hat keinen Strom"
	if scharf:
		return "Die Anlage schießt schon"
	if welle == letzte_welle:
		return "Erst in der nächsten Welle wieder"
	return ""


## Warum der Wasserwerfer gerade nicht spritzt ("" = geht).
static func hindernis_wasser(strom: bool, tank: float) -> String:
	if not strom:
		return "Die Pumpe hat keinen Strom"
	if tank <= 0.0:
		return "Der Tank ist leer"
	return ""


## Warum die Schießbahn gerade nicht startet ("" = geht).
static func hindernis_bahn(strom: bool, laeuft: bool) -> String:
	if not strom:
		return "Die Schießbahn hat keinen Strom"
	if laeuft:
		return "Die Bahn läuft"
	return ""


## Sekunden, die eine Scheibe t Sekunden nach dem Start oben bleibt (wird schneller).
static func bahn_offen(t: float) -> float:
	return lerpf(1.9, 1.0, clampf(t / BAHN_DAUER, 0.0, 1.0))


## Sekunden zwischen zwei Scheiben t Sekunden nach dem Start.
static func bahn_takt(t: float) -> float:
	return lerpf(0.9, 0.55, clampf(t / BAHN_DAUER, 0.0, 1.0))


## Punkte der Tafel für einen Treffer: art "zombie" oder "kumpel", kopf, alter = Sekunden, seit die Scheibe oben ist.
static func bahn_wertung(art: String, kopf: bool, alter: float) -> int:
	if art == "kumpel":
		return BAHN_KUMPEL
	return (BAHN_KOPF if kopf else BAHN_RUMPF) + (BAHN_FLINK_BONUS if alter <= BAHN_FLINK else 0)


## Rohkristalle, die ein Ergebnis wert ist (0, 1 = Silber, 2 = Gold).
static func bahn_lohn(punkte: int) -> int:
	return 2 if punkte >= BAHN_GOLD else (1 if punkte >= BAHN_SILBER else 0)


## Welche Scheibe als Nächstes hochklappt: frei = Nummern der Scheiben, die unten sind, kumpel_oben = steht schon ein
## Kumpel. Gibt [Nummer, Art] zurück, [-1, ""] wenn keine frei ist.
static func bahn_naechste(z: RandomNumberGenerator, frei: Array[int], kumpel_oben: bool) -> Array:
	if frei.is_empty():
		return [-1, ""]
	var nr: int = frei[z.randi() % frei.size()]
	var kumpel := not kumpel_oben and z.randf() < BAHN_KUMPEL_ANTEIL
	return [nr, "kumpel" if kumpel else "zombie"]


## Trägt ein Ergebnis in die Bestenliste ein (Einträge {punkte, welle}, absteigend, höchstens BAHN_LISTE). Gibt den
## Platz zurück (0 = Bester), −1 = nicht drin.
static func bahn_eintragen(liste: Array, punkte: int, welle: int) -> int:
	var platz := liste.size()
	for i in liste.size():
		if punkte > int(liste[i].punkte):
			platz = i
			break
	if platz >= BAHN_LISTE:
		return -1
	liste.insert(platz, {"punkte": punkte, "welle": welle})
	if liste.size() > BAHN_LISTE:
		liste.resize(BAHN_LISTE)
	return platz


## Halbmesser des Strahls in d Metern Abstand von der Düse.
static func strahl_radius(d: float) -> float:
	return WASSER_KEGEL + WASSER_AUFWEITEN * maxf(d, 0.0)


## Trifft der Strahl (Düse, Richtung der Länge 1, reicht bis ende Meter) den Punkt p? Gibt den Abstand zurück, −1 = nein.
static func im_strahl(duese: Vector3, richtung: Vector3, ende: float, p: Vector3) -> float:
	var v := p - duese
	var laengs := v.dot(richtung)
	if laengs <= 0.0 or laengs > minf(ende, WASSER_WEITE):
		return -1.0
	var quer := (v - richtung * laengs).length()
	return laengs if quer <= strahl_radius(laengs) else -1.0


## Wie schnell der Strahl einen Zombie in d Metern wegdrückt.
static func wasser_stoss(d: float, elite: bool) -> float:
	var t := clampf(d / WASSER_WEITE, 0.0, 1.0)
	return lerpf(WASSER_STOSS_NAH, WASSER_STOSS_FERN, t) * (WASSER_ELITE if elite else 1.0)


## Länge des Kanals (Meter entlang des Wegs).
static func kanal_laenge() -> float:
	var l := 0.0
	for i in KANAL.size() - 1:
		l += (KANAL[i + 1] as Vector2).distance_to(KANAL[i])
	return l


## Ort auf dem Boden des Kanals, s Meter vom Anfang (geklemmt).
static func kanal_punkt(s: float) -> Vector3:
	var rest := maxf(s, 0.0)
	for i in KANAL.size() - 1:
		var a: Vector2 = KANAL[i]
		var b: Vector2 = KANAL[i + 1]
		var l := a.distance_to(b)
		if rest <= l or i == KANAL.size() - 2:
			var p := a.lerp(b, clampf(rest / l, 0.0, 1.0))
			return Vector3(p.x, KANAL_Y, p.y)
		rest -= l
	return Vector3(KANAL[0].x, KANAL_Y, KANAL[0].y)


## Richtung des Kanals bei s (waagrecht, Länge 1).
static func kanal_richtung(s: float) -> Vector3:
	var rest := maxf(s, 0.0)
	for i in KANAL.size() - 1:
		var a: Vector2 = KANAL[i]
		var b: Vector2 = KANAL[i + 1]
		var l := a.distance_to(b)
		if rest < l or i == KANAL.size() - 2:
			var d := (b - a).normalized()
			return Vector3(d.x, 0, d.y)
		rest -= l
	return Vector3.RIGHT


## Wie weit ein Punkt (x, z) den Kanal entlang liegt (Lot auf den nächsten Abschnitt).
static func kanal_s(p: Vector2) -> float:
	var bester := INF
	var ergebnis := 0.0
	var bis := 0.0
	for i in KANAL.size() - 1:
		var a: Vector2 = KANAL[i]
		var b: Vector2 = KANAL[i + 1]
		var l := a.distance_to(b)
		var t := clampf((p - a).dot(b - a) / (l * l), 0.0, 1.0)
		var d := p.distance_to(a.lerp(b, t))
		if d < bester:
			bester = d
			ergebnis = bis + t * l
		bis += l
	return ergebnis


## Neuer Weg im Kanal: eingabe = vor (+1) / zurück (−1), blick = waagrechte Blickrichtung, richtung = bisheriges
## Vorzeichen (wer quer schaut, kriecht weiter wie zuvor). Gibt [s, richtung] zurück.
static func kriechen(s: float, eingabe: float, blick: Vector3, richtung: float, delta: float) -> Array:
	var tangente := kanal_richtung(s)
	var d := Vector2(blick.x, blick.z).normalized().dot(Vector2(tangente.x, tangente.z))
	if absf(d) > 0.3:
		richtung = signf(d)
	var neu := clampf(s + eingabe * richtung * KANAL_TEMPO * delta, 0.0, kanal_laenge())
	return [neu, richtung]
