class_name Nahkampftafel
extends Kaufpunkt
## Hochkante Tafel mit einer Nahkampfwaffe in zwei Haltern, leuchtendem Umriss und Namen. E nimmt sie als Waffe für V
## (Nahkampf.geben); die bisherige bleibt an der Tafel zurück. Ohne Konto (Zombie-Grube, Schießstand) ist alles umsonst:
## eine Reihe aller Nahkampfwaffen neben der Waffenwand.

const BREITE := 0.66
const HOEHE := 1.05
const MITTE := 1.45        ## Höhe der Tafelmitte über dem Boden
const ABSTAND := 0.74      ## von Tafel zu Tafel in einer Reihe

var kennung := Nahkampf.START


## Alle Nahkampfwaffen nebeneinander an einer Wand, umsonst. mitte liegt auf der Wandlinie in Bodenhöhe, normale zeigt
## in den Raum.
static func reihe(wurzel: Node, mitte: Vector3, normale: Vector3, ebene := 1, maske := 0xFFFFF) -> Array[Nahkampftafel]:
	var tafeln: Array[Nahkampftafel] = []
	var rechts := (-normale).cross(Vector3.UP).normalized()
	for i in Nahkampf.ALLE.size():
		var versatz := (i - (Nahkampf.ALLE.size() - 1) / 2.0) * ABSTAND
		var t := Nahkampftafel.new().fuer(Nahkampf.ALLE[i], null)
		wurzel.add_child(t)
		t.aufhaengen(mitte + rechts * versatz, normale, ebene, maske)
		tafeln.append(t)
	return tafeln


func fuer(id: String, punkte: Konto, preis := 0) -> Nahkampftafel:
	kennung = id
	einrichten(Nahkampf.laden(id).name, preis if punkte else 0, punkte, 2.4)
	pruefung = _pruefen
	benutzt.connect(_genommen)
	return self


func vorbereiten(_sp: Spieler) -> void:
	text = tr("%s nehmen" if konto == null else "%s kaufen") % tr(Nahkampf.laden(kennung).name)


func _pruefen(sp: Spieler) -> String:
	if sp == null or sp.nahkampf == null:
		return ""
	if sp.nahkampf.kennung == kennung:
		return "Schon in der Hand"
	return ""


func _genommen(sp: Spieler) -> void:
	sp.nahkampf.geben(kennung)
	if is_inside_tree():
		Effekte.klang_bei(get_parent(), Klang.kaufen(), global_position, -4.0)


## Hängt die Tafel an eine Wand. boden = Punkt auf der Wandlinie in Bodenhöhe, normale zeigt in den Raum.
func aufhaengen(boden: Vector3, normale: Vector3, ebene := 1, maske := 0xFFFFF) -> void:
	position = boden + normale * 0.06 + Vector3(0, MITTE, 0)
	rotation.y = atan2(normale.x, normale.z)   # lokales +Z zeigt in den Raum
	var stahl := Stoffe.metall(Color(0.13, 0.14, 0.14), 0.55, 0.7)
	var holz := Werkstoffe.stoff("holz", Color(0.2, 0.13, 0.08), 6.0)
	var kante := Stoffe.metall(Color(0.55, 0.42, 0.12), 0.5, 0.5)
	_kasten(Vector3(BREITE, HOEHE, 0.04), Vector3.ZERO, holz, ebene)
	for y in [-1.0, 1.0]:
		_kasten(Vector3(BREITE + 0.04, 0.025, 0.05), Vector3(0, y * HOEHE / 2.0, 0.005), kante, ebene)
	for x in [-1.0, 1.0]:
		_kasten(Vector3(0.025, HOEHE, 0.05), Vector3(x * BREITE / 2.0, 0, 0.005), kante, ebene)
	# die Waffe steht mit dem Kopf nach oben, etwas schräg, in zwei Haltern
	var laenge := Nahkampfmodell.laenge(kennung)
	var s := minf(1.5, (HOEHE * 0.74) / maxf(laenge, 0.01))
	var modell := Nahkampfmodell.bauen(kennung)
	var umriss := Nahkampfmodell.bauen(kennung)
	var mitte := Bau.umriss(modell).get_center()
	for paar: Array in [[modell, Vector3.ONE * s, 0.06], [umriss, Vector3(s * 0.2, s * 1.05, s * 1.08), 0.025]]:
		var halter := Node3D.new()
		halter.rotation = Vector3(0, PI * 0.5, deg_to_rad(-8.0))   # flache Seite nach vorn, Schneide nach links
		halter.scale = paar[1]
		halter.position = Vector3(0, 0.05, paar[2])
		add_child(halter)
		var m: Node3D = paar[0]
		m.position = -mitte
		halter.add_child(m)
	var leuchten := StandardMaterial3D.new()
	leuchten.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	leuchten.albedo_color = Wandkauf.UMRISS
	for netz in umriss.find_children("*", "MeshInstance3D", true, false):
		(netz as MeshInstance3D).material_override = leuchten
		(netz as MeshInstance3D).layers = ebene
	for netz in modell.find_children("*", "MeshInstance3D", true, false):
		(netz as MeshInstance3D).layers = ebene
	for y in [-0.18, 0.12]:
		_kasten(Vector3(0.1, 0.022, 0.07), Vector3(0, y, 0.04), stahl, ebene)
	var schrift := Label3D.new()
	schrift.font = Schilder.schrift("druck")
	schrift.text = tr(Nahkampf.laden(kennung).name).to_upper() + ("  ·  %d" % kosten if konto else "")
	schrift.font_size = 56
	schrift.pixel_size = 0.0011 * minf(1.0, 11.0 / maxf(schrift.text.length(), 1.0))   # lange Namen passen auf die Tafel
	schrift.modulate = Color(0.95, 0.88, 0.7, 0.9)
	schrift.outline_size = 0
	schrift.position = Vector3(0, -HOEHE / 2.0 + 0.05, 0.03)
	schrift.layers = ebene
	schrift.shaded = true
	schrift.double_sided = false
	add_child(schrift)
	var l := OmniLight3D.new()
	l.position = Vector3(0, HOEHE / 2.0 + 0.3, 0.5)
	l.light_color = Color(1.0, 0.86, 0.62)
	l.light_energy = 0.8
	l.omni_range = 1.9
	l.light_cull_mask = maske
	l.shadow_enabled = false
	Bau.ausblenden(l, 18.0)
	add_child(l)


func _kasten(groesse: Vector3, ort: Vector3, stoff: Material, ebene: int) -> void:
	var netz := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = groesse
	box.material = stoff
	netz.mesh = box
	netz.position = ort
	netz.layers = ebene
	add_child(netz)
