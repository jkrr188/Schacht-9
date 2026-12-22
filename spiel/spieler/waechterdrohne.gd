class_name Waechterdrohne
extends Node3D
## Wächterdrohne W-9, der Prototyp aus dem Privatlabor des Direktors: schwebt über der Schulter des Spielers, leuchtet
## voraus und sticht mit einem Lichtbogen auf den nächsten Blockmann in Sicht. Kein Ersatz für die Waffe – sie hält
## einem den Rücken frei. Der Schaden zählt wie ein Treffer des Spielers (Punkte, Kills).

const REICHWEITE := 13.0
const PAUSE := 1.15          ## Sekunden zwischen zwei Lichtbögen
const SCHADEN := 55.0
const SCHADEN_JE_WELLE := 7.0
const VERSATZ := Vector3(0.95, 1.95, -1.2)   ## Platz rechts über dem Kopf, ein Stück voraus (am Bildrand zu sehen)
const FARBE := Color(0.35, 0.9, 1.0)

var spieler: Spieler
var welle := 1               ## setzt der Bunker bei jeder neuen Welle (mehr Schaden gegen zähere Zombies)
var treffer := 0             ## gesetzte Lichtbögen (für Tests und Statistik)

var _uhr := 0.0
var _bis_schuss := 1.5
var _rotoren: Array[Node3D] = []
var _auge: StandardMaterial3D
var _bogen: MeshInstance3D
var _bogen_zeit := 0.0
var _lampe: SpotLight3D


static func schaden_fuer(w: int) -> float:
	return SCHADEN + SCHADEN_JE_WELLE * maxi(w - 1, 0)


func starten(sp: Spieler, ort: Vector3) -> void:
	spieler = sp
	global_position = ort


func _ready() -> void:
	modell(self)
	_auge = Stoffe.leucht(FARBE, 3.0)
	_rotoren.assign(find_children("Rotor*", "Node3D", true, false))
	var auge := _kasten(self, Vector3(0, -0.02, -0.19), Vector3(0.1, 0.07, 0.04), _auge)
	auge.name = "Auge"
	_lampe = SpotLight3D.new()
	_lampe.light_color = Color(0.8, 0.95, 1.0)
	_lampe.light_energy = 2.2
	_lampe.spot_range = 13.0
	_lampe.spot_angle = 30.0
	_lampe.position = Vector3(0, -0.05, -0.2)
	_lampe.rotation_degrees.x = -14.0
	add_child(_lampe)
	_bogen = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.035, 0.035, 1.0)
	box.material = Stoffe.leucht(FARBE, 8.0)
	_bogen.mesh = box
	_bogen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bogen.top_level = true
	_bogen.visible = false
	add_child(_bogen)


## Das Gerät aus Kästen: flacher Rumpf, vier Ausleger mit Rotorscheiben, Antenne. Auch für das Dock im Labor.
static func modell(wurzel: Node3D, ebene := 1) -> void:
	var huelle := Stoffe.metall(Color(0.82, 0.84, 0.86), 0.3, 0.6, false)
	var dunkel := Stoffe.metall(Color(0.07, 0.08, 0.09), 0.4, 0.8, false)
	_kasten(wurzel, Vector3.ZERO, Vector3(0.3, 0.12, 0.36), huelle, ebene)
	_kasten(wurzel, Vector3(0, 0.07, 0.02), Vector3(0.2, 0.05, 0.22), dunkel, ebene)
	_kasten(wurzel, Vector3(0, -0.08, -0.06), Vector3(0.16, 0.06, 0.2), dunkel, ebene)
	_kasten(wurzel, Vector3(0.09, 0.16, 0.12), Vector3(0.015, 0.16, 0.015), dunkel, ebene)
	_kasten(wurzel, Vector3(0, 0.02, 0.185), Vector3(0.2, 0.03, 0.02), Stoffe.leucht(FARBE, 1.5), ebene)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_kasten(wurzel, Vector3(x * 0.22, 0.01, z * 0.24), Vector3(0.2, 0.03, 0.04), dunkel, ebene).rotation.y = -x * z * 0.7
			var rotor := Node3D.new()
			rotor.name = "Rotor%d%d" % [int(x) + 1, int(z) + 1]
			rotor.position = Vector3(x * 0.3, 0.05, z * 0.32)
			wurzel.add_child(rotor)
			_kasten(rotor, Vector3.ZERO, Vector3(0.3, 0.008, 0.035), dunkel, ebene)
			_kasten(rotor, Vector3.ZERO, Vector3(0.035, 0.008, 0.3), dunkel, ebene)
			_kasten(wurzel, Vector3(x * 0.3, 0.02, z * 0.32), Vector3(0.05, 0.06, 0.05), huelle, ebene)


