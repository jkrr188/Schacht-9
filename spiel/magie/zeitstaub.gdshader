shader_type spatial;
// Was in der angehaltenen Zeit steht: Blattgold, Zahnräder, Brocken, Tropfen (MultiMesh in zeitbild.gd). Jedes Stück hängt an seinem Ort und
// dreht sich nach der Zeit des Felds (gang). Läuft die Zeit weiter (frei 0 → 1), holt es alles auf einmal nach und schießt davon.
render_mode blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled;

uniform sampler2D formen : filter_linear_mipmap, repeat_disable;
uniform bool blatt = false;             // Fläche mit einer Form aus flocken.webp, sonst Netz
uniform vec3 stoff : source_color = vec3(1.0, 0.7, 0.3);
uniform float metall = 1.0;
uniform float rauheit = 0.3;
uniform float glimmen = 0.0;
uniform float gang = 0.0;
uniform float da = 1.0;                 // 0 … 1: tauchen nacheinander auf
uniform float frei = 0.0;
uniform float wucht = 3.2;              // Meter, die sie beim Aufholen fliegen
uniform float trudeln = 0.0;            // über 0: als Teilchen, so viele Umdrehungen über das Leben (Zufall aus der Nummer, kein Aufholen)

varying flat vec4 zufall;
varying vec2 bild;

void vertex() {
	bool frei_fliegend = trudeln > 0.0;
	zufall = frei_fliegend ? fract(sin(float(INSTANCE_ID) * vec4(12.99, 78.23, 37.72, 53.4) + vec4(0.0, 0.37, 0.71, 0.13)) * 43758.5) : INSTANCE_CUSTOM;
	vec3 achse = normalize(zufall.xyz * 2.0 - 1.0 + vec3(0.001));
	float w = zufall.w * TAU + gang * (0.25 + 0.5 * zufall.x) + frei * (9.0 + 14.0 * zufall.y);
	w += frei_fliegend ? INSTANCE_CUSTOM.y * trudeln * TAU * (0.4 + zufall.x) : 0.0;
	float c = cos(w);
	float s = sin(w);
	mat3 r = mat3(1.0) * c + (1.0 - c) * outerProduct(achse, achse)
		+ s * mat3(vec3(0.0, achse.z, -achse.y), vec3(-achse.z, 0.0, achse.x), vec3(achse.y, -achse.x, 0.0));
	float gross = smoothstep(zufall.y * 0.7, zufall.y * 0.7 + 0.3, da) * (1.0 - smoothstep(0.75, 1.0, frei));
	VERTEX = r * VERTEX * (frei_fliegend ? 1.0 : gross);
	NORMAL = r * NORMAL;
	bild = (clamp(UV, vec2(0.01), vec2(0.99)) + floor(zufall.xz * 4.0)) * 0.25;
	if (!frei_fliegend) {   // nach außen, dann der Schwerkraft nach
		vec3 weg = normalize(MODEL_MATRIX[3].xyz - NODE_POSITION_WORLD + achse * 0.6);
		vec3 schub = weg * wucht * (0.5 + zufall.z) * (1.0 - pow(1.0 - frei, 3.0)) - vec3(0.0, 1.6 * frei * frei, 0.0);
		schub += vec3(sin(gang * 0.6 + zufall.x * 20.0), sin(gang * 0.4 + zufall.y * 20.0), cos(gang * 0.5 + zufall.z * 20.0)) * 0.06;
		VERTEX += inverse(mat3(MODEL_MATRIX)) * schub;
	}
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float dicke = 0.5;
	if (blatt) {
		vec4 f = texture(formen, bild);
		ALPHA = f.a;
		ALPHA_SCISSOR_THRESHOLD = 0.4;
		dicke = f.b;
		n = normalize(n + vec3(f.rg * 2.0 - 1.0, 0.0) * 0.7);
	}
	NORMAL = FRONT_FACING || !blatt ? n : -n;
	ALBEDO = stoff * (0.6 + 0.6 * dicke) * (0.6 + 0.8 * zufall.w);
	METALLIC = metall;
	ROUGHNESS = rauheit;
	EMISSION = stoff * glimmen * (0.4 + zufall.x) * (1.0 + 5.0 * frei);
}
