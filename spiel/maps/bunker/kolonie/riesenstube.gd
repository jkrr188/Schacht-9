class_name Riesenstube
extends Koloniebau
## Riesenstube (falscher Raum, Raumvorrat.TRAEUME, Bauplatz der Lichtspiele): Man ist geschrumpft. Eine Zechenstube in
## etwa 5,5-facher Größe: Vom Nordeingang schaut man unter dem Küchentisch hindurch auf das Fenster, und durch das
## Fenster schaut ein Auge zurück (Riesenauge). Mondlicht wirft lange Schatten von Tisch- und Stuhlbeinen, oben brennt
## die Petroleumlampe, im Herd glüht es. Kollision nur, wo etwas steht: Unter Tisch und Stühlen läuft man durch.

const TISCH := Vector3(10.5, 4.2, 9.9)      ## Mitte (x ab West, z ab Nord), y = Höhe der Platte; Maße 5,6 × 8,8 m
const BEINE := Vector2(2.38, 3.9)           ## Tischbeine von der Mitte aus
const VORBAU := 1.6                         ## so tief steht die Südwand im Raum: Dahinter steckt das Gesicht
const FENSTER := Vector3(10.5, 0.95, 0.0)   ## Mitte der Unterkante der Öffnung (7,0 × 4,4 m)
const OEFFNUNG := Vector2(7.0, 4.4)
const AUGE_HOCH := 2.8
const AUGE_MASS := 1.45                     ## Vergrößerung des Gesichts: Das Auge füllt das mittlere Feld
const MOND := Color(0.5, 0.68, 1.0)
const LAMPE := Color(1.0, 0.76, 0.46)
const OFENROT := Color(1.0, 0.38, 0.1)
const BILDER := "res://assets/kolonie/"

static var _werk := {}


static func _hole(name: String, macher: Callable) -> Material:
	if not _werk.has(name):
		_werk[name] = macher.call()
	return _werk[name]


static func _bild(datei: String, meter: float, normal := "", rau := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(BILDER + datei)
	if normal != "":
		m.normal_enabled = true
		m.normal_texture = load(BILDER + normal)
		m.normal_scale = 1.0
	m.roughness = rau
	m.metallic_specular = 0.45
	Stoffe._dreifach(m, 1.0 / meter)
	return m


## Tapete mit Ranken, eine Bahn gut zwei Meter breit
static func tapete() -> Material:
	return _hole("tapete", func() -> Material: return _bild("tapete.png", 4.4, "", 0.9))


## Dielen, jede 0,9 m breit, längs auf das Fenster zu
static func dielen() -> Material:
	return _hole("dielen", func() -> Material: return _bild("dielen_riese.png", 3.6, "dielen_riese_normal.png", 0.46))


static func leiste() -> Material:
	return Stoffe.farbe(Color(0.3, 0.185, 0.12), 0.42)


## Holz der Möbel: Eckfarben des Modells, die Maserung so grob, wie sie für einen Riesen sein muss
static func moebelholz() -> Material:
	return _hole("moebelholz", func() -> Material:
		var m := StandardMaterial3D.new()
		var r := Stoffe.rauschen(0.012, 2, 77)
		r.domain_warp_enabled = true
		r.domain_warp_amplitude = 60.0
		r.domain_warp_frequency = 0.01
		var ton := Color(0.93, 0.9, 0.87)
		m.albedo_texture = Stoffe.textur(r, Stoffe.verlauf([ton.darkened(0.35), ton, ton.darkened(0.2), ton.lightened(0.08), ton.darkened(0.3), ton],
			[0.0, 0.2, 0.4, 0.55, 0.75, 1.0]))
		m.roughness = 0.42
		m.vertex_color_use_as_albedo = true
		Stoffe._dreifach(m, 0.7)
		m.uv1_scale = Vector3(0.2, 0.06, 0.2)
		return m)


## Kariertes Leinen der Tischdecke
static func karo() -> Material:
	return _hole("karo", func() -> Material:
		var n := 64
		var bild := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var a := (1.0 if x < 32 else 0.0) + (1.0 if y < 32 else 0.0)
				var c := Color(0.6, 0.56, 0.48).lerp(Color(0.34, 0.035, 0.035), a * 0.5)
				bild.set_pixel(x, y, c.darkened(0.06 * ((x + y) % 2)))
		bild.generate_mipmaps()
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(bild)
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.95
		Stoffe._dreifach(m, 1.0 / 0.62)
		return m)


static func samt() -> Material:
	return _hole("samt", func() -> Material:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.36, 0.05, 0.055)
		m.roughness = 0.95
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.rim_enabled = true
		m.rim = 0.5
		m.rim_tint = 0.8
		return m)


