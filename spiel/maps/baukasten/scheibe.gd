class_name Scheibe
extends StaticBody3D
## Eine Glasscheibe zum Zerschießen: Fenster der Labore, Schalter der Lohnhalle, Glaswände der Warten. Liegt nur auf der
## Kollisionsebene der Trefferzonen (Schiessding.EBENE): Kugeln treffen sie, Füße nie. Darum steht jede Scheibe in
## einem Rahmen über einer Brüstung (oder vor einer Wand), der sie für Spieler und Zombies ersetzt.
##
## Arten: „klar“ und „milch“ (Milchglas) springen beim ersten Treffer, die Kugel fliegt weiter. „panzer“ (Panzerglas)
## hält TREFFER_PANZER Treffer aus, jeder lässt einen Sprung zurück, dann bricht es. Granaten (Scheibe.druck) zerlegen
## jede Scheibe im Umkreis. Was bleibt, ist ein Kranz aus Scherben im Rahmen und Splitter am Boden; das Klirren lockt
## Zombies (Tarnung.locken), verrät den Spieler aber nicht. Solange das Glas hält, sperrt es den Spieler (Ebene
## Spieler.EBENE_SPERRE, nicht im Navigationsnetz): Durch ein zerschossenes Fenster kann man klettern.

signal zersprungen(scheibe: Scheibe)

const GRUPPE := &"scheiben"
const LAERM := 14.0
const TREFFER_PANZER := 4
const DICKE := 0.014

var art := "klar"
var breite := 1.0
var hoehe := 1.0
var kaputt := false
var treffer := 0
var boden := NAN               ## Höhe des Bodens darunter (für die Splitter); NAN = keine Splitter am Boden
var _glas: MeshInstance3D
var _form: CollisionShape3D
var _sperre: CollisionShape3D
var _spruenge: Array[MeshInstance3D] = []
var _ebene := 1

static var _stoffe := {}
static var _sprungbild: ImageTexture


## Setzt eine Scheibe in die Welt: mitte der Glasfläche, Breite und Höhe in Metern, normale zeigt aus der Fläche
## (eine Seite reicht, Glas sieht von beiden gleich aus). ebene = Render-Ebene des Bereichs.
static func setzen(wurzel: Node3D, mitte: Vector3, breite_: float, hoehe_: float, normale: Vector3, art_ := "klar", ebene := 1,
		boden_y := NAN) -> Scheibe:
	var s := Scheibe.new()
	s.art = art_
	s.breite = breite_
	s.hoehe = hoehe_
	s.boden = boden_y
	s._ebene = ebene
	s._bauen()
	wurzel.add_child(s)
	s.global_position = mitte
	var n := Vector3(normale.x, 0.0, normale.z).normalized()
	s.global_basis = Basis(Vector3.UP.cross(n).normalized(), Vector3.UP, n)
	return s


## Stoff des Glases je Art: klar leicht grünlich, Milchglas hell und stumpf, Panzerglas dick und grün an den Kanten.
static func stoff(art_: String) -> StandardMaterial3D:
	if not _stoffe.has(art_):
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		match art_:
			"milch":
				m.albedo_color = Color(0.8, 0.84, 0.82, 0.72)
				m.roughness = 0.55
			"panzer":
				m.albedo_color = Color(0.52, 0.66, 0.6, 0.24)
				m.roughness = 0.06
				m.metallic_specular = 0.9
			_:
				m.albedo_color = Color(0.7, 0.82, 0.8, 0.16)
				m.roughness = 0.04
				m.metallic_specular = 0.85
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		_stoffe[art_] = m
	return _stoffe[art_]


