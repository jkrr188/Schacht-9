shader_type spatial;
// Befall am Zombie (material_overlay, magie/befall.gd): Das Muster der Resonanz frisst sich von der Wunde aus über die Haut,
// glimmt an seinem Rand und zieht sich wieder zurück. Es liegt auf der Abwicklung der Haut, darum läuft es mit ihr mit.
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;

#include "befall.gdshaderinc"

uniform float wuchs = 0.0;                 // 0 nichts, 1 alles bedeckt
uniform float staerke = 1.0;
uniform vec3 quelle = vec3(0.0, 1.2, 0.0); // die Wunde, im Raum des Körpers
uniform float weite = 1.6;                 // Meter, die er bei wuchs 1 reicht
uniform float fleck = 0.45;
uniform float saum = 1.0;
uniform vec2 abwicklung = vec2(2.9);       // Größe der Zombie-Textur in Metern

varying vec3 ort;

void vertex() {
	ort = VERTEX;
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
	Befall e = befall_flach(uv, vec2(dot(-VIEW, t), dot(-VIEW, b)) / max(c, 0.35), 1.0 - c);
	float dran = e.ordnung * fleck + clamp(distance(ort, quelle) / max(weite, 0.001), 0.0, 1.5) * (1.0 - fleck);
	float da = smoothstep(wuchs + 0.015, wuchs - 0.04, dran) * step(0.001, wuchs);
	float rand = smoothstep(wuchs - 0.16, wuchs, dran) * da;
	ALBEDO = e.stoff;
	METALLIC = e.metall;
	ROUGHNESS = e.rauheit;
	SPECULAR = 0.6;
	EMISSION = e.licht + farbe * farbe * rand * saum * (0.10 + e.glut) * (art == 2 ? 0.25 : 1.1) * leuchten;
	NORMAL = normalize(n + t * e.relief.x + b * e.relief.y);
	ALPHA = clamp(max(e.deckung * da, rand * (0.25 + e.glut)), 0.0, 1.0) * clamp(staerke, 0.0, 1.0);
}
