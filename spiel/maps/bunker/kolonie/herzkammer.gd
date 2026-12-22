class_name Herzkammer
extends Koloniebau
## Herzkammer (falscher Raum, Raumvorrat.TRAEUME, Bauplatz des Lohnbüros): Der Raum lebt. Man steht in einem Brustkorb,
## über einem das Rückgrat, links und rechts Rippenbögen, am Ende hängt das große Herz an Strängen von der Decke. Sein
## Schlag läuft als Glut durch die Adern der Wände (Herzschlag, fleisch.gdshader), die Tür von innen ist ein Maul.
## Das Bodengitter in der Raummitte und ein Weg von gut zwei Metern rund um das Herz bleiben frei.

const GLUT_ADER := Color(1.0, 0.24, 0.06)
const KALT := Color(0.42, 0.62, 0.95)
## Rippenbögen: x von der Raummitte aus (wie RIPPEN_X in blender/bunker/raumtausch.py)
const RIPPEN := [6.0, 4.0, 2.0, 0.0, -2.0, -4.2, -6.3]
## Das Herz: Mitte (Meter ab West- und Nordwand, Höhe)
const HERZ := Vector3(4.5, 2.45, 6.3)
const BILDER := "res://assets/kolonie/"

static var _werk := {}       ## Stoffe der Kammer, einmal gebaut


## Fleisch je Ort: „wand“ (Wände, Decke, Rippensehnen), „boden“ (mehr Fels, dunkler), „herz“ (eigener Raum, zuckt).
static func fleisch(art: String) -> ShaderMaterial:
	if not _werk.has(art):
		var m := ShaderMaterial.new()
		m.shader = preload("res://maps/bunker/kolonie/fleisch.gdshader")
		m.set_shader_parameter("form", load(BILDER + "fleisch_form.png"))
		m.set_shader_parameter("relief", load(BILDER + "fleisch_normal.png"))
		m.set_shader_parameter("stein", Stoffe.textur(Stoffe.rauschen(0.02, 5, 303),
			Stoffe.verlauf([Color(0.07, 0.06, 0.06), Color(0.2, 0.17, 0.165), Color(0.29, 0.25, 0.24)], [0.1, 0.55, 0.95])))
		match art:
			"wand":
				m.set_shader_parameter("atem", 0.045)
			"boden":
				m.set_shader_parameter("fels", 0.72)
				m.set_shader_parameter("hoch", Color(0.42, 0.13, 0.1))
				m.set_shader_parameter("leuchten", 1.7)
				m.set_shader_parameter("kachel", 4.6)
				m.set_shader_parameter("relief_staerke", 0.5)
			"kokon":
				m.set_shader_parameter("fels", 0.0)
				m.set_shader_parameter("lokal", 1.0)
				m.set_shader_parameter("kachel", 1.6)
				m.set_shader_parameter("glut", Color(1.0, 0.36, 0.09))
				m.set_shader_parameter("leuchten", 0.5)
				m.set_shader_parameter("schein", 3.2)
				m.set_shader_parameter("sack", 1.0)
			"herz":
				m.set_shader_parameter("fels", 0.0)
				m.set_shader_parameter("lokal", 1.0)
				m.set_shader_parameter("kachel", 2.3)
				m.set_shader_parameter("hoch", Color(0.62, 0.13, 0.1))
				m.set_shader_parameter("leuchten", 1.1)
				m.set_shader_parameter("schein", 0.55)
				m.set_shader_parameter("zucken", 0.035)
		_werk[art] = m
	return _werk[art]


static func knochen() -> StandardMaterial3D:
	if not _werk.has("knochen"):
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.46, 0.36, 0.28)
		m.albedo_texture = Stoffe.textur(Stoffe.rauschen(0.012, 5, 611), Stoffe.verlauf([Color(0.5, 0.3, 0.25), Color(0.76, 0.6, 0.5), Color(1.0, 0.94, 0.84)], [0.1, 0.5, 0.95]))
		m.vertex_color_use_as_albedo = true
		m.normal_enabled = true
		m.normal_texture = Stoffe.textur(Stoffe.rauschen(0.06, 4, 612), null, true)
		m.normal_scale = 0.7
		m.roughness = 0.34
		m.metallic_specular = 0.6
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.8
		_werk["knochen"] = m
	return _werk["knochen"]


## Wandgestaltung wie Bunker._stil, dazu boden (Material des Bodens).
static func stil() -> Dictionary:
	return {"wand": fleisch("wand"), "sockel": null, "hoehe": 0.0, "streifen": false, "band": GLUT_ADER, "decke": fleisch("wand"), "boden": fleisch("boden")}


