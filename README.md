# Schacht 9

Zombie-Survival-Shooter in der Ich-Perspektive, gebaut mit **Godot 4.7.2**. Spielt in einem unterirdischen Forschungsbunker:
Shooter-Look der frühen 2000er mit modernem Licht (globale Beleuchtung, Spiegelungen, Volumen-Nebel).

Bauplan: <https://claude.ai/artifact/3gmkCsayJ5vGaSXkmgLJeb> · Umsetzung Schritt 1: [`doku/plan-schritt-1.md`](doku/plan-schritt-1.md) ·
Schritt 2: [`doku/schritt-2-bunker.md`](doku/schritt-2-bunker.md) · Verstecken: [`doku/tarnung.md`](doku/tarnung.md) ·
Run-Modus: [`doku/run-modus.md`](doku/run-modus.md)

## Spielstand

Ab hier ist es ein Spiel: Man startet mit der gewählten Startwaffe und 500 Punkten in der Schachthalle, Welle um Welle
kriechen Zombies aus Lüftungsschächten, Rohren und Bodengittern.

- **Acht Waffen** in vier Arten, man trägt zwei (wechseln mit Mausrad oder 1/2, die Waffe wird dabei gezogen):
  Pistolen: Dienstpistole, Wachpistole, Schnellfeuerpistole, Revolver · Schrot: Pumpgun (lädt Patrone für Patrone,
  repetiert nach jedem Schuss), Doppelflinte · Maschinenpistole · Sturmgewehr (Holzschaft, Dauerfeuer). Schrot verteilt
  8 bis 10 Kugeln, die pro Zombie als ein Treffer zählen. Jede Art hat ihren eigenen Schussklang.
  **Durchschlag**: Kugeln von Sturmgewehr (ein Zombie) und Revolver (zwei) fliegen durch den Getroffenen weiter und
  treffen den nächsten dahinter mit 60 % der Wucht (`WaffenDaten.durchschlag`, `Schaden.nach_durchschlag`); der
  schwere Lauf gibt jeder Waffe einen Zombie Durchschlag dazu. Lohnt sich, wenn das Rudel im Gang hintereinander kommt.
- **Startwaffe** im Hauptmenü wählen (alle Waffen, gilt für alle Maps und wird gespeichert).
- **Waffeneditor** im Hauptmenü („Anpassen“): Die Startwaffe steht groß über die ganze Fläche (ziehen dreht, Mausrad
  zoomt), Marken an der Waffe zeigen die Plätze. Links alle Waffen nach Art, rechts die sechs Plätze als Kacheln: ein Klick
  zeigt darunter nur die Aufsätze, die an diese Waffe passen, mit ihrer Wirkung; Zeigen auf einen Aufsatz zeigt vorab, was er
  an den Werten ändert. Dazu eine Resonanz mit Waffenstufe I–X und unten die Werte als Balken im Vergleich zur nackten Waffe.
  Der Schalter oben rechts wählt den Spawn: **Frei** (mit Aufsätzen und Resonanz aus dem Editor) oder **Normal** (nackte Startwaffe).
- **Wandkauf**: Jede Standardwaffe außer der Dienstpistole hängt im Bunker als beleuchtete Tafel an einer Wand (Preis 500 bis
  1400): Wachpistole in der Schachthalle, Pumpgun in der Brecherhalle, Doppelflinte im Stimmlabor, Maschinenpistole in der Kaue,
  Schnellfeuerpistole in der Rüstkammer, Sturmgewehr in der Waffenkammer, Revolver in der Turbinenhalle. Mit E kaufen; sind beide Plätze voll, ersetzt die neue Waffe
  die in der Hand. Eine Waffe, die man schon trägt, bekommt an ihrer Tafel Munition zum halben Preis.
  In Zombie-Grube und Schießstand gibt es eine **Waffenwand** mit den Standardwaffen zum freien Nehmen.

- **Rohrpost**: Für 750 Punkte eine Kapsel ziehen und die Lieferung mit E entnehmen. Der Pool enthält Standardwaffen und mit
  18 % Chance eine Sonderwaffe. Nach drei bis fünf Zügen ist die Leitung gestört, sobald ein anderer Bereich mit Station
  offen ist: Dampf statt Waffe, die Punkte kommen zurück, und die Kapsel zieht dorthin um. Zerleger,
  Nietkanone und Bohrkopf gibt es regulär über die Rohrpost. Im Freien Modus kannst du sie auch als Startwaffe wählen
  und mit einer Resonanz ausrüsten. Stationen: Schachthalle, Brecherhalle, Stimmlabor, Turbinenhalle, Kaue, Rüstkammer und oben im Leitstand.
- **Freier Modus**: Start mit 20000 Punkten und allen Aufsätzen zum Ausprobieren. Im normalen Modus startet man mit
  500 Punkten und nackter Dienstpistole.
- **Anzugmodule**: An der Anzugstation im Anzugraum (hinter der Rüstkammer) hängt ein Schutzanzug, daneben stehen die sechs Module in Vitrinen
  (Blick auf eine Vitrine, E kauft). Beim Kauf geht die Vitrine auf, ein Greifer an einer Laufschiene trägt das Modul zum
  Anzug und setzt es mit Funken an. Was eingebaut ist, sitzt danach sichtbar am Anzug (Brustpanzer mit Schulterstücken,
  Handschuhe, dicke Sohlen, Lampe am Helm mit Lichtkegel, Ampulle am Gürtel, Gurt mit Waffe über der Schulter), die Vitrine ist
  leer und ein Leuchtband am Sockel zeigt die belegten Plätze. Vier Module passen gleichzeitig in den Anzug.
  Das Rückenhalfter gibt einen dritten Waffenplatz (Taste 3). Der Notfallinjektor fängt einmal pro Partie einen tödlichen
  Treffer ab; seine Ampulle am Anzug und das Feld im HUD werden danach dunkel. Die Kopflampe sitzt wirklich am Helm
  (`Kopflampe` aus der Geisterschicht, ohne Akku): Taste der Kopflampe schaltet, die linke Hand greift dabei an den Kopf, und ihr
  Licht verrät einen an die Zombies. In der Geisterschicht macht das Modul die Lampe heller, weiter und sparsamer.
  Der **Prallschild** belegt keinen Platz: Man lädt ihn am Anzug der Station (1500 Punkte). Er fängt drei Schläge ganz ab,
  glüht danach kurz nach (fängt in der Zeit jeden Schlag umsonst) und stößt den Schlagenden zurück; mit der letzten Ladung
  zerbricht er in Scherben und muss neu geladen werden. Man sieht ihn als Wabenhülle am Bildrand (`spieler/prallschild.gd`,
  Einschlag und Risse je Ladung), als Schildgeber mit drei Zellen am linken Arm, als Blase um den Anzug der Station und als
  Waben im HUD. Unten links unter den Punkten zeigt das HUD die Anzugplätze mit einem Symbol je Modul.
- **Pausenmenü und Einstellungen**: Esc hält das Spiel an und zeigt das Pausenmenü (`ui/pausenmenue.gd`: Weiter,
  Einstellungen, Neu starten, Hauptmenü) über dem weichgezeichneten Bild. Die Einstellungen (`ui/einstellungsmenue.gd`,
  auch im Hauptmenü) regeln Mausempfindlichkeit, Maus beim Zielen, Sichtfeld, Lautstärke (Gesamt, Welt und Gegner, Waffen, Musik),
  Grafikstufe, Kamera am Helm (aus, Helmkamera, Bodycam), Bewegungsunschärfe, Bildratengrenze, Vollbild, VSync und Messwerte. Alles wirkt sofort und wird in
  `user://einstellungen.cfg` gespeichert (Werte in `ui/einstellungen.gd`); Ausrüstung und Skilltree bleiben dabei stehen.
- **Tastenbelegung und Gamepad**: In den Einstellungen öffnet „Tastenbelegung“ (`ui/tastenmenue.gd`) jede Aktion mit zwei
  Plätzen für Tastatur und Maus und einem fürs Gamepad: Platz wählen, Taste drücken; Entf, Rechtsklick oder Y leert ihn,
  doppelt Belegtes leuchtet rot und steht unten in der Liste, „Standardbelegung“ setzt alles zurück. Pause (Esc, Start),
  F2, F3, F4, F11 und +/− sind fest. Die Logik steht in `kern/belegung.gd` (gespeichert wird nur, was vom Standard
  abweicht, Abschnitt `[tasten]`). Gamepad ab Werk: linker Stick läuft, rechter sieht sich um, LT zielt, RT schießt,
  A springt, B duckt (im Sprint rutschen), X lädt nach oder benutzt (hat man etwas im Blick, benutzt X), Y wechselt
  die Waffe, LB Handgranate, RB Resonanzkern, L3 rastet den Sprint ein, R3 Nahkampf, Steuerkreuz ↓ fährt den
  Förderkorb runter, ← nimmt die vorige Waffe, ↑ schaltet die Kopflampe, Start hält an. Umsehen mit Kurve, Wende am Anschlag und einer
  abschaltbaren Zielhilfe (Blick über Gegnern ruhiger, zieht nie von selbst; `kern/gamepad.gd`); Tempo und „Blick
  umkehren“ in den Einstellungen. Alle Menüs gehen mit Steuerkreuz, A und B (Skilltree: Y legt an, LB/RB blättern;
  Waffeneditor: rechter Stick dreht, LT/RT zoomen; Zahlenpad: Y löscht). HUD, Kaufhinweise und Pausenmenü nennen die
  Tasten des Geräts, mit dem zuletzt gespielt wurde, an Sony-Pads mit deren Namen (Kreuz, L2 …).
- **Soundtrack**, selbst komponiert und gebacken (`klang/musikstueck.gd`, Instrumente in `klang/instrumente.gd`), d-Moll mit
  einem Leitmotiv: Im Hauptmenü ein ruhiges Thema (E-Piano, Flächen, Glocke). In jeder Map laufen sechs Schichten im Takt
  als Schleifen mit, die sich nach der Spannung ablösen statt sich nur zu stapeln (`klang/spannung.gd`): **Ruhe** ohne Takt
  (Dröhnen, Glastöne, gestrichenes Blech; ab und zu ein Gruselmoment), **Lauern** mit Herzschlag, Ticken und Streichern am
  Steg (Zombies suchen in der Nähe), **Kampf** mit Trommeln, galoppierendem Bass und Staccato-Streichern (ein Zombie jagt
  einen, es wird geschossen), **Hetze** mit dem Leitmotiv im Blech (Horde, Zombies ganz nah), **Boss** mit Blech, Taiko
  und Chor (Reaktorwesen, Bosswelle) und **Herz** (wenig Leben: rasender Herzschlag, Pfeifen im Ohr, die Musik wird
  dumpf). Die Spannung steigt schnell, hält kurz und klingt langsam ab. Dazu Einwürfe bei Wellenbeginn und Boss, Tod und
  geschafftem Run. Der Autoload „Tonspur“ (`klang/musik.gd`) liest dafür nur die Lage aus der Map; eigener Bus „Musik“
  mit Regler, in der Pause klingt die Musik gedämpft. Neu backen:
  `godot --headless --path spiel --script res://klang/backen.gd -- musik`.
