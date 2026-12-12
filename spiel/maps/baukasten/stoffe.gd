class_name Stoffe
extends RefCounted
## Materialien des Bunkers, prozedural erzeugt und zwischengespeichert: Beton, nasser Boden, Fliesen,
## Metall, Glas, Leuchtflächen, Warnstreifen. Jede Kombination wird nur einmal gebaut.
## Was die Ladezeit bestimmt, sind die Bilder: Gleiche Rauschbilder (textur) gibt es nur einmal, auch wenn viele
## Materialien sie nutzen, und die gezeichneten Werkstoffe (paneel, schalbeton, …) rechnen ihr Muster nur einmal je
## Art und färben es für jeden Grundton nur noch ein (_muster, _einfaerben).

static var _cache := {}
static var _texturen := {}   ## Schlüssel aus Rauschen, Verlauf und Größe → ImageTexture
static var _auftraege: Array[Dictionary] = []   ## Rauschbilder, die noch zu rechnen sind (textur)
static var _muster := {}     ## Art → {deck: Image, normalen: ImageTexture}


static func _hole(schluessel: String, macher: Callable) -> Material:
	if not _cache.has(schluessel):
		_cache[schluessel] = macher.call()
	return _cache[schluessel]


static func beton(grund: Color, rauheit := 0.85, uv := 0.35) -> StandardMaterial3D:
	return _hole("beton%s%s%s" % [grund, rauheit, uv], func():
		var m := StandardMaterial3D.new()
		m.albedo_texture = textur(rauschen(0.02, 5, 11), verlauf([grund.darkened(0.18), grund, grund.lightened(0.07)], [0.0, 0.55, 1.0]))
		m.normal_enabled = true
		m.normal_texture = textur(rauschen(0.06, 4, 12), null, true)
		m.normal_scale = 0.6
		m.roughness = rauheit
		_dreifach(m, uv)
		return m)


## Beton mit Pfützen: Rauheit aus Rauschen, in den Pfützen fast spiegelglatt.
static func nasser_boden(grund := Color(0.3, 0.3, 0.29)) -> StandardMaterial3D:
	return _hole("boden%s" % grund, func():
		var m := beton(grund, 1.0, 0.18).duplicate() as StandardMaterial3D
		var pfuetzen := verlauf([Color(0.04, 0.04, 0.04), Color(0.06, 0.06, 0.06), Color(0.72, 0.72, 0.72), Color(0.85, 0.85, 0.85)], [0.0, 0.42, 0.52, 1.0])
		m.roughness_texture = textur(rauschen(0.012, 3, 21), pfuetzen)
		m.roughness = 1.0
		m.metallic_specular = 0.6
		return m)


## Fliesen mit Fugen und Schmutz (Kantine, Labor). hell = Grundton der Fliese.
static func fliesen(hell: Color, groesse := 0.5, nass := false) -> StandardMaterial3D:
	return _hole("fliesen%s%s%s" % [hell, groesse, nass], func():
		var m := StandardMaterial3D.new()
		m.albedo_texture = _einfaerben(_muster_holen("fliesen", 256, _fliesen_farbe()), hell)
		m.roughness = 0.35 if not nass else 0.12
		m.metallic_specular = 0.55
		m.normal_enabled = true
		m.normal_texture = textur(rauschen(0.08, 3, 42), null, true, 256)
		m.normal_scale = 0.25
		_dreifach(m, 1.0 / (groesse * 2.0))
		return m)


## Bildpunkt der Fliesen zum Grundton hell: vier Töne je Fliese, Fugen, Schmutz.
static func _fliesen_farbe() -> Callable:
	var schmutz := rauschen(0.03, 4, 41)
	var zufall := RandomNumberGenerator.new()
	zufall.seed = 7
	var dunkler: Array[float] = []
	for i in 4:
		dunkler.append(zufall.randf_range(0.0, 0.12))
	return func(x: int, y: int, hell: Color) -> Color:
		var fuge := (x % 128) < 5 or (y % 128) < 5
		var feld := int(x / 128) + int(y / 128) * 2
		var c: Color = Color(0.17, 0.17, 0.16) if fuge else hell.darkened(dunkler[feld % 4])
		var d := (schmutz.get_noise_2d(x, y) + 1.0) * 0.5
		return c.darkened(clampf(d - 0.45, 0.0, 0.5) * 0.7)


## Dunkles Holz mit Maserung (Täfelung, Parkett, Möbel der Chefetage).
static func holz(grund: Color, rauheit := 0.5, uv := 0.7) -> StandardMaterial3D:
	return _hole("holz%s%s%s" % [grund, rauheit, uv], func():
		var m := StandardMaterial3D.new()
		var r := rauschen(0.012, 2, 77)
		r.domain_warp_enabled = true
		r.domain_warp_amplitude = 60.0
		r.domain_warp_frequency = 0.01
		m.albedo_texture = textur(r, verlauf([grund.darkened(0.35), grund, grund.darkened(0.2), grund.lightened(0.08), grund.darkened(0.3), grund,
			grund.darkened(0.15)], [0.0, 0.18, 0.34, 0.5, 0.66, 0.82, 1.0]))
		m.roughness = rauheit
		m.metallic_specular = 0.45
		_dreifach(m, uv)
		m.uv1_scale = Vector3(uv * 0.25, uv, uv)   # Maserung in die Länge gezogen
		return m)


## Polierter Steinboden im Schachbrett (Empfangshalle, Bad). groesse = Kante eines Felds in Metern.
static func schachbrett(hell: Color, dunkel: Color, groesse := 1.0) -> StandardMaterial3D:
	return _hole("schach%s%s%s" % [hell, dunkel, groesse], func():
		var n := 256
		var bild := Image.create(n, n, false, Image.FORMAT_RGBA8)
		var adern := rauschen(0.02, 4, 91)
		for y in n:
			for x in n:
				var feld := (int(x / 128) + int(y / 128)) % 2 == 0
				var c: Color = hell if feld else dunkel
				var a := absf(adern.get_noise_2d(x * (1.0 if feld else 2.0), y))
				c = c.darkened(0.3) if feld and a < 0.035 else (c.lightened(0.25) if not feld and a < 0.03 else c)
				if (x % 128) < 2 or (y % 128) < 2:
					c = Color(0.2, 0.19, 0.17)
				bild.set_pixel(x, y, c)
		bild.generate_mipmaps()
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(bild)
		m.roughness = 0.14
		m.metallic_specular = 0.7
		_dreifach(m, 1.0 / (groesse * 2.0))
		return m)


