shader_type spatial;
// Nasser, gedrehter Faden der Näherin (Netz aus Sonderbild._fadennetz: Rohr entlang +y, Ecken auf dem Einheitskreis). Drei Litzen, Tropfen,
// die am Faden sitzen, Glanz im Lampenlicht. Er hängt durch (hang), strafft sich und zittert (zittern), ein Zug läuft als helles Blut
// hindurch (zug 0…1), am Ende reißt er in der Mitte und schnellt zu den Nähten zurück (leben 1 → 0).
render_mode cull_disabled, world_vertex_coords, shadows_disabled;

uniform vec3 farbe : source_color = vec3(0.42, 0.012, 0.022);
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float dicke = 0.015;
uniform float hang = 0.0;
uniform float zittern = 0.0;
uniform float zug = -1.0;
uniform float leben = 1.0;
uniform float zufall = 0.0;

varying float anteil;
varying float litze;
varying float meter;

void vertex() {
	float t = UV.y;
	float lang = length(MODEL_MATRIX[1].xyz);
	vec3 y = MODEL_MATRIX[1].xyz / max(lang, 0.001);
	vec3 a = MODEL_MATRIX[0].xyz;
	vec3 b = MODEL_MATRIX[2].xyz;
	meter = t * lang;
	float w = UV.x * TAU;
	litze = abs(cos(w * 1.5 + meter * 55.0));
	float tropfen = pow(smoothstep(0.62, 0.98, textureLod(rauschen, vec2(meter * 0.43 + zufall, zufall), 0.0).r), 2.0);
	vec3 mitte = MODEL_MATRIX[3].xyz + y * lang * (t - 0.5);
	float punkt = distance(CAMERA_POSITION_WORLD, mitte) * 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
	float r = max(dicke * (0.62 + 0.38 * litze) * (1.0 + 1.7 * tropfen), punkt * 0.9);
	float bogen = 4.0 * t * (1.0 - t);
	float riss = 1.0 - leben;
	mitte.y -= bogen * hang + riss * riss * (0.35 - abs(t - 0.5) * 0.5);
	mitte += (a * sin(TIME * 160.0 + t * 25.0) + b * cos(TIME * 140.0)) * bogen * zittern;
	vec3 aussen = a * cos(w) + b * sin(w);
	VERTEX = mitte + aussen * r - vec3(0.0, tropfen * dicke * 0.8, 0.0);
	NORMAL = normalize(aussen + y * sin(w * 1.5 + meter * 55.0) * 0.5);
	anteil = t;
}

void fragment() {
	float r = texture(rauschen, vec2(meter * 1.7, UV.x)).r;
	if (abs(anteil - 0.5) < (1.0 - leben) * 0.52 - r * 0.05) {
		discard;
	}
	float puls = zug >= 0.0 ? exp(-pow((anteil - zug) / 0.07, 2.0)) : 0.0;
	ALBEDO = farbe * (0.45 + 0.8 * litze * r);
	ROUGHNESS = 0.16 + 0.2 * r;
	SPECULAR = 0.85;
	METALLIC = 0.0;
	BACKLIGHT = farbe * 0.6;
	EMISSION = farbe * (0.35 + 1.5 * litze * litze) + vec3(1.0, 0.09, 0.07) * puls * 7.0 + farbe * 1.4 * zittern * 30.0 * litze;
}
