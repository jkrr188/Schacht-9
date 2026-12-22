shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Die Wirklichkeit reißt (kolonie/riss.gd): liest das fertige 3D-Bild und verzieht es. Alle Regler stehen in riss.gd;
// ohne Regler (alles 0) kommt das Bild unverändert heraus.
//   sog    das Bild fällt verdreht in seine Mitte, die Ränder falten sich spiegelnd nach, eine Blende zieht zu
//   lid    1 = Augen offen; darunter liegen Lider über dem Bild, dahinter doppelt und unscharf
//   traum  Schwimmen am Rand, zarte Farbsäume, kühler; die Mitte bleibt ruhig
//   ruck   kurzer Stoß (Vorzeichen = Richtung)
//   ruhig  1 = ohne Bewegung: nur abdunkeln und Farbe
uniform sampler2D bild : hint_screen_texture, repeat_disable, filter_linear;
uniform float sog = 0.0;
uniform float lid = 1.0;
uniform float dunkel = 0.0;
uniform float traum = 0.0;
uniform float ruck = 0.0;
uniform float ruhig = 0.0;
uniform float takt = 0.0;        // Spielzeit in Sekunden, läuft bei 100 · TAU rund (Tempi unten mit zwei Stellen)
uniform float seiten = 1.7778;   // Breite / Höhe
uniform vec3 saum : source_color = vec3(0.27, 0.92, 0.85);   // Türkis von Schacht 09
const int PROBEN = 10;

float zufall(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

// Rauschen rund um den Kreis: a in Umdrehungen, zacken = ganze Zahl (kein Sprung an der Naht)
float rundrauschen(float a, float zacken, float saat) {
	float x = fract(a) * zacken;
	float i = floor(x);
	float f = smoothstep(0.0, 1.0, fract(x));
	return mix(zufall(i + saat), zufall(mod(i + 1.0, zacken) + saat), f);
}

vec2 drehen(vec2 p, float w) {
	float c = cos(w);
	float s = sin(w);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

// Ort um die Mitte (Höhe −0,5 … 0,5) → Farbe; außerhalb spiegelt sich das Bild
vec3 holen(vec2 p) {
	vec2 uv = p / vec2(seiten, 1.0) + 0.5;
	uv = 1.0 - abs(mod(uv, 2.0) - 1.0);
	return textureLod(bild, uv, 0.0).rgb;
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(seiten, 1.0);
	float ecke = 0.5 * length(vec2(seiten, 1.0));
	float r = length(p) / ecke;                      // 1 in den Ecken
	float rand = smoothstep(0.3, 1.0, r);            // die Mitte (Fadenkreuz) bleibt unberührt
	float bewegt = 1.0 - ruhig;
	vec3 farbe;
	if (sog > 0.001 && bewegt > 0.5) {
		// Strudel: innen dreht es sich stärker, nach außen reißt das Bild in Farben auf
		float w = sog * (0.4 + 2.6 * exp(-r * 2.2));
		vec3 summe = vec3(0.0);
		vec3 gewicht = vec3(0.0);
		float korn = fract(52.9829 * fract(dot(FRAGCOORD.xy, vec2(0.0671106, 0.0058372))));   // verwischt die Stufen der Proben
		for (int i = 0; i < PROBEN; i++) {
			float t = (float(i) + korn) / float(PROBEN);
			float weite = 1.0 + sog * (1.1 + 1.6 * sog) * mix(1.0, 0.72 + 0.56 * t, 0.35 + 0.65 * rand);
			vec3 g = max(vec3(1.0 - abs(t - 0.12) * 2.6, 1.0 - abs(t - 0.5) * 2.6, 1.0 - abs(t - 0.88) * 2.6), 0.0) + 0.04;
			summe += holen(drehen(p, w * (0.93 + 0.14 * t)) * weite) * g;
			gewicht += g;
		}
		farbe = summe / gewicht;
		// Blende mit zerfaserten Kanten, die sich mitdrehen
		float a = atan(p.y, p.x) / TAU + 0.5 + w * 0.16;
		float faser = rundrauschen(a, 9.0, 3.0) * 0.6 + rundrauschen(a + takt * 0.03, 23.0, 40.0) * 0.4;
		float offen = mix(1.45, -0.32, pow(sog, 1.25)) + (faser - 0.5) * 0.34 * smoothstep(0.0, 0.35, sog);
		float blende = smoothstep(0.0, 0.42, offen - r);
		farbe *= blende;
		farbe += saum * 0.26 * sog * blende * (1.0 - blende) * 4.0 * (0.4 + 0.6 * faser);
	} else if (lid < 0.999 && bewegt > 0.5) {
		// Aufwachen: zwei unscharfe Bilder laufen zusammen
		float rest = 1.0 - lid;
		float weich = pow(rest, 1.6);
		vec2 q = drehen(p, -0.07 * weich) * (1.0 - 0.07 * weich);
		vec3 summe = vec3(0.0);
		for (int i = 0; i < PROBEN; i++) {
			float auge = (i % 2 == 0) ? 1.0 : -1.0;
			float w = float(i) * 2.39996;
			vec2 kreis = vec2(cos(w), sin(w)) * sqrt((float(i) + 0.5) / float(PROBEN));
			summe += holen(q + vec2(auge * 0.028 * weich, 0.0) + kreis * 0.017 * weich);
		}
		farbe = summe / float(PROBEN);
	} else {
		float stoss = ruck * bewegt;
		float atem = 0.5 + 0.5 * sin(takt * 0.95);
		float schwimmen = traum * bewegt * rand;
		vec2 q = p * (1.0 - schwimmen * (0.012 + 0.022 * atem) - abs(stoss) * 0.045);
		q += schwimmen * (1.0 - 0.6 * r) * 0.013 * vec2(sin(p.y * 7.0 + takt * 0.8), cos(p.x * 5.0 - takt * 0.63));
		q = drehen(q, stoss * 0.05);
		float bunt = schwimmen * (0.005 + 0.003 * atem) + abs(stoss) * (0.004 + 0.016 * rand);
		farbe = vec3(holen(q * (1.0 - bunt)).r, holen(q).g, holen(q * (1.0 + bunt)).b);
	}
	// falscher Raum: etwas fahler und kühler, am Rand mehr, dazu ein dunkler Saum, der mitatmet
	float hell = dot(farbe, vec3(0.299, 0.587, 0.114));
	farbe = mix(farbe, hell * vec3(0.84, 1.0, 1.08), traum * (0.2 + 0.3 * rand));
	farbe *= 1.0 - traum * rand * rand * (0.42 + 0.12 * bewegt * sin(takt * 0.95 + 0.6));
	// Lider: oben und unten ein Bogen, in der Mitte zuerst offen
	if (lid < 0.999 && bewegt > 0.5) {
		vec2 n = UV * 2.0 - 1.0;
		float bogen = lid * 2.6 * (1.0 - 0.42 * n.x * n.x);
		farbe *= smoothstep(0.0, 0.12 + 0.3 * lid, bogen - abs(n.y - 0.16 * (1.0 - lid)));
	}
	COLOR = vec4(farbe * (1.0 - dunkel), 1.0);
}
