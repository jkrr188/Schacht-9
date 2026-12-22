shader_type spatial;
// Dünner, leuchtender Schleier (Seelen, Geister, verdampfende Resonanz): spielt über sein Leben eine gerechnete Bildfolge aus feinen
// Fäden ab (blender/effekte_wolken.py, drei Fassungen in Rot, Grün, Blau). Leuchtet von selbst, darum ohne Lampen. Farbe und Deckung
// aus der Teilchenfarbe; strecken: das Bild folgt der Flugrichtung statt dem Zufallswinkel.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D folge : filter_linear_mipmap, repeat_disable;
uniform sampler2D tiefe : hint_depth_texture, filter_nearest, repeat_disable;
uniform float kraft = 1.0;
uniform float weich = 0.3;
uniform float von = 0.0;
uniform float bis = 1.0;
uniform float schaerfe = 1.0;    // höher = nur die dichtesten Fäden bleiben

varying flat float bild;
varying flat vec3 fassung;

void vertex() {
	float w = INSTANCE_CUSTOM.x;
	vec2 c = vec2(cos(w), sin(w));
	vec2 mass = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 r = INV_VIEW_MATRIX[0].xyz;
	vec3 o = INV_VIEW_MATRIX[1].xyz;
	mat4 m = mat4(vec4((r * c.x + o * c.y) * mass.x, 0.0), vec4((-r * c.y + o * c.x) * mass.y, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * m;
	bild = mix(von, bis, clamp(INSTANCE_CUSTOM.y, 0.0, 1.0)) * 63.0;
	int nr = INSTANCE_ID % 3;
	fassung = vec3(nr == 0 ? 1.0 : 0.0, nr == 1 ? 1.0 : 0.0, nr == 2 ? 1.0 : 0.0);
}

void fragment() {
	vec2 uv = clamp(UV, vec2(0.004), vec2(0.996));
	float n = floor(bild);
	vec2 u1 = (uv + vec2(mod(n, 8.0), floor(n / 8.0))) / 8.0;
	float n2 = min(n + 1.0, 63.0);
	vec2 u2 = (uv + vec2(mod(n2, 8.0), floor(n2 / 8.0))) / 8.0;
	float d = dot(mix(texture(folge, u1).rgb, texture(folge, u2).rgb, bild - n), fassung);
	d = pow(d, schaerfe);
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(tiefe, SCREEN_UV).r, 1.0);
	float saum = clamp((-p.z / p.w + VERTEX.z) / weich, 0.0, 1.0) * smoothstep(0.1, 0.5, -VERTEX.z);
	// dichte Stellen werden heller als die Farbe
	ALBEDO = (COLOR.rgb * d + vec3(0.5) * d * d * d * max(max(COLOR.r, COLOR.g), COLOR.b)) * kraft * COLOR.a * saum;
}
