class_name Endbilder
extends RefCounted
## Die Endbilder der Waffen (Umbau „Langzeitspaß“, Paket 3): Jede Waffe wächst auf der Stufenleiter (magie/waffenleiter.gd)
## sichtbar zu einem eigenen Stück heran. Ab Stufe IV, VII und X trägt sie neue Teile (AB, Modelle aus
## blender/endbilder.py, angebaut von Endbild), ab Stufe V hat sie ihren eigenen Schussklang (KLANG_AB), auf Stufe X
## ihren Namen und ihren Sonderschuss. Hier stehen nur Zahlen und Rechenlogik ohne Szene; was der Sonderschuss im Spiel
## tut, steht in Sonderschuss (waffen/sonderschuss.gd).
## Waffen ohne Eintrag in WAFFEN bleiben, wie sie sind (Name und Klang der Waffenleiter).

const AB := [4, 7, 10]     ## Waffenstufen, auf denen ein Ausbau dazukommt (Ausbau 1, 2, 3)
const KLANG_AB := 5        ## ab dieser Stufe schießt die Waffe mit ihrem eigenen Klang
const SONDER_AB := 10      ## ab dieser Stufe trägt sie Namen und Sonderschuss

## name: Name auf Stufe X · klang: Schussklang ab KLANG_AB (klang/endbildklang.gd) · sonder: Sonderschuss auf Stufe X ·
## info: eine Zeile dazu (Kaufpunkte, Menüs).
const WAFFEN := {
	"pumpgun": {"name": "Die Schrotorgel", "klang": "schrotorgel", "sonder": "register",
		"info": "Pumpen wählt den Ton: Fächer, Schlag oder Druckwelle"},
	"maschinenpistole": {"name": "Die Hornisse", "klang": "hornisse", "sonder": "schwarm",
		"info": "Dauerfeuer wird immer schneller, die Kugeln suchen Köpfe"},
	"sturmgewehr": {"name": "Schichtende", "klang": "schichtende", "sonder": "stempel",
		"info": "Zwölf Treffer in Folge laden einen Bohrschuss, der alles durchschlägt"},
	"dienstpistole": {"name": "Die Letzte Instanz", "klang": "instanz", "sonder": "instanz",
		"info": "Jeder fünfzehnte Schuss ist ein Doppelschuss, der alles durchschlägt"},
	"wachpistole": {"name": "Der Nachtwächter", "klang": "nachtwaechter", "sonder": "laterne",
		"info": "Kopftreffer blenden, Geblendete nehmen doppelten Schaden"},
	"schnellfeuerpistole": {"name": "Die Näherin", "klang": "naeherin", "sonder": "naht",
		"info": "Treffer nähen Zombies aneinander, der Schaden springt über"},
	"revolver": {"name": "Der Richter", "klang": "richter", "sonder": "urteil",
		"info": "Der sechste Schuss jeder Trommel ist ein Urteil und explodiert"},
	"doppelflinte": {"name": "Der Zwillingsschlund", "klang": "zwillingsschlund", "sonder": "schlund",
		"info": "Beide Läufe kurz hintereinander: ein Feuerstoß zerreißt alles davor und wirft dich zurück"},
	"zerleger": {"name": "Der Markscheider", "klang": "markscheider", "sonder": "vermessen",
		"info": "Treffer vermessen Zombies, beim dritten teilt ein Netz aus Licht alle drei"},
	"nietkanone": {"name": "Der Vernieter", "klang": "vernieter", "sonder": "heften",
		"info": "Nieten heften Zombies fest, kurz darauf platzen sie"},
	"wespe": {"name": "Der Schwarm", "klang": "schwarm", "sonder": "splitter",
		"info": "Solange du triffst, schießen die Kristallsplitter selbst mit"},
	"schlagwetter": {"name": "Grubenbrand", "klang": "grubenbrand", "sonder": "gaswolke",
		"info": "Jeder Stoß lässt eine Gaswolke stehen, der nächste zündet sie"},
	"bohrkopf": {"name": "Die Teufe", "klang": "teufe", "sonder": "teufe",
		"info": "Der Bohrer bleibt im Gang stehen und frisst sich weiter"},
}

