shader_type spatial;
// Kristallfeld des Armschilds (spieler/haende.gd): ein Fächer aus Licht zwischen den Platten. UV.x = Winkel 0..1 über
// den Fächer, UV.y = Abstand von der Nabe 0..1. Facetten wie gebrochener Kristall, heller Saum, Blitz bei Treffern.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 farbe : source_color = vec3(0.4, 0.88, 1.0);
uniform float auf = 1.0;        // 0 = zu, 1 = steht
uniform float energie = 1.0;    // 0..1: leer flackert und dünnt aus
uniform float treffer = 0.0;    // 1 direkt nach einem geblockten Schlag
uniform float perfekt = 0.0;    // 1 direkt nach einem perfekten Block
uniform float platten = 7.0;

float zufall(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	float w = UV.x;
	float r = UV.y;
	// Facetten: schiefes Dreiecksraster, jede Facette mit eigener Helligkeit, die langsam atmet
	vec2 q = vec2(w * platten * 2.0, r * 5.0 + w * 3.0);
	vec2 zelle = floor(q);
	vec2 f = fract(q);
	float ecke = step(f.x + f.y, 1.0);
	float z = zufall(zelle + vec2(ecke * 17.0, 0.0));
	float facette = 0.35 + 0.65 * (0.5 + 0.5 * sin(TIME * (0.6 + z * 1.7) + z * 40.0));
	float kante = min(min(f.x, f.y), abs(f.x + f.y - 1.0));
	float linien = smoothstep(0.06, 0.0, kante);
	// Speichen an den Platten und Saum außen
	float speiche = pow(0.5 + 0.5 * cos(w * (platten - 1.0) * 6.2832), 14.0);
	float saum = smoothstep(0.8, 0.98, r) * smoothstep(1.0, 0.985, r);
	float innen = smoothstep(0.1, 0.3, r);
	float rand = smoothstep(0.0, 0.03, w) * smoothstep(1.0, 0.97, w);
	float welle = 0.5 + 0.5 * sin(r * 26.0 - TIME * 5.0);
	float schwach = mix(0.45 + 0.55 * step(0.35, zufall(vec2(floor(TIME * 22.0), zelle.x))), 1.0, smoothstep(0.0, 0.3, energie));
	float hell = (facette * 0.16 + linien * 0.22 + speiche * 0.25 * innen + saum * 0.9 + welle * 0.05) * schwach;
	hell += treffer * (0.6 + 0.6 * linien) + perfekt * 1.6 * (0.4 + saum + linien);
	// Aufbau von der Nabe nach außen
	float aufbau = smoothstep(r - 0.15, r, auf * 1.15);
	vec3 c = mix(farbe, vec3(1.0), clamp(treffer * 0.5 + perfekt + saum * 0.4, 0.0, 1.0));
	ALBEDO = c * hell * aufbau * innen * rand;
	ALPHA = 1.0;
}
