class_name Tarnmuster
extends RefCounted
## Die Bilder der Tarnungen (Lackierungen) für die Lackflächen der Waffen. Jede Tarnung hat in
## Herausforderungen.LACKIERUNGEN eine „art“; hier steht, wie diese Art gemalt wird. Zwei Richtungen:
## Realismus (verwitterter Rostschutz, Grünspan, Beton, Damast, Lavarisse, Tinte, Kohlefaser, Obsidian, Höhenlinien,
## rissiger Knochen) in voller Auflösung und Pixel-Art (Warnanstrich, Waben, Überspannung, Blockschädel, Störsignal,
## Schaltkreis) in groben Pixeln. Ohne „art“ bleibt die Lackierung einfarbig mit leichtem Pixelrauschen (Werklack,
## Reaktorgrün). Alles eigene Entwürfe aus Code, kein Vorbild aus einem anderen Spiel.
## Reine Rechnung (headless getestet). Damit nichts im Spiel ruckelt, sind die Bilder gebacken (waffen/tarnungen/*.png):
## `godot --headless --path spiel --script res://waffen/tarnung_backen.gd`, dann `--import`.

const PIXEL := 256          ## Kantenlänge der gebackenen Bilder (liegen über dem 512er Atlas)
const GROB := 128           ## Pixel-Art wird so grob gemalt und dann ohne Glätten vergrößert
const EINFARBIG_DUNKEL := 0.42   ## einfarbige Lacke sind matter und dunkler als ihr Farbfeld (düsterer Bunker)
const KACHELN := 3.0       ## so oft liegt das Bild über dem Atlas einer Waffe (Waffenoptik, zweite UV-Ebene)
const ORDNER := "res://waffen/tarnungen/"

const SCHAEDEL := [
	"..XXXXXXXX..",
	".XXXXXXXXXX.",
	"XXXXXXXXXXXX",
	"XXooXXXXooXX",
	"XoooXXXXoooX",
	"XoooXXXXoooX",
	"XXXXXooXXXXX",
	".XXXXooXXXX.",
	"..XXXXXXXX..",
	"..XoXoXoXo..",
	"..XXXXXXXX..",
	"............",
]
const BLOCKKOPF := [
	"GGGGGGGGGGGG",
	"GgGGGGGGGgGG",
	"GGGGGGGGGGGG",
	"GooGGGGGooGG",
	"GowGGGGGowGG",
	"GGGGGGGGGGGG",
	"GGGGgGGgGGGG",
	"GrrrrrrrrrGG",
	"GrwrwrwrwrGG",
	"GGGGGGGGGGGG",
	"GGgGGGGGGgGG",
	"............",
]


## Bild der Tarnung id (PIXEL × PIXEL, RGB8, kachelbar, Farben fertig wie auf der Waffe).
static func bild(id: String) -> Image:
	var eintrag: Dictionary = Herausforderungen.LACKIERUNGEN.get(id, Herausforderungen.LACKIERUNGEN[Herausforderungen.WERK])
	var art := str(eintrag.get("art", ""))
	var s := hash(id)
	var b: Image
	match art:
		"verwittert": b = _nahtlos(_verwittert(s))
		"gruenspan": b = _nahtlos(_gruenspan(s))
		"beton": b = _nahtlos(_beton(s))
		"damast": b = _nahtlos(_damast(s))
		"beinhaus": b = _nahtlos(_beinhaus(s))
		"lava": b = _nahtlos(_lava(s))
		"tinte": b = _nahtlos(_tinte(s))
		"kohlefaser": b = _kohlefaser()
		"obsidian": b = _nahtlos(_obsidian(s))
		"hoehenlinien": b = _nahtlos(_hoehenlinien(s))
		"warnanstrich": b = _grob(_warnanstrich(s))
		"waben": b = _grob(_waben(s))
		"ueberspannung": b = _grob(_ueberspannung(s))
		"schaedel": b = _grob(_schaedel(s))
		"stoersignal": b = _grob(_stoersignal(s))
		"schaltkreis": b = _grob(_schaltkreis(s))
		_: b = _grob(_einfarbig(id, eintrag.farbe))
	return b


