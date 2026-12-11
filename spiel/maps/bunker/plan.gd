class_name BunkerPlan
extends RefCounted
## Grundriss des Forschungsbunkers: zehn Bereiche aus Räumen und Gängen auf zwei Etagen, Schotte zwischen den
## Bereichen und die Einstiege, aus denen Zombies kriechen. Meter, Boden der unteren Etage auf y = 0, Norden ist -z.
##
##        [Labor] ─ Schott ─ [ Reaktorhalle ] ─ Schott ─ [Generatorraum]
##           |                 [Anzugraum]                    |
##         Schott              [Rüstkammer]                 Schott
##           |                   Schott                       |
##        [Lager] ── Schott ─ [Schachthalle] ─ Schott ── [Kantine + Küche]
##                              [Schleuse]
##
## Wer alle Schotte öffnet, läuft einmal im Kreis um den Schacht. Im Herzen des Rings liegt nördlich der Schachthalle die
## Rüstkammer (Resonanzkammer, Werkbank, Waffenausgabe, Schießbahn) und dahinter als Sackgasse der Anzugraum mit der
## Anzugstation. Weitere Ringe liegen außen herum:
##   Westflügel  [Krankenstation]/[Isolierstation] zwischen Lager und Labor,
##   Ostflügel   [Pumpwerk] zwischen Kantine und Generatorraum,
##   Südflügel   [Unterkünfte]: ein Schlafsaal als Sackgasse südlich des Lagers.
## Hinter dem Labor liegt die Kammer K (Geheimtür mit Zahlencode) mit Ausguck in die Reaktorhalle.
##
## Obere Etage („Ebene -2“, ETAGE_HOEHE über der unteren, nur mit dem Förderkorb zu erreichen):
##
##   [        Leitstand        ]
##        |                |
##      Schott           Schott
##        |                |
##   [Archiv] ── Schott ─ [Hängebank]   (Hängebank = Ankunft des Förderkorbs, liegt über der Schachthalle)
##
## Oben kommen dazu: [Funkzentrale] östlich (von Hängebank und Leitstand), [Lüftungszentrale] nördlich des Leitstands
## und dahinter die [Waffenkammer], die erst mit drei Sicherungen aus den Flügeln aufgeht (Bunker.sicherungen).
##
## Chefetage („Ebene -1“, noch eine ETAGE_HOEHE höher, nur mit dem Ausweis der Bunkerleitung): die Räume der Leitung,
## edel und anders geschnitten. Der Korb kommt im Norden der Empfangshalle an, alles Weitere liegt südlich davon:
##
##   [Konferenzsaal] ─ Schott ─ [  Empfangs-  ] ─ Schott ─ [Salon] ─ Geheimtür ─ [Pokerraum]
##        |                     [   halle     ]               |
##      Schott                  [  (Korb im   ]             Schott
##        |                     [   Norden)   ]               |
##   [Bibliothek] ─── Schott ── [             ] ── Schott ─ [Speisesaal]
##        |                       Ahnengalerie                 |
##      Schott ─────────────── [ Direktion ] ── Schott ─ [Privatgemächer] ─ [Bad]
##                              [Privatlabor]
##
## Räume der oberen Etagen haben etage = 1 bzw. 2; ihr Boden liegt auf y = etage · ETAGE_HOEHE (Feld y). Was auf
## welcher Etage liegt, entscheidet die Höhe eines Orts (etage_von). Die Bereiche der Chefetage teilen sich ihre
## Render-Ebene mit einem Bereich ganz unten (TEILT): Dazwischen liegt eine ganze Etage, kein Licht reicht so weit.

enum { EINGANG, LAGER, KANTINE, LABOR, GENERATOR, REAKTOR, WERKSTATT, HAENGEBANK, LEITSTAND, ARCHIV,
	KRANKENSTATION, UNTERKUENFTE, PUMPWERK, FUNK, LUEFTUNG, WAFFENKAMMER,
	EMPFANG, KONFERENZ, SALON, BIBLIOTHEK, SPEISESAAL, DIREKTION, GEMAECHER, PRIVATLABOR }

const NAMEN := ["Schachthalle", "Lager", "Kantine", "Labor", "Generatorraum", "Reaktorhalle", "Rüstkammer",
	"Hängebank", "Leitstand", "Archiv", "Krankenstation", "Unterkünfte", "Pumpwerk", "Funkzentrale", "Lüftungszentrale",
	"Waffenkammer", "Empfangshalle", "Konferenzsaal", "Salon", "Bibliothek", "Speisesaal", "Direktion", "Privatgemächer",
	"Privatlabor"]
## Bereiche der Chefetage und der Bereich der unteren Etage, mit dem sie die Render-Ebene teilen (alle 20 sind vergeben).
const TEILT := {EMPFANG: PUMPWERK, KONFERENZ: LAGER, SALON: KANTINE, BIBLIOTHEK: LABOR, SPEISESAAL: GENERATOR,
	DIREKTION: KRANKENSTATION, GEMAECHER: UNTERKUENFTE, PRIVATLABOR: WERKSTATT}
const WAND := 0.4
## Der Grundriss ist in einem Raster entworfen (RAEUME_ROH usw.) und wird für das Spiel um SKALA gestreckt:
## Räume, Gänge und Abstände wachsen, Möbel, Türen und Höhen bleiben gleich groß. Alles, was im Rohmaß nah an
## einer Wand steht, behält seinen Abstand zur Wand (strecken()).
const SKALA := 1.4
## so nah an einer Wandlinie (Rohmaß) gilt etwas als „an der Wand“
const AN_DER_WAND := 1.2

## Start südlich des Förderkorbs, Blick nach Norden auf den Korb im Lichtschacht
const START_ROH := Vector3(0, 0.05, 11.0)
## Mitte des Förderschachts in der Schachthalle (Korb unten, Schacht durch die Decke nach oben)
const SCHACHT_ROH := Vector3(0, 0, 6.0)
const SCHACHT_GROESSE := 3.5
## Boden einer Etage über dem der Etage darunter. Der Förderkorb fährt im Schacht dazwischen.
const ETAGE_HOEHE := 12.0
## Etagen: 0 = unten (Ebene -3), 1 = obere Etage (Ebene -2), 2 = Chefetage (Ebene -1)
const ETAGEN := 3
const CHEFETAGE := 2
## Loch im Boden der Hängebank: knapp so groß wie der Korb, damit man ohne Spalt aussteigt
const BODENLOCH_GROESSE := 3.1
## Boden der Chefetage
const CHEF_Y := 2 * ETAGE_HOEHE

