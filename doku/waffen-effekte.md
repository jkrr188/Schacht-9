# Waffen und ihre Effekte

Ziel (Joni, 22.12.2026): Die Waffen und vor allem ihre Effekte nach den Upgrades stehen auf demselben Niveau wie die neuen
Räume: sehr realistisch, sehr Horror, düsterer Stahl und echtes Holz. Alles hier ist nur Bild, die Zahlen stehen in
`Resonanz`, `Waffenleiter`, `Endbilder` und `Granaten`.

## Grundregeln

- Ein Effekt sieht aus wie ein echtes Ding, nicht wie ein farbiges Symbol: Rauch mit Schatten, Funken mit Schwerkraft, Glas
  mit Bruchkanten, Licht, das den Raum trifft. Farbe kommt aus der Hitze oder der Resonanz, nie flächig.
- Weiß ist kostbar: Nur der Kern eines Knalls brennt für wenige Bilder aus, danach muss man den Gegner wieder sehen.
- Jede Resonanz erzählt eine eigene Geschichte in drei Akten: Einschlag, Dauerwirkung, Tod. Zwei Resonanzen dürfen sich nie
  nur in der Farbe unterscheiden.
- Lampen ohne Schatten, kurze Reichweite, kurze Dauer. Große durchsichtige Flächen nah an der Kamera sind teuer: lieber wenige
  Wolken mit guter Bildfolge als viele.
- Nichts bleibt liegen: Rückstände verschwinden nach Sekunden (`Effektwerk.brandfleck` begrenzt sie auf `MAX_FLECKEN`).

## Der Baukasten: `effekte/effektwerk.gd`

Jede Funktion setzt einen Knoten an die Welt, der sich selbst wegräumt; Abweichungen vom Üblichen kommen als Wörterbuch `w`.

| Funktion | Bild |
| --- | --- |
| `rauch`, `feuer`, `schleier` | Wolken aus gerechneten Bildfolgen, sechsseitig beleuchtet: Lampen treffen sie von der richtigen Seite |
| `funken`, `flocken` | gestreckte Funken mit Schwerkraft, Asche und Flusen |
| `scherben` | Splitter und Kristalle als echte Netze |
| `strahl`, `strahlen`, `band` | leuchtende Bahnen mit Kern und Saum |
| `blitz` | verästelte Blitze aus einem Vorrat, zünden mehrmals neu |
| `welle`, `druckkugel` | Druckwellen; die Luft flimmert nur ab Stufe Hoch und höchstens dreimal zugleich (`brechung_frei`) |
| `brandfleck` | Fleck auf dem Untergrund, der verglüht |
| `glas`, `kristallstoff` | dunkles Glas mit Plasmafäden, Kristall mit Bruchflächen |

Bilder und Netze rechnen `blender/effekte.py`, `effekte_wolken.py` und `effekte_netze.py` nach `assets/effekte/`.

**Falle:** Unter Vulkan ist `PROJECTION_MATRIX[1][1]` negativ. Wer in einem Shader damit rechnet, nimmt `abs(…)`, sonst
verschwinden Bahnen und Funken, ohne dass Godot etwas meldet.

## Waffenstahl

`waffen/waffenstahl.gdshader` legt über den Atlas der Waffen gebürsteten Stahl mit blanken Kanten, Öl und Ruß, Holz bekommt die
Maserung aus `assets/waffen/stoffe/`. `Waffenoptik` verteilt ihn, auch auf die Nahkampfwaffen (`hiebwaffe`); dort
wächst mit jedem Treffer Blut auf der Klinge (`blut`).

## Der Befall: `magie/befall.gd`

Jede Resonanz überwuchert, was sie berührt. An der Waffe wächst sie vom Resonator aus über den Stahl, auf Stufe I ein Fleck, auf
Stufe X fast alles (`Befall.WUCHS_WAFFE`). Am Zombie frisst sie sich von der Wunde aus über die Haut. Dasselbe Muster trägt der
Tod der Resonanz. Eine neue Resonanz braucht zwei Bilder (`befall_<art>_form`, `_glut`) und ihre Nummer in `Befall.REIHE`.

## Der Moment des Aufwertens

- In der Hand (`Endbild.aufbauen`): Die neuen Teile kommen weißglühend an ihren Platz und kühlen ab (`schmiedeglut.gdshader`),
  der Befall kriecht auf seine neue Größe (`Resonanzoptik.wachsen`).
- Rüstwerk: Die Arme brennen den alten Befall ab, der Schuss des Kreisels lässt den neuen ausbrechen.
- Stimmwerk: Plasma aus den Stimmgabeln, der Befall wächst während der Show.

