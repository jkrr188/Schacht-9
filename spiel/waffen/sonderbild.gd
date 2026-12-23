class_name Sonderbild
extends RefCounted
## Die Bilder der Sonderschüsse (Regeln und Wirkung: Sonderschuss). Jede Waffe hat ihr eigenes Schauspiel aus dem Baukasten (Effektwerk,
## Knall): Luftsäulen der Schrotorgel, die Laterne des Nachtwächters, der nasse Faden der Näherin, das Urteil des Richters, die Feuerwalze
## des Zwillingsschlunds, das Lichtnetz des Markscheiders, glühende Nieten, Splitterflug, Gas am Boden. Ohne Schatten; was an einem Zombie
## klebt (Naht, Niete, Schnitt), hängt als Kind an ihm. Sichtkontrolle: foto_effekte.gd was=schuss waffe=… geladen=1.

const SAEULE := preload("res://effekte/luftsaeule.gdshader")
const FADEN := preload("res://effekte/nahtfaden.gdshader")
const LASER := preload("res://effekte/laserblatt.gdshader")
const BLAUGAS := Color(0.16, 0.38, 1.0)
const GLUTROT := Color(1.0, 0.33, 0.07)

static var _rohr: ArrayMesh
static var _kegel: CylinderMesh
static var _faden_netz: ArrayMesh
static var _niet_netz: ArrayMesh
static var _schnitt_netz: ArrayMesh


# --- Schrotorgel ----------------------------------------------------------------------------------------------------

## Luftsäulen vor der Mündung. pfeifen: je [Richtung, Länge, Radius, Bäuche, Einsatz in Sekunden].
static func saeulen(welt: Node, von: Vector3, pfeifen: Array, farbe: Color, dauer: float, w := {}) -> void:
	if not Effektwerk.steht(welt) or not Effektwerk.brechung_frei():
		return
	if _rohr == null:
		var rohr := CylinderMesh.new()
		rohr.top_radius = 1.0
		rohr.bottom_radius = 1.0
		rohr.height = 1.0
		rohr.radial_segments = 20
		rohr.rings = 40
		rohr.cap_top = false
		rohr.cap_bottom = false
		var daten := rohr.get_mesh_arrays()   # Fuß in den Ursprung: Das Rohr wächst aus der Mündung
		var v: PackedVector3Array = daten[Mesh.ARRAY_VERTEX]
		for i in v.size():
			v[i].y += 0.5
		daten[Mesh.ARRAY_VERTEX] = v
		_rohr = ArrayMesh.new()
		_rohr.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, daten)
	var viele := MultiMesh.new()
	viele.transform_format = MultiMesh.TRANSFORM_3D
	viele.use_custom_data = true
	viele.mesh = _rohr
	viele.instance_count = pfeifen.size()
	for i in pfeifen.size():
		var p: Array = pfeifen[i]
		var b := Schussspur.basis_zu(p[0]).scaled_local(Vector3(p[2], p[1], p[2]))
		viele.set_instance_transform(i, Transform3D(b, von))
		viele.set_instance_custom_data(i, Color(p[3], randf(), p[4], 0.0))
	var s := Effektwerk.eigener_stoff(SAEULE, {"farbe": farbe, "rauschen": Effektwerk.bild("rauschen"), "zeit": 0.0, "dauer": dauer,
		"brechung": float(w.get("brechung", 0.05)), "kraft": float(w.get("kraft", 0.7))})
	s.render_priority = -1   # vor dem Feuer gezeichnet, sonst verdeckt die brechende Luft den Feuerball
	var m := MultiMeshInstance3D.new()
	m.multimesh = viele
	m.material_override = s
	m.layers = Effektwerk.EBENE
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.top_level = true
	welt.add_child(m)
	m.global_transform = Transform3D.IDENTITY
	Effektwerk._brechungen.append(m)
	var t := m.create_tween()
	t.tween_property(s, "shader_parameter/zeit", dauer + 0.15, dauer + 0.15).from(0.0)
	t.tween_callback(m.queue_free)


## Register der Schrotorgel: 0 Fächer (viele kurze Pfeifen), 1 Schlag (eine lange), 2 Druckwelle (das ganze Werk).
static func register(welt: Node, nr: int, von: Vector3, mitte: Vector3, farbe: Color) -> void:
	var quer := mitte.cross(Vector3.UP).normalized()
	var hoch := quer.cross(mitte).normalized()
	match nr:
		0:
			var pfeifen := []
			for i in 5:
				var s := (i - 2) * 0.16
				pfeifen.append([(mitte + quer * s + hoch * randf_range(-0.04, 0.06)).normalized(), 2.2 - absf(s) * 2.0, 0.055, 6.0, 0.0])
			saeulen(welt, von, pfeifen, farbe, 0.24, {"kraft": 0.6})
		1:
			saeulen(welt, von, [[mitte, 7.5, 0.11, 9.0, 0.0]], farbe, 0.34, {"kraft": 0.8, "brechung": 0.06})
			Effektwerk.rauch(welt, von + mitte * 0.7, {"menge": 4, "dauer": 0.9, "richtung": mitte, "streu": 7.0, "tempo": Vector2(2.0, 7.0), "bremse": 6.0, "gross": Vector2(0.14, 0.26), "deckung": 0.4})
		_:
			var pfeifen := []
			for i in 7:   # Prospekt einer Orgel: in der Mitte die längsten, tiefsten
				var s := (i - 3) / 3.0
				var lang := lerpf(6.4, 3.0, absf(s)) * randf_range(0.92, 1.05)
				pfeifen.append([(mitte + quer * s * 0.55 + hoch * (0.12 - 0.1 * absf(s))).normalized(), lang, lerpf(0.42, 0.2, absf(s)), lerpf(3.0, 6.0, absf(s)), absf(s) * 0.07])
			saeulen(welt, von + mitte * 0.25, pfeifen, farbe, 0.6, {"kraft": 0.95, "brechung": 0.09})
			Effektwerk.welle(welt, von + mitte * 1.6, mitte, Vector2(0.3, 2.3), {"farbe": farbe.lerp(Color.WHITE, 0.4), "dauer": 0.26, "kraft": 0.14, "dicke": 0.06, "schweif": 1.0, "brechung": 0.03})
			_bodenfurche(welt, von, mitte, 6.0, 0.5, 9)
			Knall.spaeter(welt, 0.14, Knall.putz.bind(welt, von + mitte * 2.5, 1.2))