## Freie Plätze für das, was in späteren Schritten dazukommt: ort auf dem Boden, blick zeigt zum Spieler hin.
## Die Werkstatt hält sie frei (Sockel mit Anschlüssen bzw. Lochwand), dort wird das Gerät aufgestellt.
const PLAETZE_ROH := {
	"upgrade_maschine": {"ort": Vector3(0, 0, -9.5), "blick": Vector3(0, 0, 1)},
	"werkbank": {"ort": Vector3(-10.3, 0, -9.0), "blick": Vector3(1, 0, 0)},
}

## rechteck = (x, z, Breite, Tiefe). Gänge haben gang = true (keine Eckverlängerung der Wände).
## deckenloch: Mitte (x, z) eines quadratischen Lochs der Größe SCHACHT_GROESSE (wird nicht gestreckt).
## bodenloch: dasselbe im Boden (Größe BODENLOCH_GROESSE). etage = 1: Raum der oberen Etage, 2: Chefetage.
## edel: Raum der Chefetage (Holzbalken statt Stahlträgern). boden: nass, werk, fliesen, marmor, parkett, teppich, labor.
const RAEUME_ROH := [
	{"name": "eingang", "bereich": EINGANG, "rechteck": Rect2(-8, 0, 16, 12), "hoehe": 8.0, "boden": "nass",
		"deckenloch": Vector2(SCHACHT_ROH.x, SCHACHT_ROH.z)},
	{"name": "schleuse", "bereich": EINGANG, "rechteck": Rect2(-3, 12, 6, 4.5), "hoehe": 3.6, "boden": "nass"},
	# Rüstkammer nördlich der Schachthalle, dahinter (durch die Dekon-Schleuse) der Anzugraum
	{"name": "gang_ruestkammer", "bereich": WERKSTATT, "rechteck": Rect2(-1.5, -3, 3, 3), "hoehe": 3.6, "boden": "stahl", "gang": true, "linien": false},
	{"name": "ruestkammer", "bereich": WERKSTATT, "rechteck": Rect2(-11, -15, 22, 12), "hoehe": 6.0, "boden": "stahl", "linien": false},
	{"name": "gang_anzugraum", "bereich": WERKSTATT, "rechteck": Rect2(-1.5, -17, 3, 2), "hoehe": 3.2, "boden": "labor", "gang": true, "linien": false},
	{"name": "anzugraum", "bereich": WERKSTATT, "rechteck": Rect2(-6, -25, 12, 8), "hoehe": 6.5, "boden": "labor", "linien": false},
	{"name": "gang_lager", "bereich": LAGER, "rechteck": Rect2(-14, 3.5, 6, 3), "hoehe": 3.6, "boden": "nass", "gang": true},
	{"name": "lager", "bereich": LAGER, "rechteck": Rect2(-32, -4, 18, 16), "hoehe": 7.0, "boden": "nass", "linien": false},
	{"name": "gang_labor", "bereich": LABOR, "rechteck": Rect2(-26, -12, 3, 8), "hoehe": 3.6, "boden": "nass", "gang": true, "linien": false},
	{"name": "labor", "bereich": LABOR, "rechteck": Rect2(-34, -30, 18, 18), "hoehe": 4.8, "boden": "fliesen", "linien": false},
	{"name": "gang_reaktor_west", "bereich": REAKTOR, "rechteck": Rect2(-16, -30, 4, 3), "hoehe": 3.6, "boden": "nass", "gang": true, "linien": false},
	{"name": "reaktor", "bereich": REAKTOR, "rechteck": Rect2(-12, -48, 24, 21), "hoehe": 11.0, "boden": "nass", "linien": false},
	{"name": "gang_reaktor_ost", "bereich": REAKTOR, "rechteck": Rect2(12, -30, 4, 3), "hoehe": 3.6, "boden": "nass", "gang": true, "linien": false},
	{"name": "generator", "bereich": GENERATOR, "rechteck": Rect2(16, -30, 16, 18), "hoehe": 7.0, "boden": "nass", "linien": false},
	{"name": "gang_generator", "bereich": GENERATOR, "rechteck": Rect2(23, -12, 3, 8), "hoehe": 3.6, "boden": "nass", "gang": true, "linien": false},
	{"name": "kantine", "bereich": KANTINE, "rechteck": Rect2(14, -4, 18, 16), "hoehe": 4.2, "boden": "kachel", "linien": false},
	{"name": "kueche", "bereich": KANTINE, "rechteck": Rect2(19, 12, 10, 5), "hoehe": 3.4, "boden": "fliesen", "linien": false},
	{"name": "gang_kantine", "bereich": KANTINE, "rechteck": Rect2(8, 3.5, 6, 3), "hoehe": 3.6, "boden": "nass", "gang": true},
	# obere Etage
	{"name": "haengebank", "bereich": HAENGEBANK, "etage": 1, "rechteck": Rect2(-6, 1, 12, 11), "hoehe": 7.0, "boden": "werk",
		"deckenloch": Vector2(SCHACHT_ROH.x, SCHACHT_ROH.z), "bodenloch": Vector2(SCHACHT_ROH.x, SCHACHT_ROH.z)},
	{"name": "gang_leitstand", "bereich": LEITSTAND, "etage": 1, "rechteck": Rect2(-1.5, -2, 3, 3), "hoehe": 3.6, "boden": "werk", "gang": true},
	{"name": "leitstand", "bereich": LEITSTAND, "etage": 1, "rechteck": Rect2(-18, -14, 28, 12), "hoehe": 5.4, "boden": "fliesen"},
	{"name": "gang_archiv", "bereich": ARCHIV, "etage": 1, "rechteck": Rect2(-10, 5, 4, 3), "hoehe": 3.6, "boden": "werk", "gang": true},
	{"name": "archiv", "bereich": ARCHIV, "etage": 1, "rechteck": Rect2(-26, 1, 16, 12), "hoehe": 4.0, "boden": "werk"},
	{"name": "gang_archiv_nord", "bereich": ARCHIV, "etage": 1, "rechteck": Rect2(-16, -2, 3, 3), "hoehe": 3.6, "boden": "werk", "gang": true},
	# Flügel unten: Krankenstation im Westen, Pumpwerk im Osten, der Schlafsaal im Südwesten
	{"name": "gang_kranken_lager", "bereich": KRANKENSTATION, "rechteck": Rect2(-36, -3, 4, 3), "hoehe": 3.6, "boden": "nass", "gang": true, "linien": false},
	{"name": "krankenstation", "bereich": KRANKENSTATION, "rechteck": Rect2(-48, -16, 12, 18), "hoehe": 4.2, "boden": "fliesen", "linien": false},
	{"name": "gang_isolier", "bereich": KRANKENSTATION, "rechteck": Rect2(-44, -18, 3, 2), "hoehe": 3.6, "boden": "fliesen", "gang": true, "linien": false},
	{"name": "isolierstation", "bereich": KRANKENSTATION, "rechteck": Rect2(-48, -32, 12, 14), "hoehe": 4.0, "boden": "fliesen", "linien": false},
	{"name": "gang_kranken_labor", "bereich": KRANKENSTATION, "rechteck": Rect2(-36, -23.5, 2, 3), "hoehe": 3.6, "boden": "nass", "gang": true, "linien": false},
	{"name": "gang_pumpwerk_kantine", "bereich": PUMPWERK, "rechteck": Rect2(32, -3, 4, 3), "hoehe": 3.6, "boden": "nass", "gang": true, "linien": false},
	{"name": "pumpwerk", "bereich": PUMPWERK, "rechteck": Rect2(36, -30, 14, 32), "hoehe": 8.0, "boden": "nass", "linien": false},
	{"name": "gang_pumpwerk_generator", "bereich": PUMPWERK, "rechteck": Rect2(32, -23, 4, 3), "hoehe": 3.6, "boden": "nass", "gang": true, "linien": false},
	{"name": "gang_unterkuenfte_west", "bereich": UNTERKUENFTE, "rechteck": Rect2(-19, 12, 3, 8), "hoehe": 3.6, "boden": "nass", "gang": true, "linien": false},
	{"name": "schlafsaal_west", "bereich": UNTERKUENFTE, "rechteck": Rect2(-32, 20, 18, 12), "hoehe": 3.8, "boden": "werk", "linien": false},
	# Geheimkammer hinter der Nordwand des Labors (Code am Zahlenpad): Der Stichgang gehört noch zum Labor, die Kammer
	# liegt offen an der Westwand der Reaktorhalle (Ausguck) und zählt zu deren Bereich. Kein Schott, die Tür ist die Wand.
	{"name": "gang_geheim", "bereich": LABOR, "rechteck": Rect2(-20, -34, 3, 4), "hoehe": 2.8, "boden": "nass", "gang": true, "linien": false},
	{"name": "geheimkammer", "bereich": REAKTOR, "rechteck": Rect2(-20, -42, 8, 8), "hoehe": 6.0, "boden": "werk", "linien": false},
	# Erweiterung oben: Funkzentrale im Osten, Lüftungszentrale im Norden, dahinter die Waffenkammer
	{"name": "gang_funk_bank", "bereich": FUNK, "etage": 1, "rechteck": Rect2(6, 6, 6, 3), "hoehe": 3.6, "boden": "werk", "gang": true, "linien": false},
	{"name": "funkzentrale", "bereich": FUNK, "etage": 1, "rechteck": Rect2(12, -14, 14, 24), "hoehe": 4.6, "boden": "werk", "linien": false},
	{"name": "gang_funk_leitstand", "bereich": FUNK, "etage": 1, "rechteck": Rect2(10, -6, 2, 3), "hoehe": 3.6, "boden": "werk", "gang": true, "linien": false},
	{"name": "gang_lueftung", "bereich": LUEFTUNG, "etage": 1, "rechteck": Rect2(-17, -18, 3, 4), "hoehe": 3.6, "boden": "werk", "gang": true, "linien": false},
	{"name": "lueftung", "bereich": LUEFTUNG, "etage": 1, "rechteck": Rect2(-24, -32, 20, 14), "hoehe": 8.0, "boden": "werk", "linien": false},
	{"name": "gang_waffenkammer", "bereich": WAFFENKAMMER, "etage": 1, "rechteck": Rect2(-4, -27, 4, 3), "hoehe": 3.6, "boden": "werk", "gang": true, "linien": false},
	{"name": "waffenkammer", "bereich": WAFFENKAMMER, "etage": 1, "rechteck": Rect2(0, -32, 12, 12), "hoehe": 4.4, "boden": "werk", "linien": false},
	# Chefetage: Empfangshalle um den Schacht, Flügel nach Westen und Osten, Direktion und Privates im Süden
	{"name": "empfang", "bereich": EMPFANG, "etage": 2, "rechteck": Rect2(-7, 1, 14, 20), "hoehe": 7.0, "boden": "marmor", "edel": true, "linien": false,
		"bodenloch": Vector2(SCHACHT_ROH.x, SCHACHT_ROH.z)},
	{"name": "gang_konferenz", "bereich": KONFERENZ, "etage": 2, "rechteck": Rect2(-11, 9, 4, 3), "hoehe": 3.4, "boden": "teppich", "gang": true, "edel": true, "linien": false},
	{"name": "konferenz", "bereich": KONFERENZ, "etage": 2, "rechteck": Rect2(-27, 2, 16, 13), "hoehe": 5.0, "boden": "parkett", "edel": true, "linien": false},
	{"name": "gang_salon", "bereich": SALON, "etage": 2, "rechteck": Rect2(7, 9, 4, 3), "hoehe": 3.4, "boden": "teppich", "gang": true, "edel": true, "linien": false},
	{"name": "salon", "bereich": SALON, "etage": 2, "rechteck": Rect2(11, 2, 16, 13), "hoehe": 5.0, "boden": "parkett", "edel": true, "linien": false},
	{"name": "gang_poker", "bereich": SALON, "etage": 2, "rechteck": Rect2(27, 7, 2, 2.5), "hoehe": 2.6, "boden": "teppich", "gang": true, "edel": true, "linien": false},
	{"name": "pokerraum", "bereich": SALON, "etage": 2, "rechteck": Rect2(29, 4, 9, 9), "hoehe": 3.6, "boden": "teppich", "edel": true, "linien": false},
	{"name": "gang_bibliothek", "bereich": BIBLIOTHEK, "etage": 2, "rechteck": Rect2(-11, 17.5, 4, 3), "hoehe": 3.4, "boden": "teppich", "gang": true, "edel": true, "linien": false},
	{"name": "bibliothek", "bereich": BIBLIOTHEK, "etage": 2, "rechteck": Rect2(-27, 17, 16, 14), "hoehe": 6.0, "boden": "parkett", "edel": true, "linien": false},
	{"name": "gang_west", "bereich": BIBLIOTHEK, "etage": 2, "rechteck": Rect2(-21, 15, 3, 2), "hoehe": 3.4, "boden": "teppich", "gang": true, "edel": true, "linien": false},
	{"name": "gang_speisesaal", "bereich": SPEISESAAL, "etage": 2, "rechteck": Rect2(7, 17.5, 4, 3), "hoehe": 3.4, "boden": "teppich", "gang": true, "edel": true, "linien": false},
	{"name": "speisesaal", "bereich": SPEISESAAL, "etage": 2, "rechteck": Rect2(11, 17, 16, 14), "hoehe": 5.5, "boden": "parkett", "edel": true, "linien": false},
	{"name": "gang_ost", "bereich": SPEISESAAL, "etage": 2, "rechteck": Rect2(18, 15, 3, 2), "hoehe": 3.4, "boden": "teppich", "gang": true, "edel": true, "linien": false},
	{"name": "galerie", "bereich": DIREKTION, "etage": 2, "rechteck": Rect2(-2.5, 21, 5, 6), "hoehe": 4.5, "boden": "teppich", "gang": true, "edel": true, "linien": false},
	{"name": "direktion", "bereich": DIREKTION, "etage": 2, "rechteck": Rect2(-9, 27, 18, 13), "hoehe": 6.0, "boden": "parkett", "edel": true, "linien": false},
	{"name": "gang_bib_direktion", "bereich": DIREKTION, "etage": 2, "rechteck": Rect2(-11, 28, 2, 2.5), "hoehe": 3.2, "boden": "teppich", "gang": true, "edel": true, "linien": false},
	{"name": "gang_gemaecher", "bereich": GEMAECHER, "etage": 2, "rechteck": Rect2(9, 34, 3, 3), "hoehe": 3.2, "boden": "teppich", "gang": true, "edel": true, "linien": false},
	{"name": "gemaecher", "bereich": GEMAECHER, "etage": 2, "rechteck": Rect2(12, 33, 14, 11), "hoehe": 4.5, "boden": "teppich", "edel": true, "linien": false},
	{"name": "gang_dienst", "bereich": GEMAECHER, "etage": 2, "rechteck": Rect2(21, 31, 3, 2), "hoehe": 3.2, "boden": "parkett", "gang": true, "edel": true, "linien": false},
	{"name": "gang_bad", "bereich": GEMAECHER, "etage": 2, "rechteck": Rect2(26, 37, 2, 2.5), "hoehe": 3.0, "boden": "marmor", "gang": true, "edel": true, "linien": false},
	{"name": "bad", "bereich": GEMAECHER, "etage": 2, "rechteck": Rect2(28, 35, 7, 7), "hoehe": 3.8, "boden": "marmor", "edel": true, "linien": false},
	{"name": "gang_privatlabor", "bereich": PRIVATLABOR, "etage": 2, "rechteck": Rect2(-1.5, 40, 3, 2), "hoehe": 3.2, "boden": "labor", "gang": true, "edel": true, "linien": false},
	{"name": "privatlabor", "bereich": PRIVATLABOR, "etage": 2, "rechteck": Rect2(-8, 42, 16, 11), "hoehe": 5.0, "boden": "labor", "edel": true, "linien": false},
]