- **Sprache**: Deutsch (Standard) oder Englisch, umschaltbar oben rechts im Hauptmenü und in den Einstellungen,
  gespeichert in `user://einstellungen.cfg`. Der deutsche Text im Code ist der Schlüssel, die englischen Texte stehen in
  `sprache/englisch.gd`; Godots TranslationServer übersetzt Labels, Knöpfe und Schilder von selbst (`sprache/sprache.gd`).
  Fehlt ein Eintrag, bleibt der Text deutsch; `test_ablauf` sucht im englischen Menü, HUD und Bunker nach deutschen Resten.
- **Bestwerte und Herausforderungen**: Im Hauptmenü unter „Herausforderungen“ (`ui/bestenseite.gd`) stehen die Bestwerte
  je Map und Modus (Wellen in Kolonie und Bunker zusammen, Run, Zombie-Grube, insgesamt) und 29 Herausforderungen mit Fortschrittsbalken.
  Wer eine schafft, bekommt einmalig Kernsplitter für den Skilltree und oft eine Tarnung (18 Stück: Werklack, Reaktorgrün, zehn realistische und sechs in Pixel-Art; wählbar auf der Seite
  und im Waffeneditor; im freien Modus sind alle frei). Das Endbild im Bunker nennt neue Bestwerte und geschaffte Herausforderungen, in der Grube werden sie
  angesagt. Logik und Liste: `herausforderungen/herausforderungen.gd` (neue Herausforderung = ein Eintrag in `LISTE`).
  Neun davon spielen Räume, Umbaukarten und Schichtbefehle der Zechenkolonie frei (nur Auswahl, keine Stärke); was es gibt und was
  noch fehlt, zeigt das **Raumbuch** im Hauptmenü (`ui/raumbuch.gd`, `doku/kolonie.md`).
  Die gewählte Tarnung liegt auf den Lackflächen der Waffen (Maske `*_lack.png`). Die Muster malt `waffen/tarnmuster.gd`
  (eigene Entwürfe aus Code: Rostschutz, Bunkerbeton, Grünspan, Beinhaus, Tinte, Kohlefaser, Obsidian, Lagekarte, Glutriss,
  Damastgold, Warnanstrich, Kernwabe, Überspannung, Blockschädel, Platine, Störsignal); gebacken nach `waffen/tarnungen/`
  mit `godot --headless --path spiel --script res://waffen/tarnung_backen.gd`, dann `--import`. Neue Tarnung = Eintrag in
  `Herausforderungen.LACKIERUNGEN` mit „art“ plus Malfunktion in `Tarnmuster`.
- **Waffenmodelle aus Blender**: Die acht Schusswaffen baut `blender/schusswaffen.py` per Skript (Baukasten in
  `blender/schusswaffen_baukasten.py`: Seitenprofile mit Fasen, Drehteile mit Bohrungen, Fräsungen, Nieten,
  Schablonenschrift): gestanzte Gehäuse, Griffrillen, gelochte Laufmäntel, Messing und rote Hülsen. Es legt die UVs aus,
  malt die Quellatlanten (`werkstoff/<waffe>_farbe.png`, `_orm.png` mit in Cycles gebackener Umgebungsverdeckung) und
  schreibt das glb mit Verweis darauf. Neu bauen: `pip install bpy==5.3.1` (Python 3.13), dann
  `python3 blender/schusswaffen.py [waffe …]`, danach die Pixel-Atlanten backen (nächster Punkt). Maße folgen
  `waffen/halterungen.gd`; die Oberkante von Kimme und Korn ist der höchste Punkt des Modells.
  Die Einzelstücke (Zerleger, Nietkanone, Bohrkopf, Wespe, Schlagwetter) baut `blender/sonderwaffen.py` nach
  `assets/waffen/sonder/`: ohne Atlas, jede Fläche heißt nach ihrem Stoff, `Sondermodell` setzt die Werkstoffe der Waffen,
  glimmende Kerne in der Kennfarbe und die Glut-Tarnung ein.
- **Waffen-Look** (`doku/waffen-effekte.md`): düster, gebraucht, echt. `waffen/waffenstahl.gdshader` legt über den Atlas der
  Modelle brünierten Stahl mit blank geriebenen Kanten, Kratzern, Rost in den Kehlen und Fingerspuren, geöltes Nussholz,
  Leder und Lack (`waffen/waffenoptik.gd` rechnet jedem Netz weiche Rundungen und den Abstand zur nächsten Kante vor).
  Die Bilder in `assets/waffen/stoffe/` rechnet `blender/waffenstoffe.py`, Hände, Wunderwaffen und Aufsätze nehmen
  dieselben über `waffen/werkstoffe.gd`. Lackmasken und Atlanten für die Tarnungen backt `waffen/optik_backen.gd`:
  `godot --headless --path spiel --script res://waffen/optik_backen.gd`, dann `--import`.
- **Skilltree**: Im Hauptmenü, drei Zweige (Schütze, Überleben, Arkan) mit je sieben Knoten als Baum aus Sechsecken
  (`ui/skillmenue.gd`, `ui/skillknoten.gd`, Bilder in `ui/skillbilder.gd`). Bezahlt wird mit Kernsplittern, die es am Ende
  jeder Partie gibt (drei je überstandene Welle, einer je acht Kills, im Run mehr). Am Ende jedes Zweigs wartet ein
  Kernstück (Abpraller, Zweites Herz, Kernbruch), das erst aufgeht, wenn 90 Splitter im Zweig stecken; Ränge nach allen
  eingesetzten Splittern, das Endbild nennt das nächste Ziel. Werte zum Start setzt `Bunker._skilltree_anwenden`, was
  während der Partie wirkt (Kopfgeld, Kaltes Blut, Jagdfieber, Lebensfunke, Adrenalin, Dickes Fell, Kernmagnet mit
  Kernsplittern zum Einsammeln, Bunkerzins, Funkenschlag, Zeitsplitter, Kernstücke) läuft in `skilltree/talente.gd` über
  `Regie.kill`. Neue Knoten sind eine Zeile in `skilltree/skilltree.gd`.
  Drei Seiten (Reiter oben, `Skilltree.SEITEN`): **Grundschicht** (die 21 Knoten oben), **Tiefenschicht** (je Zweig
  sechs Perks hinter dem Kernstück plus ein zweites Kernstück bei 900 Splittern: Kopfsalve, Letztes Gefecht, Splittersturm)
  und **Kuriositäten** (Schalter: Unfug wie Konfetti, Quietschköpfe, Ansager, Mondschwerkraft, Zeitlupen-Finale in
  `skilltree/spielereien.gd`; Wagnis wie Glaskanone oder Blutpreis, schwerer und dafür mehr Kernsplitter). Perks der
  Tiefenschicht wirken nur ausgerüstet: 3 Plätze, ab Rang „Schachtmeister“ einer mehr je Rang (höchstens 9 von 18),
  Umstecken per Rechtsklick oder R kostet nichts. Im freien Modus sind alle Schalter frei. Alles zusammen kostet rund
  4.200 Kernsplitter (16 Ränge).
- **Werkbank** in der Rüstkammer: An einer Lochwand hängen in drei Reihen 24 Aufsätze für sechs Plätze (Optik: Rotpunkt-,
  Holo- und Prismenvisier (grünes Absehen, mittlere Vergrößerung), Zielfernrohr für Gewehr und Revolver · Lauf:
  Schalldämpfer, langer, kurzer, Präzisions- und schwerer Lauf, Mündungsbremse (kaum Rückstoß, lauter) · Unterlauf: Griff,
  Laser mit sichtbarem Strahl, Zweibein (geduckt fast ohne Rückstoß) · Magazin: groß, Trommel, Schnellwechsel, Gurt,
  Doppelmagazin (jedes zweite Nachladen schnell) · Schaft: Klapp-, Präzisions- und Patronenschaft (doppelte Reserve) ·
  Abzug: Schnell-, Fein- und Salvenabzug (Dreierstoß)), 500 bis 2000 Punkte. Die neuen Modelle baut `blender/aufsaetze.py`
  (Stoff und Atlas wie die übrigen Bunkerstahl-Aufsätze); jeder Aufsatz hängt an der Wand mit seiner Mitte am Haken,
  so groß, wie sein Feld zwischen Platzname und Preisschild erlaubt (`Werkbank._an_haken`). Damit lässt sich umbauen: die MP mit schwerem
  Lauf, Präzisionsschaft und Feinabzug zum Gewehr, das Sturmgewehr mit Kurzlauf, Klappschaft und Schnellabzug fast zur MP. Draufschauen und E baut den Aufsatz an die Waffe in der Hand, ohne Menü; ein neuer
  Aufsatz ersetzt den im selben Platz. Was an welche Waffe passt und wo es sitzt, steht je Waffe in `waffen/halterungen.gd`
  (kein Dämpfer an Schrotflinten und Revolver, keine Optik an der Doppelflinte, Gurt nur am Sturmgewehr …); das gilt für
  Werkbank, Waffeneditor und Run-Karten. Magazine, Schäfte und Abzüge ersetzen das Teil des Modells (das Originalmagazin
  verschwindet), Läufe sitzen an der Mündung (an der Doppelflinte an beiden), an Pumpgun, Doppelflinte und Revolver wird
  „Schnellwechsel“ zum Patronenhalter an der Seite. Mit Schalldämpfer hören Zombies einen Schuss
  nur noch 6 statt 30 m weit; das Zielfernrohr vergrößert und zeigt beim Zielen den runden Blick durchs Glas.
