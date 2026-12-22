# Kristallgrube – die untere Etage (Ebene −3)

Stand: 12.12.2026. Die untere Etage wurde nach 14 Fragerunden mit Joni ganz neu gebaut. Diese Seite hält fest, was die
Grube erzählt, wie sie gebaut ist und was in den nächsten Schritten dazukommt.

## Geschichte
Schacht 9 stieß in der Tiefe auf singende Resonanzkristalle. Um die Fundstelle wurde die Grube gebaut: gefördert im Krater,
gebrochen und sortiert in der Brecherhalle, erforscht im Stimmlabor, verstromt im Kristallreaktor. Die Mutterader am
Kraterboden sang immer lauter. Die letzte Schicht kam nie wieder hoch, der Obersteiger ist mit der Ader verwachsen.
Die Schilder und Zettel in der Grube erzählen das nach und nach (212 Lampen ausgegeben, 0 zurück).

## Grundriss
```
                     [Anzugraum]
                     [Rüstkammer]
  [Brecherhalle] ── [Schachthalle] ── [Lokschuppen]
       |               Balkon               |
  [Stimmlabor] ─ Stollen ─ ( Krater ) ─ Balkon ─ [Kaue] ─ [Kantine]
       |                    Balkon              |
  [Lazarett] ─────── [Kristallreaktor] ─── [Turbinenhalle]
       |        (Kammer K)
  Alter Stollen ── [Fundort]
```
- Ring um den Krater: Schachthalle → Brecherhalle → Stimmlabor → Lazarett → Kristallreaktor → Turbinenhalle → Kaue →
  Schachthalle. Dazwischen rohe Felsstollen (`fels = true` im Plan, gebaut von `Bunker._fels`), in denen das Gleis liegt
  (`BunkerPlan.GLEIS_ROH`, `gleis_punkte()`): ein Rechteck mit runden Ecken, gut 260 m Rundweg.
- Krater (`kaverne = true`, `boden_y = -14`): runde Kaverne, Maße in `BunkerPlan.KRATER_*`, `STEG_*`, `INSEL_*` und noch
  einmal in `blender/bunker/grube.py` (das Modell). Der Steg schraubt sich vom Zugang im Westen einmal herum zum Grund
  (`steg_hoehe`, `steg_punkt`); Kollision aus Quadern in `kristallgrube/krater.gd`. `etage_von` klemmt y < 0 auf Etage 0.
- Balkone ohne Schott (Schachthalle, Kaue, Reaktor): Man sieht in den Krater, deshalb sind diese Bereiche im Raum-Graph
  Nachbarn des Kraters (Raumschlaf: der Krater ist wach, sobald man an einem Balkon steht).
- Die Chefetage teilt ihre Render-Ebenen mit Bereichen der Grube (`BunkerPlan.TEILT`); Schachthalle und Krater teilen nicht.

## Jede Station ist anders
| Station | Hülle | Blickfang und Mechanik | Datei |
|---|---|---|---|
| Schachthalle (Füllort) | gekalktes Ziegelgewölbe, Pflaster | Fördergerüst, Schichtuhr, Markentafel, Anschlägerbude, Glocke | `fuellort.gd` |
| Lokschuppen | Wellblech, Stahlbinder | Grubenlok über der Arbeitsgrube, Akkuladung, Hupe | `lokschuppen.gd` |
| Brecherhalle | Stahlhalle, Werkboden | Brecher mit Schwungrädern, Steigband, Siebtrommel (drehen mit Strom) | `brecherhalle.gd` |
| Stimmlabor | schalltot: Schaumkeile, Leuchtband am Sims | Stimmring zum Anschlagen, Probe 7 | `stimmlabor.gd`, `stimmring.gd` |
| Lazarett | grüne Fliesen | Betten hinter Vorhängen, OP, Grubenwehr, Aufbauspritze | `lazarett.gd` |
| Kristallreaktor | Betonhalle mit Lisenen und Bindern | schwebender Kristall, Zündlanzen mit Lichtbögen, Leitstand | `reaktor.gd`, `funkenstrecke.gd` |
| Turbinenhalle | Klinker, Bogenfenster, Schachbrettboden | Turbosätze, Kranbahn, Schalttafel mit Hauptschalter | `turbinenhalle.gd` |
| Kaue und Kantine | Kacheln | Kleider an Ketten, Brausen, Lampenstube; Theke, Schießbude | `kaue.gd`, `kantine.gd`, `pendel.gd` |
| Alter Stollen, Fundort | Fels, Holzstempel | erste Ader, Barbaraschrein, der tote Hauer | `fundort.gd` |
| Krater | Fels, Kristalladern | Steg, Hängebrücke, Förderinsel, Mutterader, Seilbahnmasten | `krater.gd` |

