shader_type spatial;
// Bruchstücke, die fliegen, trudeln, aufschlagen, einmal springen und liegen bleiben (Kristallwuchs.bruch). Die ganze Bahn rechnet die
// Grafikkarte aus zeit: INSTANCE_CUSTOM.xyz = Anfangstempo, w = Zufall. Am Ende zerfallen sie, wo sie liegen.
render_mode cull_disabled;

#include "../effekte/kristall.gdshaderinc"

uniform float zeit = 0.0;         // Sekunden seit dem Bruch
uniform float dauer = 2.6;        // bis alles weg ist
uniform float boden = 0.0;        // Welthöhe
uniform float fall = 11.0;        // m/s²
uniform float stein = 0.0;        // 1: Erdbrocken statt Kristall

varying vec3 ort;
varying flat vec3 achse;   // jede Fläche ist eben
varying vec3 auge;
varying flat float eigen;
varying flat float abgekuehlt;

void vertex() {
	eigen = INSTANCE_CUSTOM.w;
	vec3 v = INSTANCE_CUSTOM.xyz;
	vec3 p = MODEL_MATRIX[3].xyz;
	vec3 mass = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	float unten = boden + min(mass.x, mass.z) * 0.10;
	// erster Flug bis zum Aufschlag, dann ein flacher Sprung, dann Ruhe
	float h = max(p.y - unten, 0.0);
	float t1 = (v.y + sqrt(max(v.y * v.y + 2.0 * fall * h, 0.0))) / fall;
	float t = min(zeit, t1);
	vec3 o = p + v * t;
	o.y -= 0.5 * fall * t * t;
	float hoch = (fall * t1 - v.y) * (0.18 + 0.16 * eigen);
	float t2 = 2.0 * hoch / fall;
	float s = clamp(zeit - t1, 0.0, t2);
	o.xz += v.xz * 0.42 * s;
	o.y += hoch * s - 0.5 * fall * s * s;
	float rutsch = max(zeit - t1 - t2, 0.0);
	o.xz += v.xz * 0.16 * (1.0 - exp(-rutsch * 7.0)) / 7.0;
	float w = (t + s * 0.6) * (5.0 + 13.0 * eigen) + eigen * TAU;
	vec3 d = normalize(fract(sin(vec3(1.0, 2.3, 3.1) * (eigen * 57.3 + 0.7)) * 4375.85) * 2.0 - 1.0 + vec3(0.001));
	mat3 r = mat3(1.0) * cos(w) + (1.0 - cos(w)) * outerProduct(d, d) + sin(w) * mat3(vec3(0.0, d.z, -d.y), vec3(-d.z, 0.0, d.x), vec3(d.y, -d.x, 0.0));
	float schwund = 1.0 - smoothstep(dauer * (0.62 + 0.2 * eigen), dauer * (0.80 + 0.2 * eigen), zeit);
	mat3 lage = r * mat3(MODEL_MATRIX);
	vec3 q = lage * VERTEX * schwund;
	achse = NORMAL;
	ort = VERTEX * mass + eigen * 5.0;
	vec3 n = normalize(r * (mat3(MODEL_MATRIX) * (NORMAL / (mass * mass))));
	mat3 rein = mat3(lage[0] / mass.x, lage[1] / mass.y, lage[2] / mass.z);
	auge = (o + q - CAMERA_POSITION_WORLD) * rein;
	abgekuehlt = clamp(zeit / (dauer * 0.55), 0.0, 1.0);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(o + q, 1.0)).xyz;
	NORMAL = normalize(transpose(mat3(MODEL_MATRIX)) * n);
}

void fragment() {
	Kristall k = kristall(ort, normalize(achse), normalize(auge), 0.25 + 0.6 * COLOR.r, fract(COLOR.g + eigen));
	float kalt = 1.0 - abgekuehlt;
	vec3 erde = vec3(0.115, 0.105, 0.095) * (0.55 + 0.7 * k.sprung + 0.3 * eigen);
	ALBEDO = mix(k.stoff, erde, stein);
	METALLIC = 0.0;
	SPECULAR = mix(0.42, 0.3, stein);
	ROUGHNESS = mix(k.rauheit, 0.95, stein);
	EMISSION = k.licht * (0.22 + 0.9 * kalt * kalt) * (1.0 - stein);
}
