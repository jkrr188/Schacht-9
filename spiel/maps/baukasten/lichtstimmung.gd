class_name Lichtstimmung
extends RefCounted
## Wie der Bunker aussieht, wenn der Strom läuft: kein Flutlicht, sondern Lichtinseln unter alten Lampen, dazwischen
## Dunkel. Hier stehen nur Zahlen und Rechenlogik ohne Szene; angewendet von Beleuchtung (stimmung = true, nur im Bunker).
## Jede Lampe am Netz zieht beim Bau ein Los nach ihrem Ort (immer dasselbe, auch in Tests): Manche Röhre zuckt beim
## Einschalten nur und bleibt tot, manche flackert, manche brennt matt und gelblich. Weniger brennende Lampen mit
## kleinerer Reichweite kosten auch weniger Bildzeit.
## Mit Strom bleibt es so dunkel, dass man in den Ecken die Kopflampe braucht.
## Dazu der Blick durch die Helmkamera: Beim Einschalten blendet das Licht kurz, bis sich die Belichtung fängt
## (belichtung_nach), und im Dunkeln rauscht der Sensor (rauschen_fuer, Bild in ui/linse.gd).

# --- Lampen am Netz ------------------------------------------------------------------------------
const HELL := 0.6               ## so viel ihrer Energie geben Röhren und Hängelampen (alte Röhren, schwaches Netz)
const REICHWEITE := 0.62        ## so weit reicht ihr Licht noch: Inseln statt gleichmäßiger Helle
const ABFALL := 1.7             ## mindestens so steil fällt das Licht zum Rand hin ab (attenuation)
const FUELL := 0.1              ## das Fülllicht der Raumhülle hellt nur noch einen Hauch auf …
const FUELL_REICHWEITE := 0.65  ## … und reicht nicht mehr bis in die Ecken
const NOTLICHT := 0.5           ## rotes Notlicht bleibt mit Strom so hell (sonst 0,35): rote Inseln im Dunkel

## Lose: Anteil der Lampen, die tot bleiben, flackern oder matt brennen (der Rest brennt normal)
const TOT := 0.18
const ZUCKT := 0.12
const MATT := 0.22
const MATT_HELL := 0.45         ## so hell brennt eine matte Lampe
const MATT_FARBE := Color(1.0, 0.74, 0.46)   ## … und so gelb (alte Röhre, Glühfaden)
## Alte Röhren leuchten nicht alle gleich: grünstichig, kalt oder vergilbt (Farbe mal der Lampe, Los nach dem Ort)
const TOENE := [Color(1, 1, 1), Color(0.88, 1.0, 0.9), Color(1.0, 0.93, 0.78), Color(0.84, 0.94, 1.0), Color(1, 1, 1)]
## So zuckt eine tote Röhre beim Einschalten, bevor sie dunkel bleibt (Anteile der Helligkeit)
const TOT_ZUCKEN := [0.6, 0.0, 0.35, 0.0, 0.12, 0.0]

# --- Schatten und Unruhe (Lichtregie) ------------------------------------------------------------
const SCHATTEN_PLAETZE := [4, 3, 2, 0]   ## je Grafikstufe: so viele Lampen nahe am Spieler werfen zusätzlich Schatten
const SCHATTEN_UMKREIS := 15.0           ## Meter: weiter weg lohnt es nicht
const SCHATTEN_VORAUS := 3.0             ## … gemessen von einem Punkt so weit vor dem Auge: wichtig ist, was man sieht
const SCHATTEN_VORSPRUNG := 2.0          ## so viel näher muss eine neue Lampe sein, damit sie eine alte ablöst (kein Hin und Her)
const SCHATTEN_AB := 0.4                 ## schwächere Lampen (Anzeigen, Glimmen, ausgeschaltete) werfen keinen
const SCHATTEN_BLENDE := 0.35            ## Sekunden, in denen ein Schatten erscheint oder vergeht
const UNRUHE_BOSS := 15.0                ## in diesem Umkreis um einen Boss flackern die Lampen …
const UNRUHE_ELITE := 7.0                ## … und um einen Elite-Zombie
const STOERUNG_WEITE := 14.0             ## so nah am Boss reißt das Bild der Helmkamera …
const STOERUNG_MAX := 0.75               ## … höchstens so stark
const EINBRUCH := 0.12                   ## so hell sind die Lampen ringsum noch, wenn ein Boss erscheint …
const EINBRUCH_DAUER := 1.6              ## … für so viele Sekunden

