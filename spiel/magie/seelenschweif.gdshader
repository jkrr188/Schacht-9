shader_type spatial;
// Fäden, die ein Seelenlicht hinter sich herzieht: Bänder entlang der letzten Orte (weg, neuester zuerst), jedes schwingt für sich.
// Netz: Seelenbild._schweifnetz (UV.x Anteil 0…1, UV.y quer, UV2.x Zufall je Faden, UV2.y Breite).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform vec3 farbe : source_color = vec3(1.0, 0.18, 0.22);
uniform vec3 weg[8];
uniform float kraft = 1.0;
uniform float weite = 0.05;       // so weit schwingen die Fäden aus

void vertex() {
	float s = UV.x * 6.999;
	int i = int(s);
	float a = s - float(i);
	vec3 p0 = weg[max(i - 1, 0)];
	vec3 p1 = weg[i];
	vec3 p2 = weg[min(i + 1, 7)];
	vec3 p3 = weg[min(i + 2, 7)];
	vec3 p = 0.5 * (2.0 * p1 + (p2 - p0) * a + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * a * a + (3.0 * p1 - p0 - 3.0 * p2 + p3) * a * a * a);
	vec3 t = (p2 - p1) + vec3(0.0, -0.004, 0.0);
	float w = UV2.x * TAU;
	float aus = weite * (0.35 + 1.4 * UV.x);
	p += (INV_VIEW_MATRIX[0].xyz * cos(w + TIME * 2.0 + UV.x * 5.0) + INV_VIEW_MATRIX[1].xyz * sin(w * 2.3 - TIME * 2.6 + UV.x * 4.0)) * aus;
	p.y -= 0.10 * UV.x * UV.x;
	vec3 blick = normalize(p - CAMERA_POSITION_WORLD);
	vec3 q = cross(normalize(t), blick);
	float l = length(q);
	q = l > 0.01 ? q / l : INV_VIEW_MATRIX[0].xyz;
	p += q * (UV.y * 2.0 - 1.0) * UV2.y * (1.0 - 0.75 * UV.x);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz;
}

void fragment() {
	float d = abs(UV.y * 2.0 - 1.0);
	float r = texture(rauschen, vec2(UV.x * 0.8 - TIME * 0.6, UV2.x + UV.y * 0.05)).r;
	float a = exp(-d * d * 7.0) * (1.0 - UV.x) * smoothstep(0.0, 0.06, UV.x) * smoothstep(UV.x * 0.8, UV.x * 0.8 + 0.3, r + 0.1);
	ALBEDO = mix(vec3(0.80, 0.50, 0.45), farbe, 0.55 + UV.x * 0.45) * a * kraft * 0.7 * smoothstep(0.3, 0.8, -VERTEX.z);
}
