// Druckwelle auf einer Fläche (Quadrat von -1 bis 1, wächst über die Skala): dünne, helle Front, dahinter ausfransende Schlieren.
// welle.gdshader leuchtet nur, welle_luft.gdshader bricht dazu das Bild dahinter (liest es, kostet mehr: nur für große Wellen).

uniform vec3 farbe : source_color = vec3(1.0);
uniform sampler2D rauschen : filter_linear_mipmap, repeat_enable;
uniform float leben = 1.0;       // 1 frisch, 0 weg
uniform float dicke = 0.07;      // Breite der Front (Anteil des Radius)
uniform float kraft = 3.0;       // Helligkeit der Front
uniform float schweif = 0.5;     // Schlieren hinter der Front
uniform float zufall = 0.0;

// Licht der Welle; hell: ihre Dichte, biegen: wie stark die Luft dort bricht
vec3 welle(vec2 p, float zeit, out float hell, out float biegen) {
	float r = length(p);
	float w = atan(p.y, p.x) / TAU;
	float n1 = texture(rauschen, vec2(w * 2.0 + zufall, 0.3 - zeit * 0.10)).r;                 // Dichte entlang des Rings
	float n2 = texture(rauschen, vec2(w * 16.0 + zufall * 1.7, r * 0.10 + zufall)).g;          // feine Strahlen nach außen
	float front = 0.955 + (n1 - 0.5) * 0.03;
	float d = r - front;
	float scharf = exp(-pow(d / (dicke * (d > 0.0 ? 0.16 : 0.34)), 2.0)) * (0.25 + 1.1 * smoothstep(0.25, 0.8, n1));
	float strahlen = pow(smoothstep(0.42, 0.95, n2), 2.0);
	float hinten = (d < 0.0 ? exp(d / (dicke * 4.0)) : 0.0) * strahlen * schweif;
	float rest = smoothstep(1.0 - leben - 0.3, 1.0 - leben + 0.25, n2 * 0.5 + n1 * 0.5 + 0.1);
	hell = (scharf * (0.55 + 0.6 * strahlen) + hinten) * rest * leben * step(r, 1.0);
	biegen = exp(-pow(d / (dicke * 1.7), 2.0)) * leben * step(r, 1.0);
	return farbe * hell * kraft + vec3(1.0) * scharf * scharf * leben * leben * kraft * 0.22 * step(r, 1.0);
}
