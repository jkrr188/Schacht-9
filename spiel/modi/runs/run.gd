class_name Run
extends RefCounted
## Zahlen und Texte des Run-Modus: Ein Run führt durch fünf Abschnitte des Bunkers, jeder mit eigenem Ziel. Vor den
## ersten beiden steht eine Weggabelung (ABZWEIGE): Man wählt am Schott, wohin es geht, der andere Weg bleibt zu. Ist es erfüllt, zieht der Run drei Karten (Runkarten), eine nimmt man, und das Schott zum nächsten
## Abschnitt fährt hoch. Akt 1 spielt unten und endet am Reaktorwesen (gegner/boss/), Akt 2 fährt mit dem Förderkorb
## hinauf: Notruf aus dem Leitstand, dann Schacht 9 im Privatlabor der Chefetage versiegeln. Der Ablauf in der Szene
## steht in RunRegie.
## Reine Rechenlogik ohne Szene, headless getestet.

enum Ziel { HALTEN, BERGEN, BOSS, SENDEN, SIEGEL, LADEN, ANFAHREN }

## bereich: wo der Abschnitt spielt · von: Bereich davor (das Schott dazwischen öffnet der Run, kaufen geht nicht)
## ziel und menge: Wellen halten, Proben bergen bzw. Sekunden senden oder versiegeln · auftrag: Ansage zu Beginn
## korb: man erreicht den Abschnitt mit dem Förderkorb (Etage etage) · weg: weitere Schotte, die der Run dazu öffnet
## maschine: Zweig der Stationsmaschine, die dort steht (Zweige.ZWEIGE; steht auf dem Schott der Weggabelung)
const ABSCHNITTE := [
	{"name": "Brecherhalle", "bereich": BunkerPlan.BRECHER, "von": BunkerPlan.EINGANG, "ziel": Ziel.HALTEN, "menge": 4,
		"auftrag": "Halte die Brecherhalle", "maschine": "eisen"},
	{"name": "Stimmlabor", "bereich": BunkerPlan.STIMMLABOR, "von": BunkerPlan.BRECHER, "ziel": Ziel.BERGEN, "menge": 5,
		"auftrag": "Birg die Proben aus den Kühlschränken", "maschine": "klang"},
	{"name": "Kristallreaktor", "bereich": BunkerPlan.REAKTOR, "von": BunkerPlan.LAZARETT, "ziel": Ziel.BOSS, "menge": 1,
		"auftrag": "Besiege das Reaktorwesen", "weg": [[BunkerPlan.STIMMLABOR, BunkerPlan.LAZARETT]], "maschine": "glut"},
	{"name": "Leitstand", "bereich": BunkerPlan.LEITSTAND, "von": BunkerPlan.HAENGEBANK, "ziel": Ziel.SENDEN, "menge": 60,
		"auftrag": "Sende den Notruf aus dem Leitstand", "korb": true, "etage": 1},
	{"name": "Privatlabor", "bereich": BunkerPlan.PRIVATLABOR, "von": BunkerPlan.DIREKTION, "ziel": Ziel.SIEGEL, "menge": 90,
		"auftrag": "Versiegle Schacht 9 im Privatlabor", "korb": true, "etage": 2,
		"weg": [[BunkerPlan.EMPFANG, BunkerPlan.DIREKTION]]},
]
const AKT_2 := 3                  ## ab diesem Abschnitt fährt man nach oben
## Weggabelungen: die zweite Möglichkeit für eine Etappe (Schlüssel = Index in ABSCHNITTE). Der Ostweg führt durch Kaue
## und Turbinenhalle zum Reaktor; wer dort die Turbine anfährt, hat schon in Akt 1 Strom.
const ABZWEIGE := {
	0: {"name": "Kaue", "bereich": BunkerPlan.KAUE, "von": BunkerPlan.EINGANG, "ziel": Ziel.LADEN, "menge": 60,
		"auftrag": "Lade die Grubenlampen in der Kaue", "maschine": "schatten"},
	1: {"name": "Turbinenhalle", "bereich": BunkerPlan.TURBINE, "von": BunkerPlan.KAUE, "ziel": Ziel.ANFAHREN, "menge": 60,
		"auftrag": "Fahr die Turbine an", "maschine": "strom"},
}
## Schotte, die der Run auf dem Weg in einen Bereich öffnet, je nachdem, woher man kommt (Ziel → Herkunft → Schotte).
## Das erste Schott ist das, an dem man an einer Weggabelung wählt. Rüstkammer, Alter Stollen und Krater bleiben
## Nebenräume, die man wie im Wellen-Modus mit Punkten öffnet.
const WEGE := {
	BunkerPlan.BRECHER: {BunkerPlan.EINGANG: [[BunkerPlan.EINGANG, BunkerPlan.BRECHER]]},
	BunkerPlan.KAUE: {BunkerPlan.EINGANG: [[BunkerPlan.EINGANG, BunkerPlan.KAUE]]},
	BunkerPlan.STIMMLABOR: {
		BunkerPlan.BRECHER: [[BunkerPlan.BRECHER, BunkerPlan.STIMMLABOR]],
		BunkerPlan.KAUE: [[BunkerPlan.EINGANG, BunkerPlan.BRECHER], [BunkerPlan.BRECHER, BunkerPlan.STIMMLABOR]]},
	BunkerPlan.TURBINE: {
		BunkerPlan.KAUE: [[BunkerPlan.KAUE, BunkerPlan.TURBINE]],
		BunkerPlan.BRECHER: [[BunkerPlan.EINGANG, BunkerPlan.KAUE], [BunkerPlan.KAUE, BunkerPlan.TURBINE]]},
	BunkerPlan.REAKTOR: {
		BunkerPlan.STIMMLABOR: [[BunkerPlan.STIMMLABOR, BunkerPlan.LAZARETT], [BunkerPlan.LAZARETT, BunkerPlan.REAKTOR]],
		BunkerPlan.TURBINE: [[BunkerPlan.TURBINE, BunkerPlan.REAKTOR]]},
}

