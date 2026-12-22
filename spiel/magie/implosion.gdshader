shader_type spatial;
// Blitz einer Implosion: winziger, weißer Kern, aus dem haarfeine Strahlen reißen. Fläche zum Betrachter (Quadrat von -1 bis 1), lebt nur
// ein paar Bilder.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 farbe : source_color = vec3(0.62, 0.3, 1.0);
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float leben = 1.0;
uniform float zufall = 0.0;
uniform float kraft = 1.0;

void vertex() {
	float g = length(MODEL_MATRIX[0].xyz);
	vec3 o = MODEL_MATRIX[3].xyz + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * g;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o, 1.0);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float w = atan(p.y, p.x) / TAU;
	float n = textureLod(rauschen, vec2(w * 3.0 + zufall, zufall * 3.1), 0.0).r;
	float m = textureLod(rauschen, vec2(w * 11.0 + zufall, 0.4 + zufall), 0.0).r;
	float lang = 0.10 + 0.9 * pow(n, 2.5);
	float strahl = pow(smoothstep(0.55, 1.0, m), 2.0) * smoothstep(lang, 0.0, r);
	float kern = exp(-r * r * mix(900.0, 260.0, leben));
	float hof = exp(-r * 7.0) * 0.35;
	float rand = smoothstep(1.0, 0.7, r);
	ALBEDO = (vec3(9.0, 8.0, 10.0) * kern + mix(farbe, vec3(1.0), 0.35) * strahl * 4.0 * exp(-r * 2.2) + farbe * farbe * hof) * leben * leben * rand * kraft;
}
