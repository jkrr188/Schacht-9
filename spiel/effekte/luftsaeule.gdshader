shader_type spatial;
// Stehende Luftsäule wie in einer Orgelpfeife: ein Rohr aus verdichteter Luft mit Bäuchen und Knoten, das das Bild dahinter staucht. In
// den Knoten fällt Feuchtigkeit aus und zeichnet weiße Scheiben, Staub zittert in den Bäuchen. Einheitsrohr entlang +y (Radius und
// Länge macht die Skala), INSTANCE_CUSTOM: Zahl der Bäuche, Phase, Einsatz (Sekunden). Sonderbild.saeulen.
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec3 farbe : source_color = vec3(1.0);
uniform sampler2D schirm : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float zeit = 0.0;        // Sekunden seit dem Ton
uniform float dauer = 0.5;
uniform float brechung = 0.05;
uniform float kraft = 0.7;

varying float laengs;
varying float bauch;
varying float leben;
varying float front;

void vertex() {
	float t = zeit - INSTANCE_CUSTOM.b;
	leben = t <= 0.0 ? 0.0 : pow(clamp(1.0 - t / dauer, 0.0, 1.0), 1.3);
	laengs = VERTEX.y;
	front = clamp(t / 0.09, 0.0, 1.0);
	float schwingt = sin(t * 95.0 + INSTANCE_CUSTOM.g * TAU) * 0.5 + 0.5;
	bauch = abs(sin(VERTEX.y * PI * INSTANCE_CUSTOM.r));
	float r = mix(0.35, 1.0, bauch * (0.65 + 0.35 * schwingt)) * mix(0.45, 1.0, smoothstep(0.0, 0.3, VERTEX.y)) * (1.0 + 0.5 * (1.0 - leben));
	VERTEX.xz *= r;
	VERTEX.y *= front;
}

void fragment() {
	float n = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float rand = pow(1.0 - n, 1.6) * smoothstep(0.0, 0.25, n);
	float ende = smoothstep(0.0, 0.08, laengs) * smoothstep(1.0, 0.8, laengs);
	float r1 = texture(rauschen, vec2(UV.x * 3.0, laengs * 2.2 - zeit * 1.5)).r;
	float r2 = texture(rauschen, vec2(UV.x * 9.0 + zeit, laengs * 7.0)).g;
	float knoten = exp(-pow(bauch / 0.22, 2.0)) * smoothstep(0.35, 0.8, r1);
	float s = leben * ende;
	vec2 weg = NORMAL.xy * vec2(1.0, -1.0);
	vec3 bild = textureLod(schirm, SCREEN_UV - weg * brechung * s * (0.35 + rand), 0.0).rgb;
	vec3 dunst = mix(vec3(0.8, 0.84, 0.88), farbe, 0.45);
	vec3 licht = dunst * (knoten * 0.75 + rand * 0.35 * (0.3 + r1) + 0.5 * pow(r2, 3.0) * bauch * rand) * kraft;
	ALBEDO = bild + licht * s;
	ALPHA = clamp(s * 5.0, 0.0, 1.0);
}
