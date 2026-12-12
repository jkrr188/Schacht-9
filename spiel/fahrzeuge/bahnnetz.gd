class_name Bahnnetz
extends RefCounted
## Gleisnetz der Grubenbahn, ohne Szene: der Ring (geschlossen) und Abzweige, die an einer Weiche vom Ring abgehen und
## an einem Prellbock enden. Ein Ort im Netz ist (gleis, s): gleis = RING mit s als Weg ab dem Ringanfang, oder
## gleis = 1 + Nummer des Abzweigs mit s als Weg ab der Weichenspitze.
## Fahrtrichtung „vor“ (+) ist der Umlaufsinn des Rings; auf einem Abzweig läuft sie weiter, wie man ihn vom Ring aus
## befährt: Ein Abzweig mit sinn = −1 wird rückwärts fahrend erreicht, „vor“ führt aus ihm heraus zurück auf den Ring.

const RING := 0

var ring: Curve3D
var laenge := 0.0
## {name, s (Ort der Weichenspitze auf dem Ring), sinn (+1/−1: in dieser Fahrtrichtung zweigt er ab), kurve (ab der
## Spitze), laenge, gestellt (true = die Weiche führt in den Abzweig), zahn (Vector2: von–bis auf dem Abzweig liegt
## eine Zahnstange, sonst Vector2(-1, -1))}
var abzweige: Array[Dictionary] = []


## Das Netz der Kristallgrube: Ring durch alle Stationen, Werkstattgleis im Lokschuppen und das Gleis zur Zeche (es
## zweigt in der Brecherhalle ab, steigt die Zahnradrampe hinauf und endet in der Hängebank neben dem Förderkorb).
static func kristallgrube() -> Bahnnetz:
	var n := Bahnnetz.new()
	var k := Curve3D.new()
	k.closed = true
	for p in BunkerPlan.gleis_punkte(5.0):
		k.add_point(p)
	n.ring_setzen(k)
	n.abzweig_dazu("werkstatt", BunkerPlan.werkstattgleis(), -1)
	var zeche := n.abzweig_dazu("zeche", BunkerPlan.rampengleis(5.0), 1)
	n.zahnstange_legen(zeche, BunkerPlan.rampe_zahn_unten(), BunkerPlan.rampe_zahn_oben())
	return n


func ring_setzen(k: Curve3D) -> void:
	ring = k
	ring.bake_interval = 0.1
	laenge = ring.get_baked_length()


## Abzweig anlegen: punkte von der Weichenspitze (liegt auf dem Ring) bis zum Gleisende. Gibt seine Gleisnummer zurück.
func abzweig_dazu(name: String, punkte: PackedVector3Array, sinn: int) -> int:
	var k := Curve3D.new()
	for p in punkte:
		k.add_point(p)
	k.bake_interval = 0.1
	abzweige.append({"name": name, "s": ring.get_closest_offset(punkte[0]), "sinn": signi(sinn), "kurve": k,
		"laenge": k.get_baked_length(), "gestellt": false, "zahn": Vector2(-1, -1)})
	return abzweige.size()


## Zahnstange auf einem Abzweig zwischen den Punkten von und bis (im Raum, z. B. Fuß und Kopf der Zahnradrampe).
func zahnstange_legen(gleis: int, von: Vector3, bis: Vector3) -> void:
	var k: Curve3D = abzweige[gleis - 1].kurve
	var a := k.get_closest_offset(von)
	var b := k.get_closest_offset(bis)
	abzweige[gleis - 1].zahn = Vector2(minf(a, b), maxf(a, b))


## Liegt bei (gleis, s) eine Zahnstange (dort greift das Zahnrad der Bahn)?
func zahnstange(gleis: int, s: float) -> bool:
	if gleis == RING:
		return false
	var z: Vector2 = abzweige[gleis - 1].zahn
	return s >= z.x and s <= z.y and z.y > 0.0


func abzweig(name: String) -> int:
	for i in abzweige.size():
		if abzweige[i].name == name:
			return i + 1
	return -1


func gestellt(gleis: int) -> bool:
	return abzweige[gleis - 1].gestellt