## Preise steigen nach außen: der erste Ring um die Schachthalle ist billig, die Flügel und die obere Etage kosten
## deutlich mehr, die Waffenkammer am meisten (und braucht dazu SICHERUNGEN).
const SCHOTTE := [
	{"von": EINGANG, "nach": LAGER, "kosten": 750},
	{"von": EINGANG, "nach": KANTINE, "kosten": 750},
	{"von": EINGANG, "nach": WERKSTATT, "kosten": 1000},
	{"von": LAGER, "nach": LABOR, "kosten": 1250},
	{"von": KANTINE, "nach": GENERATOR, "kosten": 1250},
	{"von": LABOR, "nach": REAKTOR, "kosten": 1500},
	{"von": GENERATOR, "nach": REAKTOR, "kosten": 1500},
	{"von": LAGER, "nach": UNTERKUENFTE, "kosten": 1500},
	{"von": LAGER, "nach": KRANKENSTATION, "kosten": 2000},
	{"von": LABOR, "nach": KRANKENSTATION, "kosten": 2000},
	{"von": KANTINE, "nach": PUMPWERK, "kosten": 2000},
	{"von": GENERATOR, "nach": PUMPWERK, "kosten": 2000},
	{"von": HAENGEBANK, "nach": LEITSTAND, "kosten": 1750},
	{"von": HAENGEBANK, "nach": ARCHIV, "kosten": 1750},
	{"von": LEITSTAND, "nach": ARCHIV, "kosten": 2000},
	{"von": HAENGEBANK, "nach": FUNK, "kosten": 2250},
	{"von": LEITSTAND, "nach": FUNK, "kosten": 2250},
	{"von": LEITSTAND, "nach": LUEFTUNG, "kosten": 2500},
	{"von": LUEFTUNG, "nach": WAFFENKAMMER, "kosten": 5000},
	# Chefetage: teuer, das Privatlabor hinter der Direktion am teuersten
	{"von": EMPFANG, "nach": KONFERENZ, "kosten": 2500},
	{"von": EMPFANG, "nach": SALON, "kosten": 2500},
	{"von": EMPFANG, "nach": BIBLIOTHEK, "kosten": 3000},
	{"von": EMPFANG, "nach": SPEISESAAL, "kosten": 3000},
	{"von": KONFERENZ, "nach": BIBLIOTHEK, "kosten": 3000},
	{"von": SALON, "nach": SPEISESAAL, "kosten": 3000},
	{"von": EMPFANG, "nach": DIREKTION, "kosten": 5000},
	{"von": BIBLIOTHEK, "nach": DIREKTION, "kosten": 4000},
	{"von": DIREKTION, "nach": GEMAECHER, "kosten": 3500},
	{"von": SPEISESAAL, "nach": GEMAECHER, "kosten": 3500},
	{"von": DIREKTION, "nach": PRIVATLABOR, "kosten": 6000},
]

