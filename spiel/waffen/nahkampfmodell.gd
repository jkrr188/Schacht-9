class_name Nahkampfmodell
extends RefCounted
## Die Nahkampfwaffen, gebaut in Blender (blender/nahkampf.py, Ausgabe assets/nahkampf/<name>.glb): kantig wie die
## Kasten-Handschuhe, aber mit echten Umrissen. Jeder Stoff im Modell heißt wie ein Eintrag in _stoffe() und wird hier
## durch die Pixel-Kacheln aus Werkstoffe ersetzt: dunkler brünierter Stahl mit blank geschliffener Schneide,
## abgegriffenes Holz, Lederwicklung, Messingnieten – wie Hände und Schusswaffen.
## Lage im Modell: die rechte Faust greift am Ursprung, der Stiel läuft entlang +Y zur Klinge bzw. zum Kopf, die Schneide
## zeigt nach -Z, die flachen Seiten nach ±X. Zweihändige Waffen fasst die linke Hand weiter unten (griff_abstand).
## Der Stoff „schneide“ wird je Modell kopiert (Meta „klingen“), damit Blut nur an dieser Waffe bleibt.

const ORDNER := "res://assets/nahkampf/"
const DICHTE := 12.0    ## Kacheln je Meter: Pixel so groß wie auf den Handschuhen

static var _laengen := {}
static var _kerne := {}     ## Farbe → glimmender Stoff


## Baut eine Nahkampfwaffe. eigen = Schneiden mit eigenem Stoff (in der Hand: Blut bleibt nur an dieser Waffe).
static func bauen(id: String, eigen := false) -> Node3D:
	var pfad := ORDNER + id + ".glb"
	if not ResourceLoader.exists(pfad):
		pfad = ORDNER + Nahkampf.START + ".glb"
	var wurzel := (load(pfad) as PackedScene).instantiate() as Node3D
	wurzel.name = id
	var stoffe := _stoffe(id)
	var klingen: Array[StandardMaterial3D] = []
	var eigene: StandardMaterial3D = null
	for knoten in wurzel.find_children("*", "MeshInstance3D", true, false):
		var netz := knoten as MeshInstance3D
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in netz.mesh.get_surface_count():
			var alt := netz.mesh.surface_get_material(i)
			var name := alt.resource_name if alt else "stahl"
			var stoff: Material = stoffe.get(name, stoffe.stahl)
			if name == "schneide" and eigen:
				if eigene == null:
					eigene = (stoff as StandardMaterial3D).duplicate() as StandardMaterial3D
					klingen.append(eigene)
				stoff = eigene
			netz.set_surface_override_material(i, stoff)
	wurzel.set_meta("klingen", klingen)
	return wurzel


## Länge vom Griff bis zur Spitze (Meter, für Tafel und Rohrpost).
static func laenge(id: String) -> float:
	if not _laengen.has(id):
		var pfad := ORDNER + id + ".glb"
		var m := (load(pfad if ResourceLoader.exists(pfad) else ORDNER + Nahkampf.START + ".glb") as PackedScene).instantiate() as Node3D
		_laengen[id] = Bau.umriss(m).size.y
		m.free()
	return float(_laengen[id])


## Stoffe einer Waffe (geteilt über Werkstoffe; nur das Glimmen der Stimmgabel ist eigen).
static func _stoffe(id: String) -> Dictionary:
	var d := Nahkampf.laden(id)
	var farbe := d.leuchten if d.leuchten.a > 0.0 else Color(0.6, 0.88, 1.0)
	if not _kerne.has(farbe):   # bleibt bestehen: ein Stoff, der mit dem Netz stirbt, bringt den Renderer beim Freigeben aus dem Tritt
		_kerne[farbe] = Stoffe.leucht(farbe, 2.2)
	var kern: StandardMaterial3D = _kerne[farbe]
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
