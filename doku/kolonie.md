# Zechenkolonie unter Tage

Der Hauptmodus (im Hauptmenü groß ganz oben, „Zechenkolonie“, Wellenmodus ohne Ende): eine einzige Etage statt drei. Die alte Zeche (mittlere Etage) wird zur
Bergarbeitersiedlung in einer Felshalle: Barbarastraße mit Häuserzeilen, Marktplatz mit Kapelle, Kneipe mit Kegelbahn,
Lichtspiele, Lohnbüro, Hintergasse und Hinterhof. Was Joni mag, bleibt: Rüstwerk, Waffenkammer (Schießbahn), Werkschutz,
Bajos Börse mit dem Spielsaal (Poker, Blackjack). Der alte Drei-Etagen-Bunker (Run, Geisterschicht, Geschichte) steht als
„Bunker klassisch“ darunter im Menü.

Plan für die nächsten Schritte (Konzept-Doc „Schacht 9: Die wandelnde Kolonie“): Akte à fünf Wellen, zwischen den Akten macht
Bajos Börse dicht (Saferoom zum Umrüsten), draußen bauen sich Räume um (Raumvorrat, Armory Mk1–Mk3), Schichtbefehle würfeln
jede Partie neu.

## Aufbau

- Grundriss: `maps/bunker/kolonie/kolonieplan.gd` (`KoloniePlan`, Rohmaß wie `BunkerPlan`, alles auf Etage 1 bei y = 12).
  Die Kolonie ist dieselbe Szene `Bunker` mit `kolonie = true` (`kolonie/kolonie.tscn`). `Bunker._ready` ruft zuerst
  `BunkerPlan.plan_setzen(kolonie)`: Die statischen Tabellen (`RAEUME`, `NAMEN`, `SCHOTTE`, `KORB_HALTE`, `EINSTIEGE`,
  `PLAETZE`, `START`, Nachbarn, Abstände) zeigen dann auf den Plan der Kolonie, beim nächsten Bunker wieder auf den alten.
  `BunkerPlan` holt den Kolonieplan zur Laufzeit (`_kp()`), sonst hängen die Konstanten beider Klassen im Kreis.
- Die Bereiche (Render-Ebenen) bleiben die der Zeche, nur umbenannt (`KoloniePlan.UMBENANNT`): Hängebank = Bahnhof,
  Lohnhalle = Barbarastraße, Leitstand = Marktplatz, Archiv = Hintergasse (Kneipe, Gasse, Hof), Funk = Lichtspiele,
  Lüftung = Lüfterhaus, Wagenhalle = Depot, Grubenwehr = Rüstwerk. Häuser teilen sich einen Bereich.
- Gebaut wird in `Kolonie.alles()` (`kolonie/kolonie.gd`): Hängebank, Wagenhalle, Grubenwehr (Rüstwerk), Wetterwarte,
  Werkschutz und Waffenkammer sind die Klassen der Zeche, neu sind `Barbarastrasse` (mit Portal, Lohnbüro, Gasse),
  `Marktplatz` (mit Kapelle und Verwaltung), `Kneipe` (mit Hinterhof) und `Lichtspiele` (Leinwand `Kinoleinwand`:
  Shader mit Filmkorn, Startband und Titeln). Gemeinsames in `Koloniebau` (erbt `Zechenbau`): `_haus`, `_hausschild`,
  `_laterne`, `_fuell` (Fülllicht unter der Felsdecke), `_lichterkette`, `_ausbau` (Stahlbögen), `_neonschrift`,
  `_felsnasen`.
- Grube, Chefetage, Kristallgrube, Rüstkammer, Leitsystem und Fundstücke baut die Kolonie nicht; die Geschichte „Der Chor“
  schläft (kein Grubenfunk), die Kolonie hat von Anfang an Strom. Bajos Börse erreicht man über den Lastenaufzug im
  Bahnhof (`Nebenraeume._markt`, zweiter Ausgang auf den Marktplatz). Die Rohrpost hat vier Stationen
  (`Rohrpost.KOLONIE`). Die Zielleiste zeigt `Grubenplan._kolonie`.
