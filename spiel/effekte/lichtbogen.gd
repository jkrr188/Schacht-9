class_name Lichtbogen
extends MeshInstance3D
## Elektrische Lichtbögen als ein einziges Netz: zucken() zeichnet alle strecken neu, gezackt, als Bänder, die zur Kamera
## zeigen (heller Kern, breiter Schein). Wer ihn benutzt, ruft zucken() alle paar Hundertstel; dazwischen steht das Bild.
## Eine Strecke ist [von, nach, streuung, dicke] in Weltmetern. Ohne Schatten, additiv, unbeleuchtet.

const KERN := Color(0.86, 0.96, 1.0)
const STUFEN := 6                ## so oft wird eine Strecke geteilt (2^n Zacken)

var farbe := Color(0.14, 0.5, 1.0)
var strecken: Array = []
var _netz := ImmediateMesh.new()
static var _rand: GradientTexture1D


func _init() -> void:
	mesh = _netz
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	var s := StandardMaterial3D.new()
	s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	s.cull_mode = BaseMaterial3D.CULL_DISABLED
	s.vertex_color_use_as_albedo = true
	s.albedo_texture = _verlauf()
	s.albedo_color = Color(2.2, 2.2, 2.2)   # über Weiß, damit der Schein im Bild überstrahlt
	material_override = s


func _ready() -> void:
	global_transform = Transform3D.IDENTITY


## Quer über das Band: in der Mitte hell, zum Rand weich weg.
static func _verlauf() -> GradientTexture1D:
	if _rand == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CUBIC
		_rand = GradientTexture1D.new()
		_rand.gradient = g
		_rand.width = 64
	return _rand


func leeren() -> void:
	strecken = []
	_netz.clear_surfaces()


## Alle Strecken neu zacken und zeichnen.
func zucken() -> void:
	_netz.clear_surfaces()
	if strecken.is_empty() or not is_inside_tree():
		return
	var kamera := get_viewport().get_camera_3d()
	var auge := kamera.global_position if kamera else Vector3.UP * 100.0
	_netz.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: Array in strecken:
		var punkte := zacken(s[0], s[1], s[2])
		_band(punkte, auge, float(s[3]) * 8.0, Color(farbe, 0.16))
		_band(punkte, auge, float(s[3]) * 1.3, Color(KERN, 1.0))
	_netz.surface_end()


## Blitzweg von a nach b: Mitten verschieben, jede Stufe halb so weit. Anfang und Ende bleiben.
static func zacken(a: Vector3, b: Vector3, streuung: float, stufen := STUFEN) -> PackedVector3Array:
	var p := PackedVector3Array([a, b])
	var weit := streuung
	for n in stufen:
		var neu := PackedVector3Array()
		for i in p.size() - 1:
			neu.append(p[i])
			neu.append((p[i] + p[i + 1]) / 2.0 + Vector3(randf_range(-weit, weit), randf_range(-weit, weit), randf_range(-weit, weit)))
		neu.append(p[-1])
		p = neu
		weit *= 0.66
	return p


func _band(p: PackedVector3Array, auge: Vector3, breite: float, bunt: Color) -> void:
	var quer := PackedVector3Array()
	for i in p.size():
		var lang := p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]
		var q := lang.cross(auge - p[i])
		var halb := minf(breite, auge.distance_to(p[i]) * breite * 0.28) / 2.0   # dicht vor dem Auge nicht zum Balken werden
		quer.append(q.normalized() * halb if q.length_squared() > 0.000001 else Vector3.UP * halb)
	_netz.surface_set_color(bunt)
	for i in p.size() - 1:
		for v: Array in [[i, -1.0], [i, 1.0], [i + 1, 1.0], [i, -1.0], [i + 1, 1.0], [i + 1, -1.0]]:
			_netz.surface_set_uv(Vector2(0.5 + 0.5 * v[1], 0.5))
			_netz.surface_add_vertex(p[v[0]] + quer[v[0]] * v[1])
