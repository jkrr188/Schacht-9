class_name Nahkampfmodell
extends RefCounted
## Die Nahkampfwaffen aus Kästen, passend zu den Kasten-Handschuhen: dunkler brünierter Stahl mit blank geschliffener
## Schneide, abgegriffenes Holz, Lederwicklung, Messingnieten. Pixel-Kacheln aus Werkstoffe wie Hände und Wunderwaffen.
## Lage im Modell: die rechte Faust greift am Ursprung, der Stiel läuft entlang +Y zur Klinge bzw. zum Kopf, die Schneide
## zeigt nach -Z, die flachen Seiten nach ±X. Zweihändige Waffen fasst die linke Hand weiter unten (griff_abstand).
## Teile mit Schneide (Meta „klinge“) bekommen je Modell einen eigenen Stoff, damit Blut darauf bleiben kann.

const DICHTE := 12.0    ## Kacheln je Meter: Pixel so groß wie auf den Handschuhen

## Teile je Waffe: [Größe, Ort, Stoff, Neigung um X (Grad), Schneide]. Stoffe siehe _stoffe().
const TEILE := {
	"messer": [   # Grubenmesser: kurze Klinge mit Blutrinne, Sägerücken, Faustbügel und Messingknauf
		[Vector3(0.026, 0.1, 0.03), Vector3(0, -0.02, 0), "nussholz"],
		[Vector3(0.03, 0.018, 0.034), Vector3(0, -0.078, 0.002), "messing"],
		[Vector3(0.03, 0.014, 0.074), Vector3(0, 0.036, -0.012), "stahl"],
		[Vector3(0.012, 0.118, 0.008), Vector3(0, -0.022, -0.046), "stahl"],
		[Vector3(0.012, 0.012, 0.016), Vector3(0, -0.078, -0.04), "stahl"],
		[Vector3(0.008, 0.16, 0.032), Vector3(0, 0.124, 0.0), "stahl"],
		[Vector3(0.009, 0.15, 0.008), Vector3(0, 0.12, -0.017), "schneide", 0, true],
		[Vector3(0.0088, 0.1, 0.007), Vector3(0, 0.11, 0.004), "rinne"],
		[Vector3(0.008, 0.03, 0.03), Vector3(0, 0.205, -0.004), "stahl", 45],
		[Vector3(0.0092, 0.024, 0.01), Vector3(0, 0.212, -0.012), "schneide", 45, true],
		[Vector3(0.009, 0.009, 0.009), Vector3(0, 0.07, 0.017), "stahl", 45],
		[Vector3(0.009, 0.009, 0.009), Vector3(0, 0.09, 0.017), "stahl", 45],
		[Vector3(0.009, 0.009, 0.009), Vector3(0, 0.11, 0.017), "stahl", 45],
	],
	"machete": [   # lange, vorn breitere Klinge, Holzgriff mit Messingnieten, Hakenknauf
		[Vector3(0.026, 0.11, 0.034), Vector3(0, -0.015, 0), "nussholz"],
		[Vector3(0.029, 0.008, 0.009), Vector3(0, -0.045, 0), "messing"],
		[Vector3(0.029, 0.008, 0.009), Vector3(0, 0.015, 0), "messing"],
		[Vector3(0.03, 0.022, 0.04), Vector3(0, -0.074, 0.008), "stahl", -15],
		[Vector3(0.012, 0.026, 0.042), Vector3(0, 0.052, 0.0), "stahl"],
		[Vector3(0.006, 0.3, 0.048), Vector3(0, 0.215, 0.0), "stahl"],
		[Vector3(0.006, 0.09, 0.062), Vector3(0, 0.395, -0.006), "stahl"],
		[Vector3(0.0062, 0.05, 0.05), Vector3(0, 0.445, -0.004), "stahl", -35],
		[Vector3(0.007, 0.34, 0.008), Vector3(0, 0.25, -0.028), "schneide", 0, true],
		[Vector3(0.007, 0.06, 0.008), Vector3(0, 0.448, -0.03), "schneide", -35, true],
		[Vector3(0.0066, 0.2, 0.006), Vector3(0, 0.2, 0.019), "rinne"],
	],
	"feueraxt": [   # Holzstiel mit Lederwicklung, roter Kopf mit blanker Schneide und Dorn
		[Vector3(0.03, 0.66, 0.034), Vector3(0, 0.11, 0), "holz"],
		[Vector3(0.034, 0.15, 0.038), Vector3(0, -0.145, 0), "leder"],
		[Vector3(0.036, 0.02, 0.04), Vector3(0, -0.226, 0), "stahl"],
		[Vector3(0.042, 0.074, 0.1), Vector3(0, 0.4, -0.02), "stahl"],
		[Vector3(0.026, 0.12, 0.08), Vector3(0, 0.4, -0.1), "lack"],
		[Vector3(0.022, 0.16, 0.05), Vector3(0, 0.4, -0.16), "lack"],
		[Vector3(0.024, 0.17, 0.016), Vector3(0, 0.4, -0.19), "schneide", 0, true],
		[Vector3(0.026, 0.032, 0.09), Vector3(0, 0.41, 0.07), "lack"],
		[Vector3(0.018, 0.02, 0.04), Vector3(0, 0.41, 0.13), "stahl"],
		[Vector3(0.044, 0.012, 0.104), Vector3(0, 0.44, -0.02), "stahl"],
	],
	"keilhaue": [   # Spitzhacke aus dem Schacht: Eschenstiel mit Warnband, gebogene Spitze, Meißel hinten
		[Vector3(0.032, 0.64, 0.034), Vector3(0, 0.12, 0), "esche"],
		[Vector3(0.036, 0.02, 0.038), Vector3(0, 0.26, 0), "warn"],
		[Vector3(0.036, 0.02, 0.038), Vector3(0, 0.3, 0), "warn"],
		[Vector3(0.036, 0.02, 0.038), Vector3(0, 0.28, 0), "gummi"],
		[Vector3(0.035, 0.14, 0.038), Vector3(0, -0.14, 0), "leder"],
		[Vector3(0.044, 0.064, 0.054), Vector3(0, 0.42, 0), "stahl"],
		[Vector3(0.03, 0.036, 0.09), Vector3(0, 0.425, -0.07), "stahl"],
		[Vector3(0.024, 0.028, 0.07), Vector3(0, 0.412, -0.14), "stahl", 12],
		[Vector3(0.017, 0.02, 0.05), Vector3(0, 0.394, -0.195), "stahl", 25],
		[Vector3(0.012, 0.014, 0.022), Vector3(0, 0.381, -0.222), "schneide", 30, true],
		[Vector3(0.03, 0.03, 0.08), Vector3(0, 0.425, 0.065), "stahl"],
		[Vector3(0.034, 0.05, 0.016), Vector3(0, 0.42, 0.108), "schneide", 0, true],
	],
	"vorschlaghammer": [   # langer Stiel mit Gummigriff, Schutzhülse, schwerer Kopf mit blank geschlagenen Bahnen
		[Vector3(0.032, 0.7, 0.036), Vector3(0, 0.11, 0), "esche"],
		[Vector3(0.037, 0.17, 0.041), Vector3(0, -0.15, 0), "gummi"],
		[Vector3(0.04, 0.012, 0.044), Vector3(0, -0.24, 0), "stahl"],
		[Vector3(0.037, 0.08, 0.041), Vector3(0, 0.375, 0), "stahl"],
		[Vector3(0.092, 0.092, 0.22), Vector3(0, 0.46, 0), "stahl"],
		[Vector3(0.082, 0.082, 0.012), Vector3(0, 0.46, -0.114), "schneide", 0, true],
		[Vector3(0.082, 0.082, 0.012), Vector3(0, 0.46, 0.114), "schneide", 0, true],
		[Vector3(0.096, 0.016, 0.16), Vector3(0, 0.46, 0), "lack"],
		[Vector3(0.034, 0.008, 0.04), Vector3(0, 0.509, 0), "holz"],
	],
	"stimmgabel": [   # Stimmgabel aus dem Stimmwerk: gewickelter Griff, glimmender Kern im Käfig, zwei singende Zinken
		[Vector3(0.03, 0.12, 0.03), Vector3(0, -0.01, 0), "gummi"],
		[Vector3(0.036, 0.012, 0.036), Vector3(0, -0.07, 0), "messing"],
		[Vector3(0.036, 0.012, 0.036), Vector3(0, 0.05, 0), "messing"],
		[Vector3(0.02, 0.1, 0.02), Vector3(0, 0.11, 0), "stahl"],
		[Vector3(0.026, 0.05, 0.026), Vector3(0, 0.11, 0), "kern"],
		[Vector3(0.04, 0.01, 0.04), Vector3(0, 0.08, 0), "stahl"],
		[Vector3(0.04, 0.01, 0.04), Vector3(0, 0.14, 0), "stahl"],
		[Vector3(0.104, 0.032, 0.03), Vector3(0, 0.175, 0), "stahl"],
		[Vector3(0.022, 0.32, 0.026), Vector3(-0.041, 0.35, 0), "stahl"],
		[Vector3(0.022, 0.32, 0.026), Vector3(0.041, 0.35, 0), "stahl"],
		[Vector3(0.004, 0.3, 0.02), Vector3(-0.0285, 0.35, 0), "schneide", 0, true],
		[Vector3(0.004, 0.3, 0.02), Vector3(0.0285, 0.35, 0), "schneide", 0, true],
		[Vector3(0.003, 0.26, 0.006), Vector3(-0.0525, 0.35, 0), "kern"],
		[Vector3(0.003, 0.26, 0.006), Vector3(0.0525, 0.35, 0), "kern"],
		[Vector3(0.018, 0.014, 0.022), Vector3(-0.041, 0.515, 0), "stahl"],
		[Vector3(0.018, 0.014, 0.022), Vector3(0.041, 0.515, 0), "stahl"],
	],
}


