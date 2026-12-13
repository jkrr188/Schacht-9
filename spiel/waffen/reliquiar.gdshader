shader_type spatial;
// UV.x encodes the metal fraction, UV.y the luminous inlay. Local grain stays on the moving model.
varying vec3 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	vec3 cell = floor(local * vec3(92., 385., 385.));
	vec3 p = fract(cell * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p,p.yzx+33.33);
	float grain = fract((p.x+p.y)*p.z);
	// Broken hairline scratches on metal. Fade the pattern before it aliases at a distance.
	float near_detail = 1.0 - smoothstep(0.003,0.019,length(fwidth(local)));
	float scar = smoothstep(0.95,0.996,grain) * near_detail * UV.x;
	ALBEDO = COLOR.rgb * mix(1.0,0.72 + 0.5 * grain,near_detail) + vec3(0.16 * scar);
	METALLIC = UV.x;
	ROUGHNESS = 0.71 - 0.43 * UV.x + 0.16 * (grain - 0.5) * near_detail;
	EMISSION = COLOR.rgb * UV.y * (1.1 + 0.18 * sin(TIME * 2.8 + local.x * 4.0));
}