- Böden: `kopfstein` (Straße, Platz, Gasse, Hof). Stile der neuen Räume in `Bunker._stil`.
- Modelle: `blender/bunker/kolonie.py` (Zechenhäuser in drei Formen, Hausdurchfahrt, Gaslaterne, Trinkhalle, Litfaßsäule,
  Parkbank, Marktstand, Kapelle, Barbara, Zeichen 09, Kneipentheke, Kegelbahn, Kinosessel, Kinobühne, Projektor,
  Taubenschlag, Waschkessel). Fenster leuchten über `leucht-fenster` (je Haus umfärbbar: warm, hell, fernseh, dunkel).

## Akte und Schichtwechsel

Eine Partie hat Akte (Schichten) zu je fünf Wellen: Früh-, Mittag-, Nacht- und Ewige Schicht, danach endlos weiter.
Jeder Akt endet mit der Bosswelle. Zahlen und Regeln ohne Szene stehen in `Akte` (`modi/wellen/akte.gd`).

- Nach der Bosswelle läutet Bajo (`Schichtwechsel.einlass`, `bunker.schichtwechsel`): Die Regie hält an (`Regie.halt`),
  und die Toruhr der Börse steht offen. Wer in `Akte.EINLASS` Sekunden nicht in der Börse ist, den holt Bajo mit dem
  Lastenaufzug herein. Dann ist dicht (`dichtmachen`): Kein Ausgang führt hinaus (`Nebenraeume._ausgang_frei`).
- Drinnen, zwischen Ankunft und Grube (`Schichtbau`, Anker `schichtstand`, Bild `Schichtstand`), steht die
  **Schichttafel** mit drei **Umbaukarten** (`Akte.KARTEN`, je Segen und Fluch für den ganzen nächsten Akt). Daneben
  steht die **Umschmelze**: Einmal je Schichtwechsel schmilzt man die Waffe in der Hand auf eine von drei Waffen am Gestell
  um. Die neue Waffe behält Resonanz und etwa 80 % der Rohkristalle (`Akte.umschmelzen`: X wird IX), die Mutationen
  wählt man neu. Pokern, Wetten, Bar und Stuhl gehen wie immer.
- Die **Schichtglocke** (oder `Akte.RUHE_MAX`) öffnet das Tor (`tor_auf`): Der nächste Akt beginnt mit der gewählten
  Karte, ohne Wahl würfelt Bajo eine. Die Karte wirkt nur über Stellschrauben: `Konto.faktor`, `Schichtwerk.fund_faktor`,
  `Regie.pause_faktor`, `Schichtwechsel.zombie_werte` (über `Regie.chor_werte`), Anzahl in `_welle_beginnt`, Bosskern in
  `_boss_besiegt`. Das Rüstwerk baut je Akt höher (`Ruestwerk.bis_stufe`, `Akte.RUESTWERK_BIS`: III, VII, X).
- Die Zielleiste zeigt Schicht, Einlass mit Countdown und die Schritte im Schichtwechsel (`Grubenplan._kolonie`).
- Modelle `schichttafel` und `umschmelze` in `blender/bunker/kolonie.py`.

## Armory 09 und der Wandel

- Das Rüstwerk der Kolonie ist die **Armory 09** (`kolonie/armory.gd`, `Armory09` erbt `Grubenwehr`): geschwärzter Stahl
  statt weißer Kacheln (Stil in `Bunker._stil`, nur mit `BunkerPlan.kolonie`), Riffelblech am Boden. Rüstwerk, Schmelze,
  Mutationspult, Meisterstücke und Prüfstand bleiben. Neu sind das Stimmwerk (Resonanzkammer, Stufe I–III) auf einer Bühne
  in der Südostecke, die Mk-Leiter an der Westwand (`armory_mkleiter`), der Schriftzug über den Meisterstücken
  (`armory_schild`) und das Zeichen 09 an der Ostwand.
