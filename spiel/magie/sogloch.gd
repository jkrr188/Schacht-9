class_name Sogloch
extends Node3D
## Singularität „Ereignishorizont“ (Wirkung.singularitaet): ein schwarzes Loch, das alle Zombies im Umkreis einfängt.
## Gefangene sind festgenietet (laufen und schlagen nicht selbst) und werden über den Boden zum Kern gezogen
## (move_and_slide, so stoßen sie aneinander und ballen sich zu einem Klumpen). Im Kern zerreibt es sie; jeder Kill
## darin verlängert das Loch. Am Ende kollabiert es: großer Schaden im Umkreis und eine Druckwelle, die Überlebende
## wegschleudert. Schwere Gegner (Boss) zieht es nicht, sie nehmen nur Schaden. Stufe II „Tochterlöcher“: der Kollaps
## schießt einen Strahl nach oben und reißt w.toechter kleine Löcher am Rand der Druckwelle auf (die selbst keine haben).
## Alles leuchtet ohne Schatten und ohne Lampe (Bildrate).

const TAKT := 0.1            ## so oft sucht es neue Opfer
const KERN := 1.6            ## in diesem Abstand (waagrecht) zerreibt der Kern
const KERN_TAKT := 0.3
const HOEHE := 2.5           ## so weit darüber oder darunter fängt es noch (nicht durch die Decke in die andere Etage)
const STOSS := 9.0           ## m/s nach außen beim Kollaps
const SCHWER := 1.5          ## ab dieser Größe (Zombie.groesse) zieht es nicht
const AUF := 0.25            ## Sekunden zum Aufgehen und Zusammenfallen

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
var _schwerkraft: float = ProjectSettings.get_setting("physics/3d/default_gravity")


static func oeffnen(welt: Node, ort: Vector3, werte: Dictionary, waffen_schaden: float, f: Color) -> Sogloch:
	var loch := Sogloch.new()
	loch.w = werte
	loch.grundschaden = waffen_schaden
	loch.farbe = f
	loch.stufe = int(werte.get("stufe", 1))
	loch.rest = float(werte.dauer)
	welt.add_child(loch)
	loch.global_position = ort
	loch._aufbauen()
	return loch


func _aufbauen() -> void:
	add_to_group(Wirkung.GRUPPE_DAUER)
	_sicht = Node3D.new()
	add_child(_sicht)
	_sicht.add_child(Wirkung._kugel(0.3, Color.BLACK, false))
	var ring := _torus(0.42, 0.58, Wirkung._leucht(farbe, 0.9))
	_sicht.add_child(ring)
	var innen := _torus(0.34, 0.39, Wirkung._leucht(farbe.lightened(0.4), 0.9))
	innen.rotation.x = PI * 0.34
	_sicht.add_child(innen)
	_sicht.scale = Vector3.ONE * 0.05
	var dreh := ring.create_tween().set_loops()
	dreh.tween_property(ring, "rotation", Vector3(0.6, TAU, 0.3), 0.6).from(Vector3(0.6, 0, 0.3))
	# flacher Ring am Boden zeigt, wie weit es greift, und zieht sich mit der Zeit zusammen
	_rand = _torus(float(w.radius) - 0.09, float(w.radius), Wirkung._leucht(farbe, 0.55))
	_rand.top_level = true
	add_child(_rand)
	_rand.global_position = global_position - Vector3(0, global_position.y - _boden(), 0) + Vector3(0, 0.05, 0)
	Effekte.klang_bei(get_parent(), Klang.resonanz_klang("sog"), global_position, -1.0)


