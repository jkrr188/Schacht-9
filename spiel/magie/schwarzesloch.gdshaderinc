// Ein schwarzes Loch, durch das das Licht wirklich gebogen läuft (magie/sogloch.gd, Sogloch.bild): Jeder Bildpunkt schickt einen Strahl
// los, der in wenigen Schritten um das Loch fällt. Darum steht die Scheibe dahinter als Bogen über und unter der Kugel, und am Rand des
// Schattens brennt der Photonenring. Netz: Kugel mit Radius 1 um das Loch, nur ihre Rückseite wird gezeichnet (man darf hineinlaufen).
// Längen in Horizontradien: 1 = Horizont, 2,6 = sichtbarer Schatten, SCHEIBE = Akkretionsscheibe, WEITE = Rand der Kugel.

#define SCHRITTE 30
#define WEITE 11.0
#define SCHATTEN 2.598

uniform vec3 farbe : source_color = vec3(0.62, 0.3, 1.0);
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform sampler2D tiefe : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec2 scheibe = vec2(2.9, 9.4);
uniform float hell = 1.0;        // Helligkeit der Scheibe
uniform float tempo = 1.0;
uniform float dunkel = 0.8;      // wie sehr das Loch das Licht ringsum schluckt
uniform float zufall = 0.0;

varying vec3 ecke;               // im Raum des Lochs
varying flat vec3 auge;
varying flat vec3 achse;         // der Scheibe: immer schräg zum Betrachter, sonst sähe man sie oft nur als Strich

void vertex() {
	ecke = VERTEX * WEITE;
	auge = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz * WEITE;
	vec3 zu = normalize(vec3(auge.x, 0.0, auge.z) + vec3(1e-4));
	float s = sin(TIME * 0.7 + zufall * 9.0) * 0.06;
	achse = normalize(vec3(0.0, 1.0, 0.0) + zu * (0.27 + s) + vec3(zu.z, 0.0, -zu.x) * (0.36 - s) * (zufall < 0.5 ? 1.0 : -1.0));
}

// Gas an einer Stelle der Scheibe: rgb Licht, a Deckung. v = Richtung des Lichts, das wir sehen
vec4 gas(vec3 x, float r, vec3 v, vec3 t, vec3 b, float bildpunkt) {
	float w = atan(dot(x, b), dot(x, t)) / TAU;
	float z = TIME * tempo;
	float l = log(r);
	float stufe = log2(max(bildpunkt * 512.0, 0.001));   // Mipmap nach der Größe im Bild, sonst flimmert das Gas in der Ferne
	// lange Fäden in Laufrichtung: innen schnell, außen träge, zur Mitte hin aufgewickelt
	float n1 = textureLod(rauschen, vec2(w * 1.0 - z * 0.33 + l * 0.9, r * 0.16 + zufall), max(stufe - 2.6, 0.0)).r;
	float n2 = textureLod(rauschen, vec2(w * 2.0 - z * 0.42 + l * 1.5 + 0.4, r * 0.42 - z * 0.03), max(stufe - 1.4, 0.0)).g;
	float n3 = textureLod(rauschen, vec2(w * 3.0 - z * 0.95 + l * 2.0, r * 0.95 + 0.6), max(stufe - 0.4, 0.0)).r;
	float k = (r - scheibe.x) / (scheibe.y - scheibe.x);
	float faden = clamp(n1 * 0.50 + n2 * 0.28 + n3 * mix(0.42, 0.24, k), 0.0, 1.0);
	float dichte = smoothstep(0.26 + 0.24 * k, 0.74 + 0.10 * k, faden) * smoothstep(0.0, 0.06, k) * smoothstep(1.0, 0.5, k);
	float heiss = pow(scheibe.x / r, 1.5);
	vec3 licht = mix(farbe * farbe * 1.3, vec3(1.9, 0.42, 0.17), smoothstep(0.14, 0.42, heiss));
	licht = mix(licht, vec3(5.6, 2.9, 1.25), smoothstep(0.42, 0.95, heiss));
	// die Seite, die auf uns zu rast, leuchtet heller
	float zu = dot(normalize(cross(achse, x)), -normalize(v)) * 0.62 / sqrt(max(r - 1.0, 0.5));
	licht *= pow(1.0 / (1.0 - zu), 3.2);
	return vec4(licht * dichte * (0.10 + 2.3 * faden * faden * faden) * hell, dichte * 0.85);
}

