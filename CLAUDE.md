# Hinweise für Claude

Schacht 9: Zombie-Survival-Shooter in Godot 4.7.2 (Forward+, GDScript), Linux-App. Bauplan und Stand: `README.md`, Aufbau des Bunkers:
`doku/schritt-2-bunker.md`. Tests: `python3 pruefen.py` (lädt Godot bei Bedarf selbst) – muss grün sein.

Sprache: Oberfläche, Kommentare, Commit-Nachrichten und Antworten auf **Deutsch**.

Das Spiel lag bis Dezember 2026 im Monorepo `jkrr188/ProjectX` unter `schacht-9/`; die Git-Historie ist mit umgezogen.

- `spiel/` ist nach Bereichen geordnet: `kern/` (Steuerung, Grafik), `spieler/`, `waffen/` (Werte in `waffen/daten/*.tres`), `gegner/`,
  `kaufen/` (Konto, Kaufpunkte), `modi/wellen/`, `maps/<map>/` plus `maps/baukasten/`, `tarnung/`, `ui/`, `effekte/`, `klang/`; fremde Dateien nur in
  `assets/`. Neues kommt in den Ordner seines Bereichs (Tabelle „Was kommt wohin“ in `README.md`), ein neuer Bereich bekommt einen
  eigenen Ordner. Beim Verschieben alle `res://`-Pfade (`.gd`, `.tscn`, `.tres`, `project.godot`) mitziehen und `.uid`-Dateien mitnehmen.
- Szenen bauen sich aus Code auf (keine großen `.tscn`): Map in `spiel/maps/<map>/` (Bunker: Grundriss in `plan.gd`), alles Feste über
  `Bau` (`maps/baukasten/`), damit Kollision und Navigationsnetz stimmen. Rechenlogik ohne Szene liegt im Ordner ihres Bereichs
  (z. B. `waffen/schaden.gd`, `modi/wellen/wellen.gd`) mit Tests in `spiel/tests/test_logik.gd`.
  Was im Bunker passiert, prüft `spiel/tests/test_ablauf.gd` – neue Mechaniken dort mit aufnehmen.
- Der Bunker hat drei Etagen (`BunkerPlan.ETAGE_HOEHE`, `ETAGEN`, Räume mit `etage = 1` bzw. `2`); dazwischen fährt der Förderkorb
  (`maps/bunker/foerderkorb.gd`, E hoch, F runter, Chefetage nur mit Ausweis). Orte gehören nach ihrer Höhe zu einer Etage
  (`BunkerPlan.etage_von`). Neues für die mittlere Etage (Zeche) beim jeweiligen Raum in `maps/bunker/zeche/`, für die Chefetage in `chefetage.gd` (Orte über `_ort`).
  Alle 20 Render-Ebenen sind belegt: Die Bereiche der Chefetage teilen ihre Ebene mit einem Bereich weiter unten (`BunkerPlan.TEILT`),
  ein weiterer Bereich braucht ebenfalls eine geteilte Ebene auf einer anderen Etage (auch vier Bereiche der Zeche teilen). Wer auf einer geteilten
  Ebene ein Netz in Weltkoordinaten baut (SurfaceTool, MultiMesh), setzt den Knoten auf die echte Höhe (`Grubenbau._viele`, `Gleis.legen`):
  Der Raumschlaf ordnet nach Ebene und Höhe des Knotens zu, sonst schläft es mit dem Bereich der falschen Etage. Die Chefetage hat Räume mit `linien = false`.
  Sonderwaffen, die nur an der Wand hängen (Wespe, Schlagwetter), stehen in `Arsenal.SONDER`, aber nicht in `Arsenal.ROHRPOST`. Rückrufe, die länger leben können als die Map (Backen, Timer), nicht als Lambda auf ein Objekt der Map.
- Kleinkram und Interaktives steht beim jeweiligen Raum (Zeche, Kristallgrube), die Zettel der letzten Schicht in `maps/bunker/leben.gd` (`Leben.NOTIZEN`), Orientierung in `leitsystem.gd`, kostenlose Funde in
  `fundstuecke.gd` (alle in echten Metern, nicht im Rohmaß). Dinge zum Beschießen sind `Schiessding` (Kollisionsebene 4, Haken in
  `waffe.gd` und `granate.gd`); Lärm, der Zombies nur anlocken soll, über `Tarnung.locken`. Ein Knoten, der erst später laufen soll,
  schaltet `_process` in `_ready()` ab: Ein `set_process(false)` vor `add_child` geht verloren. Wer Möbel in einen Laufweg stellt,
  prüft die Leitlinien (`Leitsystem.LINIEN`) mit.
- Die mittlere Etage ist die **Zeche** (`doku/zeche.md`): alte Zechenverwaltung über dem Füllort, später zum Bunker ausgebaut
  (Eiche, Messing, Kacheln neben Beton und Stahl). Zehn Räume, je Raum eine Klasse in `maps/bunker/zeche/` (Hängebank, Lohnhalle,
  Wagenhalle, Grubenwehr, Markscheiderei, Grubenwarte, Fernmeldezentrale, Wetterwarte, Werkschutz, Waffenkammer), alle erben
  `Zechenbau` (`zechenbau.gd`, erbt `Grubenbau`: `_glaswand`, `_scheibe`, `_kronleuchter`, `_hallenlampe`, `_gusssaeule`, `_gleisstueck`,
  `_tafel`, `_lichtgaden`), aufgerufen von `Zeche.alles()` (auch die Gänge; das Gleis von der Rampe zur Hängebank legt `Gleis.alles()` mit `rampen_kurve()`).
  Jeder Raum hat seinen Stil in `Bunker._stil` und seine Aufgabe in der Geschichte (Werksleitung = Mitwisser). Joni will einen
  aufgeräumten Look: keinen Müll, keine losen Kisten, Fässer und Säcke auf dem Boden. Modelle in `blender/bunker/zeche.py`.
- Die **Zechenkolonie** (`doku/kolonie.md`, Menüeintrag „Zechenkolonie“) ist der Bunker mit `kolonie = true` auf nur einer
  Etage: Grundriss in `maps/bunker/kolonie/kolonieplan.gd`, `BunkerPlan.plan_setzen(kolonie)` schaltet die statischen
  Tabellen um (am Anfang von `Bunker._ready`; Tests, die danach ohne Szene rechnen, rufen `plan_setzen(false)`). Räume in
  `Kolonie.alles()`, gemeinsamer Baukasten `Koloniebau`, Modelle `blender/bunker/kolonie.py`. Was nur im alten Bunker
  existiert (Grube, Chefetage, Funk, Leitsystem), fragt `BunkerPlan.kolonie` bzw. prüft auf null. Einzeltest
  `nur=kolonie_allein`, Fotos `foto.gd szene=kolonie hell=0.5 hud=0`.
  Akte zu je fünf Wellen (`Akte`, `modi/wellen/akte.gd`): Nach der Bosswelle macht Bajo die Börse dicht
  (`Schichtwechsel`, `bunker.schichtwechsel`, Abschnitt in `doku/kolonie.md`): Umbaukarten, Umschmelze, Schichtglocke.
  Karten wirken nur über Stellschrauben (`Konto.faktor`, `Schichtwerk.fund_faktor`, `Regie.halt`/`pause_faktor`,
  `Ruestwerk.bis_stufe`). Sichtkontrolle `foto.gd szene=kolonie schichtwechsel=tafel|schmelze|gestell`.
  Das Rüstwerk der Kolonie ist die Armory 09 (`kolonie/armory.gd`, erbt `Grubenwehr`, mit Stimmwerk I–III); was sich je
  Akt ändert (Mk I–III), meldet ein Raum am `Wandel` an (`bunker.anker.wandel`: `sichtbar`, `licht`, `stoff`, `text`),
  Fotos mit `foto.gd mk=2|3`. Die ganze Kolonie kippt mit (Abschnitt „Die Kolonie kippt“ in `doku/kolonie.md`): Licht
  über `Koloniebau.MK_*`, Neues je Akt über `_ab_akt`, `_kristallbruch`, `_rotlicht`, `_brand` (`kolonie/brand.gd`:
  Feuer mit Schaden in der Kneipe in Akt II, Glut ab III; Klänge `klang/kolonieklang.gd`, `backen.gd -- kolonie`).
  Je Partie gilt ein gewürfelter Schichtbefehl (`Akte.BEFEHLE`, Abschnitt „Schichtbefehle“): Faktoren über
  `Akte.faktor_mit`, Gruppen des Wandels über `Wandel.vorziehen`, Tafel `kolonie/befehlstafel.gd`; Tests und Fotos setzen
  `Schichtwechsel.befehl_fest` (`foto.gd befehl=…`, ohne: keiner).
  Raumvorrat und Umbau (Abschnitte „Raumvorrat“, „Selbe Tür, anderer Raum“): Auf den Bauplätzen (`Raumvorrat.PLAETZE`:
  `lohnbuero`, `lichtspiele`) stehen alle Räume übereinander, der `Umbau` (`kolonie/umbau.gd`, `bunker.anker.umbau`) schaltet
  in der Partie um (`Raumsatz`: Sicht, Prozess, Kollision, Gruppen, Lampen), verdeckt durch die `Raumtuer`en. Unter Druck
  steht hinter der Tür manchmal ein falscher Raum (`TRAEUME`: Herzkammer, Riesenstube, `Kopfstand`; Schild 9 → 6), in dem man
  sich wach kämpft (`Regie.umgeleitet`, `Traumloch`, Bildeffekt `kolonie/riss.gd`). Räume tragen `variante` (Stil in
  `Bunker._stil`), gebaut in `Umbau._einrichten`, Schilder draußen über `umbau.aussen`. Was ein Raum dieser Bauplätze später
  erzeugt oder an Gruppen, Kollision und Lampen selbst umstellt, muss das Wegschalten aushalten. Tests setzen
  `Umbau.regeln_an = false`; `Raumvorrat.fest`, `foto.gd vorrat=sprengmeisterei|schaltwarte,kristallgarten|herzkammer|riesenstube|kopfstand
  tuer=falsch|auf`, Einzeltests `nur=umbau_allein`, `nur=raumvorrat_allein`.
  Die `Schaltwarte` (dritter Raum am Bauplatz `lohnbuero`, Zahlen `Raumvorrat.SCHALT_*`) schaltet `Stromfalle`n über die
  `Schaltanlage` (`bunker.anker.schaltanlage`); Volllast drosselt das Netz und merkt sich die Spannung in `netz_vorher`: Wer sonst
  `Beleuchtung.spannung` umstellt, fragt vorher danach. Lichtbögen über `Lichtbogen` (`effekte/`). Foto `falle=1,2,3|voll`.
  Freispielen (Abschnitt „Freispielen“): Räume, Umbaukarten und Schichtbefehle kommen über Herausforderungen mit `frei`
  in den Topf (`Herausforderungen.ist_frei`/`freie`, im freien Modus alles; `ist_erspielt` = Stand fürs Raumbuch), nie Stärke; gemeldet in der Partie
  über `Schichtwechsel._melden`. Das `Raumbuch` (`ui/raumbuch.gd`) zeigt sie, ein neuer Raum braucht ein Foto in
  `assets/raumbuch/`. Tests setzen einen eigenen Stand in `Steuerung.herausforderungen` und stellen ihn zurück.