static func farbe(f: Color, rauheit := 0.75) -> StandardMaterial3D:
	return _hole("farbe%s%s" % [f, rauheit], func():
		var m := StandardMaterial3D.new()
		m.albedo_color = f
		m.roughness = rauheit
		m.albedo_texture = textur(rauschen(0.05, 3, 31), verlauf([Color(0.78, 0.78, 0.78), Color.WHITE], [0.0, 1.0]), false, 256)
		_dreifach(m, 0.5)
		return m)


static func metall(f: Color, rauheit := 0.45, metallisch := 0.9) -> StandardMaterial3D:
	return _hole("metall%s%s%s" % [f, rauheit, metallisch], func():
		var m := StandardMaterial3D.new()
		m.albedo_color = f
		m.metallic = metallisch
		m.roughness = rauheit
		m.roughness_texture = textur(rauschen(0.04, 3, 51), verlauf([Color(0.7, 0.7, 0.7), Color.WHITE], [0.0, 1.0]), false, 256)
		_dreifach(m, 0.6)
		return m)


## Selbstleuchtend (Röhren, Lampen, Bildschirme). Energie lässt sich später pro Material ändern.
static func leucht(f: Color, energie := 5.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = f
	m.emission_enabled = true
	m.emission = f
	m.emission_energy_multiplier = energie
	return m


static func glas(f := Color(0.75, 0.85, 0.9, 0.18)) -> StandardMaterial3D:
	return _hole("glas%s" % f, func():
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = f
		m.roughness = 0.04
		m.metallic_specular = 0.9
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		return m)


## Leuchtende Flüssigkeit in den Labortanks.
static func fluessigkeit(f: Color, energie := 1.6) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(f.r, f.g, f.b, 0.55)
	m.emission_enabled = true
	m.emission = f
	m.emission_energy_multiplier = energie
	m.roughness = 0.1
	return m


static func dunkel() -> StandardMaterial3D:
	return _hole("dunkel", func():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.008, 0.008, 0.01)
		m.roughness = 1.0
		return m)


static func warnstreifen() -> StandardMaterial3D:
	return _hole("warnstreifen", func():
		var bild := Image.create(128, 128, false, Image.FORMAT_RGBA8)
		for y in 128:
			for x in 128:
				var gelb := int(floor((x + y) / 32.0)) % 2 == 0
				bild.set_pixel(x, y, Color(0.78, 0.6, 0.08) if gelb else Color(0.05, 0.05, 0.05))
		bild.generate_mipmaps()
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(bild)
		m.roughness = 0.7
		_dreifach(m, 0.8)
		return m)


## Gitterrost für Bodengitter und Lüftungen: dunkles Metall mit Stegen (Alpha-Schere).
static func gitter() -> StandardMaterial3D:
	return _hole("gitter", func():
		var bild := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			for x in 64:
				var steg := (x % 16) < 4 or (y % 16) < 3
				bild.set_pixel(x, y, Color(0.16, 0.16, 0.17, 1.0) if steg else Color(0, 0, 0, 0))
		bild.generate_mipmaps()
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(bild)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.5
		m.metallic = 0.8
		m.roughness = 0.5
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_dreifach(m, 1.5)
		return m)


# --- Bausteine für Texturen --------------------------------------------------------------------

static func rauschen(frequenz: float, oktaven: int, saat: int) -> FastNoiseLite:
	var r := FastNoiseLite.new()
	r.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	r.frequency = frequenz
	r.fractal_octaves = oktaven
	r.seed = saat
	return r


## Rauschbild (eingefärbt mit dem Verlauf v oder als Normalenkarte), wie es NoiseTexture2D rechnet (nahtlos, Rand 0,1,
## normalisiert, Relief 6). Gleiche Bilder gibt es nur einmal. Die Textur kommt sofort zurück, ihr Bild rechnet
## _rechnen am Ende des Bildes (vor dem Zeichnen) für alle neuen Texturen auf einmal und parallel: NoiseTexture2D
## rechnete jedes Bild beim ersten Mal einzeln auf dem Hauptfaden, das kostete beim Laden des Bunkers ~10 s.
static func textur(r: FastNoiseLite, v: Gradient, normal := false, groesse := 512) -> Texture2D:
	var k := "%d|%s|%d|%d|%s|%s|%s|%d|%s|%s" % [r.noise_type, r.frequency, r.fractal_octaves, r.seed, r.domain_warp_enabled,
		r.domain_warp_amplitude, r.domain_warp_frequency, groesse, normal, ("%s%s" % [v.colors, v.offsets]) if v else ""]
	if _texturen.has(k):
		return _texturen[k]
	var t := ImageTexture.new()
	_texturen[k] = t
	if _auftraege.is_empty():
		(func() -> void: fertigstellen()).call_deferred()
	_auftraege.append({"rauschen": r, "farben": _farbtabelle(v) if v else PackedByteArray(), "normal": normal, "groesse": groesse, "textur": t})
	return t


## Rechnet sofort alle Rauschbilder, die noch ausstehen (sonst geschieht das am Ende des Bildes von selbst).
static func fertigstellen() -> void:
	if _auftraege.is_empty():
		return
	var liste := _auftraege
	_auftraege = []
	var gruppe := WorkerThreadPool.add_group_task(func(i: int) -> void: _rauschbild(liste[i]), liste.size(), -1, true, "Rauschbilder")
	WorkerThreadPool.wait_for_group_task_completion(gruppe)
	for a in liste:
		(a.textur as ImageTexture).set_image(a.bild)


