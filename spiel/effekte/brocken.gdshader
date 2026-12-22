shader_type spatial;
// Bruchstücke und Eisen, das ausglüht: Betonbrocken, Splitter, Späne, Zahnräder (Teilchen, die trudeln) und feste Teile (Nieten,
// Bohrkrone). hitze 1 = weißglühend; über das Leben eines Teilchens kühlt es von selbst aus (kuehlen). Mit spitze.x < spitze.y
// glüht nur der Teil zwischen diesen Orten auf der z-Achse des Netzes.
render_mode cull_back;

uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform vec3 farbe : source_color = vec3(0.3, 0.29, 0.27);
uniform float metall = 0.0;
uniform float rauheit = 0.9;
uniform float hitze = 0.0;
uniform float kuehlen = 1.6;     // Teilchen: Hitze sinkt mit dieser Kraft über das Leben
uniform float trudeln = 0.0;     // Teilchen: Umdrehungen über das Leben
uniform float korn = 6.0;
uniform vec2 spitze = vec2(0.0, 0.0);

varying vec3 ort;
varying vec3 seite;
varying flat float alter;

void vertex() {
	alter = 0.0;
	if (trudeln > 0.0) {
		vec4 z = fract(sin(vec4(0.0, 0.37, 0.71, 0.13) + float(INSTANCE_ID) * vec4(12.99, 78.23, 37.72, 53.4)) * 43758.5);
		vec3 d = normalize(z.xyz * 2.0 - 1.0 + vec3(0.001));
		float w = (z.w + (1.0 - pow(1.0 - INSTANCE_CUSTOM.y, 1.6)) * trudeln * (0.4 + z.x)) * TAU;
		mat3 r = mat3(1.0) * cos(w) + (1.0 - cos(w)) * outerProduct(d, d)
			+ sin(w) * mat3(vec3(0.0, d.z, -d.y), vec3(-d.z, 0.0, d.x), vec3(d.y, -d.x, 0.0));
		ort = VERTEX + z.xyz;
		VERTEX = r * VERTEX;
		NORMAL = r * NORMAL;
		alter = INSTANCE_CUSTOM.y;
	} else {
		ort = VERTEX;
	}
	seite = abs(NORMAL);
}

vec3 gluehen(float h) {
	return vec3(h, 0.42 * pow(h, 2.1), 0.16 * pow(h, 4.0)) * h * 9.0;
}

void fragment() {
	vec2 uv = seite.y > max(seite.x, seite.z) ? ort.xz : (seite.x > seite.z ? ort.zy : ort.xy);
	vec4 n = texture(rauschen, uv * korn);
	ALBEDO = farbe * (0.6 + 0.8 * n.r) * (1.0 - 0.5 * metall * n.g);
	METALLIC = metall;
	ROUGHNESS = clamp(rauheit + (n.g - 0.5) * 0.3, 0.05, 1.0);
	float h = hitze * pow(1.0 - alter, kuehlen);
	if (spitze.x < spitze.y) {
		h *= smoothstep(spitze.y, spitze.x, ort.z);
	}
	h = clamp(h * (0.75 + 0.5 * n.r), 0.0, 1.2);
	EMISSION = gluehen(h);
}
