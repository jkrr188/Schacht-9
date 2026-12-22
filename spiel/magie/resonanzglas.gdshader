shader_type spatial;
// Glas der Resonatoren und Ausbauteile: dunkel getönter, glatter Körper, in dem Plasma steht. Der Kern leuchtet dort, wo man tief
// hineinsieht, zum Rand hin wird es satt und dunkel, darum bleibt jede Röhre als Glas lesbar und brennt nicht zu Weiß aus.
// Undurchsichtig gezeichnet (kein Sortieren, kaum Kosten), die Tiefe ist gerechnet: Das Rauschen liegt hinter der Oberfläche.
// art wie in befall.gdshaderinc: 0 wirbelt, 1 zuckt, 2 schwingt, 3 steigt, 4 pocht, 5 tickt.
render_mode cull_back;

uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform vec3 farbe : source_color = vec3(0.62, 0.3, 1.0);
uniform int art = 0;
uniform float kraft = 1.0;      // Leuchtkraft in Ruhe
uniform float stoss = 0.0;      // Schuss: 1 frisch
uniform float dichte = 9.0;     // Wirbel je Einheit des Netzes
uniform float klar = 0.0;       // 1: Kristall mit Facetten (heller am Grat, dunkler Kern)

varying vec3 ort;
varying vec3 normale;

void vertex() {
	ort = VERTEX;
	normale = NORMAL;
}

void fragment() {
	vec3 n = normalize(normale);
	vec3 v = normalize((inverse(MODEL_MATRIX) * vec4(INV_VIEW_MATRIX[3].xyz, 1.0)).xyz - ort);
	float c = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 p = (ort - v * 0.035) * dichte;
	vec3 a = abs(n);
	vec2 uv = a.y > max(a.x, a.z) ? p.xz : (a.x > a.z ? p.zy : p.xy);
	float t = TIME;
	float gang = 1.0;
	vec2 lauf = vec2(t * 0.11, -t * 0.07);
	if (art == 1) {
		lauf = vec2(floor(t * 17.0) * 0.37, 0.0);
		gang = 0.55 + 0.75 * step(0.55, fract(sin(floor(t * 23.0) * 12.9898) * 43758.5453));
	} else if (art == 2) {
		lauf = vec2(sin(t * 31.0), cos(t * 27.0)) * 0.006;
		gang = 0.8 + 0.3 * sin(t * 2.6 + ort.x * 40.0);
	} else if (art == 3) {
		lauf = vec2(0.0, t * 0.05);
		gang = 0.75 + 0.35 * sin(t * 1.1 + ort.x * 12.0);
	} else if (art == 4) {
		float h = fract(t * 1.15 - ort.x * 0.25);
		gang = 0.45 + exp(-pow((h - 0.12) / 0.05, 2.0)) + 0.6 * exp(-pow((h - 0.34) / 0.06, 2.0));
		lauf = vec2(t * 0.2, 0.0);
	} else if (art == 5) {
		float s = fract(t * 2.0);
		gang = 0.6 + 0.8 * exp(-s * 7.0);
		lauf = vec2(floor(t * 2.0) * 0.21, 0.0);
	}
	float r1 = texture(rauschen, uv * 0.23 + lauf).r;
	float r2 = texture(rauschen, uv * 0.61 - lauf * 1.7 + r1 * 0.12).g;
	float faden = smoothstep(0.35, 0.95, r1 * 0.6 + r2 * 0.6);
	float tiefe = mix(pow(c, 1.6), 0.35 + 0.65 * pow(1.0 - c, 2.0), klar);
	float glut = kraft * gang * tiefe * (0.10 + 1.15 * faden * faden) + stoss * tiefe * (0.5 + faden);
	vec3 satt = farbe * farbe;
	EMISSION = satt * glut * 1.5 + mix(farbe, vec3(1.0), 0.6) * pow(max(glut - 0.55, 0.0), 2.0) * 0.9 + satt * pow(1.0 - c, 4.0) * 0.18 * kraft;
	ALBEDO = farbe * 0.035;
	METALLIC = 0.0;
	ROUGHNESS = 0.07;
	SPECULAR = 0.75;
}
