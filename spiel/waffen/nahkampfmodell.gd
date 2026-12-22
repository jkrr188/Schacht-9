class_name Nahkampfmodell
extends RefCounted
## Bunkerstahl-Modelle auf dem gemeinsamen Atlas der Waffen, mit demselben Stoff (Waffenoptik.hiebwaffe: blanke Kanten, Kratzer,
## geöltes Holz). Lage im Modell: die rechte Faust greift am Ursprung, der Stiel läuft entlang +Y zur Klinge bzw. zum Kopf, die
## Schneide zeigt nach -Z, die flachen Seiten nach ±X. Zweihändige Waffen fasst die linke Hand weiter unten (griff_abstand).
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
	var klingen: Array[ShaderMaterial] = []
	for knoten in wurzel.find_children("*", "MeshInstance3D", true, false):
		var netz := knoten as MeshInstance3D
		netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		netz.mesh = Waffenoptik.hiebwaffe(netz.mesh, "%s#%s" % [id, netz.name])
		for i in netz.mesh.get_surface_count():
			var stoff := netz.mesh.surface_get_material(i) as ShaderMaterial
			if stoff.resource_name == "schneide" and eigen:
				if klingen.is_empty():
					klingen.append(stoff.duplicate() as ShaderMaterial)
				netz.set_surface_override_material(i, klingen[0])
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