- Mk I (Akt I) in Bernstein: Das Rüstwerk ist versiegelt. Mk II (Akt II) in Schmiedeglut: Rüstwerk bis VII, dazu
  Rundumleuchten. Mk III (ab Akt III) in Kristallviolett: bis X, Kristalle brechen aus Ecken und Boden.
- Der **Wandel** (`kolonie/wandel.gd`, `bunker.anker.wandel`) hält fest, was sich mit dem Akt ändert: `sichtbar(knoten, ab,
  bis)`, `licht(lampe, farben, energien)`, `stoff(stoff, farben, staerken)` und `text(label, texte, farben)`, je Mk ein
  Eintrag. Der Schichtwechsel ruft `akt_setzen`, wenn das Tor aufgeht. Lampen am Netz stellt `Beleuchtung.umstellen` um.
  Was erst später erscheint, hat keine Kollision.
  `licht_faktor` rechnet mit der Grundhelligkeit des Netzes (`Beleuchtung.energie_von`, nach der Lichtstimmung), `stoff`
  ohne Stärken färbt nur um (Glas der Laternen, Lichterketten), ein geteilter Stoff wird nur einmal angemeldet.
- Sichtkontrolle: `foto.gd szene=kolonie hell=0.5 hud=0 mk=2|3 "ansichten=sued:7:-43:0:-8:12;leiter:2.6:-46.5:90:2:12"`.

## Die Kolonie kippt

Nicht nur die Armory, die ganze Kolonie wandelt sich mit dem Akt (Baukasten in `Koloniebau`, Abschnitt „Wandel“):

- **Akt I** warm: Fenster, Laternen, Fülllicht und Lichterketten wie gebaut.
- **Akt II** Brand und Notlicht: Fenster, Auslagen, Laternen, Fülllicht und Ketten kippen ins Rot (`MK_*`), Rundumleuchten
  (`_rotlicht`) über der Durchfahrt zur Kneipe, an der Nordwand der Straße und am Werkschutz, der Gruß über dem Zeichen 09
  heißt „SCHICHT HÄLT“, die Kino-Reklame „SPÄTVORSTELLUNG“. Die **Kneipe brennt** (`Kneipe._brennt`): drei `Brand`-Herde
  (`kolonie/brand.gd`: Würfelflammen, Rauch, Funken, flackernder Schein ohne Netz, Knistern `Klang.kolonie("brand")`), wer
  hineinläuft, verliert `Brand.SCHADEN` Leben je Sekunde, Zombies `ZOMBIE_ANTEIL` ihres Lebens je Sekunde ohne Punkte (in
  den Brand locken lohnt). Rauch hängt unter der Decke. Erste Kristallkeime in Rinnen und Ecken, Kerzen vor der Heiligen.
- **Akt III** Kristall: alles Licht kippt ins Violett (`VIOLETT`), Kristall bricht mannshoch durchs Pflaster und aus den
  Wänden (`_kristallbruch`: Risse, Büschel, eigener Schein ohne Netz), die Kapelle wird zum Kristallaltar, die Kneipe ist
  ausgebrannt (Glut-Herde ohne Schaden, Ruß), aus der Kegelbahn wächst Kristall, das Beet im Hinterhof wuchert. Kino:
  „LETZTE VORSTELLUNG“ (`Kinoleinwand.titel_fuer` am Signal `Wandel.gewandelt`), Gruß „ES WÄCHST“.
- Was später erscheint, legt `_ab_akt(ab, bis, baue)` an (alle neuen Kinder der Map, ohne Kollision). Klänge in
  `klang/kolonieklang.gd` (`backen.gd -- kolonie`).
- Sichtkontrolle: `foto.gd szene=kolonie hell=0.5 hud=0 mk=1|2|3 "ansichten=strasse:0:-6:0:-4:12;strasse2:0:-36:180:-4:12;kapelle:13.5:-11.2:-90:-3:12;feuer:-13:-14:60:-14:12;hof:-20:5:130:-10:12"`.

