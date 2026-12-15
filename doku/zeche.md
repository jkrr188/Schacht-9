# Die Zeche (mittlere Etage)

Stand: 12.12.2026, Schritte 1–5 des Umbaus der mittleren Etage. Die Etage auf 12 m Höhe ist die alte **Zechenverwaltung
von Schacht 9**, die später zum Bunker ausgebaut wurde: Eiche, Messing, Kacheln und Putz der Zeche stehen neben Beton
und Stahl des Bunkers. Jeder Raum hat seinen eigenen Stil (`Bunker._stil`) und seine Aufgabe in der Geschichte.

## Geschichte über drei Etagen

Die rote Linie heißt **Opfer, Mitwisser, Täter**: Unten in der Kristallgrube liegen die Kumpel der dritten Sohle (Opfer),
in der Zeche sitzt die Werksleitung, die den Schacht dichtgemacht hat (Mitwisser), oben in der Chefetage der Direktor, der
die Kristalle als Waffe wollte (Täter). Die Spieler sind ein Grubenwehr-Trupp, den die Werksleitung hinunterschickt:
offiziell zur Rettung der letzten Schicht, insgeheim, um Kristalle zu bergen und Akten zu vernichten. Die Zeche erzählt
davon in Räumen und Zetteln (Notizen „befehl“, „lohnliste“, „einsatz“, „fernschreiben“ in `Leben.NOTIZEN`): Die
Auszahlung der dritten Sohle ist eingestellt, der Korb holt niemanden mehr, Notrufe werden nicht durchgestellt, drei
Grubenwehr-Trupps sind nicht zurückgekommen.

## Grundriss

Der Schacht bleibt, alles andere ist neu (`BunkerPlan.RAEUME` mit `etage = 1`, Maße im Rohmaß × `SKALA` 1,4):

| Raum | Bereich | Klasse | Stil, Inhalt |
|---|---|---|---|
| Hängebank | `HAENGEBANK` | `Haengebank` | Ziegelhalle, Schachtgerüst über dem Korb, Kreiselwipper, Bude des Anschlägers, Prellbock |
| Lohnhalle | `LOHNHALLE` | `Lohnhalle` | Terrazzo, Kacheln, Gusssäulen, Kronleuchter, vier Schalter mit Glas, Markenschrank, Bahnsteig |
| Wagenhalle | `WAGENHALLE` | `Wagenhalle` | dunkler Ziegel, Brückenkran, Kehrschleife mit Drehscheibe, Schott und Rampensignal oben an der Zahnradrampe |
| Grubenwehr | `GRUBENWEHR` | `Grubenwehr` | weiße Kacheln, in der Mitte das **Rüstwerk** (siehe unten), Schmelze, Mutationspult, Wand der Meisterstücke, Prüfstand, Einsatztafel, Glasbüro des Wehrführers |
| Markscheiderei | `ARCHIV` | `Markscheiderei` | Täfelung, Bankierslampen, Rollregale, Leuchttisch, Grubenriss, Aktenvernichter |
| Grubenwarte | `LEITSTAND` | `Grubenwarte` | Teak, Lochdecke, Grubenbild, Steuerpult, Lagebild, Glasbüro mit dem Ausweis der Direktion |
| Fernmeldezentrale | `FUNK` | `Fernmelde` | Dielen, Handvermittlung hinter Glas, Fernschreiber, acht Schirme mit Regiepult, Röhrensender |
| Wetterwarte | `LUEFTUNG` | `Wetterwarte` | 10 m hohe Halle, Hauptgrubenlüfter (dreht mit Strom), Bunkerlüfter, Filterbänke, Bude des Wettermanns |
| Werkschutz | `WERKSCHUTZ` | `Werkschutz` | Sichtbeton mit Unterzügen, drei Arrestzellen, Wache hinter Panzerglas, Brustwehren und Wasserwerfer vor der Waffenkammer |
| Waffenkammer | `WAFFENKAMMER` | `Waffenkammer` | alter Lohntresor mit runder Tür, Waffenwand, Ausgabe an der Südwand, Gitter mit den Lohntüten der dritten Sohle; Nordhälfte Schießbahn mit Klappscheiben |

