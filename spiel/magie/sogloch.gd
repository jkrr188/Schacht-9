class_name Sogloch
extends Node3D
## Singularität „Ereignishorizont“ (Wirkung.singularitaet): ein schwarzes Loch, das alle Zombies im Umkreis einfängt.
## Gefangene sind festgenietet (laufen und schlagen nicht selbst) und werden über den Boden zum Kern gezogen
## (move_and_slide, so stoßen sie aneinander und ballen sich zu einem Klumpen). Im Kern zerreibt es sie; jeder Kill
## darin verlängert das Loch. Am Ende kollabiert es: großer Schaden im Umkreis und eine Druckwelle, die Überlebende
## wegschleudert. Schwere Gegner (Boss) zieht es nicht, sie nehmen nur Schaden. Stufe II „Tochterlöcher“: der Kollaps
## schießt einen Strahl nach oben und reißt w.toechter kleine Löcher am Rand der Druckwelle auf (die selbst keine haben).
## Krone „Schwarzer Stern“ (Grad X): jedes Tochterloch reißt beim Kollaps noch w.enkel Löcher auf. stufe = Grad 1 bis 10:
## Loch, Scheibe, Einfall und Knall wachsen mit (Resonanz.pracht).
## Bild: schwarzesloch.gdshader (gebogenes Licht, Akkretionsscheibe), einfall.gdshader (Staub auf Spiralbahnen), sogrand.gdshader (Boden),
## gezogen.gdshader (Gefangene werden langgezogen). Am Ende fällt alles 0,1 s stumm auf einen Punkt, dann der Knall (implosion).
## bild, einfall und implosion benutzt auch der Tod der Singularität (Resonanztod).

const TAKT := 0.1            ## so oft sucht es neue Opfer
const KERN := 1.6            ## in diesem Abstand (waagrecht) zerreibt der Kern
const KERN_TAKT := 0.3
const HOEHE := 2.5           ## so weit darüber oder darunter fängt es noch (nicht durch die Decke in die andere Etage)
const STOSS := 9.0           ## m/s nach außen beim Kollaps
const SCHWER := 1.5          ## ab dieser Größe (Zombie.groesse) zieht es nicht
const AUF := 0.25            ## Sekunden zum Aufgehen und Zusammenfallen
const STURZ := 0.1           ## Sekunden zwischen Zusammenfallen und Knall
const HORIZONT := 0.088      ## Horizontradius auf Grad I in Metern (der sichtbare Schatten ist 2,6-mal so groß)
const LOCH := preload("res://magie/schwarzesloch.gdshader")
const LOCH_LINSE := preload("res://magie/schwarzesloch_linse.gdshader")
const LOCH_WEITE := 11.0     ## Kugel um das Loch in Horizontradien (WEITE im Shader)
const EINFALL := preload("res://magie/einfall.gdshader")
const RAND := preload("res://magie/sogrand.gdshader")
const GEZOGEN := preload("res://magie/gezogen.gdshader")
const GEZOGEN_META := &"gezogen"   ## am Zombie: Ein Loch zieht ihn schon lang
const BLITZ := preload("res://magie/implosion.gdshader")

static var _kugel: SphereMesh
static var _flaeche: QuadMesh
static var _ring: ArrayMesh
static var _korn_netze := {}

var w: Dictionary = {}       ## Werte aus Resonanz.singularitaet
var grundschaden := 0.0             ## Waffenschaden
var farbe := Color.WHITE
var stufe := 1
var rest := 1.0              ## verbleibende Zeit in Sekunden
var kills := 0
var gefangen: Dictionary = {}   ## instance_id -> WeakRef auf den Zombie
var _alter := 0.0
var _takt := 0.0
var _kern_takt := KERN_TAKT
var _verlaengert := 0.0
var _aus := false
var _sicht: Node3D
var _rand: MeshInstance3D
var _gezogen := {}           ## instance_id -> Stoff der Gefangenen, die gerade langgezogen werden
var _schwerkraft: float = ProjectSettings.get_setting("physics/3d/default_gravity")


