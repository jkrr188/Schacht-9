class_name Grafik
extends RefCounted
## Grafikstufen. Umschalten im Spiel mit F2. Ziel: mindestens 100 fps in 2560 × 1440 auf einer RTX 4060.

enum { ULTRA, HOCH, MITTEL, LEISTUNG }
const NAMEN := ["Ultra", "Hoch", "Mittel", "Leistung"]
const GRUPPE_UMGEBUNG := &"umgebung"
const GRUPPE_SCHATTEN := &"schattenlicht"


## Eine Zeile für die Anzeige mit F4: wie lange das letzte Bild auf Grafikkarte und Prozessor gebraucht hat.
## Ist die Grafikkarten-Zeit fast so lang wie ein ganzes Bild, bremst die Grafik, sonst der Prozessor (Skripte, Physik).
static func messwerte(ansicht: Viewport) -> String:
	var rid := ansicht.get_viewport_rid()
	return "GPU %.1f ms · CPU %.1f ms · Bild %.1f ms · %d Draw Calls · %d Objekte" % [
		RenderingServer.viewport_get_measured_render_time_gpu(rid),
		RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu(),
		1000.0 / maxf(Engine.get_frames_per_second(), 1.0),
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)]


static func anwenden(baum: SceneTree, stufe: int) -> void:
	var welt := baum.get_first_node_in_group(GRUPPE_UMGEBUNG) as WorldEnvironment
	if welt and welt.environment:
		var u := welt.environment
		u.sdfgi_enabled = stufe <= HOCH
		u.ssil_enabled = stufe == ULTRA
		u.ssr_enabled = stufe <= MITTEL
		u.ssr_max_steps = [96, 56, 32, 32][stufe]
		u.ssao_enabled = stufe <= MITTEL
		u.volumetric_fog_enabled = true
		# ohne globale Beleuchtung etwas mehr Grundlicht, damit es nicht absäuft
		u.ambient_light_energy = 0.25 if stufe <= HOCH else 0.45
	# Die globale Beleuchtung rechnet auf jeder Stufe in halber Auflösung: Sie ist weich und wird kantenbewusst
	# hochgerechnet, kaum sichtbar. In QHD auf einer RTX 4060 kostete sie voll 1,3 ms statt 0,3 ms je Bild (messen.py).
	RenderingServer.gi_set_use_half_resolution(true)
	for licht in baum.get_nodes_in_group(GRUPPE_SCHATTEN):
		(licht as Light3D).shadow_enabled = stufe <= MITTEL
	var ansicht := baum.root
	if stufe == LEISTUNG:
		ansicht.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2
		ansicht.scaling_3d_scale = 0.77
	else:
		ansicht.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		ansicht.scaling_3d_scale = 1.0
