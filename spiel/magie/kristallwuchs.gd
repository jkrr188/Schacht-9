class_name Kristallwuchs
extends RefCounted
## Bausteine der Kristallsaat: Drusen, die aus Boden oder Körper brechen (strauss), und Bruchstücke, die fliegen, aufschlagen und
## liegen bleiben (bruch). Beides sind MultiMeshes aus assets/effekte/netze.glb, bewegt allein von der Grafikkarte: je Strauß ein
## Zeichenaufruf und ein Tween. platzen ist der Knall dazu (Kristallkeim, Dornenfeld, Resonanztod).

const WUCHS := preload("res://magie/kristallwuchs.gdshader")
const BRUCH := preload("res://magie/kristallbruch.gdshader")
const STAUB := Color(0.50, 0.60, 0.54)       ## Glasstaub: fast farblos, das Grün kommt vom Licht


## Kristalle an den Lagen (im Raum von eltern; Fuß im Ursprung, y zeigt hinaus, Länge = Größe der Basis). verzug: 0…1 je Lage, wann er in
## der Welle dran ist. Uniforms am Stoff: wuchs (0…1), vergehen (0…1), stoss, truebe.
static func strauss(eltern: Node3D, form: String, lagen: Array[Transform3D], verzug: PackedFloat32Array, farbe: Color, werte := {}) -> MultiMeshInstance3D:
	var d := {"glut": 1.0, "dichte": 2.6, "puls": 0.8, "wuchs": 0.0, "vergehen": 0.0, "stoss": 0.0, "truebe": 0.0}
	d.merge(werte, true)
	var eigen: Array[Color] = []
	for i in lagen.size():
		eigen.append(Color(verzug[i], randf(), randf(), 0.0))
	var m := _viele(form, lagen, eigen, Effektwerk.eigener_stoff(WUCHS, Effektwerk.kristallstoff(farbe, d)))
	eltern.add_child(m)
	return m


## Lage eines Kristalls: Fuß, Richtung, Länge und Dicke (Anteil der Länge, 1 = wie gebaut).
static func lage(fuss: Vector3, raus: Vector3, laenge: float, dicke := 1.0) -> Transform3D:
	var b := Schussspur.basis_zu(raus) * Basis(Vector3.UP, randf() * TAU)
	return Transform3D(b * Basis.from_scale(Vector3(laenge * dicke, laenge, laenge * dicke)), fuss)


## Bruchstücke fliegen von ihren Orten (Welt) los. w: form, gross (Vector2, Meter), tempo (Vector2, m/s vom mitte weg), hoch (m/s dazu
## nach oben), dauer, stein (Erdbrocken), glut. richtungen: eigenes Tempo je Stück statt weg von mitte.
static func bruch(welt: Node, orte: PackedVector3Array, mitte: Vector3, boden: float, farbe: Color, w := {}) -> MultiMeshInstance3D:
	if not Effektwerk.steht(welt) or orte.is_empty():
		return null
	var gross: Vector2 = w.get("gross", Vector2(0.05, 0.14))
	var tempo: Vector2 = w.get("tempo", Vector2(1.5, 4.5))
	var hoch := float(w.get("hoch", 1.4))
	var lagen: Array[Transform3D] = []
	var eigen: Array[Color] = []
	for o in orte:
		var weg := o - mitte
		weg = (weg.normalized() if weg.length_squared() > 0.0004 else Vector3.UP) + Vector3(randfn(0.0, 0.35), randfn(0.0, 0.35), randfn(0.0, 0.35))
		var v := weg * randf_range(tempo.x, tempo.y) + Vector3(0, hoch * randf_range(0.3, 1.3), 0)
		var k := lerpf(gross.x, gross.y, pow(randf(), 2.2))   # viele kleine, wenige große
		lagen.append(Transform3D(Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU).scaled_local(Vector3(k, k, k * randf_range(0.7, 1.2))), o))
		eigen.append(Color(v.x, v.y, v.z, randf()))
	var dauer := float(w.get("dauer", 2.6))
	var s := Effektwerk.eigener_stoff(BRUCH, Effektwerk.kristallstoff(farbe, {"glut": float(w.get("glut", 1.0)), "dichte": 3.2, "zeit": 0.0, "dauer": dauer,
		"boden": boden, "stein": 1.0 if w.get("stein", false) else 0.0}))
	var m := _viele(String(w.get("form", "scherbe_1")), lagen, eigen, s)
	m.top_level = true
	m.custom_aabb = AABB(mitte - Vector3.ONE * 5.0, Vector3.ONE * 10.0)
	welt.add_child(m)
	m.global_transform = Transform3D.IDENTITY
	var t := m.create_tween()
	t.tween_property(s, "shader_parameter/zeit", dauer, dauer).from(0.0)
	t.tween_callback(m.queue_free)
	return m