func _process(delta: float) -> void:
	_uhr += delta
	for r in _rotoren:
		r.rotation.y += delta * 55.0
	if _bogen_zeit > 0.0:
		_bogen_zeit -= delta
		_bogen.visible = _bogen_zeit > 0.0
	if spieler == null or not is_instance_valid(spieler) or spieler.tot:
		return
	# hinter dem Blick her schweben, weich nachziehen, leicht wippen
	var gier := deg_to_rad(spieler._blick.x)   # der Körper dreht sich nicht mit, nur der Blick
	var ziel := spieler.global_position + Basis(Vector3.UP, gier) * VERSATZ + Vector3(0, sin(_uhr * 2.3) * 0.06, 0)
	if global_position.distance_to(ziel) > 12.0:
		global_position = ziel   # Förderkorb, Sturz: nicht hinterherhängen
	global_position = global_position.lerp(ziel, 1.0 - exp(-delta * 5.0))
	rotation.y = lerp_angle(rotation.y, gier, 1.0 - exp(-delta * 6.0))
	_bis_schuss -= delta
	if _bis_schuss <= 0.0:
		_bis_schuss = PAUSE if stechen() else 0.25


## Sucht den nächsten Blockmann in Reichweite mit freier Sicht und trifft ihn. Gibt zurück, ob es einen gab.
func stechen() -> bool:
	var beste: Zombie = null
	var naechst := REICHWEITE
	var raum := get_world_3d().direct_space_state
	for k in get_tree().get_nodes_in_group(Resonanz.GRUPPE_ZIELE):
		var z := k as Zombie
		if z == null or z.ist_tot() or z.zustand == Zombie.Zustand.AUFTAUCHEN:
			continue
		var punkt := z.global_position + Vector3(0, 1.2, 0)
		var d := global_position.distance_to(punkt)
		if d >= naechst:
			continue
		var frage := PhysicsRayQueryParameters3D.create(global_position, punkt, 1)
		if not raum.intersect_ray(frage).is_empty():
			continue   # Wand dazwischen
		naechst = d
		beste = z
	if beste == null:
		return false
	var ziel := beste.global_position + Vector3(0, 1.2, 0)
	var richtung := (ziel - global_position).normalized()
	_bogen.global_transform = Transform3D(Basis.looking_at(richtung, Vector3.UP if absf(richtung.y) < 0.95 else Vector3.RIGHT),
		(global_position + ziel) / 2.0)
	_bogen.scale = Vector3(1, 1, global_position.distance_to(ziel))
	_bogen.visible = true
	_bogen_zeit = 0.09
	var welt := get_tree().current_scene
	Effekte.lichtblitz(welt, ziel, FARBE, 2.5, 4.0, 0.18)
	Effekte.funken(welt, ziel, -richtung, 8)
	Effekte.klang_bei(welt, Klang.resonanz_klang("blitz"), global_position, -9.0, 1.5)
	beste.treffer(schaden_fuer(welle), &"koerper", ziel, richtung)
	treffer += 1
	return true


static func _kasten(eltern: Node3D, ort: Vector3, masse: Vector3, stoff: Material, ebene := 1) -> MeshInstance3D:
	var netz := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = masse
	box.material = stoff
	netz.mesh = box
	netz.position = ort
	netz.layers = ebene
	netz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	eltern.add_child(netz)
	return netz
