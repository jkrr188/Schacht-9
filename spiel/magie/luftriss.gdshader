shader_type spatial;
// Spur der Singularität: ein dünner Riss in der Luft. Innen ist nichts (fast schwarz), der Saum franst violett aus; dann schließt er sich
// von der Mündung her wie eine Naht, auf der noch kurz die Stiche glühen. Netz: Schussspur._einheitsband (UV2.x = Anteil 0…1).
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 farbe : source_color = vec3(0.62, 0.3, 1.0);
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float laenge = 1.0;      // Meter
uniform float breite = 0.05;     // halbe Breite mit Saum, Meter
uniform float leben = 1.0;       // 1 offen, 0 zugenäht
uniform float zufall = 0.0;
uniform float kraft = 1.0;

varying float duenn;

void vertex() {
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 t = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 q = cross(t, normalize(-p));
	float l = length(q);
	q = l > 0.001 ? q / l : vec3(1.0, 0.0, 0.0);
	float w = breite * mix(0.35, 1.0, smoothstep(0.0, 3.5, UV2.x * laenge));   // an der Mündung, dicht vor dem Auge, schmal
	float punkt = max(-p.z, 0.02) * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float mindest = punkt * 5.0;
	duenn = clamp(w / mindest, 0.25, 1.0);
	p += q * (UV.y * 2.0 - 1.0) * max(w, mindest);
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
	VERTEX = p;
}

void fragment() {
	float x = UV2.x * laenge;
	float d = UV.y * 2.0 - 1.0;
	float n1 = texture(rauschen, vec2(x * 0.30, zufall)).r;
	float n2 = texture(rauschen, vec2(x * 1.1 + 0.3, zufall + 0.37)).r;
	float n3 = texture(rauschen, vec2(x * 0.9 + 0.6, zufall + 0.7 + UV.y * 0.10)).g;
	float mitte = (n1 - 0.5) * 0.7 + (n2 - 0.5) * 0.22;
	float ab = abs(d - mitte);
	// zu: 0 noch offen, 1 zugenäht; läuft von der Mündung zum Ziel
	float zu = smoothstep(0.0, 0.22, (1.0 - leben) * 1.3 - UV2.x - (n2 - 0.5) * 0.12);
	float dick = (0.07 + 0.30 * n2 * n2 + 0.10 * n1) * (1.0 - zu);
	float kern = 1.0 - smoothstep(dick * 0.75, dick + 0.02, ab);
	kern *= step(0.012, dick);
	float weg = max(ab - dick, 0.0);
	float fransen = pow(smoothstep(0.35, 0.95, n3), 1.6);
	float saum = (exp(-weg * 26.0) * 0.9 + exp(-weg * 7.0) * fransen * 0.8) * (1.0 - zu);
	float stich = smoothstep(0.62, 0.8, texture(rauschen, vec2(x * 7.0, zufall + 0.1)).r);
	float naht = exp(-ab * ab * 500.0) * zu * (1.0 - smoothstep(0.35, 0.95, (1.0 - leben) * 1.3 - UV2.x)) * (0.25 + 2.2 * stich);
	float rand = smoothstep(1.0, 0.7, abs(d)) * smoothstep(0.0, 0.01, UV2.x);
	vec3 hell = mix(farbe, vec3(1.0), 0.4) * (exp(-weg * 90.0) * (1.0 - zu) * 1.8 + naht * 1.6);
	ALBEDO = (farbe * farbe * saum * 3.0 + hell) * (1.0 - kern) * rand * kraft * duenn * smoothstep(0.0, 0.15, leben);
	ALPHA = clamp(kern * 0.97 + exp(-weg * 9.0) * 0.35 * (1.0 - zu), 0.0, 1.0) * rand * duenn;
	PREMUL_ALPHA_FACTOR = 1.0;
}
