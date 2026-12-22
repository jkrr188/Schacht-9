shader_type spatial;
// Funke: Strich in Flugrichtung (Teilchen mit align_y), der sich um diese Achse zum Betrachter dreht. Heller Kopf, dünner
// Schweif. Farbe und Abkühlen kommen aus der Teilchenfarbe (Effektwerk.funken).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float kraft = 1.0;

varying float duenn;

void vertex() {
	vec3 p = MODEL_MATRIX[3].xyz;
	vec3 y = MODEL_MATRIX[1].xyz;
	vec3 weg = CAMERA_POSITION_WORLD - p;
	vec3 x = cross(y, weg);
	float l = length(x);
	x = l > 1e-5 ? x / l : vec3(1.0, 0.0, 0.0);
	float w = length(MODEL_MATRIX[0].xyz) * abs(VERTEX.x);
	float punkt = length(weg) * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	duenn = clamp(w / (punkt * 1.1), 0.12, 1.0);
	vec3 o = p + x * sign(VERTEX.x) * max(w, punkt * 1.1) + y * VERTEX.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(o, 1.0);
}

void fragment() {
	float q = abs(UV.x * 2.0 - 1.0);
	float l = 1.0 - UV.y;                       // 0 Ende des Schweifs, 1 Kopf
	float k = exp(-q * q * 7.0) * pow(l, 1.7) * smoothstep(1.0, 0.93, l);
	ALBEDO = COLOR.rgb * COLOR.a * k * kraft * duenn;
}