func stellen(gleis: int, in_den_abzweig: bool) -> void:
	abzweige[gleis - 1].gestellt = in_den_abzweig


## Wer von (gleis, s) aus d Meter weiterrollt (d < 0: zurück), steht danach bei {gleis, s}; ende = true, wenn er am
## Prellbock eines Abzweigs angeschlagen ist (dort bleibt er stehen).
func weiter(gleis: int, s: float, d: float) -> Dictionary:
	if gleis == RING:
		for i in abzweige.size():
			var a: Dictionary = abzweige[i]
			if not a.gestellt or d * float(a.sinn) <= 0.0:
				continue
			var bis := fposmod((float(a.s) - s) * float(a.sinn), laenge)   # Weg bis zur Weichenspitze in Fahrtrichtung
			if bis <= absf(d):
				var u := absf(d) - bis
				return {"gleis": i + 1, "s": minf(u, float(a.laenge)), "ende": u >= float(a.laenge)}
		return {"gleis": RING, "s": fposmod(s + d, laenge), "ende": false}
	var a: Dictionary = abzweige[gleis - 1]
	var u := s + d * float(a.sinn)
	if u < 0.0:
		return {"gleis": RING, "s": fposmod(float(a.s) + u * float(a.sinn), laenge), "ende": false}
	return {"gleis": gleis, "s": minf(u, float(a.laenge)), "ende": u >= float(a.laenge)}


## Punkt im Raum (Gleismitte auf Höhe des Bodens: im Ring y = 0, auf der Rampe steigt er).
func punkt(gleis: int, s: float) -> Vector3:
	if gleis == RING:
		return ring.sample_baked(fposmod(s, laenge))
	var a: Dictionary = abzweige[gleis - 1]
	return (a.kurve as Curve3D).sample_baked(clampf(s, 0.0, float(a.laenge)))


## Punkt, der d Meter vor (gleis, s) liegt (d < 0: dahinter), entlang der Weichen, wie sie gerade stehen.
func versetzt(gleis: int, s: float, d: float) -> Vector3:
	var w := weiter(gleis, s, d)
	return punkt(w.gleis, w.s)


## Lage eines Fahrzeugs mit zwei Achsen im Abstand ±achse um (gleis, s): Mitte zwischen den Achsen, +z nach „vor“.
## Auf der Rampe neigt es sich mit dem Gleis (x bleibt waagrecht).
func lage(gleis: int, s: float, achse: float) -> Transform3D:
	var vorn := versetzt(gleis, s, achse)
	var hinten := versetzt(gleis, s, -achse)
	var z := vorn - hinten
	if Vector2(z.x, z.z).length() < 0.001:
		z = Vector3(0, 0, 1)
	z = z.normalized()
	var x := Vector3.UP.cross(z).normalized()
	return Transform3D(Basis(x, z.cross(x), z), (vorn + hinten) / 2.0)


## Weg von (gleis, s) bis zur Weiche des Abzweigs (immer ≥ 0; auf dem Abzweig selbst der Weg zur Spitze,
## auf einem anderen Abzweig unendlich).
func weg_zur_weiche(gleis: int, s: float, abzweig_gleis: int) -> float:
	var a: Dictionary = abzweige[abzweig_gleis - 1]
	if gleis == abzweig_gleis:
		return s
	if gleis != RING:
		return INF
	var d := absf(fposmod(s - float(a.s) + laenge / 2.0, laenge) - laenge / 2.0)
	return d


## Ort auf dem Ring, der einem Punkt im Raum am nächsten liegt, und sein Abstand dorthin: {s, abstand}.
func ring_naechster(ort: Vector3) -> Dictionary:
	var flach := Vector3(ort.x, 0, ort.z)
	var s := ring.get_closest_offset(flach)
	return {"s": s, "abstand": ring.sample_baked(s).distance_to(flach)}


## Weg auf dem Ring von s nach ziel in Fahrtrichtung sinn (+1/−1), immer in [0, laenge).
func ringweg(s: float, ziel: float, sinn: float) -> float:
	return fposmod((ziel - s) * signf(sinn), laenge)