- **Resonanzkammer** „Stimmwerk“ in der Rüstkammer (braucht Strom): eine riesige Stimmgabel zwischen zwei Hydraulikhämmern,
  sechs Orgelpfeifen (eine je Resonanz, jede mit eigenem Ton) und Pegelsäulen, alles aus Blender (`blender/bunker/stimmwerk.py`).
  Davor das Stimmpult: sechs schwebende Resonanzkristalle in Messingkrallen, jeder mit eigener Form (schwarzes Loch mit
  Akkretionsringen, Quarz mit Kupferwendel, Doppeloktaeder, Kristallgruppe, Ampulle mit Seelenfaden, Sanduhr im Zahnrad).
  Im Blick hebt sich ein Kristall, glüht auf, klingt in seinem Ton, und das ganze Stimmwerk färbt sich in seiner Farbe; beim
  Kauf entlädt er sich in Blitzen auf die Waffe; ohne Strom sinken die Kristalle dunkel in die Fassungen. Die Waffe schwebt zwischen die Zinken, die
  Hämmer schlagen an (Stufe I einmal, Stufe II dreimal mit Kristallstrahl und Überschwingen, dessen Druckwelle Zombies
  wegwirft), die Gabel singt, die Waffe kommt glühend zurück. Stufe I/II für 5000/20000 Punkte (alte Stände mit III
  werden II). Mehr Schaden und Munition, der Befall (`magie/befall.gd`: die Resonanz überwuchert die Waffe
  vom Resonator aus, mit jeder Stufe weiter, und steckt mit demselben Muster die Zombies an),
  Bauteile an der Waffe aus Blender (`blender/resonatoren.py` → `assets/resonanz/`: Zahnkranz, Kardanring, Isolatorspule,
  Kristallgruppen), dazu ein Effekt:
  Singularität (violett, jeder 5.–7. Treffer: schwarzes Loch fängt Zombies ein, zieht sie zusammen, zerreibt sie,
  Kills verlängern es, am Ende Kollaps mit Druckwelle), Überspannung (cyan, nach ein paar Treffern springt ein Bogen über
  und lähmt, aufgeladene Tote entladen sich), Echo (Geisterschuss, springt vom Toten zum Nächsten),
  Kristallsaat (grün, Kristall bremst den Träger und platzt, ein Kill sprengt ihn sofort, Splitter säen weiter),
  Seelenfaden (rot, Kills heilen und rufen Seelenlichter, die um den Spieler kreisen und sich auf nahe Zombies stürzen),
  Zeitriss (gold, jeder 7.–9. Treffer: Zeitlupe-Blase, Schaden darin zahlt sie beim Platzen als Zeitschuld noch einmal aus).
  Die Effekte wachsen mit der Waffenstufe I–X (`Resonanz.werte(art, grad)`, Bild über `Resonanz.pracht`): jede Stufe mehr
  Reichweite, Wucht und Licht. Ab Stufe V kommt je Resonanz ein eigener Effekt dazu (`Resonanz.STUFE_ZWEI`): Tochterlöcher
  (der Kollaps reißt kleine Löcher auf, ab VIII drei, auf X vier), Kugelblitz (jede Entladung lässt eine treibende Stromkugel zurück, `kugelblitz.gd`), Geisterschütze
  (ein Geisterbild der Waffe feuert die Echos und rächt jeden Kill), Dornenfeld (geplatzte Kristalle lassen Dornen aus dem
  Boden schießen, `dornenfeld.gd`), Seelennova (in Not stürzen die Seelenlichter in den Spieler: Heilung und Druckwelle),
  Stillstand (in der Blase steht die Zeit erst ganz still).
  Stufe X krönt jede Resonanz (`Resonanz.KRONE`): Schwarzer Stern (Tochterlöcher reißen selbst Löcher auf), Gewitter
  (Blitzschläge von der Decke), Geisterchor (tötende Echos hallen bis zu dreimal weiter), Kristallwald (Dornenfelder bersten),
  Seelensturm (Lichter stürzen sich dreimal), Zeitbruch (die Blase zerspringt und zahlt die Schuld zweimal).
  Jede Resonanz hat ein eigenes Bauteil an der Waffe (Kern in Ringen, Spulen mit Funkenbögen, Geisterbild, Kristalle, Adern
  mit Herz, tickende Uhrringe; Stufe II größer, mit Lichtschein und Teilchen), eine eigene Schussspur und Klangschicht (MP und
  Sturmgewehr nur jeder dritte Schuss), Treffer lassen den Zombie in ihrer Farbe aufleuchten, und Kills sterben eigen:
  eingesaugt, verkohlt, Nachbilder, Kristall zerspringt, Seele fliegt zum Spieler, Gold rieselt weg.
- **Map** mit vierundzwanzig Bereichen auf drei Etagen, geräumig gebaut (Grundriss um 1,4 gestreckt). Unten liegt die
  **Kristallgrube** (siehe unten), nördlich der Schachthalle die Rüstkammer (Resonanzkammer auf einer Bühne, Werkbank, Waffenausgabe,
  Schießbahn) und dahinter der Anzugraum (Anzugstation, Glasröhren mit Schutzanzügen, Prüfstand). Oben („Ebene -2“, 12 m höher):
  Hängebank, Leitstand und Archiv als zweiter Rundweg
- **Kristallgrube** (untere Etage, `maps/bunker/kristallgrube/`, Plan in `doku/kristallgrube.md`): Aus Schacht 9 wurden
  Resonanzkristalle gefördert. Acht Stationen liegen im Ring um einen 14 m tiefen **Kristallkrater**, verbunden durch rohe
  Felsstollen, durch die das Gleis der Grubenbahn einmal im Kreis läuft. Jede Station hat ihren eigenen Baustil, Boden, Licht
  und Klang: **Schachthalle** (Füllort: Ziegelgewölbe, Fördergerüst, Schichtuhr, Markentafel, Anschlägerbude) mit
  **Lokschuppen** (Grubenlok über der Arbeitsgrube, Akkuladung, verschütteter Tagesstollen), **Brecherhalle** (Backenbrecher
  mit Schwungrädern, Steigband, Siebtrommel, Verladebunker; läuft mit dem Strom an), **Stimmlabor** (schalltoter Raum mit
  Schaumkeilen: kein Hall, auch Schüsse klingen trocken; in der Mitte der Stimmring, in der dunklen Ecke Probe 7 in ihrer
  Glasröhre), **Lazarett** (Bettenreihen hinter Vorhängen, OP-Tisch, Grubenwehr, Aufbauspritze), **Kristallreaktor**
  (schwebender Kristall zwischen drei Zündlanzen, Lichtbögen, Leitstand, Galerie), **Turbinenhalle** (Klinker, Bogenfenster,
  zwei Turbosätze, Schalttafel mit dem Hauptschalter für den Strom), **Kaue** (Kleider an Ketten unter der Decke, Brausen,
  Lampenstube) mit **Kantine** (Theke, Automaten, Schießbude). Hinter dem Lazarett führt der **Alte Stollen** (Holzausbau,
  Geröll) zum **Fundort**, wo man die erste Ader fand (Barbaraschrein, der tote Hauer). In den **Krater** führt zu Fuß nur das
  Schott im Stimmlabor: Ein Steg schraubt sich an der Wand einmal herum bis zur Mutterader am Grund, eine Hängebrücke führt auf
  die Förderinsel in der Mitte; wer sich traut, springt als Abkürzung hinunter. Von Schachthalle, Kaue und Reaktor schaut man
  über Balkone hinein (am Nord- und Südbalkon hält die Seilbahn). Schotte kosten 750 bis 2500, Alter Stollen und Krater am meisten.
  Im Alten Stollen, im Krater (auf der Förderinsel) und in der Funkzentrale liegt je eine Sicherung; erst mit allen drei lässt
  sich die Waffenkammer (5000) öffnen: Sturmgewehr und eine Munitionskiste. Im Lazarett gibt es einmal die Aufbauspritze
  (+50 Leben, 2500)
- **Grubenbahn** (`fahrzeuge/`): Am Bahnsteig der Schachthalle steht eine Handdraisine, mit E steigt man auf. Zwei Plätze:
  Der Fahrer stellt den Fahrhebel (vor/zurück, zwei Rasten je Richtung, bleibt stehen), der Schütze vorn hat freies Schussfeld;
  links/rechts wechselt den Platz, Springen steigt ab. Beide schießen, werfen und laden wie zu Fuß. Die Bahn fährt den ganzen
  Gleisring durch alle Stationen (263 m). Geschlossene Schotte halten sie auf, Zombies auf dem Gleis werden gerammt (kostet
  ohne Räumer die halbe Fahrt, Bosse halten sie an), wer zu Fuß im Weg steht, wird beiseite gestoßen. Das Fahrgeräusch lockt
  Zombies an. Im Lokschuppen führt eine **Handweiche** (E am Hebel oder ein Schuss auf die Laterne) aufs Werkstattgleis unter
  den **Kran**: Dort wird die Draisine Stück für Stück zur Lok ausgebaut. Akkuantrieb (2500: fährt von selbst, fast doppelt so
  schnell, leiser), Schienenräumer (2000), Scheinwerfer (1000), Bordgeschütz (4500: am Schützenplatz, ohne Munition, wird heiß).
  Der Kran holt das Teil von der Palette und setzt es auf die Bahn
- **Schichtmarken** (`schicht/`): Am Markenbrett an der Südwand der Schachthalle hängen sechs Marken, jeder nimmt eine (die
  erste ist frei, tauschen kostet 1500). Die Marke ist die Rolle für diese Schicht: Steiger (500 Punkte, 10 % mehr Punkte je
  Kill), Stimmer (ein Resonanzkern, Stimmring schneller bereit, Kerne treffen weiter), Sanitäter (eine Ladung Prallschild,
  +15 Leben, Heilung setzt früher ein), Sprengmeister (voller Gürtel, eigene Granaten verletzen nicht, zwei je Welle),
  Elektriker (Scheinwerfer an der Bahn, Bahn-Ausbauten ein Viertel billiger), Hauer (Keilhaue, +25 % Nahkampf, Nahkampf-Kills
  heilen). Die Maschine des eigenen Fachs läuft ein Viertel billiger. Die Schiefertafel über dem Brett zeigt in Kreide, was
  die Marke bringt, auf die man schaut; der Schichtzettel links oben im HUD zeigt Marke und Ausbauten
- **Stationsmaschinen** (`schicht/`): In sechs Stationen steht je eine Maschine mit eigenem Zweig: Fallhammer (Brecherhalle,
  Eisen: Waffen und Munition), Klangbad (Stimmlabor, Klang: Resonanz), Blutwäsche (Lazarett, Blut: Leben), Zündkammer
  (Reaktor, Glut: Sprengstoff), Umformer (Turbinenhalle, Strom: Technik und Grubenbahn), Lampenstube (Kaue, Schatten:
  Nahkampf, Tempo, Tarnung). Am Pult daneben wirft man sie an (1500, jeder weitere Ausbau desselben Zweigs 750 mehr): Die
  Maschine läuft ihre Show, dann springen drei Klappen auf und man nimmt **einen von drei** Ausbauten des Zweigs (30
  Ausbauten insgesamt, etwa Stahlmantel, Widerhall, Stehauf, Glutnest, Stromschiene, Rutschpartie). Sie laufen auch ohne Strom
- **Geheimquest „Die letzte Schicht“** (`quest/`, nur in den Wellen): Sechs Tonbänder in den Stationen der Kristallgrube
  erzählen, wie Obersteiger Vollrath die Mutterader verschlossen hat, und nennen die Zahlen der Partie. Damit stellt man drei
  Schieber, schlägt vier Klangstäbe in der richtigen Folge und wirft die Haspel auf der Förderinsel an, die man eine Minute
  lang verteidigt. Dann kommen der Obersteiger (Kristallsaat, Schichtruf, fährt in den Fels; Schwachstelle im Rücken) und die
  Mutterader in drei Phasen (Knoten zerschlagen, dann liegt das Herz frei). Wer sie zerschlägt, **gewinnt** die Partie.
  In den Wellen 3, 8, 13 … führt in der Grube ein Schichtführer die Welle an (Zwischenboss).
- **Grusel in der Kristallgrube** (`grusel/`): Die Zombies der unteren Etage sind verwest und zerfetzt. Ab Welle 2 stellen
  sich manche tot: Sie liegen wie Leichen in den Räumen und springen auf, wenn man vorbeigeht (geduckt kommt man näher), oder
  stehen reglos an einer Wand und stürmen los, sobald das Licht der Helmlampe sie trifft. Eine Grubenlampe trägt jeder
  am Helm (T), zur ersten Schichtmarke gibt es eine frische, die heller und weiter leuchtet. Dazu selten und dosiert Schreckmomente (Stille vor dem Angriff, Atem im Nacken, Flüstern,
  Klopfzeichen aus dem Berg) und die lebendige Grube: Steinschlag (rieselt erst), Grubengas (ein Schuss hinein lässt es
  verpuffen), singende Kristalle (bannen Zombies), steigendes Wasser am Kratergrund. Beim Hauptschalter springt das Licht
  Station für Station an
