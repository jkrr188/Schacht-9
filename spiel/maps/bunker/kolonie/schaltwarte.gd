class_name Schaltwarte
extends Koloniebau
## Schaltwarte (Raumvorrat, Bauplatz des Lohnbüros an der Barbarastraße): das alte Umspannwerk der Zeche. Im Westen
## brummen zwei Umspanner, dazwischen steigen Lichtbögen einen großen Hörnerblitzableiter hinauf, Kupferschienen laufen
## unter der Decke zur Schaltwand neben der Tür. Vier Hebel (Schaltanlage) legen Stromfallen (Stromfalle) quer über die
## Straße, vor den Marktplatz und hinter die Tür. Der Netzplan an der Nordwand zeigt, welche gerade steht.
## Wandel: Akt II Rundumleuchte über den Umspannern, Akt III bricht Kristall durchs Blech.

const EIS := Color(0.55, 0.85, 1.0)
const BERNSTEIN := Color(1.0, 0.68, 0.32)
const KUPFER := Color(0.62, 0.32, 0.17)
const PLAN := Vector2(3.5, 2.9)           ## Netzplan: Breite und Höhe
const PLAN_SKALA := 0.031                 ## Meter auf dem Plan je Meter Kolonie
## Stromfallen draußen (Fuß der Masten in echten Metern, Straße): quer über die Straße südlich des Zechentors zum Depot,
## und vor der offenen Seite zum Marktplatz.
const STRASSE_NORD := [Vector2(-7.5, -34.6), Vector2(7.5, -34.6)]
const MARKTSEITE := [Vector2(7.9, -18.6), Vector2(7.9, -5.2)]


func alles() -> void:
	_in("lohnbuero")
	_umspannwerk()
	var falle := _stromfalle(_ort(-1.7, 0, 3.4), _ort(-1.7, 0, 9.4))
	var draussen: Array = bunker.anker.get("strassenfallen", [])
	var fallen: Array[Stromfalle] = [draussen[0], draussen[1], falle]
	# Schaltwand neben der Tür, der Blick beim Ziehen geht zur Wand, die Tür bleibt im Augenwinkel
	var ort := _wand("s", 9.9)
	_req("schaltwand", ort, 180.0, {"leucht-schalt": leucht("schalt", EIS, 2.0), "leucht-zeiger": leucht("zeiger", BERNSTEIN, 0.9)}, true,
		Vector3.ONE, AABB(Vector3(-2.6, 0, 0), Vector3(5.2, 2.7, 0.42)))
	var wand := Transform3D(Basis(Vector3.UP, PI), ort)
	var horn := Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)).scaled(Vector3.ONE * 1.4), _ort(2.5, 0, 6.3))
	var anlage := Schaltanlage.new().aufbauen(bunker, wand, [horn] as Array[Transform3D], fallen, bau.ebene)
	bau.wurzel.add_child(anlage)
	bunker.anker["schaltanlage"] = anlage
	var namen := ["STRASSE", "MARKTPLATZ", "TÜR", "VOLLLAST"]
	for i in namen.size():
		_schild(namen[i], wand * Vector3(Schaltanlage.HEBEL_X[i], 0.38, 0.275), Vector3.FORWARD, 0.0015, Color(0.95, 0.9, 0.75) if i < 3 else Color(1.0, 0.3, 0.16), "druck")
	_netzplan(anlage)
	_moebel()
	_licht()
	_rotlicht(_wand("w", 6.3, 3.95) + Vector3(0.35, 0, 0), 2, 2, 6.0)
	_kristallbruch(_ort(1.0, 0, 11.6), 0.9)
	_kristallbruch(_ort(4.6, 0, 1.0), 0.8)
	_kristallbruch(_wand("w", 6.3) + Vector3(0.3, 0, 0), 1.1, 3, 90.0, true)
	_kristallbruch(_ort(-0.9, 0, 11.4), 0.5, 2)


## Die beiden Fallen draußen an der Barbarastraße (Umbau.aussen: stehen nur da, solange die Schaltwarte da ist).
func strassenfallen() -> void:
	_in("strasse")
	var liste := []
	for f: Array in [STRASSE_NORD, MARKTSEITE]:
		liste.append(_stromfalle(Vector3(f[0].x, _y, f[0].y), Vector3(f[1].x, _y, f[1].y)))
	bunker.anker["strassenfallen"] = liste


