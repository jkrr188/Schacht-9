# Zechenkolonie unter Tage

Neue Map im Hauptmenü („Zechenkolonie“, Wellenmodus): eine einzige Etage statt drei. Die alte Zeche (mittlere Etage) wird zur
Bergarbeitersiedlung in einer Felshalle: Barbarastraße mit Häuserzeilen, Marktplatz mit Kapelle, Kneipe mit Kegelbahn,
Lichtspiele, Lohnbüro, Hintergasse und Hinterhof. Was Joni mag, bleibt: Rüstwerk, Waffenkammer (Schießbahn), Werkschutz,
Bajos Börse mit dem Spielsaal (Poker, Blackjack). Der alte Drei-Etagen-Bunker (Run, Geisterschicht, Geschichte) bleibt
unverändert.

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

## Stolperfallen

- Räume, die sich berühren, bekommen über die ganze gemeinsame Kante einen Durchgang: Häuser stehen darum mit Abstand,
  verbunden über kurze Gänge.
- Einstiege (1,5 m davor) und Kaufplätze frei halten; neue Häuser an einer Wand nicht vor einen Einstieg stellen.
- Neue sichtbare Texte (Schilder, Gassenschilder) brauchen ihre Zeile in `Englisch.TEXTE`.

## Prüfen

- Test: `teste_kolonie_allein` in `test_ablauf.gd` (eigener Plan, Einstiege und Rohrpost auf dem Netz, Börse mit Spielsaal,
  danach gilt wieder der alte Bunker). Einzeln: `… -- nur=kolonie_allein`.
- Fotos: `foto.gd szene=kolonie hell=0.5 hud=0 "ansichten=strasse:0:-6:0:-3:12;platz:10:-11:-90:2:12;kneipe:-11:-16:90:-8:12;kino:24:22:0:-3:12"`.