## Staub, den ein Stoß vor der Mündung in einem Fächer vom Boden reißt.
static func _bodenfurche(welt: Node, von: Vector3, mitte: Vector3, weit: float, breit: float, menge: int, farbe := Knall.STAUB) -> void:
	var flach := Vector3(mitte.x, 0, mitte.z).normalized()
	var grund := Knall.boden(welt, von + flach * 1.2, 2.4)
	var quer := flach.cross(Vector3.UP)
	var orte := PackedVector3Array()
	for i in menge:
		var t := (i + randf()) / menge
		orte.append(flach * t * weit * 0.6 + quer * randf_range(-breit, breit) * (0.4 + 2.0 * t) + Vector3(0, 0.12, 0))
	Effektwerk.rauch(welt, grund, {"menge": menge, "punkte": orte, "dauer": 1.4, "richtung": (flach + Vector3(0, 0.12, 0)).normalized(), "streu": 16.0, "tempo": Vector2(3.5, 9.0), "bremse": 6.5, "schwer": -0.3,
		"gross": Vector2(0.4, 0.85), "farbe": farbe, "deckung": 0.5, "von": 0.12, "weich": 0.5})


# --- Letzte Instanz, Schichtende -------------------------------------------------------------------------------------

## Zwei Schüsse, zwei Bahnen, ein Loch: Die zweite Kugel folgt der ersten zwei Bilder später.
static func doppelschuss(welt: Node, von: Vector3, nach: Vector3, unten: Vector3, farbe: Color) -> void:
	_kugelbahn(welt, von, nach, farbe)
	Knall.spaeter(welt, 0.045, Sonderbild._kugelbahn.bind(welt, von + unten, nach + unten, farbe))
	var zurueck := (von - nach).normalized()
	Knall.stern(welt, von + (nach - von).normalized() * 0.12, 0.42, farbe.lerp(Color(1.0, 0.8, 0.5), 0.4), 0.05, 8.0)
	Effektwerk.rauch(welt, nach + zurueck * 0.15, {"menge": 4, "dauer": 1.3, "richtung": zurueck, "streu": 40.0, "tempo": Vector2(0.6, 2.6), "bremse": 2.6, "gross": Vector2(0.22, 0.45), "farbe": Knall.STAUB, "deckung": 0.5})
	Effektwerk.funken(welt, nach, {"menge": 26, "richtung": zurueck, "streu": 62.0, "tempo": Vector2(2.5, 9.0), "laenge": 0.2, "dicke": 0.014})
	Knall.brocken(welt, nach, "beton", 0.0, {"menge": 8, "breit": 0.06, "richtung": zurueck, "streu": 55.0, "tempo": Vector2(1.5, 5.0)})


static func _kugelbahn(welt: Node, von: Vector3, nach: Vector3, farbe: Color) -> void:
	Effektwerk.strahl(welt, [von, nach], {"farbe": farbe, "breite": 0.05, "kern": 0.09, "kraft": 9.0, "hof": 0.35, "dauer": 0.17, "unruhe": 0.35})
	Knall.rauchspur(welt, _gerade(von, nach, 12), {"farbe": Color(0.42, 0.42, 0.43), "breite": 0.022, "deckung": 0.4, "schwund": 2.2, "dauer": 1.2})


static func _gerade(von: Vector3, nach: Vector3, zahl: int) -> Array[Vector3]:
	var punkte: Array[Vector3] = []
	for i in zahl + 1:
		punkte.append(von.lerp(nach, float(i) / zahl))
	return punkte


## Bohrschuss: Die Kugel frisst einen glühenden Tunnel in die Luft, Drehspäne laufen als Wendel um ihn, das Loch in der Wand glüht nach.
static func bohrschuss(welt: Node, von: Vector3, ende: Vector3, normale: Vector3, farbe: Color) -> void:
	var weg := ende - von
	var lang := weg.length()
	var hin := weg / maxf(lang, 0.01)
	var b := Schussspur.basis_zu(hin)
	var weit := minf(lang, 14.0)
	var wendel := []
	for s in 2:
		var punkte: Array[Vector3] = []
		var zahl := clampi(int(weit * 9.0), 12, 126)
		for i in zahl + 1:
			var t := float(i) / zahl
			var w := t * weit * 5.2 + PI * s
			punkte.append(von + hin * t * weit + (b.x * cos(w) + b.z * sin(w)) * (0.035 + 0.045 * minf(t * 5.0, 1.0)))
		wendel.append(punkte)
	Effektwerk.strahlen(welt, wendel, [Vector2(0.5, 1.0), Vector2(0.5, 1.0)], {"farbe": GLUTROT, "kernfarbe": Color(1.0, 0.72, 0.38), "breite": 0.028, "kern": 0.26, "kraft": 4.5, "hof": 0.6, "unruhe": 0.9, "korn": 3.0, "dauer": 0.55, "halten": 0.05})
	Effektwerk.strahl(welt, [von, ende], {"farbe": farbe, "breite": 0.10, "kern": 0.13, "kraft": 9.0, "hof": 0.5, "dauer": 0.2})
	Knall.rauchspur(welt, _gerade(von, von + hin * weit, 26), {"farbe": Color(0.2, 0.195, 0.19), "breite": 0.075, "deckung": 0.6, "schwund": 1.5, "dauer": 1.9, "glut": GLUTROT, "kraft": 3.0})
	Knall.stern(welt, von + hin * 0.15, 0.5, farbe.lerp(Color(1.0, 0.7, 0.4), 0.5), 0.05)
	# Einschlag: Späne spritzen zurück, das Loch glüht
	Knall.brocken(welt, ende, "span", 0.85, {"menge": 20, "breit": 0.09, "richtung": normale, "streu": 58.0, "tempo": Vector2(2.0, 7.0), "dauer": 1.4, "trudeln": 7.0})
	Effektwerk.funken(welt, ende, {"menge": 36, "richtung": normale, "streu": 66.0, "tempo": Vector2(3.0, 11.0), "laenge": 0.28, "dicke": 0.018, "dauer": 0.7})
	Effektwerk.rauch(welt, ende + normale * 0.2, {"menge": 4, "dauer": 1.6, "richtung": normale, "streu": 40.0, "tempo": Vector2(0.5, 2.0), "bremse": 2.0, "gross": Vector2(0.3, 0.6), "farbe": Color(0.24, 0.23, 0.22), "deckung": 0.55})
	Effektwerk.brandfleck(welt, ende, normale, "brand_riss", {"breit": 1.1, "kraft": 12.0, "kuehlen": 3.0}).modulate = Color(1.0, 0.36, 0.08)


