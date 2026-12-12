class_name Grusel
extends RefCounted
## Zahlen und Rechenlogik des Grusels in der Kristallgrube (ohne Szene, headless getestet): wie viele Zombies lauern,
## wann einer aufwacht, wann die Grube den nächsten Schreck oder das nächste Ereignis schickt. Die Szene dazu:
## Grubengrusel (grusel/grubengrusel.gd), Lauern (grusel/lauern.gd), Grubenereignis (grusel/grubenereignis.gd).

const LAUER_TAKT := 0.12
const LAUER_AB := 2               ## ab dieser Welle lauern Zombies in der Grube
const LAUER_MAX := 4              ## so viele lauern höchstens gleichzeitig
const LIEGT_NAH := 2.8            ## so nah muss man an einem Liegenden vorbei, damit er aufspringt …
const LIEGT_GEDUCKT := 1.5        ## … geduckt kommt man näher heran (und kann ihn im Liegen erledigen)
const STEHT_NAH := 2.2            ## ein Stehender merkt einen auch ohne Licht, wenn man so nah kommt
const LICHT_ANTEIL := 0.6         ## Anteil der Reichweite der Helmlampe, ab dem ihr Licht einen Stehenden weckt
const ZOEGERN_LIEGT := 0.35       ## Schrecksekunde: Der Liegende zuckt, bevor er sich aufrappelt
const ZOEGERN_STEHT := 0.5        ## der Stehende dreht erst den Kopf ins Licht
const ABSTAND_SPIELER := 13.0     ## so weit vom Spieler werden Lauernde mindestens gesetzt …
const ABSTAND_LAUERER := 6.0      ## … und so weit voneinander
const ABSTAND_EINSTIEG := 2.5
const ABSTAND_GLEIS := 1.4

## Schreckmomente (Klang): die Regie des Grusels wählt je Lage einen aus und lässt danach lange Ruhe.
const SCHRECK_PAUSE := Vector2(45.0, 95.0)   ## Sekunden zwischen zwei Schreckmomenten
const SCHRECK_ERSTER := 30.0
const STILLE_DAUER := 2.4         ## so lange hält die Stille vor dem Angriff
const ATEM_ABSTAND := 1.1         ## so weit hinter dem Ohr atmet es
## Strom-Show: Das Licht springt Station für Station an
const STROM_ERSTE := 0.5          ## Sekunden nach dem Hebel zieht das erste Schütz an
const STROM_STUFE := 0.55         ## … und dann alle so viele Sekunden das der nächsten Station
## Ereignisse der Grube
const EREIGNIS_PAUSE := Vector2(70.0, 130.0)
const EREIGNIS_ERSTES := 50.0
const EREIGNISSE := ["steinschlag", "grubengas", "kristallsingen", "wasser"]
const STEINSCHLAG_WARNUNG := 2.2  ## Sekunden rieselt es, bevor die Brocken fallen
const STEINSCHLAG_WEITE := 2.6
const STEINSCHLAG_SCHADEN := 35.0
const STEINSCHLAG_ZOMBIE := 600.0 ## so viel bekommt ein Zombie ab, der darunter steht
const STEINSCHLAG_LAERM := 22.0
const GAS_DAUER := 22.0
const GAS_WEITE := 4.5
const GAS_SCHADEN := 5.0          ## je Sekunde in der Wolke
const GAS_KNALL := 140.0          ## ein Schuss in die Wolke zündet sie: Schaden an allem darin
const SINGEN_DAUER := 9.0
const SINGEN_WEITE := 16.0        ## so weit lockt der Gesang der Kristalle
const SINGEN_BANN := 3.6          ## wer so nah am singenden Kristall steht, bleibt gebannt stehen
const GAS_ZOEGERN := 0.25         ## Sekunden vom Funken bis zur Verpuffung
const GAS_LAERM := 26.0
const WASSER_HOEHE := 0.55        ## so hoch steigt das Wasser am Kratergrund
const WASSER_DAUER := 40.0
const WASSER_TEMPO := 0.6         ## im Wasser laufen alle nur so schnell


## So viele Zombies lauern zu Beginn der Welle n neu (zusammen nie mehr als LAUER_MAX).
static func lauerer_fuer(welle: int, schon: int) -> int:
	if welle < LAUER_AB:
		return 0
	return clampi(1 + (welle - LAUER_AB) / 3, 0, maxi(LAUER_MAX - schon, 0))