## Zwei Blitzmasten, dazwischen zwei Erdschienen im Boden und der Vorhang.
func _stromfalle(a: Vector3, b: Vector3) -> Stromfalle:
	var d := (b - a).normalized()
	for m: Array in [[a, d], [b, -d]]:
		_req("blitzmast", m[0], rad_to_deg(atan2(-m[1].z, m[1].x)), {}, true, Vector3.ONE, AABB(Vector3(-0.21, 0, -0.21), Vector3(0.42, 3.3, 0.42)))
	var schiene := Stoffe.metall(Color(0.2, 0.17, 0.15), 0.5, 0.7)
	var quer := d.cross(Vector3.UP)
	var gier := rad_to_deg(atan2(-d.z, d.x))
	for s: float in [-1.0, 1.0]:
		bau.block((a + b) / 2.0 + quer * s * Raumvorrat.SCHALT_BREITE / 2.0 + Vector3(0, 0.007, 0), Vector3(a.distance_to(b) - 0.3, 0.014, 0.07), schiene, false, gier, false)
	var falle := Stromfalle.new().aufbauen(bunker, a, b, bau.ebene)
	bau.wurzel.add_child(falle)
	return falle


## Umspanner, Hörnerblitzableiter, Schutzgitter davor, Kupferschienen unter der Decke zur Schaltwand.
func _umspannwerk() -> void:
	for z: float in [3.1, 9.5]:
		_req("umspanner", _ort(1.7, 0, z), 90.0, {"leucht-zeiger": leucht("zeiger", BERNSTEIN, 0.9)}, true, Vector3.ONE,
			AABB(Vector3(-0.95, 0, -0.62), Vector3(1.9, 2.75, 1.24)))
	_req("funkenhorn", _ort(2.5, 0, 6.3), 90.0, {}, true, Vector3.ONE * 1.4, AABB(Vector3(-0.45, 0, -0.3), Vector3(0.9, 2.4, 0.6)))
	var warn := Stoffe.warnstreifen()
	bau.block(_ort(4.3, 0.008, 6.3), Vector3(0.16, 0.016, 9.4), warn, false, 0.0, false)
	for z: float in [1.6, 11.0]:
		bau.block(_ort(2.3, 0.008, z), Vector3(4.0, 0.016, 0.16), warn, false, 0.0, false)
	# Kupferschienen: von jedem Umspanner drei hinauf unter die Decke, gemeinsam zur Schaltwand
	var kupfer := Stoffe.metall(KUPFER, 0.35, 0.8)
	var hoch: float = float(_raum.hoehe) - 0.55
	for k in 3:
		var x := 2.0 + k * 0.28
		var z := 10.9 + k * 0.28
		for t: float in [3.1, 9.5]:
			var oben := _ort(1.4, 2.63, t + (k - 1) * 0.48)
			_rohr(oben, _ort(x, hoch, t + (k - 1) * 0.48), 0.018, kupfer)
		bau.block(_ort(x, hoch, (2.62 + z) / 2.0), Vector3(0.05, 0.09, z - 2.62), kupfer, false, 0.0, false)
		bau.block(_ort((x + 11.8 - k * 0.9) / 2.0, hoch, z), Vector3(11.8 - k * 0.9 - x, 0.09, 0.05), kupfer, false, 0.0, false)
		_rohr(_ort(11.8 - k * 0.9, hoch, z), _ort(11.8 - k * 0.9, 2.72, 12.35), 0.018, kupfer)
	var porzellan := Stoffe.farbe(Color(0.3, 0.12, 0.06), 0.2)
	for t: float in [4.6, 8.0]:
		for k in 3:
			bau.zylinder(_ort(2.0 + k * 0.28, hoch + 0.3, t), 0.05, 0.5, porzellan)
	for t: float in [5.4, 8.2]:
		for k in 3:
			bau.zylinder(_ort(t, hoch + 0.3, 10.9 + k * 0.28), 0.05, 0.5, porzellan)


