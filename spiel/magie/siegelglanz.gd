extends RefCounted
## Zeichen der sechs Schacht-Artefakte am Treffer, je Siegel ein Netz aus Kristallen bzw. Eisen (einmal gebaut): Dornenkrone, Froststern,
## geborstene Schienen, Sendemasten, Brustpanzer, Sündenstern. Dazu fällt höchstens eine Wolke Teilchen ab, gedrosselt für schnelle Waffen.
## „Eispanzer“ friert einen Zombie ein und zerspringt am Ende.

const PAUSE := 5                ## Physikbilder zwischen zwei Teilchenwolken

static var netze := {}
static var _zuletzt := 0


## Ein Kristall vom Fuß zur Spitze, r Meter dick, in das Netz gelegt (Eckfarbe: Höhe und Zufall für kristall.gdshader).
static func _kristall(s: SurfaceTool, fuss: Vector3, spitze: Vector3, r: float, nr: int) -> void:
	var b := Schussspur.basis_zu(spitze - fuss) * Basis(Vector3.UP, nr * 1.9)
	s.append_from(Effektwerk.netz("kristall_%d" % (1 + nr % 3)), 0, Transform3D(b.scaled_local(Vector3(r / 0.15, fuss.distance_to(spitze), r / 0.15)), fuss))


static func _netz(id: String) -> ArrayMesh:
	if netze.has(id):
		return netze[id]
	var s := SurfaceTool.new()
	var z := RandomNumberGenerator.new()
	z.seed = hash(id)
	for i in 14:
		var d := Vector3.RIGHT.rotated(Vector3.UP, TAU * (i + z.randf_range(-0.3, 0.3)) / 14.0)
		var h := z.randf()
		match id:
			"Eispanzer":
				_kristall(s, d * 0.34 + Vector3(0, z.randf_range(-0.05, 0.75), 0), d * z.randf_range(0.42, 0.62) + Vector3.UP * (0.6 + 1.15 * h), 0.1 + 0.05 * h, i)
			"Null Kelvin":
				var strahl := Vector3(d.x, z.randf_range(-0.9, 0.9), d.z).normalized()
				_kristall(s, strahl * 0.03, strahl * (0.2 + h * 0.5), 0.035 + 0.02 * h, i)
			"Vesper IX":   # Dornenkrone: Die Dornen lehnen nach innen und außen
				_kristall(s, d * 0.34, d * (0.22 if i % 2 else 0.6) + Vector3.UP * (0.1 + h * 0.3), 0.028, i)
			"Entgleisung":
				var p := Vector3(0.2 if i % 2 else -0.2, z.randf_range(-0.12, 0.12), i * 0.07 - 0.5)
				_kristall(s, p, p + Vector3(z.randf_range(-0.18, 0.18), h * 0.3, 0.45), 0.026, i)
			"Sender 03:12":
				_kristall(s, d * (0.12 + 0.3 * h), d * (0.12 + 0.3 * h) + Vector3.UP * (0.15 + h * 0.5), 0.02, i)
			"Titanenherz":
				_kristall(s, d * 0.12, d * (0.45 + 0.3 * h) + Vector3.UP * (h - 0.4) * 0.3, 0.075, i)
			"Erbsünde":
				var w := TAU * i / 14.0
				var stern := Vector3(cos(w), sin(w), 0)
				_kristall(s, stern * 0.04, stern * (0.78 if i % 7 == 0 else 0.5 if i % 2 == 0 else 0.26), 0.03, i)
	netze[id] = s.commit()
	return netze[id]


static func _stoff(id: String, farbe: Color) -> ShaderMaterial:
	var eisen := {"rauschen": Effektwerk.bild("rauschen"), "metall": 1.0, "korn": 7.0}
	match id:
		"Entgleisung", "Titanenherz":
			eisen.merge({"farbe": Knall.EISEN, "rauheit": 0.4, "hitze": 0.5})
			return Effektwerk.eigener_stoff(Knall.BROCKEN, eisen)
		"Erbsünde":
			eisen.merge({"farbe": Color(0.9, 0.62, 0.24), "rauheit": 0.24, "hitze": 0.4})
			return Effektwerk.eigener_stoff(Knall.BROCKEN, eisen)
	var eis := id == "Eispanzer" or id == "Null Kelvin"
	return Effektwerk.eigener_stoff(Effektwerk.KRISTALL, Effektwerk.kristallstoff(farbe, {"glut": 0.18 if eis else 0.45, "dunkel": 0.2 if eis else 0.1, "stoss": 0.3 if eis else 0.45, "dichte": 4.0}))


