shader_type spatial;
// Fleisch und Fels der Herzkammer (herzkammer.gd): dreiseitig in Weltkoordinaten, damit die Haut über Wände, Boden und
// Modelle nahtlos läuft. Muskelstränge und Gruben kommen als Relief aus fleisch_normal, die Adern leuchten im Puls:
// puls = Helligkeit des Schlags (0 bis 1), welle = wie weit (Meter) er schon vom Herzen weggelaufen ist. Beides setzt
// der Herzschlag (herzschlag.gd). lokal = 1: im Raum des Modells statt der Welt (das Herz, das sich beim Schlagen dehnt).
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D form : filter_linear_mipmap_anisotropic, repeat_enable;      // R Höhe, G Adern, B Glanz, A Äderchen
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_enable;    // Normalen (OpenGL)
uniform sampler2D stein : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;

uniform float kachel = 4.0;                   // Meter je Kachel
uniform vec3 tief = vec3(0.15, 0.03, 0.032);     // Farbe in den Furchen …
uniform vec3 hoch = vec3(0.5, 0.19, 0.16);        // … und auf den Strängen
uniform vec3 glut = vec3(1.0, 0.2, 0.045);
uniform float leuchten = 2.2;                 // Glut der Adern
uniform float ruhe = 0.22;                    // so viel davon glimmt zwischen den Schlägen
uniform float relief_staerke = 1.1;
uniform float fels = 0.5;                     // Anteil Fels (0 keiner, 1 fast nur)
uniform float nass = 1.0;
uniform float schein = 0.0;                   // Glut, die von innen durch die Haut scheint (Herz)
uniform float sack = 0.0;                     // 1: Glut nur in der Mitte, zum Rand dunkel (Kokon)
uniform float lokal = 0.0;

uniform vec3 herz = vec3(0.0);                // Ort des Herzens (Welt)
uniform float puls = 0.0;
uniform float welle = 0.0;
uniform float zucken = 0.0;                   // Dehnung der Oberfläche im Schlag (Meter)

uniform float atem = 0.0;                     // der Raum atmet: so weit hebt sich die Haut (Meter)

varying vec3 ort;
varying vec3 norm;
varying float weg;

// Alle Farben hier sind sRGB-Zahlen und werden so verrechnet; Forward+ erwartet am Ende lineare, der
// Kompatibilitäts-Renderer (Sichtkontrolle ohne Grafikkarte) nicht. So sehen beide gleich aus.
vec3 am_ende(vec3 c, bool srgb) {
	return srgb ? c : pow(max(c, vec3(0.0)), vec3(2.2));
}

