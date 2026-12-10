class_name Sondermodell
extends RefCounted
## Die Wunderwaffen aus Kästen und Rohren: schweres Bunkergerät mit Bolzen, Kühlrippen, Leitungen und einer
## glimmenden Anzeige in der Kennfarbe (FARBEN). Dazu die Einzelstücke, die nur an einer Wand hängen: die „Wespe“,
## die vergoldete Maschinenpistole des Direktors, und die „Schlagwetter“, die glühende Schrotflinte der Geheimkammer.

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


static func bauen(id: String) -> Node3D:
	if id == "wespe":
		return _wespe()
	if id == "schlagwetter":
		return _schlagwetter()
	var modell := Node3D.new()
	var farbe: Color = FARBEN[id]
	# Bunker-Stil: brünierter Stahl, Gummigriff, Gehäuseplatten in gedämpfter Kennfarbe (Pixel-Kacheln wie Waffen und Hände)
	var stahl := Werkstoffe.stoff("stahl", Color(0.16, 0.165, 0.17), DICHTE)
	var dunkel := Werkstoffe.stoff("gummi", Color(0.13, 0.135, 0.14), DICHTE * 1.5)
	var hell := Werkstoffe.stoff("stahl", Color(0.32, 0.33, 0.34), DICHTE, 0.5, 0.8)
	var lack := Werkstoffe.stoff("platte", farbe.darkened(0.55), DICHTE, 0.6, 0.35)
	var kern := StandardMaterial3D.new()
	kern.albedo_color = farbe.darkened(0.27)
	kern.emission_enabled = true
	kern.emission = farbe
	kern.emission_energy_multiplier = 0.85
	_kasten(modell, Vector3(0.47, 0.92, 0.46), Vector3(-0.15, -0.3, 0), dunkel, 11)
	_kasten(modell, Vector3(1.2, 0.51, 0.64), Vector3(0.29, 0.15, 0), stahl)
	_kasten(modell, Vector3(0.65, 0.30, 0.43), Vector3(-0.54, 0.16, 0), dunkel)
	for seite in [-1, 1]:
		_kasten(modell, Vector3(0.9, 0.15, 0.038), Vector3(0.34, 0.28, 0.33 * seite), lack)
		for i in 5:   # Bolzen auf den Seitenplatten
			_kasten(modell, Vector3(0.045, 0.045, 0.03), Vector3(-0.04 + i * 0.19, 0.28, 0.355 * seite), hell)
		_rohr(modell, Vector3(0.3, -0.07, 0.3 * seite), 0.035, 0.035, 1.05, hell)   # Leitung unten am Gehäuse
	for i in 6:   # Kühlrippen oben
		_kasten(modell, Vector3(0.05, 0.08, 0.52), Vector3(0.02 + i * 0.15, 0.445, 0), stahl)
	_kasten(modell, Vector3(0.2, 0.035, 0.2), Vector3(-0.5, 0.325, 0), stahl)        # Anzeige hinten oben: Rahmen …
	_kasten(modell, Vector3(0.13, 0.04, 0.13), Vector3(-0.5, 0.33, 0), kern)        # … und Glimmfeld
	_kasten(modell, Vector3(0.22, 0.06, 0.5), Vector3(-0.15, 0.2, 0), hell)        # Klemmring zwischen Gehäuse und Rückteil
	match id:
		"zerleger":
			for seite in [-1, 1]:
				_kasten(modell, Vector3(1.32, 0.2, 0.17), Vector3(1.0, 0.23, seite * 0.27), hell)
				for i in 4:
					_kasten(modell, Vector3(0.12, 0.1, 0.07), Vector3(0.72 + i * 0.24, 0.25, seite * 0.37), kern)
			_rohr(modell, Vector3(0.98, 0.2, 0), 0.24, 0.15, 0.61, kern)
		"nietkanone":
			_rohr(modell, Vector3(1.2, 0.18, 0), 0.16, 0.16, 1.12, hell)
			_rohr(modell, Vector3(1.52, 0.18, 0), 0.24, 0.24, 0.26, lack)
			_kasten(modell, Vector3(0.74, 0.42, 0.48), Vector3(0.79, -0.23, 0), dunkel, -12)
			for i in 4:
				_kasten(modell, Vector3(0.1, 0.09, 0.04), Vector3(0.55 + i * 0.16, -0.16, 0.25), kern)
		"bohrkopf":
			_rohr(modell, Vector3(0.87, 0.17, 0), 0.32, 0.29, 0.63, lack)
			_rohr(modell, Vector3(1.14, 0.17, 0), 0.26, 0.26, 0.09, kern)
			var spitze := bohrer(hell)
			modell.add_child(spitze)
			spitze.position = Vector3(1.46, 0.17, 0)
	return modell


