class_name Prallschild
extends Node3D
## Prallschild im Bild: Eine Hülle aus Waben liegt um den Kopf (Anzug.schild). In Ruhe sieht man sie nur am Bildrand,
## fein und langsam schimmernd; die Waben bleiben in der Welt stehen, wenn man sich umsieht. Fängt der Schild einen
## Schlag ab, glüht der Einschlag in Richtung des Schlagenden auf und ein Ring läuft über den Schirm. Mit jeder
## verbrauchten Ladung brechen mehr Waben (sie glühen an den Kanten und zucken). Mit der letzten zerbricht er: ein
## Blitz, Scherben fliegen vom Gesicht weg, es klirrt. Nach dem Laden an der Anzugstation wächst er von unten herauf.
## Ohne Licht und Schatten (unbeleuchtet, durchscheinend): kostet keine Schattenkarte. Den Stoff nutzt auch die Anzugstation
## für die Blase um ihren Anzug (stoff mit innen = false).

const RADIUS := 0.3
const AUFBAU := 0.9            ## Sekunden, bis der Schirm nach dem Laden steht
const RUHE := 0.6              ## so hell steht er in Ruhe
const SCHERBEN := 18
const SCHERBEN_LEBEN := 0.8

var spieler: Spieler
var anzug: Anzug
var huelle: MeshInstance3D
var stoff: ShaderMaterial
var bricht := -1.0             ## Zeit seit dem Zerbrechen (< 0: heil oder schon vorbei)
var _treffer := 9.0            ## Zeit seit dem letzten abgefangenen Schlag
var _aufbau := 1.0
var _puls := 0.0               ## kurzes Aufleuchten des ganzen Rands bei einem Treffer
var _scherben: Array = []      ## je [Netz, Tempo, Drehung, Alter]
var _laut: AudioStreamPlayer

static var _shader := {}
static var _scherben_stoff: StandardMaterial3D
static var _scherben_netz: PrismMesh

const SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled, __MODUS__;

uniform vec3 farbe : source_color = vec3(0.35, 0.85, 1.0);
uniform float staerke = 1.0;
uniform float risse = 0.0;
uniform vec3 treffer_richtung = vec3(0.0, 0.0, -1.0);
uniform float treffer_alter = 9.0;
uniform float aufbau = 1.0;
uniform float blitz = 0.0;

varying vec3 richt;

void vertex() {
	richt = VERTEX;
}