## Sicherungen, die in Unterkünften, Pumpwerk und Funkzentrale liegen; ohne alle drei bleibt die Waffenkammer zu.
const SICHERUNGEN := 3

## Förderkorb: was die Instandsetzung kostet (danach fährt er kostenlos zwischen den Etagen)
const FOERDERKORB_KOSTEN := 3000
## Bereiche, in denen der Förderkorb hält, von unten nach oben (der Schacht verbindet je zwei übereinander)
const KORB_HALTE := [EINGANG, HAENGEBANK, EMPFANG]

## art: schacht = Lüftungsschacht unten in der Wand, rohr = großes Rohr, gitter = Bodengitter.
## ort liegt auf der Wandlinie (bzw. im Boden), blick zeigt in den Raum.
const EINSTIEGE_ROH := [
	{"bereich": EINGANG, "art": "schacht", "ort": Vector3(-5.2, 0, 0), "blick": Vector3(0, 0, 1)},
	{"bereich": EINGANG, "art": "rohr", "ort": Vector3(8, 0, 1.6), "blick": Vector3(-1, 0, 0)},
	{"bereich": EINGANG, "art": "gitter", "ort": Vector3(-5.6, 0, 9.6)},
	{"bereich": WERKSTATT, "art": "schacht", "ort": Vector3(-11, 0, -13.6), "blick": Vector3(1, 0, 0)},
	{"bereich": WERKSTATT, "art": "rohr", "ort": Vector3(8.6, 0, -15), "blick": Vector3(0, 0, 1)},
	{"bereich": WERKSTATT, "art": "gitter", "ort": Vector3(7.4, 0, -4.6)},
	{"bereich": LAGER, "art": "schacht", "ort": Vector3(-32, 0, 6.5), "blick": Vector3(1, 0, 0)},
	{"bereich": LAGER, "art": "schacht", "ort": Vector3(-29.5, 0, 12), "blick": Vector3(0, 0, -1)},
	{"bereich": LAGER, "art": "rohr", "ort": Vector3(-17.5, 0, -4), "blick": Vector3(0, 0, 1)},
	{"bereich": LAGER, "art": "gitter", "ort": Vector3(-18.5, 0, 9.5)},
	{"bereich": KANTINE, "art": "schacht", "ort": Vector3(32, 0, 7), "blick": Vector3(-1, 0, 0)},
	{"bereich": KANTINE, "art": "schacht", "ort": Vector3(16, 0, 12), "blick": Vector3(0, 0, -1)},
	{"bereich": KANTINE, "art": "rohr", "ort": Vector3(17, 0, -4), "blick": Vector3(0, 0, 1)},
	{"bereich": KANTINE, "art": "gitter", "ort": Vector3(27.6, 0, 15.2)},
	{"bereich": LABOR, "art": "schacht", "ort": Vector3(-34, 0, -15.5), "blick": Vector3(1, 0, 0)},
	{"bereich": LABOR, "art": "rohr", "ort": Vector3(-29, 0, -30), "blick": Vector3(0, 0, 1)},
	{"bereich": LABOR, "art": "gitter", "ort": Vector3(-18.5, 0, -19.5)},
	{"bereich": GENERATOR, "art": "schacht", "ort": Vector3(32, 0, -28), "blick": Vector3(-1, 0, 0)},
	{"bereich": GENERATOR, "art": "rohr", "ort": Vector3(29, 0, -30), "blick": Vector3(0, 0, 1)},
	{"bereich": GENERATOR, "art": "gitter", "ort": Vector3(18.5, 0, -15.5)},
	{"bereich": REAKTOR, "art": "schacht", "ort": Vector3(-12, 0, -45.5), "blick": Vector3(1, 0, 0)},
	{"bereich": REAKTOR, "art": "schacht", "ort": Vector3(12, 0, -38), "blick": Vector3(-1, 0, 0)},
	{"bereich": REAKTOR, "art": "rohr", "ort": Vector3(-6, 0, -48), "blick": Vector3(0, 0, 1)},
	{"bereich": REAKTOR, "art": "rohr", "ort": Vector3(6, 0, -48), "blick": Vector3(0, 0, 1)},
	{"bereich": REAKTOR, "art": "gitter", "ort": Vector3(-8, 0, -29.5)},
	{"bereich": REAKTOR, "art": "gitter", "ort": Vector3(8, 0, -29.5)},
	# obere Etage (y = ETAGE_HOEHE)
	{"bereich": HAENGEBANK, "art": "schacht", "ort": Vector3(6, ETAGE_HOEHE, 3.0), "blick": Vector3(-1, 0, 0)},
	{"bereich": HAENGEBANK, "art": "rohr", "ort": Vector3(2.2, ETAGE_HOEHE, 12), "blick": Vector3(0, 0, -1)},
	{"bereich": HAENGEBANK, "art": "gitter", "ort": Vector3(-3.8, ETAGE_HOEHE, 10.2)},
	{"bereich": LEITSTAND, "art": "schacht", "ort": Vector3(10, ETAGE_HOEHE, -8), "blick": Vector3(-1, 0, 0)},
	{"bereich": LEITSTAND, "art": "schacht", "ort": Vector3(-18, ETAGE_HOEHE, -9), "blick": Vector3(1, 0, 0)},
	{"bereich": LEITSTAND, "art": "rohr", "ort": Vector3(-4, ETAGE_HOEHE, -14), "blick": Vector3(0, 0, 1)},
	{"bereich": LEITSTAND, "art": "gitter", "ort": Vector3(4, ETAGE_HOEHE, -4.2)},
	{"bereich": ARCHIV, "art": "schacht", "ort": Vector3(-26, ETAGE_HOEHE, 7), "blick": Vector3(1, 0, 0)},
	{"bereich": ARCHIV, "art": "rohr", "ort": Vector3(-20, ETAGE_HOEHE, 13), "blick": Vector3(0, 0, -1)},
	{"bereich": ARCHIV, "art": "gitter", "ort": Vector3(-18, ETAGE_HOEHE, 7)},
	# Flügel unten
	{"bereich": KRANKENSTATION, "art": "schacht", "ort": Vector3(-48, 0, -8), "blick": Vector3(1, 0, 0)},
	{"bereich": KRANKENSTATION, "art": "rohr", "ort": Vector3(-40, 0, 2), "blick": Vector3(0, 0, -1)},
	{"bereich": KRANKENSTATION, "art": "schacht", "ort": Vector3(-48, 0, -25), "blick": Vector3(1, 0, 0)},
	{"bereich": KRANKENSTATION, "art": "rohr", "ort": Vector3(-42, 0, -32), "blick": Vector3(0, 0, 1)},
	{"bereich": PUMPWERK, "art": "schacht", "ort": Vector3(50, 0, -6), "blick": Vector3(-1, 0, 0)},
	{"bereich": PUMPWERK, "art": "schacht", "ort": Vector3(50, 0, -22), "blick": Vector3(-1, 0, 0)},
	{"bereich": PUMPWERK, "art": "rohr", "ort": Vector3(43, 0, -30), "blick": Vector3(0, 0, 1)},
	{"bereich": PUMPWERK, "art": "gitter", "ort": Vector3(40, 0, -12)},
	{"bereich": UNTERKUENFTE, "art": "schacht", "ort": Vector3(-32, 0, 26), "blick": Vector3(1, 0, 0)},
	{"bereich": UNTERKUENFTE, "art": "rohr", "ort": Vector3(-21, 0, 32), "blick": Vector3(0, 0, -1)},
	# Erweiterung oben
	{"bereich": FUNK, "art": "schacht", "ort": Vector3(26, ETAGE_HOEHE, -2), "blick": Vector3(-1, 0, 0)},
	{"bereich": FUNK, "art": "rohr", "ort": Vector3(20, ETAGE_HOEHE, -14), "blick": Vector3(0, 0, 1)},
	{"bereich": FUNK, "art": "gitter", "ort": Vector3(15, ETAGE_HOEHE, 4)},
	{"bereich": LUEFTUNG, "art": "schacht", "ort": Vector3(-24, ETAGE_HOEHE, -25), "blick": Vector3(1, 0, 0)},
	{"bereich": LUEFTUNG, "art": "rohr", "ort": Vector3(-8, ETAGE_HOEHE, -32), "blick": Vector3(0, 0, 1)},
	{"bereich": LUEFTUNG, "art": "gitter", "ort": Vector3(-7, ETAGE_HOEHE, -21)},
	{"bereich": WAFFENKAMMER, "art": "schacht", "ort": Vector3(12, ETAGE_HOEHE, -26), "blick": Vector3(-1, 0, 0)},
	{"bereich": WAFFENKAMMER, "art": "rohr", "ort": Vector3(8, ETAGE_HOEHE, -32), "blick": Vector3(0, 0, 1)},
	# Chefetage (y = 2 · ETAGE_HOEHE)
	{"bereich": EMPFANG, "art": "schacht", "ort": Vector3(-7, CHEF_Y, 3), "blick": Vector3(1, 0, 0)},
	{"bereich": EMPFANG, "art": "rohr", "ort": Vector3(5, CHEF_Y, 21), "blick": Vector3(0, 0, -1)},
	{"bereich": EMPFANG, "art": "gitter", "ort": Vector3(4.6, CHEF_Y, 14.5)},
	{"bereich": KONFERENZ, "art": "schacht", "ort": Vector3(-27, CHEF_Y, 8.5), "blick": Vector3(1, 0, 0)},
	{"bereich": KONFERENZ, "art": "rohr", "ort": Vector3(-14, CHEF_Y, 2), "blick": Vector3(0, 0, 1)},
	{"bereich": SALON, "art": "schacht", "ort": Vector3(20, CHEF_Y, 2), "blick": Vector3(0, 0, 1)},
	{"bereich": SALON, "art": "rohr", "ort": Vector3(24.5, CHEF_Y, 15), "blick": Vector3(0, 0, -1)},
	{"bereich": BIBLIOTHEK, "art": "schacht", "ort": Vector3(-27, CHEF_Y, 24), "blick": Vector3(1, 0, 0)},
	{"bereich": BIBLIOTHEK, "art": "rohr", "ort": Vector3(-14, CHEF_Y, 31), "blick": Vector3(0, 0, -1)},
	{"bereich": SPEISESAAL, "art": "schacht", "ort": Vector3(27, CHEF_Y, 24), "blick": Vector3(-1, 0, 0)},
	{"bereich": SPEISESAAL, "art": "rohr", "ort": Vector3(13.5, CHEF_Y, 17), "blick": Vector3(0, 0, 1)},
	{"bereich": DIREKTION, "art": "schacht", "ort": Vector3(9, CHEF_Y, 29.5), "blick": Vector3(-1, 0, 0)},
	{"bereich": DIREKTION, "art": "gitter", "ort": Vector3(-6.5, CHEF_Y, 37.5)},
	{"bereich": GEMAECHER, "art": "schacht", "ort": Vector3(17, CHEF_Y, 44), "blick": Vector3(0, 0, -1)},
	{"bereich": GEMAECHER, "art": "rohr", "ort": Vector3(26, CHEF_Y, 42), "blick": Vector3(-1, 0, 0)},
	{"bereich": PRIVATLABOR, "art": "schacht", "ort": Vector3(-8, CHEF_Y, 47), "blick": Vector3(1, 0, 0)},
	{"bereich": PRIVATLABOR, "art": "rohr", "ort": Vector3(8, CHEF_Y, 51), "blick": Vector3(-1, 0, 0)},
]


