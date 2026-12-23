// Der Befall: Jede Resonanz überwuchert, was sie berührt, die Waffe von Stufe I bis X und den Zombie von der Wunde aus.
// Muster aus blender/effekte.py (befall_<art>_form: Relief xy, Höhe, Reihenfolge; befall_<art>_glut: Glut, Rauheit, Lauf).
//   art 0 Singularität: die Haut zerspringt wie schwarzes Glas, in den Spalten steht leuchtendes Nichts
//   art 1 Überspannung: Blitzfiguren brennen sich ein, daneben läuft der Stahl blau und violett an, Pulse rasen durch die Äste
//   art 2 Echo: Asche ordnet sich zu Klangfiguren und tanzt bei jedem Schuss
//   art 3 Kristallsaat: Kristallrasen bricht heraus, aus seinem Grund leuchtet es
//   art 4 Seelenfaden: rohes Fleisch mit pochenden Adern
//   art 5 Zeitriss: der Stahl wird zum Uhrwerk, graviert und vergoldet, ein Sekundenlicht läuft um jedes Rad
// befall() legt das Muster nach dem Ort im Raum auf (Waffen, kantige Modelle), befall_flach() nach der Abwicklung (Zombies: es
// wandert dann nicht über die Haut, wenn sie laufen). Eingebunden von befall.gdshader (Überzug der Waffe), befall_haut.gdshader
// (Überzug am Zombie) und verwandlung.gdshader (Tode).

uniform sampler2D form : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D glutbild : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform int art = 0;
uniform vec3 farbe : source_color = vec3(0.62, 0.3, 1.0);
uniform float kachel = 1.0;      // Wiederholungen des Musters je Einheit des Netzes (befall_flach: je Meter)
uniform float leuchten = 1.0;    // Helligkeit der Glut
uniform float stoss = 0.0;       // Schuss bzw. Treffer: 1 frisch, klingt ab
uniform float relief = 1.0;

struct Befall {
	vec3 stoff;        // Farbe
	float deckung;     // 0…1
	vec3 licht;        // Leuchten
	float metall;
	float rauheit;
	vec3 normale;      // im Raum des Netzes (nur befall)
	vec2 relief;       // Neigung in der Ebene des Musters
	float hoehe;
	float ordnung;
	float glut;
};

// Projektion auf die Seite des Netzes, die am ehesten zur Normale passt (die Modelle sind kantig), mit weichem Übergang
void _befall_uv(vec3 n, out ivec3 a, out ivec3 b, out float misch) {
	vec3 g = abs(n);
	a = g.x > g.y && g.x > g.z ? ivec3(0, 2, 1) : (g.y > g.z ? ivec3(1, 0, 2) : ivec3(2, 0, 1));
	ivec3 k = g.x < g.y && g.x < g.z ? ivec3(0, 2, 1) : (g.y < g.z ? ivec3(1, 0, 2) : ivec3(2, 0, 1));
	int m = 3 - a.x - k.x;
	b = m == 0 ? ivec3(0, 2, 1) : (m == 1 ? ivec3(1, 0, 2) : ivec3(2, 0, 1));
	float x = g[a.x];
	float y = g[b.x];
	misch = clamp((y / max(x, 1e-4) - 0.72) / 0.28, 0.0, 1.0) * 0.5;
}

vec3 _befall_normale(vec2 xy, ivec3 e, vec3 n) {
	vec3 aus = vec3(0.0);
	aus[e.y] = xy.x;
	aus[e.z] = xy.y;
	return aus;
}

