class_name Run
extends RefCounted
## Zahlen und Texte des Run-Modus: Ein Run führt auf einer festen Strecke durch fünf Abschnitte des Bunkers, jeder mit
## eigenem Ziel. Ist es erfüllt, zieht der Run drei Karten (Runkarten), eine nimmt man, und das Schott zum nächsten
## Abschnitt fährt hoch. Akt 1 spielt unten und endet am Reaktorwesen (gegner/boss/), Akt 2 fährt mit dem Förderkorb
## hinauf: Notruf aus dem Leitstand, dann Schacht 9 im Privatlabor der Chefetage versiegeln. Der Ablauf in der Szene
## steht in RunRegie.
## Reine Rechenlogik ohne Szene, headless getestet.

enum Ziel { HALTEN, BERGEN, BOSS, SENDEN, SIEGEL }

## bereich: wo der Abschnitt spielt · von: Bereich davor (das Schott dazwischen öffnet der Run, kaufen geht nicht)
## ziel und menge: Wellen halten, Proben bergen bzw. Sekunden senden oder versiegeln · auftrag: Ansage zu Beginn
## korb: man erreicht den Abschnitt mit dem Förderkorb (Etage etage) · weg: weitere Schotte, die der Run dazu öffnet
const ABSCHNITTE := [
	{"name": "Brecherhalle", "bereich": BunkerPlan.BRECHER, "von": BunkerPlan.EINGANG, "ziel": Ziel.HALTEN, "menge": 4,
		"auftrag": "Halte die Brecherhalle"},
	{"name": "Stimmlabor", "bereich": BunkerPlan.STIMMLABOR, "von": BunkerPlan.BRECHER, "ziel": Ziel.BERGEN, "menge": 5,
		"auftrag": "Birg die Proben aus den Kühlschränken"},
	{"name": "Kristallreaktor", "bereich": BunkerPlan.REAKTOR, "von": BunkerPlan.LAZARETT, "ziel": Ziel.BOSS, "menge": 1,
		"auftrag": "Besiege das Reaktorwesen", "weg": [[BunkerPlan.STIMMLABOR, BunkerPlan.LAZARETT]]},
	{"name": "Leitstand", "bereich": BunkerPlan.LEITSTAND, "von": BunkerPlan.HAENGEBANK, "ziel": Ziel.SENDEN, "menge": 60,
		"auftrag": "Sende den Notruf aus dem Leitstand", "korb": true, "etage": 1},
	{"name": "Privatlabor", "bereich": BunkerPlan.PRIVATLABOR, "von": BunkerPlan.DIREKTION, "ziel": Ziel.SIEGEL, "menge": 90,
		"auftrag": "Versiegle Schacht 9 im Privatlabor", "korb": true, "etage": 2,
		"weg": [[BunkerPlan.EMPFANG, BunkerPlan.DIREKTION]]},
]
const AKT_2 := 3                  ## ab diesem Abschnitt fährt man nach oben
## Schotte, die im ganzen Run zu bleiben (der Reaktor ist nur über Stimmlabor und Lazarett zu erreichen). Kaue, Rüstkammer
## und Turbinenhalle bleiben Nebenräume, die man wie im Wellen-Modus mit Punkten öffnet.
const ZU := [[BunkerPlan.TURBINE, BunkerPlan.REAKTOR]]

const START_PAUSE := 3.0          ## Sekunden bis zum ersten Schott
const LABOR_WELLE := 5            ## Zombies im Labor sind so zäh wie in Welle 5, mit jeder Probe eine Welle mehr
const LABOR_RUHE := 25.0          ## so lange bleibt es ruhig, wenn man nicht ins Labor geht
const LABOR_ABSTAND := 1.6        ## Nachschub im Labor: Abstand wie in der Welle mal diesem Faktor
const PROBE_ALARM := 3            ## so viele Zombies lockt der Alarm beim Öffnen eines Kühlschranks zusätzlich an
const PROBE_LAERM := 28.0         ## so weit hört man den Alarm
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
	return clampi(floori(100.0 * sekunden / maxf(float(abschnitt(i).menge), 1.0)), 0, 100)


## Kernsplitter für einen Run, vor dem Bonus aus dem Skilltree (Skilltree.run_abrechnen).
static func splitter_roh(abschnitte: int, geschafft: bool, kills: int) -> int:
	var menge := clampi(abschnitte, 0, ABSCHNITTE.size()) * SPLITTER_ABSCHNITT + maxi(kills, 0) / 8
	return menge + (SPLITTER_GESCHAFFT if geschafft else 0)


## Was gerade zu tun ist (HUD). stand: geschaffte Wellen bzw. geborgene Proben.
static func ziel_text(i: int, stand: int) -> String:
	var a := abschnitt(i)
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
	return Sprache.t(a.auftrag)


## Erste Zeile des Endbilds: wie weit der Run kam.
static func ende_zeile(statistik: Dictionary) -> String:
	var zeit := int(statistik.get("zeit", 0.0))
	if statistik.get("geschafft", false):
		return Sprache.t("Run geschafft in %d:%02d min") % [zeit / 60, zeit % 60]
	var i: int = statistik.get("abschnitt", 0)
	var a := abschnitt(i)
	var zeile := Sprache.t("Gefallen in Abschnitt %d von %d: %s") % [i + 1, anzahl(), Sprache.t(a.name)]
	if int(a.ziel) == Ziel.BERGEN:
		zeile += Sprache.t(" (%d von %d Proben)") % [int(statistik.get("proben", 0)), int(a.menge)]
	return zeile