void vertex() {
	if (zucken > 0.0) {
		// der Schlag läuft von oben (Vorhöfe) nach unten (Spitze)
		VERTEX += NORMAL * zucken * puls * (0.55 + 0.45 * sin(VERTEX.y * 2.6 + welle));
	}
	if (atem > 0.0) {
		vec3 hier = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		VERTEX += NORMAL * atem * sin(TIME * 1.1 + hier.x * 0.55 + hier.y * 0.3);
	}
	vec3 welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ort = mix(welt, VERTEX, lokal);
	norm = normalize(mix((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz, NORMAL, lokal));
	weg = distance(welt, herz);
}

void fragment() {
	vec3 p = ort / kachel;
	vec3 n = normalize(norm);
	vec3 g = pow(abs(n), vec3(5.0));
	g /= g.x + g.y + g.z;
	vec2 ux = p.zy * vec2(1.0, -1.0) + vec2(0.37, 0.11);
	vec2 uy = p.xz;
	vec2 uz = p.xy * vec2(1.0, -1.0) + vec2(0.13, 0.71);
	vec4 f = texture(form, ux) * g.x + texture(form, uy) * g.y + texture(form, uz) * g.z;
	vec3 rx = texture(relief, ux).xyz * 2.0 - 1.0;
	vec3 ry = texture(relief, uy).xyz * 2.0 - 1.0;
	vec3 rz = texture(relief, uz).xyz * 2.0 - 1.0;

	// Fels bricht in großen Flecken durch: grobes Rauschen aus derselben Karte, viel größer gelesen
	float fleck = texture(form, p.xz * 0.23 + p.y * 0.17).b * 0.6 + texture(form, p.zy * 0.31 + 0.4).b * 0.6;
	float felsig = smoothstep(1.02 - fels * 0.75, 1.22 - fels * 0.75, fleck + (f.r - 0.5) * 0.5) * step(0.001, fels);
	vec3 st = 0.4 * (texture(stein, ux * 1.4).rgb * g.x + texture(stein, uy * 1.4).rgb * g.y + texture(stein, uz * 1.4).rgb * g.z);

	float s = relief_staerke * mix(1.0, 0.75, felsig);
	// Relief auf die drei Seiten legen (Neigung addieren) und zurück in den Raum der Kamera
	vec3 neig = vec3(0.0);
	neig += g.x * vec3(0.0, rx.y, rx.x) * s;
	neig += g.y * vec3(ry.x, 0.0, -ry.y) * s;
	neig += g.z * vec3(rz.x, rz.y, 0.0) * s;
	vec3 nn = normalize(n + neig);
	if (lokal > 0.5) {
		NORMAL = normalize((VIEW_MATRIX * (MODEL_MATRIX * vec4(nn, 0.0))).xyz);
	} else {
		NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}

	float h = smoothstep(0.12, 0.9, f.r);
	vec3 haut = mix(tief, hoch, h * h * 0.85 + 0.1 * h);
	haut = mix(haut, haut * vec3(0.55, 0.5, 0.62), smoothstep(0.35, 0.75, f.b) * 0.5);        // bläuliche Stellen
	vec3 grund = mix(haut, st * vec3(1.12, 0.98, 1.0) * (0.35 + 0.85 * h), felsig);
	float dunkel = COLOR.r;                   // gebackene Verdeckung der Modelle
	ALBEDO = grund * dunkel;
	ROUGHNESS = clamp(mix(mix(0.62, 0.2, f.b * nass), 0.85, felsig * 0.8), 0.08, 1.0);
	SPECULAR = mix(0.62, 0.3, felsig);
	AO = mix(0.55, 1.0, h) * dunkel;

	// Puls: Der Schlag läuft als Welle vom Herzen durch die Adern, dahinter klingt er aus
	float dahinter = welle - weg;
	float front = exp(-pow(max(-dahinter, 0.0) * 1.7, 2.0)) * exp(-max(dahinter, 0.0) * 0.34);
	float schlag = ruhe + (1.0 - ruhe) * clamp(front, 0.0, 1.0);
	float nah = 0.55 + 0.75 * exp(-weg * 0.16);
	float ader = f.g * f.g * 1.0 + f.a * 0.5 * (0.35 + 0.65 * front);
	ader *= mix(1.0, 0.7, felsig);
	vec3 farbe = mix(glut * vec3(0.8, 0.45, 0.6), glut + vec3(0.0, 0.16, 0.05), clamp(ader * schlag * 1.4, 0.0, 1.0));
	vec3 licht = farbe * ader * leuchten * schlag * nah;
	// feuchter Saum im Gegenlicht und Glut von innen
	float saum = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	licht += glut * saum * 0.035 * nass * dunkel * (0.5 + schlag);
	licht += glut * schein * (0.25 + 0.75 * puls) * (0.25 + 0.75 * smoothstep(0.7, 0.2, f.r)) * (1.0 - 0.6 * saum);
	licht *= mix(1.0, 0.1 + 0.9 * exp(-pow(length(vec2(ort.x / 0.5, (ort.y - 1.45) / 0.92)), 4.0) * 1.9), sack);
	EMISSION = licht * mix(0.6, 1.0, dunkel);
	ALBEDO = am_ende(ALBEDO, OUTPUT_IS_SRGB);
	EMISSION = am_ende(EMISSION, OUTPUT_IS_SRGB);
}
