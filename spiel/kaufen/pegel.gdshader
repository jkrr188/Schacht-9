shader_type spatial;
// Stimmpegel am Stimmwerk der Resonanzkammer: zehn Felder, die von unten nach oben in der Farbe der Resonanz aufleuchten.
// ueber = 1: Stufe II überschwingt, alle Felder blinken, die oberen glühen weiß.
render_mode unshaded, cull_back, shadows_disabled;

uniform vec4 farbe : source_color = vec4(0.6, 0.3, 1.0, 1.0);
uniform float stand = 0.0;
uniform float ueber = 0.0;

void fragment() {
	float felder = 10.0;
	float v = 1.0 - UV.y;
	float feld = floor(v * felder);
	float innen = fract(v * felder);
	float form = step(0.16, innen) * step(innen, 0.84) * step(0.14, UV.x) * step(UV.x, 0.86);
	float an = step(feld + 0.5, stand * felder);
	float blinken = ueber * step(0.5, fract(TIME * 7.0));
	an = max(an, blinken);
	vec3 licht = mix(farbe.rgb, vec3(1.0, 0.95, 0.9), smoothstep(6.5, 9.5, feld) * (0.35 + 0.65 * ueber)) * (1.2 + feld * 0.08);
	vec3 aus = vec3(0.045, 0.05, 0.055) + farbe.rgb * 0.04;
	ALBEDO = mix(vec3(0.02), mix(aus, licht, an), form);
}
