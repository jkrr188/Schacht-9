shader_type spatial;
// Rand des Einzugsbereichs auf dem Boden: Staub reißt sich in dünnen Fäden los und zieht zur Mitte, die Kante ist nur ein ausgefranster
// violetter Hauch. Netz: Ringfläche aus Sogloch._ringflaeche (UV.x = Anteil um den Kreis, UV.y = 0 außen … 1 innen).
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;

uniform vec3 farbe : source_color = vec3(0.62, 0.3, 1.0);
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float umfang = 24.0;     // Meter um den Kreis
uniform float kraft = 1.0;

void fragment() {
	float w = UV.x;
	float mal = max(floor(umfang / 3.0), 1.0);
	float schief = UV.y * 0.05;
	float n1 = texture(rauschen, vec2((w + schief) * mal * 5.0, UV.y * 0.16 - TIME * 0.4)).r;
	float n2 = texture(rauschen, vec2((w + schief * 0.6) * mal, UV.y * 0.4 - TIME * 0.22 + 0.3)).r;
	float n3 = texture(rauschen, vec2(w * mal, 0.17 + TIME * 0.02)).r;
	float kante = smoothstep(0.0, 0.10 + 0.16 * n3, UV.y);
	float aus = pow(1.0 - UV.y, 1.6);
	float faden = pow(smoothstep(0.42, 0.95, n1), 2.0) * smoothstep(0.3, 0.7, n2);
	ALBEDO = vec3(0.42, 0.40, 0.38);
	ALPHA = clamp(faden * kante * aus * 0.5, 0.0, 1.0) * kraft;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	EMISSION = farbe * farbe * (faden * 0.16 + 0.10 * n2 * exp(-abs(UV.y - 0.12) * 22.0)) * 0.9;
}
