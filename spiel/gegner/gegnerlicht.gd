class_name Gegnerlicht
extends RefCounted
## Licht, das ein Gegner mit sich trägt (Glüher, Scheinwerfer und Spulen der Bosse): ohne Schatten, und es leuchtet nur
## den Bereich aus, in dem der Gegner gerade steht (sonst schiene es im Bunker durch die Wände, siehe Bunker.ebene_von).
## Schläft der Gegner (Raumschlaf), ist auch sein Licht aus. ausrichten() rufen die Verhalten in ihrem Takt auf.


## Punktlicht am Gegner (ort im Raum des Gegners bzw. des Knotens, an dem es hängt).
static func punkt(an: Node3D, farbe: Color, energie: float, weite: float, ort := Vector3.ZERO) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = farbe
	l.light_energy = energie
	l.omni_range = weite
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	l.light_volumetric_fog_energy = 1.5
	l.position = ort
	an.add_child(l)
	return l


## Lichtkegel nach vorn (+Z des Knotens, an dem er hängt).
static func kegel(an: Node3D, farbe: Color, energie: float, weite: float, winkel: float, ort := Vector3.ZERO) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = farbe
	l.light_energy = energie
	l.spot_range = weite
	l.spot_angle = winkel
	l.spot_angle_attenuation = 0.7
	l.shadow_enabled = false
	l.light_volumetric_fog_energy = 3.0
	l.position = ort
	l.rotation = Vector3(0, PI, 0)   # SpotLight leuchtet nach -Z
	an.add_child(l)
	return l


## Nur im Bereich des Gegners leuchten; schläft er, ist das Licht aus.
static func ausrichten(licht: Light3D, z: Zombie) -> void:
	if not is_instance_valid(licht) or not is_instance_valid(z) or not z.is_inside_tree():
		return
	licht.visible = not z.schlaeft
	var ebene := Bunker.ebene_bei(z.global_position) if z.get_parent() is Bunker else 0
	licht.light_cull_mask = (ebene | Beleuchtung.ALLGEMEIN) if ebene != 0 else 0xFFFFF


## Licht langsam ausgehen lassen (Tod, zerschossen).
static func aus(licht: Light3D, dauer := 1.2) -> void:
	if is_instance_valid(licht) and licht.is_inside_tree():
		licht.create_tween().tween_property(licht, "light_energy", 0.0, dauer)
