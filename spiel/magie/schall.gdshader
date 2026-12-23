shader_type spatial;
// Schallfront des Echos: verdichtete Luft, die nur daran zu sehen ist, dass sie feinen Staub vor sich herschiebt. Mehrere ungleiche, immer
// wieder abreißende Bögen statt eines Rings. Fläche von -1 bis 1 (PlaneMesh), wächst über die Skala.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;

uniform vec3 farbe : source_color = vec3(0.55, 0.55, 0.56);
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float leben = 1.0;
uniform float zufall = 0.0;
uniform float kraft = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float w = atan(p.y, p.x) / TAU;
	float n1 = textureLod(rauschen, vec2(w * 2.0 + zufall, zufall), 0.0).r;
	float n2 = textureLod(rauschen, vec2(w * 5.0 + zufall, r * 0.3 + 0.4), 0.0).r;
	float fein = textureLod(rauschen, vec2(w * 9.0, r * 5.0 + zufall), 0.0).a;
	float a = 0.0;
	for (float i = 0.0; i < 3.0; i += 1.0) {
		float wo = 0.94 - i * (0.17 + 0.05 * zufall) + (n1 - 0.5) * 0.10;
		float d = r - wo;
		float da = smoothstep(0.38 + 0.08 * i, 0.72, fract(n1 * 1.7 + i * 0.37) * 0.6 + n2 * 0.5);
		a += (exp(-pow(d / 0.010, 2.0)) * step(0.0, d) + exp(d * 26.0) * step(d, 0.0) * 0.35) * da * (1.0 - 0.28 * i);
	}
	ALBEDO = farbe;
	ROUGHNESS = 1.0;
	BACKLIGHT = vec3(0.4);
	ALPHA = clamp(a * (0.15 + 0.85 * fein) * leben * 0.7 * smoothstep(1.0, 0.96, r), 0.0, 1.0) * kraft * smoothstep(0.25, 0.8, -VERTEX.z);
	NORMAL = vec3(0.0, 0.0, 1.0);
}
