class_name Verwaltung
extends RefCounted
## Zahlen, Texte und Rechenlogik des Verwaltungs-Grusels in der Zeche (mittlere Etage, ohne Szene, headless getestet).
## Die Werksleitung wusste Bescheid: Telefone klingeln in leeren Büros, Durchsagen rufen eine Belegschaft, die es nicht
## mehr gibt, der Fernschreiber druckt Befehle von oben, und die Kameras zeigen, was nicht da ist. Die Szene dazu:
## Zechengrusel (grusel/zechengrusel.gd), Telefon (grusel/telefon.gd), Fernschreiber (grusel/fernschreiber.gd).

## Telefone: Eins klingelt in der Nähe. Wer abhebt, hört einen Anruf (die Geschichte der Werksleitung, der Reihe nach,
## danach Spuk); wer es klingeln lässt, lockt die Zombies dorthin.
const KLINGEL_ERSTES := 35.0
const KLINGEL_PAUSE := Vector2(55.0, 95.0)
const KLINGEL_DAUER := 14.0         ## so lange klingelt es, dann ist der Anruf weg (er kommt später wieder)
const KLINGEL_TAKT := 3.0           ## ein Doppelklingeln je so viele Sekunden
const KLINGEL_LOCKEN := 15.0        ## so weit hören die Zombies das Klingeln
const TELEFON_WEITE := Vector2(5.0, 26.0)   ## so weit vom Spieler klingelt eins (nicht direkt neben ihm)
const ANRUF_PUNKTE := 150           ## wer einen Anruf der Geschichte annimmt
## Durchsagen: aus den Lautsprechern der Zeche, mit Gong
const DURCHSAGE_ERSTE := 20.0
const DURCHSAGE_PAUSE := Vector2(70.0, 120.0)
const LAUTSPRECHER_WEITE := 26.0    ## Lautsprecher so weit vom Spieler spielen mit
## Fernschreiber: druckt ein neues Fernschreiben, sobald man in der Nähe ist und das letzte gelesen hat
const FERNSCHREIBEN_ERSTES := 15.0
const FERNSCHREIBEN_PAUSE := Vector2(80.0, 140.0)
const DRUCKEN := 4.0                ## so lange rattert er
## Kameras: Wer auf einen Kameraschirm sieht, sieht sich selbst – und jemanden, der hinter ihm näher kommt
const KAMERA_ERSTE := 25.0
const KAMERA_PAUSE := Vector2(110.0, 180.0)
const KAMERA_WEITE := 6.5           ## so nah muss man am Schirm stehen …
const KAMERA_BLICK := 0.86          ## … und so genau hinsehen (Skalarprodukt Blick · Richtung zum Schirm)
const KAMERA_WEG := 0.45            ## darunter hat man weggesehen
const KAMERA_NAHT := 6.0            ## so lange braucht die Gestalt, bis sie hinter einem steht
## Lohnbuchhalter (Spezialgegner der Zeche): zieht bei jedem Treffer Lohn ab und läuft damit weg
const LOHN_ANTEIL := 0.12
const LOHN_MAX := 400
const LOHN_MIN := 20
const LOHN_ZURUECK := 1.5           ## wer ihn erwischt, bekommt so viel davon zurück
const FLUCHT_DAUER := 7.0
const FLUCHT_TEMPO := 1.5
const FLUCHT_WEITE := 16.0