## Farbe je Grauwert (0..255) des Verlaufs als RGBA8, so wie NoiseTexture2D den Verlauf über die Helligkeit legt.
static func _farbtabelle(v: Gradient) -> PackedByteArray:
	var tabelle := PackedByteArray()
	tabelle.resize(256 * 4)
	for i in 256:
		var c := v.sample(Color(i / 255.0, i / 255.0, i / 255.0).get_luminance())
		for kanal in 4:
			tabelle[i * 4 + kanal] = clampi(int(c[kanal] * 255.0), 0, 255)
	return tabelle


## Ein Rauschbild rechnen (läuft auf einem Arbeitsfaden; jeder Auftrag hat sein eigenes Rauschen und Bild).
static func _rauschbild(a: Dictionary) -> void:
	var n: int = a.groesse
	var bild := (a.rauschen as FastNoiseLite).get_seamless_image(n, n, false, false, 0.1, true)
	var farben: PackedByteArray = a.farben
	if not farben.is_empty():
		var grau := bild.get_data()
		var daten := PackedByteArray()
		daten.resize(grau.size() * 4)
		var j := 0
		for wert in grau:
			var o := wert * 4
			daten[j] = farben[o]
			daten[j + 1] = farben[o + 1]
			daten[j + 2] = farben[o + 2]
			daten[j + 3] = farben[o + 3]
			j += 4
		bild = Image.create_from_data(n, n, false, Image.FORMAT_RGBA8, daten)
	if a.normal:
		bild.bump_map_to_normal_map(6.0)
	bild.generate_mipmaps()
	a.bild = bild


static func verlauf(farben: Array, punkte: Array) -> Gradient:
	var g := Gradient.new()
	g.colors = PackedColorArray(farben)
	g.offsets = PackedFloat32Array(punkte)
	return g


static func _dreifach(m: StandardMaterial3D, uv: float) -> void:
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * uv
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


# --- Werkstoffe der unteren Etagen: gezeichnete Kacheln mit Relief ---------------------------------

## Muster einer Art von Werkstoff, einmal gerechnet. farbe(x, y, grund) liefert den Bildpunkt zum Grundton, hoehe(x, y)
## das Relief (0..1), aus dem die Normalen entstehen; x und y laufen von 0 bis n - 1, die Kachel wiederholt sich.
## Die Farbe hängt in jedem Bildpunkt affin vom Grundton ab (abdunkeln, aufhellen, zu einer festen Farbe mischen):
## farbe = a · grund + b mit demselben a in allen Kanälen. Gerechnet wird darum nur zweimal (Grundton Schwarz gibt b,
## Weiß gibt a + b). Daraus wird ein Deckbild mit Farbe b / (1 - a) und Deckkraft 1 - a, das _einfaerben über eine
## Fläche im Grundton legt: Das ist dasselbe Bild wie Punkt für Punkt gerechnet (bis auf Rundung in 8 Bit).
static func _relief(art: String, n: int, grund: Color, farbe: Callable, hoehe: Callable, staerke: float) -> StandardMaterial3D:
	var muster := _muster_holen(art, n, farbe, hoehe, staerke)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _einfaerben(muster, grund)
	m.normal_enabled = true
	m.normal_texture = muster.normalen
	return m


## Muster der Art (beim ersten Mal gerechnet) aus farbe(x, y, grund); hoehe ist optional (sonst ohne Normalen).
static func _muster_holen(art: String, n: int, farbe: Callable, hoehe := Callable(), staerke := 0.0) -> Dictionary:
	if _muster.has(art):
		return _muster[art]
	var deck := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var b: Color = farbe.call(x, y, Color.BLACK)
			var w: Color = farbe.call(x, y, Color.WHITE)
			var deckkraft := 1.0 - (w.r - b.r)
			if deckkraft < 0.002:
				deck.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				deck.set_pixel(x, y, Color(b.r / deckkraft, b.g / deckkraft, b.b / deckkraft, deckkraft))
	var muster := {"deck": deck, "n": n, "normalen": null, "farbe": farbe}
	if hoehe.is_valid():
		var berg := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var h: float = hoehe.call(x, y)
				berg.set_pixel(x, y, Color(h, h, h))
		berg.bump_map_to_normal_map(staerke)
		berg.generate_mipmaps()
		muster.normalen = ImageTexture.create_from_image(berg)
	_muster[art] = muster
	return muster


## Bild eines Musters im Grundton: Fläche in grund, darüber das Deckbild.
static func _einfaerben(muster: Dictionary, grund: Color) -> ImageTexture:
	var n: int = muster.n
	var bild := Image.create(n, n, false, Image.FORMAT_RGBA8)
	bild.fill(Color(grund.r, grund.g, grund.b, 1.0))
	bild.blend_rect(muster.deck, Rect2i(0, 0, n, n), Vector2i.ZERO)
	bild.generate_mipmaps()
	return ImageTexture.create_from_image(bild)


## Stahlpaneel: genietete Blechtafeln mit Fugen, Laufspuren von Rost und Schmutz. feld = Kantenlänge einer Tafel in Metern.
static func paneel(grund: Color, feld := 1.2, rauheit := 0.5, metallisch := 0.55) -> StandardMaterial3D:
	var k := "paneel%s%s%s%s" % [grund, feld, rauheit, metallisch]
	if _cache.has(k):
		return _cache[k]
	var n := 256
	var schmutz := rauschen(0.05, 3, 61)
	var spur := rauschen(0.09, 2, 62)
	var nieten: Array[Vector2] = [Vector2(16, 16), Vector2(128, 16), Vector2(240, 16), Vector2(16, 128), Vector2(240, 128),
		Vector2(16, 240), Vector2(128, 240), Vector2(240, 240)]
	var niete := func(x: int, y: int) -> bool:
		for p in nieten:
			if Vector2(x, y).distance_to(p) < 5.0:
				return true
		return false
	var farbe := func(x: int, y: int, ton: Color) -> Color:
		var r := mini(mini(x, n - 1 - x), mini(y, n - 1 - y))
		if r < 3:
			return ton.darkened(0.72)
		if niete.call(x, y):
			return ton.lightened(0.28)
		var c := ton.lightened(0.16) if r < 6 else ton
		var lauf := (spur.get_noise_2d(x * 3.0, y * 0.12) + 1.0) * 0.5
		c = c.darkened(clampf(lauf - 0.58, 0.0, 0.3) * 1.3 * (float(y) / n + 0.3))
		return c.lerp(Color(0.32, 0.17, 0.08), clampf((schmutz.get_noise_2d(x, y) - 0.38) * 2.2, 0.0, 0.55))
	var hoehe := func(x: int, y: int) -> float:
		var r := mini(mini(x, n - 1 - x), mini(y, n - 1 - y))
		if r < 3:
			return 0.0
		if niete.call(x, y):
			return 1.0
		return 0.55 if r < 6 else 0.5
	var m := _relief("paneel", n, grund, farbe, hoehe, 5.0)
	m.metallic = metallisch
	m.roughness = rauheit
	m.metallic_specular = 0.6
	_dreifach(m, 1.0 / feld)
	_cache[k] = m
	return m