## Die Wespe: kurze Maschinenpistole, poliertes Gold mit schwarzen Wespenstreifen, gelochter Laufmantel,
## langes Stangenmagazin, Drahtschulterstütze und ein Bernstein als Korn.
static func _wespe() -> Node3D:
	var modell := Node3D.new()
	var gold := _glanz(Werkstoffe.stoff("stahl", Color(1.0, 0.74, 0.26), DICHTE * 1.4, 0.24, 0.85), 0.22)
	var altgold := _glanz(Werkstoffe.stoff("platte", Color(0.72, 0.5, 0.16), DICHTE * 1.4, 0.38, 0.85), 0.14)
	var schwarz := Werkstoffe.stoff("gummi", Color(0.05, 0.05, 0.055), DICHTE * 1.5)
	var lack := Werkstoffe.stoff("stahl", Color(0.06, 0.06, 0.065), DICHTE * 1.4, 0.3, 0.6)
	var stein := StandardMaterial3D.new()
	stein.albedo_color = Color(1.0, 0.62, 0.1)
	stein.emission_enabled = true
	stein.emission = Color(1.0, 0.6, 0.1)
	stein.emission_energy_multiplier = 1.4
	_kasten(modell, Vector3(1.05, 0.3, 0.22), Vector3(0.2, 0.15, 0), gold)                 # Gehäuse
	_kasten(modell, Vector3(1.0, 0.05, 0.14), Vector3(0.2, 0.32, 0), altgold)             # Schiene oben
	for i in 4:   # Wespenstreifen quer über das Gehäuse
		_kasten(modell, Vector3(0.09, 0.31, 0.232), Vector3(-0.16 + i * 0.2, 0.15, 0), lack)
	_rohr(modell, Vector3(1.05, 0.17, 0), 0.085, 0.085, 0.72, altgold)                    # Laufmantel …
	for i in 5:   # … mit Kühllöchern
		for seite in [-1, 1]:
			_kasten(modell, Vector3(0.06, 0.06, 0.02), Vector3(0.8 + i * 0.12, 0.17, 0.082 * seite), lack)
		_kasten(modell, Vector3(0.06, 0.02, 0.06), Vector3(0.8 + i * 0.12, 0.255, 0), lack)
	_rohr(modell, Vector3(1.45, 0.17, 0), 0.05, 0.05, 0.14, lack)                        # Mündung
	_rohr(modell, Vector3(1.4, 0.17, 0), 0.1, 0.1, 0.05, gold)
	_kasten(modell, Vector3(0.2, 0.5, 0.18), Vector3(-0.2, -0.2, 0), schwarz, 12)         # Griff
	_kasten(modell, Vector3(0.22, 0.05, 0.2), Vector3(-0.25, -0.45, 0), gold, 12)
	_kasten(modell, Vector3(0.34, 0.04, 0.05), Vector3(0.02, -0.12, 0), gold)             # Abzugsbügel
	_kasten(modell, Vector3(0.04, 0.14, 0.05), Vector3(0.17, -0.06, 0), gold)
	_kasten(modell, Vector3(0.15, 0.78, 0.13), Vector3(0.38, -0.36, 0), lack, -5)         # Stangenmagazin
	_kasten(modell, Vector3(0.17, 0.06, 0.15), Vector3(0.41, -0.74, 0), gold, -5)
	_kasten(modell, Vector3(0.2, 0.1, 0.17), Vector3(0.36, -0.03, 0), gold)               # Magazinschacht
	for seite in [-1, 1]:   # Drahtschulterstütze
		_kasten(modell, Vector3(0.62, 0.035, 0.035), Vector3(-0.62, 0.22, 0.085 * seite), gold)
	_kasten(modell, Vector3(0.05, 0.36, 0.22), Vector3(-0.93, 0.12, 0), gold)
	# Visier: Kimme aus zwei Backen mit Kerbe, Korn mit Bernstein. Beide enden auf derselben Höhe, und nichts am
	# Modell ragt höher: Beim Zielen liegt genau diese Oberkante in der Bildmitte (Waffe._pos_visier).
	# Die Kimme sitzt weit vorn auf der Schiene (nah am Auge würde sie das halbe Bild verdecken).
	_kasten(modell, Vector3(0.07, 0.03, 0.1), Vector3(0.45, 0.36, 0), altgold)            # Kimme: Fuß …
	for seite in [-1, 1]:
		_kasten(modell, Vector3(0.04, 0.065, 0.022), Vector3(0.45, VISIER_OBEN - 0.0325, 0.027 * seite), lack)   # … und Backen
	_kasten(modell, Vector3(0.05, 0.1, 0.05), Vector3(1.3, 0.29, 0), altgold)             # Korn: Sockel …
	_kasten(modell, Vector3(0.022, VISIER_OBEN - 0.34, 0.022), Vector3(1.3, (VISIER_OBEN + 0.34) / 2.0, 0), lack)   # … Stift …
	_kasten(modell, Vector3(0.03, 0.03, 0.03), Vector3(1.3, VISIER_OBEN - 0.015, 0), stein)                          # … Bernsteinperle
	_kasten(modell, Vector3(0.12, 0.07, 0.24), Vector3(0.5, 0.2, 0), stein)               # Stachel-Zeichen: Bernsteinband
	return modell


