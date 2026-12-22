shader_type spatial;
// Tod durch das Echo: Der Körper wird in einem Schlag zu Asche (von der Wunde aus, mit den Klangfiguren des Befalls), steht als graue Hülle
// noch da und zerfällt dann von der Seite her, von der der Schuss kam: Erst lockert sich der Rand zu Körnern, dann ist er fort.
render_mode cull_disabled;

#include "befall.gdshaderinc"
#include "koerner.gdshaderinc"

uniform sampler2D atlas : source_color, filter_nearest_mipmap;
uniform vec2 abwicklung = vec2(2.9);
uniform vec3 quelle = vec3(0.0, 1.1, 0.0);       // Wunde, in der Welt
uniform vec3 schuss = vec3(0.0, 0.0, -1.0);      // Richtung des Schusses (waagrecht)
uniform float wuchs = 0.0;                       // 0 Haut, 1 ganz Asche
uniform float zerfall = 0.0;                     // 0 steht, 1 fort
uniform float weite = 1.3;

varying vec3 welt;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	welt = w;
	float seite = dot(w - quelle, schuss);
	// was schon bröckelt, treibt mit dem Schall davon
	float lose = clamp(zerfall * 1.5 - (seite + 0.5) * 0.9, 0.0, 1.0);
	w += (schuss * 0.30 + vec3(0.0, 0.05, 0.0)) * lose * lose;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV * abwicklung;
	vec3 n = normalize(NORMAL);
	Befall e = befall_flach(uv, vec2(0.0), 0.0);
	float g = korngroesse(0.012, -VERTEX.z, PROJECTION_MATRIX[1][1], VIEWPORT_SIZE.y);
	float fein = texture(rauschen, uv * 1.1).r;
	float grob = texture(rauschen, welt.xy * 0.75 + welt.zy * 0.43).r * 0.55 + texture(rauschen, uv * 2.3 + 0.2).r * 0.45;
	vec3 los;
	float korn = koerner(welt, g, 1.0, los);
	float d = 1.0;
	if (zerfall > 0.0) {
		float seite = clamp(dot(welt - quelle, schuss) * 0.85 + 0.5, 0.0, 1.0);
		d = seite * 0.62 + grob * 0.22 + e.ordnung * 0.16 - (zerfall * 1.25 - 0.12);
		// nahe der Bruchkante löst er sich in Körner auf
		if (d < 0.0 || (d < 0.3 && !FRONT_FACING) || (d < 0.26 && los.x > pow(d / 0.26, 0.6) * 0.9 * korn + 0.1 * korn)) {
			discard;
		}
	}
	float dran = e.ordnung * 0.35 + clamp(distance(welt, quelle) / weite, 0.0, 1.4) * 0.65;
	float da = smoothstep(wuchs + 0.03, wuchs - 0.05, dran) * step(0.001, wuchs);
	vec3 bild = texture(atlas, UV).rgb;
	float grau = dot(bild, vec3(0.3, 0.59, 0.11));
	// Asche: die alten Farben sind noch als Grau zu ahnen, Risse sind verkohlt, auf den Klangfiguren liegt der helle Staub
	float riss = smoothstep(0.30, 0.02, abs(fein - 0.5) * 6.0);
	float flaum = texture(rauschen, uv * 0.45 + 0.7).g;
	vec3 asche = vec3(0.155, 0.150, 0.146) * (0.12 + 3.4 * grau) * (0.55 + 0.9 * fein) * (0.85 + 0.3 * los.y);
	asche = mix(asche, vec3(0.36, 0.355, 0.345) * (0.5 + 0.9 * fein), smoothstep(0.4, 0.9, flaum) * 0.35);   // hell durchgebrannte Stellen
	asche = mix(asche, vec3(0.020, 0.018, 0.017), riss * 0.85);
	asche *= 1.0 + 0.45 * e.deckung;
	asche = mix(asche, vec3(0.34, 0.335, 0.33), smoothstep(0.26, 0.0, d) * 0.6);
	ALBEDO = mix(bild, asche, da);
	ROUGHNESS = mix(0.85, 1.0, da);
	SPECULAR = mix(0.35, 0.05, da);
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec2 ux = dFdx(uv);
	vec2 uy = dFdy(uv);
	vec3 p1 = cross(py, n);
	vec3 p2 = cross(n, px);
	vec3 t = p1 * ux.x + p2 * uy.x;
	vec3 b = p1 * ux.y + p2 * uy.y;
	float f = inversesqrt(max(max(dot(t, t), dot(b, b)), 1e-12));
	NORMAL = normalize(n + (t * e.relief.x + b * e.relief.y) * f * da * 0.45 + (los - 0.5) * 0.45 * da);
	EMISSION = e.licht * da * 0.12;
	if (!FRONT_FACING) {
		ALBEDO = vec3(0.10, 0.097, 0.094) * (0.5 + fein);
		EMISSION = vec3(0.0);
		NORMAL = -n;
	}
}
