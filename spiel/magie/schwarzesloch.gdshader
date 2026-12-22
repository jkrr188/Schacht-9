shader_type spatial;
// Schwarzes Loch ohne Linse (Töchter, Tode, niedrige Grafikstufen): schwarze Kugel, Scheibe und Ring über dem Bild.
render_mode unshaded, blend_premul_alpha, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, fog_disabled;

#include "schwarzesloch.gdshaderinc"

void fragment() {
	vec3 licht;
	float deckt;
	vec3 ort;
	vec3 weg;
	float biegen;
	loch(VIEW_MATRIX * MODEL_MATRIX, INV_PROJECTION_MATRIX, SCREEN_UV, licht, deckt, ort, weg, biegen);
	ALBEDO = licht;
	ALPHA = deckt;
	PREMUL_ALPHA_FACTOR = 1.0;
}
