class_name Stoffe
extends RefCounted
## Materialien des Bunkers, einmal je Kombination gebaut und zwischengespeichert.
##
## Alles Gebaute trägt fotografierte Oberflächen (assets/werkstoffe/, aufbereitet mit blender/werkstoffe.py aus Poly
## Haven, CC0) über den Shader werkstoff.gdshader: Farbe, Relief, Verdeckung, Rauheit und Höhe, dazu Dreck, Laufspuren,
## nasse Stellen und Pfützen in Weltmetern. Die Farbe des Raums bleibt Sache des Codes: Jede Funktion nimmt den Grundton,
## und das Bild wird darauf getönt (SCAN nennt die mittlere Farbe jedes Bilds).
## metall und farbe (Blöcke) und alle Requisiten laufen über abnutzung.gdshader: Farbe aus Code oder Eckfarben, darauf
## Rost, Kratzer, Staub. Selbstleuchtendes, Glas und Kristall sind StandardMaterial3D.

const WERKSTOFF := preload("res://maps/baukasten/werkstoff.gdshader")
const ABNUTZUNG := preload("res://maps/baukasten/abnutzung.gdshader")
const ORDNER := "res://assets/werkstoffe/"

## Fotografierte Werkstoffe: mittlere Farbe (linear, python3 blender/werkstoffe.py --mittel) und Kantenlänge des Bilds
## in Metern.
const SCAN := {
	"anstrich": [Vector3(0.077, 0.153, 0.085), 2.0],
	"beton": [Vector3(0.253, 0.232, 0.191), 3.0],
	"betonboden": [Vector3(0.066, 0.046, 0.028), 4.5],
	"dielen": [Vector3(0.088, 0.069, 0.050), 2.0],
	"fels": [Vector3(0.231, 0.145, 0.083), 2.7],
	"fliesen": [Vector3(0.503, 0.488, 0.423), 1.0],
	"hallenboden": [Vector3(0.079, 0.059, 0.037), 5.0],
	"holz": [Vector3(0.089, 0.029, 0.008), 0.55],
	"kalkziegel": [Vector3(0.409, 0.341, 0.189), 1.8],
	"klinker": [Vector3(0.067, 0.041, 0.031), 1.9],
	"kopfstein": [Vector3(0.200, 0.169, 0.113), 2.4],
	"lack": [Vector3(0.051, 0.074, 0.034), 1.0],
	"leder": [Vector3(0.221, 0.078, 0.011), 0.5],
	"linoleum": [Vector3(0.215, 0.207, 0.177), 2.0],
	"paneel": [Vector3(0.090, 0.067, 0.048), 2.0],
	"parkett": [Vector3(0.087, 0.033, 0.004), 2.0],
	"pflaster": [Vector3(0.214, 0.155, 0.088), 1.2],
	"putz": [Vector3(0.301, 0.232, 0.175), 1.85],
	"putz_glatt": [Vector3(0.261, 0.190, 0.075), 2.0],
	"riffel": [Vector3(0.049, 0.034, 0.012), 0.5],
	"rost": [Vector3(0.106, 0.072, 0.054), 2.0],
	"schach": [Vector3(0.204, 0.170, 0.155), 3.0],
	"schalbeton": [Vector3(0.108, 0.083, 0.061), 2.0],
	"stahl": [Vector3(0.187, 0.158, 0.093), 2.0],
	"stoff": [Vector3(0.136, 0.131, 0.129), 0.27],
	"taefelung": [Vector3(0.103, 0.030, 0.004), 1.0],
	"terrazzo": [Vector3(0.272, 0.233, 0.175), 1.6],
	"wellblech": [Vector3(0.125, 0.185, 0.076), 3.0],
	"ziegel": [Vector3(0.237, 0.127, 0.063), 1.5],
	"lochplatte": [Vector3(0.476, 0.430, 0.332), 1.25],
}

## Bodenhöhe für den Dreck am Wandfuß der Stoffe, die gerade entstehen (NAN = Boden der Etage). Bunker setzt sie um einen
## Raum herum, dessen Boden dazwischen liegt oder der höher ist als eine Etage (boden_von), und nimmt sie wieder weg.
static var boden := NAN

static var _cache := {}
static var _bilder := {}     ## Pfad → Texture2D


static func _hole(schluessel: String, macher: Callable) -> Material:
	if not _cache.has(schluessel):
		_cache[schluessel] = macher.call()
	return _cache[schluessel]