Gemeinsames Werkzeug steht in `grubenbau.gd` (`Grubenbau` erbt `Einrichtung`): `_viele`/`_viele_req` (MultiMesh),
`_staebe`, `_seil`, `_kristall`, `_schein` (Licht, das immer brennt), `_lisenen`, `_binder`, `_felswaende`, `_dreher`
(`dreher.gd`: dreht sich, läuft mit dem Strom an), `_klotz` (Kollision), `_sperre` (nur Spieler). Die Modelle bauen
`blender/bunker/grube.py` (Krater, Fels, Kristalle, Gleis, Lok 9 und Hunte), `bahn.py` (Grubenbahn, Weiche, Kran, Gondel) und `stationen.py` (Maschinen und Möbel der Stationen).
Neue Stoffe in `Stoffe`: `fels`, `ziegel`, `pflaster`, `wellblech`, `kristall`.

Klang: `schalltot = true` am Raum nimmt Hall und Schusshall weg (`Klangregie.hall_fuer`); Böden `klinker`, `kachel`
klingen wie Fliesen, `ziegel` wie Beton, `fels` nass (`Boden.aus_plan`).

Anker (`bunker.anker`): `draisine`, `markentafel`, `lampenstube`, `theke`, `erste_ader`, `mutterader`,
`seilbahn_nord`, `seilbahn_sued`, `seilbahn_insel`, `bruecke_insel`, `bruecke_steg`, `stimmring`, `reaktorkristall`,
`reaktorfunken`, `turbokupplung`.

## Fahrzeuge (`spiel/fahrzeuge/`)
- **Gleisnetz** (`bahnnetz.gd`, ohne Szene): der Ring (`BunkerPlan.gleis_punkte`) und Abzweige, die an einer Weiche abgehen
  und am Prellbock enden. Ein Ort ist (gleis, s). „Vor“ ist der Umlaufsinn des Rings (im Uhrzeigersinn von oben); das
  Werkstattgleis im Lokschuppen (`BunkerPlan.werkstattgleis`) erreicht man rückwärts fahrend, das Gleis zur Zeche
  (`BunkerPlan.rampengleis`, Gleis 2) vorwärts: Es zweigt im Nordwesten der Brecherhalle ab, steigt die Zahnradrampe
  hinauf und endet in der Hängebank neben dem Förderkorb. Auf der Rampe liegt eine Zahnstange (`Bahnnetz.zahnstange`,
  `zahn` am Abzweig); `lage` neigt die Bahn mit dem Gleis.
- **Grubenbahn** (`grubenbahn.gd`, Zahlen in `bahnwerte.gd`): Baukasten aus `blender/bunker/bahn.py` (Fahrwerk, Radsätze,
  Wippe, Fahrhebel, dazu die Ausbauteile). Bewegt sich im Physikschritt entlang des Netzes; das Deck ist ein bewegter Körper
  (wer frei darauf steht, fährt mit). Plätze sind `Platz`-Knoten: Der Spieler hängt fest daran (`Spieler.platz`,
  `Spieler._mitfahren`), sein Blick dreht mit der Kurve. Eingaben am Platz: vor/zurück = Fahrhebel (Fahrer; der Schütze
  nur, wenn der Fahrerplatz leer ist: `fernhebel()`, so fährt man allein und schießt dabei), links/rechts = Platz
  wechseln, springen = absteigen. Fahrstufen: `Bahnwerte.RASTEN` = 4 je Richtung (`STUFEN`: Schritt, halbe, Dreiviertel,
  volle Fahrt), der Hebel bleibt stehen. Anzeige unten in der Mitte: `fahranzeige.gd` (Stufe, Tempo, Tasten).
  Auf der Zahnstange greift das Treibzahnrad (`bahn_zahnrad`): höchstens `ZAHN_TEMPO`, ohne Antrieb hält es die Bahn fest.
  Hindernisse: Schotte quer zum Gleis, auch auf Abzweigen (`sperren` mit gleis, frei erst, wenn die Platte oben ist: `Schott.durchfahrt_frei`), Prellbock,
  Zombies und Spieler vor der Spitze (`Bahnwerte.rammen`). Steht sie trotz Fahrhebel, nennt `halt_grund` den Grund und die
  Anzeige zeigt ihn („Schott geschlossen“). Lärm über `Tarnung.laerm` (besetzt) bzw. `locken` (leer).
