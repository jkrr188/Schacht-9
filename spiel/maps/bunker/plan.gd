class_name BunkerPlan
extends RefCounted
## Grundriss des Forschungsbunkers: Bereiche aus Räumen und Gängen auf drei Etagen, Schotte zwischen den Bereichen und
## die Einstiege, aus denen Zombies kriechen. Meter, Boden der unteren Etage auf y = 0, Norden ist -z.
##
## Untere Etage („Ebene -3“, die Kristallgrube): ein Ring aus Stationen um den Kristallkrater, verbunden durch
## Felsstollen, durch die alle die Grubenbahn fährt (GLEIS_ROH). Im Krater schraubt sich ein Steg die Wand hinab bis zur
## Mutterader am Grund, in der Mitte steht die Förderinsel (Seilbahn von Norden und Süden, Hängebrücke zum Steg).
##
##                      [Anzugraum]
##                      [Rüstkammer]
##   [Brecherhalle] ── [Schachthalle] ── [Lokschuppen]     (Schachthalle und Lokschuppen: Bereich EINGANG)
##        |               Balkon               |
##   [Stimmlabor] ─ Stollen ─ ( Krater ) ─ Balkon ─ [Kaue] ─ [Kantine]
##        |                    Balkon              |
##   [Lazarett] ─────── [Kristallreaktor] ─── [Turbinenhalle]
##        |
##   Alter Stollen ── [Fundort]
##
## Wer alle Schotte des Rings öffnet, fährt mit der Bahn einmal im Kreis um den Krater. In den Krater führt zu Fuß nur der
## Stollen vom Stimmlabor (oben auf den Steg), sonst die Seilbahn. Hinter dem Lazarett liegt der Alte Stollen, wo man die
## Kristalle zuerst fand; zwischen Lazarett und Reaktor die Kammer K (Geheimtür mit Zahlenschloss, Ausguck in die Halle).
##
## Mittlere Etage („Ebene -2“, die Zeche, ETAGE_HOEHE über der unteren): die alte Zechenverwaltung über dem Füllort,
## die später zum Bunker ausgebaut wurde. Jeder Raum hat seinen eigenen Stil (maps/bunker/zeche/). Erreichbar mit dem
## Förderkorb; die Zahnradrampe der Grubenbahn von der Brecherhalle herauf mündet in die Wagenhalle (Platz frei gehalten).
##
##   [      Wagenhalle      ]─[Grubenwehr]   [  Werkschutz  ]─[Waffenkammer]
##             |                   |           |          |
##   [Archiv]─Gang─────── [ Lohnhalle ] ─────── Gang      |
##      |    \                  |                  [ Grubenwarte ]   (Bereich LEITSTAND)
##      |     \──────── [  Hängebank  ] ──────────[             ]
##   [Wetterwarte]          (Korb, Gleis)                 |
##   (LUEFTUNG)                                     [Fernmelde] (FUNK)
##
## Das Gleis kommt die Rampe herauf in die Wagenhalle, wendet in einer Kehrschleife und läuft durch die Lohnhalle bis
## neben den Förderkorb (zeche_gleis_punkte). Die Waffenkammer hinter dem Werkschutz geht erst mit drei Sicherungen auf.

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
## welcher Etage liegt, entscheidet die Höhe eines Orts (etage_von). Die Bereiche der Chefetage und die neuen der Zeche
## teilen sich ihre Render-Ebene mit einem Bereich ganz unten (TEILT): Dazwischen liegt mindestens eine Etage und viel
## Weg, kein Licht reicht so weit.

enum { EINGANG, BRECHER, KAUE, STIMMLABOR, TURBINE, REAKTOR, WERKSTATT, HAENGEBANK, LEITSTAND, ARCHIV,
	LAZARETT, STOLLEN, KRATER, FUNK, LUEFTUNG, WAFFENKAMMER,
	EMPFANG, KONFERENZ, SALON, BIBLIOTHEK, SPEISESAAL, DIREKTION, GEMAECHER, PRIVATLABOR,
	LOHNHALLE, WAGENHALLE, WERKSCHUTZ, GRUBENWEHR }

const NAMEN_BUNKER := ["Schachthalle", "Brecherhalle", "Kaue", "Stimmlabor", "Turbinenhalle", "Kristallreaktor", "Rüstkammer",
	"Hängebank", "Grubenwarte", "Markscheiderei", "Lazarett", "Alter Stollen", "Kristallkrater", "Fernmeldezentrale", "Wetterwarte",
	"Waffenkammer", "Empfangshalle", "Konferenzsaal", "Salon", "Bibliothek", "Speisesaal", "Direktion", "Privatgemächer",
	"Privatlabor", "Lohnhalle", "Wagenhalle", "Werkschutz", "Grubenwehr"]
## Bereiche der oberen Etagen und der Bereich der unteren Etage, mit dem sie die Render-Ebene teilen (alle 20 sind
## vergeben). Die Paare liegen waagrecht weit auseinander, damit kein Licht der Grube oben ankommt: Die neuen Bereiche der
## Zeche liegen im Norden, ihre Partner im Süden und Osten der Grube, die Partner der Chefetage wieder woanders. Schachthalle
## (Schachtlicht) und Krater (bis 10 m über dem Boden, Lampen weit oben) teilen nicht.
const TEILT := {EMPFANG: STOLLEN, KONFERENZ: REAKTOR, SALON: LAZARETT, BIBLIOTHEK: TURBINE, SPEISESAAL: STIMMLABOR,
	DIREKTION: KAUE, GEMAECHER: BRECHER, PRIVATLABOR: WERKSTATT,
	LOHNHALLE: KAUE, WAGENHALLE: STOLLEN, WERKSCHUTZ: STIMMLABOR, GRUBENWEHR: TURBINE}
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
## Etagen: 0 = unten (Ebene -3, Kristallgrube), 1 = mittlere Etage (Ebene -2, Zeche), 2 = Chefetage (Ebene -1)
const ETAGEN := 3
const CHEFETAGE := 2
## Loch im Boden der Hängebank: knapp so groß wie der Korb, damit man ohne Spalt aussteigt
const BODENLOCH_GROESSE := 3.1
## Boden der Chefetage
const CHEF_Y := 2 * ETAGE_HOEHE

