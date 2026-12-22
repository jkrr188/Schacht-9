shader_type spatial;
// Haut des Gesichts am Fenster der Riesenstube (riesenstube.gd): fahl, um das Auge gerötet, darunter tiefe Ringe, Poren und
// Furchen als Relief. Gerechnet im Raum des Modells (Mitte = Augapfel, Blick +z), damit Lider und Gesicht zusammenpassen.
render_mode specular_schlick_ggx;

uniform sampler2D form : filter_linear_mipmap_anisotropic, repeat_enable;    // haut_form.png
uniform vec3 fahl = vec3(0.52, 0.43, 0.375);
uniform vec3 rot = vec3(0.42, 0.14, 0.125);
uniform vec3 ringe = vec3(0.2, 0.11, 0.14);
uniform float kachel = 0.55;                // Wiederholungen je Modellmeter
uniform float relief = 0.55;

varying vec3 ort;
varying vec3 achse;

// Alle Farben hier sind sRGB-Zahlen und werden so verrechnet; Forward+ erwartet am Ende lineare, der
// Kompatibilitäts-Renderer (Sichtkontrolle ohne Grafikkarte) nicht. So sehen beide gleich aus.
vec3 am_ende(vec3 c, bool srgb) {
	return srgb ? c : pow(max(c, vec3(0.0)), vec3(2.2));
}

void vertex() {
	ort = VERTEX;
	achse = NORMAL;
}

void fragment() {
	vec2 uv = ort.xy * kachel + ort.z * vec2(0.17, 0.11);
	vec4 t = texture(form, uv);
	vec4 gross = texture(form, uv * 0.31 + 0.4);
	// Abstand zur Lidspalte, gestaucht: 1 = Lidkante
	float nah = length(vec2(ort.x / 1.42, ort.y / 0.78));
	float um = exp(-pow(max(nah - 0.95, 0.0) / 0.55, 2.0));
	float unten = exp(-pow((ort.y + 1.12 + 0.1 * ort.x * ort.x) / 0.34, 2.0)) * exp(-pow(ort.x / 1.5, 4.0));
	vec3 haut = fahl * (0.72 + 0.36 * t.r);
	haut = mix(haut, rot, clamp(0.1 + 0.3 * (gross.g - 0.4) + 0.5 * um * (0.55 + 0.6 * t.g), 0.0, 0.75));
	haut = mix(haut, ringe, clamp(unten * 0.6 + um * 0.12, 0.0, 0.7));
	haut *= 1.0 - 0.35 * gross.b;
	ALBEDO = haut * mix(0.35, 1.0, COLOR.r);
	ROUGHNESS = clamp(0.62 - 0.2 * t.r + 0.1 * gross.g - 0.14 * um, 0.2, 1.0);
	SPECULAR = 0.45;
	float e = 1.6 / 512.0;
	vec2 steil = vec2(texture(form, uv + vec2(e, 0.0)).r - texture(form, uv - vec2(e, 0.0)).r, texture(form, uv + vec2(0.0, e)).r - texture(form, uv - vec2(0.0, e)).r);
	vec3 n = normalize(normalize(achse) - vec3(steil * relief, 0.0));
	NORMAL = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(n, 0.0))).xyz);
	ALBEDO = am_ende(ALBEDO, OUTPUT_IS_SRGB);
}
