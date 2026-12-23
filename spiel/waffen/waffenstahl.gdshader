shader_type spatial;
// Werkstoff aller Bunkerstahl-Modelle (Waffen, Resonatoren, Aufsätze): Die Farbe kommt wie bisher aus dem gemeinsamen Atlas und den
// Eckfarben, das Viertel im Atlas sagt, was es ist (Stahl, Holz, Griffleder, abgeplatzter Lack). Dazu alles, was eine Waffe
// benutzt aussehen lässt: brünierter Stahl mit blanken Kanten, Kratzer bis aufs Metall, Fingerabdrücke und Schmierfilm im Glanz,
// Dreck in den Ecken. Blanke Kanten und Ecken kommen aus Waffenoptik.kanten: Abstand zur nächsten Kante je Punkt des Netzes.
render_mode cull_disabled;

uniform sampler2D atlas : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_bild : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D gebrauch : filter_linear_mipmap_anisotropic, repeat_enable;   // Schmierfilm, Kratzer, Dreck, Korn
uniform sampler2D lack_maske : hint_default_black, filter_linear_mipmap;
uniform sampler2D lack_bild : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float lack = 0.0;            // 1: Lackierung über den Stahlflächen
uniform float lack_kacheln = 1.0;
uniform float lack_rau = 1.0;
uniform float kanten = 0.0;          // 1: das Netz trägt Abstände zu seinen Kanten
uniform float abnutzung = 1.0;
uniform float kachel = 6.0;          // Wiederholungen der Gebrauchsspuren je Meter
uniform vec3 puls = vec3(1.0);       // kurzes Aufleuchten der Tarnungen beim Schuss
uniform vec3 glut_farbe : source_color = vec3(0.0);   // Resonatoren: Der Leuchtstreifen wird zur Röhre voll Plasma (glut > 0)
uniform float glut = 0.0;
uniform sampler2D rauschen : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float blut = 0.0;            // Schneiden: 0 sauber, 1 voll
uniform vec3 toenung : source_color = vec3(1.0);
instance uniform vec2 lauf_hitze : instance_index(6) = vec2(0.0);   // Dauerfeuer: Hitze 0…1 und Ort der Mündung (x im Modell)

varying vec3 ort;
varying vec3 flaeche;
varying vec3 grat;
varying vec3 ecke;
varying float zur_muendung;      // Meter bis zur Mündung

void vertex() {
	float m = length(MODEL_MATRIX[0].xyz);
	ort = VERTEX * m;
	zur_muendung = lauf_hitze.y * m - ort.x;
	flaeche = NORMAL;
	grat = CUSTOM0.xyz * m;
	ecke = CUSTOM1.xyz * m;
}

