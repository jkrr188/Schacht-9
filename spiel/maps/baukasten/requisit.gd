class_name Requisit
extends RefCounted
## Requisiten aus Blender aufstellen: Möbel, Lagergut, Technik und Licht aus res://assets/bunker/*.glb (gebaut mit
## blender/bunker/requisiten.py). Jedes Modell ist ein Netz mit wenigen Materialien; deren Namen sagen die Art
## („holz“, „lack-rot“, „leucht-schirm“ …), Godot setzt dafür die Werkstoffe des Bunkers ein (Stoffe.holz, Stoffe.metall, …).
##
## Zusammengelegte Stoffe (Name „modell:art“) sind weiß und bekommen ihre Farbe aus den Eckfarben des Modells; darin
## steckt auch die in Blender gebackene Verdeckung (Fugen, Unterseiten, Boden). Eigene Stoffe (ohne „:“) tragen ihre
## Farbe selbst und lassen sich je Aufstellung umfärben (farben = {"leder": Color(…)} oder ein Material).
## Netze und Materialien gibt es nur einmal: Alle Aufstellungen eines Modells teilen sie.

const ORDNER := "res://assets/bunker/"
const AB_SCHATTEN := 0.7   ## Modelle mit kleinerer Diagonale werfen keinen Schatten (spart Schattenzeichnen)

static var _netze := {}      ## Name → Mesh (Materialien ersetzt)
static var _stoffe := {}     ## Schlüssel → Material
static var _leucht := {}     ## Modell/Stoff → Leuchtmaterial (zum Schalten am Netz)
static var _namen := {}      ## Name → Stoffnamen je Fläche (die eingesetzten Werkstoffe tragen keinen Namen mehr)


## Stellt das Modell name auf: ort = Fußpunkt, drehung in Grad um y (0 = Vorderseite nach +z). fest: Kollisionsbox
## aus dem Umriss (wie Bau.modell), kollision gibt sie stattdessen in Modellmaßen vor (Mitte und Größe).
static func stellen(bau: Bau, name: String, ort: Vector3, drehung := 0.0, farben := {}, fest := true,
		skala := Vector3.ONE, kollision := AABB()) -> MeshInstance3D:
	var netz := netz_von(name)
	if netz == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = netz
	mi.position = ort
	mi.rotation.y = deg_to_rad(drehung)
	mi.scale = skala
	mi.layers = bau.ebene
	if (netz.get_aabb().size * skala).length() < AB_SCHATTEN:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_umfaerben(mi, name, farben)
	bau.wurzel.add_child(mi)
	if fest:
		var box := kollision if kollision.size != Vector3.ZERO else netz.get_aabb()
		var b := Basis(Vector3.UP, deg_to_rad(drehung))
		bau.kollision(Transform3D(b, ort + b * (box.get_center() * skala)), box.size * skala)
	return mi


## Bewegliches Teil aus einem Modell (ohne Kollision, noch ohne Eltern): Die Kammer hängt Zinken, Hämmer und Kristalle
## an eigene Knoten. farben wie bei stellen.
static func teil(name: String, farben := {}, ebene := 1) -> MeshInstance3D:
	var netz := netz_von(name)
	if netz == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = netz
	mi.layers = ebene
	if netz.get_aabb().size.length() < AB_SCHATTEN:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_umfaerben(mi, name, farben)
	return mi


## Stoffname einer Fläche, wie er im Modell steht („leucht-birne“, „monitor:farbe.2“ …).
static func stoffname(name: String, flaeche: int) -> String:
	netz_von(name)
	var liste: PackedStringArray = _namen.get(name, PackedStringArray())
	return liste[flaeche] if flaeche < liste.size() else ""


## Setzt je Fläche das Material aus farben ein (Schlüssel: voller Stoffname oder nur die Art, Wert Material oder Farbe).
static func _umfaerben(mi: MeshInstance3D, name: String, farben: Dictionary) -> void:
	if farben.is_empty():
		return
	var netz := mi.mesh
	for i in netz.get_surface_count():
		var schluessel := _art_name(stoffname(name, i))
		var wahl: Variant = farben.get(schluessel, farben.get(schluessel.get_slice("-", 0), null))
		if wahl is Material:
			mi.set_surface_override_material(i, wahl)
		elif wahl is Color:
			mi.set_surface_override_material(i, _stoff(schluessel, wahl, netz.surface_get_material(i)))


