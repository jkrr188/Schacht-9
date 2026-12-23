shader_type spatial;
// Vergoldetes Zifferblatt des Zeitfelds, in den Boden geätzt (Zeitbild.zifferblatt): eine Fläche von -1 bis 1 dicht über dem Boden, von den
// Lampen beleuchtet. Das Gold läuft von der Mitte in die Rillen (wuchs), die Ringe drehen sich einzeln, die Zeiger zeichnet der Shader
// selbst. Bild: blender/effekte_zeit.py.
render_mode blend_mix, depth_draw_never, shadows_disabled;

uniform sampler2D blatt : filter_linear_mipmap_anisotropic, repeat_disable;   // Relief xy, Gold, Bett
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform vec3 farbe : source_color = vec3(1.0, 0.78, 0.25);
uniform float wuchs = 0.0;       // 0 nichts, 1 bis zum Rand vergoldet
uniform float leben = 1.0;       // 1 da, 0 abgeblättert
uniform float minute = 0.0;      // Winkel der Zeiger (rad, im Uhrzeigersinn)
uniform float stunde = 0.0;
uniform float sekunde = 0.0;
uniform float dreh = 0.0;        // Räderwerk und Guilloché
uniform float spur = 0.0;        // 0…1: Schein, den der rasende Zeiger hinter sich herzieht
uniform float schlag = -1.0;     // 0…1: Glockenschlag, ein Lichtring läuft über das Gold nach außen
uniform float glut = 1.0;
uniform float grenze[32];        // je Richtung 1 / Abstand bis zur Wand oder Kante (in Radien), 0 = frei

varying vec2 ort;

void vertex() {
	ort = VERTEX.xz;
}

vec2 drehen(vec2 p, float w) {
	float c = cos(w);
	float s = sin(w);
	return vec2(c * p.x + s * p.y, -s * p.x + c * p.y);
}

// Breguet-Zeiger im eigenen Raum (y nach vorn): schmal, mit offenem Mond vor der Spitze. Abstand, negativ = innen
float zeiger(vec2 p, float laenge, float dicke) {
	float breit = dicke * mix(1.0, 0.45, clamp(p.y / laenge, 0.0, 1.0));
	float d = max(abs(p.x) - breit, max(-p.y - laenge * 0.22, p.y - laenge));
	float mond = abs(length(p - vec2(0.0, laenge * 0.74)) - dicke * 2.6) - dicke * 0.75;
	float loch = length(p - vec2(0.0, laenge * 0.74)) - dicke * 2.0;
	d = min(max(d, -loch), mond);
	return min(d, length(p) - dicke * 2.2);
}

void fragment() {
	vec2 p = ort;
	float r = length(p);
	if (r > 1.0 || r > wuchs + 0.03) {
		discard;
	}
	// hinter Wänden und über Abgründen liegt kein Gold (Kehrwerte mischen sich entlang einer geraden Wand genau)
	float w = fract(atan(p.y, p.x) / TAU) * 32.0;
	float ende = mix(grenze[int(w) % 32], grenze[(int(w) + 1) % 32], fract(w));
	if (r * ende > 1.0) {
		discard;
	}
	vec2 px = dFdx(p);
	vec2 py = dFdy(p);
	float punkt = sqrt(max(length(px) * length(py), 1e-9));

	// Ringe: Minuterie steht, Guilloché und Räderwerk drehen gegeneinander
	float a = r > 0.75 ? 0.0 : (r > 0.41 ? -dreh * 0.25 : dreh);
	vec4 b = textureGrad(blatt, drehen(p, a) * 0.5 + 0.5, drehen(px, a) * 0.35, drehen(py, a) * 0.35);
	vec2 rel = b.rg * 2.0 - 1.0;
	rel = drehen(vec2(rel.x, -rel.y), -a);
	float gold = b.b;
	float bett = b.a;

	// Zeiger werfen einen schmalen Schatten auf das Blatt
	float s = punkt * 0.9 + 0.0006;
	vec2 pm = drehen(p, minute);
	vec2 ph = drehen(p, stunde);
	vec2 ps = drehen(p, sekunde);
	float dz = min(zeiger(vec2(pm.x, -pm.y), 0.90, 0.0085), zeiger(vec2(ph.x, -ph.y), 0.62, 0.012));
	float dsek = max(abs(ps.x) - 0.0025, max(-ps.y - 0.94, ps.y - 0.2));
	dz = min(dz, dsek);
	float z = smoothstep(s, -s, dz);
	float schatten = smoothstep(0.018, 0.0, dz);
	gold = max(gold * (1.0 - schatten * 0.75), z);
	bett = max(bett, schatten * 0.8);
	rel = mix(rel, vec2(0.0), z);

	// Wachsen: Eine heiße Front läuft nach außen, dahinter erstarrt das Gold. Vergehen: Es blättert in Flecken ab
	float n = textureLod(rauschen, p * 1.3, 0.0).r;
	float fein = textureLod(rauschen, p * 5.0, 0.0).g;
	float da = smoothstep(wuchs + 0.02, wuchs - 0.02, r + (n - 0.5) * 0.12 * step(wuchs, 0.999));
	float front = exp(-pow((r - wuchs + 0.03) / 0.06, 2.0)) * step(wuchs, 1.15);
	float ab = smoothstep(1.0 - leben - 0.08, 1.0 - leben + 0.08, n * 0.6 + fein * 0.4 + 0.1);
	float kante = (1.0 - abs(ab * 2.0 - 1.0)) * step(leben, 0.98);

	// Schein: Nachleuchten hinter dem Minutenzeiger und der Glockenschlag
	float hinten = fract((atan(p.x, -p.y) - minute) / -TAU);
	float nach = spur * pow(1.0 - hinten, 5.0) * smoothstep(0.05, 0.3, r);
	float glocke = schlag >= 0.0 ? exp(-pow((r - schlag * 1.1) / 0.09, 2.0)) * (1.0 - schlag) : 0.0;

	vec3 nn = normalize(vec3(rel.x * 1.4, 1.0, rel.y * 1.4));
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ALBEDO = mix(vec3(0.022, 0.015, 0.010) * (0.6 + fein), vec3(1.0, 0.68, 0.29) * (0.75 + 0.35 * fein), gold);
	METALLIC = gold;
	ROUGHNESS = mix(0.75, 0.30 + 0.25 * n, gold);
	vec3 heiss = mix(farbe, vec3(1.0, 0.95, 0.85), 0.35);
	EMISSION = farbe * gold * (0.07 + 0.10 * z + 1.5 * nach + 2.2 * glocke) * glut + heiss * gold * front * 1.2
		+ farbe * kante * gold * 1.2;
	ALPHA = clamp(max(gold, bett * 0.72), 0.0, 1.0) * da * ab;
}
