class_name Boden
extends RefCounted
## Schritte je Boden: Beton, nasser Beton (ab und zu eine Pfütze), Fliesen und Metall (Stege, Gitter, Bleche).
## Der Schuh selbst ist ein Kenney-Schritt, darüber liegt eine prozedurale Schicht für den Boden.
## Welcher Boden: Metall erkennt Boden.art_bei() an flachen metallischen Teilen unter dem Fuß, sonst gilt der
## Boden des Raums, den die Klangregie setzt (im_raum).

const ARTEN := ["beton", "nass", "fliesen", "metall"]
const SCHICHTEN := 4     ## Varianten je Bodenschicht
const PFUETZE := 0.35    ## Anteil der Schritte auf nassem Boden, die in eine Pfütze treten

## Boden des Raums, in dem der Spieler steht (Klangregie); ohne Klangregie nasser Beton wie in Grube und Schießstand.
static var im_raum := "nass"
static var _zufall := RandomNumberGenerator.new()


## Boden unter dem Hörer (Kamera): ein Strahl nach unten sucht den Fuß, dann wird geschaut, was dort liegt.
static func unter_hoerer() -> String:
	var baum := Engine.get_main_loop() as SceneTree
	var kamera := baum.root.get_camera_3d() if baum else null
	if kamera == null or not kamera.is_inside_tree():
		return im_raum
	var welt := kamera.get_world_3d()
	var von := kamera.global_position
	var treffer := welt.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(von, von + Vector3.DOWN * 2.6, 1))
	if treffer.is_empty():
		return im_raum
	return art_bei(welt, treffer.position, treffer.collider)


## Boden am Fuß. Metall, wenn der feste Block unter dem Fuß aus Metall ist (Bau legt den Kollisionskörper direkt
## hinter sein Netz) oder ein flaches Metallteil ohne Kollision auf Fußhöhe liegt (Bodengitter, Bleche).
## Nur bei jedem Schritt gefragt (ein paar Mal pro Sekunde), deshalb reicht der Strahl durch die Sichtbarkeit.
static func art_bei(welt: World3D, fuss: Vector3, koerper: Object = null) -> String:
	if koerper is Node and (koerper as Node).get_index() > 0:
		var netz := (koerper as Node).get_parent().get_child((koerper as Node).get_index() - 1) as MeshInstance3D
		if netz and koerper is Node3D and netz.transform.origin.is_equal_approx((koerper as Node3D).transform.origin) and metallisch(netz):
			return "metall"
	for id in RenderingServer.instances_cull_ray(fuss + Vector3.UP * 0.25, fuss + Vector3.DOWN * 0.3, welt.scenario):
		var mi := instance_from_id(id) as MeshInstance3D
		if mi == null or not mi.is_visible_in_tree():
			continue
		var kiste := mi.global_transform * mi.get_aabb()
		if kiste.size.y > 0.8 or absf(kiste.end.y - fuss.y) > 0.2:
			continue
		if metallisch(mi):
			return "metall"
	return im_raum


static func metallisch(mi: MeshInstance3D) -> bool:
	var stoff := mi.material_override if mi.material_override else mi.get_active_material(0)
	return stoff is BaseMaterial3D and (stoff as BaseMaterial3D).metallic >= 0.5


## Boden eines Raums aus dem Plan (boden = nass, fliesen, kachel, klinker, stahl, werk, ziegel; Fels klingt nass).
static func aus_plan(boden: String) -> String:
	match boden:
		"fliesen", "kachel", "klinker", "terrazzo":
			return "fliesen"
		"stahl", "riffel":
			return "metall"
		"werk", "ziegel", "linoleum", "dielen":
			return "beton"
	return "nass"


## Ein Schritt auf dem Boden art: Schuh (Kenney) plus Bodenschicht, beide zusammen in einem Klang.
static func schritt(art: String) -> AudioStream:
	var schuh := _zufall.randi() % 5
	var schicht := ""
	match art:
		"nass":
			schicht = "pfuetze" if _zufall.randf() < PFUETZE else "feucht"
		"fliesen":
			schicht = "fliesen"
		"metall":
			schicht = "metall"
	var datei := Klang.datei("footstep_concrete_00%d.ogg" % schuh)
	if schicht == "" or datei == null:
		return datei
	var v := _zufall.randi() % SCHICHTEN
	var schluessel := "schritt_%s_%d_%d" % [schicht, schuh, v]
	if not Klang._cache.has(schluessel):
		var s := AudioStreamSynchronized.new()
		s.stream_count = 2
		s.set_sync_stream(0, datei)
		s.set_sync_stream_volume(0, -4.0 if schicht == "metall" else 0.0)
		s.set_sync_stream(1, schicht_klang(schicht, v))
		s.set_sync_stream_volume(1, {"pfuetze": -3.0, "feucht": -10.0, "fliesen": -6.0, "metall": -2.0}[schicht])
		Klang._cache[schluessel] = s
	return Klang._cache[schluessel]