# --- Hornisse, Schwarm ----------------------------------------------------------------------------------------------

## Hornisse: Die Kugel biegt im Flug zum Kopf ab; nur gezeichnet, wenn sie sichtbar abbog.
static func bogenspur(welt: Node, von: Vector3, zuerst: Vector3, nach: Vector3) -> void:
	var lang := von.distance_to(nach)
	var mitte := von + zuerst * lang * 0.62
	var punkte: Array[Vector3] = []
	for i in 13:
		var t := i / 12.0
		punkte.append(von.lerp(mitte, t).lerp(mitte.lerp(nach, t), t))
	Effektwerk.strahl(welt, punkte, {"farbe": Color(1.0, 0.62, 0.12), "breite": 0.03, "kern": 0.16, "kraft": 6.0, "hof": 0.5, "dauer": 0.13, "flug": 0.05, "stueck": 0.7})


## Schwarm: Kristallsplitter schwirren im Bogen aus der Waffe in ihre Ziele. bahnen: je [Abflug, Ziel].
static func splitterflug(welt: Node, bahnen: Array, farbe: Color) -> void:
	if bahnen.is_empty():
		return
	var kurven := []
	var ziele := PackedVector3Array()
	var ab: Vector3 = bahnen[0][0]
	for p: Array in bahnen:
		var von: Vector3 = p[0]
		var nach: Vector3 = p[1]
		var quer := (nach - von).cross(Vector3(randf_range(-1, 1), randf_range(0.2, 1), randf_range(-1, 1))).normalized()
		var bauch := (von + nach) * 0.5 + quer * von.distance_to(nach) * randf_range(0.08, 0.2)
		var punkte: Array[Vector3] = []
		for i in 11:
			var t := i / 10.0
			punkte.append(von.lerp(bauch, t).lerp(bauch.lerp(nach, t), t))
		kurven.append(punkte)
		ziele.append(nach - ab)
	Effektwerk.strahlen(welt, kurven, [], {"farbe": farbe, "breite": 0.034, "kern": 0.2, "kraft": 6.5, "hof": 0.7, "dauer": 0.16, "flug": 0.1, "stueck": 0.5, "unruhe": 0.7})
	Knall.spaeter(welt, 0.09, Sonderbild._splitter_an.bind(welt, ab, ziele, farbe))


static func _splitter_an(welt: Node, ab: Vector3, ziele: PackedVector3Array, farbe: Color) -> void:
	Effektwerk.scherben(welt, ab, {"farbe": farbe, "menge": ziele.size() * 5, "punkte": ziele, "breit": 0.055, "formen": ["scherbe_3"], "glut": 0.6, "tempo": Vector2(1.0, 3.6), "dauer": 0.8})


# --- Nachtwächter ---------------------------------------------------------------------------------------------------

## Die Blendlaterne reißt auf: ein Lichtkegel voller Staub trifft das Gesicht, danach rauchen und glimmen die Augen, bis er wieder sieht.
static func laterne(welt: Node, z: Zombie, von: Vector3, kopf: Vector3, farbe: Color, dauer: float) -> void:
	var weg := kopf - von
	var hin := weg.normalized()
	if _kegel == null:
		_kegel = CylinderMesh.new()
		_kegel.top_radius = 1.0
		_kegel.bottom_radius = 0.06
		_kegel.height = 1.0
		_kegel.radial_segments = 28
		_kegel.rings = 6
		_kegel.cap_top = false
		_kegel.cap_bottom = false
	var s := Effektwerk.eigener_stoff(LASER, {"farbe": farbe, "rauschen": Effektwerk.bild("rauschen"), "leben": 1.0, "kraft": 3.0, "saum": 1.0, "grund": 0.18})
	var m := Effektwerk._netzknoten(_kegel)
	m.material_override = s
	m.top_level = true
	welt.add_child(m)
	m.global_transform = Transform3D(Schussspur.basis_zu(hin).scaled_local(Vector3(0.34, weg.length(), 0.34)), von + weg * 0.5)
	var t := m.create_tween()
	t.tween_property(s, "shader_parameter/leben", 0.0, 0.34).from(1.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(m.queue_free)
	Knall.stern(welt, kopf - hin * 0.32, 0.75, farbe, 0.11, 7.0)
	Effekte.lichtblitz(welt, kopf - hin * 0.6, farbe, 5.0, 3.5, 0.35)
	_augen(z, farbe, dauer)


## Zwei glimmende Augenhöhlen am Kopf, aus denen es raucht.
static func _augen(z: Zombie, farbe: Color, dauer: float) -> void:
	if not is_instance_valid(z) or not is_instance_valid(z._figur):
		return
	var f := z._figur
	var halter := f.skelett.get_node_or_null("Zone_" + String(f._bau.kopf_knochen)) as Node3D
	if halter == null:
		return
	var masse := (f._bau.kopf_groesse as Vector3) / float(f._bau.skala)
	var wurzel := Node3D.new()
	halter.add_child(wurzel)
	wurzel.transform = f._bau.kopf_lage
	# Das Gesicht zeigt nach +z des Kopfkastens; die Glut sitzt knapp davor
	for seite in [-0.22, 0.22]:
		var auge := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(masse.x * 0.3, masse.y * 0.2)
		auge.mesh = q
		auge.material_override = Effektwerk.stoff(Effektwerk.FUNKE, {"kraft": 1.0})
		auge.position = Vector3(masse.x * seite, masse.y * 0.06, masse.z * 0.5 + 0.004)
		auge.layers = Effektwerk.EBENE
		auge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wurzel.add_child(auge)
	var w := Effektwerk.rauchwerte({"menge": 8, "dauer": 1.1, "stoss": 0.1, "fort": dauer, "richtung": Vector3.UP, "streu": 20.0, "tempo": Vector2(0.2, 0.5), "gross": Vector2(0.1, 0.2), "farbe": Color(0.5, 0.49, 0.47), "deckung": 0.4, "von": 0.3, "weich": 0.05})
	var rauch := Effektwerk.quelle(w.netz, w)
	wurzel.add_child(rauch)
	rauch.position = Vector3(0, masse.y * 0.1, masse.z * 0.5)
	rauch.emitting = true
	var t := wurzel.create_tween()
	t.tween_interval(dauer)
	t.tween_callback(rauch.set_emitting.bind(false))
	t.tween_interval(1.1)
	t.tween_callback(wurzel.queue_free)


# --- Näherin --------------------------------------------------------------------------------------------------------

## Der Faden zwischen zwei Zombies: nass, strafft sich, zittert; springt Schaden über (zieht), läuft ein Zug hindurch, dann reißt er.
static func faden(welt: Node, von: Vector3, nach: Vector3, zieht: bool) -> void:
	if not Effektwerk.steht(welt):
		return
	if _faden_netz == null:
		_faden_netz = _fadennetz()
	var s := _fadenstoff()
	var hang := von.distance_to(nach) * 0.09 + 0.06
	s.set_shader_parameter("hang", hang)
	var m := Effektwerk._netzknoten(_faden_netz)
	m.material_override = s
	m.top_level = true
	welt.add_child(m)
	m.global_transform = _faden_lage(von, nach)
	var t := m.create_tween()
	t.tween_property(s, "shader_parameter/hang", 0.0, 0.07).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if zieht:
		t.tween_property(s, "shader_parameter/zittern", 0.0, 0.32).from(0.02)
		t.parallel().tween_property(s, "shader_parameter/zug", 1.15, 0.2).from(-0.1)
	else:
		t.tween_interval(0.25)
	t.tween_property(s, "shader_parameter/leben", 0.0, 0.3).from(1.0).set_ease(Tween.EASE_IN)
	t.tween_callback(m.queue_free)
	if zieht:
		Effektwerk.funken(welt, (von + nach) * 0.5, {"farbe": Color(0.55, 0.015, 0.02), "menge": 10, "kasten": ((nach - von) * 0.4).abs() + Vector3.ONE * 0.02, "tempo": Vector2(0.1, 0.9),
			"schwer": 9.0, "laenge": 0.07, "dicke": 0.014, "dauer": 0.6})


static func _fadenstoff() -> ShaderMaterial:
	return Effektwerk.eigener_stoff(FADEN, {"rauschen": Effektwerk.bild("rauschen"), "leben": 1.0, "hang": 0.0, "zittern": 0.0, "zug": -1.0, "zufall": randf()})


static func _faden_lage(von: Vector3, nach: Vector3) -> Transform3D:
	var weg := nach - von
	var b := Schussspur.basis_zu(weg)
	return Transform3D(Basis(b.x, b.y * maxf(weg.length(), 0.001), b.z), (von + nach) * 0.5)


## Rohr entlang +y, UV.x um den Faden, UV.y längs; Dicke, Litzen und Tropfen macht der Shader.
static func _fadennetz() -> ArrayMesh:
	const LANG := 72
	const RUND := 9
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for i in LANG + 1:
		for k in RUND + 1:
			var w := TAU * k / RUND
			v.append(Vector3(cos(w) * 0.05, float(i) / LANG - 0.5, sin(w) * 0.05))
			n.append(Vector3(cos(w), 0, sin(w)))
			uv.append(Vector2(float(k) / RUND, float(i) / LANG))
			if i < LANG and k < RUND:
				var e := i * (RUND + 1) + k
				ix.append_array([e, e + 1, e + RUND + 1, e + 1, e + RUND + 2, e + RUND + 1])
	var daten := []
	daten.resize(Mesh.ARRAY_MAX)
	daten[Mesh.ARRAY_VERTEX] = v
	daten[Mesh.ARRAY_NORMAL] = n
	daten[Mesh.ARRAY_TEX_UV] = uv
	daten[Mesh.ARRAY_INDEX] = ix
	var netz := ArrayMesh.new()
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, daten)
	netz.custom_aabb = AABB(Vector3(-1, -0.6, -1), Vector3(2, 1.2, 2))
	return netz


