class_name Schussspur
extends RefCounted
## Schussspuren der Resonanzwaffen, von der Mündung bis zum Treffpunkt, je Resonanz eigen: Singularität ein dunkler
## Riss in der Luft, Überspannung ein Zickzack-Blitz mit Ästen, Echo ein flirrender Kanal voll Asche, Kristallsaat ein Riss mit
## fallenden Scherben, Seelenfaden eine nasse rote Sehne, Zeitriss ein Goldfaden in Zeitsprüngen. Alles additiv, ohne Schatten
## und nur Bruchteile von Sekunden sichtbar; schnelle Waffen zeichnen nur jeden zweiten oder dritten Schuss (takt).
## Unten die Bausteine, die auch ResonanzOptik, Resonanztreffer und Resonanztod benutzen.

const RISS := preload("res://magie/luftriss.gdshader")
const KANAL := preload("res://magie/luftkanal.gdshader")
const SCHALL := preload("res://magie/schall.gdshader")
const KLANGFIGUR := preload("res://magie/klangfigur.gdshader")
const ZEITFADEN := preload("res://magie/zeitfaden.gdshader")
const FORM_WEIT := 16.0     ## bis hierher (Meter) bekommen Spiralen, Wellen und Splitter Form, dahinter nur die gerade Spur


static var _einheitsband: ArrayMesh
static var _flaeche: PlaneMesh


## Jeder wievielte Schuss eine Spur bekommt: MP und Sturmgewehr nur jeder dritte, schnelle Pistolen jeder zweite.
static func takt(feuerrate: float) -> int:
	if feuerrate >= 9.0:
		return 3
	if feuerrate >= 5.0:
		return 2
	return 1


## stufe = Grad 1 bis 10 (Waffenstufe): Spuren werden dicker, dichter und bekommen ab VII einen Lichtschleier, auf X
## dazu einen hellen Kern und einen Aufschlagring.
static func zeichnen(welt: Node, art: String, stufe: int, von: Vector3, nach: Vector3, farbe: Color) -> void:
	if welt == null or not welt.is_inside_tree() or von.distance_squared_to(nach) < 0.04:
		return
	var pr := Resonanz.pracht(stufe)
	var k := 1.0 + 0.2 * pr
	match art:
		"singularitaet":
			_strudel(welt, von, nach, farbe, k, pr)
			return   # ein dunkler Riss: ein Lichtschleier darüber löschte ihn aus
		"ueberspannung":
			_blitz(welt, von, nach, farbe, k, pr)
		"echo":
			_nachbilder(welt, von, nach, farbe, k, pr)
			return   # Luft und Asche: kein Lichtschleier darüber
		"kristallsaat":
			_splitter(welt, von, nach, farbe, k, pr)
		"seelenfaden":
			_faden(welt, von, nach, farbe, k, pr)
		"zeitriss":
			_zeitfaden(welt, von, nach, farbe, k, pr)
	if pr >= 2.5:
		# Lichtschleier um die Spur: weich, breit, kurz
		spur(welt, [von, nach], 0.006 * k * (pr - 1.5), Wirkung._leucht(farbe, 0.1 + 0.04 * (pr - 2.5)), 0.1)
	if pr >= 3.0:
		spur(welt, [von, nach], 0.0012 * k, Wirkung._leucht(Color.WHITE.lerp(farbe, 0.35), 1.0), 0.07)
		ring(welt, nach, (von - nach).normalized(), 0.04, farbe.lightened(0.3), 0.7, 4.0, 0.18)


## Gasfront vor der Mündung (stufe = Grad 1 bis 10): keine Linie, sondern dünne Schlieren, die schief zum Lauf nach außen reißen.
static func muendungsring(welt: Node, ort: Vector3, achse: Vector3, farbe: Color, stufe: int) -> void:
	var pr := Resonanz.pracht(stufe)
	var schief := Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.3
	Effektwerk.welle(welt, ort + achse * 0.02, achse + schief, Vector2(0.02, randf_range(0.055, 0.075) + 0.02 * pr), {"farbe": farbe, "dauer": 0.13 + 0.02 * pr,
		"dicke": 0.24, "kraft": 0.3 + 0.08 * pr, "schweif": 3.5})


