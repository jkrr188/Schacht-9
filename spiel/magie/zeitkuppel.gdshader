shader_type spatial;
// Haut des Zeitfelds: kaum zu sehen. Nur ganz außen, wo man flach an ihr entlangsieht, steht goldener Staub in der Luft. Innen bleibt die
// Sicht frei (zeitbild.gd).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform vec3 farbe : source_color = vec3(1.0, 0.78, 0.25);
uniform float kraft = 1.0;
uniform float gang = 0.0;        // eigene Zeit des Felds: steht sie, steht auch der Staub

varying vec3 ort;

void vertex() {
	ort = VERTEX;
}

void fragment() {
	float c = abs(dot(normalize(NORMAL), VIEW));
	float w = atan(ort.x, ort.z) / TAU;
	float h = ort.y;
	float n = texture(rauschen, vec2(w * 3.0 + gang * 0.02, h * 0.7)).r;
	float korn = texture(rauschen, vec2(w * 26.0, h * 6.5 + gang * 0.05)).a;
	float saum = pow(1.0 - c, 7.0);
	float staub = smoothstep(0.72, 0.98, korn) * pow(1.0 - c, 2.0);
	ALBEDO = farbe * (saum * (0.02 + 0.15 * n * n) + staub * 0.14) * kraft * smoothstep(0.4, 2.5, -VERTEX.z);
}