## Die Naht auf dem Körper: ein Schnitt, quer darüber sechs grobe Stiche. Klebt am Zombie, bis der Faden vergeht.
static func naht(z: Node3D, ort: Vector3, zu: Vector3, dauer := 1.6) -> void:
	if not is_instance_valid(z) or not z.is_inside_tree():
		return
	if _faden_netz == null:
		_faden_netz = _fadennetz()
	var alt := z.get_node_or_null("Naht")
	if alt:
		alt.free()
	var viele := MultiMesh.new()
	viele.transform_format = MultiMesh.TRANSFORM_3D
	viele.mesh = _faden_netz
	viele.instance_count = 8
	viele.set_instance_transform(0, _faden_lage(Vector3(0.03, -0.22, 0), Vector3(-0.02, 0.22, 0)))
	for i in 7:
		var y := -0.19 + 0.38 * i / 6.0
		var schief := randf_range(0.02, 0.05)
		viele.set_instance_transform(i + 1, _faden_lage(Vector3(-0.06 - randf() * 0.02, y - schief, 0.012), Vector3(0.06 + randf() * 0.02, y + schief, 0.012)))
	var s := _fadenstoff()
	s.set_shader_parameter("dicke", 0.008)
	var m := MultiMeshInstance3D.new()
	m.name = "Naht"
	m.multimesh = viele
	m.material_override = s
	m.layers = Effektwerk.EBENE
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	z.add_child(m)
	var hin := Vector3(zu.x - ort.x, 0, zu.z - ort.z).normalized()
	if hin.length_squared() < 0.5:
		hin = Vector3.BACK
	m.global_transform = Transform3D(Basis.looking_at(-hin) * Basis(Vector3.BACK, randf_range(-0.5, 0.5)), ort + hin * 0.03)
	var t := m.create_tween()
	t.tween_interval(dauer)
	t.tween_property(s, "shader_parameter/leben", 0.0, 0.35).from(1.0)
	t.tween_callback(m.queue_free)


# --- Richter --------------------------------------------------------------------------------------------------------

## Das Urteil: Ein unsichtbarer Hammer fällt. Erst die Explosion, dann drückt der Schlag Luft und Staub flach auf den Boden, der in der Farbe
## der Resonanz aufreißt.
static func urteil(welt: Node, ort: Vector3, farbe: Color) -> void:
	Effekte.explosion(welt, ort, {"gross": 0.85, "licht": farbe.lerp(Color(1.0, 0.6, 0.3), 0.35), "riss": farbe, "feuer": 0.6})
	var grund := Knall.boden(welt, ort, 2.6)
	if Effektwerk.steht(welt):
		saeulen(welt, grund + Vector3(0, 3.6, 0), [[Vector3.DOWN, 3.6, 0.95, 1.0, 0.0]], farbe, 0.24, {"kraft": 0.9, "brechung": 0.11})
	if Knall.hat_boden(welt, ort, 2.6):
		Knall.spaeter(welt, 0.09, Sonderbild._hammerschlag.bind(welt, grund, farbe))