## Schalbeton: gegossene Tafeln mit Stoßfugen im Verband, Ankerlöchern und dunklen Laufspuren unter den Fugen.
static func schalbeton(grund: Color, feld := 2.6) -> StandardMaterial3D:
	var k := "schal%s%s" % [grund, feld]
	if _cache.has(k):
		return _cache[k]
	var n := 256
	var wolke := rauschen(0.018, 4, 71)
	var korn := rauschen(0.2, 2, 72)
	var spur := rauschen(0.11, 2, 73)
	var tief := func(x: int, y: int) -> int:   # 1 = Fuge, 2 = Ankerloch
		var xx := (x + int(y / 128) * 64) % 128
		var yy := y % 128
		if yy < 2 or xx < 2:
			return 1
		for p: Vector2 in [Vector2(32, 34), Vector2(96, 34), Vector2(32, 96), Vector2(96, 96)]:
			if Vector2(xx, yy).distance_to(p) < 3.2:
				return 2
		return 0
	var farbe := func(x: int, y: int, ton: Color) -> Color:
		var t: int = tief.call(x, y)
		if t > 0:
			return ton.darkened(0.45 if t == 1 else 0.6)
		var c := ton.darkened(0.16).lerp(ton.lightened(0.1), (wolke.get_noise_2d(x, y) + 1.0) * 0.5)
		c = c.darkened((korn.get_noise_2d(x, y) + 1.0) * 0.04)
		var lauf := (spur.get_noise_2d(x * 2.4, y * 0.08) + 1.0) * 0.5
		return c.darkened(clampf(lauf - 0.55, 0.0, 0.3) * (1.0 - float(y % 128) / 128.0) * 1.1)
	var hoehe := func(x: int, y: int) -> float:
		return 0.0 if tief.call(x, y) > 0 else 0.5 + korn.get_noise_2d(x, y) * 0.08
	var m := _relief("schalbeton", n, grund, farbe, hoehe, 4.0)
	m.roughness = 0.9
	_dreifach(m, 2.0 / feld)
	_cache[k] = m
	return m


## Riffelblech (Tränenblech) für Bühnen, Stege und Schwellen.
static func riffelblech(grund: Color) -> StandardMaterial3D:
	var k := "riffel%s" % grund
	if _cache.has(k):
		return _cache[k]
	var traene := func(x: int, y: int) -> bool:
		var p := Vector2(x % 32 - 16, y % 32 - 16)
		if (int(x / 32) + int(y / 32)) % 2 == 0:
			p = Vector2(p.y, p.x)
		return absf(p.x) / 11.0 + absf(p.y) / 3.2 < 1.0
	var farbe := func(x: int, y: int, ton: Color) -> Color:
		return ton.lightened(0.22) if traene.call(x, y) else ton
	var hoehe := func(x: int, y: int) -> float:
		return 1.0 if traene.call(x, y) else 0.3
	var m := _relief("riffelblech", 128, grund, farbe, hoehe, 6.0)
	m.metallic = 0.8
	m.roughness = 0.42
	_dreifach(m, 2.5)
	_cache[k] = m
	return m


## Versiegelter Hallenboden: farbiger Anstrich mit Dehnfugen, stumpfen Laufwegen und glänzenden Stellen.
static func hallenboden(grund: Color, feld := 4.0) -> StandardMaterial3D:
	var k := "halle%s%s" % [grund, feld]
	if _cache.has(k):
		return _cache[k]
	var wolke := rauschen(0.02, 4, 81)
	var abrieb := rauschen(0.006, 3, 82)
	var kratzer := rauschen(0.3, 1, 83)
	var farbe := func(x: int, y: int, ton: Color) -> Color:
		if x < 2 or y < 2:
			return ton.darkened(0.6)
		var c := ton.darkened(0.12).lerp(ton.lightened(0.08), (wolke.get_noise_2d(x, y) + 1.0) * 0.5)
		c = c.lerp(Color(0.34, 0.34, 0.33), clampf((abrieb.get_noise_2d(x, y) - 0.1) * 2.0, 0.0, 1.0) * 0.55)
		return c.darkened(0.25) if kratzer.get_noise_2d(x * 0.15, y * 3.0) > 0.72 else c
	var hoehe := func(x: int, y: int) -> float:
		return 0.0 if x < 2 or y < 2 else 0.5
	var m := _relief("hallenboden", 256, grund, farbe, hoehe, 3.0)
	m.roughness = 0.55
	m.roughness_texture = textur(rauschen(0.01, 3, 84), verlauf([Color(0.3, 0.3, 0.3), Color(0.5, 0.5, 0.5), Color.WHITE], [0.0, 0.5, 1.0]))
	m.metallic_specular = 0.65
	_dreifach(m, 1.0 / feld)
	_cache[k] = m
	return m


# --- Werkstoffe der Kristallgrube (unterste Etage) ---------------------------------------------------

## Rauschwert, der sich über die Kachel (n Bildpunkte) nahtlos wiederholt: vier versetzte Proben, zum Rand hin überblendet.
static func _nahtlos(r: FastNoiseLite, x: float, y: float, n: float) -> float:
	var u := x / n
	var v := y / n
	return (r.get_noise_2d(x, y) * (1.0 - u) * (1.0 - v) + r.get_noise_2d(x - n, y) * u * (1.0 - v)
		+ r.get_noise_2d(x, y - n) * (1.0 - u) * v + r.get_noise_2d(x - n, y - n) * u * v)