Vier Bereiche teilen ihre Render-Ebene mit einem Bereich der Kristallgrube (`BunkerPlan.TEILT`: Lohnhalle/Kaue,
Wagenhalle/Stollen, Werkschutz/Stimmlabor, Grubenwehr/Turbine). Der Raumschlaf ordnet Knoten nach Ebene **und Höhe**
zu: Netze in Weltkoordinaten (SurfaceTool, MultiMesh) müssen darum auf ihrer echten Höhe hängen (`Grubenbau._viele`,
`Gleis.legen` machen das), sonst schlafen sie mit dem Bereich unten.

Das Zechengleis (`BunkerPlan.zeche_gleis_punkte`) kommt die Zahnradrampe aus der Brecherhalle herauf (Schott in der
Südwand der Wagenhalle), wendet in der Kehrschleife und läuft durch die Lohnhalle bis zum Prellbock neben dem
Förderkorb. Gelegt wird es mit der Rampe (`Gleis.rampen_kurve()`, ganzes Gleis 2 ab der Weiche), die Grubenbahn fährt
bis in die Hängebank (Abschnitt „Fahrzeuge“ in `doku/kristallgrube.md`).

## Code

- `maps/bunker/zeche/zeche.gd`: `Zeche.alles()` (aus `Bunker._ready` nach der Kristallgrube): Gleis, alle zehn Räume,
  Gänge, Geräusche.
- `maps/bunker/zeche/zechenbau.gd`: gemeinsamer Baukasten, erbt `Grubenbau`: `_glaswand` (Bürowand aus Eiche mit Glas,
  Felder zu 2,4 m, `offen` = Türfelder), `_scheibe`, `_kronleuchter`, `_wandleuchte`, `_lichtgaden`, `_hallenuhr`,
  `_gusssaeule`, `_gleisstueck`, `_tafel`, `_hallenlampe`.
- Modelle: `blender/bunker/zeche.py` (Glaswand, Schalter, Markenschrank, Kreiselwipper, Schachtgerüst, Brückenkran,
  Drehscheibe, Klappenschrank, Fernschreiber, Röhrensender, Hauptlüfter, Zellengitter, Tresortür, Waffengestell …).
- Stoffe: `terrazzo`, `linoleum`, `dielen`, `putz`, `taefelung`, `lochplatte` in `Stoffe`, Schritte dazu in `klang/boden.gd`.
- Wichtiges zum Spielen: Ausweis der Direktion im Glasbüro der Grubenwarte, Sicherung der Hauptverteilung F in der
  Fernmeldezentrale, Sicherungskasten der Waffenkammer im Werkschutz, Radios in Hängebank, Wetterwarte und Werkschutz,
  Fundstücke in Hängebank, Grubenwarte, Markscheiderei, Wetterwarte, Fernmeldezentrale.

## Mechaniken (werk/)

Je Raum eine Mechanik (Jonis Wahl): Zahlen und Regeln ohne Szene in `Werk` (`werk/werk.gd`), die drei Teile sind Nodes
ohne Ort (sie schlafen nicht mit ihrem Raum), ihre Modelle und Kaufpunkte hängen im Raum und schlafen mit ihm.

- **Grubenwarte steuert die Grube** (`Grubensteuerung`, `bunker.anker.grubensteuerung`): Fernsteuerfeld vorn auf dem
  mittleren Feld des Steuerpults (Modelle `fernsteuerung`, `fernsteuerung_knebel`). Der Wahlschalter rastet durch die acht
  Stationen der Kristallgrube (`Werk.STATIONEN`), am Grubenbild brennt je Station eine Lampe: grün leer, rot nach der
  Zahl der Zombies, die gewählte blinkt. Wettertüren schließen (`WETTERTUER_PREIS`) bremst die Zombies der Station
  (`Zombie.bremse`) für `WETTERTUER_DAUER` s. Schlagwetter zünden (`SCHLAG_PREIS`, einmal je Welle): Durchsage und
  Alarmglocke, nach `SCHLAG_ZUENDEN` s Explosionen in der Station; normale Zombies fallen, Bosse verlieren
  `SCHLAG_BOSS` ihres Lebens, wer selbst unten steht, bekommt `SCHLAG_SPIELER` ab. Alles braucht Strom.
- **Werkschutz als Festung** (`Wachanlage`, `bunker.anker.wachanlage`): Alarmkasten in der Wache (`ALARM_PREIS`, einmal
  je Welle, Strom): Sirene, zwei Selbstschussanlagen unter der Decke klappen herunter (`selbstschuss`,
  `selbstschuss_kopf`, Maßstab `Wachanlage.GROESSE`), suchen den nächsten Zombie im Werkschutz mit freier Sicht und
  schießen `ALARM_DAUER` s. Ihre Treffer bringen keine Punkte (`Konto.ohne_punkte`). Der Lärm lockt Zombies an.
