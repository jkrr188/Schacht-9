#[compute]
#version 450
// Helmkamera als Arbeitsschritt der Grafikkarte (effekte/optik.gd), in HDR vor Glühen und Belichtung: Weitwinkel mit
// Tonnenverzeichnung, Farbsaum und Lichtabfall zum Rand, Bewegungsunschärfe der Kamera (die Waffe bleibt scharf) und
// Bildstörungen. schritt 0 rechnet das Bild in eine Zwischentextur, schritt 1 schreibt es zurück.

layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

layout(set = 0, binding = 0) uniform sampler2D bild;
layout(set = 0, binding = 1) uniform sampler2D tiefe;
layout(rgba16f, set = 0, binding = 2) uniform restrict writeonly image2D ziel;

layout(push_constant, std430) uniform Werte {
	mat4 zurueck;   // Ort im jetzigen Bild (NDC) -> Ort im vorigen Bild
	vec2 groesse;
	float woelbung;
	float farbsaum;
	float verschluss;   // Belichtungszeit geteilt durch Bildzeit: so viel vom Weg des letzten Bildes verwischt
	float nah;          // Tiefe (umgekehrt), ab der etwas zur Waffe gehört
	float rand;
	float stoerung;
	float zeit;
	float schritt;
	vec2 frei;
} w;

const int PROBEN = 9;
const float WEG_MAX = 0.03;   // längster Wischer (Anteil der Bildbreite)
const float HELL_MAX = 60.0;  // hellere Punkte ziehen sonst Sterne ins Bild

float zufall(vec2 k) {
	return fract(52.9829189 * fract(dot(k, vec2(0.06711056, 0.00583715))));
}

float wuerfel(float n) {
	return fract(sin(n * 12.9898 + 4.1414) * 43758.5453);
}

vec3 hol(vec2 uv) {
	return min(textureLod(bild, uv, 0.0).rgb, vec3(HELL_MAX));
}

// Catmull-Rom aus fünf Proben: Die Mitte des Bildes wird durch die Linse etwas vergrößert und bliebe sonst weich
vec3 scharf(vec2 uv) {
	vec2 p = uv * w.groesse;
	vec2 m = floor(p - 0.5) + 0.5;
	vec2 f = p - m;
	vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f));
	vec2 w1 = 1.0 + f * f * (-2.5 + 1.5 * f);
	vec2 w2 = f * (0.5 + f * (2.0 - 1.5 * f));
	vec2 w3 = f * f * (-0.5 + 0.5 * f);
	vec2 w12 = w1 + w2;
	vec2 t0 = (m - 1.0) / w.groesse;
	vec2 t12 = (m + w2 / w12) / w.groesse;
	vec2 t3 = (m + 2.0) / w.groesse;
	vec3 mitte = hol(t12);
	vec4 s = vec4(mitte, 1.0) * (w12.x * w12.y);
	s += vec4(hol(vec2(t12.x, t0.y)), 1.0) * (w12.x * w0.y);
	s += vec4(hol(vec2(t0.x, t12.y)), 1.0) * (w0.x * w12.y);
	s += vec4(hol(vec2(t3.x, t12.y)), 1.0) * (w3.x * w12.y);
	s += vec4(hol(vec2(t12.x, t3.y)), 1.0) * (w12.x * w3.y);
	// gegen Säume an sehr hellen Lampen: nie weit aus dem Bereich der Mitte heraus
	return clamp(s.rgb / s.a, mitte * 0.5, mitte * 2.0 + 0.02);
}

void main() {
	ivec2 ort = ivec2(gl_GlobalInvocationID.xy);
	if (ort.x >= int(w.groesse.x) || ort.y >= int(w.groesse.y)) {
		return;
	}
	vec2 uv = (vec2(ort) + 0.5) / w.groesse;
	if (w.schritt > 0.5) {
		imageStore(ziel, ort, textureLod(bild, uv, 0.0));
		return;
	}
	float seiten = w.groesse.x / w.groesse.y;
	float halb = length(vec2(seiten, 1.0));
	vec2 q = (uv * 2.0 - 1.0) * vec2(seiten, 1.0) / halb;   // Abstand 1 = Ecke
	float r2 = dot(q, q);
	float zug = (1.0 + w.woelbung * r2) / (1.0 + w.woelbung);
	vec2 von = q * zug * halb / vec2(seiten, 1.0) * 0.5 + 0.5;
	float riss = 0.0;
	if (w.stoerung > 0.001) {
		// gestörte Übertragung: einzelne Zeilenblöcke rutschen seitlich weg, die Farben laufen auseinander
		float takt = floor(w.zeit * 24.0);
		float zeile = floor(uv.y * mix(18.0, 90.0, wuerfel(takt)));
		float los = wuerfel(zeile * 7.13 + takt * 3.7);
		riss = step(1.0 - 0.45 * w.stoerung, los) * (wuerfel(zeile + takt) - 0.5) * 0.16 * w.stoerung;
		von.x = clamp(von.x + riss, 0.001, 0.999);
	}
	float d = textureLod(tiefe, von, 0.0).r;
	vec3 farbe;
	vec2 weg = vec2(0.0);
	if (w.verschluss > 0.0 && d < w.nah) {
		vec4 alt = w.zurueck * vec4(von * 2.0 - 1.0, d, 1.0);
		if (alt.w > 0.0001) {
			vec2 frueher = alt.xy / alt.w * 0.5 + 0.5;
			weg = (von - frueher) * w.verschluss;
			float lang = length(weg);
			weg *= min(1.0, WEG_MAX / max(lang, 1e-6));
		}
	}
	vec2 saum = (von - 0.5) * r2 * (w.farbsaum + abs(riss) * 0.4);
	if (length(weg * w.groesse) > 1.5) {
		float los = zufall(vec2(ort) + fract(w.zeit) * 61.0) - 0.5;
		vec4 summe = vec4(0.0);
		for (int i = 0; i < PROBEN; i++) {
			float a = (float(i) + 0.5 + los) / float(PROBEN) - 0.5;
			vec2 s = von + weg * a;
			// Die Waffe in der Hand verschmiert nicht in den Hintergrund
			float g = textureLod(tiefe, s, 0.0).r < w.nah ? 1.0 : 0.0;
			vec3 c = hol(s);
			c.r = mix(c.r, hol(s + saum).r, step(0.0004, length(saum)));
			summe += vec4(c, 1.0) * g;
		}
		farbe = summe.a > 0.5 ? summe.rgb / summe.a : hol(von);
	} else {
		farbe = scharf(von);
		if (length(saum * w.groesse) > 0.35) {
			farbe.r = hol(von + saum).r;
			farbe.b = hol(von - saum).b;
		}
	}
	// Lichtabfall der Linse: zum Rand kommt weniger Licht an, helle Lampen bleiben trotzdem hell
	float abfall = smoothstep(0.25, 1.1, sqrt(r2));
	farbe *= 1.0 - w.rand * abfall * abfall;
	if (w.stoerung > 0.001) {
		float band = step(0.93, wuerfel(floor(uv.y * 40.0) + floor(w.zeit * 24.0) * 1.7));
		farbe *= 1.0 - 0.55 * w.stoerung * band;
		farbe = mix(farbe, vec3(dot(farbe, vec3(0.3, 0.59, 0.11))) * vec3(0.8, 1.0, 0.95), 0.5 * w.stoerung);
	}
	imageStore(ziel, ort, vec4(max(farbe, vec3(0.0)), 1.0));
}