- Mechaniken der Zeche (`werk/`, Abschnitt „Mechaniken“ in `doku/zeche.md`): Zahlen und Regeln ohne Szene in `Werk`,
  je Raum eine Mechanik als Node ohne Ort (schläft nicht mit dem Raum; Modelle und Kaufpunkte im Raum schon):
  `Grubensteuerung` (Grubenwarte: Wahlschalter, Lampen am Grubenbild, Wettertüren über `Zombie.bremse`, Schlagwetter),
  `Wachanlage` (Werkschutz: Alarm, zwei Selbstschussanlagen; Treffer ohne Punkte über `Konto.ohne_punkte`) und
  `Wetterkanal` (Wetterwarte: Kanal über den Decken, `Werk.KANAL`, Leitern zu Luken; ein `Platz` mit `kopf` und
  `verbirgt`). Der Kanal zeichnet auf `Raumschlaf.EBENE_MELDER` mit eigenen Birnen; wer etwas über die Decken der Zeche
  baut, prüft den Weg (`teste_werk` in `test_logik.gd`). `Wasserwerfer` (Werkschutz, `bunker.anker.wasserwerfer`): Stand mit
  `Platz`, Rohr folgt dem Blick, Strahl über `Zombie.wegblasen`, Tank für Punkte, Zahlen `Werk.WASSER_*`, Klänge
  `klang/zecheklang.gd` (`backen.gd -- zeche`), Modelle der aufgewerteten Zeche-Räume in `blender/bunker/zeche_raeume.py`.
  `Schiessbahn` (Waffenkammer, `bunker.anker.schiessbahn`): neun `Klappscheibe`n auf Ebene 4 (Haken `beschossen`), Start für
  Punkte am Pult, Wertung, Lohn (Rohkristalle, je Welle höchstens zwei) und Bestenliste in `Werk.BAHN_*`/`bahn_*`; Tests
  würfeln fest (`wurf_fest`), einzeln `nur=schiessbahn_allein`.
  Sichtkontrolle: `foto.gd kanal=8 kanalblick=-90:-5 alarm=3 warte=7 werfer=1.5 werferblick=90:-10 bahn=2 bahnalle=1 bahnliste=1`.
- Verwaltungs-Grusel der Zeche (`grusel/`, Abschnitt in `doku/zeche.md`): Texte und Zahlen in `Verwaltung` (jede Zeile
  auch in `Englisch.TEXTE`), Regie `Zechengrusel` (`bunker.verwaltung`, nur Etage 1, würfelt nur mit `Grubengrusel.an`):
  `Telefon`e (je Raum eins, Tabelle `Zeche.VERWALTUNG`, Untertitel über `bunker.quest.untertitel`), Durchsagen an den
  Lautsprechern (`bunker.anker.lautsprecher`), `Fernschreiber` in der Fernmeldezentrale, Kameraschirme mit dem Programm
  `wache`. Gegner der Zeche: Belegschaft `angestellter`/`werkschuetzer`, Spezialgegner `Lohnbuchhalter` (zieht Punkte ab),
  Etagen-Boss `Betriebsfuehrer` (Bescheide über `Bescheid`, Durchwahl aus einem Telefon über `Zechengrusel.telefon_nahe`).
  Sichtkontrolle: `foto.gd telefon=lohnhalle kamera=0.6 fernschreiben=1 gegner=betriebsfuehrer,lohnbuchhalter`.
- Sicher raus (`maps/bunker/schleuse/`): Zahlen und Regeln ohne Szene in `Schleusen`. Faire Regie: `Regie.waehle_einstieg`
  nimmt Einstiege im Umkreis `SPERRE` um `Bunker.sperrpunkte(spieler)` heraus (offene Schotte nahe am Spieler, dazu
  `Nebenraeume.sperrpunkte`: Ankunftsorte der Markt-Ausgänge, Tür der Kammer, Ziel einer Station des Resonanzsprungs).
  Jedes Schott hat als Kind eine `Wetterwache` (Wetterlampe je Seite zählt die andere Seite, Wetterdüse bläst beim Durchgehen
  über `Zombie.wegblasen`, Notschott über `Schott.notschliessen`, im Run aus). Kammertüren haben ein Bullauge
  (`Geheimtuer.bauen_wand(…, fenster)`), eine Lampe innen und einen Druckstoß beim Öffnen; Ankünfte aus Markt und
  Resonanzsprung blasen über `Wetterwache.blasen` (lädt je Ort nach). Sichtkontrolle: `foto.gd schleuse=schott|kammer|markt`.
- Glas zum Zerschießen ist `Scheibe` (`maps/baukasten/scheibe.gd`, Ebene von `Schiessding`, Sperre für den Spieler auf Ebene 16):
  `klar`/`milch` springen beim ersten Treffer, `panzer` hält `TREFFER_PANZER`, `Scheibe.druck` (Granaten) sprengt im Umkreis.
  Zombies gehen durch Glas, darum steht jede Scheibe auf einer festen Brüstung (`_glaswand`). Laborscheiben gibt es auch im
  Stimmlabor (Probenvitrine) und im Privatlabor der Chefetage.
- Requisiten (Möbel, Lagergut, Technik, Lampen) baut Blender: `blender/bunker/requisiten.py` (Werkzeug in `werkzeug.py`, headless über
  `pip install bpy==5.3.1`) → `spiel/assets/bunker/*.glb`; aufstellen mit `Einrichtung._req` bzw. `Requisit.stellen` (Kollision aus dem Umriss
  oder vorgegeben). Stoffe gleicher Art teilen sich ein Material, die Farbe steht in den Eckfarben (mit gebackener Verdeckung); eigene
  Stoffe (`eigen=True`, Leuchtendes, Glas) lassen sich je Aufstellung umfärben. Neue Requisiten lieber als Modell als aus `bau.block`.
  Die Modelle stehen nach Etage in Modulen: `moebel.py` (Möbel, Lager, Lampen), `unten.py` und `technik.py` (untere Etage),
  `grube.py` (Krater, Fels, Kristalle, Gleis, Lok 9), `bahn.py` (Grubenbahn, Weiche, Kran, Gondel), `stationen.py`
  (Maschinen und Möbel der Kristallgrube), `maschinen.py` (Stationsmaschinen mit Ausgabe, Markenbrett) und `quest.py`
  (Geräte der Geheimquest, Herz und Knoten der Mutterader),
  `oben.py` (Kleinkram der mittleren Etage), `zeche.py` (Zeche: Glaswände, Klappenschränke, Lüfter, Zellen, Tresor), `chef.py` (Chefetage), `stimmwerk.py` (Resonanzkammer, Stimmpult, Kristalle, Resonanzkern);
  neue Module in `requisiten.py` importieren. Bewegliche Teile holt `Requisit.teil` (ohne Kollision, mit Umfärben). Leuchtendes, das am Netz
  hängt (Birnen, Schirme), bekommt in Godot das Material der Lampe (`{"leucht-birne": birne}`), sonst schaltet es nicht mit.