- **Wetterkanal zum Schleichen** (`Wetterkanal`, `bunker.anker.wetterkanal`): Blechkanal über den Decken
  (`Werk.KANAL`, Boden `KANAL_Y` = 18,7 m) von der Mündung hoch in der Ostwand der Wetterwarte über die
  Fernmeldezentrale und die Grubenwarte in den Werkschutz. Steigleitern (`steigleiter`, `steigleiter_korb`) führen zu
  Luken in der Decke (`wetterluke`) bzw. zur Mündung mit Podest (`wetterkanal_muendung`). Wer drin ist, sitzt auf einem
  `Platz` mit `kopf` (Kriechhöhe) und `verbirgt` (Zombies sehen ihn nicht), kriecht mit vor/zurück in Blickrichtung
  (`Werk.kriechen`) und steigt am Gitter über einem Raum aus. Zwischen Raum und Kanal blendet es kurz schwarz. Der Kanal
  zeichnet auf der Ebene der Melder (`Raumschlaf.EBENE_MELDER`), keine Lampe der Räume erreicht ihn; eigene Birnen
  brennen, solange jemand drin ist. Ein Platz: im Koop einer zur Zeit.
- **Wasserwerfer im Werkschutz** (`Wasserwerfer`, `werk/wasserwerfer.gd`, `bunker.anker.wasserwerfer`, Paket 9 des Umbaus
  „Langzeitspaß“): Stand mit Treppe zwischen den Brustwehren vor der Waffenkammer (`Werkschutz.STAND`), der Tank in der
  Nordostecke (`Werkschutz.TANK`), ein Schlauch dazwischen. Wer am Schild „bedienen“ drückt, steht auf einem `Platz`, Drehteil
  und Rohr folgen dem Blick (Gier in Weltkoordinaten), die eigene Waffe ruht (`Waffe.ruht`). Schießen = Strahl: jeder Zombie im
  Kegel (`Werk.im_strahl`, Weite bis zur Wand, `WASSER_WEITE`) wird über `Zombie.wegblasen` zurückgedrückt (`wasser_stoss`,
  Elite `WASSER_ELITE`, Bosse gar nicht), bis `WASSER_NAH` m tut er weh (Anteil am Leben eines normalen Zombies der Welle, ohne
  Punkte). Der Tank hält `WASSER_TANK` s Strahl, beginnt zu `WASSER_START` voll und wird am Tank für `WASSER_PREIS` gefüllt
  (Säule im Schauglas, Anzeige „TANK %“ am Schild). Die Pumpe braucht Strom; springen oder E steigt ab. Bild: zwei Kegel mit
  Shader (Kern und Sprühkegel), Nebel entlang des Strahls, Gischt an der Wand, Suchscheinwerfer mit Schatten nur, solange
  jemand oben steht. Modelle in `blender/bunker/zeche_raeume.py` (auch Brustwehr, Wachkameras, Wandflutlicht, Wappen,
  Schlüsselbrett), Klänge in `klang/zecheklang.gd` (`backen.gd -- zeche`: strahl, pumpe, aus, fuellen, klatschen).
- **Schießbahn in der Waffenkammer** (`Schiessbahn`, `werk/schiessbahn.gd`, `bunker.anker.schiessbahn`, Paket 9): Schützenstand
  quer im Raum (`Waffenkammer.STAND_X`, drei Stände auf `BAHNEN`), neun `Klappscheibe`n (`werk/klappscheibe.gd`, Ebene 4 wie
  `Schiessding`, Haken `beschossen`; Kopf ab `KOPF_AB` über der Achse), zwei Hochblenden mit Lichtleisten, Anzeigetafel (Zeit,
  Punkte, Bestwert, Lampen Silber/Gold), Ampel, Kugelfang an der Ostwand, Bestentafel an der Nordwand. Am Startpult kostet ein
  Durchgang `BAHN_PREIS` Punkte; nach `BAHN_VORLAUF` s Countdown klappen `BAHN_DAUER` s lang Scheiben hoch, immer schneller
  (`Werk.bahn_takt`) und kürzer (`bahn_offen`), etwa jede fünfte ist ein Kumpel (`BAHN_KUMPEL_ANTEIL`, nie zwei zugleich,
  `bahn_naechste`). Wertung `bahn_wertung`: Rumpf/Kopf, flinke Treffer mehr, Kumpel kostet. Ab `BAHN_SILBER` fällt ein
  Rohkristall aus dem Pult, ab `BAHN_GOLD` zwei (`bahn_lohn`, je Welle höchstens zwei, `lohn_welle`/`lohn_gezahlt`), die
  Bestenliste hält `BAHN_LISTE` Ergebnisse der Partie (`bahn_eintragen`). Die Glocke ist laut (`Tarnung.laerm`), Treffer aller
  Spieler zählen; braucht Strom. Tests würfeln fest (`wurf_fest`). Modelle in `zeche_raeume.py` (klappscheibe_fuss/_zombie/
  _kumpel, kugelfang, schuetzenstand, bahnpult, blende, bahntafel, bahnampel, bestentafel), Klänge klapp, fall, ping, glocke,
  summer.
