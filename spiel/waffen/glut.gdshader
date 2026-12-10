shader_type spatial;
// Tarnung „Glut“ der Schlagwetter: schwarzer Schlackestein mit Rissen, in denen es glüht und pulst.
// Gerechnet im Raster (pixel), damit es zu den Pixel-Kacheln der anderen Waffen passt.

uniform vec3 versatz = vec3(0.0);
uniform float pixel = 22.0;
uniform float zellen = 3.4;
uniform float glut = 2.6;

varying vec3 ort;

void vertex() {
	ort = VERTEX + versatz;
}

vec3 wirr(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return fract(sin(p) * 43758.5453);
}

void fragment() {
	vec3 p = (floor(ort * pixel) + 0.5) / pixel * zellen;
	vec3 zelle = floor(p);
	vec3 lage = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	float kennung = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			for (int z = -1; z <= 1; z++) {
				vec3 n = vec3(float(x), float(y), float(z));
				vec3 w = wirr(zelle + n);
				float d = length(n + w - lage);
				if (d < d1) {
					d2 = d1;
					d1 = d;
					kennung = w.x;
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
	}
	float riss = 1.0 - smoothstep(0.03, 0.16, d2 - d1);
	float puls = 0.55 + 0.45 * sin(TIME * 1.7 + kennung * 6.283 + p.x * 0.8);
	vec3 stein = mix(vec3(0.028, 0.026, 0.028), vec3(0.085, 0.07, 0.062), kennung);
	vec3 heiss = mix(vec3(1.0, 0.2, 0.02), vec3(1.0, 0.78, 0.25), riss * puls);
	ALBEDO = mix(stein, vec3(0.35, 0.06, 0.0), riss);
	ROUGHNESS = mix(0.72, 0.45, riss);
	METALLIC = 0.25;
	EMISSION = heiss * riss * (0.35 + puls) * glut;
}