- Werkstoffe (`doku/werkstoffe.md`): Alles Gebaute trägt fotografierte Oberflächen (`assets/werkstoffe/`, aufbereitet mit
  `blender/werkstoffe.py`) über `Stoffe.scan` (`werkstoff.gdshader`), Farben und Requisiten über `Stoffe.abgenutzt` (`abnutzung.gdshader`:
  Rost, Kratzer, Staub). Beides sind `ShaderMaterial`s: keine `albedo_color` darauf setzen, Farbe über den Grundton der Funktion;
  `leucht`, `glas`, `kristall`, `fluessigkeit` bleiben `StandardMaterial3D` (leuchtende Kristalle bekommen ihre Adern über
  `Stoffe.mit_adern`). Metall erkennt `Stoffe.ist_metall`. Bewegte Teile nehmen `farbe`/`metall` mit `welt = false`. `Felshaut` wölbt den Fels der
  Felshallen (nur Bild, weicht Dingen an der Wand aus), `Spuren` streut Risse, Schimmel und Blut als Decals; beide baut `Bunker._ready`
  nach der Einrichtung. Sichtkontrolle in Sekunden: `tests/foto_stoffe.gd -- <ordner> stoffe=ziegel requisit=spinde`.
- Werkstoffe der unteren Etagen in `Stoffe`: `paneel` (genietetes Blech), `schalbeton`, `riffelblech`, `hallenboden` (Scans). Für die Kristallgrube dazu `fels`, `ziegel`, `pflaster`, `wellblech`, `kristall`. Die Raumhülle baut `Bunker._huelle` für jeden Raum, dessen Stil `fuge` nennt (Farbe): Pfetten,
  Wandpfeiler, Lichtfuge unter der Decke und ein Fülllicht am Netz (Meta `fuell`, gilt nicht als Lampe zum Zerschlagen).
  Schreckmomente sind `Spuk` (`maps/bunker/spuk.gd`: schatten, fall, lichtaus, blick), gesetzt bei der jeweiligen Station (`Grubenbau._spuk`).
- Die untere Etage ist die **Kristallgrube** (`doku/kristallgrube.md`): acht Stationen im Ring um den Kristallkrater (Schachthalle
  mit Lokschuppen, Brecherhalle, Stimmlabor, Lazarett, Kristallreaktor, Turbinenhalle, Kaue mit Kantine), dazu Alter Stollen mit
  Fundort; nördlich der Schachthalle Rüstkammer und Anzugraum (`ruestkammer.gd`, Bereich `WERKSTATT`). Gebaut in
  `maps/bunker/kristallgrube/`: je Station eine Klasse, alle erben `Grubenbau` (`grubenbau.gd`: MultiMesh über `_viele`/`_viele_req`,
  `_schein` für Licht ohne Netz, `_dreher`, `_klotz`, `_sperre`, `_lisenen`, `_binder`, `_felswaende`), aufgerufen von
  `Kristallgrube.alles()`. Jede Station hat ihren eigenen Baustil (`Bunker._stil`): Neues dort im Stil der Station bauen, nicht
  wieder überall dieselbe Hülle. Räume mit `fels = true` sind rohe Stollen (`Bunker._fels`), `kaverne = true` ist der runde Krater
  (Boden `boden_y` unter der Etage, Maße `BunkerPlan.KRATER_*`/`STEG_*`, dieselben in `blender/bunker/grube.py`), `schalltot = true`
  nimmt den Hall weg. Das Gleis der Grubenbahn (`BunkerPlan.gleis_punkte`) und die Leitlinien bleiben frei von Möbeln, ebenso
  Einstiege (1,5 m davor), Kaufplätze (`BunkerPlan.PLAETZE`) und die Orte des Runs (`RunRegie.SCHRAENKE_ROH`, `BOSS_ROH`,
  `MUNITION_ROH`). Was spätere Schritte brauchen (Bahn, Seilbahn, Maschinen), hängt als Anker in `bunker.anker`.
  `einrichtung.gd` ist der gemeinsame Baukasten aller Einrichtungs-Klassen (`_in`, `_ort`, `_wand`, Leuchtkästen, Strahler,
  Schauwaffen, Bausteine fürs Leben wie `_ding`, `_spind`, `_notiz`); ein Schild (`_schild`) ist je Zeile etwa 96 × `groesse`
  Meter hoch. `BunkerPlan.strecken` rastet nur an Wänden von Räumen mit `linien = true` ein.
- Fahrzeuge (`fahrzeuge/`, Abschnitt „Fahrzeuge“ in `doku/kristallgrube.md`): Die Grubenbahn (`Grubenbahn`, Zahlen in
  `Bahnwerte`) fährt auf dem `Bahnnetz` (Ring + Abzweige mit `Weiche`), die `Seilbahn` pendelt über den Krater. Mitfahren
  läuft über `Platz` (`Spieler.platz`: steht fest, Blick dreht mit; wer mitfährt, bekommt die Tasten vor/zurück, links/rechts
  und springen vom Fahrzeug gelesen). `Fuhrpark.aufstellen` läuft nach den Schotten und außerhalb der Einrichtung:
  Fahrzeuge schlafen nicht mit einem Bereich, sie blenden sich selbst aus und zeichnen auf `Zombie.EBENE_ZOMBIE`. Ausbau der
  Bahn in der `Lokwerkstatt` (Kran im Lokschuppen, Teile in `Bahnwerte.AUSBAU`), ihre Klänge in `klang/bahnklang.gd`
  (`backen.gd -- bahn`). Alle Spieler findet die Bahn über `_alle_spieler()` (die Gruppe `Zielwahl.GRUPPE` ist ohne Koop leer).
  Fahrstufen: `Bahnwerte.RASTEN`/`STUFEN`; ist der Fahrerplatz leer, stellt der Schütze den Hebel (`Grubenbahn.fernhebel`).
  Gleis 2 führt über die Weiche in der Brecherhalle die Zahnradrampe (`kristallgrube/rampe.gd`, Räume `rampe`/`rampe_oben`
  mit `rampe = true` bauen keine Hülle, Boden `BunkerPlan.rampe_y`) hinauf bis in die Hängebank; auf der Zahnstange
  (`Bahnnetz.zahnstange`) fährt sie langsam und rollt nicht. Schotte auf Abzweigen hält die Bahn auch auf (`sperren` mit gleis).
  Sichtkontrolle: `foto.gd bahn=akku,pflug,licht,geschuetz sitz=fahrer kran=pflug:6 gondel=insel`, Rampe `weiche=zeche bahnort=2:30`.
- Schicht (`schicht/`, Abschnitt „Schicht“ in `doku/kristallgrube.md`): Marken (Rollen) in `Grubenmarken`, Zweige,
  Meisterstücke (`Zweige.AUSBAUTEN`, zwei je Maschine, jedes mit einer Liste `wirkungen`) und Verbrauchsware von Bajo
  (`Zweige.DINGE`) ohne Szene, angewendet vom `Schichtwerk` (`bunker.schicht`, Marke auch in `Spieler.marke`; `hat()` fragt
  nach einer Wirkung). Meisterstücke kosten Punkte und Rohkristalle, Dinge nur Rohkristalle; Rohkristalle kommen aus
  `Druse`n (Ebene 4, wachsen jede Welle nach) und von Zombies auf allen Etagen (`Rohkristall`, `Schichtwerk.fund_fuer`:
  Zahlen `Zweige.FUND_*`, Pechschutz, Serie ohne eigenen Treffer `Zweige.SERIE`; Tests schalten mit `Schichtwerk.funde_an` ab).
  Wellen laufen in drei Phasen (`Wellen.phase`: Anfahren, Horde, Elite); die gemeinsamen Zahlen des Umbaus „Langzeitspaß“
  (Anzahl, Leben, Funde) prüft `teste_kristalle` in `test_logik.gd` gegen die Zielwerte.
  Eine neue Wirkung bekommt ihre Zahl in `Zweige` als Konstante, ihren Platz in den `wirkungen` eines Meisterstücks und ihre
  Wirkung im Schichtwerk (sofort in `_wirkung_anwenden`, sonst an `_kill`/`_verletzt`/`_welle_beginnt`); fremde Bereiche
  bekommen dafür nur eine Stellschraube (Faktor, `Anzug.zeichen`), keine Schicht-Logik. Die `Stationsmaschine` einer Station stellt `Grubenbau._maschine(zweig, ort,
  drehung, seite)` auf (Pult neben der Maschine, Anker `maschine_<zweig>`), das `Markenbrett` hängt in der Schachthalle.
  Shows der Maschinen sind parallele Tweens (`_um`, `_fahrt`), Klänge in `klang/maschinenklang.gd` (`backen.gd -- maschinen`),
  Modelle in `blender/bunker/maschinen.py`. Sichtkontrolle: `foto.gd maschine=eisen:offen|ding marke=steiger brett=2.4 meister=kristallmantel druse=1`.