# --- Helmkamera ----------------------------------------------------------------------------------
const BLENDEN := 1.9            ## Belichtung gleich nach dem Einschalten (mal der normalen) …
const BLENDEN_DAUER := 3.5      ## … und so viele Sekunden, bis sie sich gefangen hat
const BELICHTUNG := 0.85        ## danach etwas knapper belichtet als ohne Strom: Lampen leuchten, Ecken bleiben dunkel
const RAUSCHEN_HELL := 0.005    ## Sensorrauschen im Hellen …
const RAUSCHEN_DUNKEL := 0.022  ## … und im Dunkeln (die Kamera dreht die Verstärkung hoch)
## Belichtungsautomatik der Helmkamera: AUTOMATIK_MITTEL ist die mittlere Helligkeit des Bildes, bei der sie nichts tut.
## Im Dunkeln hellt sie kaum auf (sonst wäre es nicht mehr dunkel), helle Flächen dicht vor der Lampe regelt sie
## herunter: Dann wird der Rest des Bildes schwarz, wie bei einer echten Kamera.
const AUTOMATIK_MITTEL := 0.07
const AUTOMATIK_HELLER := 1.0    ## höchstens so viel mal heller …
const AUTOMATIK_DUNKLER := 0.42  ## … und höchstens bis auf so viel herunter
const AUTOMATIK_TEMPO := 1.4     ## 1/s
const ISO_JE_HELLIGKEIT := 800.0 ## Godot rechnet Helligkeit = ISO · 0,125 / 100
const DUNKEL_AB := 0.18         ## so wenig Licht am Spieler (Lichtmesser) gilt als ganz dunkel
const HELL_AB := 0.8            ## so viel als ganz hell


## Los einer Lampe nach ihrem Ort: "tot", "zuckt", "matt" oder "" (brennt normal). Gleicher Ort, gleiches Los.
static func los(ort: Vector3) -> String:
	var w := wurf(ort)
	if w < TOT:
		return "tot"
	if w < TOT + ZUCKT:
		return "zuckt"
	if w < TOT + ZUCKT + MATT:
		return "matt"
	return ""


## Farbstich einer Lampe nach ihrem Ort (ein eigenes Los, unabhängig von dem oben).
static func ton(ort: Vector3) -> Color:
	if not ort.is_finite():
		return Color.WHITE
	return TOENE[mini(int(wurf(ort + Vector3(3.1, 7.7, 1.9)) * TOENE.size()), TOENE.size() - 1)]


## Zahl 0 … 1 aus einem Ort, gleichmäßig verteilt und immer dieselbe.
static func wurf(ort: Vector3) -> float:
	var p := (ort * 10.0).round()
	return fposmod(sin(p.x * 12.9898 + p.y * 4.1414 + p.z * 78.233) * 43758.5453, 1.0)


## Faktor der Belichtung t Sekunden nach dem Einschalten: erst geblendet, dann fängt sie sich (weich, ohne Sprung).
static func belichtung_nach(t: float) -> float:
	if t <= 0.0:
		return BLENDEN
	if t >= BLENDEN_DAUER:
		return BELICHTUNG
	var a := t / BLENDEN_DAUER
	return lerpf(BLENDEN, BELICHTUNG, 1.0 - pow(1.0 - a, 3.0))


## Stärke des Sensorrauschens nach dem Licht am Spieler (Lichtmesser, 0 = finster).
static func rauschen_fuer(licht: float) -> float:
	var a := clampf((licht - DUNKEL_AB) / (HELL_AB - DUNKEL_AB), 0.0, 1.0)
	return lerpf(RAUSCHEN_DUNKEL, RAUSCHEN_HELL, a)


## Belichtungsautomatik für die Kamera des Spielers. Godot teilt AUTOMATIK_MITTEL durch die gemessene Helligkeit; die
## Grenzen stehen darum als Helligkeit da, in Godots Einheit ISO.
static func automatik() -> CameraAttributesPractical:
	var k := CameraAttributesPractical.new()
	k.auto_exposure_scale = AUTOMATIK_MITTEL
	k.auto_exposure_min_sensitivity = AUTOMATIK_MITTEL / AUTOMATIK_HELLER * ISO_JE_HELLIGKEIT
	k.auto_exposure_max_sensitivity = AUTOMATIK_MITTEL / AUTOMATIK_DUNKLER * ISO_JE_HELLIGKEIT
	k.auto_exposure_speed = AUTOMATIK_TEMPO
	return k


## Wie weit weg eine Lampe für die Schattenwahl zählt: Helle Lampen dürfen etwas weiter weg sein als ein Glimmen.
## INF = kommt nicht in Frage (zu schwach, oder ihr Licht reicht nicht in die Nähe dessen, was man sieht).
static func schatten_abstand(weit: float, energie: float, reichweite: float) -> float:
	if energie < SCHATTEN_AB or weit > reichweite * 1.5:
		return INF
	return weit / clampf(sqrt(energie), 0.6, 1.6)


## Welche Lampen Schatten werfen dürfen: abstaende (Kennung → Meter), bisher (Kennungen, die gerade dürfen), plaetze.
## Wer schon darf, zählt als näher (SCHATTEN_VORSPRUNG), damit an der Grenze nichts hin und her springt.
static func schattenwahl(abstaende: Dictionary, bisher: Array, plaetze: int) -> Array:
	var liste := []
	for kennung: Variant in abstaende:
		var weit: float = abstaende[kennung]
		if weit <= SCHATTEN_UMKREIS:
			liste.append([weit - (SCHATTEN_VORSPRUNG if kennung in bisher else 0.0), kennung])
	liste.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var wahl := []
	for i in mini(maxi(plaetze, 0), liste.size()):
		wahl.append(liste[i][1])
	return wahl


## Wie stark das Bild der Helmkamera reißt, wenn ein Boss abstand Meter weg ist (0 = gar nicht).
static func stoerung_fuer(abstand: float) -> float:
	var a := clampf(1.0 - abstand / STOERUNG_WEITE, 0.0, 1.0)
	return STOERUNG_MAX * a * a
