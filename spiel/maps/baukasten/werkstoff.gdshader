shader_type spatial;
// Fotografierte Werkstoffe (assets/werkstoffe/, blender/werkstoffe.py) für alles Gebaute: Wände, Böden, Decken, Blöcke.
// Die Kachel liegt in Weltmetern auf der Achse, zu der die Fläche schaut: ein Abruf je Bild statt drei (triplanar).
// Dazu kommt, was echte Räume ausmacht: Dreck am Wandfuß, Laufspuren, Dreck in Fugen, nasse Flecken, Pfützen in den
// Vertiefungen des Bodens und Tiefe im Relief (Parallaxe nahe der Kamera). Farben je Aufstellung über toenung.
// Sparsam rechnen: Forward+ ruft das für jeden Bildpunkt zweimal auf (Vorlauf für Normalen und Rauheit, dann das Bild).
// Flecken und Höhen lesen darum mit fertiger Mip-Stufe (textureLod) statt mit Ableitungen, Laufspuren nur, wo welche sind.

uniform sampler2D farbe_bild : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_bild : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arh_bild : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;   // Verdeckung, Rauheit, Höhe (Metall: Anteil)
uniform sampler2D hoehe_bild : hint_default_white, filter_linear_mipmap, repeat_enable;             // dasselbe Bild wie arh_bild, für die Suche der Parallaxe
uniform sampler2D schmutz_bild : hint_default_black, filter_linear_mipmap, repeat_enable;           // Flecken, Laufspuren, Spritzer, Feuchte
uniform vec3 toenung = vec3(1.0);          // Grundton durch mittlere Farbe des Bilds (linear)
uniform vec3 grund : source_color = vec3(0.5);
uniform vec2 kachel = vec2(0.5);           // Kacheln je Meter
uniform float relief = 1.0;                // Stärke der Normalen
uniform float tiefe = 0.0;                 // Parallaxe: Tiefe des Reliefs in Metern (0 = aus)
uniform float rau_faktor = 1.0;
uniform float rau_plus = 0.0;
uniform float glanz = 0.5;
uniform float metall = 0.0;                // Metallanteil, wo das Bild Metall zeigt
uniform bool metall_bild = false;          // Blau des arh-Bilds ist Metall statt Höhe
uniform float schmutz = 0.5;
uniform vec3 schmutz_farbe : source_color = vec3(0.16, 0.13, 0.1);
uniform float feuchte = 0.0;               // nasse Flecken an Wänden, Pfützen am Boden (0..1)
uniform bool krumm = false;                // gewölbte Flächen (Fels): die Grenze zwischen zwei Projektionen verläuft unregelmäßig
uniform float boden_y = -1000.0;           // Fußboden des Raums, wenn er nicht auf Etagenhöhe liegt oder höher ist als eine Etage
uniform float verlauf = 0.5;               // Helligkeit wandert über große Flächen (gegen sichtbare Wiederholung)

varying vec3 ort;
varying vec3 flaeche;