static func oeffnen(welt: Node, ort: Vector3, werte: Dictionary, waffen_schaden: float, f: Color) -> Sogloch:
	var loch := Sogloch.new()
	loch.w = werte
	loch.grundschaden = waffen_schaden
	loch.farbe = f
	loch.stufe = int(werte.get("grad", Resonanz.grad_von_form(int(werte.get("stufe", 1)))))
	loch.rest = float(werte.dauer)
	welt.add_child(loch)
	loch.global_position = ort
	loch._aufbauen()
	return loch


func _aufbauen() -> void:
	add_to_group(Wirkung.GRUPPE_DAUER)
	process_priority = 50   # nach den Waffen: sie legen Getroffenen einen Überzug an, der sich nicht mitziehen lässt (_langziehen)
	var p := Resonanz.pracht(stufe)
	var g := 0.8 + 0.2 * p   # das Loch wächst mit dem Grad
	var boden := _boden()
	_sicht = Node3D.new()
	add_child(_sicht)
	_sicht.position.y = 0.12 * p if not ist_tochter() else 0.0   # über den Köpfen, damit die Horde es nicht verdeckt
	_sicht.add_child(bild(HORIZONT * g, farbe, not ist_tochter() and p >= 2.0))
	_sicht.scale = Vector3.ONE * 0.05
	var tief := _sicht.global_position.y - boden
	var staub := einfall(int(30 + 40 * p) if not ist_tochter() else 24, farbe, {"innen": HORIZONT * g * 3.0, "aussen": minf(1.4 + 0.75 * p, float(w.radius) * 0.7),
		"tief": tief / (0.6 if ist_tochter() else 1.0), "dauer": 1.7 - 0.12 * p, "gross": 0.024 + 0.004 * p,
		"drall": 3.4 + 0.7 * p, "kraft": 0.7 + 0.2 * p, "deckung": 0.0})
	staub.position = _sicht.position
	add_child(staub)
	staub.create_tween().tween_property(staub.material_override, "shader_parameter/deckung", 1.0, 0.35).from(0.0)
	if not ist_tochter():
		var licht := OmniLight3D.new()   # die heiße Scheibe wirft einen schwachen Schein auf Köpfe und Boden
		licht.light_color = farbe.lerp(Color(1.0, 0.55, 0.3), 0.45)
		licht.light_energy = 0.35 + 0.25 * p
		licht.omni_range = minf(2.4 + 0.6 * p, 5.0)
		licht.shadow_enabled = false
		if get_parent() is Bunker:
			var ebene := Bunker.ebene_bei(global_position)
			if ebene != 0:
				licht.light_cull_mask = ebene | Beleuchtung.ALLGEMEIN
		_sicht.add_child(licht)
	# am Boden zieht der Staub zur Mitte: zeigt, wie weit es greift, und zieht sich mit der Zeit zusammen
	if _ring == null:
		_ring = _ringflaeche(0.74)
	_rand = MeshInstance3D.new()
	_rand.mesh = _ring
	_rand.material_override = Effektwerk.eigener_stoff(RAND, {"farbe": farbe, "rauschen": Effektwerk.bild("rauschen"), "umfang": TAU * float(w.radius),
		"kraft": 0.6 + 0.12 * p})
	_rand.layers = Effektwerk.EBENE
	_rand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rand.top_level = true
	add_child(_rand)
	_rand.global_position = Vector3(global_position.x, boden + 0.03, global_position.z)
	Effekte.klang_bei(get_parent(), Klang.resonanz_klang("sog"), global_position, -1.0)