## Gebackenes Bild laden (schnell) oder, falls es fehlt, rechnen.
static func textur(id: String) -> Texture2D:
	var pfad := ORDNER + id + ".png"
	if ResourceLoader.exists(pfad):
		return load(pfad)
	var b := bild(id)
	b.generate_mipmaps()
	return ImageTexture.create_from_image(b)


# --- Werkzeuge -----------------------------------------------------------------------------------

static func _rauschen(saat: int, frequenz: float, oktaven := 3, art := FastNoiseLite.TYPE_SIMPLEX_SMOOTH) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = saat
	n.noise_type = art
	n.frequency = frequenz
	n.fractal_octaves = oktaven
	if oktaven <= 1:
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
	return n


## Zellen (Voronoi): wert = Abstand zur nächsten Kante (DISTANCE2_SUB) oder Zufallswert der Zelle (CELL_VALUE).
static func _zellen(saat: int, frequenz: float, rueckgabe: FastNoiseLite.CellularReturnType) -> FastNoiseLite:
	var n := _rauschen(saat, frequenz, 1, FastNoiseLite.TYPE_CELLULAR)
	n.cellular_return_type = rueckgabe
	n.cellular_distance_function = FastNoiseLite.DISTANCE_EUCLIDEAN
	return n


static func _n(n: FastNoiseLite, x: float, y: float) -> float:
	return clampf(n.get_noise_2d(x, y) * 0.5 + 0.5, 0.0, 1.0)


static func _zufall(x: int, y: int, saat: int) -> float:
	return float(hash(Vector3i(x, y, saat)) % 10007) / 10007.0


## Farbverlauf über mehrere Stufen (t = 0..1).
static func _verlauf(farben: Array, t: float) -> Color:
	var f := clampf(t, 0.0, 1.0) * (farben.size() - 1)
	var i := mini(int(f), farben.size() - 2)
	return (farben[i] as Color).lerp(farben[i + 1], f - i)


static func _leer(groesse: int, farbe := Color.BLACK) -> Image:
	var b := Image.create(groesse, groesse, false, Image.FORMAT_RGB8)
	b.fill(farbe)
	return b


## Pixel-Art auf volle Größe ziehen, ohne zu glätten.
static func _grob(b: Image) -> Image:
	b.resize(PIXEL, PIXEL, Image.INTERPOLATE_NEAREST)
	return b


## Ränder überblenden, damit das Bild kachelbar ist: zum Rand hin mit dem um die halbe Kante verschobenen Bild gemischt
## (dessen eigene Naht liegt in der Mitte, dort wird nicht gemischt).
static func _nahtlos(b: Image) -> Image:
	var g := b.get_width()
	var aus := Image.create(g, g, false, Image.FORMAT_RGB8)
	const BAND := 28.0
	for y in g:
		for x in g:
			var rand := minf(minf(x, g - 1 - x), minf(y, g - 1 - y))
			var t := 1.0 - smoothstep(0.0, BAND, rand)
			aus.set_pixel(x, y, b.get_pixel(x, y).lerp(b.get_pixel((x + g / 2) % g, (y + g / 2) % g), t))
	return aus


static func _mischen(b: Image, x: int, y: int, farbe: Color, anteil: float) -> void:
	var g := b.get_width()
	var px := posmod(x, g)
	var py := posmod(y, g)
	b.set_pixel(px, py, b.get_pixel(px, py).lerp(farbe, clampf(anteil, 0.0, 1.0)))


# --- Einfarbig -----------------------------------------------------------------------------------

static func _einfarbig(id: String, farbe: Color) -> Image:
	var b := _leer(GROB)
	for y in GROB:
		for x in GROB:
			var rausch := float(hash(Vector2i(x, y)) % 1000) / 1000.0
			b.set_pixel(x, y, farbe * EINFARBIG_DUNKEL * (0.92 + 0.14 * rausch))
	return b


# --- Realismus -----------------------------------------------------------------------------------

