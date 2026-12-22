shader_type spatial;
// Rauchfahne hinter einem glühenden Splitter: ein Band entlang der Flugbahn (Effektwerk.band), das dort entsteht, wo der Splitter
// gerade vorbeikam, sich aufbläht, steigt und im Rauschen zerfasert. Der Kopf glüht und kühlt aus. Rauch wird von den Lampen
// beleuchtet. zeit läuft in Sekunden, flug = Dauer des Flugs. Knall.fahnen, Sonderbild.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;

uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform vec3 farbe : source_color = vec3(0.3, 0.29, 0.27);
uniform vec3 glut_farbe : source_color = vec3(1.0, 0.36, 0.08);
uniform float glut = 6.0;
uniform float zeit = 0.0;
uniform float flug = 0.8;
uniform float breite = 0.05;     // halbe Breite nach einer Sekunde etwa das Dreifache
uniform float deckung = 0.6;
uniform float schwund = 1.7;     // je höher, desto schneller verweht er
uniform float korn = 1.3;
uniform float zufall = 0.0;

varying float alter;

void vertex() {
	alter = zeit - UV2.x * flug;
	float a = max(alter, 0.0);
	vec3 welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wirbel = textureLod(rauschen, vec2(UV.x * 0.21 + zufall, a * 0.13 + zufall), 2.0).rgb - 0.5;
	welt += wirbel * a * 0.5 + vec3(0.0, a * 0.16, 0.0);
	vec3 p = (VIEW_MATRIX * vec4(welt, 1.0)).xyz;
	vec3 t = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 q = cross(t, normalize(-p));
	float l = length(q);
	q = l > 0.001 ? q / l : vec3(1.0, 0.0, 0.0);
	p += q * (UV.y * 2.0 - 1.0) * breite * UV2.y * (0.3 + 2.2 * sqrt(a));
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
	VERTEX = p;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	if (alter < 0.0) {
		discard;
	}
	float d = abs(UV.y * 2.0 - 1.0);
	float r1 = texture(rauschen, vec2(UV.x * korn + zufall, UV.y * 0.22 + alter * 0.07)).r;
	float r2 = texture(rauschen, vec2(UV.x * korn * 2.6 - alter * 0.2, UV.y * 0.5 + zufall)).g;
	float n = r1 * 0.6 + r2 * 0.4;
	float form = smoothstep(1.0, 0.15, d + (n - 0.5) * 0.9);
	float rest = smoothstep(0.0, 0.5, n + 0.55 - alter * schwund * 0.45);
	float kopf = exp(-alter * 34.0) * smoothstep(0.75, 0.0, d);
	float tief = smoothstep(0.12, 0.6, -VERTEX.z);
	ALBEDO = farbe * (0.7 + 0.5 * r2);
	ALPHA = clamp(form * rest * deckung * exp(-alter * schwund) * smoothstep(0.0, 0.05, alter) + kopf, 0.0, 1.0) * tief * smoothstep(1.0, 0.94, UV2.x);
	EMISSION = glut_farbe * glut * (kopf + 0.025 * exp(-alter * 16.0) * form) * exp(-zeit * 1.4);
	NORMAL = vec3(0.0, 0.0, 1.0);
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += (0.45 + 0.35 * clamp(LIGHT.z, 0.0, 1.0)) * ATTENUATION * LIGHT_COLOR / PI;
}