- **Seilbahn** über den Krater: Eine Gondel für vier pendelt zwischen Nordbalkon, Förderinsel und Südbalkon. Hebel am
  Fahrstand (E) heißt einsteigen und abfahren, steht die Gondel woanders, ruft er sie. Am Ziel steigen alle aus. Ohne Strom
  läuft sie langsam an der Handwinde
- **Stimmring** (`maps/bunker/kristallgrube/stimmring.gd`): An der Stimmgabel im Stimmlabor schlägt man den Kristall an (E,
  kostenlos). Eine Welle läuft durch den Raum, alle Zombies im Umkreis von 11 m stehen 2,6 Sekunden wie angenagelt. Der Ton
  trägt aber 32 m weit durch die Stollen und lockt alles an, was ihn hört; danach schwingt der Kristall 40 Sekunden aus
- **Zeche** (`maps/bunker/zeche/`, `doku/zeche.md`): Die mittlere Etage ist die alte Zechenverwaltung über der Grube,
  später zum Bunker ausgebaut. Zehn Bereiche um die Hängebank, jeder mit eigenem Stil: Hängebank (Schachtgerüst,
  Kreiselwipper, Anschlägerbude), Lohnhalle (Schalter mit Glas, Markenkontrolle, Bahnsteig der Zechenbahn), Wagenhalle
  (Brückenkran, Drehscheibe, gesperrte Zahnradrampe zur Grube), Grubenwehr (das Rüstwerk: Waffen von Stufe IV bis X, Mutationspult, Wand der Meisterstücke, Prüfstand), Markscheiderei
  (Rollregale, Leuchttisch, der Grubenriss zum Vernichten), Grubenwarte (Grubenbild, Steuerpult, Lagebild, Ausweis beim
  Schichtleiter), Fernmeldezentrale (Handvermittlung, Fernschreiber, Nachrichtenzentrale, Röhrensender), Wetterwarte
  (Hauptgrubenlüfter in der Wand), Werkschutz (Arrestzellen, Wache hinter Panzerglas, Sicherungskasten) und dahinter die
  Waffenkammer im alten Lohntresor. Das Gleis der Zechenbahn läuft von der Wagenhalle durch die Lohnhalle bis neben den
  Förderkorb. **Glas zum Zerschießen** (`maps/baukasten/scheibe.gd`): Bürowände, Schalter, Vitrinen und Laborscheiben
  springen beim ersten Schuss (Klang lockt Zombies), Panzerglas hält vier Treffer, Granaten sprengen alles im Umkreis;
  durch die leere Scheibe kann man steigen
- **Leben in den unteren Etagen** (`maps/bunker/leben.gd`): Dosen, Flaschen und Gläser fliegen und zerspringen unter Beschuss
  (`maps/baukasten/schiessding.gd`), in der Kantine hinter der Kaue steht eine Schießbude (zehn Büchsen, 300 Punkte), rote Gasflaschen explodieren
  wie eine Handgranate, die Schichtglocke in der Schachthalle ruft alles herbei. Kofferradios (E) und zerspringendes Glas locken
  Zombies an, ohne den Spieler zu verraten (`Tarnung.locken`). Bildschirme laufen (`maps/baukasten/bildschirm.gd`): Kantinen-TV mit
  tanzenden Blockmännern, Bildschirmwand in der Fernmeldezentrale mit acht Programmen und Senderwechsel, Überwachung in der Grubenwarte.
  Lichtschalter machen einen Raum dunkel (gut zum Schleichen), Spinde lassen sich öffnen (Punkte, Munition, Schreck), in den Stollen
  von der Turbinenhalle zur Kaue und zum Reaktor hängt je ein Dampfventil als Falle (400 Punkte, verbrüht 7 Sekunden lang alles im Stollen). Dreizehn Zettel der
  letzten Schicht erzählen, was passiert ist (alle gelesen: 1000 Punkte), sechs versteckte Grubenwichtel wollen abgeschossen werden
  (1500 Punkte). Der Leichensack im Lazarett und eine Kiste in der Brecherhalle rühren sich von selbst
- **Werkstoffe, Raumhülle und Schreckmomente**: Die unteren zwei Etagen haben eigene Materialien (Stahlpaneele, Schalbeton,
  Riffelblech, Hallenböden, dazu für die Kristallgrube Fels, Ziegel, Pflaster, Wellblech und Kristall in
  `maps/baukasten/stoffe.gd`). Alle Etagen tragen fotografierte Oberflächen (Poly Haven, CC0) mit Dreck, Rost und Pfützen, der Fels
  wölbt sich, an den Wänden sitzen Risse, Schimmel und altes Blut (`doku/werkstoffe.md`). Räume, deren Stil `fuge` nennt, haben Wandpfeiler, Pfetten und eine Lichtfuge in der Farbe
  des Raums, die mit dem Strom angeht (`Bunker._huelle`); die Stationen der Kristallgrube bauen ihre Hülle selbst (Gewölbebögen,
  Lisenen, Binder, Schaumkeile), Stollen und Kavernen sind roher Fels (`Bunker._fels`). Die Räume sind aufgeräumt: keine Müllsäcke, losen Kisten und Fässer mehr.
  Schreckmomente (`maps/bunker/spuk.gd`): Schatten hinter Milchglas (Steigerbad, Isolierzimmer), ein Körper fällt aus dem Schacht,
  Lichtausfall im Stimmlabor, Probe 7 folgt dem Spieler mit dem Kopf und schlägt an ihr Glas, etwas schlägt gegen die Kühlraumtür
- **Leitsystem** (`maps/bunker/leitsystem.gd`): Jeder Bereich der unteren zwei Etagen hat eine Farbe. In dieser Farbe läuft eine
  Linie am Boden vom Förderschacht bis in den Bereich, leuchtet eine Tafel über jedem Schott (darunter klein, wohin es von dort
  weitergeht) und ist der Bereich im Lageplan an der Wand eingefärbt („Sie sind hier“)
- **Fundstücke** (`maps/bunker/fundstuecke.gd`, `kaufen/fundstueck.gd`): Auf vierzehn offenen Feldkisten liegen Aufsätze, zwei
  Anzugmodule und zwei Resonanzkerne. Sie kosten nichts und sind einmal je Partie zu haben; alle gefunden: 1000 Punkte
- **Anzugraum**: Die Anzugstation steht im Anzugraum nördlich der Rüstkammer (Dekon-Schleuse, Glasröhren, Prüfstand;
  `maps/bunker/ruestkammer.gd`).
- **Förderkorb**: Steht am Anfang verriegelt im Schacht. Für 3000 Punkte (braucht Strom) setzt man ihn instand; danach fährt er
  kostenlos: **E** am Fahrpult eine Etage hoch, **F** eine Etage runter (`maps/bunker/foerderkorb.gd`). Zur Chefetage fährt er erst mit
  dem Ausweis der Bunkerleitung, der in der Grubenwarte beim Schichtleiter liegt. Zombies kommen immer auf der Etage des Spielers; wer auf einer anderen
  zurückbleibt, wird nachgeholt. Im Run-Modus fährt der Korb erst in Akt 2 (nach dem Reaktorwesen, mit Notstrom)
- **Chefetage** („Ebene -1“, dritte Etage, `maps/bunker/chefetage.gd`): die Räume der Bunkerleitung, edel und verlassen. Empfangshalle
  mit Marmor und Säulen, Konferenzsaal (die letzte Sitzung sitzt noch am Tisch), Salon mit Bar, Flügel und Billard, Bibliothek mit Kamin,
  Speisesaal, Ahnengalerie, Direktion, Privatgemächer mit Bad und ganz hinten das Privatlabor. Schotte kosten 2500 bis 6000.
  Im Salon ist ein Bücherregal eine Geheimtür (`maps/bunker/geheimtuer.gd`, am Wandleuchter ziehen): dahinter der Pokerraum, die Zigarre
  qualmt noch, der Pot (2500 Punkte) liegt auf dem Tisch. In der Direktion hängt das Einzelstück **Wespe** (goldene MP, Dauerfeuer mit
  24 Schuss je Sekunde, 75er Magazin, 4500; gibt es nicht in der Rohrpost). Im Privatlabor startet man für 6000 die **Wächterdrohne W-9**
  (`spieler/waechterdrohne.gd`): Sie folgt dem Spieler über der Schulter und sticht alle 1,15 s den nächsten Zombie in Sicht (13 m),
  ihr Schaden wächst mit der Welle
- **Kammer K** (`maps/bunker/geheimkammer.gd`): Hinter der Südwand des Stollens zwischen Lazarett und Kristallreaktor liegt eine Geheimkammer. Am Zahlenpad neben dem
  Wandstück (E öffnet die Eingabe, Tasten 0 bis 9 oder Nummernblock, `zahlenschloss.gd` und `ui/zahlenpad.gd`) öffnet der dreistellige
  Code die Wand; die drei Ziffern stehen in drei Stollen an der Wand (so viele Punkte wie die Stelle). Ein falscher Code schnarrt, das
  hören Zombies. Drinnen hängt das Einzelstück **Schlagwetter** (Schrotflinte mit Kastenmagazin, Einzelschuss, schnell und eng,
  Glut-Tarnung aus `waffen/glut.gdshader`, 5000; nicht in der Rohrpost), dazu eine Munitionskiste. Eine Rampe führt aufs Podest des
  Ausgucks: von dort schießt man durch einen Schlitz in die Reaktorhalle hinunter, Zombies müssen außen herum durch den Stollen
- **Schachthalle** (Füllort): In der Mitte steht der Förderkorb im Schacht unter dem Fördergerüst, oben im Schacht hängt ein
  Arbeitslicht (Lichtsäule im Nebel). Durch das Gitter des Korbs schießt man hindurch. Ziegelgewölbe, Schichtuhr, Markentafel
  (hier wählt man später seine Rolle), Anschlägerbude, Schichtglocke; nach Süden der Balkon über dem Krater.
- **Rüstkammer** (Schott 1000): Resonanzkammer auf einer Bühne in der Raummitte unter dem Laufkran, Werkbank an der Westwand
  (`BunkerPlan.PLAETZE`), Waffenausgabe hinter Gitter im Osten, Schießbahn mit Pappkameraden; dahinter durch die Dekon-Schleuse
  der **Anzugraum** mit Anzugstation, sechs Glasröhren voller Schutzanzüge und Prüfstand
- **Kantine** (hinter der Kaue): Theke mit Küchenzeile, Tische in lockeren Gruppen, eine Barrikade aus umgekippten Tischen,
  Getränkeautomaten mit Leuchtfront, Kantinen-TV und die Schießbude.