static func _hammerschlag(welt: Node, grund: Vector3, farbe: Color) -> void:
	Effektwerk.welle(welt, grund + Vector3(0, 0.1, 0), Vector3.UP, Vector2(0.4, 4.2), {"farbe": farbe.lerp(Color(1.0, 0.85, 0.7), 0.4), "dauer": 0.32, "kraft": 1.5, "dicke": 0.08, "schweif": 1.2, "brechung": 0.03})
	Knall.staubring(welt, grund, 4.4, {"menge": 9, "deckung": 0.65, "gross": Vector2(0.35, 0.65)})
	# Schollen springen entlang der Risse aus dem Boden
	Knall.brocken(welt, grund + Vector3(0, 0.06, 0), "beton", 0.0, {"menge": 16, "breit": 0.2, "ring": Vector2(0.5, 1.9), "richtung": Vector3.UP, "streu": 18.0, "tempo": Vector2(1.6, 4.2), "dauer": 1.0})


# --- Zwillingsschlund -------------------------------------------------------------------------------------------------

## Feuerwalze: Beide Kehlen speien, das Feuer rollt über den Boden davon, wird zu Ruß und lässt Glut fallen.
static func flammenwalze(welt: Node, von: Vector3, mitte: Vector3, farbe: Color) -> void:
	var flach := Vector3(mitte.x, mitte.y * 0.4, mitte.z).normalized()
	Knall.stern(welt, von + mitte * 0.3, 0.42, farbe.lerp(Knall.FEUER, 0.6), 0.05, 7.0)
	Knall.feuerball(welt, von + mitte * 0.7, {"menge": 9, "dauer": 0.8, "richtung": flach, "streu": 21.0, "flach": 0.35, "tempo": Vector2(6.0, 19.0), "bremse": 17.0, "schwer": -2.2, "gross": Vector2(0.75, 1.5), "kraft": 1.2,
		"dichte": 1.15, "weich": 0.7, "nah": Vector2(0.5, 1.5), "ungleich": 0.3, "groesse": Effektwerk.kurve([Vector2(0, 0.18), Vector2(0.12, 0.55), Vector2(0.4, 0.95), Vector2(1, 1.25)])})
	Knall.spaeter(welt, 0.13, Sonderbild._walze_rollt.bind(welt, von, flach))
	Effektwerk.funken(welt, von + mitte * 0.4, {"menge": 38, "richtung": mitte, "streu": 28.0, "tempo": Vector2(7.0, 20.0), "bremse": 9.0, "laenge": 0.34, "dicke": 0.02, "dauer": 0.8, "schwer": 7.0})
	Effektwerk.rauch(welt, von + mitte * 2.2, {"menge": 6, "dauer": 2.0, "richtung": flach, "streu": 40.0, "tempo": Vector2(1.0, 6.0), "bremse": 4.0, "schwer": -0.9, "gross": Vector2(0.7, 1.3), "farbe": Color(0.10, 0.095, 0.09), "deckung": 0.55, "von": 0.12, "nah": Vector2(0.6, 1.8)})
	_bodenfurche(welt, von, mitte, 6.0, 0.6, 6)
	Effektwerk.druckkugel(welt, von + mitte * 1.6, Vector2(0.3, 2.6), {"brechung": 0.09, "kraft": 0.1, "dauer": 0.22, "farbe": Color(1.0, 0.85, 0.7)})


static func _walze_rollt(welt: Node, von: Vector3, hin: Vector3) -> void:
	var grund := Knall.boden(welt, von + hin * 3.6, 2.6)
	Knall.feuerball(welt, grund + Vector3(0, 0.35, 0), {"menge": 6, "dauer": 0.85, "kasten": Vector3(1.0, 0.1, 1.0), "richtung": hin, "streu": 45.0, "flach": 0.6, "tempo": Vector2(2.0, 6.0), "bremse": 5.0, "schwer": -2.5, "gross": Vector2(0.7, 1.15),
		"kraft": 1.25, "weich": 0.7})
	Effektwerk.flocken(welt, grund + Vector3(0, 0.9, 0), {"menge": 22, "kasten": Vector3(1.4, 0.5, 1.4), "tempo": Vector2(0.4, 2.2), "schwer": 0.7, "dauer": 1.9, "breit": 0.045, "glut": 5.0, "farbe": Color(0.05, 0.045, 0.04)})
	Effektwerk.brandfleck(welt, grund, Vector3.UP, "brand_russ", {"breit": 4.4, "deckung": 0.8})


# --- Markscheider -----------------------------------------------------------------------------------------------------

## Messlinie: ein haarfeiner Laser, in dem Staub aufleuchtet, und das Lichtblatt, das den Körper abtastet.
static func messlinie(welt: Node, von: Vector3, z: Node3D, ort: Vector3, farbe: Color) -> void:
	Effektwerk.strahl(welt, [von, ort], {"farbe": farbe, "breite": 0.022, "kern": 0.12, "kraft": 6.0, "hof": 0.25, "unruhe": 0.85, "lauf": 0.4, "korn": 5.0, "dauer": 0.35, "halten": 0.12})
	var hoch := Vector3(0, 0.75, 0)
	_lichtblatt(welt, [von, ort + hoch, ort - hoch], farbe, 0.8, 0.32, 0.0)
	schnitt(z, ort, von, farbe, 0.34, 0.6)


## Das Netz ist geschlossen: drei Linien, dazwischen ein Blatt aus Licht, das sich durch alle drei zieht. Die Schnitte glühen nach.
static func lichtnetz(welt: Node, orte: Array[Vector3], farbe: Color) -> void:
	var bahnen := []
	for i in orte.size():
		bahnen.append([orte[i], orte[(i + 1) % orte.size()]])
	Effektwerk.strahlen(welt, bahnen, [], {"farbe": farbe, "breite": 0.034, "kern": 0.1, "kraft": 11.0, "hof": 0.35, "unruhe": 0.7, "lauf": 0.6, "korn": 4.0, "dauer": 0.5, "halten": 0.1})
	_lichtblatt(welt, orte, farbe, 1.5, 0.6, 1.0)