## Schichtbefehle

Zu Beginn jeder Partie würfelt der Schichtwechsel einen **Schichtbefehl** (`Akte.BEFEHLE`, `Schichtwechsel.befehl`), der die
ganze Partie gilt: Faktoren wie die Umbaukarten (`Akte.faktor_mit` multipliziert Karte und Befehl, `Akte.bosskerne`) und
Besonderes: `vorziehen` holt eine Gruppe des Wandels einen Akt früher (`Wandel.gruppe` beim Anmelden, `Wandel.vorziehen`:
Grubenbrand = die Kneipe brennt schon in Akt I, Kristallflut = Kristall einen Akt früher), `netz` drosselt die Spannung
(Stromsperre), `schmelze_voll` schmilzt ohne Verlust um. Die `Befehlstafel` (`kolonie/befehlstafel.gd`, Modell
`befehlstafel`, Anker `befehlstafel`) steht im Bahnhof links vom Portal, die Ansage kommt beim Start. Tests und Fotos setzen
`Schichtwechsel.befehl_fest` (`"-"` = keiner; `foto.gd befehl=grubenbrand|kristallflut|stromsperre|akkord|schmelze|sonderschicht|wechselschicht|albtraum`).
Zwei Befehle greifen in den Umbau ein: `tausch` (Wechselschicht: jede Welle tauschen alle Bauplätze, die gerade niemand
sieht) und die Faktoren `traum`/`traumlohn` (Albtraumschicht, auch die Karte Schlafwandler; gelesen über `Umbau._faktor`).

## Raumvorrat

Auf jedem Bauplatz der Kolonie stehen mehrere Räume übereinander, von denen immer genau einer da ist (`Raumvorrat`,
`kolonie/raumvorrat.gd`, Zahlen ohne Szene). `Bunker._ready` würfelt den ersten vor `BunkerPlan.plan_setzen`
(`Raumvorrat.wuerfeln`), danach schaltet der `Umbau` um (nächster Abschnitt). Der Raum trägt seine Wahl als Feld `variante`
(Boden aus `Raumvorrat.RAEUME`, Stil in `Bunker._stil`), die Türgänge (`Raumvorrat.GAENGE`) bleiben immer gleich: Sonst
verriete der Gang, was hinter der Tür steht. Rechteck, Bereich und Durchgänge bleiben, also auch Einstiege, Rohrpost und Schotte.
Schilder an Straße und Platz und der Name des Bereichs (`KoloniePlan.namen`) folgen dem Raum.

| Bauplatz | Räume | falsche Räume |
|---|---|---|
| `lohnbuero` (an der Barbarastraße) | Lohnbüro · **Sprengmeisterei** · **Schaltwarte** | Herzkammer · Lohnbüro auf dem Kopf |
| `lichtspiele` (südlich vom Platz) | Glückauf-Lichtspiele · **Kristallgarten** | Riesenstube · Kino auf dem Kopf |

- **Sprengmeisterei** (`kolonie/sprengmeisterei.gd`): Neben dem Bodengitter, aus dem Zombies klettern, steht das
  `Sprenglager` (`kolonie/sprenglager.gd`, Anker `sprenglager`): sieben Kisten Sprengstoff (`Schiessding` Art „spreng“,
  Modell `sprengkiste`). Ein Schuss auf eine Kiste jagt das Lager in Kette hoch, die Zündmaschine an der Tür tut es für
  `SPRENG_ZUENDEN` Punkte. Zu jeder Welle wird nachgeliefert. Der Sprenggürtel am Regal gibt einmal je Partie zwei
  Handgranaten mehr (`Granaten.hand_max`). Wandel: Rundumleuchte in Akt II, Kristall ab III.