## Warum ein Lauernder jetzt aufwacht: "nah", "licht" oder "" (noch nicht).
static func weckt(liegt: bool, zombie: Vector3, spieler: Vector3, geduckt: bool, im_licht: bool) -> String:
	var weite := Vector2(zombie.x - spieler.x, zombie.z - spieler.z).length()
	if absf(zombie.y - spieler.y) > 2.5:
		return ""
	if liegt:
		return "nah" if weite < (LIEGT_GEDUCKT if geduckt else LIEGT_NAH) else ""
	if weite < STEHT_NAH:
		return "nah"
	return "licht" if im_licht else ""


## Liegt punkt im Kegel einer Lampe (Ort, Richtung, Reichweite in m, halber Öffnungswinkel in Grad)? Das Licht zählt
## nur bis LICHT_ANTEIL der Reichweite: Am Rand des Kegels ist es zu schwach.
static func im_kegel(von: Vector3, richtung: Vector3, punkt: Vector3, reichweite: float, winkel: float) -> bool:
	var hin := punkt - von
	var weite := hin.length()
	if weite > reichweite * LICHT_ANTEIL or weite < 0.01:
		return false
	return richtung.normalized().dot(hin / weite) >= cos(deg_to_rad(winkel))


## Welcher Schreckmoment zur Lage passt. zombies_nah: Abstand des nächsten Zombies (INF = keiner), im_dunkeln: steht der
## Spieler ohne Licht da, jagt: jagt ihn gerade jemand. "" = jetzt keiner (mitten im Kampf stört er nur).
static func schreck_fuer(zombies_nah: float, im_dunkeln: bool, jagt: bool, wurf: float) -> String:
	if jagt and zombies_nah < 12.0:
		return ""
	if zombies_nah < 14.0:
		return "stille"                       # es wird still, bevor sie kommen
	if im_dunkeln:
		return "atem" if wurf < 0.55 else "fluestern"
	return "fluestern" if wurf < 0.5 else "klopfen"   # Klopfzeichen aus dem Berg: Jemand ahmt die Eingeschlossenen nach


## Taugt der Punkt für einen Lauernden? Weit genug von jedem Spieler, von den anderen Lauernden, den Einstiegen (dort
## kriechen die anderen heraus) und vom Gleis (die Bahn soll ihn nicht im Schlaf überfahren). Alles in Metern, flach.
static func platz_taugt(ort: Vector3, spieler: Array, andere: Array, einstiege: Array, gleis: PackedVector3Array) -> bool:
	for p: Vector3 in spieler:
		if _flach(ort, p) < ABSTAND_SPIELER and absf(ort.y - p.y) < 6.0:
			return false
	for p: Vector3 in andere:
		if _flach(ort, p) < ABSTAND_LAUERER:
			return false
	for p: Vector3 in einstiege:
		if _flach(ort, p) < ABSTAND_EINSTIEG and absf(ort.y - p.y) < 2.0:
			return false
	if absf(ort.y) < 1.0:   # das Gleis liegt auf der Sohle der Etage
		for i in gleis.size():
			var a := gleis[i]
			var b := gleis[(i + 1) % gleis.size()]
			var naechster := Geometry2D.get_closest_point_to_segment(Vector2(ort.x, ort.z), Vector2(a.x, a.z), Vector2(b.x, b.z))
			if naechster.distance_to(Vector2(ort.x, ort.z)) < ABSTAND_GLEIS:
				return false
	return true


static func _flach(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Welches Ereignis der Grube als Nächstes kommt. fels: der Spieler steht in rohem Fels (Stollen, Krater), grund: auf
## dem Kratergrund, kristalle: leuchtende Kristalle sind in der Nähe; letztes kommt nicht zweimal hintereinander.
static func ereignis_fuer(fels: bool, grund: bool, kristalle: bool, letztes: String, wurf: float) -> String:
	var gewichte := {"steinschlag": 3.0 if fels else 1.2, "grubengas": 2.0, "kristallsingen": 2.2 if kristalle else 0.0,
		"wasser": 3.5 if grund else 0.0}
	gewichte.erase(letztes)
	var summe := 0.0
	for g: float in gewichte.values():
		summe += g
	if summe <= 0.0:
		return "grubengas"
	var rest := wurf * summe
	for art: String in gewichte:
		rest -= float(gewichte[art])
		if rest <= 0.0 and float(gewichte[art]) > 0.0:
			return art
	return "grubengas"


## Strom-Show: so viele Sekunden nach dem Hauptschalter zieht das Schütz der Station mit diesem Rang an (0 = die
## Station des Generators, dann Station für Station um den Ring).
static func strom_verzug(rang: int) -> float:
	return STROM_ERSTE + rang * STROM_STUFE
