shader_type spatial;
// Dünner Rauch und Staub (Teilchen, das zum Betrachter zeigt): Pulverdampf, Mauerstaub, Rauchfaden aus dem Lauf. Weicher als
// wolke.gdshader und billiger: Rauschen zerfranst eine runde Wolke, mit dem Alter bis auf einzelne Fäden. Das Licht greift um die Wolke
// herum und scheint von hinten durch. Farbe und Deckung kommen aus der Teilchenfarbe.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;

uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform sampler2D tiefe : hint_depth_texture, filter_nearest, repeat_disable;
uniform float weich = 0.12;            // Meter, über die er an Wänden ausläuft
uniform vec2 nah = vec2(0.15, 0.6);    // Meter vor dem Auge, zwischen denen er ausblendet
uniform float fetzen = 1.0;            // wie stark er zerfranst

varying vec2 achse_x;
varying vec2 achse_y;
varying flat vec3 wurf;                // zufälliger Ort im Rauschen, Alter

void vertex() {
	float w = INSTANCE_CUSTOM.x;
	vec2 c = vec2(cos(w), sin(w));
	vec2 mass = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec3 x = INV_VIEW_MATRIX[0].xyz * c.x + INV_VIEW_MATRIX[1].xyz * c.y;
	vec3 y = -INV_VIEW_MATRIX[0].xyz * c.y + INV_VIEW_MATRIX[1].xyz * c.x;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(x * mass.x, 0.0), vec4(y * mass.y, 0.0), vec4(INV_VIEW_MATRIX[2].xyz, 0.0), MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
	achse_x = c;
	achse_y = vec2(-c.y, c.x);
	wurf = vec3(fract(sin(vec2(float(INSTANCE_ID) + 0.37, float(INSTANCE_ID) + w * 0.01) * vec2(12.99, 78.23)) * 4375.85), clamp(INSTANCE_CUSTOM.y, 0.0, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec3 grob = texture(rauschen, UV * 0.16 + wurf.xy + wurf.z * 0.03).rgb;
	vec3 fein = texture(rauschen, UV * 0.42 + wurf.yx + (grob.rg - 0.5) * 0.22).rgb;   // vom groben verwirbelt
	float n = grob.r * 0.6 + fein.g * 0.4;
	float d = clamp((1.0 - r) * 1.5 + (n - 0.62 - 0.22 * wurf.z) * 2.0 * fetzen, 0.0, 1.0) * smoothstep(1.0, 0.72, r);
	d *= mix(1.0, smoothstep(0.25, 0.75, fein.r), 0.35 + 0.5 * wurf.z);
	float hinten = texture(tiefe, SCREEN_UV).r;
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, hinten, 1.0);
	float saum = clamp((-q.z / q.w + VERTEX.z) / weich, 0.0, 1.0) * smoothstep(nah.x, nah.y, -VERTEX.z);
	ALBEDO = COLOR.rgb;
	ALPHA = d * COLOR.a * saum;
	vec3 b = normalize(vec3(p * 0.9 + (fein.rg - 0.5) * 1.6, 0.75));   // gewölbt, mit Knollen; UV läuft nach unten
	NORMAL = normalize(vec3(achse_x * b.x - achse_y * b.y, b.z));
	ROUGHNESS = 1.0;
}

void light() {
	float l = dot(NORMAL, LIGHT);
	float durch = max(-LIGHT.z, 0.0);
	DIFFUSE_LIGHT += (0.32 + 0.5 * max(l, -0.4) + durch * durch * 0.8) * ATTENUATION * LIGHT_COLOR / PI;
}