# Schrotorgel: Jedes Durchladen zieht das nächste Register.
const REGISTER := ["Fächer", "Schlag", "Druckwelle"]
const REGISTER_TON := [1.12, 1.0, 0.84]   ## Tonhöhe des Schusses je Register (hoch, mittel, tief)
const FAECHER_SCHROT := 1.5         ## × Schrotkugeln
const FAECHER_STREUUNG := 1.7       ## × Streukegel
const SCHLAG_STREUUNG := 0.3        ## × Streukegel: fast ein Flintenlaufgeschoss
const SCHLAG_DURCHSCHLAG := 2
const SCHLAG_REICHWEITE := 2.0      ## × Reichweite
const WELLE_WEITE := 7.0            ## Meter vor der Mündung
const WELLE_WINKEL := 40.0          ## halber Öffnungswinkel in Grad
const WELLE_SCHADEN := 0.5          ## × volle Ladung (Schaden je Kugel × Kugeln) für jeden im Kegel
const WELLE_TEMPO := 9.0            ## so schnell fliegen sie zurück (Zombie.wegblasen)

# Hornisse: Wer den Abzug hält, schießt immer schneller; die Kugeln biegen zum nächsten Kopf.
const SCHWARM_SCHUESSE := 24        ## nach so vielen Schüssen am Stück ist sie auf vollem Tempo
const SCHWARM_TEMPO := 0.6          ## + Feuerrate auf vollem Tempo
const SCHWARM_PAUSE := 0.35         ## Sekunden ohne Schuss, dann beginnt sie von vorn
const SCHWARM_KEGEL := 4.0          ## Grad um die Schussrichtung, in denen eine Kugel einen Kopf findet
const SCHWARM_WEITE := 30.0

# Schichtende: Die Stempeluhr zählt Treffer in Folge. Ein Fehlschuss stellt sie auf null.
const STEMPEL_TREFFER := 12
const BOHRSCHUSS_SCHADEN := 5.0     ## × Schaden
const BOHRSCHUSS_DURCHSCHLAG := 12  ## Zombies, die er zusätzlich durchschlägt (ohne Wucht zu verlieren)

# Letzte Instanz: Jeder INSTANZ_SCHUSS-te Schuss geht als Doppelschuss aus beiden Läufen.
const INSTANZ_SCHUSS := 15
const INSTANZ_SCHADEN := 2.5        ## × Schaden
const INSTANZ_DURCHSCHLAG := 20     ## schlägt praktisch alles durch, ohne Wucht zu verlieren

# Nachtwächter: Ein Kopftreffer blendet mit der Laterne; Geblendete taumeln kurz und nehmen mehr Schaden.
const LATERNE_DAUER := 3.0          ## Sekunden geblendet
const LATERNE_FAKTOR := 2.0         ## × Schaden auf Geblendete
const LATERNE_TAUMELN := 0.8        ## Sekunden, die er dabei stehen bleibt

# Näherin: Jeder Treffer näht den Zombie an; trifft sie einen Angenähten, springt ein Teil des Schadens auf die anderen.
const NAHT_DAUER := 6.0             ## Sekunden, die ein Faden hält
const NAHT_ANTEIL := 0.5            ## so viel vom Schaden springt auf jeden anderen
const NAHT_WEITE := 9.0             ## Meter vom Getroffenen
const NAHT_HOECHSTENS := 4          ## so viele andere höchstens

# Richter: Die sechste Kammer der Trommel ist das Urteil: Explosion am Einschlag.
const URTEIL_SCHUSS := 6
const URTEIL_RADIUS := 3.5          ## Meter
const URTEIL_SCHADEN := 3.0         ## × Schaden der Waffe in der Mitte, zum Rand halb so viel

# Zwillingsschlund: Beide Läufe kurz hintereinander, der zweite Schuss wird zum Feuerstoß.
const SCHLUND_FENSTER := 0.4        ## Sekunden zwischen den beiden Schüssen
const SCHLUND_WEITE := 8.0          ## Meter vor der Mündung
const SCHLUND_WINKEL := 50.0        ## halber Öffnungswinkel in Grad
const SCHLUND_SCHADEN := 0.8        ## × volle Ladung für jeden im Kegel
const SCHLUND_TEMPO := 12.0         ## so schnell fliegen sie weg
const SCHLUND_RUECKSTOSS := 7.0     ## so schnell fliegt der Schütze zurück (m/s)