static func _lichtblatt(welt: Node, ecken: Array, farbe: Color, kraft: float, dauer: float, fern: float) -> void:
	if ecken.size() < 3 or not Effektwerk.steht(welt):
		return
	var daten := []
	daten.resize(Mesh.ARRAY_MAX)
	daten[Mesh.ARRAY_VERTEX] = PackedVector3Array(ecken.slice(0, 3))
	daten[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP])
	daten[Mesh.ARRAY_COLOR] = PackedColorArray([Color(1, 0, 0), Color(lerpf(0.35, 1.0, fern), 0, 0), Color(lerpf(0.35, 1.0, fern), 0, 0)])
	var netz := ArrayMesh.new()
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, daten)
	var s := Effektwerk.eigener_stoff(LASER, {"farbe": farbe, "rauschen": Effektwerk.bild("rauschen"), "leben": 1.0, "kraft": kraft, "saum": 0.0, "grund": 0.03})
	var m := Effektwerk._netzknoten(netz)
	m.material_override = s
	m.top_level = true
	welt.add_child(m)
	m.global_transform = Transform3D.IDENTITY
	Effektwerk.verblassen(m, s, dauer)


## Schnitt quer über den Körper, der von Weiß über die Farbe ins Dunkle auskühlt. Klebt am Zombie.
static func schnitt(z: Node3D, ort: Vector3, von: Vector3, farbe: Color, breit: float, dauer: float) -> void:
	if not is_instance_valid(z) or not z.is_inside_tree():
		return
	if _schnitt_netz == null:
		var punkte: Array[Vector3] = []
		for i in 9:
			var t := i / 8.0
			punkte.append(Vector3(t - 0.5, sin(t * 9.0) * 0.015 + (t - 0.5) * 0.12, 0.0))
		_schnitt_netz = Effektwerk.band([punkte])
	var s := Effektwerk.strahlstoff({"farbe": farbe, "breite": 0.05, "kern": 0.16, "kraft": 7.0, "hof": 0.7, "unruhe": 0.8, "lauf": 0.1, "korn": 3.0, "spitz": 1.0})
	var m := Effektwerk._netzknoten(_schnitt_netz)
	m.material_override = s
	z.add_child(m)
	var hin := Vector3(von.x - ort.x, 0, von.z - ort.z).normalized()
	if hin.length_squared() < 0.5:
		hin = Vector3.BACK
	m.global_transform = Transform3D(Basis.looking_at(-hin).scaled_local(Vector3(breit * 2.0, 1.0, 1.0)), ort + hin * 0.27)
	Effektwerk.verblassen(m, s, dauer, 0.05)


# --- Vernieter ------------------------------------------------------------------------------------------------------

## Eine glühende Niete im Körper, die über dauer von Weiß nach Rot auskühlt und raucht.
static func niete(z: Node3D, ort: Vector3, richtung: Vector3, dauer: float) -> void:
	if not is_instance_valid(z) or not z.is_inside_tree():
		return
	var s := _nietstoff(1.0)
	var m := Effektwerk._netzknoten(_nietnetz())
	m.material_override = s
	z.add_child(m)
	m.add_to_group(Sonderschuss.NIETEN)
	m.global_transform = Transform3D(Schussspur.basis_zu(-richtung), ort - richtung * 0.03)
	var t := m.create_tween()
	t.tween_property(s, "shader_parameter/hitze", 0.34, dauer).from(1.1).set_ease(Tween.EASE_OUT)
	t.tween_callback(m.queue_free)
	Effektwerk.funken(z.get_parent(), ort, {"menge": 9, "richtung": -richtung, "streu": 55.0, "tempo": Vector2(1.5, 5.0), "laenge": 0.12, "dicke": 0.012})
	Effektwerk.rauch(z.get_parent(), ort, {"menge": 3, "dauer": 0.9, "tempo": Vector2(0.1, 0.5), "gross": Vector2(0.09, 0.18), "deckung": 0.4, "von": 0.25, "weich": 0.05})


static func _nietstoff(hitze: float) -> ShaderMaterial:
	return Effektwerk.eigener_stoff(Knall.BROCKEN, {"rauschen": Effektwerk.bild("rauschen"), "farbe": Knall.EISEN, "metall": 1.0, "rauheit": 0.4, "hitze": hitze, "korn": 14.0})


## Halbrunder Kopf mit Schaft, Kopf nach +y.
static func _nietnetz() -> ArrayMesh:
	if _niet_netz == null:
		var st := SurfaceTool.new()
		var kopf := SphereMesh.new()
		kopf.radius = 0.034
		kopf.height = 0.03
		kopf.is_hemisphere = true
		kopf.radial_segments = 14
		kopf.rings = 5
		st.append_from(kopf, 0, Transform3D.IDENTITY)
		var schaft := CylinderMesh.new()
		schaft.top_radius = 0.015
		schaft.bottom_radius = 0.012
		schaft.height = 0.09
		schaft.radial_segments = 10
		schaft.rings = 1
		st.append_from(schaft, 0, Transform3D(Basis.IDENTITY, Vector3(0, -0.045, 0)))
		_niet_netz = st.commit()
	return _niet_netz


## Die Nieten platzen wie Schmiedearbeit: Funkengarben, glühende Eisensplitter mit Rauchfahnen.
static func nieten_platzen(welt: Node, mitte: Vector3, anzahl: int) -> void:
	var k := clampf(0.6 + 0.12 * anzahl, 0.6, 1.2)
	Knall.stern(welt, mitte, 0.95 * k, Sonderschuss.NIETGLUT, 0.06)
	Effekte.lichtblitz(welt, mitte, Sonderschuss.NIETGLUT, 5.0, 4.5, 0.26)
	Effektwerk.funken(welt, mitte, {"menge": 40, "tempo": Vector2(3.0, 11.0), "dauer": 0.85, "laenge": 0.3, "dicke": 0.018, "schwer": 11.0, "bremse": 1.4})
	Knall.brocken(welt, mitte, "eisen", 1.0, {"menge": 8 + 3 * anzahl, "breit": 0.11, "tempo": Vector2(2.5, 7.0), "streu": 120.0, "dauer": 1.3})
	Knall.fahnen(welt, mitte, {"weit": 0.75 * k, "kraft": 9.0, "breite": 0.06, "dauer": 1.7})
	Effektwerk.rauch(welt, mitte, {"menge": 4, "dauer": 1.5, "radius": 0.25, "tempo": Vector2(0.4, 1.8), "bremse": 1.8, "gross": Vector2(0.35, 0.65) * k, "farbe": Color(0.17, 0.16, 0.155), "deckung": 0.55, "von": 0.1})


# --- Grubenbrand ------------------------------------------------------------------------------------------------------

