class_name Waffenoptik
extends RefCounted
## Veredelt die Waffenmodelle beim Laden: Rundungen werden weich schattiert (Läufe, Griffe, Kolben wirken rund statt
## kantig, harte Kanten bleiben hart), dazu der Werkstoff aus waffenstahl.gdshader: brünierter Stahl, geöltes Holz, Griffleder
## und Lack aus dem gemeinsamen Atlas, mit blanken Kanten, Kratzern, Fingerabdrücken und Dreck in den Ecken. Den Lack färbt die
## gewählte Lackierung (Steuerung.herausforderungen). Netz und Stoff entstehen je Waffe und Lackierung einmal und werden geteilt.

const KANTE_GRAD := 50.0       ## Flächen, die flacher aufeinandertreffen, gehen weich ineinander über
const BUNKERSTAHL := "res://assets/waffen/bunkerstahl/"

static var _netze: Dictionary = {}    ## Kennung → ArrayMesh
static var _stoffe: Dictionary = {}   ## Kennung → Material


## Tauscht Netz und Stoff aller Netze im Modell gegen die veredelte Fassung.
static func veredeln(modell: Node3D, kennung: String) -> void:
	var nr := 0
	for k in modell.find_children("*", "MeshInstance3D", true, false):
		var netz := k as MeshInstance3D
		if netz.mesh == null:
			continue
		var name := "%s#%d" % [kennung, nr]
		nr += 1
		if not _netze.has(name) or _netze[name].get_meta("lack", "") != lackierung(kennung):
			_netze[name] = geglaettet(netz.mesh, kennung)
			_netze[name].set_meta("lack", lackierung(kennung))
		netz.mesh = _netze[name]


const STAHL := preload("res://waffen/waffenstahl.gdshader")
const STOFFE := "res://assets/waffen/stoffe/"
const EIGENE := (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
const FERN := 9.0             ## Abstand für Seiten ohne scharfe Kante


## Das Netz mit weichen Normalen an flachen Kanten, Abständen zu den scharfen Kanten und veredeltem Stoff. Flächen und UVs bleiben gleich.
static func geglaettet(mesh: Mesh, kennung: String) -> ArrayMesh:
	var neu := ArrayMesh.new()
	neu.resource_name = mesh.resource_name
	for f in mesh.get_surface_count():
		var felder := mesh.surface_get_arrays(f)
		if f > 0:
			neu.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, felder)
			neu.surface_set_material(f, mesh.surface_get_material(f))
			continue
		felder[Mesh.ARRAY_NORMAL] = weiche_normalen(felder[Mesh.ARRAY_VERTEX], felder[Mesh.ARRAY_NORMAL],
			felder[Mesh.ARRAY_INDEX], KANTE_GRAD)
		felder[Mesh.ARRAY_TEX_UV2] = _motiv_uv(felder, kennung, mesh.get_aabb())
		_kanten_anlegen(felder)
		neu.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, felder, [], {}, EIGENE)
		neu.surface_set_material(f, stoff(mesh.surface_get_material(f), kennung))
	return neu


## Dasselbe für die Nahkampfwaffen: alle Flächen liegen auf dem gemeinsamen Atlas, keine Lackierung. Jede Fläche bekommt ihren Stoff
## einmal; wer die Schneide blutig machen will, nimmt sich eine Kopie davon (Uniform blut).
static func hiebwaffe(mesh: Mesh, id: String) -> ArrayMesh:
	var name := "hieb#" + id
	if not _netze.has(name):
		var neu := ArrayMesh.new()
		for f in mesh.get_surface_count():
			var felder := mesh.surface_get_arrays(f)
			var index := PackedInt32Array() if felder[Mesh.ARRAY_INDEX] == null else felder[Mesh.ARRAY_INDEX] as PackedInt32Array
			felder[Mesh.ARRAY_NORMAL] = weiche_normalen(felder[Mesh.ARRAY_VERTEX], felder[Mesh.ARRAY_NORMAL], index, KANTE_GRAD)
			_kanten_anlegen(felder)
			neu.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, felder, [], {}, EIGENE)
			var alt := mesh.surface_get_material(f)
			var art := alt.resource_name if alt else ""
			if not _stoffe.has("hieb#" + art):
				var s := _stahlstoff()
				s.resource_name = art
				s.set_shader_parameter("kanten", 1.0)
				s.set_shader_parameter("blut", 0.0)
				_stoffe["hieb#" + art] = s
			neu.surface_set_material(f, _stoffe["hieb#" + art])
		_netze[name] = neu
	return _netze[name]


