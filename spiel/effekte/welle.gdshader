shader_type spatial;
// Leuchtende Druckwelle ohne Luftflimmern (welle.gdshaderinc). Löst die alten Leuchtringe ab.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "welle.gdshaderinc"

void fragment() {
	float hell;
	float biegen;
	ALBEDO = welle(UV * 2.0 - 1.0, TIME, hell, biegen);
}
