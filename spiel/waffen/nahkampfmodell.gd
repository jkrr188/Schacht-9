class_name Nahkampfmodell
extends RefCounted
## Bunkerstahl-Modelle mit gemeinsamem Texturatlas und eigener Farbgebung pro Modell.
## Lage im Modell: die rechte Faust greift am Ursprung, der Stiel läuft entlang +Y zur Klinge bzw. zum Kopf, die Schneide
## zeigt nach -Z, die flachen Seiten nach ±X. Zweihändige Waffen fasst die linke Hand weiter unten (griff_abstand).
## Der Stoff „schneide“ wird je Modell kopiert (Meta „klingen“), damit Blut nur an dieser Waffe bleibt.

const ORDNER := "res://assets/nahkampf/"

static var _laengen := {}


## Baut eine Nahkampfwaffe. eigen = Schneiden mit eigenem Stoff (in der Hand: Blut bleibt nur an dieser Waffe).
static func bauen(id: String, eigen := false) -> Node3D:
	var pfad := ORDNER + id + ".glb"
	if not ResourceLoader.exists(pfad):
		pfad = ORDNER + Nahkampf.START + ".glb"
	var wurzel := (load(pfad) as PackedScene).instantiate() as Node3D
	wurzel.name = id
	Waffenoptik.farben(wurzel)
	var klingen: Array[StandardMaterial3D] = []
	var eigene: StandardMaterial3D = null
	for knoten in wurzel.find_children("*", "MeshInstance3D", true, false):
		var netz := knoten as MeshInstance3D
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in netz.mesh.get_surface_count():
			var alt := netz.mesh.surface_get_material(i)
			var name := alt.resource_name if alt else "stahl"
			var stoff: Material = alt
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