- **Ausbau** (`lokwerkstatt.gd`): vier Teile (`Bahnwerte.AUSBAU`) unter der Kranbahn, je ein Kaufpunkt am Teil. Die Bahn muss
  auf dem Werkstattgleis ungefähr unter dem Kran stehen; die Werkstatt hält sie fest, zieht sie zurecht (`rangieren`) und der
  Kran setzt das Teil auf (`Grubenbahn.ausbauen`). Akku: fährt ohne Fahrer, schneller, leiser. Räumer: rammt ohne
  Fahrtverlust. Scheinwerfer: Spot in Fahrtrichtung. Bordgeschütz (`bordgeschuetz.gd`): folgt dem Blick des Schützen, die
  eigene Waffe ruht (`Waffe.ruht`), Hitze statt Munition.
- **Weiche** (`weiche.gd`): Hebel (E) oder Schuss auf die Laterne; verriegelt, solange die Bahn darauf steht. Zwei
  Weichen: Werkstatt (Lokschuppen) und Zeche (Brecherhalle, Anker `weiche_zeche`).
- **Zahnradrampe** (`maps/bunker/kristallgrube/rampe.gd`, Klasse `Rampe`): Schrägstollen von der Nordwand der Brecherhalle
  in die Südwand der Wagenhalle, 12 m Höhe auf 30,8 m (`BunkerPlan.rampe_y`, 43 %, unten und oben ausgerundet). Räume
  `rampe` (Etage 0) und `rampe_oben` (Etage 1) gehören zur Brecherhalle und haben `rampe = true` (keine Hülle aus
  `Bunker._raum`). Boden, Wände und Firste als Netze, Kollision als geneigte Platten (Navigation: Zombies kommen hinauf),
  Treppe mit Handlauf an der Westwand, Stahlbögen, Zahnstange (Blender `zahnstange`), Lampen, Rohre. Oben das Schott
  Brecherhalle–Wagenhalle (im Run gesperrt), die Rampensignale (`rampensignal`, unten und neben dem Schott) zeigen rot,
  bis es offen ist (`Rampe.signal_stellen`, verbunden in `Fuhrpark`).
- **Seilbahn** (`seilbahn.gd`): Gondel auf dem östlichen Tragseil (`Seilbahn.seil`, der Krater zieht seine Seile nach
  denselben Zahlen), Halte Nord, Insel, Süd. Hebel am Fahrstand: einsteigen und abfahren, sonst rufen. Vier Plätze, am Ziel
  steigen alle aus. Mit Strom 3,4 m/s, ohne an der Handwinde 1,3 m/s.
- `fuhrpark.gd` stellt beides nach den Schotten auf (außerhalb der Einrichtung: Fahrzeuge schlafen nicht mit einem Raum,
  sie blenden sich selbst aus). Im Bunker: `bunker.bahn`, `bunker.seilbahn`; Anker `bahnnetz`, `lokwerkstatt`,
  `weiche_werkstatt`, `weiche_zeche`, `rampe`, `seilbahn_pulte`.
- Koop: Die Plätze (2 auf der Bahn, 4 in der Gondel) tragen je einen Spieler; die Eingabe am Platz liest bisher nur den
  einen lokalen Spieler.
- Sichtkontrolle: `foto.gd bahn=akku,pflug,licht,geschuetz bahnort=1:9.8 sitz=schuetze kran=pflug:6 gondel=nord gondelfahrt=insel:3`,
  Rampe: `weiche=zeche bahnort=2:30 ansichten=rampe:-38.3:-11:0:14:2.0`.

## Schicht: Marken und Stationsmaschinen (`spiel/schicht/`)
- **Marken** (`Grubenmarken`, `Markenbrett` an der Südwand der Schachthalle, Anker `markenbrett`): sechs Rollen, jede mit
  Startausrüstung (nur einmal), einer Gabe (geht beim Tausch wieder weg) und einem Fach, dessen Maschine für sie ein Viertel
  billiger läuft. Erste Marke frei, Tausch 1500. Im Koop soll jede Marke nur einmal vergeben sein
  (`Grubenmarken.hindernis(..., vergeben)` ist dafür vorbereitet, heute ist die Liste leer).
