class_name Waffenoptik
extends RefCounted
## Veredelt die Waffenmodelle beim Laden: Rundungen werden weich schattiert (Läufe, Griffe, Kolben wirken rund statt
## kantig, harte Kanten bleiben hart), dazu ein feines Relief aus der gebackenen Normal-Map (waffen/optik_backen.gd)
## und ein Kantenschimmer. Netz und Stoff entstehen je Waffe einmal und werden geteilt.

const KANTE_GRAD := 50.0       ## Flächen, die flacher aufeinandertreffen, gehen weich ineinander über
const RELIEF := 0.5           ## Stärke der Normal-Map
const WERKSTOFF := "res://assets/waffen/werkstoff/%s_normal.png"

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


## Stoff der Waffe mit Relief und Kantenschimmer; ohne gebackene Normal-Map bleibt es beim Schimmer.
static func stoff(vorlage: Material, kennung: String) -> Material:
	if _stoffe.has(kennung):
		return _stoffe[kennung]
	var s := vorlage
	if vorlage is BaseMaterial3D:
		var b := vorlage.duplicate() as BaseMaterial3D
		var pfad := WERKSTOFF % kennung
		if ResourceLoader.exists(pfad):
			b.normal_enabled = true
			b.normal_texture = load(pfad)
			b.normal_scale = RELIEF
		b.rim_enabled = true
		b.rim = 0.3
		b.rim_tint = 0.6
		b.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		s = b
	_stoffe[kennung] = s
	return s