const START_PAUSE := 3.0          ## Sekunden bis zum ersten Schott
const LABOR_WELLE := 5            ## Zombies im Labor sind so zäh wie in Welle 5, mit jeder Probe eine Welle mehr
const LABOR_RUHE := 25.0          ## so lange bleibt es ruhig, wenn man nicht ins Labor geht
const LABOR_ABSTAND := 1.6        ## Nachschub im Labor: Abstand wie in der Welle mal diesem Faktor
const PROBE_ALARM := 3            ## so viele Zombies lockt der Alarm beim Öffnen eines Kühlschranks zusätzlich an
const PROBE_LAERM := 28.0         ## so weit hört man den Alarm
const LADEN_WELLE := 3            ## Zombies beim Laden der Lampen so zäh wie in Welle 3 …
const ANFAHREN_WELLE := 6         ## … beim Anfahren der Turbine wie in Welle 6
const TURBINE_LAERM := 40.0       ## so weit hört man die anlaufende Turbine
const BOSS_WELLE := 9             ## Begleiter des Reaktorwesens
const BOSS_BEGLEITER := 4         ## so viele laufen neben ihm höchstens herum (ohne die Helfer, die er ruft)
const BOSS_ABSTAND := 5.0
const KARTEN := 3
const SENDEN_WELLE := 9           ## Zombies beim Notruf so zäh wie in Welle 9 …
const SIEGEL_WELLE := 12          ## … beim Versiegeln wie in Welle 12
const BOSSWELLEN := [0.33, 0.66]  ## bei diesem Anteil der Versiegelung kommt eine Bosswelle …
const BOSSWELLE := 5              ## … aus so vielen Spezialgegnern
const BOSSWELLE_ARTEN := ["zerfaller", "nachtwache", "schreier", "horcher"]

const SPLITTER_ABSCHNITT := 10    ## Kernsplitter je geschafftem Abschnitt …
const SPLITTER_GESCHAFFT := 25    ## … und für den ganzen Run noch einmal so viele, dazu einer je acht Kills


static func anzahl() -> int:
	return ABSCHNITTE.size()


static func abschnitt(i: int) -> Dictionary:
	return ABSCHNITTE[clampi(i, 0, ABSCHNITTE.size() - 1)]


## Die Abschnitte, zwischen denen man in Etappe i wählt (einer = keine Gabelung).
static func wahl(i: int) -> Array:
	var liste := [abschnitt(i)]
	if ABZWEIGE.has(i):
		liste.append(ABZWEIGE[i])
	return liste


## Die Schotte auf dem Weg in den Abschnitt a, wenn man aus dem Bereich herkunft kommt (das erste ist das der Wahl).
static func wege(a: Dictionary, herkunft: int) -> Array:
	var nach: Dictionary = WEGE.get(int(a.bereich), {})
	if nach.has(herkunft):
		return nach[herkunft]
	var liste := [[a.von, a.bereich]]
	liste.append_array(a.get("weg", []))
	return liste


