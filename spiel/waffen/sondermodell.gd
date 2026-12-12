class_name Sondermodell
extends RefCounted
## Sondermodelle mit eingebetteten Vertexfarben und eigenem Glutmaterial für Schlagwetter.
const ORDNER := "res://assets/waffen/sonder/"
const VISIER_OBEN := 0.44   ## Oberkante von Kimme und Korn der Einzelstücke (zugleich höchster Punkt des Modells)

const FARBEN := {
	"zerleger": Color(0.18, 0.87, 0.78),
	"nietkanone": Color(1.0, 0.56, 0.16),
	"bohrkopf": Color(0.45, 0.68, 1.0),
	"wespe": Color(1.0, 0.78, 0.3),
	"schlagwetter": Color(1.0, 0.42, 0.1),
}
const GLUT := preload("res://waffen/glut.gdshader")

## Flächenname → Glutmaterial. Bleiben bestehen: Ein Stoff, der nur am Netz hängt und mit ihm stirbt, bringt den Renderer beim
## Freigeben aus dem Tritt.
static var _stoffe := {}


static func bauen(id: String) -> Node3D:
	var modell := (load(ORDNER + id + ".glb") as PackedScene).instantiate() as Node3D
	modell.name = id
	Waffenoptik.farben(modell)
	if Waffenoptik.lackierung(id) != Herausforderungen.WERK:
		Waffenoptik.veredeln(modell, id)
	for knoten in modell.find_children("*", "MeshInstance3D", true, false):
		var netz := knoten as MeshInstance3D
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in netz.mesh.get_surface_count():
			var alt := netz.mesh.surface_get_material(i)
			var name := alt.resource_name if alt else "stahl"
			if name.begins_with("glut"):
				if not _stoffe.has(name):
					_stoffe[name] = _glut(name.trim_prefix("glut").to_int())
				netz.set_surface_override_material(i, _stoffe[name])
	return modell


## Tarnung „Glut“: je Teil ein eigener Ausschnitt des Musters, damit gleiche Flächen nicht gleich aussehen.
static func _glut(teil: int) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = GLUT
	s.set_shader_parameter("versatz", Vector3(teil * 1.7, teil * 0.6, teil * 2.3))
	return s


## Die fliegende Bohrspitze des Bohrkopfs (Geschoss): Kegel mit schraubenförmigen Rippen.
static func bohrer(stoff: Material) -> Node3D:
	var vorn := Node3D.new()
	_rohr(vorn, Vector3.ZERO, 0.03, 0.22, 0.71, stoff)
	for i in 7:
		var winkel := i * 0.93
		var radius := 0.21 - 0.023 * i
		var rippe := _kasten(vorn, Vector3(0.11, 0.09, 0.17),
			Vector3(i * 0.091 - 0.28, cos(winkel) * radius, sin(winkel) * radius), stoff)
		rippe.rotation.x = winkel
	return vorn


static func _kasten(wurzel: Node3D, masse: Vector3, ort: Vector3, stoff: Material) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = masse
	return _netz(wurzel, box, ort, stoff)


static func _rohr(wurzel: Node3D, ort: Vector3, vorn: float, hinten: float, laenge: float, stoff: Material) -> void:
	var zylinder := CylinderMesh.new()
	zylinder.top_radius = vorn
	zylinder.bottom_radius = hinten
	zylinder.height = laenge
	zylinder.radial_segments = 12
	zylinder.rings = 1
	_netz(wurzel, zylinder, ort, stoff).rotation_degrees.z = -90.0


static func _netz(wurzel: Node3D, form: PrimitiveMesh, ort: Vector3, stoff: Material) -> MeshInstance3D:
	var netz := MeshInstance3D.new()
	form.material = stoff
	netz.mesh = form
	netz.position = ort
	netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wurzel.add_child(netz)
	return netz
