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
`blender/bunker/grube.py` (Krater, Fels, Kristalle, Gleis, Fahrzeuge) und `stationen.py` (Maschinen und Möbel der Stationen).
Neue Stoffe in `Stoffe`: `fels`, `ziegel`, `pflaster`, `wellblech`, `kristall`.

Klang: `schalltot = true` am Raum nimmt Hall und Schusshall weg (`Klangregie.hall_fuer`); Böden `klinker`, `kachel`
klingen wie Fliesen, `ziegel` wie Beton, `fels` nass (`Boden.aus_plan`).

Anker für spätere Schritte (`bunker.anker`): `draisine`, `markentafel`, `lampenstube`, `theke`, `erste_ader`, `mutterader`,
`seilbahn_nord`, `seilbahn_sued`, `seilbahn_insel`, `bruecke_insel`, `bruecke_steg`, `stimmring`, `reaktorkristall`,
`reaktorfunken`, `turbokupplung`.

## Was noch kommt
1. ✓ Neuer Grundriss: Krater, Stollen, Stationen mit eigenen Hüllen, Blender-Modelle; alles Bestehende umgezogen.
2. Grubenbahn (selbst fahren: Fahrhebel, Weichen, erst Handdraisine, dann Lok mit Pflug, Scheinwerfer, Bordgeschütz;
   Fahrer- und Schützenplatz) und Seilbahn über den Krater.
3. Marken an der Markentafel (Rollen, die sich im Koop ergänzen), je Station eine Maschine mit eigenem Zweig (1 aus 3),
   Run-Modus mit Weggabelungen.
4. Grusel: Zombies verwest und zerfetzt, Totstellen und Lauern, dosierte Klänge; lebendige Grube (Steinschlag, Grubengas,
   singende Kristalle, steigendes Wasser), Strom-Show, Helmlampe.
5. Geheimquest „Die letzte Schicht“, Zwischenbosse, Finale an der Förderinsel (Obersteiger, dann Mutterader) mit Sieg.

Alles wird für vier Spieler mitgedacht (Endziel: Koop zu viert).
