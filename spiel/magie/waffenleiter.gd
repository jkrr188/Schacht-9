class_name Waffenleiter
extends RefCounted
## Die Stufenleiter der Waffen: Jede Waffe steigt von Stufe I bis X. Bezahlt wird mit Rohkristallen (KRISTALLE), jede
## Stufe hebt den Schaden (SCHADEN), auf III, VI und IX kommt eine Mutation dazu (eine aus drei, MUTATIONEN); eine
## Mutation soll etwa so viel wert sein wie eine Stufe. Stufe X braucht zusätzlich einen Bosskern.
## Die sechs Resonanzen bleiben als Art der Waffe: Stufe I bis IV trägt ihren Effekt in der ersten Form, ab Stufe V
## („entfesselt“, AB_ENTFESSELT) in der zweiten (Resonanz.STUFE_ZWEI) mit eigenem Schussklang.
## Relikte laufen nicht über die Leiter, sie behalten ihre zwei Stufen (Resonanz.verstaerken).
## Hier steht nur Rechenlogik ohne Szene; was die Mutationen im Spiel tun, baut Mutation (magie/mutation.gd).
## Die Zahlen der Leiter (KRISTALLE, SCHADEN) sind gemeinsame Zahlen des Umbaus „Langzeitspaß“.

const STUFEN := 10
const ROEMISCH := ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
const KRISTALLE := [2, 3, 5, 7, 9, 12, 15, 19, 24, 30]            ## Rohkristalle für Stufe I bis X (Summe 126)
const SCHADEN := [1.5, 2.0, 2.4, 3.0, 3.8, 4.6, 5.6, 7.0, 8.4, 10.0]   ## Schaden × je Stufe (jede Stufe +20 bis 33 %)
const MAGAZIN_JE_ZWEI := 0.1     ## Magazin und Reserve: +10 % je zwei Stufen
const BOSSKERN_AB := 10          ## diese Stufe braucht zusätzlich einen Bosskern
const AB_ENTFESSELT := 5         ## ab hier wirkt die Resonanz in ihrer zweiten Form
const MUTATION_AUF := [3, 6, 9]  ## Stufen, auf denen man eine Mutation wählt (Platz 0, 1, 2)
const STIMMWERK_BIS := 3         ## bis zu dieser Stufe verkauft das Stimmwerk (Resonanzkammer)
const RUESTWERK_AB := 4          ## ab hier nur im Rüstwerk der Zeche; Mutationen wählt man dort am Mutationspult
const UMSTIMMEN := 2             ## Rohkristalle, um die Resonanz einer Waffe zu wechseln (Stufe und Mutationen bleiben)

## Was die drei Plätze bedeuten (Überschrift im Wahlmenü).
const PLAETZE := ["Wie sie trifft", "Wie sie sich füttert", "Ihr Ausraster"]

# Zahlen der Mutationen
const UEBERSCHLAG_ANTEIL := 0.4    ## Anteil des Treffers, der auf den Nächsten überschlägt
const UEBERSCHLAG_WEITE := 4.5
const SPLITTER_SCHADEN := 1.0      ## × Waffenschaden für alle um einen geplatzten Kopf
const SPLITTER_RADIUS := 3.0
const BOHRER_DURCHSCHLAG := 3
const BLUTZOLL := 4.0              ## Leben je Kill (Kopfschuss doppelt)
const ERNTE_CHANCE := 0.03         ## zusätzlicher Rohkristall je Kill (Kopfschuss doppelt)
const RAUSCH_JE_KILL := 0.06       ## Feuerrate je Stapel
const RAUSCH_STAPEL := 5
const RAUSCH_DAUER := 4.0          ## Sekunden ohne Kill, bis der Rausch verfliegt
const AUSRASTER_KILLS := 20        ## so viele Kills laden den Ausraster
const CHORSCHREI_RADIUS := 9.0
const CHORSCHREI_SCHADEN := 2.0    ## × Waffenschaden
const CHORSCHREI_LAEHMUNG := 2.5
const ZWILLING_DAUER := 8.0
const ZWILLING_ANTEIL := 1.0       ## der Zwilling schießt jeden Treffer mit diesem Anteil nach
const KERNSCHMELZE_DAUER := 6.0
const KERNSCHMELZE_SCHADEN := 0.6  ## × Waffenschaden für alle um den Treffer
const KERNSCHMELZE_RADIUS := 2.5

