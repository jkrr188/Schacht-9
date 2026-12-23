shader_type spatial;
// Die Seele (Seelenbild.gestalt): ein menschlicher Umriss aus Rauchfäden (seele_gestalt.webp aus blender/effekte_seele.py), der sich aus
// dem Körper löst (austritt), sich windet und dann mit dem Kopf voran zum Spieler gerissen wird (sog, ziel). Was näher am Kopf ist,
// reißt zuerst los, darum zieht sich die Gestalt lang wie nasses Tuch. Dunkelt ab, wo sie dicht ist, und leuchtet nur in den Fäden.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D bild : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform sampler2D tiefe : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 farbe : source_color = vec3(1.0, 0.18, 0.22);
uniform float nummer = 0.0;       // 0 greift, 1 presst die Hände an den Kopf
uniform float spiegel = 1.0;      // −1: seitenverkehrt
uniform float austritt = 1.0;     // 0 steckt im Körper, 1 ist heraus
uniform float sog = 0.0;          // 0…1 unterwegs
uniform vec3 ziel = vec3(0.0);    // Welt
uniform float bogen = 0.5;        // Meter, die der Weg steigt
uniform float leben = 1.0;
uniform float kraft = 1.0;
uniform float zufall = 0.0;

varying float weg;
varying float nah;

void vertex() {
	// VERTEX: x −0,6…0,6, y −1,2…1,2 (Meter); UV.y 0 Kopf … 1 Ende der Fahnen
	float h = UV.y;
	vec3 fuss = MODEL_MATRIX[3].xyz;
	float mass = length(MODEL_MATRIX[1].xyz);
	vec3 o = vec3(0.0, 1.0, 0.0);
	vec3 zum = CAMERA_POSITION_WORLD - fuss;
	vec3 r = normalize(cross(o, vec3(zum.x, 0.001, zum.z)));
	// beim Austritt reißt es erst den Kopf heraus, die Glieder hängen nach
	float a = smoothstep(0.0, 1.0, clamp(austritt * 1.7 - h * 0.7, 0.0, 1.0));
	float t = TIME * 1.0 + zufall * 20.0;
	float hang = h * h;
	float schlag = sin(h * 5.5 - t * 7.5) * 0.09 * hang + sin(h * 11.0 - t * 11.0) * 0.035 * h + sin(t * 23.0) * 0.012 * (1.0 - h);
	vec2 p = VERTEX.xy;
	p.x = p.x * mix(0.35, 1.0, a) + schlag;
	p.y = mix(0.25 - h * 0.35, p.y, a);
	fuss += normalize(vec3(zum.x, 0.0, zum.z)) * 0.42 * a;   // sie tritt vorn aus der Brust
	vec3 w = fuss + (r * p.x + o * p.y) * mass;
	// der Riss zum Spieler
	float s = smoothstep(0.0, 1.0, clamp(sog * 1.75 - h * 0.75, 0.0, 1.0));
	s *= s;
	float eng = 1.0 - 0.88 * smoothstep(0.0, 0.75, s);
	vec3 bahn = mix(fuss + o * p.y * mass * eng, ziel, s) + o * bogen * 4.0 * s * (1.0 - s);
	w = mix(w, bahn + r * p.x * mass * eng + r * sin(s * 9.0 - t * 9.0) * 0.10 * s * (1.0 - s) * 4.0, smoothstep(0.0, 0.12, s));
	weg = s;
	nah = 0.0;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV;
	// Rauch wandert: das Gewebe fließt an sich selbst hinab, unten stärker
	vec2 q = vec2(uv.x * 0.7 + zufall, uv.y * 0.9 - TIME * 0.22);
	vec2 w = texture(rauschen, q).rg - 0.5;
	vec2 w2 = texture(rauschen, q * 2.7 + 0.3).rg - 0.5;
	uv += (w * 0.055 + w2 * 0.022) * (0.18 + uv.y * 1.2) * (1.0 + 2.0 * weg);
	uv = clamp(uv, vec2(0.004), vec2(0.996));
	uv.x = spiegel < 0.0 ? 1.0 - uv.x : uv.x;
	vec2 b = vec2((uv.x + nummer) * 0.5, uv.y);
	vec3 f = texture(bild, b).rgb;
	// Nachbild: der Kopf zuckt, man sieht ihn doppelt
	float zuck = step(0.72, fract(sin(floor(TIME * 19.0) * 12.9898 + zufall * 50.0) * 43758.5453)) * (1.0 - smoothstep(0.1, 0.35, UV.y));
	vec3 g = texture(bild, b + vec2(0.012, 0.004) * zuck).rgb;
	f = mix(f, max(f * 0.75, g * 0.85), zuck);
	float auf = 1.0 - leben;
	float halt = smoothstep(auf * 1.25 - 0.16, auf * 1.25, (1.0 - f.b) + (w.x + w2.y) * 0.25 + 0.02);
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(tiefe, SCREEN_UV).r, 1.0);
	float saum = clamp((-p.z / p.w + VERTEX.z) / 0.12 + 0.35, 0.0, 1.0) * smoothstep(0.45, 1.5, -VERTEX.z);
	float da = halt * saum * smoothstep(0.0, 0.25, leben);
	// Blut im Herzen, bleich an den Rändern: Fäden wie nasses Papier, nur die dichtesten Stellen glühen
	float herz = exp(-dot((UV - vec2(0.5, 0.27)) * vec2(5.0, 6.0), (UV - vec2(0.5, 0.27)) * vec2(5.0, 6.0)));
	float t1 = fract(TIME * 1.6 + zufall);
	float schlag = exp(-pow((t1 - 0.12) / 0.06, 2.0)) + 0.7 * exp(-pow((t1 - 0.36) / 0.07, 2.0));
	vec3 bleich = mix(vec3(0.62, 0.50, 0.46), farbe * 1.05, 0.30 + 0.5 * smoothstep(0.25, 0.8, UV.y) + 0.3 * weg);
	vec3 licht = bleich * f.r * (0.55 + 0.75 * f.r) + farbe * f.r * herz * (0.5 + 2.2 * schlag) + farbe * f.g * herz * 0.10;
	licht += farbe * pow(f.r, 2.0) * weg * 1.6;
	ALBEDO = licht * kraft * da + vec3(0.016, 0.006, 0.007) * f.g * da;
	ALPHA = clamp(f.g * 0.80, 0.0, 1.0) * da * (1.0 - 0.5 * weg);
}