- **Schotte** zwischen den Bereichen kosten Punkte (unten 750 bis 2500) und fahren rumpelnd hoch; Zombies kommen nur aus offenen Bereichen
- **Wellen**: jede bringt mehr, zähere und schnellere Zombies; Punkte für Treffer (10) und Kills (60, Kopfschuss 100)
- **Spezialgegner** ab Welle 3 (bis ein Viertel der Zombies, auf Schwer häufiger, angekündigt beim ersten Auftauchen):
  Lampenschläger macht Lampen kaputt, solange er einen nicht jagt; Horcher ist blind und hört 2,4-mal so weit; die
  Nachtwache leuchtet mit einer Taschenlampe, deren Licht einen sichtbar macht; der Schreier alarmiert alles im Umkreis
  von 35 m; der Zerfaller zerfällt beim Tod in drei kleine, schnelle Zombies.
- **Gegner je Etage**: Jede Etage hat ihre eigene Belegschaft (`ZombieKoerper.ETAGEN`) und zwei eigene Spezialgegner.
  Unten Kumpel mit Grubenhelm, der **Wühler** (gräbt sich ein und bricht hinter einem heraus) und der **Glüher**
  (strahlt, platzt beim Tod; ein Schuss auf den Kühltank erledigt ihn). In der Mitte Soldaten und Pfleger, der
  **Schildträger** (Schottschild hält Kugeln, rammt) und der **Peiler** (funkt den Standort an alle Zombies der Etage;
  das Funkgerät lässt sich abschießen). Oben Kellner, Gäste, Köche und Türsteher, der **Porzellangast** (bewegt sich
  nur, wenn man nicht hinsieht) und der **Sommelier** (wirft Flaschen). Helme, Masken, Werkzeug und Tornister kommen
  aus Blender (`blender/gegner.py`), hängen an den Knochen (`gegner/montur.gd`) und fallen beim Zerlegen ab.
- **Bosswellen**: Ab Welle 5 jede fünfte Welle bricht der Boss der Etage herein, auf der man steht – mit Namen und
  Balken oben, Helfern bei zwei Dritteln und einem Drittel, 500 Punkten und fünf Kernsplittern. **Grubenvogt** (unten):
  Helm mit Scheinwerfer, Steinwurf und Bodenriss; den Scheinwerfer abschießen blendet ihn. **Schaltwärter** (Mitte):
  Trafo mit zwei knisternden Spulen, Lichtbogen mit Leitstrahl (ausweichen oder hinter eine Wand) und Entladung; ohne
  Spulen bricht er zusammen. **Gastgeber** (Chefetage): Porzellanmaske und Zylinder, taucht im Kreis um einen auf,
  zusammen mit zwei Trugbildern – nur der echte trägt das rote Licht; Stockstoß aus kurzer Entfernung.
- **Blockmänner**: Die Zombies sind kantige Figuren aus Kästen mit Pixeltexturen und glühenden Augen, in fünf Sorten aus
  dem Bunker: Laborant (Kittel, Brille), Arbeiter (Overall, Helm), Wachmann (Weste, Mütze), Techniker und der seltene,
  breite Koloss. Trefferzonen sind genau die Kästen; ein tödlicher Kopfschuss lässt den Kopf als Klotz davonfliegen.
- **Zerlegen**: Arme und Beine lassen sich abschießen (jedes hält knapp ein Drittel des Lebens aus). Ohne Arm schlägt
  ein Blockmann schwächer zu, ohne Bein fällt er hin und kriecht weiter. Wer stirbt, kippt kurz und fällt dann in seine
  Kästen auseinander; eine Schrotladung aus der Nähe (es zählt die Waffe, die schießt) reißt Glieder sofort ab und zerlegt ihn auf der Stelle. Dazu
  kantiges Blut: Würfel spritzen aus dem Stumpf, am Boden bleibt eine nasse Lache (Abziehbild, `blender/werkstoffe.py`). Lose Kästen (höchstens 56)
  und Flecken (höchstens 20) sind begrenzt, die ältesten verschwinden zuerst. Resonanz-Tode und der Zerleger behalten
  ihre eigenen Tode, das Reaktorwesen bleibt ganz.
- **Zielwahl (Koop-Vorbereitung)**: Gibt es mehrere Spieler (Gruppe `Zielwahl.GRUPPE` oder Liste „ziele“ beim
  Einrichten), jagt jeder Zombie den nächsten lebenden und bleibt ihm treu, bis ein anderer deutlich näher ist oder das
  Ziel stirbt (`gegner/zielwahl.gd`). Allein ändert sich nichts; Netzwerk gibt es noch nicht.
- **Kampfverhalten**: Wer jagt, kommt im Rudel nicht im Gänsemarsch, sondern fächert auf und kreist einen in einer
  Spirale von den Seiten ein (nie durch Wände). Schnelle Zombies springen aus drei, vier Metern an: kurz ducken, dann
  geradeaus fliegen – wer rechtzeitig zur Seite geht, bleibt heil, danach stehen sie einen Moment offen. Zielt man auf
  sie, schlagen sie Haken. Treffer werfen einen Zombie erst zurück, wenn genug Wucht zusammenkommt (Anteil am Leben,
  Kopf doppelt, die Schrotflinte also fast immer); danach ist er kurz standfest. Hängt einer fest, tritt er seitlich weg.
- **Strom**: Bis der Hauptschalter in der Turbinenhalle umgelegt ist, brennen nur Notlicht, Akku-Scheinwerfer und die Kristalle. Danach springen
  die Lampen von der Turbinenhalle aus nacheinander an, Brecher, Siebtrommel und Turbosatz laufen an, am Reaktor springen Lichtbögen.
- **Munitionsschrank** in der Schachthalle (250 Punkte, nur für Pistolen), Benutzen mit E
- **Granaten** (`waffen/granaten.gd`, `waffen/granate.gd`): **G** wirft eine Handgranate (prallt ab, zündet nach 2 s, 6,5 m Radius,
  nah reißt sie Glieder ab; wer zu nah steht, bekommt selbst etwas ab). Man startet mit 2 (höchstens 4), jede neue Welle legt eine nach,
  Granatkisten in Brecherhalle und Hängebank füllen auf (200 je fehlende). **Q** wirft einen Resonanzkern: Er zündet beim Aufprall die Resonanz
  der Waffe in der Hand im Großen (Loch, Kettenblitz, Nachhall, Kristalle, Seelenlichter, Zeitblase); ohne Resonanz ist es ein Schockkern,
  der lähmt. Kerne (2500, höchstens 2) gibt es neben der Resonanzkammer und in der Waffenkammer. Im freien Modus ist der Gürtel voll.
- **Nahkampf** (`waffen/nahkampf.gd`): **V** zieht die Nahkampfwaffe, die Schusswaffe geht kurz aus dem Bild. Weitere V setzen die
  Schlagfolge fort (Vorhand, Rückhand, Stich bzw. Spaltschlag). Sechs Waffen, in Blender gebaut (`blender/nahkampf.py`, Werte in
  `waffen/daten/nahkampf/*.tres`): Grubenmesser (schnell, leise), Machete (trennt Glieder ab), Feueraxt (köpft), Keilhaue (hält fest),
  Vorschlaghammer (fegt bis zu vier weg und zerlegt sie) und die Stimmgabel (Schallwelle, nur frei oder selten aus der Rohrpost).
  Die Bewegungen sind Schlüsselposen in `waffen/schwung.gd`, der Treffer ein Strahlenfächer über den Bogen des Schlags. Ein
  ahnungsloser Zombie, der nicht herschaut, stirbt lautlos an einem Schlag (Meucheln, 100 Punkte extra), V aus dem Sprint ist
  ein Sturmschlag. Gewählt wird im Hauptmenü; im Bunker liefert die Rohrpost manchmal eine, in Grube und Schießstand hängen
  alle an der Wand.
- **Munitionskiste** (`kaufen/munitionskiste.gd`) in Rüstkammer, Leitstand, Waffenkammer, Kammer K und auf der Chefetage: füllt jede Waffe in der Hand auf,
  auch Sonderwaffen aus der Rohrpost. Preis: halber Waffenpreis + 250, Sonderwaffen 1500.
- **Verstecken im Dunkeln**: Zombies jagen nur, wen sie bemerkt haben. Wie weit sie einen sehen, hängt vom Licht am
  eigenen Platz, vom Ducken und vom Tempo ab: unter hellen Lampen rund 18 m, geduckt in einer dunklen Ecke knapp 2 m,
  direkt daneben immer, durch Wände nie. Schüsse hört man 30 m weit, Schritte 5 bis 10 m, geduckt gar nicht. Wer den
  Spieler aus den Augen verliert, sucht an der letzten Stelle; wer keine Spur hat, streift im weiten Umkreis herum und
  kommt erst nach gut zwei Minuten näher. Unten in der Mitte zeigt ein Auge, wie gut man versteckt ist, ein gelber Ring,
  dass ein Zombie etwas bemerkt, Gelb „Gehört“ oder „Gesucht“, was sie gerade tun, Rot heißt „Entdeckt“.
- **HUD**: Punkte, Welle, Munition, Kaufhinweis, roter Rand und Richtungsanzeige bei Schlägen; das Leben heilt nach
  kurzer Ruhe von selbst. Nach dem Tod: Statistik, Schwierigkeit mit 1/2/3 wählen, Enter startet neu.
- **Run** (im Hauptmenü): fünf Abschnitte durch alle drei Etagen, etwa 35 bis 45 Minuten, mit zwei **Weggabelungen** in
  Akt 1: Vor dem ersten und dem zweiten Abschnitt stehen zwei Schotte zur Wahl (gelbe Lampe, der Hinweis nennt Ziel und
  Maschine), das gewählte fährt hoch, das andere bleibt in diesem Run zu. Westweg: in der
  Brecherhalle vier Wellen halten, im Stimmlabor fünf Proben aus Kühlschränken bergen (jede löst Alarm aus), durchs Lazarett
  zum Reaktor. Ostweg: in der Kaue die Grubenlampen laden (60 Sekunden dort halten, 750 Punkte Lampengeld), in der
  Turbinenhalle den Hauptschalter umlegen und halten, bis die Turbine läuft (dann ist der Strom schon in Akt 1 an), von dort
  direkt zum Reaktor. Kreuzen geht auch. Im Kristallreaktor dann das
  **Reaktorwesen** besiegen: ein riesiger Blockmann mit glühendem Kern, der anstürmt, aufstampft und Helfer ruft. Akt 2
  oben: mit dem Förderkorb zur Hängebank, im Leitstand den Notruf senden (läuft nur, solange man dort steht) und damit den
  Ausweis der Bunkerleitung bekommen, dann auf der Chefetage am Holotisch im Privatlabor **Schacht 9 versiegeln**: 90
  Sekunden im Labor halten, mit zwei Bosswellen aus Spezialgegnern. Nach jedem Abschnitt
  wählt man eine von drei Karten (Kräfte wie Kopfjäger, Blutdurst oder Kettenreaktion, dazu Aufsatz, Anzugmodul,
  Resonanz oder Punkte), danach sind alle Waffen voll. Die Schotte auf dem Weg öffnet nur der Run. Kernsplitter gibt
  es je geschafftem Abschnitt, ein ganzer Run bringt deutlich mehr als der Wellen-Modus.