- Klänge in `klang/maschinenklang.gd`: `sirene`, `wecker`, `stellmotor`, `kriechen`.
- Sichtkontrolle: `foto.gd kanal=8 kanalblick=-90:-5`, `alarm=3` (Wachanlage scharf), `warte=7` (Wahlschalter),
  `werfer=1.5` (spritzt leer nach Westen) bzw. `werfer=1.5 werferblick=90:-10` (der Spieler steht selbst am Rohr),
  `bahn=2 bahnalle=1 bahnliste=1` (Schießbahn läuft, alle Scheiben oben, Bestenliste gefüllt).

## Rüstwerk (Grubenwehr)

Die Grubenwehr ist die Waffenschmiede des späten Spiels: Das Stimmwerk unten stimmt eine Waffe nur bis Stufe III
(`Waffenleiter.STIMMWERK_BIS`), Stufe IV bis X und alle Mutationen gibt es nur hier.

- **Rüstwerk** (`kaufen/ruestwerk.gd`, Anker `ruestwerk`): Sockel mit Krone in der Raummitte, darin ein Kreisel aus drei
  Ringen, in dem die Waffe schwebt, und sechs Werkzeugarme (Schweißer, Fräse, Bohrer, Nieter, Greifer, Nadel; zwei
  Gelenke, `Ruestwerk.winkel`). Gekauft wird an der Ablage (`kaufen/ruestkauf.gd`: immer die nächste Stufe der Resonanz,
  die die Waffe trägt; Preis aus `Waffenleiter`, Kasse `Ruestwerk.kasse`). Die Show dauert 8 s (`Ruestwerk.aufladen`,
  parallele Tweens): Waffe in den Kreisel, Arme paarweise, Guss durch die Bodenrinne, Schuss aus der Krone, Ausgabe.
  Ab Stufe VII bricht kurz das Netz ein (`Beleuchtung.spannung`), der Lärm lockt über `Tarnung.laerm`. Schläft der
  Bereich mitten in der Show ein, ist die Waffe sofort fertig. Braucht Strom.
- **Schmelze** an der Westwand: Ofen mit Glut, flüssiger Kristall läuft durch die Rinne zum Sockel (ein Shader nach
  Weltkoordinaten, `Ruestwerk.fluss`).
- **Mutationspult** (`kaufen/mutationspult.gd`, Anker `mutationspult`): drei Hebel vor drei Glasröhren. Sie zeigen die
  drei Mutationen des ersten offenen Platzes, dessen Stufe (III, VI, IX) die Waffe erreicht hat; ein Hebel setzt sie,
  kostenlos.
- **Wand der Meisterstücke** (`zeche/meisterwand.gd`, Anker `meisterwand`): 13 Vitrinen an der Nordwand, eine je Waffe.
  Was im Rüstwerk gebaut wurde, leuchtet dort mit Resonanz und Stufe; die letzte Arbeit steht in der Spalte von Trupp 4
  auf der Einsatztafel.
- **Prüfstand** (`kaufen/pruefstand.gd`, Anker `pruefstand`): Stahlplatte zum Beschießen (Ebene von `Schiessding`), die
  Anzeige nennt den Schaden des Treffers und den Schaden je Sekunde.

Modelle in `blender/bunker/ruestwerk.py`, Klänge in `klang/ruestklang.gd` (`backen.gd -- ruest`). Einzeltest:
`nur=ruestwerk_allein`. Sichtkontrolle: `foto.gd ruestwerk=7:3.4 strom=1` (Stufe:Sekunden in der Show, `mutationen=1`,
`treffer=1`).