## Das schwarze Loch als Netz. horizont: Radius des Ereignishorizonts in Metern, linse: Der Raum dahinter biegt sich mit (liest das Bild,
## nur für das große Loch und solange Effektwerk noch eine Brechung frei hat).
static func bild(horizont: float, f: Color, linse := false) -> MeshInstance3D:
	if _kugel == null:
		_kugel = SphereMesh.new()
		_kugel.radius = 1.03
		_kugel.height = 2.06
		_kugel.radial_segments = 24
		_kugel.rings = 12
	var gebogen := linse and Effektwerk.brechung_frei()
	var m := MeshInstance3D.new()
	m.mesh = _kugel
	m.material_override = Effektwerk.eigener_stoff(LOCH_LINSE if gebogen else LOCH, {"farbe": f, "rauschen": Effektwerk.bild("rauschen"), "zufall": randf(),
		"hell": 1.0})
	m.layers = Effektwerk.EBENE
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	m.sorting_offset = 1.0   # vor dem Staub, der hineinfällt
	m.scale = Vector3.ONE * horizont * LOCH_WEITE
	if gebogen:
		Effektwerk._brechungen.append(m)
	return m


## Körner, die auf Spiralbahnen in den Ursprung des Knotens fallen (einfall.gdshader). w: Werte des Shaders; einmal = 0 setzen und auf 1
## tweenen, damit alle nur einmal fallen.
static func einfall(menge: int, f: Color, werte: Dictionary) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = _koerner(menge)
	var d := {"farbe": f, "formen": Effektwerk.bild("flocken")}
	d.merge(werte, true)
	m.material_override = Effektwerk.eigener_stoff(EINFALL, d)
	var r := float(werte.get("aussen", 3.0)) + 0.3
	m.custom_aabb = AABB(Vector3(-r, -float(werte.get("tief", 1.2)) - 0.2, -r), Vector3(r * 2.0, float(werte.get("tief", 1.2)) + 1.2, r * 2.0))
	m.layers = Effektwerk.EBENE
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return m


static func _koerner(menge: int) -> ArrayMesh:
	if not _korn_netze.has(menge):
		var z := RandomNumberGenerator.new()
		z.seed = 9
		var v := PackedVector3Array()
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		var ix := PackedInt32Array()
		for i in menge:
			var los := Vector2(z.randf(), z.randf())
			for e: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				v.append(Vector3.ZERO)
				uv.append(e)
				uv2.append(los)
			ix.append_array([i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3])
		var daten := []
		daten.resize(Mesh.ARRAY_MAX)
		daten[Mesh.ARRAY_VERTEX] = v
		daten[Mesh.ARRAY_TEX_UV] = uv
		daten[Mesh.ARRAY_TEX_UV2] = uv2
		daten[Mesh.ARRAY_INDEX] = ix
		var netz := ArrayMesh.new()
		netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, daten)
		_korn_netze[menge] = netz
	return _korn_netze[menge]


## Flacher Ring von innen bis 1 (UV.x um den Kreis, UV.y 0 außen … 1 innen), einmal gebaut und über die Skala vergrößert.
static func _ringflaeche(innen: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for i in 65:
		var a := TAU * i / 64.0
		var raus := Vector3(cos(a), 0, sin(a))
		v.append_array([raus, raus * innen])
		n.append_array([Vector3.UP, Vector3.UP])
		uv.append_array([Vector2(i / 64.0, 0.0), Vector2(i / 64.0, 1.0)])
		if i > 0:
			var e := i * 2
			ix.append_array([e - 2, e, e - 1, e - 1, e, e + 1])
	var daten := []
	daten.resize(Mesh.ARRAY_MAX)
	daten[Mesh.ARRAY_VERTEX] = v
	daten[Mesh.ARRAY_NORMAL] = n
	daten[Mesh.ARRAY_TEX_UV] = uv
	daten[Mesh.ARRAY_INDEX] = ix
	var netz := ArrayMesh.new()
	netz.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, daten)
	return netz


## Höhe des Bodens unter dem Loch (Strahl nach unten), sonst 1 m darunter.
func _boden() -> float:
	var raum := get_world_3d().direct_space_state
	var unten := raum.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 3.0, 1))
	return (unten.position as Vector3).y if not unten.is_empty() else global_position.y - 1.0


