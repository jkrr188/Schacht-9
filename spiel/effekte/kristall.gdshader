shader_type spatial;
// Kristall aus der Tiefe: dunkles, tiefes Glas mit Sprüngen im Inneren (verschoben nach dem Blickwinkel, als lägen sie
// wirklich darin), Licht, das vom Fuß in den Kristall steigt, und hellen Kanten. Für Spitzen, Drusen und Scherben aus
// assets/effekte/netze.glb (Eckfarbe: Rot = Höhe, Grün = Zufall je Teil). Wächst über wuchs aus dem Boden, zerfällt über leben.
render_mode cull_back;

uniform vec3 farbe : source_color = vec3(0.3, 1.0, 0.45);
uniform sampler2D risse : filter_linear_mipmap, repeat_enable;
uniform float glut = 1.0;        // Licht aus dem Inneren
uniform float dunkel = 0.10;     // Grundton des Glases (Anteil der Farbe)
uniform float dichte = 2.2;      // Wiederholungen der Sprünge je Meter
uniform float puls = 0.0;        // 0…1: Licht steigt in Wellen auf
uniform float stoss = 0.0;       // kurzes Aufblitzen
uniform float leben = 1.0;       // Scherben verglühen
uniform float trudeln = 0.0;     // Scherben als Teilchen: Umdrehungen über das Leben

varying vec3 ort;
varying vec3 achse;

void vertex() {
	if (trudeln > 0.0) {
		vec4 z = fract(sin(vec4(0.0, 0.37, 0.71, 0.13) + float(INSTANCE_ID) * vec4(12.99, 78.23, 37.72, 53.4)) * 43758.5);
		vec3 d = normalize(z.xyz * 2.0 - 1.0 + vec3(0.001));
		float w = (z.w + INSTANCE_CUSTOM.y * trudeln * (0.4 + z.x)) * TAU;
		mat3 r = mat3(1.0) * cos(w) + (1.0 - cos(w)) * outerProduct(d, d)
			+ sin(w) * mat3(vec3(0.0, d.z, -d.y), vec3(-d.z, 0.0, d.x), vec3(d.y, -d.x, 0.0));
		VERTEX = r * VERTEX;
		NORMAL = r * NORMAL;
	}
	ort = VERTEX * vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)) + NODE_POSITION_WORLD * 0.37;
	achse = NORMAL;
}

float spruenge(vec3 p, vec3 n) {
	vec3 a = abs(n);
	vec2 uv = a.y > a.x && a.y > a.z ? p.xz : (a.x > a.z ? p.zy : p.xy);
	return texture(risse, uv * dichte).r;
}

void fragment() {
	vec3 blick = normalize((INV_VIEW_MATRIX * vec4(-VIEW, 0.0)).xyz);
	vec3 n = normalize(achse);
	float fern = clamp(1.0 - dot(NORMAL, VIEW), 0.0, 1.0);
	float r1 = spruenge(ort + blick * 0.035 + COLOR.g * 3.1, n);
	float r2 = spruenge(ort * 0.6 + blick * 0.10 + COLOR.g * 7.7, n);
	float hoehe = COLOR.r;
	float welle = mix(1.0, 0.45 + 1.1 * pow(0.5 + 0.5 * sin((hoehe * 1.4 - TIME * 0.9 + COLOR.g) * TAU), 3.0), puls);
	float innen = (0.10 + 0.9 * pow(1.0 - hoehe, 2.2)) * welle;
	vec3 tief = farbe * dunkel * (0.5 + 0.8 * COLOR.g);
	ALBEDO = tief + vec3(0.02);
	METALLIC = 0.0;
	SPECULAR = 0.9;
	ROUGHNESS = 0.07 + 0.2 * r2;
	vec3 licht = farbe * (innen * 0.9 + r1 * 1.3 * (0.35 + innen) + r2 * 0.5) + mix(farbe, vec3(1.0), 0.45) * pow(fern, 3.5) * 0.75;
	EMISSION = licht * glut * leben + mix(farbe, vec3(1.0), 0.6) * stoss * (0.6 + r1 * 3.0);
}