static var START: Vector3 = strecken(START_ROH)
static var SCHACHT: Vector3 = strecken(SCHACHT_ROH)
static var RAEUME: Array[Dictionary] = _raeume()
static var EINSTIEGE: Array[Dictionary] = _einstiege()
static var PLAETZE: Dictionary = _plaetze()
## Nachbarn je Bereich und Schritte zwischen je zwei Bereichen (nachbarn(), abstand()); für den Raumschlaf
static var NACHBARN: Dictionary = _nachbarn()
static var _ABSTAENDE: Dictionary = _abstaende()


## Punkt aus dem Rohmaß in Spielkoordinaten: x und z wachsen um SKALA, y bleibt. Liegt eine Koordinate nah an einer
## Wandlinie, behält sie ihren Abstand zu dieser Wand (Lampen, Schilder, Tafeln bleiben an der Wand).
## etage: an den Wänden welcher Etage sich der Ort ausrichtet (0 = unten, 1 = oben; die Chefetage streckt nur).
static func strecken(v: Vector3, etage := 0) -> Vector3:
	return Vector3(_strecke(v.x, true, etage), v.y, _strecke(v.z, false, etage))


## Etage zu einer Höhe: Eine Etage beginnt knapp unter ihrem Boden (auch im Schacht dicht darunter).
static func etage_von(y: float) -> int:
	return clampi(int(floor((y + 2.0) / ETAGE_HOEHE)), 0, ETAGEN - 1)