func _process(delta: float) -> void:
	_alter += delta
	if _aus:
		return   # ab hier führt _zusammenfallen
	var auf := minf(_alter / AUF, 1.0)
	var zu := minf(rest / AUF, 1.0)
	_sicht.scale = Vector3.ONE * maxf(ease(minf(auf, zu), 0.5), 0.01)
	var anteil := clampf(rest / float(w.dauer), 0.0, 1.0)
	_rand.scale = Vector3.ONE * float(w.radius) * lerpf(0.25, 1.0, anteil) * maxf(ease(auf, 0.4), 0.01)
	_langziehen()


## Zieht die Gefangenen, die nah genug sind, sichtbar zum Loch hin lang. Dafür tragen sie einen eigenen Stoff; der Befall als Überzug
## (Befall.an_zombie) bliebe in der alten Form stehen und kommt darum ab.
func _langziehen() -> void:
	var ort := _sicht.global_position
	var zug := minf(_alter / 0.6, 1.0) * (0.7 + 0.13 * Resonanz.pracht(stufe)) * (0.7 if ist_tochter() else 1.0)
	for id: int in gefangen:
		var z := (gefangen[id] as WeakRef).get_ref() as Zombie
		if not is_instance_valid(z) or z.ist_tot():
			continue
		if not _gezogen.has(id):
			if z.global_position.distance_squared_to(global_position) > 9.0 or not is_instance_valid(z._figur) or z.has_meta(GEZOGEN_META):
				continue
			var vorlage := z._figur.koerper.mesh.surface_get_material(0) as ShaderMaterial
			if vorlage == null or z._figur.koerper.material_override != null:
				continue
			var neu := Effektwerk.eigener_stoff(GEZOGEN, Befall.muster("singularitaet", farbe))
			neu.set_shader_parameter("atlas", vorlage.get_shader_parameter("atlas"))
			neu.set_shader_parameter("leucht", vorlage.get_shader_parameter("leucht"))
			neu.set_shader_parameter("abwicklung", Befall.abwicklung(z._figur.koerper) * maxf(z._figur.koerper.global_basis.get_scale().x, 0.01))
			neu.set_shader_parameter("kachel", 1.0 / Befall.KACHEL_HAUT)
			_gezogen[id] = neu
			z.set_meta(GEZOGEN_META, true)
			for n in Resonanztreffer.huellen_netze(z):
				n.material_override = neu
		var stoff: ShaderMaterial = _gezogen[id]
		stoff.set_shader_parameter("sog_ort", ort)
		stoff.set_shader_parameter("zug", zug)
		for n in Resonanztreffer.huellen_netze(z):
			n.material_overlay = null


## Gibt den Gezogenen ihre Haut zurück (Kollaps oder das Loch wird vorzeitig abgeräumt).
func _loslassen() -> void:
	for id: int in _gezogen:
		var z := instance_from_id(id) as Zombie
		if not is_instance_valid(z) or not is_instance_valid(z._figur):
			continue
		z.remove_meta(GEZOGEN_META)
		for n: MeshInstance3D in [z._figur.koerper, z._figur.kopf]:
			if n.material_override == _gezogen[id]:
				n.material_override = null
	_gezogen.clear()


func _exit_tree() -> void:
	_loslassen()


func _physics_process(delta: float) -> void:
	if _aus:
		return
	rest -= delta
	if rest <= 0.0:
		kollaps()
		return
	_takt -= delta
	if _takt <= 0.0:
		_takt = TAKT
		_einfangen()
	_ziehen(delta)
	_kern_takt -= delta
	if _kern_takt <= 0.0:
		_kern_takt = KERN_TAKT
		_zerreiben()


