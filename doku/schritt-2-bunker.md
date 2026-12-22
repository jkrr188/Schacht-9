# Schacht 9 – Schritt 2: der Bunker

Stand nach Schritt 2 des [Bauplans](https://claude.ai/artifact/3gmkCsayJ5vGaSXkmgLJeb): Bunker-Map mit vierundzwanzig Bereichen auf drei Etagen (seit Dezember 2026 mit Schachthalle, Werkstatt, der oberen Etage, den Flügeln und der Chefetage), Licht und
Nebel, Zombies, Wellen, Punkte, Schotte und HUD. Diese Seite erklärt, wie die Teile zusammenhängen und wo man etwas ändert.

## Grundriss

```
                     [Anzugraum]
                     [Rüstkammer]
  [Brecherhalle] ── [Schachthalle] ── [Lokschuppen]
       |               Balkon               |
  [Stimmlabor] ─ Stollen ─ ( Krater ) ─ Balkon ─ [Kaue] ─ [Kantine]
       |                    Balkon              |
  [Lazarett] ─────── [Kristallreaktor] ─── [Turbinenhalle]
       |
  Alter Stollen ── [Fundort]
```

Die untere Etage ist seit Dezember 2026 die **Kristallgrube**: ein Ring aus Stationen um den Kristallkrater, verbunden durch
Felsstollen mit dem Gleis der Grubenbahn. Aufbau, Stile und Werkzeug stehen in [kristallgrube.md](kristallgrube.md).

Die Schachthalle (Start, früher Eingangsschleuse) ist 6 m hoch; in der Mitte steht der Förderkorb, über ihm führt der Schacht durch
ein Loch in der Decke (`deckenloch` in `RAEUME`, Lage in `BunkerPlan.SCHACHT`) 14 m nach oben. Das Gitter des Korbs ist eine Sperre nur
für den Spieler (Ebene 16), Schüsse gehen hindurch. Die Rüstkammer (Bereich `WERKSTATT`) hält in `BunkerPlan.PLAETZE` je einen Platz für Upgrade-Maschine und
Werkbank frei. Sie liegt auf Render-Ebene 11, weil Ebene 10 den Zombies gehört (`Bunker.ebene_von`).

**Obere Etage:** `BunkerPlan.ETAGE_HOEHE` (12 m) über der unteren liegen Hängebank, Leitstand und Archiv (Räume mit `etage = 1`,
Boden auf `y`). Dorthin fährt nur der Förderkorb (`maps/bunker/foerderkorb.gd`): instand setzen für `FOERDERKORB_KOSTEN`, braucht Strom.
Auf welcher Etage ein Ort liegt, entscheidet seine Höhe (`BunkerPlan.etage_von`); `bereich_von`, `durchgaenge`, `strecken(ort, etage)`,
die Klangregie und der Lichtblick beachten das. Der Schacht ist an jeder Haltestelle vergittert (Sperre nur für den Spieler); das
Schachttor ist nur offen, wo der Korb steht, und nur dort lässt das Navigationsnetz Zombies in den Korb (`Foerderkorb.nav_quader`).
Die Regie schickt Zombies nur aus Einstiegen der Etage, auf der der Spieler ist.

**Chefetage:** Die dritte Etage (`BunkerPlan.CHEFETAGE`, Boden auf `CHEF_Y` = 24 m) hat acht eigene Bereiche (Empfangshalle bis
Privatlabor, Räume mit `etage = 2`, `edel = true`). Weil alle 20 Render-Ebenen belegt sind, teilt sich jeder dieser Bereiche die Ebene
mit einem Bereich weiter unten (`BunkerPlan.TEILT`, aufgelöst in `Bunker.ebene_von`): Zwischen den Etagen liegen Decken, das Licht
kommt sich nicht in die Quere. Der `Lichtblick` ordnet Lampen geteilter Ebenen nach ihrer Höhe zu (`_bereich_der_lampe`).
Der Förderkorb hält dreimal (E hoch, F runter); ganz nach oben fährt er nur mit dem Ausweis (`Foerderkorb.ausweis`, liegt im Leitstand,
im freien Modus von Anfang an dabei). Die Geheimtür zum Pokerraum (`geheimtuer.gd`) zählt geschlossen als Wand im Navigationsnetz.

**Kammer K:** Zwei Räume ohne Schott hinter dem Stollen zwischen Lazarett und Kristallreaktor (`gang_geheim`, `geheimkammer`, gebaut in `geheimkammer.gd`). Die Tür ist ein
Wandstück (`Geheimtuer.bauen_wand`), das der Code am `Zahlenschloss` öffnet (`Geheimkammer.CODE`); geschlossen zählt es als Wand im
Navigationsnetz. Die Ostseite der Kammer liegt an der Reaktorhalle: Dort steht statt der Raumwand die Brüstung des Ausgucks mit einer
Sperre nur für den Spieler (`Spieler.EBENE_SPERRE`). Die Rampe aufs Podest ist ein gedrehter Kollisionsquader, das Navigationsnetz nimmt sie mit.

**Leben, Leitsystem, Fundstücke:** `leben.gd`, `leitsystem.gd` und `fundstuecke.gd` setzen ihre Dinge in echten Metern (nicht im
Rohmaß). Schießdinge (`Schiessding`) sind `RigidBody3D` auf Kollisionsebene 4 wie die Trefferzonen: Schüsse treffen sie
(`Schiessding.melden` in `waffe.gd`, Druckwellen über `Schiessding.druck`), Spieler und Zombies laufen hindurch; bis zum ersten Treffer
sind sie eingefroren. Was der Spieler findet oder abschießt, zählt die `Sammlung` des Bunkers in Sätzen (Wichtel, Notizen, Schießbude,
Fundstücke). Lärm, der nicht vom Spieler kommt, läuft über `Tarnung.locken` (Zombies gehen nachsehen, entdecken den Spieler aber nicht).
Lichtschalter schalten über `Beleuchtung.schalten` nur die Netzlampen einer Render-Ebene auf einer Etage. Leitlinien liegen Stück für
Stück auf der Render-Ebene des Bereichs, durch den sie laufen; ihre Wege (`Leitsystem.LINIEN`) meiden Möbel, das prüft `test_ablauf`
am Navigationsnetz.

**Zeche (mittlere Etage):** Seit Dezember 2026 ist die mittlere Etage die Zeche (`maps/bunker/zeche/`, [zeche.md](zeche.md)): zehn
Bereiche um die Hängebank, je Bereich eine Klasse. Alle 20 Render-Ebenen sind belegt; die vier neuen Bereiche der Zeche (Lohnhalle,
Wagenhalle, Werkschutz, Grubenwehr) teilen ihre Ebene mit einer Station der Kristallgrube (`BunkerPlan.TEILT`), deshalb ordnet der
Raumschlaf geteilte Ebenen nach der Höhe zu: Netze aus vielen Stücken (`Grubenbau._viele`, `Gleis.legen`) stehen auf der Höhe ihres
ersten Stücks. Die Waffenkammer braucht `BunkerPlan.SICHERUNGEN` (Bunker.sicherungen, `sicherung_auslegen`, Sicherungskasten im
Werkschutz).

Meter, Boden der unteren Etage auf y = 0, Norden ist −z.

**Rohmaß und Streckung:** Der Grundriss und die Einrichtung sind in einem Rohmaß notiert (`RAEUME_ROH`, `EINSTIEGE_ROH`, die
Koordinaten in `einrichtung.gd`). Im Spiel wird alles um `BunkerPlan.SKALA` (1,4) gestreckt: Räume, Gänge und Abstände wachsen, Möbel,
Türen und Höhen bleiben gleich groß. `BunkerPlan.strecken()` rechnet einen Ort um und lässt dabei alles, was nah an einer Wand steht
(bis 1,2 m), an seiner Wand. In `einrichtung.gd` stehen Orte als `_s(Vector3(...))`, Versätze innerhalb eines Möbels bleiben ungestreckt.
Große Räume bekommen von selbst Deckenträger und Eckpfeiler (`Bunker._traeger`). Alles steht in `spiel/maps/bunker/plan.gd`:

| Konstante | Inhalt |
|---|---|
| `RAEUME` | Rechtecke mit Höhe und Bodenart; Gänge haben `gang = true`. Wo zwei Räume aneinanderliegen, entsteht von selbst ein Durchgang. |
| `SCHOTTE` | Welche Bereiche ein Schott trennt und was es kostet (750 / 1000 / 1250). Die Lage ergibt sich aus dem Durchgang. |
| `EINSTIEGE` | Lüftungsschächte, Rohre und Bodengitter, aus denen Zombies kommen, je Bereich. |

Wer alle Schotte öffnet, kann im Kreis laufen. `test_ablauf.gd` prüft, dass Räume nicht überlappen, alles zusammenhängt und jeder
Einstieg in seinem Bereich liegt.

## Wer macht was

Pfade relativ zu `spiel/`; die ganze Ordnerübersicht steht in der [README](../README.md#aufbau-von-spiel).

| Datei | Aufgabe |
|---|---|
| `maps/bunker/bunker.gd` | Map des Wellen-Modus: baut Räume und Wände aus dem Grundriss, Umgebung (Nebel, SDFGI, SSR), Navigationsnetz, startet die Partie |
| `maps/baukasten/bau.gd` | Baukasten: Blöcke, Zylinder, Modelle. Alles Feste landet in `hindernisse` – daraus wird das Navigationsnetz gebacken |
| `maps/baukasten/stoffe.gd` | Materialien (Beton, nasser Boden, Fliesen, Metall, Glas, Leuchtflächen), prozedural und zwischengespeichert |
| `maps/baukasten/beleuchtung.gd` | Neonröhren, Hängelampen, Notlicht, Scheinwerfer, Rundumlicht; Stromnetz mit Einschalt-Folge und Flackern |
| `maps/bunker/einrichtung.gd` | Gemeinsamer Baukasten der Einrichtung: Orte im Raum (`_in`, `_ort`, `_wand`), Schilder, Leuchtkästen, Strahler, Pfeiler, Schauwaffen, Bausteine fürs Leben |
| `maps/bunker/kristallgrube/` | Untere Etage (Kristallgrube): je Station eine Datei (`fuellort.gd`, `brecherhalle.gd`, `stimmlabor.gd`, …), Krater, Gleis, gemeinsames Werkzeug in `grubenbau.gd`; Einstieg `kristallgrube.gd` |
| `maps/bunker/ruestkammer.gd` | Rüstkammer (Resonanzkammer, Werkbank, Waffenausgabe, Schießbahn) und Anzugraum mit der Anzugstation |
| `maps/bunker/zeche/` | Mittlere Etage (Zeche): je Bereich eine Datei (`haengebank.gd`, `lohnhalle.gd`, `wagenhalle.gd`, …), gemeinsames Werkzeug in `zechenbau.gd` (Glaswand, Lampen, Tafeln); Einstieg `zeche.gd` |
| `maps/baukasten/scheibe.gd` | Glas zum Zerschießen: springt beim ersten Schuss (Panzerglas nach vier), Granaten sprengen es, die leere Scheibe lässt Spieler durch |
| `maps/bunker/chefetage.gd`, `geheimtuer.gd` | Chefetage: Empfang, Konferenz, Salon, Pokerraum (hinter der Geheimtür), Bibliothek, Speisesaal, Direktion, Gemächer, Bad, Privatlabor |
| `maps/bunker/geheimkammer.gd`, `zahlenschloss.gd`, `ui/zahlenpad.gd` | Kammer K am Stollen vor dem Reaktor: Zahlenpad mit Code, Wandtür, Schlagwetter, Ausguck in die Reaktorhalle |
| `maps/bunker/leben.gd`, `sammlung.gd` | Sammlung (Wichtel, Notizen, Schießbude) und die Zettel der letzten Schicht; aufgestellt wird bei den Räumen |
| `maps/baukasten/schiessding.gd`, `bildschirm.gd` | Dosen, Flaschen, Gläser, Gasflaschen, Glocke, Wichtel zum Beschießen; laufende Bildschirme mit Programmen |
| `maps/bunker/radio.gd`, `lichtschalter.gd`, `spind.gd`, `notiz.gd`, `dampfventil.gd`, `spuk.gd`, `dosenautomat.gd` | die einzelnen Bausteine dazu (`ui/notizblatt.gd` zeigt einen Zettel) |
| `maps/bunker/leitsystem.gd` | Leitlinien am Boden, Leuchttafeln über den Schotten, Lagepläne an der Wand |
| `maps/bunker/fundstuecke.gd`, `kaufen/fundstueck.gd` | Kostenlose Aufsätze, Anzugmodule und Resonanzkerne auf Feldkisten |
| `spieler/waechterdrohne.gd` | Wächterdrohne W-9 aus dem Privatlabor: folgt dem Spieler, sticht Zombies in Sicht |
| `maps/bunker/foerderkorb.gd` | Förderkorb: Schachtgerüst, Tore, fahrende Plattform, Kaufpunkte |
| `maps/bunker/schott.gd`, `kaufen/kaufpunkt.gd` | Panzerschott und alles, was man mit E benutzt (Schott, Munitionsschrank, Stromhebel) |
| `maps/bunker/schleuse/` | Sicher raus: `Schleusen` (Zahlen, faire Regie ohne Szene), `Wetterwache` an jedem Schott (Wetterlampe je Seite zählt die andere Seite, Wetterdüse bläst beim Durchgehen, Notschott-Hebel), `Wetterlampe`, `Spaehschirm` (Ausgänge des Schwarzmarkts); Kammertüren mit Bullauge und Druckstoß, Ankunft aus Markt und Resonanzsprung mit Druckstoß in `nebenraeume.gd` |
| `kaufen/munitionskiste.gd` | Munitionskiste für jede Waffe (Rüstkammer, Grubenwarte, Waffenkammer, Kammer K, Chefetage; aufgestellt über `Einrichtung._munitionskiste`) |
| `maps/baukasten/einstieg.gd` | Schacht, Rohr oder Gitter mit Staubwolke; liefert Startlage und Ausgang für Zombies |
| `modi/wellen/regie.gd` | Wellen-Modus: schickt Zombies aus offenen Bereichen, verbucht Punkte, holt Nachzügler näher, meldet das Ende |
| `gegner/zombie.gd` | Zombie: auftauchen, Wegfindung mit Ausweichen, Schlag, Trefferreaktion, Tod |
| `gegner/zombie_koerper.gd` | Blockmänner: Sorten (Maße, Farben, Kleidung), Kästen aus der Ruhelage des Skeletts, Atlas, gehäutete Netze |
| `gegner/blockfigur.gd` | Ein Blockmann in der Szene: Trefferzonen = Kästen, Kopf abschießen und wieder aufsetzen |
| `gegner/blockmaler.gd` | Pixeltexturen: Haut, Kleidung, Gesicht mit glühenden Augen, Blut und Dreck |

Die Zahlen des Wellen-Modus (Anzahl, Leben, Tempo, Schaden je Schwierigkeit) stehen in `modi/wellen/wellen.gd`,
Punkte in `kaufen/konto.gd`, das Leben des Spielers in `spieler/gesundheit.gd`.

## Regeln, die man kennen muss

- **Licht bleibt im Raum.** Jeder Bereich hat eine Render-Ebene (`Bunker.ebene_von`), Lampen beleuchten nur ihre Ebene plus
  Effekte, Waffe und Zombies. Vor dem Bauen `bau.ebene` setzen und Lampen über `Beleuchtung` anlegen.
- **Fest heißt: über `Bau`.** Nur was über `bau.block(…)`, `bau.modell(…)` oder `bau.kollision(…)` entsteht, kennt die
  Wegfindung. Nach dem Öffnen eines Schotts wird das Netz neu gebacken (`navigation_backen`).
- **Am Netz oder nicht.** `am_netz = true` (Standard) heißt: dunkel, bis der Hauptschalter in der Turbinenhalle umgelegt ist. Notlampen und
  Scheinwerfer brennen immer.
- **Kollisionsebenen:** 1 Welt, 2 Spieler, 4 Trefferzonen der Zombies, 8 Zombie-Körper.

## Leistung

Ziel sind mindestens 100 fps in 2560 × 1440 auf einer RTX 4060. Dafür: Verdecker an allen Wänden und Decken (was hinter Wänden
liegt, wird nicht gezeichnet), Lampen blenden mit dem Abstand aus, nur die nächsten werfen Schatten (`Lichtregie`), Materialien werden geteilt.
Die Grafikstufen (F2, `kern/grafik.gd`) schalten ab: Ultra alles, Hoch ohne SSIL und mit halb aufgelöster globaler
Beleuchtung, Mittel ohne SDFGI, Leistung zusätzlich ohne Schatten, SSR und SSAO und mit FSR 2.

Gemessen wird auf Jonis Rechner – die Bau-Umgebung hat keine Grafikkarte.

## Sichtkontrolle ohne Grafikkarte

```bash
xvfb-run -a godot --path spiel --rendering-method gl_compatibility --resolution 1280x720 --windowed \
  --script res://tests/foto.gd -- /tmp/fotos strom=1 "ansichten=labor:-17.5:-15.5:45;reaktor:0:-18:0"
```

Der Kompatibilitäts-Renderer zeigt Aufbau, Licht und HUD, aber weder SDFGI noch Volumen-Nebel oder Spiegelungen.

## Was seit Schritt 2 dazukam

Wandkauf, Rohrpost (Zufallskiste) und Werkbank, Resonanzkammer (Upgrade-Maschine), Spezialgegner und Reaktorwesen,
Skilltree, Run-Modus und Hauptmenü sind inzwischen drin; der Stand steht in `README.md`. Offen laut Bauplan: Abendmodus.
