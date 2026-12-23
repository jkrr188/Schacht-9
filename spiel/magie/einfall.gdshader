shader_type spatial;
// Was in das schwarze Loch fällt: Staub, Putz und Asche steigen vom Boden auf, kreisen auf Spiralbahnen hinein, werden dabei immer
// schneller und zu glühenden Strichen. Die Bahnen rechnet der Shader (Netz aus Sogloch._koerner: UV = Ecke, UV2 = Zufall je Korn),
// darum kostet auch ein dichter Strudel nur einen Zeichenaufruf und keine Rechenzeit auf dem Prozessor.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;

uniform vec3 farbe : source_color = vec3(0.62, 0.3, 1.0);
uniform vec3 stoff : source_color = vec3(0.33, 0.30, 0.27);
uniform sampler2D formen : filter_linear_mipmap, repeat_disable;   // flocken.webp
uniform float innen = 0.25;      // hier verschwinden sie (Meter)
uniform float aussen = 3.0;      // so weit weg heben sie ab
uniform float tief = 1.2;        // Höhe des Lochs über dem Boden
uniform float dauer = 1.5;       // Sekunden für einen Fall
uniform float drall = 5.0;       // Umdrehung (rad)
uniform float gross = 0.03;
uniform float einmal = -1.0;     // 0 … 1: alle fallen einmal (Tod), sonst fallen immer neue nach
uniform float kraft = 1.0;       // Glühen
uniform float deckung = 1.0;

varying vec4 anteil;             // x Weg 0…1, y Streckung, z Zufall, w Hitze (nah am Loch)
varying flat vec2 feld;

float zufallszahl(float n) {
	return fract(sin(n * 78.233) * 43758.5453);
}

vec3 bahn(float t, vec4 z) {
	float start = mix(aussen * 0.35, aussen, sqrt(z.x));
	float r = mix(innen * 0.6, start, pow(1.0 - t, 0.62));
	float w = z.y * TAU + drall * (0.7 + 0.6 * z.z) * (1.0 / (r + 0.22) - 1.0 / (start + 0.22));
	float auf = smoothstep(0.0, 0.85, t);
	float y = mix(-tief + 0.05 + z.w * 0.9 * tief * z.w, 0.0, auf) + sin(w + z.x * 9.0) * r * 0.16 * auf;
	return vec3(cos(w) * r, y, sin(w) * r);
}

void vertex() {
	vec4 z = vec4(UV2, zufallszahl(UV2.x + 0.31), zufallszahl(UV2.y + 0.73));
	float t = einmal >= 0.0 ? clamp(einmal * (1.0 + z.w * 0.5) - z.w * 0.25, 0.0, 1.0) : fract(TIME / (dauer * (0.7 + 0.7 * z.z)) + z.w);
	vec3 p = (MODEL_MATRIX * vec4(bahn(t, z), 1.0)).xyz;
	vec3 vor = (MODEL_MATRIX * vec4(bahn(max(t - 0.03, 0.0), z), 1.0)).xyz;
	vec3 weg = p - vor;
	float lang = length(weg);
	vec3 y = lang > 1e-4 ? weg / lang : vec3(0.0, 1.0, 0.0);
	vec3 zu = normalize(CAMERA_POSITION_WORLD - p);
	vec3 x = normalize(cross(y, zu) + vec3(1e-5));
	float g = gross * (0.4 + 1.2 * z.x * z.x) * smoothstep(0.0, 0.1, t) * smoothstep(1.0, 0.97, t);
	float zieh = smoothstep(0.35, 0.95, t);
	float breit = g * mix(1.0, 0.2, zieh);
	float hoch = max(g, min(lang * zieh, 0.28) * 1.1);
	vec3 o = p + x * (UV.x - 0.5) * breit * 2.0 + y * (UV.y - 1.0 + 0.5 * (1.0 - zieh)) * hoch * 2.0;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o, 1.0);
	VERTEX = (VIEW_MATRIX * vec4(o, 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(zu, 0.0)).xyz);
	float r = length(p - MODEL_MATRIX[3].xyz) / length(MODEL_MATRIX[0].xyz);
	anteil = vec4(t, zieh, z.x, smoothstep(innen * 5.5 + 0.15, innen * 1.6, r));
	feld = floor(vec2(z.z, z.w) * 3.99);
}

void fragment() {
	float korn = texture(formen, (clamp(UV, vec2(0.02), vec2(0.98)) + feld) * 0.25).a;
	float q = abs(UV.x * 2.0 - 1.0);
	float strich = exp(-q * q * 5.0) * pow(UV.y, 1.4) * smoothstep(1.0, 0.94, UV.y);
	ALPHA = smoothstep(0.4, 1.3, -VERTEX.z) * clamp(mix(korn, strich, smoothstep(0.15, 0.6, anteil.y)), 0.0, 1.0) * deckung;
	ALBEDO = stoff * (0.5 + 0.8 * anteil.z);
	ROUGHNESS = 1.0;
	// erst Staub im Lampenlicht, dann glimmt er, erst dicht am Loch brennt er
	vec3 glut = mix(farbe * vec3(0.5, 0.35, 0.6), vec3(4.0, 1.5, 0.5), smoothstep(0.35, 0.9, anteil.w));
	EMISSION = glut * anteil.w * (0.3 + anteil.z) * kraft;
}