## Rostschutz: roter Grundlack, aufgeblühter Rost, Laufspuren nach unten, Abplatzer bis auf den Stahl.
static func _verwittert(s: int) -> Image:
	var b := _leer(PIXEL)
	var flecken := _rauschen(s, 0.012, 4)
	var bluete := _rauschen(s + 1, 0.03, 4)
	var spuren := _rauschen(s + 2, 0.05, 2)
	var splitter := _zellen(s + 3, 0.09, FastNoiseLite.RETURN_DISTANCE2_SUB)
	for y in PIXEL:
		for x in PIXEL:
			var f := Color(0.34, 0.11, 0.06).lerp(Color(0.42, 0.15, 0.08), _n(flecken, x, y))
			var rost := _n(bluete, x, y) + _n(spuren, x * 3.0, y * 0.12) * 0.35 - 0.2
			if rost > 0.6:
				f = f.lerp(Color(0.36, 0.17, 0.06), smoothstep(0.6, 0.75, rost))
				if _zufall(x, y, s) > 0.82:
					f = f.darkened(0.45)   # Lochfraß
			if _n(splitter, x, y) < 0.07 and _n(flecken, x * 2.0, y * 2.0) > 0.55:
				f = Color(0.11, 0.11, 0.12)   # abgeplatzt: blanker Stahl
			b.set_pixel(x, y, f * (0.93 + 0.1 * _zufall(x, y, s + 9)))
	return b


## Grünspan: dunkles Kupfer, aus den Fugen kriecht krustige Patina.
static func _gruenspan(s: int) -> Image:
	var b := _leer(PIXEL)
	var welle := _rauschen(s, 0.008, 2)
	var kruste := _rauschen(s + 1, 0.025, 5)
	var koerner := _rauschen(s + 2, 0.25, 1)
	for y in PIXEL:
		for x in PIXEL:
			var wx := x + _n(welle, x, y) * 40.0
			var wy := y + _n(welle, y + 99, x) * 40.0
			var k := _n(kruste, wx, wy) + (_n(koerner, x, y) - 0.5) * 0.18
			var kupfer := Color(0.36, 0.18, 0.09).lerp(Color(0.5, 0.28, 0.13), _n(welle, x * 3.0, y * 3.0))
			var patina := Color(0.2, 0.42, 0.36).lerp(Color(0.38, 0.58, 0.5), _n(koerner, x, y))
			var f := kupfer.lerp(patina, smoothstep(0.5, 0.56, k))
			if k > 0.47 and k < 0.5:
				f = f.darkened(0.45)   # dunkle Grenze der Kruste
			b.set_pixel(x, y, f * 0.85)
	return b


## Bunkerbeton: Zuschlag als helle und dunkle Körner, Haarrisse, Rostfahnen unter Bewehrungseisen.
static func _beton(s: int) -> Image:
	var b := _leer(PIXEL)
	var wolke := _rauschen(s, 0.02, 4)
	var risse := _zellen(s + 1, 0.035, FastNoiseLite.RETURN_DISTANCE2_SUB)
	var rissweg := _rauschen(s + 2, 0.04, 2)
	var fahnen := _rauschen(s + 3, 0.09, 1)
	for y in PIXEL:
		for x in PIXEL:
			var f := Color(0.3, 0.3, 0.29).lerp(Color(0.44, 0.43, 0.4), _n(wolke, x, y))
			var korn := _zufall(x, y, s)
			if korn > 0.93:
				f = f.lightened(0.18)
			elif korn < 0.06:
				f = f.darkened(0.35)
			# Rostfahne: senkrecht gestreckt, oben kräftig
			var fahne := _n(fahnen, x * 1.0, y * 0.06) * smoothstep(1.0, 0.0, fposmod(y / 96.0, 1.0))
			if fahne > 0.62:
				f = f.lerp(Color(0.4, 0.2, 0.08), smoothstep(0.62, 0.8, fahne) * 0.8)
			if _n(risse, x, y) < 0.025 and _n(rissweg, x, y) > 0.6:
				f = Color(0.08, 0.08, 0.08)
			b.set_pixel(x, y, f * 0.8)
	return b


## Damastgold: gefaltete Lagen aus Gold und dunkler Bronze mit feinen hellen Linien.
static func _damast(s: int) -> Image:
	var b := _leer(PIXEL)
	var falte := _rauschen(s, 0.009, 3)
	var fein := _rauschen(s + 1, 0.04, 2)
	for y in PIXEL:
		for x in PIXEL:
			var lage := y * 0.06 + x * 0.015 + _n(falte, x, y) * 9.0 + _n(fein, x, y) * 1.2
			var t := 0.5 + 0.5 * sin(lage * TAU)
			var f := _verlauf([Color(0.16, 0.1, 0.04), Color(0.38, 0.25, 0.09), Color(0.62, 0.45, 0.16), Color(0.78, 0.62, 0.28)],
				pow(t, 1.6))
			if absf(fposmod(lage, 1.0) - 0.25) < 0.025:
				f = f.lightened(0.25)
			b.set_pixel(x, y, f)
	return b