# Markscheider: Treffer vermessen Zombies; ist der dritte vermessen, teilt das Lichtnetz alle drei.
const MARK_ZIELE := 3
const MARK_DAUER := 8.0             ## Sekunden, die eine Vermessung hält
const MARK_SCHADEN := 1.5           ## × Schaden des auslösenden Treffers für jeden der drei

# Vernieter: Jeder Treffer heftet fest (auch ohne Wand); nach kurzer Zeit platzen die Nieten.
const NIET_FEST := 1.8              ## Sekunden festgenietet
const NIET_PLATZEN := 1.2           ## Sekunden bis die Nieten platzen
const NIET_SCHADEN := 0.6           ## × Schaden der Waffe je Niete, im Umkreis
const NIET_RADIUS := 2.2            ## Meter
const NIET_HOECHSTENS := 5          ## mehr Nieten zählen nicht

# Schwarm: Treffer in Folge wecken Splitter (einen je SPLITTER_TREFFER), die bei jedem SPLITTER_ALLE-ten Schuss mitschießen.
const SPLITTER_TREFFER := 6
const SPLITTER_HOECHSTENS := 5
const SPLITTER_ALLE := 3
const SPLITTER_SCHADEN := 0.6       ## × Schaden der Waffe je Splitter
const SPLITTER_WEITE := 30.0        ## Meter, so weit suchen sie ein Ziel

# Grubenbrand: Jeder Stoß lässt eine Gaswolke stehen; der nächste Stoß zündet die alte.
const GAS_DAUER := 6.0              ## Sekunden, die eine Wolke steht
const GAS_ABSTAND := 5.0            ## Meter vor der Mündung (oder vor der Wand)
const GAS_RADIUS := 3.0
const GAS_SCHADEN := 1.2            ## × volle Ladung in der Mitte, zum Rand halb so viel

# Teufe: Der Bohrer bleibt am Ende seines Wegs stehen und frisst weiter.
const TEUFE_DAUER := 3.0            ## Sekunden
const TEUFE_TAKT := 0.25            ## so oft beißt er zu
const TEUFE_RADIUS := 2.0
const TEUFE_ANTEIL := 0.2           ## × Schaden der Waffe je Biss


static func hat(kennung: String) -> bool:
	return WAFFEN.has(kennung)


## Ausbau der Waffe auf dieser Stufe: 0 = keiner, 1 = ab IV, 2 = ab VII, 3 = ab X (Endbild).
static func ausbau(stufe: int) -> int:
	var a := 0
	for ab: int in AB:
		if stufe >= ab:
			a += 1
	return a


## Name des Endbilds (deutsch, wie in Englisch.TEXTE), "" solange die Waffe ihn noch nicht trägt.
static func name_von(kennung: String, stufe: int) -> String:
	return String(WAFFEN[kennung].name) if WAFFEN.has(kennung) and stufe >= SONDER_AB else ""


## Schussklang der Waffe auf dieser Stufe; sonst = was sie ohne Endbild hätte.
static func klang(kennung: String, stufe: int, sonst: String) -> String:
	return String(WAFFEN[kennung].klang) if WAFFEN.has(kennung) and stufe >= KLANG_AB else sonst


## Sonderschuss der Waffe auf dieser Stufe ("" = keiner).
static func sonder(kennung: String, stufe: int) -> String:
	return String(WAFFEN[kennung].sonder) if WAFFEN.has(kennung) and stufe >= SONDER_AB else ""


static func info(kennung: String) -> String:
	return Sprache.t(WAFFEN[kennung].info) if WAFFEN.has(kennung) else ""


