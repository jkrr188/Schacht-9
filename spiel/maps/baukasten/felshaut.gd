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

const NAH := 0.05             ## so nah muss ein Treffer an der geraden Wand liegen, damit er auf den Fels wandert

static var _grob: FastNoiseLite
static var _fein: FastNoiseLite


## Bekommt der Raum gewölbten Fels? (Hallen der Kolonie und rohe Stollen; Krater und Rampe bauen sich selbst.)
static func hat(raum: Dictionary) -> bool:
	return (raum.boden == "kopfstein" or raum.get("fels", false)) and not raum.get("kaverne", false) and not raum.get("rampe", false)


## Fels für Raum i. dinge: Umrisse, vor denen er zurückweicht (die Einrichtung der Map). null, wenn nichts zu bauen ist.
## Der Knoten steht auf der Bodenhöhe des Raums: Der Raumschlaf ordnet geteilte Render-Ebenen nach der Höhe zu.
## Meta „felder“: die Tiefen je Wand und Decke in Weltmetern, für treffpunkt().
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
	var felder: Array[Dictionary] = []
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
		felder.append(_flaeche(alles, BunkerPlan.punkt(seite, seite.von, y), achse, Vector3.UP, innen, Vector2(lang, h), Vector2(seite.von, 0.0),
			sperren, loecher, true, h))
	var oben: Array[Array] = []
	for d in nah:
		var tief := y + h - d.end.y
		if tief < 1.2:
			oben.append([Rect2(d.position.x, d.position.z, d.size.x, d.size.z), maxf(tief - 0.05, FREI)])
	var offen: Array[Rect2] = []
	if (raum.get("deckenloch", Rect2()) as Rect2).size != Vector2.ZERO:
		offen.append(raum.deckenloch)
	felder.append(_flaeche(alles, Vector3(r.position.x, y + h, r.position.y), Vector3.RIGHT, Vector3.BACK, Vector3.DOWN, r.size, r.position,
		oben, offen, false, h))
	if (alles.i as PackedInt32Array).is_empty():
		return null
	var ecken: PackedVector3Array = alles.v
	for k in ecken.size():
		ecken[k].y -= y
	var teile := []
	teile.resize(Mesh.ARRAY_MAX)
	teile[Mesh.ARRAY_VERTEX] = ecken
	teile[Mesh.ARRAY_NORMAL] = alles.n
	teile[Mesh.ARRAY_INDEX] = alles.i
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, teile)
	netz.surface_set_material(0, stoff)
	var mi := MeshInstance3D.new()
	mi.name = "Felshaut_" + String(raum.name)
	mi.mesh = netz
	mi.layers = ebene
	mi.position.y = y
	mi.set_meta("felder", felder)
	return mi


## Einschlag auf der geraden Wand (punkt, normale) → Stelle, an der die Kugel von „von“ aus den sichtbaren Fels trifft:
## [Punkt, Normale]. raeume: die „felder“ aller Felsräume. Trifft sie keinen Fels, bleibt alles, wie es ist.
static func treffpunkt(raeume: Array, punkt: Vector3, normale: Vector3, von: Vector3) -> Array:
	for felder: Array in raeume:
		var getroffen := false
		for f: Dictionary in felder:
			getroffen = getroffen or (f.innen as Vector3).dot(normale) > 0.9 and absf((punkt - f.anfang).dot(f.innen)) < NAH and _tiefe_in(f, punkt) >= 0.0
		if not getroffen:
			continue
		var zurueck := (von - punkt).normalized()
		# Vom Schützen her suchen: erst ab dort, wo überhaupt eine Fläche so weit in den Raum reicht
		var weit := 0.0
		for f: Dictionary in felder:
			var fern: float = f.hoechstens - (punkt - f.anfang).dot(f.innen)
			var steigt := zurueck.dot(f.innen)
			if fern > 0.0:
				weit = maxf(weit, fern / steigt if steigt > 0.05 else 6.0)
		weit = minf(weit, minf(punkt.distance_to(von), 6.0))
		var s := weit
		while _im_fels(felder, punkt + zurueck * s).is_empty():
			if s <= 0.01:
				return [punkt, normale]
			s = maxf(s - 0.08, 0.01)   # der letzte Schritt liegt knapp vor der Wand: auch flacher Fels zählt
		var frei := minf(s + 0.08, weit)
		for i in 4:
			var halb := (s + frei) / 2.0
			if _im_fels(felder, punkt + zurueck * halb).is_empty():
				frei = halb
			else:
				s = halb
		var ort := punkt + zurueck * frei
		var f := _im_fels(felder, punkt + zurueck * s)
		var schritt := ZELLE / 2.0
		var gu := _tiefe_in(f, ort + f.achse * schritt) - _tiefe_in(f, ort - f.achse * schritt)
		var gv := _tiefe_in(f, ort + f.auf * schritt) - _tiefe_in(f, ort - f.auf * schritt)
		return [ort, (f.innen - (f.achse * gu + f.auf * gv) / (2.0 * schritt)).normalized()]
	return [punkt, normale]