static func _strudel(welt: Node, von: Vector3, nach: Vector3, farbe: Color, _k: float, stufe: float) -> void:
	riss(welt, von, nach, farbe, 0.040 + 0.016 * stufe, 0.24 + 0.05 * stufe, 0.6 + 0.2 * stufe)


## Dunkler Riss in der Luft von a nach b, der sich wie eine Naht wieder schließt (luftriss.gdshader). breite: halbe Breite mit Saum.
static func riss(welt: Node, a: Vector3, b: Vector3, farbe: Color, breite: float, dauer: float, kraft := 1.0) -> void:
	var laenge := a.distance_to(b)
	if not Effektwerk.steht(welt) or laenge < 0.05:
		return
	var s := Effektwerk.eigener_stoff(RISS, {"farbe": farbe, "rauschen": Effektwerk.bild("rauschen"), "laenge": laenge, "breite": breite, "zufall": randf(),
		"leben": 1.0, "kraft": kraft})
	Effektwerk.verblassen(_band_zwischen(welt, a, b, s), s, dauer, 0.03)


## Der Länge nach unterteiltes Band von 0 nach +y, ein Meter lang, mit dem Stoff s zwischen a und b gestellt. Ein Netz für alle Schüsse.
static func _band_zwischen(welt: Node, a: Vector3, b: Vector3, s: ShaderMaterial) -> MeshInstance3D:
	if _einheitsband == null:
		var punkte := []
		for i in 25:
			punkte.append(Vector3(0, i / 24.0, 0))
		_einheitsband = Effektwerk.band([punkte])
	var m := _netz(_einheitsband)
	m.material_override = s
	m.top_level = true
	welt.add_child(m)
	m.global_transform = Transform3D(basis_zu(b - a).scaled_local(Vector3(1.0, a.distance_to(b), 1.0)), a)
	return m


static func _blitz(welt: Node, von: Vector3, nach: Vector3, farbe: Color, k: float, stufe: float) -> void:
	# ein Hauptkanal mit Ästen, ab Form II ein zweiter, der sich um ihn windet, auf X ein dritter
	Effektwerk.blitz(welt, von, nach, {"farbe": farbe, "breite": 0.026 * k, "kraft": 7.0, "dauer": 0.15, "zucken": 1})
	for i in int(stufe >= 2.0) + int(stufe >= 3.0):
		Effektwerk.blitz(welt, von, nach, {"farbe": farbe, "breite": 0.016 * k, "kraft": 4.0, "dauer": 0.10, "zucken": 0, "aeste": i == 0})


static func _nachbilder(welt: Node, von: Vector3, nach: Vector3, farbe: Color, _k: float, stufe: float) -> void:
	luftkanal(welt, von, nach, farbe, 0.05 + 0.02 * stufe, 0.3 + 0.06 * stufe, 0.55 + 0.1 * stufe, 1 + int(stufe))
	if stufe >= 2.0:
		schall(welt, nach, nach - von, 0.12 + 0.07 * stufe, 0.25, 0.5)


## Flirrender Kanal in der Luft von a nach b, in dem Asche mitgerissen wird (luftkanal.gdshader). bilder: versetzte Nachbilder der Bahn.
static func luftkanal(welt: Node, a: Vector3, b: Vector3, farbe: Color, breite: float, dauer: float, kraft: float, bilder := 1) -> void:
	var laenge := a.distance_to(b)
	if not Effektwerk.steht(welt) or laenge < 0.05:
		return
	var s := Effektwerk.eigener_stoff(KANAL, {"farbe": farbe, "rauschen": Effektwerk.bild("rauschen"), "laenge": laenge, "breite": breite, "zufall": randf(),
		"leben": 1.0, "kraft": minf(kraft, 1.0), "bilder": float(mini(bilder, 4))})
	var m := _band_zwischen(welt, a, b, s)
	var t := m.create_tween()
	t.tween_property(s, "shader_parameter/leben", 0.0, dauer).from(1.0)
	t.tween_callback(m.queue_free)