## Etage, auf der ein Bereich liegt (nach seinem ersten Raum).
static func etage_des_bereichs(bereich: int) -> int:
	for raum in RAEUME_ROH:
		if raum.bereich == bereich:
			return int(raum.get("etage", 0))
	return 0


static func _strecke(c: float, ist_x: bool, etage := 0) -> float:
	var beste := INF
	var linie := 0.0
	for raum in RAEUME_ROH:
		if int(raum.get("etage", 0)) != etage or not raum.get("linien", true):
			continue
		var r: Rect2 = raum.rechteck
		for e in ([r.position.x, r.end.x] if ist_x else [r.position.y, r.end.y]):
			var d := absf(c - float(e))
			if d < beste:
				beste = d
				linie = e
	if beste <= AN_DER_WAND:
		return linie * SKALA + (c - linie)
	return c * SKALA


static func _raeume() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for roh in RAEUME_ROH:
		var raum: Dictionary = roh.duplicate()
		var r: Rect2 = roh.rechteck
		raum.rechteck = Rect2(r.position * SKALA, r.size * SKALA)
		raum.etage = int(roh.get("etage", 0))
		raum.y = raum.etage * ETAGE_HOEHE
		if roh.has("deckenloch"):
			var m := _loch_mitte(roh.deckenloch)
			raum.deckenloch = Rect2(m - Vector2.ONE * SCHACHT_GROESSE / 2.0, Vector2.ONE * SCHACHT_GROESSE)
		if roh.has("bodenloch"):
			var m := _loch_mitte(roh.bodenloch)
			raum.bodenloch = Rect2(m - Vector2.ONE * BODENLOCH_GROESSE / 2.0, Vector2.ONE * BODENLOCH_GROESSE)
		liste.append(raum)
	return liste