void vertex() {
	ort = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	flaeche = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(flaeche);
	vec3 a = abs(n);
	if (krumm) {
		a += 0.09 * vec3(sin(ort.y * 5.3 + ort.z * 3.1) + sin(ort.z * 11.7), 0.0, sin(ort.y * 6.1 - ort.x * 4.3) + sin(ort.x * 9.1));
	}
	bool liegt = krumm ? a.y > max(a.x, a.z) : a.y > 0.62;
	bool quer = a.x > a.z;
	vec3 px = dFdx(ort);
	vec3 py = dFdy(ort);
	// u läuft an Wänden nach rechts, v nach unten; am Boden x und z
	vec3 t = liegt ? vec3(1.0, 0.0, 0.0) : (quer ? vec3(0.0, 0.0, -sign(n.x)) : vec3(sign(n.z), 0.0, 0.0));
	vec3 b = liegt ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
	vec2 welt_uv = vec2(dot(ort, t), -dot(ort, b));
	vec2 dx = vec2(dot(px, t), -dot(px, b));
	vec2 dy = vec2(dot(py, t), -dot(py, b));
	vec2 uv = welt_uv * kachel;
	vec2 dux = dx * kachel;
	vec2 duy = dy * kachel;
	vec3 blick = normalize(CAMERA_POSITION_WORLD - ort);
	float weit = distance(CAMERA_POSITION_WORLD, ort);

	// Mip-Stufe eines Bilds mit einem Bildpunkt je Meter; je Abruf kommt log2(Bildpunkte je Meter) dazu
	float stufe = 0.5 * log2(max(max(dot(dx, dx), dot(dy, dy)), 1e-12));

	// Tiefe Reliefs wirken weiter und brauchen mehr Schritte als flache
	float reicht = 3.0 + tiefe * 40.0;
	if (tiefe > 0.0 && weit < reicht) {
		// Parallaxe: am Blick entlang ins Relief hinein, bis er auf die Höhe trifft
		vec3 v = vec3(dot(blick, t), -dot(blick, b), max(dot(blick, n), 0.18));
		vec2 weg = -v.xy / v.z * tiefe * smoothstep(reicht, reicht - 2.0, weit) * kachel;
		float s = 1.0 / mix(5.0 + tiefe * 90.0, 3.0 + tiefe * 45.0, v.z);
		float fein = stufe + log2(max(kachel.x, kachel.y) * float(textureSize(hoehe_bild, 0).x));
		float t0 = 0.0;
		float h0 = 1.0 - textureLod(hoehe_bild, uv, fein).b;
		float t1 = 0.0;
		float h1 = h0;
		for (int i = 0; i < 11 && t1 < h1; i++) {
			t0 = t1;
			h0 = h1;
			t1 += s;
			h1 = 1.0 - textureLod(hoehe_bild, uv + weg * t1, fein).b;
		}
		// zwischen den letzten beiden Schritten einmal nachfassen, damit wenige Schritte keine Stufen zeigen
		float vor = h0 - t0;
		float nach = t1 - h1;
		float tm = mix(t0, t1, clamp(vor / max(vor + nach, 0.0001), 0.0, 1.0));
		float rest = 1.0 - textureLod(hoehe_bild, uv + weg * tm, fein).b - tm;
		if (rest > 0.0) {
			tm = mix(tm, t1, clamp(rest / max(rest + nach, 0.0001), 0.0, 1.0));
		} else {
			tm = mix(t0, tm, clamp(vor / max(vor - rest, 0.0001), 0.0, 1.0));
		}
		uv += weg * tm;
	}

	float flecken_stufe = stufe + log2(float(textureSize(schmutz_bild, 0).x));
	vec4 gross = textureLod(schmutz_bild, welt_uv * 0.11, flecken_stufe - 3.184);
	vec4 klein = textureLod(schmutz_bild, welt_uv * 0.43 + 0.37, flecken_stufe - 1.218);
	vec3 bild = textureGrad(farbe_bild, uv, dux, duy).rgb;
	vec3 arh = textureGrad(arh_bild, uv, dux, duy).rgb;
	vec3 nk = textureGrad(normal_bild, uv, dux, duy).rgb;
	float hoehe = metall_bild ? 0.5 : arh.b;

	vec3 farbe = bild * toenung;
	farbe *= 1.0 + (gross.r - 0.5) * verlauf + (klein.r - 0.5) * verlauf * 0.5;
	float rau = clamp(arh.g * rau_faktor + rau_plus, 0.04, 1.0);
	float metallisch = metall * (metall_bild ? mix(0.35, 1.0, arh.b) : 1.0);

	// Dreck: am Wandfuß, als Fahnen von oben, in den Fugen; am Boden in Flecken
	// Meter über dem Boden: der des Raums (Stoffe.boden), sonst der seiner Etage (BunkerPlan.ETAGE_HOEHE)
	float ueber = boden_y > -999.0 ? max(ort.y - boden_y, 0.0) : mod(ort.y + 0.05, 12.0);
	float fuss = liegt ? 0.0 : 1.0 - smoothstep(0.0, 0.55 + klein.r * 1.1, ueber);
	float fahnen = 0.0;
	if (!liegt && gross.r > 0.38) {
		fahnen = textureGrad(schmutz_bild, welt_uv * vec2(0.31, 0.09), dx * vec2(0.31, 0.09), dy * vec2(0.31, 0.09)).g
			* smoothstep(0.38, 0.62, gross.r);
	}
	float flecken = smoothstep(0.5, 0.85, klein.r * 0.6 + gross.a * 0.45);
	float fugen = (1.0 - smoothstep(0.15, 0.6, hoehe)) * 0.6;
	float dreck = clamp((fuss * 0.8 + fahnen * 0.85 + flecken * (liegt ? 0.7 : 0.35) + klein.b * 0.12) * (0.75 + fugen) + fugen * 0.25, 0.0, 1.0) * schmutz;
	farbe = mix(farbe, farbe * schmutz_farbe * 1.6 + schmutz_farbe * 0.035, dreck);
	rau = mix(rau, 0.94, dreck * 0.55);
	metallisch *= 1.0 - dreck * 0.7;

	// Nässe: Wände schwitzen in Flecken und unter den Fahnen, am Boden steht Wasser in den Tiefen
	float nass = 0.0;
	float pfuetze = 0.0;
	if (feuchte > 0.0 && n.y > -0.5) {
		float karte = gross.a * 0.75 + klein.a * 0.25;
		if (liegt) {
			float pegel = smoothstep(0.62 - feuchte * 0.3, 0.82 - feuchte * 0.3, karte);
			nass = smoothstep(0.0, 0.55, pegel);
			pfuetze = smoothstep(0.02, 0.12, pegel - hoehe * 0.8 - 0.05);
		} else {
			nass = clamp(smoothstep(0.66 - feuchte * 0.25, 0.8 - feuchte * 0.2, karte) * 0.8 + fahnen * feuchte * 0.9, 0.0, 1.0);
		}
		farbe *= 1.0 - nass * 0.32 - pfuetze * 0.18;
		rau = mix(rau, rau * 0.45 + 0.05, nass);
		rau = mix(rau, 0.035, pfuetze);
		metallisch *= 1.0 - pfuetze;
	}

	vec3 nt = nk * 2.0 - 1.0;
	nt.xy *= relief * (1.0 - pfuetze);
	nt.z = sqrt(max(1.0 - dot(nt.xy, nt.xy), 0.05));
	NORMAL = normalize((VIEW_MATRIX * vec4(t * nt.x + b * nt.y + n * nt.z, 0.0)).xyz);
	ALBEDO = clamp(farbe * COLOR.rgb, 0.0, 1.0);
	ROUGHNESS = rau;
	METALLIC = metallisch;
	SPECULAR = mix(glanz, 0.6, nass);
	AO = mix(1.0, arh.r, 0.9);
	AO_LIGHT_AFFECT = 0.35;
}