## Grubengas: schwer, gelbgrün, kriecht über den Boden und züngelt an den Rändern. Der Halter steht dauer Sekunden.
static func gaswolke(welt: Node, ort: Vector3, dauer: float) -> Node3D:
	var halter := Node3D.new()
	welt.add_child(halter)
	var grund := Knall.boden(welt, ort, 3.0)
	halter.global_position = grund
	var kurve := Effektwerk.kurve([Vector2(0, 0.35), Vector2(0.07, 0.75), Vector2(1, 1.15)])
	var schwaden := Effektwerk.rauchwerte({"menge": 11, "dauer": dauer, "stoss": 1.0, "ungleich": 0.12, "radius": 0.6, "richtung": Vector3.RIGHT, "streu": 180.0, "flach": 1.0, "tempo": Vector2(0.8, 4.4), "bremse": 1.6, "schwer": 0.0,
		"gross": Vector2(1.2, 1.9), "farbe": Color(0.40, 0.44, 0.12), "deckung": 0.78, "weich": 0.6, "von": 0.15, "dreh": 9.0, "gegenlicht": 2.4, "groesse": kurve, "nah": Vector2(0.4, 1.4)})
	var schleier := Effektwerk.rauchwerte({"menge": 4, "dauer": dauer, "stoss": 1.0, "ungleich": 0.1, "radius": 0.8, "tempo": Vector2(0.05, 0.3), "bremse": 0.1, "schwer": -0.02, "gross": Vector2(1.3, 2.0), "farbe": Color(0.5, 0.5, 0.2), "deckung": 0.3, "weich": 0.9, "von": 0.4,
		"dreh": 7.0, "gegenlicht": 2.6, "groesse": kurve, "nah": Vector2(0.4, 1.4)})
	for w: Dictionary in [schwaden, schleier]:
		var p := Effektwerk.quelle(w.netz, w)
		halter.add_child(p)
		p.position = Vector3(0, 0.34 if w == schwaden else 0.8, 0)
		p.emitting = true
	var t := halter.create_tween()
	t.tween_interval(dauer)
	t.tween_callback(halter.queue_free)
	return halter


## Die Wolke zündet: Eine blaue Front rollt durch das Gas, dahinter schlägt es orange durch.
static func gaszuendung(welt: Node, ort: Vector3) -> void:
	var grund := Knall.boden(welt, ort, 3.0)
	Knall.feuerball(welt, grund + Vector3(0, 0.45, 0), {"menge": 7, "dauer": 0.34, "richtung": Vector3.RIGHT, "streu": 180.0, "flach": 0.8, "tempo": Vector2(6.0, 11.0), "bremse": 14.0, "schwer": -1.0, "gross": Vector2(0.7, 1.15), "kraft": 1.4, "dichte": 0.5,
		"glutfarbe": BLAUGAS, "abkuehlen": 1.4, "bis": 0.3, "farbe": Color(0.05, 0.06, 0.1), "weich": 0.7})
	Effektwerk.welle(welt, grund + Vector3(0, 0.25, 0), Vector3.UP, Vector2(0.4, 3.4), {"farbe": BLAUGAS, "dauer": 0.24, "dicke": 0.14, "kraft": 0.8, "schweif": 1.0})
	Knall.spaeter(welt, 0.075, Sonderbild._gas_schlaegt_durch.bind(welt, ort, grund))


static func _gas_schlaegt_durch(welt: Node, ort: Vector3, grund: Vector3) -> void:
	Effekte.explosion(welt, ort, {"gross": 1.05, "fahnen": false, "licht": Color(1.0, 0.55, 0.22)})
	Knall.feuerball(welt, grund + Vector3(0, 0.4, 0), {"menge": 7, "dauer": 0.9, "ring": Vector2(0.6, 1.6), "richtung": Vector3.RIGHT, "streu": 180.0, "flach": 0.85, "tempo": Vector2(2.0, 6.0), "bremse": 5.5, "schwer": -2.4, "gross": Vector2(0.7, 1.2),
		"kraft": 1.25, "weich": 0.7})


# --- Bohrkopf, Nietkanone, Zerleger ---------------------------------------------------------------------------------------

static var _krone: ArrayMesh


## Bohrkrone im Träger (Spitze nach -z), dazu zwei Funkenschweife, Rauch und ein schwaches Licht. Gibt den Stoff zurück (hitze).
static func bohrkrone(modell: Node3D, farbe: Color) -> ShaderMaterial:
	if _krone == null:
		_krone = _kronennetz()
	var s := Effektwerk.eigener_stoff(Knall.BROCKEN, {"rauschen": Effektwerk.bild("rauschen"), "farbe": Color(0.36, 0.35, 0.35), "metall": 1.0, "rauheit": 0.3, "hitze": 0.85, "korn": 9.0, "spitze": Vector2(-0.24, 0.05)})
	var m := Effektwerk._netzknoten(_krone)
	m.material_override = s
	modell.add_child(m)
	_schweife(modell, 14, Vector2(2.0, 5.0), 0.3)
	var licht := OmniLight3D.new()
	licht.light_color = farbe.lerp(Color(1.0, 0.55, 0.2), 0.6)
	licht.light_energy = 1.6
	licht.omni_range = 3.2
	licht.shadow_enabled = false
	modell.add_child(licht)
	return s


## Funken, die tangential von zwei Seiten der drehenden Krone fliegen: ein Feuerrad.
static func _schweife(modell: Node3D, menge: int, tempo: Vector2, dauer: float) -> void:
	for seite in [-1.0, 1.0]:
		var w := Effektwerk.funkenwerte({"menge": menge, "dauer": dauer, "fort": 1.0, "richtung": Vector3(0, seite, 0.55), "streu": 16.0, "tempo": tempo, "schwer": 7.0, "laenge": 0.16, "dicke": 0.012})
		var p := Effektwerk.quelle(w.netz, w)
		modell.add_child(p)
		p.position = Vector3(0.06 * seite, 0, -0.12)
		p.emitting = true


## Die Teufe steht: Das Feuerrad wird groß, die Krone läuft weiß an, Qualm und Risse unter ihr.
static func funkenrad(halter: Node3D, modell: Node3D, stoff: ShaderMaterial, dauer: float) -> void:
	_schweife(modell, 20, Vector2(4.0, 9.5), 0.55)
	stoff.set_shader_parameter("spitze", Vector2(-0.12, 0.14))
	halter.create_tween().tween_property(stoff, "shader_parameter/hitze", 1.15, 0.5)
	var w := Effektwerk.rauchwerte({"menge": 9, "dauer": 1.5, "fort": dauer, "tempo": Vector2(0.4, 1.4), "richtung": Vector3.UP, "streu": 45.0, "gross": Vector2(0.35, 0.7), "farbe": Color(0.13, 0.125, 0.12), "deckung": 0.5, "von": 0.12, "radius": 0.15})
	var p := Effektwerk.quelle(w.netz, w)
	halter.add_child(p)
	p.emitting = true
	var grund := Knall.boden(halter.get_parent(), halter.global_position, 2.2)
	Effektwerk.brandfleck(halter.get_parent(), grund, Vector3.UP, "brand_riss", {"breit": 2.4, "kraft": 2.6, "kuehlen": dauer}).modulate = Color(1.0, 0.36, 0.08)


