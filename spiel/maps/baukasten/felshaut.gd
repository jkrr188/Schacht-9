class_name Felshaut
extends RefCounted
## Gewachsener Fels vor den glatten Wänden und Decken der Felshallen (Straßen, Plätze und Höfe der Kolonie, Stollen der
## Grube): ein Netz je Raum, das sich in Schollen und Kanten in den Raum wölbt und oben zur Decke hin zum Gewölbe
## zuläuft. Nur Bild: Kollision und Navigationsnetz bleiben die geraden Blöcke der Raumhülle, unten bleibt der Fels
## darum flach (UNTEN). Vor allem, was schon an der Wand steht oder hängt (Häuser, Rohre, Schilder, Kaufpunkte), weicht
## er zurück: Bunker._ready ruft bauen() erst, wenn der Raum eingerichtet ist.

const ZELLE := 0.42           ## Maschenweite in Metern
const UNTEN := 0.15           ## weiteste Wölbung bis GREIFHOEHE (kleiner als der Halbmesser des Spielers)
const GREIFHOEHE := 2.2
const FREI := 0.012           ## so weit steht der Fels vor der Wand, wo er nicht darf
const FLANKE := 0.9           ## wie steil er neben einem Ding wieder herauskommt (Meter Tiefe je Meter)

static var _grob: FastNoiseLite
static var _fein: FastNoiseLite


## Fels für Raum i. dinge: Knoten, vor denen er zurückweicht (die Einrichtung der Map). null, wenn der Raum keinen hat.
static func bauen(i: int, stoff: Material, ebene: int, dinge: Array[AABB]) -> MeshInstance3D:
	var raum: Dictionary = BunkerPlan.RAEUME[i]
	var r: Rect2 = raum.rechteck
	var h: float = raum.hoehe
	var y: float = raum.y
	var ganz := AABB(Vector3(r.position.x, y, r.position.y), Vector3(r.size.x, h, r.size.y))
	var nah: Array[AABB] = []
	for d in dinge:
		if d.intersects(ganz.grow(0.3)):
			nah.append(d)
	var netz := ArrayMesh.new()
	var alles := {"v": PackedVector3Array(), "n": PackedVector3Array(), "i": PackedInt32Array()}
	for seite in BunkerPlan.seiten(r):
		var laengs: bool = seite.seite in ["n", "s"]
		var innen: Vector3 = -(seite.normale as Vector3)
		var achse := Vector3.RIGHT if laengs else Vector3.BACK
		var sperren: Array[Array] = []
		for d in nah:
			# Abstand des Dings von der Wand nach innen, dazu sein Umriss auf der Wand
			var tief := (d.position.z - r.position.y if seite.seite == "n" else r.end.y - d.end.z) if laengs \
				else (d.position.x - r.position.x if seite.seite == "w" else r.end.x - d.end.x)
			if tief < 1.6:
				var a := d.position.x if laengs else d.position.z
				var b := d.end.x if laengs else d.end.z
				sperren.append([Rect2(a, d.position.y - y, b - a, d.size.y), maxf(tief - 0.05, FREI)])
		var loecher: Array[Rect2] = []
		for t in BunkerPlan.durchgaenge(i, seite):
			loecher.append(Rect2(t.von, 0.0, t.bis - t.von, t.hoehe))
		var lang: float = float(seite.bis) - float(seite.von)
		_flaeche(alles, BunkerPlan.punkt(seite, seite.von, y), achse, Vector3.UP, innen, Vector2(lang, h), Vector2(seite.von, 0.0),
			sperren, loecher, true, h)
	var oben: Array[Array] = []
	for d in nah:
		var tief := y + h - d.end.y
		if tief < 1.2:
			oben.append([Rect2(d.position.x, d.position.z, d.size.x, d.size.z), maxf(tief - 0.05, FREI)])
	var offen: Array[Rect2] = []
	if (raum.get("deckenloch", Rect2()) as Rect2).size != Vector2.ZERO:
		offen.append(raum.deckenloch)
	_flaeche(alles, Vector3(r.position.x, y + h, r.position.y), Vector3.RIGHT, Vector3.BACK, Vector3.DOWN, r.size, r.position, oben, offen, false, h)
	if (alles.i as PackedInt32Array).is_empty():
		return null
	var felder := []
	felder.resize(Mesh.ARRAY_MAX)
	felder[Mesh.ARRAY_VERTEX] = alles.v
	felder[Mesh.ARRAY_NORMAL] = alles.n
	felder[Mesh.ARRAY_INDEX] = alles.i
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, felder)
	netz.surface_set_material(0, stoff)
	var mi := MeshInstance3D.new()
	mi.name = "Felshaut_" + String(raum.name)
	mi.mesh = netz
	mi.layers = ebene
	return mi