- **Geisterschicht** (im Hauptmenü): Gruselmodus mit Wellen im Bunker, aber das Licht ist tot. Grundlicht und Notlicht
  sind heruntergedreht, die Scheinwerfer leer; man hat nur eine **Kopflampe** (T bzw. Steuerkreuz ↑ schaltet, halten kurbelt am Dynamo,
  das hören Zombies). Ihr Akku hält gut zwei Minuten, wird zum Ende trüb und flackert, und sie zuckt, wenn ein Zombie
  nah ist; tote Zombies lassen manchmal einen Ersatzakku fallen. Das Licht der Lampe sehen die Zombies (Tarnung).
  Der Generator gibt nur schwache Spannung, und der Strom fällt immer wieder aus: Die Lampen gehen von den fernsten her
  aus, mittendrin zuckt das Netz einmal auf, dann kommt das Licht vom Generator zurück. Dazu Spuk (Schritte hinter
  einem, Klopfen, Flüstern, Heulen, ein Radio springt an, die Lampe setzt aus), Schreckmomente der Map öfter und
  manchmal weit vorn im Dunkeln der **Schemen**, der verschwindet, sobald man ihn anleuchtet. Zombies rufen kaum,
  schlagen härter und sind etwas schneller; die Musik bleibt unheimlich (Ruhe und Lauern, Hetze nur beim Boss).
  Kernsplitter gibt es 50 % mehr. Code in `modi/geisterschicht/`.
- **Hauptmenü** beim Start: Groß ganz oben steht der Hauptmodus **Zechenkolonie** ([`doku/kolonie.md`](doku/kolonie.md)), darunter Bunker
  klassisch, Run, Geisterschicht, Zombie-Grube und Schießstand, dazu die Schwierigkeit der Wellen. Rechts steht ein Blockmann und
  zeigt, was einen erwartet. In kleinen Fenstern wird die Spalte als Ganzes kleiner. F3 führt aus jeder Map zurück ins Menü.
- **Zombie-Grube** zum Spaß, ohne Körperkontakt: Man steht auf einer Galerie und einem Steg mit Kanzel über einer vier Meter
  tiefen Grube. Unten kommen ohne Ende harmlose Zombies aus Rohren und Gittern, bleiben ein paar Meter vor einem stehen
  und greifen ins Leere. Munition geht nie aus; Punkte, Kills, Trefferquote und eine Kopfschuss-Serie (bis ×5) zählen mit.
  Gelbe Geländer halten den Spieler über eine unsichtbare Sperre, Schüsse gehen durch.
- Der **Schießstand** ist ein Waffen-Testlabor: stehende Ziele auf 10, 25 und 40 m, Waffenwand und eine Messtafel mit Schaden je Sekunde,
  letzter Salve, Trefferquote und Kopftreffern.
- **Bewegung und Schießen** (Zielen, Schadenszahlen wie in Schritt 1), seit dem Spielgefühl-Umbau mit mehr Wucht:
  - **Rutschen**: Im Sprint Strg drücken, und man rutscht geduckt mit Schwung über den Boden (rund 3,5 m, schneller als
    Sprinten). Loslassen steht wieder auf, Springen aus dem Rutschen behält den Schwung, nach einer Wand ist Schluss.
    Beim Rutschen darf man schießen; für die Zombies zählt es nicht als Ducken, und es macht Lärm wie Sprinten.
  - **Springen** verzeiht mehr: kurz nach einer Kante geht der Sprung noch (Kojotenzeit), kurz vor der Landung gedrückt
    springt man beim Aufsetzen.
  - **Rückstoß** als Feder: Die Kamera kickt hoch, rollt ein wenig und federt zurück. Nach einer Feuerpause holt der
    Blick den bleibenden Rückstoß zum größten Teil zurück; wer selbst gegenzieht, bekommt nichts doppelt.
  - **Waffe in der Hand** hängt beim Umsehen nach und kippt in die Drehung, lehnt sich beim Seitwärtsgehen in die
    Richtung, schwingt beim Sprinten als liegende Acht, atmet im Stehen, sackt beim Landen ein und kippt beim Rutschen.
    Beim Zielen bleibt davon fast nichts.
  - **Hände**: Handschuhe und orange Ärmel des Schutzanzugs aus Kästen halten die Waffe (`spieler/haende.gd`). Beim
    Nachladen kippt die Waffe mit der Unterseite zur linken Hand: Die greift das Magazin, zieht es heraus, holt ein
    neues von unten, setzt es ein und lädt durch – passend zu den Klängen. Bei der Pumpgun bringt sie Patrone für
    Patrone zur Ladeluke und fährt beim Repetieren mit dem Vorderschaft zurück. Das Magazin ist dafür ein eigenes Teil
    (aus dem Modell geschnitten oder der Magazin-Aufsatz), bei Pistolen rutscht es aus dem Griff.
  - **Sichtfeld** geht beim Sprinten (+5°) und Rutschen (+9°) weiter auf, beim Zielen nicht.
  - **Erschütterung**: Schläge und harte Landungen lassen das Bild kurz beben, die Waffe wird zur Seite gestoßen.
  - **Hitstop**: Bei einem Kill steht die Welt für einen Wimpernschlag fast still (45 ms, höchstens alle 0,22 s).
  - **Treffermarker** springen groß auf und ziehen sich zusammen: weiß Treffer, gold Kopfschuss, rot und dicker mit
    Ring der Kill; schnelle Treffer hintereinander lassen ihn etwas weiter aufgehen.
- **Licht und Helmkamera** ([`doku/licht-und-kamera.md`](doku/licht-und-kamera.md)): Das Bild kommt von der Kamera am Helm
  (Weitwinkel, Farbsaum, feines Korn, Bewegungsunschärfe, Belichtungsautomatik, Schmutz auf der Linse; als „Bodycam“ stärker,
  mit Zeitstempel). Die Kopflampe wirft einen echten Lichtkegel, den Wände in den Raum zurückwerfen, die nächsten Lampen
  werfen Schatten, bei Bossen flackern sie, und am Boden steht Dunst.
- Bildrate oben links; Ziel sind mindestens 100 fps in 2560 × 1440 (RTX 4060). F2 schaltet die Grafikstufe:
  Ultra, Hoch (Standard), Mittel, Leistung (mit FSR 2).
  Kanten glättet MSAA 2× mit SMAA dahinter (Ultra, Hoch) bzw. FXAA (Mittel); Ultra spart außerdem bei Spiegelungen
  (48 Schritte), weichen Schatten und im Nebelgitter und rechnet kein indirektes Licht im Bildraum mehr (das macht SDFGI), was
  man im Spiel kaum sieht (`kern/grafik.gd`). Vergleich mit dem Stand davor: `python3 messen.py stufen=0 alt=1`.
  F4 zeigt darunter, wie lange ein Bild auf Grafikkarte und Prozessor braucht (dazu Draw Calls). Lampen von Bereichen,
  die man gerade nicht sehen kann, sind aus (`maps/bunker/lichtblick.gd`): Hinter Wänden tragen sie nichts zum Bild bei,
  kosten aber Grafikleistung. Räume, die mehr als einen Raum vom Spieler entfernt sind (zu Fuß oder eine Fahrt mit dem
  Förderkorb), und die anderen Etagen ruhen (`maps/bunker/raumschlaf.gd`): Ihre Einrichtung wird nicht gezeichnet und steht
  still, Zombies laufen dort unsichtbar weiter; was man durch offene Schotte oder den Schacht sieht, wacht auf. Die Wände
  bleiben immer stehen. Den Raumgraphen dafür liefert `BunkerPlan.abstand`. Die Bilder der
  Werkstoffe (`Stoffe`) liegen fertig gepackt in `assets/werkstoffe/` und werden geteilt.
  Messen auf dem eigenen Rechner: `python3 messen.py` (siehe Entwickeln), zum Vergleich `raumschlaf=aus`.
  Gemessen werden acht Blickpunkte der Zechenkolonie und elf des Bunkers (`karten=kolonie` oder `karten=bunker`: nur eine Karte).
  `python3 messen.py stufen=0 kosten=1` misst dort auf Ultra, was jeder Effekt kostet
  (SDFGI, Spiegelungen, Nebel, Schatten, MSAA) und was TAA oder 90 %/80 % 3D-Auflösung sparen würden.
  Die Einstellung **3D-Auflösung** (100/90/80/67 %) rechnet das 3D-Bild kleiner und mit FSR 1 hoch, das HUD bleibt scharf
  (`Grafik.AUFLOESUNGEN`). Die globale Beleuchtung hat im Bunker drei Stufen (reicht rund 50 m weit). Der Lichtmesser
  des Spielers durchsucht die Map nur einmal, danach meldet der Baum neue und entfernte Lampen (früher alle 4 s ein Ruckler).

## Spielen

App aus der Zip installieren (Symbol im App-Menü und auf dem Schreibtisch):

```bash
unzip schacht-9.zip && cd schacht-9
python3 installieren.py              # entfernen: python3 installieren.py --entfernen
```

Aus dem Repo holen und aktualisieren (baut die App und installiert sie):

```bash
git clone https://github.com/jkrr188/Schacht-9.git ~/Schacht-9   # einmalig
cd ~/Schacht-9 && git pull && python3 installieren.py --bauen
```

Ohne entpackte Zip geht es auch direkt aus dem Repo: `python3 installieren.py` sucht die neueste
`schacht-9*.zip` im Download-Ordner; `python3 installieren.py --bauen` baut die App vorher selbst.
Godot muss dafür nicht installiert sein (es gibt kein `apt`-Paket): `bauen.py` lädt Godot 4.7.2 nach
`~/.cache/schacht-9/` und holt aus dem Vorlagenpaket nur die Linux-Vorlage (rund 75 MB statt 1,3 GB).

### Windows-Fassung für Freunde (nicht für Ubuntu)

```bash
python3 bauen.py --windows        # → build/WINDOWS-Schacht9-fuer-Freunde.zip
```

Nur diese Zip verschicken: Sie enthält `Schacht9.exe`, `Schacht9.pck` (das eigentliche Spiel, muss neben der exe
bleiben), `CREDITS.md` und eine `LIESMICH.txt` (Deutsch und Englisch): entpacken, `Schacht9.exe` doppelklicken, bei
„Der Computer wurde durch Windows geschützt“ auf „Weitere Informationen“ → „Trotzdem ausführen“ (das Spiel ist nicht
signiert). Nötig sind eine Grafikkarte mit Vulkan oder DirectX 12 und ein aktueller Treiber; Spielstände landen dort in
`%APPDATA%\schacht-9`. Die Windows-Vorlage holt `bauen.py` beim ersten Mal selbst (wie die Linux-Vorlage nur diesen Teil
des Pakets). Die Zip heißt absichtlich nicht `schacht-9…`: `installieren.py` nimmt sie also nie, und `python3 bauen.py`
ohne `--windows` baut wie immer die Linux-App. Im Godot-Editor heißen die Profile unter Projekt → Exportieren
„Linux (Ubuntu, eigenes)“ (oben, Standard) und „WINDOWS (für Freunde) – nicht für Ubuntu“.

