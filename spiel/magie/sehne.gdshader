shader_type spatial;
// Nasse Sehnen zwischen zwei Orten (Seelenbild.sehne): mehrere Stränge, die sich umeinander winden, durchhängen und zittern. Ein heller
// Puls schwemmt durch sie hindurch und weitet sie. Sie schießen aus der Wunde (spann), reißen dort ab und ziehen sich zum Ende
// zurück (los). Netz: ein Einheitsschlauch (UV.x Anteil 0…1, NORMAL Richtung aus der Mitte, UV2.x Zufall je Strang, UV2.y Dicke).
render_mode cull_back, shadows_disabled;

uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform vec3 farbe : source_color = vec3(1.0, 0.18, 0.22);
uniform vec3 von = vec3(0.0);     // Welt
uniform vec3 nach = vec3(0.0, 1.0, 0.0);
uniform float dicke = 0.012;      // Meter
uniform float weite = 0.10;       // so weit laufen die Stränge auseinander
uniform float bogen = 0.4;        // Wölbung nach oben (negativ: hängt durch)
uniform float spann = 1.0;
uniform float los = 0.0;
uniform float puls = -1.0;        // Ort des Pulses 0…1
uniform float kraft = 1.0;
uniform float zittern = 1.0;
uniform float zufall = 0.0;

varying float laengs;
varying float eigen;

vec3 bahn(float t, float z) {
	vec3 g = nach - von;
	float l = max(length(g), 0.01);
	vec3 r = normalize(cross(g, vec3(0.0, 1.0, 0.001)));
	vec3 o = cross(r, g / l);
	float bauch = 4.0 * t * (1.0 - t);
	float w = (z * 1.0 + zufall) * TAU + t * (1.5 + 2.2 * z) * min(l, 5.0) * 0.55 + TIME * 0.9;
	float aus = weite * bauch * (0.35 + 0.9 * z);
	float zuck = sin(TIME * 43.0 + t * 19.0 + z * 40.0) * 0.012 * zittern * bauch;
	return von + g * t + vec3(0.0, bogen * bauch * (0.75 + 0.5 * z), 0.0) + r * (cos(w) * aus + zuck) + o * (sin(w * 1.3) * aus + zuck);
}

void vertex() {
	eigen = UV2.x;
	// jeder Strang reißt zu seiner Zeit
	float ab = clamp(los * 1.35 - eigen * 0.35, 0.0, 1.0);
	float t = mix(ab, clamp(spann, 0.001, 1.0), UV.x);
	laengs = t;
	vec3 p = bahn(t, eigen);
	vec3 v = normalize(bahn(t + 0.01, eigen) - bahn(t - 0.01, eigen));
	vec3 x = normalize(cross(v, abs(v.y) < 0.95 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 y = cross(v, x);
	vec3 n = x * NORMAL.x + y * NORMAL.z;
	float knoten = 0.75 + 0.6 * textureLod(rauschen, vec2(t * 1.7 + eigen, eigen * 3.0), 1.0).r;
	float welle = exp(-pow((t - puls) / 0.07, 2.0));
	float spitz = (smoothstep(0.0, 0.10, UV.x) * 0.8 + 0.2) * mix(1.0, 0.3, smoothstep(0.6, 1.0, t));
	float fern = distance(p, CAMERA_POSITION_WORLD);
	float punkt = fern * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	// dicht vor dem Auge nie breiter als ein Finger am ausgestreckten Arm, sonst verdecken die Stränge das Bild
	float d = clamp(dicke * UV2.y * knoten * spitz * (1.0 + 1.5 * welle), punkt * 0.7, max(fern * 0.008, punkt * 0.7)) * (ab >= 0.999 ? 0.0 : 1.0);
	NORMAL = normalize(transpose(mat3(MODEL_MATRIX)) * n);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p + n * d, 1.0)).xyz;
}

void fragment() {
	if (-VERTEX.z < 0.35) {
		discard;
	}
	float c = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float r = texture(rauschen, vec2(laengs * 3.0 + eigen, eigen * 5.0 + UV.y * 0.3)).r;
	float faser = texture(rauschen, vec2(laengs * 0.7 + eigen * 2.0, UV.y * 1.6)).a;
	// dunkles, nasses Fleisch mit fahlen Sehnenfasern; der Puls scheint von innen durch die Haut
	ALBEDO = mix(vec3(0.050, 0.004, 0.006), vec3(0.20, 0.10, 0.08), smoothstep(0.55, 0.85, faser) * 0.6) * (0.6 + 0.8 * r);
	ROUGHNESS = 0.16 + 0.25 * faser;
	SPECULAR = 0.8;
	float welle = exp(-pow((laengs - puls) / 0.075, 2.0));
	float hof = exp(-pow((laengs - puls) / 0.24, 2.0));
	vec3 hell = mix(farbe, vec3(1.0, 0.85, 0.75), 0.55);
	EMISSION = (farbe * (0.006 + hof * 0.40 * c + 0.03 * r * r) + hell * welle * c * c * 2.6) * kraft;
}