## Wie weit der Fels an der Stelle p höchstens und mindestens steht. wand: über GREIFHOEHE immer weiter, oben Gewölbe.
static func tiefe_bei(p: Vector3, hoch: float, h: float, wand: bool) -> float:
	_rauschen()
	var schollen := clampf(_grob.get_noise_3dv(p) * 0.5 + 0.5, 0.0, 1.0)
	var korn := clampf(_fein.get_noise_3dv(p) * 0.5 + 0.5, 0.0, 1.0)
	var form := schollen * 0.72 + korn * 0.28
	var klein := clampf(h / 9.0, 0.35, 1.0)      # niedrige Stollen wölben sich weniger als die Hallen
	if not wand:
		return FREI + form * 0.75 * klein
	var hinauf := smoothstep(GREIFHOEHE - 0.2, GREIFHOEHE + 2.6, hoch)
	var t := form * lerpf(UNTEN, 0.85 * klein, hinauf)
	var bogen := 3.2 * klein
	var s := clampf((hoch - (h - bogen)) / bogen, 0.0, 1.0)
	return FREI + t + pow(s, 2.3) * 1.7 * klein


static func _rauschen() -> void:
	if _grob:
		return
	_grob = FastNoiseLite.new()
	_grob.noise_type = FastNoiseLite.TYPE_CELLULAR
	_grob.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	_grob.cellular_jitter = 1.0
	_grob.fractal_type = FastNoiseLite.FRACTAL_NONE
	_grob.frequency = 0.33
	_grob.seed = 909
	_grob.domain_warp_enabled = true
	_grob.domain_warp_amplitude = 1.6
	_grob.domain_warp_frequency = 0.25
	_fein = FastNoiseLite.new()
	_fein.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_fein.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_fein.fractal_octaves = 3
	_fein.frequency = 0.3
	_fein.seed = 77