## Mitte eines Lochs für den Förderschacht: genau dort, wo der Schacht steht (SCHACHT, an der unteren Etage ausgerichtet).
static func _loch_mitte(roh: Vector2) -> Vector2:
	var m := strecken(Vector3(roh.x, 0, roh.y))
	return Vector2(m.x, m.z)


static func _einstiege() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for roh in EINSTIEGE_ROH:
		var e: Dictionary = roh.duplicate()
		e.ort = strecken(roh.ort, etage_von(roh.ort.y))
		liste.append(e)
	return liste


static func _plaetze() -> Dictionary:
	var plaetze := {}
	for name in PLAETZE_ROH:
		var p: Dictionary = PLAETZE_ROH[name].duplicate()
		p.ort = strecken(p.ort)
		plaetze[name] = p
	return plaetze


## Die vier Seiten eines Raums: Linie, Verlauf und Außennormale.
## Rückgabe je Seite: {seite, fest (x oder z der Linie), von, bis, normale}
static func seiten(r: Rect2) -> Array[Dictionary]:
	return [
		{"seite": "n", "fest": r.position.y, "von": r.position.x, "bis": r.end.x, "normale": Vector3(0, 0, -1)},
		{"seite": "s", "fest": r.end.y, "von": r.position.x, "bis": r.end.x, "normale": Vector3(0, 0, 1)},
		{"seite": "w", "fest": r.position.x, "von": r.position.y, "bis": r.end.y, "normale": Vector3(-1, 0, 0)},
		{"seite": "o", "fest": r.end.x, "von": r.position.y, "bis": r.end.y, "normale": Vector3(1, 0, 0)},
	]


const GEGENUEBER := {"n": "s", "s": "n", "w": "o", "o": "w"}


## Durchgänge auf einer Seite von Raum i: Stellen, an denen ein Nachbarraum direkt anliegt.
## Rückgabe: [{von, bis, hoehe, nachbar (Index)}], nach „von“ sortiert.
static func durchgaenge(i: int, seite: Dictionary) -> Array[Dictionary]:
	var ergebnis: Array[Dictionary] = []
	var raum: Dictionary = RAEUME[i]
	for j in RAEUME.size():
		if j == i:
			continue
		var anderer: Dictionary = RAEUME[j]
		if anderer.etage != raum.etage:
			continue
		for s in seiten(anderer.rechteck):
			if s.seite != GEGENUEBER[seite.seite] or absf(s.fest - seite.fest) > 0.01:
				continue
			var von := maxf(seite.von, s.von)
			var bis := minf(seite.bis, s.bis)
			if bis - von > 0.1:
				ergebnis.append({"von": von, "bis": bis, "hoehe": minf(raum.hoehe, anderer.hoehe), "nachbar": j})
	ergebnis.sort_custom(func(a, b): return a.von < b.von)
	return ergebnis


## Punkt auf einer Seite (Verlaufswert t, Höhe y) in Weltkoordinaten.
static func punkt(seite: Dictionary, t: float, y := 0.0) -> Vector3:
	if seite.seite in ["n", "s"]:
		return Vector3(t, y, seite.fest)
	return Vector3(seite.fest, y, t)


## Wo das Schott zwischen zwei Bereichen sitzt: Mitte des Durchgangs auf der Linie, Breite, Höhe,
## Normale (zeigt aus dem Raum, in dessen Wand das Schott steckt, heraus) und welche Räume es trennt.
static func schott_lage(von: int, nach: int) -> Dictionary:
	for i in RAEUME.size():
		var raum: Dictionary = RAEUME[i]
		if raum.bereich != von and raum.bereich != nach:
			continue
		for seite in seiten(raum.rechteck):
			for d in durchgaenge(i, seite):
				var nachbar: Dictionary = RAEUME[d.nachbar]
				var paar := [raum.bereich, nachbar.bereich]
				if not (von in paar and nach in paar) or raum.bereich == nachbar.bereich:
					continue
				# Das Schott steckt in der Wand des Raums, der kein Gang ist.
				if raum.get("gang", false):
					continue
				var mitte: Vector3 = punkt(seite, (d.von + d.bis) / 2.0, raum.y) + seite.normale * (WAND / 2.0)
				return {"mitte": mitte, "breite": d.bis - d.von, "hoehe": d.hoehe, "normale": seite.normale,
					"raum": i, "gang": d.nachbar}
	return {}