// Das Muster selbst. ua: Ort im Bild, tief: Blickrichtung in der Bildebene (für die zweite Lage in der Tiefe), schraeg: 0 frontal … 1 streifend
Befall _befall_muster(vec2 ua, vec4 fo, vec4 gl, vec2 tief, float schraeg) {
	Befall e;
	e.hoehe = fo.b;
	e.ordnung = fo.a;
	e.glut = gl.r;
	vec2 r = (fo.rg * 2.0 - 1.0) * relief;
	e.deckung = 1.0;
	float zeit = TIME;
	float kante = schraeg * schraeg * schraeg;
	if (art == 0) {
		// zweite Lage in der Tiefe: gegen den Blick verschoben, darum sieht man in die Spalten hinein
		float unten = texture(glutbild, ua * 0.5 + tief * 0.05 + vec2(0.0, zeit * 0.004)).r;
		float nebel = texture(rauschen, ua * 0.7 + tief * 0.1 + vec2(zeit * 0.03, -zeit * 0.02)).r;
		float spalt = smoothstep(0.25, 0.85, gl.r);
		e.stoff = vec3(0.010, 0.008, 0.014) + farbe * 0.012 * fo.b;
		e.rauheit = 0.10 + 0.25 * gl.g;
		e.metall = 0.0;
		float atem = 0.7 + 0.3 * sin(zeit * 1.3 + fo.a * 9.0);
		e.licht = farbe * (spalt * (0.25 + 2.2 * nebel * nebel) * atem + unten * spalt * 1.6 + gl.r * 0.10)
			+ mix(farbe, vec3(1.0), 0.7) * pow(spalt, 4.0) * (0.5 * nebel + stoss * 2.5);
	} else if (art == 1) {
		float hof = smoothstep(0.62, 0.86, fo.b + gl.r * 0.5);
		// Anlassfarben: strohgelb, purpur, blau, je näher am Ast
		vec3 anlass = mix(mix(vec3(0.30, 0.22, 0.10), vec3(0.20, 0.07, 0.18), smoothstep(0.0, 0.5, hof)), vec3(0.03, 0.09, 0.22), smoothstep(0.35, 0.95, hof));
		float flink = texture(rauschen, vec2(floor(zeit * 24.0) * 0.137, fo.a * 0.7)).a;
		float puls = pow(fract(gl.b * 1.0 - zeit * (1.1 + stoss) + fo.a * 0.5), 9.0);
		e.stoff = anlass;
		e.rauheit = 0.28 + 0.2 * gl.g;
		e.metall = 0.9;
		e.deckung = max(hof * 0.85, smoothstep(0.1, 0.4, gl.r));
		float ast = smoothstep(0.15, 0.9, gl.r);
		e.licht = farbe * ast * (0.18 + 2.6 * puls + 1.6 * step(0.86, flink)) + vec3(0.8, 0.95, 1.0) * ast * ast * (puls * 4.0 + stoss * 5.0 * flink);
	} else if (art == 2) {
		float korn = texture(rauschen, ua * 5.0).a;
		e.stoff = mix(vec3(0.022, 0.022, 0.024), vec3(0.115, 0.117, 0.122), fo.b * fo.b) * (0.6 + 0.6 * korn);   // Asche: grau und matt, nie weiß
		e.rauheit = 0.95;
		e.metall = 0.0;
		e.deckung = smoothstep(0.12, 0.5, gl.r);
		float ring = 0.5 + 0.5 * sin((gl.b * 5.0 - zeit * 1.1) * TAU);
		e.licht = farbe * gl.r * (0.01 + 0.10 * pow(ring, 8.0) + stoss * 0.28);
	} else if (art == 3) {
		float innen = texture(glutbild, ua * 1.7 + tief * 0.03).r;
		float facette = clamp(0.5 + 0.5 * dot(fo.rg * 2.0 - 1.0, vec2(0.75, 1.1)), 0.0, 1.0);   // jede Fläche fängt anders Licht
		float naht = smoothstep(0.22, 0.85, gl.r);
		e.stoff = farbe * vec3(0.03, 0.055, 0.04) * (0.4 + fo.b);
		e.rauheit = 0.06 + 0.2 * gl.g;
		e.metall = 0.0;
		e.deckung = smoothstep(0.015, 0.05, fo.b);
		float steigt = 0.5 + 0.5 * sin(zeit * 1.1 + gl.b * 12.0);
		vec3 satt = pow(farbe, vec3(1.6)) * 0.5;
		e.licht = satt * (naht * naht * (0.45 + 1.1 * steigt) + facette * facette * facette * (0.05 + 0.40 * fo.b) + innen * innen * 0.35
			+ stoss * (naht * 1.1 + facette * 0.12)) + mix(farbe, vec3(1.0), 0.5) * kante * 0.10;
	} else if (art == 4) {
		// Herzschlag: zwei Stöße, dann Ruhe; die Welle läuft die Adern entlang
		float t = fract(zeit * 1.15 - gl.b * 0.35);
		float schlag = exp(-pow((t - 0.12) / 0.05, 2.0)) + 0.7 * exp(-pow((t - 0.34) / 0.06, 2.0));
		float ader = smoothstep(0.15, 0.75, gl.r);
		// Muskel, fahles Fett und dunkle Häute, dazwischen fast schwarze Adern
		float haut = texture(rauschen, ua * 1.3).r;
		e.stoff = mix(vec3(0.050, 0.010, 0.009), vec3(0.125, 0.026, 0.022), fo.b) * (0.7 + 0.6 * gl.g);
		e.stoff = mix(e.stoff, vec3(0.24, 0.155, 0.11), smoothstep(0.58, 0.80, haut) * smoothstep(0.45, 0.8, fo.b) * 0.55);
		e.stoff = mix(e.stoff, vec3(0.045, 0.004, 0.010), ader * 0.8);
		e.rauheit = 0.30 + 0.4 * gl.g;
		r *= 0.7;
		e.metall = 0.0;
		r *= 1.0 + 0.35 * schlag * ader;
		e.licht = farbe * farbe * ader * (0.06 + 0.75 * schlag + stoss * 0.9) + farbe * 0.02 * kante;
	} else {
		float gold = smoothstep(0.35, 0.75, gl.r);
		e.stoff = mix(vec3(0.040, 0.032, 0.026), vec3(1.0, 0.66, 0.26), gold) * mix(1.0, 0.45, smoothstep(0.35, 0.65, gl.g) * 0.8);
		e.metall = 1.0;
		e.rauheit = mix(0.45, 0.17 + 0.4 * gl.g, gold);
		// Sekundenlicht: springt je Sekunde einen Strich weiter und zieht einen Schein nach
		float w = fract(gl.b - floor(zeit * (2.0 + 14.0 * stoss)) / 60.0);
		float zeiger = gl.b > 0.004 ? pow(w, 14.0) : 0.0;
		e.licht = farbe * gold * (0.02 + zeiger * 1.7 + stoss * (0.15 + 1.4 * smoothstep(0.35, 0.65, gl.g)));   // Stoß: nur Gravur und Zähne
	}
	e.relief = r;
	e.licht *= leuchten;
	return e;
}