- **Zweige** (`Zweige`): je Station eine `Stationsmaschine` (Anker `maschine_<zweig>`, aufgestellt mit
  `Grubenbau._maschine`). Im Wellenmodus haben sie zwei Bedienpunkte.
  - **Meisterstück**: Anwerfen kostet Punkte (`Zweige.PREIS`, das zweite `+ PREIS_SCHRITT`, Nachlass der Marke) und
    Rohkristalle (`Zweige.KRISTALLE`: 3, dann 5). Nach der Show springen die äußeren Klappen auf: links das erste, rechts das
    zweite Meisterstück des Zweigs (`Zweige.angebot`, Gefertigtes bleibt zu). Zwölf Meisterstücke (`Zweige.AUSBAUTEN`), jedes
    bündelt zwei bis drei Wirkungen (`wirkungen`, die früheren Einzelausbauten); das Schichtwerk fragt `hat(wirkung)`.
    Gefertigte sitzen als glühende Kristalle auf einer Ledermanschette am rechten Ärmel (`Anzug.zeichen`, `Haende._meisterzeichen`).
  - **Handgriff** am äußeren Rand des Pults. Eine Aktion kostet einen Kristall. Treffer und Abbruch vor dem Abschluss kosten nichts. Die Schicht läuft weiter.
    Der Fallhammer härtet die aktuelle Waffe bis Stufe fünf. Pro Zwei-Sekunden-Fenster ist ein Schlag möglich. Unter zwei guten Schlägen bleibt ein Materialfehler bis zur nächsten guten Schmiedung.
    Im Klangbad eine bestehende Resonanz wählen und die Anzeige bei 50 Prozent halten. Ein Fehlton macht Lärm.
    Die Blutwäsche kostet zusätzlich maximales Leben für maximal zwei Mutationen. Der Umformer belegt zwei bis fünf Plätze je nach Welle. Ohne Strom ruhen diese Gaben.
    Die Lampenstube erfordert eine Marke. Ein Farbwechsel ersetzt die vorherige Gabe.
    In der Zündkammer gibt es ab 60 und 90 Prozent mehr Punkte. Der Berstdruck wechselt.
  - Die sechs Verbrauchsartikel aus `Zweige.DINGE` verkauft Bajo im Klub 09. Meisterstücke bleiben auch ohne Strom verfügbar.
- **Rohkristalle** (`Schichtwerk.kristalle`, im Schichtzettel): brechen aus den **Drusen** (`Druse`, Gruppe `drusen`; die
  leuchtenden Wanddrusen am Steg und drei im Alten Stollen, gesetzt mit `Grubenbau._druse`): drei Schüsse oder Schläge
  (Ebene 4), dann bleibt ein Stumpf, ein Kristall springt heraus (`Rohkristall`, zieht zum Spieler), das Splittern lockt
  Zombies; zur nächsten Welle wachsen sie nach. Dazu fallen sie von Zombies der Grube (`Zweige.FUND_*`: selten, Spezialgegner
  oft, Bosse drei). Tests und Fotos schalten die Funde mit `Schichtwerk.funde_an = false` ab.
- **Schichtwerk** (`bunker.schicht`): hält Marke, Meisterstücke, Rohkristalle und Dinge auf Zeit und wendet sie an.
  Sofortwirkungen in `_wirkung_anwenden`, der Rest hängt an Kills, Treffern, Wellen und am Takt (`_kill`, `_verletzt`,
  `_welle_beginnt`, `_physics_process`). Die Haken in fremden Ordnern sind kleine Stellschrauben (z. B.
  `Granaten.radius_faktor`, `Gesundheit.verzoegerung`, `Spieler.nahkampf_faktor`, `Stimmring.pause_faktor`,
  `Grubenbahn.tempo_faktor`, `Anzug.zeichen`). Klänge `druse`, `bruch`, `trichter`, `kristall` in `Maschinenklang`.
- Alle Zahlen (Preise, Stärken, Fundraten) sind geschätzt und nicht probegespielt.
- Sichtkontrolle: `foto.gd maschine=eisen:offen maschinenweite=1.5 maschinenblick=1 maschinennick=-32` (Meisterstücke),
  `maschine=eisen:griff` (Handgriff), `meister=kristallmantel,kammerton` (Ärmel), `druse=1` (Drusen gebrochen),
  `marke=steiger brett=2.4`.

## Grusel (`spiel/grusel/`)
- **Verwest und zerfetzt**: Die Belegschaft der Kristallgrube ist verwest (`werte.verwest`, die Regie setzt es für Etage 0):
  graue, fleckige Haut, schwarze Augenhöhlen mit einem Rest Glut, hängender Kiefer, die Kluft verblichen und in Fetzen,
  Rippen und Knochen in den Rissen. Der kantige Pixel-Stil bleibt: `ZombieKoerper.verwesen` färbt die Sorte um,
  `Blockmaler._verwest` und `_gesicht_verwest` malen den Rest; der Bau liegt je Sorte unter „sorte+verwest“ im Speicher.
  Oben im Bunker sehen die Zombies aus wie bisher.