## Die Schlagwetter: Magazin-Schrotflinte, lang und kantig. Gehäuse, Handschutz und Schaft tragen die Tarnung „Glut“
## (schwarzer Stein mit glühenden Rissen, glut.gdshader), Lauf und Gasrohr sind brünierter Stahl, das Magazin ist
## ein dicker gebogener Kasten, vorn sitzt eine große Mündungsbremse, in der es glimmt.
static func _schlagwetter() -> Node3D:
	var modell := Node3D.new()
	var stahl := Werkstoffe.stoff("stahl", Color(0.1, 0.1, 0.105), DICHTE * 1.4, 0.4, 0.8)
	var gummi := Werkstoffe.stoff("gummi", Color(0.05, 0.05, 0.055), DICHTE * 1.5)
	var kern := StandardMaterial3D.new()
	kern.albedo_color = Color(1.0, 0.45, 0.1)
	kern.emission_enabled = true
	kern.emission = Color(1.0, 0.4, 0.05)
	kern.emission_energy_multiplier = 2.2
	_kasten(modell, Vector3(1.1, 0.3, 0.2), Vector3(0.15, 0.14, 0), _glut(0))                 # Gehäuse
	_kasten(modell, Vector3(0.98, 0.07, 0.16), Vector3(0.17, 0.32, 0), stahl)                 # Gehäusedeckel
	_kasten(modell, Vector3(0.7, 0.2, 0.22), Vector3(1.02, 0.1, 0), _glut(1))                 # Handschutz
	for i in 3:   # Kühlschlitze im Handschutz
		for seite in [-1, 1]:
			_kasten(modell, Vector3(0.14, 0.035, 0.02), Vector3(0.82 + i * 0.2, 0.12, 0.112 * seite), stahl)
	_rohr(modell, Vector3(1.3, 0.12, 0), 0.06, 0.06, 1.3, stahl)                              # Lauf
	_rohr(modell, Vector3(1.08, 0.26, 0), 0.04, 0.04, 0.8, stahl)                             # Gasrohr darüber
	_kasten(modell, Vector3(0.07, 0.2, 0.09), Vector3(1.5, 0.2, 0), stahl)                    # Gasblock
	_rohr(modell, Vector3(2.02, 0.12, 0), 0.1, 0.1, 0.24, stahl)                              # Mündungsbremse …
	for i in 2:
		_kasten(modell, Vector3(0.05, 0.215, 0.215), Vector3(1.96 + i * 0.1, 0.12, 0), kern)  # … mit Glut in den Schlitzen
	# Visier wie bei der Wespe: Kimme mit Kerbe weit vorn, Korn gleich hoch, beides die Oberkante des Modells
	_kasten(modell, Vector3(0.08, 0.03, 0.12), Vector3(0.5, 0.37, 0), stahl)                  # Kimme: Fuß …
	for seite in [-1, 1]:
		_kasten(modell, Vector3(0.04, VISIER_OBEN - 0.385, 0.024), Vector3(0.5, (VISIER_OBEN + 0.385) / 2.0, 0.03 * seite), stahl)   # … und Backen
	_kasten(modell, Vector3(0.06, 0.12, 0.07), Vector3(1.82, 0.24, 0), stahl)                 # Korn: Turm …
	_kasten(modell, Vector3(0.024, VISIER_OBEN - 0.3, 0.024), Vector3(1.82, (VISIER_OBEN + 0.3) / 2.0, 0), stahl)                  # … Stift …
	_kasten(modell, Vector3(0.03, 0.03, 0.03), Vector3(1.82, VISIER_OBEN - 0.015, 0), kern)                                         # … Glutperle
	_kasten(modell, Vector3(0.08, 0.05, 0.1), Vector3(0.35, 0.2, 0.15), stahl)                # Spannhebel
	_kasten(modell, Vector3(0.2, 0.5, 0.17), Vector3(-0.18, -0.2, 0), gummi, 14)              # Griff
	_kasten(modell, Vector3(0.36, 0.04, 0.05), Vector3(0.06, -0.13, 0), stahl)                # Abzugsbügel
	_kasten(modell, Vector3(0.04, 0.14, 0.05), Vector3(0.22, -0.06, 0), stahl)
	# dickes, gebogenes Kastenmagazin aus drei Stücken
	_kasten(modell, Vector3(0.3, 0.3, 0.17), Vector3(0.5, -0.14, 0), _glut(2), -6)
	_kasten(modell, Vector3(0.3, 0.3, 0.17), Vector3(0.55, -0.4, 0), _glut(2), -16)
	_kasten(modell, Vector3(0.3, 0.26, 0.17), Vector3(0.65, -0.63, 0), _glut(2), -28)
	_kasten(modell, Vector3(0.34, 0.05, 0.19), Vector3(0.72, -0.76, 0), stahl, -28)
	# Schaft: Glut mit Durchbruch, Gummikappe
	_kasten(modell, Vector3(0.8, 0.12, 0.17), Vector3(-0.78, 0.2, 0), _glut(3))
	_kasten(modell, Vector3(0.62, 0.1, 0.15), Vector3(-0.8, -0.06, 0), _glut(3), 16)
	_kasten(modell, Vector3(0.08, 0.42, 0.19), Vector3(-1.2, 0.08, 0), gummi)
	_kasten(modell, Vector3(0.16, 0.05, 0.215), Vector3(0.0, 0.14, 0), kern)                  # Glutband am Gehäuse
	return modell


## Tarnung „Glut“: je Teil ein eigener Ausschnitt des Musters, damit gleiche Kästen nicht gleich aussehen.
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


static func _kasten(wurzel: Node3D, masse: Vector3, ort: Vector3, stoff: Material, neigung := 0) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = masse
	var netz := _netz(wurzel, box, ort, stoff)
	netz.rotation_degrees.z = neigung
	return netz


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
