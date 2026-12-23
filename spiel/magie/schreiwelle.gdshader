shader_type spatial;
// Der Schrei der Seelennova: eine Wand aus senkrechten Fäden, die über den Boden nach außen rast und oben ausfranst (Seelenbild.schrei).
// Netz: offener Zylinder mit Radius und Höhe 1, der Knoten wächst.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform sampler2D tiefe : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 farbe : source_color = vec3(1.0, 0.18, 0.22);
uniform float leben = 1.0;
uniform float kraft = 1.0;
uniform float zufall = 0.0;

varying float hoch;

void vertex() {
	hoch = VERTEX.y;
	float z = textureLod(rauschen, vec2(UV.x * 2.0 + zufall, 0.3), 1.0).r;
	float z2 = textureLod(rauschen, vec2(UV.x * 9.0 + zufall, 0.7), 0.0).r;
	VERTEX.xz *= 0.86 + 0.26 * z + 0.05 * hoch * z2;
	VERTEX.y *= 0.45 + 0.9 * z2;
}

void fragment() {
	float x = UV.x * 14.0 + zufall;
	float welle = texture(rauschen, vec2(x * 0.11, hoch * 0.35 - TIME * 0.5)).r;
	float faden = texture(rauschen, vec2(x * 1.3 + welle * 0.12, hoch * 0.09 + zufall)).a;
	float grob = texture(rauschen, vec2(x * 0.31 + welle * 0.2, hoch * 0.12 - TIME * 0.2)).g;
	float a = smoothstep(0.55 + 0.35 * (1.0 - leben), 0.95, faden * 0.6 + grob * 0.55) * (1.0 - hoch) * (0.25 + welle);
	a += smoothstep(0.12, 0.0, hoch) * grob * 0.5;
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(tiefe, SCREEN_UV).r, 1.0);
	float saum = clamp((-p.z / p.w + VERTEX.z) / 0.25, 0.0, 1.0) * smoothstep(0.8, 2.2, -VERTEX.z);
	ALBEDO = (farbe * a + vec3(0.9, 0.6, 0.5) * a * a * a) * leben * kraft * saum;
}