## Ein Feld aus Maschen: anfang + u·achse + v·auf, nach innen gewölbt. ab: Verlaufswert von u und v am Anfang (Maß der
## Sperren und Löcher).
static func _flaeche(ziel: Dictionary, anfang: Vector3, achse: Vector3, auf: Vector3, innen: Vector3, groesse: Vector2, ab: Vector2,
		sperren: Array[Array], loecher: Array[Rect2], wand: bool, h: float) -> void:
	var nu := maxi(int(ceil(groesse.x / ZELLE)), 2)
	var nv := maxi(int(ceil(groesse.y / ZELLE)), 2)
	var du := groesse.x / nu
	var dv := groesse.y / nv
	var tief := PackedFloat32Array()
	tief.resize((nu + 1) * (nv + 1))
	for v in nv + 1:
		for u in nu + 1:
			tief[v * (nu + 1) + u] = tiefe_bei(anfang + achse * (u * du) + auf * (v * dv), v * dv, h, wand)
	for l in loecher:
		sperren.append([l, FREI])
	for s: Array in sperren:
		var feld: Rect2 = s[0]
		var grenze: float = s[1]
		var rand := (2.6 - grenze) / FLANKE + 0.2
		var u0 := clampi(int((feld.position.x - rand - ab.x) / du), 0, nu)
		var u1 := clampi(int(ceil((feld.end.x + rand - ab.x) / du)), 0, nu)
		var v0 := clampi(int((feld.position.y - rand - ab.y) / dv), 0, nv)
		var v1 := clampi(int(ceil((feld.end.y + rand - ab.y) / dv)), 0, nv)
		for v in range(v0, v1 + 1):
			var pv := ab.y + v * dv
			var wv := maxf(maxf(feld.position.y - pv, pv - feld.end.y), 0.0)
			for u in range(u0, u1 + 1):
				var pu := ab.x + u * du
				var wu := maxf(maxf(feld.position.x - pu, pu - feld.end.x), 0.0)
				var k := v * (nu + 1) + u
				# eine Masche Luft, damit die Flanke erst neben dem Ding ansteigt
				tief[k] = minf(tief[k], grenze + maxf(sqrt(wu * wu + wv * wv) - ZELLE * 1.1, 0.0) * FLANKE)
	var vert: PackedVector3Array = ziel.v
	var norm: PackedVector3Array = ziel.n
	var ind: PackedInt32Array = ziel.i
	var start := vert.size()
	for v in nv + 1:
		for u in nu + 1:
			var k := v * (nu + 1) + u
			vert.append(anfang + achse * (u * du) + auf * (v * dv) + innen * tief[k])
			var gu := (tief[v * (nu + 1) + mini(u + 1, nu)] - tief[v * (nu + 1) + maxi(u - 1, 0)]) / (du * (2.0 if u > 0 and u < nu else 1.0))
			var gv := (tief[mini(v + 1, nv) * (nu + 1) + u] - tief[maxi(v - 1, 0) * (nu + 1) + u]) / (dv * (2.0 if v > 0 and v < nv else 1.0))
			norm.append((innen - achse * gu - auf * gv).normalized())
	var links := achse.cross(auf).dot(innen) > 0.0
	for v in nv:
		for u in nu:
			var zelle := Rect2(ab.x + u * du, ab.y + v * dv, du, dv)
			var weg := false
			for l in loecher:
				weg = weg or zelle.grow(-0.01).intersects(l)
			if weg:
				continue
			var a := start + v * (nu + 1) + u
			var c := a + nu + 1
			# Godot zeichnet im Uhrzeigersinn; die Diagonale wechselt, damit keine Streifen entstehen
			var ecken := [a, c, a + 1, a + 1, c, c + 1] if (u + v) % 2 == 0 else [a, c, c + 1, a, c + 1, a + 1]
			if not links:
				ecken = [ecken[0], ecken[2], ecken[1], ecken[3], ecken[5], ecken[4]]
			ind.append_array(PackedInt32Array(ecken))
	ziel.v = vert
	ziel.n = norm
	ziel.i = ind


## Umrisse aller sichtbaren Dinge unter den Knoten (Weltmaß); MultiMeshes je Exemplar. Lampen, Teilchen und Abziehbilder
## zählen nicht.
static func umrisse(knoten: Array[Node]) -> Array[AABB]:
	var liste: Array[AABB] = []
	for k in knoten:
		_sammeln(k, liste)
	return liste


static func _sammeln(k: Node, liste: Array[AABB]) -> void:
	if k is MultiMeshInstance3D:
		var mm := (k as MultiMeshInstance3D).multimesh
		if mm and mm.mesh:
			var box := mm.mesh.get_aabb()
			for i in mm.instance_count:
				liste.append((k as Node3D).global_transform * mm.get_instance_transform(i) * box)
	elif k is MeshInstance3D or k is Label3D or k is Sprite3D:
		liste.append((k as Node3D).global_transform * (k as VisualInstance3D).get_aabb())
	for kind in k.get_children():
		_sammeln(kind, liste)
