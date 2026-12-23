class_name Effektwerk
extends RefCounted
## Baukasten für alle kurzlebigen Effekte: Rauch und Feuer aus gerechneten Bildfolgen (sechsseitig beleuchtet), leuchtende
## Bahnen, verästelte Blitze, Druckwellen mit Luftflimmern, Funken, Flocken, Scherben und Brandflecken. Jede Funktion baut einen
## Knoten an die Welt, der sich selbst wieder wegräumt; alles ohne Schatten. Die Bilder und Netze rechnen blender/effekte.py,
## effekte_wolken.py und effekte_netze.py. Stellschrauben kommen als Wörterbuch „w“ (nur nennen, was vom Üblichen abweicht).
## Sichtkontrolle: tests/foto_effekte.gd.

const ORDNER := "res://assets/effekte/"
const WOLKE := preload("res://effekte/wolke.gdshader")
const STRAHL := preload("res://effekte/strahl.gdshader")
const FUNKE := preload("res://effekte/funke.gdshader")
const FLOCKE := preload("res://effekte/flocke.gdshader")
const WELLE := preload("res://effekte/welle.gdshader")
const WELLE_LUFT := preload("res://effekte/welle_luft.gdshader")
const DRUCKKUGEL := preload("res://effekte/druckkugel.gdshader")
const KRISTALL := preload("res://effekte/kristall.gdshader")
const SCHLEIER := preload("res://effekte/schleier.gdshader")
const DUNST := preload("res://effekte/dunst.gdshader")
const GLAS := preload("res://magie/resonanzglas.gdshader")

const BLITZ_LAENGEN := [0.35, 1.0, 2.6, 6.5]   ## Vorrat an Blitzen: je Länge BLITZ_ARTEN Formen, gestreckt aufs Ziel
const BLITZ_ARTEN := 5
const EBENE := Zombie.EBENE_ZOMBIE            ## wie die Zombies: Alle Lampen treffen sie, aber kein Fleck am Boden malt in den Rauch
const MAX_FLECKEN := 26                        ## so viele Brandflecken und Rückstände liegen höchstens
const HEISS := [Color(6.0, 5.2, 3.6), Color(4.6, 2.0, 0.5), Color(1.7, 0.32, 0.05), Color(0.2, 0.03, 0.01)]

static var _bilder := {}
static var _netze := {}
static var _stoffe := {}
static var _verlaeufe := {}
static var _kurven := {}
static var _blitze := {}
static var _flecken: Array[Node] = []
static var _netzdaten := {}


# --- Vorrat -------------------------------------------------------------------------------------------------------

static func bild(name: String) -> Texture2D:
	if not _bilder.has(name):
		_bilder[name] = load(ORDNER + name + ".webp")
	return _bilder[name]


## Netz aus assets/effekte/netze.glb: kristall_1…3, druse_1…2 (Fuß im Ursprung, 1 m hoch), scherbe_1…4, brocken_1…3 (etwa 1 m),
## zahnrad_1…2, zeiger.
static func netz(name: String) -> Mesh:
	if _netze.is_empty():
		var szene := (load(ORDNER + "netze.glb") as PackedScene).instantiate()
		for n in szene.find_children("*", "MeshInstance3D", true, false):
			_netze[String(n.name)] = (n as MeshInstance3D).mesh
		szene.free()
	return _netze[name]


## Eckdaten eines Netzes, einmal von der Grafikkarte geholt (das Zurücklesen hält sie an, darum schon beim Laden: Vorwaermer).
static func netzdaten(name: String) -> Array:
	if not _netzdaten.has(name):
		_netzdaten[name] = netz(name).surface_get_arrays(0)
	return (_netzdaten[name] as Array).duplicate()


