shader_type spatial;
// Knochen im Röntgenblitz (resonanztod.gd): dunkle Schatten im leuchtenden Körper. Sie liegen hinter der Haut; darum rückt der Shader sie auf dem
// Blickstrahl um eine Körperdicke zum Auge. Im Bild bleiben sie, wo sie sind, und was davor steht, verdeckt sie trotzdem.
render_mode unshaded, blend_mix, cull_back, shadows_disabled, fog_disabled;

uniform float dicke = 0.42;      // Meter

void vertex() {
	vec3 p = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float l = length(p);
	POSITION = PROJECTION_MATRIX * vec4(p * (max(l - dicke, 0.08) / max(l, 0.001)), 1.0);
}

void fragment() {
	float c = abs(dot(normalize(NORMAL), VIEW));
	ALBEDO = mix(vec3(0.02, 0.13, 0.17), vec3(0.003, 0.010, 0.014), c);
}
