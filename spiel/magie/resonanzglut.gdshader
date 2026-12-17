shader_type spatial;
// Glut einer Resonanzwaffe: liegt als material_overlay über dem Modell (Waffe in der Hand, Vorschau, Resonanzkammer).
// Im Pixelraster des Modells (zelle = Kantenlänge einer Zelle in Modell-Einheiten) laufen leuchtende Adern durch das
// Metall, Lichtpulse wandern den Lauf entlang, einzelne Zellen funkeln. Dazu glühen die Fugen der Waffe: Kehlen, Ritzen,
// Schlitze und Bohrungen aus der gebackenen Verdeckung (fugen = _pixel_orm.png, R dunkel in Fugen, B Metall), als
// liefe die Resonanz unter dem Blech. Stufe I: feine, ruhige Adern, die Fugen glimmen und atmen. Stufe II: dichter,
// schneller, Fugen hell mit Strömen zur Mündung, alle paar Sekunden läuft eine Ladungswelle vom Schaft zur Mündung,
// Glut an den Kanten. Über Stufe II hinaus (stufe bis 3,5 = Waffenstufe X, Resonanz.pracht) wird alles schneller und
// heller: Wellen kommen öfter, eine zweite läuft zurück, die Kanten brennen. Nach einem Schuss (stoss) flammt alles auf.
// Alles additiv und ohne Schatten.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec4 farbe : source_color = vec4(0.6, 0.3, 1.0, 1.0);
uniform float stufe = 1.0;
uniform float staerke = 1.0;    // 0..1, die Kammer blendet die Glut beim Aufladen ein
uniform float zelle = 0.04;
uniform float stoss = 0.0;      // nach einem Schuss kurz 1
uniform sampler2D fugen : hint_default_white, filter_nearest;
uniform float hat_fugen = 0.0;  // 1, wenn fugen zum Modell gehört (Schusswaffen aus Blender)
uniform vec2 spanne = vec2(-1.0, 3.0);   // Lage von Schaft und Mündung längs x (Modell-Einheiten)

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
	float drei = clamp((stufe - 2.0) / 1.5, 0.0, 1.0);   // VI bis X
	vec3 fu = texture(fugen, UV).rgb;
	float metall = mix(1.0, step(0.5, fu.b), hat_fugen);   // Adern nur im Metall, nicht im Holz oder Griff
	// Adern: schmales Band um die Mitte eines groben Rauschens, gerastert in Zellen
	float n = rauschen(z * (0.16 + 0.05 * zwei));
	float breite = mix(0.013, 0.022, zwei);   // schmal: Rauschwerte häufen sich um 0,5
	float ader = step(abs(n - 0.5), breite);
	// zweites, feineres Netz nur auf Stufe II
	float n2 = rauschen(z * 0.33 + vec3(17.0, 3.0, 9.0));
	ader = max(ader, step(abs(n2 - 0.5), 0.011) * zwei * 0.7) * metall;
	// Lichtpulse wandern den Lauf entlang (Modell: Lauf auf +X)
	float fluss = fract(z.x * 0.035 - TIME * (mix(0.45, 1.1, zwei) + 0.9 * drei) + zufall(vec3(z.y, z.z, 7.0)) * 0.08);
	float puls = pow(1.0 - fluss, 5.0);
	// einzelne Zellen funkeln auf
	float funke = step(mix(0.992, 0.978, zwei) - 0.01 * drei, zufall(z + floor(TIME * (mix(5.0, 9.0, zwei) + 5.0 * drei)))) * metall;
	// Fugen: je tiefer die Kehle, desto heller; Stufe I atmet langsam, Stufe II strömt in Wellen zur Mündung
	float laenge = max(spanne.y - spanne.x, 0.01);
	float x01 = clamp((ort.x - spanne.x) / laenge, 0.0, 1.0);
	float tief = hat_fugen * smoothstep(0.93, 0.5, fu.r);
	float atmen = 0.5 + 0.5 * sin(TIME * 1.7);
	float strom = pow(0.5 + 0.5 * sin((x01 * 5.0 - TIME * 1.6) * 6.2832), 3.0);
	float fuge = tief * mix(0.38 + 0.3 * atmen, 0.75 + 1.3 * strom, zwei);
	// Ladungswelle (Stufe II): ein heller Streifen läuft alle 2,6 s vom Schaft zur Mündung
	float takt = mix(2.6, 1.4, drei);
	float welle_ort = fract(TIME / takt) * 1.5 - 0.25;
	float welle = exp(-pow((x01 - welle_ort) / 0.06, 2.0)) * zwei;
	// ab VI läuft eine zweite Welle von der Mündung zurück
	float zurueck_ort = 1.25 - fract(TIME / takt + 0.5) * 1.5;
	welle += exp(-pow((x01 - zurueck_ort) / 0.05, 2.0)) * drei * 0.7;
	// Kantenglut (Stufe II)
	float kante = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * (zwei + drei * 1.5);
	float licht = ader * (mix(0.3, 0.45, zwei) + puls * mix(1.1, 2.0, zwei)) + funke * (0.6 + zwei * 0.8) + kante * 0.22
		+ fuge * (1.0 + welle * 2.5) + welle * (0.12 + 0.5 * metall * step(0.5, ader + tief));
	licht *= staerke * (1.0 + stoss * 1.2) * (1.0 + 0.45 * drei);
	licht += tief * stoss * staerke * 1.6;   // der Schuss schlägt durch die Fugen
	ALBEDO = farbe.rgb * 1.25 * licht;
	ALPHA = clamp(licht, 0.0, 1.0);
}
