class_name Riesenauge
extends Node3D
## Riesiges Auge am Fenster der Riesenstube (riesenstube.gd): folgt dem Spieler mit kleinen Rucken, blinzelt ab und zu,
## wird größer, wenn man näher kommt. Der Knoten steht in der Mitte des Augapfels, Blick nach +z. Augapfel, Lider und
## Gesicht kommen aus blender/bunker/raumtausch.py. Rechnet nur, solange der Raum zu sehen ist.

const SEITE := 27.0            ## Grad: weiter dreht es sich nicht zur Seite …
const HOCH := 13.0             ## … nach oben …
const RUNTER := 21.0           ## … und nach unten
const TEMPO := 5.0             ## so schnell zieht es nach
const LID_ZU := 53.0           ## Grad, um die das Oberlid beim Blinzeln fällt
const LID_UNTEN := 9.0
const BLINZELN := Vector2(2.6, 7.5)   ## s zwischen zwei Lidschlägen
const BLINZEL_DAUER := 0.34
const AUFSCHLAGEN := 1.3       ## s, die es geschlossen bleibt, wenn der Raum sichtbar wird; dann schlägt es die Lider auf

var ziel: Node3D               ## wen es ansieht; ohne Angabe den Spieler (bunker.spieler)
var bunker: Bunker

var _apfel: MeshInstance3D
var _oben: MeshInstance3D
var _unten: MeshInstance3D
var _stoff: ShaderMaterial
var _blick := Vector2.ZERO     ## Grad (gier, nick), geglättet
var _ruck := Vector2.ZERO
var _ruck_in := 0.5
var _lid_in := 3.0             ## s bis zum nächsten Lidschlag
var _lid_zeit := -1.0          ## läuft gerade (0 bis BLINZEL_DAUER), sonst -1
var _doppelt := false
var _wach := 0.0               ## s seit dem Sichtbarwerden (ab AUFSCHLAGEN gehen die Lider auf)
var _pupille := 0.42
var _zeit := 0.0
var _zufall := RandomNumberGenerator.new()


## Baut Augapfel, Lider und Gesicht. haut = Stoff der Haut, ebene = Render-Ebene des Raums.
func bauen(b: Bunker, haut: Material, ebene: int) -> Riesenauge:
	bunker = b
	_stoff = ShaderMaterial.new()
	_stoff.shader = preload("res://maps/bunker/kolonie/riesenauge.gdshader")
	_stoff.set_shader_parameter("form", load("res://assets/kolonie/fleisch_form.png"))
	_apfel = Requisit.teil("riesenauge", {"auge": _stoff}, ebene)
	_oben = Requisit.teil("riesenlid", {"haut": haut}, ebene)
	_unten = Requisit.teil("riesenlid_unten", {"haut": haut}, ebene)
	var gesicht := Requisit.teil("riesengesicht", {"haut": haut}, ebene)
	for t: MeshInstance3D in [_apfel, _oben, _unten, gesicht]:
		t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(t)
	_stellen(0.0)
	return self


func _notification(was: int) -> void:
	if was == NOTIFICATION_VISIBILITY_CHANGED and _oben and is_visible_in_tree():
		aufschlagen()


## Lider zu und nach kurzer Zeit langsam auf. Läuft von selbst, wenn der Raum sichtbar wird; wer die Tür später öffnet,
## ruft es dann noch einmal.
func aufschlagen() -> void:
	_wach = 0.0
	_lid_zeit = -1.0
	_lid_in = AUFSCHLAGEN + 3.0
	_stellen(1.0)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_wach += delta
	_zeit += delta
	var wen: Node3D = ziel if is_instance_valid(ziel) else (bunker.spieler if bunker else null)
	var wohin := Vector2.ZERO
	var weite := 14.0
	if is_instance_valid(wen):
		var kopf := wen.global_position + Vector3(0, 1.5 if wen is Spieler else 0.0, 0)
		var d := to_local(kopf)
		weite = d.length()
		wohin = Vector2(rad_to_deg(atan2(d.x, maxf(d.z, 0.2))), rad_to_deg(atan2(-d.y, Vector2(d.x, maxf(d.z, 0.2)).length())))
	# kleine Rucke, wie ein echtes Auge sie macht
	_ruck_in -= delta
	if _ruck_in <= 0.0:
		_ruck_in = _zufall.randf_range(0.35, 1.6)
		_ruck = Vector2(_zufall.randf_range(-1.6, 1.6), _zufall.randf_range(-1.0, 1.0))
	wohin = Vector2(clampf(wohin.x + _ruck.x, -SEITE, SEITE), clampf(wohin.y + _ruck.y, -HOCH, RUNTER))
	_blick = _blick.lerp(wohin, 1.0 - exp(-TEMPO * delta))
	# Pupille: weit, wenn jemand nah am Fenster steht
	_pupille = move_toward(_pupille, clampf(remap(weite, 4.0, 18.0, 0.62, 0.34), 0.34, 0.62), delta * 0.25)
	# Lidschlag
	_lid_in -= delta
	if _lid_in <= 0.0 and _lid_zeit < 0.0:
		_lid_zeit = 0.0
		_doppelt = _zufall.randf() < 0.25
		_lid_in = _zufall.randf_range(BLINZELN.x, BLINZELN.y)
	var zu := 0.0
	if _lid_zeit >= 0.0:
		_lid_zeit += delta
		zu = lidschlag(_lid_zeit / BLINZEL_DAUER)
		if _lid_zeit >= BLINZEL_DAUER:
			_lid_zeit = -1.0
			if _doppelt:
				_doppelt = false
				_lid_in = 0.08
	_stellen(maxf(zu, 1.0 - smoothstep(AUFSCHLAGEN, AUFSCHLAGEN + 0.7, _wach)))


## Wie weit das Lid zu ist (0 bis 1) im Verlauf eines Lidschlags (t von 0 bis 1): schnell zu, langsamer auf.
static func lidschlag(t: float) -> float:
	if t <= 0.0 or t >= 1.0:
		return 0.0
	return smoothstep(0.0, 0.32, t) if t < 0.38 else 1.0 - smoothstep(0.42, 1.0, t)


## Sofort blinzeln (für Schreckmomente von außen).
func blinzeln() -> void:
	_lid_in = 0.0


func _stellen(zu: float) -> void:
	_apfel.rotation = Vector3(deg_to_rad(_blick.y), deg_to_rad(_blick.x), 0)
	_apfel.position.z = -0.02 - 0.035 * zu      # beim Schließen weicht es zurück, sonst drückt die Hornhaut durchs Lid
	# das Oberlid geht mit dem Blick, zittert leicht, das Unterlid hebt sich beim Zusammenkneifen
	var offen := _blick.y * 0.55 + 0.6 * sin(_zeit * 0.9)
	_oben.rotation.x = deg_to_rad(clampf(lerpf(offen, LID_ZU, zu), -6.0, LID_ZU))
	_unten.rotation.x = deg_to_rad(lerpf(_blick.y * 0.25, -LID_UNTEN, zu))
	_stoff.set_shader_parameter("pupille", _pupille)