- **Schaltwarte** (`kolonie/schaltwarte.gd`): das alte Umspannwerk mit zwei Umspannern, Hörnerblitzableiter, Netzplan der
  Kolonie und der Schaltwand. Die `Schaltanlage` (`kolonie/schaltanlage.gd`, Anker `schaltanlage`) hat vier Hebel: Drei legen je
  eine `Stromfalle` (`kolonie/stromfalle.gd`) für `SCHALT_PREIS` Punkte `SCHALT_DAUER` Sekunden unter Strom, einen Vorhang aus
  Lichtbögen quer über die Barbarastraße, vor den Marktplatz oder hinter die Raumtür. Wer hindurchläuft, verbrennt und
  kommt kaum voran (`Zombie.bremse`), ohne Punkte (`Konto.ohne_punkte`); dem Spieler tut sie nichts. Das Brummen lockt
  (`Tarnung.locken`), danach kühlt die Falle `SCHALT_PAUSE` Sekunden. Der vierte Hebel fährt Volllast: alle drei zugleich, auch
  kühlende, einmal je Welle; solange hat die Kolonie nur `SCHALT_DUNKEL` ihres Lichts (`Beleuchtung.spannung`). Die Masten draußen
  baut `strassenfallen()` über `umbau.aussen`: Sie stehen nur da, solange die Schaltwarte da ist. Schläft oder wechselt der
  Raum, geht der Strom aus (`NOTIFICATION_DISABLED`). Die Bögen zeichnet `Lichtbogen` (`effekte/lichtbogen.gd`, ein Netz für
  alle Strecken). Modelle `blender/bunker/schaltwarte.py`, Klänge `strom`, `strom_an`, `hebel`, `brummen` in `kolonieklang.gd`.
  Sichtkontrolle: `foto.gd vorrat=schaltwarte falle=1,2,3|voll`.
- **Kristallgarten** (`kolonie/kristallgarten.gd`): drei Reihen Hochbeete unter Treiblampen, je Reihe eine `Druse`,
  Glashaus mit dem Mutterkristall. Das `Treiblicht` (`kolonie/treiblicht.gd`, Anker `treiblicht`) lässt für
  `GARTEN_TREIBLICHT` Punkte alle Drusen sofort nachwachsen (einmal je Welle), Lampen gleißen, Düsen nebeln, und das
  Summen lockt Zombies (`Tarnung.locken`). Wandel: Notstrom rot in Akt II, Kristall wuchert ab III; die Leuchtschrift
  am Platz heißt dann Treibhaus bzw. „Es blüht“.
- Modelle in `blender/bunker/kolonie.py` (Sprengkiste, Pulverschrank, Zündmaschine mit Griff, Sprengregal, Pflanzbeet,
  Treiblampe, Treibschrank mit Hebel, Glashaus).
- Tests und Fotos legen den Wurf fest: `Raumvorrat.fest` (`teste_kolonie_allein` nimmt die alten Räume,
  `nur=raumvorrat_allein` die neuen), `foto.gd vorrat=sprengmeisterei|schaltwarte,kristallgarten` (ohne: alle alt).
- Ein neuer Raum: Eintrag in `PLAETZE` (falscher Raum: `TRAEUME`) und `RAEUME`, Stil in `Bunker._stil` (Zweig `variante`),
  Bauklasse in `Umbau._einrichten`, Schild am Nachbarraum über `umbau.aussen`. Einstiege, Gänge und die Rohrpost des
  Bauplatzes frei halten. Alles, was der Raum aufstellt, muss dabei entstehen (der Raumsatz sammelt, was während des Baus
  dazukommt); später Erzeugtes zieht `Umbau._nachziehen` zu jeder Welle nach.

## Selbe Tür, anderer Raum

Jonis Wunsch: ein Hauch Roguelike, trippy. Man flieht unter Druck durch eine Tür, die man kennt, und dahinter liegt ein Raum,
den es nicht gibt. Den Ablauf führt der `Umbau` (`kolonie/umbau.gd`, `bunker.anker.umbau`), nur im Wellenmodus.