float zufall(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec3 d = normalize(richt);
	float gier = atan(d.x, d.z);
	// Waben auf der Kugel: __WABEN__ rundum (ganze Zahl: passt über die Naht), Abstand zur nächsten Kante
	vec2 uv = vec2(gier / 6.2831853 * __WABEN__.0, asin(clamp(d.y, -1.0, 1.0)) / 3.1415927 * __WABEN__.0 * 0.5);
	vec2 r = vec2(1.0, 1.7320508);
	vec2 h = r * 0.5;
	vec2 a = mod(uv, r) - h;
	vec2 b = mod(uv - h, r) - h;
	vec2 g = dot(a, a) < dot(b, b) ? a : b;
	vec2 zelle = floor((uv - g) / h + 0.5);   // gerundet: an den Kanten springt der Zufall sonst hin und her
	vec2 q = abs(g);
	float kante = 0.5 - max(dot(q, vec2(0.5, 0.8660254)), q.x);
	float linie = 1.0 - smoothstep(0.0, 0.045 + fwidth(kante), kante);
	float rand = __RAND__;
	float welle = 0.5 + 0.5 * sin(d.y * 7.0 + gier * 2.0 - TIME * 1.6);
	float licht = rand * (0.03 + 0.16 * linie * (0.35 + 0.65 * welle));
	// Treffer: der Einschlag glüht, ein Ring läuft über den Schirm
	float winkel = acos(clamp(dot(d, normalize(treffer_richtung)), -1.0, 1.0));
	float ring = exp(-pow((winkel - treffer_alter * 3.5) * 5.0, 2.0)) * exp(-treffer_alter * 2.5);
	float fleck = exp(-winkel * 3.5) * exp(-treffer_alter * 5.0);
	licht += (ring * (0.25 + 1.1 * linie) + fleck * (0.35 + linie)) * (0.4 + 0.6 * rand);
	// Risse: gebrochene Waben glühen an den Kanten heller und zucken
	float kaputt = step(zufall(zelle), risse * 0.6);
	float zucken = 0.6 + 0.4 * sin(TIME * 23.0 + zufall(zelle + 3.1) * 40.0);
	licht += kaputt * linie * rand * 0.9 * zucken;
	licht += blitz * (0.25 + linie) * (0.12 + 0.88 * rand);
	// Aufbau nach dem Laden: wächst von unten nach oben, die Front leuchtet
	float front = mix(-1.15, 1.15, aufbau);
	float sicht = 1.0 - smoothstep(front - 0.02, front + 0.02, d.y);
	float saum = exp(-abs(d.y - front) * 16.0) * (1.0 - step(0.999, aufbau)) * (0.4 + linie) * (0.3 + 0.7 * rand);
	vec3 farbton = mix(farbe, vec3(1.0, 0.6, 0.35), kaputt * 0.45);
	float wert = licht * sicht * staerke + saum;
	// gemischt statt addiert: färbt auch vor hellem Grund, darüber leuchtet es (Glühen im Spiel)
	ALBEDO = farbton * (1.2 + wert * 1.5);
	ALPHA = clamp(wert * 1.3, 0.0, 0.75);
}
"""


## Stoff des Schirms. innen: um die Kamera (Rand des Bildes, über allem); sonst eine Blase, die man von außen sieht.
## Jeder Aufruf gibt einen eigenen Stoff (eigene Werte), der Shader ist geteilt.
static func stoff_neu(innen: bool) -> ShaderMaterial:
	if not _shader.has(innen):
		var s := Shader.new()
		var modus := "cull_front, depth_test_disabled" if innen else "cull_disabled"
		var rand := "smoothstep(0.3, 0.95, length((SCREEN_UV - 0.5) * vec2(VIEWPORT_SIZE.x / VIEWPORT_SIZE.y, 1.0)))" if innen \
			else "pow(1.0 - abs(dot(NORMAL, VIEW)), 2.0) * 0.85 + 0.15"
		s.code = SHADER.replace("__MODUS__", modus).replace("__RAND__", rand).replace("__WABEN__", "56" if innen else "24")
		_shader[innen] = s
	var m := ShaderMaterial.new()
	m.shader = _shader[innen]
	m.set_shader_parameter("farbe", Anzug.SCHILD_FARBE)
	return m


func einrichten(sp: Spieler) -> Prallschild:
	spieler = sp
	anzug = sp.anzug
	return self


func _ready() -> void:
	top_level = true
	huelle = MeshInstance3D.new()
	var kugel := SphereMesh.new()
	kugel.radius = RADIUS
	kugel.height = RADIUS * 2.0
	kugel.radial_segments = 32
	kugel.rings = 16
	huelle.mesh = kugel
	stoff = stoff_neu(true)
	huelle.material_override = stoff
	huelle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	huelle.layers = Waffe.EBENE_WAFFE
	huelle.visible = false
	add_child(huelle)
	_laut = AudioStreamPlayer.new()
	_laut.max_polyphony = 2
	add_child(_laut)
	anzug.schild_getroffen.connect(_getroffen)
	anzug.schild_zerbrochen.connect(_zerbrochen)
	_folgen()


## Frisch geladen: wächst von unten herauf und summt hoch.
func laden() -> void:
	_aufbau = 0.0
	_treffer = 9.0
	bricht = -1.0
	set_process(true)
	if _laut:
		_spiele(Kleinklang.schild_laden(), -9.0)


## Sieht man den Schirm gerade (geladen oder im Zerbrechen)?
func sichtbar() -> bool:
	return huelle != null and huelle.visible


func _process(delta: float) -> void:
	if not is_instance_valid(spieler):
		return
	_folgen()
	_treffer += delta
	_aufbau = minf(_aufbau + delta / AUFBAU, 1.0)
	if bricht >= 0.0:
		bricht += delta
		if bricht > 0.45:
			bricht = -1.0
	var zeigen := anzug.schild > 0 or bricht >= 0.0
	huelle.visible = zeigen
	if zeigen:
		var risse := 1.0 if bricht >= 0.0 else 1.0 - float(anzug.schild) / Anzug.SCHILD_LADUNGEN
		var hell := RUHE
		if anzug.schild == 1 and bricht < 0.0:
			hell *= 0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.011)   # die letzte Ladung flackert
		if bricht >= 0.0:
			hell *= 1.0 - bricht / 0.45
		stoff.set_shader_parameter("staerke", hell)
		stoff.set_shader_parameter("risse", risse)
		stoff.set_shader_parameter("treffer_alter", _treffer)
		stoff.set_shader_parameter("aufbau", _aufbau)
		_puls = maxf(_puls - delta * 3.0, 0.0)
		stoff.set_shader_parameter("blitz", maxf(1.0 - bricht * 4.0, 0.0) * 2.0 if bricht >= 0.0 else _puls * 0.45)
	_scherben_bewegen(delta)
	if not zeigen and _scherben.is_empty():
		set_process(false)


func _folgen() -> void:
	var kamera := spieler.kamera
	if kamera and kamera.is_inside_tree():
		global_transform = Transform3D(Basis.IDENTITY, kamera.global_position)


func _richtung(von: Vector3) -> Vector3:
	var d := von + Vector3(0, 1.2, 0) - global_position
	return d.normalized() if d.length() > 0.01 else -spieler.kamera.global_basis.z


func _getroffen(_rest: int, von: Vector3) -> void:
	_treffer = 0.0
	_puls = 1.0
	stoff.set_shader_parameter("treffer_richtung", _richtung(von))
	set_process(true)
	_spiele(Kleinklang.schild_treffer(), -4.0, randf_range(0.95, 1.06))


func _zerbrochen(von: Vector3) -> void:
	_treffer = 0.0
	bricht = 0.0
	stoff.set_shader_parameter("treffer_richtung", _richtung(von))
	set_process(true)
	_spiele(Kleinklang.schild_bruch(), -2.0)
	_splittern()
	Steuerung.melden("Prallschild zerbrochen")


## Scherben fliegen vom Gesicht weg, vor allem nach vorn, und fallen.
func _splittern() -> void:
	if _scherben_netz == null:
		_scherben_netz = PrismMesh.new()
		_scherben_netz.size = Vector3(0.05, 0.06, 0.004)
		_scherben_stoff = StandardMaterial3D.new()
		_scherben_stoff.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_scherben_stoff.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_scherben_stoff.cull_mode = BaseMaterial3D.CULL_DISABLED
		_scherben_stoff.albedo_color = Anzug.SCHILD_FARBE * 1.6
	var vorn := -spieler.kamera.global_basis.z
	for i in SCHERBEN:
		var d := (vorn * 1.3 + Vector3(randf_range(-1, 1), randf_range(-0.7, 1), randf_range(-1, 1))).normalized()
		var n := MeshInstance3D.new()
		n.mesh = _scherben_netz
		n.material_override = _scherben_stoff
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.top_level = true
		n.scale = Vector3.ONE * randf_range(0.6, 1.4)
		add_child(n)
		n.global_position = global_position + d * RADIUS
		n.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		_scherben.append([n, d * randf_range(1.6, 3.8) + Vector3.UP * 0.7,
			Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), 0.0])


func _scherben_bewegen(delta: float) -> void:
	for i in range(_scherben.size() - 1, -1, -1):
		var s: Array = _scherben[i]
		var n: MeshInstance3D = s[0]
		s[3] = float(s[3]) + delta
		if float(s[3]) >= SCHERBEN_LEBEN:
			n.queue_free()
			_scherben.remove_at(i)
			continue
		var v: Vector3 = s[1]
		v.y -= 7.0 * delta
		s[1] = v
		n.global_position += v * delta
		n.rotation += (s[2] as Vector3) * delta
		n.scale = n.scale.normalized() * 1.73 * maxf(1.0 - float(s[3]) / SCHERBEN_LEBEN, 0.05) * 0.9


func _spiele(strom: AudioStream, lautstaerke: float, tonhoehe := 1.0) -> void:
	if strom == null or _laut == null:
		return
	_laut.stream = strom
	_laut.volume_db = lautstaerke
	_laut.pitch_scale = tonhoehe
	_laut.play()
