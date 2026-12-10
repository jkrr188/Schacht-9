class_name Zielwahl
extends RefCounted
## Koop-Vorbereitung: Welchen von mehreren Spielern ein Zombie jagt. Reine Rechnung, ohne Netzwerk.
## Allein spielt sich alles wie bisher: Gibt es keine oder nur einen Kandidaten, bleibt das Ziel, wie es ist.
## Kandidaten sind die Spieler in der Gruppe GRUPPE (dort trägt der Koop-Modus später jeden Mitspieler ein) oder die
## Liste „ziele“ aus Zombie.einrichten.
## Regel: der nächste lebende Spieler. Wer schon ein lebendes Ziel hat, bleibt ihm treu, solange kein anderer deutlich
## näher ist (TREUE; auf der Jagd TREUE_JAGD) – sonst pendelt er zwischen zwei gleich weit entfernten hin und her.

const GRUPPE := &"zombie_ziele"
const TAKT := 1.0            ## Sekunden zwischen zwei Entscheidungen je Zombie
const TREUE := 0.75          ## ein anderer muss so viel näher sein (Anteil am Abstand zum jetzigen Ziel) …
const TREUE_JAGD := 0.5      ## … und auf der Jagd noch deutlich näher


## Nummer des Ziels unter den Kandidaten (-1: keiner lebt). abstaende und tot je Kandidat, aktuell = Nummer des
## jetzigen Ziels (-1: keins).
static func beste(abstaende: Array[float], tot: Array[bool], aktuell: int, jagt: bool) -> int:
	var nah := -1
	for i in abstaende.size():
		if not tot[i] and (nah < 0 or abstaende[i] < abstaende[nah]):
			nah = i
	if nah < 0 or aktuell < 0 or aktuell >= abstaende.size() or tot[aktuell] or nah == aktuell:
		return nah
	var treue := TREUE_JAGD if jagt else TREUE
	return nah if abstaende[nah] < abstaende[aktuell] * treue else aktuell


## Das Ziel für einen Zombie am Ort „ort“. Ohne lebenden Kandidaten bleibt das jetzige Ziel (er beugt sich über den Toten).
static func waehle(ort: Vector3, kandidaten: Array, aktuell: Spieler, jagt: bool) -> Spieler:
	var liste: Array[Spieler] = []
	var abstaende: Array[float] = []
	var tot: Array[bool] = []
	for i in kandidaten.size():
		var k: Variant = kandidaten[i]
		if not is_instance_valid(k) or not k is Spieler or not (k as Spieler).is_inside_tree():
			continue
		var s := k as Spieler
		liste.append(s)
		abstaende.append(ort.distance_to(s.global_position))
		tot.append(s.tot)
	var nummer := beste(abstaende, tot, liste.find(aktuell), jagt)
	return liste[nummer] if nummer >= 0 else aktuell