## Mutationen: platz = 0 (Stufe III), 1 (Stufe VI), 2 (Stufe IX). Reihenfolge = Reihenfolge im Wahlmenü.
const MUTATIONEN := {
	"ueberschlag": {"platz": 0, "name": "Überschlag", "info": "jeder Treffer springt mit 40 % auf den nächsten Zombie über"},
	"splitterkopf": {"platz": 0, "name": "Splitterkopf", "info": "tödliche Kopfschüsse platzen und zerfetzen alle im Umkreis von 3 m"},
	"bohrer": {"platz": 0, "name": "Bohrer", "info": "die Kugel geht durch drei Zombies mehr und verliert dabei keine Wucht"},
	"blutzoll": {"platz": 1, "name": "Blutzoll", "info": "jeder Kill heilt dich, Kopfschüsse doppelt"},
	"kristallernte": {"platz": 1, "name": "Kristallernte", "info": "Kills lassen öfter einen Rohkristall fallen, Kopfschüsse doppelt so oft"},
	"rausch": {"platz": 1, "name": "Rausch", "info": "jeder Kill lässt sie schneller feuern, bis zu fünf Kills hoch"},
	"chorschrei": {"platz": 2, "name": "Chorschrei", "info": "nach 20 Kills schreit sie: alle im Umkreis erstarren und nehmen Schaden"},
	"zwilling": {"platz": 2, "name": "Zwilling", "info": "nach 20 Kills schießt 8 Sekunden lang ein Geisterzwilling jeden Treffer nach"},
	"kernschmelze": {"platz": 2, "name": "Kernschmelze", "info": "nach 20 Kills explodiert 6 Sekunden lang jeder Treffer"},
}


static func begrenzen(stufe: int) -> int:
	return clampi(stufe, 0, STUFEN)


static func roemisch(stufe: int) -> String:
	return ROEMISCH[begrenzen(stufe)]


## Rohkristalle für diese Stufe (1 bis X).
static func kristalle(stufe: int) -> int:
	return KRISTALLE[clampi(stufe, 1, STUFEN) - 1]


## Alles zusammen von Stufe 0 bis stufe.
static func kristalle_bis(stufe: int) -> int:
	var summe := 0
	for i in begrenzen(stufe):
		summe += int(KRISTALLE[i])
	return summe


static func schaden_faktor(stufe: int) -> float:
	return float(SCHADEN[begrenzen(stufe) - 1]) if stufe > 0 else 1.0


static func magazin_faktor(stufe: int) -> float:
	return 1.0 + MAGAZIN_JE_ZWEI * floorf(begrenzen(stufe) / 2.0)


## Bosskerne, die diese Stufe zusätzlich kostet.
static func bosskerne(stufe: int) -> int:
	return 1 if stufe >= BOSSKERN_AB else 0


## Form der Resonanz auf dieser Stufe: 0 keine, 1 gestimmt (I bis IV), 2 entfesselt (ab V).
static func effekt(stufe: int) -> int:
	if stufe <= 0:
		return 0
	return 2 if stufe >= AB_ENTFESSELT else 1


## Waffenstufe für altes „Resonanz I/II“ (Waffeneditor, Karten, Belohnungen): I bleibt, wo die Waffe in I bis IV schon
## steht, sonst Stufe I; II hebt mindestens auf AB_ENTFESSELT.
static func aus_effekt(form: int, stufe_jetzt := 0) -> int:
	if form <= 0:
		return 0
	if form == 1:
		return stufe_jetzt if stufe_jetzt >= 1 and stufe_jetzt < AB_ENTFESSELT else 1
	return maxi(begrenzen(stufe_jetzt), AB_ENTFESSELT)


