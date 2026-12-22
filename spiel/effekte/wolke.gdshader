shader_type spatial;
// Eine Wolke Rauch oder Feuer (Teilchen, das zum Betrachter zeigt): spielt über sein Leben eine gerechnete Bildfolge ab
// (blender/effekte_wolken.py) und wird aus sechs Richtungen einzeln beleuchtet. Darum hat der Rauch im Schein der
// Kopflampe eine Lichtseite, wird vom Mündungsfeuer von innen hell und steht im Gegenlicht als Saum da. Heiße Stellen glühen
// nach dem Verlauf glut_farben. Weiche Übergänge an Wänden und dicht vor der Kamera. Farbe und Deckung kommen aus der
// Teilchenfarbe (color_ramp).
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;

uniform sampler2D licht_a : filter_linear_mipmap, repeat_disable;   // rechts, links, oben, Deckung
uniform sampler2D licht_b : filter_linear_mipmap, repeat_disable;   // unten, vorn, hinten, Hitze
uniform sampler2D glut_farben : hint_default_black, filter_linear, repeat_disable;
uniform sampler2D tiefe : hint_depth_texture, filter_nearest, repeat_disable;
uniform float glut = 0.0;
uniform float dichte = 1.0;
uniform float gegenlicht = 1.5;    // Lampen hinter dem Rauch scheinen stärker durch
uniform float weich = 0.35;        // Meter, über die er an Wänden ausläuft
uniform vec2 nah = vec2(0.12, 0.55);   // Meter vor dem Auge, zwischen denen er ausblendet
uniform float von = 0.0;           // benutzter Teil der Bildfolge
uniform float bis = 1.0;

varying vec2 achse_x;
varying vec2 achse_y;
varying flat float bild;
varying vec3 wege_a;
varying vec3 wege_b;

void vertex() {
	float w = INSTANCE_CUSTOM.x;
	vec2 c = vec2(cos(w), sin(w));
	vec3 mass = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), 1.0);
	vec3 r = INV_VIEW_MATRIX[0].xyz;
	vec3 o = INV_VIEW_MATRIX[1].xyz;
	vec3 x = r * c.x + o * c.y;
	vec3 y = -r * c.y + o * c.x;
	mat4 m = mat4(vec4(x * mass.x, 0.0), vec4(y * mass.y, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	achse_x = c;
	achse_y = vec2(-c.y, c.x);
	bild = mix(von, bis, clamp(INSTANCE_CUSTOM.y, 0.0, 1.0)) * 63.0;
}

vec2 ort_im_bild(vec2 uv, float nr) {
	return (uv + vec2(mod(nr, 8.0), floor(nr / 8.0))) / 8.0;
}

void fragment() {
	vec2 uv = clamp(UV, vec2(0.004), vec2(0.996));
	float n = floor(bild);
	float f = bild - n;
	vec2 u1 = ort_im_bild(uv, n);
	vec2 u2 = ort_im_bild(uv, min(n + 1.0, 63.0));
	vec4 a = mix(texture(licht_a, u1), texture(licht_a, u2), f);
	vec4 b = mix(texture(licht_b, u1), texture(licht_b, u2), f);
	wege_a = a.rgb;
	wege_b = b.rgb;
	float hinten = texture(tiefe, SCREEN_UV).r;
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, hinten, 1.0);
	float abstand = -p.z / p.w + VERTEX.z;
	float saum = clamp(abstand / weich, 0.0, 1.0) * smoothstep(nah.x, nah.y, -VERTEX.z);
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(a.a * dichte, 0.0, 1.0) * COLOR.a * saum;
	float hitze = b.a * b.a;
	EMISSION = texture(glut_farben, vec2(clamp(hitze, 0.01, 0.99), 0.5)).rgb * glut;
	ALPHA = clamp(ALPHA + hitze * min(glut, 1.0) * saum * COLOR.a, 0.0, 1.0);
	NORMAL = vec3(0.0, 0.0, 1.0);
	ROUGHNESS = 1.0;
	AO = 0.8;
}

void light() {
	vec3 l = vec3(dot(LIGHT.xy, achse_x), dot(LIGHT.xy, achse_y), LIGHT.z);
	vec3 g = l * l;
	float s = (l.x > 0.0 ? wege_a.r : wege_a.g) * g.x + (l.y > 0.0 ? wege_a.b : wege_b.r) * g.y + (l.z > 0.0 ? wege_b.g : wege_b.b * gegenlicht) * g.z;
	DIFFUSE_LIGHT += s * ATTENUATION * LIGHT_COLOR / PI;
}