## Wer im Umkreis steht und vom Loch aus zu sehen ist, wird gefangen.
func _einfangen() -> void:
	var radius := float(w.radius)
	var raum := get_world_3d().direct_space_state
	for z in Wirkung.ziele(get_tree()):
		if not (z is Zombie) or gefangen.has(z.get_instance_id()) or (z as Zombie).groesse >= SCHWER:
			continue
		var zombie := z as Zombie
		if zombie.zustand == Zombie.Zustand.AUFTAUCHEN:
			continue
		var weg := global_position - zombie.global_position
		if absf(weg.y) > HOEHE or Vector2(weg.x, weg.z).length() > radius:
			continue
		var brust := zombie.global_position + Vector3(0, 1.0, 0)
		if not raum.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, brust, 1)).is_empty():
			continue
		gefangen[zombie.get_instance_id()] = weakref(zombie)
		Resonanztreffer.aufleuchten(zombie, farbe, 1.0)


## Zieht die Gefangenen über den Boden zur Mitte; dicht am Kern drehen sie sich im Strudel.
func _ziehen(delta: float) -> void:
	var mitte := global_position
	var radius := float(w.radius)
	for id: int in gefangen.keys():
		var z := (gefangen[id] as WeakRef).get_ref() as Zombie
		if not is_instance_valid(z) or z.ist_tot():
			gefangen.erase(id)
			continue
		z.festnieten(TAKT * 2.0)
		var weg := mitte - z.global_position
		weg.y = 0.0
		var d := weg.length()
		if d > 0.45:
			var tempo := float(w.sog) * lerpf(1.0, 0.55, clampf(d / radius, 0.0, 1.0))
			var v := weg / d * minf(tempo, (d - 0.4) / delta)
			z.velocity = Vector3(v.x, -0.5 if z.is_on_floor() else z.velocity.y - _schwerkraft * delta, v.z)
			z.move_and_slide()
		z.rotation.y += delta * lerpf(9.0, 2.0, clampf(d / radius, 0.0, 1.0))


## Im Kern nimmt jedes Ziel Schaden (auch Übungsziele und der Boss); Kills machen das Loch länger.
func _zerreiben() -> void:
	var schaden := grundschaden * float(w.schaden)
	for z in Wirkung.ziele(get_tree()):
		var n := z as Node3D
		var weg := n.global_position - global_position
		if absf(weg.y) > HOEHE or Vector2(weg.x, weg.z).length() > KERN:
			continue
		var richtung := Vector3(-weg.x, 0.0, -weg.z).normalized()
		if Wirkung._schaden(n, schaden, n.global_position + Vector3(0, 1.0, 0), richtung, get_parent(), farbe, "singularitaet", stufe):
			kills += 1
			var mehr := minf(float(w.hunger), float(w.hunger_max) - _verlaengert)
			if mehr > 0.0:
				_verlaengert += mehr
				rest += mehr


## Ende: das Loch fällt in sich zusammen, alles im Umkreis nimmt großen Schaden, Überlebende fliegen nach außen.
func kollaps() -> void:
	if _aus:
		return
	_aus = true
	var welt := get_parent()
	var mitte := global_position
	var weite := float(w.kollaps_radius)
	for z in Wirkung.ziele(get_tree()):
		var n := z as Node3D
		var weg := n.global_position - mitte
		var flach := Vector3(weg.x, 0.0, weg.z)
		if absf(weg.y) > HOEHE or flach.length() > weite:
			continue
		var raus := flach.normalized() if flach.length() > 0.05 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		var menge := grundschaden * float(w.kollaps) * (1.0 if flach.length() < 1.5 else 0.6)
		var tot := Wirkung._schaden(n, menge, n.global_position + Vector3(0, 1.0, 0), raus, welt, farbe, "singularitaet", stufe)
		if not tot and n is Zombie and (n as Zombie).groesse < SCHWER:
			(n as Zombie)._stoss = raus * STOSS
	gefangen.clear()
	_loslassen()
	var boden := _rand.global_position.y
	var auge := _sicht.global_position
	_zusammenfallen(auge)
	Effekte.klang_bei(welt, Klang.resonanz_klang("implosion"), mitte, 0.0, 0.85 if ist_tochter() else 1.0)
	var toechter := int(w.get("toechter", 0))
	var ende := create_tween()
	ende.tween_interval(STURZ)
	ende.tween_callback(_knallen.bind(auge, boden))
	if toechter > 0:
		ende.tween_interval(0.12 - STURZ)
		ende.tween_callback(_toechter.bind(toechter))
		ende.tween_interval(0.28)
	else:
		ende.tween_interval(0.4 - STURZ)
	ende.tween_callback(queue_free)