## Anrufe der Geschichte (der Reihe nach): wer anruft und was er sagt. Die Werksleitung ist Mitwisser.
const ANRUFE := [
	{"wer": "Zentrale der Werksleitung", "zeilen": [
		"Hier Zentrale. Grubenwehr Trupp 9, bitte melden.",
		"Sie sind spät. Die Kumpel unten warten nicht mehr.",
		"Ihr Auftrag bleibt: Proben bergen, Akten vernichten. Keine Fragen."]},
	{"wer": "Lohnbuchhaltung", "zeilen": [
		"Lohnbuchhaltung, Fräulein Arndt.",
		"Für die dritte Sohle wurde schon im März kein Lohn mehr angewiesen.",
		"Die Anweisung kam von ganz oben. Ich habe nur gestempelt."]},
	{"wer": "Markscheider Lenz", "zeilen": [
		"Lenz hier, Markscheiderei. Hören Sie mich?",
		"Ich habe die Risse gesehen, bevor sie den Schacht dichtgemacht haben.",
		"Die Ader wächst. Alle hier oben wussten es."]},
	{"wer": "Betriebsführer Krämer", "zeilen": [
		"Krämer. Betriebsführer.",
		"Wir haben den Schacht verschlossen, um die Oberfläche zu schützen. So steht es im Bericht.",
		"Wer etwas anderes behauptet, bekommt seinen Bescheid."]},
	{"wer": "Unbekannt · Sohle 3", "zeilen": [
		"… klopf … klopf …",
		"Wir sind noch hier unten. Warum macht keiner auf?",
		"Sie haben gesagt, die Grubenwehr kommt. Seid ihr die Grubenwehr?"]},
	{"wer": "Direktion", "zeilen": [
		"Direktion. Hier spricht der Direktor.",
		"Sie haben genug gehört. Kommen Sie nach oben, dann reden wir über Ihre Prämie.",
		"Und bringen Sie mir den Kristall."]},
]
## Danach ruft nur noch das an, was in der Leitung hängt.
const SPUK_ANRUFE := [
	{"wer": "Unbekannt", "zeilen": ["… (Atmen) …", "Dreh dich nicht um."]},
	{"wer": "Zentrale", "zeilen": ["Schicht eins ist vollzählig. Schicht zwei ist vollzählig.", "Schicht drei …", "Schicht drei ist vollzählig."]},
	{"wer": "Vermittlung", "zeilen": ["Sie sind falsch verbunden.", "Hier ist niemand mehr."]},
	{"wer": "Unbekannt · Sohle 3", "zeilen": ["Wir hören euch über uns laufen."]},
]

## Durchsagen je Lage: welle (eine Welle beginnt), ruhe (zwischendurch), boss (der Betriebsführer kommt)
const DURCHSAGEN := {
	"welle": [
		"Achtung, Schichtwechsel. Die Belegschaft fährt an.",
		"Die Frühschicht wird gebeten, sich in der Lohnhalle einzufinden.",
		"Sohle eins meldet: Förderung läuft. Bitte Ruhe bewahren.",
	],
	"ruhe": [
		"Herr Krämer bitte in die Grubenwarte.",
		"Der Werkschutz meldet: keine besonderen Vorkommnisse.",
		"Die Lohnauszahlung entfällt bis auf Weiteres.",
		"Die Kantine bleibt heute geschlossen. Morgen auch.",
		"Das Rauchen in der Wetterwarte ist strengstens untersagt.",
		"Achtung: Die dritte Sohle ist vollzählig ausgefahren.",
		"Wer die Grubenwehr sieht, meldet sich beim Werkschutz.",
	],
	"boss": [
		"Der Betriebsführer kommt. Stellen Sie Ihre Arbeit ein.",
	],
}

## Fernschreiben (der Reihe nach, dann wiederholt sich das letzte nicht): Kopf und Text
const FERNSCHREIBEN := [
	{"kopf": "FS 1147 · An Grubenwehr Trupp 9", "text":
		"AUFTRAG: BERGUNG DER PROBEN AUS SOHLE 3.\nAKTEN DER MARKSCHEIDEREI VERNICHTEN.\nÜBERLEBENDE: NICHT ZU ERWARTEN.\nVERSCHWIEGENHEIT WIRD ENTLOHNT.\n\n-- DIREKTION"},
	{"kopf": "FS 1148 · An Direktion", "text":
		"SCHACHT 9 VERSCHLOSSEN 04:12 UHR.\nKLOPFZEICHEN AUS SOHLE 3 HALTEN AN.\nERBITTEN ANWEISUNG.\n\n-- WERKSLEITUNG"},
	{"kopf": "FS 1149 · An Werksleitung", "text":
		"KEINE ÖFFNUNG.\nKLOPFZEICHEN NICHT PROTOKOLLIEREN.\nBERICHT LAUTET: GRUBENGAS.\n\n-- DIREKTION"},
	{"kopf": "FS 1150 · An Grubenwehr Trupp 9", "text":
		"IHR SEID ZU VIERT EINGEFAHREN.\nWARUM ZÄHLEN WIR FÜNF?"},
	{"kopf": "FS 1151 · An alle Stellen", "text":
		"DIE KRISTALLE DÜRFEN DIE ZECHE NICHT VERLASSEN.\nAUSSER NACH OBEN.\n\n-- DIREKTION"},
	{"kopf": "FS 1152 · Ohne Absender", "text":
		"WIR HÖREN EUCH.\nWIR SIND DIREKT UNTER EUCH."},
]