## Prozedurale Bodenschicht: pfuetze, feucht, fliesen oder metall (Variante v).
static func schicht_klang(schicht: String, v: int) -> AudioStreamWAV:
	return Klang._hole(StringName("boden_%s_%d" % [schicht, v]), func():
		var z := RandomNumberGenerator.new()
		z.seed = hash(schicht) + v * 31
		match schicht:
			"pfuetze":
				return Klang._zu_wav(_pfuetze(z))
			"feucht":
				return Klang._zu_wav(_feucht(z))
			"fliesen":
				return Klang._zu_wav(_fliesen(z))
		return Klang._zu_wav(_metall(z)))


## Pfütze: nasser Klatscher (Rauschen im Bandpass) und ein paar Tropfen, die hochspritzen.
static func _pfuetze(z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(Klang.RATE * 0.28)
	var p := PackedFloat32Array()
	p.resize(n)
	var tropfen := []
	for i in z.randi_range(3, 6):
		tropfen.append([z.randf_range(0.01, 0.16), z.randf_range(900.0, 1800.0), z.randf_range(0.25, 0.6)])
	var y1 := 0.0
	var y2 := 0.0
	var r := 0.93
	var b := 2.0 * r * cos(TAU * 1400.0 / Klang.RATE)
	for i in n:
		var t := float(i) / Klang.RATE
		var y := z.randf_range(-1.0, 1.0) * (1.0 - r) + b * y1 - r * r * y2
		y2 = y1
		y1 = y
		var x := y * 9.0 * exp(-t * 45.0) * smoothstep(0.0, 0.004, t)
		for d in tropfen:
			var a: float = t - d[0]
			if a >= 0.0 and a < 0.03:
				x += sin(TAU * d[1] * (1.0 + a * 60.0) * a) * exp(-a * 160.0) * d[2]
		p[i] = x
	return Stimme._normieren(p, 0.8)


## Feuchter Beton: kurzes Schmatzen.
static func _feucht(z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(Klang.RATE * 0.08)
	var p := PackedFloat32Array()
	p.resize(n)
	var alt := 0.0
	for i in n:
		var t := float(i) / Klang.RATE
		var r := z.randf_range(-1.0, 1.0)
		p[i] = (r - alt) * exp(-t * 70.0) * smoothstep(0.0, 0.006, t)
		alt = r
	return Stimme._normieren(p, 0.6)


## Fliesen: harter Absatz – Knacken und ein heller, kurzer Klang der Kachel.
static func _fliesen(z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(Klang.RATE * 0.12)
	var p := PackedFloat32Array()
	p.resize(n)
	var hell := z.randf_range(2300.0, 3300.0)
	var mitte := z.randf_range(850.0, 1100.0)
	for i in n:
		var t := float(i) / Klang.RATE
		var knack := z.randf_range(-1.0, 1.0) * exp(-t * 900.0)
		var kachel := sin(TAU * hell * t) * exp(-t * 110.0) * 0.5 + sin(TAU * mitte * t) * exp(-t * 70.0) * 0.35
		p[i] = knack + kachel
	return Stimme._normieren(p, 0.8)


## Metall: der Stiefel schlägt aufs Blech, fünf unharmonische Eigentöne klingen nach, das Gitter klappert kurz.
static func _metall(z: RandomNumberGenerator) -> PackedFloat32Array:
	var n := int(Klang.RATE * 0.35)
	var p := PackedFloat32Array()
	p.resize(n)
	var grund := z.randf_range(430.0, 620.0)
	var moden := [[1.0, 16.0, 0.5], [2.32, 22.0, 0.4], [4.1, 30.0, 0.3], [6.3, 38.0, 0.2], [9.2, 50.0, 0.12]]
	var klappern := [z.randf_range(0.02, 0.035), z.randf_range(0.045, 0.07)]
	for i in n:
		var t := float(i) / Klang.RATE
		var x := z.randf_range(-1.0, 1.0) * exp(-t * 400.0) * 0.7
		for m in moden:
			x += sin(TAU * grund * m[0] * t) * exp(-t * m[1]) * m[2]
		for k in klappern:
			var a: float = t - k
			if a >= 0.0:
				x += z.randf_range(-1.0, 1.0) * exp(-a * 500.0) * 0.35 + sin(TAU * grund * 3.1 * a) * exp(-a * 80.0) * 0.12
		p[i] = x * smoothstep(0.0, 0.0015, t)
	return Stimme._normieren(p, 0.8)
