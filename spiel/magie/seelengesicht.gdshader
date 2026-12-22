shader_type spatial;
// Schreiende Gesichter aus Rauchfäden (seele_gesicht.webp, 2 × 2): das Herz eines Seelenlichts (Seelenbild.gesicht) und die Gesichter, die
// aus der Seelennova fahren (MultiMesh, lauf: sie rasen entlang der z-Achse ihrer Lage hinaus und zerreißen).
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D bild : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform sampler2D tiefe : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 farbe : source_color = vec3(1.0, 0.18, 0.22);
uniform float zufall = 0.0;
uniform float leben = 1.0;
uniform float kraft = 1.0;
uniform float herz = 1.0;         // Glut hinter dem Gesicht
uniform float deckung = 0.85;
uniform float lauf = 0.0;         // Nova: 0…1 des Wegs
uniform float weite = 0.0;        // Nova: Meter
uniform vec2 nah = vec2(0.30, 0.75);

varying flat vec2 feld;
varying flat float eigen;
varying flat float alter;

void vertex() {
	eigen = fract(INSTANCE_CUSTOM.x + zufall);
	float n = floor(eigen * 3.999);
	feld = vec2(mod(n, 2.0), floor(n * 0.5)) * 0.5;
	alter = clamp(lauf * 1.35 - INSTANCE_CUSTOM.y * 0.35, 0.0, 1.0);
	vec3 aus = normalize(MODEL_MATRIX[2].xyz);
	vec3 mitte = MODEL_MATRIX[3].xyz + aus * weite * (1.0 - pow(1.0 - alter, 2.2)) + vec3(0.0, 0.5, 0.0) * alter * alter * step(0.001, weite);
	float mass = length(MODEL_MATRIX[1].xyz) * (weite > 0.0 ? 0.45 + 1.0 * alter : 1.0);
	vec3 r = INV_VIEW_MATRIX[0].xyz;
	vec3 o = INV_VIEW_MATRIX[1].xyz;
	float w = sin(TIME * 2.3 + eigen * 40.0) * 0.16;
	vec3 x = r * cos(w) + o * sin(w);
	vec3 y = -r * sin(w) + o * cos(w);
	vec2 p = VERTEX.xy;
	p.y *= weite > 0.0 ? 1.0 + 0.7 * alter : 1.0;
	p.x *= sign(fract(eigen * 7.3) - 0.5);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(mitte + (x * p.x + y * p.y) * mass, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV;
	vec2 q = vec2(uv.x * 0.45 + eigen * 3.0, uv.y * 0.5 - TIME * 0.35);
	vec2 w = texture(rauschen, q).rg - 0.5;
	uv += w * vec2(0.09, 0.05) * (0.25 + uv.y) * (1.0 + 2.5 * alter);
	vec3 f = texture(bild, clamp(uv, vec2(0.006), vec2(0.994)) * 0.5 + feld).rgb;
	float auf = max(1.0 - leben, weite > 0.0 ? smoothstep(0.35, 1.0, alter) : 0.0);
	float halt = smoothstep(auf * 1.3 - 0.2, auf * 1.3, 1.0 - f.b + w.y * 0.5 + 0.05);
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(tiefe, SCREEN_UV).r, 1.0);
	float saum = clamp((-p.z / p.w + VERTEX.z) / 0.15 + 0.2, 0.0, 1.0) * smoothstep(nah.x, nah.y, -VERTEX.z);
	float da = halt * saum * leben * (weite > 0.0 ? smoothstep(0.0, 0.08, alter) * (1.0 - smoothstep(0.7, 1.0, alter)) : 1.0);
	// das Herz: rote Glut dahinter, die durch Augen und Mund scheint und schlägt
	vec2 d = (UV - vec2(0.5, 0.46)) * vec2(2.5, 2.1);
	float t1 = fract(TIME * 1.35 + eigen);
	float schlag = exp(-pow((t1 - 0.12) / 0.06, 2.0)) + 0.7 * exp(-pow((t1 - 0.36) / 0.07, 2.0));
	float glut = exp(-dot(d, d) * (4.2 - 1.2 * schlag)) * (0.55 + 0.9 * texture(rauschen, q * 1.7 + 0.4).r) * herz;
	float dunst = exp(-dot(d, d) * 2.2) * herz;
	vec3 bleich = mix(vec3(0.75, 0.55, 0.50), farbe, 0.35 + 0.4 * UV.y);
	vec3 licht = bleich * f.r * (0.45 + 0.9 * f.r) + farbe * glut * (0.35 + 1.3 * schlag) * (0.35 + 0.65 * (1.0 - f.g)) + farbe * f.r * glut * 1.6
		+ farbe * dunst * 0.10;
	ALBEDO = licht * kraft * da;
	ALPHA = clamp(f.g * deckung, 0.0, 1.0) * da;
}
