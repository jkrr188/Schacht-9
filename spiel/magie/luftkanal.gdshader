shader_type spatial;
// Schuss des Echos: ein flirrender Kanal in der Luft, in dem Asche mitgerissen wird. Ein kurzer, heller Stoß fliegt von a nach b, dahinter
// stehen Knoten wie in einer schwingenden Saite, die zu Staub zerfallen. Netz: Schussspur._band_zwischen (UV2.x = Anteil 0…1).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 farbe : source_color = vec3(0.75, 0.85, 1.0);
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float laenge = 1.0;
uniform float breite = 0.05;
uniform float leben = 1.0;
uniform float zufall = 0.0;
uniform float kraft = 1.0;
uniform float bilder = 1.0;      // Zahl der versetzten Nachbilder der Spur

varying float duenn;

void vertex() {
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 t = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 q = cross(t, normalize(-p));
	float l = length(q);
	q = l > 0.001 ? q / l : vec3(1.0, 0.0, 0.0);
	float w = breite * mix(0.3, 1.0, smoothstep(0.0, 3.0, UV2.x * laenge));
	float punkt = max(-p.z, 0.02) * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float mindest = punkt * 6.0;
	duenn = clamp(w / mindest, 0.3, 1.0);
	p += q * (UV.y * 2.0 - 1.0) * max(w, mindest);
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
	VERTEX = p;
}

float saite(float d, float x, float alt, float nr) {
	float n = textureLod(rauschen, vec2(x * 0.5 + nr * 0.37, zufall + nr * 0.21), 0.0).r;
	float welle = sin(x * (9.0 + nr * 2.0) - TIME * 40.0 + nr * 2.1);
	float hub = 0.12 + 0.30 * alt + nr * 0.12;
	float mitte = welle * hub * 0.5 + (n - 0.5) * hub;
	float dick = 0.05 + 0.20 * alt;
	return exp(-pow((d - mitte) / dick, 2.0)) * (0.35 + 0.65 * abs(cos(x * 4.5 + nr))) * (1.0 - 0.65 * alt);
}

void fragment() {
	float x = UV2.x * laenge;
	float d = UV.y * 2.0 - 1.0;
	float alt = 1.0 - leben;
	float kopf = alt * 5.0;                       // in der ersten Fünftel fliegt der Stoß die Bahn entlang
	float da = smoothstep(kopf, kopf - 0.06, UV2.x);
	float korn = texture(rauschen, vec2(x * 6.0 - alt * 0.6, UV.y * breite * 7.0 + zufall)).a;
	float a = saite(d, x, alt, 0.0);
	for (float i = 1.0; i < bilder; i += 1.0) {
		a += saite(d, x, alt, i) * smoothstep(0.12 * i, 0.12 * i + 0.1, alt) * (0.75 - 0.12 * i);
	}
	float staub = mix(1.0, smoothstep(0.35 + 0.35 * alt, 0.65 + 0.3 * alt, korn), 0.75 + 0.25 * alt);
	float stoss = exp(-pow((UV2.x - kopf) * laenge / 0.35, 2.0)) * exp(-d * d * 40.0) * step(kopf, 1.05);
	float rand = smoothstep(1.0, 0.6, abs(d)) * smoothstep(0.0, 0.02, UV2.x);
	ALBEDO = mix(vec3(0.16, 0.16, 0.17), mix(vec3(0.6), farbe, 0.5), smoothstep(0.35, 0.65, korn)) * (1.0 + 0.9 * leben * leben) + farbe * stoss * 3.0;
	ALPHA = clamp(a * staub * da * sqrt(leben) * 1.35 + stoss, 0.0, 1.0) * rand * duenn * kraft;
}
