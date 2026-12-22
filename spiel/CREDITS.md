# Quellen und Lizenzen

Alles, was nicht selbst gemacht ist, steht hier – mit Herkunft und Lizenz. Es werden nur frei lizenzierte Inhalte verwendet.

| Datei(en) | Was | Urheber | Quelle | Lizenz |
|---|---|---|---|---|
| `assets/gegner/zombie_basic.gltf`, `zombie_chubby.gltf` | Skelett und Animationen der Zombies (die Netze werden nicht benutzt) | Quaternius | [Zombie Apocalypse Kit](https://quaternius.com/packs/zombieapocalypsekit.html), glTF-Fassung aus series-ai/jam-ready-assets | CC0 1.0 |
| `assets/props/*.gltf` | Fässer, Paletten, Rohre, Steine, Container, Sofa, Müllsäcke, Absperrungen, Blutlachen | Quaternius | Zombie Apocalypse Kit | CC0 1.0 |
| `assets/fabrik/*.glb` | Maschinen, Trichter, Kisten, Rohre, Hebel, Roboterarm, Scanner, Bildschirme | Kenney | [Factory Kit](https://kenney.nl/assets/factory-kit) und [Conveyor Kit](https://kenney.nl/assets/conveyor-kit) | CC0 1.0 |
| `assets/station/*.glb` | Tische, Stühle, Betten, Spinde, Rechner | Kenney | [Space Station Kit](https://kenney.nl/assets/space-station-kit) | CC0 1.0 |
| `assets/klang/*.ogg`, `*.wav` (kurze Klänge, von ogg nach wav gewandelt) | Schritte, Aufprall, Tropfen, Schleifen, Maschinenbrummen, Rechner | Kenney | [Impact Sounds](https://kenney.nl/assets/impact-sounds), [Sci-Fi Sounds](https://kenney.nl/assets/sci-fi-sounds) und ältere Kenney-Audiopakete | CC0 1.0 |
| `assets/schriften/big_shoulders_stencil.ttf` (und daraus abgenutzt gebacken: `schablone_abgenutzt.fnt/.png`, `blender/schriften.py`) | Schablonenschrift der Wandbeschriftung | The Big Shoulders Project Authors (Patric King, XO Type Co.) | [Google Fonts](https://github.com/google/fonts/tree/main/ofl/bigshouldersstencildisplay) | SIL OFL 1.1 (`OFL_big_shoulders.txt`) |
| `assets/schriften/barlow_semi_condensed_semibold.ttf` | Druckschrift für Schilder, Tafeln, Leuchtkästen | The Barlow Project Authors (Jeremy Tribby) | [Google Fonts](https://github.com/google/fonts/tree/main/ofl/barlowsemicondensed) | SIL OFL 1.1 (`OFL_barlow.txt`) |
| `assets/schriften/caveat_brush.ttf` | Pinsel- und Kreideschrift | Impallari Type | [Google Fonts](https://github.com/google/fonts/tree/main/ofl/caveatbrush) | SIL OFL 1.1 (`OFL_caveat_brush.txt`) |
| `assets/schriften/reenie_beanie.ttf` | Geritzte Schrift im Fels | James Grieshaber | [Google Fonts](https://github.com/google/fonts/tree/main/ofl/reeniebeanie) | SIL OFL 1.1 (`OFL_reenie_beanie.txt`) |
| `assets/schriften/cinzel.ttf` | Antiqua der Chefetage (Messingschilder, Lettern) | The Cinzel Project Authors (Natanael Gama) | [Google Fonts](https://github.com/google/fonts/tree/main/ofl/cinzel) | SIL OFL 1.1 (`OFL_cinzel.txt`) |

Selbst gemacht (keine fremden Quellen): Spielcode, Materialien und Shader, die Requisiten des Bunkers (`assets/bunker/*.glb`, Möbel, Lagergut, Technik, Lampen und Email-/Messingschilder, gebaut mit Blender aus `blender/bunker/requisiten.py`), die Blockmänner (Kästen, Kleidung, Gesichter und
Pixeltexturen entstehen in `gegner/` aus Code, nach keinem Vorbild aus einem anderen Spiel), der Bunker (Wände, Böden, Schotte, Tanks,
Reaktor, Regale, Lampen – alles aus Code gebaut), Schießstand, Wandkauf-Tafeln, Symbol sowie die Klänge aller Waffen (Schuss je Waffenart, Pumpe, Patrone),
Trefferanzeige (werden beim Start prozedural erzeugt, `klang/klang.gd`), die Bodenschichten der Schritte (`klang/boden.gd`)
die Modelle der Schusswaffen (`assets/waffen/*.glb` samt Quellatlanten `werkstoff/*_farbe.png` und `*_orm.png`, eigene
Entwürfe, in Blender per Skript gebaut mit `blender/schusswaffen.py`), die Wunderwaffen, die Wespe und die Schlagwetter (`assets/waffen/sonder/*.glb`, eigene Entwürfe aus `blender/sonderwaffen.py`), die Bauteile der Resonanzen (`assets/resonanz/*.glb`, eigene Entwürfe aus `blender/resonatoren.py`), die Pixel-Atlanten, Lackmasken und Normal-Maps der Waffen (`assets/waffen/werkstoff/*_pixel.png`, `*_pixel_orm.png`, `*_lack.png`, `*_normal.png`, aus den Farbatlanten der Modelle gebacken mit `waffen/optik_backen.gd`), die Pixel-Kacheln für Hände, Wunderwaffen und Aufsätze (`waffen/werkstoffe.gd`, aus Code), die Tarnungen der Waffen (`waffen/tarnungen/*.png`, eigene Entwürfe aus Code in `waffen/tarnmuster.gd`), die Bilder der falschen Räume in der Kolonie (`assets/kolonie/*.png`: Fleisch, Haut, Tapete, Dielen, eigene Entwürfe aus Code in `blender/raumtausch_bilder.py`), die Nahkampfwaffen (`assets/nahkampf/*.glb`, eigene Modelle, in Blender aus dem Skript `blender/nahkampf.py` gebaut)
sowie Zombie-Stimmen, Geräusche der Ferne und der Soundtrack in `klang/gebacken/` (eigener Sprachsynthesizer `klang/stimme.gd`,
`klang/atmo.gd`, Musik eigens komponiert in `klang/musikstueck.gd` mit eigenen Instrumenten in `klang/instrumente.gd`,
gebacken mit `klang/backen.gd`).

Die Kenney-Dateien tragen den Urheber in sich (Ogg-Kennung „ARTIST=Kenney“, Modelle mit Kenneys `colormap.png`); die
Paketnamen sind nach Datei- und Ordnernamen zugeordnet. Alle Pakete von kenney.nl stehen unter CC0.

CC0 heißt: frei nutzbar und weitergebbar, ohne Pflicht zur Namensnennung. Wir nennen die Urheber trotzdem gern.
