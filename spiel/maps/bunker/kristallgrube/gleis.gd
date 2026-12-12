class_name Gleis
extends Grubenbau
## Das Gleis der Grubenbahn: ein Ring durch alle Stollen und Stationen der Kristallgrube (BunkerPlan.gleis_punkte).
## Schienen, Schwellen und Schotterbett entstehen je Bereich als eigenes Stück (jede Lampe beleuchtet nur ihren
## Bereich, und der Raumschlaf legt das Gleis mit seinem Bereich schlafen). Ohne Kollision: Man läuft darüber.
## Die Bahn selbst (Draisine, Weichen, Fahren) baut auf kurve() auf.

const SPUR := 0.9          ## Abstand der Schienen
const FREI := 1.35         ## so weit links und rechts der Gleismitte bleibt alles frei (Lichtraum der Bahn)
const SCHWELLEN := 0.68    ## Abstand der Schwellen


## Mittellinie als geschlossene Kurve (y = 0), für alles, was auf dem Gleis fährt.
static func kurve() -> Curve3D:
	var k := Curve3D.new()
	k.closed = true
	for p in BunkerPlan.gleis_punkte(5.0):
		k.add_point(p)
	return k


## Gleis der Zeche (mittlere Etage): von der Zahnradrampe durch die Wagenhalle (Kehrschleife) und die Lohnhalle bis
## neben den Förderkorb (BunkerPlan.zeche_gleis_punkte), offen, auf der Höhe der Etage.
static func zeche_kurve() -> Curve3D:
	var k := Curve3D.new()
	for p in BunkerPlan.zeche_gleis_punkte(5.0):
		k.add_point(p)
	return k


## Gleis zur Zeche: von der Weiche in der Brecherhalle die Zahnradrampe hinauf und durch die Zeche bis zum Prellbock
## in der Hängebank (BunkerPlan.rampengleis), offen.
static func rampen_kurve() -> Curve3D:
	var k := Curve3D.new()
	for p in BunkerPlan.rampengleis(5.0):
		k.add_point(p)
	return k


## Abstand eines Orts von der Gleismitte (waagrecht).
static func abstand(ort: Vector3) -> float:
	var k := kurve()
	return (k.get_closest_point(Vector3(ort.x, 0, ort.z)) - Vector3(ort.x, 0, ort.z)).length()


## Abstand eines Orts der Zeche von der Gleismitte dort (waagrecht).
static func abstand_zeche(ort: Vector3) -> float:
	var k := zeche_kurve()
	var p := Vector3(ort.x, BunkerPlan.ETAGE_HOEHE, ort.z)
	return (k.get_closest_point(p) - p).length()


func alles() -> void:
	legen(kurve())
	legen(rampen_kurve())