## Beinhaus: vergilbter Knochen, Netz aus Rissen, feine Poren.
static func _beinhaus(s: int) -> Image:
	var b := _leer(PIXEL)
	var gelb := _rauschen(s, 0.015, 4)
	var risse := _zellen(s + 1, 0.05, FastNoiseLite.RETURN_DISTANCE2_SUB)
	var grob := _zellen(s + 2, 0.018, FastNoiseLite.RETURN_DISTANCE2_SUB)
	for y in PIXEL:
		for x in PIXEL:
			var f := Color(0.7, 0.66, 0.54).lerp(Color(0.55, 0.47, 0.32), _n(gelb, x, y))
			if _zufall(x, y, s) > 0.95:
				f = f.darkened(0.25)
			var r := minf(_n(risse, x, y) * 1.6, _n(grob, x, y))
			if r < 0.03:
				f = Color(0.16, 0.11, 0.07)
			elif r < 0.06:
				f = f.darkened(0.3)
			b.set_pixel(x, y, f * 0.82)
	return b


## Lavariss: schwarzer Basalt in Schollen, in den Fugen glüht es von gelb nach rot.
static func _lava(s: int) -> Image:
	var b := _leer(PIXEL)
	var fugen := _zellen(s, 0.03, FastNoiseLite.RETURN_DISTANCE2_SUB)
	var wackel := _rauschen(s + 1, 0.05, 2)
	var stein := _rauschen(s + 2, 0.08, 3)
	for y in PIXEL:
		for x in PIXEL:
			var d := _n(fugen, x + _n(wackel, x, y) * 8.0, y + _n(wackel, y, x) * 8.0)
			var f := Color(0.07, 0.055, 0.05).lerp(Color(0.16, 0.13, 0.12), _n(stein, x, y))
			if d < 0.17:
				var glut := 1.0 - d / 0.17
				f = f.lerp(_verlauf([Color(0.35, 0.04, 0.01), Color(0.9, 0.28, 0.03), Color(1.0, 0.72, 0.2)], glut), pow(glut, 0.7))
			b.set_pixel(x, y, f)
	return b


## Tinte: zweimal verwirbelter Rauch, schwarz mit knochenhellen Schlieren.
static func _tinte(s: int) -> Image:
	var b := _leer(PIXEL)
	var a := _rauschen(s, 0.008, 4)
	var c := _rauschen(s + 1, 0.008, 4)
	var e := _rauschen(s + 2, 0.008, 5)
	for y in PIXEL:
		for x in PIXEL:
			var qx := _n(a, x, y) * 90.0
			var qy := _n(c, x + 52, y + 13) * 90.0
			var rx := _n(a, x + qx + 17, y + qy + 92) * 90.0
			var ry := _n(c, x + qx + 83, y + qy + 28) * 90.0
			var t := _n(e, x + rx, y + ry)
			var schliere := pow(clampf(1.0 - absf(t - 0.55) * 7.0, 0.0, 1.0), 2.0)
			var f := Color(0.03, 0.03, 0.04).lerp(Color(0.18, 0.18, 0.2), smoothstep(0.3, 0.7, t))
			f = f.lerp(Color(0.7, 0.68, 0.62), schliere * 0.8)
			b.set_pixel(x, y, f)
	return b


## Kohlefaser: Köper aus 2×2 Bündeln, jedes Bündel mit Glanz quer zur Faser.
static func _kohlefaser() -> Image:
	var b := _leer(PIXEL)
	const ZELLE := 8
	for y in PIXEL:
		for x in PIXEL:
			var zx := x / ZELLE
			var zy := y / ZELLE
			var quer := posmod(zx + zy / 2 + (zy % 2), 2) == 0   # Köper: Bündel versetzt
			var innen := float((y if quer else x) % ZELLE) / ZELLE
			var glanz := sin(innen * PI)
			var f := Color(0.04, 0.045, 0.05).lerp(Color(0.2, 0.21, 0.24), glanz * (0.85 if quer else 0.55))
			if (x if quer else y) % ZELLE == 0:
				f = f.darkened(0.5)   # Fuge zwischen den Bündeln
			b.set_pixel(x, y, f)
	return b