func _bauen() -> void:
	add_to_group(GRUPPE)
	collision_layer = Schiessding.EBENE
	collision_mask = 0
	var netz := BoxMesh.new()
	netz.size = Vector3(breite, hoehe, DICKE * (3.0 if art == "panzer" else 1.0))
	netz.material = stoff(art)
	_glas = MeshInstance3D.new()
	_glas.mesh = netz
	_glas.layers = _ebene
	_glas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glas)
	var kiste := BoxShape3D.new()
	kiste.size = Vector3(breite, hoehe, 0.06)
	_form = CollisionShape3D.new()
	_form.shape = kiste
	add_child(_form)
	var sperre := StaticBody3D.new()
	sperre.collision_layer = Spieler.EBENE_SPERRE
	sperre.collision_mask = 0
	_sperre = CollisionShape3D.new()
	_sperre.shape = kiste
	sperre.add_child(_sperre)
	add_child(sperre)


## Von Schiessding.melden (Schüsse, Nahkampf, Bordgeschütz) aufgerufen.
func beschossen(punkt: Vector3, richtung: Vector3, _wucht := 30.0) -> void:
	if kaputt:
		return
	treffer += 1
	if art == "panzer" and treffer < TREFFER_PANZER:
		_sprung(punkt)
		Effekte.klang_bei(get_parent(), Kleinklang.knack(), punkt, -4.0, randf_range(1.4, 1.8))
		Effekte.splitter(get_parent(), punkt, -richtung, Color(0.7, 0.85, 0.8), 6, 1.6)
		return
	zerspringen(richtung)


## Lässt die Kugel durch (Schiessding.melden): Glas, das springt, hält nichts auf; Panzerglas schon, bis es bricht.
func laesst_durch() -> bool:
	return kaputt


func zerspringen(richtung := Vector3.ZERO) -> void:
	if kaputt:
		return
	kaputt = true
	_form.set_deferred(&"disabled", true)
	_sperre.set_deferred(&"disabled", true)
	_glas.visible = false
	for q in _spruenge:
		q.visible = false
	var welt := get_parent()
	var nach := richtung if richtung != Vector3.ZERO else global_basis.z
	var menge := clampi(int(breite * hoehe * 26.0), 10, 44)
	Effekte.splitter(welt, global_position, nach, Color(0.75, 0.88, 0.85) if art != "milch" else Color(0.88, 0.9, 0.88), menge, 3.2)
	Effekte.splitter(welt, global_position + Vector3(0, -hoehe * 0.3, 0), Vector3.DOWN, Color(0.7, 0.82, 0.8), menge / 2, 1.2)
	Effekte.klang_bei(welt, Kleinklang.scheibe(), global_position, -1.0, randf_range(0.9, 1.1))
	if is_inside_tree():
		Tarnung.locken(get_tree(), global_position, LAERM)
	_kranz()
	_scherben_am_boden(nach)
	zersprungen.emit(self)


## Granaten: jede Scheibe im Umkreis zerspringt.
static func druck(baum: SceneTree, ort: Vector3, radius: float) -> void:
	if baum == null:
		return
	for k in baum.get_nodes_in_group(GRUPPE):
		var s := k as Scheibe
		if s and not s.kaputt and s.global_position.distance_to(ort) <= radius + maxf(s.breite, s.hoehe) * 0.5:
			s.zerspringen((s.global_position - ort).normalized())


