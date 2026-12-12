# Run-Modus

Der ernste Gegenpol zu den Endlos-Wellen: feste Länge, ein Ziel, ein Ende. Ein Run spielt im bestehenden Bunker und
führt durch fünf Abschnitte in zwei Akten: Akt 1 unten mit zwei Weggabelungen (West: Brecherhalle, Stimmlabor; Ost: Kaue, Turbinenhalle; beide enden am Kristallreaktor), Akt 2 mit
dem Förderkorb nach oben (Leitstand, Privatlabor der Chefetage). Im Hauptmenü ist er der Eintrag „Run“ (lädt dieselbe Map wie
„Bunker“, `Steuerung.modus = Steuerung.RUN`).

Joni hat am 9.12.2026 den Vorschlag so bestätigt: fester Weg Schachthalle → Lager → Labor → Reaktorhalle, je Abschnitt ein
anderes Ziel, danach drei Karten zur Wahl, ein erster Endboss, 25 bis 35 Minuten, Kernsplitter je geschafftem Abschnitt.
Am 11.12.2026 kam Akt 2 dazu (Leitstand und Privatlabor über den Förderkorb), seitdem dauert ein ganzer Run etwa 35 bis 45 Minuten.
Die offene Frage „jedes Mal anders oder feste Strecke“ ist so entschieden: feste Strecke, zufällig sind die Karten und
welche Kühlschränke im Stimmlabor eine Probe haben.
Seit dem Neubau der unteren Etage (Kristallgrube, 12.12.2026) heißt der Weg Schachthalle → Brecherhalle → Stimmlabor → (Lazarett) →
Kristallreaktor. Seit Schritt 3 der Kristallgrube gibt es **Weggabelungen**: Vor Abschnitt 1 und 2 wählt man am Schott
(`Run.ABZWEIGE`, `Run.WEGE`, `RunRegie.weg_waehlen`, `Schott.waehlbar`), der andere Weg bleibt in diesem Run zu. Joni wollte
viel Auswahl, in welche Richtung man einen Run startet; welche Stationsmaschinen man erreicht, hängt am Weg.

## Ablauf

| Abschnitt | Ziel | Was passiert |
|---|---|---|
| Start | Weg wählen | Nach drei Sekunden stehen die Schotte zur Brecherhalle und zur Kaue zur Wahl (gelbe Lampe, „WEG WÄHLEN“, der Hinweis nennt Ziel und Maschine). Bis zur Wahl kommt kein Zombie. |
| 1 Brecherhalle | 4 Wellen halten | Wellen wie im Wellen-Modus (Welle 1 bis 4). Maschine: Fallhammer. |
| 1 Kaue (Abzweig) | Grubenlampen laden (60 s) | Zombies rücken ohne Pause nach (zäh wie Welle 3). Der Fortschritt läuft nur in der Kaue (mit Kantine und Balkon). Geladen: 750 Punkte Lampengeld. Maschine: Lampenstube. |
| Gabelung 2 | Weg wählen | Nach der Karte: geradeaus weiter oder kreuzen. Von der Brecherhalle führt das Schott Schachthalle → Kaue zur Turbinenhalle, von der Kaue das Schott Schachthalle → Brecherhalle zum Stimmlabor; der Run öffnet dann die Schotte dazwischen. |
| 2 Turbinenhalle (Abzweig) | Turbine anfahren (60 s) | Ruhig, bis man den Hauptschalter umlegt. Dann läuft die Turbine an (laut, lockt alles an, zäh wie Welle 6), der Fortschritt läuft nur in der Halle. Läuft sie, ist der Strom an (sonst erst in Akt 2). Maschine: Umformer. Von hier geht es direkt zum Reaktor. |
| 2 Stimmlabor | 5 Proben bergen | Sieben Kühlschränke, fünf davon mit leuchtender Probe. Zombies rücken ohne Pause nach (so zäh wie Welle 5, jede Probe eine Welle mehr), jede Probe löst Alarm aus und lockt drei zusätzlich an. Wer nicht ins Stimmlabor geht, hat 25 Sekunden Ruhe. Danach die letzten erledigen. |
| 3 Kristallreaktor | Reaktorwesen besiegen | Der Run öffnet die Schotte durchs Lazarett. Ruhig, bis man die Halle selbst betritt (der Stollen davor zählt noch nicht). An der Ostwand steht eine Munitionskiste (kostenlos, alle 30 s). Das Reaktorwesen erwacht hinter dem Kern, dazu bis zu vier Begleiter. Stirbt es, reißt der Kern alle Zombies mit. |
| 4 Leitstand | Notruf senden (60 s) | Der Run schaltet den Notstrom ein und setzt den Förderkorb in Betrieb. Unten bleibt es ruhig; oben rücken Zombies ohne Pause nach (zäh wie Welle 9). Der Notruf läuft nur, solange man im Leitstand steht. Danach gibt es den Ausweis der Bunkerleitung: Der Korb fährt bis zur Chefetage. |
| 5 Privatlabor | Schacht 9 versiegeln (90 s) | Der Run öffnet Empfang → Direktion → Privatlabor. Am Holotisch startet man die Versiegelung; sie läuft nur im Privatlabor (Zombies zäh wie Welle 12). Bei einem und zwei Dritteln kommt eine Bosswelle aus fünf Spezialgegnern. Versiegelt: Alle Zombies fallen, Run geschafft. |

