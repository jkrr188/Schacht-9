class_name Sondermodell
extends RefCounted
## Die Wunderwaffen, gebaut in Blender (blender/sonderwaffen.py, Ausgabe assets/waffen/sonder/<id>.glb): schweres
## Bunkergerät mit Kühlrippen, Seitenfenstern, hinter deren Gittern Energiezellen in der Kennfarbe (FARBEN) glimmen,
## Kabeln und Anzeige. Dazu die Einzelstücke, die nur an einer Wand hängen: die „Wespe“, die vergoldete
## Maschinenpistole des Direktors, und die „Schlagwetter“, die glühende Schrotflinte der Geheimkammer.
## Jede Fläche im Modell heißt nach ihrem Stoff (Eintrag in _stoffe_von) und bekommt hier die Pixel-Kacheln aus
## Werkstoffe, wie Hände, Nahkampfwaffen und Schusswaffen; „kern“ glimmt in der Kennfarbe, „glut0“ … „glut3“ tragen
## die Tarnung „Glut“ (glut.gdshader) mit je eigenem Ausschnitt des Musters.

const ORDNER := "res://assets/waffen/sonder/"
const VISIER_OBEN := 0.44   ## Oberkante von Kimme und Korn der Einzelstücke (zugleich höchster Punkt des Modells)
const DICHTE := 1.6   ## Kacheln je Einheit des Modells: Pixel so groß wie auf den anderen Waffen

const FARBEN := {
	"zerleger": Color(0.18, 0.87, 0.78),
	"nietkanone": Color(1.0, 0.56, 0.16),
	"bohrkopf": Color(0.45, 0.68, 1.0),
	"wespe": Color(1.0, 0.78, 0.3),
	"schlagwetter": Color(1.0, 0.42, 0.1),
}
const GLUT := preload("res://waffen/glut.gdshader")

## Kennung → Stoffe. Bleiben bestehen: Ein Stoff, der nur am Netz hängt und mit ihm stirbt, bringt den Renderer beim
## Freigeben aus dem Tritt.
static var _stoffe := {}


static func bauen(id: String) -> Node3D:
	var modell := (load(ORDNER + id + ".glb") as PackedScene).instantiate() as Node3D
	modell.name = id
	var stoffe := _stoffe_von(id)
	for knoten in modell.find_children("*", "MeshInstance3D", true, false):
		var netz := knoten as MeshInstance3D
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in netz.mesh.get_surface_count():
			var alt := netz.mesh.surface_get_material(i)
			var name := alt.resource_name if alt else "stahl"
			netz.set_surface_override_material(i, stoffe.get(name, stoffe.stahl))
	return modell


## Die Stoffe einer Waffe: brünierter Stahl, Gummi und Gehäuseplatten in gedämpfter Kennfarbe für die Wunderwaffen,
## poliertes Gold mit schwarzen Streifen für die Wespe, Glut und Stahl für die Schlagwetter.
static func _stoffe_von(id: String) -> Dictionary:
	if _stoffe.has(id):
		return _stoffe[id]
	var farbe: Color = FARBEN.get(id, Color(0.6, 0.6, 0.6))
	var d := {
		"stahl": Werkstoffe.stoff("stahl", Color(0.16, 0.165, 0.17), DICHTE),
		"gummi": Werkstoffe.stoff("gummi", Color(0.13, 0.135, 0.14), DICHTE * 1.5),
		"hell": Werkstoffe.stoff("stahl", Color(0.32, 0.33, 0.34), DICHTE, 0.5, 0.8),
		"lack": Werkstoffe.stoff("platte", farbe.darkened(0.55), DICHTE, 0.6, 0.35),
		"kern": _leucht(farbe.darkened(0.27), farbe, 1.1),
	}
	match id:
		"wespe":
			d.gold = _glanz(Werkstoffe.stoff("stahl", Color(1.0, 0.74, 0.26), DICHTE * 1.4, 0.24, 0.85), 0.22)
			d.altgold = _glanz(Werkstoffe.stoff("platte", Color(0.72, 0.5, 0.16), DICHTE * 1.4, 0.38, 0.85), 0.14)
			d.schwarz = Werkstoffe.stoff("gummi", Color(0.05, 0.05, 0.055), DICHTE * 1.5)
			d.wlack = Werkstoffe.stoff("stahl", Color(0.06, 0.06, 0.065), DICHTE * 1.4, 0.3, 0.6)
			d.stein = _leucht(Color(1.0, 0.62, 0.1), Color(1.0, 0.6, 0.1), 1.4)
		"schlagwetter":
			d.stahl = Werkstoffe.stoff("stahl", Color(0.1, 0.1, 0.105), DICHTE * 1.4, 0.4, 0.8)
			d.gummi = Werkstoffe.stoff("gummi", Color(0.05, 0.05, 0.055), DICHTE * 1.5)
			d.kern = _leucht(Color(1.0, 0.45, 0.1), Color(1.0, 0.4, 0.05), 2.2)
			for teil in 4:
				d["glut%d" % teil] = _glut(teil)
	_stoffe[id] = d
	return d


static func _leucht(grund: Color, licht: Color, staerke: float) -> StandardMaterial3D:
	var s := StandardMaterial3D.new()
	s.albedo_color = grund
	s.emission_enabled = true
	s.emission = licht
	s.emission_energy_multiplier = staerke
	return s


## Tarnung „Glut“: je Teil ein eigener Ausschnitt des Musters, damit gleiche Flächen nicht gleich aussehen.
static func _glut(teil: int) -> ShaderMaterial:
	var s := ShaderMaterial.new()
	s.shader = GLUT
	s.set_shader_parameter("versatz", Vector3(teil * 1.7, teil * 0.6, teil * 2.3))
	return s


## Gold, das auch im Dunkeln als Gold zu lesen ist: eigene Kopie des Stoffs mit einem schwachen warmen Schimmer.
static func _glanz(stoff: StandardMaterial3D, staerke: float) -> StandardMaterial3D:
	var s := stoff.duplicate() as StandardMaterial3D
	s.emission_enabled = true
	s.emission = s.albedo_color
	s.emission_energy_multiplier = staerke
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
