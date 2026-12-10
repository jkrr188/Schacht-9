class_name Waffenoptik
extends RefCounted
## Veredelt die Waffenmodelle beim Laden: Rundungen werden weich schattiert (Läufe, Griffe, Kolben wirken rund statt
## kantig, harte Kanten bleiben hart), dazu der düstere Pixel-Look aus den gebackenen Atlanten (waffen/optik_backen.gd):
## brünierter Stahl, Holz, Griff und Lack mit Relief, Kantenschimmer und scharfen Pixeln. Den Lack färbt die gewählte
## Lackierung (Steuerung.herausforderungen) über die Detail-Ebene des Stoffs. Netz und Stoff entstehen je Waffe und
## Lackierung einmal und werden geteilt.

const KANTE_GRAD := 50.0       ## Flächen, die flacher aufeinandertreffen, gehen weich ineinander über
const RELIEF := 0.5           ## Stärke der Normal-Map
const WERKSTOFF := "res://assets/waffen/werkstoff/%s"

static var _netze: Dictionary = {}    ## Kennung → ArrayMesh
static var _stoffe: Dictionary = {}   ## Kennung → Material


## Tauscht Netz und Stoff aller Netze im Modell gegen die veredelte Fassung.
static func veredeln(modell: Node3D, kennung: String) -> void:
	var nr := 0
	for k in modell.find_children("*", "MeshInstance3D", true, false):
		var netz := k as MeshInstance3D
		if netz.mesh == null:
			continue
		var name := "%s#%d#%s" % [kennung, nr, lackierung()]
		nr += 1
		if not _netze.has(name):
			_netze[name] = geglaettet(netz.mesh, kennung)
		netz.mesh = _netze[name]


## Das Netz mit weichen Normalen an flachen Kanten und veredeltem Stoff. Ecken, Flächen und UVs bleiben gleich.
static func geglaettet(mesh: Mesh, kennung: String) -> ArrayMesh:
	var neu := ArrayMesh.new()
	neu.resource_name = mesh.resource_name
	for f in mesh.get_surface_count():
		var felder := mesh.surface_get_arrays(f)
		felder[Mesh.ARRAY_NORMAL] = weiche_normalen(felder[Mesh.ARRAY_VERTEX], felder[Mesh.ARRAY_NORMAL],
			felder[Mesh.ARRAY_INDEX], KANTE_GRAD)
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


const LACK_DUNKEL := 0.42     ## Lack ist matter und dunkler als das Farbfeld der Lackierung (düsterer Bunker)
const LACK_PIXEL := 128       ## Auflösung der Lackschicht im Atlas: Tarnflecken in groben Pixeln

static var _lacke: Dictionary = {}   ## Lackierung → ImageTexture


## Die gewählte Lackierung (Kennung aus Herausforderungen.LACKIERUNGEN).
static func lackierung() -> String:
	var h = Steuerung.herausforderungen
	return h.lackierung if h and h.lackierung_frei(h.lackierung) else Herausforderungen.WERK   # frei: auch nach Moduswechsel


## Kennfarbe der gewählten Lackierung (für die Schlüssel der Netze).
static func lack_farbe() -> Color:
	return Herausforderungen.LACKIERUNGEN[lackierung()].farbe


## Lackschicht einer Lackierung im Atlas: einfarbig mit leicht fleckigem Pixelrauschen oder ein Tarnmuster aus bis zu
## drei Farben („muster“). Liegt über den Lackflächen der Maske (Detail-Ebene). Reine Rechnung, je Lackierung einmal.
static func lack_bild(id: String) -> Image:
	var eintrag: Dictionary = Herausforderungen.LACKIERUNGEN.get(id, Herausforderungen.LACKIERUNGEN[Herausforderungen.WERK])
	var farben: Array = eintrag.get("muster", [eintrag.farbe])
	var flecken := FastNoiseLite.new()
	flecken.seed = hash(id)
	flecken.frequency = float(eintrag.get("groesse", 0.06))
	flecken.fractal_octaves = 2
	if eintrag.get("art", "") == "splitter":
		flecken.noise_type = FastNoiseLite.TYPE_CELLULAR
		flecken.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
		flecken.fractal_type = FastNoiseLite.FRACTAL_NONE
	var bild := Image.create(LACK_PIXEL, LACK_PIXEL, false, Image.FORMAT_RGB8)
	for y in LACK_PIXEL:
		for x in LACK_PIXEL:
			var wert := clampf(flecken.get_noise_2d(x, y) * 0.5 + 0.5, 0.0, 0.999)
			var f: Color = farben[int(wert * farben.size())]
			var rausch := float(hash(Vector2i(x, y)) % 1000) / 1000.0
			bild.set_pixel(x, y, f * LACK_DUNKEL * (0.92 + 0.14 * rausch))
	return bild


static func _lack_textur(id: String) -> ImageTexture:
	if not _lacke.has(id):
		_lacke[id] = ImageTexture.create_from_image(lack_bild(id))
	return _lacke[id]


## Stoff der Waffe im Pixel-Look mit Relief, Kantenschimmer und Lackierung; ohne gebackene Atlanten bleibt die Vorlage
## (mit Schimmer).
static func stoff(vorlage: Material, kennung: String) -> Material:
	var schluessel := "%s#%s" % [kennung, lackierung()]
	if _stoffe.has(schluessel):
		return _stoffe[schluessel]
	var s := vorlage
	if vorlage is BaseMaterial3D:
		var b := vorlage.duplicate() as BaseMaterial3D
		var pfad := WERKSTOFF % kennung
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
			# Lackierung: die Lackflächen (Maske) bekommen die Lackschicht
			b.detail_enabled = true
			b.detail_mask = load(pfad + "_lack.png")
			b.detail_albedo = _lack_textur(lackierung())
			b.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
			b.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
		if ResourceLoader.exists(pfad + "_normal.png"):
			b.normal_enabled = true
			b.normal_texture = load(pfad + "_normal.png")
			b.normal_scale = RELIEF
		b.rim_enabled = true
		b.rim = 0.15
		b.rim_tint = 0.6
		b.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS_ANISOTROPIC
		s = b
	_stoffe[schluessel] = s
	return s