## Der stumme Augenblick vor dem Knall: Loch, Staub und Licht stürzen in einen Punkt, die Luft wird mit hineingezogen.
func _zusammenfallen(auge: Vector3) -> void:
	var t := create_tween().set_parallel().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	for k in get_children():
		if k is Node3D:
			t.tween_property(k, "scale", Vector3.ONE * 0.01, STURZ)
	if not ist_tochter() and stufe >= Resonanz.AB_ZWEI:
		Effektwerk.druckkugel(get_parent(), auge, Vector2(float(w.kollaps_radius) * 0.55, 0.1), {"farbe": Color.BLACK, "dauer": STURZ + 0.03, "brechung": -0.07,
			"ease": Tween.EASE_IN})


func _knallen(auge: Vector3, boden: float) -> void:
	var welt := get_parent()
	if welt == null or not is_inside_tree():
		return
	if int(w.get("toechter", 0)) > 0:
		_strahl(welt, auge)
	implosion(welt, auge, boden, farbe, stufe, 0.55 if ist_tochter() else 1.0, float(w.kollaps_radius))


## Der Knall, wenn ein Loch in sich zusammengefallen ist: haarfeiner Blitz, Druckkugel, Staub vom Boden, schwarze Glassplitter und violett
## glimmender Staub, der langsam fällt; am Boden bleibt der Wirbel eingebrannt. klein (unter 0,8): Töchter und Tode, nur das Nötigste.
static func implosion(welt: Node, ort: Vector3, boden: float, f: Color, grad: int, groesse: float, weite: float) -> void:
	if not Effektwerk.steht(welt):
		return
	var p := Resonanz.pracht(grad)
	var gross := groesse >= 0.8
	if _flaeche == null:
		_flaeche = QuadMesh.new()
		_flaeche.size = Vector2.ONE * 2.0
	var s := Effektwerk.eigener_stoff(BLITZ, {"farbe": f, "rauschen": Effektwerk.bild("rauschen"), "zufall": randf(), "leben": 1.0, "kraft": 1.0})
	var m := MeshInstance3D.new()
	m.mesh = _flaeche
	m.material_override = s
	m.layers = Effektwerk.EBENE
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	welt.add_child(m)
	m.global_position = ort
	m.scale = Vector3.ONE * (0.55 + 0.35 * p) * groesse
	var t := m.create_tween().set_parallel()
	t.tween_property(m, "scale", m.scale * 1.7, 0.16).set_ease(Tween.EASE_OUT)
	t.tween_property(s, "shader_parameter/leben", 0.0, 0.16).from(1.0)
	t.chain().tween_callback(m.queue_free)
	var fuss := Vector3(ort.x, boden + 0.03, ort.z)
	var glas := Effektwerk.stoff(Effektwerk.KRISTALL, Effektwerk.kristallstoff(f, {"glut": 0.16, "dunkel": 0.02, "dichte": 5.0, "trudeln": 3.0}))
	Effektwerk.scherben(welt, ort, {"stoff": glas, "menge": int((5 + 8 * p) * groesse), "breit": 0.18, "radius": 0.15,
		"tempo": Vector2(1.2, 3.2 + p) * (0.6 + 0.4 * groesse),
		"schwer": 5.0, "bremse": 1.4, "dauer": 1.5, "formen": ["scherbe_%d" % (1 + randi() % 4)]})
	Effektwerk.flocken(welt, ort, {"farbe": Color(0.05, 0.035, 0.08), "rauheit": 0.15, "metall": 0.6, "glut": 1.6, "glutfarbe": f,
		"menge": int((6 + 5 * p) * groesse),
		"radius": 0.3 * groesse, "tempo": Vector2(0.5, 2.2 + 0.4 * p), "schwer": 0.55, "bremse": 2.2, "dauer": 2.6, "breit": 0.03})
	Effektwerk.brandfleck(welt, fuss, Vector3.UP, "brand_sog",
		{"breit": (0.9 + 0.7 * p) * groesse, "kraft": 0.7 + p * 0.25, "kuehlen": 2.4, "bleibt": 7.0 if gross else 3.0})
	if not gross:
		return
	Effektwerk.druckkugel(welt, ort, Vector2(0.2, weite * 0.75), {"farbe": f, "dauer": 0.34, "brechung": 0.05 + 0.01 * p, "kraft": 0.08})
	Effektwerk.rauch(welt, fuss + Vector3(0, 0.1, 0), {"menge": 5 + int(p), "gross": Vector2(0.6, 1.0) * (0.6 + 0.2 * p), "ring": Vector2(0.4, 0.9),
		"tempo": Vector2(1.6, 3.4),
		"richtung": Vector3.UP, "streu": 85.0, "flach": 0.85, "bremse": 2.6, "dauer": 1.6, "schwer": -0.1, "deckung": 0.42, "farbe": Color(0.30, 0.28, 0.27)})
	Effekte.lichtblitz(welt, ort, f.lerp(Color.WHITE, 0.3), 1.5 + p, minf(3.0 + p, 5.0), 0.3)