- **Der falsche Raum** (`LAUERT` → `TRAUM`): Wer ab Welle `AB_WELLE` unter Druck (`Raumvorrat.druck`: Zombies in der Nähe,
  wenig Leben) auf eine geschlossene Tür zuläuft, hat eine Chance (`traum_chance`, wächst mit jedem Mal ohne), dass dahinter
  ein falscher Raum steht. Einziger Hinweis: Am Türschild ist die 9 zur 6 gerutscht. Wer weggeht, findet später wieder den
  echten Raum. Wer hineingeht, hinter dem fällt die Tür zu. Zombies wachsen aus dem Boden (`Traumloch`), die Leiste zählt
  „Wach auf“. Nach `traum_ziel` Zombies oder spätestens nach `TRAUM_DAUER` kippt das Bild und man steht wieder in der Kolonie,
  manchmal in einem anderen Raum als erwartet. Lohn (`traum_lohn` Rohkristalle) gibt es nur für geschaffte Zombies.
- **Der Raum kippt** (`WARNUNG` → `KIPPT` → `TRAUM`): Seltener (`KIPP_CHANCE` je Welle) kippt der Raum, in dem man schon
  steht. Vorher zuckt `KIPP_WARNUNG` Sekunden das Licht; wer schnell ist, kommt noch hinaus.
- **Der stille Tausch**: Zu Beginn einer Welle wird manchmal ein Bauplatz, den niemand sieht (`ungesehen`), ein anderer echter
  Raum, nach dem Schichtwechsel alle. Gekauftes gilt weiter, wenn der Raum wiederkommt: Er wurde nur weggeschaltet.
- Während des Traums ruht die normale Welle (`Regie.umgeleitet`), die Traumzombies zählen zur Welle (`Regie.traum_zombie`).
  Bosswelle, Schichtwechsel und Endkampf lassen den Umbau ruhen (`Umbau.erlaubt`).

Technik:

- `Raumsatz` (`raumsatz.gd`): Alles eines Raums (Hülle, Inhalt, Lampen, `Bau.hindernisse` mit Feld `satz`). `setzen(da)`
  schaltet Sicht, Prozess, Kollisionsebenen, Gruppen und Lampen. Alle Räume entstehen beim Laden, das Umschalten kostet in der
  Cloud rund 5 ms; das Navigationsnetz backt danach nebenher neu.
- `Raumtuer` (`raumtuer.gd`): Schiebetür mit Bullauge an jedem Durchgang des Bauplatzes. Nur hinter ihr kann getauscht werden,
  ohne dass man es sieht. Zombies öffnen sie auch, `sperren` hält sie im Traum zu.
- `Kopfstand` (`kopfstand.gd`): stellt Kino und Lohnbüro gespiegelt an die Decke, unten liegt schwarzer Boden voller Sterne.
  `Herzkammer` (Räume aus Fleisch, das Herz schlägt schneller, je näher man dem Aufwachen ist) und `Riesenstube` (man ist so
  groß wie eine Maus) sind eigene Räume.
- `Riss` (`kolonie/riss.gd`): Bildeffekt beim Kippen und die leichte Verzerrung im Traum. Klänge `tuer_auf`, `tuer_zu`,
  `schild`, `kippen`, `aufwachen`, `traum` in `klang/kolonieklang.gd` (`backen.gd -- kolonie`).
- Tests schalten die Regeln mit `Umbau.regeln_an = false` ab und führen selbst: `schalten(platz, raum)`,
  `lauern_lassen(platz, raum)`, `kippen_lassen(platz)`, `aufwachen()`, `wurf_fest`. Einzeln `nur=umbau_allein`, Regeln in
  `teste_raumvorrat` (`test_logik.gd`).
- Fotos: `foto.gd szene=kolonie vorrat=herzkammer,riesenstube` (auch `kopfstand`), `tuer=falsch` dreht die Schilder,
  `tuer=auf` öffnet die Türen.

## Freispielen

