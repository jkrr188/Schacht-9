shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
// Blick durch die Helmkamera (ui/linse.gd): Randabfall der Linse und Sensorrauschen. Liest den Bildschirm nicht
// (keine Kopie des Bildes, kostet fast nichts): Helles Korn kommt dazu, dunkles Korn und der Rand nehmen Licht weg.
uniform float rauschen = 0.02;
uniform float rand = 0.5;
uniform float seiten = 1.7778;   // Breite / Höhe
uniform float takt = 0.0;        // wechselt 30-mal je Sekunde: neues Korn

float korn(vec2 k) {
	return fract(sin(dot(k, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(vec2(p.x * seiten, p.y)) / length(vec2(seiten, 1.0));   // 1 in den Ecken
	float abfall = pow(smoothstep(0.38, 1.05, r), 1.6) * rand;
	vec2 k = floor(FRAGCOORD.xy) + vec2(takt * 17.13, takt * 41.7);   // je Bildpunkt: feines Korn, keine Klötzchen
	float n = (korn(k) + korn(k + 0.37) - 1.0) * rauschen;   // etwa glockenförmig um 0
	COLOR = vec4(vec3(max(n, 0.0)), clamp(abfall + max(-n, 0.0), 0.0, 1.0));
}
