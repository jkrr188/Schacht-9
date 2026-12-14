class_name Drohnendock
extends Node3D
## Drohnen-Dock im Anzugraum: An der Wand sitzt die Schulterdrohne im Dockring und lädt. Kommt jemand näher als WACH,
## laufen ihre Rotoren an, sie hebt ein Stück ab, schwebt und folgt ihm mit dem Auge; geht er, setzt sie wieder auf.
## Für Mark III (Paket „Anzug Mark II–V“): drohne ist der Knoten der Drohne, kauf ein abgeschalteter Kaufpunkt am
## Dock (aktiv = false), abgeben() nimmt die Drohne aus dem Dock (sie sitzt dann auf der Schulter), zurueck() setzt
## sie wieder ein. Modelle: blender/bunker/anzugraum.py (anzug_drohnendock, anzug_drohne, anzug_drohne_rotor).
## Lokales +z zeigt in den Raum.

const SITZ := Vector3(0, 1.62, 0.62)       ## Mitte der Drohne im Dockring
const WACH := 5.5                          ## Meter: so nah muss man kommen
const HUB := 0.34                          ## so hoch schwebt sie über dem Ring
const ROTOR_X := 0.23
const AUGE_RUHE := Color(1.0, 0.3, 0.12)
const AUGE_WACH := Color(0.4, 0.95, 1.0)

var drohne: Node3D
var kauf: Kaufpunkt
var wach := false
var abgegeben := false
var _rotoren: Array[Node3D] = []
var _auge: StandardMaterial3D
var _ring: StandardMaterial3D
var _welt: Node
var _hub := 0.0
var _drehzahl := 0.0
var _zeit := 0.0


## wand = Punkt auf der Wandlinie am Boden, normale zeigt in den Raum.
func aufstellen(bau: Bau, welt: Node, wand: Vector3, normale: Vector3, ebene: int) -> void:
	_welt = welt
	var dreh := atan2(normale.x, normale.z)
	position = wand
	rotation.y = dreh
	_auge = Stoffe.leucht(AUGE_RUHE, 1.2)
	_ring = Stoffe.leucht(Color(0.3, 0.9, 1.0), 1.4)
	var dock := Requisit.teil("anzug_drohnendock", {"leucht-dock": _ring}, ebene)
	if dock:
		add_child(dock)
	var b := Basis(Vector3.UP, dreh)
	bau.kollision(Transform3D(b, wand + b * Vector3(0, 0.45, 0.2)), Vector3(2.96, 0.9, 0.44))
	bau.kollision(Transform3D(b, wand + b * Vector3(0, 1.6, 0.4)), Vector3(0.7, 0.4, 0.8))
	drohne = Node3D.new()
	drohne.position = SITZ
	add_child(drohne)
	var rumpf := Requisit.teil("anzug_drohne", {"leucht-auge": _auge}, ebene)
	if rumpf:
		rumpf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drohne.add_child(rumpf)
	for s in [-1.0, 1.0]:
		var rotor := Requisit.teil("anzug_drohne_rotor", {}, ebene)
		if rotor == null:
			continue
		rotor.position = Vector3(s * ROTOR_X, 0, 0)
		rotor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		drohne.add_child(rotor)
		_rotoren.append(rotor)
	kauf = Kaufpunkt.new().einrichten("", 0, null, 2.4)
	kauf.position = SITZ
	kauf.aktiv = false
	add_child(kauf)


## Die Drohne verlässt das Dock (sitzt ab jetzt beim Spieler), der Ring wird dunkel.
func abgeben() -> void:
	abgegeben = true
	drohne.visible = false
	_ring.emission_energy_multiplier = 0.2


func zurueck() -> void:
	abgegeben = false
	drohne.visible = true
	_ring.emission_energy_multiplier = 1.4


func _process(delta: float) -> void:
	if abgegeben:
		return
	var kamera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var blick := Vector3.ZERO
	var nah := false
	if kamera:
		blick = to_local(kamera.global_position) - SITZ
		nah = blick.length() < WACH
	if nah != wach:
		wach = nah
		if wach:
			Effekte.klang_bei(_welt, Anzugklang.klang("drohne"), drohne.global_position, -9.0)
		_auge.albedo_color = AUGE_WACH if wach else AUGE_RUHE
		_auge.emission = _auge.albedo_color
		_auge.emission_energy_multiplier = 2.8 if wach else 1.2
	_zeit += delta
	_hub = move_toward(_hub, 1.0 if wach else 0.0, delta * (0.9 if wach else 0.6))
	_drehzahl = move_toward(_drehzahl, 1.0 if wach or _hub > 0.02 else 0.0, delta * 1.6)
	var schweben := smoothstep(0.0, 1.0, _hub)
	drohne.position = SITZ + Vector3(sin(_zeit * 0.9) * 0.03, HUB + sin(_zeit * 2.1) * 0.035, cos(_zeit * 1.3) * 0.02) * schweben
	var gier := atan2(blick.x, blick.z) if wach else 0.0
	drohne.rotation.y = lerp_angle(drohne.rotation.y, clampf(gier, -1.3, 1.3), 1.0 - exp(-delta * 4.0))
	drohne.rotation.x = lerp_angle(drohne.rotation.x, clampf(-atan2(blick.y, Vector2(blick.x, blick.z).length()), -0.5, 0.5) if wach else 0.0,
		1.0 - exp(-delta * 4.0))
	drohne.rotation.z = sin(_zeit * 1.7) * 0.05 * schweben
	for i in _rotoren.size():
		_rotoren[i].rotation.y += delta * 55.0 * _drehzahl * (1.0 if i == 0 else -1.0)