static func _viele(form: String, lagen: Array[Transform3D], eigen: Array[Color], stoff: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Effektwerk.netz(form)
	mm.instance_count = lagen.size()
	for i in lagen.size():
		mm.set_instance_transform(i, lagen[i])
		mm.set_instance_custom_data(i, eigen[i])
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = stoff
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	m.layers = Zombie.EBENE_ZOMBIE   # Glas lebt vom Licht: alle Lampen beleuchten es
	return m


## Punkte, zufällig in einer Kugel um ort.
static func wolke(ort: Vector3, radius: float, menge: int) -> PackedVector3Array:
	var p := PackedVector3Array()
	for i in menge:
		p.append(ort + Vector3(randfn(0, 0.5), randfn(0, 0.5), randfn(0, 0.5)).limit_length(1.0) * radius)
	return p


## Der Knall, wenn Kristall zerspringt: Splitter, die liegen bleiben, eine Fahne aus Glasstaub, die im Licht glitzert, und ein kurzer
## Schein. p = Resonanz.pracht, weit = Reichweite der Splitter in Metern.
static func platzen(welt: Node, orte: PackedVector3Array, mitte: Vector3, boden: float, farbe: Color, p: float, weit: float) -> void:
	if not Effektwerk.steht(welt):
		return
	var schnell := 1.6 + weit * 0.8
	bruch(welt, orte, mitte, boden, farbe, {"form": "scherbe_%d" % randi_range(1, 4), "gross": Vector2(0.05, 0.16 + 0.03 * p), "tempo": Vector2(schnell * 0.35, schnell),
		"dauer": 1.7 + 0.3 * p})
	staub(welt, mitte, 0.25 + 0.05 * p, int(6 + 5 * p), 0.9 + 0.35 * weit)
	Effektwerk.rauch(welt, mitte, {"menge": 2 + int(p), "farbe": STAUB, "deckung": 0.17, "dichte": 0.6, "von": 0.2, "gross": Vector2(0.45, 0.75) * (0.8 + 0.15 * p), "dauer": 1.3, "tempo": Vector2(0.3, 1.0),
		"schwer": 0.1, "radius": 0.15})
	Effekte.lichtblitz(welt, mitte, farbe, 0.7 + 0.3 * p, 2.5 + 0.4 * p, 0.22)


## Glasstaub: winzige Splitter, die langsam sinken und dabei im Lampenlicht aufblitzen.
static func staub(welt: Node, ort: Vector3, radius: float, menge: int, tempo: float, w := {}) -> CPUParticles3D:
	var d := {"menge": menge, "farbe": Color(0.72, 0.95, 0.80), "metall": 0.85, "rauheit": 0.16, "breit": 0.02, "trudeln": 7.0, "dauer": 2.2, "radius": radius,
		"tempo": Vector2(0.2, tempo), "schwer": 0.7, "bremse": 1.7, "gross": Vector2(0.35, 1.2)}
	d.merge(w, true)
	return Effektwerk.flocken(welt, ort, d)
