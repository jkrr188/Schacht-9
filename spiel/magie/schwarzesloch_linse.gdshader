shader_type spatial;
// Schwarzes Loch mit Linse: Der Raum dahinter biegt sich sichtbar um die Kugel (liest das Bild, nur für das große Loch).
render_mode unshaded, blend_premul_alpha, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, fog_disabled;

#include "schwarzesloch.gdshaderinc"

uniform sampler2D schirm : hint_screen_texture, filter_linear_mipmap, repeat_disable;

void fragment() {
	vec3 licht;
	float deckt;
	vec3 ort;
	vec3 weg;
	float biegen;
	mat4 lage = VIEW_MATRIX * MODEL_MATRIX;
	loch(lage, INV_PROJECTION_MATRIX, SCREEN_UV, licht, deckt, ort, weg, biegen);
	// wohin der gebogene Strahl trifft, wenn der Raum ein Stück hinter dem Loch endet
	vec4 ziel = PROJECTION_MATRIX * lage * vec4((ort + normalize(weg) * WEITE * 1.4) / WEITE, 1.0);
	vec2 uv = ziel.w > 0.0 ? ziel.xy / ziel.w * 0.5 + 0.5 : SCREEN_UV;
	uv = mix(SCREEN_UV, clamp(uv, vec2(0.002), vec2(0.998)), biegen);
	float k = smoothstep(0.0, 0.05, biegen);   // außen, wo sich nichts biegt, bleibt das Bild, wie es ist
	ALBEDO = licht + textureLod(schirm, uv, 0.0).rgb * (1.0 - deckt) * k;
	ALPHA = mix(deckt, 1.0, k);
	PREMUL_ALPHA_FACTOR = 1.0;
}