- Grusel (`grusel/`, Abschnitt „Grusel“ in `doku/kristallgrube.md`): Zahlen und Rechenlogik ohne Szene in `Grusel`, die
  Regie `Grubengrusel` (`bunker.grusel`, außerhalb des Raumschlafs) setzt Lauernde (`Zombie.lauern`/`aufwachen`, Wächter
  `Lauern` am Zombie, bei der Regie über `lauerer_anmelden`), schickt Schreckmomente (nur Klang) und Ereignisse
  (`Grubenereignis`: steinschlag, grubengas, kristallsingen, wasser) und macht die Strom-Show (`Beleuchtung.verzug_fuer`).
  Alles nur auf Etage 0. Zombies der Grube sind verwest (`werte.verwest`, Look in `Blockmaler._verwest`). Fremde Bereiche
  bekommen nur Stellschrauben (`Zombie.bremse`, `Spieler.tempo_faktor`). Gewürfeltes schalten Tests und `foto.gd` mit
  `Grubengrusel.an = false` ab; wer in einem Test Zombies braucht, die sicher nicht lauern, muss nichts tun (die Regie
  spawnt wie bisher). Lambdas in `warte_bis` nie ein Ereignis oder einen Zombie fangen, der frei wird (Instanz-Id nehmen).
  Klänge in `klang/gruselklang.gd` (`backen.gd -- grusel`). Sichtkontrolle: `foto.gd lauerer=kaue:3 grubenlampe=1
  ereignis=grubengas ereignisort=-32:4 ereigniszeit=4`, `gegner=kumpel verwest=1 lauern=mix`.
- Quest (`quest/`, Abschnitt „Quest“ in `doku/kristallgrube.md`): Die Geheimquest „Die letzte Schicht“. Zahlen, Bänder und
  Rechenlogik ohne Szene in `LetzteSchicht`, den Ablauf führt das `Questwerk` (`bunker.quest`, außerhalb des Raumschlafs, im
  Run stumm), die Geräte (Tonband, Stellrad, Klangstab, Haspel) stellt `Questbau` am Ende von `Kristallgrube.alles()` auf
  (`bunker.anker.quest`). Finale: `Mutterader` (kein Zombie: eigenes `leben`, `treffer`, Ziel auf `Schiessding.EBENE`, Balken
  über `Bossbalken.zeigen_frei`), solange sie kämpft, ruht die Regie (`Regie.endkampf`); `Regie.sieg(text)` beendet die
  Partie als Sieg. Bosse der Quest stehen in `Bosse.ARTEN`, aber nicht in `Bosse.ETAGEN` (`obersteiger`, `schichtfuehrer`;
  eigene Ansage, Punkte und Splitter je Art); `Regie.boss_rufen(art, ort)` ruft sie an einen Ort. Angriffe mit Vorwarnung am
  Boden sind `Kristallsaat`. Neue sichtbare Texte der Quest (auch jede Zeile eines Tonbands) brauchen ihre Zeile in
  `Englisch.TEXTE`, Platzhalter `{brecher}` usw. in beiden Sprachen. Tests und Fotos spulen mit `Questwerk.vorspulen` vor;
  wer Schaden misst, stellt die Heilung ab (`gesundheit.rate = 0`). Klänge in `klang/questklang.gd` (`backen.gd -- quest`).
  Sichtkontrolle: `foto.gd quest=band:2 | haspel:0.6 | obersteiger | ader:2:offen | sieg`. Einzeltest: `nur=quest_allein`.
- Geschichte „Der Chor“ (`quest/chor.gd` Zahlen ohne Szene, `quest/chorwerk.gd` Ablauf, `bunker.chor`, nur im Wellenmodus):
  Der Direktor hat Schacht 9 zum Sender umgebaut, um 06:00 singt die Mutterader. Der Chor-Pegel (`ui/chorpegel.gd`, oben
  am Rand) steigt mit jeder geschafften Welle und fällt mit jedem Kapitel; er macht Wellen größer (`Chor.anzahl` im
  Signal `welle_beginnt`) und Gegner zäher (`Regie.chor_werte`, wer `zombie_werte` überschreibt, ruft es mit). Voll =
  Chorwelle (Sprinter), danach fällt er auf `NACH_CHORWELLE`. Die Geschichte ist freiwillig: Sie schläft
  (`Chorwerk.schlaeft()`, `bereit` ohne `aktiv`), bis jemand am `Grubenfunk` in der Schachthalle abhebt (`annehmen`);
  vorher kein Pegel, kein Funk, der Hauptschalter gibt direkt Strom, die Leiste zeigt `Grubenplan._frei`. Kapitel 1 „Blackout“: `strom_abfangen`, der Hauptschalter
  fährt die Turbine an (halten in der Turbinenhalle), dann Strom und Obersteiger; Belohnung `Lokwerkstatt.verschenken`.
  Lejla funkt Text (`Chorwerk.FUNK`, jede Zeile in `Englisch.TEXTE`) in der Zielleiste; keine Systemstimme
  (`Tonband.SYSTEMSTIMME`). Der Boss kommt nur, wenn die Regie läuft. Neue Kapitel als Schritte in `Chor`, Ziele in
  `Grubenplan._chor`. Kapitel 2 „Rollende Festung“ (`Chor.Festung`): `Kristallfracht` (Modell `kristallbombe` in
  `blender/bunker/quest.py`, Trefferzone auf Ebene 4) wird am Reaktor auf die Bahn geladen, Zombies daneben und eigene
  Treffer setzen ihr zu (platzt = `Granate.druckwelle`, Pegel +10 %); oben Grubenwarte halten, dann Betriebsführer;
  Belohnung `Wachanlage.uebergeben` und Wettertüren umsonst. `Chorwerk.dringend()` lässt kein Ortsziel die Geschichte
  in der Leiste verdrängen. Kapitel 3 „Der Sender“ (`Chor.Sender`): `Sendemast` (`quest/sendemast.gd`) steht immer in
  der Direktion (`Chefetage._direktion`, Anker `sendemast`), das Chorwerk weckt ihn; Pulse treffen, wer die Kristallsäule
  sieht (`Sendemast.deckung`), drei Verstärker zerschießen, dann der Gastgeber als Direktor; Belohnung über
  `Chorwerk.sender_stimmt` (eine Stufe der Waffenleiter mehr). Finale „Herz + Ausfahrt“ (`Chor.Finale`, `Chor.Ende`): Mutterader
  über `Questwerk.ader_wecken`, Wahl an der Haspel (scharf oder Prämie), 90 s bis alle auf der Zeche sind, drei Enden über
  `Regie.sieg` mit `statistik.ende_titel`/`ende_farbe`; `Chorwerk.uebernimmt_sieg` hält den Sieg der letzten Schicht zurück.
  Test mit eigenem Bunker: `nur=finale_allein`. Sichtkontrolle: `foto.gd chor=funk|turbine|boss|chorwelle|laden|fahrt|warte|mast|laden3|direktor|wahl|ausfahrt pegel=0.6 funk=halb`.
- Run (`modi/runs/`, `doku/run-modus.md`): `Run.ABSCHNITTE` ist der Standardweg, `Run.ABZWEIGE` die zweite Möglichkeit je
  Etappe, `Run.WEGE` die Schotte je Herkunft. Die `RunRegie` merkt sich den gewählten Abschnitt je Etappe in `route`
  (`abschnitt_von()`), nie direkt `Run.abschnitt(abschnitt)` fragen. Im Run meldet der Stromhebel nur
  (`Bunker.strom_abfangen`, `stromhebel_gezogen`).
- Tastenbelegung: Eine neue Aktion bekommt ihre Taste in `Steuerung.BELEGUNG` (bzw. `MAUS`), ihren Gamepad-Knopf in
  `Belegung.PAD_STANDARD` und eine Zeile in `Belegung.GRUPPEN`/`NAMEN` (`kern/belegung.gd`), dann ist sie frei belegbar.
  Sichtbare Hinweise nennen Tasten nie fest: `Steuerung.taste("benutzen")` bzw. `{aktion}` im Text eines Kaufpunkts
  (`Steuerung.tasten_einsetzen`). Menüs brauchen einen Fokus (Gamepad: Steuerkreuz, A, B = `ui_cancel`).
- Beschriftung: Schrift an Wänden über `Einrichtung._schild(…, art)`, jede Art sagt, wie sie dorthin kam (`Schilder.ARTEN`:
  schablone, druck, email, messing, edel, hand, ritz, kreide; `maps/baukasten/schilder.gd`). Emailschilder setzen ein Blender-Schild
  hinter die Schrift: Unter- oder übereinander gestapelte Schilder brauchen Abstand, sonst überlappen die Platten. Andere Label3D
  bekommen wenigstens `Schilder.schrift("druck")` bzw. `Schilder.gestalten`; nie die Standardschrift für Beschriftung im Bunker.