## Fläche, hinter deren Fels der Ort liegt (leer: keine).
static func _im_fels(felder: Array, ort: Vector3) -> Dictionary:
	for f: Dictionary in felder:
		var vor: float = (ort - f.anfang).dot(f.innen)
		if vor < f.hoechstens and vor < _tiefe_in(f, ort):
			return f
	return {}


## Tiefe des Felses an der Stelle der Fläche, vor der der Ort liegt; −1 daneben.
static func _tiefe_in(f: Dictionary, ort: Vector3) -> float:
	var weg: Vector3 = ort - f.anfang
	var u: float = weg.dot(f.achse) / f.du
	var v: float = weg.dot(f.auf) / f.dv
	if u < -0.5 or v < -0.5 or u > f.nu + 0.5 or v > f.nv + 0.5:
		return -1.0
	var a := clampi(int(u), 0, f.nu - 1)
	var b := clampi(int(v), 0, f.nv - 1)
	var x := clampf(u - a, 0.0, 1.0)
	var y := clampf(v - b, 0.0, 1.0)
	var tief: PackedFloat32Array = f.tief
	var k: int = b * (f.nu + 1) + a
	var l: int = k + f.nu + 1
	return lerpf(lerpf(tief[k], tief[k + 1], x), lerpf(tief[l], tief[l + 1], x), y)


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
## Sperren und Löcher). Gibt die Fläche mit ihren Tiefen zurück.
static func _flaeche(ziel: Dictionary, anfang: Vector3, achse: Vector3, auf: Vector3, innen: Vector3, groesse: Vector2, ab: Vector2,
		sperren: Array[Array], loecher: Array[Rect2], wand: bool, h: float) -> Dictionary:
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
	var hoechstens := 0.0
	for t in tief:
		hoechstens = maxf(hoechstens, t)
	return {"anfang": anfang, "achse": achse, "auf": auf, "innen": innen, "du": du, "dv": dv, "nu": nu, "nv": nv, "tief": tief,
		"hoechstens": hoechstens}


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
	elif k is Label3D:
		liste.append((k as Node3D).global_transform * schriftfeld(k))
	elif k is SpriteBase3D:
		var bild := (k as SpriteBase3D).get_item_rect()
		var px: float = (k as SpriteBase3D).pixel_size
		liste.append((k as Node3D).global_transform * AABB(Vector3(bild.position.x, bild.position.y, 0) * px, Vector3(bild.size.x, bild.size.y, 0) * px))
	elif k is MeshInstance3D:
		liste.append((k as Node3D).global_transform * (k as VisualInstance3D).get_aabb())
	for kind in k.get_children():
		_sammeln(kind, liste)


## Umriss einer Schrift im eigenen Raum des Schilds. Label3D baut sein Netz erst ein Bild später, get_aabb() wäre noch leer.
## Schilder, deren Text im Lauf der Partie wechselt (Wandel.text), nennen alle in der Meta „texte“: Es zählt der größte.
static func schriftfeld(l: Label3D) -> AABB:
	var schrift := l.font if l.font else ThemeDB.fallback_font
	var groesse := Vector2.ZERO
	for t: String in l.get_meta("texte", [l.text]):
		groesse = groesse.max(schrift.get_multiline_string_size(l.tr(t), HORIZONTAL_ALIGNMENT_LEFT, l.width if l.autowrap_mode != TextServer.AUTOWRAP_OFF else -1.0, l.font_size))
	groesse = (groesse + Vector2.ONE * l.outline_size) * l.pixel_size
	var x := {HORIZONTAL_ALIGNMENT_LEFT: 0.0, HORIZONTAL_ALIGNMENT_RIGHT: -groesse.x}.get(l.horizontal_alignment, -groesse.x / 2.0) as float
	var y := {VERTICAL_ALIGNMENT_TOP: -groesse.y, VERTICAL_ALIGNMENT_BOTTOM: 0.0}.get(l.vertical_alignment, -groesse.y / 2.0) as float
	return AABB(Vector3(x + l.offset.x * l.pixel_size, y + l.offset.y * l.pixel_size, 0.0), Vector3(groesse.x, groesse.y, 0.0))