func ist_tochter() -> bool:
	return bool(w.get("tochter", false))


## Stufe II: Jets aus den Polen, dünn wie ein Draht, die zerfasern.
func _strahl(welt: Node, mitte: Vector3) -> void:
	var laenge := 2.2 + Resonanz.pracht(stufe) * 0.6
	var kipp := Vector3(randf_range(-0.12, 0.12), 1.0, randf_range(-0.12, 0.12))
	Effektwerk.strahlen(welt, [[mitte, mitte + kipp * laenge], [mitte, mitte - kipp * laenge]], [Vector2(1.0, 0.15), Vector2(1.0, 0.15)],
		{"farbe": farbe, "breite": 0.035 + 0.008 * Resonanz.pracht(stufe), "kern": 0.05, "kraft": 3.2, "hof": 0.22,
		"unruhe": 0.9, "korn": 1.6, "lauf": 12.0, "dauer": 0.32})


## Stufe II: kleine Löcher am Rand der Druckwelle (nicht in Wänden), je mit einem Faden vom Kern aus.
func _toechter(anzahl: int) -> void:
	var welt := get_parent()
	if welt == null or not is_inside_tree():
		return
	var raum := get_world_3d().direct_space_state
	var weite := float(w.kollaps_radius) * 0.9
	var start := randf() * TAU
	for i in anzahl:
		var winkel := start + TAU * i / anzahl
		var richtung := Vector3(cos(winkel), 0, sin(winkel))
		var ziel := global_position + richtung * weite
		var wand := raum.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, ziel, 1))
		if not wand.is_empty():
			ziel = (wand.position as Vector3) - richtung * 0.5
		var werte := w.duplicate()
		werte.tochter = true
		werte.toechter = int(w.get("enkel", 0))   # Schwarzer Stern: die Töchter werfen selbst noch Löcher
		werte.enkel = 0
		werte.radius = float(w.radius) * 0.55
		werte.dauer = float(w.get("tochter_dauer", 1.4))
		werte.kollaps = float(w.kollaps) * 0.5
		werte.kollaps_radius = float(w.kollaps_radius) * 0.6
		werte.hunger_max = 0.6
		var kind := Sogloch.oeffnen(welt, ziel, werte, grundschaden, farbe)
		kind.scale = Vector3.ONE * 0.6
		Schussspur.riss(welt, _sicht.global_position, ziel, farbe, 0.05, 0.4)
