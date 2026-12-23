shader_type spatial;
// Druckwelle in der Luft: eine unsichtbare Kugel, an deren Rand sich das Bild dahinter staucht, mit einem Hauch Farbe.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec3 farbe : source_color = vec3(1.0);
uniform sampler2D schirm : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float leben = 1.0;
uniform float brechung = 0.05;
uniform float kraft = 0.6;

void fragment() {
	float n = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rand = pow(1.0 - n, 2.4) * smoothstep(0.0, 0.22, n);
	float r = texture(rauschen, NORMAL.xy * 0.35 + 0.5).r;
	vec2 weg = NORMAL.xy * vec2(1.0, -1.0);
	float s = rand * leben;
	vec3 bild;
	// leichte Farbsäume wie in dickem Glas
	bild.r = textureLod(schirm, SCREEN_UV - weg * s * brechung * 1.12, 0.0).r;
	bild.g = textureLod(schirm, SCREEN_UV - weg * s * brechung, 0.0).g;
	bild.b = textureLod(schirm, SCREEN_UV - weg * s * brechung * 0.88, 0.0).b;
	ALBEDO = bild + farbe * s * s * kraft * (0.4 + r);
	ALPHA = clamp(s * 6.0, 0.0, 1.0);
}