## Haut des Riesen am Fenster
static func haut() -> Material:
	return _hole("haut", func() -> Material:
		var m := ShaderMaterial.new()
		m.shader = preload("res://maps/bunker/kolonie/riesenhaut.gdshader")
		m.set_shader_parameter("form", load(BILDER + "haut_form.png"))
		return m)


## Wandgestaltung wie Bunker._stil, dazu boden (Material des Bodens).
static func stil() -> Dictionary:
	return {"wand": tapete(), "sockel": leiste(), "hoehe": 1.3, "streifen": true, "band": Color(0.13, 0.07, 0.045),
		"decke": Stoffe.farbe(Color(0.045, 0.038, 0.032), 0.95), "boden": dielen()}


func alles() -> void:
	_in("lichtspiele")
	_fensterwand()
	_moebel()
	_kleinkram()
	_licht()


## Südwand mit dem Fenster: steht VORBAU weit im Raum, in der Tiefe dahinter liegt das Gesicht mit dem Auge.
func _fensterwand() -> void:
	var breit := _r.size.x
	var hoch: float = _raum.hoehe
	var vorn := -VORBAU
	var links := FENSTER.x - OEFFNUNG.x / 2.0
	var rechts := FENSTER.x + OEFFNUNG.x / 2.0
	var oben := FENSTER.y + OEFFNUNG.y
	for t: Array in [[0.0, links, 0.0, hoch], [rechts, breit, 0.0, hoch], [links, rechts, 0.0, FENSTER.y], [links, rechts, oben, hoch]]:
		bau.block(_ort((t[0] + t[1]) / 2.0, (t[2] + t[3]) / 2.0, vorn + 0.15), Vector3(t[1] - t[0], t[3] - t[2], 0.3), tapete(), false)
	bau.kollision(Transform3D(Basis.IDENTITY, _ort(breit / 2.0, hoch / 2.0, vorn / 2.0)), Vector3(breit, hoch, VORBAU))
	for t: Array in [[0.0, links, 1.3], [rechts, breit, 1.3], [links, rechts, FENSTER.y - 0.1]]:
		var mitte: float = (t[0] + t[1]) / 2.0
		bau.block(_ort(mitte, t[2] / 2.0, vorn - 0.03), Vector3(t[1] - t[0], t[2], 0.06), leiste(), false, 0.0, false)
		bau.block(_ort(mitte, t[2] + 0.03, vorn - 0.04), Vector3(t[1] - t[0], 0.06, 0.09), leiste(), false, 0.0, false)
	_req("riesenfenster", _ort(FENSTER.x, FENSTER.y, vorn + 0.02), 180.0, {}, false)
	for s: float in [-1.0, 1.0]:
		# die Raffung zeigt zur Wand, die Mitte des Fensters bleibt frei
		_req("riesenvorhang", _ort(FENSTER.x + s * 3.6, oben + 0.42, vorn - 0.92), 180.0, {"vorhang": samt()}, false, Vector3(s, 1.0, 1.0))
	_rohr(_ort(FENSTER.x - 5.3, oben + 0.45, vorn - 0.92), _ort(FENSTER.x + 5.3, oben + 0.45, vorn - 0.92), 0.07, Stoffe.metall(Color(0.5, 0.37, 0.16), 0.35, 0.9))
	var auge := Riesenauge.new()
	auge.name = "Riesenauge"
	auge.position = _ort(FENSTER.x, AUGE_HOCH, -0.001) + Vector3(0, 0, 1.05)
	auge.scale = Vector3.ONE * AUGE_MASS
	auge.rotation.y = PI
	bau.wurzel.add_child(auge)
	auge.bauen(bunker, haut(), bau.ebene)
	bunker.anker["riesenauge"] = auge


