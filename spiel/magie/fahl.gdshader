shader_type spatial;
// Überzug, der einen Zombie für einen Augenblick fahl werden lässt (Seelennova): Farbe und Leben weichen, die Adern stehen dunkel heraus.
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;

uniform sampler2D glutbild : filter_linear_mipmap, repeat_enable;
uniform vec2 abwicklung = vec2(2.9);
uniform float kachel = 0.87;
uniform vec3 farbe : source_color = vec3(1.0, 0.18, 0.22);
uniform float staerke = 0.0;

void fragment() {
	float ader = smoothstep(0.2, 0.7, texture(glutbild, UV * abwicklung * kachel).r);
	float fern = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(vec3(0.42, 0.43, 0.45), vec3(0.03, 0.0, 0.005), ader);
	ROUGHNESS = 0.8;
	EMISSION = farbe * (fern * 0.5 + ader * 0.15) * staerke;
	ALPHA = (0.62 + 0.3 * ader) * staerke;
}
