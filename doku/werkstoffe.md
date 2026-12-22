# Werkstoffe, Fels und Spuren

Seit Dezember 2026 trägt alles Gebaute fotografierte Oberflächen statt gezeichneter Kacheln. Die Farbwelt der Räume bleibt,
wie sie war: Der Code nennt den Grundton, das Foto wird darauf getönt.

## Bilder: `blender/werkstoffe.py` → `spiel/assets/werkstoffe/`

- Scans von [Poly Haven](https://polyhaven.com) (CC0, Liste in `spiel/CREDITS.md`). Je Werkstoff drei Bilder: `_farbe`, `_normal`,
  `_arh` (Rot Verdeckung, Grün Rauheit, Blau Höhe bzw. bei Metallen Metallanteil).
- Selbst gerechnet: `fliesen`, `terrazzo`, `linoleum`, `lochplatte`, `schmutz` (Flecken, Laufspuren, Kratzer, Feuchte), `kristall` (Adern und Bruchflächen, Leuchtbild von `Stoffe.kristall`), `vorhang` und
  `auslage` (Leuchtbild hinter Fenstern der Kolonie), `fleck` (Umriss der Pfützen von `Einrichtung._fleck`), `spur_*` (Abziehbilder).
- Neuer Werkstoff: Zeile in `SCANS`, Skript mit dem Namen laufen lassen, `--mittel` nennt die mittlere Farbe für `Stoffe.SCAN`, Quelle in
  `CREDITS.md`, dann `godot --headless --path spiel --import`. Mittel und Bild müssen zusammenpassen, sonst stimmt die Helligkeit nicht.

## Shader in `maps/baukasten/`

- `werkstoff.gdshader` (`Stoffe.scan`): Wände, Böden, Decken, Blöcke. Weltmeter, eine Projektion je Fläche (die Achse, zu der sie
  schaut) statt dreier. Dazu Dreck am Wandfuß, Laufspuren, Nässe, Pfützen in den Vertiefungen, Parallaxe nahe der Kamera (`tiefe`, je tiefer das
  Relief, desto weiter: 3,5 bis 5,4 m).
  Der Wandfuß liegt auf `mod(y, 12)`, weil jede Etage 12 m hoch ist.
- `abnutzung.gdshader` (`Stoffe.abgenutzt`): alles, dessen Farbe aus Code oder Eckfarben kommt, also `metall`, `farbe` und alle Requisiten
  (dort `welt = false`: Die Spuren fahren mit). Rost, Kratzer, Staub oben, Dreck in Ecken. Arten in `Stoffe.ABNUTZEN`.
- Selbstleuchtendes, Glas, Kristall, Flüssigkeit, `dunkel`, `gitter` und `warnstreifen` sind weiter `StandardMaterial3D`; nur die darf man auf
  `emission` und `albedo_color` anfassen. Die anderen färbt man über den Grundton oder `set_shader_parameter("grund", …)`.
  Ob ein Stoff als Metall klingt, sagt `Stoffe.ist_metall`.

- **Rechenzeit**: Forward+ führt den Fragment-Teil je Bildpunkt zweimal aus, im Tiefen-Vorlauf (Normale und Rauheit für Spiegelung,
  Verdeckung und globale Beleuchtung) und im Bild. Jeder Abruf, an dem Normale oder Rauheit hängen, zählt also doppelt. Flecken und Höhen lesen mit fertiger
  Mip-Stufe (`textureLod`, dasselbe Bild wie mit `textureGrad`), Laufspuren und Rost nur dort, wo welche sind. Neue Abrufe
  ebenso, und hinter eine Bedingung, wo es geht. Prüfen, ob das Bild gleich bleibt: `tests/foto_stoffe.gd` vorher und nachher
  liefert ohne Änderung dieselben Bilder.

## Räume

- `Felshaut` wölbt den Fels vor den geraden Wänden und Decken der Felshallen (Kolonie: Boden `kopfstein`; Grube: `fels = true`). Nur Bild. Einschläge
  setzt `Felshaut.treffpunkt` auf den sichtbaren Fels (`Bunker.fels`). Der Knoten steht auf der Bodenhöhe des Raums, sonst ordnet ihn
  der Raumschlaf auf einer geteilten Render-Ebene dem falschen Bereich zu und er bleibt unsichtbar.
- Was sich bewegt (Hände, Förderkorb, Tore, Drohne), nimmt `Stoffe.farbe`/`metall` mit `welt = false`: Die Spuren kleben dann am Teil.
- Dreck am Wandfuß rechnet ab dem Boden der Etage. Räume mit eigenem Boden oder über 12 m Höhe setzen `Stoffe.boden` um ihre
  Stoffe herum (`Stoffe.boden_von`, macht `Bunker._ready` für alle Räume selbst).
  Unten höchstens 15 cm, oben ein Gewölbe. Vor allem, was an der Wand steht oder hängt, weicht er von selbst zurück, darum baut ihn
  `Bunker._ready` erst nach der Einrichtung.
- `Spuren` streut Risse, Schimmel, Wasserränder, Ruß und altes Blut als `Decal` (Mengen je Raumart in `Spuren.mengen`). Der Raum
  würfelt aus seinem Namen, sieht also immer gleich aus. Keine losen Dinge auf dem Boden: Schmutz sitzt auf Flächen.
- Häuser der Kolonie: Fenster und Türen sitzen in echten Öffnungen (`_mauerwerk` in `blender/bunker/kolonie.py`, `loecher`).

## Ansehen

`tests/foto_stoffe.gd` fotografiert Stoffe und Requisiten in einem Musterraum mit Kopflampe (unter Software-Vulkan etwa eine Sekunde
je Bild): `-- <ordner> stoffe=ziegel,beton requisit=spinde,sofa`, Häuser mit `nackt=1 kamera=6:2.2:9:6:3.6:1`.
