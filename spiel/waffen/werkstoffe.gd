class_name Werkstoffe
extends RefCounted
## Gemeinsame Pixel-Kacheln für alles, was man in der Hand sieht: Handschuhe und Ärmel (Haende), die Wunderwaffen
## (Sondermodell), die Aufsätze und die Nahkampfwaffen (Nahkampfmodell, mit Holz). Dieselbe Machart wie die gebackenen Atlanten der Waffen (optik_backen.gd):
## grobe Pixel in wenigen Stufen, Kratzer, Schmutzflecken, matt und düster. Die Kacheln sind grau bis weiß gemalt, die
## Farbe kommt aus dem Stoff (albedo_color). Lokal triplanar, damit Kästen ohne UV-Netz sauber gekachelt sind.
## Alles wird nur einmal gerechnet (Kachel je Art, Stoff je Art/Farbe/Dichte).

const PIXEL := 64           ## Kantenlänge einer Kachel
const ARTEN := ["stahl", "gummi", "anzug", "platte", "holz"]

static var _kacheln: Dictionary = {}   ## Art → ImageTexture
static var _stoffe: Dictionary = {}    ## Schlüssel → StandardMaterial3D


## Die Kachel einer Art als Graustufenbild (nahtlos). Reine Rechnung, für Tests ohne Grafik.
static func kachel_bild(art: String) -> Image:
	var schmutz := FastNoiseLite.new()
	schmutz.seed = hash(art)
	schmutz.frequency = 0.06
	schmutz.fractal_octaves = 2
	var flecken := schmutz.get_seamless_image(PIXEL, PIXEL, false, false, 0.1, true)
	var bild := Image.create(PIXEL, PIXEL, false, Image.FORMAT_RGB8)
	for y in PIXEL:
		for x in PIXEL:
			var rausch := _rausch(x, y, art)
			var grob := _rausch(x / 3, y / 3, art + "#")
			var dreck := flecken.get_pixel(x, y).r
			var h := 1.0
			match art:
				"gummi":
					# Riffelung: versetzte Rauten wie am Griff der Waffen
					var raute := ((x / 2) + (y / 4) % 2) % 2 == 0 and (y / 2) % 2 == 0
					h = 1.0 if raute else 0.7
				"anzug":
					# Köperbindung: schräge Rippen über zwei Pixel, dazwischen dunklere Fäden
					h = 1.0 if (x + y) % 4 < 2 else 0.84
					h *= 0.94 + 0.06 * _stufe(rausch, 3)
				"holz":
					# Maserung längs (Bildhöhe = Stiel entlang): Streifen, die sacht wandern, feine Fasern, dunkle Ringe
					var wandern := 2.0 * sin(y * TAU / 64.0) + sin(y * TAU / 32.0 + 1.0)
					var ring := 0.5 + 0.5 * sin((x + wandern) * TAU / 16.0)
					h = 0.8 + 0.16 * _stufe(ring, 4) + 0.06 * _stufe(_rausch(x, y / 4, art), 3)
					if ring < 0.12:
						h = 0.62   # Jahresring
				"platte":
					h = 0.88 + 0.1 * _stufe(grob, 3)
					if x % 32 == 0 or y % 32 == 0:
						h = 0.55   # Fuge zwischen zwei Platten
					elif (x % 32 in [4, 5, 27, 28]) and (y % 32 in [4, 5, 27, 28]):
						h = 1.25   # Nieten
				_:
					h = 0.88 + 0.08 * _stufe(rausch, 3) + 0.1 * _stufe(grob, 3)
			if art in ["stahl", "platte"] and _kratzer(x, y, art):
				h = 1.45   # blanker Kratzer
			h *= lerpf(1.0, 0.72, smoothstep(0.55, 0.85, dreck))   # Schmutz in Flecken
			h = clampf(h * 0.68, 0.0, 1.0)
			bild.set_pixel(x, y, Color(h, h, h))
	return bild


static func kachel(art: String) -> ImageTexture:
	if not _kacheln.has(art):
		var bild := kachel_bild(art)
		bild.generate_mipmaps()
		_kacheln[art] = ImageTexture.create_from_image(bild)
	return _kacheln[art]


## Stoff einer Art in einer Farbe. dichte = Kacheln je Einheit des Netzes (Hände: Meter vor der Skalierung).
static func stoff(art: String, farbe: Color, dichte: float, rauheit := -1.0, metall := -1.0) -> StandardMaterial3D:
	var schluessel := "%s#%s#%s#%s#%s" % [art, farbe, dichte, rauheit, metall]
	if _stoffe.has(schluessel):
		return _stoffe[schluessel]
	var s := StandardMaterial3D.new()
	s.albedo_texture = kachel(art)
	s.albedo_color = farbe
	match art:
		"gummi":
			s.roughness = 0.85
			s.metallic_specular = 0.2
		"anzug":
			s.roughness = 0.95
			s.metallic_specular = 0.05
		"holz":
			s.roughness = 0.78   # geöltes, abgegriffenes Holz
			s.metallic_specular = 0.3
		_:
			s.roughness = 0.62   # matt brüniert: kein Spiegel unter den Deckenlampen
			s.metallic = 0.6
	if rauheit >= 0.0:
		s.roughness = rauheit
	if metall >= 0.0:
		s.metallic = metall
	s.uv1_triplanar = true
	s.uv1_scale = Vector3.ONE * dichte
	s.rim_enabled = true
	s.rim = 0.15
	s.rim_tint = 0.6
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
	_stoffe[schluessel] = s
	return s


static func _rausch(x: int, y: int, art: String) -> float:
	return float(hash(Vector3i(x, y, hash(art) % 997)) % 1000) / 1000.0


static func _stufe(wert: float, stufen: int) -> float:
	return floorf(wert * stufen) / maxf(stufen - 1, 1)


## Kurze waagrechte und schräge Kratzer, nahtlos (nur aus der Lage in der Kachel).
static func _kratzer(x: int, y: int, art: String) -> bool:
	for i in 5:
		var start := _rausch(i, 0, art + "k")
		var zeile := int(_rausch(i, 1, art + "k") * PIXEL)
		var laenge := 4 + int(_rausch(i, 2, art + "k") * 9)
		var schraeg := 1 if i % 2 == 0 else 0
		var ab := posmod(x - int(start * PIXEL), PIXEL)
		if ab < laenge and posmod(y - zeile - (ab * schraeg) / 3, PIXEL) == 0:
			return true
	return false