## Baut eine Nahkampfwaffe. eigen = Schneiden mit eigenem Stoff (in der Hand: Blut bleibt nur an dieser Waffe).
static func bauen(id: String, eigen := false) -> Node3D:
	var wurzel := Node3D.new()
	wurzel.name = id
	var stoffe := _stoffe(id)
	var klingen: Array[StandardMaterial3D] = []
	var eigene: StandardMaterial3D = null
	for teil: Array in TEILE.get(id, TEILE.messer):
		var stoff: Material = stoffe.get(teil[2], stoffe.stahl)
		var schneide: bool = teil.size() > 4 and bool(teil[4])
		if schneide and eigen:
			if eigene == null:
				eigene = (stoff as StandardMaterial3D).duplicate() as StandardMaterial3D
				klingen.append(eigene)
			stoff = eigene
		var netz := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = teil[0]
		box.material = stoff
		netz.mesh = box
		netz.position = teil[1]
		if teil.size() > 3:
			netz.rotation_degrees.x = float(teil[3])
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if schneide:
			netz.set_meta("klinge", true)
		wurzel.add_child(netz)
	wurzel.set_meta("klingen", klingen)
	return wurzel


## Länge vom Griff bis zur Spitze (Meter, für Tafel und Rohrpost).
static func laenge(id: String) -> float:
	var oben := 0.0
	var unten := 0.0
	for teil: Array in TEILE.get(id, TEILE.messer):
		var g: Vector3 = teil[0]
		var o: Vector3 = teil[1]
		oben = maxf(oben, o.y + g.y * 0.5)
		unten = minf(unten, o.y - g.y * 0.5)
	return oben - unten


