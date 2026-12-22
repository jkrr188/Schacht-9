class_name Kernbild
extends RefCounted
## Bild der geworfenen Dinge (Granate): die Handgranate, der Resonanzkern (ein gefasster Kristall voll Plasma) und der Moment seiner Zündung.
## Der Kristall platzt aus der Fassung, dann schlägt jede Resonanz auf ihre Weise zu: Singularität reißt den Raum zusammen, Überspannung
## entlädt sich in Wände und Boden, Echo lässt die Asche am Boden tanzen, Kristallsaat bricht aus dem Beton, Seelenfaden peitscht mit nassen
## Fäden, Zeitriss hält die eigenen Splitter in der Luft an. Was danach kommt (Sogloch, Zeitfeld, Bögen), macht Wirkung.
## Sichtkontrolle: foto_effekte.gd was=kern.

static var _druse: ArrayMesh
static var _eiform: ArrayMesh


# --- Geschosse ------------------------------------------------------------------------------------------------------

## Handgranate: gekerbter Gusskörper mit abgegriffenen Kanten, Zünderkopf, Bügel und Ring.
static func handgranate() -> Node3D:
	if _eiform == null:
		_eiform = _gusskoerper()
	var wurzel := Node3D.new()
	var dunkel := Werkstoffe.stoff("stahl", Color(0.10, 0.10, 0.10), 24.0)
	var messing := Werkstoffe.stoff("stahl", Color(0.55, 0.45, 0.25), 24.0, 0.4, 0.8)
	_teil(wurzel, _eiform, Vector3(0, -0.012, 0), Werkstoffe.stoff("stahl", Color(0.19, 0.21, 0.155), 24.0))
	var hals := CylinderMesh.new()
	hals.top_radius = 0.013
	hals.bottom_radius = 0.016
	hals.height = 0.024
	hals.radial_segments = 12
	hals.rings = 1
	_teil(wurzel, hals, Vector3(0, 0.046, 0), messing)
	var kopf := BoxMesh.new()
	kopf.size = Vector3(0.03, 0.014, 0.018)
	_teil(wurzel, kopf, Vector3(0.004, 0.062, 0), dunkel)
	# Der Bügel liegt am Körper an und biegt sich unten ab
	for glied in [[Vector3(0.0265, 0.054, 0), 0.75, 0.022], [Vector3(0.038, 0.026, 0), 0.22, 0.04], [Vector3(0.0425, -0.008, 0), -0.06, 0.034]]:
		var blech := BoxMesh.new()
		blech.size = Vector3(0.0022, glied[2], 0.014)
		_teil(wurzel, blech, glied[0], dunkel).rotation.z = glied[1]
	var ring := TorusMesh.new()
	ring.inner_radius = 0.0095
	ring.outer_radius = 0.012
	ring.rings = 20
	ring.ring_segments = 6
	var r := _teil(wurzel, ring, Vector3(-0.024, 0.056, 0.004), messing)
	r.rotation = Vector3(PI / 2.0, 0.35, 0.0)
	return wurzel