- Ziele im HUD: `Grubenplan` (`ui/grubenplan.gd`) rechnet Hauptziel (Run, Schichtbeginn, Geschichte) und eine Sache
  nebenher aus und setzt `kapitel`, `titel`, `warum`, `schritte` ([Text, OFFEN/JETZT/FERTIG], höchstens vier); die
  `Zielleiste` (`ui/zielleiste.gd`) zeichnet sie links mit Richtung und Ring am Ziel. Aktion „ziel“ (Tab) schaltet
  Geschichte → Nebenher → aus, „karte“ (M) öffnet den Plan. Keine festen F-Tasten für Ziele; neue Ziele als Zweig dort.
  Serie (`Schichtwerk.serie`) und Ausraster-Ladung der Waffe zeigt der `Kampfzeiger` (`ui/kampfzeiger.gd`) unten in der Mitte
  als Zeichen ohne Text; Sichtkontrolle: `foto.gd kampf=12:0.7`.
- Startszene ist das Hauptmenü (`ui/menue.tscn`); F3 führt aus jeder Map dorthin zurück. Eine neue Map bekommt einen Pfad in
  `Steuerung` (`kern/eingabe.gd`) und einen Eintrag in `Hauptmenue.EINTRAEGE`. Die Maus fängt der Spieler beim Start (`Steuerung.fangen`).
- Kollisionsebene 16 (`Spieler.EBENE_SPERRE`) sind Sperren nur für den Spieler (Geländer der Zombie-Grube); Schüsse und Zombies gehen durch.
- `pruefen.py` wertet jede Godot-Zeile mit `ERROR:` oder `SCRIPT ERROR` als rot, auch Warnungen beim Beenden.
  Es startet Godot mit `--fixed-fps 60`: Jedes Bild rechnet 1/60 s Spielzeit, ohne auf die Uhr zu warten. `test_ablauf`
  wartet darum in Spielzeit (`warte`, `warte_bis`; `warte_bis` gibt erst nach Spielzeit und Uhrzeit auf), nie mit eigenen
  Schleifen über `Time.get_ticks_msec`. Spielmechanik misst Zeit in Spielzeit (`tarnung.uhr`, Physikbilder), nicht nach
  der Uhr, sonst läuft sie im Test langsamer. Einzeltest: `godot --headless --fixed-fps 60 --path spiel --script
  res://tests/test_ablauf.gd -- nur=quest_allein`. Teile im großen Bunker räumen am Ende ihre Zombies weg, sonst
  erwischt die Welle den Spieler in einem späteren Teil (zufällig rot).
- Jede Lampe beleuchtet nur die Render-Ebene ihres Bereichs (`Bunker.ebene_von`), sonst scheint Licht durch Wände. Neue Lampen über `Beleuchtung`
  als direkte Kinder der Map: Der `Lichtblick` hängt sie unter einen Halter je Bereich und schaltet sie aus, solange man den
  Bereich nicht sieht. Kurzlebige Effekte (Partikel, Zahlen) ohne Schatten, sonst zeichnet jede Schattenlampe neu.
  Leistung messen: `python3 messen.py` (Joni, echte Grafikkarte), F4 im Spiel.
- Licht und Helmkamera (`doku/licht-und-kamera.md`): Zahlen der Stimmung in `Lichtstimmung`, Umgebung des Bunkers in
  `Grafik.umwelt()`. `Lichtregie` (`bunker.lichtregie`) gibt nur den nächsten Lampen Schatten (`SCHATTEN_PLAETZE` je Stufe) und
  lässt sie bei Bossen zucken. Die Linse der Helmkamera (`Optik`, CompositorEffect, gestellt von `ui/linse.gd`) wölbt das Bild:
  `kamera.fov` nur über `Optik.weit`/`eng` setzen und lesen, Orte der Welt auf dem HUD durch `Optik.bildort` schicken;
  Bildstörung über `bunker.hud.linse.stoeren(stärke, dauer)`. Die Grubenlampe trägt jeder vom Start weg. Schnelle Fotos mit
  echtem Forward+: `tests/lichtprobe.gd` (Aufruf im Kopf der Datei).
- Raumschlaf (`maps/bunker/raumschlaf.gd`): Nur der Bereich des Spielers und seine Nachbarn (`BunkerPlan.abstand` ≤ 1, Graph
  aus Durchgängen und Förderkorb-Halten) sind wach; die Einrichtung aller anderen hängt unter `Bereich_<Name>` und ist
  unsichtbar und angehalten (`process_mode` DISABLED: auch Tweens, Timer, Klänge). Alles, was `Bunker._ready` nach der
  Raumhülle als Kind der Map baut, kommt dorthin (Zuordnung über Render-Ebene, sonst Ort); Logik über mehrere Bereiche
  (Förderkorb, Rohrpost, Schotte, Sammlung) bleibt draußen. Was man durch eine Öffnung sieht (`BunkerPlan.durchblicke`,
  Melder auf Render-Ebene 21 = `Raumschlaf.EBENE_MELDER`, die nur die Kamera sieht, keine Spiegelungssonde), wacht auf.
  Tests, die in einem fernen Bereich etwas tun, stellen den Spieler vorher dorthin. Texturen der `Stoffe` sind geteilt: nie eine davon für ein einzelnes Material verändern.
- Tarnung (`doku/tarnung.md`): Zombies jagen nur, wen sie sehen (Licht am Spieler aus dem `Lichtmesser`, Ducken, Tempo) oder hören.
  Neue laute Dinge rufen `Tarnung.laerm(baum, ort, weite)` auf; Zeitpunkte der Tarnung laufen über `spieler.tarnung.uhr` (Spielzeit).
- Klang: Zombie-Stimmen und Atmo sind gebacken (`klang/gebacken/*.wav`). Schüsse ebenso (`schussklang.gd`: Schichten je Waffenart,
  Bus „Schuss“ mit Hall je Raum). Nach Änderungen an `stimme.gd`/`atmo.gd`/`schussklang.gd`/`kammerklang.gd` neu backen:
  `godot --headless --path spiel --script res://klang/backen.gd`, dann `--import`. Hall je Raum, Boden der Schritte und Fernes macht die
  `Klangregie` (im Bunker). Zombie-Leerlaufrufe begrenzt `Klang.stimme_frei` (kein Chor). 3D-Klänge auf dem Bus „Raum“ schaltet die Klangregie
  hinter Wänden auf „Dumpf“ (Strahl vom Ohr); neue Klänge in der Map also über `Effekte.klang_bei` bzw. Bus „Raum“.
- Musik: Soundtrack gebacken (`klang/musikstueck.gd`, `klang/instrumente.gd`, neu backen mit `backen.gd -- musik`, dann `--import`;
  die `.import` der `musik_*.wav` stehen auf PCM, `compress/mode=0`). Autoload „Tonspur“ (`klang/musik.gd`) spielt Menüthema bzw.
  sechs Schichten im Takt (AudioStreamSynchronized: ruhe, lauern, kampf, hetze, boss, herz), die sich nach `Spannung.anteile` ablösen,
  und liest die Lage nur aus `regie`/`bude`/`spieler` der Map – Maps nicht umbauen, neue Auslöser in `Musik.lage_von` und
  `Spannung.ziel`. Schleifenlängen müssen ganze Takte sein und in die Ruhe-Schicht (16 Takte) passen. Lautheit je Stück in
  `Musikstueck.ZIEL_RMS` (gemessen ohne Tiefbass), Mischung in `Spannung.PEGEL`.
- Gruselmodus „Geisterschicht“ (`modi/geisterschicht/`, `Steuerung.GEISTER`): `Geisterregie` erbt von `Regie` und dreht nur
  Stellschrauben, die Map bleibt gleich: Licht über `Beleuchtung.spannung` (Netz gedrosselt, Ausfall als Kaskade nach Abstand),
  `akku_setzen` (Scheinwerfer, Schachtlicht) und `notlicht_setzen`, Grundlicht über das Meta `grundlicht` der Umgebung (bleibt
  nach F2), Zombies über `Regie.zombie_werte`, Schreckmomente über `Spuk.pausen`, Musik über `grusel`/`ausfall` der Regie.
  Die Kopflampe hängt am Spieler (nicht an der Map) und meldet ihr Licht über `Spieler.eigenlicht` an die Tarnung.
  Zahlen und Logik ohne Szene in `geisterschicht.gd`. Sichtkontrolle: `foto.gd geister=1 strom=1 ausfall=1 schemen=1 lampe=0`.
- Gegner je Etage: Belegschaft in `ZombieKoerper.ETAGEN`, eigene Spezialgegner mit „etage“ in `Spezialgegner.ARTEN` (die Regie
  wählt nach der Etage des Einstiegs). Ausrüstung (Helme, Werkzeug, Schild, Tornister) baut `blender/gegner.py` →
  `assets/gegner/ausruestung/*.glb`, angebaut von `Montur` (`gegner/montur.gd`, Plätze kopf/ruecken/brust/hand_r/hand_l, ein
  zusammengelegtes Netz je Stück); Einträge mit „ziel“ sind `Schwachstelle`n (Area3D auf Ebene 4 ohne „zone“: Waffen melden sie
  über `Schiessding.melden`, das Schild hält). Licht am Gegner nur über `Gegnerlicht` (Bereichsebene, aus im Raumschlaf).
  Etagen-Bosse: Zahlen in `Bosse` (`gegner/boss/bosse.gd`), Verhalten erbt `Bossverhalten` (Helfer, Schwachstellen, Lichter);
  Bosswellen ab `Wellen.BOSS_AB` jede `BOSS_ALLE`-te Welle in `Regie.boss_rufen` (`bosswellen_an`, im Run aus). Bossleben hängt an der
  Waffenleiter (`Bosse.leiter_faktor(welle)`: etwa 12 s Dauerfeuer bei erwarteter Stufe, auch Zwischen- und Quest-Bosse; Koop über `Bosse.spieler`). `Zombie.boss`:
  keine Glieder ab, die Regie zieht ihn nie zurück, sondern setzt ihn näher. Behaviors hängen vor `add_child` am Zombie:
  Aufbau mit `call_deferred`, weil `Zombie._ready` erst danach läuft. Sichtkontrolle: `foto.gd gegner=grubenvogt,wuehler
  gegnerraum=kantine strom=1` (gegnerdreh=180 von hinten, gegnerzug=1 mit Angriffen).