## Zufallszahl 0..1 zu zwei ganzen Zahlen (für Ziegel und Steine, die einzeln abweichen).
static func _wuerfel(a: int, b: int) -> float:
	var h := (a * 374761393 + b * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h % 1000) / 999.0


## Bruchflächen für den Fels, einmal gerechnet: je Bildpunkt die Nummer der Scholle, ihr Abstand zum Rand und die
## Höhe auf ihrer gekippten Fläche. Die Schollen liegen flach (breiter als hoch) und wiederholen sich nahtlos.
static var _schollen := {}


static func _schollen_holen(n: int) -> Dictionary:
	if not _schollen.is_empty():
		return _schollen
	var gx := 7
	var gy := 12
	var punkte := PackedVector2Array()
	punkte.resize(gx * gy)
	for j in gy:
		for i in gx:
			punkte[j * gx + i] = Vector2((i + 0.15 + 0.7 * _wuerfel(i + 11, j + 3)) * n / gx, (j + 0.15 + 0.7 * _wuerfel(i + 5, j + 17)) * n / gy)
	var nummer := PackedInt32Array()
	var rand := PackedFloat32Array()
	var hoehe := PackedFloat32Array()
	nummer.resize(n * n)
	rand.resize(n * n)
	hoehe.resize(n * n)
	for y in n:
		var cj := int(y * gy / n)
		for x in n:
			var ci := int(x * gx / n)
			var d1 := 1e9
			var d2 := 1e9
			var wer := 0
			var weg := Vector2.ZERO
			for dj in [-1, 0, 1]:
				for di in [-1, 0, 1]:
					var i := posmod(ci + di, gx)
					var j := posmod(cj + dj, gy)
					var p := punkte[j * gx + i]
					var v := Vector2(x - p.x, y - p.y)
					# über den Rand der Kachel hinweg messen
					v.x -= roundf(v.x / n) * n
					v.y -= roundf(v.y / n) * n
					var d := v.x * v.x * 0.55 + v.y * v.y * 1.6          # flache Schollen: quer zählt weniger
					if d < d1:
						d2 = d1
						d1 = d
						wer = j * gx + i
						weg = v
					elif d < d2:
						d2 = d
			var k := y * n + x
			nummer[k] = wer
			rand[k] = sqrt(d2) - sqrt(d1)
			# jede Scholle ist eine eigene, leicht gekippte Fläche auf eigener Höhe
			var kipp := Vector2(_wuerfel(wer, 41) - 0.5, _wuerfel(wer, 43) - 0.5)
			hoehe[k] = clampf(0.35 + 0.5 * _wuerfel(wer, 47) + (weg.x * kipp.x + weg.y * kipp.y) * 0.022, 0.05, 1.0)
	_schollen = {"nummer": nummer, "rand": rand, "hoehe": hoehe}
	return _schollen


## Gewachsener Fels der Stollen und des Kraters: gebrochene Schollen mit eigenen Flächen, dunkle Klüfte dazwischen,
## einzelne helle Quarzbänke. feld = Meter je Kachel.
static func fels(grund := Color(0.25, 0.24, 0.23), feld := 3.2) -> StandardMaterial3D:
	var k := "fels%s%s" % [grund, feld]
	if _cache.has(k):
		return _cache[k]
	var n := 256
	var korn := rauschen(0.3, 2, 303)
	var wolke := rauschen(0.012, 3, 301)
	var hoehe := func(x: int, y: int) -> float:
		var sch := _schollen_holen(n)
		var i := y * n + x
		var offen := clampf((_nahtlos(wolke, x + 40.0, y, n) + 0.2) * 2.2, 0.0, 1.0)     # nicht jede Kluft ist offen
		var kluft := lerpf(1.0, clampf(float(sch.rand[i]) / 2.6, 0.0, 1.0), 0.25 + 0.75 * offen)
		return float(sch.hoehe[i]) * kluft + _nahtlos(korn, x, y, n) * 0.03
	var farbe := func(x: int, y: int, ton: Color) -> Color:
		var sch := _schollen_holen(n)
		var i := y * n + x
		var w := _wuerfel(int(sch.nummer[i]), 53)
		var c := ton.darkened(0.15 * w)
		# Schichtung: Bänke, die leicht wellig durch den Fels laufen
		var bank := sin((y + _nahtlos(wolke, x, y + 70.0, n) * 22.0) * TAU * 5.0 / n)
		c = c.darkened(0.07 * (bank + 1.0))
		if w > 0.9:
			c = c.lerp(Color(0.46, 0.44, 0.4), 0.3)               # Quarzbank
		elif w < 0.12:
			c = c.lerp(Color(0.2, 0.12, 0.08), 0.3)               # Eisenschwarte
		var offen := clampf((_nahtlos(wolke, x + 40.0, y, n) + 0.2) * 2.2, 0.0, 1.0)
		c = c.darkened(clampf(1.0 - float(sch.rand[i]) / 1.7, 0.0, 1.0) * (0.12 + 0.43 * offen))    # Kluft
		c = c.darkened((_nahtlos(wolke, x, y, n) + 1.0) * 0.12)
		return c.darkened((_nahtlos(korn, x + 9.0, y, n) + 1.0) * 0.07)
	var m := _relief("fels", n, grund, farbe, hoehe, 11.0)
	m.roughness = 0.93
	m.metallic_specular = 0.25
	_dreifach(m, 1.0 / feld)
	_cache[k] = m
	return m


