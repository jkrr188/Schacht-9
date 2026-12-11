extends SceneTree
## Backt für jede Waffe die Pixel-Atlanten im düsteren Bunker-Look:
##   godot --headless --path spiel --script res://waffen/optik_backen.gd      danach:  godot --headless --path spiel --import
##
## Quelle sind die Materialatlanten der Modelle (assets/waffen/werkstoff/<waffe>_farbe.png und _orm.png, aus
## blender/schusswaffen.py): Aus ihnen liest das Skript, welcher Stoff wo sitzt (Stahl, Lack, Holz, Griff, Schrift, Messing,
## Rot), die Maserung des Holzes und die in Blender gebackene Umgebungsverdeckung (R der ORM-Karte, in Stufen). Gemalt wird neu, in
## feinen, scharfen Pixeln passend zu den Händen (PIXEL × PIXEL): brünierter Stahl mit blanken Kanten, Lack zum Einfärben (Lackierung
## aus den Herausforderungen), Holz mit wenigen Tönen, geriffelter Griff, Schmutz in den Kehlen. Kanten und Kehlen kommen
## aus dem Netz selbst: Wo zwei Flächen im Knick aufeinandertreffen, wird die Kante im Atlas hell (abgewetzt) oder dunkel.
## Ergebnis je Waffe: <waffe>_pixel.png (Farbe), _pixel_orm.png (R Fugen: 1 frei, dunkel in Kehlen und Ritzen, dort
## glüht die Resonanz; G Rauheit, B Metall), _lack.png (Maske), _normal.png.
## Neu backen, wenn sich ein Modell oder ein Quellatlas ändert.

const ORDNER := "res://assets/waffen/werkstoff/"
const PIXEL := 512              ## Kantenlänge der Atlanten: scharfe, aber feine Pixel (wie die Stoffe der Hände)
const KNICK := 28.0             ## ab diesem Winkel zwischen zwei Flächen zählt eine Kante
const TIEFE := 4.0              ## Stärke des Reliefs der Normal-Map

enum Art { STAHL, LACK, HOLZ, GRIFF, SCHRIFT, MESSING, ROT }

## Grundfarben (sRGB). Lack ist grau gemalt: die Lackierung färbt ihn im Spiel (Detail-Ebene des Stoffs, Waffenoptik).
const STAHL := Color(0.135, 0.14, 0.15)
const STAHL_BLANK := Color(0.3, 0.31, 0.32)
const LACK := Color(0.5, 0.5, 0.5)
const GRIFF := Color(0.075, 0.075, 0.08)
const SCHRIFT := Color(0.62, 0.58, 0.48)
const MESSING := Color(0.4, 0.29, 0.11)          ## altes, angelaufenes Messing (Hülsen, Plaketten, Perlkorn)
const MESSING_BLANK := Color(0.7, 0.55, 0.26)
const ROT := Color(0.34, 0.06, 0.045)            ## roter Kunststoff (Schrothülsen, Feuerwahl)
const HOLZ := [Color(0.17, 0.095, 0.05), Color(0.22, 0.125, 0.065), Color(0.28, 0.16, 0.085), Color(0.34, 0.2, 0.105),
	Color(0.4, 0.24, 0.13), Color(0.46, 0.285, 0.155), Color(0.52, 0.33, 0.185), Color(0.58, 0.38, 0.22)]


func _init() -> void:
	for kennung: String in Arsenal.ALLE:
		var d := Arsenal.daten(kennung)
		if d.modell == "" or not FileAccess.file_exists(ProjectSettings.globalize_path(ORDNER + kennung + "_farbe.png")):
			continue
		backen(kennung, d.modell)
		print("gebacken: %s" % kennung)
	quit()