Zwischen den Partien wächst die Auswahl, nie die Stärke: Räume, Umbaukarten und Schichtbefehle kommen über Ziele in den Topf.
Die Ziele sind Herausforderungen mit dem Feld `frei` (`Herausforderungen.LISTE`, Gruppe Zechenkolonie):

| Ziel | spielt frei |
|---|---|
| Welle 5 | Kristallgarten |
| einmal aus einem falschen Raum freigekämpft | falscher Raum Riesenstube, Umbaukarte Schlafwandler |
| fünfmal freigekämpft | Schichtbefehl Albtraumschicht |
| eine Waffe umgeschmolzen | Schichtbefehl Heiße Schmelze |
| 3 Schichten beendet | Schaltwarte, Schichtbefehl Stromsperre |
| 10 Schichten beendet | Umbaukarte Brotzeit |
| Welle 10 | Umbaukarte Doppelschicht, Schichtbefehl Sonderschicht |
| Welle 15 | Umbaukarte Großandrang, Schichtbefehl Kristallflut |
| Welle 20 | Schichtbefehl Wechselschicht |

- Was keine Herausforderung nennt, ist von Anfang an frei (`Herausforderungen.sperre`, `ist_frei`, `freie`). Im freien
  Modus (`Steuerung.frei`, von Haus aus an) liegt alles im Topf, die Ziele greifen im Modus „Normal“. Gezählt wird in beiden
  (`ist_erspielt`), darum zeigt das Raumbuch immer den erspielten Stand.
- Ziele werden schon in der Schicht gemeldet (`Schichtwechsel._melden` über `Steuerung.kolonie_melden`), der Raum liegt ab
  dann im Topf; angesagt wird es nacheinander, damit es keine andere Ansage überdeckt.
- Das **Raumbuch** im Hauptmenü (`ui/raumbuch.gd`) zeigt je Raum ein Foto (`assets/raumbuch/<raum>.jpg`), dazu alle Karten und
  Befehle; Gesperrtes nennt sein Ziel, falsche Räume bleiben unkenntlich, bis man drin war (`Herausforderungen.gesehen`).
- Ein neuer Raum braucht sein Foto, wer ihn sperren will, trägt ihn bei einem Ziel unter `frei` ein („raum:…“, „karte:…“,
  „befehl:…“). Tests rechnen mit einem eigenen Stand (`Steuerung.herausforderungen = Herausforderungen.new()`, danach zurück);
  `Raumvorrat.fest` und `befehl_fest` gelten auch für Gesperrtes. Sichtkontrolle: `foto.gd szene=menue raumbuch=1`.

## Stolperfallen

- Räume, die sich berühren, bekommen über die ganze gemeinsame Kante einen Durchgang: Häuser stehen darum mit Abstand,
  verbunden über kurze Gänge.
- Einstiege (1,5 m davor) und Kaufplätze frei halten; neue Häuser an einer Wand nicht vor einen Einstieg stellen.
- Neue sichtbare Texte (Schilder, Gassenschilder) brauchen ihre Zeile in `Englisch.TEXTE`.

## Prüfen

- Test: `teste_kolonie_allein` in `test_ablauf.gd` (eigener Plan, Einstiege und Rohrpost auf dem Netz, Börse mit Spielsaal,
  danach gilt wieder der alte Bunker; Schichtwechsel mit Einlass, Hereinholen, Karte, Umschmelzen und Glocke über
  `_teste_schichtwechsel`, Tests würfeln mit `wurf_fest`; Brand, Glut, Kino und Violett über `_teste_kolonie_kippt`). Einzeln: `… -- nur=kolonie_allein`. Zahlen: `teste_akte` in
  `test_logik.gd`.
- Schichtwechsel im Bild: `foto.gd szene=kolonie hell=0.8 hud=0 schichtwechsel=tafel|schmelze|gestell|halle`.
- Fotos: `foto.gd szene=kolonie hell=0.5 hud=0 "ansichten=strasse:0:-6:0:-3:12;platz:10:-11:-90:2:12;kneipe:-11:-16:90:-8:12;kino:24:22:0:-3:12"`.
