shader_type spatial;
// Das Riesenauge am Fenster der Riesenstube (riesenauge.gd): Iris mit Fasern, Pupille, die sich weitet, nasse Lederhaut mit
// Äderchen und ein Fensterreflex auf der Hornhaut. Gerechnet im Raum des Augapfels, Blickrichtung +z.
render_mode specular_schlick_ggx;

uniform sampler2D form : filter_linear_mipmap, repeat_enable;     // fleisch_form.png: A und G sind Äderchen
uniform float pupille = 0.42;               // Anteil der Iris
uniform float iris_weite = 0.42;            // Halbwinkel der Iris (rad)
uniform vec3 iris_aussen = vec3(0.27, 0.33, 0.31);
uniform vec3 iris_innen = vec3(0.78, 0.5, 0.16);
uniform vec3 weiss = vec3(0.72, 0.66, 0.56);
uniform float glimmen = 0.3;                // die Iris leuchtet schwach von selbst
uniform vec3 reflex_nach = vec3(0.25, 0.42, -0.87);    // Richtung (Welt), in der die Lampe im Auge steht

varying vec3 richtung;
varying vec3 im_raum;                       // Richtung, die sich nicht mitdreht: für den Schatten der Lider

float zufall(vec2 p) { return fract(sin(dot(p, vec2(41.31, 289.17))) * 43758.5453); }

float rausch(vec2 p, float rund) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float x1 = mod(i.x + 1.0, rund);
	i.x = mod(i.x, rund);
	return mix(mix(zufall(i), zufall(vec2(x1, i.y)), f.x), mix(zufall(i + vec2(0.0, 1.0)), zufall(vec2(x1, i.y + 1.0)), f.x), f.y);
}

// Alle Farben hier sind sRGB-Zahlen und werden so verrechnet; Forward+ erwartet am Ende lineare, der
// Kompatibilitäts-Renderer (Sichtkontrolle ohne Grafikkarte) nicht. So sehen beide gleich aus.
vec3 am_ende(vec3 c, bool srgb) {
	return srgb ? c : pow(max(c, vec3(0.0)), vec3(2.2));
}

void vertex() {
	richtung = VERTEX;
	im_raum = mat3(MODEL_MATRIX) * VERTEX;
}

void fragment() {
	vec3 d = normalize(richtung);
	float winkel = acos(clamp(d.z, -1.0, 1.0));
	float r = winkel / iris_weite;
	float um = atan(d.y, d.x) / 6.28318 + 0.5;
	// Fasern: feines Rauschen über den Winkel, nach außen gezogen, in zwei Lagen
	float faser = rausch(vec2(um * 90.0, r * 2.6), 90.0) * 0.55 + rausch(vec2(um * 220.0 + r * 3.0, r * 4.0), 220.0) * 0.45;
	float krause = rausch(vec2(um * 34.0, 3.0), 34.0);
	float p = pupille * (1.0 + (krause - 0.5) * 0.05);
	float t = clamp((r - p) / max(1.0 - p, 0.05), 0.0, 1.0);
	vec3 iris = mix(iris_innen, iris_aussen, smoothstep(0.08, 0.5, t + (faser - 0.5) * 0.5));
	iris *= 0.35 + 1.1 * faser * faser + 0.25 * smoothstep(0.32, 0.2, abs(t - 0.24) + (krause - 0.5) * 0.12);
	iris *= 1.0 - 0.82 * smoothstep(0.72, 1.0, t);              // dunkler Ring am Rand
	iris *= smoothstep(0.0, 0.1, t);
	float ist_iris = 1.0 - smoothstep(0.97, 1.05, r);
	// Lederhaut: gelblich, zu den Winkeln hin rot und voller Äderchen, die auf die Iris zulaufen
	vec2 ebene = d.xy * 0.62 + 0.5;
	vec4 f = texture(form, ebene * 1.25);
	vec4 f2 = texture(form, ebene * 2.6 + 0.3);
	float rand = smoothstep(1.15, 2.6, r);
	float ader = clamp(f.g * 0.9 + f.a * 0.8 + f2.a * 0.7 * rand, 0.0, 1.0);
	vec3 leder = weiss * mix(vec3(1.0), vec3(0.8, 0.5, 0.42), rand * 0.75);
	leder = mix(leder, vec3(0.44, 0.05, 0.03), ader * (0.3 + 0.7 * rand));
	leder *= 1.0 - 0.3 * exp(-pow((r - 1.02) / 0.1, 2.0));
	// die Lider beschatten den Augapfel, oben stärker als unten
	vec3 lage = normalize(im_raum);
	float schatten = mix(1.0, 0.16, smoothstep(0.1, 0.5, lage.y)) * mix(1.0, 0.45, smoothstep(0.24, 0.5, -lage.y)) * mix(1.0, 0.4, smoothstep(0.5, 0.9, abs(lage.x)));
	leder *= schatten;
	iris *= mix(schatten, 1.0, 0.3);
	ALBEDO = mix(leder, iris, ist_iris);
	ROUGHNESS = mix(0.16, 0.05, ist_iris);
	SPECULAR = 0.75;
	EMISSION = iris * ist_iris * glimmen;
	// Reflex der Lampe: ein Fensterkreuz, das auf der nassen Hornhaut steht, egal wohin das Auge blickt
	vec3 spiegel = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	vec3 z = normalize(reflex_nach);
	vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), z));
	vec3 y = cross(z, x);
	vec2 q = vec2(dot(spiegel, x), dot(spiegel, y));
	float kasten = smoothstep(0.24, 0.2, abs(q.x)) * smoothstep(0.3, 0.26, abs(q.y)) * step(0.0, dot(spiegel, z));
	kasten *= smoothstep(0.015, 0.035, abs(q.x)) * smoothstep(0.015, 0.035, abs(q.y - 0.06));
	EMISSION += vec3(1.0, 0.82, 0.55) * kasten * 0.75;
	ALBEDO = am_ende(ALBEDO, OUTPUT_IS_SRGB);
	EMISSION = am_ende(EMISSION, OUTPUT_IS_SRGB);
}