func alles() -> void:
	_in("lohnbuero")
	var adern := leucht("herzader", Color(1.0, 0.17, 0.035), 1.5)
	var stoffe := {"fleisch": fleisch("wand"), "knochen": knochen(), "leucht-ader": adern}
	var m := _mitte()
	# Haut des Raums; in den runden Ecken steht sie weit vor der Wand, dort hält eine Schräge den Spieler ab
	_req("herzkammer_haut", m, 0.0, stoffe, false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ecke: Vector3 in [_ort(0.42, 0, 0.42), _ort(-0.42, 0, 0.42), _ort(0.42, 0, -0.42), _ort(-0.42, 0, -0.42)]:
		_klotz(ecke, Vector3(1.0, 3.0, 1.0), 45.0)
	# Brustkorb: Rippen in zwei Zügen, darüber das Rückgrat bis zum Herzen
	var nord := []
	var sued := []
	for i in RIPPEN.size():
		var gross := Vector3(1.0 + 0.08 * sin(i * 2.4), 1.0, 1.0)
		nord.append(_lage(m + Vector3(RIPPEN[i], 0, 0), 0.0, gross))
		sued.append(_lage(m + Vector3(float(RIPPEN[i]) + 0.12 * sin(i * 1.7), 0, 0), 0.0, gross))
		for s: float in [-1.0, 1.0]:
			_klotz(m + Vector3(float(RIPPEN[i]) + 0.75, 0, s * 5.85), Vector3(0.45, 2.0, 0.55))
	_viele_req("herzkammer_rippe_n", nord, stoffe, true)
	_viele_req("herzkammer_rippe_s", sued, stoffe, true)
	var wirbel := []
	for i in 14:
		wirbel.append(Transform3D(Basis(Vector3.RIGHT, 0.12 * sin(i * 2.1)) * Basis(Vector3.BACK, 0.05 * sin(i * 1.3)), _ort(0.9 + i * 1.02, 4.2, 6.3 + 0.05 * sin(i * 1.9))))
	_viele_req("herzkammer_wirbel", wirbel, stoffe, true)
	# Das Herz über seinem Wurzelstock
	var h := _ort(HERZ.x, HERZ.y, HERZ.z)
	_req("herzkammer_straenge", h, 0.0, stoffe, false).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_req("herzkammer_wurzel", Vector3(h.x, _y, h.z), 0.0, stoffe, false)
	_klotz(Vector3(h.x, _y, h.z), Vector3(1.9, 4.0, 1.9))
	var schlag := Herzschlag.new()
	schlag.name = "Herzschlag"
	schlag.position = h
	bau.wurzel.add_child(schlag)
	bunker.anker["herzschlag"] = schlag
	var herz := Requisit.teil("herzkammer_herz", {"fleisch": fleisch("herz"), "leucht-ader": adern}, bau.ebene)
	herz.rotation.y = deg_to_rad(90.0)
	herz.scale = Vector3(1.28, 1.14, 1.28)
	schlag.add_child(herz)
	# Licht: Glut vor und hinter dem Herzen, ein kalter Schimmer am Eingang
	var vorn := _schein(h + Vector3(2.3, 0.1, 0.5), Color(1.0, 0.42, 0.2), 6.0, 15.0)
	licht._schatten(vorn, true)
	var hinten := _schein(h + Vector3(-2.6, 0.1, 0), Color(1.0, 0.5, 0.2), 15.0, 7.5)
	var spalte := _schein(Vector3(h.x, _y + 0.75, h.z), Color(1.0, 0.42, 0.14), 2.0, 3.2)
	schlag.einrichten(herz, [vorn, hinten, spalte] as Array[Light3D], [fleisch("wand"), fleisch("boden"), fleisch("herz"), fleisch("kokon")] as Array[ShaderMaterial], adern)
	_schein(_ort(-2.2, 2.3, 6.3), KALT, 5.0, 8.5)
	_schein(_ort(8.4, 0.45, 6.3), Color(1.0, 0.45, 0.18), 1.6, 4.5)      # aus dem Bodengitter: Wer heraufsteigt, steht im Licht
	_schein(_ort(8.6, 2.2, 1.7), KALT, 2.6, 6.5)
	_schein(_ort(8.0, 1.6, 10.6), Color(1.0, 0.34, 0.16), 3.0, 7.0)
	# Kokons zwischen den Rippen, Dornen und Kristall am Fuß der Wände
	for k: Array in [["n", 6.7, 1.0], ["s", 9.0, 1.05], ["n", 11.1, 0.92], ["s", 4.6, 0.95]]:
		_req("herzkammer_kokon", _wand(k[0], k[1]), _dreh(_normale(k[0])), {"fleisch": fleisch("wand"), "glut": fleisch("kokon")}, true, Vector3.ONE * float(k[2]),
			AABB(Vector3(-0.6, 0, 0), Vector3(1.2, 2.6, 0.6))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var dornen := []
	for k: Array in [["n", 4.4, 0.8], ["s", 6.7, 0.85], ["n", 8.9, 0.75], ["s", 11.2, 0.8], ["w", 3.4, 1.15], ["w", 9.2, 1.1], ["w", 6.3, 1.0]]:
		dornen.append(_lage(_wand(k[0], k[1]) + _normale(k[0]) * 0.2, _dreh(_normale(k[0])), Vector3.ONE * float(k[2])))
	_viele_req("herzkammer_dorn", dornen, stoffe, true)
