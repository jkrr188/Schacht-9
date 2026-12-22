shader_type spatial;
// Tod durch Überspannung (resonanztod.gd): Die Blitzfigur brennt sich von der Wunde aus in die Haut (wuchs), für einzelne Bilder schlägt der
// Strom ganz hindurch und das Fleisch leuchtet auf (roentgen, die Knochen darin zeichnet knochen.gdshader), dann verkohlt er (kohle):
// matt schwarz, rissig, in den Rissen glimmt es nach (glimmen).
render_mode cull_back;

#include "befall.gdshaderinc"

uniform sampler2D atlas : source_color, filter_nearest_mipmap;
uniform sampler2D risse : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 abwicklung = vec2(2.9);            // Größe der Zombie-Textur in Metern
uniform vec3 quelle = vec3(0.0, 1.1, 0.0);      // die Wunde, in der Welt
uniform float weite = 1.3;
uniform float wuchs = 0.0;
uniform float roentgen = 0.0;
uniform float kohle = 0.0;
uniform float glimmen = 0.0;

varying vec3 welt;

void vertex() {
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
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
	float dran = e.ordnung * 0.5 + clamp(distance(welt, quelle) / max(weite, 0.001), 0.0, 1.5) * 0.5;
	float da = smoothstep(wuchs + 0.015, wuchs - 0.04, dran) * step(0.001, wuchs);

	vec3 bild = texture(atlas, UV).rgb;
	// Kohle frisst sich von den Ästen der Blitzfigur aus in die Fläche
	float wo = 1.0 - e.glut * 0.8 + (texture(rauschen, uv * 0.9).r - 0.5) * 0.5;
	float k = smoothstep(wo - 0.25, wo, kohle * 1.5);
	vec4 gr = texture(risse, uv * 1.55);
	vec2 schupp = texture(rauschen, uv * 2.3).rg;
	float riss = smoothstep(0.55, 0.95, gr.r);
	vec3 schwarz = mix(vec3(0.012, 0.011, 0.010), vec3(0.085, 0.080, 0.075), smoothstep(0.55, 0.95, schupp.x) * 0.8);
	float deckt = clamp(e.deckung * da, 0.0, 1.0) * (1.0 - k);
	vec3 stoff = mix(mix(bild, e.stoff, deckt), schwarz * (1.0 - riss * 0.7), k);

	// Glut in den Rissen: atmet, flackert fleckig, die Äste der Blitzfigur glimmen mit
	float atem = texture(rauschen, uv * 0.6 + vec2(0.0, TIME * 0.12)).r;
	float glut = (riss * 0.8 + smoothstep(0.55, 1.0, e.glut)) * smoothstep(0.75 - glimmen * 0.55, 1.0, atem + glimmen * 0.35);
	vec3 feuer = mix(vec3(1.0, 0.10, 0.012), vec3(1.0, 0.52, 0.14), glut) * glut * glimmen * 2.2;
	float saum = k * (1.0 - k) * 4.0;       // Rand, an dem die Haut gerade verbrennt

	// Durchleuchtet: Das Fleisch strahlt, Adern und Kleidung bleiben als Schatten stehen, zum Rand hin satt blau
	float dicht = dot(bild, vec3(0.3, 0.59, 0.11));
	float tief = pow(c, 1.6) * (0.45 + 0.75 * dicht) * (0.75 + 0.5 * schupp.x);
	vec3 hell = mix(farbe * vec3(0.05, 0.28, 0.42), vec3(0.62, 0.93, 1.0), tief) * (0.45 + 0.75 * tief) + vec3(0.8, 0.95, 1.0) * smoothstep(0.4, 0.9, e.glut) * 1.4;

	ALBEDO = mix(stoff, vec3(0.02), roentgen);
	METALLIC = e.metall * deckt;
	ROUGHNESS = mix(mix(0.85, e.rauheit, deckt), 0.96, k);
	SPECULAR = mix(0.5, 0.15, k);
	EMISSION = mix(e.licht * da * (1.0 - k) + feuer * k + vec3(1.0, 0.26, 0.04) * pow(saum, 6.0) * 0.7 * schupp.x * step(kohle, 0.98), hell, roentgen);
	vec2 rel = mix(e.relief * da, (schupp - 0.5) * 0.7 + e.relief * 0.8, k);
	NORMAL = normalize(n + (t * rel.x + b * rel.y) * (1.0 - roentgen));
}