- **Totstellen und Lauern** (`Zombie.lauern`, `aufwachen`; `Lauern` hängt als Wächter am Zombie): Ab Welle 2 legt die
  `Grubengrusel`-Regie zu Beginn jeder Welle Zombies in offene Räume der Grube, nie im Blick eines Spielers, nie am Gleis
  oder vor einem Einstieg (`Grusel.platz_taugt`, höchstens `LAUER_MAX` zugleich). Der **Liegende** liegt wie eine Leiche
  (man steigt über ihn) und springt auf, wenn jemand vorbeigeht; geduckt kommt man näher heran und kann ihn im Liegen
  erledigen. Der **Stehende** steht reglos an einer Wand, meist mit dem Rücken zum Raum, und stürmt los, sobald ihn das
  Licht einer Helmlampe trifft (`Grusel.im_kegel`, freie Sicht) oder jemand ihn fast berührt. Lärm gleich nebenan und
  Treffer wecken beide. Lauernde zählen erst zur Welle, wenn sie wach sind (`Regie.lauerer_anmelden`); ihr Tod zählt
  immer als Kill. Im Run kommen sie mit jedem Abschnitt von Akt 1.
- **Grubenlampe**: Vom Start weg trägt jeder eine einfache Lampe am Helm (`Spieler.grubenlampe_nehmen`, Aktion „lampe“):
  ohne Akku, schwächer und enger als die Kopflampe (`Kopflampe.GRUBENLAMPE`). Die erste Schichtmarke macht sie voll
  (`Kopflampe.voll_machen`), das Anzugmodul „Kopflampe“ rüstet sie auf. Ihr Licht verrät einen wie bisher – und weckt, was im Dunkeln steht.
- **Schreckmomente** (dosiert: alle 45 bis 95 Sekunden höchstens einer, nur Klang, nie Schaden): `Grusel.schreck_fuer`
  wählt nach der Lage. Zombies nah, aber ahnungslos: **Stille** (Welt und Musik sinken weg, dann schwillt ein Sog an und
  reißt ab; wer in der Nähe sucht, kommt nachsehen). Im Dunkeln: **Atem im Nacken** (dicht hinter dem Ohr, die Lampe
  zuckt) oder **Flüstern** von hinten. Sonst Flüstern oder **Klopfzeichen** aus dem Berg (dreimal, Pause, dreimal). Mitten
  im Kampf kommt keiner.
- **Lebendige Grube** (`Grubenereignis`, alle 70 bis 130 Sekunden eines, nie zwei zugleich): **Steinschlag** (es rieselt
  gut zwei Sekunden von der Firste, dann fallen Brocken: 35 Schaden, Zombies darunter sind erschlagen, weithin zu hören),
  **Grubengas** (eine gelbgrüne Wolke kriecht am Boden und zehrt; ein Schuss hinein oder eine Granate lässt sie
  verpuffen und reißt mit, was darin steht), **Kristallsingen** (ein leuchtender Kristall in der Nähe singt neun
  Sekunden: Zombies taumeln benommen zu ihm hin und bleiben vor ihm gebannt stehen), **Wasser** (am Kratergrund steigt es
  auf gut einen halben Meter, alle waten langsam). Wo was kommt, wählt `Grusel.ereignis_fuer` (im rohen Fels öfter
  Steinschlag, Wasser nur am Grund, Singen nur bei Kristallen).
- **Strom-Show**: Beim Hauptschalter springt das Licht Station für Station an, vom Generator in der Turbinenhalle aus um
  den Ring (`Beleuchtung.verzug_fuer`, `strom_kommt`); in jeder Station schlägt hörbar ein Schütz ein.
- Klänge gebacken in `klang/gruselklang.gd` (`backen.gd -- grusel`). Stellschrauben in fremden Ordnern: `Zombie.bremse`,
  `Spieler.tempo_faktor`, `Beleuchtung.verzug_fuer`, `Grubenereignis.funke` (Granate). Tests schalten das Gewürfelte mit
  `Grubengrusel.an = false` ab (`foto.gd` ebenso) und lösen gezielt aus: `test_ablauf.gd -- nur=grusel_allein`.