## Obsidian: schwarze Glasscherben, jede Scherbe anders geneigt, helle Bruchkanten mit violettem Schimmer.
static func _obsidian(s: int) -> Image:
	var b := _leer(PIXEL)
	var wert := _zellen(s, 0.04, FastNoiseLite.RETURN_CELL_VALUE)
	var kante := _zellen(s, 0.04, FastNoiseLite.RETURN_DISTANCE2_SUB)
	for y in PIXEL:
		for x in PIXEL:
			var v := _n(wert, x, y)
			var neigung := v * 0.12 + (x + y) * 0.0002 * v
			var f := Color(0.03, 0.025, 0.04).lerp(Color(0.2, 0.17, 0.27), neigung * 5.0)
			var d := _n(kante, x, y)
			if d < 0.025:
				f = Color(0.62, 0.55, 0.72)
			elif d < 0.06:
				f = f.lerp(Color(0.3, 0.18, 0.42), 0.5)
			b.set_pixel(x, y, f)
	return b


## Höhenlinien: Karte eines Geländes, dunkle Höhenstufen, feine Linien, jede fünfte kräftig.
static func _hoehenlinien(s: int) -> Image:
	var b := _leer(PIXEL)
	var gelaende := _rauschen(s, 0.007, 4)
	var linien := 16.0
	for y in PIXEL:
		for x in PIXEL:
			var h := _n(gelaende, x, y)
			var stufe := floorf(h * linien)
			var f := _verlauf([Color(0.06, 0.07, 0.07), Color(0.14, 0.15, 0.13), Color(0.22, 0.2, 0.15)], stufe / linien)
			var rest := fposmod(h * linien, 1.0)
			var breite := 0.14 if int(stufe) % 5 == 0 else 0.07
			if rest < breite:
				f = Color(0.85, 0.5, 0.18) if int(stufe) % 5 == 0 else Color(0.56, 0.52, 0.42)
			b.set_pixel(x, y, f * 0.9)
	return b


# --- Pixel-Art -----------------------------------------------------------------------------------

## Warnanstrich: schräge Streifen Gelb/Schwarz, abgestoßen bis aufs Metall, Schmutz in Pixeln.
static func _warnanstrich(s: int) -> Image:
	var b := _leer(GROB)
	var ab := _rauschen(s, 0.06, 3)
	for y in GROB:
		for x in GROB:
			var gelb := posmod((x + y) / 8, 2) == 0
			var f := Color(0.78, 0.58, 0.05) if gelb else Color(0.05, 0.05, 0.05)
			var abrieb := _n(ab, x, y) + (_zufall(x, y, s) - 0.5) * 0.12
			if abrieb > 0.7:
				f = Color(0.24, 0.24, 0.25) if abrieb < 0.78 else Color(0.14, 0.13, 0.12)
			elif _zufall(x, y, s + 1) > 0.94:
				f = f.darkened(0.3)
			b.set_pixel(x, y, f * 0.9)
	return b


