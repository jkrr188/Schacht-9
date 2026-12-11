# Quellen und Lizenzen

Alles, was nicht selbst gemacht ist, steht hier – mit Herkunft und Lizenz. Es werden nur frei lizenzierte Inhalte verwendet.

| Datei(en) | Was | Urheber | Quelle | Lizenz |
|---|---|---|---|---|
| `assets/gegner/zombie_basic.gltf`, `zombie_chubby.gltf` | Skelett und Animationen der Zombies (die Netze werden nicht benutzt) | Quaternius | [Zombie Apocalypse Kit](https://quaternius.com/packs/zombieapocalypsekit.html), glTF-Fassung aus series-ai/jam-ready-assets | CC0 1.0 |
| `assets/props/*.gltf` | Fässer, Paletten, Rohre, Steine, Container, Sofa, Müllsäcke, Absperrungen, Blutlachen | Quaternius | Zombie Apocalypse Kit | CC0 1.0 |
| `assets/fabrik/*.glb` | Maschinen, Trichter, Kisten, Rohre, Hebel, Roboterarm, Scanner, Bildschirme | Kenney | [Factory Kit](https://kenney.nl/assets/factory-kit) und [Conveyor Kit](https://kenney.nl/assets/conveyor-kit) | CC0 1.0 |
| `assets/station/*.glb` | Tische, Stühle, Betten, Spinde, Rechner | Kenney | [Space Station Kit](https://kenney.nl/assets/space-station-kit) | CC0 1.0 |
| `assets/klang/*.ogg` | Schritte, Aufprall, Tropfen, Schleifen, Maschinenbrummen, Rechner | Kenney | [Impact Sounds](https://kenney.nl/assets/impact-sounds), [Sci-Fi Sounds](https://kenney.nl/assets/sci-fi-sounds) und ältere Kenney-Audiopakete | CC0 1.0 |

Selbst gemacht (keine fremden Quellen): Spielcode, Materialien und Shader, die Requisiten des Bunkers (`assets/bunker/*.glb`, Möbel, Lagergut, Technik und Lampen, gebaut mit Blender aus `blender/bunker/requisiten.py`), die Blockmänner (Kästen, Kleidung, Gesichter und
Pixeltexturen entstehen in `gegner/` aus Code, nach keinem Vorbild aus einem anderen Spiel), der Bunker (Wände, Böden, Schotte, Tanks,
Reaktor, Regale, Lampen – alles aus Code gebaut), Schießstand, Wandkauf-Tafeln, Symbol sowie die Klänge aller Waffen (Schuss je Waffenart, Pumpe, Patrone),
Trefferanzeige (werden beim Start prozedural erzeugt, `klang/klang.gd`), die Bodenschichten der Schritte (`klang/boden.gd`)
die Modelle der Schusswaffen (`assets/waffen/*.glb` samt Quellatlanten `werkstoff/*_farbe.png` und `*_orm.png`, eigene
Entwürfe, in Blender per Skript gebaut mit `blender/schusswaffen.py`), die Wunderwaffen, die Wespe und die Schlagwetter (`assets/waffen/sonder/*.glb`, eigene Entwürfe aus `blender/sonderwaffen.py`), die Bauteile der Resonanzen (`assets/resonanz/*.glb`, eigene Entwürfe aus `blender/resonatoren.py`), die Pixel-Atlanten, Lackmasken und Normal-Maps der Waffen (`assets/waffen/werkstoff/*_pixel.png`, `*_pixel_orm.png`, `*_lack.png`, `*_normal.png`, aus den Farbatlanten der Modelle gebacken mit `waffen/optik_backen.gd`), die Pixel-Kacheln für Hände, Wunderwaffen und Aufsätze (`waffen/werkstoffe.gd`, aus Code), die Tarnungen der Waffen (`waffen/tarnungen/*.png`, eigene Entwürfe aus Code in `waffen/tarnmuster.gd`), die Nahkampfwaffen (`assets/nahkampf/*.glb`, eigene Modelle, in Blender aus dem Skript `blender/nahkampf.py` gebaut)
sowie Zombie-Stimmen, Geräusche der Ferne und der Soundtrack in `klang/gebacken/` (eigener Sprachsynthesizer `klang/stimme.gd`,
`klang/atmo.gd`, Musik eigens komponiert in `klang/musikstueck.gd` mit eigenen Instrumenten in `klang/instrumente.gd`,
gebacken mit `klang/backen.gd`).

Die Kenney-Dateien tragen den Urheber in sich (Ogg-Kennung „ARTIST=Kenney“, Modelle mit Kenneys `colormap.png`); die
Paketnamen sind nach Datei- und Ordnernamen zugeordnet. Alle Pakete von kenney.nl stehen unter CC0.

CC0 heißt: frei nutzbar und weitergebbar, ohne Pflicht zur Namensnennung. Wir nennen die Urheber trotzdem gern.