## Netzplan an der Nordwand: Umriss der Kolonie als Leuchtlinien auf Schiefer, die Fallen mit den Lampen ihrer Hebel.
func _netzplan(anlage: Schaltanlage) -> void:
	var mitte := _wand("n", 7.7, 2.2)
	bau.block(mitte + Vector3(0, 0, 0.03), Vector3(PLAN.x + 0.16, PLAN.y + 0.16, 0.06), Stoffe.metall(Color(0.1, 0.11, 0.11), 0.5, 0.6), false, 0.0, false)
	bau.block(mitte + Vector3(0, 0, 0.065), Vector3(PLAN.x, PLAN.y, 0.02), Stoffe.farbe(Color(0.02, 0.035, 0.04), 0.35), false, 0.0, false)
	var raeume: Array = BunkerPlan.RAEUME.filter(func(r: Dictionary) -> bool: return not r.has("kammer"))
	var alles_rechteck: Rect2 = raeume[0].rechteck
	for r: Dictionary in raeume:
		alles_rechteck = alles_rechteck.merge(r.rechteck)
	var m := alles_rechteck.get_center()
	var auf_plan := func(x: float, z: float) -> Vector3:
		return Vector3((x - m.x) * PLAN_SKALA, -(z - m.y) * PLAN_SKALA, 0.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.BACK)
	for r: Dictionary in raeume:
		var f: Rect2 = r.rechteck
		var dick := 0.008 if r.get("gang", false) else (0.02 if r.name == "strasse" else 0.013)
		var ecken := [auf_plan.call(f.position.x, f.position.y), auf_plan.call(f.end.x, f.position.y), auf_plan.call(f.end.x, f.end.y), auf_plan.call(f.position.x, f.end.y)]
		for i in 4:
			_strich(st, ecken[i], ecken[(i + 1) % 4], dick)
	var linien := MeshInstance3D.new()
	linien.mesh = st.commit()
	linien.material_override = leucht("netzplan", EIS, 1.1)
	linien.layers = bau.ebene
	linien.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	linien.position = mitte + Vector3(0, 0, 0.078)
	bau.wurzel.add_child(linien)
	for i in anlage.fallen.size():
		var f := anlage.fallen[i]
		var a: Vector3 = auf_plan.call(f.a.x, f.a.z)
		var b: Vector3 = auf_plan.call(f.b.x, f.b.z)
		var lang := maxf(a.distance_to(b), 0.16)
		var balken := MeshInstance3D.new()
		var kasten := BoxMesh.new()
		kasten.size = Vector3(lang, 0.035, 0.012)
		balken.mesh = kasten
		balken.material_override = anlage.lampen[i]
		balken.layers = bau.ebene
		balken.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		balken.position = mitte + (a + b) / 2.0 + Vector3(0, 0, 0.085)
		balken.rotation.z = (b - a).angle_to(Vector3.RIGHT) if absf(b.y - a.y) > 0.01 else 0.0
		bau.wurzel.add_child(balken)
	_schild("NETZPLAN KOLONIE 09", mitte + Vector3(0, PLAN.y / 2.0 - 0.14, 0.08), Vector3.BACK, 0.0016, Color(0.75, 0.9, 1.0), "druck")
	_glimmen(mitte + Vector3(0, 0, 0.7), EIS, 0.8, 3.5)


static func _strich(st: SurfaceTool, a: Vector3, b: Vector3, dick: float) -> void:
	var d := (b - a).normalized() * dick / 2.0
	var q := Vector3(-d.y, d.x, 0)
	var e := [a - d + q, b + d + q, b + d - q, a - d - q]
	for i: int in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(e[i])


func _moebel() -> void:
	# Pult des Schaltwärters in der Ecke neben dem Netzplan, Schaltschränke, Schilder
	_req("wartenpult", _ort(13.1, 0, 1.0), 0.0)
	for t: float in [0.95, 11.2]:
		_req("schaltschrank", _wand("n", t) + Vector3(0, 0, 0.35), 0.0)
	_schild("UMSPANNWERK 09", _wand("w", 6.3, 3.35) + Vector3(0.02, 0, 0), Vector3.RIGHT, 0.0085, Color(0.75, 0.88, 0.9, 0.9), "schablone")
	_schild("SCHALTWARTE", _wand("o", 2.2, 3.4), Vector3.LEFT, 0.006, DUNKEL, "schablone")
	_schild("HOCHSPANNUNG\nLEBENSGEFAHR", _wand("s", 3.4, 2.5), Vector3.FORWARD, 0.0036, Color(0.9, 0.16, 0.1), "email")
	_tafel("SCHALTFOLGE\n1  RUFEN\n2  LOCKEN\n3  HEBEL", _wand("o", 11.0, 1.9), Vector3.LEFT, Vector2(1.4, 1.1), 0.0032, true)


## Kaltes Licht an den Umspannern, ein warmer Kegel auf der Schaltwand, der Rest liegt im Halbdunkel.
func _licht() -> void:
	_strahler(_ort(6.4, 4.3, 6.3), _ort(2.0, 1.0, 6.3), 11.0, 54.0, Color(0.82, 0.93, 1.0), true, true)
	for z: float in [3.1, 9.5]:
		_strahler(_ort(5.0, 4.2, z), _ort(1.7, 1.2, z), 7.0, 32.0, BERNSTEIN, true, false)
	_strahler(_ort(9.9, 4.3, 9.0), _wand("s", 9.9, 1.3), 6.0, 50.0, Color(1.0, 0.82, 0.58), true, false)
	_hallenlampe(_ort(-2.6, 3.6, 6.3), true, false, 5.0, 60.0)
	_hallenlampe(_ort(7.7, 3.6, 2.6), false, true, 6.0, 60.0)
	for z: float in [3.1, 9.5]:
		_glimmen(_ort(3.0, 1.6, z), EIS, 0.8, 4.5)
	_glimmen(_ort(9.9, 1.6, 11.4), BERNSTEIN, 0.7, 4.0)