## Waben: Sechsecke mit leuchtenden Kanten, einzelne Waben glimmen.
static func _waben(s: int) -> Image:
	var b := _leer(GROB)
	const R := GROB / 15.0                     # fünf Wabenreihen-Paare in der Höhe: kachelbar
	const DEHNEN := 9.0 * sqrt(3.0) * R / GROB   # neun Waben in der Breite
	for y in GROB:
		for px in GROB:
			var x := px * DEHNEN
			# Pixel in axiale Sechseck-Koordinaten, runden, Abstand zur Mitte
			var q := (sqrt(3.0) / 3.0 * x - y / 3.0) / R
			var r := (2.0 / 3.0 * y) / R
			var wx := q
			var wz := r
			var wy := -wx - wz
			var rx := roundf(wx)
			var ry := roundf(wy)
			var rz := roundf(wz)
			var dx := absf(rx - wx)
			var dy := absf(ry - wy)
			var dz := absf(rz - wz)
			if dx > dy and dx > dz:
				rx = -ry - rz
			elif dy > dz:
				ry = -rx - rz
			else:
				rz = -rx - ry
			var mitte := Vector2(R * sqrt(3.0) * (rx + rz / 2.0), R * 1.5 * rz)
			var p := (Vector2(x, y) - mitte).abs()
			var kante := maxf(p.x, p.x * 0.5 + p.y * 0.866) / (R * 0.866) * 0.5   # 0.5 = auf der Kante
			var weg := Vector2(x, y).distance_to(mitte) / R
			var an := _zufall(int(rx), int(rz), s) > 0.78
			var f := Color(0.02, 0.04, 0.08)
			if an:
				f = Color(0.06, 0.2, 0.42).lerp(Color(0.02, 0.06, 0.14), weg)
			if kante > 0.44:
				f = Color(0.22, 0.55, 0.95)
			elif kante > 0.39:
				f = Color(0.06, 0.16, 0.32)
			b.set_pixel(px, y, f)
	return b


## Überspannung: Blitze mit Ästen auf dunklem Violett, heller Kern, Schein daneben.
static func _ueberspannung(s: int) -> Image:
	var b := _leer(GROB, Color(0.05, 0.02, 0.09))
	var grund := _rauschen(s, 0.05, 2)
	for y in GROB:
		for x in GROB:
			b.set_pixel(x, y, b.get_pixel(x, y).lerp(Color(0.12, 0.05, 0.2), _n(grund, x, y) * 0.6))
	var z := RandomNumberGenerator.new()
	z.seed = s
	var kern: Array[Vector2i] = []
	for blitz in 4:
		_blitz(Vector2(z.randf() * GROB, 0.0), z.randi_range(70, 128), z, kern, 2)
	for p in kern:
		for oy in range(-2, 3):
			for ox in range(-2, 3):
				var weite := Vector2(ox, oy).length()
				if weite > 0.0:
					_mischen(b, p.x + ox, p.y + oy, Color(0.5, 0.22, 0.85), 0.5 / weite)
	for p in kern:
		_mischen(b, p.x, p.y, Color(0.92, 0.82, 1.0), 1.0)
	return b


static func _blitz(start: Vector2, laenge: int, z: RandomNumberGenerator, kern: Array[Vector2i], tiefe: int) -> void:
	var p := start
	var dx := 0.0
	for i in laenge:
		dx = clampf(dx + z.randf_range(-0.7, 0.7), -1.3, 1.3)
		p += Vector2(dx, 1.0)
		kern.append(Vector2i(roundi(p.x), roundi(p.y)))
		if tiefe > 0 and z.randf() < 0.04:
			_blitz(p, int(laenge * 0.35), z, kern, tiefe - 1)


## Blockschädel: Kacheln aus Pixel-Schädeln, dazwischen ab und zu ein grüner Blockkopf, auf dunklem Rotbraun.
static func _schaedel(s: int) -> Image:
	var b := _leer(GROB, Color(0.1, 0.035, 0.03))
	const KACHEL := 16
	var farben := {"X": Color(0.7, 0.66, 0.54), "o": Color(0.06, 0.04, 0.03), "G": Color(0.3, 0.45, 0.22),
		"g": Color(0.22, 0.34, 0.16), "r": Color(0.4, 0.05, 0.04), "w": Color(0.75, 0.72, 0.6)}
	for ky in GROB / KACHEL:
		for kx in GROB / KACHEL:
			var versatz := (KACHEL / 2) if ky % 2 == 1 else 0
			var bild: Array = BLOCKKOPF if _zufall(kx, ky, s) > 0.8 else SCHAEDEL
			for y in 12:
				var zeile: String = bild[y]
				for x in 12:
					var zeichen := zeile[x]
					if zeichen == ".":
						continue
					var f: Color = farben[zeichen]
					if y > 8 and zeichen == "X":
						f = f.darkened(0.2)   # Unterkiefer im Schatten
					_mischen(b, kx * KACHEL + versatz + 2 + x, ky * KACHEL + 2 + y, f, 1.0)
	for y in GROB:
		for x in GROB:
			if _zufall(x, y, s + 1) > 0.9:
				b.set_pixel(x, y, b.get_pixel(x, y).darkened(0.25))
	return b