- Elite (`gegner/elite/`, ab `Wellen.ELITE_AB`): Zahlen und Rechenlogik ohne Szene in `Elite` (`ARTEN`: Panzerhauer,
  Splitterläufer, Drusenkoloss; Anteil und Leben stehen bei den Wellen), der `Kristallpanzer` hängt als Node am Zombie
  (`Zombie.panzer`, `mindern` vor jedem Treffer): 70 % weg, solange die Waffe unter Stufe VI ist (`Elite.waffenstufe`
  liest das Feld `stufe` der Waffe in `Waffe.schiesst`; ohne Schützen, also Granate, Kern, Echo, zählt die Waffe in der Hand,
  die Grubenbahn über `Elite.stufe_quelle` als VI, Relikte als VI bzw. X). Treffer von hinten zählen voll, die offene Ader
  im Rücken ist die `Schwachstelle` „ader“ (zerschossen = Panzer platzt ab, `brechen`). Panzerteile in `blender/gegner.py`
  (Stoffe „kristall-…“ bekommen `Montur.kristall_stoff`), Klänge in `klang/eliteklang.gd` (`backen.gd -- elite`). Die Regie
  mischt sie nur ein (`Elite.waehlen` in `_spawne`). Tests stellen die Stufe mit `Elite.stufe_fest`.
  Sichtkontrolle: `foto.gd gegner=panzerhauer,splitterlaeufer,drusenkoloss panzer=abprall|durch|bruch gegnerdreh=180`.
- Anzug (`spieler/anzug.gd`, Station `kaufen/anzugstation.gd`, Modelle `blender/bunker/anzug.py`): Das Modul „kopflampe“ setzt die
  `Kopflampe` der Geisterschicht ohne Akku und stärker an den Helm (`Spieler.kopflampe`, die linke Hand greift über `Anzug.helmgriff`
  an den Kopf). Der Prallschild ist kein Modul, sondern Ladungen (`Anzug.schild`, an der Station gekauft): `Spieler.schaden_nehmen`
  fragt zuerst `Anzug.schild_faengt`, das Bild macht `spieler/prallschild.gd` (Shader-Hülle um die Kamera, Ebene der Waffe).
  Sichtkontrolle: `foto.gd module=panzerplatte,kopflampe schild=1|2|3 helm=1`.
- Anzugraum (hinter der Rüstkammer, `maps/bunker/ruestkammer.gd`, Modelle `blender/bunker/anzugraum.py`, Klänge `klang/anzugklang.gd`,
  `backen.gd -- anzug`): Vor der Anzugstation steht das `Anzuggeruest` (`kaufen/anzuggeruest.gd`, `anzugstation.geruest`): vier
  Werkzeugarme aus zwei Gliedern (Winkel aus `Anzuggeruest.greifen`), Show über `aufruesten(spieler, art)` → `show_fertig`; dort lädt man
  den Prallschild. Haken für Mark II–V: `Anzugstation.mark_setzen(stufe)` (Mark-Leiter, Röhren an der Nordwand über `roehre_anmelden`),
  `geruest.markkauf` und `Drohnendock.kauf` (Kaufpunkte), `Drohnendock.abgeben()`, `Schubstand.zuenden()`,
  `Pruefstrecke` (Zeitmessung in `messen(ort, delta)`, Signale `gestartet`/`gemessen`). Alle hängen in `bunker.anker`
  (`anzuggeruest`, `drohnendock`, `pruefstrecke`, `schubstand`). Sichtkontrolle: `foto.gd anzugraum=show:1.5|show:1.2:innen|schub|dock|lauf|mark:3`.
- Anzug Mark II bis V (`doku/anzug-marks.md`): Stufen, Kosten und alle Zahlen ohne Szene in `Marks` (`spieler/marks.gd`,
  `GEBAUT` = bis zu welcher Stufe kaufbar), die Stufe steht in `Anzug.mark` (`mark_setzen`, Signal `mark_gestiegen`). Was eine
  Stufe am Spieler tut, baut `Anzugtechnik` an (Kind des Spielers, eigenes HUD-Zeichen `ui/anzugzeiger.gd` je Spieler); der
  Spieler selbst bekommt nur Stellschrauben (`duesen.tick`/`gelandet`, `unverwundbar_bis`). Gekauft wird am `Markkauf` an der
  Mark-Leiter des Anzuggerüsts (Punkte, Rohkristalle, Bosskern; die Stufe sitzt erst nach der Show, `Anzugstation._mark_fertig`).
  Mark II = `Schubduesen` (Doppeltipp oder Aktion „schub“, in der Luft einmal, Ducken in der Luft = Sturzflug, Landung stampft:
  `Stampfring`, `Zombie.wegblasen`); Nachbrenner über die Prüfstrecke (`Anzugstation.technik_anschliessen`). Mark III =
  `Schulterdrohne` (hängt an der Map, zeichnet auf `Zombie.EBENE_ZOMBIE`, markiert und schießt, Aktion „drohne“ =
  Angriffsbefehl; startet aus dem `Drohnendock`). Mark IV = `Schildkuppel` (Aktion „kuppel“ halten; wer drin steht,
  bekommt `unverwundbar_bis`, Zombies prallen über `wegblasen` ab), Mark V = `Ueberladung` (Kills laden über
  `Spieler._getroffen`, Aktion „ueberladung“: `Engine.time_scale`, `tempo_faktor`, Magazin bleibt voll, Brand im Umkreis).
  Tests legen die Technik mit `sp.technik.ablegen()` wieder ab und räumen vorher Wellen-Zombies weg; freigegebene Knoten
  in `warte_bis` über die Instanz-Id. Module in drei Stufen (Panzerplatte, Kopflampe, Injektor; `Anzug.AUSBAU`, `stufen`,
  `aufwerten`): Der `Modulkauf` wertet ein eingebautes Modul für Rohkristalle auf, die Wirkung macht `Modulausbau`
  (Splitter, Brennstrahl an `Kopflampe.licht`, Serum lädt über `Anzug.kill`).
  Armschild ab Mark II (`spieler/armschild.gd`, Zahlen `Marks.SCHILD_*`, Aktion „blocken“): `Spieler.schaden_nehmen` fragt
  `perfekt(von)` vor dem Prallschild und `faengt(menge, von)` danach; Bild in `Haende._armschild` (Modelle aus
  `blender/bunker/anzugarm.py`, Haltung über `Anzug.block` und `Haende.zur_kamera`), Stellschrauben `block_tempo`/`streu_faktor`.
  Ich-Sicht: Technik und Module sitzen als Modelle an den Ärmeln (`Haende._modell`, `arm_*.glb`), die Show des Gerüsts hebt
  die eigenen Arme ins Bild (`spieler/armschau.gd` an der Kamera, `Anzugtechnik.schau_starten`, Waffe unten über
  `Spieler.arme_weg`), der `Visierrand` (`ui/visierrand.gd`) ist über `Einstellungen.visier` abschaltbar.
  Sichtkontrolle: `foto.gd anzugraum=duesen|stampf|drohne|kuppel|ueber|module|schild:offen|arme:5:3.56:3`.
- Sprache (`sprache/`): Texte im Code bleiben deutsch, jeder neue sichtbare Text bekommt eine Zeile in `Englisch.TEXTE`
  (`sprache/englisch.gd`). Labels, Knöpfe und Label3D übersetzen feste Texte selbst; zusammengesetzte mit `tr("… %d") % n`
  (in statischen Funktionen `Sprache.t`). Texte, mit denen die Logik vergleicht (z. B. `Skilltree.hindernis`), bleiben deutsch.
- Nahkampf auf V: `waffen/nahkampf.gd` (hängt an der Kamera neben dem Arsenal, eigene Hände), Werte in `waffen/daten/nahkampf/*.tres`
  (`NahkampfDaten`), Modelle in Blender gebaut (`blender/nahkampf.py` → `assets/nahkampf/*.glb`, Stahl, Holz und
  das Blut nach Treffern kommen aus `Waffenoptik.hiebwaffe`), Bewegungen als Schlüsselposen im Raum der Kamera in `schwung.gd`
  (Sichtkontrolle: `foto.gd nahkampf=feueraxt hieb=0.53 hiebart=spalten hiebziel=1`). Während eines Treffers zeigt `Nahkampf.schlaegt`
  auf den Schlagenden (wie `Waffe.schiesst`); Tafeln zum Nehmen sind `Nahkampftafel` (`kaufen/`).
