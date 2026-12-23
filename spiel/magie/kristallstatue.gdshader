shader_type spatial;
// Kristalltod (Resonanztod._kristall): Von der Wunde aus wird der Körper zu dunklem Glas. Kristallrasen bricht aus der Haut (Befall,
// beulen), darunter sieht man in die Tiefe. Kurz vor dem Ende läuft ein Riss voller Licht durch die ganze Statue (riss 0 … 1).
render_mode cull_back;

#include "befall.gdshaderinc"

uniform sampler2D atlas : source_color, filter_nearest_mipmap;
uniform sampler2D risse : filter_linear_mipmap, repeat_enable;
uniform vec2 abwicklung = vec2(2.9);
uniform vec3 quelle = vec3(0.0, 1.1, 0.0);   // die Wunde, in der Welt
uniform float weite = 1.3;
uniform float wuchs = 0.0;
uniform float beulen = 0.05;                 // Meter
uniform float riss = 0.0;

varying vec3 welt;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	welt = w;
	float da = smoothstep(wuchs + 0.1, wuchs - 0.25, distance(w, quelle) / weite);
	float h = textureLod(form, UV * abwicklung * kachel, 2.0).b;
	w += normalize(mat3(MODEL_MATRIX) * NORMAL) * h * beulen * da;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV * abwicklung;
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec2 ux = dFdx(uv);
	vec2 uy = dFdy(uv);
	vec3 n = normalize(NORMAL);
	vec3 p1 = cross(py, n);
	vec3 p2 = cross(n, px);
	vec3 t = p1 * ux.x + p2 * uy.x;
	vec3 b = p1 * ux.y + p2 * uy.y;
	float f = inversesqrt(max(max(dot(t, t), dot(b, b)), 1e-12));
	t *= f;
	b *= f;
	float c = clamp(dot(n, VIEW), 0.0, 1.0);
	vec2 tief = vec2(dot(-VIEW, t), dot(-VIEW, b)) / max(c, 0.35);
	Befall e = befall_flach(uv, tief, 1.0 - c);
	float fern = distance(welt, quelle) / weite;
	float dran = e.ordnung * 0.30 + fern * 0.70;
	float da = smoothstep(wuchs + 0.015, wuchs - 0.03, dran);
	float rand = smoothstep(wuchs - 0.12, wuchs, dran) * da;

	vec3 haut = texture(atlas, UV).rgb;
	float grau = dot(haut, vec3(0.3, 0.59, 0.11));
	// das Glas: die Haut ist noch zu ahnen, dahinter Sprünge in zwei Tiefen, jede Facette fängt anderes Licht
	vec3 satt = pow(farbe, vec3(1.45)) * 0.75;
	vec3 hell = mix(farbe, vec3(1.0), 0.55);
	vec2 facette = e.relief * e.deckung;
	float s1 = texture(risse, uv * 0.6 + tief * 0.05).r;
	float s2 = texture(risse, uv * 0.45 + tief * 0.16 + 0.37).r;
	float feuer = pow(abs(sin(dot(facette + tief * 0.35, vec2(4.1, 5.3)) + e.ordnung * 9.0)), 7.0);
	vec3 glas = farbe * (0.008 + 0.035 * grau) + e.stoff * 0.3;
	vec3 licht = satt * (s1 * 0.07 + s2 * s2 * 0.22 + feuer * (0.02 + 0.15 * e.hoehe)) + e.licht * 0.10 + hell * pow(1.0 - c, 4.0) * 0.12;
	// der Bruch: ein Netz aus Sprüngen, das von der Wunde aus aufleuchtet
	float bruch = texture(risse, uv * 0.30 + 0.21).r;
	float lauf = smoothstep(riss * 1.5, riss * 1.5 - 0.35, fern + e.ordnung * 0.12) * step(0.001, riss);
	float front = lauf * smoothstep(riss * 1.5 - 0.6, riss * 1.5 - 0.1, fern);
	licht += (hell * pow(bruch, 3.0) * 2.0 + satt * bruch * 1.0) * lauf * (0.3 + 0.9 * riss) + satt * front * 0.5;

	ALBEDO = mix(haut, glas, da);
	METALLIC = 0.0;
	SPECULAR = mix(0.4, 0.45, da);
	ROUGHNESS = mix(0.85, 0.14 + 0.05 * s2, da);
	NORMAL = normalize(n + (t * facette.x + b * facette.y) * da * 0.5);
	EMISSION = licht * da * leuchten + (satt * 0.4 + hell * 0.6 * e.glut) * rand;
}