void fragment() {
	vec3 a = abs(flaeche);
	bool oben = a.y > max(a.x, a.z);
	bool vorn = a.x > a.z;
	vec3 px = dFdx(ort);
	vec3 py = dFdy(ort);
	vec2 uv = (oben ? ort.xz : (vorn ? ort.zy : ort.xy)) * kachel;
	vec2 dx = (oben ? px.xz : (vorn ? px.zy : px.xy)) * kachel;
	vec2 dy = (oben ? py.xz : (vorn ? py.zy : py.xy)) * kachel;
	vec4 g = textureGrad(gebrauch, uv, dx, dy);
	vec4 grob = textureGrad(gebrauch, uv * 0.31 + 0.4, dx * 0.31, dy * 0.31);

	bool stahl = UV.x < 0.5 && UV.y < 0.5;
	bool holz = UV.x >= 0.5 && UV.y < 0.5;
	bool leder = UV.x < 0.5 && UV.y >= 0.5;
	vec3 bild = texture(atlas, UV).rgb;
	vec3 o = texture(orm, UV).rgb;
	vec3 farbe = bild * COLOR.rgb * toenung;
	float metall = o.b;
	float rau = o.g;
	vec3 blank = vec3(0.46, 0.45, 0.43);
	float hell = dot(farbe, vec3(0.3, 0.59, 0.11));

	if (stahl) {
		// Rostblüten des Atlas zurücknehmen, den Rest kalt brünieren
		farbe = mix(farbe, hell * vec3(0.84, 0.94, 1.10), 0.72);
		metall = mix(metall, 1.0, 0.8);
		rau = mix(0.40, rau, 0.45);
		if (lack > 0.5) {
			float da = texture(lack_maske, UV).r;
			vec4 l = texture(lack_bild, UV2 * lack_kacheln);
			farbe = mix(farbe, mix(farbe, l.rgb, l.a), da);
			rau = mix(rau, o.g * lack_rau, da);
			metall = mix(metall, o.b, da);
		}
	} else if (holz) {
		farbe *= vec3(0.80, 0.72, 0.66);       // nachgedunkelt und geölt
		rau = 0.40 + 0.22 * (1.0 - hell) + 0.16 * g.b;
		blank = farbe * 2.0 + vec3(0.03, 0.018, 0.008);
	} else if (leder) {
		farbe *= 0.86;
		rau = clamp(rau * 0.92, 0.0, 1.0);
		blank = farbe * 1.7 + 0.006;
	} else {
		farbe *= vec3(0.80, 0.74, 0.74);
		rau = mix(0.36, rau, 0.6);
	}

	// Schmierfilm und Fingerabdrücke sieht man nur im Glanz, Dreck liegt matt obenauf
	rau = clamp(rau + (g.r - 0.28) * (holz || leder ? 0.16 : 0.34), 0.08, 1.0);
	float dreck = g.b * (0.35 + grob.b) * 0.45;
	farbe = mix(farbe, vec3(0.030, 0.024, 0.018), dreck * 0.5);
	rau = mix(rau, 0.85, dreck * 0.5);

	// Kratzer bis aufs Metall
	float ritz = g.g * smoothstep(0.25, 0.75, grob.b * 0.6 + grob.a * 0.7) * abnutzung;
	farbe = mix(farbe, blank * (holz || leder ? 1.0 : 0.75), ritz * (holz || leder ? 0.35 : 0.6));
	rau = mix(rau, 0.35, ritz * 0.6);

	if (kanten > 0.5) {
		float d = min(grat.x, min(grat.y, grat.z));
		float breit = 0.00030 + 0.0019 * pow(clamp(grob.a * 0.75 + g.b * 0.5 - 0.1, 0.0, 1.0), 2.0);
		float ab = (1.0 - smoothstep(breit * 0.55, breit, d + (g.a - 0.5) * 0.0007)) * abnutzung;
		ab *= smoothstep(0.02, 0.30, grob.b * 0.6 + g.a * 0.55);
		farbe = mix(farbe, blank * (0.8 + 0.4 * g.a), ab * (leder ? 0.5 : 0.85));
		if (!(holz || leder)) {
			metall = mix(metall, 1.0, ab);
			rau = mix(rau, 0.30 + 0.25 * g.r, ab);
		}
		// Ecken: Öl, Pulverschmauch und Staub sammeln sich, dorthin kommt auch weniger Licht
		float e = min(ecke.x, min(ecke.y, ecke.z));
		float tief = 1.0 - smoothstep(0.0, 0.0055, e);
		farbe *= 1.0 - 0.62 * tief * (0.6 + 0.4 * g.b);
		rau = mix(rau, 0.9, tief * 0.6);
		AO = 1.0 - 0.55 * tief;
		AO_LIGHT_AFFECT = 0.35;
	}
	if (blut > 0.0) {   // läuft in Schlieren und sammelt sich in den Kratzern, trocknet am Rand dunkel und matt ein
		float b = smoothstep(1.0 - blut, 1.0 - blut + 0.10, grob.b * 0.45 + g.b * 0.25 + grob.a * 0.35 + g.g * 0.2);
		float nass = smoothstep(1.0 - blut + 0.04, 1.0 - blut + 0.35, grob.b * 0.45 + g.b * 0.25 + grob.a * 0.35);
		farbe = mix(farbe, mix(vec3(0.016, 0.004, 0.003), vec3(0.075, 0.004, 0.003), nass), b * 0.95);
		metall *= 1.0 - b;
		rau = mix(rau, mix(0.8, 0.24, nass), b);
	}
	if (UV.y < 0.0117) {   // schmaler Streifen oben im Atlas: leuchtende Punkte (Visier, Anzeigen)
		EMISSION = (COLOR.rgb + 0.04) * 1.6;
		if (glut > 0.0) {
			// Der Kern leuchtet, zum Rand wird das Glas satt und dunkel: So bleibt es eine Röhre und brennt nicht aus
			float c = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
			vec2 weg = vec2(ort.x + ort.y * 0.7, ort.z - ort.y * 0.5) * 9.0;
			float r1 = texture(rauschen, weg * 0.6 + vec2(TIME * 0.21, TIME * 0.05)).r;
			float r2 = texture(rauschen, weg * 1.7 - vec2(TIME * 0.33, r1 * 0.2)).g;
			float faden = smoothstep(0.42, 0.9, r1 * 0.6 + r2 * 0.6);   // dunkles Glas, darin feine Fäden
			float g2 = glut * pow(c, 1.5) * (0.08 + 1.5 * faden * faden);
			vec3 satt = pow(glut_farbe, vec3(1.35)) * min(1.0, 0.5 / dot(glut_farbe, vec3(0.3, 0.59, 0.11)));
			EMISSION = satt * g2 * 2.4 + mix(glut_farbe, vec3(1.0), 0.6) * pow(max(g2 - 0.5, 0.0), 2.0) * 1.6 + satt * pow(1.0 - c, 4.0) * 0.12 * glut;
			farbe = glut_farbe * 0.04;
			metall = 0.0;
			rau = 0.08;
		}
	}
	if (stahl && lauf_hitze.x > 0.3) {   // der heiße Lauf glüht dunkelrot, an der Mündung und an dünnen Kanten zuerst
		float glueht = smoothstep(0.3, 1.0, lauf_hitze.x) * smoothstep(0.08, 0.0, zur_muendung) * (0.35 + 0.9 * grob.b);
		farbe *= 1.0 - 0.7 * min(glueht, 1.0);   // sonst mischt sich der blanke Stahl mit der Glut zu Rosa
		EMISSION += vec3(0.75, 0.085, 0.004) * glueht * glueht;
	}
	ALBEDO = farbe * puls;
	METALLIC = metall;
	ROUGHNESS = rau;
	SPECULAR = 0.5;
	NORMAL_MAP = texture(normal_bild, UV).rgb;
	NORMAL_MAP_DEPTH = 0.55;
}
