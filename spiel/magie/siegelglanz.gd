extends RefCounted
## Eine gemeinsame Geometrie pro Siegel. Auch ein ganzer Splitterkranz ist nur ein Mesh.
static var netze := {}

static func _kristall(s: SurfaceTool, fuss: Vector3, spitze: Vector3, r: float) -> void:
	var achse := (spitze - fuss).normalized()
	var x := achse.cross(Vector3.UP if absf(achse.y) < 0.95 else Vector3.RIGHT).normalized() * r
	var y := achse.cross(x)
	var m := fuss.lerp(spitze, 0.37)
	var e := [m+x, m+y, m-x, m-y]
	for i in 4:
		var a: Vector3 = e[i]
		var b: Vector3 = e[(i+1)%4]
		for v: Vector3 in [fuss,b,a,a,b,spitze]:
			s.set_color(Color.WHITE if v == spitze else Color(0.12,0.12,0.12) if v == fuss else Color(0.78,0.78,0.78) if i%2 else Color(0.32,0.32,0.32))
			s.add_vertex(v)

static func _netz(id: String, farbe: Color) -> ArrayMesh:
	if netze.has(id):
		return netze[id]
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		var d := Vector3.RIGHT.rotated(Vector3.UP, TAU*i/12.0)
		var h := 0.55 + 0.45 * sin(i*4.3)
		match id:
			"Eispanzer":
				_kristall(s,d*0.25,d*0.52+Vector3.UP*(0.78+h),0.17)
			"Null Kelvin":
				var strahl := Vector3(d.x, sin(i*7.7), d.z)
				_kristall(s,strahl*0.14,strahl*(0.48+h*0.47),0.075)
			"Vesper IX":
				_kristall(s,d*0.46,d*0.27+Vector3.UP*(0.3+h*0.44),0.07)
			"Entgleisung":
				var p := Vector3(0.23 if i%2 else -0.23,0,i*0.13-0.7)
				_kristall(s,p,p+Vector3(0,h*0.43,0.42),0.042)
			"Sender 03:12":
				_kristall(s,d*0.57,d*0.57+Vector3.UP*(0.07+h*0.34),0.04)
			"Titanenherz":
				_kristall(s,d*0.25,d+Vector3.UP*h*0.23,0.13)
			"Erbsünde":
				var stern := Vector3(d.x,d.z,0)
				_kristall(s,Vector3.ZERO,stern*(0.94 if i%3==0 else 0.42),0.06)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = farbe.lightened(0.14) * 1.65
	s.set_material(mat)
	netze[id] = s.commit()
	return netze[id]

static func zeigen(welt: Node, id: String, ort: Vector3, farbe: Color, dauer: float, faktor: float, richtung: Vector3) -> void:
	var m := MeshInstance3D.new()
	m.mesh = _netz(id,farbe)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_meta(&"siegel",id)
	welt.add_child(m)
	m.global_position = ort
	m.rotation.y = atan2(richtung.x,richtung.z)
	m.scale = Vector3.ONE*0.06
	var t := m.create_tween()
	t.tween_property(m,"scale",Vector3.ONE*faktor,0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(m,"scale",Vector3.ONE*0.01,0.16).set_delay(maxf(0,dauer-0.29)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(m.queue_free)