## Der Kristallkrater: Mitte und Radius im Rohmaß (der Raum „krater“ ist das Quadrat darum). Die Wand ist ein Zylinder;
## an ihr schraubt sich der Steg (STEG_BREITE) vom Podest am Zugang im Westen (Winkel 0, y = 0) über Süden, Osten und
## Norden einmal herum bis auf den Grund (KRATER_TIEFE tiefer). Unter dem Steg steht Fels: Der Grund ist die Scheibe
## innerhalb des Stegs. In der Mitte die Förderinsel (Felsnadel mit Plattform), von dort die Hängebrücke zum Steg bei
## BRUECKE_WINKEL. Dieselben Maße stehen in blender/bunker/grube.py (das Modell des Kraters).
const KRATER_MITTE_ROH := Vector2(0, 29)
const KRATER_RADIUS_ROH := 13.0
const KRATER_TIEFE := 14.0
const STEG_BREITE := 3.2
const STEG_OBEN := 9.0              ## Grad: bis hier (und ab KLIPPE davor) liegt das Podest am Zugang auf y = 0
const STEG_UNTEN := 340.0           ## Grad, nach denen der Steg unten ankommt
const KLIPPE := -9.0                ## hier bricht das Podest zum Grund ab (Winkel laufen von KLIPPE bis KLIPPE + 360)
const INSEL_RADIUS := 4.6
const INSEL_Y := -1.2               ## Plattform der Förderinsel
const BRUECKE_WINKEL := 48.0
## Gleis der Grubenbahn: ein Rechteck mit runden Ecken (Rohmaß, links, oben, Breite, Tiefe), läuft mittig durch alle
## Stollen des Rings. GLEIS_BOGEN = Radius der Ecken.
const GLEIS_ROH := Rect2(-26, 2, 52, 45.5)
const GLEIS_BOGEN_ROH := 4.0
const WERKSTATTGLEIS := 14.4       ## Länge des Abzweigs im Lokschuppen (m): von der Weiche nach Norden bis zum Prellbock
## Zahnradrampe (Rohmaß): Sie steigt von der Nordwand der Brecherhalle (z = -6) unter der Zeche nach Norden und mündet bei
## x = RAMPE_X_ROH in die Südwand der Wagenhalle (z = -28). Über ihrem Weg (x ± 2,5) liegt oben kein Raum. Die Räume
## „rampe“ (unten) und „rampe_oben“ gehören zur Brecherhalle; das Schott sitzt oben in der Wand der Wagenhalle.
const RAMPE_X_ROH := -26.0
const RAMPE_UNTEN_ROH := -6.0
const RAMPE_OBEN_ROH := -28.0
const RAMPE_BREITE_ROH := 4.0
const RAMPE_HOEHE := 4.6            ## lichte Höhe des Rampenstollens über dem Boden
const RAMPE_UEBERGANG := 3.0        ## m: so lang rundet die Rampe unten und oben in die Ebene aus
const ZECHE_GLEIS_OST_ROH := -4.5   ## dieser Strang führt nach Süden durch Lohnhalle und Hängebank
const ZECHE_KEHRE_ROH := -36.0      ## bis hier laufen beide Stränge gerade nach Norden, dann wenden sie
const ZECHE_PRELLBOCK_ROH := 10.6   ## Gleisende in der Hängebank, westlich neben dem Förderkorb

## Freie Plätze für das, was in späteren Schritten dazukommt: ort auf dem Boden, blick zeigt zum Spieler hin.
## Die Werkstatt hält sie frei (Sockel mit Anschlüssen bzw. Lochwand), dort wird das Gerät aufgestellt.
const PLAETZE_ROH := {
	"upgrade_maschine": {"ort": Vector3(0, 0, -9.5), "blick": Vector3(0, 0, 1)},
	"werkbank": {"ort": Vector3(-10.3, 0, -9.0), "blick": Vector3(1, 0, 0)},
}