## Zerlegt das Netz in einzelne Dreiecke und gibt jeder Ecke ihren Abstand zu den drei Seiten mit: CUSTOM0 zu vorspringenden scharfen
## Kanten (dort ist der Stahl blank gerieben), CUSTOM1 zu einspringenden (dort sammelt sich Dreck). So kennt der Shader an jedem Punkt
## die Entfernung zur nächsten Kante. Seiten, die flach weitergehen, bekommen FERN.
static func _kanten_anlegen(felder: Array) -> void:
	var orte: PackedVector3Array = felder[Mesh.ARRAY_VERTEX]
	var index := PackedInt32Array()
	if felder[Mesh.ARRAY_INDEX] != null:
		index = felder[Mesh.ARRAY_INDEX]
	if index.is_empty():
		index = PackedInt32Array(range(orte.size()))
	var zahl := index.size()
	for art: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
		if felder[art] == null or felder[art].is_empty():
			continue
		var alt = felder[art]
		var neu = alt.duplicate()
		neu.resize(zahl)
		for i in zahl:
			neu[i] = alt[index[i]]
		felder[art] = neu
	if felder[Mesh.ARRAY_TANGENT] != null and not felder[Mesh.ARRAY_TANGENT].is_empty():
		var alt: PackedFloat32Array = felder[Mesh.ARRAY_TANGENT]
		var neu := PackedFloat32Array()
		neu.resize(zahl * 4)
		for i in zahl:
			for k in 4:
				neu[i * 4 + k] = alt[index[i] * 4 + k]
		felder[Mesh.ARRAY_TANGENT] = neu
	felder[Mesh.ARRAY_INDEX] = null
	var abstand := kanten(orte, index)
	felder[Mesh.ARRAY_CUSTOM0] = abstand[0]
	felder[Mesh.ARRAY_CUSTOM1] = abstand[1]


## [Abstände zu vorspringenden, Abstände zu einspringenden Kanten], je Ecke der Dreiecke drei Zahlen. Reine Rechnung.
static func kanten(orte: PackedVector3Array, index: PackedInt32Array, grad := 24.0) -> Array[PackedFloat32Array]:
	var am_ort := {}
	var nummer := PackedInt32Array()
	nummer.resize(orte.size())
	for i in orte.size():
		var k := orte[i].snappedf(0.0002)
		if not am_ort.has(k):
			am_ort[k] = am_ort.size()
		nummer[i] = am_ort[k]
	var basis := am_ort.size()
	var dreiecke := index.size() / 3
	var normalen := PackedVector3Array()
	normalen.resize(dreiecke)
	var seiten := {}                       # Kante → Dreieck, das sie zuerst hatte
	var arten := PackedByteArray()         # je Dreieck und Seite: 0 flach, 1 vorspringend, 2 einspringend
	arten.resize(index.size())
	var grenze := cos(deg_to_rad(grad))
	for d in dreiecke:
		var a := orte[index[d * 3]]
		var b := orte[index[d * 3 + 1]]
		var c := orte[index[d * 3 + 2]]
		normalen[d] = (c - a).cross(b - a).normalized()
		for e in 3:
			var p := nummer[index[d * 3 + e]]
			var q := nummer[index[d * 3 + (e + 1) % 3]]
			var k := mini(p, q) * basis + maxi(p, q)
			if not seiten.has(k):
				seiten[k] = d * 3 + e
				continue
			var gegen: int = seiten[k]
			var d2 := gegen / 3
			if normalen[d].dot(normalen[d2]) > grenze:
				continue
			# liegt die Spitze des Nachbarn hinter der eigenen Fläche, springt die Kante vor
			var spitze := orte[index[d2 * 3 + (gegen % 3 + 2) % 3]]
			var art := 1 if (spitze - a).dot(normalen[d]) < 0.0 else 2
			arten[d * 3 + e] = art
			arten[gegen] = art
	var vor := PackedFloat32Array()
	vor.resize(index.size() * 3)
	vor.fill(FERN)
	var ein := vor.duplicate()
	for d in dreiecke:
		for e in 3:
			var art := arten[d * 3 + e]
			if art == 0:
				continue
			var a := orte[index[d * 3 + e]]
			var b := orte[index[d * 3 + (e + 1) % 3]]
			var c := orte[index[d * 3 + (e + 2) % 3]]
			var hoch := (c - a).cross(b - a).length() / maxf((b - a).length(), 0.00001)
			for ecke in 3:
				var w := hoch if ecke == (e + 2) % 3 else 0.0
				if art == 1:
					vor[(d * 3 + ecke) * 3 + e] = w
				else:
					ein[(d * 3 + ecke) * 3 + e] = w
	return [vor, ein]


