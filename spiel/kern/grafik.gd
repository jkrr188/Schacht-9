class_name Grafik
extends RefCounted
## Grafikstufen. Umschalten im Spiel mit F2. Ziel: mindestens 100 fps in 2560 × 1440 auf einer RTX 4060.

enum { ULTRA, HOCH, MITTEL, LEISTUNG }
const NAMEN := ["Ultra", "Hoch", "Mittel", "Leistung"]
const GRUPPE_UMGEBUNG := &"umgebung"
const GRUPPE_SCHATTEN := &"schattenlicht"

## Kantenglättung: MSAA 2× statt 4× (in QHD kostet 4× bei jedem Arbeitsschritt mit, der Unterschied ist kaum zu sehen),
## dafür glättet auf Ultra und Hoch SMAA nach, das Kanten schärfer lässt als FXAA.
const MSAA := [Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_2X, Viewport.MSAA_DISABLED]
const NACHGLAETTEN := [Viewport.SCREEN_SPACE_AA_SMAA, Viewport.SCREEN_SPACE_AA_SMAA, Viewport.SCREEN_SPACE_AA_FXAA,
	Viewport.SCREEN_SPACE_AA_FXAA]
const SSR_SCHRITTE := [64, 48, 32, 32]
## Nebelgitter (Breite/Höhe, Tiefe): Die Tiefe 64 reicht für 48 m Nebelweite, 96 kostete ein Drittel mehr. Ultra rechnet
## dasselbe Gitter wie Hoch: Der Staub liegt nur noch unter den Lampen (Lichtstimmung), feiner sieht man ihn nicht.
const NEBEL_GITTER := [Vector2i(80, 64), Vector2i(80, 64), Vector2i(64, 64), Vector2i(64, 64)]
## 3D-Auflösung (Einstellung): Anteil der Bildpunkte je Achse, unter 100 % mit FSR 1 hochgerechnet und nachgeschärft.
## Das HUD bleibt scharf. 90 % spart rund ein Fünftel der Bildpunkte; durch die Helmkamera (Rand, Rauschen) sieht man
## es kaum. Die Stufe Leistung rechnet ohnehin mit 67 % (FSR 2).
const AUFLOESUNGEN := [1.0, 0.9, 0.8, 0.67]
const SCHAERFE := 0.25   ## FSR-Schärfe (0 = am schärfsten, 2 = weich)

## Gewählte 3D-Auflösung (Einstellungen.aufloesung, hier gespiegelt, damit messen.py sie ohne Einstellungen setzen kann).
static var aufloesung := 1.0
## Zum Vergleichen mit messen.py (alt=1): Kantenglättung, Spiegelungen, Nebel und indirektes Licht wie vor Dezember 2026.
static var wie_frueher := false


## Eine Zeile für die Anzeige mit F4: wie lange das letzte Bild auf Grafikkarte und Prozessor gebraucht hat.
## Ist die Grafikkarten-Zeit fast so lang wie ein ganzes Bild, bremst die Grafik, sonst der Prozessor (Skripte, Physik).
static func messwerte(ansicht: Viewport) -> String:
	var rid := ansicht.get_viewport_rid()
	return Sprache.t("GPU %.1f ms · CPU %.1f ms · Bild %.1f ms · %d Draw Calls · %d Objekte") % [
		RenderingServer.viewport_get_measured_render_time_gpu(rid),
		RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu(),
		1000.0 / maxf(Engine.get_frames_per_second(), 1.0),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)]


static var _verlauf: GradientTexture1D

## Farbstimmung aller Szenen: Schatten kippen leicht ins Kalte, Lichter ins Warme. Schwarz bleibt schwarz, die Helligkeit gleich.
static func farbstimmung(u: Environment) -> void:
	if _verlauf == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.18, 0.45, 0.75, 1.0])
		g.colors = PackedColorArray([Color(0, 0, 0), Color(0.158, 0.18, 0.206), Color(0.444, 0.45, 0.452), Color(0.774, 0.75, 0.712),
			Color(1.0, 0.985, 0.95)])
		_verlauf = GradientTexture1D.new()
		_verlauf.width = 256
		_verlauf.use_hdr = true   # feinere Stufen als 8 Bit, sonst streifen die dunklen Wände
		_verlauf.gradient = g
	u.adjustment_enabled = true
	u.adjustment_color_correction = _verlauf


static func anwenden(baum: SceneTree, stufe: int) -> void:
	var welt := baum.get_first_node_in_group(GRUPPE_UMGEBUNG) as WorldEnvironment
	if welt and welt.environment:
		var u := welt.environment
		u.sdfgi_enabled = stufe <= HOCH
		u.ssil_enabled = stufe == ULTRA
		u.ssr_enabled = stufe <= MITTEL
		u.ssr_max_steps = [96, 56, 32, 32][stufe] if wie_frueher else SSR_SCHRITTE[stufe]
		u.ssao_enabled = stufe <= MITTEL
		u.volumetric_fog_enabled = stufe != LEISTUNG
		# ohne globale Beleuchtung etwas mehr Grundlicht, damit es nicht absäuft
		u.ambient_light_energy = (0.25 if stufe <= HOCH else 0.45) * float(u.get_meta("grundlicht", 1.0))   # Geisterschicht: dunkler
	# Die globale Beleuchtung rechnet auf jeder Stufe in halber Auflösung: Sie ist weich und wird kantenbewusst
	# hochgerechnet, kaum sichtbar. In QHD auf einer RTX 4060 kostete sie voll 1,3 ms statt 0,3 ms je Bild (messen.py).
	RenderingServer.gi_set_use_half_resolution(true)
	# Indirektes Licht im Bildraum (nur Ultra): niedrige Güte in halber Auflösung, vier Weichzeichner-Durchgänge glätten
	# das Rauschen. Mittlere Güte kostete in QHD gut das Doppelte, zu sehen ist der Unterschied nur im Standbild.
	RenderingServer.environment_set_ssil_quality(
		RenderingServer.ENV_SSIL_QUALITY_MEDIUM if wie_frueher else RenderingServer.ENV_SSIL_QUALITY_LOW, true, 0.5, 4, 50.0, 300.0)
	# Lampen wandern nicht: Die globale Beleuchtung darf ihr direktes Licht über acht statt vier Bilder verteilen.
	RenderingServer.environment_set_sdfgi_frames_to_update_light(
		RenderingServer.ENV_SDFGI_UPDATE_LIGHT_IN_4_FRAMES if wie_frueher else RenderingServer.ENV_SDFGI_UPDATE_LIGHT_IN_8_FRAMES)
	var gitter: Vector2i = Vector2i(96, 96) if wie_frueher else NEBEL_GITTER[stufe]
	RenderingServer.environment_set_volumetric_fog_volume_size(gitter.x, gitter.y)
	for licht in baum.get_nodes_in_group(GRUPPE_SCHATTEN):
		(licht as Light3D).shadow_enabled = stufe <= MITTEL
	var ansicht := baum.root
	ansicht.msaa_3d = Viewport.MSAA_4X if wie_frueher else MSAA[stufe]
	ansicht.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if wie_frueher else NACHGLAETTEN[stufe]
	if stufe == LEISTUNG:
		ansicht.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		ansicht.scaling_3d_scale = 0.67
	elif aufloesung < 0.999:
		ansicht.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR
		ansicht.scaling_3d_scale = aufloesung
		ansicht.fsr_sharpness = SCHAERFE
	else:
		ansicht.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		ansicht.scaling_3d_scale = 1.0