## rechteck = (x, z, Breite, Tiefe). Gänge haben gang = true (keine Eckverlängerung der Wände).
## deckenloch: Mitte (x, z) eines quadratischen Lochs der Größe SCHACHT_GROESSE (wird nicht gestreckt).
## bodenloch: dasselbe im Boden (Größe BODENLOCH_GROESSE). etage = 1: Raum der oberen Etage, 2: Chefetage.
## edel: Raum der Chefetage (Holzbalken statt Stahlträgern). boden: nass, werk, fliesen, marmor, parkett, teppich, labor,
## ziegel, klinker, fels, terrazzo, linoleum, dielen, riffel. fels: roher Stollen ohne Betonwände (Bunker._fels). kaverne: der runde Krater (eigener Bau in
## kristallgrube/krater.gd). boden_y: Boden so weit über (unter) dem Boden der Etage. schalltot: Raum ohne Hall (Klangregie).
const RAEUME_ROH := [
	# Füllort: Schachthalle mit Förderkorb, Balkon zum Krater (Seilbahn Nord), östlich der Lokschuppen
	{"name": "eingang", "bereich": EINGANG, "rechteck": Rect2(-10, 0, 20, 12), "hoehe": 8.0, "boden": "ziegel",
		"deckenloch": Vector2(SCHACHT_ROH.x, SCHACHT_ROH.z)},
	{"name": "balkon", "bereich": EINGANG, "rechteck": Rect2(-2, 12, 4, 4), "hoehe": 3.8, "boden": "fels", "gang": true, "fels": true, "linien": false},
	{"name": "stollen_ost", "bereich": EINGANG, "rechteck": Rect2(10, 0.25, 4, 3.5), "hoehe": 3.8, "boden": "fels", "gang": true, "fels": true, "linien": false},
	{"name": "lokschuppen", "bereich": EINGANG, "rechteck": Rect2(14, -6, 18, 18), "hoehe": 7.0, "boden": "werk", "linien": false},
	# Rüstkammer nördlich der Schachthalle, dahinter (durch die Dekon-Schleuse) der Anzugraum
	{"name": "gang_ruestkammer", "bereich": WERKSTATT, "rechteck": Rect2(-1.5, -3, 3, 3), "hoehe": 3.6, "boden": "stahl", "gang": true, "linien": false},
	{"name": "ruestkammer", "bereich": WERKSTATT, "rechteck": Rect2(-11, -15, 22, 12), "hoehe": 6.0, "boden": "stahl", "linien": false},
	{"name": "gang_anzugraum", "bereich": WERKSTATT, "rechteck": Rect2(-1.5, -17, 3, 2), "hoehe": 3.2, "boden": "labor", "gang": true, "linien": false},
	{"name": "anzugraum", "bereich": WERKSTATT, "rechteck": Rect2(-8, -28, 16, 11), "hoehe": 7.0, "boden": "labor", "linien": false},
	# Westseite des Rings: Brecherhalle, Stimmlabor, Lazarett (die Stollen dazwischen sind roher Fels, darin das Gleis)
	{"name": "stollen_west", "bereich": BRECHER, "rechteck": Rect2(-14, 0.25, 4, 3.5), "hoehe": 3.8, "boden": "fels", "gang": true, "fels": true, "linien": false},
	{"name": "brecherhalle", "bereich": BRECHER, "rechteck": Rect2(-32, -6, 18, 18), "hoehe": 10.0, "boden": "werk", "linien": false},
	# Zahnradrampe hinauf zur Zeche (kristallgrube/rampe.gd baut sie, schräg): unten ein Raum der Etage 0, oben rampe_oben
	{"name": "rampe", "bereich": BRECHER, "rechteck": Rect2(RAMPE_X_ROH - RAMPE_BREITE_ROH / 2.0, RAMPE_OBEN_ROH, RAMPE_BREITE_ROH, RAMPE_UNTEN_ROH - RAMPE_OBEN_ROH),
		"hoehe": RAMPE_HOEHE, "boden": "fels", "gang": true, "rampe": true, "linien": false},
	{"name": "stollen_stimmlabor", "bereich": STIMMLABOR, "rechteck": Rect2(-27.75, 12, 3.5, 5), "hoehe": 3.8, "boden": "fels", "gang": true, "fels": true, "linien": false},
	{"name": "stimmlabor", "bereich": STIMMLABOR, "rechteck": Rect2(-42, 17, 18, 14), "hoehe": 6.0, "boden": "labor", "linien": false, "schalltot": true},
	{"name": "stollen_lazarett", "bereich": LAZARETT, "rechteck": Rect2(-27.75, 31, 3.5, 5), "hoehe": 3.8, "boden": "fels", "gang": true, "fels": true, "linien": false},
	{"name": "lazarett", "bereich": LAZARETT, "rechteck": Rect2(-40, 36, 18, 14), "hoehe": 4.5, "boden": "fliesen", "linien": false},
	# Südseite: Kristallreaktor mit Balkon zum Krater (Seilbahn Süd), daneben die Kammer K
	{"name": "stollen_sw", "bereich": REAKTOR, "rechteck": Rect2(-22, 45.75, 11, 3.5), "hoehe": 3.8, "boden": "fels", "gang": true, "fels": true, "linien": false},
	{"name": "reaktor", "bereich": REAKTOR, "rechteck": Rect2(-11, 45, 22, 18), "hoehe": 12.0, "boden": "werk", "linien": false},
	{"name": "balkon_sued", "bereich": REAKTOR, "rechteck": Rect2(-2, 42, 4, 3), "hoehe": 3.8, "boden": "fels", "gang": true, "fels": true, "linien": false},
	# Geheimkammer südlich des Stollens zum Lazarett (Zahlenschloss): Der Stichgang liegt hinter einer Felsplatte, die
	# Kammer offen an der Westwand der Reaktorhalle (Ausguck). Kein Schott, die Tür ist die Wand.
	{"name": "gang_geheim", "bereich": REAKTOR, "rechteck": Rect2(-17, 49.25, 3, 1.75), "hoehe": 2.8, "boden": "nass", "gang": true, "linien": false},
	{"name": "geheimkammer", "bereich": REAKTOR, "rechteck": Rect2(-19, 51, 8, 8), "hoehe": 6.0, "boden": "werk", "linien": false},
	# Ostseite: Turbinenhalle, Kaue mit Kantine, Aussichtsstollen zum Krater
	{"name": "stollen_so", "bereich": TURBINE, "rechteck": Rect2(11, 45.75, 13, 3.5), "hoehe": 3.8, "boden": "fels", "gang": true, "fels": true, "linien": false},
	{"name": "turbinenhalle", "bereich": TURBINE, "rechteck": Rect2(24, 36, 18, 16), "hoehe": 9.0, "boden": "klinker", "linien": false},
	{"name": "stollen_kaue", "bereich": TURBINE, "rechteck": Rect2(24.25, 31, 3.5, 5), "hoehe": 3.8, "boden": "fels", "gang": true, "fels": true, "linien": false},
	{"name": "kaue", "bereich": KAUE, "rechteck": Rect2(24, 17, 18, 14), "hoehe": 8.0, "boden": "kachel", "linien": false},
	{"name": "stollen_nord", "bereich": KAUE, "rechteck": Rect2(24.25, 12, 3.5, 5), "hoehe": 3.8, "boden": "fels", "gang": true, "fels": true, "linien": false},
	{"name": "balkon_ost", "bereich": KAUE, "rechteck": Rect2(13, 27.5, 11, 3), "hoehe": 3.6, "boden": "fels", "gang": true, "fels": true, "linien": false},
	{"name": "gang_kantine", "bereich": KAUE, "rechteck": Rect2(42, 22.5, 2, 3), "hoehe": 3.2, "boden": "kachel", "gang": true, "linien": false},
	{"name": "kantine", "bereich": KAUE, "rechteck": Rect2(44, 18, 12, 11), "hoehe": 4.2, "boden": "kachel", "linien": false},
	# Der Krater: runde Kaverne (KRATER_*), Boden KRATER_TIEFE unter der Etage, Kuppel bis unter die obere Etage
	{"name": "stollen_krater", "bereich": KRATER, "rechteck": Rect2(-24, 27.5, 11, 3), "hoehe": 3.6, "boden": "fels", "gang": true, "fels": true, "linien": false},
	{"name": "krater", "bereich": KRATER, "rechteck": Rect2(-13, 16, 26, 26), "hoehe": 24.0, "boden": "fels", "boden_y": -14.0, "kaverne": true, "linien": false},
	# Alter Stollen hinter dem Lazarett: verlassener Abbau, am Ende der Fundort der ersten Kristalle
	{"name": "stollen_alt_1", "bereich": STOLLEN, "rechteck": Rect2(-48, 41.5, 8, 3), "hoehe": 3.2, "boden": "fels", "gang": true, "fels": true, "linien": false},
	{"name": "stollen_alt_2", "bereich": STOLLEN, "rechteck": Rect2(-51, 35, 3, 9.5), "hoehe": 3.2, "boden": "fels", "gang": true, "fels": true, "linien": false},
	{"name": "fundort", "bereich": STOLLEN, "rechteck": Rect2(-58, 25, 14, 10), "hoehe": 5.0, "boden": "fels", "fels": true, "linien": false},
	# mittlere Etage, die Zeche (maps/bunker/zeche/): Hängebank um den Schacht, nördlich die Lohnhalle, dahinter Wagenhalle
	# und Grubenwehr; im Westen Markscheiderei/Archiv und die Wetterwarte, im Osten Grubenwarte, Fernmelde, Werkschutz
	# und Waffenkammer. Das Gleis läuft von der Wagenhalle durch gang_wagen, Lohnhalle und gang_umlauf in die Hängebank.
	{"name": "haengebank", "bereich": HAENGEBANK, "etage": 1, "rechteck": Rect2(-10, -2, 20, 15), "hoehe": 9.0, "boden": "riffel",
		"deckenloch": Vector2(SCHACHT_ROH.x, SCHACHT_ROH.z), "bodenloch": Vector2(SCHACHT_ROH.x, SCHACHT_ROH.z)},
	{"name": "gang_umlauf", "bereich": HAENGEBANK, "etage": 1, "rechteck": Rect2(-8, -6, 10, 4), "hoehe": 7.5, "boden": "riffel", "gang": true, "linien": false},
	{"name": "lohnhalle", "bereich": LOHNHALLE, "etage": 1, "rechteck": Rect2(-10, -26, 20, 20), "hoehe": 8.0, "boden": "terrazzo"},
	{"name": "gang_wagen", "bereich": LOHNHALLE, "etage": 1, "rechteck": Rect2(-6.5, -28, 4, 2), "hoehe": 4.6, "boden": "ziegel", "gang": true, "linien": false},
	{"name": "wagenhalle", "bereich": WAGENHALLE, "etage": 1, "rechteck": Rect2(-32, -44, 30, 16), "hoehe": 9.0, "boden": "ziegel"},
	{"name": "rampe_oben", "bereich": BRECHER, "etage": 1, "rechteck": Rect2(RAMPE_X_ROH - RAMPE_BREITE_ROH / 2.0, RAMPE_OBEN_ROH, RAMPE_BREITE_ROH, 6),
		"hoehe": RAMPE_HOEHE, "boden": "fels", "gang": true, "rampe": true, "linien": false},
	{"name": "gang_wehr_wagen", "bereich": GRUBENWEHR, "etage": 1, "rechteck": Rect2(-2, -42, 1, 3), "hoehe": 3.4, "boden": "fliesen", "gang": true, "linien": false},
	{"name": "grubenwehr", "bereich": GRUBENWEHR, "etage": 1, "rechteck": Rect2(-1, -44, 12, 14), "hoehe": 5.0, "boden": "fliesen"},
	{"name": "gang_grubenwehr", "bereich": GRUBENWEHR, "etage": 1, "rechteck": Rect2(4, -30, 3, 4), "hoehe": 3.4, "boden": "fliesen", "gang": true, "linien": false},
	{"name": "archiv", "bereich": ARCHIV, "etage": 1, "rechteck": Rect2(-26, -4, 14, 16), "hoehe": 4.6, "boden": "linoleum"},
	{"name": "gang_archiv", "bereich": ARCHIV, "etage": 1, "rechteck": Rect2(-12, 4, 2, 3), "hoehe": 3.4, "boden": "linoleum", "gang": true, "linien": false},
	{"name": "gang_archiv_nord", "bereich": ARCHIV, "etage": 1, "rechteck": Rect2(-16, -10, 3, 6), "hoehe": 3.4, "boden": "linoleum", "gang": true, "linien": false},
	{"name": "gang_archiv_ost", "bereich": ARCHIV, "etage": 1, "rechteck": Rect2(-13, -10, 3, 3), "hoehe": 3.4, "boden": "linoleum", "gang": true, "linien": false},
	{"name": "gang_lueftung", "bereich": LUEFTUNG, "etage": 1, "rechteck": Rect2(-20, 12, 3, 2), "hoehe": 3.4, "boden": "riffel", "gang": true, "linien": false},
	{"name": "lueftung", "bereich": LUEFTUNG, "etage": 1, "rechteck": Rect2(-28, 14, 18, 14), "hoehe": 10.0, "boden": "riffel"},
	{"name": "gang_leitstand", "bereich": LEITSTAND, "etage": 1, "rechteck": Rect2(10, 2, 2, 3), "hoehe": 3.6, "boden": "linoleum", "gang": true, "linien": false},
	{"name": "leitstand", "bereich": LEITSTAND, "etage": 1, "rechteck": Rect2(12, -14, 20, 22), "hoehe": 6.0, "boden": "linoleum"},
	{"name": "gang_warte_nord", "bereich": LEITSTAND, "etage": 1, "rechteck": Rect2(10, -12, 2, 3), "hoehe": 3.6, "boden": "linoleum", "gang": true, "linien": false},
	{"name": "gang_funk", "bereich": FUNK, "etage": 1, "rechteck": Rect2(18, 8, 3, 2), "hoehe": 3.4, "boden": "dielen", "gang": true, "linien": false},
	{"name": "funkzentrale", "bereich": FUNK, "etage": 1, "rechteck": Rect2(12, 10, 16, 12), "hoehe": 4.6, "boden": "dielen"},
	{"name": "gang_werkschutz", "bereich": WERKSCHUTZ, "etage": 1, "rechteck": Rect2(10, -24, 2, 3), "hoehe": 3.6, "boden": "werk", "gang": true, "linien": false},
	{"name": "werkschutz", "bereich": WERKSCHUTZ, "etage": 1, "rechteck": Rect2(12, -34, 18, 18), "hoehe": 4.6, "boden": "werk"},
	{"name": "gang_werkschutz_sued", "bereich": WERKSCHUTZ, "etage": 1, "rechteck": Rect2(24, -16, 3, 2), "hoehe": 3.6, "boden": "werk", "gang": true, "linien": false},
	{"name": "gang_waffenkammer", "bereich": WAFFENKAMMER, "etage": 1, "rechteck": Rect2(30, -30, 2, 3), "hoehe": 3.6, "boden": "werk", "gang": true, "linien": false},
	{"name": "waffenkammer", "bereich": WAFFENKAMMER, "etage": 1, "rechteck": Rect2(32, -34, 12, 12), "hoehe": 4.4, "boden": "werk"},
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
	# Nebenräume mit eigener Schleuse. Der Markt (Tiefe Börse im alten Wetterschacht, markt/boersenbau.gd) liegt südlich
	# über der Hängebank zwischen Wetterwarte und Fernmeldezentrale (hinter dem Wetterkanal, Werk.KANAL) und ist nur mit
	# dem Lastenaufzug erreichbar.
	{"name": "zugang_eis", "bereich": KAUE, "etage": 0, "rechteck": Rect2(56, 27, 2, 2), "hoehe": 2.8, "boden": "fliesen", "linien": false, "kammer": "eis", "gang": true},
	{"name": "eis", "bereich": KAUE, "etage": 0, "rechteck": Rect2(58, 24, 6, 6), "hoehe": 4.0, "boden": "fliesen", "linien": false, "kammer": "eis"},
	{"name": "zugang_kapelle", "bereich": STIMMLABOR, "etage": 0, "rechteck": Rect2(-38, 15, 2, 2), "hoehe": 2.8, "boden": "fels", "linien": false, "kammer": "kapelle", "gang": true},
	{"name": "kapelle", "bereich": STIMMLABOR, "etage": 0, "rechteck": Rect2(-40, 9, 6, 6), "hoehe": 4.0, "boden": "fels", "linien": false, "kammer": "kapelle"},
	{"name": "zugang_null", "bereich": EINGANG, "etage": 0, "rechteck": Rect2(32, 7, 2, 2), "hoehe": 2.8, "boden": "werk", "linien": false, "kammer": "null", "gang": true},
	{"name": "null", "bereich": EINGANG, "etage": 0, "rechteck": Rect2(34, 5, 6, 6), "hoehe": 4.0, "boden": "werk", "linien": false, "kammer": "null"},
	{"name": "zugang_echo", "bereich": FUNK, "etage": 1, "rechteck": Rect2(28, 15, 2, 2), "hoehe": 2.8, "boden": "dielen", "linien": false, "kammer": "echo", "gang": true},
	{"name": "echo", "bereich": FUNK, "etage": 1, "rechteck": Rect2(30, 13, 6, 6), "hoehe": 4.0, "boden": "dielen", "linien": false, "kammer": "echo"},
	{"name": "zugang_exo", "bereich": WERKSCHUTZ, "etage": 1, "rechteck": Rect2(24, -36, 2, 2), "hoehe": 2.8, "boden": "stahl", "linien": false, "kammer": "exo", "gang": true},
	{"name": "exo", "bereich": WERKSCHUTZ, "etage": 1, "rechteck": Rect2(22, -42, 6, 6), "hoehe": 4.0, "boden": "stahl", "linien": false, "kammer": "exo"},
	{"name": "zugang_gold", "bereich": SALON, "etage": 2, "rechteck": Rect2(38, 7.5, 2, 2), "hoehe": 2.8, "boden": "marmor", "linien": false, "kammer": "gold", "gang": true},
	{"name": "gold", "bereich": SALON, "etage": 2, "rechteck": Rect2(40, 5.5, 6, 6), "hoehe": 4.0, "boden": "marmor", "linien": false, "kammer": "gold"},
	{"name": "markt", "bereich": HAENGEBANK, "etage": 1, "rechteck": Rect2(-9, 18.6, 18, 14), "boden_y": 3.2, "hoehe": 7.6, "boden": "ziegel", "linien": false, "kammer": "markt"},
	# Bajos Spielsaal im alten Lohntresor (markt/spielsaal/): hinter der Tresortür in der Westwand der Halle, südlich der
	# Wetterwarte. Der Tresorgang berührt Halle und Saal, sonst nichts: So entstehen genau diese zwei Durchgänge.
	{"name": "tresorgang", "bereich": HAENGEBANK, "etage": 1, "rechteck": Rect2(-10.5, 29.5, 1.5, 2.2), "boden_y": 3.2, "hoehe": 3.0, "boden": "stahl", "linien": false, "kammer": "markt", "gang": true},
	{"name": "spielsaal", "bereich": HAENGEBANK, "etage": 1, "rechteck": Rect2(-22.5, 28.5, 12, 9), "boden_y": 3.2, "hoehe": 4.6, "boden": "kachel", "linien": false, "kammer": "markt"},
]

