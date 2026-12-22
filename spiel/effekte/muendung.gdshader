shader_type spatial;
// Mündungsfeuer (waffen/muendungsfeuer.gd): alle Flammen einer Waffe in einem Netz, ein Zeichenaufruf je Schuss. Jedes Viereck ist
// eine Zunge, die sich um ihre Richtung zum Betrachter dreht, oder ein Stern, der ihm zugewandt steht; Form, Länge, Winkel und Drehung
// würfelt der Shader je Schuss aus saat. Bilder aus muendung.webp (Rot Hitze, Grün Gas, Blau Pulverkörner), die Hitze färbt der
// Verlauf des Feuers, die Säume tragen die Farbe der Resonanz.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D atlas : filter_linear_mipmap, repeat_disable;
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform sampler2D hitze_farben : filter_linear, repeat_disable;
uniform vec3 farbe : source_color = vec3(1.0, 0.5, 0.2);   // Säume und Gas, wo „ton“ sie verlangt
uniform float alter = 1.0;      // 0 zündet, 1 aus
uniform float saat = 0.0;       // je Schuss neu
uniform float takt = 0.0;       // 0/1 im Wechsel (Zwillingsläufe)
uniform float groesse = 1.0;
uniform float kraft = 1.0;

varying float hell;
varying float weg;              // Lebensphase dieser Flamme
varying flat vec2 zelle;
varying flat vec4 wurf;
varying flat vec2 art_ton;

vec4 wuerfel(float n) {
	return fract(sin(vec4(n, n + 1.7, n + 3.1, n + 5.9) * vec4(12.9898, 78.233, 37.719, 53.37)) * 43758.5453);
}

// UV = Ecke, UV2 = Länge und Breite (Anteil der Länge), CUSTOM0 = Nummer, Art (0 Zunge, 1 Stern), Ton, Verzug,
// CUSTOM1 = Streuung (rad), Wechsel (-1 immer), Drehung um den Lauf (0/1), Hitze
void vertex() {
	vec4 z = wuerfel(CUSTOM0.x * 7.13 + saat);
	wurf = z;
	art_ton = CUSTOM0.yz;
	float start = CUSTOM0.w;
	weg = clamp((alter - start) / (1.0 - start), 0.0, 1.0);
	hell = CUSTOM1.w * mix(0.7, 1.25, z.w) * step(start - 0.001, alter) * step(alter, 0.999);
	if (CUSTOM1.y >= 0.0 && abs(takt - CUSTOM1.y) > 0.5) {
		hell = 0.0;
	}
	vec3 r = normalize(NORMAL);
	vec3 o = VERTEX;
	if (CUSTOM1.z > 0.0) {   // alle zusammen um den Lauf gedreht
		float w = fract(saat * 0.618) * TAU;
		mat2 d = mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w)));
		r.xy = d * r.xy;
		o.xy = d * o.xy;
	}
	r = normalize(r + (z.xyz - 0.5) * 2.0 * CUSTOM1.x);
	float l = UV2.x * groesse * mix(0.68, 1.28, z.x) * (0.62 + 0.5 * pow(weg, 0.45));
	vec3 p = (MODELVIEW_MATRIX * vec4(o, 1.0)).xyz;
	vec3 t = normalize((MODELVIEW_MATRIX * vec4(r, 0.0)).xyz);
	z = weg > 0.35 ? z.yzwx : z;   // nach dem ersten Bild steht dort schon ein anderes Feuer
	zelle = vec2(floor(z.y * 4.0), floor(z.z * 2.0));
	if (CUSTOM0.y > 0.5) {
		zelle.y += 2.0;
		float w = z.w * TAU;
		vec2 e = (UV - 0.5) * vec2(1.0, UV2.y);
		p.xy += mat2(vec2(cos(w), sin(w)), vec2(-sin(w), cos(w))) * e * l;
		p += t * l * 0.12 * weg;
	} else {
		vec3 q = cross(t, normalize(-p));
		float quer = length(q);
		hell *= smoothstep(0.05, 0.34, quer);   // genau von hinten gesehen trägt der Stern das Bild
		q = quer > 0.001 ? q / quer : vec3(1.0, 0.0, 0.0);
		p += t * (UV.x - 0.03 + 0.12 * weg) * l + q * (UV.y - 0.5) * l * UV2.y;
	}
	if (hell <= 0.0) {
		p = vec3(0.0, 0.0, 1.0);   // alle Ecken in einem Punkt hinter dem Auge: kostet nichts
	}
	VERTEX = p;
	POSITION = PROJECTION_MATRIX * vec4(p, 1.0);
}

void fragment() {
	vec2 uv = clamp(UV, vec2(0.01), vec2(0.99));
	if (wurf.x > 0.5) {
		uv.y = 1.0 - uv.y;
	}
	// Turbulenz: Fäden laufen vom Lauf weg (Zunge) bzw. von der Mitte nach außen (Stern), Rauschen frisst die Flamme von den Rändern her auf
	vec2 mitte = UV - 0.5;
	float r = length(mitte);
	vec2 faden_ort = art_ton.x > 0.5 ? vec2(r * 0.45 - alter * 0.2, atan(mitte.y, mitte.x) / TAU * 3.0) : vec2(UV.x * 0.5 - alter * 0.2, (UV.y - 0.5) / (0.35 + UV.x) * 0.8);
	vec3 grob = texture(rauschen, UV * 0.3 + wurf.yz).rgb;
	vec3 fein = texture(rauschen, UV * 1.1 + wurf.zw).rgb;
	float faden = textureLod(rauschen, faden_ort + wurf.zy, 1.0).g;
	float fort = art_ton.x > 0.5 ? r * 2.0 : UV.x;
	uv = clamp(uv + ((grob.rg - 0.5) * 0.16 + (fein.rg - 0.5) * 0.06) * fort, vec2(0.01), vec2(0.99));
	float korn = texture(atlas, (clamp(vec2(UV.x, wurf.x > 0.5 ? 1.0 - UV.y : UV.y), vec2(0.01), vec2(0.99)) + zelle) * 0.25).b;   // Bahnen der Körner bleiben gerade
	vec3 b = texture(atlas, (uv + zelle) * 0.25).rgb;
	float n = grob.r * 0.2 + fein.r * 0.4 + faden * 0.4;
	float hitze = clamp(b.r * (0.35 + 1.25 * n) - weg * (0.10 + 0.95 * (1.0 - n)) * (0.4 + 0.6 * fort), 0.0, 1.0);
	vec3 licht = texture(hitze_farben, vec2(clamp(hitze, 0.004, 0.996), 0.5)).rgb;
	float saum = smoothstep(0.0, 0.2, hitze) * smoothstep(0.85, 0.4, hitze) * min(art_ton.y * 1.6, 1.0);
	licht = mix(licht, farbe * farbe * (0.1 + dot(licht, vec3(0.3, 0.59, 0.11)) * 3.2), clamp(saum, 0.0, 1.0));
	float gas = b.g * b.g * smoothstep(0.3, 0.8, n) * (1.0 - weg) * (1.0 - hitze);
	licht += mix(vec3(0.5, 0.10, 0.015), farbe * farbe, clamp(art_ton.y * 1.4, 0.0, 1.0)) * gas * 0.22;
	licht += vec3(3.5, 1.2, 0.2) * korn * korn * (1.0 - weg);
	ALBEDO = licht * hell * kraft;
}