## Ein Biss der Krone: Späne und Funken; gross: die stehende Teufe reißt auch Staub vom Boden.
static func bohrbiss(welt: Node, ort: Vector3, richtung: Vector3, gross: bool) -> void:
	Knall.brocken(welt, ort, "span", 0.9, {"menge": 7 if gross else 9, "breit": 0.07, "richtung": richtung, "streu": 80.0, "tempo": Vector2(1.5, 5.5), "trudeln": 7.0, "dauer": 0.9})
	if gross:
		Knall.staubring(welt, Knall.boden(welt, ort, 2.2), 1.7, {"menge": 3, "deckung": 0.4, "dauer": 0.9})
	else:
		Effektwerk.funken(welt, ort, {"menge": 14, "richtung": richtung, "streu": 60.0, "tempo": Vector2(2.0, 7.0), "laenge": 0.18, "dicke": 0.014})


static func bohrer_bricht(welt: Node, ort: Vector3) -> void:
	Knall.stern(welt, ort, 0.7, Sonderschuss.NIETGLUT, 0.05)
	Knall.brocken(welt, ort, "eisen", 1.0, {"menge": 12, "breit": 0.12, "tempo": Vector2(2.0, 6.0), "streu": 110.0})
	Effektwerk.rauch(welt, ort, {"menge": 4, "dauer": 1.5, "radius": 0.2, "gross": Vector2(0.4, 0.7), "farbe": Color(0.13, 0.125, 0.12), "deckung": 0.55})


## Kegel mit drei gewundenen Schneiden, 34 cm lang, kantig gerechnet.
static func _kronennetz() -> ArrayMesh:
	const LANG := 22
	const RUND := 18
	var orte := []
	for i in LANG + 1:
		var t := float(i) / LANG
		var reihe: Array[Vector3] = []
		var weite := 0.074 * pow(1.0 - t, 0.72) + 0.004
		for k in RUND:
			var w := TAU * k / RUND
			var schneide := pow(absf(cos((w * 3.0 + t * 15.0) * 0.5)), 5.0)
			var r := weite * (0.66 + 0.5 * schneide)
			reihe.append(Vector3(cos(w) * r, sin(w) * r, 0.1 - 0.34 * t))
		orte.append(reihe)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in LANG:
		for k in RUND:
			var j := (k + 1) % RUND
			for p: Vector3 in [orte[i][k], orte[i + 1][k], orte[i][j], orte[i][j], orte[i + 1][k], orte[i + 1][j]]:
				st.add_vertex(p)
	for k in RUND:
		for p: Vector3 in [Vector3(0, 0, 0.1), orte[0][k], orte[0][(k + 1) % RUND]]:
			st.add_vertex(p)
	st.generate_normals()
	return st.commit()


## Nietkanone: Ein glühender Bolzen steckt zwischen Zombie und Wand, Putz spritzt, er kühlt in dauer aus.
static func bolzen(welt: Node, von: Vector3, wand: Vector3, dauer: float) -> void:
	var weg := wand - von
	var lang := maxf(weg.length(), 0.05)
	var hin := weg / lang
	var s := _nietstoff(1.1)
	var m := Effektwerk._netzknoten(_nietnetz())
	m.material_override = s
	m.top_level = true
	welt.add_child(m)
	m.global_transform = Transform3D(Schussspur.basis_zu(-hin).scaled_local(Vector3(1.0, lang / 0.09, 1.0)), von)
	var t := m.create_tween()
	t.tween_property(s, "shader_parameter/hitze", 0.15, dauer).from(1.1).set_ease(Tween.EASE_OUT)
	t.tween_callback(m.queue_free)
	Effektwerk.funken(welt, wand, {"menge": 20, "richtung": -hin, "streu": 65.0, "tempo": Vector2(2.0, 7.0), "laenge": 0.18, "dicke": 0.014})
	Knall.brocken(welt, wand, "beton", 0.0, {"menge": 7, "breit": 0.05, "richtung": -hin, "streu": 60.0, "tempo": Vector2(1.0, 3.5)})
	Effektwerk.rauch(welt, wand - hin * 0.1, {"menge": 3, "dauer": 1.1, "richtung": -hin, "streu": 45.0, "tempo": Vector2(0.4, 1.4), "bremse": 1.6, "gross": Vector2(0.15, 0.32), "farbe": Knall.STAUB, "deckung": 0.45})


## Zerleger: Drei Lichtschnitte gehen durch den Körper, er fällt auseinander, Splitter aus Messlicht verglühen.
static func zerlegt(welt: Node, mitte: Vector3, punkt: Vector3, farbe: Color) -> void:
	var bahnen := []
	for i in 3:
		var w := randf() * PI
		var quer := Vector3(cos(w), randf_range(-0.5, 0.5), sin(w)).normalized() * randf_range(0.7, 1.05)
		var hoehe := mitte + Vector3(0, -0.55 + 0.5 * i + randf_range(-0.1, 0.1), 0)
		bahnen.append([hoehe - quer, hoehe + quer])
	Effektwerk.strahlen(welt, bahnen, [], {"farbe": farbe, "breite": 0.04, "kern": 0.1, "kraft": 10.0, "hof": 0.35, "unruhe": 0.6, "spitz": 1.0, "dauer": 0.32, "halten": 0.05})
	Knall.stern(welt, punkt, 0.5, farbe, 0.05, 7.0)
	Effektwerk.scherben(welt, mitte, {"farbe": farbe, "menge": 18, "breit": 0.13, "kasten": Vector3(0.2, 0.6, 0.2), "glut": 0.4, "tempo": Vector2(0.8, 3.4), "dauer": 1.0})
	Effektwerk.rauch(welt, mitte, {"menge": 3, "dauer": 1.2, "kasten": Vector3(0.15, 0.4, 0.15), "tempo": Vector2(0.1, 0.7), "gross": Vector2(0.3, 0.55), "farbe": Color(0.2, 0.23, 0.225), "deckung": 0.4})