## Ziegelmauerwerk im Läuferverband (Stein 25 × 12,5 cm). kalk: gekalkt, der Putz blättert und zeigt die roten Steine.
static func ziegel(grund := Color(0.42, 0.17, 0.11), kalk := false, feld := 1.0) -> StandardMaterial3D:
	var k := "ziegel%s%s%s" % [grund, kalk, feld]
	if _cache.has(k):
		return _cache[k]
	var n := 256
	var fleck := rauschen(0.02, 3, 311)
	var korn := rauschen(0.3, 2, 312)
	var lauf := rauschen(0.09, 2, 313)
	var fuge := func(x: int, y: int) -> bool:
		var reihe := int(y / 32)
		var xx := (x + (reihe % 2) * 32) % 64
		return y % 32 < 3 or xx < 3
	var stein := func(x: int, y: int) -> float:
		var reihe := int(y / 32)
		return _wuerfel(int((x + (reihe % 2) * 32) % n / 64), reihe)
	var hoehe := func(x: int, y: int) -> float:
		if fuge.call(x, y):
			return 0.0
		return 0.6 + stein.call(x, y) * 0.25 + _nahtlos(korn, x, y, n) * 0.08
	var rot := func(x: int, y: int, ton: Color) -> Color:
		if fuge.call(x, y):
			return ton.lerp(Color(0.34, 0.33, 0.31), 0.85)
		var s: float = stein.call(x, y)
		var c := ton.darkened(0.3 * s).lerp(ton.lightened(0.12), maxf(s - 0.7, 0.0) * 2.0)
		if s < 0.12:
			c = c.lerp(Color(0.1, 0.09, 0.09), 0.55)            # verbrannte Steine
		return c.darkened((_nahtlos(korn, x, y, n) + 1.0) * 0.06)
	var farbe := rot
	if kalk:
		farbe = func(x: int, y: int, ton: Color) -> Color:
			# dick gekalkt: Die Steine zeichnen sich nur noch ab, in den Fugen sitzt der Staub, dünne Stellen schimmern rötlich
			var s: float = stein.call(x, y)
			var c := ton.darkened(0.07 * s)
			if fuge.call(x, y):
				c = c.darkened(0.2)
			var blatt := (_nahtlos(fleck, x, y, n) + 1.0) * 0.5
			c = c.lerp(Color(0.5, 0.3, 0.22), clampf(blatt - 0.62, 0.0, 0.2) * 0.9)
			var fahne := (_nahtlos(lauf, x * 2.2, y * 0.1, n) + 1.0) * 0.5
			c = c.lerp(Color(0.2, 0.19, 0.16), clampf(fahne - 0.6, 0.0, 0.3) * 0.6)
			return c.darkened((_nahtlos(korn, x, y, n) + 1.0) * 0.03)
	var m := _relief("kalkziegel" if kalk else "ziegel", n, grund, farbe, hoehe, 5.0)
	m.roughness = 0.9
	_dreifach(m, 1.0 / feld)
	_cache[k] = m
	return m


## Pflaster aus Klinkern im Fischgrät (Boden der Schachthalle): abgelaufen, die Fugen voller Kohlenstaub.
static func pflaster(grund := Color(0.3, 0.2, 0.16), feld := 1.6) -> StandardMaterial3D:
	var k := "pflaster%s%s" % [grund, feld]
	if _cache.has(k):
		return _cache[k]
	var n := 256
	var korn := rauschen(0.25, 2, 321)
	var glanz := rauschen(0.015, 3, 322)
	# Fischgrät aus Steinen 2 × 1 (Raster 32): liefert Steinnummer und Abstand zur Fuge
	var stein := func(x: int, y: int) -> Vector3i:
		var gx := int(x / 32)
		var gy := int(y / 32)
		var lage := posmod(gx - gy, 4)
		var quer := lage < 2                      # Stein liegt längs x
		var ax := gx - (lage if quer else 0)
		var ay := gy - (0 if quer else lage - 2)
		var lx := x - ax * 32
		var ly := y - ay * 32
		var rand := mini(mini(lx, (64 if quer else 32) - 1 - lx), mini(ly, (32 if quer else 64) - 1 - ly))
		return Vector3i(posmod(ax, 8), posmod(ay, 8), rand)
	var hoehe := func(x: int, y: int) -> float:
		var s: Vector3i = stein.call(x, y)
		return clampf(s.z / 5.0, 0.0, 1.0) * (0.7 + _wuerfel(s.x, s.y) * 0.3)
	var farbe := func(x: int, y: int, ton: Color) -> Color:
		var s: Vector3i = stein.call(x, y)
		if s.z < 2:
			return ton.lerp(Color(0.05, 0.05, 0.05), 0.85)
		var w := _wuerfel(s.x + 3, s.y + 5)
		var c := ton.darkened(0.3 * w).lerp(ton.lightened(0.15), maxf(w - 0.75, 0.0) * 2.5)
		return c.darkened((_nahtlos(korn, x, y, n) + 1.0) * 0.07)
	var m := _relief("pflaster", n, grund, farbe, hoehe, 5.0)
	m.roughness = 0.62
	m.roughness_texture = textur(glanz, verlauf([Color(0.35, 0.35, 0.35), Color(0.7, 0.7, 0.7), Color.WHITE], [0.0, 0.5, 1.0]))
	m.metallic_specular = 0.6
	_dreifach(m, 1.0 / feld)
	_cache[k] = m
	return m


## Wellblech (Wände von Brecherhalle und Lokschuppen): senkrechte Wellen, Schraubenreihen, Rostfahnen von oben.
static func wellblech(grund := Color(0.3, 0.33, 0.32), feld := 2.0) -> StandardMaterial3D:
	var k := "wellblech%s%s" % [grund, feld]
	if _cache.has(k):
		return _cache[k]
	var n := 256
	var rost := rauschen(0.035, 3, 331)
	var lauf := rauschen(0.12, 2, 332)
	var hoehe := func(x: int, y: int) -> float:
		return 0.5 + 0.5 * sin(x * TAU / 32.0)
	var farbe := func(x: int, y: int, ton: Color) -> Color:
		var welle := 0.5 + 0.5 * sin(x * TAU / 32.0)
		var c := ton.darkened(0.3).lerp(ton.lightened(0.1), welle)
		if y % 128 < 2:
			return c.darkened(0.5)                              # Stoß der Tafeln
		if (y % 128 > 6 and y % 128 < 11) and x % 32 > 5 and x % 32 < 11:
			return c.lightened(0.25)                            # Schraubenköpfe auf dem Wellenberg
		var r := (_nahtlos(rost, x, y * 0.5, n) + 1.0) * 0.5
		var fahne := (_nahtlos(lauf, x * 2.0, y * 0.07, n) + 1.0) * 0.5
		var anteil := clampf((r - 0.55) * 3.0, 0.0, 1.0) * 0.75 + clampf(fahne - 0.62, 0.0, 0.3) * (1.0 - float(y % 128) / 128.0)
		return c.lerp(Color(0.3, 0.14, 0.07), clampf(anteil, 0.0, 0.85))
	var m := _relief("wellblech", n, grund, farbe, hoehe, 7.0)
	m.roughness = 0.6
	m.metallic = 0.55
	_dreifach(m, 1.0 / feld)
	_cache[k] = m
	return m