## Stoffe einer Waffe (geteilt über Werkstoffe; nur das Glimmen der Stimmgabel ist eigen).
static func _stoffe(id: String) -> Dictionary:
	var d := Nahkampf.laden(id)
	var kern := Stoffe.leucht(d.leuchten if d.leuchten.a > 0.0 else Color(0.6, 0.88, 1.0), 2.2)
	return {
		"stahl": Werkstoffe.stoff("stahl", Color(0.16, 0.165, 0.17), DICHTE),
		"schneide": Werkstoffe.stoff("stahl", Color(0.6, 0.61, 0.62), DICHTE, 0.3, 0.9),
		"rinne": Werkstoffe.stoff("stahl", Color(0.08, 0.082, 0.085), DICHTE),
		"holz": Werkstoffe.stoff("holz", Color(0.44, 0.27, 0.14), DICHTE),
		"esche": Werkstoffe.stoff("holz", Color(0.55, 0.4, 0.24), DICHTE),
		"nussholz": Werkstoffe.stoff("holz", Color(0.3, 0.18, 0.1), DICHTE * 1.5),
		"leder": Werkstoffe.stoff("anzug", Color(0.22, 0.14, 0.09), DICHTE * 1.5),
		"gummi": Werkstoffe.stoff("gummi", Color(0.1, 0.105, 0.11), DICHTE * 1.5),
		"messing": Werkstoffe.stoff("stahl", Color(0.62, 0.47, 0.2), DICHTE, 0.4, 0.85),
		"lack": Werkstoffe.stoff("platte", Color(0.42, 0.07, 0.05), DICHTE, 0.62, 0.3),
		"warn": Werkstoffe.stoff("platte", Color(0.72, 0.54, 0.08), DICHTE, 0.7, 0.2),
		"kern": kern,
	}