static func bereich_von(ort: Vector3) -> int:
	var etage := etage_von(ort.y)
	for raum in RAEUME:
		var r: Rect2 = raum.rechteck
		if raum.etage == etage and r.grow(0.05).has_point(Vector2(ort.x, ort.z)):
			return raum.bereich
	return -1


## Bereich am Ort; außerhalb aller Räume (in einer Wand, im Schacht zwischen zwei Böden) der Bereich des nächsten Raums
## derselben Etage (bis zu weit Meter entfernt), sonst -1.
static func bereich_nahe(ort: Vector3, weit := 3.0) -> int:
	var b := bereich_von(ort)
	if b >= 0:
		return b
	var etage := etage_von(ort.y)
	var beste := weit
	for raum in RAEUME:
		if raum.etage != etage:
			continue
		var r: Rect2 = raum.rechteck
		var p := Vector2(clampf(ort.x, r.position.x, r.end.x), clampf(ort.z, r.position.y, r.end.y))
		var d := p.distance_to(Vector2(ort.x, ort.z))
		if d < beste:
			beste = d
			b = raum.bereich
	return b


## Schritte von Bereich a nach Bereich b: 0 = derselbe, 1 = Nachbar (Schott, offener Durchgang oder eine Fahrt mit dem
## Förderkorb), 2 = ein Bereich dazwischen … Geschlossene Schotte zählen mit, man kann sie ja öffnen.
static func abstand(a: int, b: int) -> int:
	return int((_ABSTAENDE[a] as Dictionary).get(b, 99))


## Bereiche, die sich irgendwo berühren (dort ist ein Schott oder ein offener Durchgang), dazu die Halte des Förderkorbs
## übereinander. Bereich → Array[int], aufsteigend.
static func _nachbarn() -> Dictionary:
	var paare := {}
	for b in NAMEN.size():
		paare[b] = {}
	for i in RAEUME.size():
		for seite in seiten(RAEUME[i].rechteck):
			for d in durchgaenge(i, seite):
				var a: int = RAEUME[i].bereich
				var n: int = RAEUME[d.nachbar].bereich
				if a != n:
					paare[a][n] = true
					paare[n][a] = true
	for k in KORB_HALTE.size() - 1:
		paare[KORB_HALTE[k]][KORB_HALTE[k + 1]] = true
		paare[KORB_HALTE[k + 1]][KORB_HALTE[k]] = true
	var ergebnis := {}
	for b: int in paare:
		var liste: Array[int] = []
		liste.assign(paare[b].keys())
		liste.sort()
		ergebnis[b] = liste
	return ergebnis


## Öffnungen zwischen zwei Bereichen, durch die man vom einen in den anderen sieht: jeder Durchgang (das Stück Wand,
## an dem sich zwei Räume berühren, samt Wanddicke) und der Schacht zwischen zwei Halten des Förderkorbs.
## Rückgabe: [{a, b (Bereiche), kasten (AABB in Weltkoordinaten)}]
static func durchblicke() -> Array[Dictionary]:
	var liste: Array[Dictionary] = []
	for i in RAEUME.size():
		var raum: Dictionary = RAEUME[i]
		for seite in seiten(raum.rechteck):
			for d in durchgaenge(i, seite):
				var nachbar: Dictionary = RAEUME[d.nachbar]
				if raum.bereich == nachbar.bereich or d.nachbar < i:   # jedes Paar von Räumen nur einmal
					continue
				var kasten := AABB(punkt(seite, d.von, raum.y) - seite.normale * WAND, Vector3.ZERO)
				kasten = kasten.expand(punkt(seite, d.bis, raum.y + d.hoehe) + seite.normale * WAND)
				liste.append({"a": raum.bereich, "b": nachbar.bereich, "kasten": kasten})
	for k in KORB_HALTE.size() - 1:
		for raum in RAEUME:
			if raum.bereich != KORB_HALTE[k] or not raum.has("deckenloch"):
				continue
			var loch: Rect2 = raum.deckenloch
			var unten: float = raum.y + raum.hoehe - 0.5
			var oben: float = (raum.etage + 1) * ETAGE_HOEHE + 0.5
			liste.append({"a": KORB_HALTE[k], "b": KORB_HALTE[k + 1],
				"kasten": AABB(Vector3(loch.position.x, unten, loch.position.y), Vector3(loch.size.x, oben - unten, loch.size.y))})
	return liste


## Breitensuche von jedem Bereich aus: Bereich → {Bereich → Schritte}
static func _abstaende() -> Dictionary:
	var alle := {}
	for start in NAMEN.size():
		var schritte := {start: 0}
		var reihe: Array[int] = [start]
		while not reihe.is_empty():
			var b: int = reihe.pop_front()
			for n: int in NACHBARN[b]:
				if not schritte.has(n):
					schritte[n] = schritte[b] + 1
					reihe.append(n)
		alle[start] = schritte
	return alle


## Raum mit diesem Namen (leer, wenn es ihn nicht gibt).
static func raum(name: String) -> Dictionary:
	for r in RAEUME:
		if r.name == name:
			return r
	return {}


## Punkt auf der Wand hinter ort (entgegen blick) im Raum, der ort enthält; für Dinge, die an der Wand stehen (Werkbank).
static func wand_hinter(ort: Vector3, blick: Vector3) -> Vector3:
	var etage := etage_von(ort.y)
	for raum: Dictionary in RAEUME:
		var r: Rect2 = raum.rechteck
		if raum.get("gang", false) or raum.etage != etage or not r.has_point(Vector2(ort.x, ort.z)):
			continue
		var y: float = raum.y
		if blick.x > 0.5:
			return Vector3(r.position.x, y, ort.z)
		if blick.x < -0.5:
			return Vector3(r.end.x, y, ort.z)
		if blick.z > 0.5:
			return Vector3(ort.x, y, r.position.y)
		return Vector3(ort.x, y, r.end.y)
	return ort