## Normale je Ecke: Summe der Flächennormalen (nach Fläche gewichtet) aller Dreiecke am selben Ort, die höchstens
## kante_grad von der bisherigen Normale der Ecke abweichen. Reine Rechnung, headless getestet.
static func weiche_normalen(orte: PackedVector3Array, normalen: PackedVector3Array, index: PackedInt32Array,
		kante_grad: float) -> PackedVector3Array:
	var ecken := index
	if ecken.is_empty():
		ecken = PackedInt32Array(range(orte.size()))
	var am_ort := {}   ## Ort (gerundet) → Array der gewichteten Flächennormalen
	for d in ecken.size() / 3:
		var a := orte[ecken[d * 3]]
		var b := orte[ecken[d * 3 + 1]]
		var c := orte[ecken[d * 3 + 2]]
		var n := (c - a).cross(b - a)   # Länge = doppelte Fläche, Richtung wie Godots Normalen (im Uhrzeigersinn)
		if n.length_squared() < 1.0e-14:
			continue
		for e in 3:
			var ort := orte[ecken[d * 3 + e]].snappedf(0.0001)
			if not am_ort.has(ort):
				am_ort[ort] = []
			(am_ort[ort] as Array).append(n)
	var grenze := cos(deg_to_rad(kante_grad))
	var aus := PackedVector3Array()
	aus.resize(orte.size())
	for i in orte.size():
		var alt := normalen[i] if i < normalen.size() else Vector3.UP
		var summe := Vector3.ZERO
		for n: Vector3 in am_ort.get(orte[i].snappedf(0.0001), []):
			if n.normalized().dot(alt) >= grenze:
				summe += n
		aus[i] = summe.normalized() if summe.length_squared() > 0.0 else alt
	return aus


static var _lacke: Dictionary = {}   ## Lackierung → Texture2D


## Die gewählte Lackierung (Kennung aus Herausforderungen.LACKIERUNGEN).
static func lackierung(kennung := "") -> String:
	var h = Steuerung.herausforderungen
	if h and h.finish(kennung)>0:
		return "meister%d" % h.finish(kennung)
	return h.lack_fuer(kennung) if h else Herausforderungen.WERK   # frei: auch nach Moduswechsel


## Lackschicht einer Lackierung: liegt über den Lackflächen der Maske (Detail-Ebene). Bilder aus Tarnmuster (gebacken).
static func _lack_textur(id: String) -> Texture2D:
	if not _lacke.has(id):
		_lacke[id] = _meisterlack(id.right(1).to_int()) if id.begins_with("meister") else Tarnmuster.textur(id)
	return _lacke[id]


## Stoff der Waffe (waffenstahl.gdshader) mit der gewählten Lackierung; ohne gebackene Atlanten bleibt die Vorlage.
static func stoff(vorlage: Material, kennung: String) -> Material:
	var lackiert := lackierung(kennung)
	var schluessel := "%s#%s" % [kennung, lackiert]
	if _stoffe.has(schluessel):
		return _stoffe[schluessel]
	var pfad := BUNKERSTAHL + "stahl"
	if not vorlage is BaseMaterial3D or not ResourceLoader.exists(pfad + "_pixel.png"):
		return vorlage
	var s := _stahlstoff()
	s.set_shader_parameter("kanten", 1.0)
	if lackiert != Herausforderungen.WERK:
		# die Lackflächen (Maske) bekommen die Lackschicht
		s.set_shader_parameter("lack", 1.0)
		s.set_shader_parameter("lack_maske", load(pfad + "_lack.png"))
		s.set_shader_parameter("lack_bild", _lack_textur(lackiert))
		s.set_shader_parameter("lack_kacheln", Tarnmuster.KACHELN)
		match lackiert:
			"spannung", "altgold", "mitternacht": s.set_shader_parameter("lack_rau", 0.52)
			"splitter", "rosttarn", "platine": s.set_shader_parameter("lack_rau", 0.74)
	_stoffe[schluessel] = s
	return s


static func _stahlstoff() -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = STAHL
	var pfad := BUNKERSTAHL + "stahl"
	s.set_shader_parameter("atlas", load(pfad + "_pixel.png"))
	s.set_shader_parameter("orm", load(pfad + "_pixel_orm.png"))
	s.set_shader_parameter("normal_bild", load(pfad + "_normal.png"))
	s.set_shader_parameter("gebrauch", load(STOFFE + "gebrauch.webp"))
	s.set_shader_parameter("puls", Vector3.ONE)
	return s


