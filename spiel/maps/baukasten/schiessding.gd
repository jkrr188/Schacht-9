class_name Schiessding
extends RigidBody3D
## Kleinkram, der auf Schüsse antwortet: Dosen fliegen scheppernd davon, Flaschen und Gläser zerspringen, Gasflaschen
## gehen hoch, die Glocke läutet (und ruft Zombies), der Grubenwichtel quiekt und ist weg.
## Die Dinge liegen auf der Kollisionsebene der Trefferzonen (4): Schüsse treffen sie, Spieler und Zombies laufen
## hindurch. Bis zum ersten Treffer sind sie eingefroren (kosten nichts, Stapel stehen still); ein Treffer weckt auch
## die Nachbarn, damit eine Pyramide einstürzt. Granaten räumen alles im Umkreis ab (Granate.druckwelle).

signal getroffen(ding: Schiessding)

const GRUPPE := &"schiessdinge"
const EBENE := 4
const NACHBARN := 0.3          ## so nah liegende Dinge wachen mit auf
const LAERM_GLAS := 9.0
const LAERM_GLOCKE := 26.0
const DOSEN := [Color(0.62, 0.1, 0.08), Color(0.1, 0.3, 0.55), Color(0.75, 0.6, 0.12), Color(0.2, 0.42, 0.2), Color(0.6, 0.6, 0.58)]
const FLASCHEN := [Color(0.1, 0.28, 0.12), Color(0.3, 0.17, 0.06), Color(0.55, 0.66, 0.62)]

var art := "dose"
var bunker: Node3D
var kaputt := false
var treffer := 0
var farbe := Color.WHITE
var _absetzen := false
var _hoehe := 0.1
var _schwung: Node3D           ## Glocke: der Teil, der pendelt


## Baut ein Ding und stellt es in die Welt. ort = Punkt, auf dem es steht. absetzen: beim ersten Physikschritt auf die
## Fläche darunter fallen lassen (Tische, Theken), damit nichts schwebt. nummer wählt die Farbe.
static func neu(b: Node3D, art_: String, ort: Vector3, ebene: int, nummer := 0, absetzen := false) -> Schiessding:
	var d := Schiessding.new()
	d.art = art_
	d.bunker = b
	d._absetzen = absetzen
	d._bauen(ebene, nummer)
	b.add_child(d)
	d.global_position = ort
	return d


## Meldet einen Schuss an das getroffene Objekt (oder an das Ding, das es über die Meta „ziel“ vertritt).
## Rückgabe: 0 = nichts Besonderes (Einschussloch wie immer), 1 = hat reagiert und hält die Kugel auf,
## 2 = hat reagiert, die Kugel fliegt weiter (Kleinkram).
static func melden(ziel: Object, punkt: Vector3, richtung: Vector3, wucht: float) -> int:
	if ziel == null or not is_instance_valid(ziel):
		return 0
	var ding: Object = ziel
	if not ding.has_method(&"beschossen") and ding.has_meta(&"ziel"):
		ding = ding.get_meta(&"ziel")
	if ding == null or not is_instance_valid(ding) or not ding.has_method(&"beschossen"):
		return 0
	ding.call(&"beschossen", punkt, richtung, wucht)
	if ding.has_method(&"laesst_durch"):   # Scheiben: Glas springt und lässt die Kugel durch, Panzerglas erst zuletzt
		return 2 if ding.call(&"laesst_durch") else 1
	return 2 if ding is Schiessding and not ((ding as Schiessding).art in ["gas", "spreng"]) else 1


## Druckwelle am Ort: alles im Umkreis fliegt weg oder zerspringt.
static func druck(baum: SceneTree, ort: Vector3, radius: float) -> void:
	if baum == null:
		return
	for k in baum.get_nodes_in_group(GRUPPE):
		var d := k as Schiessding
		if d == null or d.kaputt:
			continue
		var weg := d.global_position + Vector3(0, d._hoehe / 2.0, 0) - ort
		if weg.length() <= radius:
			d.beschossen(d.global_position, (weg.normalized() + Vector3(0, 0.4, 0)).normalized(), 120.0)