func backen(kennung: String, modell: String) -> void:
	var farbe := Image.load_from_file(ProjectSettings.globalize_path(ORDNER + kennung + "_farbe.png"))
	var orm := Image.load_from_file(ProjectSettings.globalize_path(ORDNER + kennung + "_orm.png"))
	farbe.convert(Image.FORMAT_RGB8)
	orm.convert(Image.FORMAT_RGB8)
	var szene := (load(modell) as PackedScene).instantiate() as Node3D
	var netz := (szene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	var flaechen := netz_rastern(netz)
	szene.free()
	var zufall := RandomNumberGenerator.new()
	zufall.seed = hash(kennung)
	var schmutz := FastNoiseLite.new()
	schmutz.seed = zufall.randi()
	schmutz.frequency = 0.022
	schmutz.fractal_octaves = 3
	var bild := Image.create(PIXEL, PIXEL, false, Image.FORMAT_RGB8)
	var stoff := Image.create(PIXEL, PIXEL, false, Image.FORMAT_RGB8)
	var lack := Image.create(PIXEL, PIXEL, false, Image.FORMAT_L8)
	var hoehe := Image.create(PIXEL, PIXEL, false, Image.FORMAT_RF)
	var kante: PackedInt32Array = flaechen.kante
	var kratzer := _kratzer(zufall)
	var hell: PackedFloat32Array = flaechen.hell
	for y in PIXEL:
		for x in PIXEL:
			var i := y * PIXEL + x
			var u := (x + 0.5) / PIXEL
			var v := (y + 0.5) / PIXEL
			var quelle := _mittel(farbe, u, v)
			var o := orm.get_pixel(int(u * orm.get_width()), int(v * orm.get_height()))
			var art := art_von(quelle, o)
			var verdeckt := _stufe(clampf(o.r, 0.0, 0.999), 5)   # gebackene Verdeckung, in Stufen
			var k := kante[i]
			var rausch := _rausch(x, y, zufall.seed)
			var grob := _rausch(x / 3, y / 3, zufall.seed + 1)   # Flecken über mehrere Pixel
			var dreck := clampf(schmutz.get_noise_2d(x, y) * 0.5 + 0.5, 0.0, 1.0)
			var f: Color
			var rau := 0.6
			var metall := 0.0
			var h := 0.5
			match art:
				Art.STAHL, Art.LACK:
					# Lack platzt an Kanten und in kleinen Flecken ab: darunter blanker Stahl
					var ab := art == Art.LACK and (k > 0 or grob > 0.97 or kratzer[i])
					if art == Art.LACK and not ab:
						f = LACK * (0.9 + 0.08 * _stufe(rausch, 3) + 0.08 * _stufe(grob, 3))
						rau = 0.62
						metall = 0.15
						lack.set_pixel(x, y, Color.WHITE)
						h = 0.55
					else:
						f = STAHL * (0.88 + 0.1 * _stufe(rausch, 3) + 0.12 * _stufe(grob, 3))
						if kratzer[i]:
							f = STAHL.lerp(STAHL_BLANK, 0.6)   # Kratzer
						rau = 0.42 + 0.08 * _stufe(rausch, 2)
						metall = 0.85
						if k > 0:
							f = STAHL_BLANK * (0.9 + 0.15 * rausch)   # abgewetzte Kante: blankes Metall
							rau = 0.3
							metall = 0.95
							h = 0.7
						if ab:
							h = 0.4
				Art.HOLZ:
					var stufe := clampi(int(remap(_hell(quelle), 0.2, 0.64, 0.0, 7.99)), 0, 7)
					if rausch > 0.95:
						stufe = maxi(stufe - 2, 0)   # dunkle Fasern
					f = HOLZ[stufe]
					if k > 0:
						f = HOLZ[mini(stufe + 2, 7)].lerp(Color(0.62, 0.48, 0.34), 0.25)   # abgegriffene Kante
					rau = 0.72
					h = 0.45 + 0.04 * stufe
				Art.GRIFF:
					# Riffelung: versetztes Rautenmuster aus hellen und dunklen Pixeln
					var raute := ((x / 2) + (y / 4) % 2) % 2 == 0 and (y / 2) % 2 == 0
					f = GRIFF * (1.25 if raute else 0.9)
					if k > 0:
						f = GRIFF.lerp(Color(0.3, 0.3, 0.31), 0.45)
					rau = 0.85
					h = 0.6 if raute else 0.4
				Art.MESSING:
					f = MESSING * (0.88 + 0.1 * _stufe(rausch, 3) + 0.12 * _stufe(grob, 3))
					rau = 0.38
					metall = 0.9
					if k > 0:
						f = MESSING_BLANK * (0.9 + 0.12 * rausch)
						rau = 0.25
						h = 0.7
				Art.ROT:
					f = ROT * (0.9 + 0.1 * _stufe(rausch, 3) + 0.1 * _stufe(grob, 2))
					if k > 0:
						f = ROT.lerp(Color(0.55, 0.16, 0.12), 0.5)
					rau = 0.6
				Art.SCHRIFT:
					f = SCHRIFT * (0.9 + 0.1 * rausch) if grob > 0.25 else LACK   # verblasste Schablone mit Lücken
					if grob <= 0.25:
						lack.set_pixel(x, y, Color.WHITE)
					rau = 0.7
					metall = 0.1
			if k < 0:
				f = f * 0.62   # Kehle: Schmutz und Schatten
				rau = minf(rau + 0.15, 1.0)
				h -= 0.15
			f = f * hell[i] * lerpf(1.0, 0.78, smoothstep(0.55, 0.9, dreck))   # oben heller, Schmutz in Flecken
			f = f * lerpf(0.45, 1.0, verdeckt)                                  # Kehlen und Ritzen dunkel
			rau = minf(rau + (1.0 - verdeckt) * 0.2, 1.0)
			bild.set_pixel(x, y, Color(f, 1.0))
			stoff.set_pixel(x, y, Color(verdeckt * (0.6 if k < 0 else 1.0), rau, metall))   # R: Fugen (Glut der Resonanz)
			hoehe.set_pixel(x, y, Color(h + (rausch - 0.5) * 0.06, 0, 0))
	var pfad := ProjectSettings.globalize_path(ORDNER + kennung)
	bild.save_png(pfad + "_pixel.png")
	stoff.save_png(pfad + "_pixel_orm.png")
	lack.save_png(pfad + "_lack.png")
	hoehe.bump_map_to_normal_map(TIEFE)
	hoehe.convert(Image.FORMAT_RGB8)
	hoehe.save_png(pfad + "_normal.png")


## Kurze Kratzer: einige Dutzend gerade Striche quer durch den Atlas (true = Kratzer).
static func _kratzer(zufall: RandomNumberGenerator) -> PackedByteArray:
	var aus := PackedByteArray()
	aus.resize(PIXEL * PIXEL)
	for n in PIXEL / 6:
		var von := Vector2(zufall.randf() * PIXEL, zufall.randf() * PIXEL)
		var weg := Vector2.from_angle(zufall.randf() * TAU) * zufall.randf_range(3.0, 11.0)
		for s in 12:
			var p := von + weg * (s / 11.0)
			var x := clampi(int(p.x), 0, PIXEL - 1)
			var y := clampi(int(p.y), 0, PIXEL - 1)
			aus[y * PIXEL + x] = 1
	return aus


## Welcher Stoff an dieser Stelle sitzt, nach dem Quellatlas: Metall-Anteil (B) und Farbe. Reine Rechnung, getestet.
static func art_von(farbe: Color, orm: Color) -> Art:
	var metall := orm.b
	if metall < 0.12:
		# nicht metallisch: Rot (Kunststoff), Holz (warm, satt) oder Griff (dunkel, grau)
		if farbe.r > farbe.g * 2.2 and farbe.r > 0.3:
			return Art.ROT
		return Art.HOLZ if farbe.r > farbe.b * 1.35 and farbe.s > 0.25 else Art.GRIFF
	if metall < 0.4:
		return Art.SCHRIFT if _hell(farbe) > 0.62 else Art.LACK
	return Art.MESSING if farbe.r > farbe.b * 2.0 and farbe.s > 0.45 else Art.STAHL


## Rastert das Netz in den Atlas: je Pixel die Helligkeit der Fläche (nach oben gerichtete heller) und ob eine Kante
## (+1, außen, abgewetzt) oder Kehle (−1, innen, Schmutz) hindurchläuft.
static func netz_rastern(netz: Mesh) -> Dictionary:
	var hell := PackedFloat32Array()
	hell.resize(PIXEL * PIXEL)
	hell.fill(1.0)
	var kante := PackedInt32Array()
	kante.resize(PIXEL * PIXEL)
	var a := netz.surface_get_arrays(0)
	var orte: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if index.is_empty():
		index = PackedInt32Array(range(orte.size()))
	var normalen: Array[Vector3] = []
	var kanten := {}   ## Ortspaar (gerundet) → Liste [Fläche, Ecke a, Ecke b]
	for d in index.size() / 3:
		var e := [index[d * 3], index[d * 3 + 1], index[d * 3 + 2]]
		var n := (orte[e[2]] - orte[e[0]]).cross(orte[e[1]] - orte[e[0]]).normalized()
		normalen.append(n)
		var licht := 1.0 + 0.1 * n.y - 0.04 * absf(n.z)
		_dreieck(hell, uvs[e[0]], uvs[e[1]], uvs[e[2]], licht)
		for j in 3:
			var p := orte[e[j]].snappedf(0.0005)
			var q := orte[e[(j + 1) % 3]].snappedf(0.0005)
			var schluessel := [p, q] if str(p) < str(q) else [q, p]
			if not kanten.has(schluessel):
				kanten[schluessel] = []
			(kanten[schluessel] as Array).append([d, e[j], e[(j + 1) % 3], e[(j + 2) % 3]])
	var grenze := cos(deg_to_rad(KNICK))
	for liste: Array in kanten.values():
		var art := 0
		if liste.size() == 1:
			art = 1   # offener Rand: zählt als Außenkante
		elif liste.size() == 2:
			var n1: Vector3 = normalen[liste[0][0]]
			var n2: Vector3 = normalen[liste[1][0]]
			if n1.dot(n2) < grenze:
				# außen (konvex), wenn die dritte Ecke der zweiten Fläche hinter der ersten liegt
				var mitte := (orte[liste[0][1]] + orte[liste[0][2]]) / 2.0
				art = 1 if (orte[liste[1][3]] - mitte).dot(n1) < 0.0 else -1
		if art == 0:
			continue
		for seite: Array in liste:
			_linie(kante, uvs[seite[1]], uvs[seite[2]], art)
	return {"hell": hell, "kante": kante}


static func _dreieck(ziel: PackedFloat32Array, a: Vector2, b: Vector2, c: Vector2, wert: float) -> void:
	var pa := a * PIXEL
	var pb := b * PIXEL
	var pc := c * PIXEL
	var von := Vector2i(floori(minf(pa.x, minf(pb.x, pc.x))), floori(minf(pa.y, minf(pb.y, pc.y))))
	var bis := Vector2i(ceili(maxf(pa.x, maxf(pb.x, pc.x))), ceili(maxf(pa.y, maxf(pb.y, pc.y))))
	var flaeche := (pb - pa).cross(pc - pa)
	if absf(flaeche) < 1.0e-6:
		return
	for y in range(maxi(von.y, 0), mini(bis.y + 1, PIXEL)):
		for x in range(maxi(von.x, 0), mini(bis.x + 1, PIXEL)):
			var p := Vector2(x + 0.5, y + 0.5)
			var w1 := (pc - pb).cross(p - pb) / flaeche
			var w2 := (pa - pc).cross(p - pc) / flaeche
			var w3 := 1.0 - w1 - w2
			if w1 >= -0.02 and w2 >= -0.02 and w3 >= -0.02:
				ziel[y * PIXEL + x] = wert


## Linie im Atlas; eine Außenkante überschreibt keine Kehle (die dunkle Linie bleibt sichtbar).
static func _linie(ziel: PackedInt32Array, a: Vector2, b: Vector2, wert: int) -> void:
	var pa := a * PIXEL
	var pb := b * PIXEL
	var schritte := maxi(ceili(pa.distance_to(pb) * 1.5), 1)
	for s in schritte + 1:
		var p := pa.lerp(pb, float(s) / schritte)
		var x := clampi(int(p.x), 0, PIXEL - 1)
		var y := clampi(int(p.y), 0, PIXEL - 1)
		if ziel[y * PIXEL + x] >= 0:
			ziel[y * PIXEL + x] = wert


## Mittlere Farbe des Quellatlas unter einem Pixel.
static func _mittel(bild: Image, u: float, v: float) -> Color:
	var schritt := bild.get_width() / PIXEL
	var x0 := int(u * bild.get_width()) - schritt / 2
	var y0 := int(v * bild.get_height()) - schritt / 2
	var summe := Color(0, 0, 0, 0)
	for y in schritt:
		for x in schritt:
			summe += bild.get_pixel(clampi(x0 + x, 0, bild.get_width() - 1), clampi(y0 + y, 0, bild.get_height() - 1))
	return summe / float(schritt * schritt)


static func _hell(f: Color) -> float:
	return 0.3 * f.r + 0.59 * f.g + 0.11 * f.b


## Fester Zufall je Pixel (0..1).
static func _rausch(x: int, y: int, saat: int) -> float:
	return float(hash(Vector3i(x, y, saat)) % 10007) / 10007.0


## Zufall in wenigen Stufen (0..1): Pixelrauschen ohne weiche Übergänge.
static func _stufe(r: float, stufen: int) -> float:
	return floorf(r * stufen) / maxf(stufen - 1, 1)
