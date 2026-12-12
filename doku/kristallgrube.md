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
  Werkstattgleis im Lokschuppen (`BunkerPlan.werkstattgleis`) erreicht man rückwärts fahrend.
- **Grubenbahn** (`grubenbahn.gd`, Zahlen in `bahnwerte.gd`): Baukasten aus `blender/bunker/bahn.py` (Fahrwerk, Radsätze,
  Wippe, Fahrhebel, dazu die Ausbauteile). Bewegt sich im Physikschritt entlang des Netzes; das Deck ist ein bewegter Körper
  (wer frei darauf steht, fährt mit). Plätze sind `Platz`-Knoten: Der Spieler hängt fest daran (`Spieler.platz`,
  `Spieler._mitfahren`), sein Blick dreht mit der Kurve. Eingaben am Platz: vor/zurück = Fahrhebel (nur Fahrer),
  links/rechts = Platz wechseln, springen = absteigen. Anzeige unten in der Mitte: `fahranzeige.gd`.
  Hindernisse: Schotte quer zum Ring (`sperren`, frei erst, wenn die Platte oben ist: `Schott.durchfahrt_frei`), Prellbock,
  Zombies und Spieler vor der Spitze (`Bahnwerte.rammen`). Steht sie trotz Fahrhebel, nennt `halt_grund` den Grund und die
  Anzeige zeigt ihn („Schott geschlossen“). Lärm über `Tarnung.laerm` (besetzt) bzw. `locken` (leer).
- **Ausbau** (`lokwerkstatt.gd`): vier Teile (`Bahnwerte.AUSBAU`) unter der Kranbahn, je ein Kaufpunkt am Teil. Die Bahn muss
  auf dem Werkstattgleis ungefähr unter dem Kran stehen; die Werkstatt hält sie fest, zieht sie zurecht (`rangieren`) und der
  Kran setzt das Teil auf (`Grubenbahn.ausbauen`). Akku: fährt ohne Fahrer, schneller, leiser. Räumer: rammt ohne
  Fahrtverlust. Scheinwerfer: Spot in Fahrtrichtung. Bordgeschütz (`bordgeschuetz.gd`): folgt dem Blick des Schützen, die
  eigene Waffe ruht (`Waffe.ruht`), Hitze statt Munition.
- **Weiche** (`weiche.gd`): Hebel (E) oder Schuss auf die Laterne; verriegelt, solange die Bahn darauf steht.
- **Seilbahn** (`seilbahn.gd`): Gondel auf dem östlichen Tragseil (`Seilbahn.seil`, der Krater zieht seine Seile nach
  denselben Zahlen), Halte Nord, Insel, Süd. Hebel am Fahrstand: einsteigen und abfahren, sonst rufen. Vier Plätze, am Ziel
  steigen alle aus. Mit Strom 3,4 m/s, ohne an der Handwinde 1,3 m/s.
- `fuhrpark.gd` stellt beides nach den Schotten auf (außerhalb der Einrichtung: Fahrzeuge schlafen nicht mit einem Raum,
  sie blenden sich selbst aus). Im Bunker: `bunker.bahn`, `bunker.seilbahn`; Anker `bahnnetz`, `lokwerkstatt`,
  `weiche_werkstatt`, `seilbahn_pulte`.
- Koop: Die Plätze (2 auf der Bahn, 4 in der Gondel) tragen je einen Spieler; die Eingabe am Platz liest bisher nur den
  einen lokalen Spieler.
- Sichtkontrolle: `foto.gd bahn=akku,pflug,licht,geschuetz bahnort=1:9.8 sitz=schuetze kran=pflug:6 gondel=nord gondelfahrt=insel:3`.

## Schicht: Marken und Stationsmaschinen (`spiel/schicht/`)
- **Marken** (`Grubenmarken`, `Markenbrett` an der Südwand der Schachthalle, Anker `markenbrett`): sechs Rollen, jede mit
  Startausrüstung (nur einmal), einer Gabe (geht beim Tausch wieder weg) und einem Fach, dessen Maschine für sie ein Viertel
  billiger läuft. Erste Marke frei, Tausch 1500. Im Koop soll jede Marke nur einmal vergeben sein
  (`Grubenmarken.hindernis(..., vergeben)` ist dafür vorbereitet, heute ist die Liste leer).
- **Zweige** (`Zweige`): sechs Zweige mit je fünf Ausbauten, je Station eine `Stationsmaschine` (Anker `maschine_<zweig>`,
  aufgestellt mit `Grubenbau._maschine`). Anwerfen kostet `Zweige.PREIS` + `PREIS_SCHRITT` je schon genommenem Ausbau des
  Zweigs. Nach der Show (je Maschine eine eigene, als paralleler Tween; `eile` beschleunigt sie für Tests) zieht sie drei
  Ausbauten, die Klappen der Ausgabe springen auf, man nimmt einen. Die Maschinen brauchen keinen Strom (beide Wege des Runs
  sollen sie nutzen können).
- **Schichtwerk** (`bunker.schicht`): hält Marke und Ausbauten des Spielers und wendet sie an. Sofortwirkungen in
  `ausbau_anwenden`, der Rest hängt an Kills, Treffern, Wellen und am Takt (`_kill`, `_verletzt`, `_welle_beginnt`,
  `_physics_process`). Die Haken in fremden Ordnern sind kleine Stellschrauben (z. B. `Granaten.radius_faktor`,
  `Gesundheit.verzoegerung`, `Spieler.nahkampf_faktor`, `Stimmring.pause_faktor`, `Grubenbahn.tempo_faktor`, `Schott.nachlass`).
- Alle Zahlen (Preise, Stärken) sind geschätzt und nicht probegespielt.
- Sichtkontrolle: `foto.gd maschine=eisen:offen maschinenweite=1.2 maschinennick=-38`, `marke=steiger brett=2.4`.

## Was noch kommt
1. ✓ Neuer Grundriss: Krater, Stollen, Stationen mit eigenen Hüllen, Blender-Modelle; alles Bestehende umgezogen.
2. ✓ Grubenbahn (selbst fahren: Fahrhebel, Weiche, erst Handdraisine, dann Lok mit Räumer, Scheinwerfer, Bordgeschütz;
   Fahrer- und Schützenplatz) und Seilbahn über den Krater: siehe „Fahrzeuge“.
3. ✓ Schichtmarken am Markenbrett (sechs Rollen, die sich im Koop ergänzen), je Station eine Maschine mit eigenem Zweig
   (1 aus 3): siehe „Schicht“. Run-Modus mit Weggabelungen (West über Brecherhalle und Stimmlabor, Ost über Kaue und
   Turbinenhalle): `doku/run-modus.md`.
4. Grusel: Zombies verwest und zerfetzt, Totstellen und Lauern, dosierte Klänge; lebendige Grube (Steinschlag, Grubengas,
   singende Kristalle, steigendes Wasser), Strom-Show, Helmlampe.
5. Geheimquest „Die letzte Schicht“, Zwischenbosse, Finale an der Förderinsel (Obersteiger, dann Mutterader) mit Sieg.

Alles wird für vier Spieler mitgedacht (Endziel: Koop zu viert).