## Alle Schotte, die nur der Run öffnet (jedes Paar einmal).
static func alle_schotte() -> Array:
	var liste := []
	var alle := ABSCHNITTE.duplicate()
	alle.append_array(ABZWEIGE.values())
	for a: Dictionary in alle:
		var gruppen := [wege(a, -1)]
		gruppen.append_array((WEGE.get(int(a.bereich), {}) as Dictionary).values())
		for gruppe: Array in gruppen:
			for paar: Array in gruppe:
				if not liste.has(paar) and not liste.has([paar[1], paar[0]]):
					liste.append(paar)
	return liste


## Stärke der Zombies im Labor (wie in dieser Welle), je nach geborgenen Proben.
static func labor_welle(proben: int) -> int:
	return LABOR_WELLE + maxi(proben, 0)


## So viele Zombies laufen im Labor höchstens gleichzeitig herum.
static func labor_max(stufe: int) -> int:
	return Wellen.max_gleichzeitig(stufe) / 2


## Zombies, die beim Notruf bzw. beim Versiegeln höchstens gleichzeitig herumlaufen.
static func oben_max(stufe: int) -> int:
	return Wellen.max_gleichzeitig(stufe) * 2 / 3


## Prozent eines Ziels auf Zeit (Notruf, Versiegelung) nach sekunden.
static func prozent(i: int, sekunden: float) -> int:
	return prozent_von(abschnitt(i), sekunden)


static func prozent_von(a: Dictionary, sekunden: float) -> int:
	return clampi(floori(100.0 * sekunden / maxf(float(a.menge), 1.0)), 0, 100)


## Kernsplitter für einen Run, vor dem Bonus aus dem Skilltree (Skilltree.run_abrechnen).
static func splitter_roh(abschnitte: int, geschafft: bool, kills: int) -> int:
	var menge := clampi(abschnitte, 0, ABSCHNITTE.size()) * SPLITTER_ABSCHNITT + maxi(kills, 0) / 8
	return menge + (SPLITTER_GESCHAFFT if geschafft else 0)


## Was gerade zu tun ist (HUD). stand: geschaffte Wellen bzw. geborgene Proben.
static func ziel_text(i: int, stand: int) -> String:
	return ziel_text_von(abschnitt(i), stand)


static func ziel_text_von(a: Dictionary, stand: int) -> String:
	var menge: int = a.menge
	match int(a.ziel):
		Ziel.HALTEN:
			return Sprache.t("%s · Welle %d von %d") % [Sprache.t(a.auftrag), mini(stand + 1, menge), menge]
		Ziel.BERGEN:
			if stand >= menge:
				return Sprache.t("Proben geborgen · erledige die letzten Zombies")
			return Sprache.t("Birg die Proben · %d von %d") % [stand, menge]
		Ziel.SENDEN:
			if stand >= 100:
				return Sprache.t("Notruf gesendet · erledige die letzten Zombies")
			return Sprache.t("Sende den Notruf · %d %%") % stand
		Ziel.SIEGEL:
			return Sprache.t("Versiegelung · %d %% · bleib im Privatlabor") % stand
		Ziel.LADEN:
			if stand >= 100:
				return Sprache.t("Lampen geladen · erledige die letzten Zombies")
			return Sprache.t("Lade die Grubenlampen · %d %% · bleib in der Kaue") % stand
		Ziel.ANFAHREN:
			if stand >= 100:
				return Sprache.t("Die Turbine läuft · erledige die letzten Zombies")
			return Sprache.t("Die Turbine läuft an · %d %% · bleib in der Turbinenhalle") % stand
	return Sprache.t(a.auftrag)


## Erste Zeile des Endbilds: wie weit der Run kam.
static func ende_zeile(statistik: Dictionary) -> String:
	var zeit := int(statistik.get("zeit", 0.0))
	if statistik.get("geschafft", false):
		return Sprache.t("Run geschafft in %d:%02d min") % [zeit / 60, zeit % 60]
	var i: int = statistik.get("abschnitt", 0)
	var a := abschnitt(i)
	var ort: String = statistik.get("ort", a.name)   # an einer Weggabelung der gewählte Abschnitt
	var zeile := Sprache.t("Gefallen in Abschnitt %d von %d: %s") % [i + 1, anzahl(), Sprache.t(ort)]
	if int(a.ziel) == Ziel.BERGEN and ort == String(a.name):
		zeile += Sprache.t(" (%d von %d Proben)") % [int(statistik.get("proben", 0)), int(a.menge)]
	return zeile