## Schienen, Schwellen und Schotterbett entlang einer Kurve, je Bereich ein Stück.
func legen(k: Curve3D) -> void:
	var laenge := k.get_baked_length()
	var schritte := int(laenge / 0.4)
	# Stücke je Bereich: aufeinander folgende Punkte im selben Bereich
	var stuecke: Array[Dictionary] = []
	var vor := -2
	for i in schritte + 1:
		var s := laenge * i / schritte
		var p := k.sample_baked(s)
		var b := BunkerPlan.bereich_nahe(p + Vector3(0, 0.5, 0))
		if b != vor:
			if not stuecke.is_empty():
				(stuecke[-1].punkte as Array).append(p)     # Stücke stoßen aneinander
			stuecke.append({"bereich": b, "punkte": [], "start": s})
			vor = b
		(stuecke[-1].punkte as Array).append(p)
	var schiene := Stoffe.metall(Color(0.34, 0.3, 0.26), 0.38, 0.9)
	var schotter := Stoffe.fels(Color(0.14, 0.135, 0.13), 1.1)
	var holz := Stoffe.holz(Color(0.16, 0.11, 0.07), 0.9, 1.4)
	var schwelle := BoxMesh.new()
	schwelle.size = Vector3(1.5, 0.09, 0.2)
	schwelle.material = holz
	for st in stuecke:
		var punkte: Array = st.punkte
		if punkte.size() < 2 or int(st.bereich) < 0:
			continue
		_bereich(st.bereich)
		# Netz relativ zur Höhe des Stücks (der Raumschlaf ordnet geteilte Render-Ebenen nach der Höhe zu)
		var hoch := Vector3(0, (punkte[0] as Vector3).y, 0)
		punkte = punkte.map(func(p: Vector3) -> Vector3: return p - hoch)
		var sf := SurfaceTool.new()
		sf.begin(Mesh.PRIMITIVE_TRIANGLES)
		sf.set_material(schiene)
		var bett := SurfaceTool.new()
		bett.begin(Mesh.PRIMITIVE_TRIANGLES)
		bett.set_material(schotter)
		for i in punkte.size() - 1:
			var a: Vector3 = punkte[i]
			var b: Vector3 = punkte[i + 1]
			var ta := _tangente(punkte, i)
			var tb := _tangente(punkte, i + 1)
			var qa := Vector3(ta.z, 0, -ta.x)
			var qb := Vector3(tb.z, 0, -tb.x)
			for seite: float in [-1.0, 1.0]:
				_schienenstueck(sf, a + qa * seite * SPUR / 2.0, b + qb * seite * SPUR / 2.0, qa, qb)
			_viereck(bett, a - qa * 1.05 + Vector3(0, 0.02, 0), a + qa * 1.05 + Vector3(0, 0.02, 0), b + qb * 1.05 + Vector3(0, 0.02, 0),
				b - qb * 1.05 + Vector3(0, 0.02, 0), Vector3.UP)
		for netz in [sf.commit(), bett.commit()]:
			var mi := MeshInstance3D.new()
			mi.mesh = netz
			mi.position = hoch
			mi.layers = bau.ebene
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bau.wurzel.add_child(mi)
		# Schwellen im festen Abstand entlang der ganzen Kurve (damit sie an den Stößen der Stücke nicht springen)
		var lagen := []
		var s := ceilf(float(st.start) / SCHWELLEN) * SCHWELLEN
		var ende: float = float(st.start) + (punkte.size() - 1) * laenge / schritte
		while s < ende:
			var x := k.sample_baked_with_rotation(s)
			# Schwelle quer zum Gleis, auf der Rampe mit ihm geneigt
			var t := (k.sample_baked(minf(s + 0.3, laenge)) - k.sample_baked(maxf(s - 0.3, 0.0))).normalized()
			var quer := Vector3.UP.cross(t).normalized()
			var basis := Basis(quer, t.cross(quer), t).rotated(t.cross(quer), _zufall.randf_range(-0.03, 0.03))
			lagen.append(Transform3D(basis, x.origin + basis.y * 0.055))
			s += SCHWELLEN
		_viele(schwelle, lagen)


static func _tangente(punkte: Array, i: int) -> Vector3:
	var a: Vector3 = punkte[maxi(i - 1, 0)]
	var b: Vector3 = punkte[mini(i + 1, punkte.size() - 1)]
	return (b - a).normalized()


## Ein Stück Schiene von a nach b (Mitte des Fußes): Kopf oben blank, Steg und Fuß als ein Kasten.
static func _schienenstueck(sf: SurfaceTool, a: Vector3, b: Vector3, qa: Vector3, qb: Vector3) -> void:
	var w := 0.035
	var h := 0.13
	var a0 := a - qa * w
	var a1 := a + qa * w
	var b0 := b - qb * w
	var b1 := b + qb * w
	var hoch := Vector3(0, h, 0)
	_viereck(sf, a0 + hoch, a1 + hoch, b1 + hoch, b0 + hoch, Vector3.UP)
	_viereck(sf, a1, a1 + hoch, b1 + hoch, b1, qa)
	_viereck(sf, a0 + hoch, a0, b0, b0 + hoch, -qa)


static func _viereck(sf: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	# Godot zeigt Dreiecke, die im Uhrzeigersinn laufen: Reihenfolge nach der gewünschten Normalen richten
	var ecken: Array[Vector3] = [a, b, c, a, c, d]
	if (b - a).cross(c - a).dot(n) > 0.0:
		ecken = [a, c, b, a, d, c]
	for p: Vector3 in ecken:
		sf.set_normal(n)
		sf.set_uv(Vector2(p.x, p.z))
		sf.add_vertex(p)
