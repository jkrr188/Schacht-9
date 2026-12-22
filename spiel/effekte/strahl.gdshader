shader_type spatial;
// Leuchtende Bahn: ein Band, das sich zum Betrachter dreht (Netz aus Effektwerk.band: Ort, Richtung in NORMAL, UV.x = Meter
// längs, UV.y = quer, UV2.x = Anteil 0…1, UV2.y = Breite). Heller, dünner Kern in einem weichen Hof in der Farbe des
// Strahls; Rauschen läuft den Strahl entlang und zerfasert ihn, wenn er stirbt (leben 1 → 0). Schmaler als ein Bildpunkt wird
// er nicht dünner, sondern dunkler, darum flimmert er in der Ferne nicht.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 farbe : source_color = vec3(0.6, 0.3, 1.0);
uniform vec3 kernfarbe : source_color = vec3(1.0);
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float breite = 0.05;     // halbe Breite mit Hof, Meter
uniform float kern = 0.14;       // Anteil des Kerns an der Breite
uniform float kraft = 6.0;       // Helligkeit des Kerns (über 1 überstrahlt)
uniform float hof = 0.8;         // Helligkeit des Hofs
uniform float unruhe = 0.5;      // wie stark Rauschen ihn zerfasert
uniform float lauf = 3.0;        // Meter je Sekunde, die das Rauschen wandert
uniform float korn = 0.9;        // Wiederholungen des Rauschens je Meter
uniform float leben = 1.0;       // 1 frisch, 0 weg
uniform float spitz = 0.0;       // 1: läuft an beiden Enden aus
uniform float schuss = -1.0;     // 0…1: nur ein Stück hinter diesem Anteil leuchtet (fliegendes Geschoss), sonst -1
uniform float stueck = 0.25;     // Länge dieses Stücks
uniform float zufall = 0.0;

varying float duenn;

void vertex() {
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 t = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 q = cross(t, normalize(-p));
	float l = length(q);
	q = l > 0.001 ? q / l : vec3(1.0, 0.0, 0.0);
	float w = breite * UV2.y * mix(1.0, 0.55, 1.0 - leben);
	float punkt = max(-p.z, 0.02) * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);   // abs: Vulkan dreht y um, sonst wird jede Bahn unsichtbar
	float mindest = punkt * 2.2;
	duenn = clamp(w / mindest, 0.0, 1.0);
	p += q * (UV.y * 2.0 - 1.0) * max(w, mindest);
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
	VERTEX = p;
}

void fragment() {
	float d = abs(UV.y * 2.0 - 1.0);
	vec2 o = vec2(UV.x * korn - TIME * lauf * korn, zufall);
	float r1 = texture(rauschen, o + vec2(0.0, UV.y * 0.07)).r;
	float r2 = texture(rauschen, o * vec2(2.7, 1.0) + vec2(0.37, UV.y * 0.23)).g;
	float n = mix(1.0, 0.35 + 0.9 * r1 + 0.5 * r2, unruhe);
	float seite = d + (r1 - 0.5) * 0.35 * unruhe;
	float k = exp(-pow(d / max(kern, 0.01), 2.0));
	float h = pow(clamp(1.0 - seite, 0.0, 1.0), 2.6);
	// Sterben: das Rauschen frisst Löcher hinein, der Kern zuletzt
	float rest = smoothstep(1.0 - leben - 0.18, 1.0 - leben + 0.18, r1 * 0.75 + r2 * 0.25 + 0.12);
	float a = mix(1.0, smoothstep(0.0, 0.12, UV2.x) * smoothstep(1.0, 0.8, UV2.x), spitz);
	if (schuss >= 0.0) {
		float ab = schuss - UV2.x;
		a *= smoothstep(-0.01, 0.0, ab) * pow(clamp(1.0 - ab / stueck, 0.0, 1.0), 1.5);
	}
	vec3 licht = kernfarbe * k * kraft * n + farbe * (h * hof * n + k * kraft * 0.35);
	ALBEDO = licht * leben * rest * a * duenn * COLOR.rgb;
}