## Der gemeinsame Stoff für Aufsätze und Resonatoren aus demselben Atlas (ohne Kantendaten).
static func teilstoff() -> ShaderMaterial:
	if not _stoffe.has("teile"):
		_stoffe["teile"] = _stahlstoff()
	return _stoffe["teile"]


## Eigener Stoff für einen Resonator: wie teilstoff, dazu Plasma in den leuchtenden Teilen (Uniform glut: 0 aus, 1 ruhig, 3 Schuss).
static func resonatorstoff(farbe: Color) -> ShaderMaterial:
	var s := _stahlstoff()
	s.set_shader_parameter("glut_farbe", farbe)
	s.set_shader_parameter("glut", 1.0)
	s.set_shader_parameter("rauschen", Effektwerk.bild("rauschen"))
	return s


## GLB-Import kann die Vertexfarben der ersten Fläche deaktivieren.
static func farben(m: Node3D) -> void:
	for netz: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for i in netz.mesh.get_surface_count():
			var material := netz.mesh.surface_get_material(i) as BaseMaterial3D
			if material:
				material.vertex_color_use_as_albedo = true

## Ein Motiv pro Seite. Oben bleibt das Muster auch aus der Spielkamera lesbar.
## Bildausschnitt in Modellkoordinaten, jeweils passend zur größten zusammenhängenden Fläche.
const AUSSCHNITT := {
	"dienstpistole": Rect2(-0.31, -0.07, 1.35, 0.44),
	"wachpistole": Rect2(-0.32, -0.07, 1.56, 0.45),
	"schnellfeuerpistole": Rect2(-0.31, -0.12, 1.73, 0.51),
	"revolver": Rect2(-0.22, -0.11, 1.17, 0.56),
	"maschinenpistole": Rect2(-0.34, -0.14, 1.49, 0.53),
	"sturmgewehr": Rect2(-0.28, -0.11, 1.36, 0.52),
	"pumpgun": Rect2(-0.28, -0.11, 1.36, 0.52),
	"doppelflinte": Rect2(-0.27, -0.11, 1.31, 0.54),
}


static func _motiv_uv(felder: Array, kennung: String, box: AABB) -> PackedVector2Array:
	var punkte: PackedVector3Array = felder[Mesh.ARRAY_VERTEX]
	var normalen: PackedVector3Array = felder[Mesh.ARRAY_NORMAL]
	var rahmen: Rect2 = AUSSCHNITT.get(kennung, Rect2(-0.25, -0.2, box.size.x * 0.8, 0.65))
	var uv := PackedVector2Array()
	uv.resize(punkte.size())
	for i in punkte.size():
		var p := punkte[i]
		var n := normalen[i].abs()
		var u := (p.x - rahmen.position.x) / rahmen.size.x
		var v := (rahmen.end.y - p.y) / rahmen.size.y
		if n.y > 0.7:
			v = 0.5 + p.z / box.size.z
		elif n.x > 0.7:
			u = 0.5 + p.z / box.size.z
		uv[i] = Vector2(pingpong(u, 1.0), pingpong(v, 1.0)) * 0.98 + Vector2.ONE * 0.01
	return uv


## UV2-Kacheln im vorhandenen Material. Einmalig beim ersten Ausrüsten erzeugt.
static func _meisterlack(n: int) -> Texture2D:
	var bild := Image.create(128,128,false,Image.FORMAT_RGB8)
	var farben: Array = [
		[],["242b29","57615b","c18b39"],["0b1014","252c32","a83c25"],
		["070d18","214058","70ede7"],["121013","302829","e1ad62"]][n]
	var palette := [Color(farben[0]),Color(farben[1]),Color(farben[2])]
	var rng := RandomNumberGenerator.new()
	rng.seed = 987+n
	for y in 128:
		for x in 128:
			var u := TAU*x/128.0
			var v := TAU*y/128.0
			var band := sin(3*u+v+sin(v*4)+sin(u*2+v)*0.7)
			var k := 0
			match n:
				1:
					k = 1 if (x+y/2)%32<15 else 0
					if (x+y)%64<4: k = 2
				2:
					k = 1 if (x/16+y/32)%2==0 else 0
					if x%64 in [6,9] and y%32<21: k = 2
				3: k = 2 if absf(band)<0.065 else int(band>0.35)
				4: k = 2 if absf(band+0.18*sin(9*v))<0.042 else int(cos(u+v*2)>0.5)
			bild.set_pixel(x,y,palette[k]*rng.randf_range(0.78,1.05))
	bild.generate_mipmaps()
	return ImageTexture.create_from_image(bild)