func _bauen(ebene: int, nummer: int) -> void:
	add_to_group(GRUPPE)
	collision_layer = EBENE
	collision_mask = 1 | EBENE
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	freeze = true
	continuous_cd = true
	var form: Shape3D
	match art:
		"dose", "buechse":
			# Getränkedose; die Büchse ist die dicke Konserve der Schießbude
			farbe = DOSEN[nummer % DOSEN.size()]
			var r := 0.033 if art == "dose" else 0.06
			_hoehe = 0.115 if art == "dose" else 0.15
			mass = 0.06 if art == "dose" else 0.25
			_rund(r, _hoehe, Stoffe.metall(farbe, 0.35, 0.8, false), _hoehe / 2.0, ebene)
			_rund(r * 0.9, 0.006, Stoffe.metall(Color(0.7, 0.7, 0.68), 0.3, 0.9, false), _hoehe, ebene)
			if art == "buechse":
				# Jede Dose hat ein eigenes Etikett. Nach dem Umfallen bleiben offene Ziele erkennbar.
				var etikett := Stoffe.leucht(Color("ffb64b"),1.45)
				_rund(r + 0.002, 0.07, etikett, _hoehe * 0.5, ebene)
				getroffen.connect(func(_ding: Schiessding):
					etikett.emission_enabled = false
					etikett.albedo_color = Color("403934")
				, CONNECT_ONE_SHOT)
			form = _walze(r, _hoehe)
		"flasche":
			farbe = FLASCHEN[nummer % FLASCHEN.size()]
			_hoehe = 0.29
			mass = 0.3
			var glas := Stoffe.metall(farbe, 0.12, 0.25, false)
			_rund(0.038, 0.19, glas, 0.095, ebene)
			_rund(0.015, 0.09, glas, 0.235, ebene)
			_kasten(Vector3(0.078, 0.07, 0.002), Vector3(0, 0.1, 0.038), Stoffe.farbe(Color(0.8, 0.76, 0.6), 0.9, false), ebene)
			form = _walze(0.038, _hoehe)
		"glas":
			farbe = Color(0.7, 0.8, 0.82)
			_hoehe = 0.11
			mass = 0.12
			_rund(0.034, _hoehe, Stoffe.metall(farbe, 0.08, 0.2, false), _hoehe / 2.0, ebene)
			form = _walze(0.034, _hoehe)
		"gas":
			farbe = Color(0.6, 0.1, 0.07)
			_hoehe = 1.15
			collision_layer = 1 | EBENE   # steht im Weg wie ein Fass
			var rot := Stoffe.metall(farbe, 0.45, 0.6, false)
			_rund(0.16, 0.95, rot, 0.475, ebene, 10)
			_rund(0.1, 0.1, rot, 1.0, ebene, 10)
			_rund(0.04, 0.1, Stoffe.metall(Color(0.6, 0.55, 0.3), 0.4, 0.9, false), 1.1, ebene)
			_kasten(Vector3(0.325, 0.12, 0.325), Vector3(0, 0.62, 0), Stoffe.warnstreifen(), ebene)
			form = _walze(0.16, _hoehe)
		"spreng":   # Kiste Sprengstoff (Sprengmeisterei der Kolonie): geht hoch wie die Gasflasche, Modell aus Blender
			farbe = Color(0.55, 0.07, 0.04)
			_hoehe = 0.42
			collision_layer = 1 | EBENE
			var kiste_netz := Requisit.teil("sprengkiste", {}, ebene)
			if kiste_netz:
				add_child(kiste_netz)
			var kiste_form := BoxShape3D.new()
			kiste_form.size = Vector3(0.8, _hoehe, 0.5)
			form = kiste_form
		"glocke":
			farbe = Color(0.62, 0.45, 0.16)
			_hoehe = 0.5
			_schwung = Node3D.new()
			_schwung.position = Vector3(0, 0.5, 0)
			add_child(_schwung)
			var bronze := Stoffe.metall(farbe, 0.35, 0.9, false)
			for teil: Array in [[0.2, 0.12, -0.42], [0.17, 0.14, -0.29], [0.12, 0.12, -0.16], [0.06, 0.06, -0.07]]:
				_rund(teil[0], teil[1], bronze, teil[2], ebene, 10, _schwung)
			_rund(0.035, 0.1, Stoffe.dunkel(), -0.47, ebene, 8, _schwung)   # Klöppel
			_kasten(Vector3(0.05, 0.06, 0.4), Vector3(0, 0.52, 0), Stoffe.dunkel(), ebene)   # Joch
			form = _walze(0.2, _hoehe)
		"wichtel":
			farbe = Color(0.7, 0.1, 0.08)
			_hoehe = 0.3
			var haut := Stoffe.farbe(Color(0.82, 0.62, 0.5), 0.8, false)
			_kasten(Vector3(0.13, 0.12, 0.1), Vector3(0, 0.06, 0), Stoffe.farbe(Color(0.16, 0.26, 0.42), 0.8, false), ebene)   # Kittel
			_kasten(Vector3(0.11, 0.08, 0.09), Vector3(0, 0.16, 0), haut, ebene)                                       # Kopf
			_kasten(Vector3(0.1, 0.07, 0.02), Vector3(0, 0.125, 0.05), Stoffe.farbe(Color(0.9, 0.9, 0.86), 0.9, false), ebene)  # Bart
			_kasten(Vector3(0.03, 0.03, 0.03), Vector3(0, 0.165, 0.055), haut, ebene)                                  # Nase
			var muetze := Stoffe.farbe(farbe, 0.7, false)
			for i in 3:   # Zipfelmütze aus drei Stufen
				_kasten(Vector3(0.12 - i * 0.035, 0.04, 0.1 - i * 0.03), Vector3(0, 0.22 + i * 0.04, 0), muetze, ebene)
			var auge := Stoffe.leucht(Color(0.5, 1.0, 0.6), 1.6)
			for x in [-0.025, 0.025]:
				_kasten(Vector3(0.012, 0.012, 0.004), Vector3(x, 0.175, 0.046), auge, ebene)
			_kasten(Vector3(0.02, 0.1, 0.02), Vector3(0.075, 0.09, 0.03), Stoffe.dunkel(), ebene)                      # Spitzhacke: Stiel …
			_kasten(Vector3(0.07, 0.015, 0.015), Vector3(0.075, 0.14, 0.03), Stoffe.metall(Color(0.5, 0.5, 0.5), 0.4, 0.9, false), ebene)  # … und Eisen
			var kiste := BoxShape3D.new()
			kiste.size = Vector3(0.16, _hoehe, 0.13)
			form = kiste
	var k := CollisionShape3D.new()
	k.shape = form
	k.position = Vector3(0, _hoehe / 2.0, 0)
	add_child(k)
	set_physics_process(_absetzen)


