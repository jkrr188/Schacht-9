shader_type spatial;
// Der Blitz einer Zündung: ein, zwei Bilder lang ein weißglühender Kern mit harten, ungleich langen Zacken (Rauschen nach dem
// Winkel). Zeigt zur Kamera und liegt etwas vor seinem Ort, damit ihn der Boden nicht halbiert. Knall.stern.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 farbe : source_color = vec3(1.0, 0.55, 0.2);
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float leben = 1.0;
uniform float kraft = 10.0;
uniform float zufall = 0.0;
uniform float kern = 0.13;      // Radius des weißen Kerns (Anteil)

void vertex() {
	float mass = length(MODEL_MATRIX[0].xyz);
	vec4 ort = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	vec4 vorn = PROJECTION_MATRIX * vec4(ort.xyz * (1.0 - min(mass * 0.9 / max(length(ort.xyz), 0.01), 0.6)), 1.0);
	ort.xy += VERTEX.xy * mass;
	POSITION = PROJECTION_MATRIX * ort;
	POSITION.z = vorn.z / vorn.w * POSITION.w;      // nur die Tiefe rückt vor, die Größe bleibt
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float w = atan(p.y, p.x) / TAU;
	float lang = texture(rauschen, vec2(w * 2.0 + zufall, zufall * 3.7)).r;
	float fein = texture(rauschen, vec2(w * 7.0 - zufall, 0.3 + zufall)).g;
	float weite = 0.16 + 0.95 * pow(smoothstep(0.35, 0.92, lang), 1.6) * (0.35 + 0.9 * fein);
	float s = pow(clamp(1.0 - r / weite, 0.0, 1.0), 1.7) * (0.5 + 0.9 * fein);
	float k = exp(-pow(r / kern, 2.0)) + 0.35 * exp(-pow(r / (kern * 2.6), 2.0));
	vec3 heiss = mix(farbe, vec3(1.0, 0.96, 0.9), 0.72);
	ALBEDO = (heiss * (k + s * s) + farbe * s * 0.7) * kraft * leben * smoothstep(1.0, 0.85, r);
}