## Schallfront: Staub, den verdichtete Luft vor sich herschiebt (schall.gdshader), quer zur achse, bis zum radius in Metern.
static func schall(welt: Node, ort: Vector3, achse: Vector3, radius: float, dauer: float, kraft: float) -> void:
	if not Effektwerk.steht(welt):
		return
	var s := Effektwerk.eigener_stoff(SCHALL, {"rauschen": Effektwerk.bild("rauschen"), "zufall": randf(), "leben": 1.0, "kraft": kraft})
	var m := _netz(_flaeche_netz())
	m.material_override = s
	welt.add_child(m)
	m.global_transform = Transform3D(basis_zu(achse), ort)
	var t := m.create_tween().set_parallel()
	t.tween_property(m, "scale", Vector3.ONE * radius, dauer).from(Vector3.ONE * radius * 0.15).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(s, "shader_parameter/leben", 0.0, dauer).from(1.0).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(m.queue_free)


## Asche am Boden, die sich zu einer Klangfigur ordnet, kurz liegen bleibt und verweht (klangfigur.gdshader). fuss: auf dem Boden.
static func klangfigur(welt: Node, fuss: Vector3, radius: float) -> void:
	if not Effektwerk.steht(welt):
		return
	var s := Effektwerk.eigener_stoff(KLANGFIGUR, {"rauschen": Effektwerk.bild("rauschen"), "zufall": randf(), "radius": radius, "ordnung": 0.0, "leben": 1.0,
		"schwingung": [Vector2(2, 3), Vector2(1, 4), Vector2(2, 5), Vector2(3, 4)].pick_random()})
	var m := _netz(_flaeche_netz())
	m.material_override = s
	welt.add_child(m)
	m.global_transform = Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3.ONE * radius), fuss + Vector3(0, 0.012, 0))
	var t := m.create_tween()
	t.tween_property(s, "shader_parameter/ordnung", 1.0, 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_interval(1.6)
	t.tween_property(s, "shader_parameter/leben", 0.0, 1.6)
	t.tween_callback(m.queue_free)


static func _flaeche_netz() -> PlaneMesh:
	if _flaeche == null:
		_flaeche = PlaneMesh.new()
		_flaeche.size = Vector2.ONE * 2.0
	return _flaeche


## Kristallsaat: ein dünner, dunkelgrüner Riss in der Luft, aus dem feine Scherben brechen und trudelnd fallen.
static func _splitter(welt: Node, von: Vector3, nach: Vector3, farbe: Color, k: float, stufe: float) -> void:
	var achse := (nach - von).normalized()
	var weit := minf(von.distance_to(nach), FORM_WEIT * 0.6)
	Effektwerk.strahl(welt, [von, nach], {"farbe": farbe, "breite": 0.016 * k, "kern": 0.10, "kraft": 2.6, "hof": 0.22, "korn": 3.5, "unruhe": 1.0, "dauer": 0.16})
	var menge := int(5 + stufe * 4)
	var orte := PackedVector3Array()
	for i in menge:
		orte.append(achse * lerpf(0.4, weit, pow((i + randf()) / menge, 1.5)))
	Effektwerk.scherben(welt, von, {"formen": ["scherbe_%d" % randi_range(1, 4)], "menge": menge, "punkte": orte, "farbe": farbe, "breit": 0.03 + 0.015 * k, "glut": 1.2,
		"trudeln": 3.0, "dauer": 0.8, "tempo": Vector2(0.2, 1.1), "richtung": achse + Vector3.UP * 0.4, "streu": 80.0, "schwer": 6.0, "strecken": false})


## Seelenfaden: eine nasse Sehne schnellt ins Ziel, das Leben läuft als Puls zu ihm zurück, dann reißt sie.
static func _faden(welt: Node, von: Vector3, nach: Vector3, farbe: Color, k: float, stufe: float) -> void:
	Seelenbild.sehne(welt, nach, von, farbe, {"straenge": int(stufe), "dicke": 0.0032 * k, "weite": 0.018 * k, "bogen": -0.02, "spannen": 0.02, "halten": 0.12, "reissen": 0.16,
		"zittern": 0.6, "kraft": 1.1})


## Goldfaden, der seiner Kugel in Zeitsprüngen nachkommt (zeitfaden.gdshader), ab Form II hängen Blattgoldfetzen an seinem Weg in der Luft.
static func _zeitfaden(welt: Node, von: Vector3, nach: Vector3, farbe: Color, k: float, stufe: float) -> void:
	var dauer := 0.42 + 0.06 * stufe
	var stoff := Effektwerk.eigener_stoff(ZEITFADEN, {"farbe": farbe, "breite": 0.011 * k, "kraft": 3.2, "leben": 1.0, "zufall": randf(), "versatz": 0.012 * k})
	var m := _netz(Effektwerk.band([[von, von.lerp(nach, 0.5), nach]]))
	m.material_override = stoff
	m.top_level = true
	welt.add_child(m)
	var t := m.create_tween()
	t.tween_property(stoff, "shader_parameter/leben", 0.0, dauer)
	t.tween_callback(m.queue_free)
	if stufe < 2.0:
		return
	var weg := nach - von
	var weit := minf(weg.length(), FORM_WEIT * 0.6)
	var orte := PackedVector3Array()
	for i in int(2 + stufe * 2):
		orte.append(weg.normalized() * lerpf(0.9, weit, randf()))
	Effektwerk.flocken(welt, von, {"farbe": Zeitbild.GOLD, "metall": 1.0, "rauheit": 0.3, "breit": 0.025, "menge": orte.size(), "punkte": orte, "tempo": Vector2(0.0, 0.15),
		"schwer": 0.25, "dauer": 0.8, "trudeln": 1.5})


# --- Bausteine ------------------------------------------------------------------------------------------------------

## Basis, deren y-Achse in Richtung achse zeigt (für Ringe und Spitzen).
static func basis_zu(achse: Vector3) -> Basis:
	var y := achse.normalized() if achse.length_squared() > 0.0001 else Vector3.UP
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))


