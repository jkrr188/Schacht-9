shader_type spatial;
// Frisch geschmiedet: legt sich über ein Teil und lässt es weiß glühen, dann kühlt es über Gelb und Rot aus. Kanten und dünne Stellen
// zuerst, Zunder steht als dunkle Flecken in der Glut (Endbild.aufbauen, Rüstwerk).
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float hitze = 1.0;       // 1 weißglühend, 0 kalt
uniform float kachel = 2.2;      // je Einheit des Netzes

varying vec3 ort;
varying vec3 seite;

void vertex() {
	ort = VERTEX;
	seite = NORMAL;
}

void fragment() {
	vec3 g = pow(abs(normalize(seite)), vec3(4.0));
	g /= g.x + g.y + g.z;
	vec4 r = texture(rauschen, ort.zy * kachel) * g.x + texture(rauschen, ort.xz * kachel) * g.y + texture(rauschen, ort.xy * kachel) * g.z;
	float rand = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float h = clamp(hitze * 1.35 - r.r * 0.4 - rand * 0.12 * (1.0 - hitze) - smoothstep(0.62, 0.8, r.g) * 0.25, 0.0, 1.0);
	ALBEDO = vec3(2.6 * pow(h, 1.5), 1.9 * pow(h, 3.2), 1.25 * pow(h, 6.0)) * smoothstep(0.0, 0.05, h);
}