## Verwaltungs-Grusel (grusel/)

Die Werksleitung wusste Bescheid, und die Zeche erinnert daran. Zahlen, Texte und Wahl ohne Szene in `Verwaltung`
(`grusel/verwaltung.gd`), die Regie ist `Zechengrusel` (`bunker.verwaltung`, außerhalb des Raumschlafs, nur Etage 1,
gewürfelt nur mit `Grubengrusel.an`):

- **Telefone** (`Telefon`, Modelle `wandtelefon`, `wandtelefon_hoerer`): in jedem Raum eins neben der Tür
  (`Zeche.VERWALTUNG`, aufgestellt mit `Zechenbau._telefon`). Eins in 5–26 m klingelt; jede Runde lockt Zombies
  (`Tarnung.locken`). Wer abhebt (E), hört die Werksleitung als Untertitel (`Verwaltung.ANRUFE` der Reihe nach, dann
  Spuk) und bekommt `ANRUF_PUNKTE`; wer es klingeln lässt, verpasst den Anruf (er kommt später wieder).
- **Durchsagen**: Gong aus den zwei nächsten Trichterlautsprechern (`bunker.anker.lautsprecher`, Modell `lautsprecher`),
  dann der Text (`Verwaltung.DURCHSAGEN`: welle, ruhe, boss).
- **Fernschreiber** (`Fernschreiber`, auf dem linken Gerät der Fernmeldezentrale): druckt ein neues Fernschreiben, wenn
  man in der Nähe ist und das letzte gelesen hat; lesen mit E (Notizblatt). Die Befehle von oben, der Reihe nach.
- **Kameras**: Wer nah vor einem Kameraschirm der Zeche steht und hinsieht, sieht sich selbst (Programm `wache` im
  `Bildschirm`) und eine Gestalt, die von hinten näher kommt. Dreht er sich um: kein Signal, niemand da. Bleibt er
  stehen: „HINTER DIR“ und Atem im Nacken.
- Klänge in `klang/gruselklang.gd`: `klingeln`, `gabel`, `gong`, `fernschreiber`, `rauschen`, `stempel`, `kasse`.

## Gegner und Boss der Zeche

- Belegschaft (`ZombieKoerper.ETAGEN[1]`): Angestellte der Werksleitung (Sakko, Krawatte, Brille, mit Aktenordner) und
  Werkschutz in blauer Uniform, dazu weniger Bunkertruppe.
- **Lohnbuchhalter** (`gegner/spezial/lohnbuchhalter.gd`, Spezialgegner der Etage 1): Jeder Treffer, den er landet,
  zieht Punkte ab (`Verwaltung.lohnabzug`), dann flieht er blind und taub. Wer ihn erwischt, bekommt den Lohn mit
  Zuschlag zurück; die Kassette in seiner Hand (Schwachstelle `kasse`) zerschossen gibt das Geld sofort zurück.
- **Betriebsführer Krämer** (`gegner/boss/betriebsfuehrer.gd`, Etagen-Boss, `Bosse.ETAGEN[1]`): Riesenstempel und
  Aktenkoffer. *Bescheid*: Stempelrahmen am Boden, dann fällt ein riesiger Stempel hinein (`Bescheid`, Abdruck
  „ABGELEHNT“). *Durchwahl*: verschwindet in der Leitung und tritt aus einem klingelnden Telefon in der Nähe des Spielers
  wieder heraus (`Zechengrusel.telefon_nahe`). *Kündigung*: Stempelschlag im Umkreis. Stempel zerschossen: er wankt und
  stellt keine Bescheide mehr aus. Helfer: Lohnbuchhalter. Der Schaltwärter bleibt als Art, ist aber kein Etagen-Boss mehr.
- Modelle in `blender/gegner.py`: `stempel`, `aktenkoffer`, `geldkassette`, `aermelschoner`, `aktenordner`, `ehrennadel`.

## Glas zum Zerschießen

`Scheibe` (`maps/baukasten/scheibe.gd`) liegt auf der Ebene der `Schiessding`e (4), dazu eine Sperre nur für den Spieler
(Ebene 16). `klar` und `milch` springen beim ersten Treffer (Klang lockt Zombies über `Tarnung.locken`), `panzer` hält
`TREFFER_PANZER` Treffer, `Scheibe.druck` (Granaten) sprengt alles im Umkreis. Danach kann man durch die leere Scheibe
steigen. Zombies gehen durch Glas, darum steht jede Scheibe auf einer festen Brüstung. Glas gibt es in allen Glasbüros
der Zeche, an den Schaltern der Lohnhalle, in der Wache (Panzerglas), dazu unten in der Probenvitrine des Stimmlabors und
oben an der Reinraumwand im Privatlabor der Chefetage.