## Gezackte Linie von a nach b; die Enden bleiben fest.
static func zickzack(a: Vector3, b: Vector3, glieder: int, zacke: float, z: RandomNumberGenerator) -> Array[Vector3]:
	var punkte: Array[Vector3] = [a]
	var basis := basis_zu(b - a)
	for i in range(1, glieder):
		var t := float(i) / glieder
		punkte.append(a.lerp(b, t) + (basis.x * z.randf_range(-1, 1) + basis.z * z.randf_range(-1, 1)) * zacke)
	punkte.append(b)
	return punkte


static var _rohr_daten: Array = []   ## Eckpunkte eines Zylinders mit Radius und Höhe 1, einmal geholt


## Ein Netz aus dünnen Zylindern entlang der Punkte (Koordinaten bleiben, wie sie sind).
## Rechnet auf eigenen Eckpunkten: SurfaceTool.append_from holte den Zylinder für jedes Glied von der Grafikkarte zurück.
static func rohr(punkte: Array, dicke: float, stoff: Material) -> ArrayMesh:
	var netz := ArrayMesh.new()
	if punkte.size() < 2:
		return netz
	if _rohr_daten.is_empty():
		_rohr_daten = Wirkung._faden_mesh(1.0, null).get_mesh_arrays()
	var ecken: PackedVector3Array = _rohr_daten[Mesh.ARRAY_VERTEX]
	var normalen: PackedVector3Array = _rohr_daten[Mesh.ARRAY_NORMAL]
	var bild: PackedVector2Array = _rohr_daten[Mesh.ARRAY_TEX_UV]
	var folge: PackedInt32Array = _rohr_daten[Mesh.ARRAY_INDEX]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for i in punkte.size() - 1:
		var t := Wirkung._faden_transform(punkte[i], punkte[i + 1])
		var ab := v.size()
		v.append_array(Transform3D(Basis(t.basis.x * dicke, t.basis.y, t.basis.z * dicke), t.origin) * ecken)
		n.append_array(Transform3D(Basis(t.basis.x, t.basis.y.normalized(), t.basis.z), Vector3.ZERO) * normalen)
		uv.append_array(bild)
		for k in folge:
			ix.append(ab + k)
	var daten := []
	daten.resize(Mesh.ARRAY_MAX)
	daten[Mesh.ARRAY_VERTEX] = v
	daten[Mesh.ARRAY_NORMAL] = n
	daten[Mesh.ARRAY_TEX_UV] = uv
	daten[Mesh.ARRAY_INDEX] = ix
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, daten)
	netz.surface_set_material(0, stoff)
	return netz