## Resonanzkristall: leuchtet von innen in seiner Farbe, kalte Glanzkanten. energie = Stärke des Leuchtens.
static func kristall(f: Color, energie := 2.4) -> StandardMaterial3D:
	var k := "kristall%s%s" % [f, energie]
	return _hole(k, func() -> Material:
		var m := StandardMaterial3D.new()
		m.albedo_color = f.darkened(0.55)
		m.roughness = 0.12
		m.metallic_specular = 0.9
		m.emission_enabled = true
		m.emission = f
		m.emission_energy_multiplier = energie
		m.rim_enabled = true
		m.rim = 0.7
		m.rim_tint = 0.4
		return m) as StandardMaterial3D


# --- Werkstoffe der Zeche (mittlere Etage) -----------------------------------------------------------

## Terrazzo (Lohnhalle): geschliffener Kunststein mit Splitt in drei Tönen, in Felder geteilt von Messingschienen.
## feld = Kantenlänge eines Felds in Metern. Poliert, aber an den Laufwegen stumpf.
static func terrazzo(grund: Color, feld := 1.6) -> StandardMaterial3D:
	var k := "terrazzo%s%s" % [grund, feld]
	if _cache.has(k):
		return _cache[k]
	var n := 256
	var splitt := rauschen(0.22, 1, 341)
	var grob := rauschen(0.09, 1, 342)
	var wolke := rauschen(0.012, 3, 343)
	var farbe := func(x: int, y: int, ton: Color) -> Color:
		if x < 3 or y < 3:
			return Color(0.62, 0.48, 0.24)                       # Messingschiene
		var c := ton.darkened(0.06).lerp(ton.lightened(0.05), (_nahtlos(wolke, x, y, n) + 1.0) * 0.5)
		var s := _nahtlos(splitt, x, y, n)
		var g := _nahtlos(grob, x, y, n)
		if g > 0.55:
			c = c.lerp(Color(0.86, 0.84, 0.78), 0.8)              # weißer Marmorsplitt
		elif g < -0.6:
			c = c.lerp(Color(0.1, 0.09, 0.09), 0.75)              # schwarzer Basalt
		elif s > 0.6:
			c = c.lerp(Color(0.5, 0.2, 0.12), 0.6)                # roter Ziegelsplitt
		elif s < -0.62:
			c = c.darkened(0.3)
		return c
	var hoehe := func(x: int, y: int) -> float:
		return 0.6 if x < 3 or y < 3 else 0.5
	var m := _relief("terrazzo", n, grund, farbe, hoehe, 2.0)
	m.roughness = 0.2
	m.roughness_texture = textur(rauschen(0.01, 3, 344), verlauf([Color(0.25, 0.25, 0.25), Color(0.45, 0.45, 0.45), Color(0.9, 0.9, 0.9)], [0.0, 0.55, 1.0]))
	m.metallic_specular = 0.75
	_dreifach(m, 1.0 / feld)
	_cache[k] = m
	return m


## Linoleum (Grubenwarte, Markscheiderei): Bahnen mit feiner Marmorierung (Jaspé), Stöße alle zwei Meter, schwarze
## Striemen von Stuhlrollen und Schuhsohlen.
static func linoleum(grund: Color, feld := 2.0) -> StandardMaterial3D:
	var k := "linoleum%s%s" % [grund, feld]
	if _cache.has(k):
		return _cache[k]
	var n := 256
	var adern := rauschen(0.05, 3, 351)
	var striemen := rauschen(0.2, 1, 352)
	var wolke := rauschen(0.015, 3, 353)
	var farbe := func(x: int, y: int, ton: Color) -> Color:
		if x < 2:
			return ton.darkened(0.45)                              # Stoß der Bahnen
		var jaspe := _nahtlos(adern, x * 0.25, y * 2.5, n)       # in Laufrichtung gezogene Maserung
		var c := ton.darkened(0.1).lerp(ton.lightened(0.1), (jaspe + 1.0) * 0.5)
		c = c.darkened(clampf((_nahtlos(wolke, x, y, n) + 0.2) * 0.3, 0.0, 0.2))
		if _nahtlos(striemen, x * 3.0, y * 0.4, n) > 0.68:
			c = c.lerp(Color(0.06, 0.06, 0.06), 0.45)
		return c
	var hoehe := func(x: int, y: int) -> float:
		return 0.2 if x < 2 else 0.5
	var m := _relief("linoleum", n, grund, farbe, hoehe, 2.5)
	m.roughness = 0.48
	m.metallic_specular = 0.55
	_dreifach(m, 1.0 / feld)
	_cache[k] = m
	return m