func _physics_process(_delta: float) -> void:
	# einmal: auf die Fläche darunter setzen (Tischplatte, Theke, Regalbrett)
	set_physics_process(false)
	if not freeze:
		return
	var oben := global_position + Vector3(0, 0.25, 0)
	var strahl := PhysicsRayQueryParameters3D.create(oben, oben - Vector3(0, 1.4, 0), 1)
	var t := get_world_3d().direct_space_state.intersect_ray(strahl)
	if not t.is_empty():
		global_position.y = (t.position as Vector3).y + 0.002


## Ein Schuss (oder eine Druckwelle) trifft das Ding.
func beschossen(punkt: Vector3, richtung: Vector3, wucht := 30.0) -> void:
	if kaputt:
		return
	treffer += 1
	match art:
		"dose", "buechse":
			aufwecken()
			var kraft := clampf(wucht / 30.0, 0.6, 2.2)
			linear_velocity = richtung * randf_range(3.5, 5.5) * kraft + Vector3(0, randf_range(1.5, 3.0), 0)
			angular_velocity = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-20, 20))
			_klang(Kleinklang.blech(), -7.0, randf_range(0.85, 1.25))
		"flasche", "glas":
			kaputt = true
			_wecke_nachbarn()
			if is_instance_valid(bunker) and bunker.is_inside_tree():
				Effekte.splitter(bunker, global_position + Vector3(0, _hoehe * 0.6, 0), richtung, farbe.lightened(0.35), 16 if art == "flasche" else 10)
				Tarnung.locken(get_tree(), global_position, LAERM_GLAS)
			_klang(Kleinklang.glas(), -5.0, randf_range(0.9, 1.2) * (1.0 if art == "flasche" else 1.3))
			getroffen.emit(self)
			queue_free()
			return
		"gas", "spreng":
			kaputt = true
			getroffen.emit(self)
			# kurz zischen lassen, dann knallt es (Tween am Ding: endet mit der Map)
			_klang(Kleinklang.dampf(), -4.0, 1.6)
			var t := create_tween()
			t.tween_interval(0.35 if wucht < 100.0 else 0.12)
			t.tween_callback(_hochgehen)
			return
		"glocke":
			_klang(Kleinklang.glocke(), 2.0, 1.0)
			if is_inside_tree():
				Tarnung.locken(get_tree(), global_position, LAERM_GLOCKE)
			var seite := signf(richtung.x + richtung.z) if absf(richtung.x + richtung.z) > 0.01 else 1.0
			var t := create_tween()
			for ausschlag in [0.5, -0.36, 0.24, -0.14, 0.06, 0.0]:
				t.tween_property(_schwung, "rotation:z", ausschlag * seite, 0.28).set_trans(Tween.TRANS_SINE)
		"wichtel":
			kaputt = true
			if is_instance_valid(bunker) and bunker.is_inside_tree():
				Effekte.splitter(bunker, punkt, -richtung, farbe, 18, 2.6)
			_klang(Kleinklang.quiek(), -2.0, randf_range(0.95, 1.1))
			getroffen.emit(self)
			queue_free()
			return
	getroffen.emit(self)


