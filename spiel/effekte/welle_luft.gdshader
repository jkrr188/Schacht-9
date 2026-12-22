shader_type spatial;
// Druckwelle, in der die Luft das Bild dahinter verzieht (welle.gdshaderinc).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "welle.gdshaderinc"

uniform sampler2D schirm : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float brechung = 0.02;   // wie stark sie das Bild verzieht (Anteil der Bildhöhe)

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float hell;
	float biegen;
	vec3 licht = welle(p, TIME, hell, biegen);
	float r = length(p);
	vec2 weg = normalize(vec2(dFdx(r), dFdy(r)) + vec2(1e-6));
	vec3 bild = textureLod(schirm, SCREEN_UV - weg * biegen * brechung, 0.0).rgb;
	ALPHA = clamp(max(biegen * 1.6, hell * 1.5), 0.0, 1.0);
	ALBEDO = bild + licht;
}