static func zeigen(welt: Node, id: String, ort: Vector3, farbe: Color, dauer: float, faktor: float, richtung: Vector3) -> void:
	var stoff := _stoff(id, farbe)
	var m := MeshInstance3D.new()
	m.mesh = _netz(id)
	m.material_override = stoff
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_meta(&"siegel", id)
	welt.add_child(m)
	m.global_position = ort
	m.rotation.y = atan2(richtung.x, richtung.z)
	if id != "Eispanzer" and id != "Entgleisung":
		m.rotation.z = randf_range(-0.5, 0.5)
	m.scale = Vector3.ONE * 0.06
	var t := m.create_tween()
	t.tween_property(m, "scale", Vector3.ONE * faktor, 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	var glut := "hitze" if stoff.shader == Knall.BROCKEN else "stoss"
	t.parallel().tween_property(stoff, "shader_parameter/" + glut, 0.0, maxf(dauer - 0.05, 0.1))
	t.tween_property(m, "scale", Vector3.ONE * 0.01, 0.16).set_delay(maxf(0, dauer - 0.29)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(m.queue_free)
	if id == "Eispanzer":
		Knall.spaeter(welt, dauer, Effektwerk.scherben.bind(welt, ort + Vector3(0, 0.9, 0), {"farbe": farbe, "menge": 22, "breit": 0.13, "kasten": Vector3(0.3, 0.6, 0.3), "glut": 0.18, "dunkel": 0.2,
			"tempo": Vector2(0.8, 3.4)}))
	var jetzt := Engine.get_physics_frames()
	if id != "Eispanzer" and absi(jetzt - _zuletzt) < PAUSE:
		return
	_zuletzt = jetzt
	match id:
		"Eispanzer", "Null Kelvin":   # kalter Dunst fällt zu Boden
			Effektwerk.rauch(welt, ort + Vector3(0, 0.4 if id == "Eispanzer" else 0.0, 0), {"menge": 4, "dauer": 1.3, "radius": 0.25, "tempo": Vector2(0.2, 0.9), "schwer": 0.7, "gross": Vector2(0.25, 0.5), "farbe": Color(0.6, 0.72, 0.78), "deckung": 0.3, "von": 0.25})
		"Vesper IX":
			Effektwerk.rauch(welt, ort, {"menge": 3, "dauer": 0.9, "tempo": Vector2(0.2, 0.9), "gross": Vector2(0.18, 0.34), "farbe": Color(0.22, 0.01, 0.02), "deckung": 0.6, "gegenlicht": 2.2})
		"Entgleisung":
			Effektwerk.funken(welt, ort, {"menge": 18, "richtung": richtung + Vector3(0, 0.4, 0), "streu": 35.0, "tempo": Vector2(3.0, 9.0), "laenge": 0.22, "dicke": 0.014})
		"Sender 03:12":
			Effektwerk.blitz(welt, ort + Vector3(0, 0.1, 0), ort + Vector3(randf_range(-0.4, 0.4), 0.8, randf_range(-0.4, 0.4)), {"farbe": farbe, "breite": 0.035, "dauer": 0.24})
		"Titanenherz":
			Knall.feuerball(welt, ort, {"menge": 2, "dauer": 0.5, "tempo": Vector2(0.3, 1.2), "gross": Vector2(0.3, 0.5)})
		"Erbsünde":
			Effektwerk.flocken(welt, ort, {"menge": 12, "tempo": Vector2(0.6, 2.6), "breit": 0.03, "farbe": Color(0.95, 0.66, 0.24), "metall": 1.0, "rauheit": 0.28, "dauer": 1.4})