static func _teil(wurzel: Node3D, netz: Mesh, ort: Vector3, stoff: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = netz
	m.material_override = stoff
	m.position = ort
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wurzel.add_child(m)
	return m


## Eiform mit Kerben: acht Reihen Segmente um den Umfang, fünf in der Höhe.
static func _gusskoerper() -> ArrayMesh:
	const RUND := 32
	const HOCH := 21
	var orte := []
	for y in HOCH:
		var t := float(y) / (HOCH - 1)
		var reihe := []
		var bauch := sin(PI * (0.06 + 0.88 * t)) ** 0.55
		var kerbe_h := 1.0 if y % 4 == 0 else 0.0
		for i in RUND:
			var a := TAU * i / RUND
			var kerbe := maxf(kerbe_h, 1.0 if i % 4 == 0 else 0.0) if t > 0.05 and t < 0.95 else 0.0
			var r := 0.036 * bauch * (1.0 - 0.12 * kerbe)
			reihe.append(Vector3(cos(a) * r, (t - 0.5) * 0.094, sin(a) * r))
		orte.append(reihe)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in HOCH - 1:
		for i in RUND:
			var j := (i + 1) % RUND
			for p: Array in [[y, i], [y, j], [y + 1, i], [y, j], [y + 1, j], [y + 1, i]]:
				st.set_uv(Vector2(p[1] / float(RUND) * 0.22, p[0] / float(HOCH) * 0.1))
				st.add_vertex(orte[p[0]][p[1]])
	st.generate_normals()
	st.generate_tangents()
	return st.commit()


## Resonanzkern: Kristall voll Plasma in seiner Fassung, mit kleinem Licht.
static func kern(farbe: Color) -> Node3D:
	var wurzel := Node3D.new()
	var plasma := Effektwerk.glas(farbe, {"kraft": 0.85, "dichte": 34.0})
	var netz := Requisit.teil("resonanzkern", {"leucht-kern": plasma, "glas-kristall": plasma})
	if netz:
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wurzel.add_child(netz)
	var licht := OmniLight3D.new()
	licht.light_color = farbe
	licht.light_energy = 0.7
	licht.omni_range = 2.2
	licht.shadow_enabled = false
	wurzel.add_child(licht)
	return wurzel


# --- Zündung --------------------------------------------------------------------------------------------------------

## Die Zündung bei mitte (über dem Boden bei grund). weit = Umkreis des Schlags, stufe = Grad 1 bis 10.
static func zuenden(welt: Node, grund: Vector3, mitte: Vector3, art: String, stufe: int, farbe: Color, weit: float) -> void:
	if not Effektwerk.steht(welt):
		return
	var k := 0.75 + 0.18 * Resonanz.pracht(stufe)
	var boden := Knall.boden(welt, mitte, 2.4)
	if absf(boden.y - grund.y) > 1.5:
		boden = grund
	Effekte.lichtblitz(welt, mitte, farbe, 8.0, 5.0, 0.32)
	Knall.stern(welt, mitte, 1.5 * k, farbe)
	# Kristall und Fassung zerspringen
	Effektwerk.scherben(welt, mitte, {"farbe": farbe, "menge": int(10 * k), "breit": 0.06, "formen": ["scherbe_%d" % (1 + randi() % 4)], "glut": 0.45, "tempo": Vector2(2.5, 7.0)})
	match art:
		"singularitaet":
			_sog(welt, mitte, boden, farbe, k)
		"ueberspannung":
			_entladung(welt, mitte, boden, farbe, k)
		"echo":
			nachhall(welt, mitte, boden, farbe, k, weit, true)
		"kristallsaat":
			_kristallbruch(welt, boden, farbe, k)
		"seelenfaden":
			_peitschen(welt, mitte, boden, farbe, k)
		"zeitriss":
			_stillstand(welt, mitte, boden, farbe, k)
		_:
			_schock(welt, mitte, boden, farbe, k)


## Alles stürzt nach innen: Luft, Staub vom Boden, schwarzes Glas.
static func _sog(welt: Node, mitte: Vector3, boden: Vector3, farbe: Color, k: float) -> void:
	Effektwerk.druckkugel(welt, mitte, Vector2(3.4 * k, 0.05), {"farbe": farbe, "brechung": 0.12, "kraft": 0.5, "dauer": 0.3, "ease": Tween.EASE_IN})
	Effektwerk.rauch(welt, boden + Vector3(0, 0.3, 0), {"menge": 9, "ring": Vector2(1.6, 2.8) * k, "dauer": 0.7, "tempo": Vector2(0.2, 0.6), "schwer": 0.0, "zieh": -13.0, "wirbel": 7.0,
		"gross": Vector2(0.45, 0.8), "farbe": Color(0.2, 0.18, 0.2), "deckung": 0.6, "bremse": 0.0, "groesse": Effektwerk.kurve([Vector2(0, 1.0), Vector2(1, 0.15)])})
	Knall.brocken(welt, mitte, "schwarz", 0.0, {"menge": 14, "breit": 0.16, "radius": 1.6 * k, "schale": true, "tempo": Vector2(0.0, 0.4), "schwer": 0.0, "zieh": -9.0, "wirbel": 6.0, "dauer": 0.65})
	Effektwerk.schleier(welt, mitte, {"farbe": farbe, "menge": 5, "dauer": 0.8, "gross": Vector2(0.9, 1.5) * k, "tempo": Vector2(0.0, 0.2), "schwer": 0.0, "kraft": 1.6,
		"groesse": Effektwerk.kurve([Vector2(0, 1.2), Vector2(1, 0.1)]), "dreh": 220.0})
	Effektwerk.brandfleck(welt, boden, Vector3.UP, "brand_sog", {"breit": 3.0 * k, "kraft": 5.0})


## Entlädt sich in alles, was in der Nähe fest ist.
static func _entladung(welt: Node, mitte: Vector3, boden: Vector3, farbe: Color, k: float) -> void:
	var orte := Knall.waende(welt, mitte, 5.0, 6)
	var hell := farbe.lerp(Color.WHITE, 0.35)
	for i in 5:
		var ziel: Vector3
		if i < 3:   # in den Boden rundum
			var w := TAU * (i + randf()) / 3.0
			ziel = boden + Vector3(cos(w), 0, sin(w)) * randf_range(1.2, 2.6) * k
		elif orte.size() > i - 3:
			ziel = mitte + orte[(i - 3) * 2 % orte.size()] + Vector3(0, randf_range(-0.2, 1.6), 0)
		else:
			ziel = mitte + Vector3(randf_range(-1.0, 1.0), 2.2, randf_range(-1.0, 1.0))
		Effektwerk.blitz(welt, mitte, ziel, {"farbe": hell, "breite": 0.10 * k, "kraft": 11.0, "dauer": randf_range(0.2, 0.42), "zucken": 2})
	Effektwerk.funken(welt, mitte, {"farbe": farbe, "menge": 30, "tempo": Vector2(3.0, 9.0), "laenge": 0.22, "dicke": 0.014, "dauer": 0.7})
	Effektwerk.brandfleck(welt, boden, Vector3.UP, "brand_blitz", {"breit": 3.8 * k, "kraft": 6.0, "kuehlen": 1.4})
	Effektwerk.rauch(welt, boden + Vector3(0, 0.2, 0), {"menge": 5, "dauer": 1.7, "radius": 0.8 * k, "gross": Vector2(0.5, 0.9), "farbe": Color(0.2, 0.22, 0.25), "deckung": 0.4, "von": 0.2})


## Der Schlag hallt: Die Luft staucht sich, Asche und Staub springen in Ringen vom Boden. erster: der Schlag selbst, danach nur noch Echos.
static func nachhall(welt: Node, mitte: Vector3, boden: Vector3, farbe: Color, k: float, weit: float, erster: bool) -> void:
	Effektwerk.druckkugel(welt, mitte, Vector2(0.2, weit * 0.75), {"farbe": farbe, "brechung": 0.08, "kraft": 0.35, "dauer": 0.42})
	Effektwerk.welle(welt, boden + Vector3(0, 0.08, 0), Vector3.UP, Vector2(0.3, weit * 0.85), {"farbe": farbe, "dauer": 0.55, "dicke": 0.12, "kraft": 1.1, "schweif": 1.4})
	# Klangfigur: Die Asche hüpft dort am höchsten, wo die Welle steht
	var ringe := [0.24, 0.5] if erster else [0.4]
	for r: float in ringe:
		Effektwerk.flocken(welt, boden + Vector3(0, 0.05, 0), {"menge": 15, "ring": Vector2(r * 0.9, r * 1.1) * weit, "dauer": 1.3, "richtung": Vector3.UP, "streu": 12.0, "tempo": Vector2(1.6, 3.4),
			"schwer": 5.2, "bremse": 0.6, "breit": 0.075, "farbe": Color(0.32, 0.34, 0.36), "glut": 0.9, "glutfarbe": farbe, "trudeln": 7.0})
	Effektwerk.rauch(welt, boden + Vector3(0, 0.1, 0), {"menge": 7 if erster else 5, "ring": Vector2(0.3, 0.55) * weit, "dauer": 1.2, "richtung": Vector3.UP, "streu": 20.0, "tempo": Vector2(0.4, 1.1), "schwer": 0.5,
		"gross": Vector2(0.45, 0.8) * k, "farbe": Color(0.36, 0.37, 0.38), "deckung": 0.4, "von": 0.15, "weich": 0.5})


## Kristalle brechen strahlenförmig aus dem Boden, stehen kurz und zerspringen.
static func _kristallbruch(welt: Node, boden: Vector3, farbe: Color, k: float) -> void:
	if _druse == null:
		_druse = _drusennetz()
	var s := Effektwerk.eigener_stoff(Effektwerk.KRISTALL, Effektwerk.kristallstoff(farbe, {"glut": 0.3, "stoss": 0.35, "puls": 0.5, "dunkel": 0.16}))
	var m := Effektwerk._netzknoten(_druse)
	m.material_override = s
	welt.add_child(m)
	m.global_position = boden - Vector3(0, 0.04, 0)
	m.rotation.y = randf() * TAU
	var g := Vector3(1.0, 0.85, 1.0) * k
	m.scale = Vector3(g.x * 0.5, 0.02, g.z * 0.5)
	var t := m.create_tween()
	t.tween_property(m, "scale", g, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	t.parallel().tween_property(s, "shader_parameter/stoss", 0.0, 0.5)
	t.tween_interval(1.1)
	t.tween_callback(Kernbild._kristalle_springen.bind(m.get_instance_id(), farbe, k))
	Knall.staubring(welt, boden, 2.6 * k, {"menge": 8, "farbe": Color(0.33, 0.35, 0.31)})
	Knall.brocken(welt, boden + Vector3(0, 0.15, 0), "beton", 0.0, {"menge": 14, "breit": 0.12, "radius": 1.2 * k, "tempo": Vector2(2.0, 5.0), "streu": 45.0})
	Effektwerk.brandfleck(welt, boden, Vector3.UP, "brand_riss", {"breit": 5.2 * k, "kraft": 4.0, "kuehlen": 1.6, "bleibt": 5.0}).modulate = Color(farbe.r, farbe.g, farbe.b)


static func _kristalle_springen(kennung: int, farbe: Color, k: float) -> void:
	var m := instance_from_id(kennung) as MeshInstance3D
	if m == null or not m.is_inside_tree():
		return
	Effektwerk.scherben(m.get_parent(), m.global_position + Vector3(0, 0.45, 0), {"farbe": farbe, "menge": 34, "breit": 0.15, "radius": 1.3 * k, "tempo": Vector2(0.8, 3.6), "glut": 0.35, "dauer": 1.1})
	Effektwerk.rauch(m.get_parent(), m.global_position + Vector3(0, 0.3, 0), {"menge": 4, "dauer": 1.0, "radius": 0.8 * k, "gross": Vector2(0.5, 0.8), "farbe": Color(0.4, 0.47, 0.42), "deckung": 0.25, "von": 0.3})
	m.queue_free()


## Stern aus Kristallen, innen steil und hoch, außen flach und klein (Netze aus netze.glb, die Eckfarbe bleibt).
static func _drusennetz() -> ArrayMesh:
	var z := RandomNumberGenerator.new()
	z.seed = 9
	var st := SurfaceTool.new()
	for i in 26:
		var weg := sqrt((i + 0.6) / 26.0)
		var a := i * 2.399 + z.randf_range(-0.25, 0.25)
		var hin := Vector3(cos(a), 0, sin(a))
		var neigung := hin.cross(Vector3.UP).normalized()
		var hoch := lerpf(1.25, 0.35, weg) * z.randf_range(0.65, 1.25)
		var b := Basis(neigung, -lerpf(0.12, 0.95, weg) * z.randf_range(0.7, 1.2)) * Basis(Vector3.UP, z.randf() * TAU)
		b = b.scaled_local(Vector3(0.62, 1.0, 0.62) * hoch)
		st.append_from(Effektwerk.netz("kristall_%d" % (1 + i % 3)), 0, Transform3D(b, hin * (0.15 + 1.75 * weg)))
	return st.commit()


## Nasse Fäden peitschen aus dem Kern, Blutdunst, Seelen steigen auf.
static func _peitschen(welt: Node, mitte: Vector3, boden: Vector3, farbe: Color, k: float) -> void:
	var bahnen := []
	var breiten := []
	for i in 9:
		var a := TAU * (i + randf_range(-0.3, 0.3)) / 9.0
		var hin := Vector3(cos(a), randf_range(-0.1, 0.9), sin(a)).normalized()
		var quer := hin.cross(Vector3.UP).normalized() * randf_range(-1.0, 1.0)
		var lang := randf_range(1.5, 3.0) * k
		var punkte: Array[Vector3] = []
		for j in 13:
			var t := j / 12.0
			punkte.append(mitte + hin * lang * t + quer * sin(t * PI * 1.6) * 0.45 * k * t + Vector3(0, sin(t * PI) * 0.35 - t * t * 0.9, 0))
		bahnen.append(punkte)
		breiten.append(Vector2(1.0, 0.25))
	Effektwerk.strahlen(welt, bahnen, breiten, {"farbe": farbe, "kernfarbe": Color(1.0, 0.32, 0.26), "breite": 0.05 * k, "kern": 0.2, "kraft": 3.2, "hof": 0.5, "unruhe": 0.8, "dauer": 0.75, "flug": 0.22, "stueck": 1.4})
	Effektwerk.rauch(welt, mitte, {"menge": 6, "dauer": 1.6, "radius": 0.4, "tempo": Vector2(0.8, 2.6), "bremse": 2.4, "gross": Vector2(0.6, 1.1) * k, "farbe": Color(0.2, 0.012, 0.018), "deckung": 0.6, "gegenlicht": 2.2})
	Effektwerk.schleier(welt, mitte, {"farbe": farbe.lerp(Color(1.0, 0.75, 0.7), 0.25), "menge": 6, "dauer": 1.7, "radius": 0.7 * k, "tempo": Vector2(0.4, 1.3), "schwer": -1.3, "gross": Vector2(0.6, 1.0) * k, "kraft": 0.9})
	Effektwerk.funken(welt, mitte, {"farbe": Color(0.5, 0.01, 0.015), "menge": 24, "tempo": Vector2(2.0, 6.0), "laenge": 0.12, "dicke": 0.012, "schwer": 10.0, "dauer": 0.8})
	Knall.staubring(welt, boden, 2.0 * k, {"menge": 5, "farbe": Color(0.24, 0.14, 0.13)})


## Das Uhrwerk zerspringt, und seine Teile bleiben mitten im Flug stehen.
static func _stillstand(welt: Node, mitte: Vector3, boden: Vector3, farbe: Color, k: float) -> void:
	for i in 2:
		Knall.brocken(welt, mitte, "gold", 0.35 if i == 0 else 0.0, {"menge": 7, "breit": 0.26 if i == 0 else 0.15, "formen": ["zahnrad_%d" % (i + 1)], "tempo": Vector2(4.0, 9.5) * k, "streu": 180.0,
			"schwer": 0.15, "bremse": 17.0, "dauer": 1.9, "trudeln": 1.6, "ungleich": 0.1})
	Effektwerk.flocken(welt, mitte, {"menge": 28, "tempo": Vector2(3.0, 9.0) * k, "bremse": 13.0, "schwer": 0.12, "dauer": 2.0, "breit": 0.06, "farbe": Color(0.95, 0.66, 0.24), "metall": 1.0, "rauheit": 0.28, "trudeln": 2.0})
	Effektwerk.druckkugel(welt, mitte, Vector2(0.2, 3.0 * k), {"farbe": farbe, "brechung": 0.08, "kraft": 0.6, "dauer": 0.5})
	Effektwerk.funken(welt, mitte, {"farbe": farbe, "menge": 30, "tempo": Vector2(6.0, 14.0), "bremse": 30.0, "schwer": 0.3, "laenge": 0.24, "dicke": 0.014, "dauer": 0.9})
	Effektwerk.brandfleck(welt, boden, Vector3.UP, "brand_uhr", {"breit": 3.6 * k, "kraft": 5.0})


## Schockkern ohne Resonanz: harter, kalter Schlag.
static func _schock(welt: Node, mitte: Vector3, boden: Vector3, farbe: Color, k: float) -> void:
	Effektwerk.druckkugel(welt, mitte, Vector2(0.3, 3.4 * k), {"farbe": farbe, "brechung": 0.1, "kraft": 0.5, "dauer": 0.28})
	for i in 3:
		var w := TAU * (i + randf()) / 3.0
		Effektwerk.blitz(welt, mitte, boden + Vector3(cos(w), 0, sin(w)) * randf_range(1.0, 1.9), {"farbe": farbe, "breite": 0.07, "dauer": 0.25})
	Effektwerk.funken(welt, mitte, {"farbe": farbe, "menge": 26, "tempo": Vector2(3.0, 9.0), "laenge": 0.2})
	Knall.staubring(welt, boden, 3.0 * k)