func _moebel() -> void:
	# Tisch mit Decke: fest sind nur die vier Beine
	var fuss := _ort(TISCH.x, 0, TISCH.z)
	_req("riesentisch", fuss, 0.0, {"holz": moebelholz()}, false)
	_req("riesentischtuch", fuss, 0.0, {"tuch": karo()}, false)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_klotz(fuss + Vector3(x * BEINE.x, 0, z * BEINE.y), Vector3(0.46, 3.3, 0.46))
	# Stühle: einer an den Tisch gerückt, einer weggeschoben
	for s: Array in [[5.7, 11.7, 90.0], [15.9, 9.3, -112.0]]:
		var ort := _ort(s[0], 0, s[1])
		_req("riesenstuhl", ort, s[2], {"holz": moebelholz()}, false)
		for x: float in [-0.95, 0.95]:
			_klotz(_bei(ort, s[2], Vector3(x, 0, 0.92)), Vector3(0.34, 2.2, 0.34), s[2])
			_klotz(_bei(ort, s[2], Vector3(x, 0, -1.05)), Vector3(0.34, 2.2, 0.34), s[2])
	_req("riesenherd", _wand("o", 4.7), -90.0, {}, true, Vector3.ONE, AABB(Vector3(-2.4, 0, 0), Vector3(4.8, 4.0, 3.25)))
	# Deckenbalken quer durch den Raum
	var balken := Stoffe.holz(Color(0.1, 0.06, 0.04), 0.6, 0.3)
	for z: float in [3.2, 9.9, 16.6, 22.0]:
		bau.block(_ort(_r.size.x / 2.0, float(_raum.hoehe) - 0.2, z), Vector3(_r.size.x, 0.4, 0.7), balken, false)


func _kleinkram() -> void:
	# ein Paar Grubenstiefel an der Westwand, der Henkelmann am Boden neben dem Tisch
	for s: Array in [[1.75, 14.0, 78.0], [1.95, 15.6, 100.0]]:
		_req("riesenstiefel", _ort(s[0], 0, s[1]), s[2], {}, true, Vector3.ONE, AABB(Vector3(-0.43, 0, -0.75), Vector3(0.86, 2.4, 1.95)))
	_req("riesenkanne", _ort(15.8, 0, 18.6), 25.0, {}, true, Vector3.ONE, AABB(Vector3(-0.62, 0, -0.62), Vector3(1.24, 2.2, 1.24)))
	_req("mauseloch", _wand("w", 19.6), 90.0, {}, false)


## Alles ohne Netz: Petroleum, Glut und Mond brauchen keinen Strom.
func _licht() -> void:
	# die Petroleumlampe steht auf dem Tisch, nah an der Kante zum Fenster
	var fuss := _ort(TISCH.x + 1.5, TISCH.y, TISCH.z + 3.3)
	_req("riesenleuchte", fuss, 0.0, {"leucht-schirm": leucht("riesenschirm", Color(1.0, 0.7, 0.36), 1.6)}, false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lampe := _schein(fuss + Vector3(0.0, 1.15, 0.0), LAMPE, 4.5, 17.0)
	licht._schatten(lampe, true)
	lampe.shadow_bias = 0.12
	lampe.shadow_normal_bias = 4.0
	# Mond von draußen: Die Beine von Tisch und Stühlen werfen lange Schatten nach Norden
	var mond := _strahler(_ort(FENSTER.x - 0.5, 5.1, -VORBAU - 0.7), _ort(FENSTER.x + 0.3, 0.0, 14.0), 9.0, 41.0, MOND, false, true)
	mond.spot_range = 26.0
	mond.shadow_bias = 0.08
	mond.shadow_normal_bias = 3.0
	_schein(_ort(FENSTER.x + 1.6, 1.3, -VORBAU - 2.2), Color(1.0, 0.84, 0.68), 4.0, 7.5)
	_schein(_ort(-4.6, 2.2, 5.2), OFENROT, 3.6, 8.0)
	# Abglanz der Lampe von Decke und Wänden, damit die Stube nicht absäuft
	_schein(_ort(TISCH.x, 3.0, 2.6), LAMPE, 1.8, 12.0)
	_schein(_ort(4.6, 3.6, 16.0), LAMPE, 3.2, 13.0)
	_schein(_ort(17.4, 3.6, 14.5), LAMPE, 3.2, 13.0)