## Setzt Netze aus netze.glb zu einem zusammen (Drusen, Dornen). teile: [[Name, Transform3D], …], Eckfarben bleiben.
static func buendel(teile: Array) -> ArrayMesh:
	var orte := PackedVector3Array()
	var normalen := PackedVector3Array()
	var farben := PackedColorArray()
	var ecken := PackedInt32Array()
	for teil: Array in teile:
		var daten := netzdaten(teil[0])
		var lage: Transform3D = teil[1]
		var anfang := orte.size()
		orte.append_array(lage * (daten[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		var quer := lage.basis.inverse().transposed()   # nicht gleichmäßig skaliert: Normalen brauchen die Umkehrung
		for n in (daten[Mesh.ARRAY_NORMAL] as PackedVector3Array):
			normalen.append((quer * n).normalized())
		if daten[Mesh.ARRAY_COLOR] != null:
			farben.append_array(daten[Mesh.ARRAY_COLOR])
		for e in (daten[Mesh.ARRAY_INDEX] as PackedInt32Array):
			ecken.append(anfang + e)
	var alles := []
	alles.resize(Mesh.ARRAY_MAX)
	alles[Mesh.ARRAY_VERTEX] = orte
	alles[Mesh.ARRAY_NORMAL] = normalen
	if farben.size() == orte.size():
		alles[Mesh.ARRAY_COLOR] = farben
	alles[Mesh.ARRAY_INDEX] = ecken
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, alles)
	return m


## Farbverlauf der Hitze: schwarz, Glut in der Farbe, hell, weißglühend. Ohne Farbe das echte Feuer.
static func glutverlauf(farbe := Color(0, 0, 0, 0)) -> GradientTexture1D:
	var k := farbe.to_html()
	if not _verlaeufe.has(k):
		var g := Gradient.new()
		if farbe.a <= 0.0:
			g.offsets = PackedFloat32Array([0.0, 0.18, 0.38, 0.62, 0.85, 1.0])
			g.colors = PackedColorArray([Color(0, 0, 0), Color(0.10, 0.012, 0.0), Color(0.75, 0.10, 0.008), Color(2.6, 0.75, 0.07),
				Color(5.5, 2.7, 0.6), Color(9.0, 6.6, 3.2)])
		else:
			var f := Color(farbe.r, farbe.g, farbe.b)
			g.offsets = PackedFloat32Array([0.0, 0.2, 0.45, 0.75, 1.0])
			g.colors = PackedColorArray([Color(0, 0, 0), _mal(f, 0.05), _mal(f, 0.55), _mal(f, 2.4), _mal(f.lerp(Color.WHITE, 0.6), 6.0)])
		var t := GradientTexture1D.new()
		t.use_hdr = true
		t.width = 128
		t.gradient = g
		_verlaeufe[k] = t
	return _verlaeufe[k]


static func _mal(f: Color, k: float) -> Color:
	return Color(f.r * k, f.g * k, f.b * k, f.a)


## Verlauf über das Leben eines Teilchens aus [Zeitpunkt, Farbe, …] (einmal je Name gebaut).
static func verlauf(name: String, werte: Array) -> Gradient:
	if not _verlaeufe.has(name):
		var g := Gradient.new()
		var zeiten := PackedFloat32Array()
		var farben := PackedColorArray()
		for i in range(0, werte.size(), 2):
			zeiten.append(float(werte[i]))
			farben.append(werte[i + 1])
		g.offsets = zeiten
		g.colors = farben
		_verlaeufe[name] = g
	return _verlaeufe[name]


## Größe über das Leben aus Punkten (Zeit, Wert).
static func kurve(punkte: Array[Vector2]) -> Curve:
	var k := str(punkte)
	if not _kurven.has(k):
		var c := Curve.new()
		for p in punkte:
			c.max_value = maxf(c.max_value, p.y)
		for p in punkte:
			c.add_point(p, 0.0, 0.0, Curve.TANGENT_LINEAR, Curve.TANGENT_LINEAR)
		_kurven[k] = c
	return _kurven[k]


## Teilt ShaderMaterials mit gleichen Werten (Teilchen brauchen kein eigenes). Schlüssel: Shader und Werte.
static func stoff(shader: Shader, werte: Dictionary) -> ShaderMaterial:
	var k := "%s|%s" % [shader.resource_path, str(werte)]
	if not _stoffe.has(k):
		_stoffe[k] = eigener_stoff(shader, werte)
	return _stoffe[k]


static func eigener_stoff(shader: Shader, werte: Dictionary) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = shader
	for name: String in werte:
		s.set_shader_parameter(name, werte[name])
	return s


## Glas voll Plasma in einer Farbe (Resonatoren, Ausbauteile): eigener Stoff, weil er mit seiner Waffe pulsiert (Uniforms kraft, stoss).
static func glas(farbe: Color, werte := {}) -> ShaderMaterial:
	var s := eigener_stoff(GLAS, {"rauschen": bild("rauschen"), "farbe": farbe, "art": maxi(Befall.REIHE.find(Befall.art_von(farbe)), 0),
		"kraft": 1.0, "stoss": 0.0})
	for name: String in werte:
		s.set_shader_parameter(name, werte[name])
	return s


static func steht(welt: Node) -> bool:
	return welt != null and is_instance_valid(welt) and welt.is_inside_tree()


static func _netzknoten(mesh: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.layers = EBENE
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return m


# --- Teilchen ------------------------------------------------------------------------------------------------------

## Teilchenstoß am Ort; räumt sich selbst weg. w: menge, dauer, tempo (Vector2 von…bis), richtung, streu (Grad), flach, schwer
## (Fall in m/s², negativ steigt er), bremse, gross (Vector2 von…bis), groesse (Kurve), farben (Gradient), radius (Kugel, aus der sie
## kommen), kasten (halbe Maße), schale (true: von der Oberfläche), zieh (radiale Beschleunigung), wirbel (tangential), dreh (Grad/s),
## strecken (Teilchen in Flugrichtung), stoss (0…1 gleichzeitig), fort (Sekunden, die er weiter ausstößt; sonst einmal),
## lokal (hängt am Knoten).
static func teilchen(welt: Node, ort: Vector3, mesh: Mesh, w: Dictionary) -> CPUParticles3D:
	if not steht(welt):
		return null
	var p := quelle(mesh, w)
	var dauer := p.lifetime
	var fort := float(w.get("fort", 0.0))
	welt.add_child(p)
	if p.local_coords:
		p.position = ort
	else:
		p.global_position = ort
	p.emitting = true
	var t := p.create_tween()
	if fort > 0.0:
		t.tween_interval(fort)
		t.tween_callback(p.set_emitting.bind(false))
	t.tween_interval(dauer * (2.0 if p.explosiveness < 0.9 else 1.0) + 0.15)
	t.tween_callback(p.queue_free)
	return p


## Teilchenquelle, die bleibt (Ventile, heiße Läufe): noch nicht im Baum und aus. Wer sie einhängt, startet sie mit restart() bzw. emitting.
## w wie teilchen; Netz und Werte von rauchwerte() oder funkenwerte().
static func quelle(mesh: Mesh, w: Dictionary) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var dauer := float(w.get("dauer", 0.6))
	var fort := float(w.get("fort", 0.0))
	p.one_shot = fort <= 0.0
	p.explosiveness = float(w.get("stoss", 1.0 if fort <= 0.0 else 0.0))
	p.amount = maxi(int(w.get("menge", 12)), 1)
	p.lifetime = dauer
	p.lifetime_randomness = float(w.get("ungleich", 0.35))
	p.mesh = mesh
	p.layers = EBENE
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	p.local_coords = bool(w.get("lokal", false))
	var tempo: Vector2 = w.get("tempo", Vector2(1.0, 3.0))
	p.direction = w.get("richtung", Vector3.UP)
	p.spread = float(w.get("streu", 180.0))
	p.flatness = float(w.get("flach", 0.0))
	p.initial_velocity_min = tempo.x
	p.initial_velocity_max = tempo.y
	p.gravity = w.get("schwerkraft", Vector3(0, -float(w.get("schwer", 9.8)), 0))
	var bremse := float(w.get("bremse", 0.0))
	p.damping_min = bremse * 0.7
	p.damping_max = bremse * 1.3
	var gross: Vector2 = w.get("gross", Vector2(0.7, 1.3))
	p.scale_amount_min = gross.x
	p.scale_amount_max = gross.y
	if w.has("groesse"):
		p.scale_amount_curve = w.groesse
	if w.has("farben"):
		p.color_ramp = w.farben
	if w.has("farbe"):
		p.color = w.farbe
	if w.has("kasten"):
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = w.kasten
	elif w.has("ring"):   # Vector2(innen, außen), Achse nach oben
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_inner_radius = (w.ring as Vector2).x
		p.emission_ring_radius = (w.ring as Vector2).y
		p.emission_ring_height = 0.02
	elif w.has("punkte"):
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
		p.emission_points = w.punkte
	elif w.has("radius"):
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE_SURFACE if w.get("schale", false) else CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = float(w.radius)
	if w.has("zieh"):
		p.radial_accel_min = float(w.zieh) * 0.7
		p.radial_accel_max = float(w.zieh) * 1.3
	if w.has("wirbel"):
		p.tangential_accel_min = float(w.wirbel) * 0.7
		p.tangential_accel_max = float(w.wirbel) * 1.3
	p.angle_min = -180.0 if w.get("drehen", true) else 0.0
	p.angle_max = 180.0 if w.get("drehen", true) else 0.0
	var dreh := float(w.get("dreh", 0.0))
	p.angular_velocity_min = -dreh
	p.angular_velocity_max = dreh
	p.particle_flag_align_y = bool(w.get("strecken", false))
	p.emitting = false   # sonst entstehen alle Teilchen schon beim Einhängen im Ursprung der Map, bevor p am Ort steht
	return p


static func _wolken_netz(stoff_da: ShaderMaterial) -> QuadMesh:
	var k := "quad|%d" % stoff_da.get_instance_id()
	if not _stoffe.has(k):
		var q := QuadMesh.new()
		q.size = Vector2.ONE * 2.0
		q.material = stoff_da
		_stoffe[k] = q
	return _stoffe[k]


## Rauch, beleuchtet von allem, was in der Nähe brennt. w wie teilchen, dazu farbe (Grundton), dichte, deckung, glut + glutfarbe
## (Feuer im Inneren), von/bis (Teil der Bildfolge), gegenlicht.
## gross = Radius in Metern am Ende.
static func rauch(welt: Node, ort: Vector3, w := {}) -> CPUParticles3D:
	var d := rauchwerte(w)
	return teilchen(welt, ort, d.netz, d)


## Alle Werte für teilchen() bzw. quelle(), dazu das Netz (Schlüssel netz).
static func rauchwerte(w := {}) -> Dictionary:
	var glut := float(w.get("glut", 0.0))
	var werte := {
		"licht_a": bild("rauch_a"), "licht_b": bild("rauch_b"),
		"dichte": snappedf(float(w.get("dichte", 1.0)), 0.05), "glut": snappedf(glut, 0.05),
		"weich": float(w.get("weich", 0.35)), "von": float(w.get("von", 0.0)), "bis": float(w.get("bis", 1.0)),
		"gegenlicht": float(w.get("gegenlicht", 1.6)), "nah": w.get("nah", Vector2(0.12, 0.55)),
	}
	if glut > 0.0:
		werte["glut_farben"] = glutverlauf(w.get("glutfarbe", Color(0, 0, 0, 0)))
	var grund: Color = w.get("farbe", Color(0.34, 0.33, 0.32))
	var alpha := float(w.get("deckung", 0.8))
	var d := {"menge": 6, "dauer": 1.8, "tempo": Vector2(0.2, 0.9), "schwer": -0.35, "bremse": 0.8, "gross": Vector2(0.35, 0.6), "dreh": 14.0,
		"groesse": kurve([Vector2(0, 0.35), Vector2(0.15, 0.7), Vector2(1, 1.0)]),
		"farben": verlauf("rauch%s%.2f" % [grund.to_html(), alpha], [0.0, Color(grund, 0.0), 0.05, Color(grund, alpha), 0.45, Color(grund, alpha * 0.7),
			1.0, Color(grund, 0.0)])}
	d.merge(w, true)
	d.erase("farbe")
	d["netz"] = _wolken_netz(stoff(WOLKE, werte))
	return d


## Dünner, weicher Rauch oder Staub (dunst.gdshader): Pulverdampf, Mauerstaub, Rauchfäden. w wie teilchen, dazu farbe, deckung, weich, nah,
## fetzen (wie stark er zerfranst). gross = Radius in Metern am Ende.
static func dunst(welt: Node, ort: Vector3, w := {}) -> CPUParticles3D:
	var d := dunstwerte(w)
	return teilchen(welt, ort, d.netz, d)


static func dunstwerte(w := {}) -> Dictionary:
	var grund: Color = w.get("farbe", Color(0.42, 0.41, 0.4))
	var alpha := float(w.get("deckung", 0.4))
	var d := {"menge": 5, "dauer": 1.2, "tempo": Vector2(0.2, 1.0), "schwer": -0.2, "bremse": 1.5, "gross": Vector2(0.15, 0.3), "dreh": 20.0,
		"groesse": kurve([Vector2(0, 0.2), Vector2(0.15, 0.55), Vector2(1, 1.0)]),
		"farben": verlauf("dunst%s%.2f" % [grund.to_html(), alpha], [0.0, Color(grund, 0.0), 0.04, Color(grund, alpha), 0.35, Color(grund, alpha * 0.65),
			1.0, Color(grund, 0.0)])}
	d.merge(w, true)
	d.erase("farbe")
	d["netz"] = _wolken_netz(stoff(DUNST, {"rauschen": bild("rauschen"), "weich": float(w.get("weich", 0.12)), "nah": w.get("nah", Vector2(0.15, 0.6)),
		"fetzen": float(w.get("fetzen", 1.0))}))
	return d


## Feuer mit Ruß, der ins Dunkle übergeht: brennt aus eigenem Licht, der Ruß wird beleuchtet. w wie rauch; kraft = Helligkeit.
static func feuer(welt: Node, ort: Vector3, w := {}) -> CPUParticles3D:
	var werte := {
		"licht_a": bild("feuer_a"), "licht_b": bild("feuer_b"),
		"dichte": snappedf(float(w.get("dichte", 0.9)), 0.05), "glut": snappedf(float(w.get("kraft", 1.6)), 0.05),
		"glut_farben": glutverlauf(w.get("glutfarbe", Color(0, 0, 0, 0))),
		"weich": float(w.get("weich", 0.25)), "von": float(w.get("von", 0.0)), "bis": float(w.get("bis", 1.0)),
	}
	var grund: Color = w.get("farbe", Color(0.16, 0.15, 0.14))
	var d := {"menge": 5, "dauer": 0.8, "tempo": Vector2(0.4, 1.6), "schwer": -1.2, "bremse": 1.5, "gross": Vector2(0.4, 0.7), "dreh": 20.0,
		"groesse": kurve([Vector2(0, 0.3), Vector2(0.12, 0.75), Vector2(1, 1.0)]),
		"farben": verlauf("feuer%s" % grund.to_html(), [0.0, Color(grund, 1.0), 0.6, Color(grund, 0.85), 1.0, Color(grund, 0.0)])}
	d.merge(w, true)
	d.erase("farbe")
	return teilchen(welt, ort, _wolken_netz(stoff(WOLKE, werte)), d)


## Leuchtende Schleier aus feinen Fäden (Seelen, Geister, verdampfende Resonanz). w wie teilchen, dazu farbe, kraft, deckung,
## schaerfe, von/bis. gross = Radius in Metern am Ende.
static func schleier(welt: Node, ort: Vector3, w := {}) -> CPUParticles3D:
	var werte := {"folge": bild("schleier"), "kraft": snappedf(float(w.get("kraft", 1.0)), 0.05), "weich": float(w.get("weich", 0.3)),
		"von": float(w.get("von", 0.0)), "bis": float(w.get("bis", 1.0)), "schaerfe": float(w.get("schaerfe", 1.0))}
	var f: Color = w.get("farbe", Color(0.75, 0.85, 1.0))
	var a := float(w.get("deckung", 0.8))
	var d := {"menge": 6, "dauer": 1.5, "tempo": Vector2(0.1, 0.6), "schwer": -0.4, "bremse": 0.6, "gross": Vector2(0.3, 0.6), "dreh": 18.0,
		"groesse": kurve([Vector2(0, 0.45), Vector2(0.2, 0.75), Vector2(1, 1.0)]),
		"farben": verlauf("schleier%s%.2f" % [f.to_html(), a], [0.0, Color(f, 0.0), 0.08, Color(f, a), 0.5, Color(f, a * 0.6), 1.0, Color(f, 0.0)])}
	d.merge(w, true)
	d.erase("farbe")
	return teilchen(welt, ort, _wolken_netz(stoff(SCHLEIER, werte)), d)


## Glühende Funken: Striche in Flugrichtung, die auskühlen. farbe leer = glühendes Eisen, sonst in der Farbe der Resonanz.
## w wie teilchen, dazu laenge, dicke (Meter), kraft.
static func funken(welt: Node, ort: Vector3, w := {}) -> CPUParticles3D:
	var d := funkenwerte(w)
	return teilchen(welt, ort, d.netz, d)


static func funkenwerte(w := {}) -> Dictionary:
	var laenge := snappedf(float(w.get("laenge", 0.16)), 0.01)
	var dicke := snappedf(float(w.get("dicke", 0.012)), 0.002)
	var k := "funke|%.2f|%.3f" % [laenge, dicke]
	if not _stoffe.has(k):
		var q := QuadMesh.new()
		q.size = Vector2(dicke, laenge)
		q.material = stoff(FUNKE, {"kraft": 1.0})
		_stoffe[k] = q
	var ramp: Gradient
	if w.has("farbe"):
		var f: Color = w.farbe
		ramp = verlauf("funke" + f.to_html(), [0.0, _mal(f.lerp(Color.WHITE, 0.7), 6.0), 0.2, _mal(f.lerp(Color.WHITE, 0.25), 4.5), 0.65, _mal(f, 1.6),
			1.0, _mal(f, 0.15)])
	else:
		ramp = verlauf("funke", [0.0, HEISS[0], 0.25, HEISS[1], 0.65, HEISS[2], 1.0, HEISS[3]])
	var d := {"menge": 14, "dauer": 0.55, "tempo": Vector2(2.0, 6.0), "schwer": 9.8, "bremse": 1.2, "gross": Vector2(0.35, 1.15), "strecken": true,
		"drehen": false, "farben": ramp, "groesse": kurve([Vector2(0, 0.5), Vector2(0.08, 1.0), Vector2(0.6, 0.75), Vector2(1, 0.1)])}
	d.merge(w, true)
	d.erase("farbe")
	d["netz"] = _stoffe[k]
	return d


## Trudelnde Flocken (Asche, Blattgold, Rost, Haut): beleuchtet, jede anders. w wie teilchen, dazu farbe, metall, rauheit,
## breit (Meter), glut + glutfarbe (glimmender Rand), trudeln (Umdrehungen).
static func flocken(welt: Node, ort: Vector3, w := {}) -> CPUParticles3D:
	var breit := snappedf(float(w.get("breit", 0.035)), 0.005)
	var s := stoff(FLOCKE, {"formen": bild("flocken"), "farbe": w.get("farbe", Color(0.10, 0.095, 0.09)), "metall": float(w.get("metall", 0.0)),
		"rauheit": float(w.get("rauheit", 0.9)), "glut": float(w.get("glut", 0.0)), "glut_farbe": w.get("glutfarbe", Color(1.0, 0.36, 0.08)),
		"trudeln": float(w.get("trudeln", 5.0))})
	var k := "flocke|%d|%.3f" % [s.get_instance_id(), breit]
	if not _stoffe.has(k):
		var q := QuadMesh.new()
		q.size = Vector2.ONE * breit
		q.material = s
		_stoffe[k] = q
	var d := {"menge": 14, "dauer": 1.8, "tempo": Vector2(0.4, 2.0), "schwer": 0.9, "bremse": 1.6, "gross": Vector2(0.4, 1.3), "drehen": false,
		"groesse": kurve([Vector2(0, 0.6), Vector2(0.1, 1.0), Vector2(0.75, 0.9), Vector2(1, 0.0)])}
	d.merge(w, true)
	d.erase("farbe")
	return teilchen(welt, ort, _stoffe[k], d)


## Stoff für Kristalle und ihre Scherben (kristall.gdshader). werte: glut, dunkel, puls, trudeln …
static func kristallstoff(farbe: Color, werte := {}) -> Dictionary:
	var d := {"farbe": farbe, "risse": bild("befall_singularitaet_glut")}
	d.merge(werte, true)
	return d


## Scherben fliegen und trudeln: je zwei Formen aus netze.glb. w wie teilchen, dazu farbe (Kristall) oder stoff (Material),
## breit (Meter), glut, formen (Namen der Netze), trudeln.
static func scherben(welt: Node, ort: Vector3, w := {}) -> Array[CPUParticles3D]:
	var aus: Array[CPUParticles3D] = []
	var formen: Array = w.get("formen", ["scherbe_%d" % (1 + randi() % 2), "scherbe_%d" % (3 + randi() % 2)])
	var breit := snappedf(float(w.get("breit", 0.08)), 0.01)
	var m: Material = w.get("stoff", null)
	if m == null:
		m = stoff(KRISTALL, kristallstoff(w.get("farbe", Color.WHITE), {"glut": float(w.get("glut", 1.0)), "trudeln": float(w.get("trudeln", 4.0)),
			"dichte": 5.0, "dunkel": float(w.get("dunkel", 0.03))}))
	var menge := int(w.get("menge", 12))
	for i in formen.size():
		var k := "scherbe|%d|%s|%.2f" % [m.get_instance_id(), formen[i], breit]
		if not _stoffe.has(k):
			_stoffe[k] = _skaliert(formen[i], breit, m)
		var d := {"dauer": 1.1, "tempo": Vector2(1.5, 5.0), "schwer": 9.8, "bremse": 0.4, "gross": Vector2(0.35, 1.25), "strecken": true, "drehen": false,
			"groesse": kurve([Vector2(0, 0.8), Vector2(0.08, 1.0), Vector2(0.8, 0.9), Vector2(1, 0.0)])}
		d.merge(w, true)
		d.erase("farbe")
		d["menge"] = maxi(ceili(float(menge) / formen.size()), 1)
		aus.append(teilchen(welt, ort, _stoffe[k], d))
	return aus


## Kopie eines Netzes aus netze.glb, um k skaliert, mit einem anderen Stoff (Teilchen kennen nur die Größe des Netzes).
static func _skaliert(form: String, k: float, m: Material) -> ArrayMesh:
	var daten := netzdaten(form)
	var v := (daten[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()   # sonst schrumpft der Vorrat mit
	for i in v.size():
		v[i] *= k
	daten[Mesh.ARRAY_VERTEX] = v
	var neu := ArrayMesh.new()
	neu.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, daten)
	neu.surface_set_material(0, m)
	return neu


# --- Bahnen und Blitze ------------------------------------------------------------------------------------------------

## Netz eines Bands aus einer oder mehreren Bahnen (je eine Liste von Punkten, dazu Breite am Anfang und am Ende). Der Shader dreht es
## zum Betrachter; seine wahre Breite steht im Stoff.
static func band(bahnen: Array, breiten: Array = []) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	for b in bahnen.size():
		var punkte: Array = bahnen[b]
		var zahl := punkte.size()
		if zahl < 2:
			continue
		var br: Vector2 = breiten[b] if b < breiten.size() else Vector2.ONE
		var ganz := 0.0
		for i in zahl - 1:
			ganz += (punkte[i] as Vector3).distance_to(punkte[i + 1])
		var weg := 0.0
		var start := v.size()
		for i in zahl:
			var p: Vector3 = punkte[i]
			var t := ((punkte[mini(i + 1, zahl - 1)] as Vector3) - (punkte[maxi(i - 1, 0)] as Vector3)).normalized()
			if i > 0:
				weg += p.distance_to(punkte[i - 1])
			var anteil := weg / maxf(ganz, 0.0001)
			v.append(p)
			v.append(p)
			n.append(t)
			n.append(t)
			uv.append(Vector2(weg, 0.0))
			uv.append(Vector2(weg, 1.0))
			var w := lerpf(br.x, br.y, anteil)
			uv2.append(Vector2(anteil, w))
			uv2.append(Vector2(anteil, w))
			if i > 0:
				var e := start + i * 2
				ix.append_array([e - 2, e - 1, e, e, e - 1, e + 1])
	var netz_neu := ArrayMesh.new()
	if v.is_empty():
		return netz_neu
	var daten := []
	daten.resize(Mesh.ARRAY_MAX)
	daten[Mesh.ARRAY_VERTEX] = v
	daten[Mesh.ARRAY_NORMAL] = n
	daten[Mesh.ARRAY_TEX_UV] = uv
	daten[Mesh.ARRAY_TEX_UV2] = uv2
	daten[Mesh.ARRAY_INDEX] = ix
	netz_neu.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, daten)
	netz_neu.custom_aabb = netz_neu.get_aabb().grow(0.25)
	return netz_neu


## Stoff einer Bahn. w: farbe, kernfarbe, breite (halbe Breite mit Hof, Meter), kern (Anteil), kraft, hof, unruhe, lauf, korn, spitz.
static func strahlstoff(w: Dictionary) -> ShaderMaterial:
	var f: Color = w.get("farbe", Color.WHITE)
	var d := {"farbe": f, "kernfarbe": w.get("kernfarbe", f.lerp(Color.WHITE, 0.65)), "rauschen": bild("rauschen"), "zufall": randf(), "leben": 1.0, "kraft": 6.0}   # leben und kraft setzen, sonst findet der Tween sie nicht
	for name in ["breite", "kern", "kraft", "hof", "unruhe", "lauf", "korn", "spitz", "schuss", "stueck", "leben"]:
		if w.has(name):
			d[name] = float(w[name])
	return eigener_stoff(STRAHL, d)


## Leuchtende Bahn in Weltkoordinaten entlang der Punkte, die in dauer zerfasert. w wie strahlstoff, dazu dauer, halten (Sekunden vor
## dem Verblassen), flug (Sekunden, die ein Lichtstück braucht, um sie entlangzufliegen).
static func strahl(welt: Node, punkte: Array, w := {}) -> MeshInstance3D:
	return strahlen(welt, [punkte], [], w)


## Mehrere Bahnen in einem Netz (ein Zeichenaufruf).
static func strahlen(welt: Node, bahnen: Array, breiten: Array, w := {}) -> MeshInstance3D:
	if not steht(welt):
		return null
	var s := strahlstoff(w)
	var m := _netzknoten(band(bahnen, breiten))
	m.material_override = s
	m.top_level = true
	welt.add_child(m)
	m.global_transform = Transform3D.IDENTITY
	verblassen(m, s, float(w.get("dauer", 0.2)), float(w.get("halten", 0.0)), float(w.get("flug", 0.0)), float(w.get("stueck", 0.25)))
	return m


## Lässt einen Knoten mit einem Stoff, der „leben“ kennt, verblassen und räumt ihn weg.
static func verblassen(m: Node3D, s: ShaderMaterial, dauer: float, halten := 0.0, flug := 0.0, stueck := 0.25) -> Tween:
	var t := m.create_tween()
	if flug > 0.0:
		s.set_shader_parameter("schuss", 0.0)
		t.tween_property(s, "shader_parameter/schuss", 1.0 + stueck, flug * (1.0 + stueck)).from(0.0)
		t.parallel()
	elif halten > 0.0:
		t.tween_interval(halten)
	# ein fliegendes Stück verblasst erst, wenn seine Spitze ankommt
	t.tween_property(s, "shader_parameter/leben", 0.0, maxf(dauer, 0.01)).from(1.0).set_ease(Tween.EASE_IN).set_delay(flug)
	t.tween_callback(m.queue_free)
	return t


## Bahn eines Blitzes von a nach b: Mittelpunkte werden immer feiner verschoben, wie ein echter Kanal (grob gebogen, fein zackig).
static func blitzbahn(a: Vector3, b: Vector3, z: RandomNumberGenerator, rauh := 0.17, fein := 0.09) -> Array[Vector3]:
	var punkte: Array[Vector3] = [a, b]
	var hub := a.distance_to(b) * rauh
	while punkte.size() < 65:
		if punkte[0].distance_to(punkte[1]) < fein and punkte.size() > 4:
			break
		var neu: Array[Vector3] = [punkte[0]]
		for i in punkte.size() - 1:
			var weg := punkte[i + 1] - punkte[i]
			var quer := weg.cross(Vector3(z.randf_range(-1, 1), z.randf_range(-1, 1), z.randf_range(-1, 1))).normalized()
			neu.append((punkte[i] + punkte[i + 1]) * 0.5 + quer * hub * z.randf_range(0.25, 1.0))
			neu.append(punkte[i + 1])
		punkte = neu
		hub *= 0.54
	return punkte


## Ein Blitz mit Ästen aus dem Vorrat, einen Meter „laenge“ lang entlang +y. [Netz] wird einmal gerechnet.
static func _blitznetz(laenge: float, nr: int, aeste: bool) -> ArrayMesh:
	var k := "%.2f|%d|%s" % [laenge, nr, aeste]
	if not _blitze.has(k):
		var z := RandomNumberGenerator.new()
		z.seed = hash(k)
		var haupt := blitzbahn(Vector3.ZERO, Vector3(0, laenge, 0), z, 0.15, 0.05 + laenge * 0.012)
		var bahnen := [haupt]
		var breiten := [Vector2(1.0, 0.85)]
		if aeste:
			for i in 3 + int(laenge * 1.5):
				var von := z.randi_range(int(haupt.size() * 0.08), int(haupt.size() * 0.85))
				var richtung := (haupt[mini(von + 3, haupt.size() - 1)] - haupt[von]).normalized()
				var seite := richtung.cross(Vector3(z.randf_range(-1, 1), z.randf_range(-1, 1), z.randf_range(-1, 1))).normalized()
				var weit := laenge * z.randf_range(0.10, 0.34)
				var ast := blitzbahn(haupt[von], haupt[von] + (richtung + seite * z.randf_range(0.5, 1.3)).normalized() * weit, z, 0.16, 0.04 + laenge * 0.012)
				bahnen.append(ast)
				breiten.append(Vector2(0.5, 0.06))
				if ast.size() > 6 and z.randf() < 0.6:
					var v2 := z.randi_range(2, ast.size() - 3)
					var seite2 := seite.cross(richtung).normalized() * (1.0 if z.randf() < 0.5 else -1.0)
					bahnen.append(blitzbahn(ast[v2], ast[v2] + (richtung + seite2 + seite * 0.4).normalized() * weit * 0.45, z, 0.18, 0.04 + laenge * 0.012))
					breiten.append(Vector2(0.28, 0.04))
		_blitze[k] = band(bahnen, breiten)
	return _blitze[k]


## Verästelter Blitz von a nach b, der wie ein echter mehrmals nachzuckt und violettblau verglimmt. w: farbe, breite (Meter, mit Hof),
## kraft, dauer, aeste (true), zucken (Zahl der Neuzündungen).
static func blitz(welt: Node, a: Vector3, b: Vector3, w := {}) -> MeshInstance3D:
	var weg := b - a
	var laenge := weg.length()
	if not steht(welt) or laenge < 0.02:
		return null
	var nah := 0
	for i in BLITZ_LAENGEN.size():
		if absf(log(laenge / float(BLITZ_LAENGEN[i]))) < absf(log(laenge / float(BLITZ_LAENGEN[nah]))):
			nah = i
	var grund: float = BLITZ_LAENGEN[nah]
	var aeste: bool = w.get("aeste", true)
	var f: Color = w.get("farbe", Color(0.5, 0.85, 1.0))
	var kraft := float(w.get("kraft", 9.0))
	var s := strahlstoff({"farbe": f, "kernfarbe": f.lerp(Color.WHITE, 0.75), "breite": float(w.get("breite", 0.07)), "kern": 0.13, "kraft": kraft,
		"hof": float(w.get("hof", 0.55)), "unruhe": 0.45, "lauf": 9.0, "korn": 1.2})
	var m := _netzknoten(_blitznetz(grund, randi() % BLITZ_ARTEN, aeste))
	m.material_override = s
	m.top_level = true
	welt.add_child(m)
	var basis := Schussspur.basis_zu(weg) * Basis(Vector3.UP, randf() * TAU)
	m.global_transform = Transform3D(basis.scaled_local(Vector3.ONE * (laenge / grund)), a)
	var dauer := float(w.get("dauer", 0.22))
	var zucken := int(w.get("zucken", 2 if dauer > 0.12 else 0))
	var t := m.create_tween()
	var stueck := dauer / (zucken + 1.6)
	for i in zucken + 1:
		# zünden: hell, sofort auf ein Glimmen herunter, dann neu durch denselben Kanal (oder eine andere Form)
		t.tween_property(s, "shader_parameter/kraft", kraft * 0.12, stueck * 0.85).from(kraft * (1.0 if i == 0 else randf_range(0.5, 0.9))).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		if i < zucken:
			t.tween_callback(_neu_zuenden.bind(m, grund, aeste, basis, laenge / grund))
	t.tween_property(s, "shader_parameter/leben", 0.0, stueck * 0.8).from(1.0)
	t.tween_callback(m.queue_free)
	return m


static func _neu_zuenden(m: MeshInstance3D, grund: float, aeste: bool, basis: Basis, k: float) -> void:
	if randf() < 0.5:
		m.mesh = _blitznetz(grund, randi() % BLITZ_ARTEN, aeste)
		m.global_basis = (basis * Basis(Vector3.UP, randf() * TAU)).scaled_local(Vector3.ONE * k)


# --- Druckwellen -------------------------------------------------------------------------------------------------------

static var _brechungen: Array[Node] = []       ## laufende Wellen, die das Bild dahinter verziehen
const MAX_BRECHUNGEN := 3


## Darf noch ein Effekt das Bild hinter sich verziehen? Der Renderer kopiert dafür das ganze Bild: nur auf hohen Grafikstufen und
## nur für die großen Momente (Implosion, Explosion, Sonderschuss), nie je Schuss.
static func brechung_frei() -> bool:
	_brechungen = Effekte.lebende(_brechungen)
	return Steuerung.grafik_stufe <= Grafik.HOCH and _brechungen.size() < MAX_BRECHUNGEN


static var _wellen_netz: PlaneMesh
static var _kugel_netz: SphereMesh


## Druckwelle quer zur achse, die von radius.x auf radius.y (Meter) läuft. w: farbe, dauer, dicke, kraft, schweif, brechung (etwa 0,02:
## die Luft verzieht das Bild; ohne Angabe leuchtet sie nur).
static func welle(welt: Node, ort: Vector3, achse: Vector3, radius: Vector2, w := {}) -> MeshInstance3D:
	if not steht(welt):
		return null
	if _wellen_netz == null:
		_wellen_netz = PlaneMesh.new()
		_wellen_netz.size = Vector2.ONE * 2.0
	var d := {"farbe": w.get("farbe", Color.WHITE), "rauschen": bild("rauschen"), "zufall": randf(), "leben": 1.0}
	for name in ["dicke", "kraft", "brechung", "schweif"]:
		if w.has(name):
			d[name] = float(w[name])
	var luft := float(w.get("brechung", 0.0)) > 0.0 and brechung_frei()
	if not luft:
		d.erase("brechung")
	var s := eigener_stoff(WELLE_LUFT if luft else WELLE, d)
	var m := _netzknoten(_wellen_netz)
	m.material_override = s
	welt.add_child(m)
	if luft:
		_brechungen.append(m)
	m.global_transform = Transform3D(Schussspur.basis_zu(achse), ort)
	var dauer := float(w.get("dauer", 0.4))
	m.scale = Vector3.ONE * maxf(radius.x, 0.001)
	var t := m.create_tween().set_parallel()
	t.tween_property(m, "scale", Vector3.ONE * maxf(radius.y, 0.001), dauer).set_ease(w.get("ease", Tween.EASE_OUT)).set_trans(w.get("trans", Tween.TRANS_CUBIC))
	t.tween_property(s, "shader_parameter/leben", 0.0, dauer).from(1.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.chain().tween_callback(m.queue_free)
	return m


## Kugel aus verdichteter Luft, die nach außen (oder mit radius.y < radius.x nach innen) läuft und das Bild dahinter staucht.
static func druckkugel(welt: Node, ort: Vector3, radius: Vector2, w := {}) -> MeshInstance3D:
	if not steht(welt) or not brechung_frei():
		return null
	if _kugel_netz == null:
		_kugel_netz = SphereMesh.new()
		_kugel_netz.radius = 1.0
		_kugel_netz.height = 2.0
		_kugel_netz.radial_segments = 40
		_kugel_netz.rings = 20
	var s := eigener_stoff(DRUCKKUGEL, {"farbe": w.get("farbe", Color.WHITE), "rauschen": bild("rauschen"), "brechung": float(w.get("brechung", 0.05)),
		"kraft": float(w.get("kraft", 0.6)), "leben": 1.0})
	var m := _netzknoten(_kugel_netz)
	m.material_override = s
	welt.add_child(m)
	m.global_position = ort
	_brechungen.append(m)
	m.scale = Vector3.ONE * maxf(radius.x, 0.001)
	var dauer := float(w.get("dauer", 0.3))
	var t := m.create_tween().set_parallel()
	t.tween_property(m, "scale", Vector3.ONE * maxf(radius.y, 0.001), dauer).set_ease(w.get("ease", Tween.EASE_OUT)).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(s, "shader_parameter/leben", 0.0, dauer).from(1.0).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(m.queue_free)
	return m


# --- Rückstände -------------------------------------------------------------------------------------------------------

## Brandfleck auf Boden oder Wand: brand_blitz (cyan), brand_sog (violett), brand_uhr (gold), brand_russ (ohne Glut). Glüht frisch in
## der Farbe seiner Resonanz nach, bleibt eine Weile und verblasst. w: breit (Meter), kraft, kuehlen (Sekunden), bleibt, deckung.
static func brandfleck(welt: Node, ort: Vector3, normale: Vector3, name: String, w := {}) -> Decal:
	if not steht(welt):
		return null
	var breit := float(w.get("breit", 1.6))
	var d := Decal.new()
	d.texture_albedo = bild(name)
	if ResourceLoader.exists(ORDNER + name + "_glut.webp"):
		d.texture_emission = bild(name + "_glut")
	d.size = Vector3(breit, 0.6, breit)
	d.upper_fade = 0.1
	d.lower_fade = 0.1
	d.normal_fade = 0.6   # nicht an Wandfüßen und Möbeln hochlaufen
	d.cull_mask = 0xFFFFF & ~Zombie.EBENE_ZOMBIE & ~2   # nicht auf Zombies, Hände und Waffe
	d.modulate = Color(1, 1, 1, float(w.get("deckung", 1.0)))
	d.emission_energy = float(w.get("kraft", 4.0))
	d.distance_fade_enabled = true
	d.distance_fade_begin = 22.0
	d.distance_fade_length = 6.0
	welt.add_child(d)
	d.global_position = ort
	var y := normale.normalized() if normale.length_squared() > 0.01 else Vector3.UP
	d.global_basis = Schussspur.basis_zu(y) * Basis(Vector3.UP, randf() * TAU)
	var t := d.create_tween()
	t.tween_property(d, "emission_energy", 0.0, float(w.get("kuehlen", 1.8))).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_interval(float(w.get("bleibt", 9.0)))
	t.tween_property(d, "modulate:a", 0.0, 1.6)
	t.tween_callback(d.queue_free)
	_flecken = Effekte.lebende(_flecken)
	_flecken.append(d)
	while _flecken.size() > MAX_FLECKEN:
		var alt: Node = _flecken.pop_front()
		if is_instance_valid(alt):
			alt.queue_free()
	return d


## Brandflecken in einem Kasten der Welt weg (Effekte.spuren_wischen).
static func flecken_wischen(kasten: AABB) -> void:
	_flecken = Effekte.lebende(_flecken)
	for f in _flecken:
		if kasten.grow(0.3).has_point((f as Node3D).global_position):
			f.queue_free()
