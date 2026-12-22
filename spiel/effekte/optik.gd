class_name Optik
extends CompositorEffect
## Das Bild der Helmkamera, gerechnet auf der Grafikkarte, bevor es glüht und belichtet wird (optik.glsl): Weitwinkel mit
## leichter Tonnenverzeichnung, Farbsaum und Lichtabfall zum Rand, Bewegungsunschärfe beim Umsehen (Waffe und Hände
## bleiben scharf) und Bildstörungen (stoerung), wenn etwas die Übertragung stört.
## Die Linse vergrößert die Mitte; dafür schaut die Kamera weiter (weit), sodass Zielen und Waffe gleich groß bleiben und
## nur zum Rand hin mehr ins Bild kommt. Wer Orte der Welt aufs HUD zeichnet, rechnet sie mit bildort um.
## Läuft nur mit Forward+ (moeglich); sonst zeichnet ui/linse.gd allein Rand und Rauschen, ohne Weitwinkel.
## Hängt am Compositor der Spielerkamera (Spieler), gestellt wird sie von ui/linse.gd.

const WOELBUNG := 0.13         ## so stark wölbt die Linse in der Stufe „Helmkamera“ …
const WOELBUNG_VOLL := 0.3     ## … und in der Stufe „Bodycam“
const FARBSAUM := 0.0035       ## Versatz von Rot und Blau in den Ecken (Anteil der Bildbreite)
const RAND := 0.5              ## Lichtabfall in den Ecken
const RAND_VOLL := 0.78
const VERSCHLUSS := 1.0 / 70.0 ## Belichtungszeit (s): so lange verwischt eine Bewegung
const NAH := 1.25              ## Meter: was näher ist, gehört zu Händen und Waffe und verwischt nicht
const SPRUNG := 1.5            ## Meter in einem Bild: weiter läuft niemand, das ist ein Ortswechsel
const UEBERGANG := 6.0         ## 1/s: so weich stellt sich die Linse um (hinsetzen, Einstellung)

## Wölbung der Linse, die gerade gilt (0 = keine); weit() und bildort() rechnen damit.
static var woelbung := 0.0

var ziel_woelbung := 0.0
var farbsaum := 0.0
var rand := 0.0
var verschluss := 0.0          ## Belichtungszeit in Sekunden, 0 = keine Bewegungsunschärfe
var stoerung := 0.0            ## 0 … 1: Bildstörung
var gerechnet := 0             ## Bilder, die der Effekt schon gerechnet hat (für Tests und Fotos)

var _rd: RenderingDevice
var _shader: RID
var _leitung: RID
var _probe: RID
var _alt := Projection.IDENTITY   ## Welt → Bild des vorigen Bildes
var _alt_da := false
var _alt_ort := Vector3.ZERO
var _zeit := 0.0
var _letzte := 0


## Gibt es die Grafikkarten-Schritte überhaupt (Forward+ mit Vulkan)? Headless und Kompatibilitäts-Renderer: nein.
static func moeglich() -> bool:
	return RenderingServer.get_rendering_device() != null and RenderingServer.get_current_rendering_method() == "forward_plus"


## Senkrechtes Sichtfeld der Kamera, das durch die Linse in der Bildmitte so groß wirkt wie grad ohne sie.
static func weit(grad: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(grad) / 2.0) * (1.0 + woelbung)))


## … und zurück: wie groß das Sichtfeld der Kamera in der Bildmitte wirkt (fürs Fadenkreuz).
static func eng(grad: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(grad) / 2.0) / (1.0 + woelbung)))


## Wo ein Punkt des ungewölbten Bildes (Camera3D.unproject_position) nach der Linse steht.
static func bildort(p: Vector2, flaeche: Vector2) -> Vector2:
	if woelbung <= 0.0001 or flaeche.y <= 0.0:
		return p
	var halb := flaeche.length() / 2.0
	var q := (p - flaeche / 2.0) / halb
	var soll := q.length()
	if soll < 0.0001:
		return p
	# r · (1 + k·r²) / (1 + k) = soll nach r auflösen (Newton, drei Schritte reichen auf Bruchteile eines Bildpunkts)
	var r := soll
	for i in 4:
		r -= (r * (1.0 + woelbung * r * r) - soll * (1.0 + woelbung)) / (1.0 + 3.0 * woelbung * r * r)
	return flaeche / 2.0 + q * (r / soll) * halb


func _init() -> void:
	effect_callback_type = EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color = true
	access_resolved_depth = true
	RenderingServer.call_on_render_thread(_aufbauen)


