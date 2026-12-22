shader_type spatial;
// Kugelblitz: eine dünne Haut, in der wie in einer Plasmakugel Entladungen vom Kern nach außen tasten. Jeder Faden ist ein echter Strich im
// Inneren (Abstand Blickstrahl zu Strecke), mit Rauschen verzackt, und schlägt unter der Haut ein. Netz: Kugel mit Radius 1.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform vec3 farbe : source_color = vec3(0.25, 0.9, 1.0);
uniform float kraft = 1.0;       // flackert mit jeder Entladung
uniform float zufall = 0.0;
uniform int faeden = 7;

varying vec3 ort;
varying vec3 auge;

void vertex() {
	auge = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	// die Haut wabert
	float n = textureLod(rauschen, VERTEX.xy * 0.25 + TIME * 0.16 + zufall, 4.5).r + textureLod(rauschen, VERTEX.zy * 0.3 - TIME * 0.13, 4.5).g;
	VERTEX *= 1.0 + (n - 1.0) * 0.12;
	ort = VERTEX;
}

float hash(float x) {
	return fract(sin(x * 127.1 + zufall * 311.7) * 43758.5453);
}

void fragment() {
	vec3 v = normalize(ort - auge);
	float c = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 licht = vec3(0.0);
	float t = TIME + zufall * 17.0;
	for (int i = 0; i < faeden; i++) {
		float f = float(i);
		// jeder Faden wandert langsam und springt ab und zu an eine andere Stelle
		float sprung = floor(t * (0.9 + 0.5 * hash(f)) + f * 0.37);
		vec3 e = normalize(vec3(hash(f + sprung * 1.7), hash(f + sprung * 2.3 + 5.0), hash(f + sprung * 3.1 + 9.0)) * 2.0 - 1.0
			+ 0.35 * vec3(sin(t * 1.3 + f), cos(t * 1.7 + f * 2.0), sin(t * 1.1 + f * 3.0)));
		// nächster Punkt zwischen Blickstrahl (auge + a v) und Strecke 0 … e
		float ev = dot(e, v);
		vec3 w0 = -auge;
		float nenner = max(1.0 - ev * ev, 0.02);
		float s = clamp((ev * dot(v, w0) - dot(e, w0)) / nenner, 0.04, 0.96);
		vec3 q = e * s - auge;
		vec3 quer = q - v * dot(q, v);
		// Zacken: grob und fein, 24 neue Formen je Sekunde
		float takt = floor(t * 24.0) * 0.173 + f * 0.31;
		// (grobe Mip-Stufen: feines Rauschen zerrisse den Strich in Punkte)
		float z = textureLod(rauschen, vec2(s * 0.30 + takt, f * 0.13), 4.0).r - 0.5;
		float z2 = textureLod(rauschen, vec2(s * 0.85 - takt, f * 0.29), 3.0).b - 0.5;
		// nur quer zum Faden: längs verschoben, verschmierte er
		quer += normalize(cross(v, e) + 0.0001) * (z + z2 * 0.4) * 0.85 * sqrt(s);
		float d = length(quer);
		float an = step(0.22, hash(f * 3.0 + floor(t * 15.0)));
		float strich = 0.0010 / (d * d + 0.00022) * mix(1.0, 0.45, s);
		licht += (mix(farbe, vec3(1.0), 0.62) * min(strich, 4.0) + farbe * 0.0022 / (d + 0.03)) * an;
		// Einschlag unter der Haut
		float fleck = max(dot(normalize(ort), e), 0.0);
		licht += farbe * pow(fleck, 500.0) * 2.2 * an;
	}
	float k = length(cross(v, -auge));   // Abstand des Blickstrahls vom Kern
	float puls = 0.75 + 0.5 * hash(floor(t * 19.0));
	licht += mix(farbe, vec3(1.0), 0.8) * exp(-k * k / 0.0025) * 5.0 * puls + farbe * exp(-k * 9.0) * 0.28 * puls;
	float schlieren = texture(rauschen, ort.xy * 0.45 + vec2(t * 0.06, zufall)).r;
	float haut = pow(1.0 - c, 4.0);
	licht += farbe * haut * (0.03 + 0.8 * schlieren * schlieren);
	ALBEDO = licht * kraft;
	// innen steht ionisierte Luft: dunkelt den Hintergrund etwas ab, so tragen die Fäden auch vor hellen Wänden
	ALPHA = clamp(0.72 * smoothstep(0.0, 0.6, c), 0.0, 1.0) * min(kraft, 1.0);
}
