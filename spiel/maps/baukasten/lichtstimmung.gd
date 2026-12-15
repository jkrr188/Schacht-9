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
## So zuckt eine tote Röhre beim Einschalten, bevor sie dunkel bleibt (Anteile der Helligkeit)
const TOT_ZUCKEN := [0.6, 0.0, 0.35, 0.0, 0.12, 0.0]

# --- Helmkamera ----------------------------------------------------------------------------------
const BLENDEN := 1.9            ## Belichtung gleich nach dem Einschalten (mal der normalen) …
const BLENDEN_DAUER := 3.5      ## … und so viele Sekunden, bis sie sich gefangen hat
const BELICHTUNG := 0.85        ## danach etwas knapper belichtet als ohne Strom: Lampen leuchten, Ecken bleiben dunkel
const RAUSCHEN_HELL := 0.005    ## Sensorrauschen im Hellen …
const RAUSCHEN_DUNKEL := 0.022  ## … und im Dunkeln (die Kamera dreht die Verstärkung hoch)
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
