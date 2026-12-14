class_name Waffenoptik
extends RefCounted
## Veredelt die Waffenmodelle beim Laden: Rundungen werden weich schattiert (Läufe, Griffe, Kolben wirken rund statt
## kantig, harte Kanten bleiben hart), dazu der düstere Pixel-Look aus den gebackenen Atlanten (waffen/optik_backen.gd):
## brünierter Stahl, Holz, Griff und Lack mit Relief, Kantenschimmer und scharfen Pixeln. Den Lack färbt die gewählte
## Lackierung (Steuerung.herausforderungen) über die Detail-Ebene des Stoffs. Netz und Stoff entstehen je Waffe und
## Lackierung einmal und werden geteilt.

const KANTE_GRAD := 50.0       ## Flächen, die flacher aufeinandertreffen, gehen weich ineinander über
const RELIEF := 0.5           ## Stärke der Normal-Map
const BUNKERSTAHL := "res://assets/waffen/bunkerstahl/"

static var _netze: Dictionary = {}    ## Kennung → ArrayMesh
static var _leer: ImageTexture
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


## Das Netz mit weichen Normalen an flachen Kanten und veredeltem Stoff. Ecken, Flächen und UVs bleiben gleich.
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
		neu.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, felder)
		neu.surface_set_material(f, stoff(mesh.surface_get_material(f), kennung))
	return neu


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


## Stoff der Waffe im Pixel-Look mit Relief, Kantenschimmer und Lackierung; ohne gebackene Atlanten bleibt die Vorlage
## (mit Schimmer).
static func stoff(vorlage: Material, kennung: String) -> Material:
	var schluessel := "%s#%s" % [kennung, lackierung(kennung)]
	if _stoffe.has(schluessel):
		return _stoffe[schluessel]
	var s := vorlage
	if vorlage is BaseMaterial3D:
		var b := vorlage.duplicate() as BaseMaterial3D
		var pfad := BUNKERSTAHL + "stahl"
		b.vertex_color_use_as_albedo = true
		if ResourceLoader.exists(pfad + "_pixel.png"):
			b.albedo_texture = load(pfad + "_pixel.png")
			b.albedo_color = Color.WHITE
			var orm: Texture2D = load(pfad + "_pixel_orm.png")
			b.roughness_texture = orm
			b.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			b.metallic_texture = orm
			b.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
			b.metallic = 1.0
			b.roughness = 1.0
			match lackierung(kennung):
				"spannung", "altgold", "mitternacht": b.roughness = 0.52
				"splitter", "rosttarn", "platine": b.roughness = 0.74
			# Lackierung: die Lackflächen (Maske) bekommen die Lackschicht
			b.detail_enabled = true
			b.detail_mask = load(pfad + "_lack.png")
			if lackierung(kennung) == Herausforderungen.WERK:
				b.detail_mask = _ohne_lack()
			b.detail_albedo = _lack_textur(lackierung(kennung))
			b.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			b.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
			b.uv2_scale = Vector3.ONE * Tarnmuster.KACHELN
		if ResourceLoader.exists(pfad + "_normal.png"):
			b.normal_enabled = true
			b.normal_texture = load(pfad + "_normal.png")
			b.normal_scale = RELIEF
		b.rim_enabled = true
		b.rim = 0.15
		b.rim_tint = 0.6
		b.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		s = b
	_stoffe[schluessel] = s
	return s


## Werkzustand lässt die Patina und die in Blender gemalten Farben unverändert.
static func _ohne_lack() -> ImageTexture:
	if not _leer:
		var bild := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		bild.fill(Color.BLACK)
		_leer = ImageTexture.create_from_image(bild)
	return _leer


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
