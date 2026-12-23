shader_type spatial;
// Lichtblatt zwischen Laserlinien (Markscheider) oder Lichtkegel (Laterne des Nachtwächters): fast unsichtbar, nur Staub und Dunst, die
// hindurchziehen, leuchten auf. COLOR.r = Deckung an der Ecke, saum > 0 lässt runde Körper zum Rand hin verlaufen.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 farbe : source_color = vec3(0.3, 1.0, 0.85);
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform sampler2D tiefe : hint_depth_texture, filter_nearest, repeat_disable;
uniform float kraft = 1.0;
uniform float leben = 1.0;
uniform float saum = 0.0;
uniform float grund = 0.10;      // Dunst ohne Staub

varying vec3 welt;

void vertex() {
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 a = vec2(welt.x + welt.y * 0.31, welt.z + welt.y * 0.77);
	float n1 = texture(rauschen, a * 0.42 + vec2(TIME * 0.05, 0.0)).r;
	float n2 = texture(rauschen, a * 1.9 - vec2(TIME * 0.09, TIME * 0.04)).g;
	float n3 = texture(rauschen, a * 5.5 + vec2(0.0, TIME * 0.12)).b;
	float dunst = pow(smoothstep(0.3, 0.9, n1), 1.5) * (0.4 + n2);
	float staub = pow(n3, 9.0) * 5.0;
	float rand = mix(1.0, pow(abs(dot(NORMAL, VIEW)), 1.8), saum);
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(tiefe, SCREEN_UV).r, 1.0);
	float weich = clamp((-p.z / p.w + VERTEX.z) / 0.2, 0.0, 1.0) * smoothstep(0.05, 0.4, -VERTEX.z);
	ALBEDO = farbe * (grund + dunst + staub) * kraft * leben * rand * COLOR.r * weich;
}