Nach jedem Abschnitt bis auf den letzten kommt die Kartenwahl (drei Karten, eine nehmen), danach sind alle getragenen Waffen voll und das
Schott zum nächsten Abschnitt öffnet sich (oder die nächste Gabelung steht an). Die Schotte auf allen Wegen lassen sich
nicht kaufen (`Schott.sperren`, Liste aus `Run.alle_schotte`). Rüstkammer, Alter Stollen und Krater sind Nebenräume wie im
Wellen-Modus (mit Punkten zu öffnen). Die Stationsmaschinen am Weg kann man mit den Punkten des Runs anwerfen.

Der Tod beendet den Run. Kernsplitter: 10 je geschafftem Abschnitt, 25 extra für den ganzen Run, dazu einer je acht
Kills (`Run.splitter_roh`, Kernsinn aus dem Skilltree gibt den Bonus obendrauf). Der Skilltree wirkt im Run genauso wie
im Wellen-Modus.

## Karten (`modi/runs/karten.gd`)

Kräfte gibt es je Run nur einmal: Kopfjäger (+25 % Kopfschussschaden), Blutdurst (Kill heilt 8), Flinke Hände (20 %
schneller nachladen), Dickes Fell (+25 Leben), Kopfgeld (+50 % Punkte), Leichtfuß (10 % schneller sprinten) und selten
Kettenreaktion (Getötete platzen und verletzen Nachbarn). Dazu Karten aus dem, was es im Bunker schon gibt:
Werkbank-Paket (ein passender Aufsatz an die Waffe in der Hand, zuerst für leere Plätze), Anzugmodul, selten
Resonanzfunke (Resonanz Stufe I oder eine Stufe mehr) und Kriegskasse (1000/1500/2000 Punkte). Höchstens eine seltene
Karte pro Zug, was gerade nichts bringt (voller Anzug, Resonanz II, Sonderwaffe ohne Aufsätze), kommt nicht.

## Reaktorwesen (`gegner/boss/reaktorwesen.gd`)

Ein Blockmann in 1,7-facher Größe (passt mit 3 m noch durch die Schotte) mit glühendem Kern in der Brust
(`ZombieKoerper.SORTEN.reaktorwesen`, Extra `kern` in `blockmaler.gd`). 12 000 Leben auf Normal (Leicht/Schwer über
`Wellen.LEBEN_FAKTOR`). Er weiß immer, wo der Spieler ist.

- **Ansturm**: steht der Spieler 7 bis 24 m entfernt in freier Sicht, holt er aus, brüllt und rennt geradeaus los
  (9,5 m/s, bis 1,7 s, prallt an Wänden ab). Wer im Weg steht, nimmt 50 Schaden.
- **Stampfer**: steht der Spieler näher als 3,6 m, stampft er auf: 40 Schaden im Umkreis von 5,5 m, außen die Hälfte.
- **Helfer**: bei zwei Dritteln und einem Drittel seines Lebens brüllt er und ruft fünf Zombies.
- Stirbt er, reißt der Kern alle übrigen Zombies mit; danach Karten und Akt 2.

## Dateien

| Datei | Inhalt |
|---|---|
| `modi/runs/run.gd` | Zahlen und Texte (Abschnitte, Splitter, Ziele), headless getestet |
| `modi/runs/runregie.gd` | `RunRegie extends Regie`: Ablauf in der Szene, Kühlschränke, Munitionskiste, Boss |
| `modi/runs/karten.gd` | `Runkarten`: Karten und Ziehen |
| `modi/runs/probenschrank.gd` | Kühlschrank mit Probe (Kaufpunkt) |
| `gegner/boss/reaktorwesen.gd` | Verhalten des Endbosses |
| `ui/kartenwahl.gd`, `ui/runanzeige.gd` | Kartenwahl, Abschnitte, Ziel und Boss-Balken im HUD |

Tests: `teste_run`, `teste_runkarten` in `tests/test_logik.gd`, `teste_run` und `teste_run_akt2` in `tests/test_ablauf.gd`
(ein ganzer Run im Zeitraffer). Fotos: `foto.gd … run=1 [karten=1] [boss=1] [siegel=1]`.