Steuerung: WASD laufen · Shift sprinten · Strg ducken (im Sprint: rutschen) · Leertaste springen · Linksklick schießen · Rechtsklick zielen ·
R nachladen · V Nahkampf · G Handgranate · Q Resonanzkern · Mausrad oder 1–3 Waffe wechseln · E benutzen (Schott, Wandkauf, Werkbank, Munition, Hebel) · F im Förderkorb eine Etage runter · +/− Mausempfindlichkeit · F2 Grafikstufe · F3 Hauptmenü ·
F4 Messwerte · Esc Pause und Einstellungen · F11 Vollbild. Alles außer Esc und den F-Tasten lässt sich in den Einstellungen
neu belegen; mit dem Gamepad geht es ab Werk wie oben unter „Tastenbelegung und Gamepad“.

## Entwickeln

```bash
export GODOT=/pfad/zu/Godot_v4.7.2-stable_linux.x86_64           # optional; sonst sucht/lädt bauen.py Godot selbst
$GODOT --path spiel                                                # im Editor öffnen bzw. starten
python3 pruefen.py                                                 # alle Tests, streng: jeder Skriptfehler zählt als rot (rund 1,5 min)
$GODOT --headless --fixed-fps 60 --path spiel --script res://tests/test_ablauf.gd -- nur=quest_allein   # nur ein Teil des Ablauftests
python3 messen.py                                                  # Leistung in Kolonie und Bunker: fps und GPU-Zeit je Grafikstufe und Arbeitsschritt
python3 bauen.py                                                   # App exportieren → build/schacht-9.zip
python3 bauen.py --windows                                         # nur für Freunde mit Windows → build/WINDOWS-Schacht9-fuer-Freunde.zip
```

Eigene Modelle entstehen in Blender aus Python-Skripten unter `blender/` (Ausgabe als glb nach `spiel/assets/…`). Blender muss
nicht installiert sein, es läuft auch als Python-Modul:

```bash
python3 -m venv ~/.cache/schacht-9/bpy-venv && ~/.cache/schacht-9/bpy-venv/bin/pip install bpy==5.3.1   # einmal (Python 3.13)
~/.cache/schacht-9/bpy-venv/bin/python blender/nahkampf.py        # oder: blender -b -P blender/nahkampf.py
$GODOT --headless --path spiel --import                            # danach neu importieren
```

### Aufbau von `spiel/`

Ein Ordner pro Bereich des Spiels. Was zu einer Sache gehört (Skript, Szene, Werte, Shader), liegt zusammen; nur fremde Dateien
mit Lizenz (Modelle, Texturen, Klänge) bleiben gesammelt in `assets/`.

```
spiel/
├── project.godot · icon.svg · CREDITS.md · export_presets.cfg
├── kern/                 was überall gilt: Steuerung (Autoload „Eingabe“, eingabe.gd), Tastenbelegung (belegung.gd), Umsehen mit dem Gamepad (gamepad.gd), Grafikstufen (grafik.gd)
├── spieler/              Spieler: Laufen, Springen, Ducken, Kamera, Benutzen (spieler.gd), Leben (gesundheit.gd), Waffenhaltung
│                         (haltung.gd), Hände und Ablauf des Nachladens (haende.gd), Rutschen (rutschen.gd), Feder für Kamera und Waffe (feder.gd), Hitstop (trefferpause.gd)
├── waffen/               Waffe in der Hand (waffe.gd), zwei Plätze und Wechsel (arsenal.gd), Nahkampf auf V (nahkampf.gd, Bewegungen in schwung.gd, Modelle aus Blender in nahkampfmodell.gd), Werte (waffen_daten.gd), Aufsätze (aufsaetze.gd), was wo passt und sitzt (halterungen.gd), weiche Rundungen, blanke Kanten und Lackierung der Modelle (waffenoptik.gd, waffenstahl.gdshader, Atlanten backen mit optik_backen.gd), gemeinsame Werkstoffe (werkstoffe.gd), Ausrüstung aus dem Editor (ausruestung.gd), Schaden, Rückstoß, Magazin, Granaten (granaten.gd Vorrat und Zahlen, granate.gd Wurf und Explosion)
│   └── daten/            eine .tres pro Waffe (Liste in Arsenal.ALLE)
├── gegner/               Zombie, Übungsziel, Blockmänner: Kästen und Sorten (zombie_koerper.gd), Figur (blockfigur.gd), Pixeltexturen (blockmaler.gd), Zielwahl für Koop (zielwahl.gd),
│                         Ausrüstung aus Blender an den Knochen (montur.gd), Schwachstellen (schwachstelle.gd), Licht am Gegner (gegnerlicht.gd)
│   ├── spezial/          Spezialgegner: Tabelle und Auswahl je Welle (spezialgegner.gd), eigenes Verhalten (verhalten.gd)
│   │                     und die der Etagen (wuehler.gd, glueher.gd, schildtraeger.gd, peiler.gd, porzellangast.gd, sommelier.gd, wurfflasche.gd)
│   └── boss/             Endboss des Runs: Reaktorwesen (reaktorwesen.gd: Ansturm, Stampfer, Helfer); Etagen-Bosse: Tabelle (bosse.gd), Gemeinsames (bossverhalten.gd),
│                         grubenvogt.gd, schaltwaerter.gd, gastgeber.gd (Trugbilder: trugbild.gd)
├── kaufen/               Punktekonto (konto.gd), Kaufpunkte, die man mit E benutzt (kaufpunkt.gd), Wandkauf und Waffenwand (wandkauf.gd), Werkbank (werkbank.gd, aufsatzkauf.gd), Resonanzkammer (resonanzkammer.gd, stimmpult.gd, resonanzwahl.gd), Rüstwerk der Grubenwehr (ruestwerk.gd, ruestkauf.gd, mutationspult.gd, pruefstand.gd)
├── schicht/              Schicht in der Kristallgrube: Marken/Rollen (grubenmarken.gd), Zweige und Ausbauten (zweige.gd), Wirkung (schichtwerk.gd), Stationsmaschine mit Show und Ausgabe (stationsmaschine.gd), Markenbrett (markenbrett.gd)
├── quest/                Geheimquest „Die letzte Schicht“: Zahlen und Logik (letzte_schicht.gd), Ablauf (questwerk.gd), Aufstellen (questbau.gd), Tonband, Stellrad, Klangstab, Haspel, Mutterader mit Adernknoten und Kristallsaat
├── grusel/               Grusel der Kristallgrube: Zahlen und Logik (grusel.gd), Regie für Lauernde, Schreckmomente, Ereignisse und Strom-Show (grubengrusel.gd), Wächter am lauernden Zombie (lauern.gd), Steinschlag, Grubengas, Kristallsingen, Wasser (grubenereignis.gd); Verwaltungs-Grusel der Zeche (verwaltung.gd, zechengrusel.gd, telefon.gd, fernschreiber.gd)
├── modi/
│   ├── wellen/           Wellen-Modus: Regie (regie.gd) und Zahlen je Welle und Schwierigkeit (wellen.gd)
│   ├── runs/             Run-Modus: Abschnitte, Weggabelungen und Splitter (run.gd), Regie (runregie.gd), Karten (karten.gd), Kühlschrank mit Probe
│   ├── geisterschicht/   Gruselmodus: Zahlen (geisterschicht.gd), Regie (geisterregie.gd), Kopflampe, Akkuanzeige, Ersatzakku, Schemen
│   └── schiessbude/      Spaß-Modus der Zombie-Grube: Nachschub (schiessbude.gd) und Punkte mit Kopfschuss-Serie (wertung.gd)
├── maps/
│   ├── baukasten/        für jede Map: Bau (Blöcke, Modelle, Kollision, Navigation), Stoffe, Beleuchtung, Einstiege, Shader abgenutzt
│   ├── bunker/           bunker.tscn, bunker.gd, Grundriss (plan.gd), Einrichtung, Schotte, Lampen nur bei Sicht (lichtblick.gd), ferne Räume ruhen (raumschlaf.gd)
│   ├── grube/            grube.tscn und grube.gd: Zombie-Grube (Galerie, Steg, Kanzel, Geländer mit Sperre)
│   └── schiessstand/     schiessstand.tscn und schiessstand.gd
├── magie/                Resonanzen: Werte je Stufe (resonanz.gd), Effekte in der Welt (wirkung.gd; Loch sogloch.gd, Kristall kristallkeim.gd, Seelenlicht seelenlicht.gd, Zeitriss zeitfeld.gd, Stufe II: Kugelblitz kugelblitz.gd, Dornen dornenfeld.gd), Bauteil an der Waffe (resonanzoptik.gd), Befall auf Waffe und Zombie (befall.gd), Schussspuren (schussspur.gd), Treffer und Tode (resonanztreffer.gd, resonanztod.gd)
├── herausforderungen/    Bestwerte je Map und Modus, Herausforderungen, Belohnungen und Lackierungen (herausforderungen.gd)
├── tarnung/              Verstecken im Dunkeln: Sichtbarkeit, Erkennungsweite, Lärm, Witterung (tarnung.gd), Licht am Spieler (lichtmesser.gd)
├── ui/                   Hauptmenü (menue.tscn, Startszene) mit 3D-Bunkergang dahinter (menue_buehne.gd) und der Tür des Hauptmodus (menuetuer.gd), Waffeneditor (waffeneditor.gd), HUD und Tarnungsanzeige (versteck.gd), Kartenwahl und Anzeige des Runs, Pausenmenü und Einstellungen (pausenmenue.gd, einstellungsmenue.gd, einstellungen.gd, Tastenbelegung tastenmenue.gd, Bausteine in stil.gd), Bestwerte und Herausforderungen (bestenseite.gd), Raumbuch der Kolonie (raumbuch.gd)
├── effekte/              Einschläge, Funken, Hülsen, Schadenszahlen, Blut (effekte.gd); Baukasten für Rauch, Feuer, Blitze, Druckwellen, Kristalle, Scherben (effektwerk.gd mit seinen Shadern)
├── klang/                Klänge (prozedural, gebackene Schüsse, Zombie-Stimmen und Klänge der Resonanzkammer (kammerklang.gd) in klang/gebacken/, Hall je Raum, Atmo), Soundtrack (musikstueck.gd, instrumente.gd, Spannung und Autoload Tonspur in musik.gd)
├── assets/               fremde Modelle und Klänge (CC0) nach Verwendung: waffen, gegner, klang, fabrik, station, props
└── tests/                test_logik.gd, test_ablauf.gd (Partie im Bunker, Hauptmenü, Zombie-Grube), foto.gd (Bildschirmfotos), masse.gd
```

Rechenlogik ohne Szene (Schaden, Rückstoß, Magazin, Wellen, Punktekonto, Wertung der Grube, Gesundheit, Tarnung, Kästen und Atlas der Blockmänner,
Feder, Rutschen, Waffenhaltung, Hitstop) liegt im
Ordner ihres Bereichs und wird in `tests/test_logik.gd` headless geprüft. Skripte finden sich über `class_name`, daher braucht ein neues Skript keine Pfade.

**Physik** rechnet Godot selbst (120 Takte pro Sekunde, `project.godot`). Die Bewegung des Spielers steht in `spieler/spieler.gd`,
alles Feste der Map entsteht über `maps/baukasten/bau.gd` (Kollision und Navigationsnetz der Zombies).
Kollisionsebenen: 1 Welt, 2 Spieler, 4 Trefferzonen der Zombies, 8 Zombie-Körper, 16 Sperren nur für den Spieler
(`Spieler.EBENE_SPERRE`, z. B. über den Geländern der Grube: Schüsse und Zombies gehen hindurch).