## Holzdielen (Fernmeldezentrale): lange Bretter mit Fugen, versetzten Stößen, Nagelköpfen und Maserung, in der Mitte
## abgelaufen. feld = Länge der Kachel in Metern (vier Bretter breit).
static func dielen(grund: Color, feld := 2.4) -> StandardMaterial3D:
	var k := "dielen%s%s" % [grund, feld]
	if _cache.has(k):
		return _cache[k]
	var n := 256
	var maser := rauschen(0.04, 3, 361)
	maser.domain_warp_enabled = true
	maser.domain_warp_amplitude = 18.0
	var brett := func(x: int, y: int) -> Vector3i:
		var reihe := int(x / 64)
		var versatz := [0, 96, 40, 160][reihe % 4] as int
		var yy := (y + versatz) % n
		return Vector3i(reihe, int(yy / 128), mini(mini(x % 64, 63 - x % 64), mini(yy % 128, 127 - yy % 128)))
	var farbe := func(x: int, y: int, ton: Color) -> Color:
		var b: Vector3i = brett.call(x, y)
		if b.z < 2:
			return ton.darkened(0.7)
		var w := _wuerfel(b.x, b.y + 11)
		var c := ton.darkened(0.25 * w).lerp(ton.lightened(0.1), maxf(w - 0.8, 0.0) * 3.0)
		var m := (_nahtlos(maser, x * 2.0, y * 0.3, n) + 1.0) * 0.5
		c = c.darkened(absf(sin(m * 18.0)) * 0.18)
		if b.z >= 3 and b.z < 6 and (x % 64 == 8 or x % 64 == 55):
			c = c.lerp(Color(0.08, 0.08, 0.08), 0.6)                  # Nagelköpfe am Stoß
		return c
	var hoehe := func(x: int, y: int) -> float:
		var b: Vector3i = brett.call(x, y)
		return clampf(b.z / 3.0, 0.0, 1.0) * (0.8 + _wuerfel(b.x, b.y) * 0.2)
	var m := _relief("dielen", n, grund, farbe, hoehe, 4.0)
	m.roughness = 0.7
	m.metallic_specular = 0.4
	_dreifach(m, 1.0 / feld)
	_cache[k] = m
	return m


## Putz (Wände der Verwaltung): rauer Kalkputz mit Flecken, feinen Rissen und Wasserfahnen von der Decke.
static func putz(grund: Color, feld := 3.0) -> StandardMaterial3D:
	var k := "putz%s%s" % [grund, feld]
	if _cache.has(k):
		return _cache[k]
	var n := 256
	var korn := rauschen(0.35, 2, 371)
	var fleck := rauschen(0.02, 3, 372)
	var riss := rauschen(0.03, 2, 373)
	var lauf := rauschen(0.1, 2, 374)
	var farbe := func(x: int, y: int, ton: Color) -> Color:
		var c := ton.darkened(clampf((_nahtlos(fleck, x, y, n) + 0.3) * 0.25, 0.0, 0.25))
		if absf(_nahtlos(riss, x, y, n)) < 0.012:
			c = c.darkened(0.45)
		var fahne := (_nahtlos(lauf, x * 2.0, y * 0.08, n) + 1.0) * 0.5
		c = c.lerp(Color(0.32, 0.27, 0.18), clampf(fahne - 0.64, 0.0, 0.3) * (1.0 - float(y) / n) * 1.6)
		return c.darkened((_nahtlos(korn, x, y, n) + 1.0) * 0.04)
	var hoehe := func(x: int, y: int) -> float:
		var h := 0.5 + _nahtlos(korn, x, y, n) * 0.15
		return h - (0.3 if absf(_nahtlos(riss, x, y, n)) < 0.012 else 0.0)
	var m := _relief("putz", n, grund, farbe, hoehe, 2.0)
	m.roughness = 0.92
	_dreifach(m, 1.0 / feld)
	_cache[k] = m
	return m


## Holztäfelung (Grubenwarte, Werksleitung): senkrechte Paneele mit Nut, Rahmenleisten, Maserung.
## feld = Breite von vier Paneelen in Metern.
static func taefelung(grund: Color, feld := 1.6) -> StandardMaterial3D:
	var k := "taefelung%s%s" % [grund, feld]
	if _cache.has(k):
		return _cache[k]
	var n := 256
	var maser := rauschen(0.05, 3, 381)
	maser.domain_warp_enabled = true
	maser.domain_warp_amplitude = 25.0
	var farbe := func(x: int, y: int, ton: Color) -> Color:
		var px := x % 64
		if px < 3:
			return ton.darkened(0.6)                                    # Nut
		var w := _wuerfel(int(x / 64), 3)
		var c := ton.darkened(0.15 * w)
		var m := (_nahtlos(maser, x * 0.4, y * 2.0, n) + 1.0) * 0.5
		c = c.darkened(absf(sin(m * 14.0)) * 0.2)
		if px < 8 or px > 59:
			c = c.lightened(0.06)                                       # Fase an der Kante
		return c
	var hoehe := func(x: int, y: int) -> float:
		var px := x % 64
		return 0.0 if px < 3 else (0.6 if px < 8 or px > 59 else 0.8)
	var m := _relief("taefelung", n, grund, farbe, hoehe, 4.0)
	m.roughness = 0.42
	m.metallic_specular = 0.5
	_dreifach(m, 1.0 / feld)
	_cache[k] = m
	return m


## Akustikdecke (Grubenwarte): gelochte Platten im Raster, dunkle Fugen, einzelne vergilbte Platten.
static func lochplatte(grund: Color, feld := 1.25) -> StandardMaterial3D:
	var k := "lochplatte%s%s" % [grund, feld]
	if _cache.has(k):
		return _cache[k]
	var n := 256
	var farbe := func(x: int, y: int, ton: Color) -> Color:
		if x % 128 < 3 or y % 128 < 3:
			return ton.darkened(0.55)
		var c := ton
		var w := _wuerfel(int(x / 128), int(y / 128))
		if w > 0.75:
			c = c.lerp(Color(0.5, 0.42, 0.26), 0.35)                  # Wasserfleck, vergilbt
		var lx := (x % 128 - 3) % 10
		var ly := (y % 128 - 3) % 10
		if lx > 3 and lx < 7 and ly > 3 and ly < 7:
			c = c.darkened(0.5)                                         # Loch
		return c
	var hoehe := func(x: int, y: int) -> float:
		if x % 128 < 3 or y % 128 < 3:
			return 0.1
		var lx := (x % 128 - 3) % 10
		var ly := (y % 128 - 3) % 10
		return 0.3 if lx > 3 and lx < 7 and ly > 3 and ly < 7 else 0.7
	var m := _relief("lochplatte", n, grund, farbe, hoehe, 3.0)
	m.roughness = 0.95
	_dreifach(m, 1.0 / feld)
	_cache[k] = m
	return m
