shader_type spatial;
// Trudelnde Flocke (Asche, Blattgold, Haut, Rost, Frost) aus assets/effekte/flocken.webp: beleuchtet, mit eigener Form je
// Teilchen, dreht sich im Fallen um eine schräge Achse und blinkt dabei im Lampenlicht. glut lässt den Rand glimmen.
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled;

uniform sampler2D formen : filter_linear_mipmap, repeat_disable;
uniform vec3 farbe : source_color = vec3(0.12, 0.11, 0.1);
uniform vec3 glut_farbe : source_color = vec3(1.0, 0.4, 0.1);
uniform float glut = 0.0;
uniform float metall = 0.0;
uniform float rauheit = 0.9;
uniform float trudeln = 5.0;     // Umdrehungen über das Leben

varying flat vec2 feld;
varying flat float phase;

void vertex() {
	float nr = float(INSTANCE_ID);
	vec4 z = fract(sin(vec4(nr, nr + 0.37, nr + 0.71, nr + 0.13) * vec4(12.99, 78.23, 37.72, 53.4)) * 43758.5);
	feld = floor(z.xy * 4.0);
	phase = INSTANCE_CUSTOM.y;
	vec3 achse = normalize(z.xyz * 2.0 - 1.0 + vec3(0.001));
	float w = (z.w + phase * trudeln * (0.5 + z.x)) * TAU;
	float c = cos(w);
	float s = sin(w);
	mat3 r = mat3(1.0) * c + (1.0 - c) * outerProduct(achse, achse)
		+ s * mat3(vec3(0.0, achse.z, -achse.y), vec3(-achse.z, 0.0, achse.x), vec3(achse.y, -achse.x, 0.0));
	VERTEX = r * VERTEX;
	NORMAL = r * vec3(0.0, 0.0, 1.0);
	TANGENT = r * vec3(1.0, 0.0, 0.0);
	BINORMAL = r * vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec4 f = texture(formen, (clamp(UV, vec2(0.01), vec2(0.99)) + feld) * 0.25);
	vec3 n = vec3(f.rg * 2.0 - 1.0, 0.0);
	n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.0));
	ALBEDO = farbe * COLOR.rgb * (0.55 + 0.6 * f.b);
	ALPHA = f.a * COLOR.a;
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	NORMAL = normalize(TANGENT * n.x + BINORMAL * n.y + NORMAL * n.z) * (FRONT_FACING ? 1.0 : -1.0);
	METALLIC = metall;
	ROUGHNESS = rauheit;
	BACKLIGHT = vec3(0.25) * (1.0 - metall);
	// glimmender Rand, der über das Leben nach innen frisst und verlischt
	float rand = smoothstep(0.75, 0.42, f.b + phase * 0.25);
	EMISSION = glut_farbe * glut * rand * (1.0 - phase) * (1.0 - phase);
}
