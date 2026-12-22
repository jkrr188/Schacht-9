shader_type spatial;
// Kristalle, die aus Boden oder Körper brechen (Kristallwuchs.strauss, MultiMesh aus netze.glb: Fuß im Ursprung, 1 m hoch). Jeder
// stößt zu seiner Zeit heraus (INSTANCE_CUSTOM.x), schießt über und setzt sich. vergehen: Er wird trüb, bekommt Risse und bricht von der
// Spitze her weg.
render_mode cull_disabled;

#include "../effekte/kristall.gdshaderinc"

uniform float wuchs = 1.0;        // 0 … 1: die Welle läuft durch alle Kristalle
uniform float ueber = 0.16;       // Überschwinger
uniform float vergehen = 0.0;     // 0 … 1

varying vec3 ort;
varying flat vec3 achse;   // jede Fläche ist eben
varying vec3 auge;
varying flat vec4 eigen;

void vertex() {
	eigen = INSTANCE_CUSTOM;
	float g = clamp((wuchs - eigen.x * 0.62) / 0.38, 0.0, 1.0);
	float raus = 1.0 - pow(1.0 - g, 3.0) + ueber * sin(min(g * 1.35, 1.0) * PI) * (1.0 - g * 0.25);
	vec3 mass = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	mat3 dreh = mat3(MODEL_MATRIX[0].xyz / mass.x, MODEL_MATRIX[1].xyz / mass.y, MODEL_MATRIX[2].xyz / mass.z);
	ort = VERTEX * mass + eigen.y * 5.0;
	achse = NORMAL;
	VERTEX.xz *= 0.55 + 0.45 * min(raus, 1.0);
	VERTEX.y -= (1.0 - raus) * 1.08;
	if (g <= 0.0) {
		VERTEX = vec3(0.0);
	}
	auge = ((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD) * dreh;
}

void fragment() {
	Kristall k = kristall(ort, normalize(achse), normalize(auge), COLOR.r, fract(COLOR.g + eigen.y));
	float weg = clamp(vergehen * 1.6 - eigen.x * 0.5, 0.0, 1.0);
	if (weg > 0.0) {
		float halt = (1.0 - COLOR.r) * 0.62 + (1.0 - k.sprung) * 0.30 + COLOR.g * 0.08;
		float d = halt - (weg * 1.25 - 0.25);
		if (d < 0.0) {
			discard;
		}
		k.licht += farbe * smoothstep(0.05, 0.0, d) * 0.25 * (1.0 - weg);
	}
	ALBEDO = FRONT_FACING ? k.stoff : vec3(0.02);
	METALLIC = 0.0;
	SPECULAR = 0.42;
	ROUGHNESS = k.rauheit;
	EMISSION = k.licht * (FRONT_FACING ? 1.0 : 0.6);
}