## Name fürs HUD: auf Stufe X der Name des Endbilds statt der Waffe, z. B. „Schichtende · Singularität X“; die
## Schrotorgel nennt dazu das gezogene Register.
static func anzeige(kennung: String, waffe: String, art: String, stufe: int, takt := 0) -> String:
	var eigen := name_von(kennung, stufe)
	var text := Waffenleiter.waffen_name(eigen if eigen != "" else waffe, art, stufe)
	if sonder(kennung, stufe) == "register":
		text += " · " + Sprache.t(REGISTER[posmod(takt, REGISTER.size())])
	return text


## Schrotorgel: das Register nach dem nächsten Durchladen.
static func register_weiter(register: int) -> int:
	return posmod(register + 1, REGISTER.size())


## Werte für genau einen Schuss (Kopie der Werte der Waffe): Register der Schrotorgel bzw. geladener Bohrschuss.
static func schuss_werte(w: WaffenDaten, art: String, takt: int, geladen: bool) -> WaffenDaten:
	if art == "register":
		var s := w.duplicate() as WaffenDaten
		match posmod(takt, REGISTER.size()):
			0:
				s.schrot = roundi(w.schrot * FAECHER_SCHROT)
				s.schrot_streuung = w.schrot_streuung * FAECHER_STREUUNG
			1:
				s.schrot_streuung = w.schrot_streuung * SCHLAG_STREUUNG
				s.durchschlag = w.durchschlag + SCHLAG_DURCHSCHLAG
				s.reichweite_voll = w.reichweite_voll * SCHLAG_REICHWEITE
				s.reichweite_null = w.reichweite_null * SCHLAG_REICHWEITE
		return s
	if art == "instanz" and geladen:
		var s := w.duplicate() as WaffenDaten
		s.schaden = w.schaden * INSTANZ_SCHADEN
		s.durchschlag = w.durchschlag + INSTANZ_DURCHSCHLAG
		s.min_faktor = 1.0
		return s
	if art == "stempel" and geladen:
		var s := w.duplicate() as WaffenDaten
		s.schaden = w.schaden * BOHRSCHUSS_SCHADEN
		s.durchschlag = w.durchschlag + BOHRSCHUSS_DURCHSCHLAG
		s.min_faktor = 1.0
		return s
	return w


## Hornisse: Feuerrate nach so vielen Schüssen am Stück (1.0 bis 1 + SCHWARM_TEMPO).
static func schwarm_faktor(schuesse: int) -> float:
	return 1.0 + SCHWARM_TEMPO * clampf(float(schuesse) / SCHWARM_SCHUESSE, 0.0, 1.0)


## Hornisse: Richtung zum Kopf, der am nächsten an der Schussrichtung liegt (höchstens kegel Grad daneben und weite
## Meter weit); ohne Kopf im Kegel bleibt die Richtung.
static func kopf_suchen(start: Vector3, richtung: Vector3, koepfe: Array[Vector3], kegel := SCHWARM_KEGEL,
		weite := SCHWARM_WEITE) -> Vector3:
	var beste := richtung
	var grenze := cos(deg_to_rad(kegel))
	for kopf in koepfe:
		var hin := kopf - start
		var abstand := hin.length()
		if abstand < 0.3 or abstand > weite:
			continue
		var nah := hin.normalized().dot(richtung)
		if nah > grenze:
			grenze = nah
			beste = hin.normalized()
	return beste


## Schichtende: die Stempeluhr nach einem Schuss. [neue Serie, true = der Bohrschuss ist jetzt geladen].
static func stempeln(serie: int, traf: bool) -> Array:
	if not traf:
		return [0, false]
	if serie + 1 >= STEMPEL_TREFFER:
		return [0, true]
	return [serie + 1, false]


## Schrotorgel, Register Druckwelle: Steht dieser Ort im Kegel vor der Mündung?
static func in_welle(start: Vector3, richtung: Vector3, ort: Vector3) -> bool:
	return in_kegel(start, richtung, ort, WELLE_WEITE, WELLE_WINKEL)


## Steht ort im flachen Kegel vor start (weite in Metern, winkel = halber Öffnungswinkel)?
static func in_kegel(start: Vector3, richtung: Vector3, ort: Vector3, weite: float, winkel: float) -> bool:
	var hin := ort - start
	hin.y = 0.0
	var flach := Vector3(richtung.x, 0.0, richtung.z)
	if hin.length() > weite or flach.length() < 0.01:
		return false
	return hin.length() < 0.6 or hin.normalized().dot(flach.normalized()) >= cos(deg_to_rad(winkel))


