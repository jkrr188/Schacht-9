shader_type spatial;
// Was vom Körper bleibt, wenn die Seele heraus ist (Resonanztod._seele): Die Haut wird fahl, von der Wunde aus treten schwarze Adern
// hervor, durch die das letzte Rot zur Brust läuft (abfluss). Er fällt ein (hohl), sackt als leere Hülle zusammen (sack) und zerbröselt
// am Boden (zerfall).
render_mode cull_disabled;

#include "befall.gdshaderinc"

uniform sampler2D atlas : source_color, filter_nearest_mipmap;
uniform vec2 abwicklung = vec2(2.9);
uniform vec3 quelle = vec3(0.0, 1.1, 0.0);   // die Wunde, in der Welt
uniform float weite = 1.3;
uniform float wuchs = 0.0;
uniform float abfluss = 0.0;
uniform float hohl = 0.0;
uniform float sack = 0.0;
uniform float zerfall = 0.0;
uniform float boden = 0.0;
uniform float hoehe = 1.9;
uniform vec3 mitte = vec3(0.0);              // Achse des Körpers, in der Welt

varying vec3 welt;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	welt = w;
	float h = clamp((w.y - boden) / hoehe, 0.0, 1.0);
	// eingefallen: Brust und Bauch ziehen sich zur Achse zurück
	vec2 seit = w.xz - mitte.xz;
	float rumpf = smoothstep(0.30, 0.55, h) * smoothstep(1.02, 0.75, h);
	seit *= 1.0 - hohl * (0.10 + 0.24 * rumpf);
	// leere Haut: die Knie geben nach, alles faltet sich übereinander und läuft am Boden auseinander
	float s = sack * sack * (3.0 - 2.0 * sack);
	float unten = 1.0 - pow(1.0 - s, 1.0 + 0.6 * h);
	float falte = sin(h * 17.0 + mitte.x * 7.0) * 0.10 + sin(h * 7.0 + mitte.z * 5.0) * 0.16;
	seit += vec2(falte, -falte * 0.7) * s * (1.0 - s * 0.4);
	seit *= 1.0 + 0.55 * s * s;
	w.xz = mitte.xz + seit;
	w.y = boden + (w.y - boden) * mix(1.0, 0.07, unten) + 0.015 * s;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV * abwicklung;
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	// die Hülle faltet sich: Normalen aus der verformten Fläche
	vec3 n = normalize(mix(normalize(NORMAL), normalize(cross(py, px)), clamp(sack * 3.0, 0.0, 1.0)));
	vec2 ux = dFdx(uv);
	vec2 uy = dFdy(uv);
	vec3 p1 = cross(py, n);
	vec3 p2 = cross(n, px);
	vec3 t = p1 * ux.x + p2 * uy.x;
	vec3 b = p1 * ux.y + p2 * uy.y;
	float f = inversesqrt(max(max(dot(t, t), dot(b, b)), 1e-12));
	t *= f;
	b *= f;
	vec4 fo = texture(form, uv * kachel);
	vec4 gl = texture(glutbild, uv * kachel);
	float glimmen = 0.0;
	if (zerfall > 0.0) {
		float d = fo.a - (zerfall * 1.1 - 0.05);
		if (d < 0.0) {
			discard;
		}
		glimmen = 1.0 - smoothstep(0.0, 0.05, d);
	}
	float fern = distance(welt, quelle) / weite;
	float da = smoothstep(wuchs + 0.05, wuchs - 0.12, fern * 0.85 + fo.a * 0.15);
	float ader = smoothstep(0.42, 0.85, gl.r) * da;
	float unter = smoothstep(0.10, 0.6, gl.r) * da;      // bläulich durch die Haut scheinend
	float fein = texture(rauschen, uv * 3.1).a;
	vec3 haut = texture(atlas, UV).rgb;
	float grau = dot(haut, vec3(0.3, 0.59, 0.11));
	vec3 tot = mix(vec3(grau), haut, 0.10) * vec3(0.80, 0.80, 0.78) * (0.70 + 0.4 * fein) + 0.03;
	tot *= 1.0 - 0.30 * smoothstep(0.35, 0.75, 1.0 - fo.b) * da;      // Furchen zwischen den Strängen
	tot *= mix(vec3(1.0), vec3(0.50, 0.46, 0.55), unter);
	vec3 farbig = mix(haut, tot, da);
	ALBEDO = mix(farbig, vec3(0.010, 0.006, 0.010), ader * 0.85);
	ROUGHNESS = mix(0.85, 0.35, ader);
	METALLIC = 0.0;
	// das letzte Leben: Rot läuft in den Adern zur Brust
	float front = fern - (1.25 - abfluss * 1.45);
	float zug = exp(-front * front * 26.0) * step(0.001, abfluss) * (1.0 - smoothstep(0.85, 1.0, abfluss));
	EMISSION = farbe * (ader * ader * zug * 1.7 + unter * zug * 0.10) * leuchten + farbe * glimmen * 0.25;
	NORMAL = normalize(n + (t * (fo.r * 2.0 - 1.0) + b * (fo.g * 2.0 - 1.0)) * da * 0.9);
	if (!FRONT_FACING) {
		ALBEDO = vec3(0.012, 0.010, 0.010);
		EMISSION = vec3(0.0);
		NORMAL = -n;
	}
}