## Preise steigen mit dem Weg um den Ring: die ersten Stationen neben der Schachthalle sind billig, Alter Stollen, Krater
## und die obere Etage kosten deutlich mehr, die Waffenkammer am meisten (und braucht dazu SICHERUNGEN).
## Die Balkone zum Krater (Schachthalle, Kaue, Reaktor) haben kein Schott: Man sieht hinein, kommt aber nur mit der
## Seilbahn hinüber. Der Krater gilt erst als offen, wenn das Schott im Stimmlabor auf ist.
const SCHOTTE_BUNKER := [
	{"von": EINGANG, "nach": BRECHER, "kosten": 750},
	{"von": EINGANG, "nach": KAUE, "kosten": 750},
	{"von": EINGANG, "nach": WERKSTATT, "kosten": 1000},
	{"von": BRECHER, "nach": STIMMLABOR, "kosten": 1250},
	{"von": KAUE, "nach": TURBINE, "kosten": 1250},
	{"von": STIMMLABOR, "nach": LAZARETT, "kosten": 1500},
	{"von": TURBINE, "nach": REAKTOR, "kosten": 1500},
	{"von": LAZARETT, "nach": REAKTOR, "kosten": 1500},
	{"von": LAZARETT, "nach": STOLLEN, "kosten": 2000},
	{"von": STIMMLABOR, "nach": KRATER, "kosten": 2500},
	# Zeche: von der Hängebank aus strahlenförmig, Werkschutz und Waffenkammer am teuersten
	{"von": HAENGEBANK, "nach": LEITSTAND, "kosten": 1750},
	{"von": HAENGEBANK, "nach": LOHNHALLE, "kosten": 1500},
	{"von": HAENGEBANK, "nach": ARCHIV, "kosten": 1750},
	{"von": LOHNHALLE, "nach": ARCHIV, "kosten": 1750},
	{"von": LOHNHALLE, "nach": LEITSTAND, "kosten": 2000},
	{"von": LOHNHALLE, "nach": WAGENHALLE, "kosten": 2250},
	{"von": LOHNHALLE, "nach": GRUBENWEHR, "kosten": 2000},
	{"von": LOHNHALLE, "nach": WERKSCHUTZ, "kosten": 2500},
	{"von": LEITSTAND, "nach": WERKSCHUTZ, "kosten": 2500},
	{"von": LEITSTAND, "nach": FUNK, "kosten": 2250},
	{"von": ARCHIV, "nach": LUEFTUNG, "kosten": 2500},
	{"von": WAGENHALLE, "nach": GRUBENWEHR, "kosten": 2000},
	{"von": WERKSCHUTZ, "nach": WAFFENKAMMER, "kosten": 5000},
	# Zahnradrampe: der zweite Weg zwischen Grube und Zeche (das Schott sitzt oben in der Wagenhalle)
	{"von": BRECHER, "nach": WAGENHALLE, "kosten": 2500},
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

## Sicherungen, die im Alten Stollen, im Krater und in der Fernmeldezentrale (FUNK) liegen; ohne alle drei bleibt die
## Waffenkammer zu.
const SICHERUNGEN := 3

## Förderkorb: was die Instandsetzung kostet (danach fährt er kostenlos zwischen den Etagen)
const FOERDERKORB_KOSTEN := 3000
## Bereiche, in denen der Förderkorb hält, von unten nach oben (der Schacht verbindet je zwei übereinander)
const KORB_BUNKER := [EINGANG, HAENGEBANK, EMPFANG]

## art: schacht = Lüftungsschacht unten in der Wand, rohr = großes Rohr, gitter = Bodengitter, spalt = Riss im Fels.
## ort liegt auf der Wandlinie (bzw. im Boden), blick zeigt in den Raum.
const EINSTIEGE_ROH := [
	{"bereich": EINGANG, "art": "schacht", "ort": Vector3(-10, 0, 10.3), "blick": Vector3(1, 0, 0)},
	{"bereich": EINGANG, "art": "rohr", "ort": Vector3(3.5, 0, 12), "blick": Vector3(0, 0, -1)},
	{"bereich": EINGANG, "art": "gitter", "ort": Vector3(-6, 0, 9)},
	{"bereich": EINGANG, "art": "schacht", "ort": Vector3(32, 0, 7), "blick": Vector3(-1, 0, 0)},
	{"bereich": EINGANG, "art": "gitter", "ort": Vector3(19, 0, -3)},
	{"bereich": WERKSTATT, "art": "schacht", "ort": Vector3(-11, 0, -13.6), "blick": Vector3(1, 0, 0)},
	{"bereich": WERKSTATT, "art": "rohr", "ort": Vector3(8.6, 0, -15), "blick": Vector3(0, 0, 1)},
	{"bereich": WERKSTATT, "art": "gitter", "ort": Vector3(7.4, 0, -4.6)},
	{"bereich": BRECHER, "art": "schacht", "ort": Vector3(-18.5, 0, -6), "blick": Vector3(0, 0, 1)},
	{"bereich": BRECHER, "art": "rohr", "ort": Vector3(-32, 0, 8), "blick": Vector3(1, 0, 0)},
	{"bereich": BRECHER, "art": "gitter", "ort": Vector3(-18, 0, 9)},
	{"bereich": STIMMLABOR, "art": "schacht", "ort": Vector3(-42, 0, 29.3), "blick": Vector3(1, 0, 0)},
	{"bereich": STIMMLABOR, "art": "rohr", "ort": Vector3(-37, 0, 31), "blick": Vector3(0, 0, -1)},
	{"bereich": STIMMLABOR, "art": "gitter", "ort": Vector3(-31, 0, 19.5)},
	{"bereich": LAZARETT, "art": "schacht", "ort": Vector3(-40, 0, 38), "blick": Vector3(1, 0, 0)},
	{"bereich": LAZARETT, "art": "rohr", "ort": Vector3(-31.5, 0, 50), "blick": Vector3(0, 0, -1)},
	{"bereich": LAZARETT, "art": "gitter", "ort": Vector3(-31, 0, 40)},
	{"bereich": REAKTOR, "art": "schacht", "ort": Vector3(-11, 0, 61), "blick": Vector3(1, 0, 0)},
	{"bereich": REAKTOR, "art": "schacht", "ort": Vector3(11, 0, 57), "blick": Vector3(-1, 0, 0)},
	{"bereich": REAKTOR, "art": "rohr", "ort": Vector3(-6, 0, 63), "blick": Vector3(0, 0, -1)},
	{"bereich": REAKTOR, "art": "rohr", "ort": Vector3(6, 0, 63), "blick": Vector3(0, 0, -1)},
	{"bereich": TURBINE, "art": "schacht", "ort": Vector3(42, 0, 46), "blick": Vector3(-1, 0, 0)},
	{"bereich": TURBINE, "art": "rohr", "ort": Vector3(39, 0, 52), "blick": Vector3(0, 0, -1)},
	{"bereich": TURBINE, "art": "gitter", "ort": Vector3(34.3, 0, 38.4)},
	{"bereich": KAUE, "art": "schacht", "ort": Vector3(37, 0, 17), "blick": Vector3(0, 0, 1)},
	{"bereich": KAUE, "art": "rohr", "ort": Vector3(39, 0, 31), "blick": Vector3(0, 0, -1)},
	{"bereich": KAUE, "art": "schacht", "ort": Vector3(56, 0, 24), "blick": Vector3(-1, 0, 0)},
	{"bereich": KAUE, "art": "gitter", "ort": Vector3(49, 0, 24.5)},
	# Alter Stollen und Krater: Felsspalten. Im Krater steht statt ort der Winkel am Steg (krater, Grad ab dem Zugang im
	# Westen über Süden) oder am Grund (grund): Den Ort rechnet _einstiege aus.
	{"bereich": STOLLEN, "art": "spalt", "ort": Vector3(-58, 0, 30), "blick": Vector3(1, 0, 0)},
	{"bereich": STOLLEN, "art": "spalt", "ort": Vector3(-51, 0, 38), "blick": Vector3(1, 0, 0)},
	{"bereich": STOLLEN, "art": "spalt", "ort": Vector3(-46, 0, 41.5), "blick": Vector3(0, 0, 1)},
	{"bereich": KRATER, "art": "spalt", "krater": 28.0},
	{"bereich": KRATER, "art": "spalt", "krater": 128.0},
	{"bereich": KRATER, "art": "spalt", "krater": 222.0},
	{"bereich": KRATER, "art": "spalt", "krater": 318.0},
	{"bereich": KRATER, "art": "spalt", "grund": 75.0},
	{"bereich": KRATER, "art": "spalt", "grund": 205.0},
	# mittlere Etage, die Zeche (y = ETAGE_HOEHE)
	{"bereich": HAENGEBANK, "art": "schacht", "ort": Vector3(-10, ETAGE_HOEHE, 11), "blick": Vector3(1, 0, 0)},
	{"bereich": HAENGEBANK, "art": "rohr", "ort": Vector3(6, ETAGE_HOEHE, 13), "blick": Vector3(0, 0, -1)},
	{"bereich": HAENGEBANK, "art": "gitter", "ort": Vector3(6.5, ETAGE_HOEHE, -0.2)},
	{"bereich": LOHNHALLE, "art": "schacht", "ort": Vector3(1, ETAGE_HOEHE, -26), "blick": Vector3(0, 0, 1)},
	{"bereich": LOHNHALLE, "art": "schacht", "ort": Vector3(-10, ETAGE_HOEHE, -20), "blick": Vector3(1, 0, 0)},
	{"bereich": LOHNHALLE, "art": "gitter", "ort": Vector3(7.5, ETAGE_HOEHE, -8.0)},
	{"bereich": WAGENHALLE, "art": "schacht", "ort": Vector3(-14, ETAGE_HOEHE, -44), "blick": Vector3(0, 0, 1)},
	{"bereich": WAGENHALLE, "art": "rohr", "ort": Vector3(-32, ETAGE_HOEHE, -36), "blick": Vector3(1, 0, 0)},
	{"bereich": WAGENHALLE, "art": "gitter", "ort": Vector3(-12, ETAGE_HOEHE, -36)},
	{"bereich": GRUBENWEHR, "art": "schacht", "ort": Vector3(11, ETAGE_HOEHE, -38), "blick": Vector3(-1, 0, 0)},
	{"bereich": GRUBENWEHR, "art": "rohr", "ort": Vector3(5, ETAGE_HOEHE, -44), "blick": Vector3(0, 0, 1)},
	{"bereich": ARCHIV, "art": "schacht", "ort": Vector3(-26, ETAGE_HOEHE, 6), "blick": Vector3(1, 0, 0)},
	{"bereich": ARCHIV, "art": "rohr", "ort": Vector3(-24, ETAGE_HOEHE, 12), "blick": Vector3(0, 0, -1)},
	{"bereich": LEITSTAND, "art": "schacht", "ort": Vector3(32, ETAGE_HOEHE, -6), "blick": Vector3(-1, 0, 0)},
	{"bereich": LEITSTAND, "art": "schacht", "ort": Vector3(28, ETAGE_HOEHE, 8), "blick": Vector3(0, 0, -1)},
	{"bereich": LEITSTAND, "art": "rohr", "ort": Vector3(16, ETAGE_HOEHE, -14), "blick": Vector3(0, 0, 1)},
	{"bereich": FUNK, "art": "schacht", "ort": Vector3(28, ETAGE_HOEHE, 16), "blick": Vector3(-1, 0, 0)},
	{"bereich": FUNK, "art": "rohr", "ort": Vector3(16, ETAGE_HOEHE, 22), "blick": Vector3(0, 0, -1)},
	{"bereich": LUEFTUNG, "art": "schacht", "ort": Vector3(-28, ETAGE_HOEHE, 20), "blick": Vector3(1, 0, 0)},
	{"bereich": LUEFTUNG, "art": "rohr", "ort": Vector3(-14, ETAGE_HOEHE, 28), "blick": Vector3(0, 0, -1)},
	{"bereich": WERKSCHUTZ, "art": "schacht", "ort": Vector3(20, ETAGE_HOEHE, -34), "blick": Vector3(0, 0, 1)},
	{"bereich": WERKSCHUTZ, "art": "schacht", "ort": Vector3(30, ETAGE_HOEHE, -20), "blick": Vector3(-1, 0, 0)},
	{"bereich": WAFFENKAMMER, "art": "schacht", "ort": Vector3(44, ETAGE_HOEHE, -28), "blick": Vector3(-1, 0, 0)},
	{"bereich": WAFFENKAMMER, "art": "rohr", "ort": Vector3(38, ETAGE_HOEHE, -22), "blick": Vector3(0, 0, -1)},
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


## Welcher Grundriss gilt: der Bunker mit drei Etagen oder die Zechenkolonie (maps/bunker/kolonie/, eine Etage mit
## Bauplätzen). Bunker._ready schaltet um (plan_setzen); alles Folgende wird dann neu ausgerechnet.
static var kolonie := false
## Namen der Bereiche (in der Kolonie heißen die Bereiche der Zeche anders, KoloniePlan.NAMEN)
static var NAMEN: Array = NAMEN_BUNKER
## Schotte zwischen Bereichen: von, nach, kosten
static var SCHOTTE: Array = SCHOTTE_BUNKER
## Bereiche, in denen der Förderkorb hält, von unten nach oben (der Schacht verbindet je zwei übereinander)
static var KORB_HALTE: Array = KORB_BUNKER
static var START: Vector3 = strecken(START_ROH)
static var SCHACHT: Vector3 = strecken(SCHACHT_ROH)
static var RAEUME: Array[Dictionary] = _raeume()
static var EINSTIEGE: Array[Dictionary] = _einstiege()
static var PLAETZE: Dictionary = _plaetze()
## Nachbarn je Bereich und Schritte zwischen je zwei Bereichen (nachbarn(), abstand()); für den Raumschlaf
static var NACHBARN: Dictionary = _nachbarn()
static var _ABSTAENDE: Dictionary = _abstaende()


## Schaltet auf den Grundriss der Kolonie (k = true) oder des Bunkers und rechnet Räume, Einstiege, Nachbarn neu.
static func plan_setzen(k: bool) -> void:
	kolonie = k
	NAMEN = _kp().namen() if k else NAMEN_BUNKER
	SCHOTTE = _kp().schotte() if k else SCHOTTE_BUNKER
	KORB_HALTE = [] if k else KORB_BUNKER
	RAEUME = _raeume()
	START = strecken(_kp().start_roh(), 1) if k else strecken(START_ROH)
	EINSTIEGE = _einstiege()
	PLAETZE = _plaetze()
	NACHBARN = _nachbarn()
	_ABSTAENDE = _abstaende()


## Rohmaß der Räume im gültigen Grundriss
## Grundriss der Kolonie (kolonie/kolonieplan.gd), erst zur Laufzeit geladen: KoloniePlan nennt die Bereiche dieser
## Klasse, ein Verweis zurück hinge im Kreis.
static func _kp() -> GDScript:
	return load("res://maps/bunker/kolonie/kolonieplan.gd")


static func _roh() -> Array:
	return _kp().raeume_roh() if kolonie else RAEUME_ROH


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
	for raum in _roh():
		if raum.bereich == bereich:
			return int(raum.get("etage", 0))
	return 0


static func _strecke(c: float, ist_x: bool, etage := 0) -> float:
	var beste := INF
	var linie := 0.0
	for raum in _roh():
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
	for roh in _roh():
		var raum: Dictionary = roh.duplicate()
		var r: Rect2 = roh.rechteck
		raum.rechteck = Rect2(r.position * SKALA, r.size * SKALA)
		raum.etage = int(roh.get("etage", 0))
		raum.y = raum.etage * ETAGE_HOEHE + float(roh.get("boden_y", 0.0))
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
	for roh in (_kp().einstiege_roh() if kolonie else EINSTIEGE_ROH):
		var e: Dictionary = roh.duplicate()
		if roh.has("krater"):
			e.ort = steg_punkt(roh.krater, 1.0)
			e.blick = (krater_mitte() - e.ort) * Vector3(1, 0, 1)
			e.blick = e.blick.normalized()
		elif roh.has("grund"):
			e.ort = krater_punkt(roh.grund, krater_radius() - STEG_BREITE, -KRATER_TIEFE)
			e.blick = ((krater_mitte() - e.ort) * Vector3(1, 0, 1)).normalized()
		else:
			e.ort = strecken(roh.ort, etage_von(roh.ort.y))
		liste.append(e)
	return liste


## Mitte des Kraters auf Höhe der Etage (y = 0) und sein Radius in Metern.
static func krater_mitte() -> Vector3:
	return Vector3(KRATER_MITTE_ROH.x * SKALA, 0, KRATER_MITTE_ROH.y * SKALA)


static func krater_radius() -> float:
	return KRATER_RADIUS_ROH * SKALA


## Punkt im Krater: Winkel in Grad ab Westen über Süden (0 = Zugang vom Stimmlabor, 90 = Süden, 180 = Osten, 270 = Norden).
static func krater_punkt(winkel: float, radius: float, y := 0.0) -> Vector3:
	var w := deg_to_rad(winkel)
	return krater_mitte() + Vector3(-cos(w) * radius, y, sin(w) * radius)


## Höhe des Stegs bei einem Winkel: am Podest 0, dann gleichmäßig hinab auf den Grund.
static func steg_hoehe(winkel: float) -> float:
	var w := fposmod(winkel - KLIPPE, 360.0) + KLIPPE
	return -KRATER_TIEFE * clampf((w - STEG_OBEN) / (STEG_UNTEN - STEG_OBEN), 0.0, 1.0)


## Punkt auf dem Steg: lage 0 = Innenkante, 0.5 = Mitte, 1 = an der Kraterwand.
static func steg_punkt(winkel: float, lage := 0.5) -> Vector3:
	return krater_punkt(winkel, krater_radius() - STEG_BREITE * (1.0 - lage), steg_hoehe(winkel))


## Mittellinie des Gleises als geschlossener Linienzug in Metern (y = 0), im Uhrzeigersinn von oben gesehen ab der
## Schachthalle nach Osten. schritt = Abstand der Punkte in den Bögen (Grad).
static func gleis_punkte(schritt := 7.5) -> PackedVector3Array:
	var r := Rect2(GLEIS_ROH.position * SKALA, GLEIS_ROH.size * SKALA)
	var b := GLEIS_BOGEN_ROH * SKALA
	var punkte := PackedVector3Array()
	# Ecken: Nordost, Südost, Südwest, Nordwest; Bogenmitte und Startwinkel (0 = +x, 90 = +z)
	var ecken := [[Vector2(r.end.x - b, r.position.y + b), -90.0], [Vector2(r.end.x - b, r.end.y - b), 0.0],
		[Vector2(r.position.x + b, r.end.y - b), 90.0], [Vector2(r.position.x + b, r.position.y + b), 180.0]]
	punkte.append(Vector3(0, 0, r.position.y))
	for ecke in ecken:
		var m: Vector2 = ecke[0]
		var n := int(ceil(90.0 / schritt))
		for i in n + 1:
			var w := deg_to_rad(float(ecke[1]) + 90.0 * i / n)
			punkte.append(Vector3(m.x + cos(w) * b, 0, m.y + sin(w) * b))
	return punkte


## Werkstattgleis im Lokschuppen: zweigt am Ende des Nordost-Bogens vom Ring ab (dort, wo der Ring nach Süden
## weiterläuft) und führt gerade nach Norden bis vor den Prellbock. Punkte von der Weichenspitze zum Gleisende.
static func werkstattgleis() -> PackedVector3Array:
	var r := Rect2(GLEIS_ROH.position * SKALA, GLEIS_ROH.size * SKALA)
	var spitze := Vector3(r.end.x, 0, r.position.y + GLEIS_BOGEN_ROH * SKALA)
	return PackedVector3Array([spitze, spitze + Vector3(0, 0, -WERKSTATTGLEIS)])


## Gleis der Zeche (mittlere Etage): kommt die Zahnradrampe herauf in die Wagenhalle (RAMPE_X_ROH, Südwand), wendet
## in einer Kehrschleife (zwei Bögen mit GLEIS_BOGEN_ROH) und läuft durch die Lohnhalle bis vor den Prellbock neben dem
## Förderkorb. Punkte in Metern (y = ETAGE_HOEHE) von der Rampe zum Prellbock; schritt = Abstand in den Bögen (Grad).
static func zeche_gleis_punkte(schritt := 7.5) -> PackedVector3Array:
	var y := ETAGE_HOEHE
	var b := GLEIS_BOGEN_ROH * SKALA
	var west := RAMPE_X_ROH * SKALA
	var ost := ZECHE_GLEIS_OST_ROH * SKALA
	var kehre := ZECHE_KEHRE_ROH * SKALA
	var punkte := PackedVector3Array([Vector3(west, y, -28.0 * SKALA)])
	var n := int(ceil(90.0 / schritt))
	for bogen: Array in [[Vector2(west + b, kehre), 180.0], [Vector2(ost - b, kehre), 270.0]]:
		var m: Vector2 = bogen[0]
		for i in n + 1:
			var w := deg_to_rad(float(bogen[1]) + 90.0 * i / n)
			punkte.append(Vector3(m.x + cos(w) * b, y, m.y + sin(w) * b))
	punkte.append(Vector3(ost, y, ZECHE_PRELLBOCK_ROH * SKALA))
	return punkte


## Höhe des Rampenbodens an der Stelle z (Meter): unten (Nordwand der Brecherhalle) 0, oben (Südwand der Wagenhalle)
## ETAGE_HOEHE, dazwischen gleichmäßig steil, an beiden Enden über RAMPE_UEBERGANG ausgerundet.
static func rampe_y(z: float) -> float:
	var unten := RAMPE_UNTEN_ROH * SKALA
	var lang := (RAMPE_UNTEN_ROH - RAMPE_OBEN_ROH) * SKALA
	var u := clampf(unten - z, 0.0, lang)
	var l := RAMPE_UEBERGANG
	var steig := ETAGE_HOEHE / (lang - l)   # Steigung im geraden Stück (die Rundungen tragen je l/2 bei)
	if u < l:
		return steig * u * u / (2.0 * l)
	if u > lang - l:
		var r := lang - u
		return ETAGE_HOEHE - steig * r * r / (2.0 * l)
	return steig * (u - l / 2.0)


## Steigung des geraden Stücks der Rampe (Höhe je Meter).
static func rampe_steigung() -> float:
	return ETAGE_HOEHE / ((RAMPE_UNTEN_ROH - RAMPE_OBEN_ROH) * SKALA - RAMPE_UEBERGANG)


## Fuß und Kopf der Zahnstange: unten beginnt sie 1 m vor dem Portal in der Brecherhalle, oben endet sie 1 m vor dem
## Schott der Wagenhalle (das Schott schließt über dem glatten Gleis).
static func rampe_zahn_unten() -> Vector3:
	return Vector3(RAMPE_X_ROH * SKALA, 0, RAMPE_UNTEN_ROH * SKALA + 1.0)


static func rampe_zahn_oben() -> Vector3:
	var z := RAMPE_OBEN_ROH * SKALA + 1.0
	return Vector3(RAMPE_X_ROH * SKALA, rampe_y(z), z)


## Gleis zur Zeche: zweigt im Nordwesten der Brecherhalle vom Ring ab (dort, wo der Ring nach Osten biegt, läuft es
## gerade nach Norden weiter), steigt die Zahnradrampe hinauf und läuft durch die Zeche bis zum Prellbock in der
## Hängebank. Punkte von der Weichenspitze zum Gleisende.
static func rampengleis(schritt := 7.5) -> PackedVector3Array:
	var r := Rect2(GLEIS_ROH.position * SKALA, GLEIS_ROH.size * SKALA)
	var x := RAMPE_X_ROH * SKALA
	var punkte := PackedVector3Array([Vector3(x, 0, r.position.y + GLEIS_BOGEN_ROH * SKALA)])
	var unten := RAMPE_UNTEN_ROH * SKALA
	var oben := RAMPE_OBEN_ROH * SKALA
	var z := unten
	while z > oben + 0.01:
		punkte.append(Vector3(x, rampe_y(z), z))
		z -= 1.0
	var zeche := zeche_gleis_punkte(schritt)
	for i in zeche.size():
		punkte.append(zeche[i])
	return punkte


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
				ergebnis.append({"von": von, "bis": bis, "hoehe": minf(raum.hoehe, anderer.hoehe + maxf(0.0, anderer.y - raum.y)), "nachbar": j})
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