## Tests

`teste_zeche` in `tests/test_ablauf.gd`: Scheiben je Etage, alle in Räumen, klares Glas springt beim ersten Schuss und gibt
den Weg frei, Panzerglas hält, Druck sprengt; jeder Raum der Zeche ist zu mehr als der Hälfte begehbar, jeder Kaufpunkt
der Zeche liegt erreichbar am Navigationsnetz. `teste_werk`: Wahlschalter, Lampen zählen, Wettertüren bremsen und gehen
wieder auf, Schlagwetter tötet und gilt einmal je Welle, ohne Strom geht nichts; Alarm, die Anlage erschießt einen
Zombie ohne Punkte; Wasserwerfer (`_teste_wasserwerfer`, einzeln `nur=wasserwerfer_allein`): aufsteigen, Rohr folgt
dem Blick, Strahl drückt einen Zombie zurück und verletzt aus der Nähe ohne Punkte, Tank leer, füllen, ohne Strom still,
absteigen; Schießbahn (`_teste_schiessbahn`, einzeln `nur=schiessbahn_allein`): Strom, Start für Punkte, Countdown, Kopf
vom Stand frei zu treffen, Kumpel kostet, Gold-Lohn einmal je Welle, Bestenliste; Leiter hoch in den Kanal, unsichtbar, über der Grubenwarte wieder hinab. Ohne Szene:
`teste_werk` in `tests/test_logik.gd` (Weg des Kanals über allen Decken, Ausstiege, Kriechen, Regeln). `teste_verwaltung`
(Ablauf): Telefon klingelt, abheben, Untertitel, Punkte, verpasst; Durchsage; Fernschreiber druckt und wird gelesen;
Kamera mit Gestalt und „kein Signal“; Lohnbuchhalter zieht ab und gibt zurück. Betriebsführer in
`teste_bosse_im_testraum`; ohne Szene `teste_verwaltung` in `test_logik.gd`.

## Nächste Schritte

2. ✓ Bahn: Fahrstufen, allein ans Bordgeschütz (Fernhebel), Zahnradrampe von der Brecherhalle in die Wagenhalle.
3. ✓ Maschinen neu: „Kristall rein, Ding raus“ und je Maschine zwei große Meisterstücke.
4. ✓ Mechaniken der Mitte: Grubenwarte steuert die Grube, Werkschutz als Festung, Wetterkanal zum Schleichen.
5. ✓ Verwaltungs-Grusel (Telefone, Durchsagen, Fernschreiber, Kameras), Gegner und Boss der Zeche.
6. Hauptquest hoch und wieder runter, Direktor als Boss, Run Akt 2 mit Gabelungen (Joni: erst Feinschliff der Etagen).

Alle Zahlen und Maße sind geschätzt und nicht probegespielt.

## Klub 09

An der Südwand der Hängebank bringt der Lastenaufzug einen Fahrgast in die Händlerloge. Für die Rückfahrt stehen die zwei überwachten Ausgänge zur Verfügung. Am Tresen direkt auf Bajo schauen. Die Medizin steht rechts. Links gibt es am Spieltisch Blackjack, Rot oder Schwarz, Schmuggelkisten und Grubendruck. Alle Einsätze stammen aus der laufenden Partie.

Zwei Rufpunkte ergeben einen Stern. Ab zwei Sternen verkauft Bajo zwei Umbauten für die aktuelle Waffe. Sein echtes Siegel trägt die 09. Am Tauschtisch einmal nachverhandeln, der zweite Versuch kostet Ruf und sperrt den Tausch für diese Welle.
Pro Welle stehen drei Einsatzorte zur Wahl. Nach sechs Abschüssen im Zielgebiet bei Bajo abrechnen. Der Grubenplan zeigt auch die nächste erreichbare Rohrpost mit Lieferung an. Eine laufende Bestellung kommt in der Folgewelle an.

![Bajo am Tresen, Modellansicht aus Blender](bajo.jpg)