## Welcher Anruf als Nächstes kommt: die der Geschichte der Reihe nach (gehoert = schon angenommene), dann Spuk.
static func anruf(gehoert: int, wurf: float) -> Dictionary:
	if gehoert < ANRUFE.size():
		return ANRUFE[gehoert]
	return SPUK_ANRUFE[clampi(int(wurf * SPUK_ANRUFE.size()), 0, SPUK_ANRUFE.size() - 1)]


static func ist_geschichte(gehoert: int) -> bool:
	return gehoert < ANRUFE.size()


## Welches Telefon klingelt: Index in orte (Vector3) oder -1. Nicht zu nah am Spieler, nicht zu weit, auf seiner
## Etage; wach: gleich lange Liste, ob das Telefon gerade wach ist (Raumschlaf). wurf wählt unter den passenden.
static func telefon_waehlen(orte: Array, wach: Array, spieler: Vector3, wurf: float) -> int:
	var passend: Array[int] = []
	for i in orte.size():
		var o: Vector3 = orte[i]
		var d := Vector2(o.x - spieler.x, o.z - spieler.z).length()
		if absf(o.y - spieler.y) < 4.0 and d >= TELEFON_WEITE.x and d <= TELEFON_WEITE.y and (i >= wach.size() or wach[i]):
			passend.append(i)
	if passend.is_empty():
		return -1
	return passend[clampi(int(wurf * passend.size()), 0, passend.size() - 1)]


## Eine Durchsage zur Lage, nicht dieselbe wie zuletzt.
static func durchsage(lage: String, letzte: String, wurf: float) -> String:
	var liste: Array = DURCHSAGEN.get(lage, DURCHSAGEN.ruhe)
	var i := clampi(int(wurf * liste.size()), 0, liste.size() - 1)
	if String(liste[i]) == letzte and liste.size() > 1:
		i = (i + 1) % liste.size()
	return liste[i]


## Das nächste Fernschreiben (gelesen = so viele schon gelesen); {} wenn alle gelesen sind.
static func fernschreiben(gelesen: int) -> Dictionary:
	return FERNSCHREIBEN[gelesen] if gelesen < FERNSCHREIBEN.size() else {}


## Sieht der Spieler auf den Schirm? auge: Ort der Kamera, blick: wohin sie zeigt, schirm: Mitte des Bilds, normale:
## wohin das Bild zeigt. Er muss nah genug davor stehen und genau hinsehen.
static func sieht_schirm(auge: Vector3, blick: Vector3, schirm: Vector3, normale: Vector3) -> bool:
	var hin := schirm - auge
	var d := hin.length()
	if d > KAMERA_WEITE or d < 0.3:
		return false
	if normale.dot(-hin / d) < 0.3:   # von hinten oder ganz von der Seite sieht man das Bild nicht
		return false
	return blick.normalized().dot(hin / d) >= KAMERA_BLICK


## Wie viel Lohn der Lohnbuchhalter bei einem Treffer abzieht (auf Zehner gerundet, höchstens der Stand).
static func lohnabzug(stand: int) -> int:
	if stand <= 0:
		return 0
	var menge := clampi(int(roundf(stand * LOHN_ANTEIL / 10.0)) * 10, LOHN_MIN, LOHN_MAX)
	return mini(menge, stand)


## Was man zurückbekommt, wenn man ihn erwischt.
static func lohn_zurueck(kasse: int) -> int:
	return int(roundf(kasse * LOHN_ZURUECK))