vec2 _befall_schwingen(vec2 uv) {   // Echo: das Muster schwingt, am stärksten nach dem Schuss
	return art == 2 ? uv + vec2(sin(TIME * 61.0), cos(TIME * 53.0)) * 0.0035 * (0.12 + stoss) : uv;
}

// ort, n, blick: im Raum des Netzes (blick zeigt vom Auge zur Fläche)
Befall befall(vec3 ort, vec3 n, vec3 blick) {
	ivec3 a;
	ivec3 b;
	float m;
	_befall_uv(n, a, b, m);
	vec3 p = ort * kachel;
	vec2 ua = _befall_schwingen(vec2(p[a.y], p[a.z]));
	vec4 fo = texture(form, ua);
	vec4 gl = texture(glutbild, ua);
	if (m > 0.01) {
		vec2 ub = _befall_schwingen(vec2(p[b.y], p[b.z]) + 0.31);
		fo = mix(fo, texture(form, ub), m);
		gl = mix(gl, texture(glutbild, ub), m);
	}
	float c = clamp(-dot(blick, n), 0.0, 1.0);
	Befall e = _befall_muster(ua, fo, gl, vec2(blick[a.y], blick[a.z]) / max(c, 0.35), 1.0 - c);
	e.normale = normalize(n + _befall_normale(e.relief, a, n));
	return e;
}

// uv: Abwicklung in Metern, tief: Blick in der Ebene der Abwicklung geteilt durch den Cosinus, schraeg wie oben
Befall befall_flach(vec2 uv, vec2 tief, float schraeg) {
	vec2 ua = _befall_schwingen(uv * kachel);
	return _befall_muster(ua, texture(form, ua), texture(glutbild, ua), tief, schraeg);
}