- Alle Zahlen (Abstände, Pausen, Schaden) sind geschätzt und nicht probegespielt.
- Sichtkontrolle: `foto.gd gegner=kumpel verwest=1 lauern=mix`, `lauerer=x:z:gier:liegt` oder `lauerer=kaue:3`,
  `grubenlampe=1`, `ereignis=grubengas ereignisort=x:z ereigniszeit=4`.

## Geschichte: Der Chor (`spiel/quest/chor.gd`, `chorwerk.gd`)

Der Direktor hat Schacht 9 zum Sender umgebaut. Um 06:00 singt die Mutterader über den Förderturm, und alles im Umkreis
von 200 km wird zu dem, was unten herumläuft. Lejla funkt von der Hängebank (Text in der Zielleiste).

- **Freiwillig**: Die Geschichte schläft, bis jemand am Grubenfunk in der Schachthalle (`quest/grubenfunk.gd`, an der
  Wandvorlage neben dem Markenbrett) Lejlas Ruf annimmt (`Chorwerk.annehmen`). Vorher: kein Pegel, kein Funk, keine
  Kapitelziele, die Wellen laufen wie von der Regie gestellt, der Hauptschalter gibt direkt Strom, die Zielleiste zeigt
  „Freie Schicht“ (`Grubenplan._frei`). Wer mit Strom abhebt, bekommt Kapitel 1 ohne Turbine (gleich der Obersteiger).
- **Chor-Pegel** (oben am Rand, `ui/chorpegel.gd`): Start 02:48, jede geschaffte Welle +5 %, jedes Kapitel −25 %.
  Über dem Startwert bis +40 % Gegner je Welle und +60 % Leben. Voll (06:00) = Chorwelle: alle sprinten, +50 % Gegner,
  danach fällt der Pegel auf 85 %. Keine Niederlage, nur Druck.
- **Kapitel 1 „Blackout“** (unten): Startkiste → Hauptschalter in der Turbinenhalle → Turbine 45 s halten (niemand in der
  Halle = sie läuft langsam zurück, die Grube schickt nach) → Strom Station für Station → Obersteiger Vollrath. Belohnung:
  Bordgeschütz der Grubenbahn umsonst, Pegel fällt. Die letzte Schicht ruft Vollrath danach nicht noch einmal.
- **Kapitel 2 „Rollende Festung“** (Mitte): Kristallbombe am Kristallreaktor auf die Grubenbahn laden (Bahn muss dort
  halten), über die Weiche in der Brecherhalle die Zahnradrampe hinauf bis in die Hängebank. Zombies an der Fracht
  (7 je Sekunde und Zombie) und eigene Treffer (halbe Wucht) setzen ihr zu; bei 0 platzt sie (Explosion, Pegel +10 %,
  neue Bombe am Reaktor). Oben die Grubenwarte übernehmen und 30 s halten, dann der Betriebsführer. Belohnung:
  Selbstschuss im Werkschutz und Wettertüren umsonst, ohne Sperre je Welle.
- **Kapitel 3 „Der Sender“** (oben): mit dem Ausweis aus der Grubenwarte im Förderkorb zur Chefetage. In der Direktion
  steht der `Sendemast` (`quest/sendemast.gd`, immer da, gebaut von `Chefetage._direktion`, Anker `sendemast`; glimmt
  nur, bis das Kapitel ihn weckt). Betritt jemand die Direktion, pulst er: alle 20 s (der erste nach 8 s), 3 s vorher
  lädt er hörbar auf. Wer die Kristallsäule sieht (Strahl auf Ebene 1), bekommt 30 Schaden und der Pegel +2 %;
  hinter Wänden oder geduckt hinter dem Schreibtisch ist man in Deckung. Drei Verstärker an den Wänden (je 600,
  Treffer über `Schiessding.melden`) zerschießen, dann steigt der Direktor als Gastgeber aus dem Mast. Belohnung:
  Der Sender stimmt die Waffe in der Hand eine Resonanzstufe höher (ohne Resonanz eine zufällige in Stufe I, volle
  Stufe II = 10 000 Punkte).
- **Kapitel 4 „Herz + Ausfahrt“** (Finale, unten): hinab in den Krater; wer waagerecht näher als 16 m an der Mutterader
  steht, weckt sie (`Questwerk.ader_wecken`, Kampf wie in der letzten Schicht). Ist ihr Herz zerschlagen, hängt die
  Kristallbombe unter dem Ausleger der Haspel, am Rand der Insel stehen zwei Punkte: **Bombe scharf machen** oder
  **Prämie annehmen** (50 000 Punkte). Scharf = 90 s, bis dahin müssen alle Lebenden mindestens auf der Zeche stehen
  (Förderkorb). Drei Enden mit eigenem Endbild (`statistik.ende_titel`): **Die Grube schweigt** (rechtzeitig oben, das
  Zählwerk zeigt 5), **Prämie ausgezahlt** (der Chor singt trotzdem, „Durchlauf 4“), **Ihr singt mit** (zu spät). Im
  Finale ruft die letzte Schicht keinen eigenen Sieg aus (`Chorwerk.uebernimmt_sieg`).
