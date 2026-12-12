# Die Zeche (mittlere Etage)

Stand: 12.12.2026, Schritte 1–4 des Umbaus der mittleren Etage. Die Etage auf 12 m Höhe ist die alte **Zechenverwaltung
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
| Grubenwehr | `GRUBENWEHR` | `Grubenwehr` | weiße Kacheln, Geräteregale, Prüfstände, Einsatztafel, Glasbüro des Wehrführers |
| Markscheiderei | `ARCHIV` | `Markscheiderei` | Täfelung, Bankierslampen, Rollregale, Leuchttisch, Grubenriss, Aktenvernichter |
| Grubenwarte | `LEITSTAND` | `Grubenwarte` | Teak, Lochdecke, Grubenbild, Steuerpult, Lagebild, Glasbüro mit dem Ausweis der Direktion |
| Fernmeldezentrale | `FUNK` | `Fernmelde` | Dielen, Handvermittlung hinter Glas, Fernschreiber, acht Schirme mit Regiepult, Röhrensender |
| Wetterwarte | `LUEFTUNG` | `Wetterwarte` | 10 m hohe Halle, Hauptgrubenlüfter (dreht mit Strom), Bunkerlüfter, Filterbänke, Bude des Wettermanns |
| Werkschutz | `WERKSCHUTZ` | `Werkschutz` | Sichtbeton, drei Arrestzellen, Wache hinter Panzerglas, Brustwehren vor der Waffenkammer |
| Waffenkammer | `WAFFENKAMMER` | `Waffenkammer` | alter Lohntresor mit runder Tür, Waffenwand, Ausgabe, Gitter mit den Lohntüten der dritten Sohle |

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
- Klänge in `klang/maschinenklang.gd`: `sirene`, `wecker`, `stellmotor`, `kriechen`.
- Sichtkontrolle: `foto.gd kanal=8 kanalblick=-90:-5`, `alarm=3` (Wachanlage scharf), `warte=7` (Wahlschalter).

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
Zombie ohne Punkte; Leiter hoch in den Kanal, unsichtbar, über der Grubenwarte wieder hinab. Ohne Szene:
`teste_werk` in `tests/test_logik.gd` (Weg des Kanals über allen Decken, Ausstiege, Kriechen, Regeln).

## Nächste Schritte

2. ✓ Bahn: Fahrstufen, allein ans Bordgeschütz (Fernhebel), Zahnradrampe von der Brecherhalle in die Wagenhalle.
3. ✓ Maschinen neu: „Kristall rein, Ding raus“ und je Maschine zwei große Meisterstücke.
4. ✓ Mechaniken der Mitte: Grubenwarte steuert die Grube, Werkschutz als Festung, Wetterkanal zum Schleichen.
5. Verwaltungs-Grusel (Telefone, Durchsagen, Fernschreiber, Kameras), Gegner und Boss der Zeche.
6. Hauptquest hoch und wieder runter, Direktor als Boss, Run Akt 2 mit Gabelungen.

Alle Zahlen und Maße sind geschätzt und nicht probegespielt.
