shader_type spatial;
// Glut einer Resonanzwaffe: liegt als material_overlay über dem Modell (Waffe in der Hand, Vorschau, Resonanzkammer).
// Im Pixelraster des Modells (zelle = Kantenlänge einer Zelle in Modell-Einheiten) laufen leuchtende Adern durch das
// Metall, Lichtpulse wandern den Lauf entlang, einzelne Zellen funkeln. Stufe I: feine, ruhige Adern. Stufe II: dichter,
// schneller, mit Glut an den Kanten. Alles additiv und ohne Schatten.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec4 farbe : source_color = vec4(0.6, 0.3, 1.0, 1.0);
uniform float stufe = 1.0;
uniform float staerke = 1.0;    // 0..1, die Kammer blendet die Glut beim Aufladen ein
uniform float zelle = 0.04;
uniform float stoss = 0.0;      // nach einem Schuss kurz 1

varying vec3 ort;

void vertex() {
	ort = VERTEX;
}

float zufall(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float rauschen(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = mix(zufall(i), zufall(i + vec3(1.0, 0.0, 0.0)), f.x);
	float b = mix(zufall(i + vec3(0.0, 1.0, 0.0)), zufall(i + vec3(1.0, 1.0, 0.0)), f.x);
	float c = mix(zufall(i + vec3(0.0, 0.0, 1.0)), zufall(i + vec3(1.0, 0.0, 1.0)), f.x);
	float d = mix(zufall(i + vec3(0.0, 1.0, 1.0)), zufall(i + vec3(1.0, 1.0, 1.0)), f.x);
	return mix(mix(a, b, f.y), mix(c, d, f.y), f.z);
}

void fragment() {
	vec3 z = floor(ort / zelle);
	float zwei = clamp(stufe - 1.0, 0.0, 1.0);
	// Adern: schmales Band um die Mitte eines groben Rauschens, gerastert in Zellen
	float n = rauschen(z * (0.16 + 0.05 * zwei));
	float breite = mix(0.013, 0.022, zwei);   // schmal: Rauschwerte häufen sich um 0,5
	float ader = step(abs(n - 0.5), breite);
	// zweites, feineres Netz nur auf Stufe II
	float n2 = rauschen(z * 0.33 + vec3(17.0, 3.0, 9.0));
	ader = max(ader, step(abs(n2 - 0.5), 0.011) * zwei * 0.7);
	// Lichtpulse wandern den Lauf entlang (Modell: Lauf auf +X)
	float fluss = fract(z.x * 0.035 - TIME * mix(0.45, 1.1, zwei) + zufall(vec3(z.y, z.z, 7.0)) * 0.08);
	float puls = pow(1.0 - fluss, 5.0);
	// einzelne Zellen funkeln auf
	float funke = step(mix(0.992, 0.978, zwei), zufall(z + floor(TIME * mix(5.0, 9.0, zwei))));
	// Kantenglut (Stufe II)
	float kante = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * zwei;
	float licht = ader * (mix(0.3, 0.45, zwei) + puls * mix(1.1, 2.0, zwei)) + funke * (0.6 + zwei * 0.8) + kante * 0.22;
	licht *= staerke * (1.0 + stoss * 1.2);
	ALBEDO = farbe.rgb * 1.25 * licht;
	ALPHA = clamp(licht, 0.0, 1.0);
}