## Netz eines Modells mit den Werkstoffen des Bunkers (einmal geladen, dann geteilt). null, wenn es fehlt.
static func netz_von(name: String) -> Mesh:
	if _netze.has(name):
		return _netze[name]
	var pfad := ORDNER + name + ".glb"
	if not ResourceLoader.exists(pfad):
		push_warning("Requisit fehlt: " + pfad)
		_netze[name] = null
		return null
	var szene: Node = (load(pfad) as PackedScene).instantiate()
	var quelle: MeshInstance3D = szene if szene is MeshInstance3D else szene.find_children("*", "MeshInstance3D", true, false)[0]
	var netz: Mesh = quelle.mesh
	var namen := PackedStringArray()
	for i in netz.get_surface_count():
		var alt := netz.surface_get_material(i)
		var name_stoff := alt.resource_name if alt else ""
		namen.append(name_stoff)
		var neu := _stoff(_art_name(name_stoff), _grundfarbe(alt), alt, name_stoff.contains(":"))
		if neu is StandardMaterial3D and (neu as StandardMaterial3D).emission_enabled:
			_leucht["%s/%s" % [name, _art_name(name_stoff)]] = neu
		netz.surface_set_material(i, neu)
	szene.free()
	_netze[name] = netz
	_namen[name] = namen
	return netz


## Leuchtender Stoff eines Modells (z. B. „leucht-schirm“), damit ihn Beleuchtung am Netz schalten kann.
static func leuchtstoff(name: String, stoff: String) -> StandardMaterial3D:
	netz_von(name)
	return _leucht.get("%s/%s" % [name, stoff], null)


## „monitor:farbe.2“ → „farbe“, „leucht-schirm“ bleibt.
static func _art_name(n: String) -> String:
	var s := n.get_slice(":", 1) if n.contains(":") else n
	return s.get_slice(".", 0)


static func _grundfarbe(alt: Material) -> Color:
	return (alt as BaseMaterial3D).albedo_color if alt is BaseMaterial3D else Color.WHITE


## Werkstoff zu einer Art in einer Farbe, mit Eckfarben als Faktor (Verdeckung und bei zusammengelegten Stoffen die Farbe).
static func _stoff(art_voll: String, farbe: Color, alt: Material, weiss := false) -> Material:
	var art := art_voll.get_slice("-", 0)
	var rau := (alt as BaseMaterial3D).roughness if alt is BaseMaterial3D else 0.7
	var metall := (alt as BaseMaterial3D).metallic if alt is BaseMaterial3D else 0.0
	if weiss:
		farbe = Color.WHITE
	var schluessel := "%s|%s|%.2f|%.2f" % [art_voll if art in ["leucht", "glas", "holz", "fels", "ziegel"] else art, farbe, rau, metall]
	if _stoffe.has(schluessel):
		return _stoffe[schluessel]
	var m: Material
	match art:
		"holz":
			m = Stoffe.abgenutzt("kiste" if art_voll.contains("kiste") else "holz", farbe, rau, 0.0, 0.0, false)
		"beton":
			m = Stoffe.beton(farbe, rau, 0.5)
		"dunkel":
			m = Stoffe.dunkel()
		"warn":
			m = Stoffe.warnstreifen()
		"gitter":
			m = Stoffe.gitter()
		"fels":       # gewachsener Fels der Grube: Die Kachel läuft über Modell und Wand nahtlos weiter (Weltkoordinaten)
			m = Stoffe.fels(Color(0.24, 0.21, 0.18) if art_voll.ends_with("alt") else Color(0.27, 0.26, 0.25))
		"ziegel":
			m = Stoffe.ziegel(Color(0.74, 0.72, 0.66), true) if art_voll.ends_with("kalk") else Stoffe.ziegel()
		"glas":
			var a := (alt as BaseMaterial3D).albedo_color.a if alt is BaseMaterial3D else 0.2
			m = Stoffe.glas(Color(farbe.r, farbe.g, farbe.b, minf(a, 0.6))).duplicate()
		"leucht":
			var energie := 1.5
			if alt is BaseMaterial3D and (alt as BaseMaterial3D).emission_enabled:
				energie = maxf((alt as BaseMaterial3D).emission_energy_multiplier, 0.3)
			m = Stoffe.kristall(farbe, energie).duplicate() if art_voll.contains("kristall") else Stoffe.leucht(farbe, energie)
		"lack":
			m = Stoffe.abgenutzt("lack", farbe, rau, metall * 0.5, 0.45, false)
		"stahl":
			m = Stoffe.abgenutzt("stahl", farbe, rau, metall * 0.92, 0.35, false)
		"chrom", "messing", "gold", "kupfer":
			m = Stoffe.abgenutzt("edel", farbe, rau, metall, 0.0, false)
		"stoff", "leder":
			m = Stoffe.abgenutzt(art, farbe, rau, 0.0, 0.0, false)
		_:
			m = Stoffe.abgenutzt("matt" if rau > 0.7 else "glatt", farbe, rau, 0.0, 0.0, false)
	_stoffe[schluessel] = m
	return m