Die Menüs zeigen jeden Handel als Karte: links in Rot, was man gibt, rechts in Grün, was man bekommt, jeweils als Bild mit Zahl
(Punkte, Rohkristalle, Bosskerne, Sterne). Fehlt etwas, ist die Münze links kräftig rot umrandet und die Karte blass; klicken geht
trotzdem und Bajo sagt, was fehlt. Oben stehen die Börse und Bajos Satz, darunter die Reiter Handel, Waren, Aufträge und
Hinterzimmer (mit Schloss unter zwei Sternen), unten die letzte Abrechnung mit Münzen (−2 Kristalle, +550 Punkte). Waren tragen
ihr Siegel als Stempel: 09 echt, 90 gefälscht. Im Casino liegen Blackjack-Karten auf grünem Filz, nach der Runde bleibt das Blatt
liegen.
Bausteine in `markt/auslage.gd` (Münzen, Karten, Knöpfe, Reiter, Spielkarten, Druckuhr), die Bilder zeichnet
`markt/marktbilder.gd` nur aus Linien und Flächen. Die Handgriffe der Maschinen nutzen dieselbe Tafel als Liste.

Für Fotos mit `spiel/tests/foto.gd` gibt es `markt=schieber`, `markt=tausch`, `markt=waren`, `markt=jobs`, `markt=tauschtisch`,
`markt=hinterzimmer`, `markt=casino`, `markt=blackjack` und `markt=runde`.

### Bajos Spielsaal

Hinter der Tresortür in der Westwand der Tiefen Börse liegt der alte Lohntresor, heute Bajos Spielsaal (Raum `spielsaal`,
12 × 9 Rohmaß, über den kurzen Gang `tresorgang` mit der Halle verbunden). Die Tür öffnet sich mit dem Handrad und bleibt offen;
außerhalb des Wellenmodus heißt es „Geschlossene Gesellschaft“. Gebaut von `Saalbau` (`markt/spielsaal/saalbau.gd`, erbt
`Zechenbau`, aufgerufen von `Boersenbau._tresor`), Zahlen ohne Szene in `Saalplan`, Modelle in `blender/bunker/spielsaal.py`,
Klänge in `klang/saalklang.gd` (`backen.gd -- saal`).