## Störsignal: dunkles Bild mit Zeilen, verrutschten Farbbändern in Cyan und Magenta und Pixelschnee.
static func _stoersignal(s: int) -> Image:
	var b := _leer(GROB)
	var z := RandomNumberGenerator.new()
	z.seed = s
	var grund := _rauschen(s, 0.03, 2)
	for y in GROB:
		for x in GROB:
			var f := Color(0.04, 0.04, 0.07).lerp(Color(0.1, 0.08, 0.16), _n(grund, x, y))
			if y % 2 == 1:
				f = f.darkened(0.4)
			b.set_pixel(x, y, f)
	for band in 30:
		var y0 := z.randi_range(0, GROB - 1)
		var hoehe := z.randi_range(1, 9)
		var x0 := z.randi_range(0, GROB - 1)
		var breite := z.randi_range(12, 70)
		var farbe: Color = [Color(0.1, 0.75, 0.8), Color(0.8, 0.12, 0.6), Color(0.75, 0.75, 0.78), Color(0.25, 0.1, 0.5)][z.randi_range(0, 3)]
		for y in hoehe:
			for x in breite:
				_mischen(b, x0 + x, y0 + y, farbe, 0.85 if (y0 + y) % 2 == 0 else 0.5)
				if x % 7 == 0:   # Farbversatz: Kopie in der Gegenfarbe daneben
					_mischen(b, x0 + x + 3, y0 + y + 1, Color(1.0 - farbe.r, 1.0 - farbe.g, 1.0 - farbe.b) * 0.6, 0.6)
	for i in 500:
		_mischen(b, z.randi_range(0, GROB - 1), z.randi_range(0, GROB - 1), Color(0.6, 0.6, 0.65), 0.7)
	return b


## Schaltkreis: grüne Platine, Kupferbahnen in 45°-Schritten mit Lötaugen, schwarze Chips mit Beinchen.
static func _schaltkreis(s: int) -> Image:
	var b := _leer(GROB, Color(0.03, 0.13, 0.07))
	var z := RandomNumberGenerator.new()
	z.seed = s
	for y in GROB:
		for x in GROB:
			if _zufall(x, y, s) > 0.9:
				b.set_pixel(x, y, Color(0.04, 0.16, 0.09))
	var kupfer := Color(0.62, 0.4, 0.14)
	const RICHTUNGEN := [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1),
		Vector2i(0, -1), Vector2i(1, -1)]
	for bahn in 46:
		var p := Vector2i(z.randi_range(0, GROB / 4 - 1) * 4, z.randi_range(0, GROB / 4 - 1) * 4)
		var r := z.randi_range(0, 3) * 2
		_loetauge(b, p, kupfer)
		for schritt in z.randi_range(14, 46):
			if z.randf() < 0.07:
				r = posmod(r + (1 if z.randf() < 0.5 else -1), 8)
			p += RICHTUNGEN[r]
			_mischen(b, p.x, p.y, kupfer, 1.0)
		_loetauge(b, p, Color(0.8, 0.68, 0.3))
	for chip in 5:
		var ort := Vector2i(z.randi_range(0, GROB - 20), z.randi_range(0, GROB - 12))
		for y in 8:
			for x in 16:
				_mischen(b, ort.x + x, ort.y + 2 + y, Color(0.1, 0.1, 0.11) if y > 0 else Color(0.22, 0.22, 0.24), 1.0)
		for x in range(1, 16, 2):
			_mischen(b, ort.x + x, ort.y + 1, Color(0.7, 0.7, 0.72), 1.0)
			_mischen(b, ort.x + x, ort.y + 10, Color(0.7, 0.7, 0.72), 1.0)
		_mischen(b, ort.x + 2, ort.y + 4, Color(0.3, 0.3, 0.32), 1.0)   # Markierung Pin 1
	return b


static func _loetauge(b: Image, p: Vector2i, farbe: Color) -> void:
	for y in range(-1, 2):
		for x in range(-1, 2):
			_mischen(b, p.x + x, p.y + y, farbe if Vector2i(x, y) != Vector2i.ZERO else Color(0.02, 0.05, 0.03), 1.0)