## Was im Rahmen stecken bleibt: ein Kranz aus spitzen Scherben entlang der Kanten.
func _kranz() -> void:
	var z := RandomNumberGenerator.new()
	z.seed = get_instance_id()
	var b := breite / 2.0
	var h := hoehe / 2.0
	var aussen: Array[Vector2] = []
	var schritte := maxi(6, int((breite + hoehe) * 6.0))
	for i in schritte:
		var u := float(i) / schritte * 4.0
		var p: Vector2
		if u < 1.0:
			p = Vector2(lerpf(-b, b, u), -h)
		elif u < 2.0:
			p = Vector2(b, lerpf(-h, h, u - 1.0))
		elif u < 3.0:
			p = Vector2(lerpf(b, -b, u - 2.0), h)
		else:
			p = Vector2(-b, lerpf(h, -h, u - 3.0))
		aussen.append(p)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in aussen.size():
		var a := aussen[i]
		var c := aussen[(i + 1) % aussen.size()]
		var spitze := (a + c) / 2.0
		spitze = spitze.move_toward(Vector2.ZERO, z.randf_range(0.03, minf(0.22, minf(b, h) * 0.8)))
		for p: Vector2 in [a, c, spitze]:
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(Vector3(p.x, p.y, 0.0))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = stoff(art)
	mi.layers = _ebene
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Splitter am Boden auf der Seite, wohin der Schuss ging: flache Glasstückchen in einem Zug (MultiMesh).
func _scherben_am_boden(richtung: Vector3) -> void:
	if is_nan(boden):
		return
	var z := RandomNumberGenerator.new()
	z.seed = get_instance_id() + 7
	var seite := signf(richtung.dot(global_basis.z))
	if seite == 0.0:
		seite = 1.0
	var netz := BoxMesh.new()
	netz.size = Vector3(1.0, 0.004, 1.0)
	netz.material = stoff("klar" if art != "milch" else "milch")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = netz
	var anzahl := clampi(int(breite * 14.0), 8, 30)
	mm.instance_count = anzahl
	var unten := boden - global_position.y + 0.003
	for i in anzahl:
		var masz := z.randf_range(0.03, 0.11)
		var ort := Vector3(z.randf_range(-breite / 2.0, breite / 2.0), unten, seite * z.randf_range(0.05, 1.1))
		var b := Basis(Vector3.UP, z.randf_range(0.0, TAU)).scaled(Vector3(masz, 1.0, masz * z.randf_range(0.4, 1.0)))
		mm.set_instance_transform(i, Transform3D(b, ort))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.layers = _ebene
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## Sprung im Panzerglas: ein Stern aus Rissen an der Trefferstelle (ein Bild für alle, ohne Schatten).
func _sprung(punkt: Vector3) -> void:
	var q := MeshInstance3D.new()
	var netz := QuadMesh.new()
	netz.size = Vector2(0.5, 0.5)
	q.mesh = netz
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = _sprungbild_holen()
	m.albedo_color = Color(0.9, 1.0, 0.96, 0.9)
	m.roughness = 0.2
	q.material_override = m
	q.layers = _ebene
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	var lokal := to_local(punkt)
	q.position = Vector3(clampf(lokal.x, -breite / 2.0 + 0.1, breite / 2.0 - 0.1), clampf(lokal.y, -hoehe / 2.0 + 0.1, hoehe / 2.0 - 0.1), DICKE * 1.6)
	q.rotation.z = randf() * TAU
	_spruenge.append(q)


static func _sprungbild_holen() -> ImageTexture:
	if _sprungbild:
		return _sprungbild
	var n := 128
	var bild := Image.create(n, n, false, Image.FORMAT_RGBA8)
	bild.fill(Color(1, 1, 1, 0))
	var z := RandomNumberGenerator.new()
	z.seed = 99
	var m := Vector2(n / 2.0, n / 2.0)
	for strahl in 11:
		var w := strahl * TAU / 11.0 + z.randf_range(-0.2, 0.2)
		var p := m
		var lang := z.randf_range(30.0, 62.0)
		var schritt := 0.0
		while schritt < lang:
			w += z.randf_range(-0.25, 0.25)
			p += Vector2(cos(w), sin(w))
			schritt += 1.0
			if p.x >= 0 and p.y >= 0 and p.x < n and p.y < n:
				bild.set_pixel(int(p.x), int(p.y), Color(1, 1, 1, 0.9 - 0.6 * schritt / lang))
	for ring: float in [8.0, 15.0]:
		for i in 90:
			var w := i * TAU / 90.0
			var p := m + Vector2(cos(w), sin(w)) * (ring + z.randf_range(-1.5, 1.5))
			if z.randf() < 0.7:
				bild.set_pixel(int(p.x), int(p.y), Color(1, 1, 1, 0.55))
	for y in range(-3, 4):
		for x in range(-3, 4):
			if x * x + y * y <= 9:
				bild.set_pixel(int(m.x) + x, int(m.y) + y, Color(0.85, 0.9, 0.88, 1.0))
	bild.generate_mipmaps()
	_sprungbild = ImageTexture.create_from_image(bild)
	return _sprungbild