static func bild(name: String) -> Texture2D:
	if not _bilder.has(name):
		_bilder[name] = load(ORDNER + name + ".webp")
	return _bilder[name]


static func _linear(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


static func _hell(v: Vector3) -> float:
	return v.dot(Vector3(0.2126, 0.7152, 0.0722))


## Bodenhöhe eines Raums, wenn der Shader sie nicht selbst aus der Etage weiß (sonst NAN).
static func boden_von(raum: Dictionary) -> float:
	var y: float = raum.y
	var etage := BunkerPlan.ETAGE_HOEHE
	return NAN if is_zero_approx(fposmod(y, etage)) and float(raum.hoehe) <= etage else y


## Fotografierter Werkstoff im Grundton. treu: 1 = genau die Farbe des Grundtons, 0 = nur seine Helligkeit, die Farbe
## bleibt die des Fotos. meter: Kantenlänge der Kachel (0 = wie fotografiert). werte: weitere Uniforms des Shaders.
static func scan(name: String, grund: Color, treu := 0.75, werte := {}, meter := 0.0) -> ShaderMaterial:
	var fuss := boden
	return _hole("scan|%s|%s|%s|%s|%s|%s" % [name, grund, treu, werte, meter, fuss], func() -> Material:
		var m := ShaderMaterial.new()
		m.shader = WERKSTOFF
		var mittel: Vector3 = SCAN[name][0]
		var ziel := _linear(grund)
		var nur_hell := Vector3.ONE * (_hell(ziel) / _hell(mittel))
		m.set_shader_parameter("toenung", nur_hell.lerp(ziel / mittel, treu))
		var farben := bild(name + "_farbe")
		m.set_shader_parameter("farbe_bild", farben)
		m.set_shader_parameter("normal_bild", bild(name + "_normal"))
		m.set_shader_parameter("arh_bild", bild(name + "_arh"))
		if float(werte.get("tiefe", 0.0)) > 0.0:
			m.set_shader_parameter("hoehe_bild", bild(name + "_arh"))
		m.set_shader_parameter("schmutz_bild", bild("schmutz"))
		# Querformat (Täfelung) deckt in der Höhe weniger Meter ab, sonst wäre es gestreckt
		var quer := float(farben.get_width()) / farben.get_height()
		m.set_shader_parameter("kachel", Vector2(1.0, quer) / (meter if meter > 0.0 else float(SCAN[name][1])))
		if not is_nan(fuss):
			m.set_shader_parameter("boden_y", fuss)
		for k: String in werte:
			m.set_shader_parameter(k, werte[k])
		if float(werte.get("metall", 0.0)) >= 0.5:
			m.set_meta("metall", true)
		return m) as ShaderMaterial


## Abgenutzter Stoff in einer Farbe (Blöcke und Requisiten). art: lack, stahl, holz, stoff, leder, glatt, matt.
## Requisiten (welt = false) rechnen in Modellmetern und nehmen die Eckfarben dazu.
static func abgenutzt(art: String, f: Color, rauheit := 0.6, metallisch := 0.0, rost := 0.0, welt := true) -> ShaderMaterial:
	return _hole("ab|%s|%s|%.2f|%.2f|%.2f|%s" % [art, f, rauheit, metallisch, rost, welt], func() -> Material:
		var w: Dictionary = ABNUTZEN[art]
		var name: String = w.bild
		var m := ShaderMaterial.new()
		m.shader = ABNUTZUNG
		m.set_shader_parameter("grund", f)
		m.set_shader_parameter("rauheit", rauheit)
		m.set_shader_parameter("metall", metallisch)
		m.set_shader_parameter("rost", rost)
		m.set_shader_parameter("welt", welt)
		m.set_shader_parameter("farbe_bild", bild(name + "_farbe"))
		m.set_shader_parameter("normal_bild", bild(name + "_normal"))
		m.set_shader_parameter("arh_bild", bild(name + "_arh"))
		m.set_shader_parameter("schmutz_bild", bild("schmutz"))
		m.set_shader_parameter("mittel", SCAN[name][0])
		if rost > 0.0:
			m.set_shader_parameter("rost_bild", bild("rost_farbe"))
		for k: String in w:
			if k != "bild":
				m.set_shader_parameter(k, w[k])
		if metallisch >= 0.5:
			m.set_meta("metall", true)
		return m) as ShaderMaterial


## Arten für abgenutzt: feines Relief und Zeichnung aus welchem Werkstoff, wie stark, wie viel Kratzer, Staub, Dreck.
const ABNUTZEN := {
	"lack": {"bild": "lack", "muster": 0.35, "kachel": 1.0, "relief": 0.9, "kratzer": 0.55, "staub": 0.4, "schmutz": 0.5},
	"stahl": {"bild": "stahl", "muster": 0.35, "kachel": 0.8, "relief": 0.8, "kratzer": 0.6, "staub": 0.35, "schmutz": 0.45},
	"edel": {"bild": "lack", "muster": 0.12, "kachel": 1.3, "relief": 0.4, "kratzer": 0.35, "staub": 0.2, "schmutz": 0.25},
	"holz": {"bild": "holz", "muster": 0.8, "kachel": 1.3, "relief": 0.9, "kratzer": 0.4, "staub": 0.3, "schmutz": 0.4},
	"kiste": {"bild": "dielen", "muster": 0.85, "kachel": 0.9, "relief": 0.9, "kratzer": 0.3, "staub": 0.4, "schmutz": 0.6},
	"stoff": {"bild": "stoff", "muster": 0.8, "kachel": 2.6, "relief": 1.3, "kratzer": 0.0, "staub": 0.55, "schmutz": 0.7},
	"leder": {"bild": "leder", "muster": 0.6, "kachel": 1.6, "relief": 1.0, "kratzer": 0.25, "staub": 0.25, "schmutz": 0.3},
	"glatt": {"bild": "lack", "muster": 0.15, "kachel": 1.4, "relief": 0.35, "kratzer": 0.35, "staub": 0.35, "schmutz": 0.4},
	"matt": {"bild": "putz_glatt", "muster": 0.3, "kachel": 0.8, "relief": 0.6, "kratzer": 0.15, "staub": 0.35, "schmutz": 0.5},
}


## Zählt der Stoff als Metall (Klang der Schritte, Einschläge)?
static func ist_metall(m: Material) -> bool:
	return m != null and (m.has_meta("metall") or (m is BaseMaterial3D and (m as BaseMaterial3D).metallic >= 0.5))


# --- Mauern, Putz, Beton ------------------------------------------------------------------------------------------

static func beton(grund: Color, rauheit := 0.85, _uv := 0.35) -> ShaderMaterial:
	return scan("beton", grund, 0.8, {"rau_faktor": rauheit / 0.85, "schmutz": 0.55, "feuchte": 0.25, "relief": 1.2})


## Beton mit Pfützen: In den Tiefen steht Wasser, ringsum ist er dunkel und feucht.
static func nasser_boden(grund := Color(0.3, 0.3, 0.29)) -> ShaderMaterial:
	return scan("betonboden", grund, 0.7, {"feuchte": 0.85, "schmutz": 0.45, "relief": 1.3}, 3.6)


## Gegossener Beton mit Schalungsstößen, Ankerlöchern und Rostfahnen.
static func schalbeton(grund: Color, _feld := 2.6) -> ShaderMaterial:
	return scan("schalbeton", grund, 0.65, {"schmutz": 0.5, "feuchte": 0.45, "relief": 1.2, "verlauf": 0.7}, 2.6)


## Ziegelmauerwerk mit Resten von Putz. Dunkle Töne sind glatter Klinker. kalk: gekalkt, die Farbe blättert ab.
static func ziegel(grund := Color(0.42, 0.17, 0.11), kalk := false, _feld := 1.0) -> ShaderMaterial:
	if kalk:
		return scan("kalkziegel", grund, 0.85, {"schmutz": 0.75, "feuchte": 0.35, "relief": 1.3})
	if _hell(_linear(grund)) < 0.035:
		return scan("klinker", grund.lightened(0.04), 0.6, {"schmutz": 0.6, "feuchte": 0.5, "relief": 1.2, "tiefe": 0.02})
	return scan("ziegel", grund.lightened(0.05), 0.55, {"schmutz": 0.6, "feuchte": 0.4, "relief": 1.1, "tiefe": 0.03}, 2.2)


## Putz: Kalkputz, der in Platten vom Mauerwerk fällt. glatt: durchgehender, fleckiger Putz (Decken, gute Stuben).
static func putz(grund: Color, _feld := 3.0, glatt := false) -> ShaderMaterial:
	if glatt:
		return scan("putz_glatt", grund, 0.9, {"schmutz": 0.6, "feuchte": 0.35, "relief": 1.1, "verlauf": 0.7})
	return scan("putz", grund, 0.55, {"schmutz": 0.6, "feuchte": 0.4, "relief": 1.2, "tiefe": 0.02, "verlauf": 0.6}, 3.2)


## Tapete der guten Stuben (Chefetage, Kino, Spielsaal): glatt, mit Wasserrändern, sonst gepflegt.
static func tapete(grund: Color) -> ShaderMaterial:
	return scan("putz_glatt", grund, 1.0, {"schmutz": 0.4, "feuchte": 0.2, "relief": 0.8, "verlauf": 0.5}, 2.4)


## Teppichboden: grobes Gewebe, vertreten und fleckig.
static func teppich(grund: Color) -> ShaderMaterial:
	return scan("stoff", grund, 1.0, {"schmutz": 0.55, "relief": 1.4, "rau_plus": 0.3, "glanz": 0.2, "verlauf": 0.9}, 0.45)


## Gestrichene Wand: Ölfarbe auf Putz, gerissen und in Placken abgeblättert.
static func anstrich(grund: Color) -> ShaderMaterial:
	return scan("anstrich", grund, 0.75, {"schmutz": 0.6, "feuchte": 0.4, "relief": 1.2, "verlauf": 0.6}, 3.0)


## Gewachsener Fels der Stollen, des Kraters und der Hallen der Kolonie. feld = Meter je Kachel.
static func fels(grund := Color(0.25, 0.24, 0.23), feld := 3.2) -> ShaderMaterial:
	return scan("fels", grund, 0.6, {"schmutz": 0.45, "feuchte": 0.7, "relief": 1.5, "tiefe": 0.06, "verlauf": 0.9, "rau_faktor": 0.95, "krumm": true}, feld * 1.1)


# --- Böden --------------------------------------------------------------------------------------------------------

## Pflaster. feld unter 1,2 = Kopfstein aus Basalt (Kolonie), sonst Klinker (Schachthalle).
static func pflaster(grund := Color(0.3, 0.2, 0.16), feld := 1.6) -> ShaderMaterial:
	if feld < 1.2:
		return scan("kopfstein", grund, 0.6, {"schmutz": 0.4, "feuchte": 0.9, "relief": 1.4, "tiefe": 0.045, "rau_faktor": 0.85}, 2.0)
	return scan("pflaster", grund, 0.6, {"schmutz": 0.45, "feuchte": 0.65, "relief": 1.3, "tiefe": 0.02})


## Versiegelter Hallenboden: Anstrich, der bis auf den Beton durchgelaufen ist.
static func hallenboden(grund: Color, _feld := 4.0) -> ShaderMaterial:
	return scan("hallenboden", grund, 0.7, {"schmutz": 0.4, "feuchte": 0.55, "relief": 1.2, "rau_faktor": 0.75}, 4.0)


## Fliesen mit Fugen und Schmutz. groesse = Kante einer Fliese in Metern.
static func fliesen(hell: Color, groesse := 0.5, nass := false) -> ShaderMaterial:
	return scan("fliesen", hell, 0.9, {"schmutz": 0.6, "feuchte": 0.75 if nass else 0.3, "glanz": 0.6, "verlauf": 0.45,
		"schmutz_farbe": Color(0.2, 0.15, 0.09)}, groesse * 4.0)


## Steinboden im Schachbrett. groesse = Kante eines Felds in Metern.
static func schachbrett(hell: Color, dunkel_: Color, groesse := 1.0) -> ShaderMaterial:
	return scan("schach", hell.lerp(dunkel_, 0.45), 0.7, {"schmutz": 0.5, "feuchte": 0.45, "rau_faktor": 0.55, "glanz": 0.65, "relief": 1.2}, groesse * 4.0)


## Terrazzo: geschliffener Kunststein mit Splitt, in Felder geteilt von Messingschienen. feld = Kante eines Felds.
static func terrazzo(grund: Color, feld := 1.6) -> ShaderMaterial:
	return scan("terrazzo", grund, 0.6, {"schmutz": 0.5, "feuchte": 0.4, "glanz": 0.65}, feld)


static func linoleum(grund: Color, feld := 2.0) -> ShaderMaterial:
	return scan("linoleum", grund, 0.9, {"schmutz": 0.6, "feuchte": 0.35, "relief": 1.2}, feld)


# --- Holz -----------------------------------------------------------------------------------------------------------

## Dunkles Holz mit Maserung (Balken, Parkett, Möbel der Chefetage).
static func holz(grund: Color, rauheit := 0.5, uv := 0.7) -> ShaderMaterial:
	if uv > 1.0:
		return scan("parkett", grund, 0.7, {"schmutz": 0.35, "rau_faktor": 0.8, "relief": 1.2, "glanz": 0.5})
	return scan("taefelung", grund, 0.75, {"schmutz": 0.35, "relief": 1.1, "rau_faktor": clampf(rauheit / 0.55, 0.5, 1.6), "glanz": 0.5}, 1.3)


## Holzdielen: alte Bretter mit offenen Fugen, abgelaufen.
static func dielen(grund: Color, _feld := 2.4) -> ShaderMaterial:
	return scan("dielen", grund, 0.75, {"schmutz": 0.5, "feuchte": 0.3, "relief": 1.4, "tiefe": 0.012, "rau_faktor": 0.85}, 2.2)


## Holztäfelung: schmale senkrechte Bretter, Lack abgegriffen.
static func taefelung(grund: Color, _feld := 1.6) -> ShaderMaterial:
	return scan("taefelung", grund, 0.75, {"schmutz": 0.5, "relief": 1.3, "rau_faktor": 0.85, "glanz": 0.5}, 1.1)


# --- Blech und Metall ----------------------------------------------------------------------------------------------

## Stahlpaneel: geschweißte Blechtafeln, Lack und Grund durchgescheuert. feld = Kantenlänge einer Tafel in Metern.
static func paneel(grund: Color, feld := 1.2, rauheit := 0.5, metallisch := 0.55) -> ShaderMaterial:
	return scan("paneel", grund, 0.75, {"schmutz": 0.55, "feuchte": 0.35, "relief": 1.5, "metall": metallisch * 0.8, "metall_bild": true,
		"rau_faktor": rauheit / 0.6, "verlauf": 0.6}, feld * 2.6)


## Riffelblech für Bühnen, Stege und Schwellen.
static func riffelblech(grund: Color) -> ShaderMaterial:
	return scan("riffel", grund, 0.75, {"schmutz": 0.5, "feuchte": 0.45, "relief": 1.4, "metall": 0.75, "metall_bild": true, "rau_faktor": 0.7}, 0.6)


## Trapezblech (Wände von Brecherhalle und Lokschuppen) mit Rostfahnen.
static func wellblech(grund := Color(0.3, 0.33, 0.32), _feld := 2.0) -> ShaderMaterial:
	return scan("wellblech", grund, 0.7, {"schmutz": 0.75, "feuchte": 0.4, "relief": 1.4, "metall": 0.5, "metall_bild": true, "rau_plus": 0.05})


## Akustikplatten mit Löchern und Wasserflecken. feld = Kante der Kachel (2 × 2 Platten).
static func lochplatte(grund: Color, feld := 1.25) -> ShaderMaterial:
	return scan("lochplatte", grund, 0.9, {"schmutz": 0.5, "feuchte": 0.4, "relief": 1.0, "verlauf": 0.6}, feld)


## Lackierte Fläche oder Kunststoff in einer Farbe (Blöcke). Raues gilt als Wandfarbe, Glattes als Lack.
## welt = false für alles, was sich bewegt (Hände, Förderkorb, Tore): Sonst rutschen Rost und Kratzer darüber.
static func farbe(f: Color, rauheit := 0.75, welt := true) -> ShaderMaterial:
	return abgenutzt("matt" if rauheit > 0.7 else "glatt", f, rauheit, 0.0, 0.0, welt)


## Blankes oder rostiges Metall; welt wie bei farbe().
static func metall(f: Color, rauheit := 0.45, metallisch := 0.9, welt := true) -> ShaderMaterial:
	return abgenutzt("stahl", f, rauheit, metallisch * 0.92, 0.35 if rauheit >= 0.5 else 0.12, welt)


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
		mit_adern(m)
		m.rim_enabled = true
		m.rim = 0.7
		m.rim_tint = 0.4
		return m) as StandardMaterial3D


## Bruchflächen und Adern im Innern eines leuchtenden Stoffs, sonst sieht ein Kristall aus wie ein Leuchtkasten.
static func mit_adern(m: StandardMaterial3D, dichte := 1.1) -> StandardMaterial3D:
	m.emission_texture = bild("kristall")
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * dichte
	return m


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