## Weich auf die Zielwerte ziehen; ganz ohne Wirkung ruht der Schritt und kostet nichts.
func tick(delta: float) -> void:
	_zeit = fposmod(_zeit + delta, 512.0)
	woelbung = lerpf(woelbung, ziel_woelbung, 1.0 - exp(-UEBERGANG * delta))
	if absf(woelbung - ziel_woelbung) < 0.0005:
		woelbung = ziel_woelbung
	var an := woelbung > 0.0 or farbsaum > 0.0 or rand > 0.0 or verschluss > 0.0 or stoerung > 0.001
	if enabled != an:
		enabled = an
		_alt_da = false


func _notification(was: int) -> void:
	if was == NOTIFICATION_PREDELETE and _rd != null:
		for r in [_leitung, _shader, _probe]:
			if (r as RID).is_valid():
				_rd.free_rid(r)


func _aufbauen() -> void:
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return
	var datei := load("res://effekte/optik.glsl") as RDShaderFile
	if datei == null:
		return
	_shader = _rd.shader_create_from_spirv(datei.get_spirv())
	if not _shader.is_valid():
		return
	_leitung = _rd.compute_pipeline_create(_shader)
	var s := RDSamplerState.new()
	s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	_probe = _rd.sampler_create(s)


func _render_callback(_art: int, daten: RenderData) -> void:
	if _rd == null or not _leitung.is_valid():
		return
	var puffer := daten.get_render_scene_buffers() as RenderSceneBuffersRD
	var szene := daten.get_render_scene_data() as RenderSceneDataRD
	if puffer == null or szene == null:
		return
	var groesse := puffer.get_internal_size()
	if groesse.x == 0 or groesse.y == 0:
		return
	var jetzt := Time.get_ticks_usec()
	var dauer := clampf((jetzt - _letzte) / 1.0e6, 0.001, 0.1)
	_letzte = jetzt
	var proj := szene.get_cam_projection()   # schon in Vulkans Maßen: y nach unten, Tiefe 1 (nah) … 0 (fern) wie im Tiefenbild
	var kamera := szene.get_cam_transform()
	var bild := proj * Projection(kamera.affine_inverse())
	if kamera.origin.distance_to(_alt_ort) > SPRUNG:
		_alt_da = false   # versetzt (Markt, Resonanzsprung): nicht vom alten Ort herüberwischen
	_alt_ort = kamera.origin
	var zurueck := (_alt if _alt_da else bild) * bild.inverse()
	_alt = bild
	_alt_da = true
	var nah := proj * Vector4(0, 0, -NAH, 1)
	if not puffer.has_texture(&"optik", &"zwischen"):
		puffer.create_texture(&"optik", &"zwischen", RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT,
			RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT,
			RenderingDevice.TEXTURE_SAMPLES_1, groesse, 1, 1, true, false)
	var werte := PackedFloat32Array()
	for s: Vector4 in [zurueck.x, zurueck.y, zurueck.z, zurueck.w]:
		werte.append_array([s.x, s.y, s.z, s.w])
	werte.append_array([groesse.x, groesse.y, woelbung, farbsaum, verschluss / dauer, nah.z / nah.w, rand, stoerung,
		_zeit, 0.0, 0.0, 0.0])
	var gruppen := Vector2i(ceili(groesse.x / 8.0), ceili(groesse.y / 8.0))
	_rd.draw_command_begin_label("Helmkamera", Color(0.4, 0.8, 0.9))
	for v in puffer.get_view_count():
		var farbe := puffer.get_color_layer(v)
		var tiefe := puffer.get_depth_layer(v)
		var mitte := puffer.get_texture_slice(&"optik", &"zwischen", v, 0, 1, 1)
		_rechne(farbe, tiefe, mitte, werte, gruppen)
		werte[25] = 1.0
		_rechne(mitte, tiefe, farbe, werte, gruppen)
		werte[25] = 0.0
	_rd.draw_command_end_label()
	gerechnet += 1


func _rechne(von: RID, tiefe: RID, nach: RID, werte: PackedFloat32Array, gruppen: Vector2i) -> void:
	var a := RDUniform.new()
	a.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	a.binding = 0
	a.add_id(_probe)
	a.add_id(von)
	var b := RDUniform.new()
	b.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	b.binding = 1
	b.add_id(_probe)
	b.add_id(tiefe)
	var c := RDUniform.new()
	c.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	c.binding = 2
	c.add_id(nach)
	var satz := UniformSetCacheRD.get_cache(_shader, 0, [a, b, c])
	var liste := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(liste, _leitung)
	_rd.compute_list_bind_uniform_set(liste, satz, 0)
	var bytes := werte.to_byte_array()
	_rd.compute_list_set_push_constant(liste, bytes, bytes.size())
	_rd.compute_list_dispatch(liste, gruppen.x, gruppen.y, 1)
	_rd.compute_list_end()