## Platz der Mutation, die man auf dieser Stufe wählt (-1 = keine).
static func platz_auf(stufe: int) -> int:
	return MUTATION_AUF.find(stufe)


## Die drei Mutationen eines Platzes in der Reihenfolge des Wahlmenüs.
static func wahl(platz: int) -> Array[String]:
	var liste: Array[String] = []
	for id: String in MUTATIONEN:
		if int(MUTATIONEN[id].platz) == platz:
			liste.append(id)
	return liste


static func mutation_name(id: String) -> String:
	return Sprache.t(MUTATIONEN[id].name) if MUTATIONEN.has(id) else ""


static func mutation_info(id: String) -> String:
	return Sprache.t(MUTATIONEN[id].info) if MUTATIONEN.has(id) else ""


## Mutationen (Liste mit drei Plätzen) auf das begrenzen, was die Stufe schon trägt; Unbekanntes und falsche Plätze fallen weg.
static func mutationen_bereinigen(liste: Array, stufe: int) -> Array[String]:
	var sauber: Array[String] = ["", "", ""]
	for platz in 3:
		var id := String(liste[platz]) if platz < liste.size() else ""
		if MUTATIONEN.has(id) and int(MUTATIONEN[id].platz) == platz and stufe >= int(MUTATION_AUF[platz]):
			sauber[platz] = id
	return sauber


## Was man an der Kammer als Nächstes bekommt: {stufe, kristalle, umstimmen, platz}. stufe 0 = nichts mehr (Stufe X).
## Dieselbe Resonanz steigt eine Stufe; eine andere stimmt die Waffe nur um (Stufe bleibt), ohne Resonanz beginnt sie bei I.
static func angebot(art_jetzt: String, stufe_jetzt: int, art_neu: String) -> Dictionary:
	if art_jetzt == "" or stufe_jetzt <= 0:
		return {"stufe": 1, "kristalle": kristalle(1), "umstimmen": false, "platz": -1}
	if art_jetzt != art_neu:
		return {"stufe": stufe_jetzt, "kristalle": UMSTIMMEN, "umstimmen": true, "platz": -1}
	if stufe_jetzt >= STUFEN:
		return {"stufe": 0, "kristalle": 0, "umstimmen": false, "platz": -1}
	return {"stufe": stufe_jetzt + 1, "kristalle": kristalle(stufe_jetzt + 1), "umstimmen": false, "platz": platz_auf(stufe_jetzt + 1)}


## Stärkt die Werte (Kopie aus Aufsaetze.werte) nach der Stufe: Schaden, Magazin, Reserve; ab AB_ENTFESSELT der
## eigene Schussklang „resonanz“.
static func verstaerken(w: WaffenDaten, art: String, stufe: int) -> void:
	if not Resonanz.ARTEN.has(art) or stufe <= 0:
		return
	var i := begrenzen(stufe) - 1
	w.schaden *= float(SCHADEN[i])
	if w.magazin > 2:
		w.magazin = ceili(w.magazin * magazin_faktor(stufe))
	w.reserve = ceili(w.reserve * magazin_faktor(stufe))
	if stufe >= AB_ENTFESSELT:
		w.klang = "resonanz"


## Name der Waffe mit Resonanz und Stufe, z. B. „Sturmgewehr · Singularität VII“.
static func waffen_name(waffe: String, art: String, stufe: int) -> String:
	if not Resonanz.ARTEN.has(art) or stufe <= 0:
		return Sprache.t(waffe)
	return "%s · %s %s" % [Sprache.t(waffe), Resonanz.name_von(art), roemisch(stufe)]


## Feuerrate im Rausch (stapel Kills hoch).
static func rausch_faktor(stapel: int) -> float:
	return 1.0 + RAUSCH_JE_KILL * clampi(stapel, 0, RAUSCH_STAPEL)


## Zählt einen Kill zur Ladung des Ausrasters; [neuer Stand, true], wenn er jetzt losgeht.
static func ausraster_laden(stand: int) -> Array:
	return Resonanz.laden(stand, AUSRASTER_KILLS)