// licht: Licht der Scheibe und des Rings, deckt: wie viel vom Bild dahinter fehlt, aus: Ort und Richtung, in der der Strahl das Loch
// verlässt, biegen: wie sehr er abgelenkt wurde (0 … 1)
void loch(mat4 lage, mat4 projektion_zurueck, vec2 schirm_uv, out vec3 licht, out float deckt, out vec3 aus_ort, out vec3 aus_weg, out float biegen) {
	vec4 s = projektion_zurueck * vec4(schirm_uv * 2.0 - 1.0, texture(tiefe, schirm_uv).r, 1.0);
	float szene = s.z / s.w;
	vec4 zeile = vec4(lage[0].z, lage[1].z, lage[2].z, 0.0) / WEITE;   // Tiefe eines Punkts im Raum des Lochs
	float grund = lage[3].z;
	vec3 v = normalize(ecke - auge);
	// Eintritt in die Kugel (oder das Auge, wenn es darin steht)
	float m = dot(auge, v);
	float q = m * m - dot(auge, auge) + WEITE * WEITE;
	vec3 p = auge + v * max(-m - sqrt(max(q, 0.0)), 0.0);
	vec3 dreh = cross(p, v);
	float h2 = dot(dreh, dreh);
	float b = sqrt(h2);
	float saum = max(fwidth(b), 0.01);      // ein Bildpunkt in Horizontradien
	vec3 t = normalize(cross(achse, vec3(0.31, 0.2, 0.93)));
	vec3 bi = cross(achse, t);
	licht = vec3(0.0);
	float durch = 1.0;
	int bilder = 0;                        // die dritte Umrundung wäre dünner als ein Bildpunkt und flimmert nur
	for (int i = 0; i < SCHRITTE; i++) {
		float r2 = dot(p, p);
		float r = sqrt(r2);
		if (r < 1.0 || (r > WEITE * 1.02 && dot(p, v) > 0.0)) {
			break;
		}
		float ds = clamp(r * 0.2, 0.12, 1.6);
		v -= 1.5 * h2 * p / (r2 * r2 * r) * ds;
		vec3 n = p + v * ds;
		float s0 = dot(p, achse);
		float s1 = dot(n, achse);
		if (s0 * s1 < 0.0 && bilder < 2) {
			bilder++;
			vec3 x = mix(p, n, s0 / (s0 - s1));
			float rx = length(x);
			if (rx > scheibe.x && rx < scheibe.y) {
				float frei = smoothstep(-0.02, 0.05, dot(zeile.xyz, x) + grund - szene);
				vec4 g = gas(x, rx, v, t, bi, saum) * frei;
				licht += g.rgb * durch;
				durch *= 1.0 - g.a;
			}
		}
		p = n;
	}
	float frei = smoothstep(-0.05, 0.12, grund - szene);
	float schatten = 1.0 - smoothstep(SCHATTEN - saum, SCHATTEN + saum, b);
	float ring = b > SCHATTEN - saum ? exp(-max(b - SCHATTEN, 0.0) * 13.0) : 0.0;
	float flackern = 0.75 + 0.5 * textureLod(rauschen, vec2(atan(dreh.y, dreh.x) * 0.16 + TIME * 0.21, zufall), 1.0).r;
	licht += mix(vec3(2.4, 1.6, 1.3), farbe * 2.2, 0.35) * ring * (1.0 - schatten) * durch * frei * flackern * hell * 1.5;
	float finster = max(schatten, dunkel * exp(-max(b - SCHATTEN, 0.0) * 0.62) * smoothstep(WEITE * 0.97, WEITE * 0.6, b)) * frei;
	deckt = 1.0 - durch * (1.0 - finster);
	aus_ort = p;
	aus_weg = v;
	biegen = smoothstep(WEITE * 0.93, SCHATTEN * 1.6, b) * frei * (1.0 - schatten);
}