- Granaten: Vorrat und Zahlen in `waffen/granaten.gd`, Wurf und Explosion in `waffen/granate.gd` (G Handgranate, Q Resonanzkern mit der
  Resonanz der Waffe in der Hand). Der Knall ist als Schussklang-Art „explosion“ gebacken. Sichtkontrolle: `foto.gd wirkung=granate zeitlupe=0.03`.
- Waffenleiter (`magie/waffenleiter.gd`, Zahlen ohne Szene): Jede Waffe steigt von Stufe I bis X (`Waffe.stufe`, gesetzt über
  `Waffe.stufe_setzen(art, stufe, mutation)`), bezahlt mit Rohkristallen (`KRISTALLE`, Stufe X dazu ein Bosskern), Schaden nach
  `SCHADEN`. Die sechs Resonanzen sind die Art der Waffe; `Waffe.resonanz_stufe` ist nur noch ihre Form (1 = Stufe I–IV, 2 = ab V,
  `Waffenleiter.effekt`), `resonanz_setzen(art, 1|2)` bleibt für Editor, Karten und Belohnungen (Stufe I bzw. mindestens V). Auf
  III, VI und IX wählt man eine Mutation (`MUTATIONEN`, `Waffe.mutationen`, `hat_mutation`), ihre Wirkung steht in `magie/mutation.gd`
  (nur direkte Treffer, aufgerufen in `Waffe._schuss_strahlen`). Gekauft wird Stufe I–III am Stimmpult (`kaufen/resonanzwahl.gd`,
  `Waffenleiter.STIMMWERK_BIS`), Stufe IV–X und die Mutationen im Rüstwerk; die Zahlen der Leiter sind gemeinsame Zahlen des
  Umbaus „Langzeitspaß“. Relikte behalten ihre zwei Stufen für Punkte. Die Stufen gehören in einer Partie zur Waffenart des Spielers:
  `Arsenal.gemerkt` hebt Stufe, Resonanz und Mutationen einer abgegebenen Waffe auf und gibt sie zurück, wenn er dieselbe Art
  wieder nimmt (`tausch_hinweis` für Kaufpunkte). Sichtkontrolle: `foto.gd pult=0`.
- Rüstwerk (Grubenwehr, Abschnitt in `doku/zeche.md`): `Ruestwerk` (`kaufen/ruestwerk.gd`, Anker `ruestwerk`) ist Sockel, Kreisel und
  sechs Arme mit der Show (`aufladen`, parallele Tweens, Signal `fertig(waffe)`, im Raumschlaf sofort fertig), gekauft wird an der
  Ablage (`Ruestkauf`, Kasse `Ruestwerk.kasse`). `Mutationspult` (drei Hebel, kostenlos, `offener_platz`), `Pruefstand` (Platte auf
  Ebene 4, Schaden je Treffer und je Sekunde), `Meisterwand` (`zeche/meisterwand.gd`: Vitrine je Waffe, Zeile von Trupp 4 auf der
  Einsatztafel). Modelle `blender/bunker/ruestwerk.py`, Klänge `klang/ruestklang.gd` (`backen.gd -- ruest`). Einzeltest
  `nur=ruestwerk_allein`, Sichtkontrolle `foto.gd ruestwerk=7:3.4 strom=1 mutationen=1 treffer=1`.
- Endbilder (`waffen/endbilder.gd` Zahlen ohne Szene, `waffen/endbild.gd` Anbau, `waffen/sonderschuss.gd` Wirkung): Eine Waffe mit
  Eintrag in `Endbilder.WAFFEN` bekommt ab Stufe IV, VII und X eigene Ausbauteile (der Resonanz-Aufsatz bleibt daneben sichtbar)
  (`assets/waffen/endbild/<kennung>_<1|2|3>.glb` aus `blender/endbilder.py`), ab V einen eigenen Schussklang (`Schussklang.ARTEN`,
  `backen.gd -- endbild`) und auf X Namen und Sonderschuss (Schrotorgel: Register wechselt beim Durchladen, Hornisse: Dauerfeuer
  wird schneller und sucht Köpfe, Schichtende: Stempeluhr lädt nach zwölf Treffern den Bohrschuss; Letzte Instanz
  (Dienstpistole): jeder 15. Schuss ein Doppelschuss, Nachtwächter (Wachpistole): Kopftreffer blenden, Näherin
  (Schnellfeuerpistole): Treffer nähen Zombies aneinander, Richter (Revolver): jeder 6. Schuss explodiert; Zwillingsschlund
  (Doppelflinte): zwei Schüsse kurz hintereinander = Feuerstoß, Markscheider (Zerleger): drei vermessene Zombies teilt ein
  Lichtnetz, Vernieter (Nietkanone): Nieten heften fest und platzen über `Sonderschuss.platzen`; Schwarm (Wespe): Treffer in
  Folge wecken Splitter, die mitschießen, Grubenbrand (Schlagwetter): jeder Stoß lässt eine Gaswolke stehen, der nächste zündet
  sie, Die Teufe (Bohrkopf): das `Bohrgeschoss` bleibt am Ende stehen und frisst weiter). Zähler laufen über
  `Endbilder.schritte`/`zaehlen`, Wirkung je Treffer über die Haken `Sonderschuss.vor_treffer`/`treffer` in `Waffe._strahlen`. Im glb sagt der Anfang des
  Knotennamens die Bewegung (`fest`, `dreh`, `gegen`, `lauf`, `pump`, `balg`, `stoss`, `zeiger`, `zug`, `ton0`…), der Name der Fläche den
  Stoff (`Endbild.STOFFE`, `kristall` = Farbe der Resonanz). Was ein Ausbau an der Waffe ersetzt, steht in `Endbild.BAU`. Die
  Grundmodelle in `assets/waffen/*.glb` sind die Bunkerstahl-Modelle ohne Blender-Quelle: Maße aus dem glb lesen, nie
  `blender/schusswaffen.py` laufen lassen. Zustand je Waffe in `Waffe.takt` und `Waffe.sonder_geladen`. Das Spektakel (nur Bild, keine Zahlen) macht `Endbildschau`
  (`waffen/endbildschau.gd`, Kind des Endbilds, Tabelle `STIL` je Waffe in Modellmaßen): Dampf aus Ventilen, Funken und
  Hitzeflimmern nach Dauerfeuer, Licht an der Waffe ab VII (auf X stark), eigenes Mündungsbild/Leuchtspur ab VII
  (`Endbild.schuss_bild`, Maße in Modelleinheiten, die Waffe in der Hand ist klein) und `wow` beim Sonderschuss
  (`Sonderschuss._wow`: Beben, Rückstoß, Blitz). Steigt der Ausbau, zeigt `Waffe._aufstieg_zeigen` die Aufstiegs-Show
  (`Endbild.aufbauen`) mit Blick auf die Waffe. Sichtkontrolle:
  `tests/foto_endbild.gd -- <ordner> waffe=pumpgun stufen=4,7,10 blick=seite breit=1`, in der Hand `foto.gd waffenstufe=10` (`schuesse=3 standbild=1 warten=4` hält das Mündungsbild fest, `aufbau=0.7`,
  `besichtigen=1.2`, `hitze=1`, `wow=1`).
  Einzeltest: `nur=endbilder_allein`.
- Kurzlebige Effekte (`effekte/effekte.gd`): Teilchen, die nach `add_child` an ihren Ort gesetzt werden, brauchen vorher
  `emitting = false` und danach `emitting = true`, sonst entstehen bei `explosiveness = 1` alle schon beim Einhängen im Ursprung der
  Map (so waren Funken, Staub und Blut lange unsichtbar). Netz und Form je Stoff liefert `Effekte._netz`. `Schwebstaub`
  (`effekte/schwebstaub.gd`) hängt am Spieler und fängt nur Lampenlicht, die Farbstimmung aller Szenen steht in `Grafik.farbstimmung`.
  Sehr kurze, häufige Klänge (Schritte, Treffer) als WAV, nicht als OGG: Jeder OGG-Start kostet knapp 1 ms.
- Waffen und ihre Effekte (`doku/waffen-effekte.md`, nur Bild): Rauch, Feuer, Funken, Blitze, Bahnen, Druckwellen, Scherben und
  Brandflecken kommen aus dem Baukasten `Effektwerk` (`effekte/effektwerk.gd`, Bilder aus `blender/effekte*.py`), nie aus eigenen
  Kugeln und Zylindern. Explosionen macht `Knall`, Mündungen `Muendungsfeuer`, Sonderschüsse `Sonderbild`,
  Kerne `Kernbild`. Neue Bilder, Netze und Decals kommen in die Listen des `Vorwaermer`s (lädt sie beim Start, sonst ruckelt der erste
  Schuss); Eckpunkte aus `netze.glb` nur über `Effektwerk.netzdaten`/`buendel`, Kurzlebiges auf `Effektwerk.EBENE`. `Befall` (`magie/befall.gd`) lässt jede Resonanz über Waffe und Zombie wuchern, `waffenstahl.gdshader` macht
  Stahl und Holz, `schmiedeglut.gdshader` die glühenden Teile beim Aufstieg. In Shadern immer `abs(PROJECTION_MATRIX[1][1])`: Unter
  Vulkan ist der Wert negativ, Bahnen und Funken verschwinden sonst ohne Meldung. Sichtkontrolle in echtem Forward+ ohne Map:
  `tests/foto_effekte.gd -- <ordner> liste=singularitaet:10:tod,keine:10:schuss bilder=3,10,24` (Aufruf im Kopf der Datei).
