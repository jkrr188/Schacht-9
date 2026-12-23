shader_type spatial;
// Tod durch eine Resonanz (resonanztod.gd): Der Körper trägt noch seine Haut (atlas), der Befall frisst sich von der Wunde aus
// darüber (wuchs, Muster wie auf der Waffe: befall.gdshaderinc), dann löst er sich entlang der Risse des Musters auf (zerfall). Man
// sieht dabei in den hohlen Körper hinein, innen glimmt es. sog zieht ihn in einen Punkt: Was näher dran ist, reißt zuerst ab und
// wickelt sich darum. beulen treibt die Haut nach außen (Kristalle, Adern, Glasscherben).
render_mode cull_disabled;

#include "befall.gdshaderinc"

uniform sampler2D atlas : source_color, filter_nearest_mipmap;
uniform vec2 abwicklung = vec2(2.9);            // Größe der Zombie-Textur in Metern
uniform vec3 quelle = vec3(0.0, 1.1, 0.0);      // die Wunde, in der Welt
uniform float weite = 1.3;                      // Meter, die der Befall bei wuchs 1 reicht
uniform float wuchs = 0.0;                      // 0 Haut wie sie war, 1 ganz befallen
uniform float fleck = 0.5;
uniform vec3 haut : source_color = vec3(1.0);   // Tönung der Haut, die noch frei liegt (grau = ausgesaugt, dunkel = verkohlt)
uniform float fahl = 0.0;                       // Farbe aus der Haut: 0 … 1
uniform float zerfall = 0.0;                    // 0 ganz, 1 weg
uniform float zerfall_hoehe = 1.0;              // 1: von oben nach unten, 0: überall zugleich, -1: von unten nach oben
uniform float boden = 0.0;                      // Welthöhe der Füße
uniform float hoehe = 1.9;
uniform vec3 kante : source_color = vec3(1.0);  // Glut an der Zerfallskante
uniform float kante_kraft = 4.0;
uniform float kante_breite = 0.06;
uniform float innen = 0.6;                      // Glut im hohlen Körper
uniform vec3 sog_ort = vec3(0.0);               // in der Welt
uniform float sog = 0.0;                        // 0 … 1
uniform float drall = 5.0;                      // Umdrehung beim Einsaugen (rad)
uniform float beulen = 0.0;                     // Meter

varying vec3 welt;       // Ort vor dem Verformen

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	welt = w;
	if (beulen > 0.0) {
		float h = textureLod(form, UV * abwicklung * kachel, 2.0).b;
		w += normalize(mat3(MODEL_MATRIX) * NORMAL) * (h - 0.25) * beulen;
	}
	if (sog > 0.0) {
		vec3 d = w - sog_ort;
		float weit = length(d);
		// was nah ist, geht zuerst; weiter Entferntes zieht sich zu Fäden
		float k = smoothstep(0.0, 1.0, clamp(sog * (1.0 + weit * 0.9) * 1.25 - weit * 0.55, 0.0, 1.0));
		float a = drall * k * k / (0.45 + weit);
		float c = cos(a);
		float s = sin(a);
		d.xz = mat2(vec2(c, s), vec2(-s, c)) * d.xz;
		d.y *= 1.0 - 0.75 * k;
		w = sog_ort + d * (1.0 - k) * (1.0 + 0.35 * sin(k * PI) * weit);
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV * abwicklung;
	vec3 px = dFdx(VERTEX);
	vec3 py = dFdy(VERTEX);
	vec2 ux = dFdx(uv);
	vec2 uy = dFdy(uv);
	vec3 n = normalize(NORMAL);
	vec3 p1 = cross(py, n);
	vec3 p2 = cross(n, px);
	vec3 t = p1 * ux.x + p2 * uy.x;
	vec3 b = p1 * ux.y + p2 * uy.y;
	float f = inversesqrt(max(max(dot(t, t), dot(b, b)), 1e-12));
	t *= f;
	b *= f;
	float c = clamp(dot(n, VIEW), 0.0, 1.0);
	Befall e = befall_flach(uv, vec2(dot(-VIEW, t), dot(-VIEW, b)) / max(c, 0.35), 1.0 - c);

	float glimmen = 0.0;
	if (zerfall > 0.0) {
		float h = clamp((welt.y - boden) / hoehe, 0.0, 1.0);
		float weg = zerfall_hoehe > 0.0 ? 1.0 - h : h;
		// die Reihenfolge des Musters entscheidet im Kleinen, die Höhe im Großen: Er bricht entlang der Risse auseinander
		float wert = mix(e.ordnung, weg * 0.72 + e.ordnung * 0.28, abs(zerfall_hoehe));
		float d = wert - (zerfall * 1.12 - 0.06);
		if (d < 0.0) {
			discard;
		}
		glimmen = 1.0 - smoothstep(0.0, kante_breite, d);
	}

	vec3 bild = texture(atlas, UV).rgb;
	float grau = dot(bild, vec3(0.3, 0.59, 0.11));
	bild = mix(bild, vec3(grau), fahl) * haut;
	float dran = e.ordnung * fleck + clamp(distance(welt, quelle) / max(weite, 0.001), 0.0, 1.5) * (1.0 - fleck);
	float da = smoothstep(wuchs + 0.015, wuchs - 0.04, dran) * step(0.001, wuchs);
	float rand = smoothstep(wuchs - 0.10, wuchs - 0.01, dran) * da;
	float deckt = clamp(e.deckung * da, 0.0, 1.0);
	ALBEDO = mix(bild, e.stoff, deckt);
	METALLIC = e.metall * deckt;
	ROUGHNESS = mix(0.85, e.rauheit, deckt);
	EMISSION = e.licht * da + farbe * rand * (0.05 + e.glut) * leuchten * 0.8 + kante * glimmen * glimmen * kante_kraft;
	NORMAL = normalize(n + (t * e.relief.x + b * e.relief.y) * da);
	if (!FRONT_FACING) {   // innen hohl: schwarz, durch die Löcher scheint die Glut der Ränder
		ALBEDO = vec3(0.012);
		METALLIC = 0.0;
		ROUGHNESS = 1.0;
		EMISSION = kante * (innen * smoothstep(0.0, 0.25, zerfall) * (0.25 + e.glut) + glimmen * kante_kraft * 0.6);
		NORMAL = -n;
	}
}
