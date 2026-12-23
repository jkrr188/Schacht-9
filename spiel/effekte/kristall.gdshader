shader_type spatial;
// Kristall aus der Tiefe (kristall.gdshaderinc) für Spitzen, Drusen und Scherben aus assets/effekte/netze.glb (Eckfarbe: Rot = Höhe,
// Grün = Zufall je Teil). trudeln: als Teilchen dreht sich jede Scherbe um ihre eigene Achse.
render_mode cull_back;

#include "kristall.gdshaderinc"

uniform float trudeln = 0.0;     // Umdrehungen über das Leben

varying vec3 ort;
varying flat vec3 achse;   // jede Fläche ist eben
varying vec3 auge;
varying flat float eigen;

void vertex() {
	eigen = 0.0;
	if (trudeln > 0.0) {
		vec4 z = fract(sin(vec4(0.0, 0.37, 0.71, 0.13) + float(INSTANCE_ID) * vec4(12.99, 78.23, 37.72, 53.4)) * 43758.5);
		vec3 d = normalize(z.xyz * 2.0 - 1.0 + vec3(0.001));
		float w = (z.w + INSTANCE_CUSTOM.y * trudeln * (0.4 + z.x)) * TAU;
		mat3 r = mat3(1.0) * cos(w) + (1.0 - cos(w)) * outerProduct(d, d)
			+ sin(w) * mat3(vec3(0.0, d.z, -d.y), vec3(-d.z, 0.0, d.x), vec3(d.y, -d.x, 0.0));
		VERTEX = r * VERTEX;
		NORMAL = r * NORMAL;
		eigen = z.x;
	}
	vec3 mass = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	mat3 dreh = mat3(MODEL_MATRIX[0].xyz / mass.x, MODEL_MATRIX[1].xyz / mass.y, MODEL_MATRIX[2].xyz / mass.z);
	ort = VERTEX * mass + eigen;
	achse = NORMAL;
	auge = ((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD) * dreh;
}

void fragment() {
	Kristall k = kristall(ort, normalize(achse), normalize(auge), COLOR.r, fract(COLOR.g + eigen));
	ALBEDO = k.stoff;
	METALLIC = 0.0;
	SPECULAR = 0.42;
	ROUGHNESS = k.rauheit;
	EMISSION = k.licht;
}
