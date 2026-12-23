shader_type spatial;
// Asche auf dem Boden ordnet sich zu einer Klangfigur (Chladni): Erst liegt sie überall und tanzt, dann rieseln die Körner auf die Linien,
// die stillstehen, und verwehen am Ende. Fläche von -1 bis 1 (PlaneMesh), Skala = Radius in Metern.
render_mode cull_back, shadows_disabled, specular_disabled;

#include "koerner.gdshaderinc"

uniform vec3 farbe : source_color = vec3(0.50, 0.49, 0.48);
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform vec2 schwingung = vec2(3.0, 5.0);   // Zahl der Knoten längs und quer
uniform float ordnung = 0.0;     // 0 lose Asche, 1 Figur
uniform float leben = 1.0;
uniform float radius = 1.2;      // Meter
uniform float zufall = 0.0;

varying float abstand;

void vertex() {
	abstand = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float g = korngroesse(0.008, abstand, PROJECTION_MATRIX[1][1], VIEWPORT_SIZE.y);
	vec3 los;
	vec3 tanz = _wuerfel(vec3(floor(p * radius / g), floor(TIME * 24.0))) - 0.5;
	vec2 q = p + tanz.xy * 0.05 * (1.0 - ordnung);
	float n1 = texture(rauschen, p * radius * 0.35 + zufall).r;
	q += (vec2(n1, texture(rauschen, p * radius * 0.35 + zufall + 0.5).r) - 0.5) * 0.10;   // kein sauberes Muster: der Boden ist rau
	vec2 a = q * PI * schwingung.x;
	vec2 b = q * PI * schwingung.y;
	float f = cos(a.x) * cos(b.y) - cos(b.x) * cos(a.y);
	float breit = mix(1.6, 0.22, ordnung);
	float linie = exp(-f * f / (breit * breit));
	float d = linie * mix(0.28, 1.15, ordnung) * smoothstep(1.0, 0.45, r + (n1 - 0.5) * 0.3) * (0.65 + 0.7 * n1);
	d *= smoothstep(0.0, 0.5, leben - (1.0 - leben) * n1);
	if (koerner(vec3(p.x * radius, zufall, p.y * radius), g, d, los) < 0.5) {
		discard;
	}
	ALBEDO = farbe * (0.6 + 0.8 * los.y);
	ROUGHNESS = 1.0;
	NORMAL = normalize(NORMAL + (los - 0.5) * 0.8);
}
