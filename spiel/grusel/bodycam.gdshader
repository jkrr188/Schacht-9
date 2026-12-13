shader_type canvas_item;
render_mode unshaded;
uniform float staerke : hint_range(0,1) = 0.0;
uniform float detail = 1.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float rand = smoothstep(0.26,1.64,dot(p,p));
	float band = 1.0 - smoothstep(0.0,0.12,abs(fract(UV.y-TIME*0.26)-0.5));
	float rauschen = 0.0;
	if (detail > 0.5) {
		vec2 k = floor(FRAGCOORD.xy*0.55) + floor(TIME*13.0);
		rauschen = fract(52.982 * fract(dot(k,vec2(0.06711,0.00584))));
	}
	COLOR = vec4(vec3(0.012,0.037,0.041)+vec3(0.08,0.17,0.16)*band,
		staerke*(rand*0.52+0.058*band+rauschen*rand*0.13));
}