- Nur frei lizenzierte Assets (CC0, CC-BY, MIT), jede Quelle in `spiel/CREDITS.md`. Keine Herstellernamen, nichts aus CoD.
- Ohne Grafikkarte: Sichtkontrolle mit `spiel/tests/foto.gd` unter Xvfb (Kompatibilitäts-Renderer, ohne SDFGI und Nebel; `hell=1.3`
  hellt dunkle Räume fürs Foto auf, `ansichten=name:x:z:gier:nick:y` für Orte im Krater). Bildrate misst Joni.

## Klub 09

Im Wellenmodus initialisiert Bunker den Klub nach dem Schichtwerk. Handel und Casino liegen unter `spiel/maps/bunker/markt/`, der interaktive Teil der Stationen in `spiel/schicht/handgriffe.gd`. Die Menüs teilen sich eine Ebene und pausieren die Partie nicht. Beim Schließen den Mausfang immer wiederherstellen. Die Bedienpunkte für Meisterstücke bleiben separat.
Jeder Handel ist eine Karte „Du gibst → Du bekommst“ mit Bildern statt Text (`markt/auslage.gd`: Münzen, Karten, Reiter, Spielkarten, Druckuhr;
Bilder in `markt/marktbilder.gd`, Unbekanntes zeichnet `Skillbilder`). Karten sind Knöpfe ohne Text, ihr Titel steht im Meta `titel`
(Tests klicken danach, der Fokus kehrt nach dem Neuaufbau dorthin zurück). Neues Angebot: Karte mit `a.karte(…, a.tausch(gibt, kriegt, knapp))`,
neues Bild als Zweig in `zeichnen` (marktbilder.gd). Sichtkontrolle: `foto.gd markt=waren|tauschtisch|runde`.
Der Markt ist die **Tiefe Börse**: Halle 25 × 20 m im alten Wetterschacht (Raum `markt`, Boden 3,2 m über der Zeche, südlich des
Wetterkanals, darum der Stollen vom Schachttor an der Hängebank). `Boersenbau` (`markt/boersenbau.gd`, erbt `Zechenbau`) baut sie für
`Nebenraeume._markt`: Käfig „die Grube“ mit Tribünen, drei Buden aus Grubenwagen (`BUDEN`: Ware, Bajo, Aufträge, je ein Kaufpunkt auf
eine Seite des Klub-Menüs), der Stuhl (Implantate, siehe unten), Kopfgeld-Tafel, Tresortür (dahinter kommt der Pokerraum),
Lichterketten. Modelle in `blender/bunker/boerse.py`. Die `Toruhr` (`markt/toruhr.gd`, Zahlen ohne Szene in `Boerse`) lässt das Tor
`Boerse.TOR_ZEIT` offen, läuft nur, solange jemand in der Halle steht und die Regie läuft, wirft dann hinaus und sperrt den Einlass
bis zur nächsten Welle. Räume, die sich auf einer Etage berühren, bekommen von selbst einen Durchgang: Die Halle berührt darum
keinen. `Nebenraeume._im_markt` prüft auch die Höhe (darüber liegt die Chefetage). `Boersenbau` setzt `nr` am Ende von `bauen` auf
null (sonst Kreis mit `Nebenraeume.boerse`, Lecks beim Beenden). Geschäfte ohne Menü führt das `Boersenwerk`
(`markt/boersenwerk.gd`, `boerse.werk`, nur im Wellenmodus, Zahlen in `Boerse`): Wechselstube (`wechselpreis`, Bajos Rohrpost zahlt
denselben Kurs), Bar (ein Drink bis zum Ende der nächsten Welle über `sprint_faktor`/`schaden_faktor`/`nachlade_faktor`), Presse
(`Waffe.uebertakt` 0–3 über Stufe X, `uebertakt_setzen`, platzt = zurück auf `UEBERTAKT_FALL`) und das Kopfgeld für die nächste
Welle (Steckbrief je Welle, Pfand). Tests würfeln nicht (`werk.wurf_fest`). Die Kämpfe in der Grube führt der `Grubenkampf`
(`markt/grubenkampf.gd`, `boerse.kampf`): je Welle zwei Figuren ohne Verstand aus `ZombieKoerper.laden` (keine Zombies der Regie),
Quoten aus `Boerse.GRUBE_KAEMPFER`, gesetzt wird am Wettstand in Schritten, die Glocke startet (`laeuten`). Hinter der Tresortür (Westwand) liegt Bajos Spielsaal (`markt/spielsaal/`, Räume `tresorgang` und
`spielsaal`, beide mit `kammer = "markt"`): `Saalbau` (`boerse.saal`, erbt `Zechenbau`) stellt `Tresortuer`, Poker- und
Blackjack-Tisch mit `Geber` (Zombie, Kopf folgt dem Spieler) und die Geräte `Grubenrad`, `Druckkessel`, `Schmuggelaufzug` auf
(Zahlen ohne Szene in `Saalplan`, je Gerät Hausvorteil, `teste_saalplan`; Tests würfeln nicht über `wurf_fest`).
Poker: Regeln, Wertung, Rake und KI ohne Szene in `Poker`, eine Hand in `Pokerrunde` (Ereignisse, die der `Pokertisch`,
`saal.poker`, in Spielzeit zeigt), Tischwahl als Klub-Seiten „tische“/„freier“ (`spielsaal/tischwahl.gd`), Züge am `Pokerpult`;
Chips = 1/10 Kristall, Haustische mit Preis in `Poker.HAUSTISCHE`. Tests legen Karten mit `stapel_fest`, Gäste-Züge mit `ki_fest`. Blackjack: Regeln
und Hausvorteil ohne Szene in `Blackjack`, der `Blackjacktisch` (`saal.bj_tisch`, vier Ringe für Koop, Pult `Blackjackpult`)
teilt aus; Tests legen Karten mit `karten_fest`. Am Tisch sitzt man chillig: Beide Pulte erben `Tischpult`
(`spielsaal/tischpult.gd`: Maus bleibt frei, Klicks neben dem Pult fangen sie nicht, Zielen halten = umsehen), die Plätze
haben `Platz.tisch` (Waffe ruht über `Spieler.arme_weg`, `Hud.ruhig` versteckt Kampfteile, `Spannung` deckelt die Musik über
`lage.tisch`, die Tor-Uhr steht über `Boerse.tor_rest`) und `Platz.sichtfeld`. Karten zeichnet `spielkarte` in `markt/marktbilder.gd` als
echtes Blatt (Augen nach `augen(rang)`, Bildkarten, Index in zwei Ecken), `Kartenbild` backt sie einmal in einen Atlas mit
Mipmaps; die eigene Hand hängt groß über dem Pult an der Kamera (`Pokertisch._hand_lage`). Bajos Casino-Menü (nur noch Blackjack) öffnet nur der geheime Tisch der
Chefetage; `nebenraeume.casino` ist ein Ring am Blackjack-Tisch (Ziel im Grubenplan). Modelle `blender/bunker/spielsaal.py`, Klänge
`klang/saalklang.gd` (`backen.gd -- saal`). Sichtkontrolle `foto.gd saal=tuer|eingang|poker|blackjack|rad|kessel|aufzug|sued saalzug=1` (am Tisch `saal=poker|blackjack saalzug=1`).
Implantate am Stuhl (Klub-Seite „stuhl“, `markt/stuhlseite.gd`): Arten, Zahlen und Regeln ohne Szene in `Implantate`
(`maps/bunker/implantate.gd`: zwölf Arten, je eins in den Steckplätzen Kopf/Herz/Hand, Stufe II „Nachschärfen“ und Ausbauen für
Rohkristalle; Nummern 0–5 sind die ersten sechs), die Wirkung macht `Langnacht` (`teile`, `stufen`, `_anwenden` baut Dauerwirkungen
an und wieder ab, Rest an `_treffer`/`_kill`/`_physics_process`). Fremde Bereiche bekommen nur Stellschrauben (`Spieler.drusen_extra`,
`drusen_laerm`). Bilder in `marktbilder.gd`, der Körper `Auslage.Koerper`. Sichtkontrolle `foto.gd markt=stuhl|stuhl_leer|sektor rollen=700`.
Sichtkontrolle: `foto.gd boerse=halle|tor|grube|buden|stuhl|kopfgeld|tresor|sued|bar|wechsel|presse toruhr=45`
(im Kompatibilitäts-Renderer reichen die Lampen je Objekt nicht: fürs Foto `rendering/limits/opengl/max_lights_per_object=48` in einer `override.cfg`).
