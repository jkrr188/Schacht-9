# Licht und Helmkamera

Ziel: Der Bunker sieht aus wie eine Aufnahme von der Kamera am Helm. Man sieht, was die eigene Lampe trifft; Lampen sind
Inseln, dazwischen ist es schwarz. Alle Zahlen zur Stimmung stehen ohne Szene in `maps/baukasten/lichtstimmung.gd`.

## Bild der Helmkamera

Einstellung „Kamera am Helm“ (`Einstellungen.helmkamera`, `bodycam` ist die Kurzform für „nicht aus“):

| Stufe | Bild |
|---|---|
| Aus | gerades Bild ohne Rand, Rauschen und Automatik |
| Helmkamera (Standard) | leichter Weitwinkel, Farbsaum, Lichtabfall zum Rand, feines Korn, Belichtungsautomatik, Schmutz auf der Linse; die Sicht bleibt ruhig |
| Bodycam | starker Weitwinkel, dunkler Rand, mehr Korn, Zeitstempel; die Kamera federt mit den Schritten (`Spieler._bodycam_federn`) |

- **Linse** (`effekte/optik.gd`, `optik.glsl`): ein Schritt der Grafikkarte (CompositorEffect) in HDR vor Glühen und
  Belichtung. Wölbung, Farbsaum, Rand, Bewegungsunschärfe beim Umsehen (Einstellung `wischen`; Waffe und Hände bleiben
  scharf, `Optik.NAH`) und Bildstörung. Nur mit Forward+ und nicht auf „Leistung“ (FSR 2 verfolgt Bewegungen selbst).
- Die Wölbung vergrößert die Bildmitte. Damit Zielen und Waffe gleich groß bleiben, schaut die Kamera entsprechend weiter:
  Wer `kamera.fov` setzt, rechnet mit `Optik.weit`, wer es liest, mit `Optik.eng`; wer einen Ort der Welt aufs HUD
  zeichnet, schickt ihn durch `Optik.bildort`. Am Spieltisch und durchs Zielfernrohr ist die Linse gerade.
- **Belichtungsautomatik** (`Lichtstimmung.automatik`, nur im Bunker): regelt helle Flächen dicht vor der Lampe herunter,
  hellt das Dunkel aber nicht auf. Das Blenden beim Hauptschalter (`Bunker._belichtung_fangen`) kommt dazu.
- **Störung**: `Linse.stoeren(stärke, sekunden)` (`bunker.hud.linse`), z. B. nah am Boss, beim Einstecken und im Spuk.
- `ui/linse.gd` stellt das alles je Bild und zeichnet Korn, Zeitstempel und (ohne Forward+) den Rand.

## Kopflampe

Jeder trägt vom Start weg die einfache Grubenlampe (`Kopflampe.GRUBENLAMPE`), die erste Schichtmarke macht sie voll
(`voll_machen`), das Anzugmodul stärker (`aufruesten`), der Ausbau noch einmal (`fernlicht`). Mit Schatten wirft sie das Bild
ihres Reflektors (`assets/licht/lampenkegel.png`), ohne einen schlichten Kegel. Was sie trifft, wirft Licht zurück in den Raum
(`rueck`). `winkel` ist der Winkel, in dem sie wirklich hell ist; `licht.spot_angle` ist mit Bild viel weiter.

## Lampen der Map

`Lichtregie` (`maps/baukasten/lichtregie.gd`, `bunker.lichtregie`):

- **Schatten**: Von allen Lampen werfen nur die nächsten Schatten (`SCHATTEN_PLAETZE` je Grafikstufe: 5, 3, 2, 0; `schatten_abstand` lässt Anzeigen und Glimmen aus), weich ein-
  und ausgeblendet. Lampen, die mit Schatten gebaut wurden, zählen nicht dazu.
- **Unruhe**: Um Bosse und dicht um Elite-Zombies zucken die Lampen; erscheint ein Boss, bricht das Licht ringsum ein.

Jede Lampe am Netz hat ihr Los (tot, zuckt, matt) und ihren Farbstich (`Lichtstimmung.ton`) nach ihrem Ort. `Bodennebel`
(`effekte/bodennebel.gd`) hängt am Spieler: Dunst dicht über dem Boden, je Etage verschieden dicht.

## Ansehen ohne Grafikkarte

`tests/lichtprobe.gd` baut einen kleinen Raum mit Stoffen, Lampen und Zombies und fotografiert ihn mit echtem Forward+
(Software-Vulkan, zwei bis drei Minuten). Aufruf und Schlüssel stehen am Anfang der Datei; `werte=` probiert Einstellungen
nebeneinander aus. Die Bilder `assets/licht/*.png` zeichnet `blender/linsenbilder.py`. Was die Effekte kosten, misst
`python3 messen.py stufen=0 kosten=1` (auch Linse, Zusatzschatten, Bodennebel).