## Aus dem Stand lösen (und die Nachbarn gleich mit).
func aufwecken() -> void:
	if not freeze or art in ["gas", "spreng", "glocke", "wichtel"]:
		return
	freeze = false
	sleeping = false
	_wecke_nachbarn()


func _wecke_nachbarn() -> void:
	if not is_inside_tree():
		return
	for k in get_tree().get_nodes_in_group(GRUPPE):
		var d := k as Schiessding
		if d and d != self and d.freeze and d.global_position.distance_to(global_position) < NACHBARN + d._hoehe:
			d.aufwecken()


func _hochgehen() -> void:
	if not is_inside_tree() or not is_instance_valid(bunker):
		return
	var ort := global_position + Vector3(0, 0.3, 0)
	var sp: Spieler = bunker.get("spieler")
	Granate.druckwelle(bunker, ort, sp)   # reißt über Schiessding.druck auch die Nachbarflaschen mit
	queue_free()


func _klang(strom: AudioStream, laut: float, hoehe: float) -> void:
	if is_inside_tree() and is_instance_valid(bunker):
		Effekte.klang_bei(bunker, strom, global_position, laut, hoehe)


func _rund(radius: float, hoch: float, stoff: Material, mitte_y: float, ebene: int, seiten := 8, an: Node3D = null) -> void:
	var netz := MeshInstance3D.new()
	var z := CylinderMesh.new()
	z.top_radius = radius
	z.bottom_radius = radius
	z.height = hoch
	z.radial_segments = seiten
	z.rings = 1
	z.material = stoff
	netz.mesh = z
	netz.position = Vector3(0, mitte_y, 0)
	netz.layers = ebene
	netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(an if an else self).add_child(netz)


func _kasten(groesse: Vector3, ort: Vector3, stoff: Material, ebene: int) -> void:
	var netz := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = groesse
	b.material = stoff
	netz.mesh = b
	netz.position = ort
	netz.layers = ebene
	netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(netz)


func _walze(radius: float, hoch: float) -> CylinderShape3D:
	var w := CylinderShape3D.new()
	w.radius = radius
	w.height = hoch
	return w