- **Später:** Durchläufe als neue Partie mit mehr Druck, Geheimbefehl im Koop, echte englische Stimmen.

## Quest: Die letzte Schicht (`spiel/quest/`)
Die Geheimquest der Kristallgrube. Niemand sagt einem, dass es sie gibt: Wer ein Tonband abspielt, ist ihr auf der
Spur, ab dann steht sie im Schichtzettel. Am Ende steht ein **Sieg** (die Partie endet mit eigenem Endbild).

- **Geschichte:** Schicht 3 unter Obersteiger Vollrath hat die Mutterader angebohrt, die Ader hat geantwortet. Vollrath
  hat sie mit einem Eisenpfropfen verschlossen und die Haspel verriegelt. Sechs Tonbänder (`LetzteSchicht.BAENDER`:
  Schachthalle, Brecherhalle, Stimmlabor, Lazarett, Kaue, Fundort) erzählen das mit Untertiteln (`ui/tonbandtext.gd`)
  und nennen dabei die Zahlen dieser Partie.
- **Ablauf** (`LetzteSchicht.Schritt`, Logik ohne Szene in `letzte_schicht.gd`, geführt vom `Questwerk` = `bunker.quest`):
  1. *Suchen:* Bänder hören (Punkte beim ersten Mal).
  2. *Einstellen:* drei Schieber (`Stellrad` in Brecherhalle, Turbinenhalle, Kristallreaktor) auf die Stellung vom Band
     drehen (1 bis 5, nach 5 kommt 1). Stehen alle drei, rasten sie ein.
  3. *Rätsel:* vier Klangstäbe im Stimmlabor (`Klangstab`, auch anschießbar) in der Folge vom Band schlagen. Eine falsche
     Folge gibt einen Misston, den die Grube hört (`Tarnung.laerm`), und beginnt von vorn.
  4. *Verteidigen:* Die Haspel auf der Förderinsel läuft 60 Sekunden, aber nur, solange jemand bei ihr steht (sonst
     läuft das Seil langsam zurück). Auf dem Steg stehen Tote auf und stürmen zur Insel, bei der Hälfte kommt ein
     Schichtführer. Der Pfropfen steigt am Seil aus der Ader.
  5. *Obersteiger:* Vollrath steigt mit herauf (Boss, `gegner/boss/obersteiger.gd`): Kristallsaat (Sporne dort, wo man
     gleich steht, mit Vorwarnung), Schichtruf (Tote stehen um ihn auf und fallen mit ihm), bei zwei Dritteln und einem
     Drittel fährt er in den Fels und bricht woanders heraus. Schwachstelle: der Kristall in seinem Rücken.
  6. *Mutterader* (`mutterader.gd`, am Kratergrund): drei Phasen (Farbe wechselt, auch am großen Kristall). Das Herz
     ist von einer Schale umschlossen; erst wenn die drei `Adernknoten` am Grund zerschlagen sind, liegt es 14 Sekunden
     frei. Je Phase fällt es höchstens bis zur Schwelle (66 %, 33 %). Angriffe: Kristallsaat, Pulswelle (Ring über den
     Grund, drüber springen), Brut aus dem Grund; in der letzten Phase steigt das Wasser. Granaten treffen Knoten und
     Herz (`Mutterader.druck`). Solange sie kämpft, ruhen die Wellen (`Regie.endkampf`).
  7. *Sieg:* Die Kristalle der Grube verlöschen, `Regie.sieg` beendet die Partie; 30 Kernsplitter dazu.
- **Zwischenbosse:** Der Schichtführer (`gegner/boss/schichtfuehrer.gd`, treibt Zombies im Umkreis an; fällt er, stocken
  sie) führt in der Kristallgrube auch die Wellen 3, 8, 13 … an (`Wellen.ist_zwischenwelle`).
- **Bau:** `questbau.gd` stellt die Geräte am Ende von `Kristallgrube.alles()` auf (Plätze als Konstanten dort) und
  legt sie in `bunker.anker.quest`. Modelle in `blender/bunker/quest.py`, Ausrüstung der Bosse in `blender/gegner.py`,
  Klänge in `klang/questklang.gd` (`backen.gd -- quest`).
