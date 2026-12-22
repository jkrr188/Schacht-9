shader_type fog;
// Dunst, der dicht über dem Boden steht (effekte/bodennebel.gd): ein flaches Kissen um den Spieler, von Rauschen in der
// Welt zerrissen, das langsam zieht. Leuchtet nicht selbst, sondern fängt nur das Licht der Lampen.
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float dichte = 0.4;
uniform float boden = 0.0;       // Höhe des Bodens (Weltkoordinaten)
uniform float hoehe = 0.8;       // so hoch steht er
uniform vec3 farbe : source_color = vec3(0.7, 0.76, 0.8);

void fog() {
	float h = WORLD_POSITION.y - boden;
	vec2 p = WORLD_POSITION.xz;
	float a = textureLod(rauschen, p * 0.045 + vec2(TIME * 0.0045, TIME * 0.0028), 0.0).r;
	float b = textureLod(rauschen, p * 0.13 - vec2(TIME * 0.008, TIME * 0.0055), 0.0).r;
	float wolke = smoothstep(0.32, 0.72, a * 0.65 + b * 0.35);
	float oben = 1.0 - smoothstep(0.15, 1.0, h / (hoehe * mix(0.6, 1.25, a)));
	float rand = 1.0 - smoothstep(0.7, 1.0, length(UVW.xz * 2.0 - 1.0));
	DENSITY = dichte * wolke * oben * rand * step(-0.6, h);
	ALBEDO = farbe;
}