func _torus(innen: float, aussen: float, stoff: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = innen
	t.outer_radius = aussen
	t.rings = 28
	t.ring_segments = 6
	t.material = stoff
	m.mesh = t
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## Höhe des Bodens unter dem Loch (Strahl nach unten), sonst 1 m darunter.
func _boden() -> float:
	var raum := get_world_3d().direct_space_state
	var unten := raum.intersect_ray(PhysicsRayQueryParameters3D.create(global_position, global_position + Vector3.DOWN * 3.0, 1))
	return (unten.position as Vector3).y if not unten.is_empty() else global_position.y - 1.0


func _process(delta: float) -> void:
	_alter += delta
	var auf := minf(_alter / AUF, 1.0)
	var zu := minf(rest / AUF, 1.0) if not _aus else 0.0
	_sicht.scale = Vector3.ONE * maxf(ease(minf(auf, zu), 0.5), 0.01)
	var anteil := clampf(rest / float(w.dauer), 0.0, 1.0)
	_rand.scale = Vector3.ONE * lerpf(0.25, 1.0, anteil)
	_rand.rotation.y -= delta * 2.0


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
	# Lichtblitz, Druckring am Boden und Funken
	var blitz := Wirkung._kugel(0.5, farbe.lightened(0.5), true)
	blitz.top_level = true
	add_child(blitz)
	blitz.global_position = mitte
	var t := blitz.create_tween().set_parallel()
	t.tween_property(blitz, "scale", Vector3.ONE * (1.0 + stufe * 0.6), 0.18).from(Vector3.ONE * 0.2)
	t.tween_property(blitz.mesh.material, "albedo_color:a", 0.0, 0.25)
	var boden := Vector3(mitte.x, _rand.global_position.y + 0.05, mitte.z)
	Schussspur.ring(welt, boden, Vector3.UP, 0.4, farbe, 1.0, weite / 0.4, 0.35)
	Wirkung._funken(welt, mitte, farbe, 14 + stufe * 6)
	Effekte.klang_bei(welt, Klang.resonanz_klang("implosion"), mitte, 0.0, 0.85 if ist_tochter() else 1.0)
	var toechter := 0 if ist_tochter() else int(w.get("toechter", 0))
	var ende := create_tween()
	if toechter > 0:
		_strahl(welt, mitte)
		ende.tween_interval(0.12)
		ende.tween_callback(_toechter.bind(toechter))
		ende.tween_interval(0.28)
	else:
		ende.tween_interval(0.4)
	ende.tween_callback(queue_free)


func ist_tochter() -> bool:
	return bool(w.get("tochter", false))


## Stufe II: heller Strahl nach oben und unten, der in sich zusammenfällt.
func _strahl(welt: Node, mitte: Vector3) -> void:
	var stoff := Wirkung._leucht(farbe.lightened(0.45), 0.95)
	var laenge := 4.0
	var strahl := Wirkung._faden(mitte + Vector3.DOWN * 0.4, mitte + Vector3.UP * (laenge - 0.4), 0.08, stoff)
	welt.add_child(strahl)
	var t := strahl.create_tween().set_parallel()
	t.tween_property(strahl, "scale", Vector3(0.05, laenge, 0.05), 0.4).set_ease(Tween.EASE_IN)
	t.tween_property(stoff, "albedo_color:a", 0.0, 0.4).set_ease(Tween.EASE_IN)
	t.chain().tween_callback(strahl.queue_free)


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
		werte.toechter = 0
		werte.radius = float(w.radius) * 0.55
		werte.dauer = float(w.get("tochter_dauer", 1.4))
		werte.kollaps = float(w.kollaps) * 0.5
		werte.kollaps_radius = float(w.kollaps_radius) * 0.6
		werte.hunger_max = 0.6
		var kind := Sogloch.oeffnen(welt, ziel, werte, grundschaden, farbe)
		kind.scale = Vector3.ONE * 0.6
		var stoff := Wirkung._leucht(farbe.lightened(0.3), 0.9)
		var spur := Wirkung._faden(global_position, ziel, 0.02, stoff)
		welt.add_child(spur)
		var t := spur.create_tween()
		t.tween_property(stoff, "albedo_color:a", 0.0, 0.3)
		t.tween_callback(spur.queue_free)