## Zwillingsschlund: Wird dieser Schuss zum Feuerstoß? (letzter = Physikbild des vorigen Schusses, 0 = keiner)
static func schlund(letzter: int, jetzt: int, tps: int) -> bool:
	return letzter > 0 and jetzt - letzter <= int(SCHLUND_FENSTER * tps)


## Schwarm: Serie nach einem Schuss (ein Fehlschuss stellt sie auf null) und wie viele Splitter mitschießen.
static func splitter_serie(serie: int, traf: bool) -> int:
	return mini(serie + 1, SPLITTER_TREFFER * SPLITTER_HOECHSTENS) if traf else 0


static func splitter(serie: int) -> int:
	return mini(serie / SPLITTER_TREFFER, SPLITTER_HOECHSTENS)


## Grubenbrand: Schaden der Explosion einer Gaswolke (ladung = Schaden je Kugel × Kugeln) in abstand Metern.
static func gas_schaden(ladung: float, abstand: float) -> float:
	if abstand > GAS_RADIUS:
		return 0.0
	return ladung * GAS_SCHADEN * lerpf(1.0, 0.5, abstand / GAS_RADIUS)


## Teufe: so oft beißt der stehende Bohrer zu.
static func teufe_bisse() -> int:
	return int(TEUFE_DAUER / TEUFE_TAKT)


## Vernieter: Schaden beim Platzen für einen Zombie in abstand Metern, der nieten Nieten trägt.
static func niet_schaden(schaden: float, nieten: int, abstand: float) -> float:
	if abstand > NIET_RADIUS or nieten <= 0:
		return 0.0
	return schaden * NIET_SCHADEN * mini(nieten, NIET_HOECHSTENS) * lerpf(1.0, 0.5, abstand / NIET_RADIUS)


## Schüsse je Umlauf eines Zählwerks (Stempeluhr, Dienstmarke, Trommel), 0 = keins.
static func schritte(art: String) -> int:
	match art:
		"register":
			return REGISTER.size()
		"stempel":
			return STEMPEL_TREFFER
		"instanz":
			return INSTANZ_SCHUSS
		"urteil":
			return URTEIL_SCHUSS
	return 0


## Letzte Instanz und Richter: der Zähler nach einem Schuss. [neuer Takt, true = der nächste Schuss ist der besondere].
## Der besondere Schuss selbst stellt den Zähler auf null (zaehlen mit geladen = true).
static func zaehlen(takt: int, art: String, geladen: bool) -> Array:
	if geladen:
		return [0, false]
	var neu := takt + 1
	return [neu, neu >= schritte(art) - 1]


## Nachtwächter: Schaden auf einen Gegner, der bis bis_frame geblendet ist (jetzt = aktuelles Physikbild).
static func laterne_schaden(menge: float, bis_frame: int, jetzt: int) -> float:
	return menge * LATERNE_FAKTOR if bis_frame > jetzt else menge


## Näherin: Welche der angenähten Orte bekommen den übergesprungenen Schaden? (Indizes, nächste zuerst)
static func naht_ziele(ort: Vector3, angenaeht: Array[Vector3]) -> Array[int]:
	var nah: Array = []
	for i in angenaeht.size():
		var d := ort.distance_to(angenaeht[i])
		if d > 0.05 and d <= NAHT_WEITE:
			nah.append([d, i])
	nah.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var aus: Array[int] = []
	for e: Array in nah.slice(0, NAHT_HOECHSTENS):
		aus.append(int(e[1]))
	return aus


## Richter: Schaden des Urteils in diesem Abstand von der Mitte (0 außerhalb).
static func urteil_schaden(schaden: float, abstand: float) -> float:
	if abstand > URTEIL_RADIUS:
		return 0.0
	return schaden * URTEIL_SCHADEN * lerpf(1.0, 0.5, abstand / URTEIL_RADIUS)