## Spur in Weltkoordinaten, die über dauer Sekunden zerfasert (Effektwerk.strahl). dicke: Radius des hellen Kerns; Farbe und Deckung
## kommen aus stoff (Wirkung._leucht).
static func spur(welt: Node, punkte: Array, dicke: float, stoff: StandardMaterial3D, dauer: float) -> MeshInstance3D:
	var f := stoff.albedo_color
	return Effektwerk.strahl(welt, punkte, {"farbe": Color(f.r / 1.6, f.g / 1.6, f.b / 1.6), "breite": maxf(dicke * 7.0, 0.012), "kern": 0.13, "kraft": 5.0 * f.a,
		"hof": 0.7 * f.a, "dauer": dauer * 1.35})


## Leuchtende Druckwelle quer zur achse, die von skala_von auf skala_bis (mal radius) läuft und dabei zerfasert. innen nahe 1: schmale
## Front. Große Wellen verziehen die Luft (Effektwerk.welle).
static func ring(welt: Node, ort: Vector3, achse: Vector3, radius: float, farbe: Color, skala_von: float, skala_bis: float, dauer: float,
		innen := 0.86) -> MeshInstance3D:
	var weit := radius * maxf(skala_von, skala_bis)
	var w := {"farbe": farbe, "dauer": dauer * 1.25, "dicke": clampf(0.045 + (1.0 - innen) * 0.4, 0.05, 0.22), "kraft": 2.6, "schweif": 0.6}
	if weit > 0.9:
		w["brechung"] = 0.014
	return Effektwerk.welle(welt, ort, achse, Vector2(radius * skala_von, radius * skala_bis), w)


## Einmaliger Teilchenstoß, der sich selbst wegräumt. Form, Tempo und Schwerkraft danach setzen (Start im selben Bild).
static func teilchen(welt: Node, ort: Vector3, mesh: Mesh, menge: int, dauer: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = maxi(menge, 1)
	p.lifetime = dauer
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var kurve := Curve.new()
	kurve.add_point(Vector2(0.0, 1.0))
	kurve.add_point(Vector2(0.7, 0.9))
	kurve.add_point(Vector2(1.0, 0.0))
	p.scale_amount_curve = kurve
	welt.add_child(p)
	p.global_position = ort
	p.restart.call_deferred()   # erst ausstoßen, wenn der Aufrufer Form, Tempo und Schwerkraft gesetzt hat
	var t := p.create_tween()
	t.tween_interval(dauer * 2.0 + 0.3)   # ohne Explosivität verteilt sich das Ausstoßen über eine ganze Lebensdauer
	t.tween_callback(p.queue_free)
	return p


static var _kristall_daten: Array = []   ## Eckpunkte des Kristalls, einmal geholt


## Kristall aus assets/effekte/netze.glb (Fuß unten, Spitze oben), Mitte im Ursprung.
static func kristall_mesh(breite: float, laenge: float, stoff: Material) -> ArrayMesh:
	if _kristall_daten.is_empty():
		_kristall_daten = Effektwerk.netz("kristall_2").surface_get_arrays(0)
	var daten := _kristall_daten.duplicate()
	var orte: PackedVector3Array = daten[Mesh.ARRAY_VERTEX]
	for i in orte.size():
		orte[i] = Vector3(orte[i].x * breite * 5.5, (orte[i].y - 0.5) * laenge, orte[i].z * breite * 5.5)
	daten[Mesh.ARRAY_VERTEX] = orte
	var netz := ArrayMesh.new()
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, daten)
	netz.surface_set_material(0, stoff)
	return netz


static func kugel_mesh(radius: float, stoff: Material) -> SphereMesh:
	var k := SphereMesh.new()
	k.radius = radius
	k.height = radius * 2.0
	k.radial_segments = 8
	k.rings = 4
	k.material = stoff
	return k


static func _netz(mesh: Mesh) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m