- Pokertisch mit vier Clubsesseln, Zombie-Geber (`Geber`: Kopf folgt dem nächsten Spieler) und Zombie-Stammgästen
  (`Pokertisch`, `markt/spielsaal/pokertisch.gd`, `saal.poker`). Am Empfangspult (oder an einem Sessel des leeren Tischs)
  öffnet sich die Tischwahl (Klub-Seiten „tische“/„freier“, `tischwahl.gd`): der freie Tisch mit eigenen Regeln (Buy-in
  5/10/15/20 ◆, Blinds 1/2 oder 2/4, Bedenkzeit 15/30 s, Tempo, Hold'em oder Grubenpoker mit einmal Tauschen) und Bajos
  drei Haustische mit Preis einmal je Partie und Spieler (Lohntüte: Gabe ×1,5; Steigerrunde ab Welle 6: +1 Waffenstufe bis
  IX; Direktorentisch ab Welle 10: Wespe bzw. Schlagwetter und der Direktorenlack). Den Preis gibt es, wenn alle
  Stammgäste pleite sind. Ein Chip ist 1/10 Kristall, Bajo nimmt 10 % vom Topf, höchstens 3 ◆ je Hand; Aufstehen zahlt
  den Stapel aus, ein Treffer lässt aufspringen, die Tor-Uhr lässt die Hand fertig laufen (`letzte_hand`). Regeln, Wertung
  und KI ohne Szene in `Poker` (`poker.gd`), eine Hand mit Seitentöpfen in `Pokerrunde` (Ereignisliste, die der Tisch in
  Spielzeit zeigt); Karten sind 3D-Modelle (`saal_karte`) mit Bildern aus `Kartenbild` (ein Atlas), die eigene Hand hängt an
  der Kamera, das `Pokerpult` (CanvasLayer) nimmt die Züge. Für vier Spieler gebaut: jeder Platz kann ein Mensch sein.
- Blackjack-Tisch mit eigenem Geber (`Blackjacktisch`, `blackjacktisch.gd`, `saal.bj_tisch`): an einen der vier Einsatzringe
  treten (Koop: jeder Ring ein Spieler), am `Blackjackpult` Einsatz 1–20 ◆ wählen, Geben; Karte, Halten, Verdoppeln. Die Bank
  zieht bis 16 und auf weiche 17, kein Teilen, Blackjack zahlt 3 : 2 abgerundet (Regeln ohne Szene in `Blackjack`, mit bester
  Strategie unter 1, `teste_blackjack`). Wegtreten vor dem Austeilen gibt den Einsatz zurück, in der Hand ist er weg; die Tor-Uhr
  lässt die Runde fertig laufen.
- `Grubenrad` an der Nordwand: Kristalle in die Mulden Rot, Grün, Schwarz legen (Stufen 1–20), Hebel wirft an. 20 Felder,
  Rot/Schwarz zahlen doppelt, Grün neunfach (Erwartung 0,9).
- `Druckkessel`: Einsatz wählen, Hahn auf, der Druck steigt; rechtzeitig ablassen zahlt ×0,5 bis ×3,8, wer zu lange wartet,
  verliert den Einsatz (Dampf, lockt Zombies). Beste Strategie unter 0,92.
- `Schmuggelaufzug` in der Westwand: Kiste bestellen, sie kommt versiegelt hoch und enthält halb, gleich oder zweieinhalbfach
  (Erwartung 0,82).

Jedes Gerät hat Hausvorteil, Einsatz 1–20 Kristalle, keine Punkte (siehe `teste_saalplan`). Tests würfeln nicht (`wurf_fest`).
Poker prüfen `teste_poker` (test_logik: Wertung, Seitentöpfe, Rake, KI) und `teste_poker` (test_ablauf: Tischwahl, Hand,
Aufstehen, Lohntüte, Tor-Uhr); Tests setzen Karten über `stapel_fest` und Züge der Gäste über `ki_fest`.
Sichtkontrolle: `foto.gd saal=tuer|eingang|poker|blackjack|rad|kessel|aufzug|sued saalzug=1`, am Tisch
`saal=poker saalzug=1 brett=3|5`, `saal=blackjack saalzug=1`, `saal=tische|lohntuete saalzug=1`.

### Rundgang durch den Bunker

Im Wellenmodus zeigt der Grubenplan die Notrufstationen im geöffneten Teil der aktuellen Etage als kleine Quadrate. Mit eingeschaltetem Guide führt **J** zur nächsten offenen Station, ein zweiter Druck nimmt die Nebenaufgabe wieder aus dem Fokus. Jede Station funktioniert einmal pro Partie und gibt einen Rohkristall. Nach dem zweiten Kontakt einer Etage gibt es einen Stern bei Bajo.

| Kontakt | Anschlüsse in beliebiger Reihenfolge | Bonus beim vierten Kontakt |
| --- | --- | --- |
| Lejla | Kantine, Lazarett, Turbinenhalle, Lokschuppen | 15 zusätzliche maximale Lebenspunkte |
| Mirza | Wagenhalle, Grubenwehr, Markscheiderei, Fernmeldezentrale | Ein Universalschlüssel |
| Vera | Konferenzsaal, Bibliothek, Speisesaal, Privatlabor | 3500 Punkte |

Bei der Ankunft im Klub zum Tresen gehen und auf Bajo schauen. Die Medizin steht separat rechts. Blackjack und die Glücksspiel-Geräte stehen im Spielsaal hinter der Tresortür. Auch der geheime Tisch beim Salon öffnet Blackjack, sobald der einmalige Pot eingesammelt ist. Blackjack lässt sich nach Schließen des Menüs am Tisch fortsetzen.

Der Test `nebenraeume_allein` prüft die Blickauswahl am Tresen und Tisch, die Fenstergrenzen, Mausklicks bei zwei Auflösungen und die einmaligen Belohnungen im Notnetz.

### Orientierung im Wellenmodus

- Beim Einstieg eine Kiste wählen, das erste Tonband anhören und am Brett eine Schichtmarke nehmen. Der goldene Pfeil folgt der nächsten Kurve, die Entfernung bezieht sich auf das markierte Ziel in der Kartenebene.
- **F6** schaltet die Hilfe um. **F7** fixiert die Hauptmission, ein weiterer Druck erlaubt wieder lokale Hinweise.
- **F8** wechselt zwischen Bajo, Empfang der Chefetage und lokalen Aufgaben. Die Route berücksichtigt Strom, Reparatur, Rufknopf und Leitungsausweis. Im Klub zeigt sie bei der Rückkehr zur Story den Ausgang zur Hängebank.
- **J** verfolgt die SOS-Stationen der aktuellen Etage. **H** gedrückt halten, sobald die Abholung verfügbar ist, um zum Ausgang zu finden.
