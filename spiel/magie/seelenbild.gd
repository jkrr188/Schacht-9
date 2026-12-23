class_name Seelenbild
extends RefCounted
## Bausteine des Seelenfadens: die Seele als Umriss aus Rauchfäden (gestalt), schreiende Gesichter (gesicht, schrei), Fäden, die sie
## nachziehen (schweif), und nasse Sehnen zwischen zwei Orten (sehne). Bilder: blender/effekte_seele.py. Netze liegen im Vorrat,
## bewegt wird alles in den Shadern (magie/seele*.gdshader, sehne.gdshader), je Effekt ein Tween.

const GESTALT := preload("res://magie/seele.gdshader")
const GESICHT := preload("res://magie/seelengesicht.gdshader")
const SCHWEIF := preload("res://magie/seelenschweif.gdshader")
const SEHNE := preload("res://magie/sehne.gdshader")
const WELLE := preload("res://magie/schreiwelle.gdshader")
const FAHL := preload("res://magie/fahl.gdshader")
const SCHWEIF_ORTE := 8

static var _netze := {}


static func _knoten(mesh: Mesh, stoff: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = stoff
	m.layers = Effektwerk.EBENE
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return m


## Die Seele am Ort ihrer Brust, noch im Körper (Uniform austritt 0). Der Aufrufer bewegt sie: austritt, sog + ziel, leben.
static func gestalt(welt: Node, ort: Vector3, groesse: float, farbe: Color) -> MeshInstance3D:
	if not _netze.has("gestalt"):
		var q := QuadMesh.new()
		q.size = Vector2(1.2, 2.4)
		q.subdivide_width = 5
		q.subdivide_depth = 27
		_netze["gestalt"] = q
	var s := Effektwerk.eigener_stoff(GESTALT, {"bild": Effektwerk.bild("seele_gestalt"), "rauschen": Effektwerk.bild("rauschen"), "farbe": farbe,
		"nummer": float(randi() % 2), "spiegel": 1.0 if randf() < 0.5 else -1.0, "austritt": 0.0, "sog": 0.0, "ziel": ort + Vector3.UP, "leben": 1.0,
		"kraft": 1.0, "bogen": randf_range(0.2, 0.5), "zufall": randf()})
	var m := _knoten(_netze["gestalt"], s)
	m.custom_aabb = AABB(Vector3.ONE * -12.0, Vector3.ONE * 24.0)   # der Shader zieht sie bis zum Spieler
	welt.add_child(m)
	m.global_position = ort
	m.scale = Vector3.ONE * groesse
	return m


## Ein Gesicht aus Rauch mit glühendem Herzen, breit in Metern (zeigt zum Betrachter).
static func gesicht(breit: float, farbe: Color, werte := {}) -> MeshInstance3D:
	var d := {"bild": Effektwerk.bild("seele_gesicht"), "rauschen": Effektwerk.bild("rauschen"), "farbe": farbe, "zufall": randf(), "leben": 1.0, "kraft": 1.0}
	d.merge(werte, true)
	var m := _knoten(_gesichtsnetz(), Effektwerk.eigener_stoff(GESICHT, d))
	m.scale = Vector3.ONE * breit
	return m


static func _gesichtsnetz() -> QuadMesh:
	if not _netze.has("gesicht"):
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		_netze["gesicht"] = q
	return _netze["gesicht"]


## Fäden, die etwas hinter sich herzieht; die Orte kommen aus schweif_orte (Uniform weg, Welt, neuester zuerst).
static func schweif(faeden: int, breite: float, weite: float, farbe: Color) -> MeshInstance3D:
	var k := "schweif%d|%.3f" % [faeden, breite]
	if not _netze.has(k):
		_netze[k] = _schweifnetz(faeden, breite)
	var m := _knoten(_netze[k], Effektwerk.eigener_stoff(SCHWEIF, {"rauschen": Effektwerk.bild("rauschen"), "farbe": farbe, "kraft": 1.0, "weite": weite}))
	m.custom_aabb = AABB(Vector3.ONE * -3.0, Vector3.ONE * 6.0)
	return m


static func _schweifnetz(faeden: int, breite: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var z := RandomNumberGenerator.new()
	z.seed = faeden
	for f in faeden:
		var eigen := z.randf()
		var b := breite * z.randf_range(0.4, 1.3)
		for i in 22:
			for seite in 2:
				v.append(Vector3.ZERO)
				uv.append(Vector2(i / 21.0, seite))
				uv2.append(Vector2(eigen, b))
			if i > 0:
				var e := v.size() - 2
				ix.append_array([e - 2, e - 1, e, e, e - 1, e + 1])
	return _netz_aus(v, PackedVector3Array(), uv, uv2, ix)


static func _netz_aus(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array, ix: PackedInt32Array) -> ArrayMesh:
	var daten := []
	daten.resize(Mesh.ARRAY_MAX)
	daten[Mesh.ARRAY_VERTEX] = v
	if not n.is_empty():
		daten[Mesh.ARRAY_NORMAL] = n
	daten[Mesh.ARRAY_TEX_UV] = uv
	daten[Mesh.ARRAY_TEX_UV2] = uv2
	daten[Mesh.ARRAY_INDEX] = ix
	var netz := ArrayMesh.new()
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, daten)
	return netz


## Nasse Sehnen von a nach b (Welt): schießen heraus, ein Puls läuft hindurch, dann reißen sie bei a ab und ziehen sich nach b zurück.
## w: straenge, dicke und weite (Meter), bogen, spannen / halten / reissen (Sekunden), zurueck (der Puls läuft von b nach a), kraft,
## folgt (Node3D: b bleibt an ihm, Versatz wie beim Start), pulse.
static func sehne(welt: Node, a: Vector3, b: Vector3, farbe: Color, w := {}) -> MeshInstance3D:
	if not Effektwerk.steht(welt) or a.distance_squared_to(b) < 0.04:
		return null
	var straenge := clampi(int(w.get("straenge", 3)), 1, 9)
	var k := "sehne%d" % straenge
	if not _netze.has(k):
		_netze[k] = _sehnennetz(straenge)
	var s := Effektwerk.eigener_stoff(SEHNE, {"rauschen": Effektwerk.bild("rauschen"), "farbe": farbe, "von": a, "nach": b, "dicke": float(w.get("dicke", 0.012)),
		"weite": float(w.get("weite", 0.10)), "bogen": float(w.get("bogen", 0.3)), "kraft": float(w.get("kraft", 1.0)), "zittern": float(w.get("zittern", 1.0)),
		"spann": 0.0, "los": 0.0, "puls": -1.0, "zufall": randf()})
	var m := _knoten(_netze[k], s)
	m.top_level = true
	m.layers = Zombie.EBENE_ZOMBIE
	m.custom_aabb = AABB(a, Vector3.ZERO).expand(b).grow(1.5)
	welt.add_child(m)
	m.global_transform = Transform3D.IDENTITY
	var spannen := float(w.get("spannen", 0.09))
	var halten := float(w.get("halten", 0.35))
	var reissen := float(w.get("reissen", 0.28))
	var t := m.create_tween()
	t.tween_property(s, "shader_parameter/spann", 1.0, spannen).from(0.0).set_ease(Tween.EASE_IN)
	var pulse := int(w.get("pulse", 1))
	for i in pulse:
		var von := 1.15 if w.get("zurueck", false) else -0.15
		t.tween_property(s, "shader_parameter/puls", 1.0 - von, halten / pulse).from(von)
	t.tween_property(s, "shader_parameter/los", 1.0, reissen).from(0.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(m.queue_free)
	var folgt: Node3D = w.get("folgt", null)
	if folgt != null:
		var f := m.create_tween()
		f.tween_method(_folgen.bind(s, weakref(folgt), b - folgt.global_position), 0.0, 1.0, spannen + halten + reissen)
	return m


static func _folgen(_x: float, s: ShaderMaterial, wem: WeakRef, versatz: Vector3) -> void:
	var k := wem.get_ref() as Node3D
	if is_instance_valid(k) and k.is_inside_tree():
		s.set_shader_parameter("nach", k.global_position + versatz)


static func _sehnennetz(straenge: int) -> ArrayMesh:
	const ECKEN := 6
	const GLIEDER := 34
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	for k in straenge:
		var eigen := fposmod(k * 0.618, 1.0)
		var dick := 1.0 if k == 0 else 0.30 + 0.45 * fposmod(k * 0.37, 1.0)
		for i in GLIEDER + 1:
			for e in ECKEN + 1:
				var w := TAU * e / ECKEN
				v.append(Vector3.ZERO)
				n.append(Vector3(cos(w), 0, sin(w)))
				uv.append(Vector2(float(i) / GLIEDER, float(e) / ECKEN))
				uv2.append(Vector2(eigen, dick))
			if i > 0:
				for e in ECKEN:
					var o := v.size() - 2 * (ECKEN + 1) + e
					ix.append_array([o, o + 1, o + ECKEN + 1, o + ECKEN + 1, o + 1, o + ECKEN + 2])
	return _netz_aus(v, n, uv, uv2, ix)


## Der Schrei der Nova: Gesichter fahren im Kreis hinaus und zerreißen, unter ihnen rast eine Wand aus Fäden über den Boden.
static func schrei(welt: Node, boden: Vector3, weite: float, p: float, farbe: Color, dauer := 0.75) -> void:
	if not Effektwerk.steht(welt):
		return
	var zahl := 6 + int(p * 2.4)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _gesichtsnetz()
	mm.instance_count = zahl
	var phase := randf() * TAU
	for i in zahl:
		var w := phase + TAU * (i + randf_range(-0.28, 0.28)) / zahl
		var aus := Vector3(cos(w), randf_range(0.0, 0.10), sin(w)).normalized()
		var b := Basis(aus.cross(Vector3.UP).normalized(), Vector3.UP, aus).scaled_local(Vector3.ONE * randf_range(0.9, 1.5))
		mm.set_instance_transform(i, Transform3D(b, boden + Vector3(0, randf_range(0.9, 1.5), 0) + aus * 0.9))
		mm.set_instance_custom_data(i, Color(randf(), randf(), 0, 0))
	var s := Effektwerk.eigener_stoff(GESICHT, {"bild": Effektwerk.bild("seele_gesicht"), "rauschen": Effektwerk.bild("rauschen"), "farbe": farbe, "zufall": 0.0,
		"lauf": 0.0, "weite": weite * 0.72, "herz": 0.55, "deckung": 0.7, "nah": Vector2(0.8, 1.8), "kraft": 1.1})
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = s
	m.layers = Effektwerk.EBENE
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.top_level = true
	m.custom_aabb = AABB(boden - Vector3(weite, 1, weite) * 1.4, Vector3(weite * 2.8, 5.0, weite * 2.8))
	welt.add_child(m)
	m.global_transform = Transform3D.IDENTITY
	var t := m.create_tween()
	t.tween_property(s, "shader_parameter/lauf", 1.0, dauer).from(0.0)
	t.tween_callback(m.queue_free)
	if not _netze.has("wand"):
		var c := CylinderMesh.new()
		c.top_radius = 1.0
		c.bottom_radius = 1.0
		c.height = 1.0
		c.radial_segments = 72
		c.rings = 1
		c.cap_top = false
		c.cap_bottom = false
		var daten := c.get_mesh_arrays()
		var orte: PackedVector3Array = daten[Mesh.ARRAY_VERTEX]
		for i in orte.size():
			orte[i].y += 0.5
		daten[Mesh.ARRAY_VERTEX] = orte
		var netz := ArrayMesh.new()
		netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, daten)
		_netze["wand"] = netz
	var ws := Effektwerk.eigener_stoff(WELLE, {"rauschen": Effektwerk.bild("rauschen"), "farbe": farbe, "leben": 1.0, "kraft": 1.0, "zufall": randf()})
	var wand := _knoten(_netze["wand"], ws)
	welt.add_child(wand)
	wand.global_position = boden + Vector3(0, 0.03, 0)
	wand.scale = Vector3(0.6, 1.2, 0.6)
	var tw := wand.create_tween().set_parallel()
	tw.tween_property(wand, "scale", Vector3(weite, 1.9, weite), dauer * 0.8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(ws, "shader_parameter/leben", 0.0, dauer * 0.8).from(1.0).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(wand.queue_free)


## Der Schrei fährt durch einen Zombie: Er wird für einen Augenblick fahl, die Adern stehen dunkel heraus.
static func erbleichen(z: Zombie, farbe: Color, dauer := 0.7) -> void:
	var netze := Resonanztreffer.huellen_netze(z)
	if netze.is_empty() or not z.is_inside_tree():
		return
	var skala := maxf(netze[0].global_basis.get_scale().x, 0.01)
	var s := Effektwerk.eigener_stoff(FAHL, {"glutbild": Effektwerk.bild("befall_seelenfaden_glut"), "abwicklung": Befall.abwicklung(netze[0]) * skala, "farbe": farbe,
		"staerke": 0.0})
	for n in netze:
		n.material_overlay = s
	var t := z.create_tween()
	t.tween_property(s, "shader_parameter/staerke", 1.0, 0.05).from(0.0)
	t.tween_property(s, "shader_parameter/staerke", 0.0, dauer).set_ease(Tween.EASE_IN)
	t.tween_callback(_wieder_da.bind(z.get_instance_id(), s))


static func _wieder_da(kennung: int, s: ShaderMaterial) -> void:
	var z := instance_from_id(kennung) as Node3D
	if z == null:
		return
	for n in Resonanztreffer.huellen_netze(z):
		if n.material_overlay == s:
			n.material_overlay = null