- **Koop:** Wer bei der Haspel steht und wen die Ader angreift, läuft über `Questwerk.alle_spieler()`.
- Im Run gibt es die Quest nicht (die Geräte bleiben stumm).
- Alle Zahlen (Leben, Pausen, Schaden, Dauer der Haspel) sind geschätzt und nicht probegespielt.
- Sichtkontrolle: `foto.gd quest=band:2`, `quest=haspel:0.6`, `quest=obersteiger`, `quest=ader:2:offen` (auch `:puls`,
  `:saat`), `quest=sieg`, dazu `questzeit=2.0`; Bosse einzeln mit `gegner=obersteiger,schichtfuehrer gegnerraum=kantine`.

## Anzugraum (`maps/bunker/ruestkammer.gd`, `kaufen/`)

Der Anzugraum hinter der Rüstkammer (22,4 × 15,4 m, 7 m hoch) ist ein Hauptort der Partie: Hier wächst der Anzug.

- **Anzuggerüst** (`Anzuggeruest`) in der Achse vom Eingang, unter dem Lichtring: Plattform, zwei Säulen, ein Ring mit
  vier Werkzeugarmen (Schweißer, Greifer, Taster, Schrauber). Wer hineintritt, wird erkannt (die Arme senken sich ein
  Stück). Beim Laden des Prallschilds (Kaufpunkt in der Mitte) fahren die Arme aus und arbeiten 2,8 s am eigenen Anzug:
  Lichtbogen, Funken, Schrauber, am Ende die Freigabe. An der rechten Säule die Mark-Leiter (I bis V).
- **Anzugstation** dahinter an der Nordwand: wie bisher sechs Module in Vitrinen, jetzt im Gehäuse aus Blender.
- **Röhren Mark II bis V** links und rechts der Station: Schubdüsen, Schulterdrohne, Schildkuppel, Überladung, jede mit
  dem Anzug samt Ausbausätzen hinter Milchglas und rotem Licht, bis `Anzugstation.mark_setzen` die Stufe freigibt.
- **Prüfstrecke** im Westen (`Pruefstrecke`): 9 m Bahn mit drei Lichttoren und Prallwand, die Zeittafel stoppt jeden Lauf
  und merkt sich die Bestzeit der Partie. An der Südwand der **Schubstand** (`Schubstand`): Probelauf der Düsen am Pult,
  laut (lockt Zombies), danach kühlen sie 6 s.
- **Drohnen-Dock** im Osten (`Drohnendock`): Die Schulterdrohne lädt im Ring, hebt ab und schaut dem nach, der näher kommt.

Die Mechanik der Stufen (Paket „Anzug Mark II–V“) setzt auf den Haken auf: `mark_setzen`, `geruest.aufruesten` und
`show_fertig`, `geruest.markkauf`, `Drohnendock.kauf`/`abgeben`, `Schubstand.zuenden`, `Pruefstrecke.gemessen`.
Sichtkontrolle: `foto.gd anzugraum=show:1.5 | show:1.2:innen | schub | dock | lauf | mark:3`.

## Was noch kommt
1. ✓ Neuer Grundriss: Krater, Stollen, Stationen mit eigenen Hüllen, Blender-Modelle; alles Bestehende umgezogen.
2. ✓ Grubenbahn (selbst fahren: Fahrhebel, Weiche, erst Handdraisine, dann Lok mit Räumer, Scheinwerfer, Bordgeschütz;
   Fahrer- und Schützenplatz) und Seilbahn über den Krater: siehe „Fahrzeuge“.
3. ✓ Schichtmarken am Markenbrett (sechs Rollen, die sich im Koop ergänzen), je Station eine Maschine mit eigenem Zweig
   (1 aus 3): siehe „Schicht“. Run-Modus mit Weggabelungen (West über Brecherhalle und Stimmlabor, Ost über Kaue und
   Turbinenhalle): `doku/run-modus.md`.
4. ✓ Grusel: Zombies verwest und zerfetzt, Totstellen und Lauern, dosierte Klänge; lebendige Grube (Steinschlag, Grubengas,
   singende Kristalle, steigendes Wasser), Strom-Show, Grubenlampe am Helm: siehe „Grusel“.
5. ✓ Geheimquest „Die letzte Schicht“, Zwischenbosse, Finale an der Förderinsel (Obersteiger, dann Mutterader) mit Sieg:
   siehe „Quest“.

Alles wird für vier Spieler mitgedacht (Endziel: Koop zu viert).