### Was kommt wohin

| Neu | Ordner |
|---|---|
| Waffe | Werte als `waffen/daten/<name>.tres` und Name in `Arsenal.ALLE`, Modell als Funktion in `blender/schusswaffen.py` (glb nach `assets/waffen/`), Plätze der Aufsätze in `waffen/halterungen.gd`, im Bunker eine Tafel bei der Station in `maps/bunker/kristallgrube/` bzw. in `ruestkammer.gd` |
| Nahkampfwaffe | Werte als `waffen/daten/nahkampf/<name>.tres` und Name in `Nahkampf.ALLE`, Modell als Funktion in `blender/nahkampf.py` (glb nach `assets/nahkampf/`, Stoffnamen wie in `Nahkampfmodell._stoffe`), neue Bewegung in `Schwung.ARTEN` |
| Aufsätze, Werkbank, Upgrade-Maschine | Werte und Logik in `waffen/`, die Maschine zum Benutzen in `kaufen/`; neuer Aufsatz: Eintrag in `Aufsaetze.ALLE` (bei seinem Platz, die Werkbank gruppiert danach), Wirkung in `Aufsaetze.werte`, Modell als Funktion in `blender/aufsaetze.py`, passende Waffen in `Halterungen.WAFFEN`, Zeilen in `Englisch.TEXTE` |
| Zufallskiste | `kaufen/` (auf `kaufpunkt.gd` aufbauen, wie `wandkauf.gd`) |
| Spezialgegner, Bosse | Zeile in `Spezialgegner.ARTEN` (`gegner/spezial/`, „etage“ für nur eine Etage), Aussehen als Eintrag in `ZombieKoerper.SORTEN` (Maße, Farben, Kleidung, Muster in `blockmaler.gd`), Eigenes in `gegner/spezial/verhalten.gd` oder einer eigenen Klasse dort; Etagen-Bosse in `Bosse.ARTEN` mit Klasse in `gegner/boss/` (erbt `Bossverhalten`) |
| Elite mit Kristallpanzer (späte Wellen) | Art als Zeile in `Elite.ARTEN` (`gegner/elite/elite.gd`, Faktoren so, dass der gewichtete Schnitt der Leben 1 bleibt), Körper in `ZombieKoerper.SORTEN`, Panzerteile in `Montur.SORTEN` (immer mit `kristallader` am Rücken, „ziel“ = „ader“), Verhalten des Panzers in `gegner/elite/kristallpanzer.gd`, Klänge in `klang/eliteklang.gd` |
| Ausrüstung der Gegner (Helme, Werkzeug, Schilde) | Modell als `@modell`-Funktion in `blender/gegner.py` (`python3.13 blender/gegner.py <name>`, glb nach `assets/gegner/ausruestung/`), Platz am Körper in `Montur.SORTEN`; „ziel“ macht daraus eine `Schwachstelle` |
| Magie, Skilltree | je ein eigener Ordner `magie/` und `skilltree/` |
| Run-Modus | `modi/runs/` neben `modi/wellen/` und `modi/schiessbude/` |
| Schichtmarken (Rollen) und Stationsmaschinen mit Zweigen | `schicht/`: Marken in `Grubenmarken`, Zweige und Ausbauten in `Zweige` (beide ohne Szene), Wirkung in `Schichtwerk` (`bunker.schicht`), `Stationsmaschine` und `Markenbrett`; Modelle in `blender/bunker/maschinen.py`, Klänge in `klang/maschinenklang.gd` (backen mit `backen.gd -- maschinen`) |
| Grusel der Kristallgrube (Lauernde, Schreckmomente, Ereignisse der Grube) | `grusel/`: Zahlen und Rechenlogik in `Grusel` (ohne Szene), Regie in `Grubengrusel` (`bunker.grusel`), ein neues Ereignis als Art in `Grubenereignis` + Gewicht in `Grusel.ereignis_fuer`, Klänge in `klang/gruselklang.gd` (backen mit `backen.gd -- grusel`); der verweste Look in `gegner/blockmaler.gd` (`_verwest`) |
| Raum der Zeche (mittlere Etage), Glas zum Zerschießen | `maps/bunker/zeche/`: je Bereich eine Klasse, alle erben `Zechenbau` (Glaswand mit `Scheibe`, Kronleuchter, Lichtgaden, Hallenuhr, Gusssäule, Tafel), aufgerufen von `Zeche.alles()`; Modelle in `blender/bunker/zeche.py`; eine einzelne Scheibe mit `Scheibe.setzen` (`maps/baukasten/scheibe.gd`) |
| Mechaniken der Zeche (Grubenwarte steuert die Grube, Wachanlage, Wetterkanal) | `werk/`: Zahlen und Regeln in `Werk` (ohne Szene), je Raum ein Node: `Grubensteuerung`, `Wachanlage`, `Wetterkanal` (in `bunker.anker`); Modelle in `blender/bunker/zeche.py`, Klänge in `klang/maschinenklang.gd` |
| Verwaltungs-Grusel der Zeche (Telefone, Durchsagen, Fernschreiber, Kameras) | `grusel/`: Zahlen und Texte in `Verwaltung` (ohne Szene, neue Texte auch in `Englisch.TEXTE`), Regie `Zechengrusel` (`bunker.verwaltung`), `Telefon` (aufgestellt über `Zeche.VERWALTUNG`), `Fernschreiber`; Kamerabild als Programm `wache` in `Bildschirm` |
| Geheimquest der Kristallgrube | `quest/`: Zahlen, Bänder und Rechenlogik in `LetzteSchicht` (ohne Szene), Ablauf im `Questwerk` (`bunker.quest`), Plätze der Geräte in `Questbau`, Finale in `Mutterader`; Bosse der Quest in `Bosse.ARTEN` (`obersteiger`, `schichtfuehrer`), Klänge in `klang/questklang.gd` (backen mit `backen.gd -- quest`) |
| Klub 09, Bajo, Aufträge und Casino | `maps/bunker/markt/`, Lastenaufzug in `nebenraeume.gd`, Modell aus `blender/bunker/klub.py`. Siehe [Zeche](doku/zeche.md). |
| Bajos Spielsaal (Poker, Tische, Grubenrad, Druckkessel, Schmuggelaufzug) | `maps/bunker/markt/spielsaal/` (Zahlen in `Saalplan`, Poker in `Poker`/`Pokerrunde`, Blackjack in `Blackjack`), Modelle `blender/bunker/spielsaal.py`, Klänge `klang/saalklang.gd` |
| Handgriffe und Grubenplan | `schicht/handgriffe.gd`, `ui/grubenplan.gd`. Siehe [Kristallgrube](doku/kristallgrube.md). |
| Sicher raus aus Räumen (Schotte, Kammern, Schwarzmarkt) | `maps/bunker/schleuse/`: Zahlen und faire Regie in `Schleusen` (ohne Szene, `Bunker.sperrpunkte` → `Regie.waehle_einstieg`), `Wetterwache` als Kind jedes Schotts, `Wetterlampe`, `Spaehschirm`; Kammern und Markt in `nebenraeume.gd` |
| Gruselmodus (Geisterschicht) | `modi/geisterschicht/`; Licht über `Beleuchtung.spannung`/`akku_setzen`/`notlicht_setzen`, Schreckmomente der Map bleiben `Spuk` |
| Möbel, Lagergut, Technik, Lampen im Bunker | Modell als Funktion mit `@modell` in einem Modul unter `blender/bunker/` (`moebel`, `unten`, `technik`, `grube`, `stationen`, `bahn`, `zeche`, `oben`, `chef`, importiert in `requisiten.py`) (Stoffe nach Art benannt: `holz`, `lack-…`, `leucht-…`), bauen mit `python3.13 blender/bunker/requisiten.py <name>` (Blender als Modul: `pip install bpy==5.3.1`), landet in `spiel/assets/bunker/`; aufstellen mit `Requisit.stellen` bzw. `Einrichtung._req`. Vorschau: `python3.13 blender/bunker/vorschau.py /tmp/bogen.png` |
| Fahrzeuge (Grubenbahn, Seilbahn, Weichen, Lokwerkstatt) | `fahrzeuge/`: Zahlen in `Bahnwerte`, Gleise in `Bahnnetz` (Ring und Abzweige, neue Abzweige in `Bahnnetz.kristallgrube()` mit einer `Weiche` bei der Station), Mitfahren über `Platz`, Aufstellen in `Fuhrpark`; Modelle in `blender/bunker/bahn.py`, Klänge in `klang/bahnklang.gd` (backen mit `backen.gd -- bahn`) |
| Beschriftung, Schild | `_schild(text, ort, normale, groesse, farbe, art)` in der Einrichtung; `art` aus `Schilder.ARTEN` (`maps/baukasten/schilder.gd`): `schablone` (gesprüht, abgenutzt), `druck`, `email` (Emailschild aus `blender/bunker/schilder.py`, Farbe nach der Schrift), `messing`, `edel`, `hand`, `ritz`, `kreide`; ohne Angabe große Schrift als Schablone, kleine als Druck (Chefetage: `edel`). Schriften in `assets/schriften/` (OFL), die abgenutzte Schablone backt `python3 blender/schriften.py` |
| Neue Map | `maps/<name>/` mit `<name>.tscn` und `<name>.gd`, gebaut mit `maps/baukasten/`; im Hauptmenü als Eintrag in `Hauptmenue.EINTRAEGE` |
| Herausforderung, Lackierung | Eintrag in `Herausforderungen.LISTE` bzw. `LACKIERUNGEN` (`herausforderungen/`) |
| Menüs, Anzeigen | `ui/` |
| Sichtbarer Text (Menü, HUD, Schild, Kaufhinweis, Name) | im Code deutsch lassen, die englische Fassung als Zeile in `Englisch.TEXTE` (`sprache/englisch.gd`); zusammengesetzte Texte mit `tr("Welle %d") % n` (statisch: `Sprache.t`) |
| Klänge | `klang/`: kurze in `Klang` (prozedural), teure Synthese (Schüsse in `klang/schussklang.gd`, Stimmen, Atmo) backen mit `klang/backen.gd`, Schritte je Boden in `klang/boden.gd`, Hall und Atmo einer Map über `Klangregie` |
| Musik | `klang/musikstueck.gd` (Partitur, neue Schicht in `SCHICHTEN` + Schwellen in `Spannung.EIN`/`AUS`, Gruselmomente in `GRUSEL`), Instrumente in `klang/instrumente.gd`, was die Spannung treibt in `Musik.lage_von` und `Spannung.ziel` |
| Geräusche, auf die Zombies hören (Schalldämpfer, Fallen, Köder) | `Tarnung.laerm(...)` aufrufen; Hörweiten als Konstanten in `tarnung/tarnung.gd` |

Nach dem Umzug in diese Ordner (Dezember 2026) kennt ein alter Godot-Zwischenspeicher noch die alten Pfade. Einmal
`rm -rf spiel/.godot` oder `python3 pruefen.py` ausführen, dann baut Godot ihn neu.

Spielstände und Einstellungen landen in `~/.local/share/schacht-9/`. Die exportierte App (`build/`) kommt nicht ins Git.
